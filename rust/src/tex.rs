//! Ảnh bề mặt sinh bằng code: tường vữa cũ, nhựa đường, gạch vỉa hè, ngói, gỗ, cửa cuốn, tán lá…
//! Mỗi lớp: màu nhân (xấp xỉ sáng trung bình 0.8) và độ cao để tính mặt nổi.
use crate::kit::Rng;
use glam::*;

pub const N: usize = 512;
pub const LAYERS: usize = 16;

pub struct Noise { g: Vec<f32> }
impl Noise {
    pub fn new(s: u64) -> Noise { let mut r = Rng::new(s); Noise { g: (0..4096).map(|_| r.f()).collect() } }
    fn h(&self, x: i32, y: i32, p: i32, o: usize) -> f32 { let (x, y) = (x.rem_euclid(p) as usize, y.rem_euclid(p) as usize); self.g[(x * 73 + y * 1151 + o * 397 + (x * y) % 61 * 7) & 4095] }
    /// nhiễu trơn lặp liền mép, p ô mỗi cạnh
    pub fn v(&self, u: f32, v: f32, px: i32, o: usize) -> f32 {
        let (x, y) = (u * px as f32, v * px as f32);
        let (ix, iy) = (x.floor() as i32, y.floor() as i32);
        let s = |t: f32| t * t * (3.0 - 2.0 * t);
        let (fx, fy) = (s(x - ix as f32), s(y - iy as f32));
        let l = |a: f32, b: f32, t: f32| a + (b - a) * t;
        l(l(self.h(ix, iy, px, o), self.h(ix + 1, iy, px, o), fx), l(self.h(ix, iy + 1, px, o), self.h(ix + 1, iy + 1, px, o), fx), fy)
    }
    pub fn fbm(&self, u: f32, v: f32, p: i32, oct: usize, o: usize) -> f32 {
        let (mut a, mut s, mut t, mut q) = (0.5, 0.0, 0.0, p);
        for k in 0..oct { s += a * self.v(u, v, q, o + k * 5); t += a; a *= 0.55; q *= 2; }
        s / t
    }
    /// khoảng cách tới điểm gần nhất và gần nhì (vết nứt, sỏi)
    pub fn cell(&self, u: f32, v: f32, p: i32, o: usize) -> (f32, f32, f32) {
        let (x, y) = (u * p as f32, v * p as f32);
        let (ix, iy) = (x.floor() as i32, y.floor() as i32);
        let (mut a, mut b, mut id) = (9f32, 9f32, 0.0);
        for j in -1..=1 { for i in -1..=1 {
            let (cx, cy) = (ix + i, iy + j);
            let d = vec2(cx as f32 + self.h(cx, cy, p, o) - x, cy as f32 + self.h(cx, cy, p, o + 9) - y).length();
            if d < a { b = a; a = d; id = self.h(cx, cy, p, o + 17); } else if d < b { b = d; }
        } }
        (a, b, id)
    }
}
fn st(a: f32, b: f32, x: f32) -> f32 { let t = ((x - a) / (b - a)).clamp(0.0, 1.0); t * t * (3.0 - 2.0 * t) }
fn mx(a: Vec3, b: Vec3, t: f32) -> Vec3 { a + (b - a) * t }

/// (màu tuyến tính theo mắt 0..1, độ cao, alpha)
fn sample(z: &Noise, l: usize, u: f32, v: f32) -> (Vec3, f32, f32) {
    let g = |x: f32| Vec3::splat(x);
    match l {
        0 => (g(1.0), 0.5, 1.0),
        1 => { // vữa quét vôi: loang, ố, mảng bong
            let big = z.fbm(u, v, 3, 4, 1);
            let fine = z.fbm(u, v, 48, 3, 2);
            let run = z.fbm(u, v * 0.25, 22, 3, 3);
            let mut c = g(0.90 + (big - 0.5) * 0.20 + (fine - 0.5) * 0.10);
            c *= mx(g(1.0), vec3(0.84, 0.80, 0.72), st(0.56, 0.78, run) * 0.55);
            let peel = st(0.700, 0.715, z.fbm(u, v, 5, 5, 4) + (fine - 0.5) * 0.06);
            c = mx(c, vec3(0.70, 0.66, 0.60) * (0.9 + fine * 0.2), peel * 0.75);
            let (a, b, _) = z.cell(u + (big - 0.5) * 0.06, v + (fine - 0.5) * 0.02, 5, 6);
            let crack = (1.0 - st(0.0, 0.018, b - a)) * st(0.5, 0.62, z.fbm(u, v, 4, 2, 7));
            (c * (1.0 - crack * 0.35), 0.5 + (fine - 0.5) * 0.35 + (big - 0.5) * 0.2 - peel * 0.25 - crack * 0.3, 1.0)
        }
        2 => { // nhựa đường: hạt đá, vết vá, nứt chân chim
            let (a, b, id) = z.cell(u, v, 110, 1);
            let grain = st(0.0, 0.5, b - a);
            let big = z.fbm(u, v, 4, 4, 2);
            let mut c = g(0.66 + (id - 0.5) * 0.34 * grain + (big - 0.5) * 0.22);
            let w = z.fbm(u, v, 9, 3, 3) - 0.5;
            let (p, q, _) = z.cell(u + w * 0.05, v + w * 0.04, 4, 4);
            let crack = (1.0 - st(0.004, 0.022, q - p)) * st(0.50, 0.66, z.fbm(u, v, 3, 3, 5));
            c *= 1.0 - crack * 0.5;
            (c * vec3(1.0, 0.985, 0.96), 0.45 + grain * 0.28 * (0.5 + id) - crack * 0.4, 1.0)
        }
        3 => { // gạch vỉa hè 4×4 viên mỗi ảnh, có viên sứt
            let (x, y) = (u * 4.0, v * 4.0);
            let (ix, iy) = (x.floor(), y.floor());
            let (fx, fy) = (x - ix, y - iy);
            let e = fx.min(1.0 - fx).min(fy.min(1.0 - fy));
            let id = z.h(ix as i32, iy as i32, 4, 3);
            let groove = 1.0 - st(0.012, 0.030, e);
            // hoa văn nổi: bốn ô con vát
            let (sx, sy) = ((fx * 2.0).fract() - 0.5, (fy * 2.0).fract() - 0.5);
            let pat = st(0.36, 0.42, sx.abs().max(sy.abs()));
            let f = z.fbm(u, v, 40, 3, 4);
            let big = z.fbm(u, v, 3, 3, 5);
            let c = 0.86 + (id - 0.5) * 0.16 + (f - 0.5) * 0.14 + (big - 0.5) * 0.16 - pat * 0.07 - groove * 0.36;
            (g(c) * mx(g(1.0), vec3(0.93, 0.90, 0.84), big), 0.62 + (f - 0.5) * 0.1 - pat * 0.10 - groove * 0.45 + (id - 0.5) * 0.08, 1.0)
        }
        4 => { // gạch xây
            let (x, mut y) = (u * 4.0, v * 12.0);
            let r = y.floor(); y -= r;
            let x = x + if r as i32 % 2 == 0 { 0.0 } else { 0.5 };
            let id = z.h(x.floor() as i32 % 4, r as i32, 12, 2);
            let fx = x.fract();
            let e = (fx.min(1.0 - fx) * 3.0).min(y.min(1.0 - y));
            let j = 1.0 - st(0.05, 0.11, e);
            let f = z.fbm(u, v, 40, 3, 3);
            (mx(g(0.80 + (id - 0.5) * 0.34 + (f - 0.5) * 0.2), vec3(1.0, 1.02, 1.0) * 0.98, j * 0.8), 0.65 + (f - 0.5) * 0.15 - j * 0.4, 1.0)
        }
        5 => { // ngói ta: hàng vảy so le
            let (x, y) = (u * 10.0, v * 8.0);
            let r = y.floor();
            let x = x + if r as i32 % 2 == 0 { 0.0 } else { 0.5 };
            let (fx, fy) = (x.fract() - 0.5, y - r);
            let edge = fy - (0.70 + 0.28 * (1.0 - (fx * 2.0).powi(2)).max(0.0).sqrt());
            let id = z.h(x.floor() as i32 % 10, r as i32, 40, 1);
            let f = z.fbm(u, v, 14, 4, 2);
            let moss = st(0.58, 0.75, z.fbm(u, v, 5, 4, 6));
            let c = mx(g(0.84 + (id - 0.5) * 0.34 + (f - 0.5) * 0.25), vec3(0.42, 0.47, 0.36), moss * 0.6);
            let sh = if edge > 0.0 { 0.45 } else { 1.0 - st(0.36, 0.5, fx.abs()) * 0.3 };
            (c * sh * (0.75 + fy * 0.3), if edge > 0.0 { 0.15 } else { 0.35 + fy * 0.4 }, 1.0)
        }
        6 => { // gỗ, thớ dọc theo v
            let w = z.fbm(u, v * 0.2, 6, 3, 1);
            let ring = ((u * 9.0 + w * 3.0) * std::f32::consts::TAU).sin() * 0.5 + 0.5;
            let f = z.fbm(u, v * 0.06, 90, 2, 2);
            let c = 0.80 + ring * 0.10 + (f - 0.5) * 0.34;
            (mx(g(c), vec3(c * 1.03, c * 0.96, c * 0.86), 0.6), 0.5 + (f - 0.5) * 0.4 + ring * 0.06, 1.0)
        }
        7 => { // cửa cuốn: nan ngang
            let y = (v * 12.0).fract();
            let w = (y * std::f32::consts::PI).sin().max(0.0).sqrt();
            let f = z.fbm(u, v, 20, 4, 1);
            let rust = st(0.62, 0.78, z.fbm(u, v * 0.4, 9, 4, 5));
            (mx(g(0.56 + w * 0.38 + (f - 0.5) * 0.14), vec3(0.62, 0.44, 0.30), rust * 0.45), w * 0.8, 1.0)
        }
        8 => { let f = z.fbm(u, v, 5, 5, 1); let q = z.fbm(u, v, 70, 2, 3); let run = z.fbm(u, v * 0.2, 20, 3, 8); let (a, _, _) = z.cell(u, v, 30, 4); let pit = 1.0 - st(0.05, 0.12, a);
            (g(0.86 + (f - 0.5) * 0.3 + (q - 0.5) * 0.1 - pit * 0.12 - st(0.55, 0.8, run) * 0.18), 0.6 + (q - 0.5) * 0.25 - pit * 0.4, 1.0) }
        9 => { let f = z.fbm(u, v, 6, 5, 1); let q = z.fbm(u, v, 130, 2, 2); (mx(vec3(0.62, 0.74, 0.36), vec3(0.86, 0.80, 0.50), st(0.45, 0.7, f)) * (0.72 + q * 0.5), q, 1.0) }
        10 => { let w = z.fbm(u, v, 8, 3, 2); let f = z.fbm(u + w * 0.05, v * 0.25, 26, 4, 1); (mx(vec3(0.55, 0.47, 0.40), vec3(1.0, 0.95, 0.88), st(0.3, 0.7, f)), f, 1.0) }
        11 => { let (a, b) = ((u * 128.0 * 6.283).sin(), (v * 128.0 * 6.283).sin()); let f = z.fbm(u, v, 7, 3, 1); (g(0.92 + a * b * 0.05 + (f - 0.5) * 0.12), 0.5 + a * b * 0.2, 1.0) }
        12 => { // cửa chớp: hai cánh, lá chớp nghiêng
            let cx = (u * 2.0).fract();
            let frame = cx < 0.10 || cx > 0.90 || v.fract() < 0.05 || v.fract() > 0.95 || (v - 0.5).abs() < 0.03;
            let y = (v * 18.0).fract();
            let f = z.fbm(u, v * 0.3, 30, 3, 1);
            if frame { (g(0.98 + (f - 0.5) * 0.2), 0.9, 1.0) } else { (g(0.50 + y * 0.48 + (f - 0.5) * 0.16), 0.2 + y * 0.6, 1.0) }
        }
        13 => { // gạch men ốp mặt tiền
            let (x, y) = (u * 6.0, v * 6.0);
            let (fx, fy) = (x.fract(), y.fract());
            let e = fx.min(1.0 - fx).min(fy.min(1.0 - fy));
            let id = z.h(x as i32, y as i32, 6, 4);
            let j = 1.0 - st(0.015, 0.04, e);
            (g(0.95 + (id - 0.5) * 0.08 - j * 0.30), 0.7 - j * 0.5, 1.0)
        }
        15 => { // gạch bông trong nhà
            let (x, y) = (u * 2.0, v * 2.0);
            let (fx, fy) = ((x.fract() - 0.5).abs(), (y.fract() - 0.5).abs());
            let d = (fx * fx + fy * fy).sqrt();
            let star = (fy.atan2(fx) * 4.0).cos() * 0.06;
            let c = if d < 0.14 + star { vec3(0.72, 0.36, 0.24) } else if d < 0.30 { vec3(0.93, 0.87, 0.74) } else if d < 0.36 { vec3(0.38, 0.46, 0.42) } else if d > 0.60 { vec3(0.72, 0.36, 0.24) } else { vec3(0.90, 0.84, 0.70) };
            let e = 0.5 - fx.max(fy);
            (c * if e < 0.012 { 0.6 } else { 1.0 } * (0.94 + z.fbm(u, v, 9, 3, 1) * 0.12), 0.6, 1.0)
        }
        _ => (g(0.9), 0.5, 1.0),
    }
}
/// chùm lá: nhiều lá nhỏ hai mảng sáng tối, nền trong suốt
fn leaves() -> Vec<u8> {
    let mut o = vec![0f32; N * N * 4];
    for p in o.chunks_exact_mut(4) { p[0] = 0.55; p[1] = 0.62; p[2] = 0.35; }
    let mut r = Rng::new(77);
    for k in 0..620 {
        let t = k as f32 / 620.0;
        let (a, d) = (r.f() * 6.283, r.f().powf(0.62) * 0.44);
        let c = vec2(0.5 + a.cos() * d, 0.5 + a.sin() * d);
        let dir = a + r.r(-1.1, 1.1);
        let (len, w) = (r.r(0.030, 0.052), r.r(0.011, 0.018));
        let (s, cs) = dir.sin_cos();
        let col = mx(vec3(0.42, 0.50, 0.24), vec3(0.98, 1.0, 0.62), (t * 0.75 + r.f() * 0.35).min(1.0)) * r.r(0.85, 1.1);
        let q = |v: f32| (v * N as f32) as i32;
        for y in q(c.y - len)..=q(c.y + len) { for x in q(c.x - len)..=q(c.x + len) {
            if x < 0 || y < 0 || x >= N as i32 || y >= N as i32 { continue; }
            let e = vec2((x as f32 + 0.5) / N as f32, (y as f32 + 0.5) / N as f32) - c;
            let (lx, ly) = (e.x * cs + e.y * s, -e.x * s + e.y * cs);
            let f = lx / len;
            if f.abs() > 1.0 { continue; }
            let hw = w * (1.0 - f * f) * (1.0 - f * 0.35);
            if ly.abs() > hw { continue; }
            let i = (y as usize * N + x as usize) * 4;
            let vein = if ly.abs() < 0.0012 { 1.12 } else { 1.0 };
            let c = col * (0.86 + 0.22 * (ly / hw * 0.5 + 0.5)) * vein;
            o[i] = c.x; o[i + 1] = c.y; o[i + 2] = c.z; o[i + 3] = 1.0;
        } }
    }
    o.iter().map(|x| (x.clamp(0.0, 1.0) * 255.0) as u8).collect()
}

/// (màu + alpha, pháp tuyến + độ cao) của một lớp
pub fn layer(l: usize) -> (Vec<u8>, Vec<u8>) {
    if l == 14 { return (leaves(), [128u8, 128, 255, 128].repeat(N * N)); }
    let z = Noise::new(l as u64 * 31 + 5);
    let mut c = vec![255u8; N * N * 4];
    let mut h = vec![0f32; N * N];
    for y in 0..N { for x in 0..N {
        let (q, k, a) = sample(&z, l, (x as f32 + 0.5) / N as f32, (y as f32 + 0.5) / N as f32);
        let i = y * N + x;
        for j in 0..3 { c[i * 4 + j] = (q[j].clamp(0.0, 1.0) * 255.0) as u8; }
        c[i * 4 + 3] = (a * 255.0) as u8;
        h[i] = k;
    } }
    let mut n = vec![0u8; N * N * 4];
    let g = |x: usize, y: usize| h[(y % N) * N + x % N];
    for y in 0..N { for x in 0..N {
        let dx = g(x + 1, y) - g(x + N - 1, y);
        let dy = g(x, y + 1) - g(x, y + N - 1);
        let v = vec3(-dx * 3.2, dy * 3.2, 1.0).normalize();
        let i = (y * N + x) * 4;
        n[i] = (v.x * 127.0 + 128.0) as u8; n[i + 1] = (v.y * 127.0 + 128.0) as u8; n[i + 2] = (v.z * 127.0 + 128.0) as u8; n[i + 3] = (h[y * N + x].clamp(0.0, 1.0) * 255.0) as u8;
    } }
    (c, n)
}
