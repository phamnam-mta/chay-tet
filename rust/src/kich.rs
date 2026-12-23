//! Chạy cốt truyện, giao diện và các cảnh trong phòng bằng kịch bản; nối với xe, phố, xe cộ viết bằng Rust.
use crate::gd::*;
use crate::map::Map;
use crate::node::*;
use crate::s;
use glam::*;
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::Rc;

pub enum Cmd { Place(Vec3, f32), Shake(f32), Snap, CamMode, Stun(usize, f32, bool), Knock(usize), Jam(usize, usize), JamEnd, HonkPeople, Gfx(i64), GfxPin, Full(bool), Quit, OpenUrl(String), Ribbon(Vec<Vec3>), Play { id: i64, path: String, db: f32, pitch: f32 }, Stop(i64), Vol(i64, f32), Bus(f32) }
/// những thứ kịch bản hỏi và phần vẽ, phần xe cập nhật mỗi khung hình
pub struct Shared {
    /// phố đông cỡ nào (1 là thường), đèn chỉ nháy vàng, chạy tự do thoải mái; các tay đua: chỗ, hướng, nghiêng, kiểu xe
    pub crowd: f32, pub flash: bool, pub easy: bool, pub racers: Vec<(Vec3, f32, f32, usize)>,
    pub cmds: Vec<Cmd>, pub map: std::sync::Arc<Map>, pub args: Vec<String>, pub t0: f64, pub t: f32, pub braking: bool, pub ready: f32, pub load: HashMap<usize, usize>, pub honk: (String, Vec3), pub files: HashMap<String, String>, pub mem: bool,
    pub bus: f32, pub next: i64, pub real: f32, pub scale: i64, pub full: bool, pub clip: String, pub cam: Option<(Mat4, Vec2)>, pub web: bool, pub now: f64, pub len: Rc<HashMap<String, f32>>,
}
pub struct Bridge { pub sh: Rc<RefCell<Shared>>, rx: HashMap<String, regex_lite::Regex> }
impl Bridge { fn rx(&mut self, p: &str) -> Result<&regex_lite::Regex, String> { if !self.rx.contains_key(p) { self.rx.insert(p.into(), regex_lite::Regex::new(p).map_err(|e| e.to_string())?); } Ok(&self.rx[p]) } }
const B64: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
impl Host for Bridge {
    fn sys(&mut self, n: &str, a: &[V]) -> Result<V, String> {
        let f = |i: usize| a.get(i).map(|v| v.f32()).unwrap_or(0.0); let st = |i: usize| a.get(i).map(|v| v.str().to_string()).unwrap_or_default();
        if let Some(q) = n.strip_prefix("g_") { return Ok(crate::gui::paint(q, a)); }
        if let Some(q) = n.strip_prefix("m_") { return crate::san::mesh_sys(q, a); }
        match n { "rx" => { let r = self.rx(&st(0))?; let t = st(1); return Ok(r.captures(&t).map(|c| V::arr(c.iter().map(|g| V::s(g.map(|m| m.as_str()).unwrap_or(""))).collect())).unwrap_or(V::Nil)); }
            "rx_sub" => { let r = self.rx(&st(0))?; let t = st(1); return Ok(V::s(&if a[3].truth() { r.replace_all(&t, &*st(2)) } else { r.replace(&t, &*st(2)) })); } _ => {} }
        let mut s = self.sh.borrow_mut(); let s = &mut *s;
        Ok(match n {
            "args" => V::arr(s.args.iter().map(|x| V::s(x)).collect()), "feature" => V::B(st(0) == "web" && s.web), "msec" => V::I(((s.now - s.t0) * 1000.0) as i64), "unix" => V::F(s.now), "real_dt" => V::F(s.real as f64),
            "quit" => { s.cmds.push(Cmd::Quit); V::Nil } "open_url" => { s.cmds.push(Cmd::OpenUrl(st(0))); V::Nil } "clip" => { s.clip = st(0); if !s.mem { miniquad::window::clipboard_set(&s.clip); } V::Nil } "clip_get" => V::s(&if s.mem { None } else { miniquad::window::clipboard_get() }.unwrap_or(s.clip.clone())),
            "f_has" => V::B(if st(0).starts_with("user://") { s.file(&st(0)).is_some() } else { false }), "f_get" => V::s(&s.file(&st(0)).unwrap_or_default()), "f_put" => { let (p, t) = (st(0), st(1)); if !s.mem { crate::store::put(&fname(&p), &t); } s.files.insert(p, t); V::Nil } "f_del" => { let p = st(0); if !s.mem { crate::store::put(&fname(&p), ""); } s.files.insert(p, String::new()); V::Nil }
            "js" => js(&st(0)),
            "rng" => { let mut x = a[0].int() as u64 | 1; x ^= x << 13; x ^= x >> 7; x ^= x << 17; V::I(x as i64) } "rng01" => V::F(((a[0].int() as u64).wrapping_mul(0x2545F4914F6CDD1D) >> 32) as f64 / 4294967296.0),
            "a_play" => { s.next += 1; let id = s.next; s.cmds.push(Cmd::Play { id, path: st(0), db: f(1), pitch: f(2) }); V::I(id) } "a_stop" => { s.cmds.push(Cmd::Stop(a[0].int())); V::Nil } "a_vol" => { s.cmds.push(Cmd::Vol(a[0].int(), f(1))); V::Nil } "a_bus" => V::F(s.bus as f64), "a_setbus" => { s.bus = f(0); s.cmds.push(Cmd::Bus(f(0))); V::Nil }
            "a_len" => { let p = st(0); if let Some(l) = s.len.get(&*fname(&p)) { V::F(*l as f64) } else if p.starts_with("sfx:") || p.contains("music") { V::F(crate::am::len_of(&p)) } else { V::F(0.0) } }
            "a_warm" => { crate::am::warm(&st(0)); V::Nil } "web_ev" => crate::store::event().map(|t| V::from_json(&serde_json::from_str(&t).unwrap_or_default())).unwrap_or(V::Nil),
            "res_has" => { let p = st(0); V::B(s.len.contains_key(&fname(&p)) || p.contains("/sfx/")) }
            "http" => V::I(crate::store::post(&st(0), &st(1))), "http_get" => crate::store::reply(a[0].int()).map(|t| V::s(&t)).unwrap_or(V::Nil),
            "b64" => { let d = st(0); V::s(&b64(d.as_bytes())) } "unb64" => { let t = st(0); let mut o = vec![]; let (mut b, mut n) = (0u32, 0); for c in t.bytes() { if let Some(i) = B64.iter().position(|x| *x == c) { b = b << 6 | i as u32; n += 6; if n >= 8 { n -= 8; o.push((b >> n) as u8); b &= (1 << n) - 1; } } } V::s(&String::from_utf8_lossy(&o)) }
            "gpu" => V::s(""), "mix" => mix(&a[0], &a[1], a[2].num()), "ease" => V::F(ease(a[0].num(), a[1].int(), a[2].int())),
            "min_size" => crate::gui::min_of(a[0].obj().ok_or("min_size")?).into(), "scroll_to" => { crate::gui::scroll_to(a[0].obj().ok_or("scroll")?, a[1].obj().ok_or("scroll")?); V::Nil }
            "unproject" => { if let Some((m, z)) = s.cam { let p = m * a[1].v3().extend(1.0); vec2((p.x / p.w * 0.5 + 0.5) * z.x, (0.5 - p.y / p.w * 0.5) * z.y).into() } else { V::V2(Vec2::ZERO) } } "behind" => V::B(s.cam.is_none_or(|(m, _)| (m * a[1].v3().extend(1.0)).w <= 0.05)),
            // xe, phố
            "bike_place" => { s.cmds.push(Cmd::Place(a[0].v3(), f(1))); V::Nil } "braking" => V::B(s.braking), "shake" => { s.cmds.push(Cmd::Shake(f(0))); V::Nil } "cam_snap" => { s.cmds.push(Cmd::Snap); V::Nil } "cam_mode" => { s.cmds.push(Cmd::CamMode); V::Nil }
            "light" => { let n = a[0].int() as usize; if s.flash || !s.map.lights.contains(&n) { V::s("none") } else { V::s(["red", "yellow", "green"][crate::sim::signal(n, a[1].v3(), s.t) as usize]) } } "light_left" => V::I(crate::sim::signal_left(a[0].int() as usize, a[1].v3(), s.t) as i64),
            "honk" => V::arr(vec![V::s(&s.honk.0), s.honk.1.into()]), "honk_people" => { s.cmds.push(Cmd::HonkPeople); V::Nil } "stun" => { s.cmds.push(Cmd::Stun(a[0].int() as usize, f(1), a[2].truth())); V::Nil } "knock" => { s.cmds.push(Cmd::Knock(a[0].int() as usize)); V::Nil }
            "edge_load" => V::I(s.load.get(&(a[0].int() as usize)).copied().unwrap_or(0) as i64), "jam" => { s.cmds.push(Cmd::Jam(a[0].int() as usize, a[1].int() as usize)); V::Nil } "jam_end" => { s.cmds.push(Cmd::JamEnd); V::Nil }
            "node_r" => V::F(s.map.node_r(a[0].int() as usize) as f64 * 1.25), "night" => V::F(crate::gfx::env(f(0)).night as f64), "city_ready" => V::F(s.ready as f64), "ribbon" => { s.cmds.push(Cmd::Ribbon(a[0].list().iter().map(|v| v.v3()).collect())); V::Nil }
            "curb" => match s.map.marks.iter().find(|m| m.id == st(0)) { Some(m) => V::dict(vec![("pos", m.curb.into()), ("road", m.road.into()), ("edge", V::I(m.edge as i64)), ("side", V::F(1.0))]), None => V::Nil },
            "clip_poly" => { // giao của hai hình lồi
                let g = |i: usize| a[i].list().iter().map(|v| v.v2()).collect::<Vec<Vec2>>(); let (mut p, q) = (g(0), g(1)); let area: f32 = (0..q.len()).map(|i| q[i].perp_dot(q[(i + 1) % q.len()])).sum();
                for i in 0..q.len() { let (u, w) = (q[i], q[(i + 1) % q.len()]); let e = |x: Vec2| (w - u).perp_dot(x - u) * area.signum(); let mut o = vec![]; for k in 0..p.len() { let (x, y) = (p[k], p[(k + 1) % p.len()]); let (s, t) = (e(x), e(y)); if s >= 0.0 { o.push(x); } if (s >= 0.0) != (t >= 0.0) { o.push(x + (y - x) * (s / (s - t))); } } p = o; }
                V::arr(p.into_iter().map(V::V2).collect()) }
            "road" => { s.crowd = f(0); s.flash = a[1].truth(); s.easy = a[2].truth(); V::Nil } "racers" => { s.racers = a[0].list().iter().map(|r| { let r = r.list(); (r[0].v3(), r[1].f32(), r[2].f32(), r[3].int() as usize) }).collect(); V::Nil }
            "pumps" => V::arr(s.map.pumps.iter().map(|p| (p.pos + p.out * 5.5).into()).collect()),
            "full" => V::B(s.full), "set_full" => { s.full = a[0].truth(); s.cmds.push(Cmd::Full(s.full)); V::Nil } "gfx" => { s.cmds.push(Cmd::Gfx(a[0].int())); V::Nil } "gfx_pin" => { s.cmds.push(Cmd::GfxPin); V::Nil } "gfx_scale" => V::I(s.scale),
            _ => return Err(format!("chưa có Sys.{n}")),
        })
    }
}
pub fn fname(p: &str) -> String { p.rsplit('/').next().unwrap_or(p).to_string() }
pub fn b64(d: &[u8]) -> String { let mut o = String::new(); for c in d.chunks(3) { let b = (c[0] as u32) << 16 | (*c.get(1).unwrap_or(&0) as u32) << 8 | *c.get(2).unwrap_or(&0) as u32; for i in 0..4 { if i <= c.len() { o.push(B64[(b >> (18 - i * 6)) as usize & 63] as char); } else { o.push('='); } } } o }
#[cfg(target_arch = "wasm32")]
fn js(c: &str) -> V { crate::store::js(c).map(|t| V::from_json(&serde_json::from_str(&t).unwrap_or_default())).unwrap_or(V::Nil) }
#[cfg(not(target_arch = "wasm32"))]
fn js(_: &str) -> V { V::Nil }
impl Shared {
    pub fn new(map: std::sync::Arc<Map>) -> Shared { let now = crate::store::now(); Shared { crowd: 1.0, flash: false, easy: false, racers: vec![], cmds: vec![], map, args: vec![], t0: now, t: 0.0, braking: false, ready: 1.0, load: HashMap::new(), honk: (String::new(), Vec3::ZERO), files: HashMap::new(), mem: false, bus: 0.0, next: 0, real: 0.016, scale: 100, full: false, clip: String::new(), cam: None, web: cfg!(target_arch = "wasm32"), now, len: Rc::new(crate::am::lengths()) } }
    fn file(&mut self, p: &str) -> Option<String> { if !self.files.contains_key(p) { let t = if self.mem { String::new() } else { crate::store::get(&fname(p)) }; self.files.insert(p.into(), t); } self.files.get(p).filter(|t| !t.is_empty()).cloned() }
}

pub struct Kich { pub vm: Vm, pub sh: Rc<RefCell<Shared>>, pub root: Rc<Obj>, pub m: V, pub tree: V, pub input: V, pub view: V, pub engine: V, pub gui: crate::gui::Gui, frames: i64, autos: Vec<V> }
const SINGLES: [&str; 14] = ["SceneTree", "Viewport", "Input", "InputMap", "Engine", "OS", "Time", "DisplayServer", "ProjectSettings", "AudioServer", "JavaScriptBridge", "Marshalls", "ResourceLoader", "RenderingServer"];
impl Kich {
    pub fn new(sh: Rc<RefCell<Shared>>) -> Result<Kich, String> {
        let mut vm = Vm::new(Rc::new(RefCell::new(Bridge { sh: sh.clone(), rx: HashMap::new() })));
        vm.seed = (sh.borrow().now * 1000.0) as u64 | 1;
        vm.many(include_str!("../kich/goc.gd"))?;
        for t in [include_str!("../data/kich.gd"), include_str!("../kich/thay.gd"), include_str!("../kich/dua.gd")] { vm.many(t)?; }
        vm.patch(include_str!("../kich/va.gd"))?;
        vm.load("main", include_str!("../kich/main.gd"))?;
        vm.link()?; vm.kinds();
        for n in SINGLES { let V::Cl(c) = vm.g(&format!("{n}_")) else { return Err(format!("thiếu {n}")) }; let o = vm.make(c, vec![]); vm.glob.insert(sy(n), o); }
        let V::Cl(n) = vm.g("Node") else { return Err("Node".into()) };
        let root = vm.make(n, vec![]); root.put("_in", V::B(true)); vm.g("SceneTree").put("root", root.clone());
        let mut autos = vec![];
        let mk = |vm: &mut Vm, c: &str, g: &str| { let V::Cl(c) = vm.g(c) else { panic!("thiếu {c}") }; let o = vm.make(c, vec![]); vm.glob.insert(sy(g), o.clone()); o };
        for (c, g) in [("gfx", "Gfx"), ("game", "Game"), ("inputs", "Inputs"), ("voice", "Voice"), ("ai_client", "AI"), ("story", "Story"), ("sfx", "Sfx")] { autos.push(mk(&mut vm, c, g)); }
        for a in &autos { vm.call(&root, "add_child", vec![a.clone()]); }
        let (tree, input, view, engine) = (vm.g("SceneTree"), vm.g("Input"), vm.g("Viewport"), vm.g("Engine"));
        let mut k = Kich { vm, sh, root: root.obj().unwrap().clone(), m: V::Nil, tree, input, view, engine, gui: Default::default(), frames: 0, autos };
        let t = k.vm.g("UIKit"); let t = k.vm.call(&t, "init_theme", vec![]); crate::gui::set_theme(&t);
        k.boot(); Ok(k)
    }
    fn boot(&mut self) {
        let V::Cl(c) = self.vm.g("main") else { return }; let m = self.vm.make(c, vec![]); self.vm.glob.insert(sy("main_"), m.clone()); self.m = m.clone();
        self.vm.call(&V::O(self.root.clone()), "add_child", vec![m]); self.vm.flush();
    }
    pub fn get(&mut self, path: &str) -> V { let mut o = self.m.clone(); for q in path.split('.') { o = self.vm.field(&o, q); } o }
    fn walk(&self, o: &Rc<Obj>, mode: i64, paused: bool, f: &dyn Fn(&K) -> bool, out: &mut Vec<Rc<Obj>>) {
        let m = match o.i(s!(process_mode)) { 0 => mode, m => m };
        let ok = match m { 3 => true, 4 => false, 2 => paused, _ => !paused };
        if ok && f(&kind(o)) { out.push(o.clone()); }
        for c in o.kids() { self.walk(&c, m, paused, f, out); }
    }
    pub fn able(&self, f: &dyn Fn(&K) -> bool) -> Vec<Rc<Obj>> { let mut v = vec![]; self.walk(&self.root, 1, self.tree.at("paused").truth(), f, &mut v); v }
    pub fn frame(&mut self, real: f32) {
        { let mut s = self.sh.borrow_mut(); s.real = real; s.now = if s.mem { s.now + real as f64 } else { crate::store::now() }; }
        self.frames += 1; self.engine.put("frames", V::I(self.frames));
        let d = real as f64 * self.engine.at("time_scale").num(); self.tree.put("dt", V::F(d));
        let sig = self.vm.field(&self.tree.clone(), "process_frame"); self.vm.call(&sig, "emit", vec![]);
        for o in self.able(&|k| k.proc_) { if o.dead.get() || !o.b(s!(_in)) { continue; } let v = V::O(o); self.vm.call(&v, "_process", vec![V::F(d)]); }
        let t = self.tree.clone(); self.vm.call(&t, "_late", vec![V::F(d), V::F(real as f64)]);
        self.vm.flush();
        if self.tree.at("reload").truth() { self.tree.put("reload", V::B(false)); self.tree.put("paused", V::B(false)); self.engine.put("time_scale", V::F(1.0)); let m = self.m.clone(); self.vm.call(&m, "free", vec![]); self.tree.put("_tweens", V::arr(vec![])); self.tree.put("_timers", V::arr(vec![])); let g = self.vm.g("Game"); self.vm.call(&g, "new_game", vec![]); self.boot(); }
        let _ = &self.autos;
    }
    /// gửi một sự kiện phím tới các nút theo thứ tự như bản cũ
    pub fn key(&mut self, code: i64, down: bool, ch: Option<char>, echo: bool) -> bool {
        let keys = self.input.at("keys"); if let V::D(d) = &keys { if down { d.borrow_mut().insert(Key::I(code), V::B(true)); } else { d.borrow_mut().shift_remove(&Key::I(code)); } }
        let V::Cl(c) = self.vm.g("InputEventKey") else { return false }; let e = self.vm.make(c, vec![]);
        e.put("keycode", V::I(code)); e.put("physical_keycode", V::I(code)); e.put("pressed", V::B(down)); e.put("echo", V::B(echo)); e.put("unicode", V::I(ch.map(|c| c as i64).unwrap_or(0)));
        self.view.put("handled", V::B(false));
        for (n, f) in [("_input", (|k: &K| k.inp) as fn(&K) -> bool), ("", |_| false), ("_unhandled_key_input", |k| k.ukey), ("_unhandled_input", |k| k.keys)] {
            if n.is_empty() { if down && crate::gui::Gui::key(self, code) { return true; } continue; }
            for o in self.able(&f).into_iter().rev() { self.vm.call(&V::O(o), n, vec![e.clone()]); if self.view.at("handled").truth() { self.vm.flush(); return true; } }
        }
        self.vm.flush(); false
    }
    pub fn held(&self, c: i64) -> bool { if let V::D(d) = self.input.at("keys") { d.borrow().contains_key(&Key::I(c)) } else { false } }
    pub fn release(&mut self) { if let V::D(d) = self.input.at("keys") { d.borrow_mut().clear(); } }
}
#[cfg(test)]
mod tests {
    use super::*;
    pub fn k(args: &str) -> Kich {
        let mut s = Shared::new(std::sync::Arc::new(Map::load(include_str!("../data/city.json")))); s.mem = true; s.args = args.split(' ').map(|x| x.to_string()).collect();
        Kich::new(Rc::new(RefCell::new(s))).unwrap()
    }
    #[test] fn tuan() {
        let a = std::env::var("CT_ARGS").unwrap_or("--autoweek=1".into());
        let t = std::time::Instant::now(); let mut k = k(&a); println!("mở {:?}", t.elapsed());
        let n: usize = std::env::var("CT_N").ok().and_then(|v| v.parse().ok()).unwrap_or(400000);
        let mut end = false;
        for i in 0..n {
            k.frame(0.033);
            for c in std::mem::take(&mut k.sh.borrow_mut().cmds) { match c { Cmd::Quit => end = true, Cmd::Place(p, y) => { let _ = (p, y); } _ => {} } }
            if i % 60 == 0 { crate::san::sweep(); }
            if i % 1000 == 0 { let m = std::fs::read_to_string("/proc/self/statm").ok().and_then(|t| t.split(' ').nth(1).and_then(|x| x.parse::<usize>().ok())).unwrap_or(0) / 256; println!("khung {i}: {m} MB, lưới {:?}", crate::san::alive()); assert!(m < 1500, "rò bộ nhớ"); }
            if end { println!("hết sau {i} khung {:?}", t.elapsed()); break; }
            if k.vm.errs.len() > 25 { break; }
        }
        let e: std::collections::BTreeSet<_> = k.vm.errs.iter().collect(); for x in &e { println!("LỖI {x}"); } assert!(e.is_empty()); assert!(end);
    }
}
