//! Đồng hồ xe vẽ bằng Rust: tốc độ, xăng, bốc đầu. Phần còn lại do kịch bản vẽ. Đơn vị là màn hình 1920×1080.
use crate::game::*;
use crate::sim::*;
use crate::ui::*;
use glam::*;

const INK: u32 = 0x14110f;
const GOLD: u32 = 0xffce54;
const RED: u32 = 0xe5402f;
fn c(h: u32, a: f32) -> Vec4 { vec4((h >> 16 & 255) as f32, (h >> 8 & 255) as f32, (h & 255) as f32, a * 255.0) / 255.0 }

pub fn draw(u: &mut Ui, g: &Game, on: bool) {
    let z = g.k.view.at("size").v2(); let (w, h) = (z.x, z.y); let b = &g.b;
    if on {
        // mưa phùn: vệt mảnh xiên theo gió xe
        if g.rain > 0.02 { let v = (b.v / 20.0).min(1.0); for i in 0..150 { let f = |k: f32| { let x = (i as f32 * 12.9898 + k * 78.233).sin() * 43758.547; x - x.floor() }; let t = (g.clock as f32 * (1.1 + f(1.0) * 0.9 + v * 0.8) + f(2.0)).fract(); let x0 = f(3.0 + (g.clock as f32 * 0.7 + f(2.0)).floor()) * w; let dx = (x0 - w * 0.5) / w * (0.25 + v * 1.4); let l = 14.0 + f(4.0) * 26.0 + v * 26.0; let p = vec2(x0 + dx * t * h * 0.6, t * (h + 80.0) - 40.0); u.seg(p, p + vec2(dx * l, l), 1.4, c(0xdfe8f2, (0.10 + f(5.0) * 0.16) * g.rain)); } }
        if g.mini.on { mini(u, g, vec2(w - 162.0, 162.0), 138.0); }
        let r = 104.0; let ce = vec2(w - 30.0 - r, h - 30.0 - r); let kmh = b.v.abs() * 3.6;
        u.glow(ce - r - 10.0, Vec2::splat(r * 2.0 + 20.0), r + 10.0, c(0, 0.45), 26.0); u.fill(ce - r, Vec2::splat(r * 2.0), r, c(INK, 0.80)); u.ring(ce - r, Vec2::splat(r * 2.0), r, 2.0, c(0xffffff, 0.16));
        let p = |v: f32, q: f32| { let a = (135.0 + 270.0 * (v / 120.0).clamp(0.0, 1.0)).to_radians(); ce + vec2(a.cos(), a.sin()) * q };
        for i in 0..60 { let v = i as f32 * 2.0; u.seg(p(v, r - 14.0), p(v + 1.55, r - 14.0), 9.0, if v < kmh { c(if v > 80.0 { RED } else { GOLD }, 1.0) } else { c(0xffffff, 0.13) }); }
        u.text(&format!("{kmh:.0}"), ce + vec2(0.0, 12.0), 2, 62.0, Vec4::ONE, 0.5); u.text("km/h", ce + vec2(0.0, 35.0), 1, 16.0, c(0xffffff, 0.6), 0.5);
        let f = (b.fuel / TANK).clamp(0.0, 1.0); let low = f < 0.15; let q = ce + vec2(-46.0, 58.0);
        u.fill(q, vec2(92.0, 9.0), 4.5, c(0xffffff, 0.17)); if !low || (g.t * 5.0).sin() > -0.2 { u.fill(q, vec2((92.0 * f).max(6.0), 9.0), 4.5, c(if low { RED } else { 0x7fd98a }, 1.0)); }
        u.text(&format!("xăng {:.1} L", b.fuel), ce + vec2(0.0, 86.0), 1, 15.0, c(if low { 0xff9a80 } else { 0xffffff }, 0.85), 0.5);
        if b.wh_t > 0.35 { let (x, y) = (w * 0.5, h * 0.25); for o in [vec2(2.0, 2.0), vec2(-2.0, 2.0)] { u.text(&format!("BỐC ĐẦU  {:.0} m", b.wh_d), vec2(x, y) + o, 2, 42.0, c(INK, 0.8), 0.5); } u.text(&format!("BỐC ĐẦU  {:.0} m", b.wh_d), vec2(x, y), 2, 42.0, c(GOLD, 1.0), 0.5);
            let (bw, k) = (300.0, (b.pitch / 1.36).clamp(0.0, 1.0)); let q = vec2(x - bw * 0.5, y + 20.0); u.fill(q, vec2(bw, 10.0), 5.0, c(INK, 0.65)); u.fill(q + vec2(bw * 0.40, 0.0), vec2(bw * 0.36, 10.0), 5.0, c(0x7fd98a, 0.8)); u.fill(q + vec2(bw * 0.88, 0.0), vec2(bw * 0.12, 10.0), 5.0, c(RED, 0.85)); u.fill(q + vec2(bw * k - 3.0, -6.0), vec2(6.0, 22.0), 3.0, Vec4::ONE); }
        let hint: Option<(&str, String)> = if g.filling > 0.0 { Some(("E", format!("{:.2} lít   {}", g.filling, hud_money((g.filling * PRICE) as i32)))) } else if g.at_pump.is_some() && b.fuel < TANK - 0.05 { Some(("E", if b.v.abs() < 1.0 { format!("giữ để đổ xăng, đầy bình hết {}", hud_money(((TANK - b.fuel) * PRICE / 1000.0).round() as i32 * 1000)) } else { "dừng xe để đổ xăng".into() })) } else if b.dry && b.v.abs() < 2.0 { Some(("E", format!("giữ để mua chai xăng ven đường ({}), hoặc dắt xe tới cây xăng", hud_money(BOTTLE as i32)))) } else { None };
        if let Some((k, t)) = hint { let tw: f32 = t.chars().map(|x| u.adv(x, 1, 22.0)).sum(); let all = tw + 84.0; let q = vec2(w * 0.5 - all * 0.5, h - 250.0); u.fill(q, vec2(all, 52.0), 16.0, c(INK, 0.82)); u.fill(q + 10.0, vec2(34.0, 32.0), 7.0, c(0xffffff, 0.94)); u.text(k, q + vec2(27.0, 33.0), 2, 20.0, c(INK, 1.0), 0.5); u.text(&t, q + vec2(60.0, 34.0), 1, 22.0, Vec4::ONE, 0.0); }
        if g.help > 0.0 { let rows = [("W A S D", "ga, lái, phanh và lùi (hoặc phím mũi tên)"), ("Shift", "vọt ga hết cỡ"), ("Space", "giữ kèm ga để bốc đầu, nhả ra để hạ"), ("X", "phanh gấp"), ("H", "bóp còi"), ("C", "đổi góc nhìn, giữ chuột kéo để ngó quanh"), ("B", "nhìn lại sau"), ("E", "đổ xăng khi đứng ở cây xăng"), ("F2  F3  F11", "mức đồ họa, thông số, toàn màn hình")]; let q = vec2(w * 0.5 - 330.0, 130.0); u.fill(q, vec2(660.0, rows.len() as f32 * 38.0 + 28.0), 18.0, c(INK, 0.86)); for (i, (k, t)) in rows.iter().enumerate() { let y = q.y + 42.0 + i as f32 * 38.0; u.text(k, vec2(q.x + 28.0, y), 2, 20.0, c(GOLD, 1.0), 0.0); u.text(t, vec2(q.x + 190.0, y), 0, 20.0, Vec4::ONE, 0.0); } }
    }
    if g.debug { let q = g.g.q; for (i, t) in [format!("{:.0} khung/giây   {:.1} ms", g.fps, g.ms), g.g.gpu.clone(), format!("mức {}  nét {:.0} %  khử răng cưa {}x", g.level, q.scale * 100.0, q.msaa), format!("{} nghìn tam giác, {} lượt, chờ {}", g.g.tris / 1000, g.g.calls, g.w.todo), format!("xe {} người {}", g.life.cars.len(), g.life.peds.len())].iter().enumerate() { let p = vec2(24.0, 360.0 + i as f32 * 24.0); u.text(t, p + 1.5, 1, 18.0, c(0, 0.9), 0.0); u.text(t, p, 1, 18.0, c(0xa8ffb0, 1.0), 0.0); } }
}

/// bản đồ nhỏ tròn, hướng xe luôn chỉ lên; đường đỏ là chỗ đông, xanh ngọc là tuyến dẫn
fn mini(u: &mut Ui, g: &Game, ce: Vec2, r: f32) {
    let b = &g.b; let k = r / 230.0; let (f, x) = (vec2(b.yaw.sin(), b.yaw.cos()), vec2(-b.yaw.cos(), b.yaw.sin()));
    let at = |p: Vec3| { let d = vec2(p.x - b.pos.x, p.z - b.pos.z); vec2(d.dot(x), -d.dot(f)) * k };
    u.glow(ce - r - 4.0, Vec2::splat(r * 2.0 + 8.0), r + 4.0, c(0, 0.4), 14.0); u.fill(ce - r, Vec2::splat(r * 2.0), r, c(0x151214, 0.90));
    let ri = r - 3.0;
    let mut line = |u: &mut Ui, a: Vec2, b: Vec2, t: f32, col: Vec4| { // cắt theo vòng tròn
        let d = b - a; let q = d.length_squared(); if q < 1e-4 { return; } let h = a.dot(d) / q; let s = h * h - (a.length_squared() - ri * ri) / q; if s <= 0.0 { return; } let s = s.sqrt(); let (m, n) = ((-h - s).max(0.0), (-h + s).min(1.0)); if m < n { u.seg(ce + a + d * m, ce + a + d * n, t, col); } };
    let v3 = |p: Vec2| vec3(p.x, 0.0, p.y);
    for q in g.map.river.windows(2) { let (a, b) = (at(v3(q[0])), at(v3(q[1]))); let n = (b - a).normalize_or(Vec2::X).perp(); let t = g.map.river_w * k; let m = (t / 6.0).ceil().max(1.0) as i32; for i in 0..=m { let o = n * (i as f32 / m as f32 - 0.5) * t; line(u, a + o, b + o, 7.5, c(0x4b3c30, 1.0)); } }
    for (o, z) in &g.map.lakes { let p = at(v3(*o)); let lr = z.x * k; if p.length() > ri + lr { continue; } if p.length() + lr < ri { u.fill(ce + p - lr, Vec2::splat(lr * 2.0), lr, c(0x3c5a50, 1.0)); } else {
        let q: Vec<Vec2> = (0..48).map(|i| { let a = i as f32 * std::f32::consts::TAU / 48.0; let q = p + vec2(a.cos(), a.sin()) * lr; ce + if q.length() > ri { q.normalize() * ri } else { q } }).collect(); u.poly(&q, c(0x3c5a50, 1.0)); } }
    for (i, e) in g.map.edges.iter().enumerate() { if e.hidden && !g.mini.known.contains(&i) { continue; }
        let (a, b) = (at(g.map.nodes[e.a]), at(g.map.nodes[e.b])); let j = ((g.mini.jam.get(i).copied().unwrap_or(0.0) - 0.45) * 2.0).clamp(0.0, 1.0);
        let col = c([0xcfc6b8, 0xcfc6b8, 0xb48f5a, 0xe0b070][e.kind.min(3)], 1.0).lerp(c(0xe04040, 1.0), j); line(u, a, b, [6.0, 4.0, 2.5, 6.0][e.kind.min(3)], col); }
    for q in g.mini.route.windows(2) { line(u, at(q[0]), at(q[1]), 12.0, c(0x0b3d46, 1.0)); }
    for q in g.mini.route.windows(2) { line(u, at(q[0]), at(q[1]), 8.0, c(0x38e0f2, 1.0)); }
    let mut dot = |u: &mut Ui, p: Vec2, r: f32, col: Vec4| { u.fill(ce + p - r - 2.0, Vec2::splat(r * 2.0 + 4.0), r + 2.0, c(0, 1.0)); u.fill(ce + p - r, Vec2::splat(r * 2.0), r, col); };
    for q in &g.map.pumps { let p = at(q.pos); if p.length() < ri - 6.0 { dot(u, p, 4.5, c(0xff4030, 1.0)); } }
    for (p, col) in &g.mini.marks { let p = at(*p); let p = if p.length() > r - 12.0 { p.normalize() * (r - 12.0) } else { p }; dot(u, p, 8.0, *col); }
    u.poly(&[ce + vec2(0.0, -14.0), ce + vec2(9.0, 9.0), ce + vec2(0.0, 4.0), ce + vec2(-9.0, 9.0)], c(GOLD, 1.0));
    u.ring(ce - r, Vec2::splat(r * 2.0), r, 2.0, c(0xffffff, 0.5));
}
