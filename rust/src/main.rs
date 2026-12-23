//! Chạy Tết — bản Rust.
mod city; mod game; mod gfx; mod hud; mod kit; mod map; mod pack; mod sim; mod tex; mod ui; mod world;
use miniquad::*;

struct Stage { g: Option<game::Game>, load: game::Loader }
impl EventHandler for Stage {
    fn update(&mut self) {}
    fn draw(&mut self) {
        if let Some(g) = &mut self.g { g.frame(); }
        else if let Some(g) = self.load.step() { self.g = Some(g); }
    }
    fn key_down_event(&mut self, k: KeyCode, _m: KeyMods, rep: bool) { if !rep { if let Some(g) = &mut self.g { g.key(k, true); } } }
    fn key_up_event(&mut self, k: KeyCode, _m: KeyMods) { if let Some(g) = &mut self.g { g.key(k, false); } }
    fn mouse_motion_event(&mut self, x: f32, y: f32) { if let Some(g) = &mut self.g { g.mouse(x, y); } }
    fn mouse_button_down_event(&mut self, b: MouseButton, x: f32, y: f32) { if let Some(g) = &mut self.g { g.click(b, x, y, true); } }
    fn mouse_button_up_event(&mut self, b: MouseButton, x: f32, y: f32) { if let Some(g) = &mut self.g { g.click(b, x, y, false); } }
    fn window_minimized_event(&mut self) { if let Some(g) = &mut self.g { g.release(); } }
}
#[test]
fn pack_same() { let m = map::Map::load(include_str!("../data/city.json")); let a = pack::write(&city::build(&m, 81)); let b = pack::write(&pack::read(&a)); assert!(a == b && a.len() > 1000); }
fn main() {
    let shot = std::env::var("CT_SHOT").is_ok();
    let conf = conf::Conf {
        window_title: "Chạy Tết".into(), window_width: if shot { 1600 } else { 1280 }, window_height: if shot { 900 } else { 720 }, high_dpi: true, fullscreen: !shot && std::env::args().any(|a| a == "--toan-man-hinh"),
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
    let ms = kit::load_models(include_bytes!("../data/models.bin")); let mut l: Vec<_> = ms.iter().map(|(k, m)| (m.i.len() / 3, k.clone())).collect(); l.sort(); l.reverse(); println!("{:?}", &l[..70]);
    println!("trạm xăng {}", m.pumps.len()); for p in m.pumps.iter().take(3) { println!("{:?} {}", p.pos, m.edges[p.e].name); }
}
