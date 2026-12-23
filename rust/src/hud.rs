//! Bảng thông tin khi chạy: đồng hồ, xăng, bản đồ nhỏ, tiền, nhắc việc.
use crate::game::*;
use crate::sim::*;
use crate::ui::*;
use glam::*;

const INK: u32 = 0x14110f;
const GOLD: u32 = 0xffce54;
const RED: u32 = 0xe5402f;

pub fn loading(u: &mut Ui, k: f32) {
    let (w, h) = (u.w, u.h);
    u.text("Chạy Tết", w * 0.5, h * 0.46, BOLD, 54.0, c(GOLD, 1.0), 0.5);
    u.text("đang dựng phố xá quanh phòng trọ…", w * 0.5, h * 0.46 + 34.0, REG, 16.0, c(0xffffff, 0.7), 0.5);
    u.rect(w * 0.5 - 150.0, h * 0.56, 300.0, 6.0, 3.0, c(0xffffff, 0.15));
    u.rect(w * 0.5 - 150.0, h * 0.56, 300.0 * k.max(0.02), 6.0, 3.0, c(RED, 1.0));
}
fn key(u: &mut Ui, x: f32, y: f32, k: &str) -> f32 { let w = u.width(k, SEMI, 13.0) + 16.0; u.rect(x, y - 15.0, w, 21.0, 5.0, c(0xffffff, 0.92)); u.text(k, x + 8.0, y, SEMI, 13.0, c(INK, 1.0), 0.0); w }

pub fn draw(u: &mut Ui, g: &Game) {
    let (w, h) = (u.w, u.h);
    let b = &g.b;
    // ---- đồng hồ tốc độ
    let (cx, cy, r) = (w - 118.0, h - 112.0, 78.0);
    u.shadow(cx - r, cy - r, r * 2.0, r * 2.0, r, 0.35);
    u.dot(vec2(cx, cy), r, c(INK, 0.72));
    let kmh = b.v.abs() * 3.6;
    let ang = |v: f32| (135.0 + 270.0 * (v / 120.0).clamp(0.0, 1.0)).to_radians();
    let on = |a: f32, q: f32| vec2(cx + a.cos() * q, cy + a.sin() * q);
    for i in 0..60 { let v = i as f32 * 2.0; let a = ang(v); let z = ang(v + 1.6); let lit = v < kmh; let col = if v > 80.0 { RED } else { GOLD }; u.line(on(a, r - 9.0), on(z, r - 9.0), 6.0, if lit { c(col, 1.0) } else { c(0xffffff, 0.13) }); }
    u.text(&format!("{kmh:.0}"), cx, cy + 10.0, BOLD, 46.0, c(0xffffff, 1.0), 0.5);
    u.text("km/h", cx, cy + 28.0, SEMI, 12.0, c(0xffffff, 0.6), 0.5);
    // xăng
    let f = b.fuel / TANK; let low = f < 0.15;
    let blink = !low || (g.t * 5.0).sin() > -0.2;
    let (fx, fy) = (cx - 34.0, cy + 46.0);
    u.rect(fx, fy, 68.0, 7.0, 3.5, c(0xffffff, 0.16));
    if blink { u.rect(fx, fy, 68.0 * f.max(0.04), 7.0, 3.5, c(if low { RED } else { 0x7fd98a }, 1.0)); }
    u.text(&format!("xăng {:.1} L", b.fuel), cx, fy + 21.0, SEMI, 11.0, c(if low { 0xff9a80 } else { 0xffffff }, 0.8), 0.5);
    // ---- tiền, giờ
    let s = hud_money(g.money); u.text_s(&s, w - 28.0, 46.0, BOLD, 28.0, c(0xffffff, 1.0), 1.0);
    let hh = g.hour as i32; let mm = ((g.hour - hh as f32) * 60.0) as i32;
    u.text_s(&format!("{hh:02}:{mm:02}  ·  23 tháng Chạp"), w - 28.0, 68.0, SEMI, 14.0, c(0xffe9c0, 1.0), 1.0);
    map_small(u, g);
    // ---- bốc đầu
    if b.wh_t > 0.35 {
        let x = w * 0.5; let y = h * 0.24;
        u.text_s(&format!("BỐC ĐẦU  {:.0} m", b.wh_d), x, y, BOLD, 30.0, c(GOLD, 1.0), 0.5);
        let (bw, k) = (220.0, (b.pitch / 1.36).clamp(0.0, 1.0));
        u.rect(x - bw * 0.5, y + 14.0, bw, 8.0, 4.0, c(INK, 0.6)); u.rect(x - bw * 0.5 + bw * 0.40, y + 14.0, bw * 0.36, 8.0, 4.0, c(0x7fd98a, 0.75)); u.rect(x + bw * 0.38, y + 14.0, bw * 0.12, 8.0, 4.0, c(RED, 0.8));
        u.rect(x - bw * 0.5 + bw * k - 2.5, y + 9.0, 5.0, 18.0, 2.5, c(0xffffff, 1.0));
    }
    // ---- việc đang làm
    if let Ride::On { f, joy, .. } = &g.ride {
        let d = f.to_road.distance(b.pos);
        let t = format!("Chở khách về {}", f.place); let bw = u.width(&t, SEMI, 16.0).max(190.0) + 36.0; let x = w * 0.5 - bw * 0.5;
        u.shadow(x, 20.0, bw, 58.0, 14.0, 0.3); u.rect(x, 20.0, bw, 58.0, 14.0, c(INK, 0.74));
        u.text(&t, w * 0.5, 43.0, SEMI, 16.0, c(0xffffff, 1.0), 0.5);
        u.text(&format!("{d:.0} m   ·   {}", hud_money(f.pay)), w * 0.5, 62.0, REG, 13.0, c(0xffe0a0, 1.0), 0.5);
        u.rect(x + 16.0, 71.0, (bw - 32.0) * (joy / 100.0).clamp(0.0, 1.0), 3.0, 1.5, c(if *joy > 60.0 { 0x7fd98a } else if *joy > 30.0 { GOLD } else { RED }, 1.0));
    }
    // ---- nhắc phím theo tình huống
    let hint: Option<(&str, String)> = if g.filling > 0.0 { Some(("E", format!("{:.2} lít   {}", g.filling, hud_money((g.filling * PRICE) as i32)))) }
        else if g.at_pump.is_some() && b.fuel < TANK - 0.05 { Some(("E", if b.v.abs() < 1.0 { "giữ để đổ xăng RON 95".into() } else { "dừng xe để đổ xăng".into() })) }
        else if b.dry && b.v.abs() < 2.0 { Some(("W", "dắt xe tới cây xăng (chấm đỏ trên bản đồ)".into())) }
        else if matches!(g.ride, Ride::Free) && g.wait.iter().any(|f| f.at.distance(b.pos) < 22.0) { Some(("S", "dừng cạnh khách để đón".into())) } else { None };
    if let Some((k, t)) = hint { let tw = u.width(&t, SEMI, 16.0); let kw = u.width(k, SEMI, 13.0) + 16.0; let all = tw + kw + 34.0; let x = w * 0.5 - all * 0.5; let y = h - 74.0; u.shadow(x, y - 25.0, all, 38.0, 12.0, 0.3); u.rect(x, y - 25.0, all, 38.0, 12.0, c(INK, 0.76)); let q = key(u, x + 12.0, y - 1.0, k); u.text(&t, x + 22.0 + q, y, SEMI, 16.0, c(0xffffff, 1.0), 0.0); }
    // ---- lời nhắn
    for (i, t) in g.toasts.iter().rev().enumerate() { let a = (t.t * 2.0).min(1.0) * ((3.6 - t.t) * 6.0).min(1.0); u.text_s(&t.text, w * 0.5, h * 0.70 - i as f32 * 30.0, SEMI, 20.0, c(t.col, a), 0.5); }
    // ---- cách chơi
    if g.help > 0.0 {
        let a = g.help.min(1.0);
        let rows: [(&str, &str); 10] = [("W A S D", "ga, lái, phanh / lùi"), ("Shift", "vọt ga hết cỡ"), ("Space", "giữ kèm ga để bốc đầu, nhả để hạ"), ("X", "phanh gấp"), ("H", "bóp còi"), ("C", "đổi góc nhìn, kéo chuột để ngó quanh"), ("T", "tua thêm một giờ"), ("F2", "đổi mức đồ họa"), ("F11", "toàn màn hình"), ("F1", "ẩn / hiện bảng này")];
        let (x, y) = (28.0, 30.0); let hh = rows.len() as f32 * 26.0 + 20.0;
        u.rect(x, y, 392.0, hh, 14.0, c(INK, 0.72 * a));
        for (i, (k, t)) in rows.iter().enumerate() { let yy = y + 31.0 + i as f32 * 26.0; if a > 0.9 { key(u, x + 14.0, yy - 2.0, k); } u.text(t, x + 100.0, yy, REG, 15.0, c(0xffffff, a), 0.0); }
    }
    if g.debug { let q = g.g.q; for (i, t) in [format!("{:.0} khung/giây   {:.1} ms", g.fps, g.ms), g.g.gpu.clone(), format!("mức {}  nét {:.0} %  khử răng cưa {}x", g.level, q.scale * 100.0, q.msaa), format!("{} nghìn tam giác, {} lượt, chờ {}", g.g.tris / 1000, g.g.calls, g.w.todo), format!("{:.0}, {:.0}, {:.0}", b.pos.x, b.pos.z, b.yaw.to_degrees())].iter().enumerate() { u.text_s(t, 28.0, h - 300.0 + i as f32 * 18.0, SEMI, 13.0, c(0xffffff, 1.0), 0.0); } }
    if g.paused { u.rect(0.0, 0.0, w, h, 0.0, c(0x000000, 0.45)); u.text("Tạm dừng", w * 0.5, h * 0.46, BOLD, 44.0, c(0xffffff, 1.0), 0.5); u.text("bấm Esc để chạy tiếp", w * 0.5, h * 0.46 + 32.0, REG, 16.0, c(0xffffff, 0.8), 0.5); }
}

fn map_small(u: &mut Ui, g: &Game) {
    let r = 88.0; let ce = vec2(28.0 + r, u.h - 28.0 - r);
    u.shadow(ce.x - r, ce.y - r, r * 2.0, r * 2.0, r, 0.35);
    u.dot(ce, r, c(0x1b1815, 0.80));
    let b = &g.b; let k = r / (130.0 + b.v.abs() * 3.5);
    let (s, co) = (b.yaw + std::f32::consts::PI).sin_cos();
    let pr = |p: Vec3| { let d = p - b.pos; vec2(d.x * co - d.z * s, d.x * s + d.z * co) * k };
    // cắt đoạn thẳng theo vòng tròn
    let clip = |a: Vec2, z: Vec2, r: f32| -> Option<(Vec2, Vec2)> { let d = z - a; let (qa, qb, qc) = (d.length_squared(), 2.0 * a.dot(d), a.length_squared() - r * r); if qa < 1e-6 { return None; } let q = qb * qb - 4.0 * qa * qc; if q <= 0.0 { return None; } let q = q.sqrt(); let (t0, t1) = (((-qb - q) / (2.0 * qa)).max(0.0), ((-qb + q) / (2.0 * qa)).min(1.0)); (t1 > t0).then(|| (a + d * t0, a + d * t1)) };
    for e in &g.map.edges { if e.hidden { continue; } if let Some((a, z)) = clip(pr(g.map.nodes[e.a]), pr(g.map.nodes[e.b]), r - 5.0) { u.line(ce + a, ce + z, [5.0, 3.4, 1.8, 5.0][e.kind], c(0xe9e0d0, [0.55, 0.42, 0.28, 0.6][e.kind])); } }
    for q in g.route.windows(2) { if let Some((a, z)) = clip(pr(q[0]), pr(q[1]), r - 5.0) { u.line(ce + a, ce + z, 4.0, c(0x3fb6ff, 1.0)); } }
    let mut pin = |u: &mut Ui, p: Vec3, col: u32, far: bool, q: f32| { let mut a = pr(p); if a.length() > r - 9.0 { if !far { return; } a = a.normalize() * (r - 9.0); } u.dot(ce + a, q + 1.6, c(INK, 1.0)); u.dot(ce + a, q, c(col, 1.0)); };
    let near = g.pump_near();
    for (i, p) in g.map.pumps.iter().enumerate() { pin(u, p.pos, RED, near == Some(i) && b.fuel < 0.9, 4.4); }
    match &g.ride { Ride::Free => for f in &g.wait { pin(u, f.at, 0x5fe08a, true, 5.0); }, Ride::On { f, .. } => pin(u, f.to, GOLD, true, 6.0) }
    u.tri(ce + vec2(0.0, -10.0), ce + vec2(7.0, 8.0), ce + vec2(-7.0, 8.0), c(0xffffff, 1.0));
    u.tri(ce + vec2(0.0, -6.5), ce + vec2(4.4, 5.4), ce + vec2(-4.4, 5.4), c(RED, 1.0));
    if let Some(n) = g.map.nearest(b.pos, true) { let t = &g.map.edges[n.e].name; u.text_s(t, ce.x, ce.y - r - 10.0, SEMI, 14.0, c(0xffffff, 1.0), 0.5); }
}
