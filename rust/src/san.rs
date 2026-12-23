//! Lưới dựng lúc chơi: người nhìn gần, món ăn, đồ đạc. Kịch bản gọi vào đây cho nhanh.
use crate::gd::*;
use crate::s;
use glam::*;
use std::cell::RefCell;
use std::f32::consts::{PI, TAU};
use std::rc::Rc;

#[derive(Clone, Copy)]
pub struct Pt { pub p: Vec3, pub n: Vec3, pub c: Vec4, pub u: Vec2 }
/// lưới tam giác rời; mặt trước theo chiều kim đồng hồ như bản cũ
#[derive(Default, Clone)]
pub struct Tri { pub v: Vec<Pt>, pub up: u32 }
type Tok = Rc<Mat3>;
#[derive(Default)]
struct Kho { t: Vec<Option<(Tok, Tri)>>, free: Vec<usize>, face: std::collections::HashMap<(bool, bool, i64, bool), Rc<Vec<(Vec3, Vec3, Vec4)>>>, dead: Vec<u32> }
thread_local! { static KHO: RefCell<Kho> = Default::default(); }
fn put(m: Tri) -> V { KHO.with(|k| { let mut k = k.borrow_mut(); let i = k.free.pop().unwrap_or_else(|| { k.t.push(None); k.t.len() - 1 }); let t = Rc::new(Mat3::from_diagonal(Vec3::splat(i as f32))); k.t[i] = Some((t.clone(), m)); V::M(t) }) }
pub fn id(t: &V) -> Option<usize> { if let V::M(m) = t { Some(m.x_axis.x as usize) } else { None } }
pub fn with<R>(t: &V, f: impl FnOnce(&mut Tri) -> R) -> Option<R> { let i = id(t)?; KHO.with(|k| k.borrow_mut().t.get_mut(i)?.as_mut().map(|m| f(&mut m.1))) }
/// bỏ lưới không còn ai giữ; trả về các số hiệu trên card hình cần xóa
pub fn sweep() -> Vec<u32> { KHO.with(|k| { let k = &mut *k.borrow_mut(); for i in 0..k.t.len() { if k.t[i].as_ref().is_some_and(|m| Rc::strong_count(&m.0) == 1) { let m = k.t[i].take().unwrap(); if m.1.up > 0 { k.dead.push(m.1.up); } k.free.push(i); } } std::mem::take(&mut k.dead) }) }
pub fn alive() -> (usize, usize) { KHO.with(|k| { let k = k.borrow(); (k.t.iter().flatten().count(), k.t.iter().flatten().map(|m| m.1.v.len()).sum()) }) }

/// đổi sang lưới của phố xá, gộp đỉnh trùng
pub fn city(t: &V) -> crate::kit::Mesh {
    use crate::kit::*; let mut o = Mesh::default(); let mut h: std::collections::HashMap<([i32; 3], [i8; 4], [u8; 4], [i32; 2]), u32> = Default::default();
    with(t, |m| { for q in m.v.chunks_exact(3) { for k in [0, 2, 1] { let v = &q[k]; let n = n8(v.n); let c = [b8(v.c.x), b8(v.c.y), b8(v.c.z), b8(v.c.w)];
        let i = *h.entry(((v.p * 5000.0).round().as_ivec3().into(), n, c, (v.u * 100.0).as_ivec2().into())).or_insert_with(|| { o.v.push(conv(v.p, n, c, v.u, false, false)); o.v.len() as u32 - 1 }); o.i.push(i); } } }); o
}
fn pw(x: f32, e: f32) -> f32 { if x.abs() > 1e-6 { x.signum() * x.abs().powf(e) } else { 0.0 } }
fn dark(c: Vec4, k: f32) -> Vec4 { (c.truncate() * (1.0 - k)).extend(c.w) }
fn light(c: Vec4, k: f32) -> Vec4 { c.truncate().lerp(Vec3::ONE, k).extend(c.w) }
fn cub(a: f32, b: f32, pre: f32, post: f32, t: f32) -> f32 { 0.5 * ((a * 2.0) + (-pre + b) * t + (2.0 * pre - 5.0 * a + 4.0 * b - post) * t * t + (-pre + 3.0 * a - 3.0 * b + post) * t * t * t) }
fn cub3(a: Vec3, b: Vec3, p: Vec3, q: Vec3, t: f32) -> Vec3 { vec3(cub(a.x, b.x, p.x, q.x, t), cub(a.y, b.y, p.y, q.y, t), cub(a.z, b.z, p.z, q.z, t)) }
fn nim(x: &Affine3A) -> Mat3A { x.matrix3.inverse().transpose() }
fn ortho(m: Mat3A) -> Mat3A { let x = m.x_axis.normalize(); let y = (m.y_axis - x * x.dot(m.y_axis)).normalize(); let z = (m.z_axis - x * x.dot(m.z_axis) - y * y.dot(m.z_axis)).normalize(); Mat3A::from_cols(x, y, z) }

/// đầu bút: đang vẽ vào lưới nào, loại bề mặt nào
struct Pen<'a> { m: &'a mut Vec<Pt>, tag: f32, det: f32, khuon: bool }
impl Pen<'_> {
    fn uv(&self, g: f32) -> Vec2 { if g > 0.0 { vec2(2.0 + self.tag, g) } else { vec2(self.tag, 0.0) } }
    fn tri(&mut self, a: Vec3, b: Vec3, d: Vec3, c: Vec4, g: f32) { let n = (b - a).cross(d - a).normalize_or_zero(); let u = self.uv(g); for p in [a, d, b] { self.m.push(Pt { p, n, c, u }); } }
    fn quad(&mut self, a: Vec3, b: Vec3, c: Vec3, d: Vec3, col: Vec4, g: f32) { self.tri(a, b, c, col, g); self.tri(a, c, d, col, g); }
    fn smooth(&mut self, p: [Vec3; 3], n: [Vec3; 3], c: Vec4, g: f32) {
        let f = (p[1] - p[0]).cross(p[2] - p[0]); if f.length_squared() < 1e-12 { return; }
        let u = self.uv(g); let o = if f.dot(n[0] + n[1] + n[2]) < 0.0 { [0, 1, 2] } else { [0, 2, 1] };
        for i in o { self.m.push(Pt { p: p[i], n: n[i], c, u }); }
    }
    fn bx(&mut self, x: &Affine3A, size: Vec3, col: Vec4, g: f32, top: bool, bot: bool, ct: Vec4) {
        let h = size * 0.5; let q = |a: f32, b: f32, c: f32| x.transform_point3(vec3(a, b, c) * h);
        let p = [q(-1., -1., -1.), q(1., -1., -1.), q(1., 1., -1.), q(-1., 1., -1.), q(-1., -1., 1.), q(1., -1., 1.), q(1., 1., 1.), q(-1., 1., 1.)];
        self.quad(p[4], p[5], p[6], p[7], col, g); self.quad(p[1], p[0], p[3], p[2], col, g); self.quad(p[5], p[1], p[2], p[6], col, g); self.quad(p[0], p[4], p[7], p[3], col, g);
        if top { self.quad(p[7], p[6], p[2], p[3], if ct.w > 0.0 { ct } else { col }, g); } if bot { self.quad(p[0], p[1], p[5], p[4], col, g); }
    }
    fn sheet(&mut self, rows: &[Vec<(Vec3, Vec3)>], c: impl Fn(usize, bool, f32, f32) -> Vec4, g: f32) {
        for j in 0..rows.len() - 1 { for i in 0..rows[j].len() - 1 {
            let (a, b, d, e) = (rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i]);
            self.smooth([a.0, b.0, d.0], [a.1, b.1, d.1], c(j, true, a.0.y, e.0.y), g); self.smooth([a.0, d.0, e.0], [a.1, d.1, e.1], c(j, false, a.0.y, e.0.y), g);
        } }
    }
    fn sq(&mut self, x: &Affine3A, r: Vec3, e: f32, col: Vec4, seg: i64, rings: i64, g: f32) {
        let seg = ((seg as f32 * self.det).round() as usize).max(5); let rings = ((rings as f32 * self.det).round() as usize).max(3); let ni = nim(x);
        let rows: Vec<Vec<_>> = (0..=rings).map(|j| { let a = -PI * 0.5 + PI * j as f32 / rings as f32; let (ca, sa) = (a.cos(), a.sin()); (0..=seg).map(|i| { let b = TAU * i as f32 / seg as f32; let (cb, sb) = (b.cos(), b.sin()); let w = 2.0 - e;
            (x.transform_point3(vec3(r.x * pw(ca, e) * pw(cb, e), r.y * pw(sa, e), r.z * pw(ca, e) * pw(sb, e))), (ni * vec3(pw(ca, w) * pw(cb, w) / r.x, pw(sa, w) / r.y, pw(ca, w) * pw(sb, w) / r.z)).normalize_or_zero()) }).collect() }).collect();
        self.sheet(&rows, |_, _, _, _| col, g);
    }
    fn limb(&mut self, x: &Affine3A, a: Vec3, b: Vec3, ra: f32, rb: f32, col: Vec4, seg: i64) {
        let seg = ((seg as f32 * self.det).round() as usize).max(4); let (a, b) = (x.transform_point3(a), x.transform_point3(b)); let d = (b - a).normalize_or_zero();
        let sx = d.cross(if d.y.abs() < 0.95 { Vec3::Y } else { Vec3::X }).normalize_or_zero(); let sz = d.cross(sx);
        let pr = [(a - d * ra, 0.0, -1.0f32), (a - d * ra * 0.6, ra * 0.8, -0.6), (a, ra, 0.0), (b, rb, 0.0), (b + d * rb * 0.6, rb * 0.8, 0.6), (b + d * rb, 0.0, 1.0)];
        let rows: Vec<Vec<_>> = pr.iter().map(|p| (0..=seg).map(|i| { let (s, c) = (TAU * i as f32 / seg as f32).sin_cos(); let o = sx * c + sz * s; (p.0 + o * p.1, (o * (1.0 - p.2 * p.2).max(0.0).sqrt() + d * p.2).normalize_or_zero()) }).collect()).collect();
        self.sheet(&rows, |_, _, _, _| col, 0.0);
    }
    fn tube(&mut self, x: &Affine3A, pts: &[Vec3], rad: &[f32], col: Vec4, seg: usize, sub: usize, open: bool) {
        let n = pts.len(); let s = (n - 1) * sub; let mut line = vec![]; let mut rr = vec![];
        for i in 0..=s { let f = i as f32 / sub as f32; let a = (f as usize).min(n - 2); let (p, q) = (a.saturating_sub(1), (a + 2).min(n - 1)); line.push(cub3(pts[a], pts[a + 1], pts[p], pts[q], f - a as f32)); rr.push(cub(rad[a], rad[a + 1], rad[p], rad[q], f - a as f32)); }
        let d0 = (line[1] - line[0]).normalize_or_zero(); let d1 = (line[s] - line[s - 1]).normalize_or_zero();
        for t in [0.45f32, 0.8, 1.0] { line.insert(0, pts[0] - d0 * rad[0] * t); rr.insert(0, rad[0] * (1.0 - t * t).max(0.0).sqrt()); }
        if !open { for t in [0.45f32, 0.8, 1.0] { line.push(pts[n - 1] + d1 * rad[n - 1] * t); rr.push(rad[n - 1] * (1.0 - t * t).max(0.0).sqrt()); } }
        let mut side = d0.cross(if d0.z.abs() < 0.9 { -Vec3::Z } else { Vec3::X }).normalize_or_zero(); let ni = ortho(x.matrix3); let l = line.len();
        let mut rows = vec![];
        for i in 0..l { let (p, q) = (i.saturating_sub(1), (i + 1).min(l - 1)); let d = (line[q] - line[p]).normalize_or_zero(); side = (side - d * side.dot(d)).normalize_or_zero(); let up = d.cross(side); let ds = line[q].distance(line[p]); let sl = ((rr[p] - rr[q]) / ds.max(0.0005)).clamp(-4.0, 4.0);
            rows.push((0..=seg).map(|j| { let (sn, cs) = (TAU * j as f32 / seg as f32).sin_cos(); let o = side * cs + up * sn; (x.transform_point3(line[i] + o * rr[i]), (ni * (o + d * sl)).normalize_or_zero()) }).collect::<Vec<_>>()); }
        self.sheet(&rows, |_, _, _, _| col, 0.0);
    }
    fn loft(&mut self, x: &Affine3A, pr: &[Vec<f32>], col: Vec4, seg: i64, gap: f32, e: f32, inside: bool) {
        let seg = ((seg as f32 * self.det).round() as usize).max(6); let ni = nim(x); let l = pr.len(); let mut rows = vec![]; let mut ao = vec![];
        for j in 0..l { let r = &pr[j]; let (a, b) = (&pr[j.saturating_sub(1)], &pr[(j + 1).min(l - 1)]); let dy = b[0] - a[0]; let wd = -((b[1] + b[2]) - (a[1] + a[2])) * 0.5; let sl = wd / if dy.abs() > 1e-4 { dy } else { 1e-4 };
            rows.push((0..=seg).map(|i| { let an = gap + (TAU - gap * 2.0) * i as f32 / seg as f32; let (sx, cz) = (pw(an.sin(), e), pw(an.cos(), e)); let mut o = vec3(sx / r[1].max(0.01), 0.0, cz / r[2].max(0.01)).normalize_or_zero();
                if self.khuon { let f = vec2(dy, wd).normalize_or_zero(); o = vec3(o.x * f.x, f.y, o.z * f.x); } else { o.y = sl.clamp(-3.0, 3.0); }
                (x.transform_point3(vec3(r[1] * sx, r[0], r[3] + r[2] * cz)), (ni * if inside { -o } else { o }).normalize_or_zero()) }).collect::<Vec<_>>());
            ao.push(r.get(4).copied().unwrap_or(1.0)); }
        let c = |a: f32| col.truncate().extend(a);
        self.sheet(&rows, |j, first, y0, y1| { let (a, b) = (ao[j], ao[j + 1]); if a != b { c((a + b) * 0.5) } else if first { if y0 > y1 { c(a) } else { c(b) } } else { c(a) } }, 0.0);
    }
    fn wheel(&mut self, x: &Affine3A, o: Vec3, r: f32, w: f32, col: Vec4, seg: i64, hub: Vec4) {
        let seg = ((seg as f32 * self.det).round() as usize).max(8); let h = vec3(w * 0.5, 0.0, 0.0); let t = |p: Vec3| x.transform_point3(p); let v = |p: Vec3| x.transform_vector3(p);
        for k in 0..seg { let d = |k: usize| { let (s, c) = (TAU * k as f32 / seg as f32).sin_cos(); vec3(0.0, c, s) }; let (d0, d1) = (d(k), d(k + 1)); let (n0, n1) = (v(d0), v(d1));
            self.smooth([t(o + d0 * r - h), t(o + d1 * r - h), t(o + d1 * r + h)], [n0, n1, n1], col, 0.0); self.smooth([t(o + d0 * r - h), t(o + d1 * r + h), t(o + d0 * r + h)], [n0, n1, n0], col, 0.0);
            for s in [-1.0, 1.0] { let nx = v(vec3(s, 0.0, 0.0)); let q = o + h * s; let n = [nx; 3];
                self.smooth([t(q + d0 * r), t(q + d1 * r), t(q + d1 * r * 0.62)], n, col, 0.0); self.smooth([t(q + d0 * r), t(q + d1 * r * 0.62), t(q + d0 * r * 0.62)], n, col, 0.0); self.smooth([t(q), t(q + d0 * r * 0.62), t(q + d1 * r * 0.62)], n, hub, 0.0); } }
    }
    fn cyl(&mut self, b: Vec3, r: f32, h: f32, col: Vec4, seg: i64, g: f32) { let up = Vec3::Y * h; for k in 0..seg { let p = |k: i64| { let (s, c) = (TAU * k as f32 / seg as f32).sin_cos(); b + vec3(c * r, 0.0, s * r) }; let (p0, p1) = (p(k), p(k + 1)); self.quad(p1, p0, p0 + up, p1 + up, col, g); self.tri(b + up, p1 + up, p0 + up, col, g); } }
    fn ribbon(&mut self, hd: &Affine3A, pts: &[Vec3], w: f32, th: f32, col: Vec4, tip: f32, round: bool) {
        let n = pts.len(); let s = (n - 1) * 3; let st = |a: f32, b: f32, x: f32| { let t = ((x - a) / (b - a)).clamp(0.0, 1.0); t * t * (3.0 - 2.0 * t) };
        let line: Vec<Vec3> = (0..=s).map(|i| { let f = i as f32 / 3.0; let a = (f as usize).min(n - 2); cub3(pts[a], pts[a + 1], pts[a.saturating_sub(1)], pts[(a + 2).min(n - 1)], f - a as f32) }).collect();
        let nb = ortho(hd.matrix3); let mut rows: Vec<Vec<(Vec3, Vec3)>> = vec![];
        for i in 0..=s { let u = i as f32 / s as f32; let d = (line[(i + 1).min(s)] - line[i.saturating_sub(1)]).normalize_or_zero(); let out = if round { line[i] } else { vec3(line[i].x, 0.0, line[i].z) }.normalize_or_zero(); let side = d.cross(out).normalize_or_zero(); let out = side.cross(d).normalize_or_zero();
            let ww = w * (0.55 + 0.45 * st(0.0, 0.25, u)) * (1.0 + (tip - 1.0) * st(0.45, 1.0, u)); let tt = th * (1.0 + (tip - 1.0) * st(0.55, 1.0, u));
            rows.push([[-1.0f32, -0.35, -0.9, 0.35], [-0.55, 0.65, -0.45, 0.9], [0.0, 1.0, 0.0, 1.0], [0.55, 0.65, 0.45, 0.9], [1.0, -0.35, 0.9, 0.35]].iter().map(|q| (hd.transform_point3(line[i] + side * ww * q[0] + out * tt * q[1]), nb * (side * q[2] + out * q[3]).normalize_or_zero())).collect()); }
        for i in 0..s { let c = light(col, 0.05 * (PI * i as f32 / s as f32).sin()); let (r, q) = (&rows[i], &rows[i + 1]);
            for j in 0..4 { let (a, b, d, e) = (r[j], r[j + 1], q[j + 1], q[j]); self.smooth([a.0, b.0, d.0], [a.1, b.1, d.1], c, 0.0); self.smooth([a.0, d.0, e.0], [a.1, d.1, e.1], c, 0.0); }
            if tip > 0.2 { let ni = [-r[2].1; 3]; let c = dark(col, 0.25); self.smooth([r[4].0, r[0].0, q[0].0], ni, c, 0.0); self.smooth([r[4].0, q[0].0, q[4].0], ni, c, 0.0); } }
    }
}
// ------------------------------------------------------------------ khuôn mặt
const PF: [[f32; 4]; 10] = [[-0.139, 0.004, 0.004, 0.045], [-0.134, 0.030, 0.034, 0.042], [-0.116, 0.054, 0.061, 0.036], [-0.085, 0.077, 0.087, 0.023], [-0.045, 0.095, 0.108, 0.010], [0.000, 0.106, 0.120, 0.0], [0.045, 0.1015, 0.1148, 0.0], [0.090, 0.0805, 0.0910, 0.0], [0.122, 0.0475, 0.0536, 0.0], [0.137, 0.004, 0.004, 0.0]];
const PM: [[f32; 4]; 10] = [[-0.147, 0.004, 0.004, 0.040], [-0.142, 0.040, 0.036, 0.038], [-0.122, 0.069, 0.065, 0.031], [-0.085, 0.091, 0.094, 0.018], [-0.040, 0.106, 0.116, 0.006], [0.005, 0.113, 0.125, 0.0], [0.050, 0.1060, 0.1172, 0.0], [0.095, 0.0834, 0.0921, 0.0], [0.128, 0.0460, 0.0508, 0.0], [0.142, 0.004, 0.004, 0.0]];
fn prof(p: &[[f32; 4]; 10], y: f32) -> Vec3 {
    let mut i = 0; while i < 8 && y > p[i + 1][0] { i += 1; }
    let (a, b, c, d) = (p[i.saturating_sub(1)], p[i], p[i + 1], p[(i + 2).min(9)]); let t = ((y - b[0]) / (c[0] - b[0])).clamp(0.0, 1.0); let mut r = Vec3::ZERO;
    for k in 0..3 { r[k] = if i == 0 || i == 8 { let u = if i == 0 { (1.0 - (1.0 - t) * (1.0 - t)).sqrt() } else { 1.0 - (1.0 - t * t).max(0.0).sqrt() }; b[k + 1] + (c[k + 1] - b[k + 1]) * if k < 2 { u } else { t } }
        else { let h = c[0] - b[0]; let m0 = (c[k + 1] - a[k + 1]) / (c[0] - a[0]) * h; let m1 = (d[k + 1] - b[k + 1]) / (d[0] - b[0]) * h; let (t2, t3) = (t * t, t * t * t); b[k + 1] * (2.0 * t3 - 3.0 * t2 + 1.0) + m0 * (t3 - 2.0 * t2 + t) + c[k + 1] * (3.0 * t2 - 2.0 * t3) + m1 * (t3 - t2) }; }
    r
}
fn g(d: f32, s: f32) -> f32 { (-d * d / (s * s)).exp() }
fn ss(a: f32, b: f32, x: f32) -> f32 { let t = ((x - a) / (b - a)).clamp(0.0, 1.0); t * t * (3.0 - 2.0 * t) }
fn bump(x: f32, y: f32, fe: bool, old: bool, v: usize, smile: bool) -> Vec4 {
    let ax = x.abs(); let nose = [1.0, 1.18, 0.86, 1.08][v] * if fe { 0.85 } else { 1.12 }; let mut d = 0.0;
    d -= 0.0075 * g(ax - 0.044, 0.027) * g(y + 0.002, 0.019); d += if fe { 0.0008 } else { 0.0022 } * g(ax - 0.036, 0.030) * g(y - 0.030, 0.012);
    d += 0.0050 * nose * g(x, 0.0095) * ss(0.026, -0.012, y) * ss(-0.046, -0.034, y); d += 0.0125 * nose * g(x, 0.0115) * g(y + 0.0345, 0.0105); d += 0.0042 * nose * g(ax - 0.0115, 0.0066) * g(y + 0.0375, 0.0072); d -= 0.0018 * g(ax - 0.0065, 0.0040) * g(y + 0.0470, 0.0035);
    d += 0.0052 * [1.0, 0.7, 1.35, 0.9][v] * g(ax - 0.055, 0.024) * g(y + 0.040, 0.019);
    let mw = if fe { 0.0225 } else { 0.0255 } + if smile { 0.0055 } else { 0.0 }; let curl = if smile { 0.0100 } else { 0.0050 }; let q = (x / mw) * (x / mw); let ym = -0.0725 + curl * q; let w = (1.0 - q).max(0.0); let dy = y - ym;
    let full = if fe { 0.92 } else { 0.66 } * [1.0, 0.9, 1.15, 1.0][v] * if old { 0.8 } else { 1.0 };
    d += 0.0026 * w.sqrt() * full * g(dy - 0.0038, 0.0036) + 0.0040 * w.sqrt() * full * g(dy + 0.0060, 0.0050); d -= 0.0034 * ss(0.0, 0.25, w) * g(dy, 0.0017); d -= 0.0010 * g(ax - mw - 0.001, 0.005) * g(y - (-0.0725 + curl), 0.006);
    d -= 0.0009 * g(x, 0.0035) * g(y + 0.0580, 0.006); d -= 0.0040 * g(x, 0.026) * g(y + 0.0920, 0.0075); d += if fe { 0.0045 } else { 0.0060 } * g(x, 0.021) * g(y + 0.1150, 0.0130);
    let t = ((y + 0.074) / 0.034).clamp(0.0, 1.0); let lx = 0.0385 + (0.0190 - 0.0385) * t; let nl = g(ax - lx, 0.0042) * ss(-0.088, -0.070, y) * ss(-0.030, -0.042, y);
    d -= nl * if old { 0.0020 } else if smile { 0.0007 } else { 0.0002 }; let mut sh = nl * if old { 0.30 } else if smile { 0.08 } else { 0.02 };
    if old { for yy in [0.055, 0.066, 0.077] { let l = g(y - yy - 0.003 * (x * 60.0 + yy * 90.0).sin(), 0.0022) * ss(0.075, 0.045, ax); d -= 0.0007 * l; sh += l * 0.17; } let bag = g(ax - 0.044, 0.018) * g(y + 0.0205, 0.0035); d -= 0.0016 * bag; sh += bag * 0.20; }
    let lip = ss(0.0, 0.12, w) * ss(0.0100, 0.0082, dy / full + 0.0012 * g(x, 0.004)) * ss(-0.0135, -0.0112, dy / full);
    sh += lip * g(dy, 0.0015) * 0.70 + 0.45 * g(ax - 0.0065, 0.0036) * g(y + 0.0455, 0.0026) + 0.10 * g(ax - 0.044, 0.026) * g(y - 0.014, 0.012);
    let bl = g(ax - 0.058, 0.021) * g(y + 0.038, 0.017) + 0.55 * g(x, 0.012) * g(y + 0.034, 0.010);
    vec4(d, lip, bl, sh.clamp(0.0, 1.0))
}
fn face(fe: bool, old: bool, v: i64, smile: bool) -> Rc<Vec<(Vec3, Vec3, Vec4)>> {
    if let Some(t) = KHO.with(|k| k.borrow().face.get(&(fe, old, v, smile)).cloned()) { return t; }
    let p = if fe { &PF } else { &PM }; let (y0, y1) = (p[0][0], p[9][0]); let l = |a: f32, b: f32, t: f32| a + (b - a) * t; let mut ys = vec![];
    for j in 0..7 { ys.push(l(y0, -0.104, (j as f32 / 7.0).powf(1.6))); } for j in 0..17 { ys.push(l(-0.104, -0.052, j as f32 / 17.0)); } for j in 0..14 { ys.push(l(-0.052, 0.030, j as f32 / 14.0)); } for j in 0..13 { ys.push(l(0.030, y1, 1.0 - (1.0 - j as f32 / 12.0).powf(1.5))); }
    let mut an = vec![]; for i in 0..11 { an.push(i as f32 * 0.029); } for i in 0..10 { an.push(0.319 + (i + 1) as f32 * 0.075); } for i in 0..9 { an.push(1.069 + (i + 1) as f32 * (PI - 1.069) / 9.0); }
    let mut full: Vec<f32> = an[1..].iter().rev().map(|a| -a).collect(); full.extend(&an); let wd = [1.0, 0.965, 1.05, 1.0][v as usize];
    let at = |a: f32, y: f32| { let r = prof(p, y); let jaw = 1.0 + (wd - 1.0) * ss(0.03, -0.05, y); let mut q = vec3(r.x * jaw * a.sin(), y, r.z + r.y * a.cos()); let mut m = Vec4::ZERO; if a.abs() < 1.35 { m = bump(q.x, y, fe, old, v as usize, smile) * ss(1.35, 1.0, a.abs()); q += vec3(a.sin() * 0.35, 0.0, a.cos() * 0.65 + 0.35).normalize() * m.x; } (q, m) };
    let c = full.len(); let mut pt = vec![];
    for &y in &ys { for &a in &full { let q = at(a, y); let e = 0.0012; let (ya, yb) = ((y - e).clamp(y0 + 1e-5, y1), (y + e).clamp(y0, y1 - 1e-5)); let dy = at(a, yb).0 - at(a, ya).0; let da = at(a + 0.012, y).0 - at(a - 0.012, y).0; let mut n = da.cross(dy).normalize_or_zero(); if n == Vec3::ZERO { n = vec3(0.0, y.signum(), 0.0); } if y <= y0 + 0.0005 { n = vec3(0.0, -1.0, 0.2).normalize(); } if y >= y1 - 0.0005 { n = Vec3::Y; } pt.push((q.0, n, q.1)); } }
    let mut o = vec![]; for j in 0..ys.len() - 1 { for i in 0..c - 1 { let a = j * c + i; for t in [a, a + c, a + 1, a + 1, a + c, a + c + 1] { o.push(pt[t]); } } }
    let o = Rc::new(o); KHO.with(|k| k.borrow_mut().face.insert((fe, old, v, smile), o.clone())); o
}
// ------------------------------------------------------------------ hình có sẵn của máy
pub fn prim(kind: &str, o: &Rc<Obj>) -> Tri {
    let mut m = vec![]; let w = Vec4::ONE; let mut p = Pen { m: &mut m, tag: 0.0, det: 1.0, khuon: false }; let f = |n: Sym| o.g(n).f32();
    match kind {
        "BoxMesh" => p.bx(&Affine3A::IDENTITY, o.v3(s!(size)), w, 0.0, true, true, Vec4::ZERO),
        "SphereMesh" => p.sq(&Affine3A::IDENTITY, vec3(f(s!(radius)), f(s!(height)) * 0.5, f(s!(radius))), 1.0, w, o.i(s!(radial_segments)), o.i(s!(rings)) + 1, 0.0),
        "CapsuleMesh" => { let r = f(s!(radius)); let h = f(s!(height)) * 0.5 - r; let seg = o.i(s!(radial_segments)); let rows: Vec<Vec<(Vec3, Vec3)>> = (0..=9).map(|j| { let up = j >= 5; let a = -PI * 0.5 + PI * (if up { j - 1 } else { j }) as f32 / 8.0; (0..=seg).map(|i| { let (s, c) = (TAU * i as f32 / seg as f32).sin_cos(); let n = vec3(a.cos() * c, a.sin(), a.cos() * s); (n * r + Vec3::Y * if up { h } else { -h }, n) }).collect() }).collect(); p.sheet(&rows, |_, _, _, _| w, 0.0); }
        "CylinderMesh" => { let (r0, r1, h) = (f(s!(bottom_radius)), f(s!(top_radius)), f(s!(height)) * 0.5); let seg = o.i(s!(radial_segments)); let sl = vec2(2.0 * h, r0 - r1).normalize_or_zero(); let rows: Vec<Vec<(Vec3, Vec3)>> = [(r0, -h), (r1, h)].iter().map(|q| (0..=seg).map(|i| { let (s, c) = (TAU * i as f32 / seg as f32).sin_cos(); (vec3(c * q.0, q.1, s * q.0), vec3(c * sl.x, sl.y, s * sl.x)) }).collect()).collect(); p.sheet(&rows, |_, _, _, _| w, 0.0);
            for k in 0..seg as usize { let (a, b) = (rows[1][k].0, rows[1][k + 1].0); p.smooth([vec3(0., h, 0.), a, b], [Vec3::Y; 3], w, 0.0); let (a, b) = (rows[0][k].0, rows[0][k + 1].0); p.smooth([vec3(0., -h, 0.), a, b], [-Vec3::Y; 3], w, 0.0); } }
        "QuadMesh" => { let h = o.v2(s!(size)) * 0.5; let q = [vec3(-h.x, -h.y, 0.), vec3(h.x, -h.y, 0.), vec3(h.x, h.y, 0.), vec3(-h.x, h.y, 0.)]; let u = [vec2(0., 1.), vec2(1., 1.), vec2(1., 0.), vec2(0., 0.)]; for i in [0, 2, 1, 0, 3, 2] { p.m.push(Pt { p: q[i], n: Vec3::Z, c: w, u: u[i] }); } }
        _ => {}
    }
    Tri { v: m, up: 0 }
}
fn pts(v: &V) -> Vec<Vec3> { v.list().iter().map(|x| x.v3()).collect() }
/// các lệnh dựng lưới mà kịch bản gọi: tham số đầu là chính cái MeshKit
pub fn mesh_sys(n: &str, a: &[V]) -> Result<V, String> {
    match n { "kit" => return Ok(put(Tri::default())), "copy" => { let m = with(&a[0], |m| Tri { v: m.v.clone(), up: 0 }).unwrap_or_default(); return Ok(put(m)); } "size" => return Ok(V::I(with(&a[0], |m| m.v.len()).unwrap_or(0) as i64)),
        "prim" => return Ok(put(prim(&a[0].str(), a[1].obj().ok_or("prim")?))),
        "aabb" => { let (mut l, mut h) = (Vec3::MAX, Vec3::MIN); with(&a[0], |m| for q in &m.v { l = l.min(q.p); h = h.max(q.p); }); return Ok(V::arr(vec![l.into(), h.into()])); } _ => {} }
    let o = a[0].obj().ok_or("thiếu MeshKit")?; let k = o.g(s!(_k)); let i = id(&k).ok_or("MeshKit chưa có lưới")?;
    let f = |i: usize| a[i].f32(); let it = |i: usize| a[i].int(); let c = |i: usize| a[i].col(); let x = |i: usize| a[i].xf(); let v = |i: usize| a[i].v3();
    if n == "add" { let src = with(&a[1], |m| m.v.clone()).unwrap_or_default(); let x = x(2); with(&k, |m| m.v.extend(src.iter().map(|q| Pt { p: x.transform_point3(q.p), n: x.transform_vector3(q.n), ..*q }))); return Ok(V::Nil); }
    let mut m = KHO.with(|k| std::mem::take(&mut k.borrow_mut().t[i].as_mut().unwrap().1));
    let mut p = Pen { m: &mut m.v, tag: o.g(s!(tag)).f32(), det: o.g(s!(detail)).f32(), khuon: o.b(s!(khuon)) };
    match n {
        "tri" => p.tri(v(1), v(2), v(3), c(4), f(5)), "quad" => p.quad(v(1), v(2), v(3), v(4), c(5), f(6)), "smooth" => p.smooth([v(1), v(2), v(3)], [v(4), v(5), v(6)], c(7), f(8)),
        "box" => p.bx(&x(1), v(2), c(3), f(4), a[5].truth(), a[6].truth(), c(7)), "sq" => p.sq(&x(1), v(2), f(3), c(4), it(5), it(6), f(7)), "limb" => p.limb(&x(1), v(2), v(3), f(4), f(5), c(6), it(7)),
        "tube" => p.tube(&x(1), &pts(&a[2]), &a[3].list().iter().map(|r| r.f32()).collect::<Vec<_>>(), c(4), it(5) as usize, it(6) as usize, a[7].truth()),
        "loft" => p.loft(&x(1), &a[2].list().iter().map(|r| r.list().iter().map(|q| q.f32()).collect()).collect::<Vec<_>>(), c(3), it(4), f(5), f(6), a[7].truth()),
        "wheel" => p.wheel(&x(1), v(2), f(3), f(4), c(5), it(6), c(7)), "cylinder" => p.cyl(v(1), f(2), f(3), c(4), it(5), f(6)),
        "cone" => { let (b, r, h, s) = (v(1), f(2), f(3), it(5)); for k in 0..s { let q = |k: i64| { let (s, c) = (TAU * k as f32 / s as f32).sin_cos(); b + vec3(c * r, 0.0, s * r) }; p.tri(q(k + 1), q(k), b + Vec3::Y * h, c(4), 0.0); } }
        "ribbon" => p.ribbon(&x(1), &pts(&a[2]), f(3), f(4), c(5), f(6), a[7].truth()),
        "bun" => { let (hd, knot) = (x(1), v(3)); let mut t = vec![]; { let mut q = Pen { m: &mut t, tag: 0.0, det: 1.0, khuon: false }; q.ribbon(&Affine3A::IDENTITY, &pts(&a[2]), 0.0110, 0.0085, c(4), 0.5, false); } for z in t.chunks(3) { let n = |q: &Pt| hd.transform_vector3(q.p - knot + vec3(0.0, 0.0, 0.012)).normalize_or_zero(); p.smooth([hd.transform_point3(z[0].p), hd.transform_point3(z[1].p), hd.transform_point3(z[2].p)], [n(&z[0]), n(&z[1]), n(&z[2])], z[0].c, 0.0); } }
        "cap" => { let (x, r, w) = (x(1), v(2), a[3].list()); let col = c(4); let (seg, rings) = (it(5) as usize, it(6) as usize); let ni = nim(&x);
            let rows: Vec<Vec<_>> = (0..=rings).map(|j| (0..=seg).map(|i| { let an = TAU * i as f32 / seg as f32 - PI; let f = w[i].f32() * j as f32 / rings as f32; let d = vec3(f.sin() * an.sin(), f.cos(), f.sin() * an.cos()); (x.transform_point3(d * r * if j < rings { 1.0 } else { 0.93 }), (ni * (d / r)).normalize_or_zero()) }).collect()).collect(); p.sheet(&rows, |_, _, _, _| col, 0.0); }
        "face" => { let hd = x(1); let nb = ortho(hd.matrix3); let (sk, red, lip, dk) = (c(5), c(6), c(7), c(8)); let old = a[3].truth(); for q in face(a[2].truth(), old, it(4), a[9].truth()).iter() { let m = q.2; p.m.push(Pt { p: hd.transform_point3(q.0), n: nb * q.1, c: sk.lerp(red, m.z.clamp(0.0, 1.0) * if old { 0.4 } else { 1.0 }).lerp(lip, m.y).lerp(dk, m.w), u: vec2(1.0, 0.0) }); } }
        "push" => p.m.push(Pt { p: v(1), n: v(2), c: c(3), u: a[4].v2() }),
        _ => return Err(format!("chưa có Sys.m_{n}")),
    }
    KHO.with(|k| k.borrow_mut().t[i].as_mut().unwrap().1 = m); Ok(V::Nil)
}
