//! Lưới tam giác và bộ dựng khối. Mặt trước ngược chiều kim đồng hồ. Trục: X phải, Y lên, Z ra trước.
use glam::*;

#[repr(C)]
#[derive(Clone, Copy, Debug, bytemuck::Pod, bytemuck::Zeroable)]
pub struct V {
    pub pos: [f32; 3],
    pub nrm: [i8; 4],
    pub uv: [f32; 2],
    /// màu (sRGB) và độ thoáng (nhìn thấy bao nhiêu trời)
    pub col: [u8; 4],
    /// đèn đêm tính sẵn (căn bậc hai), a: tự phát sáng
    pub lit: [u8; 4],
    /// loại bề mặt, lớp ảnh, độ bóng, gió
    pub mat: [u8; 4],
}

/// Loại bề mặt, trùng với scene.frag
pub mod kind {
    pub const PLAIN: u8 = 0;
    pub const GLASS: u8 = 1;
    pub const PAINT: u8 = 2;
    pub const SKIN: u8 = 3;
    pub const CLOTH: u8 = 4;
    pub const HAIR: u8 = 5;
    pub const SIGN: u8 = 6;
    pub const LEAF: u8 = 7;
    pub const ROAD: u8 = 8;
    pub const WATER: u8 = 9;
    pub const LAMP: u8 = 10;
    pub const WINDOW: u8 = 11;
}
/// Lớp ảnh, trùng thứ tự trong tex.rs
pub mod lay {
    pub const NONE: u8 = 0;
    pub const PLASTER: u8 = 1;
    pub const ASPHALT: u8 = 2;
    pub const TILE: u8 = 3;
    pub const BRICK: u8 = 4;
    pub const ROOF: u8 = 5;
    pub const WOOD: u8 = 6;
    pub const SHUTTER: u8 = 7;
    pub const CONCRETE: u8 = 8;
    pub const GRASS: u8 = 9;
    pub const BARK: u8 = 10;
    pub const CLOTH: u8 = 11;
    pub const LOUVER: u8 = 12;
    pub const CERAMIC: u8 = 13;
    pub const LEAVES: u8 = 14;
    pub const FLOOR: u8 = 15;
}

#[derive(Default, Clone)]
pub struct Mesh { pub v: Vec<V>, pub i: Vec<u32> }

pub fn hex(c: u32) -> Vec3 { vec3((c >> 16 & 255) as f32, (c >> 8 & 255) as f32, (c & 255) as f32) / 255.0 }
pub fn b8(c: f32) -> u8 { (c.clamp(0.0, 1.0) * 255.0 + 0.5) as u8 }
pub fn n8(n: Vec3) -> [i8; 4] { [(n.x * 127.0) as i8, (n.y * 127.0) as i8, (n.z * 127.0) as i8, 0] }

#[derive(Clone, Copy)]
pub struct Rng(pub u64);
impl Rng {
    pub fn new(s: u64) -> Rng { let mut r = Rng(s.wrapping_mul(0x9E3779B97F4A7C15) ^ 0x2545F4914F6CDD1D); r.u(); r.u(); r }
    pub fn u(&mut self) -> u64 { let mut x = self.0; x ^= x << 13; x ^= x >> 7; x ^= x << 17; self.0 = x; x.wrapping_mul(0x2545F4914F6CDD1D) >> 16 }
    pub fn f(&mut self) -> f32 { (self.u() & 0xFFFFFF) as f32 / 16777216.0 }
    pub fn r(&mut self, a: f32, b: f32) -> f32 { a + (b - a) * self.f() }
    pub fn n(&mut self, n: usize) -> usize { (self.u() % n.max(1) as u64) as usize }
    pub fn p(&mut self, p: f32) -> bool { self.f() < p }
    pub fn pick<T: Copy>(&mut self, a: &[T]) -> T { a[self.n(a.len())] }
}

/// Bộ dựng: mọi khối đi qua `xf`
pub struct Kit {
    pub m: Mesh,
    pub xf: Affine3A,
    pub kind: u8,
    pub layer: u8,
    /// số lần lặp ảnh mỗi mét
    pub rep: f32,
    pub gloss: f32,
    pub glow: f32,
    pub wind: f32,
}
impl Default for Kit { fn default() -> Kit { Kit { m: Mesh::default(), xf: Affine3A::IDENTITY, kind: 0, layer: 0, rep: 1.0, gloss: 0.0, glow: 0.0, wind: 0.0 } } }

impl Kit {
    pub fn new() -> Kit { Kit::default() }
    pub fn mat(&mut self, kind: u8, layer: u8, rep: f32) -> &mut Kit { self.kind = kind; self.layer = layer; self.rep = rep; self.gloss = 0.0; self.glow = 0.0; self.wind = 0.0; self }
    pub fn shine(&mut self, g: f32) -> &mut Kit { self.gloss = g; self }
    pub fn glow(&mut self, g: f32) -> &mut Kit { self.glow = g; self }
    pub fn at(&mut self, xf: Affine3A) -> &mut Kit { self.xf = xf; self }
    pub fn vert(&mut self, p: Vec3, n: Vec3, uv: Vec2, c: Vec3) -> u32 {
        let q = self.xf.transform_point3(p);
        let w = self.xf.transform_vector3(n).normalize_or_zero();
        self.m.v.push(V { pos: q.into(), nrm: n8(w), uv: uv.into(), col: [b8(c.x), b8(c.y), b8(c.z), 255], lit: [0, 0, 0, b8(self.glow)], mat: [self.kind, self.layer, b8(self.gloss), b8(self.wind)] });
        self.m.v.len() as u32 - 1
    }
    /// bốn góc ngược chiều kim đồng hồ khi nhìn từ mặt trước; ảnh lặp theo mét, u dọc cạnh ab
    pub fn quad(&mut self, a: Vec3, b: Vec3, c: Vec3, d: Vec3, col: Vec3) {
        let n = (b - a).cross(d - a).normalize_or_zero();
        let (w, h) = ((b - a).length() * self.rep, (d - a).length() * self.rep);
        self.quad_uv(a, b, c, d, n, [vec2(0.0, h), vec2(w, h), vec2(w, 0.0), vec2(0.0, 0.0)], col);
    }
    pub fn quad_uv(&mut self, a: Vec3, b: Vec3, c: Vec3, d: Vec3, n: Vec3, uv: [Vec2; 4], col: Vec3) {
        let i = self.vert(a, n, uv[0], col);
        self.vert(b, n, uv[1], col); self.vert(c, n, uv[2], col); self.vert(d, n, uv[3], col);
        self.m.i.extend([i, i + 1, i + 2, i, i + 2, i + 3]);
    }
    /// mặt chia ô để bắt được ánh sáng tính sẵn; `side` là cỡ ô lớn nhất
    pub fn grid(&mut self, a: Vec3, b: Vec3, c: Vec3, d: Vec3, side: f32, col: Vec3) {
        let n = (b - a).cross(d - a).normalize_or_zero();
        let (w, h) = ((b - a).length(), (d - a).length());
        let (nu, nv) = ((w / side).ceil().max(1.0) as u32, (h / side).ceil().max(1.0) as u32);
        let s = self.m.v.len() as u32;
        for j in 0..=nv { for i in 0..=nu {
            let (u, v) = (i as f32 / nu as f32, j as f32 / nv as f32);
            self.vert(a.lerp(b, u).lerp(d.lerp(c, u), v), n, vec2(u * w, (1.0 - v) * h) * self.rep, col);
        } }
        for j in 0..nv { for i in 0..nu { let k = s + j * (nu + 1) + i; self.m.i.extend([k, k + 1, k + nu + 2, k, k + nu + 2, k + nu + 1]); } }
    }
    /// hộp; `skip` các mặt không vẽ: x X y Y z Z
    pub fn bx(&mut self, c: Vec3, s: Vec3, col: Vec3, skip: &str) {
        let h = s * 0.5;
        let p = |x: f32, y: f32, z: f32| c + vec3(x, y, z) * h;
        if !skip.contains('Z') { self.quad(p(-1., -1., 1.), p(1., -1., 1.), p(1., 1., 1.), p(-1., 1., 1.), col); }
        if !skip.contains('z') { self.quad(p(1., -1., -1.), p(-1., -1., -1.), p(-1., 1., -1.), p(1., 1., -1.), col); }
        if !skip.contains('X') { self.quad(p(1., -1., 1.), p(1., -1., -1.), p(1., 1., -1.), p(1., 1., 1.), col); }
        if !skip.contains('x') { self.quad(p(-1., -1., -1.), p(-1., -1., 1.), p(-1., 1., 1.), p(-1., 1., -1.), col); }
        if !skip.contains('Y') { self.quad(p(-1., 1., 1.), p(1., 1., 1.), p(1., 1., -1.), p(-1., 1., -1.), col); }
        if !skip.contains('y') { self.quad(p(-1., -1., -1.), p(1., -1., -1.), p(1., -1., 1.), p(-1., -1., 1.), col); }
    }
    /// thanh tròn nối hai điểm
    pub fn rod(&mut self, a: Vec3, b: Vec3, r0: f32, r1: f32, seg: u32, col: Vec3) {
        let d = (b - a).normalize_or_zero();
        let u = if d.y.abs() > 0.95 { Vec3::X } else { Vec3::Y }.cross(d).normalize();
        let w = d.cross(u);
        let l = (b - a).length();
        let s = self.m.v.len() as u32;
        for k in 0..=seg {
            let (sn, cs) = (k as f32 / seg as f32 * std::f32::consts::TAU).sin_cos();
            let n = u * cs + w * sn;
            let q = k as f32 / seg as f32;
            let g = (r0 * 6.28 * self.rep).ceil().max(1.0);
            self.vert(a + n * r0, n, vec2(q * g, l * self.rep), col);
            self.vert(b + n * r1, n, vec2(q * g, 0.0), col);
        }
        for k in 0..seg { let i = s + k * 2; self.m.i.extend([i, i + 2, i + 3, i, i + 3, i + 1]); }
    }
    /// khối tiện quanh trục Y tại c: danh sách (y, bán kính)
    pub fn lathe(&mut self, c: Vec3, pr: &[(f32, f32)], seg: u32, col: Vec3) {
        let s = self.m.v.len() as u32;
        for (j, p) in pr.iter().enumerate() {
            let a = pr[j.saturating_sub(1)]; let b = pr[(j + 1).min(pr.len() - 1)];
            let t = vec2(b.0 - a.0, a.1 - b.1).normalize_or_zero();
            for k in 0..=seg {
                let (sn, cs) = (k as f32 / seg as f32 * std::f32::consts::TAU).sin_cos();
                self.vert(c + vec3(cs * p.1, p.0, sn * p.1), vec3(cs * t.x, t.y, sn * t.x), vec2(k as f32 / seg as f32 * (p.1 * 6.28).max(0.3), p.0) * self.rep, col);
            }
        }
        let w = seg + 1;
        for j in 0..pr.len() as u32 - 1 { for k in 0..seg { let i = s + j * w + k; self.m.i.extend([i, i + w, i + w + 1, i, i + w + 1, i + 1]); } }
    }
    pub fn ball(&mut self, c: Vec3, r: Vec3, seg: u32, col: Vec3) {
        let rings = (seg / 2).max(3);
        let s = self.m.v.len() as u32;
        for j in 0..=rings { for k in 0..=seg {
            let (sa, ca) = (std::f32::consts::PI * j as f32 / rings as f32 - std::f32::consts::FRAC_PI_2).sin_cos();
            let (sn, cs) = (k as f32 / seg as f32 * std::f32::consts::TAU).sin_cos();
            let d = vec3(cs * ca, sa, sn * ca);
            self.vert(c + d * r, (d / r).normalize(), vec2(k as f32, j as f32) * 0.2, col);
        } }
        let w = seg + 1;
        for j in 0..rings { for k in 0..seg { let i = s + j * w + k; self.m.i.extend([i, i + w, i + w + 1, i, i + w + 1, i + 1]); } }
    }
    /// chép một lưới có sẵn vào, đổi màu nếu cần
    pub fn add(&mut self, m: &Mesh, xf: Affine3A, tint: Vec3) {
        let s = self.m.v.len() as u32;
        let x = self.xf * xf;
        for v in &m.v {
            let mut o = *v;
            o.pos = x.transform_point3(Vec3::from(v.pos)).into();
            o.nrm = n8(x.transform_vector3(vec3(v.nrm[0] as f32, v.nrm[1] as f32, v.nrm[2] as f32)).normalize_or_zero());
            for k in 0..3 { o.col[k] = (v.col[k] as f32 * tint[k]).min(255.0) as u8; }
            self.m.v.push(o);
        }
        self.m.i.extend(m.i.iter().map(|i| i + s));
    }
}
pub fn at(p: Vec3, yaw: f32, s: f32) -> Affine3A { Affine3A::from_scale_rotation_translation(Vec3::splat(s), Quat::from_rotation_y(yaw), p) }

/// Các mẫu xuất từ bản Godot (tools/rust/xuat.gd)
/// đỉnh của bản cũ (loại bề mặt ghi trong uv) sang đỉnh của bản này
pub fn conv(p: Vec3, n: [i8; 4], c: [u8; 4], u: Vec2, leaf: bool, sign: bool) -> V {
    let (mut ux, uy) = (u.x, u.y); let mut uv = [ux, uy]; let mut glow = 0.0; let (mut kd, mut ly) = (kind::PLAIN, lay::NONE);
    if leaf { kd = kind::LEAF; ly = lay::LEAVES; } else if sign { kd = kind::SIGN; } else {
        if ux > 1.99 { ux -= 2.0; glow = uy; }
        uv = if n[1] as f32 / 127.0 > 0.7 { [p.x, p.z] } else if n[0].unsigned_abs() > 80 { [p.z, -p.y] } else { [p.x, -p.y] };
        match (ux * 10.0).round() as i32 { 2 => { ly = lay::PLASTER; uv = [uv[0] * 0.3, uv[1] * 0.3]; } 4 => kd = kind::GLASS, 6 => { ly = lay::SHUTTER; }
            10 => kd = kind::SKIN, 11 => { kd = kind::CLOTH; ly = lay::CLOTH; uv = [uv[0] * 1.6, uv[1] * 1.6]; } 12 => kd = kind::HAIR, 13 => kd = kind::GLASS, 14 => kd = kind::PAINT, _ => {} }
        if glow > 0.0 { kd = kind::LAMP; }
    }
    V { pos: p.into(), nrm: n, uv, col: [c[0], c[1], c[2], if kd == kind::CLOTH || kd == kind::HAIR || kd == kind::SKIN { c[3] } else { 255 }], lit: [0, 0, 0, b8(glow)], mat: [kd, ly, 0, if leaf { 90 } else { 0 }] }
}
pub fn load_models(b: &[u8]) -> std::collections::HashMap<String, Mesh> {
    let mut o = 0usize;
    let u = |o: &mut usize| { let v = u32::from_le_bytes(b[*o..*o + 4].try_into().unwrap()); *o += 4; v };
    let n = u(&mut o);
    let mut r = std::collections::HashMap::new();
    for _ in 0..n {
        let l = u(&mut o) as usize;
        let name = String::from_utf8_lossy(&b[o..o + l]).into_owned();
        o += l;
        let (nv, ni) = (u(&mut o) as usize, u(&mut o) as usize);
        let mut m = Mesh::default();
        let leaf = name.ends_with("_la");
        let sign = name.ends_with("_bien");
        for k in 0..nv {
            let q = &b[o + k * 28..o + k * 28 + 28];
            let f = |i: usize| f32::from_le_bytes(q[i..i + 4].try_into().unwrap());
            m.v.push(conv(vec3(f(0), f(4), f(8)), [q[12] as i8, q[13] as i8, q[14] as i8, 0], [q[16], q[17], q[18], q[19]], vec2(f(20), f(24)), leaf, sign));
        }
        o += nv * 28;
        for t in 0..ni / 3 { let g = |k: usize| u32::from_le_bytes(b[o + (t * 3 + k) * 4..o + (t * 3 + k) * 4 + 4].try_into().unwrap()); m.i.extend([g(0), g(2), g(1)]); }
        o += ni * 4;
        r.insert(name, m);
    }
    r
}

/// bản thưa cho lúc ở xa: gộp đỉnh theo ô lưới, bỏ tam giác dẹt
pub fn thin(m: &Mesh, cell: f32) -> Mesh {
    let mut o = Mesh::default();
    let mut h: std::collections::HashMap<([i32; 3], [u8; 4], [i8; 3], u8), (u32, Vec3, Vec3, f32)> = Default::default();
    let q = |v: &V| ([(v.pos[0] / cell).round() as i32, (v.pos[1] / cell).round() as i32, (v.pos[2] / cell).round() as i32], [v.col[0] / 24, v.col[1] / 24, v.col[2] / 24, 0], [(v.nrm[0] / 90), (v.nrm[1] / 90), (v.nrm[2] / 90)], v.mat[0]);
    let mut id = vec![0u32; m.v.len()];
    for (i, v) in m.v.iter().enumerate() {
        let e = h.entry(q(v)).or_insert_with(|| { o.v.push(*v); (o.v.len() as u32 - 1, Vec3::ZERO, Vec3::ZERO, 0.0) });
        e.1 += Vec3::from(v.pos); e.2 += vec3(v.nrm[0] as f32, v.nrm[1] as f32, v.nrm[2] as f32); e.3 += 1.0; id[i] = e.0;
    }
    for (k, p, n, c) in h.values() { let v = &mut o.v[*k as usize]; v.pos = (*p / *c).into(); v.nrm = n8(n.normalize_or_zero()); }
    let cellof = |i: u32| q(&m.v[i as usize]).0;
    let mut seen = std::collections::HashSet::new();
    for t in m.i.chunks_exact(3) {
        let (a, b, c) = (cellof(t[0]), cellof(t[1]), cellof(t[2]));
        if a == b || b == c || a == c { continue; }
        let (x, y, z) = (id[t[0] as usize], id[t[1] as usize], id[t[2] as usize]);
        if !seen.insert({ let mut k = [x, y, z]; k.sort(); k }) { continue; }
        o.i.extend([x, y, z]);
    }
    o
}
