//! Dựng từng đoạn phố. Mọi thứ nằm trong khung của đoạn: X dọc phố, Y lên, Z sang phải.
//! Độ thoáng và ánh đèn đêm được dò tia sẵn vào từng đỉnh bằng các hộp che đơn giản.
use crate::kit::*;
use crate::map::*;
use glam::*;

#[derive(Clone, Copy)]
pub struct Light { pub p: Vec3, pub n: Vec3, pub c: Vec3 }
#[derive(Clone, Copy)]
pub struct Bx { pub a: Vec3, pub b: Vec3 }
/// Vật dùng mẫu có sẵn, vẽ riêng khi ở gần
#[derive(Clone)]
pub struct Prop { pub model: String, pub xf: Affine3A, pub tint: Vec3, pub r: f32, pub far: f32 }
#[derive(Default)]
pub struct Cell { pub c: Vec3, pub r: f32, pub near: Mesh, pub det: Mesh, pub far: Mesh, pub tiny: Mesh, pub leaf: Mesh, pub props: Vec<Prop> }
#[derive(Default)]
pub struct Built { pub cells: Vec<Cell>, pub lights: Vec<Light>, pub lanterns: Vec<Vec3>, pub stalls: Vec<Vec3>, pub solids: Vec<(Vec3, f32)> }

pub const CELL_LEN: f32 = 34.0;
pub const KERB: f32 = 0.15;
const FL: f32 = 3.3;

struct Ctx { near: Kit, det: Kit, far: Kit, tiny: Kit, leaf: Kit, props: Vec<Prop>, occ: Vec<Bx>, lights: Vec<Light>, base: Affine3A, flip: bool }
impl Ctx {
    fn at(&mut self, x: Affine3A) { self.near.xf = x; self.det.xf = x; self.far.xf = x; self.tiny.xf = x; self.leaf.xf = x; self.base = x; }
    /// cùng một khối cho cả bản gần và bản xa
    fn both(&mut self, f: impl Fn(&mut Kit)) { f(&mut self.near); f(&mut self.far); }
    fn block(&mut self, a: Vec3, b: Vec3) {
        let (p, q) = (self.base.transform_point3(a), self.base.transform_point3(b));
        self.occ.push(Bx { a: p.min(q), b: p.max(q) });
    }
    fn light(&mut self, p: Vec3, n: Vec3, c: Vec3) { let l = Light { p: self.base.transform_point3(p), n: self.base.transform_vector3(n), c }; self.lights.push(l); }
    fn prop(&mut self, m: &str, p: Vec3, yaw: f32, s: f32, tint: Vec3, far: f32) { let xf = self.base * at(p, yaw, s); self.props.push(Prop { model: m.into(), xf, tint, r: 1.0 * s, far }); }
}

/// Chỗ vỉa hè của mỗi đoạn bắt đầu và kết thúc, và các góc phố
pub struct Corner { pub mesh: Mesh }
/// giao của hai đường p + d·t
fn cross2(p: Vec3, d: Vec3, q: Vec3, e: Vec3) -> Option<Vec3> {
    let c = d.x * e.z - d.z * e.x;
    if c.abs() < 0.12 { return None; }
    let w = q - p;
    Some(p + d * ((w.x * e.z - w.z * e.x) / c))
}
impl Map {
    /// các đoạn quanh nút, xếp theo góc
    fn around(&self, n: usize) -> Vec<(usize, Vec3)> {
        let mut v: Vec<(usize, Vec3)> = self.adj[n].iter().map(|e| (*e, if self.edges[*e].a == n { self.edges[*e].dir } else { -self.edges[*e].dir })).collect();
        v.sort_by(|a, b| a.1.z.atan2(a.1.x).total_cmp(&b.1.z.atan2(b.1.x)));
        v
    }
    /// góc phố giữa hai đoạn kề: (điểm trong cùng, mép vỉa đoạn 1, mép vỉa đoạn 2, giao mép vỉa)
    fn corner(&self, n: usize, a: (usize, Vec3), b: (usize, Vec3)) -> Option<(Vec3, Vec3, Vec3, Vec3)> {
        let o = self.nodes[n];
        let (ra, rb) = (a.1.cross(Vec3::Y), -b.1.cross(Vec3::Y));      // phía hướng về nhau: góc tăng dần theo Z
        let (ka, kb) = (WIDTH[self.edges[a.0].kind] * 0.5, WIDTH[self.edges[b.0].kind] * 0.5);
        let (ha, hb) = (self.half(a.0), self.half(b.0));
        let p = cross2(o + ra * ha, a.1, o + rb * hb, b.1)?;
        let q = cross2(o + ra * ka, a.1, o + rb * kb, b.1)?;
        let (sa, sb) = ((p - o).dot(a.1), (p - o).dot(b.1));
        if sa > 40.0 || sb > 40.0 || sa < -6.0 || sb < -6.0 { return None; }
        Some((p, o + a.1 * sa + ra * ka, o + b.1 * sb + rb * kb, q))
    }
    /// vỉa hè bên `side` của đoạn e bắt đầu cách nút n bao xa
    pub fn setback(&self, e: usize, n: usize, side: f32) -> f32 {
        let v = self.around(n);
        if v.len() < 2 { return 0.0; }
        let k = v.iter().position(|x| x.0 == e).unwrap();
        let from_a = self.edges[e].a == n;
        // bên phải theo chiều rời nút
        let right = (side > 0.0) == from_a;
        let c = if right { self.corner(n, v[k], v[(k + 1) % v.len()]) } else { self.corner(n, v[(k + v.len() - 1) % v.len()], v[k]) };
        match c { Some((p, ..)) => (p - self.nodes[n]).dot(v[k].1).max(0.0), None => 0.0 }
    }
    /// mặt giao lộ và các góc vỉa hè bo tròn
    pub fn node_mesh(&self, n: usize) -> Mesh {
        let mut k = Kit::new();
        let v = self.around(n);
        if v.is_empty() || v.iter().all(|e| self.edges[e.0].kind == BRIDGE) { return k.m; }
        let o = self.nodes[n];
        let grey = hex(0x84817c);
        // nhựa
        k.mat(kind::ROAD, lay::ASPHALT, 0.22);
        let r = self.node_r(n) * if v.len() > 1 { 1.9 } else { 1.0 };
        let c = k.vert(o + Vec3::Y * 0.004, Vec3::Y, vec2(o.x, o.z) * 0.22, grey);
        for i in 0..=20 { let (s, cs) = (i as f32 / 20.0 * 6.2832).sin_cos(); let p = o + vec3(cs * r, 0.004, s * r); k.vert(p, Vec3::Y, vec2(p.x, p.z) * 0.22, grey); }
        for i in 0..20 { k.m.i.extend([c, c + i + 2, c + i + 1]); }
        if v.len() < 2 { return k.m; }
        for i in 0..v.len() {
            let (a, b) = (v[i], v[(i + 1) % v.len()]);
            if self.edges[a.0].kind == BRIDGE || self.edges[b.0].kind == BRIDGE { continue; }
            let Some((p, ka, kb, q)) = self.corner(n, a, b) else { continue };
            let up = Vec3::Y * KERB;
            let arc: Vec<Vec3> = (0..=8).map(|j| { let t = j as f32 / 8.0; ka * (1.0 - t) * (1.0 - t) + q * 2.0 * t * (1.0 - t) + kb * t * t }).collect();
            k.mat(kind::PLAIN, lay::TILE, 0.5);
            let tile = hex(0xb09a8c);
            let c = k.vert(p + up, Vec3::Y, vec2(p.x, p.z) * 0.5, tile);
            for a in &arc { k.vert(*a + up, Vec3::Y, vec2(a.x, a.z) * 0.5, tile); }
            for j in 0..8 { k.m.i.extend([c, c + j + 2, c + j + 1]); }
            k.mat(kind::PLAIN, lay::CONCRETE, 0.5);
            for w in arc.windows(2) { k.quad(w[1], w[0], w[0] + up, w[1] + up, hex(0xb8b2a8)); }
        }
        k.m
    }
}

const WALLS: [(&str, &[u32]); 5] = [
    ("phoco", &[0xe0b45c, 0xd9a548, 0xe8cf9a, 0xc9c3a4, 0xdcb98a, 0xb9c4b0, 0xe6d6b8, 0xcf9a5a]),
    ("caugiay", &[0xe9e4da, 0xd5d9dc, 0xf0e8d8, 0xc6ccd0, 0xe2d2b4, 0xb7c3c9]),
    ("thanhxuan", &[0xe8dcc0, 0xd8c08c, 0xbfd0c4, 0xe6c4a8, 0xc4ccd6, 0xf0ead8]),
    ("tayho", &[0xf2ead6, 0xe8c88a, 0xd7dfd2, 0xf4efe6, 0xe0b9a0]),
    ("", &[0xe6d3a6, 0xdcc08a, 0xcfd6cc, 0xe9ddc8, 0xc9b79a, 0xd9c4b4]),
];
const SIGN_COLS: u32 = 4;
pub const SIGN_ROWS: u32 = 16;
pub fn sign_uv(i: usize) -> [Vec2; 4] {
    let (c, r) = (i as u32 % SIGN_COLS, i as u32 / SIGN_COLS % SIGN_ROWS);
    let (u0, v0) = (c as f32 / SIGN_COLS as f32, r as f32 / SIGN_ROWS as f32);
    let (w, h) = (1.0 / SIGN_COLS as f32, 1.0 / SIGN_ROWS as f32);
    let (e, f) = (0.001, 0.002);
    [vec2(u0 + e, v0 + h - f), vec2(u0 + w - e, v0 + h - f), vec2(u0 + w - e, v0 + f), vec2(u0 + e, v0 + f)]
}

/// Lá cờ đỏ sao vàng bay trên cán
fn flag(k: &mut Kit, p: Vec3, dir: Vec3, s: f32) {
    k.mat(kind::PLAIN, 0, 1.0);
    let tip = p + dir * 1.9 * s + Vec3::Y * 1.5 * s;
    k.rod(p, tip, 0.018, 0.014, 5, hex(0xc9b48a));
    let side = dir.cross(Vec3::Y).normalize();
    k.mat(kind::CLOTH, lay::CLOTH, 0.6); k.wind = 0.45;
    let (w, h) = (0.95 * s, 0.63 * s);
    let col = hex(0xd3201f);
    let q = |u: f32, v: f32| tip - Vec3::Y * v * h + side * u * w + dir * (u * 5.0).sin() * 0.07 - Vec3::Y * u * u * 0.18;
    for i in 0..6 { let (a, b) = (i as f32 / 6.0, (i + 1) as f32 / 6.0); k.quad(q(a, 1.0), q(b, 1.0), q(b, 0.0), q(a, 0.0), col); k.quad(q(b, 1.0), q(a, 1.0), q(a, 0.0), q(b, 0.0), col); }
    let gold = hex(0xffd21c);
    for f in [1.0f32, -1.0] {
        let c = q(0.5, 0.5) + dir * 0.012 * f;
        let pt = |i: i32| { let a = i as f32 * std::f32::consts::PI / 5.0; let r = if i % 2 == 0 { 0.20 } else { 0.080 } * s; q(0.5 + a.sin() * r / w, 0.5 - a.cos() * r / h) + dir * 0.012 * f };
        for i in 0..10 { let (a, b) = if f > 0.0 { (pt(i + 1), pt(i)) } else { (pt(i), pt(i + 1)) }; let n = (a - c).cross(b - c).normalize_or_zero(); let i = k.vert(c, n, Vec2::ZERO, gold); k.vert(a, n, Vec2::ZERO, gold); k.vert(b, n, Vec2::ZERO, gold); k.m.i.extend([i, i + 1, i + 2]); }
    }
}
/// đèn lồng tròn có khía
pub fn lantern(k: &mut Kit, p: Vec3, r: f32, c: Vec3) {
    k.mat(kind::LAMP, 0, 1.0).glow(0.85);
    k.lathe(p, &[(-0.62 * r, 0.42 * r), (-0.42 * r, 0.80 * r), (0.0, r), (0.42 * r, 0.80 * r), (0.62 * r, 0.42 * r)], 12, c);
    k.mat(kind::PLAIN, 0, 1.0);
    let g = hex(0xd8a531);
    k.lathe(p, &[(0.60 * r, 0.44 * r), (0.72 * r, 0.40 * r), (0.72 * r, 0.001)], 8, g);
    k.lathe(p, &[(-0.74 * r, 0.001), (-0.72 * r, 0.38 * r), (-0.60 * r, 0.44 * r)], 8, g);
    k.wind = 0.3;
    k.rod(p - Vec3::Y * r * 0.7, p - Vec3::Y * r * 1.7, 0.09 * r, 0.16 * r, 5, hex(0xd42a22));
    k.wind = 0.0;
    k.rod(p + Vec3::Y * r * 0.7, p + Vec3::Y * r * 1.2, 0.006, 0.006, 3, hex(0x33302c));
}

struct House { w: f32, d: f32, fl: usize, h: f32, wall: Vec3, trim: Vec3, shop: usize, sign: usize, vsign: Option<usize>, awn: usize, roof: usize, win: usize, nwin: usize, wood: Vec3, tile_front: bool, bal: Vec<u8>, seed: u64, hz: Vec3, old: bool, tet: usize, light: Vec3, on: bool }

fn plan(r: &mut Rng, w: f32, dist: &str, road: usize, nsign: usize) -> House {
    let old = dist == "phoco";
    let fl = match dist { "phoco" => 2 + r.n(3), "caugiay" => 4 + r.n(5), "thanhxuan" => 4 + r.n(4), "tayho" | "longbien" => 3 + r.n(3), "donganh" => 1 + r.n(3), _ => 3 + r.n(4) };
    let fl = if road == ALLEY { fl.saturating_sub(1).max(2) } else { fl };
    let pal = WALLS.iter().find(|p| p.0 == dist).unwrap_or(&WALLS[4]).1;
    let wall = hex(r.pick(pal)) * r.r(0.92, 1.03);
    let light = [vec3(1.0, 0.74, 0.44), vec3(1.0, 0.86, 0.66), vec3(0.86, 0.95, 1.0), vec3(1.0, 0.80, 0.55)][r.n(4)];
    House { w, d: r.r(10.0, 15.0), fl, h: fl as f32 * FL + 0.35, wall, trim: (wall * 0.35 + Vec3::splat(0.62)).min(Vec3::ONE), shop: if r.p(0.17) { 9 } else { r.n(6) }, sign: r.n(nsign), vsign: if fl >= 3 && r.p(0.26) { Some(r.n(nsign)) } else { None },
        awn: if r.p(0.62) { 1 + r.n(5) } else { 0 }, roof: if old && r.p(0.7) { 1 } else { [0, 0, 2, 3][r.n(4)] }, win: if old && r.p(0.75) { 1 } else { r.n(4) }, nwin: if w < 4.3 { 1 } else if w < 7.0 { 2 } else { 3 },
        wood: hex(r.pick(&[0x3f6b57, 0x4e7f73, 0x7b4a2c, 0x5b7d92, 0x6e5a3a, 0x8c3f2c])), tile_front: !old && r.p(0.22), bal: (0..fl).map(|_| if r.p(if old { 0.45 } else { 0.6 }) { 1 + r.n(3) as u8 } else { 0 }).collect(),
        seed: r.u(), hz: Vec3::ONE, old, tet: r.n(6), light, on: r.p(0.8) }
}

fn house(cx: &mut Ctx, h: &House, alley: bool) {
    let mut r = Rng::new(h.seed);
    let (w, hw) = (h.w - 0.03, (h.w - 0.03) * 0.5);
    let shop_h = 3.05;
    let dep = 3.4f32;      // chiều sâu gian hàng
    let sw = hw - 0.22;
    let wl = if h.tile_front { lay::CERAMIC } else { lay::PLASTER };
    let rep = if h.tile_front { 0.5 } else { 0.20 };
    let col = h.wall;
    // ---- hộp che: thân trên, hai vách và lưng gian hàng
    cx.block(vec3(-hw, shop_h, -h.d), vec3(hw, h.h, 0.0));
    cx.block(vec3(-hw, 0.0, -h.d), vec3(hw, shop_h, -dep));
    cx.block(vec3(-hw, 0.0, -dep), vec3(-sw, shop_h, 0.0));
    cx.block(vec3(sw, 0.0, -dep), vec3(hw, shop_h, 0.0));
    let (yb, yt) = (KERB, h.h);
    // tường bên, tường sau
    cx.both(|k| { k.mat(0, lay::PLASTER, 0.2);
        k.grid(vec3(hw, yb, 0.0), vec3(hw, yb, -h.d), vec3(hw, yt, -h.d), vec3(hw, yt, 0.0), 3.2, col * 0.93);
        k.grid(vec3(-hw, yb, -h.d), vec3(-hw, yb, 0.0), vec3(-hw, yt, 0.0), vec3(-hw, yt, -h.d), 3.2, col * 0.93);
        k.grid(vec3(hw, yb, -h.d), vec3(-hw, yb, -h.d), vec3(-hw, yt, -h.d), vec3(hw, yt, -h.d), 5.0, col * 0.88); });
    { let k = &mut cx.tiny; let t = |k: &mut Kit, a: Vec3, b: Vec3, c: Vec3, d: Vec3, q: Vec3| k.quad(a, b, c, d, q);
        k.mat(0, lay::PLASTER, 0.2);
        t(k, vec3(-hw, shop_h, 0.0), vec3(hw, shop_h, 0.0), vec3(hw, yt, 0.0), vec3(-hw, yt, 0.0), col);
        t(k, vec3(hw, yb, 0.0), vec3(hw, yb, -h.d), vec3(hw, yt, -h.d), vec3(hw, yt, 0.0), col * 0.93);
        t(k, vec3(-hw, yb, -h.d), vec3(-hw, yb, 0.0), vec3(-hw, yt, 0.0), vec3(-hw, yt, -h.d), col * 0.93);
        let top = match h.roof { 1 => hex(0xa8604a), 2 => hex(0x6f8a94), _ => hex(0x9a958c) }; let rs = if h.roof == 1 { h.d * 0.22 } else { 0.0 };
        t(k, vec3(-hw, yt, 0.3), vec3(hw, yt, 0.3), vec3(hw, yt + rs, -h.d * 0.5), vec3(-hw, yt + rs, -h.d * 0.5), top); t(k, vec3(-hw, yt + rs, -h.d * 0.5), vec3(hw, yt + rs, -h.d * 0.5), vec3(hw, yt, -h.d), vec3(-hw, yt, -h.d), top);
        k.mat(0, 0, 1.0); t(k, vec3(-hw, yb, -0.1), vec3(hw, yb, -0.1), vec3(hw, shop_h, -0.1), vec3(-hw, shop_h, -0.1), if h.shop == 9 { hex(0x7f8a8c) } else { h.light * vec3(0.55, 0.46, 0.38) });
        if h.awn > 0 && !alley { let c = hex([0x2f7a5c, 0x35639b, 0xb5402f, 0xc7892f, 0x7f8a86][h.awn - 1]); t(k, vec3(-hw, 2.6, 1.4), vec3(hw, 2.6, 1.4), vec3(hw, 3.05, 0.0), vec3(-hw, 3.05, 0.0), c); }
        for f in 1..h.fl { for i in 0..h.nwin { let x = -hw + w * (i as f32 + 0.5) / h.nwin as f32; let (y, q) = (f as f32 * FL, 0.6); let g = if (h.seed >> (f * 3 + i)) & 3 == 0 { 0.5 } else { 0.0 }; k.mat(kind::WINDOW, 0, 1.0).glow(g).shine(0.4); k.quad_uv(vec3(x - q, y + 0.7, 0.03), vec3(x + q, y + 0.7, 0.03), vec3(x + q, y + 2.5, 0.03), vec3(x - q, y + 2.5, 0.03), Vec3::Z, [vec2(0., 1.), vec2(1., 1.), vec2(1., 0.), vec2(0., 0.)], vec3(1.0, 0.84, 0.6)); } }
        k.mat(kind::SIGN, 0, 1.0).glow(0.9); k.quad_uv(vec3(-hw * 0.93, 3.2, 0.18), vec3(hw * 0.93, 3.2, 0.18), vec3(hw * 0.93, 3.95, 0.18), vec3(-hw * 0.93, 3.95, 0.18), Vec3::Z, sign_uv(h.sign), Vec3::ONE); }
    // ---- tầng trệt
    let jamb = if h.old { h.wood } else { h.trim };
    let kn = &mut cx.near;
    kn.mat(0, wl, rep);
    for s in [-1.0f32, 1.0] { let (a, b) = if s < 0.0 { (-hw, -sw) } else { (sw, hw) }; kn.grid(vec3(a, yb, 0.0), vec3(b, yb, 0.0), vec3(b, shop_h, 0.0), vec3(a, shop_h, 0.0), 0.8, jamb); }
    let closed = h.shop == 9;
    if closed {
        cx.block(vec3(-sw, 0.0, -0.3), vec3(sw, shop_h, -0.08));
        let c = hex([0x9aa0a4, 0x5f8290, 0x86957a, 0xb0885a][r.n(4)]);
        cx.both(|k| { k.mat(0, lay::SHUTTER, 0.42); k.grid(vec3(-sw, yb, -0.10), vec3(sw, yb, -0.10), vec3(sw, shop_h, -0.10), vec3(-sw, shop_h, -0.10), 0.8, c); });
        let k = &mut cx.near;
        k.mat(0, lay::CONCRETE, 0.5);
        k.quad(vec3(sw, yb, 0.0), vec3(sw, yb, -0.1), vec3(sw, shop_h, -0.1), vec3(sw, shop_h, 0.0), jamb * 0.8);
        k.quad(vec3(-sw, yb, -0.1), vec3(-sw, yb, 0.0), vec3(-sw, shop_h, 0.0), vec3(-sw, shop_h, -0.1), jamb * 0.8);
        // tờ giấy nghỉ Tết
        k.mat(kind::SIGN, 0, 1.0);
        k.quad_uv(vec3(-0.42, 1.45, -0.07), vec3(0.42, 1.45, -0.07), vec3(0.42, 1.68, -0.07), vec3(-0.42, 1.68, -0.07), Vec3::Z, sign_uv(62), Vec3::ONE);
    } else {
        let on = if h.on { 1.0 } else { 0.25 };
        cx.light(vec3(0.0, 2.55, -1.1), Vec3::ZERO, h.light * 2.6 * on);
        cx.light(vec3(0.0, 2.0, 0.1), Vec3::Z, h.light * 1.5 * on);
        shop(cx, h, &mut r, sw, dep, shop_h);
        // nhìn xa: một mặt sáng ấm
        let k = &mut cx.far;
        k.mat(kind::PLAIN, 0, 1.0).glow(0.0);
        let c = h.light * vec3(0.62, 0.52, 0.42);
        k.grid(vec3(-sw, yb, -0.9), vec3(sw, yb, -0.9), vec3(sw, shop_h, -0.9), vec3(-sw, shop_h, -0.9), 1.2, c);
        k.quad(vec3(-sw, yb + 0.02, 0.0), vec3(sw, yb + 0.02, 0.0), vec3(sw, yb + 0.02, -0.9), vec3(-sw, yb + 0.02, -0.9), c * 0.7);
        // cửa cuốn kéo lên còn thừa một đoạn, hộp cuốn
        let k = &mut cx.near;
        k.mat(0, lay::SHUTTER, 0.42);
        k.quad(vec3(-sw, shop_h - 0.32, -0.12), vec3(sw, shop_h - 0.32, -0.12), vec3(sw, shop_h, -0.12), vec3(-sw, shop_h, -0.12), hex(0x9a9ea2));
    }
    // bậc cửa
    cx.near.mat(0, lay::CONCRETE, 0.5);
    cx.near.bx(vec3(0.0, KERB + 0.05, 0.13), vec3(sw * 2.0, 0.10, 0.30), hex(0xa9a196), "yz");
    // ---- biển hiệu
    let nice = !alley || r.p(0.4);
    let sy = shop_h + 0.52;
    let sh = (w * 0.94 / 4.4).clamp(0.62, 0.95);
    if nice && !closed || r.p(0.4) {
        cx.block(vec3(-hw * 0.95, sy - sh * 0.5, 0.0), vec3(hw * 0.95, sy + sh * 0.5, 0.2));
        cx.both(|k| { k.mat(0, 0, 1.0); k.bx(vec3(0.0, sy, 0.09), vec3(w * 0.95, sh + 0.08, 0.16), hex(0x34322f), "z");
            k.mat(kind::SIGN, 0, 1.0).glow(0.9);
            let (a, y0, y1) = (w * 0.465, sy - sh * 0.5, sy + sh * 0.5);
            k.quad_uv(vec3(-a, y0, 0.176), vec3(a, y0, 0.176), vec3(a, y1, 0.176), vec3(-a, y1, 0.176), Vec3::Z, sign_uv(h.sign), Vec3::ONE); });
        if h.on { cx.light(vec3(0.0, sy, 0.5), Vec3::Z, sign_glow(h.sign) * 0.9); }
        // hai đèn rọi trên biển
        if r.p(0.4) { let k = &mut cx.det; k.mat(0, 0, 1.0); for s in [-0.5f32, 0.5] { let x = s * hw; k.rod(vec3(x, sy + sh * 0.5, 0.05), vec3(x, sy + sh * 0.5 + 0.2, 0.55), 0.012, 0.012, 4, hex(0x222222)); k.rod(vec3(x, sy + sh * 0.5 + 0.2, 0.52), vec3(x, sy + sh * 0.5 + 0.08, 0.62), 0.03, 0.06, 7, hex(0x2c2c2c)); } }
    }
    // ---- mái hiên bạt
    if h.awn > 0 && !alley {
        let c = hex([0x2f7a5c, 0x35639b, 0xb5402f, 0xc7892f, 0x7f8a86][h.awn - 1]);
        let (y0, y1, z1) = (shop_h + 0.02, shop_h - 0.48, r.r(1.25, 1.75));
        let a = hw * 0.98;
        cx.block(vec3(-a, y1, 0.0), vec3(a, y0, z1));
        let st = r.p(0.5);
        let n = (w / 0.42) as i32;
        cx.both(|k| { k.mat(kind::CLOTH, lay::CLOTH, 0.6);
            for i in 0..n { let (x0, x1) = (-a + 2.0 * a * i as f32 / n as f32, -a + 2.0 * a * (i + 1) as f32 / n as f32);
                let q = if st && i % 2 == 0 { hex(0xf2ece0) } else { c };
                let m = |x: f32, t: f32| vec3(x, y0 + (y1 - y0) * t - (t * 3.14).sin() * 0.05, z1 * t);
                for j in 0..3 { let (t0, t1) = (j as f32 / 3.0, (j + 1) as f32 / 3.0);
                    k.quad(m(x0, t1), m(x1, t1), m(x1, t0), m(x0, t0), q); k.quad(m(x1, t1), m(x0, t1), m(x0, t0), m(x1, t0), q * 0.8); }
                k.quad(vec3(x0, y1 - 0.2, z1), vec3(x1, y1 - 0.2, z1), vec3(x1, y1, z1), vec3(x0, y1, z1), q * 0.97); } });
        let k = &mut cx.near;
        k.mat(0, 0, 1.0);
        for s in [-1.0f32, 1.0] { k.rod(vec3(s * a, y0 - 0.75, 0.02), vec3(s * a, y1 + 0.01, z1 - 0.05), 0.014, 0.014, 4, hex(0x8b8f93)); }
    }
    // ---- các tầng trên
    let nw = h.nwin;
    let pitch = w / nw as f32;
    for f in 1..h.fl {
        let y = f as f32 * FL;
        let bal = h.bal[f];
        let door = bal > 0;
        let ww = (pitch * if nw == 1 { 0.62 } else { 0.56 }).min(1.7);
        let (wy0, wy1) = (if door { y + 0.12 } else { y + 0.95 }, y + 2.55);
        let rec = 0.16;
        // tường quanh cửa
        let zz = |cx: &mut Ctx, a: Vec3, b: Vec3| { cx.near.mat(0, wl, rep); cx.near.grid(vec3(a.x, a.y, 0.0), vec3(b.x, a.y, 0.0), vec3(b.x, b.y, 0.0), vec3(a.x, b.y, 0.0), 1.1, col); };
        let y2 = if f + 1 == h.fl { h.h } else { y + FL };
        zz(cx, vec3(-hw, wy1, 0.0), vec3(hw, y2, 0.0));
        zz(cx, vec3(-hw, if f == 1 { shop_h } else { y }, 0.0), vec3(hw, wy0, 0.0));
        for i in 0..=nw { let x0 = if i == 0 { -hw } else { -hw + pitch * (i as f32 - 0.5) + ww * 0.5 }; let x1 = if i == nw { hw } else { -hw + pitch * (i as f32 + 0.5) - ww * 0.5 }; zz(cx, vec3(x0, wy0, 0.0), vec3(x1, wy1, 0.0)); }
        cx.far.mat(0, wl, rep);
        cx.far.grid(vec3(-hw, if f == 1 { shop_h } else { y }, 0.0), vec3(hw, if f == 1 { shop_h } else { y }, 0.0), vec3(hw, y2, 0.0), vec3(-hw, y2, 0.0), 1.9, col);
        for i in 0..nw {
            let x = -hw + pitch * (i as f32 + 0.5);
            let lit = r.p(0.42);
            let (a, b) = (x - ww * 0.5, x + ww * 0.5);
            let shut = h.win == 1 && !lit && r.p(0.55);
            let tone = r.pick(&[vec3(1.0, 0.76, 0.46), vec3(1.0, 0.86, 0.62), vec3(0.88, 0.95, 1.0)]);
            let gl = if lit { r.r(0.35, 0.7) } else { 0.0 };
            let cur = r.f();
            let fr = if h.win == 1 { h.wood } else if h.win == 2 { hex(0x6a4630) } else { hex(0xe9e6df) };
            {
                let k = &mut cx.far;
                if shut { k.mat(0, lay::LOUVER, 1.0); k.quad_uv(vec3(a, wy0, 0.02), vec3(b, wy0, 0.02), vec3(b, wy1, 0.02), vec3(a, wy1, 0.02), Vec3::Z, [vec2(0., 1.), vec2(1., 1.), vec2(1., 0.), vec2(0., 0.)], h.wood); }
                else { k.mat(kind::WINDOW, 0, 1.0).glow(gl).shine(cur); k.quad_uv(vec3(a, wy0, 0.02), vec3(b, wy0, 0.02), vec3(b, wy1, 0.02), vec3(a, wy1, 0.02), Vec3::Z, [vec2(0., 1.), vec2(1., 1.), vec2(1., 0.), vec2(0., 0.)], tone); }
            }
            let k = &mut cx.near;
            // hèm cửa
            k.mat(0, lay::CONCRETE, 0.4);
            let e = h.trim * 0.92;
            k.quad(vec3(a, wy0, -rec), vec3(a, wy0, 0.0), vec3(a, wy1, 0.0), vec3(a, wy1, -rec), e * 0.9);
            k.quad(vec3(b, wy0, 0.0), vec3(b, wy0, -rec), vec3(b, wy1, -rec), vec3(b, wy1, 0.0), e * 0.9);
            k.quad(vec3(a, wy1, 0.0), vec3(b, wy1, 0.0), vec3(b, wy1, -rec), vec3(a, wy1, -rec), e * 0.6);
            k.quad(vec3(a, wy0, 0.0), vec3(b, wy0, 0.0), vec3(b, wy0, -rec), vec3(a, wy0, -rec), e);
            // gờ viền nổi, ô văng, bệ cửa
            k.bx(vec3(x, wy1 + 0.07, 0.03), vec3(ww + 0.26, 0.14, 0.07), h.trim, "zy");
            for s in [-1.0f32, 1.0] { k.bx(vec3(x + s * (ww * 0.5 + 0.06), (wy0 + wy1) * 0.5, 0.02), vec3(0.12, wy1 - wy0, 0.05), h.trim, "zyY"); }
            if !h.old { k.bx(vec3(x, wy1 + 0.24, 0.24), vec3(ww + 0.5, 0.07, 0.48), h.trim * 0.94, "z"); }
            if !door { k.bx(vec3(x, wy0 - 0.05, 0.08), vec3(ww + 0.3, 0.09, 0.20), h.trim, "z"); }
            if shut {
                k.mat(0, lay::LOUVER, 1.0);
                k.quad_uv(vec3(a, wy0, -0.05), vec3(b, wy0, -0.05), vec3(b, wy1, -0.05), vec3(a, wy1, -0.05), Vec3::Z, [vec2(0., 1.), vec2(1., 1.), vec2(1., 0.), vec2(0., 0.)], h.wood);
            } else {
                k.mat(kind::WINDOW, 0, 1.0).glow(gl).shine(cur);
                k.quad_uv(vec3(a, wy0, -rec + 0.01), vec3(b, wy0, -rec + 0.01), vec3(b, wy1, -rec + 0.01), vec3(a, wy1, -rec + 0.01), Vec3::Z, [vec2(0., 1.), vec2(1., 1.), vec2(1., 0.), vec2(0., 0.)], tone);
                k.mat(0, lay::WOOD, 1.0);
                let z = -rec + 0.035;
                let t = 0.055;
                for xx in [a + t * 0.5, x, b - t * 0.5] { k.bx(vec3(xx, (wy0 + wy1) * 0.5, z), vec3(t, wy1 - wy0, 0.05), fr, "zyY"); }
                for yy in [wy0 + t * 0.5, wy1 - 0.52, wy1 - t * 0.5] { k.bx(vec3(x, yy, z), vec3(ww, t, 0.05), fr, "zxX"); }
                if h.win == 1 { // cánh chớp mở áp tường
                    k.mat(0, lay::LOUVER, 1.0);
                    for s in [-1.0f32, 1.0] { let c = x + s * ww * 0.76; let q = ww * 0.24; if c - q < -hw || c + q > hw { continue; }
                        k.quad_uv(vec3(c - q, wy0, 0.07), vec3(c + q, wy0, 0.07), vec3(c + q, wy1, 0.07), vec3(c - q, wy1, 0.07), Vec3::Z, [vec2(0., 1.), vec2(0.5, 1.), vec2(0.5, 0.), vec2(0., 0.)], h.wood); }
                }
                if h.win == 3 && !door { // chuồng cọp
                    let k = &mut cx.det;
                    k.mat(0, 0, 1.0);
                    let c = hex(0xd9d9d4);
                    for i in 0..=5 { let xx = a + (b - a) * i as f32 / 5.0; k.bx(vec3(xx, (wy0 + wy1) * 0.5, 0.33), vec3(0.018, wy1 - wy0, 0.018), c, "yY"); }
                    for yy in [wy0, (wy0 + wy1) * 0.5, wy1] { k.bx(vec3(x, yy, 0.33), vec3(ww, 0.022, 0.022), c, "xX"); for s in [a, b] { k.bx(vec3(s, yy, 0.17), vec3(0.02, 0.02, 0.34), c, "zZ"); } }
                }
            }
            // cục nóng điều hòa
            if !h.old && r.p(0.30) || r.p(0.08) {
                let p = vec3((x + ww * 0.5 + 0.42).min(hw - 0.42), wy0 - 0.35, 0.22);
                k.mat(0, 0, 1.0);
                k.bx(p, vec3(0.74, 0.50, 0.27), hex(0xe4e2da), "z");
                let s = k.xf; k.xf = s * Affine3A::from_translation(p + vec3(-0.1, 0.0, 0.137)) * Affine3A::from_rotation_x(std::f32::consts::FRAC_PI_2);
                k.lathe(Vec3::ZERO, &[(0.0, 0.20), (0.012, 0.20), (0.012, 0.17), (0.004, 0.16), (0.004, 0.001)], 14, hex(0x4b4e50));
                k.xf = s;
                for q in [-0.28f32, 0.28] { k.bx(p + vec3(q, -0.28, -0.06), vec3(0.03, 0.05, 0.36), hex(0x5c5f60), ""); }
                k.rod(p + vec3(0.36, 0.0, -0.05), p + vec3(0.36, 0.9, -0.17), 0.022, 0.022, 5, hex(0xe9e7e0));
            }
        }
        // ban công
        if bal > 0 {
            let (bw, bd) = (w * 0.96, 0.95);
            cx.block(vec3(-bw * 0.5, y - 0.08, 0.0), vec3(bw * 0.5, y + 0.06, bd));
            cx.both(|k| { k.mat(0, lay::CONCRETE, 0.4); k.bx(vec3(0.0, y - 0.01, bd * 0.5), vec3(bw, 0.15, bd), h.trim, "z"); });
            let rail = hex([0x2f3a38, 0x3f5f50, 0xeeeae0, 0x6e4a34][r.n(4)]);
            let (y0, y1) = (y + 0.07, y + 1.02);
            if bal == 3 { // lan can xây con tiện
                cx.both(|k| { k.mat(0, lay::CONCRETE, 0.4); k.bx(vec3(0.0, y1, bd - 0.07), vec3(bw, 0.09, 0.14), h.trim, "z"); });
                let k = &mut cx.det; k.mat(0, lay::CONCRETE, 0.4);
                let n = (bw / 0.24) as i32;
                for i in 0..n { let x = -bw * 0.5 + bw * (i as f32 + 0.5) / n as f32; k.lathe(vec3(x, y0, bd - 0.07), &[(0.0, 0.05), (0.08, 0.05), (0.12, 0.028), (0.30, 0.058), (0.55, 0.026), (0.80, 0.045), (0.92, 0.05)], 7, h.trim); }
                for s in [-1.0f32, 1.0] { k.bx(vec3(s * (bw * 0.5 - 0.06), (y0 + y1) * 0.5, bd * 0.5), vec3(0.10, y1 - y0, bd), h.trim, "z"); }
            } else {
                let k = &mut cx.det;
                k.mat(0, 0, 1.0);
                let n = (bw / if bal == 1 { 0.115 } else { 0.20 }) as i32;
                for i in 0..=n { let x = -bw * 0.5 + bw * i as f32 / n as f32; k.bx(vec3(x, (y0 + y1) * 0.5, bd - 0.05), vec3(0.016, y1 - y0, 0.016), rail, "yY"); }
                for yy in [y0 + 0.06, y1 - 0.18, y1] { k.bx(vec3(0.0, yy, bd - 0.05), vec3(bw, 0.03, 0.03), rail, "xX"); for s in [-1.0f32, 1.0] { k.bx(vec3(s * bw * 0.5, yy, bd * 0.5), vec3(0.03, 0.03, bd), rail, "zZ"); } }
                for i in 1..5 { for s in [-1.0f32, 1.0] { k.bx(vec3(s * bw * 0.5, (y0 + y1) * 0.5, bd * i as f32 / 5.0), vec3(0.016, y1 - y0, 0.016), rail, "yY"); } }
                if bal == 2 { for i in 0..n / 2 { let x = -bw * 0.5 + bw * (i as f32 * 2.0 + 1.0) / n as f32; k.bx(vec3(x, y0 + 0.42, bd - 0.05), vec3(0.17, 0.17, 0.014), rail, ""); } }
                for k in [&mut cx.far, &mut cx.near] { k.mat(0, 0, 1.0); k.bx(vec3(0.0, y1, bd - 0.05), vec3(bw, 0.045, 0.045), rail, ""); k.bx(vec3(0.0, y0 + 0.06, bd - 0.05), vec3(bw, 0.03, 0.03), rail, ""); }
            }
            // chậu cây, quần áo phơi
            for _ in 0..r.n(4) { let p = vec3(r.r(-bw * 0.42, bw * 0.42), y1 - r.pick(&[0.0, 0.85]), bd - 0.16); pot(cx, &mut r, p); }
            if r.p(0.4) {
                let k = &mut cx.near;
                k.mat(0, 0, 1.0); k.rod(vec3(-bw * 0.46, y + 2.2, bd * 0.6), vec3(bw * 0.46, y + 2.2, bd * 0.6), 0.008, 0.008, 3, hex(0x888888));
                let mut x = -bw * 0.42;
                while x < bw * 0.36 { let (cw, ch) = (r.r(0.32, 0.55), r.r(0.5, 0.95)); let c = hex(r.pick(&[0xd9d4c8, 0x44617f, 0xb04a3f, 0x3d3f45, 0xd8b25a, 0x6f8f78, 0xe0a7a0]));
                    k.mat(kind::CLOTH, lay::CLOTH, 0.7); k.wind = 0.22;
                    let (y0, y1, z) = (y + 2.2 - ch, y + 2.2, bd * 0.6);
                    k.quad(vec3(x, y0, z + 0.02), vec3(x + cw, y0, z + 0.02), vec3(x + cw, y1, z), vec3(x, y1, z), c); k.quad(vec3(x + cw, y0, z + 0.02), vec3(x, y0, z + 0.02), vec3(x, y1, z), vec3(x + cw, y1, z), c * 0.8);
                    k.wind = 0.0; x += cw + r.r(0.04, 0.3); }
            }
        }
        // gờ phân tầng
        cx.near.mat(0, lay::CONCRETE, 0.4);
        cx.near.bx(vec3(0.0, y - 0.02, 0.035), vec3(w, 0.13, 0.09), h.trim, "zxX");
    }
    // ống nước, dây chạy trên tường
    { let k = &mut cx.near; k.mat(0, 0, 1.0); let x = hw - 0.10; k.rod(vec3(x, 3.1, 0.06), vec3(x, h.h - 0.2, 0.06), 0.038, 0.038, 6, hex(0xb9b4a8)); }
    // biển dọc
    if let Some(i) = h.vsign { if !alley {
        let (x, y0, y1) = (-hw + 0.35, 4.6, 7.4);
        cx.both(|k| { k.mat(0, 0, 1.0); k.bx(vec3(x, (y0 + y1) * 0.5, 0.62), vec3(0.13, y1 - y0 + 0.08, 0.78), hex(0x302e2b), "");
            k.mat(kind::SIGN, 0, 1.0).glow(0.9);
            let u = sign_uv(i);
            for s in [-1.0f32, 1.0] { let p = x + s * 0.069; let (a, b) = if s > 0.0 { (0.98, 0.26) } else { (0.26, 0.98) };
                k.quad_uv(vec3(p, y0, a), vec3(p, y0, b), vec3(p, y1, b), vec3(p, y1, a), Vec3::X * s, [u[3], u[0], u[1], u[2]], Vec3::ONE); } });
        cx.light(vec3(x, 6.0, 1.2), Vec3::ZERO, sign_glow(i) * 0.5);
    } }
    // ---- mái
    match h.roof {
        1 => { // mái ngói hai dốc, đầu đao phẳng
            let (y0, rise, e) = (h.h, h.d * 0.24, 0.55);
            let c = hex(0xa8604a);
            cx.both(|k| { k.mat(0, lay::ROOF, 0.42);
                let m = vec3(0.0, y0 + rise, -h.d * 0.5);
                k.quad(vec3(-hw, y0 - 0.12, e), vec3(hw, y0 - 0.12, e), vec3(hw, m.y, m.z), vec3(-hw, m.y, m.z), c);
                k.quad(vec3(hw, y0, -h.d), vec3(-hw, y0, -h.d), vec3(-hw, m.y, m.z), vec3(hw, m.y, m.z), c);
                k.quad(vec3(hw, y0 - 0.14, e), vec3(-hw, y0 - 0.14, e), vec3(-hw, y0 + 0.1, 0.0), vec3(hw, y0 + 0.1, 0.0), h.wood * 0.6);
                k.mat(0, lay::PLASTER, 0.2);
                for s in [-1.0f32, 1.0] { let x = s * hw; let (a, b) = (vec3(x, y0, 0.0), vec3(x, y0, -h.d)); let n = Vec3::X * s; let i = k.vert(if s > 0.0 { a } else { b }, n, Vec2::ZERO, col * 0.9); k.vert(if s > 0.0 { b } else { a }, n, vec2(3.0, 0.0), col * 0.9); k.vert(vec3(x, m.y, m.z), n, vec2(1.5, 1.0), col * 0.9); k.m.i.extend([i, i + 1, i + 2]); }
                k.mat(0, lay::CONCRETE, 0.4); k.bx(vec3(0.0, m.y + 0.04, m.z), vec3(w, 0.18, 0.26), hex(0x8d6a58), "y"); });
            cx.block(vec3(-hw, h.h, -h.d), vec3(hw, h.h + rise * 0.5, 0.0));
        }
        2 => { // mái tôn trên khung
            let c = hex([0xa8463a, 0x3f6f93, 0x5f8a6a][r.n(3)]);
            cx.both(|k| { k.mat(0, lay::PLASTER, 0.2); k.quad(vec3(-hw, h.h, 0.0), vec3(hw, h.h, 0.0), vec3(hw, h.h, -h.d), vec3(-hw, h.h, -h.d), hex(0x9a958c)); k.mat(0, lay::SHUTTER, 0.5);
                let (y0, y1) = (h.h + 2.1, h.h + 2.9);
                let mut q = |a: Vec3, b: Vec3, c2: Vec3, d: Vec3, s: f32| { let n = (b - a).cross(d - a).normalize(); k.quad_uv(a, b, c2, d, n, [vec2(0., 0.), vec2(0., w * 0.5), vec2(h.d * 0.35, w * 0.5), vec2(h.d * 0.35, 0.)], c * s); };
                q(vec3(-hw, y0, 0.35), vec3(hw, y0, 0.35), vec3(hw, y1, -h.d * 0.8), vec3(-hw, y1, -h.d * 0.8), 1.0);
                q(vec3(hw, y0, 0.35), vec3(-hw, y0, 0.35), vec3(-hw, y1, -h.d * 0.8), vec3(hw, y1, -h.d * 0.8), 0.6); });
            let k = &mut cx.near; k.mat(0, 0, 1.0);
            for s in [-1.0f32, 1.0] { k.rod(vec3(s * (hw - 0.1), h.h, 0.1), vec3(s * (hw - 0.1), h.h + 2.1, 0.1), 0.03, 0.03, 5, hex(0x77726a)); }
            cx.block(vec3(-hw, h.h + 2.2, -h.d * 0.8), vec3(hw, h.h + 2.5, 0.35));
        }
        _ => { // sân thượng: tường chắn, bồn nước inox, tum
            cx.both(|k| { k.mat(0, lay::CONCRETE, 0.3); k.quad(vec3(-hw, h.h, 0.0), vec3(hw, h.h, 0.0), vec3(hw, h.h, -h.d), vec3(-hw, h.h, -h.d), hex(0x9a958c));
                k.mat(0, lay::PLASTER, 0.2); k.bx(vec3(0.0, h.h + 0.4, -0.08), vec3(w, 0.8, 0.16), h.trim, "y"); k.bx(vec3(hw - 0.08, h.h + 0.4, -h.d * 0.5), vec3(0.15, 0.8, h.d), h.trim, "y"); k.bx(vec3(0.08 - hw, h.h + 0.4, -h.d * 0.5), vec3(0.15, 0.8, h.d), h.trim, "y");
                k.bx(vec3(0.0, h.h + 1.25, -h.d * 0.6), vec3(w * 0.7, 2.5, 3.2), col, "y"); });
            let p = vec3(hw * 0.35, h.h + 2.5, -h.d * 0.6);
            cx.both(|k| { k.mat(kind::PAINT, 0, 1.0); k.lathe(p, &[(0.35, 0.001), (0.35, 0.48), (1.5, 0.48), (1.66, 0.30), (1.70, 0.001)], 12, hex(0xc9cdd0)); k.mat(0, 0, 1.0); for a in 0..4 { let (s, c) = (a as f32 * 1.571 + 0.785).sin_cos(); k.bx(p + vec3(c * 0.42, 0.17, s * 0.42), vec3(0.05, 0.36, 0.05), hex(0x6c6a66), "yY"); } });
            if r.p(0.5) { let q = vec3(-hw * 0.4, h.h + 0.8, -0.35); pot(cx, &mut r, q); }
        }
    }
    // ---- Tết: cờ, đèn lồng, cây trước cửa
    if r.p(0.42) && !alley { let p = vec3(hw - 0.35, 3.9, 0.15); flag(&mut cx.near, p, vec3(0.0, 0.0, 1.0), 1.0); flag(&mut cx.far, p, vec3(0.0, 0.0, 1.0), 1.0); }
    if r.p(0.45) { for s in [-1.0f32, 1.0] { let p = vec3(s * (hw - 0.5), shop_h - 0.45, 0.42); lantern(&mut cx.near, p, 0.21, hex(0xd8241c)); cx.light(p, Vec3::ZERO, vec3(1.0, 0.25, 0.12) * 0.22); } }
    if !alley { match h.tet {
        0 => { let v = r.n(3); let x = r.r(-0.3, 0.3); plant(cx, "dao", v, vec3(sw - 0.4 + x * 0.3, KERB, 0.65), &mut r, 1.0); }
        1 => { let v = r.n(3); plant(cx, "quat", v, vec3(-sw + 0.4, KERB, 0.68), &mut r, 1.0); let v = r.n(3); plant(cx, "quat", v, vec3(sw - 0.4, KERB, 0.68), &mut r, 0.9); }
        2 => { let v = r.n(3); plant(cx, "mai", v, vec3(-sw + 0.4, KERB, 0.65), &mut r, 1.0); }
        3 => for i in 0..2 { let v = r.n(3); plant(cx, "cuc", v, vec3(-sw + 0.35 + i as f32 * 0.5, KERB, 0.5), &mut r, 1.0); },
        _ => {} } }
}
fn plant(cx: &mut Ctx, kind_: &str, v: usize, p: Vec3, r: &mut Rng, s: f32) {
    let yaw = r.f() * 6.28;
    let n = format!("{kind_}{v}");
    cx.prop(&n, p, yaw, s, Vec3::ONE, 75.0);
    cx.prop(&format!("{n}_la"), p, yaw, s, Vec3::ONE, 75.0);
}
fn sign_glow(i: usize) -> Vec3 { [vec3(1.0, 0.28, 0.14), vec3(0.35, 0.55, 1.0), vec3(1.0, 0.76, 0.32), vec3(0.95, 0.92, 0.85), vec3(0.30, 0.95, 0.65), vec3(1.0, 0.50, 0.20)][i % 6] }

fn pot(cx: &mut Ctx, r: &mut Rng, p: Vec3) {
    let k = &mut cx.det;
    k.mat(0, lay::CONCRETE, 0.5);
    let q = r.r(0.10, 0.17);
    k.lathe(p, &[(0.0, q * 0.7), (q * 1.4, q), (q * 1.5, q * 1.08), (q * 1.5, q * 0.8), (q * 1.3, 0.001)], 9, hex(r.pick(&[0xa45a3a, 0x8f8a80, 0x3f6f8f, 0xc9c2b4])));
    let l = &mut cx.leaf;
    l.mat(kind::LEAF, lay::LEAVES, 1.0); l.wind = 0.25;
    let c = hex(r.pick(&[0x5f8f3c, 0x4e7f3f, 0x7f9f45]));
    cards(l, r, p + Vec3::Y * (q * 1.5 + 0.18), vec3(0.24, 0.24, 0.20), 6, 0.42, c);
}
/// tán lá: các tấm ảnh xoay ngẫu nhiên trong khối bầu dục, pháp tuyến tỏa từ tâm cho mềm
fn cards(k: &mut Kit, r: &mut Rng, c: Vec3, e: Vec3, n: usize, size: f32, col: Vec3) {
    for _ in 0..n {
        let (a, y) = (r.f() * 6.283, r.r(-1.0, 1.0));
        let q = (1.0f32 - y * y).max(0.0).sqrt();
        let d = vec3(a.cos() * q, y, a.sin() * q);
        let p = c + d * e * r.r(0.35, 1.0);
        let nn = (d + Vec3::Y * 0.45).normalize();
        let f = (d + vec3(r.r(-0.8, 0.8), r.r(-0.8, 0.8), r.r(-0.8, 0.8))).normalize();
        let u = f.cross(if f.y.abs() > 0.9 { Vec3::X } else { Vec3::Y }).normalize();
        let v = u.cross(f);
        let s = size * r.r(0.75, 1.2) * 0.5;
        let t = col * (0.78 + 0.30 * (d.y * 0.5 + 0.5)) * r.r(0.88, 1.1);
        k.quad_uv(p - u * s - v * s, p + u * s - v * s, p + u * s + v * s, p - u * s + v * s, nn, [vec2(0., 1.), vec2(1., 1.), vec2(1., 0.), vec2(0., 0.)], t);
    }
}

/// Gian hàng mở: sàn, vách, trần đèn và hàng hóa theo loại
fn shop(cx: &mut Ctx, h: &House, r: &mut Rng, sw: f32, dep: f32, top: f32) {
    let k = &mut cx.near;
    let y = KERB + 0.10;
    let wall = [hex(0xefe6d2), hex(0xdfe7e4), hex(0xf0dcc0), hex(0xe9e9e4)][r.n(4)];
    k.mat(0, lay::FLOOR, 0.6);
    k.grid(vec3(-sw, y, 0.0), vec3(sw, y, 0.0), vec3(sw, y, -dep), vec3(-sw, y, -dep), 1.1, Vec3::ONE);
    let dado = [hex(0xf2f0ea), hex(0x9fc3b8), hex(0xe9dcc2), hex(0xb9cfe0)][r.n(4)];
    for (y0, y1, ly, rp, c) in [(y, y + 1.15, lay::CERAMIC, 0.75, dado), (y + 1.15, top, lay::CONCRETE, 0.3, wall)] {
        k.mat(0, ly, rp);
        k.grid(vec3(-sw, y0, -dep), vec3(sw, y0, -dep), vec3(sw, y1, -dep), vec3(-sw, y1, -dep), 1.2, c);
        k.grid(vec3(-sw, y0, 0.0), vec3(-sw, y0, -dep), vec3(-sw, y1, -dep), vec3(-sw, y1, 0.0), 1.2, c);
        k.grid(vec3(sw, y0, -dep), vec3(sw, y0, 0.0), vec3(sw, y1, 0.0), vec3(sw, y1, -dep), 1.2, c);
    }
    k.mat(0, lay::CONCRETE, 0.3);
    k.grid(vec3(-sw, top, 0.0), vec3(sw, top, 0.0), vec3(sw, top, -dep), vec3(-sw, top, -dep), 1.6, wall * 0.9);
    let k = &mut cx.near;
    k.mat(kind::LAMP, 0, 1.0).glow(if h.on { 1.0 } else { 0.1 });
    for z in [-0.9f32, -2.4] { k.bx(vec3(0.0, top - 0.06, z), vec3((sw * 1.3).min(1.3), 0.05, 0.10), h.light, "Y"); }
    let goods: [u32; 12] = [0xd23b2f, 0xe8b02e, 0x2f8f5b, 0x2f63b0, 0xe9e4d6, 0xe07a2c, 0x7f3f8f, 0xd9759a, 0x3fa8b8, 0x9a5a34, 0xf2d54a, 0xc21f3a];
    let shelf = |k: &mut Kit, r: &mut Rng, z: f32, x0: f32, x1: f32| {
        k.mat(0, lay::WOOD, 0.8);
        for i in 0..4 { let yy = y + 0.35 + i as f32 * 0.58; k.bx(vec3((x0 + x1) * 0.5, yy, z + 0.17), vec3(x1 - x0, 0.035, 0.34), hex(0xb08a5e), "z"); }
        for x in [x0, x1] { k.bx(vec3(x, y + 1.15, z + 0.17), vec3(0.04, 2.3, 0.34), hex(0xa07a50), "z"); }
        k.mat(0, 0, 1.0);
        for i in 0..4 { let yy = y + 0.37 + i as f32 * 0.58; let mut x = x0 + 0.06; let mut c = r.pick(&goods); while x < x1 - 0.12 { let (w, g) = (r.r(0.09, 0.22), r.r(0.18, 0.44)); if r.p(0.45) { c = r.pick(&goods); } k.bx(vec3(x + w * 0.5, yy + g * 0.5, z + 0.20), vec3(w * 0.92, g, 0.2), hex(c), "zy"); x += w; } }
    };
    let k = &mut cx.det;
    // tranh, lịch, quạt trên vách để gian nào cũng có đồ
    k.mat(0, 0, 1.0);
    for i in 0..3 { let x = -sw * 0.6 + i as f32 * sw * 0.6; let c = hex(r.pick(&goods)); let (w, g) = (r.r(0.35, 0.6), r.r(0.35, 0.6)); k.bx(vec3(x, y + 2.25, -dep + 0.03), vec3(w, g, 0.04), c, "z"); k.bx(vec3(x, y + 2.25, -dep + 0.055), vec3(w * 0.8, g * 0.72, 0.02), hex(0xf4ecd8), "z"); }
    match h.shop {
        0 | 1 => { // tạp hóa: kệ sau, kệ bên, thùng hàng ngoài cửa
            shelf(k, r, -dep, -sw + 0.05, sw - 0.05);
            { let o = k.xf; k.xf = o * Affine3A::from_translation(vec3(sw, 0.0, -dep * 0.5)) * Affine3A::from_rotation_y(-std::f32::consts::FRAC_PI_2); shelf(k, r, 0.0, -dep * 0.42, dep * 0.38); k.xf = o; }
            k.mat(0, lay::WOOD, 0.8);
            k.bx(vec3(-sw * 0.35, y + 0.42, -0.9), vec3(sw * 0.95, 0.84, 0.5), hex(0xc59a66), "y");
            k.mat(kind::GLASS, 0, 1.0); k.bx(vec3(-sw * 0.35, y + 0.95, -0.9), vec3(sw * 0.93, 0.22, 0.46), hex(0x9fb8c0), "y");
            k.mat(0, 0, 1.0);
            for i in 0..5 { let c = hex(r.pick(&goods)); let x = sw - 0.35 - (i % 2) as f32 * 0.46; k.bx(vec3(x, y + 0.17 + (i / 2) as f32 * 0.33, -0.45 - r.f() * 0.2), vec3(0.42, 0.32, 0.36), c.lerp(hex(0xc79a62), 0.55), "y"); }
        }
        2 => { // quần áo: hai hàng sào treo
            for z in [-dep + 0.35, -1.5] { k.mat(0, 0, 1.0); k.rod(vec3(-sw + 0.1, y + 1.95, z), vec3(sw - 0.1, y + 1.95, z), 0.015, 0.015, 5, hex(0xc0c4c8));
                k.mat(kind::CLOTH, lay::CLOTH, 0.7);
                let mut x = -sw + 0.2; while x < sw - 0.3 { let c = hex(r.pick(&goods)).lerp(hex(0xd8d0c0), 0.25); let l = r.r(0.6, 1.0); k.bx(vec3(x, y + 1.9 - l * 0.5, z), vec3(0.09, l, 0.42), c, ""); x += r.r(0.13, 0.2); } }
            k.mat(0, lay::WOOD, 0.8); k.bx(vec3(0.0, y + 0.4, -0.7), vec3(sw * 1.1, 0.8, 0.6), hex(0xcbb189), "y");
            k.mat(kind::CLOTH, lay::CLOTH, 0.7); for i in 0..5 { let c = hex(r.pick(&goods)); k.bx(vec3((i as f32 - 2.0) * sw * 0.21, y + 0.86, -0.7), vec3(sw * 0.17, 0.10, 0.4), c, "y"); }
        }
        3 | 4 => { // quán ăn: quầy, nồi, bàn ghế nhựa
            k.mat(0, lay::CERAMIC, 0.9); k.bx(vec3(-sw * 0.45, y + 0.45, -0.55), vec3(sw * 0.85, 0.9, 0.6), hex(0xeceae2), "y");
            k.mat(kind::PAINT, 0, 1.0); k.lathe(vec3(-sw * 0.62, y + 0.9, -0.55), &[(0.0, 0.2), (0.38, 0.2), (0.40, 0.22), (0.40, 0.18), (0.34, 0.001)], 14, hex(0xb9bdc0));
            k.mat(0, lay::WOOD, 0.8); k.bx(vec3(0.0, y + 1.5, -dep + 0.05), vec3(sw * 1.2, 0.8, 0.05), hex(0x7a3b22), "z");
            cx.prop("ban", vec3(sw * 0.35, y, -1.9), 0.0, 1.0, Vec3::ONE, 45.0);
            for (a, b) in [(-0.35f32, 0.45f32), (0.35, 0.45), (0.0, -0.5)] { cx.prop("ghe_do", vec3(sw * 0.35 + a, y, -1.9 + b), 0.0, 1.0, Vec3::ONE, 45.0); }
            if r.p(0.7) { let n = r.n(10); cx.prop(&format!("ngoi{n}"), vec3(sw * 0.35, y, -2.42), 0.0, 1.0, Vec3::ONE, 50.0); }
            cx.prop("an_pho", vec3(sw * 0.35, y + 0.51, -1.9), 0.0, 1.0, Vec3::ONE, 25.0);
        }
        _ => { // cắt tóc, sửa xe, cửa hàng nhỏ: gương, tủ, kệ một bên
            k.mat(kind::GLASS, 0, 1.0); k.quad(vec3(-sw * 0.8, y + 0.95, -dep + 0.03), vec3(sw * 0.3, y + 0.95, -dep + 0.03), vec3(sw * 0.3, y + 2.1, -dep + 0.03), vec3(-sw * 0.8, y + 2.1, -dep + 0.03), hex(0xa9c0c8));
            k.mat(0, lay::WOOD, 0.8); k.bx(vec3(-sw * 0.25, y + 0.8, -dep + 0.2), vec3(sw * 1.1, 0.06, 0.4), hex(0x8a5a38), ""); k.bx(vec3(sw * 0.7, y + 1.0, -dep + 0.3), vec3(sw * 0.45, 2.0, 0.5), hex(0x9c6b43), "y");
            k.mat(kind::PAINT, 0, 1.0); k.lathe(vec3(-sw * 0.25, y, -1.6), &[(0.0, 0.26), (0.05, 0.24), (0.08, 0.05), (0.42, 0.05)], 12, hex(0xb9bdc0));
            k.mat(kind::CLOTH, 0, 1.0); k.bx(vec3(-sw * 0.25, y + 0.5, -1.6), vec3(0.52, 0.14, 0.52), hex(0x7a2622), ""); k.bx(vec3(-sw * 0.25, y + 0.9, -1.36), vec3(0.50, 0.7, 0.10), hex(0x7a2622), "");
        }
    }
    let _ = h.hz;
}

/// Cây xanh bên đường
fn tree(cx: &mut Ctx, r: &mut Rng, p: Vec3, big: f32) {
    let h = r.r(3.6, 4.6) * big;
    let lean = vec3(r.r(-0.25, 0.25), 0.0, r.r(-0.3, 0.3));
    let bark = hex(0x7d6a58);
    let top = p + Vec3::Y * h + lean;
    let br: Vec<(Vec3, f32)> = (0..5).map(|i| { let a = i as f32 * 1.257 + r.r(-0.3, 0.3); (top + vec3(a.cos() * 1.5, r.r(0.8, 1.9), a.sin() * 1.5) * big, r.r(1.15, 1.6) * big) }).collect();
    cx.both(|k| { k.mat(0, lay::BARK, 0.5);
        k.rod(p, p + vec3(0.0, 0.35, 0.0), 0.30 * big, 0.20 * big, 8, bark); k.rod(p + Vec3::Y * 0.35, top, 0.20 * big, 0.13 * big, 8, bark);
        for (b, _) in &br { k.rod(top - Vec3::Y * 0.3, *b, 0.085 * big, 0.03 * big, 5, bark); } });
    let col = hex(r.pick(&[0x6f8f42, 0x5f8540, 0x7f9a48]));
    { let k = &mut cx.tiny; k.mat(0, lay::BARK, 0.5); k.rod(p, top, 0.2 * big, 0.13 * big, 4, bark); k.mat(0, lay::GRASS, 0.8); for (b, s) in br.iter().take(3) { k.ball(*b, vec3(*s, s * 0.8, *s) * 1.25, 6, col * 0.8); } }
    cx.leaf.mat(kind::LEAF, lay::LEAVES, 1.0); cx.leaf.wind = 0.35;
    for (b, s) in &br { cards(&mut cx.leaf, r, *b, vec3(*s, s * 0.72, *s), 16, 1.35 * big, col); }
    cards(&mut cx.leaf, r, top + Vec3::Y * 1.7 * big, vec3(1.5, 0.9, 1.5) * big, 16, 1.4 * big, col);
    for (b, s) in &br { let q = *b; let e = vec3(*s, s * 0.6, *s) * 0.6; cx.block(q - e, q + e); }
    // bồn gốc cây
    cx.near.mat(0, lay::CONCRETE, 0.5);
    let q = 0.62;
    for (c, s) in [(vec3(0.0, 0.05, q), vec3(q * 2.0 + 0.1, 0.12, 0.1)), (vec3(0.0, 0.05, -q), vec3(q * 2.0 + 0.1, 0.12, 0.1)), (vec3(q, 0.05, 0.0), vec3(0.1, 0.12, q * 2.0)), (vec3(-q, 0.05, 0.0), vec3(0.1, 0.12, q * 2.0))] { cx.near.bx(p + c, s, hex(0xa9a196), "y"); }
    cx.near.mat(0, lay::GRASS, 0.7); cx.near.quad(p + vec3(-q, 0.03, q), p + vec3(q, 0.03, q), p + vec3(q, 0.03, -q), p + vec3(-q, 0.03, -q), hex(0x8a7050));
}

fn wire(k: &mut Kit, a: Vec3, b: Vec3, sag: f32, t: f32, c: Vec3, n: i32) {
    let mut p = a;
    for i in 1..=n { let u = i as f32 / n as f32; let q = a.lerp(b, u) - Vec3::Y * sag * 4.0 * u * (1.0 - u); k.rod(p, q, t, t, 3, c); p = q; }
}

/// Trạm xăng: mái che, bốn trụ, cây bơm, nhà điều hành, biển giá
fn station(cx: &mut Ctx) {
    let red = hex(0xc8241c);
    let blue = hex(0x1f4f96);
    let white = hex(0xf1efe8);
    cx.block(vec3(-8.0, 4.7, -11.0), vec3(8.0, 5.3, -0.6));
    cx.block(vec3(-7.0, 0.0, -17.5), vec3(7.0, 3.6, -12.8));
    cx.both(|k| {
        k.mat(0, lay::CONCRETE, 0.25); k.grid(vec3(-10.5, KERB, 0.0), vec3(10.5, KERB, 0.0), vec3(10.5, KERB, -17.8), vec3(-10.5, KERB, -17.8), 1.6, hex(0xb9b5ac));
        k.mat(kind::PAINT, 0, 1.0); k.bx(vec3(0.0, 5.0, -5.8), vec3(16.0, 0.6, 10.4), white, "");
        k.bx(vec3(0.0, 5.02, -0.55), vec3(16.1, 0.34, 0.12), red, ""); k.bx(vec3(8.03, 5.02, -5.8), vec3(0.1, 0.34, 10.5), red, ""); k.bx(vec3(-8.03, 5.02, -5.8), vec3(0.1, 0.34, 10.5), red, "");
        for x in [-5.4f32, 5.4] { for z in [-2.6f32, -8.8] { k.mat(kind::PAINT, 0, 1.0); k.bx(vec3(x, 2.5, z), vec3(0.42, 4.7, 0.42), white, "yY"); k.bx(vec3(x, 0.9, z), vec3(0.46, 1.2, 0.46), blue, "yY"); } }
        k.mat(0, lay::PLASTER, 0.2); k.bx(vec3(0.0, 1.9, -15.2), vec3(14.0, 3.6, 4.6), white, "y"); k.mat(0, 0, 1.0); k.bx(vec3(0.0, 3.4, -12.85), vec3(14.05, 0.6, 0.14), blue, "z");
        k.mat(kind::WINDOW, 0, 1.0).glow(0.75).shine(1.0); for x in [-4.2f32, 0.0, 4.2] { k.quad_uv(vec3(x - 1.7, 0.4, -12.88), vec3(x + 1.7, 0.4, -12.88), vec3(x + 1.7, 2.8, -12.88), vec3(x - 1.7, 2.8, -12.88), Vec3::Z, [vec2(0., 1.), vec2(1., 1.), vec2(1., 0.), vec2(0., 0.)], vec3(0.95, 0.97, 1.0)); }
        k.mat(kind::SIGN, 0, 1.0).glow(1.0); k.quad_uv(vec3(-2.6, 4.45, -0.42), vec3(2.6, 4.45, -0.42), vec3(2.6, 5.75, -0.42), vec3(-2.6, 5.75, -0.42), Vec3::Z, sign_uv(60), Vec3::ONE);
        // cột biển giá sát đường
        k.mat(kind::PAINT, 0, 1.0); k.bx(vec3(9.3, 2.6, -0.9), vec3(0.3, 5.2, 0.3), blue, "yY"); k.bx(vec3(9.3, 4.6, -0.9), vec3(0.24, 1.7, 2.0), blue, "");
        k.mat(kind::SIGN, 0, 1.0).glow(1.0); for s in [-1.0f32, 1.0] { for (i, y) in [(60usize, 4.95f32), (61, 4.35)] { let (a, b) = if s > 0.0 { (0.02, -1.82) } else { (-1.82, 0.02) }; let x = 9.3 + s * 0.13; k.quad_uv(vec3(x, y - 0.24, a), vec3(x, y - 0.24, b), vec3(x, y + 0.24, b), vec3(x, y + 0.24, a), Vec3::X * s, sign_uv(i), Vec3::ONE); } }
        k.mat(kind::LAMP, 0, 1.0).glow(1.0); for x in [-4.0f32, 0.0, 4.0] { for z in [-3.6f32, -7.6] { k.bx(vec3(x, 4.67, z), vec3(1.5, 0.06, 0.5), vec3(0.95, 0.98, 1.0), "Y"); } }
    });
    for x in [-4.0f32, 0.0, 4.0] { for z in [-3.6f32, -7.6] { cx.light(vec3(x, 4.5, z), -Vec3::Y, vec3(0.92, 0.97, 1.0) * 9.0); } }
    cx.light(vec3(0.0, 2.2, -12.2), Vec3::Z, vec3(0.95, 0.97, 1.0) * 3.0);
    for x in [-3.0f32, 3.0] { for z in [-3.4f32, -7.8] {
        cx.block(vec3(x - 0.45, 0.0, z - 0.3), vec3(x + 0.45, 1.9, z + 0.3));
        cx.both(|k| { k.mat(0, lay::CONCRETE, 0.4); k.bx(vec3(x, KERB + 0.09, z), vec3(2.4, 0.18, 1.0), hex(0xd9d4c8), "y");
            k.mat(kind::PAINT, 0, 1.0); k.bx(vec3(x, 1.05, z), vec3(0.86, 1.5, 0.5), red, "y"); k.bx(vec3(x, 1.98, z), vec3(0.92, 0.36, 0.54), white, "");
            k.mat(kind::LAMP, 0, 1.0).glow(0.6); for s in [-1.0f32, 1.0] { k.bx(vec3(x, 1.52, z + s * 0.255), vec3(0.55, 0.26, 0.01), hex(0xa8f0c0), ""); } });
        let k = &mut cx.near; k.mat(0, 0, 1.0);
        for s in [-1.0f32, 1.0] { k.bx(vec3(x + s * 0.47, 1.3, z), vec3(0.10, 0.30, 0.14), hex(0x202224), ""); wire(k, vec3(x + s * 0.47, 1.75, z), vec3(x + s * 0.50, 1.2, z + 0.05), 0.55, 0.018, hex(0x18191a), 10); }
    } }
    cx.prop("nguoi4_0", vec3(1.4, KERB, -4.6), 0.4, 1.0, Vec3::ONE, 80.0);
}

fn poles(map: &Map, e: usize) -> Vec<(f32, f32)> {
    let ed = &map.edges[e];
    if ed.kind == ALLEY && ed.len <= 60.0 || ed.kind == BRIDGE { return vec![]; }
    let side = if e % 2 == 0 { 1.0f32 } else { -1.0 };
    let z = side * (WIDTH[ed.kind] * 0.5 + 0.35);
    let (na, nb) = (map.node_r(ed.a) * 1.25 + 1.0, map.node_r(ed.b) * 1.25 + 1.0);
    let m = ((ed.len - na - nb) / 27.0).floor().max(1.0) as i32;
    (0..=m).map(|j| (na + 1.5 + (ed.len - na - nb - 3.0) * j as f32 / m as f32, z)).collect()
}
const LAMP_C: Vec3 = vec3(15.0, 10.8, 6.3);
/// đèn đường của một đoạn, tọa độ thật
fn lamps(map: &Map, e: usize) -> Vec<Light> {
    let ed = &map.edges[e];
    if ed.kind == BRIDGE { return (0..=(ed.len / 30.0) as i32).flat_map(|k| [-1.0f32, 1.0].map(|s| Light { p: map.nodes[ed.a] + ed.dir * (k as f32 * 30.0) + ed.right * (s * 6.4) + Vec3::Y * 7.0, n: -Vec3::Y, c: LAMP_C })).collect(); }
    poles(map, e).iter().map(|(s, z)| Light { p: map.nodes[ed.a] + ed.dir * *s + ed.right * (z - z.signum() * 2.3) + Vec3::Y * 7.6, n: -Vec3::Y, c: LAMP_C }).collect()
}
impl Map {
    pub fn node_lights(&self, n: usize) -> Vec<Light> { let p = self.nodes[n]; self.adj[n].iter().flat_map(|e| lamps(self, *e)).filter(|l| l.p.distance(p) < 36.0).collect() }
}

/// Dựng cả đoạn phố: mặt đường, vỉa hè, nhà hai bên, cây, cột điện, đồ bày
pub fn build(map: &Map, e: usize) -> Built {
    let ed = &map.edges[e];
    let mut r = Rng::new(e as u64 * 7919 + 13);
    let mut out = Built::default();
    let (hw, wk) = (WIDTH[ed.kind] * 0.5, WALK[ed.kind]);
    let len = ed.len;
    let n = (len / CELL_LEN).ceil().max(1.0) as usize;
    let dist = map.district(map.nodes[ed.a].lerp(map.nodes[ed.b], 0.5)).id.clone();
    let world = Affine3A::from_mat3_translation(Mat3::from_cols(ed.dir, Vec3::Y, ed.right), map.nodes[ed.a]);
    let inv = world.inverse();
    let mk = || Ctx { near: Kit::new(), det: Kit::new(), far: Kit::new(), tiny: Kit::new(), leaf: Kit::new(), props: vec![], occ: vec![], lights: vec![], base: Affine3A::IDENTITY, flip: false };
    let mut cs: Vec<Ctx> = (0..n).map(|_| mk()).collect();
    let cell = |s: f32| ((s / len * n as f32) as usize).min(n - 1);
    let bridge = ed.kind == BRIDGE;
    let alley = ed.kind == ALLEY;
    // ---- mặt đường
    let base = hex([0x84817c, 0x8a867f, 0x8f897f][ed.grade.clamp(0, 2) as usize]);
    let wuv = |k: &mut Kit, from: usize, rep: f32| for v in &mut k.m.v[from..] { let p = world.transform_point3(Vec3::from(v.pos)); v.uv = [p.x * rep, p.z * rep]; };
    for i in 0..n {
        let (s0, s1) = (len * i as f32 / n as f32, len * (i + 1) as f32 / n as f32);
        cs[i].both(|k| { let f = k.m.v.len(); k.mat(kind::ROAD, lay::ASPHALT, 0.22); k.grid(vec3(s0, 0.0, hw), vec3(s1, 0.0, hw), vec3(s1, 0.0, -hw), vec3(s0, 0.0, -hw), 1.9, base); wuv(k, f, 0.22); });
        { let k = &mut cs[i].tiny; let f = k.m.v.len(); k.mat(kind::ROAD, lay::ASPHALT, 0.22); k.grid(vec3(s0, 0.0, hw), vec3(s1, 0.0, hw), vec3(s1, 0.0, -hw), vec3(s0, 0.0, -hw), 5.0, base); wuv(k, f, 0.22); }
    }
    let (na, nb) = (map.node_r(ed.a) * 1.25 + 1.0, map.node_r(ed.b) * 1.25 + 1.0);
    // ---- vạch kẻ
    let mut mark = |cs: &mut Vec<Ctx>, a: Vec3, b: Vec3, col: u32| { let i = cell((a.x + b.x) * 0.5); cs[i].both(|k| { k.mat(kind::ROAD, lay::ASPHALT, 0.9).shine(0.6); k.grid(vec3(a.x, 0.012, b.z), vec3(b.x, 0.012, b.z), vec3(b.x, 0.012, a.z), vec3(a.x, 0.012, a.z), 3.0, hex(col)); }); };
    if !alley {
        let mut s = na + 3.0;
        while s < len - nb - 3.0 {
            if ed.oneway != 0 { mark(&mut cs, vec3(s, 0.0, -0.07), vec3(s + 2.6, 0.0, 0.07), 0xd9d6cc); }
            else if ed.kind == MAIN || bridge { mark(&mut cs, vec3(s, 0.0, 0.08), vec3((s + 6.0).min(len - nb), 0.0, 0.20), 0xe2b53a); mark(&mut cs, vec3(s, 0.0, -0.20), vec3((s + 6.0).min(len - nb), 0.0, -0.08), 0xe2b53a); }
            else { mark(&mut cs, vec3(s, 0.0, -0.06), vec3(s + 2.6, 0.0, 0.06), 0xd9d6cc); }
            if ed.kind == MAIN { for z in [-hw * 0.5, hw * 0.5] { mark(&mut cs, vec3(s, 0.0, z - 0.06), vec3(s + 2.6, 0.0, z + 0.06), 0xd9d6cc); } }
            s += 6.0;
        }
        for (s0, ok, sd) in [(na, map.lights.contains(&ed.a), -1.0f32), (len - nb, map.lights.contains(&ed.b), 1.0)] {
            if len < 40.0 { continue; }
            let mut z = -hw + 0.5; while z < hw - 0.5 { mark(&mut cs, vec3(s0 - 1.4, 0.0, z), vec3(s0 + 1.4, 0.0, z + 0.45), 0xe4e1d8); z += 0.95; }
            if ok { let (a, b) = if sd > 0.0 { (0.25, hw - 0.3) } else { (-hw + 0.3, -0.25) }; let x = s0 - sd * 2.4; mark(&mut cs, vec3(x - 0.17, 0.0, a), vec3(x + 0.17, 0.0, b), 0xe4e1d8); }
        }
    }
    // ---- miếng vá, ổ gà, nắp cống
    let mine = |p: Vec3| { let q = inv.transform_point3(p); (q.x > 0.0 && q.x < len && q.z.abs() < hw).then_some(q) };
    for (p, d, w, l) in &map.patches { if let Some(q) = mine(*p) { if d.dot(ed.dir).abs() < 0.9 { continue; } let i = cell(q.x); let c = base * r.r(0.62, 0.85); cs[i].both(|k| { k.mat(kind::ROAD, lay::ASPHALT, 0.35); k.grid(q + vec3(-l * 0.5, 0.008, w * 0.5), q + vec3(l * 0.5, 0.008, w * 0.5), q + vec3(l * 0.5, 0.008, -w * 0.5), q + vec3(-l * 0.5, 0.008, -w * 0.5), 1.4, c); }); } }
    let blob = |k: &mut Kit, r: &mut Rng, c: Vec3, rad: f32, rough: f32, dy: f32, col: Vec3| { let s = k.vert(c - Vec3::Y * dy, Vec3::Y, vec2(c.x, c.z) * 0.9, col * 0.7); let m = 14; for i in 0..=m { let (sn, cs) = ((i % m) as f32 / m as f32 * 6.2832).sin_cos(); let q = rad * (1.0 - rough * if i == m { 0.0 } else { r.f() }); let p = c + vec3(cs * q, 0.0, sn * q); k.vert(p, Vec3::Y, vec2(p.x, p.z) * 0.9, col); } for i in 0..m { k.m.i.extend([s, s + i + 2, s + i + 1]); } };
    for p in &map.potholes { if let Some(q) = mine(*p) { let k = &mut cs[cell(q.x)].near; k.mat(kind::ROAD, lay::ASPHALT, 0.9); blob(k, &mut r, q + Vec3::Y * 0.010, 0.86, 0.3, 0.0, hex(0x8f877a)); k.mat(kind::ROAD, lay::CONCRETE, 0.9); blob(k, &mut r, q + Vec3::Y * 0.014, 0.62, 0.3, 0.0, hex(0x4a443c)); } }
    for p in &map.covers { if let Some(q) = mine(*p) { let k = &mut cs[cell(q.x)].near; k.mat(0, lay::CONCRETE, 0.8); k.lathe(q, &[(0.012, 0.46), (0.014, 0.36), (0.008, 0.36)], 18, hex(0x9a958b)); k.mat(kind::ROAD, lay::CERAMIC, 1.2); blob(k, &mut r, q + Vec3::Y * 0.011, 0.36, 0.0, 0.0, hex(0x4f4d4a)); } }
    // ---- hai bên phố
    if bridge { out.cells = finish(cs, map, e, &world, &mut out.lights, len); return out; }
    for side in [1.0f32, -1.0] {
        let (sa, sb) = (map.setback(e, ed.a, side), len - map.setback(e, ed.b, side));
        if sb - sa < 4.0 { continue; }
        // khung: gốc ở mép nhà, x dọc phố, z hướng ra đường
        let front = hw + wk;
        let fr = |s: f32| if side > 0.0 { Affine3A::from_mat3_translation(Mat3::from_cols(-Vec3::X, Vec3::Y, -Vec3::Z), vec3(s, 0.0, front)) } else { Affine3A::from_mat3_translation(Mat3::IDENTITY, vec3(s, 0.0, -front)) };
        // vỉa hè từng ô
        for i in 0..n {
            let (s0, s1) = ((len * i as f32 / n as f32).max(sa), (len * (i + 1) as f32 / n as f32).min(sb));
            if s1 <= s0 { continue; }
            cs[i].at(Affine3A::IDENTITY);
            let tile = hex(if ed.kind == MAIN { 0xb3a79a } else { 0xb39a8a });
            let (z0, z1) = (side * hw, side * front);
            { let k = &mut cs[i].tiny; k.mat(0, lay::TILE, 0.5); let (a, b) = if side > 0.0 { (z1, z0) } else { (z0, z1) }; k.quad(vec3(s0, KERB, a), vec3(s1, KERB, a), vec3(s1, KERB, b), vec3(s0, KERB, b), tile); }
            cs[i].both(|k| {
                let f = k.m.v.len();
                k.mat(0, lay::TILE, 0.5);
                if side > 0.0 { k.grid(vec3(s0, KERB, z1), vec3(s1, KERB, z1), vec3(s1, KERB, z0), vec3(s0, KERB, z0), 0.9, tile); } else { k.grid(vec3(s0, KERB, z0), vec3(s1, KERB, z0), vec3(s1, KERB, z1), vec3(s0, KERB, z1), 0.9, tile); }
                wuv(k, f, 0.5);
                k.mat(0, lay::CONCRETE, 0.5);
                let c = hex(0xb9b3a8);
                if side > 0.0 { k.grid(vec3(s1, 0.0, z0), vec3(s0, 0.0, z0), vec3(s0, KERB, z0), vec3(s1, KERB, z0), 2.0, c); } else { k.grid(vec3(s0, 0.0, z0), vec3(s1, 0.0, z0), vec3(s1, KERB, z0), vec3(s0, KERB, z0), 2.0, c); }
            });
        }
        // nhà
        let pump = map.pumps.iter().find(|p| p.e == e && p.side == side);
        let mut s = sa + 0.15;
        let mut k = 0u64;
        let nsign = 28;
        let mut pump_done = false;
        while s < sb - 3.0 {
            if let Some(p) = pump { if !pump_done && s + 6.0 > p.s - 11.0 { let i = cell(p.s); cs[i].at(fr(p.s)); station(&mut cs[i]); pump_done = true; s = p.s + 11.2; continue; } }
            let mut w = if dist == "phoco" { r.r(3.3, 5.0) } else if dist == "caugiay" && r.p(0.12) { r.r(10.0, 14.0) } else { r.r(3.9, 6.2) };
            if sb - s - w < 3.2 { w = sb - s - 0.15; }
            if w > 16.0 { w = 8.0; }
            let mid = s + w * 0.5;
            let mut hs = plan(&mut r, w, &dist, ed.kind, nsign);
            hs.seed ^= k; k += 1;
            // không lấn công trình, đường khác, mặt nước
            let c = world.transform_point3(vec3(mid, 0.0, side * (front + 1.0)));
            let ow = ed.right * side;
            let clear = |d: f32| [-0.45f32, 0.0, 0.45].iter().all(|q| [1.0f32, d * 0.5, d].iter().all(|z| { let p = c + ed.dir * (q * w) + ow * *z; !map.in_reserved(p) && !map.drivable(p, 0.0) && !map.water(vec2(p.x, p.z), 3.0) }));
            while hs.d > 5.0 && !clear(hs.d) { hs.d -= 2.5; }
            let i = cell(mid);
            if hs.d > 5.0 { cs[i].at(fr(mid)); house(&mut cs[i], &hs, alley); }
            s += w;
        }
        // cây, cột điện, xe đỗ, quán nước
        if !alley {
            let gap = if ed.kind == MAIN { 13.0 } else { 19.0 };
            let mut s = sa + r.r(4.0, 9.0);
            let mut j = 0;
            while s < sb - 3.0 {
                let blocked = pump.is_some_and(|p| (p.s - s).abs() < 12.0);
                let i = cell(s);
                cs[i].at(fr(s));
                let kz = wk - 0.75;
                if !blocked {
                    if (dist != "phoco" || j % 3 == 1) && j % 2 == 0 { out.solids.push((world.transform_point3(fr(s).transform_point3(vec3(0.0, 0.0, kz))), 0.25)); let b = if ed.kind == MAIN { 1.15 } else { 0.92 }; tree(&mut cs[i], &mut r, vec3(0.0, KERB, kz), b); }
                    else if r.p(0.75) { // hàng xe máy đỗ
                        let q = 2 + r.n(4);
                        for t in 0..q { let c = hex(r.pick(&[0xc83a2c, 0x2a4f9a, 0xe8e6e0, 0x2b2c30, 0x8a8f94, 0x7f1f34, 0x3f7f6f])); let y = r.r(-0.12, 0.12); let p = vec3(t as f32 * 0.72 + 1.6, KERB, kz - 0.55); cs[i].prop("xe_trang", p, y + 2.75, 1.0, c, 48.0); cs[i].prop("banh_do", p, y + 2.75, 1.0, Vec3::ONE, 48.0); let b = p; cs[i].block(b + vec3(-0.2, 0.0, -0.7), b + vec3(0.2, 0.9, 0.7)); }
                    }
                    if r.p(0.16) && wk > 2.0 { stall(&mut cs[i], &mut r, vec3(-2.6, KERB, kz - 0.35)); out.stalls.push(world.transform_point3(fr(s).transform_point3(vec3(-2.6, 0.0, kz)))); }
                }
                j += 1; s += gap * r.r(0.4, 0.62);
            }
        }
    }
    // ---- cột điện và bó dây một bên phố, đèn đường
    if !alley || len > 60.0 {
        let side = if e % 2 == 0 { 1.0f32 } else { -1.0 };
        let mut prev: Option<Vec3> = None;
        for (j, (s, z)) in poles(map, e).into_iter().enumerate() {
            out.solids.push((world.transform_point3(vec3(s, 0.0, z)), 0.16));
            let i = cell(s);
            cs[i].at(Affine3A::IDENTITY);
            let p = vec3(s, if alley { 0.0 } else { KERB }, z);
            let c = hex(0xa39d92);
            let head = p + vec3(0.0, 7.6, -side * 2.3);
            cs[i].both(|k| { k.mat(0, lay::CONCRETE, 0.5); k.rod(p, p + Vec3::Y * 8.6, 0.16, 0.11, 8, c); k.mat(0, 0, 1.0); k.bx(p + Vec3::Y * 7.9, vec3(0.08, 0.08, 1.5), hex(0x6a665e), ""); k.bx(p + Vec3::Y * 7.3, vec3(0.08, 0.08, 1.2), hex(0x6a665e), "");
                k.rod(p + Vec3::Y * 7.2, head + Vec3::Y * 0.12, 0.035, 0.03, 5, hex(0x8b8f93)); k.bx(head + Vec3::Y * 0.1, vec3(0.22, 0.10, 0.6), hex(0x8b8f93), "y"); k.mat(kind::LAMP, 0, 1.0).glow(1.0); k.bx(head + Vec3::Y * 0.035, vec3(0.18, 0.04, 0.5), vec3(1.0, 0.86, 0.62), ""); });
            cs[i].light(head, -Vec3::Y, LAMP_C);
            let k = &mut cs[i].near;
            k.mat(0, 0, 1.0);
            // hộp công tơ, cuộn cáp
            for q in 0..3 + r.n(3) { k.bx(p + vec3(r.r(-0.1, 0.1), 3.4 + q as f32 * 0.42, -side * 0.2 * if q % 2 == 0 { 1.0 } else { -1.0 }), vec3(0.24, 0.36, 0.17), hex(0xb9b6ac), ""); }
            let k = &mut cs[i].det; k.mat(0, 0, 1.0);
            for q in 0..3 { let y = 5.9 + q as f32 * 0.35; for a in 0..10 { let f = |a: i32| { let (s, c) = (a as f32 * 0.6283).sin_cos(); p + vec3(c * 0.34, y + s * 0.34, 0.16 * -side) }; k.rod(f(a), f(a + 1), 0.022, 0.022, 3, hex(0x1b1b1c)); } }
            let hang: [(f32, f32, f32); 11] = [(7.95, 0.68, 0.012), (7.95, 0.25, 0.012), (7.95, -0.25, 0.012), (7.95, -0.68, 0.012), (7.35, 0.5, 0.016), (7.35, 0.0, 0.03), (7.35, -0.5, 0.016), (6.6, 0.1, 0.045), (6.35, -0.08, 0.035), (6.1, 0.05, 0.028), (5.85, 0.0, 0.02)];
            if let Some(o) = prev { for (y, dz, t) in hang { let sag = 0.35 + (8.0 - y) * 0.16 + r.f() * 0.15; let k = if t > 0.02 { &mut cs[i].near } else { &mut cs[i].det }; k.mat(0, 0, 1.0); wire(k, o + vec3(0.0, y, dz), p + vec3(0.0, y, dz), sag, t, hex(0x202022), if t > 0.02 { 8 } else { 6 }); }
                let far = &mut cs[i].far; far.mat(0, 0, 1.0); wire(far, o + vec3(0.0, 6.5, 0.0), p + vec3(0.0, 6.5, 0.0), 0.6, 0.05, hex(0x202022), 4); }
            prev = Some(p);
            // dây sang nhà đối diện, đèn lồng phố cổ
            if dist == "phoco" || ed.name == "Hàng Mã" { for q in 0..2 { let s2 = s + 6.0 + q as f32 * 11.0; if s2 > len - nb { break; } let i = cell(s2); cs[i].at(Affine3A::IDENTITY); let (a, b) = (vec3(s2, 5.6, front_z(hw, wk)), vec3(s2 + 1.0, 5.6, -front_z(hw, wk)));
                cs[i].both(|k| { k.mat(0, 0, 1.0); wire(k, a, b, 0.55, 0.010, hex(0x2a2522), 7); });
                for t in 1..6 { let u = t as f32 / 6.0; let p = a.lerp(b, u) - Vec3::Y * (0.55 * 4.0 * u * (1.0 - u) + 0.42); let c = [0xd8241c, 0xe0901a, 0xd8241c][t % 3]; cs[i].both(|k| lantern(k, p, 0.27, hex(c))); let lc = if c == 0xe0901a { vec3(1.0, 0.62, 0.2) } else { vec3(1.0, 0.24, 0.10) }; cs[i].light(p, Vec3::ZERO, lc * 0.9); out.lanterns.push(world.transform_point3(p)); } } }
            else if ed.kind != ALLEY && j % 2 == 0 { // dây cờ phướn
                let i = cell(s + 3.0); cs[i].at(Affine3A::IDENTITY); let (a, b) = (vec3(s + 3.0, 6.0, hw + 0.2), vec3(s + 3.0, 6.0, -hw - 0.2));
                cs[i].both(|k| { k.mat(0, 0, 1.0); wire(k, a, b, 0.3, 0.008, hex(0x2a2522), 6); k.mat(kind::CLOTH, 0, 1.0); k.wind = 0.4; let q = (hw * 2.0 / 0.55) as i32; for t in 1..q { let u = t as f32 / q as f32; let p = a.lerp(b, u) - Vec3::Y * (1.2 * u * (1.0 - u)); let c = hex([0xd8241c, 0xf2c12e, 0x2f8f5b, 0x2f63b0][t as usize % 4]); let (x, y, z) = (p - Vec3::Z * 0.17, p + Vec3::Z * 0.17, p - Vec3::Y * 0.42); for f in [false, true] { let (x, y) = if f { (y, x) } else { (x, y) }; let n = (y - x).cross(z - x).normalize(); let i = k.vert(x, n, Vec2::ZERO, c); k.vert(y, n, Vec2::ZERO, c); k.vert(z, n, Vec2::ZERO, c); k.m.i.extend([i, i + 1, i + 2]); } } });
            }
        }
    }
    out.cells = finish(cs, map, e, &world, &mut out.lights, len);
    out
}
/// dãy nhà ống quay mặt về +Z, làm nền cho cảnh nhìn gần
pub fn row(half: f32, night: bool, seed: u64, at_: Vec3) -> Mesh {
    let _ = night; let mut r = Rng::new(seed * 17 + 3);
    let mut c = Ctx { near: Kit::new(), det: Kit::new(), far: Kit::new(), tiny: Kit::new(), leaf: Kit::new(), props: vec![], occ: vec![], lights: vec![], base: Affine3A::IDENTITY, flip: false };
    let mut x = -half; while x < half { let w = r.r(3.4, 5.2); let h = plan(&mut r, w, "phoco", 1, 60); c.at(Affine3A::from_translation(vec3(x + w * 0.5, -KERB, 0.0))); house(&mut c, &h, false); x += w; }
    let mut s = -half; while s < half { c.lights.push(Light { p: vec3(s, 6.8, 5.0), n: -Vec3::Y, c: LAMP_C }); s += 15.0; }
    let mut m = c.near.m; let n = m.v.len() as u32; m.v.extend(c.det.m.v); m.i.extend(c.det.m.i.iter().map(|i| i + n));
    shade(&mut m, &c.occ, &c.lights, &mut Default::default());
    for v in &mut m.v { v.pos = (Vec3::from(v.pos) + at_).into(); } m
}
fn front_z(hw: f32, wk: f32) -> f32 { hw + wk }

fn stall(cx: &mut Ctx, r: &mut Rng, p: Vec3) {
    cx.prop("ban", p, 0.0, 0.8, vec3(0.8, 0.9, 1.0), 60.0);
    cx.prop("an_tra", p + vec3(0.12, 0.41, 0.1), 0.0, 1.0, Vec3::ONE, 25.0); cx.prop("an_lo_keo", p + vec3(-0.2, 0.41, 0.0), 0.0, 1.0, Vec3::ONE, 25.0);
    let st = if r.p(0.5) { "ghe_do" } else { "ghe_xanh" };
    for i in 0..4 { let a = i as f32 * 1.571 + 0.7; let q = p + vec3(a.cos() * 0.85, 0.0, a.sin() * 0.85); cx.prop(st, q, 0.0, 1.0, Vec3::ONE, 60.0); if r.p(0.55) { let n = r.n(10); let yaw = (p.x - q.x).atan2(p.z - q.z); cx.prop(&format!("ngoi{n}"), q, yaw, 1.0, Vec3::ONE, 80.0); } }
    // ô che
    let c = hex(r.pick(&[0xc8372c, 0x2f63b0, 0x2f8f5b]));
    let q = p + vec3(0.0, 0.0, -0.55);
    cx.both(|k| { k.mat(0, 0, 1.0); k.rod(q, q + Vec3::Y * 2.35, 0.022, 0.022, 5, hex(0xc9ccce)); k.mat(kind::CLOTH, lay::CLOTH, 0.7);
        for i in 0..8 { let f = |i: i32| { let (s, cs) = (i as f32 * 0.7854).sin_cos(); q + vec3(cs * 1.35, 2.0, s * 1.35) }; let t = q + Vec3::Y * 2.45; let (a, b) = (f(i), f(i + 1)); let cc = if i % 2 == 0 { c } else { hex(0xf0ebdf) }; let n = (b - t).cross(a - t).normalize(); let s = k.vert(t, n, vec2(0.5, 0.0), cc); k.vert(b, n, vec2(1., 1.), cc); k.vert(a, n, vec2(0., 1.), cc); k.m.i.extend([s, s + 1, s + 2]); let s = k.vert(t, -n, vec2(0.5, 0.0), cc * 0.75); k.vert(a, -n, vec2(0., 1.), cc * 0.75); k.vert(b, -n, vec2(1., 1.), cc * 0.75); k.m.i.extend([s, s + 1, s + 2]); } });
    // biển nhỏ treo mép ô cho người đi xe thấy từ xa
    cx.both(|k| { for f in [1.0f32, -1.0] { k.mat(kind::SIGN, 0, 1.0).glow(0.55); let (x, z) = (vec3(0.52 * f, 0.0, 0.0), vec3(0.0, 0.0, 0.012 * f)); let o = q + vec3(0.0, 2.72, 0.0) + z; k.quad_uv(o - x - Vec3::Y * 0.19, o + x - Vec3::Y * 0.19, o + x + Vec3::Y * 0.19, o - x + Vec3::Y * 0.19, vec3(0.0, 0.0, f), sign_uv(40), Vec3::ONE); let (x, z) = (vec3(0.0, 0.0, -0.52 * f), vec3(0.012 * f, 0.0, 0.0)); let o = q + vec3(0.0, 2.72, 0.0) + z; k.quad_uv(o - x - Vec3::Y * 0.19, o + x - Vec3::Y * 0.19, o + x + Vec3::Y * 0.19, o - x + Vec3::Y * 0.19, vec3(f, 0.0, 0.0), sign_uv(40), Vec3::ONE); } });
    cx.block(q + vec3(-1.1, 2.0, -1.1), q + vec3(1.1, 2.3, 1.1));
    cx.light(q + Vec3::Y * 1.9, Vec3::ZERO, vec3(1.0, 0.82, 0.55) * 1.2);
}

// ------------------------------------------------------------------ ánh sáng tính sẵn
#[inline]
fn hit(b: &Bx, o: Vec3, inv: Vec3, tm: f32) -> bool {
    let (p, q) = ((b.a - o) * inv, (b.b - o) * inv);
    let (l, h) = (p.min(q).max_element(), p.max(q).min_element());
    h > l.max(0.02) && l < tm && l > -0.0
}
fn dirs() -> [Vec3; 18] { let mut d = [Vec3::Y; 18]; for (i, o) in d.iter_mut().enumerate() { let u = (i as f32 + 0.5) / 18.0; let a = i as f32 * 2.39996; let s = u.sqrt(); *o = vec3(a.cos() * s, (1.0 - u).sqrt(), a.sin() * s); } d }

pub type Memo = std::collections::HashMap<[i16; 6], ([u8; 4], u8)>;
pub fn shade(m: &mut Mesh, occ: &[Bx], lights: &[Light], memo: &mut Memo) {
    let ds = dirs();
    // hộp và đèn gần từng ô 2 m, gom một lần
    let mut bins: std::collections::HashMap<[i16; 3], (Vec<Bx>, Vec<Light>)> = Default::default();
    for v in &mut m.v {
        let n = vec3(v.nrm[0] as f32, v.nrm[1] as f32, v.nrm[2] as f32) / 127.0;
        let q = Vec3::from(v.pos);
        if v.mat[0] == kind::LAMP { continue; }
        let key = [(q.x * 6.0).round() as i16, (q.y * 6.0).round() as i16, (q.z * 6.0).round() as i16, v.nrm[0] as i16 / 40, v.nrm[1] as i16 / 40, v.nrm[2] as i16 / 40];
        if let Some((l, a)) = memo.get(&key) { v.lit[..3].copy_from_slice(&l[..3]); v.col[3] = *a; continue; }
        let g = (q / 2.0).floor();
        let (near, lit) = bins.entry([g.x as i16, g.y as i16, g.z as i16]).or_insert_with(|| {
            let c = (g + Vec3::splat(0.5)) * 2.0;
            let mut n: Vec<(f32, Bx)> = occ.iter().filter_map(|b| { let d = c.clamp(b.a, b.b).distance(c); let s = b.b - b.a; (b.b.y > q.y - 1.0 && d < (s.max_element() * 2.2).min(24.0) + 1.7).then_some((d / s.length(), *b)) }).collect();
            n.sort_by(|a, b| a.0.total_cmp(&b.0));
            (n.into_iter().map(|b| b.1).collect(), lights.iter().filter(|l| l.p.distance_squared(c) < (l.c.max_element() * 26.0 + 14.0)).copied().collect())
        });
        let leaf = v.mat[0] == kind::LEAF;
        let o = q + n * 0.05;
        // độ thoáng: tỉ lệ tia hướng lên không bị chắn
        let u = if n.y.abs() > 0.95 { Vec3::X } else { Vec3::Y }.cross(n).normalize_or_zero();
        let w = n.cross(u);
        let (mut open, mut tot) = (0.0f32, 0.0f32);
        for d in &ds {
            let d = u * d.x + n * d.y + w * d.z;
            if d.y < 0.02 { continue; }
            tot += 1.0;
            let i = 1.0 / (d + Vec3::splat(1e-6));
            if !near.iter().any(|b| hit(b, o, i, 60.0)) { open += 1.0; }
        }
        let mut a = if tot > 0.0 { open / tot } else { 0.25 };
        if leaf { a = a.max(0.35); }
        let mut e = Vec3::ZERO;
        for l in lit.iter() {
            let d = l.p - o; let r2 = d.length_squared(); let dl = d / r2.sqrt();
            let mut f = if leaf { 0.5 + 0.5 * n.dot(dl).max(0.0) } else { (n.dot(dl) * 0.85 + 0.15).max(0.0) };
            if l.n != Vec3::ZERO { f *= (-l.n.dot(dl) * 1.1 + 0.12).clamp(0.0, 1.0); }
            if f < 0.01 { continue; }
            let i = 1.0 / (dl + Vec3::splat(1e-6));
            if near.iter().any(|b| hit(b, o, i, r2.sqrt() - 0.12)) { continue; }
            e += l.c * f / (r2 + 0.35);
        }
        e = e * 2.1 * (0.55 + 0.45 * a.max(0.3)) + Vec3::splat(0.0);
        let c = (e / 6.0).min(Vec3::ONE);
        v.lit[0] = b8(c.x.sqrt()); v.lit[1] = b8(c.y.sqrt()); v.lit[2] = b8(c.z.sqrt());
        v.col[3] = b8(a);
        memo.insert(key, (v.lit, v.col[3]));
    }
}

fn finish(cs: Vec<Ctx>, map: &Map, e: usize, world: &Affine3A, lights: &mut Vec<Light>, len: f32) -> Vec<Cell> {
    // hộp che và đèn của cả đoạn, dùng chung cho mọi ô
    let occ: Vec<Bx> = cs.iter().flat_map(|c| c.occ.iter().copied()).collect();
    let ls: Vec<Light> = cs.iter().flat_map(|c| c.lights.iter().copied()).collect();
    for l in &ls { lights.push(Light { p: world.transform_point3(l.p), n: world.transform_vector3(l.n), c: l.c }); }
    let inv = world.inverse();
    let ed = &map.edges[e];
    let mut ls = ls;
    if ed.kind == BRIDGE { ls.extend(lamps(map, e).iter().map(|l| Light { p: inv.transform_point3(l.p), n: l.n, c: l.c })); lights.extend(lamps(map, e)); }
    for nd in [ed.a, ed.b] { for o in &map.adj[nd] { if *o != e { for l in lamps(map, *o) { let p = inv.transform_point3(l.p); if p.distance(inv.transform_point3(map.nodes[nd])) < 40.0 { ls.push(Light { p, n: l.n, c: l.c }); } } } } }
    let n = cs.len();
    cs.into_iter().enumerate().map(|(i, c)| {
        let _ = c.flip;
        let mid = len * (i as f32 + 0.5) / n as f32;
        let span = len / n as f32 * 0.5 + 24.0;
        let oc: Vec<Bx> = occ.iter().filter(|b| b.b.x > mid - span && b.a.x < mid + span).copied().collect();
        let lc: Vec<Light> = ls.iter().filter(|b| (b.p.x - mid).abs() < span).copied().collect();
        let mut o = Cell { near: c.near.m, det: c.det.m, far: c.far.m, tiny: c.tiny.m, leaf: c.leaf.m, props: c.props, ..Default::default() };
        let mut memo = Default::default();
        for m in [&mut o.near, &mut o.far, &mut o.det, &mut o.leaf, &mut o.tiny] {
            shade(m, &oc, &lc, &mut memo);
            for v in &mut m.v { v.pos = world.transform_point3(Vec3::from(v.pos)).into(); v.nrm = n8(world.transform_vector3(vec3(v.nrm[0] as f32, v.nrm[1] as f32, v.nrm[2] as f32)).normalize_or_zero()); }
        }
        for p in &mut o.props { p.xf = *world * p.xf; }
        o.c = world.transform_point3(vec3(mid, 6.0, 0.0));
        o.r = 32.0;
        o
    }).collect()
}
/// phần lòng khối nhà phía sau dãy mặt phố: nhà cao thấp lô nhô
pub fn fill(map: &Map, i: i32, j: i32) -> Mesh {
    let c = vec3(-840.0 + (i as f32 + 0.5) * 140.0, 0.0, -1400.0 + (j as f32 + 0.5) * 140.0);
    let mut k = Kit::new();
    let mut r = Rng::new((i * 100 + j) as u64 + 999);
    for a in -3..=3 { for b in -3..=3 {
        let p = c + vec3(a as f32 * 13.0, 0.0, b as f32 * 13.0);
        let w = vec2(r.r(7.0, 11.5), r.r(7.0, 11.5));
        let h = r.r(6.0, 15.0) + if r.p(0.10) { r.r(8.0, 26.0) } else { 0.0 };
        let ok = [-1.0f32, 1.0].iter().all(|x| [-1.0f32, 1.0].iter().all(|z| { let q = p + vec3(x * w.x * 0.5, 0.0, z * w.y * 0.5); map.near_edges(q).iter().all(|e| map.project(q, *e).dist > map.half(*e) + 15.0) && !map.water(vec2(q.x, q.z), 8.0) && !map.in_reserved(q) }));
        if !ok || map.river_dist(vec2(p.x, p.z)) < 120.0 || map.near_edges(p).is_empty() { continue; }
        let col = hex(r.pick(WALLS[4].1));
        k.mat(0, lay::PLASTER, 0.2);
        k.bx(p + Vec3::Y * h * 0.5, vec3(w.x, h, w.y), col, "yY");
        k.mat(0, lay::SHUTTER, 0.4);
        k.bx(p + Vec3::Y * (h + 0.1), vec3(w.x, 0.2, w.y), hex(r.pick(&[0xa8463a, 0x8d8a83, 0x3f6f93, 0x8d8a83])), "y");
        for f in 1..(h / 3.3) as i32 { for s in 0..4 { let (d, hw, dw) = [(Vec3::Z, w.y, w.x), (-Vec3::Z, w.y, w.x), (Vec3::X, w.x, w.y), (-Vec3::X, w.x, w.y)][s]; let u = Vec3::Y.cross(d); let q = p + d * (hw * 0.5 + 0.02) + Vec3::Y * (f as f32 * 3.3 + 1.6); for x in [-0.25f32, 0.25] { let g = if r.p(0.35) { 0.5 } else { 0.0 }; k.mat(kind::WINDOW, 0, 1.0).glow(g).shine(0.4); let m = q + u * (x * dw); k.quad_uv(m - u * 0.7 - Vec3::Y * 0.7, m + u * 0.7 - Vec3::Y * 0.7, m + u * 0.7 + Vec3::Y * 0.7, m - u * 0.7 + Vec3::Y * 0.7, d, [vec2(0., 1.), vec2(1., 1.), vec2(1., 0.), vec2(0., 0.)], vec3(1.0, 0.84, 0.58)); } } }
    } }
    // mặt đất: thấp dần xuống mép nước
    for v in &mut k.m.v { v.col[3] = b8((0.45 + v.pos[1] * 0.045).min(0.95)); }
    let nw = 28;
    let st = 140.0 / nw as f32;
    let base = k.m.v.len() as u32;
    k.mat(0, lay::GRASS, 0.25);
    for b in 0..=nw { for a in 0..=nw {
        let p = c + vec3(a as f32 * st - 70.0, 0.0, b as f32 * st - 70.0);
        let q = vec2(p.x, p.z);
        let d = (map.river_dist(q) - map.river_w * 0.5).min(map.lakes.iter().map(|(c, r)| (((q - *c) / *r).length() - 1.0) * r.min_element()).fold(1e9, f32::min));
        let y = -0.06 - 3.0 * (1.0 - ((d + 6.0) / 10.0).clamp(0.0, 1.0));
        let near = 1.0 - (d / 60.0).clamp(0.0, 1.0);
        let col = hex(0x8f897c).lerp(hex(0x8d9080), near);
        let col = if near > 0.0 { col } else { hex(0x9b958a) };
        let (l, r) = if near > 0.0 { (lay::GRASS, 0.25) } else { (lay::CONCRETE, 0.2) }; k.layer = l;
        k.vert(vec3(p.x, y, p.z), Vec3::Y, vec2(p.x, p.z) * r, col);
    } }
    for b in 0..nw { for a in 0..nw { let i = base + b * (nw + 1) + a; k.m.i.extend([i, i + nw + 1, i + nw + 2, i, i + nw + 2, i + 1]); } }
    k.m
}
