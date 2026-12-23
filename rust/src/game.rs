//! Vòng chơi: nhận phím, chạy luật, đặt máy quay, gom đồ để vẽ.
use crate::gfx::*;
use crate::kit::*;
use crate::map::*;
use crate::sim::*;
use crate::snd::{self, play, S as Fx};
use crate::ui::Ui;
use crate::world::*;
use glam::*;
use miniquad::{KeyCode, MouseButton};
use std::collections::HashSet;
use std::sync::Arc;

pub struct Loader { n: usize, layers: Vec<(Vec<u8>, Vec<u8>)>, #[cfg(not(target_arch = "wasm32"))] th: Vec<std::thread::JoinHandle<(Vec<u8>, Vec<u8>)>> }
impl Loader {
    pub fn new() -> Loader { Loader { n: 0, layers: vec![], #[cfg(not(target_arch = "wasm32"))] th: (0..crate::tex::LAYERS).map(|i| std::thread::spawn(move || crate::tex::layer(i))).collect() } }
    pub fn step(&mut self) -> Option<Game> {
        #[cfg(not(target_arch = "wasm32"))]
        for t in self.th.drain(..) { self.layers.push(t.join().unwrap()); }
        #[cfg(target_arch = "wasm32")]
        if self.n < crate::tex::LAYERS { self.layers.push(crate::tex::layer(self.n)); self.n += 1; return None; }
        self.n += 1;
        Some(Game::new(&self.layers))
    }
}

#[derive(Clone, Debug)]
pub struct Fare { pub at: Vec3, pub node: Vec3, pub kind: usize, pub to: Vec3, pub to_road: Vec3, pub place: String, pub pay: i32 }
pub enum Ride { Free, On { f: Fare, t: f32, joy: f32 } }
pub struct Toast { pub t: f32, pub text: String, pub col: u32 }

pub struct Game {
    pub g: Gfx, pub ui: Ui, pub map: Arc<Map>, pub w: World, models: Models,
    pub b: Bike, pub life: Life, pub keys: HashSet<KeyCode>, pub hour: f32, pub t: f32, last: f64,
    cam: Vec3, cam_yaw: f32, fov: f32, shake: f32, look: f32, pub view: usize, orbit: Vec2, drag: Option<Vec2>, idle: f32,
    pub money: i32, pub ride: Ride, pub wait: Vec<Fare>, pub route: Vec<Vec3>, route_t: f32, rng: Rng, pub toasts: Vec<Toast>, hold: f32,
    pub filling: f32, pub at_pump: Option<usize>, pub best: f32, pub debug: bool, pub ms: f32, pub fps: f32, frames: Vec<f32>, saved: f32, full: bool, keys_env: String, pub done: u32, pub level: usize, auto: bool, slow: f32, pub paused: bool, pub help: f32,
    wheel: f32, shots: Vec<(Vec3, f32, f32, String)>, shot_n: usize, first: bool, parts: Vec<(Vec3, Vec3, f32, f32)>,
}
const START: Vec3 = vec3(0.0, 0.0, 0.0);

impl Game {
    pub fn new(layers: &[(Vec<u8>, Vec<u8>)]) -> Game {
        let map = Arc::new(Map::load(include_str!("../data/city.json")));
        let raw = load_models(include_bytes!("../data/models.bin"));
        let level = std::env::var("CT_Q").ok().and_then(|q| q.parse().ok()).unwrap_or(1usize).min(3);
        let mut g = Gfx::new(layers, LEVELS[level]);
        let (sw, sh, sd) = crate::ui::signs(&map.signs);
        g.set_sign(sw, sh, &sd);
        let mut raw = raw;
        // bánh xe cho hàng xe đỗ bên đường
        { let mut k = Kit::new(); for (n, z) in [("banh_truoc", 0.68f32), ("banh_sau", -0.62)] { if let Some(m) = raw.get(n) { k.add(m, at(vec3(0.0, 0.29, z), 0.0, 1.0), Vec3::ONE); } } raw.insert("banh_do".into(), k.m); }
        raw.insert("coc".into(), light_pole());
        let mut models = Models::default();
        for (k, m) in &raw { if !k.starts_with("moc_") && k != "cau" { models.add(&g, k, m); } }
        let w = World::new(map.clone(), &g, &raw);
        // xuất phát trên một phố lớn trong phố cổ
        let e = map.nearest(START, false).unwrap();
        let ed = &map.edges[e.e];
        let p = ed_mid(&map, e.e);
        let yaw = ed.dir.x.atan2(ed.dir.z);
        let shots: Vec<_> = std::env::var("CT_SHOT").map(|s| s.split(';').filter_map(|q| { let v: Vec<&str> = q.split(',').collect(); Some((vec3(v.first()?.parse().ok()?, 0.0, v.get(1)?.parse().ok()?), v.get(2)?.parse().ok()?, v.get(3)?.parse().ok()?, v.get(4)?.to_string())) }).collect()).unwrap_or_default();
        let mut s = Game { g, ui: Ui::new(), map, w, models, b: Bike::new(p, yaw), life: Life::new(), keys: HashSet::new(), hour: 16.4, t: 0.0, last: miniquad::date::now(), cam: p + Vec3::Y * 3.0, cam_yaw: yaw, fov: 62.0, shake: 0.0, look: 0.0, view: 0, orbit: Vec2::ZERO, drag: None, idle: 0.0,
            money: 150_000, ride: Ride::Free, wait: vec![], route: vec![], route_t: 0.0, rng: Rng::new((miniquad::date::now() * 1000.0) as u64), toasts: vec![], hold: 0.0, filling: 0.0, at_pump: None, best: 0.0, debug: false, ms: 16.0, fps: 60.0, frames: vec![], saved: 0.0, full: false, done: 0, keys_env: std::env::var("CT_KEYS").unwrap_or_default(), level, auto: true, slow: 0.0, paused: false, help: 14.0, wheel: 0.0, shots, shot_n: 0, first: true, parts: vec![] };
        if s.shots.is_empty() { snd::start(); }
        if !s.shots.is_empty() { s.auto = false; s.help = 0.0; s.place_shot(); }
        if s.shots.is_empty() { if let Ok(j) = serde_json::from_str::<serde_json::Value>(&crate::store::load()) {
            let f = |k: &str| j[k].as_f64().map(|v| v as f32);
            if let (Some(x), Some(z), Some(y)) = (f("x"), f("z"), f("yaw")) { let p = vec3(x, 0.0, z); if s.map.drivable(p, 0.3) { s.b = Bike::new(p, y); s.cam_yaw = y; s.cam = p + Vec3::Y * 3.0; } }
            if let Some(v) = f("xang") { s.b.fuel = v.clamp(0.0, TANK); } if let Some(v) = f("tien") { s.money = v as i32; } if let Some(v) = f("gio") { s.hour = v.rem_euclid(24.0); } if let Some(v) = f("bocdau") { s.best = v; }
            if let Some(v) = f("muc") { s.level = (v as usize).min(3); s.g.q = LEVELS[s.level]; }
        } }
        if let Ok(v) = std::env::var("CT_FUEL") { s.b.fuel = v.parse().unwrap_or(1.0); }
        s
    }
    fn place_shot(&mut self) { let (p, y, h, _) = self.shots[0].clone(); self.b = Bike::new(p, y.to_radians()); self.hour = h; self.cam_yaw = self.b.yaw; self.cam = p - self.b.fwd() * 5.0 + Vec3::Y * 2.4; self.life.cars.clear(); self.life.peds.clear(); self.first = true; self.shot_n = 0; }
    pub fn key(&mut self, k: KeyCode, down: bool) {
        if !down { self.keys.remove(&k); return; }
        self.keys.insert(k);
        match k {
            KeyCode::F3 => self.debug = !self.debug,
            KeyCode::F2 => { self.level = (self.level + 1) % 4; self.auto = false; self.g.q = LEVELS[self.level]; self.toast(&format!("Đồ họa: {}", ["Nhẹ", "Vừa", "Đẹp", "Rất đẹp"][self.level]), 0xffffff); }
            KeyCode::F11 => { self.full = !self.full; miniquad::window::set_fullscreen(self.full); }
            KeyCode::C => self.view = (self.view + 1) % 4,
            KeyCode::T => self.hour = (self.hour + 1.0) % 24.0,
            KeyCode::Escape => self.paused = !self.paused,
            KeyCode::F1 => self.help = if self.help > 0.0 { 0.0 } else { 60.0 },
            KeyCode::R => { if let Some(n) = self.map.nearest(self.b.pos, true) { let e = &self.map.edges[n.e]; self.b.pos = n.point + e.right * WIDTH[e.kind] * 0.25; self.b.yaw = e.dir.x.atan2(e.dir.z); self.b.v = 0.0; } }
            _ => {}
        }
    }
    pub fn release(&mut self) { self.keys.clear(); }
    pub fn mouse(&mut self, x: f32, y: f32) { if let Some(d) = self.drag { let q = vec2(x, y); self.orbit += (q - d) * vec2(-0.005, 0.004); self.orbit.y = self.orbit.y.clamp(-0.35, 0.9); self.drag = Some(q); self.idle = 0.0; } }
    pub fn click(&mut self, _b: MouseButton, x: f32, y: f32, down: bool) { self.drag = down.then_some(vec2(x, y)); }
    pub fn toast(&mut self, s: &str, col: u32) { self.toasts.retain(|t| t.text != s); self.toasts.push(Toast { t: 3.6, text: s.into(), col }); if self.toasts.len() > 3 { self.toasts.remove(0); } }
    fn dn(&self, k: &[KeyCode]) -> bool { k.iter().any(|q| self.keys.contains(q)) }

    fn new_fare(&mut self) -> Option<Fare> {
        let r = &mut self.rng;
        let c = self.b.pos;
        let a = r.f() * 6.283;
        let n = self.map.nearest(c + vec3(a.cos(), 0.0, a.sin()) * r.r(50.0, 190.0), false)?;
        let e = &self.map.edges[n.e];
        if e.kind > STREET || n.t * e.len < 16.0 || n.t * e.len > e.len - 16.0 || n.point.distance(c) < 30.0 { return None; }
        let side = if e.oneway < 0 { -1.0 } else { 1.0 };
        let at = n.point + e.right * side * (WIDTH[e.kind] * 0.5 + 0.55) + Vec3::Y * 0.15;
        let ms: Vec<&Mark> = self.map.marks.iter().filter(|m| m.pos.distance(c) > 260.0 && m.pos.distance(c) < 1300.0).collect();
        let m = ms.get(r.n(ms.len()))?;
        let d = n.point.distance(m.road);
        Some(Fare { at, node: n.point, kind: r.n(4), to: m.curb, to_road: m.road, place: m.name.clone(), pay: ((12000.0 + d * 62.0) / 1000.0) as i32 * 1000 })
    }
    pub fn target(&self) -> Option<Vec3> { match &self.ride { Ride::On { f, .. } => Some(f.to_road), Ride::Free => { if self.b.fuel < 0.6 { return self.pump_near().map(|i| self.map.pumps[i].pos); } self.wait.iter().min_by(|a, b| a.at.distance(self.b.pos).total_cmp(&b.at.distance(self.b.pos))).map(|f| f.node) } } }
    pub fn pump_near(&self) -> Option<usize> { (0..self.map.pumps.len()).min_by(|a, b| self.map.pumps[*a].pos.distance(self.b.pos).total_cmp(&self.map.pumps[*b].pos.distance(self.b.pos))) }

    fn rules(&mut self, dt: f32) {
        use KeyCode::*;
        let mut i = Input { gas: self.dn(&[W, Up]) as i32 as f32, brake: self.dn(&[S, Down]) as i32 as f32, steer: self.dn(&[D, Right]) as i32 as f32 - self.dn(&[A, Left]) as i32 as f32, boost: self.dn(&[LeftShift, RightShift]), wheelie: self.dn(&[Space, J]), hand: self.dn(&[X, LeftControl]) };
        if !self.keys_env.is_empty() { let s = self.keys_env.clone();
            // thử một cuốc: khách hiện cạnh xe, rồi nhảy tới nơi trả
            if s.contains('k') { if let Ride::On { f, t, .. } = &self.ride { if *t > 0.6 { println!("tới {} trả {}", f.place, f.pay); self.b.pos = f.to_road; } } else if self.done == 0 { if let Some(f) = self.wait.first_mut() { f.at = self.b.pos + self.b.fwd().cross(Vec3::Y) * 3.0; } } }
            i.gas = s.contains('w') as i32 as f32; i.boost = s.contains('b'); i.wheelie = s.contains('l') && self.b.pitch < 0.8; }
        if self.filling > 0.0 { i = Input::default(); }
        let horn = self.dn(&[H]);
        let steps = (dt / 0.0084).ceil().max(1.0) as i32;
        let solids = std::mem::take(&mut self.w.solids);
        for _ in 0..steps { self.b.tick(&self.map, i, &solids, dt / steps as f32); }
        self.w.solids = solids;
        self.life.tick(&self.map, &mut self.b, dt, self.first, horn);
        self.b.load = if matches!(self.ride, Ride::On { .. }) { 1.0 } else { 0.0 };
        for e in std::mem::take(&mut self.b.ev) {
            match e {
                Ev::Bump(s) => { play(Fx::Bump, 0.5 + s * 0.6); self.shake = self.shake.max(0.25 * s); if let Ride::On { joy, .. } = &mut self.ride { *joy -= 3.0 * s; } if s > 0.9 { self.toast("Sập ổ gà!", 0xffd9a0); } }
                Ev::Scrape(s) => { play(Fx::Scrape, 0.8); self.shake = self.shake.max((s * 0.04).min(0.5)); for _ in 0..5 { let v = vec3(self.rng.r(-1.0, 1.0), self.rng.r(0.5, 2.0), self.rng.r(-1.0, 1.0)); self.parts.push((self.b.pos + Vec3::Y * 0.5, v, 0.5, 0.10)); } if let Ride::On { joy, .. } = &mut self.ride { *joy -= 4.0; } }
                Ev::Crash(s) => { play(Fx::Crash, 1.0); self.shake = 1.0; for _ in 0..16 { let v = vec3(self.rng.r(-2.5, 2.5), self.rng.r(0.5, 3.0), self.rng.r(-2.5, 2.5)); self.parts.push((self.b.pos + Vec3::Y * 0.3, v, 1.0, 0.35)); } let cost = ((s * 900.0) as i32 / 1000 * 1000).min(30_000); self.money = (self.money - cost).max(0); self.toast(&format!("Ngã xe! Sửa tạm mất {}", hud_money(cost)), 0xff9a80); if let Ride::On { joy, .. } = &mut self.ride { *joy -= 35.0; } }
                Ev::Hit(_, r) => { play(Fx::Scrape, (r * 0.12).min(1.0)); play(Fx::Horn, 0.6); self.shake = self.shake.max((r * 0.05).min(0.6)); if r < 9.0 { let m = self.rng.pick(&["Ơ kìa, đi đứng thế à!", "Từ từ thôi chú ơi!", "Xước hết xe tôi rồi!", "Tết nhất vội gì hả em!"]); self.toast(m, 0xffe0b0); } }
                Ev::Dodge(_) => { let m = self.rng.pick(&["Ối giời ơi!", "Đi kiểu gì đấy!", "Hết hồn!", "Vỉa hè mà cũng phóng à!"]); self.toast(m, 0xffe0b0); }
                Ev::Wheelie(t, d) => { play(Fx::Bump, 0.5); if d > 25.0 { play(Fx::Good, 0.7); } let b = d > self.best; if b { self.best = d; } self.toast(&format!("Bốc đầu {d:.0} m, {t:.1} giây{}", if b { " · kỷ lục mới!" } else { "" }), 0xffd24a); if let Ride::On { joy, .. } = &mut self.ride { *joy -= 6.0; self.toast("Khách: Thôi thôi, tôi sợ!", 0xffe0b0); } }
                Ev::Flip => self.toast("Bốc quá tay, ngửa xe!", 0xff9a80),
                Ev::LowFuel => self.toast("Sắp hết xăng, tìm cây xăng trên bản đồ", 0xffc070),
                Ev::Dry => self.toast("Hết xăng rồi! Dắt bộ tới cây xăng thôi", 0xff9a80),
                Ev::Horn(_) => {}
            }
        }
        // khách
        if self.wait.len() < 4 && matches!(self.ride, Ride::Free) { if let Some(f) = self.new_fare() { self.wait.push(f); } }
        let p = self.b.pos;
        self.wait.retain(|f| f.at.distance(p) < 420.0);
        let slow = self.b.v.abs() < 1.0 && self.b.down <= 0.0;
        if matches!(self.ride, Ride::Free) {
            let k = self.wait.iter().position(|f| f.at.distance(p) < 5.5);
            if slow && k.is_some() && self.b.rider { self.hold += dt; if self.hold > 0.7 { play(Fx::Good, 0.6); let f = self.wait.remove(k.unwrap()); self.toast(&format!("Khách: Cho về {} nhé", f.place), 0xffffff); self.ride = Ride::On { f, t: 0.0, joy: 100.0 }; self.hold = 0.0; self.route_t = 0.0; } } else { self.hold = 0.0; }
        } else if let Ride::On { f, t, joy } = &mut self.ride {
            *t += dt; if self.b.pitch > 0.3 { *joy -= dt * 4.0; }
            if slow && f.to_road.distance(p).min(f.to.distance(p)) < 9.0 { let tip = if *joy > 85.0 { f.pay / 5000 * 1000 } else { 0 }; let pay = (f.pay as f32 * if *joy < 40.0 { 0.7 } else { 1.0 }) as i32 / 1000 * 1000 + tip; let s = format!("+{}{}", hud_money(pay), if tip > 0 { " · khách bo thêm" } else if *joy < 40.0 { " · khách dỗi, trả bớt" } else { "" }); play(Fx::Coin, 1.0); self.money += pay; self.done += 1; self.ride = Ride::Free; self.route_t = 0.0; self.toast(&s, 0x9df0a8); }
        }
        // cây xăng
        self.at_pump = self.map.pumps.iter().position(|q| { let c = q.pos + q.out * 5.5; (p - c).dot(q.out).abs() < 9.0 && (p - c).dot(q.out.cross(Vec3::Y)).abs() < 9.0 });
        if self.at_pump.is_some() && slow && self.b.fuel < TANK - 0.02 && (self.dn(&[E, Enter]) || self.keys_env.contains('e')) && self.money > 100 { let l = (0.42 * dt).min(TANK - self.b.fuel).min(self.money as f32 / PRICE); self.b.fuel += l; self.filling += l; self.money -= (l * PRICE).round() as i32; }
        else if self.filling > 0.0 { let m = (self.filling * PRICE / 1000.0).round() as i32 * 1000; self.toast(&format!("Đổ {:.2} lít, hết {}", self.filling, hud_money(m)), 0x9df0a8); self.filling = 0.0; }
        // tuyến đường
        self.route_t -= dt;
        if self.route_t <= 0.0 { self.route_t = 1.2; self.route.clear();
            if let Some(q) = self.target() { let (a, b) = (self.map.nearest(p, true), self.map.nearest(q, false)); if let (Some(a), Some(b)) = (a, b) {
                if a.e == b.e { self.route = vec![p, q]; } else {
                    let f = self.b.fwd(); let ed = &self.map.edges[a.e]; let eb = &self.map.edges[b.e];
                    let mut best = (f32::MAX, vec![]);
                    for s in [ed.a, ed.b] { if ed.oneway != 0 && (ed.oneway > 0) != (s == ed.b) { continue; }
                        for en in [eb.a, eb.b] { if !self.map.can_go(b.e, en) { continue; }
                            let ns = self.map.path(s, en); if ns.is_empty() { continue; }
                            let d = self.map.nodes[s] - p; let back = if d.dot(f) < 0.0 && d.length() > 5.0 { 45.0 } else { 0.0 };
                            let l = d.length() + back + self.map.len_of(&ns) + self.map.nodes[en].distance(q); if l < best.0 { best = (l, ns); } } }
                    let ns = best.1; self.route.push(p); self.route.extend(ns.iter().map(|n| self.map.nodes[*n])); self.route.push(q); } } } }
        self.wheel += self.b.v * dt / 0.29;
        self.quiet(false, horn);
    }

    pub fn frame(&mut self) {
        let now = miniquad::date::now();
        let real = ((now - self.last) as f32).clamp(0.0005, 0.25); self.last = now;
        self.frames.push(real); if self.frames.len() > 90 { self.frames.remove(0); }
        self.ms = self.frames.iter().sum::<f32>() / self.frames.len() as f32 * 1000.0; self.fps = 1000.0 / self.ms;
        let shot = !self.shots.is_empty();
        let dt = if self.paused { 0.0 } else if shot { 1.0 / 60.0 } else { real.min(0.05) };
        self.t += dt;
        if !shot { self.hour = (self.hour + dt / 45.0) % 24.0; }
        // máy yếu thì tự hạ một bậc, không hạ độ nét trước
        if self.auto && !self.paused && self.t > 6.0 && self.w.todo == 0 { if self.ms > 23.0 { self.slow += real; } else { self.slow = (self.slow - real).max(0.0); } if self.slow > 3.0 { self.slow = -4.0; if self.level > 0 { self.level -= 1; self.g.q = LEVELS[self.level]; } else if self.g.q.scale > 0.76 { self.g.q.scale -= 0.08; } } }
        self.saved += dt; if self.saved > 5.0 && !shot { self.saved = 0.0; self.save(); }
        let q = self.g.q;
        let load = self.first;
        let look = self.b.fwd();
        self.w.stream(&mut self.g, self.b.pos, look, if load && !shot { 130.0 } else if shot { 230.0 } else { (q.far * 0.8).min(360.0) }, if load || shot { 400 } else { 2 }, &self.models);
        let (sw, sh) = miniquad::window::screen_size();
        if load && self.w.todo > 0 { if self.areas_ready() < 0.999 { self.ui.begin(sw, sh); let k = self.areas_ready(); crate::hud::loading(&mut self.ui, k); unsafe { miniquad::gl::glClearColor(0.05, 0.04, 0.05, 1.0); miniquad::gl::glClear(miniquad::gl::GL_COLOR_BUFFER_BIT); } self.ui.end(&mut self.g, sw as i32, sh as i32); return; } }
        if dt > 0.0 { self.rules(dt); } else { self.quiet(true, false); }
        self.first = false;
        for t in &mut self.toasts { t.t -= dt; } self.toasts.retain(|t| t.t > 0.0);
        self.help = (self.help - dt).max(0.0);
        self.camera(dt);
        let want = std::env::var("CT_N").ok().and_then(|v| v.parse().ok()).unwrap_or(5);
        if !shot || self.shot_n + 3 >= want { self.draw(sw as i32, sh as i32); }
        if shot { self.shot_n += 1; if self.shot_n >= want { let d = self.g.shot(sw as i32, sh as i32); let (.., out) = self.shots.remove(0); save_png(&out, sw as u32, sh as u32, &d); println!("{out} tam giác {} lượt {} ms {:.0}", self.g.tris, self.g.calls, self.ms); if self.shots.is_empty() { std::process::exit(0); } self.place_shot(); } }
    }
    fn quiet(&mut self, off: bool, horn: bool) {
        if let Ok(mut m) = snd::MIX.lock() {
            let b = &self.b; let q = !off && !b.dry && b.down <= 0.0;
            m.on = q; m.thr = b.thr; m.speed = if off { 0.0 } else { b.v.abs() }; m.rpm = 1650.0 + b.thr * 2300.0 + b.v.abs() * 150.0 + if b.pitch > 0.1 { 900.0 } else { 0.0 };
            m.horn = horn && !off; m.skid = b.skid; m.pump = self.filling > 0.0 && !off;
        }
    }
    pub fn save(&self) { let b = &self.b; crate::store::save(&serde_json::json!({ "x": b.pos.x, "z": b.pos.z, "yaw": b.yaw, "xang": b.fuel, "tien": self.money, "gio": self.hour, "bocdau": self.best, "muc": self.level }).to_string()); }
    fn areas_ready(&self) -> f32 { let n = self.w.areas.len(); n as f32 / (n + self.w.todo).max(1) as f32 }

    fn camera(&mut self, dt: f32) {
        let b = &self.b;
        let sp = b.v.abs();
        self.idle += dt; if self.idle > 1.6 && sp > 1.0 && self.drag.is_none() { self.orbit *= (-3.0 * dt).exp(); }
        let dy = (b.yaw - self.cam_yaw + 9.4248).rem_euclid(6.2832) - 3.1416;
        self.cam_yaw += dy * (1.0 - (-(3.2 + sp * 0.16) * dt).exp());
        let kick = (sp / TOP_MAX).clamp(0.0, 1.0);
        self.fov += (60.0 + kick * 24.0 - self.fov) * (1.0 - (-3.0 * dt).exp());
        self.shake *= (-4.5 * dt).exp();
        let (dist, high) = [(3.9, 1.95), (6.0, 2.9), (0.0, 0.0), (2.5, 1.35)][self.view];
        let yaw = self.cam_yaw + self.orbit.x + if self.dn(&[KeyCode::B]) { 3.1416 } else { 0.0 };
        let f = vec3(yaw.sin(), 0.0, yaw.cos());
        let head = b.pos + Vec3::Y * (b.y + 1.25);
        self.look += (b.steer * sp * 0.02 - self.look) * (1.0 - (-3.0 * dt).exp());
        let want = if self.view == 2 { let q = b.fwd(); b.pos + Vec3::Y * (b.y + 1.55 + b.pitch * 0.25) + q * 0.05 } else {
            let back = Vec3::Y * (high + self.orbit.y * 3.2 - 0.6 + b.pitch * 0.15) - f * (dist + kick * 1.1);
            let mut k = 1.0; for i in 1..=10 { let q = head + back * (i as f32 / 10.0); if !self.map.drivable(q, 0.25) { k = ((i - 1) as f32 / 10.0).max(0.25); break; } }
            head + back * k };
        self.cam = if self.view == 2 || dt == 0.0 { want } else { let t = 1.0 - (-14.0 * dt).exp(); let q = self.cam + (want - self.cam) * t; if q.distance(want) > 6.0 { want } else { q } };
    }

    fn draw(&mut self, sw: i32, sh: i32) {
        let e = env(self.hour);
        let b = &self.b;
        let sk = |a: f32| (self.t * a).sin() * self.shake * 0.05;
        let look = if self.view == 2 { self.cam + b.fwd() * 5.0 + Vec3::Y * (-0.4 + b.pitch * 2.0) } else { let y = self.cam_yaw + self.orbit.x + if self.dn(&[KeyCode::B]) { 3.1416 } else { 0.0 }; b.pos + Vec3::Y * (b.y + 1.32) + vec3(y.sin(), 0.0, y.cos()) * 2.2 };
        let cam = self.cam + vec3(sk(41.0), sk(53.0), sk(47.0));
        let fw = (look - cam).normalize();
        let tilt = if self.view == 2 { b.lean * 0.45 } else { b.lean * 0.07 };
        let rt0 = fw.cross(Vec3::Y).normalize();
        let up = (rt0.cross(fw) * tilt.cos() + rt0 * tilt.sin()).normalize();
        let view = Mat4::look_to_rh(cam, fw, up);
        let asp = sw as f32 / sh.max(1) as f32;
        let vp = Mat4::perspective_rh_gl(self.fov.to_radians(), asp, 0.12, 1100.0) * view;
        let r: Vec<Vec4> = (0..4).map(|i| vp.row(i)).collect();
        let nz = |p: Vec4| p / p.xyz().length();
        let planes = [nz(r[3] + r[0]), nz(r[3] - r[0]), nz(r[3] + r[1]), nz(r[3] - r[1]), nz(r[3] + r[2])];
        let (mut st, mut lv, mut near, mut dy) = (vec![], vec![], Batch::default(), Batch::default());
        { let w = &self.w; let t = self.t; self.g.shadow_static(e.sun, b.pos + b.fwd() * 25.0, &|f| w.casters(b.pos, f), t); }
        self.w.collect(cam, &planes, &self.g.q, &mut st, &mut lv, &mut near);
        let seen = |c: Vec3, r: f32| planes.iter().all(|p| p.xyz().dot(c) + p.w > -r);
        let mut gl: Vec<Glow> = vec![];
        let id = |n: &str| self.models.id(n);
        self.w.glows(cam, e.night, &mut gl);
        // ---- xe của mình
        let li = self.w.light(b.pos + Vec3::Y);
        let ins = |x: Affine3A, t: Vec3| Inst::new(&x, t, 0.0, li);
        let rear = vec3(0.0, 0.0, -0.62);
        let root = Affine3A::from_translation(b.pos + Vec3::Y * (b.y - b.dip * 0.5)) * Affine3A::from_rotation_y(b.yaw) * Affine3A::from_rotation_z(b.lean + b.roll) * Affine3A::from_translation(rear) * Affine3A::from_rotation_x(-b.pitch) * Affine3A::from_translation(-rear);
        let own = self.view != 2;
        dy.add(id("xe"), 0.0, ins(root, Vec3::ONE));
        let turn = Affine3A::from_rotation_y(-b.steer * 0.32 * (1.0 - (b.v.abs() / 14.0).min(0.85)));
        dy.add(id("banh_truoc"), 0.0, ins(root * Affine3A::from_translation(vec3(0.0, 0.29 + b.dip * 0.4, 0.68)) * turn * Affine3A::from_rotation_x(self.wheel), Vec3::ONE));
        dy.add(id("banh_sau"), 0.0, ins(root * Affine3A::from_translation(vec3(0.0, 0.29, -0.62)) * Affine3A::from_rotation_x(self.wheel), Vec3::ONE));
        if b.down > 0.0 { // người ngã lăn, rồi đứng dậy phủi áo
            let t = 2.6 - b.down; let k = (t / 0.7).min(1.0);
            let p = b.pos + b.thrown * vec3(1.0, 0.0, 1.0) * (k * (1.0 - k * 0.4)) * 0.22 + Vec3::Y * (b.y + (k * 3.14).sin() * 0.7);
            let lie = if t < 1.7 { k * 1.5 } else { 1.5 * (1.0 - ((t - 1.7) / 0.7).min(1.0)) };
            dy.add(id("dat0"), 0.0, ins(Affine3A::from_translation(p + Vec3::Y * 0.12 * lie) * Affine3A::from_rotation_y(b.yaw + 0.6) * Affine3A::from_rotation_x(lie), Vec3::ONE));
        } else if b.rider {
            let sit = root * Affine3A::from_translation(vec3(0.0, b.dip * 0.6, 0.0)) * Affine3A::from_translation(vec3(0.0, 0.8, -0.35)) * Affine3A::from_rotation_z(-b.lean * 0.22) * Affine3A::from_rotation_x((b.v / TOP_MAX).max(0.0) * 0.20 + b.pitch * 0.25) * Affine3A::from_translation(vec3(0.0, -0.8, 0.35));
            if own { dy.add(id("lai"), 0.0, ins(sit, Vec3::ONE)); }
        } else { let f = if b.v.abs() > 0.1 { 1 + (b.step * 8.0) as usize % 8 } else { 0 }; dy.add(id(["dat0", "dat1", "dat2", "dat3", "dat4", "dat5", "dat6", "dat7", "dat8"][f]), 0.0, ins(root * Affine3A::from_translation(vec3(0.62, 0.0, 0.05)), Vec3::ONE)); }
        if let Ride::On { f, .. } = &self.ride { if b.down <= 0.0 { dy.add(id(["khach0", "khach1", "khach2", "khach3"][f.kind]), 0.0, ins(root, Vec3::ONE)); } }
        let hl = root.transform_point3(vec3(0.0, 0.98, 0.72));
        let hd = root.transform_vector3(vec3(0.0, -0.13, 1.0)).normalize();
        let on = if b.dry || b.down > 0.0 { 0.0 } else { e.night.max(0.0) };
        if on > 0.05 { gl.push(Glow { p: hl, r: 0.45, c: vec4(1.0, 0.92, 0.75, 0.5 * on) }); }
        let tail = root.transform_point3(vec3(0.0, 0.80, -0.98));
        let bk = self.dn(&[KeyCode::S, KeyCode::Down, KeyCode::X]);
        gl.push(Glow { p: tail, r: if bk { 0.42 } else { 0.22 }, c: vec4(1.0, 0.08, 0.04, if bk { 0.9 } else { 0.25 + 0.4 * e.night }) });
        // ---- xe cộ
        for a in &self.life.cars {
            let d = a.pos.distance(cam); if d > 190.0 || !seen(a.pos, 5.0) { continue; }
            let x = Affine3A::from_translation(a.pos) * Affine3A::from_rotation_y(a.yaw) * Affine3A::from_rotation_z(a.lean + a.roll);
            let n = if a.car { if a.kind == 1 { "buyt" } else if d < 32.0 { "oto" } else { "oto_xa" } } else { let far = d > 24.0; ["may0", "may1", "may2", "may3", "may4", "may5", "may0_xa", "may1_xa", "may2_xa", "may3_xa", "may4_xa", "may5_xa", "ba_dao", "ba_quat", "ba_gac"][if a.kind >= 6 { a.kind + 6 } else if far { a.kind + 6 } else { a.kind }] };
            dy.add(id(n), d, Inst::new(&x, if a.car { a.tint } else { Vec3::ONE }, 0.0, self.w.light(a.pos + Vec3::Y)));
            if d < 130.0 { let f = Vec3::from(x.matrix3.z_axis); let rt = Vec3::from(x.matrix3.x_axis);
                let (hz, tz, hy, off) = if a.kind == 1 && a.car { (4.0, -4.0, 0.8, 0.85) } else if a.car { (2.05, -2.1, 0.68, 0.62) } else { (0.72, -0.98, 0.95, 0.0) };
                for s in if off > 0.0 { &[-1.0f32, 1.0][..] } else { &[0.0][..] } { let side = rt * off * *s;
                    if e.night > 0.2 && f.dot(cam - a.pos) > 0.0 { gl.push(Glow { p: a.pos + f * hz + side + Vec3::Y * hy, r: 0.55, c: vec4(1.0, 0.94, 0.8, 0.75 * e.night) }); }
                    if (e.night > 0.2 || a.brake) && f.dot(cam - a.pos) < 0.0 { gl.push(Glow { p: a.pos + f * tz + side + Vec3::Y * hy, r: 0.30, c: vec4(1.0, 0.07, 0.03, if a.brake { 0.9 } else { 0.5 * e.night }) }); } } }
        }
        for p in &self.life.peds {
            if p.pos.x > 1e5 { continue; } let d = p.pos.distance(cam); if d > 95.0 || !seen(p.pos + Vec3::Y, 1.2) { continue; }
            let f = if p.v > 0.0 { 1 + (p.step * 8.0) as usize % 8 } else { 0 };
            dy.add(id(&format!("nguoi{}_{f}", p.kind)), d, Inst::new(&at(p.pos, p.yaw, 1.0), Vec3::ONE, 0.0, self.w.light(p.pos + Vec3::Y)));
        }
        // ---- khách chờ, điểm đến: cột sáng
        let bob = (self.t * 2.4).sin() * 0.08;
        let mut mark = |p: Vec3, c: Vec3| if p.distance(cam) < 260.0 { for i in 0..9 { gl.push(Glow { p: p + Vec3::Y * (2.5 + bob + i as f32 * 0.55), r: 0.5 - i as f32 * 0.03, c: c.extend(0.55 - i as f32 * 0.055) }); } };
        match &self.ride { Ride::Free => for f in &self.wait { if f.at.distance(cam) < 160.0 { let d = b.pos - f.at; dy.add(id(["cho0", "cho1", "cho2", "cho3"][f.kind]), f.at.distance(cam), Inst::new(&at(f.at, d.x.atan2(d.z), 1.0), Vec3::ONE, 0.0, self.w.light(f.at + Vec3::Y))); } mark(f.at, vec3(0.25, 0.95, 0.45)); }, Ride::On { f, .. } => mark(f.to, vec3(1.0, 0.70, 0.18)) }
        // ---- đèn giao thông
        for n in &self.map.lights { let c = self.map.nodes[*n]; if c.distance(cam) > 150.0 { continue; }
            for ei in &self.map.adj[*n] { let ed = &self.map.edges[*ei]; if ed.kind == BRIDGE { continue; } let out = if ed.a == *n { ed.dir } else { -ed.dir }; let r = out.cross(Vec3::Y);
                let p = c + out * (self.map.node_r(*n) * 1.25 + 3.6) - r * (WIDTH[ed.kind] * 0.5 + 0.5); // bên phải của người đi vào
                if !seen(p, 6.0) { continue; }
                let yaw = out.x.atan2(out.z);
                dy.add(id("coc"), 0.0, Inst::new(&at(p, yaw, 1.0), Vec3::ONE, 0.0, self.w.light(p + Vec3::Y)));
                let g = signal(*n, -out, self.life.t);
                let (y, c) = [(4.86, vec3(1.0, 0.10, 0.05)), (4.55, vec3(1.0, 0.68, 0.08)), (4.24, vec3(0.10, 1.0, 0.45))][g as usize];
                for (h, x) in [(0.0, 1.35f32), (-2.35, 0.0)] { let q = p + r * x + Vec3::Y * (y + h) + out * 0.17; if out.dot(cam - q) > 0.0 { gl.push(Glow { p: q, r: 0.42, c: c.extend(0.85) }); gl.push(Glow { p: q, r: 0.16, c: c.extend(1.0) }); } } } }
        // bụi, khói xả
        let dt = if self.paused { 0.0 } else { 1.0 / self.fps.max(20.0) };
        if b.thr > 0.3 && !b.dry && self.rng.p(0.25) { let q = root.transform_point3(vec3(-0.16, 0.30, -0.95)); let v = -b.fwd() * 0.5 + Vec3::Y * 0.4; self.parts.push((q, v, 0.6, 0.07)); }
        if b.skid > 0.2 { self.parts.push((b.pos - b.fwd() * 0.6 + Vec3::Y * 0.1, Vec3::Y * 0.6, 0.8, 0.22)); }
        for p in &mut self.parts { p.0 += p.1 * dt; p.1 *= 1.0 - dt * 1.5; p.2 -= dt; p.3 += dt * 0.5; } self.parts.retain(|p| p.2 > 0.0);
        let dust = (e.amb_u + e.sun_c * 0.12).min(Vec3::splat(0.75));
        for p in &self.parts { gl.push(Glow { p: p.0, r: p.3, c: (dust * vec3(0.95, 0.9, 0.82)).extend(2.0 + (p.2 * 0.35).min(0.28)) }); }
        // bóng mờ dưới xe ở xa vùng bóng động
        let head = (hl.extend(on * 3.2), hd);
        let focus = b.pos + fw * vec3(1.0, 0.0, 1.0) * 7.0;
        self.g.frame(sw, sh, vp, cam, focus, rt0, up, &e, self.t, head, &st, &lv, &self.models, &near, &dy, &gl);
        let mut ui = std::mem::replace(&mut self.ui, Ui::new_empty());
        ui.begin(sw as f32, sh as f32);
        crate::hud::draw(&mut ui, self);
        ui.end(&mut self.g, sw, sh);
        self.ui = ui;
    }
}
fn ed_mid(m: &Map, e: usize) -> Vec3 { let d = &m.edges[e]; m.nodes[d.a].lerp(m.nodes[d.b], 0.45) + d.right * WIDTH[d.kind] * 0.25 }
pub fn hud_money(v: i32) -> String { let s = v.abs().to_string(); let mut o = String::new(); for (i, c) in s.chars().enumerate() { if i > 0 && (s.len() - i) % 3 == 0 { o.push('.'); } o.push(c); } format!("{}{o}đ", if v < 0 { "-" } else { "" }) }
fn light_pole() -> Mesh {
    let mut k = Kit::new(); let g = hex(0x4a5054); let d = hex(0x1d1f21);
    k.rod(Vec3::ZERO, vec3(0.0, 5.3, 0.0), 0.075, 0.06, 8, g);
    k.rod(vec3(0.0, 5.15, 0.0), vec3(-1.6, 5.15, 0.0), 0.045, 0.04, 6, g);
    for (x, y) in [(-1.35f32, 4.55f32), (0.0, 2.2)] { k.bx(vec3(x, y, 0.06), vec3(0.34, 1.02, 0.20), d, ""); for i in 0..3 { let q = y + 0.31 - i as f32 * 0.31; k.bx(vec3(x, q + 0.13, 0.22), vec3(0.24, 0.02, 0.16), d, ""); k.bx(vec3(x, q, 0.165), vec3(0.19, 0.19, 0.01), hex([0x5a1512, 0x5a4510, 0x0f4a28][i]), ""); } }
    k.m
}
#[cfg(not(target_arch = "wasm32"))]
fn save_png(p: &str, w: u32, h: u32, d: &[u8]) { let f = std::io::BufWriter::new(std::fs::File::create(p).unwrap()); let mut e = png::Encoder::new(f, w, h); e.set_color(png::ColorType::Rgba); e.set_depth(png::BitDepth::Eight); let mut d = d.to_vec(); for q in d.chunks_exact_mut(4) { q[3] = 255; } e.write_header().unwrap().write_image_data(&d).unwrap(); }
#[cfg(target_arch = "wasm32")]
fn save_png(_: &str, _: u32, _: u32, _: &[u8]) {}
