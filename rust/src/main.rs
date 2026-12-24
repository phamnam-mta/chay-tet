//! Chạy Tết — bản Rust.
#![cfg_attr(windows, windows_subsystem = "windows")]
mod gd;
mod md5;
mod node;
mod gui; mod kich; mod san; mod am; mod canh; mod kho;
mod city; mod game; mod gfx; mod hud; mod kit; mod map; mod pack; mod sim; mod snd; mod store;
mod telex; mod tex; mod ui; mod world;
use miniquad::*;

struct Stage { g: Option<game::Game>, load: game::Loader }
impl EventHandler for Stage {
    fn update(&mut self) {}
    fn draw(&mut self) {
        if let Some(g) = &mut self.g { g.frame(); }
        else if let Some(g) = self.load.step() { self.g = Some(g); }
    }
    fn key_down_event(&mut self, k: KeyCode, _m: KeyMods, rep: bool) { if let Some(g) = &mut self.g { g.key(k, true, rep); } }
    fn char_event(&mut self, c: char, _m: KeyMods, _r: bool) { if let Some(g) = &mut self.g { g.char(c); } }
    fn mouse_wheel_event(&mut self, x: f32, y: f32) { if let Some(g) = &mut self.g { g.wheel(x, y); } }
    fn key_up_event(&mut self, k: KeyCode, _m: KeyMods) { if let Some(g) = &mut self.g { g.key(k, false, false); } }
    fn mouse_motion_event(&mut self, x: f32, y: f32) { if let Some(g) = &mut self.g { g.mouse(x, y); } }
    fn mouse_button_down_event(&mut self, b: MouseButton, x: f32, y: f32) { if let Some(g) = &mut self.g { g.click(b, x, y, true); } }
    fn mouse_button_up_event(&mut self, b: MouseButton, x: f32, y: f32) { if let Some(g) = &mut self.g { g.click(b, x, y, false); } }
    fn window_minimized_event(&mut self) { if let Some(g) = &mut self.g { g.release(); } }
}
#[test]
fn pack_same() { let m = map::Map::load(include_str!("../data/city.json")); let a = pack::write(&city::build(&m, 81)); let b = pack::write(&pack::read(&a)); assert!(a == b && a.len() > 1000); }
fn main() {
    // miniquad chỉ xin OpenGL 2.1; Mesa đời cũ (Ubuntu 20.04) trả đúng bản thấp nên shader 3.30 không dịch được
    #[cfg(target_os = "linux")]
    for (k, v) in [("MESA_GL_VERSION_OVERRIDE", "3.3COMPAT"), ("MESA_GLSL_VERSION_OVERRIDE", "330")] { if std::env::var_os(k).is_none() { std::env::set_var(k, v); } }
    let film = std::env::var("CT_VID").is_ok();
    let shot = film || std::env::var("CT_SHOT").is_ok() || std::env::var("CT_PIC").is_ok();
    let conf = conf::Conf {
        window_title: "Chạy Tết".into(), window_width: if film { 1920 } else if shot { 1600 } else { 1280 }, window_height: if film { 1080 } else if shot { 900 } else { 720 }, high_dpi: true, fullscreen: !shot && std::env::args().any(|a| a == "--toan-man-hinh"),
        platform: conf::Platform { webgl_version: conf::WebGLVersion::WebGL2, ..Default::default() }, ..Default::default()
    };
    start(conf, || Box::new(Stage { g: None, load: game::Loader::new() }));
}
#[test]
fn size() {
    let m = map::Map::load(include_str!("../data/city.json"));
    for e in [81usize, 129, 82] {
        let t = std::time::Instant::now();
        let b = city::build(&m, e);
        let s = |f: &dyn Fn(&city::Cell) -> &kit::Mesh| (b.cells.iter().map(|c| f(c).i.len() / 3).sum::<usize>(), b.cells.iter().map(|c| f(c).v.len()).sum::<usize>());
        println!("{e} dài {:.0} ô {} gần {:?} nhỏ {:?} xa {:?} lá {:?} đồ {} đèn {} {:?}", m.edges[e].len, b.cells.len(), s(&|c| &c.near), s(&|c| &c.det), s(&|c| &c.far), s(&|c| &c.leaf), b.cells.iter().map(|c| c.props.len()).sum::<usize>(), b.lights.len(), t.elapsed());
    }
    let ms = kit::load_models(include_bytes!("../data/models.bin")); let mut l: Vec<_> = ms.iter().map(|(k, m)| (m.i.len() / 3, k.clone())).collect(); l.sort(); l.reverse(); println!("{:?}", &l[..8]);
    println!("trạm xăng {}", m.pumps.len()); for p in m.pumps.iter().take(3) { println!("{:?} {}", p.pos, m.edges[p.e].name); }
}

/// lái ngẫu nhiên nhiều phút: không kẹt, không lỗi số, xe cộ vẫn đông
#[test]
fn drive() {
    use glam::*;
    let m = map::Map::load(include_str!("../data/city.json"));
    let mut far = 0.0f32; let (mut wh, mut cr, mut hit) = (0, 0, 0);
    for seed in 0..6u64 {
        let mut r = kit::Rng::new(seed + 1);
        let e = &m.edges[r.n(m.edges.len())];
        let p = m.nodes[e.a].lerp(m.nodes[e.b], 0.5);
        let mut b = sim::Bike::new(p, e.dir.x.atan2(e.dir.z)); b.fuel = 4.0;
        let mut l = sim::Life::new(); l.tick(&m, &mut b, 0.016, true, false);
        let (mut still, mut last, mut i) = (0.0f32, b.pos, sim::Input::default());
        for k in 0..60 * 120 {
            // bám giữa đường, thỉnh thoảng bốc đầu
            let n = m.nearest(b.pos, true).unwrap(); let d = m.edges[n.e].dir; let d = if d.dot(b.fwd()) < 0.0 { -d } else { d };
            let want = d - (b.pos - n.point - d.cross(Vec3::Y) * map::WIDTH[m.edges[n.e].kind] * 0.25) * 0.12;
            let cr_ = b.fwd().cross(want.normalize()).y;
            i.steer = (-cr_ * 2.5).clamp(-1.0, 1.0); i.gas = 1.0; i.brake = 0.0;
            if k % 300 == 0 { i.boost = r.p(0.4); i.wheelie = r.p(0.3); }
            if b.v < 0.5 && still > 1.5 { i.gas = 0.0; i.brake = 1.0; i.steer = 1.0; }
            for _ in 0..2 { b.tick(&m, i, &[], 1.0 / 120.0); }
            l.tick(&m, &mut b, 1.0 / 60.0, false, false);
            for e in b.ev.drain(..) { match e { sim::Ev::Wheelie(..) => wh += 1, sim::Ev::Crash(_) => cr += 1, sim::Ev::Hit(..) => hit += 1, _ => {} } }
            assert!(b.pos.is_finite() && b.yaw.is_finite() && b.v.is_finite());
            assert!(m.drivable(b.pos, 0.2), "lọt khỏi đường {:?}", b.pos);
            far += b.pos.distance(last); if b.pos.distance(last) < 0.004 { still += 1.0 / 60.0; } else if still > 0.0 { still = (still - 0.05).max(0.0); } last = b.pos;
            assert!(still < 12.0, "kẹt ở {:?} hạt {seed} hướng {:?} v {} chỗ {} ngã {}", b.pos, b.fwd(), b.v, m.room(b.pos), b.down);
        }
        assert!(l.cars.len() > 25 && l.peds.len() > 12, "vắng {} {}", l.cars.len(), l.peds.len());
        let mv = l.cars.iter().filter(|c| c.v > 1.0).count(); println!("hạt {seed}: xe {} chạy {mv}, người {}, xăng còn {:.2}", l.cars.len(), l.peds.len(), b.fuel);
    }
    println!("đi {far:.0} m, bốc đầu {wh}, ngã {cr}, va {hit}"); assert!(far > 4000.0 && wh > 0);
}
