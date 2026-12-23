// Tính sẵn ánh sáng cho phòng: dò tia trên CPU, xuất bản đồ sáng và lưới cảm sáng.
// gcc -O3 -march=native -ffast-math -fopenmp bake.c -o bake -lm
// ./bake canh.bin den.txt ra.f32 ra_probe.f32 rộng cao chất_lượng
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
typedef struct { float x, y, z; } V;
static inline V v(float a, float b, float c) { V r = {a, b, c}; return r; }
static inline V add(V a, V b) { return v(a.x + b.x, a.y + b.y, a.z + b.z); }
static inline V sub(V a, V b) { return v(a.x - b.x, a.y - b.y, a.z - b.z); }
static inline V mul(V a, float s) { return v(a.x * s, a.y * s, a.z * s); }
static inline V had(V a, V b) { return v(a.x * b.x, a.y * b.y, a.z * b.z); }
static inline float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static inline V cross(V a, V b) { return v(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x); }
static inline V norm(V a) { float l = sqrtf(dot(a, a)); return l > 1e-12f ? mul(a, 1 / l) : a; }
#define PI 3.14159265f
typedef struct { V p[3], n[3]; float uv[6]; V al; float lm; } T;      // 28 số
typedef struct { V a, b; int l, r, s, c; } N;
static T *tr; static int nt; static N *nd; static int nn; static int *ix; static V *cen;
static int W, H; static V *Eprev;
static unsigned rs(unsigned *s) { *s ^= *s << 13; *s ^= *s >> 17; *s ^= *s << 5; return *s; }
static float rf(unsigned *s) { return (rs(s) >> 8) * (1.0f / 16777216.0f); }
static inline float ax(V a, int k) { return k == 0 ? a.x : k == 1 ? a.y : a.z; }
static V mn(V a, V b) { return v(fminf(a.x, b.x), fminf(a.y, b.y), fminf(a.z, b.z)); }
static V mx(V a, V b) { return v(fmaxf(a.x, b.x), fmaxf(a.y, b.y), fmaxf(a.z, b.z)); }
static float area(V a, V b) { V d = sub(b, a); return d.x * d.y + d.y * d.z + d.z * d.x; }
static int build(int s, int c) {
	int id = nn++; V a = v(1e9, 1e9, 1e9), b = v(-1e9, -1e9, -1e9), ca = a, cb = b;
	for (int i = s; i < s + c; i++) { T *t = &tr[ix[i]]; for (int k = 0; k < 3; k++) { a = mn(a, t->p[k]); b = mx(b, t->p[k]); } ca = mn(ca, cen[ix[i]]); cb = mx(cb, cen[ix[i]]); }
	nd[id].a = a; nd[id].b = b; nd[id].s = s; nd[id].c = c; nd[id].l = -1;
	if (c <= 4) return id;
	float best = area(a, b) * c; int bk = -1, bs = 0;
	for (int k = 0; k < 3; k++) {
		float lo = ax(ca, k), w = ax(cb, k) - lo; if (w < 1e-6f) continue;
		int cn[12] = {0}; V ba[12], bb[12]; for (int j = 0; j < 12; j++) { ba[j] = v(1e9, 1e9, 1e9); bb[j] = v(-1e9, -1e9, -1e9); }
		for (int i = s; i < s + c; i++) { int j = (int)((ax(cen[ix[i]], k) - lo) / w * 11.99f); cn[j]++; T *t = &tr[ix[i]]; for (int q = 0; q < 3; q++) { ba[j] = mn(ba[j], t->p[q]); bb[j] = mx(bb[j], t->p[q]); } }
		for (int j = 1; j < 12; j++) {
			V la = v(1e9, 1e9, 1e9), lb = v(-1e9, -1e9, -1e9), ra = la, rb = lb; int lc = 0, rc = 0;
			for (int q = 0; q < 12; q++) if (cn[q]) { if (q < j) { la = mn(la, ba[q]); lb = mx(lb, bb[q]); lc += cn[q]; } else { ra = mn(ra, ba[q]); rb = mx(rb, bb[q]); rc += cn[q]; } }
			if (!lc || !rc) continue;
			float co = area(la, lb) * lc + area(ra, rb) * rc + area(a, b) * 0.5f; if (co < best) { best = co; bk = k; bs = j; }
		}
	}
	if (bk < 0) { if (c <= 12) return id; bk = 0; for (int k = 1; k < 3; k++) if (ax(b, k) - ax(a, k) > ax(b, bk) - ax(a, bk)) bk = k; bs = -1; }
	int m = s;
	if (bs < 0) m = s + c / 2;
	else { float lo = ax(ca, bk), w = ax(cb, bk) - lo; for (int i = s; i < s + c; i++) if ((int)((ax(cen[ix[i]], bk) - lo) / w * 11.99f) < bs) { int q = ix[i]; ix[i] = ix[m]; ix[m++] = q; } }
	int l = build(s, m - s), r = build(m, s + c - m); nd[id].l = l; nd[id].r = r; return id;
}
typedef struct { float t, u, v; int i; } Hit;
static inline float slab(N *n, V o, V iv, float tm) {
	float a = (n->a.x - o.x) * iv.x, b = (n->b.x - o.x) * iv.x, lo = fminf(a, b), hi = fmaxf(a, b);
	a = (n->a.y - o.y) * iv.y; b = (n->b.y - o.y) * iv.y; lo = fmaxf(lo, fminf(a, b)); hi = fminf(hi, fmaxf(a, b));
	a = (n->a.z - o.z) * iv.z; b = (n->b.z - o.z) * iv.z; lo = fmaxf(lo, fminf(a, b)); hi = fminf(hi, fmaxf(a, b));
	return hi >= fmaxf(lo, 0) && lo < tm ? lo : 1e30f;
}
static int trace(V o, V d, float tm, int any, Hit *h) {
	V iv = v(1 / (fabsf(d.x) < 1e-9f ? 1e-9f : d.x), 1 / (fabsf(d.y) < 1e-9f ? 1e-9f : d.y), 1 / (fabsf(d.z) < 1e-9f ? 1e-9f : d.z));
	int st[96], sp = 0, got = 0; st[sp++] = 0;
	while (sp) {
		N *n = &nd[st[--sp]];
		if (slab(n, o, iv, tm) > 1e29f) continue;
		if (n->l < 0) {
			for (int i = n->s; i < n->s + n->c; i++) {
				T *t = &tr[ix[i]]; V e1 = sub(t->p[1], t->p[0]), e2 = sub(t->p[2], t->p[0]), p = cross(d, e2); float de = dot(e1, p);
				if (fabsf(de) < 1e-12f) continue;
				float id = 1 / de; V s = sub(o, t->p[0]); float a = dot(s, p) * id; if (a < 0 || a > 1) continue;
				V q = cross(s, e1); float b = dot(d, q) * id; if (b < 0 || a + b > 1) continue;
				float k = dot(e2, q) * id; if (k > 1e-5f && k < tm) { tm = k; got = 1; if (any) return 1; h->t = k; h->u = a; h->v = b; h->i = ix[i]; }
			}
		} else {
			float a = slab(&nd[n->l], o, iv, tm), b = slab(&nd[n->r], o, iv, tm);
			if (a < b) { if (b < 1e29f) st[sp++] = n->r; st[sp++] = n->l; } else { if (a < 1e29f) st[sp++] = n->l; if (b < 1e29f) st[sp++] = n->r; }
		}
	}
	return got;
}
typedef struct { int k; float f[16]; } Li; static Li li[128]; static int nl;
// Ánh sáng trực tiếp. n = 0 thì trả về tổng đổ vào điểm và hướng (cho lưới cảm sáng).
static V direct(V p, V n, int probe, int Q, unsigned *s, V *sun, V dir[3]) {
	V e = v(0, 0, 0);
	for (int i = 0; i < nl; i++) {
		float *f = li[i].f; int c = li[i].k == 3 ? 1 : li[i].k == 0 ? 36 : li[i].k == 2 ? Q * 2 + 9 : Q * 3; V acc = v(0, 0, 0); int g = (int)ceilf(sqrtf(c)); if (c > 1) c = g * g;
		for (int j = 0; j < c; j++) {
			float r1 = c > 1 ? ((j % g) + rf(s)) / g : rf(s), r2 = c > 1 ? ((j / g) + rf(s)) / g : rf(s); V d, L; float dist, w;
			if (li[i].k == 0) { d = norm(add(v(-f[0], -f[1], -f[2]), mul(norm(v(rf(s) - .5f, rf(s) - .5f, rf(s) - .5f)), f[6] * sqrtf(r1)))); dist = 100; w = 1; L = v(f[3], f[4], f[5]); }
			else if (li[i].k == 1) {
				V q = add(add(v(f[0], f[1], f[2]), mul(v(f[3], f[4], f[5]), r1)), mul(v(f[6], f[7], f[8]), r2)); V cr = cross(v(f[3], f[4], f[5]), v(f[6], f[7], f[8])); float A = sqrtf(dot(cr, cr)); V ln = mul(cr, 1 / A);
				d = sub(q, p); dist = sqrtf(dot(d, d)); d = mul(d, 1 / dist); float cl = -dot(d, ln); if (cl <= 0) continue; w = cl * A / fmaxf(dist * dist, 0.01f);
				L = add(mul(v(f[9], f[10], f[11]), 1 - r2), mul(v(f[12], f[13], f[14]), r2));
			} else {
				V q = v(f[0], f[1], f[2]); if (li[i].k == 2) q = add(q, mul(norm(v(rf(s) - .5f, rf(s) - .5f, rf(s) - .5f)), f[6]));
				d = sub(q, p); dist = sqrtf(dot(d, d)); d = mul(d, 1 / dist); w = 1 / fmaxf(dist * dist, 0.004f); L = v(f[3], f[4], f[5]);
			}
			float cs = probe ? 1 : dot(n, d); if (cs <= 0) continue;
			Hit h; if (trace(p, d, dist - 0.004f, 1, &h)) continue;
			V k = mul(L, w * cs / c); acc = add(acc, k);
			if (probe) { dir[0] = add(dir[0], mul(k, d.x)); dir[1] = add(dir[1], mul(k, d.y)); dir[2] = add(dir[2], mul(k, d.z)); }
		}
		if (li[i].k == 0 && sun) *sun = add(*sun, acc); else e = add(e, acc);
	}
	return e;
}
static V look(Hit *h) {      // sáng của mặt bị chạm
	T *t = &tr[h->i]; float w = 1 - h->u - h->v; if (t->lm < 0.5f) return had(t->al, v(0.12f * Eprev[0].x, 0, 0));
	float x = (t->uv[0] * w + t->uv[2] * h->u + t->uv[4] * h->v) * W - .5f, y = (t->uv[1] * w + t->uv[3] * h->u + t->uv[5] * h->v) * H - .5f;
	int a = (int)fmaxf(0, fminf(W - 1, roundf(x))), b = (int)fmaxf(0, fminf(H - 1, roundf(y))); V e = Eprev[b * W + a]; float m = fmaxf(e.x, fmaxf(e.y, e.z)); if (m > 14) e = mul(e, 14 / m);      // chặn đốm chói sát bóng đèn
	return mul(had(t->al, e), 1 / PI);
}
static void frame(V n, V *a, V *b) { *a = norm(fabsf(n.y) < 0.9f ? cross(v(0, 1, 0), n) : cross(v(1, 0, 0), n)); *b = cross(n, *a); }
static void dilate(V *e, unsigned char *ok, int R) {
	unsigned char *o2 = malloc(W * H); V *e2 = malloc(sizeof(V) * W * H);
	for (int r = 0; r < R; r++) {
		memcpy(o2, ok, W * H); memcpy(e2, e, sizeof(V) * W * H);
		for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) if (!ok[y * W + x]) {
			V s = v(0, 0, 0); float c = 0; for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { int a = x + i, b = y + j; if (a >= 0 && b >= 0 && a < W && b < H && ok[b * W + a]) { s = add(s, e[b * W + a]); c++; } }
			if (c > 0) { e2[y * W + x] = mul(s, 1 / c); o2[y * W + x] = 1; }
		}
		memcpy(ok, o2, W * H); memcpy(e, e2, sizeof(V) * W * H);
	}
	free(o2); free(e2);
}
int main(int ac, char **av) {
	FILE *f = fopen(av[1], "rb"); fread(&nt, 4, 1, f); tr = malloc(sizeof(T) * nt); fread(tr, sizeof(T), nt, f); fclose(f);
	W = atoi(av[5]); H = atoi(av[6]); float Q = atof(av[7]);
	f = fopen(av[2], "r"); char nm[16]; float gx[9] = {0};
	while (fscanf(f, "%15s", nm) == 1) {
		int c = !strcmp(nm, "sun") ? 7 : !strcmp(nm, "rect") ? 15 : !strcmp(nm, "ball") ? 7 : !strcmp(nm, "pt") ? 6 : 9; float *q = !strcmp(nm, "grid") ? gx : li[nl].f;
		for (int i = 0; i < c; i++) fscanf(f, "%f", &q[i]);
		if (q != gx) li[nl++].k = c == 15 ? 1 : c == 6 ? 3 : !strcmp(nm, "sun") ? 0 : 2;
	}
	fclose(f);
	ix = malloc(4 * nt); cen = malloc(sizeof(V) * nt); nd = malloc(sizeof(N) * (nt * 2 + 2));
	for (int i = 0; i < nt; i++) { ix[i] = i; cen[i] = mul(add(add(tr[i].p[0], tr[i].p[1]), tr[i].p[2]), 1 / 3.f); }
	build(0, nt);
	int M = W * H; V *P = calloc(M, sizeof(V)), *Nn = calloc(M, sizeof(V)), *D = calloc(M, sizeof(V)), *S = calloc(M, sizeof(V)), *E = calloc(M, sizeof(V)); float *best = malloc(4 * M); unsigned char *ok = calloc(M, 1);
	Eprev = calloc(M, sizeof(V)); for (int i = 0; i < M; i++) best[i] = 1e9;
	for (int i = 0; i < nt; i++) if (tr[i].lm > 0.5f) {
		T *t = &tr[i]; float ax_ = t->uv[0] * W, ay = t->uv[1] * H, bx = t->uv[2] * W, by = t->uv[3] * H, cx = t->uv[4] * W, cy = t->uv[5] * H, de = (bx - ax_) * (cy - ay) - (cx - ax_) * (by - ay); if (fabsf(de) < 1e-9f) continue;
		int x0 = fmaxf(0, fminf(ax_, fminf(bx, cx)) - 1), x1 = fminf(W - 1, fmaxf(ax_, fmaxf(bx, cx)) + 1), y0 = fmaxf(0, fminf(ay, fminf(by, cy)) - 1), y1 = fminf(H - 1, fmaxf(ay, fmaxf(by, cy)) + 1);
		for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
			float px = x + .5f, py = y + .5f, b = ((px - ax_) * (cy - ay) - (cx - ax_) * (py - ay)) / de, c = ((bx - ax_) * (py - ay) - (px - ax_) * (by - ay)) / de, a = 1 - b - c;
			float a2 = fmaxf(a, 0), b2 = fmaxf(b, 0), c2 = fmaxf(c, 0), s = a2 + b2 + c2; a2 /= s; b2 /= s; c2 /= s;
			float qx = ax_ * a2 + bx * b2 + cx * c2 - px, qy = ay * a2 + by * b2 + cy * c2 - py, ds = qx * qx + qy * qy; if (ds > 1.0f || ds >= best[y * W + x]) continue;
			int k = y * W + x; best[k] = ds; ok[k] = 1; P[k] = add(add(mul(t->p[0], a2), mul(t->p[1], b2)), mul(t->p[2], c2)); { V g = sub(mul(add(add(t->p[0], t->p[1]), t->p[2]), 1 / 3.f), P[k]); float gl = sqrtf(dot(g, g)); P[k] = add(P[k], mul(g, fminf(0.3f, 0.005f / (gl + 1e-6f)))); }      // lùi khỏi mép để sáng không lọt qua kẽ góc
		 Nn[k] = norm(add(add(mul(t->n[0], a2), mul(t->n[1], b2)), mul(t->n[2], c2)));
		}
	}
	int used = 0;
#pragma omp parallel for schedule(dynamic, 8) reduction(+ : used)
	for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { int k = y * W + x; if (!ok[k]) continue;
		unsigned s = (k + 1) * 2654435761u | 1; rs(&s); V p = add(P[k], mul(Nn[k], 0.002f)), a, b; frame(Nn[k], &a, &b); int back = 0;
		for (int i = 0; i < 24; i++) { float r = sqrtf(rf(&s)), t = rf(&s) * 2 * PI; V d = add(add(mul(a, r * cosf(t)), mul(b, r * sinf(t))), mul(Nn[k], sqrtf(1 - r * r))); Hit h; if (trace(p, d, 50, 0, &h)) { T *q = &tr[h.i]; if (dot(add(add(q->n[0], q->n[1]), q->n[2]), d) > 0 && h.t < 0.6f) back++; } }
		if (back > 11) { ok[k] = 2; continue; }
		used++; D[k] = direct(p, Nn[k], 0, (int)(10 * Q), &s, &S[k], NULL); }
	for (int i = 0; i < M; i++) if (ok[i] == 2) ok[i] = 0;
	unsigned char *ok0 = malloc(M); memcpy(ok0, ok, M);
	fprintf(stderr, "tam giác %d, điểm sáng %d\n", nt, used);
	V *I = calloc(M, sizeof(V)), *I2 = calloc(M, sizeof(V));
	for (int ps = 0; ps < 4; ps++) {
		for (int i = 0; i < M; i++) Eprev[i] = add(add(D[i], S[i]), I[i]); memcpy(ok, ok0, M); dilate(Eprev, ok, 2);
		int g = (int)((ps == 3 ? 11 : 6) * sqrtf(Q));
#pragma omp parallel for schedule(dynamic, 8)
		for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { int k = y * W + x; if (!ok0[k]) continue;
			unsigned s = (k + 7 + ps * 977) * 2654435761u | 1; rs(&s); V p = add(P[k], mul(Nn[k], 0.002f)), a, b, e = v(0, 0, 0); frame(Nn[k], &a, &b);
			for (int i = 0; i < g * g; i++) { float r = sqrtf(((i % g) + rf(&s)) / g), t = ((i / g) + rf(&s)) / g * 2 * PI; V d = add(add(mul(a, r * cosf(t)), mul(b, r * sinf(t))), mul(Nn[k], sqrtf(1 - r * r))); Hit h; if (trace(p, d, 50, 0, &h)) e = add(e, look(&h)); }
			I2[k] = mul(e, PI / (g * g)); }
		memcpy(I, I2, sizeof(V) * M);
	}
	// lọc nhiễu, giữ mép: chỉ trộn các điểm cùng mặt phẳng
	V *A = malloc(sizeof(V) * M), *B = malloc(sizeof(V) * M); for (int i = 0; i < M; i++) A[i] = add(I[i], D[i]);
	for (int st = 1; st <= 4; st *= 2) {
#pragma omp parallel for
		for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { int k = y * W + x; if (!ok0[k]) continue; V s = v(0, 0, 0); float w = 0; float lk = A[k].x + A[k].y + A[k].z;
			for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) { int a = x + i * st, b = y + j * st; if (a < 0 || b < 0 || a >= W || b >= H || !ok0[b * W + a]) continue; int q = b * W + a; V d = sub(P[q], P[k]); if (dot(d, d) > 0.02f || dot(Nn[q], Nn[k]) < 0.9f) continue;
				float l = A[q].x + A[q].y + A[q].z, c = expf(-(i * i + j * j) * 0.35f - fabsf(l - lk) / (0.12f * (lk + l) * 0.5f + 1e-4f) * 0.7f - fabsf(dot(d, Nn[k])) * 120); s = add(s, mul(A[q], c)); w += c; }
			B[k] = mul(s, 1 / w); }
		memcpy(A, B, sizeof(V) * M);
	}
	for (int i = 0; i < M; i++) E[i] = ok0[i] ? add(A[i], S[i]) : v(0, 0, 0);
	memcpy(ok, ok0, M); dilate(E, ok, 12); f = fopen(av[3], "wb"); fwrite(E, sizeof(V), M, f); fclose(f);
	memcpy(Eprev, E, sizeof(V) * M);
	int gw = gx[0], gh = gx[1], gd = gx[2], G = gw * gh * gd; float *pb = calloc(G * 12, 4); unsigned char *pk = calloc(G, 1);
#pragma omp parallel for schedule(dynamic, 4)
	for (int i = 0; i < G; i++) { int a = i % gw, b = (i / gw) % gh, c = i / (gw * gh); V p = v(gx[3] + (gx[6] - gx[3]) * a / (gw - 1), gx[4] + (gx[7] - gx[4]) * b / (gh - 1), gx[5] + (gx[8] - gx[5]) * c / (gd - 1)), z[3] = {{0}}, e = v(0, 0, 0); unsigned s = (i + 3) * 2654435761u | 1; rs(&s); int back = 0;
		for (int j = 0; j < 1024; j++) { float u = 1 - 2 * (j + rf(&s)) / 1024, t = j * 2.3999632f, r = sqrtf(fmaxf(0, 1 - u * u)); V d = v(r * cosf(t), u, r * sinf(t)); Hit h; if (!trace(p, d, 50, 0, &h)) continue; T *q = &tr[h.i]; if (dot(add(add(q->n[0], q->n[1]), q->n[2]), d) > 0) { back++; continue; } V L = mul(look(&h), 4 * PI / 1024); e = add(e, L); z[0] = add(z[0], mul(L, d.x)); z[1] = add(z[1], mul(L, d.y)); z[2] = add(z[2], mul(L, d.z)); }
		if (back > 200) continue; pk[i] = 1; e = add(e, direct(p, v(0, 0, 0), 1, 60, &s, NULL, z));
		float *o = pb + i * 12; o[0] = e.x / 4; o[1] = e.y / 4; o[2] = e.z / 4; for (int q = 0; q < 3; q++) { o[3 + q * 3] = z[q].x / 2; o[4 + q * 3] = z[q].y / 2; o[5 + q * 3] = z[q].z / 2; } }
	for (int r = 0; r < 12; r++) { unsigned char *p2 = malloc(G); memcpy(p2, pk, G); for (int i = 0; i < G; i++) if (!pk[i]) { int a = i % gw, b = (i / gw) % gh, c = i / (gw * gh), m = 0; float t[12] = {0}; int o[6][3] = {{1, 0, 0}, {-1, 0, 0}, {0, 1, 0}, {0, -1, 0}, {0, 0, 1}, {0, 0, -1}}; for (int q = 0; q < 6; q++) { int x = a + o[q][0], y = b + o[q][1], z = c + o[q][2]; if (x < 0 || y < 0 || z < 0 || x >= gw || y >= gh || z >= gd) continue; int j = z * gw * gh + y * gw + x; if (!pk[j]) continue; m++; for (int w = 0; w < 12; w++) t[w] += pb[j * 12 + w]; } if (m) { for (int w = 0; w < 12; w++) pb[i * 12 + w] = t[w] / m; p2[i] = 1; } } memcpy(pk, p2, G); free(p2); }
	f = fopen(av[4], "wb"); fwrite(pb, 4, G * 12, f); fclose(f); return 0;
}
