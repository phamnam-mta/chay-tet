//! Vòng chơi: nhận phím, chạy luật, đặt máy quay, gom đồ để vẽ.
use crate::gfx::*;
use crate::kit::*;
use crate::map::*;
use crate::sim::*;
use crate::s;
use crate::snd::{self, play, S as Fx};
use crate::gd::V;
use crate::kich::{Cmd, Kich, Shared};
use crate::world::*;
use glam::*;
use miniquad::{KeyCode, MouseButton};
use std::collections::HashSet;
use std::sync::Arc;
use std::cell::RefCell;
use std::rc::Rc;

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

/// bản vẽ những gì kịch bản muốn thấy ngoài phố
#[derive(Default)]
pub struct Way { pub pos: Vec3, pub col: Vec4, }
pub struct Game {
    pub g: Gfx, pub map: Arc<Map>, pub w: World, models: Models, pub k: Kich, sh: Rc<RefCell<Shared>>,
    pub b: Bike, close: Vec<usize>, pub mini: Mini, pub life: Life, pub keys: HashSet<KeyCode>, pub hour: f32, pub t: f32, last: f64,
    cam: Vec3, cam_yaw: f32, fov: f32, shake: f32, look: f32, pub view: usize, orbit: Vec2, drag: Option<Vec2>, idle: f32,
    pub ways: Vec<Way>, kb: Vec<(V, usize, Affine3A, u8)>, kb_have: Vec<(V, usize, u32)>, stall_n: usize, pub rain: f32, rider: Option<(bool, u32)>, ribbon: Vec<Vec3>, rng: Rng, pub filling: f32, pub bottle: f32, pub at_pump: Option<usize>, pub best: f32, pub debug: bool, pub ms: f32, pub fps: f32, frames: Vec<f32>, keys_env: Vec<(usize, String)>, pub level: usize, auto: bool, slow: f32, pub stop: bool, pub help: f32,
    wheel: f32, shots: Vec<(Vec3, f32, f32, String)>, shot_n: usize, first: bool, parts: Vec<(Vec3, Vec3, f32, f32)>, pub stage: bool, rec: Vec<i16>, pub clock: f64, canh: crate::canh::Canh, pub playing: bool, typed: bool, person: Option<usize>, tick: usize, hint: String, pic: String, clean: bool, film: Option<([f32; 8], f32)>, vid: Vec<(usize, usize, String, Option<std::process::Child>)>,
}

/// dữ liệu cho bản đồ nhỏ: tuyến đang dẫn, điểm đánh dấu, độ đông của từng đoạn, ngõ đã biết
#[derive(Default)]
pub struct Mini { pub route: Vec<Vec3>, pub marks: Vec<(Vec3, Vec4)>, pub jam: Vec<f32>, pub known: std::collections::HashSet<usize>, pub on: bool }

impl Game {
    pub fn new(layers: &[(Vec<u8>, Vec<u8>)]) -> Game {
        let map = Arc::new(Map::load(include_str!("../data/city.json")));
        let raw = load_models(include_bytes!("../data/models.bin"));
        let env_ = |k: &str| std::env::var(k).ok();
        let level = env_("CT_Q").and_then(|q| q.parse().ok()).unwrap_or(1usize).min(3);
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
        let shots: Vec<_> = env_("CT_SHOT").map(|s| s.split(';').filter_map(|q| { let v: Vec<&str> = q.split(',').collect(); Some((vec3(v.first()?.parse().ok()?, 0.0, v.get(1)?.parse().ok()?), v.get(2)?.parse().ok()?, v.get(3)?.parse().ok()?, v.get(4)?.to_string())) }).collect()).unwrap_or_default();
        let mut q = Shared::new(map.clone()); q.args = std::env::args().skip(1).chain(env_("CT_ARGS").unwrap_or_default().split_whitespace().map(|s| s.to_string())).collect(); q.mem = env_("CT_MEM").is_some() || !shots.is_empty(); q.ready = 0.0;
        let sh = Rc::new(RefCell::new(q));
        let k = Kich::new(sh.clone()).expect("kịch bản");
        // CT_KEYS="60:Enter 90:KeyP …": bấm phím ở khung hình thứ mấy, để tự thử
        let keys_env = env_("CT_KEYS").unwrap_or_default().split_whitespace().filter_map(|q| { let (a, b) = q.split_once(':')?; Some((a.parse().ok()?, b.to_string())) }).collect();
        let mut s = Game { g, map, w, models, k, sh, mini: Default::default(), close: vec![], b: Bike::new(Vec3::ZERO, 0.0), life: Life::new(), keys: HashSet::new(), hour: 8.0, t: 0.0, last: miniquad::date::now(), cam: Vec3::Y * 3.0, cam_yaw: 0.0, fov: 62.0, shake: 0.0, look: 0.0, view: 0, orbit: Vec2::ZERO, drag: None, idle: 0.0,
            ways: vec![], kb: vec![], kb_have: vec![], stall_n: 0, rain: 0.0, canh: Default::default(), clock: 0.0, rec: vec![], rider: None, ribbon: vec![], rng: Rng::new((miniquad::date::now() * 1000.0) as u64), filling: 0.0, bottle: 0.0, at_pump: None, best: 0.0, debug: false, ms: 16.0, fps: 60.0, frames: vec![], keys_env, level, auto: env_("CT_Q").is_none(), slow: 0.0, stop: false, help: 0.0, wheel: 0.0, shots, shot_n: 0, first: true, parts: vec![], stage: false, playing: false, typed: false, person: None, tick: 0, hint: String::new(), pic: env_("CT_PIC").unwrap_or_default(), clean: false, film: None, vid: env_("CT_VID").unwrap_or_default().split_whitespace().filter_map(|q| { let (r, f) = q.split_once(':')?; let (a, b) = r.split_once('-')?; Some((a.parse().ok()?, b.parse().ok()?, f.to_string(), None)) }).collect() };
        snd::start();
        s.cmds();
        if !s.shots.is_empty() { s.auto = false; s.place_shot(); }
        s
    }
    fn place_shot(&mut self) { let (p, y, h, _) = self.shots[0].clone(); self.b = Bike::new(p, y.to_radians()); self.hour = h; self.cam_yaw = self.b.yaw; self.cam = p - self.b.fwd() * 5.0 + Vec3::Y * 2.4; self.life.cars.clear(); self.life.peds.clear(); self.first = true; self.shot_n = 0; }
    fn put(&mut self, p: Vec3, y: f32) {
        let far = p.distance(self.b.pos) > 70.0; let fuel = self.b.fuel; self.b = Bike::new(p, y); self.b.fuel = fuel; self.cam_yaw = y; self.cam = p + Vec3::Y * 3.0;
        let v = self.k.get("bike"); if let V::O(_) = v { let g = self.k.vm.g("Game"); let s = g.at("s"); let f = s.at("fuel"); self.b.fuel = if matches!(f, V::Nil) { 2.6 } else { f.f32() }; }
        if far { self.first = true; self.life.cars.clear(); self.life.peds.clear(); self.life.jam = None; self.sh.borrow_mut().ready = 0.0; }
    }
    /// làm những việc kịch bản nhờ
    fn cmds(&mut self) {
        let c = std::mem::take(&mut self.sh.borrow_mut().cmds);
        for c in c { match c {
            Cmd::Place(p, y) => if self.shots.is_empty() { self.put(p, y) }, Cmd::Shake(a) => self.shake = self.shake.max(a), Cmd::Snap => { self.cam_yaw = self.b.yaw; self.orbit = Vec2::ZERO; self.cam = Vec3::splat(1e5); } Cmd::CamMode => self.view = (self.view + 1) % 4,
            Cmd::Stun(i, t, _) => if let Some(a) = self.life.cars.iter_mut().find(|a| a.id == i) { a.stun = a.stun.max(t); }, Cmd::Knock(i) => if let Some(p) = self.life.peds.iter_mut().find(|p| p.id == i) { p.fell = 7.0; },
            Cmd::Jam(e, f) => self.life.start_jam(&self.map, e, f), Cmd::JamEnd => self.life.end_jam(), Cmd::HonkPeople => {}
            Cmd::Gfx(l) => { self.level = (l as usize).min(3); self.g.q = LEVELS[self.level]; } Cmd::GfxPin => self.auto = false, Cmd::Full(f) => miniquad::window::set_fullscreen(f), Cmd::Quit => miniquad::window::order_quit(),
            Cmd::OpenUrl(u) => crate::store::open(&u), Cmd::Ribbon(p) => { self.ribbon = p; let m = self.ribbon_mesh(); self.models.set(&self.g, "kb_duong", &m, false); } Cmd::Play { id, path, db, pitch } => crate::am::play(id, &path, db, pitch), Cmd::Stop(i) => crate::am::stop(i), Cmd::Vol(i, d) => crate::am::vol(i, d), Cmd::Bus(d) => crate::am::bus(d),
        } }
    }
    pub fn key(&mut self, k: KeyCode, down: bool, rep: bool) {
        if !down { self.keys.remove(&k); if let Some(c) = code(k) { self.k.key(c, false, None, false); } return; }
        self.typed = self.k.gui.typing(&self.k); if rep && !self.typed { return; }
        if !rep { self.keys.insert(k); if !self.typed { match k {
            KeyCode::F3 => self.debug = !self.debug,
            KeyCode::F2 => { let g = self.k.vm.g("Gfx"); let l = V::I((self.level as i64 + 1) % 4); self.auto = false; self.k.vm.call(&g, "set_level", vec![l]); let n = self.level + 1; self.toast(&format!("Đồ họa: {}", ["Nhẹ", "Vừa", "Đẹp", "Rất đẹp"][n % 4])); }
            KeyCode::F11 => { let on = !self.sh.borrow().full; self.sh.borrow_mut().full = on; miniquad::window::set_fullscreen(on); }
            KeyCode::F1 => self.help = if self.help > 0.0 { 0.0 } else { 30.0 },
            KeyCode::H => if self.driving() { self.emit("honked", vec![]); },
            _ => {}
        } } }
        if let Some(c) = code(k) { let ctrl = self.keys.contains(&KeyCode::LeftControl); if ctrl && k == KeyCode::V { self.k.view.at("focus"); } self.k.key(c, true, None, rep); }
    }
    pub fn char(&mut self, c: char) { if self.typed && !self.keys.contains(&KeyCode::LeftControl) { crate::gui::Gui::char(&mut self.k, c); } }
    pub fn driving(&self) -> bool { self.playing && !self.stage && !self.stop }
    pub fn toast(&mut self, s: &str) { let h = self.k.get("hud"); self.k.vm.call(&h, "toast", vec![V::s(s)]); }
    fn emit(&mut self, n: &str, a: Vec<V>) { let b = self.k.get("bike"); let s = self.k.vm.field(&b, n); self.k.vm.call(&s, "emit", a); self.k.vm.flush(); }
    pub fn release(&mut self) { self.keys.clear(); self.k.release(); }
    pub fn mouse(&mut self, x: f32, y: f32) { let q = vec2(x, y); if let Some(d) = self.drag { self.orbit += (q - d) * vec2(-0.005, 0.004); self.orbit.y = self.orbit.y.clamp(-0.35, 0.9); self.drag = Some(q); self.idle = 0.0; } else { crate::gui::Gui::mouse(&mut self.k, q); } }
    pub fn click(&mut self, b: MouseButton, x: f32, y: f32, down: bool) { let n = match b { MouseButton::Left => 1, MouseButton::Right => 2, MouseButton::Middle => 3, _ => return }; let q = vec2(x, y); if !down { self.drag = None; } if !crate::gui::Gui::click(&mut self.k, n, q, down) && down && !self.stage { self.drag = Some(q); } }
    pub fn wheel(&mut self, x: f32, y: f32) { if y != 0.0 { let q = self.k.view.at("mouse").v2() * self.k.gui.scale; let _ = x; crate::gui::Gui::click(&mut self.k, if y > 0.0 { 4 } else { 5 }, q, true); } }
    fn dn(&self, k: &[KeyCode]) -> bool { !self.typed && k.iter().any(|q| self.keys.contains(q)) }
    pub fn pump_near(&self) -> Option<usize> { (0..self.map.pumps.len()).min_by(|a, b| self.map.pumps[*a].pos.distance(self.b.pos).total_cmp(&self.map.pumps[*b].pos.distance(self.b.pos))) }
    fn car_info(&self, id: usize) -> Option<V> { let a = self.life.cars.iter().find(|a| a.id == id)?; let tag = if a.car { if a.kind == 1 { "bus" } else { "car" } } else { ["bike", "bike", "bike", "bike", "bike", "bike", "bagac", "quat", "bagac"][a.kind.min(8)] }; Some(V::dict(vec![("id", V::I(id as i64)), ("tag", V::s(tag)), ("pos", a.pos.into())])) }
    fn ped_info(&self, id: usize) -> Option<V> { let p = self.life.peds.iter().find(|p| p.id == id)?; Some(V::dict(vec![("id", V::I(id as i64)), ("kind", V::s(ped_kind(p.kind))), ("pos", p.pos.into()), ("state", V::s(if p.fell > 0.0 { "fallen" } else { "walk" }))])) }

    /// kịch bản biết xe đang ở đâu, xe biết kịch bản muốn gì
    fn sync_in(&mut self) {
        if self.stage { let z = self.k.view.at("size").v2(); if let Some(c) = self.k.vm.g("Viewport").at("cam").obj() { let vp = crate::canh::look(c, z.x / z.y.max(1.0)).0; self.sh.borrow_mut().cam = Some((vp, z)); } }
        self.k.vm.g("Gfx").put("level", V::I(self.level as i64));
        let b = self.k.get("bike"); if !matches!(b, V::O(_)) { return; } let q = &self.b; let e = self.map.nearest(q.pos, true).map(|n| n.e as i64).unwrap_or(-1);
        b.put("position", q.pos.into()); b.put("yaw", q.yaw.into()); b.put("speed", q.v.into()); b.put("current_edge", V::I(e)); b.put("reversing", V::B(q.v < -0.05));
        let g = self.k.vm.g("Game"); let s = g.at("s"); s.put("fuel", q.fuel.into());
        let near: Vec<V> = self.life.peds.iter().filter(|p| p.pos.distance_squared(q.pos) < 400.0).map(|p| p.id).collect::<Vec<_>>().into_iter().filter_map(|i| self.ped_info(i)).collect(); let st = self.k.get("street"); st.put("ents", V::arr(near));
        let f = q.fwd(); let mut honk = (String::new(), Vec3::ZERO);
        for a in &self.life.cars { let d = a.pos - q.pos; let z = d.dot(f); if !(0.5..20.0).contains(&z) || a.stun > 0.0 || d.dot(f.cross(Vec3::Y)).abs() > 1.9 { continue; } let af = vec3(a.yaw.sin(), 0.0, a.yaw.cos()); if af.dot(f) < 0.7 { continue; } let to = self.map.other(a.e, a.from); if a.v < 1.0 && self.map.lights.contains(&to) && signal(to, af, self.life.t) == 0 { honk = ("red".into(), a.pos); break; } honk = ("ok".into(), a.pos); }
        let mut s = self.sh.borrow_mut(); s.honk = honk; s.t = self.life.t; s.scale = (self.g.q.scale * 100.0) as i64; s.load.clear(); for a in &self.life.cars { *s.load.entry(a.e).or_default() += 1; }
        s.braking = self.keys.contains(&KeyCode::S) || self.keys.contains(&KeyCode::Down) || self.keys.contains(&KeyCode::X);
    }
    fn sync_out(&mut self) {
        let b = self.k.get("bike"); if !matches!(b, V::O(_)) { return; }
        self.b.weak = b.at("top_mult").f32(); self.b.wobble = b.at("wobble").f32(); self.b.near = b.at("near_stop").truth(); self.b.hold = b.at("frozen").f32() > 0.0;
        self.b.load = if b.at("has_passenger").truth() { 1.0 } else { 0.0 };
        self.sync_mini();
        self.ways.clear(); self.parts_kb(&b, 0);
        for n in ["waypoint", "wild._mark"] { let w = self.k.get(n); if !w.at("visible").truth() { continue; } self.ways.push(Way { pos: w.at("position").v3(), col: w.at("col").col() }); self.parts_kb(&w, 1); }
        for p in self.k.get("police.posts").list().iter() { self.parts_kb(&p.at("mesh"), 1); }
        // quán trà đá đang có trên phố
        let n = self.w.areas.values().map(|a| a.stalls.len()).sum::<usize>() * 1000 + self.w.areas.len();
        if n != self.stall_n { self.stall_n = n; let l: Vec<V> = self.w.areas.values().flat_map(|a| a.stalls.iter()).map(|p| V::dict(vec![("pos", (*p).into()), ("road", (*p).into())])).collect(); self.k.get("city").put("stalls", V::dict(vec![("o", V::arr(l))])); }
        self.rain = self.k.get("sky.rain_amount").f32();
        self.playing = self.k.get("playing").truth(); self.stop = self.k.tree.at("paused").truth(); let st = self.k.get("stage"); self.stage = !st.at("current").str().is_empty();
        if self.shots.is_empty() { let g = self.k.vm.g("Game"); let c = g.at("s").at("clock").f32(); self.hour = (c / 60.0).rem_euclid(24.0); }
        self.life.want = if self.hour >= 22.5 || self.hour < 5.5 { (16, 6) } else { (36, 34) };
        { let s = self.sh.borrow(); self.life.want.0 = (self.life.want.0 as f32 * s.crowd).round() as usize; self.life.flash = s.flash; self.b.thrift = if s.easy { 0.6 } else { 1.0 }; }
    }

    /// những lưới kịch bản dựng để đặt ra phố: [[lưới, chỗ đặt], …]; `who` 0: gắn theo xe
    fn sync_mini(&mut self) {
        let mm = self.k.get("hud.minimap"); self.mini.on = matches!(mm, V::O(_)) && !mm.at("big").truth(); if !self.mini.on { return; }
        let g = self.k.get("gps"); let seg = g.at("_seg").int().max(0) as usize;
        self.mini.route = if g.at("active").truth() { g.at("route").list().iter().skip(seg).map(|v| v.v3()).collect() } else { vec![] };
        // đoạn đang đi thì bắt đầu từ chỗ xe, không kéo dài ra sau lưng
        if self.mini.route.len() > 1 { let (a, b) = (self.mini.route[0], self.mini.route[1]); let d = b - a; let t = ((self.b.pos - a).dot(d) / d.length_squared().max(0.01)).clamp(0.0, 1.0); self.mini.route[0] = a + d * t; }
        self.mini.marks = mm.at("markers").list().iter().map(|m| (m.at("pos").v3(), m.at("color").col())).collect();
        // độ đông tính dần, mỗi khung hình vài đoạn
        let n = self.k.get("map.edges").list().len().min(self.map.edges.len()); if n == 0 { return; } self.mini.jam.resize(n, 0.0); let t = self.k.get("traffic");
        for i in 0..8 { let e = (self.tick * 8 + i) % n; self.mini.jam[e] = self.k.vm.call(&t, "congestion", vec![V::I(e as i64)]).f32(); }
        if self.tick % 60 == 1 { let s = self.k.vm.g("Game").at("s").at("known_alleys"); self.mini.known = (0..n).filter(|e| self.map.edges[*e].hidden && s.at(&e.to_string()).truth()).collect(); }
    }
    fn parts_kb(&mut self, o: &V, who: u8) {
        let l = o.at("parts"); if !matches!(l, V::A(_)) { return; }
        for q in l.list().iter() { let q = q.list(); if q.len() < 2 { continue; } let Some(t) = q[0].obj().map(|m| m.g(s!(_s)).list().first().cloned().unwrap_or(V::Nil)) else { continue }; if let Some(i) = crate::san::id(&t) { let x = q[1].xf(); drop(q); self.kb.push((t, i, x, who)); } }
    }
    fn rules(&mut self, dt: f32) {
        use KeyCode::{E, H, LeftControl, LeftShift, RightShift, Space, X};
        let b = self.k.get("bike"); let inp = self.k.vm.g("Inputs"); let typing = inp.at("typing").truth(); let choice = inp.at("choice_open").truth(); let can = b.at("input_enabled").truth();
        let mut d = |a: &str| self.k.vm.call(&inp, "drive", vec![V::s(a)]).f32();
        let mut i = if can { Input { gas: d("throttle"), brake: d("brake"), steer: d("steer_right") - d("steer_left"), ..Default::default() } } else { Input::default() };
        if can { i.boost = self.dn(&[LeftShift, RightShift]); i.wheelie = self.dn(&[Space]) && !choice; i.hand = self.dn(&[X, LeftControl]); }
        let v = self.b.v; if can && typing && v > 1.5 { i = Input { gas: if v < 4.5 { 0.5 } else { 0.0 }, brake: if v > 6.0 { 0.25 } else { 0.0 }, ..Default::default() }; }
        let ap = b.at("autopilot_speed").f32(); if ap >= 0.0 { i.gas = if v < ap { 0.6 } else { 0.0 }; i.brake = if v > ap + 1.0 { 0.5 } else { 0.0 }; }
        if (b.at("assist").truth() || b.at("forced_assist").truth()) && i.steer.abs() < 0.15 { let f = b.at("assist_target"); if !matches!(f, V::Nil) { let t = self.k.vm.call(&f, "call", vec![self.b.pos.into(), (7.0 + v * 0.9).into()]).v3(); if t.is_finite() { let q = t - self.b.pos; let e = (q.x.atan2(q.z) - self.b.yaw + 9.4248).rem_euclid(6.2832) - 3.1416; i.steer = (-e * 2.2).clamp(-1.0, 1.0); } } }
        if self.filling > 0.0 { i = Input::default(); }
        let horn = self.dn(&[H]);
        let steps = (dt / 0.0084).ceil().max(1.0) as i32;
        let solids = std::mem::take(&mut self.w.solids);
        for _ in 0..steps { self.b.tick(&self.map, i, &solids, dt / steps as f32); }
        self.w.solids = solids;
        self.life.tick(&self.map, &mut self.b, dt, self.first, horn);
        // lách sát xe khác lúc chạy nhanh
        if self.b.v > 11.0 && self.b.down <= 0.0 { let (p, f, r) = (self.b.pos, self.b.fwd(), self.b.fwd().cross(Vec3::Y)); let (v, dz) = (self.b.v, dt * self.b.v + 0.4); let mut hit = None;
            for a in &self.life.cars { let d = a.pos - p; let z = d.dot(f); let x = d.dot(r).abs(); let rel = v - vec3(a.yaw.sin(), 0.0, a.yaw.cos()).dot(f) * a.v; if z.abs() < dz && x < if a.car { 2.3 } else { 1.7 } && rel > 6.0 && !self.close.contains(&a.id) { hit = Some((a.id, rel)); } }
            if let Some((i, rel)) = hit { self.close.push(i); if self.close.len() > 12 { self.close.remove(0); } let q = self.k.get("race"); if matches!(q, V::O(_)) { self.k.vm.call(&q, "near", vec![rel.into()]); } } }
        for e in std::mem::take(&mut self.b.ev) {
            match e {
                Ev::Bump(s) => { self.emit("bumped", vec![s.into()]); }
                Ev::Cover => play(Fx::Bump, 0.35),
                Ev::Scrape(s) => { play(Fx::Scrape, 0.8); self.shake = self.shake.max((s * 0.04).min(0.5)); for _ in 0..5 { let v = vec3(self.rng.r(-1.0, 1.0), self.rng.r(0.5, 2.0), self.rng.r(-1.0, 1.0)); self.parts.push((self.b.pos + Vec3::Y * 0.5, v, 0.5, 0.10)); } }
                Ev::Crash(s) => { play(Fx::Crash, 1.0); self.shake = 1.0; for _ in 0..16 { let v = vec3(self.rng.r(-2.5, 2.5), self.rng.r(0.5, 3.0), self.rng.r(-2.5, 2.5)); self.parts.push((self.b.pos + Vec3::Y * 0.3, v, 1.0, 0.35)); } self.emit("crashed", vec![(s / 10.0).clamp(0.3, 1.5).into()]); }
                Ev::Hit(id, r) => { play(Fx::Scrape, (r * 0.12).min(1.0)); self.shake = self.shake.max((r * 0.05).min(0.6)); if let Some(v) = self.car_info(id) { self.emit("hit_vehicle", vec![v, r.into()]); } }
                Ev::Person(id, r) => { play(Fx::Bump, 0.8); self.shake = self.shake.max(0.3); if let Some(v) = self.ped_info(id) { self.emit("hit_person", vec![v, r.into()]); } }
                Ev::Dodge(id) => if let Some(v) = self.ped_info(id) { let s = self.k.get("street"); let g = self.k.vm.field(&s, "shout"); self.k.vm.call(&g, "emit", vec![V::s("suyt"), v.at("pos"), v.at("kind")]); },
                Ev::Wheelie(t, d) => { play(Fx::Bump, 0.5); let b = d > self.best; if d > 25.0 { play(Fx::Good, 0.7); } if b { self.best = d; } let m = self.k.m.clone(); self.k.vm.call(&m, "on_wheelie", vec![t.into(), d.into(), V::B(b)]); }
                Ev::Flip => self.toast("Bốc quá tay, ngửa xe!"),
                Ev::LowFuel => self.toast("Sắp hết xăng. Cây xăng là chấm đỏ trên bản đồ"),
                Ev::Dry => self.toast("Hết xăng rồi! Dắt bộ tới cây xăng thôi"),
                Ev::Horn(_) => {}
            }
        }
        // cây xăng
        let p = self.b.pos; let slow = self.b.v.abs() < 1.0 && self.b.down <= 0.0;
        self.at_pump = self.map.pumps.iter().position(|q| { let c = q.pos + q.out * 5.5; (p - c).dot(q.out).abs() < 9.0 && (p - c).dot(q.out.cross(Vec3::Y)).abs() < 9.0 });
        let g = self.k.vm.g("Game"); let money = g.at("s").at("money").num() as f32 - self.filling * PRICE;
        if self.at_pump.is_some() && slow && self.b.fuel < TANK - 0.02 && self.dn(&[E]) && money > 100.0 { let l = (0.42 * dt).min(TANK - self.b.fuel).min(money / PRICE); self.b.fuel += l; self.filling += l; }
        else if self.filling > 0.0 { let m = ((self.filling * PRICE / 1000.0).round() as i64 * 1000).min(g.at("s").at("money").num() as i64).max(0); let t = format!("Đổ {:.2} lít xăng", self.filling); self.filling = 0.0; self.k.vm.call(&g, "add_money", vec![V::I(-m), V::s("Đổ xăng")]); self.toast(&t); }
        // hết xăng giữa đường: mua chai xăng của hàng ven đường, không có tiền thì có người sang cho
        let have = g.at("s").at("money").num() as i64;
        if self.b.dry && slow && self.dn(&[E]) && (self.at_pump.is_none() || have <= 100) {
            self.bottle += dt;
            if self.bottle > 1.0 { self.bottle = 0.0;
                if have >= BOTTLE { self.b.fuel = 1.0; self.k.vm.call(&g, "add_money", vec![V::I(-BOTTLE), V::s("Chai xăng ven đường")]); self.toast("Đổ một chai xăng một lít. Đắt hơn ở cây xăng, nhưng khỏi dắt bộ"); }
                else { self.b.fuel = 0.7; self.toast("Một bác xe ôm dừng lại, sang cho bạn ít xăng: “Chạy đi, hôm nào gặp người khác thì giúp lại.”"); } }
        } else { self.bottle = 0.0; }
        self.wheel += self.b.v * dt / 0.29;
        self.quiet(false, horn);
    }

    pub fn frame(&mut self) {
        let now = miniquad::date::now();
        let mut real = ((now - self.last) as f32).clamp(0.0005, 0.25); self.last = now;
        self.frames.push(real); if self.frames.len() > 90 { self.frames.remove(0); }
        self.ms = self.frames.iter().sum::<f32>() / self.frames.len() as f32 * 1000.0; self.fps = 1000.0 / self.ms;
        let shot = !self.shots.is_empty(); let test = !self.keys_env.is_empty() || !self.pic.is_empty();
        if shot || test { real = 1.0 / 30.0; }
        self.tick += 1; if self.tick % 60 == 0 { self.canh.sweep(); }
        if test { self.auto_keys(); }
        // kịch bản
        self.sync_in(); if !shot { let r = real.min(0.05); self.k.frame(r); } self.cmds(); crate::am::tick(); self.sync_out();
        let ts = self.k.engine.at("time_scale").num() as f32;
        let run = shot || self.driving(); let dt = if run { real.min(0.05) * ts } else { 0.0 };
        self.t += dt;
        // máy yếu thì tự hạ một bậc, không hạ độ nét trước
        if self.auto && run && self.t > 6.0 && self.w.todo == 0 { if self.ms > 23.0 { self.slow += real; } else { self.slow = (self.slow - real).max(0.0); } if self.slow > 3.0 { self.slow = -4.0; if self.level > 0 { self.level -= 1; self.g.q = LEVELS[self.level]; } else if self.g.q.scale > 0.76 { self.g.q.scale -= 0.08; } } }
        let q = self.g.q; let load = self.first; let look = self.b.fwd();
        self.w.stream(&mut self.g, self.b.pos, look, if load && !shot { 130.0 } else if shot { 230.0 } else { (q.far * 0.8).min(360.0) }, if shot { 400 } else if load { 12 } else { 2 }, &self.models);
        let r = if load { self.areas_ready() } else { 1.0 }; self.sh.borrow_mut().ready = r;
        let (sw, sh) = miniquad::window::screen_size();
        let ok = !load || self.w.todo == 0 || r > 0.999;
        if ok { if dt > 0.0 { self.rules(dt); if self.first && !shot { self.first = false; } } else { self.quiet(true, false); if self.first { self.life.tick(&self.map, &mut self.b, 0.016, true, false); self.b.ev.clear(); } } self.first = false; } else { self.quiet(true, false); }
        #[cfg(not(target_arch = "wasm32"))]
        if test && !ok { std::thread::sleep(std::time::Duration::from_millis(60)); }
        self.help = (self.help - real).max(0.0); self.clock += real as f64;
        self.camera(dt);
        crate::gui::Gui::layout(&mut self.k, sw, sh);
        let want = std::env::var("CT_N").ok().and_then(|v| v.parse().ok()).unwrap_or(5);
        let filming = self.vid.iter().any(|q| self.tick >= q.0 && self.tick < q.1); if let Some(f) = &mut self.film { f.1 += 1.0; }
        let soon = filming || self.pic.is_empty() || self.pic.split_whitespace().filter_map(|q| q.split_once(':')?.0.parse::<usize>().ok()).any(|n| n >= self.tick && n < self.tick + 3);
        if soon && (!shot || self.shot_n + 3 >= want) {
            if self.stage { self.draw_stage(sw as i32, sh as i32); } else if ok { self.draw(sw as i32, sh as i32); } else { self.g.clear(sw as i32, sh as i32, vec3(0.05, 0.035, 0.04)); }
            let (hud, g) = (self.driving() && !shot, &*self as *const Game); // HUD chỉ đọc
            if !shot && !self.clean && !(test && std::env::var("CT_TRAN").is_ok()) { crate::gui::Gui::draw(&mut self.k, real, |u| if hud || unsafe { (*g).debug } { crate::hud::draw(u, unsafe { &*g }, hud) }); crate::gui::ui(|u| u.end(&mut self.g, sw as i32, sh as i32)); }
        }
        if test && !cfg!(target_arch = "wasm32") { if let Ok(f) = std::env::var("CT_WAV") { let mut b = vec![0f32; 735]; if let Ok(mut m) = snd::MIX.lock() { m.fill(&mut b, 1, 22050.0); } self.rec.extend(b.iter().map(|x| (x * 32000.0) as i16)); if self.tick % 60 == 0 { let mut o = b"RIFF\0\0\0\0WAVEfmt \x10\0\0\0\x01\0\x01\0\x22\x56\0\0\x44\xac\0\0\x02\0\x10\0data".to_vec(); o.extend((self.rec.len() as u32 * 2).to_le_bytes()); o.extend(self.rec.iter().flat_map(|x| x.to_le_bytes())); let _ = std::fs::write(f, o); } } }
        #[cfg(not(target_arch = "wasm32"))]
        if filming { let d = self.g.shot(sw as i32, sh as i32); for q in self.vid.iter_mut().filter(|q| self.tick >= q.0 && self.tick < q.1) { use std::io::Write; use std::process::*;
            let c = q.3.get_or_insert_with(|| Command::new("ffmpeg").args(["-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", &format!("{sw}x{sh}"), "-r", "30", "-i", "-", "-c:v", "libx264", "-preset", "fast", "-crf", "13", "-pix_fmt", "yuv420p", &q.2]).stdin(Stdio::piped()).spawn().unwrap());
            let _ = c.stdin.as_mut().unwrap().write_all(&d); if self.tick + 1 == q.1 { drop(c.stdin.take()); let _ = c.wait(); println!("quay xong {}", q.2); } } }
        if !self.pic.is_empty() { let p = self.pic.clone(); for q in p.split_whitespace() { if let Some((n, f)) = q.split_once(':') { if n.parse() == Ok(self.tick) { let d = self.g.shot(sw as i32, sh as i32); save_png(f, sw as u32, sh as u32, &d); println!("{f} khung {} cảnh {} tam giác {}", self.tick, self.k.get("stage.current").str(), self.g.tris); } } } let last = p.split_whitespace().filter_map(|q| q.split_once(':')?.0.parse::<usize>().ok()).max().unwrap_or(0); if self.tick > last { for e in &self.k.vm.errs { println!("LỖI {e}"); } std::process::exit(0); } }
        if shot { self.shot_n += 1; if self.shot_n >= want && ok { let d = self.g.shot(sw as i32, sh as i32); let (.., out) = self.shots.remove(0); save_png(&out, sw as u32, sh as u32, &d); println!("{out} tam giác {} lượt {} ms {:.0}", self.g.tris, self.g.calls, self.ms); if self.shots.is_empty() { std::process::exit(0); } self.place_shot(); } }
    }
    /// phím bấm sẵn khi tự thử: "120:Enter", "200:w+" giữ, "300:w-" thả, "50:@640,400" bấm chuột, "60:!hàm" gọi hàm của main
    fn auto_keys(&mut self) {
        let ks: Vec<String> = self.keys_env.iter().filter(|k| k.0 == self.tick).map(|k| k.1.clone()).collect();
        for k in ks {
            if let Some(q) = k.strip_prefix('@') { let v: Vec<f32> = q.split(',').filter_map(|x| x.parse().ok()).collect(); let z = self.k.gui.scale; self.click(MouseButton::Left, v[0] * z, v[1] * z, true); self.click(MouseButton::Left, v[0] * z, v[1] * z, false); continue; }
            if let Some(q) = k.strip_prefix('!') { let v: Vec<&str> = q.split(',').collect(); let (p, f) = v[0].rsplit_once('.').unwrap_or(("", v[0])); let o = if p.is_empty() { self.k.m.clone() } else { self.k.get(p) }; let a = v[1..].iter().map(|x| if x.starts_with('{') { V::from_json(&serde_json::from_str(&x.replace(';', ",")).unwrap_or_default()) } else if let Some(h) = x.strip_prefix('#') { V::C(hex(u32::from_str_radix(h, 16).unwrap_or(0)).extend(1.0)) } else { x.parse::<f64>().map(V::F).unwrap_or(V::s(x)) }).collect(); self.k.vm.call(&o, f, a); self.k.vm.flush(); continue; }
            if let Some(q) = k.strip_prefix('=') { if let Some((p, v)) = q.split_once(',') { let (o, f) = p.rsplit_once('.').unwrap_or(("", p)); let o = if o.is_empty() { self.k.m.clone() } else { self.k.get(o) }; o.put(f, V::from_json(&serde_json::from_str(v).unwrap_or_default())); } continue; }
            if let Some(q) = k.strip_prefix('#') { let o = self.k.get(q); println!("{} {q} = {}", self.tick, o.str()); continue; }
            if let Some(q) = k.strip_prefix('|') { self.b.fuel = q.parse().unwrap_or(1.0); continue; }
            if k == "cot_truyen" { self.k.vm.g("Game").at("s").put("free", V::B(false)); continue; }
            if let Some(q) = k.strip_prefix('&') { let q: Vec<usize> = q.split(',').filter_map(|x| x.parse().ok()).collect(); let u = &self.map.pumps[q[0]]; let (p, o) = (u.pos + u.out * 5.5, u.out); let r = o.cross(Vec3::Y); println!("cây xăng {p}"); self.put(p - r * q[1] as f32, r.x.atan2(r.z)); self.b.fuel = 0.8; continue; }
            if k == "~" { self.clean = !self.clean; continue; }
            if let Some(q) = k.strip_prefix('%') { let v: Vec<f32> = q.split(',').filter_map(|x| x.parse().ok()).collect(); self.film = <[f32; 8]>::try_from(v).ok().map(|v| (v, 0.0)); continue; }
            if k == "^" { if let Some(p) = self.k.get("police.posts").list().first() { let (a, d) = (p.at("pos").v3(), p.at("dir").v3()); let r = d.cross(Vec3::Y); println!("chốt {a} {d}"); self.put(a - d * 16.0 - r * 5.0, d.x.atan2(d.z)); } else { println!("không có chốt"); } continue; }
            if let Some(q) = k.strip_prefix('>') { let v: Vec<f32> = q.split(',').filter_map(|x| x.parse().ok()).collect(); self.put(vec3(v[0], 0.0, v[1]), v.get(2).copied().unwrap_or(0.0).to_radians()); continue; }
            let (n, hold) = if let Some(n) = k.strip_suffix('+') { (n, 1) } else if let Some(n) = k.strip_suffix('-') { (n, 2) } else { (&*k, 0) };
            let c = match n { "Enter" => KeyCode::Enter, "Esc" => KeyCode::Escape, "Space" => KeyCode::Space, "Tab" => KeyCode::Tab, "Up" => KeyCode::Up, "Down" => KeyCode::Down, "Left" => KeyCode::Left, "Right" => KeyCode::Right, "Shift" => KeyCode::LeftShift, "F1" => KeyCode::F1, "F3" => KeyCode::F3, n => { let Some(c) = NAMES.iter().find(|x| x.0.eq_ignore_ascii_case(n)) else { println!("phím lạ {n}"); continue }; c.1 } };
            if hold != 2 { self.key(c, true, false); if n.len() == 1 { self.char(n.chars().next().unwrap()); } } if hold != 1 { self.key(c, false, false); }
        }
    }
    fn draw_stage(&mut self, sw: i32, sh: i32) { let st = self.k.get("stage"); self.canh.draw(&mut self.g, &mut self.k.vm, &st, sw, sh, self.clock as f32, self.clock); }
    fn quiet(&mut self, off: bool, horn: bool) {
        if let Ok(mut m) = snd::MIX.lock() {
            let b = &self.b; let q = !off && !b.dry && b.down <= 0.0;
            m.on = q; m.thr = b.thr; m.speed = if off { 0.0 } else { b.v.abs() }; m.rpm = 1650.0 + b.thr * 2300.0 + b.v.abs() * 150.0 + if b.pitch > 0.1 { 900.0 } else { 0.0 };
            m.horn = horn && !off; m.skid = b.skid; m.pump = self.filling > 0.0 && !off;
        }
    }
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

    /// đưa lưới của kịch bản lên card, mỗi lưới một lần; trả về tên mẫu và chỗ đặt
    fn kb_up(&mut self) -> Vec<(String, Affine3A, u8)> {
        let mut out = vec![]; let kb = std::mem::take(&mut self.kb); for q in &mut self.kb_have { q.2 += 1; }
        for (t, i, x, w) in kb {
            let k = match self.kb_have.iter().position(|q| q.1 == i) { Some(k) => k, None => {
                let k = self.kb_have.iter().position(|q| q.2 > 240).unwrap_or_else(|| { self.kb_have.push((V::Nil, usize::MAX, 0)); self.kb_have.len() - 1 });
                self.models.set(&self.g, &format!("kb{k}"), &crate::san::city(&t), true); self.kb_have[k] = (t, i, 0); k } };
            self.kb_have[k].2 = 0; out.push((format!("kb{k}"), x, w));
        } out
    }
    /// mũi tên chỉ đường nằm trên mặt đường
    fn ribbon_mesh(&self) -> Mesh {
        let mut k = Kit::new(); k.mat(kind::LAMP, 0, 1.0).glow(0.8); let c = hex(0x35c9b4); let mut next = 5.0; let mut run = 0.0;
        for w in self.ribbon.windows(2) { let l = w[0].distance(w[1]); if l < 0.01 { continue; } let f = (w[1] - w[0]) / l; let r = f.cross(Vec3::Y);
            while next < run + l { let o = w[0] + f * (next - run) + Vec3::Y * 0.06; for s in [1.0f32, -1.0] { let q = [o + f * 0.95, o - f * 0.10 + r * 0.75 * s, o - f * 0.75 + r * 0.75 * s, o + f * 0.30]; if s > 0.0 { k.quad(q[0], q[3], q[2], q[1], c); } else { k.quad(q[0], q[1], q[2], q[3], c); } } next += 3.2; }
            run += l; }
        for v in &mut k.m.v { v.nrm = [0, 127, 0, 0]; } k.m
    }
    fn draw(&mut self, sw: i32, sh: i32) {
        let mut e = env(self.hour); let kb = self.kb_up();
        { let r = self.rain; e.wet = (e.wet + r * 0.9).min(1.0); e.fog *= 1.0 + r * 0.9; e.sun_c *= 1.0 - r * 0.72; let g = vec3(0.40, 0.43, 0.47) * (1.0 - e.night * 0.93); e.zen = e.zen.lerp(g * 0.8, r * 0.8); e.hor = e.hor.lerp(g, r * 0.7); }
        let b = &self.b;
        let sk = |a: f32| (self.t * a).sin() * self.shake * 0.05;
        let look = if self.view == 2 { self.cam + b.fwd() * 5.0 + Vec3::Y * (-0.4 + b.pitch * 2.0) } else { let y = self.cam_yaw + self.orbit.x + if self.dn(&[KeyCode::B]) { 3.1416 } else { 0.0 }; b.pos + Vec3::Y * (b.y + 1.32) + vec3(y.sin(), 0.0, y.cos()) * 2.2 };
        let mut cam = self.cam + vec3(sk(41.0), sk(53.0), sk(47.0)); let mut look = look;
        if let Some((v, t)) = &self.film { let q = (t / v[6]).clamp(0.0, 1.0); let q = q * q * (3.0 - 2.0 * q); let m = |i: usize| v[i] + (v[i + 3] - v[i]) * q; let a = m(0).to_radians(); let f = b.fwd(); let r = f.cross(Vec3::Y); cam = b.pos + (f * a.cos() + r * a.sin()) * m(2) + Vec3::Y * m(1); look = b.pos + Vec3::Y * v[7]; }
        let fw = (look - cam).normalize();
        let tilt = if self.view == 2 { b.lean * 0.45 } else { b.lean * 0.07 };
        let rt0 = fw.cross(Vec3::Y).normalize();
        let up = (rt0.cross(fw) * tilt.cos() + rt0 * tilt.sin()).normalize();
        let view = Mat4::look_to_rh(cam, fw, up);
        let asp = sw as f32 / sh.max(1) as f32;
        let vp = Mat4::perspective_rh_gl(if self.film.is_some() { 50f32 } else { self.fov }.to_radians(), asp, 0.12, 1100.0) * view;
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
        for (n, x, who) in &kb { if *who == 0 { if b.down <= 0.0 { dy.add(id(n), 0.0, ins(root * *x, Vec3::ONE)); } } else { let p = Vec3::from(x.translation); let d = p.distance(cam); if d < 170.0 && seen(p, 4.0) { dy.add(id(n), d, Inst::new(x, Vec3::ONE, 0.0, self.w.light(p + Vec3::Y))); } } }
        let hl = root.transform_point3(vec3(0.0, 0.98, 0.72));
        let hd = root.transform_vector3(vec3(0.0, -0.13, 1.0)).normalize();
        let on = if b.dry || b.down > 0.0 { 0.0 } else { e.night.max(0.0) };
        if on > 0.05 { gl.push(Glow { p: hl, r: 0.45, c: vec4(1.0, 0.92, 0.75, 0.5 * on) }); }
        let tail = root.transform_point3(vec3(0.0, 0.80, -0.98));
        let bk = self.dn(&[KeyCode::S, KeyCode::Down, KeyCode::X]);
        gl.push(Glow { p: tail, r: if bk { 0.42 } else { 0.22 }, c: vec4(1.0, 0.08, 0.04, if bk { 0.9 } else { 0.25 + 0.4 * e.night }) });
        // ---- xe cộ
        // ---- các tay đua
        for (p, yaw, lean, k) in &self.sh.borrow().racers { let d = p.distance(cam); if d > 260.0 || !seen(*p, 5.0) { continue; }
            let x = Affine3A::from_translation(*p) * Affine3A::from_rotation_y(*yaw) * Affine3A::from_rotation_z(*lean);
            dy.add(id(&format!("may{k}{}", if d > 40.0 { "_xa" } else { "" })), d, Inst::new(&x, Vec3::ONE, 0.0, self.w.light(*p + Vec3::Y)));
            let f = vec3(yaw.sin(), 0.0, yaw.cos()); gl.push(Glow { p: *p - f * 1.0 + Vec3::Y * 0.95, r: 0.34, c: vec4(1.0, 0.08, 0.04, 0.9) });
            gl.push(Glow { p: *p + Vec3::Y * 2.35, r: 0.22, c: [vec4(1.0, 0.75, 0.2, 0.9), vec4(0.3, 0.9, 1.0, 0.9), vec4(1.0, 0.4, 0.8, 0.9)][[0, 0, 1, 1, 2, 2][*k % 6]] }); }
        for a in &self.life.cars {
            let d = a.pos.distance(cam); if d > 190.0 || !seen(a.pos, 5.0) { continue; }
            // xe đỗ ngay sau lưng, trùm lên máy quay thì đừng vẽ
            { let q = cam - a.pos; let f = vec3(a.yaw.sin(), 0.0, a.yaw.cos()); let (l, w) = if a.car { if a.kind == 1 { (5.6, 1.7) } else { (2.5, 1.2) } } else if a.kind >= 6 { (1.9, 1.3) } else { (1.3, 0.6) }; if q.dot(f).abs() < l && q.dot(f.cross(Vec3::Y)).abs() < w && q.y < 3.6 { continue; } }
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
            if p.fell > 0.0 { let k = (7.0 - p.fell).min(p.fell).clamp(0.0, 0.5) * 2.0; dy.add(id(&format!("nguoi{}_0", p.kind)), d, Inst::new(&(at(p.pos + Vec3::Y * 0.12 * k, p.yaw, 1.0) * Affine3A::from_rotation_x(-1.5 * k)), Vec3::ONE, 0.0, self.w.light(p.pos + Vec3::Y))); continue; }
            let f = if p.v > 0.0 { 1 + (p.step * 8.0) as usize % 8 } else { 0 };
            dy.add(id(&format!("nguoi{}_{f}", p.kind)), d, Inst::new(&at(p.pos, p.yaw, 1.0), Vec3::ONE, 0.0, self.w.light(p.pos + Vec3::Y)));
        }
        // ---- khách chờ, điểm đến: cột sáng
        let bob = (self.t * 2.4).sin() * 0.08;
        let mut mark = |p: Vec3, c: Vec3| if p.distance(cam) < 260.0 { for i in 0..9 { gl.push(Glow { p: p + Vec3::Y * (2.5 + bob + i as f32 * 0.55), r: 0.5 - i as f32 * 0.03, c: c.extend(0.55 - i as f32 * 0.055) }); } };
        for w in &self.ways { mark(w.pos, w.col.xyz()); }
        if !self.clean && self.models.ids.contains_key("kb_duong") && !self.ribbon.is_empty() { dy.add(id("kb_duong"), 0.0, Inst::new(&Affine3A::IDENTITY, Vec3::ONE, 0.0, Vec3::ZERO)); }
        // ---- đèn giao thông
        for n in &self.map.lights { let c = self.map.nodes[*n]; if c.distance(cam) > 150.0 { continue; }
            for ei in &self.map.adj[*n] { let ed = &self.map.edges[*ei]; if ed.kind == BRIDGE { continue; } let out = if ed.a == *n { ed.dir } else { -ed.dir }; let r = out.cross(Vec3::Y);
                let p = c + out * (self.map.node_r(*n) * 1.25 + 3.6) - r * (WIDTH[ed.kind] * 0.5 + 0.5); // bên phải của người đi vào
                if !seen(p, 6.0) { continue; }
                let yaw = out.x.atan2(out.z);
                dy.add(id("coc"), 0.0, Inst::new(&at(p, yaw, 1.0), Vec3::ONE, 0.0, self.w.light(p + Vec3::Y)));
                if self.life.flash && (self.life.t * 1.6).fract() > 0.5 { continue; } let g = if self.life.flash { 1 } else { signal(*n, -out, self.life.t) };
                let (y, c) = [(4.86, vec3(1.0, 0.10, 0.05)), (4.55, vec3(1.0, 0.68, 0.08)), (4.24, vec3(0.10, 1.0, 0.45))][g as usize];
                for (h, x) in [(0.0, 1.35f32), (-2.35, 0.0)] { let q = p + r * x + Vec3::Y * (y + h) + out * 0.17; if out.dot(cam - q) > 0.0 { gl.push(Glow { p: q, r: 0.42, c: c.extend(0.85) }); gl.push(Glow { p: q, r: 0.16, c: c.extend(1.0) }); } } } }
        // bụi, khói xả
        let dt = if self.stop { 0.0 } else { 1.0 / self.fps.max(20.0) };
        if b.thr > 0.3 && !b.dry && self.rng.p(0.25) { let q = root.transform_point3(vec3(-0.16, 0.30, -0.95)); let v = -b.fwd() * 0.5 + Vec3::Y * 0.4; self.parts.push((q, v, 0.6, 0.07)); }
        if b.skid > 0.2 { self.parts.push((b.pos - b.fwd() * 0.6 + Vec3::Y * 0.1, Vec3::Y * 0.6, 0.8, 0.22)); }
        for p in &mut self.parts { p.0 += p.1 * dt; p.1 *= 1.0 - dt * 1.5; p.2 -= dt; p.3 += dt * 0.5; } self.parts.retain(|p| p.2 > 0.0);
        let dust = (e.amb_u + e.sun_c * 0.12).min(Vec3::splat(0.75));
        for p in &self.parts { gl.push(Glow { p: p.0, r: p.3, c: (dust * vec3(0.95, 0.9, 0.82)).extend(2.0 + (p.2 * 0.35).min(0.28)) }); }
        // bóng mờ dưới xe ở xa vùng bóng động
        let head = (hl.extend(on * 3.2), hd);
        let focus = b.pos + fw * vec3(1.0, 0.0, 1.0) * 7.0;
        self.g.frame(sw, sh, vp, cam, focus, rt0, up, &e, self.t, head, &st, &lv, &self.models, &near, &dy, &gl);
        self.sh.borrow_mut().cam = Some((vp, self.k.view.at("size").v2()));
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

/// loại người đi bộ theo dáng: để giọng nói và lời kêu khớp người
fn ped_kind(k: usize) -> &'static str { match k { 7 | 8 => "bacu", 2 | 3 | 5 => "sinhvien", _ => "nguoi" } }
macro_rules! names { ($($k:ident $c:expr;)*) => { const NAMES: &[(&str, KeyCode, i64)] = &[$((stringify!($k), KeyCode::$k, $c)),*]; } }
names! { A 65; B 66; C 67; D 68; E 69; F 70; G 71; H 72; I 73; J 74; K 75; L 76; M 77; N 78; O 79; P 80; Q 81; R 82; S 83; T 84; U 85; V 86; W 87; X 88; Y 89; Z 90;
    Key0 48; Key1 49; Key2 50; Key3 51; Key4 52; Key5 53; Key6 54; Key7 55; Key8 56; Key9 57; Kp0 4194438; Kp1 4194439; Kp2 4194440; Kp3 4194441; Kp4 4194442; Space 32; Escape 4194305; Tab 4194306; Backspace 4194308; Enter 4194309; KpEnter 4194310; Delete 4194312; Home 4194317; End 4194318; Left 4194319; Up 4194320; Right 4194321; Down 4194322; LeftShift 4194325; RightShift 4194325; LeftControl 4194326; RightControl 4194326; F3 4194334; }
fn code(k: KeyCode) -> Option<i64> { NAMES.iter().find(|n| n.1 == k).map(|n| n.2) }
