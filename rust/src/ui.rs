//! Lớp chữ và bảng trên màn hình: vẽ bằng một lượt, phông Be Vietnam Pro dựng ngay khi cần.
use crate::gfx::{Gfx, UiV};
use glam::*;
use std::collections::HashMap;

const A: usize = 1024;
#[derive(Clone, Copy)]
struct G { uv: [f32; 4], w: f32, h: f32, ox: f32, oy: f32, adv: f32 }
pub struct Ui { fonts: Vec<fontdue::Font>, g: HashMap<(char, u8, u16), G>, img: Vec<u8>, x: usize, y: usize, row: usize, dirty: bool, pub v: Vec<UiV>, pub s: f32, pub w: f32, pub h: f32 }
pub const REG: u8 = 0;
pub const SEMI: u8 = 1;
pub const BOLD: u8 = 2;

pub fn c(h: u32, a: f32) -> [u8; 4] { [(h >> 16) as u8, (h >> 8) as u8, h as u8, (a.clamp(0.0, 1.0) * 255.0) as u8] }

impl Ui {
    pub fn new() -> Ui {
        let f = |b: &[u8]| fontdue::Font::from_bytes(b, fontdue::FontSettings { scale: 40.0, ..Default::default() }).unwrap();
        Ui { fonts: vec![f(include_bytes!("../../assets/fonts/BeVietnamPro-Regular.ttf")), f(include_bytes!("../../assets/fonts/BeVietnamPro-SemiBold.ttf")), f(include_bytes!("../../assets/fonts/BeVietnamPro-Bold.ttf"))], g: HashMap::new(), img: vec![0; A * A * 4], x: 1, y: 1, row: 0, dirty: true, v: vec![], s: 1.0, w: 1280.0, h: 720.0 }
    }
    pub fn new_empty() -> Ui { Ui { fonts: vec![], g: HashMap::new(), img: vec![], x: 0, y: 0, row: 0, dirty: false, v: vec![], s: 1.0, w: 1.0, h: 1.0 } }
    pub fn begin(&mut self, w: f32, h: f32) { self.v.clear(); self.s = (h / 720.0).min(w / 960.0).max(0.6); self.w = w / self.s; self.h = h / self.s; }
    pub fn end(&mut self, g: &mut Gfx, w: i32, h: i32) {
        if self.dirty { if g.font == 0 { g.font = Gfx::tex_rgba(A as i32, A as i32, &self.img, false, false); } else { g.update_font(A as i32, A as i32, &self.img); } self.dirty = false; }
        g.draw_ui(w, h, &self.v);
    }
    fn glyph(&mut self, ch: char, f: u8, px: u16) -> G {
        if let Some(g) = self.g.get(&(ch, f, px)) { return *g; }
        let (m, b) = self.fonts[f as usize].rasterize(ch, px as f32);
        if self.x + m.width + 2 > A { self.x = 1; self.y += self.row + 2; self.row = 0; }
        if self.y + m.height + 2 > A { self.g.clear(); self.img.fill(0); self.x = 1; self.y = 1; self.row = 0; }
        for j in 0..m.height { for i in 0..m.width { let k = ((self.y + j) * A + self.x + i) * 4; self.img[k..k + 4].fill(b[j * m.width + i]); } }
        let a = A as f32;
        let g = G { uv: [self.x as f32 / a, self.y as f32 / a, (self.x + m.width) as f32 / a, (self.y + m.height) as f32 / a], w: m.width as f32, h: m.height as f32, ox: m.xmin as f32, oy: m.ymin as f32 + m.height as f32, adv: m.advance_width };
        self.x += m.width + 2; self.row = self.row.max(m.height); self.dirty = true;
        self.g.insert((ch, f, px), g);
        g
    }
    fn quad(&mut self, p: [Vec2; 4], uv: [[f32; 2]; 4], c: [u8; 4], r: [f32; 4]) { for i in [0, 1, 2, 0, 2, 3] { self.v.push(UiV { p: p[i].into(), uv: uv[i], c, r }); } }
    fn shape(&mut self, x: f32, y: f32, w: f32, h: f32, r: f32, c: [u8; 4], blur: f32) {
        let s = self.s;
        let e = 1.0 + blur * s;
        let (cx, cy, hw, hh) = ((x + w * 0.5) * s, (y + h * 0.5) * s, w * 0.5 * s, h * 0.5 * s);
        let q = |a: f32, b: f32| (vec2(cx + a * (hw + e), cy + b * (hh + e)), [a * (hw + e), b * (hh + e)]);
        let v = [q(-1., -1.), q(1., -1.), q(1., 1.), q(-1., 1.)];
        self.quad([v[0].0, v[1].0, v[2].0, v[3].0], [v[0].1, v[1].1, v[2].1, v[3].1], c, [hw, hh, (r * s).min(hw).min(hh), if blur > 0.0 { blur * s + 2.0 } else { 0.0 }]);
    }
    pub fn rect(&mut self, x: f32, y: f32, w: f32, h: f32, r: f32, c: [u8; 4]) { self.shape(x, y, w, h, r, c, 0.0); }
    pub fn shadow(&mut self, x: f32, y: f32, w: f32, h: f32, r: f32, a: f32) { self.shape(x, y + 3.0, w, h, r, [0, 0, 0, (a * 255.0) as u8], 16.0); }
    pub fn dot(&mut self, p: Vec2, r: f32, c: [u8; 4]) { self.rect(p.x - r, p.y - r, r * 2.0, r * 2.0, r, c); }
    pub fn line(&mut self, a: Vec2, b: Vec2, t: f32, c: [u8; 4]) {
        let d = (b - a).normalize_or_zero(); let n = vec2(-d.y, d.x);
        let (l, s) = ((b - a).length() * 0.5, self.s);
        let (e, m) = (1.0 / s, (a + b) * 0.5);
        let q = |u: f32, v: f32| ((m + d * u * (l + t * 0.5 + e) + n * v * (t * 0.5 + e)) * s, [u * (l + t * 0.5 + e) * s, v * (t * 0.5 + e) * s]);
        let v = [q(-1., -1.), q(1., -1.), q(1., 1.), q(-1., 1.)];
        self.quad([v[0].0, v[1].0, v[2].0, v[3].0], [v[0].1, v[1].1, v[2].1, v[3].1], c, [(l + t * 0.5) * s, t * 0.5 * s, t * 0.5 * s, 0.0]);
    }
    pub fn tri(&mut self, a: Vec2, b: Vec2, d: Vec2, c: [u8; 4]) { let s = self.s; for p in [a, b, d] { self.v.push(UiV { p: (p * s).into(), uv: [0.0, 0.0], c, r: [99.0, 99.0, 0.0, 0.0] }); } }
    pub fn width(&mut self, t: &str, f: u8, px: f32) -> f32 { let q = (px * self.s).round().max(6.0) as u16; t.chars().map(|c| self.glyph(c, f, q).adv).sum::<f32>() / self.s }
    /// căn: 0 trái, 0.5 giữa, 1 phải; y là đường chân chữ
    pub fn text(&mut self, t: &str, x: f32, y: f32, f: u8, px: f32, c: [u8; 4], al: f32) -> f32 {
        let q = (px * self.s).round().max(6.0) as u16;
        let w = self.width(t, f, px);
        let mut cx = ((x - w * al) * self.s).round();
        let cy = (y * self.s).round();
        for ch in t.chars() {
            let g = self.glyph(ch, f, q);
            if g.w > 0.0 { let (x0, y0) = (cx + g.ox, cy - g.oy); let [a, b, d, e] = g.uv; self.quad([vec2(x0, y0), vec2(x0 + g.w, y0), vec2(x0 + g.w, y0 + g.h), vec2(x0, y0 + g.h)], [[a, b], [d, b], [d, e], [a, e]], c, [0.0, 0.0, 0.0, 1.0]); }
            cx += g.adv;
        }
        w
    }
    /// chữ có viền tối mờ để đọc được trên nền phố
    pub fn text_s(&mut self, t: &str, x: f32, y: f32, f: u8, px: f32, c: [u8; 4], al: f32) -> f32 { let k = [0, 0, 0, (c[3] as f32 * 0.55) as u8]; for (a, b) in [(1.2, 1.4), (-0.8, 0.8), (0.0, 2.2)] { self.text(t, x + a, y + b, f, px, k, al); } self.text(t, x, y, f, px, c, al) }
    pub fn wrap(&mut self, t: &str, f: u8, px: f32, w: f32) -> Vec<String> { let mut o = vec![]; let mut l = String::new(); for q in t.split(' ') { let n = if l.is_empty() { q.to_string() } else { format!("{l} {q}") }; if self.width(&n, f, px) > w && !l.is_empty() { o.push(std::mem::replace(&mut l, q.into())); } else { l = n; } } o.push(l); o }
}

/// Bảng ảnh biển hiệu 2048×2048: 4 cột, 16 hàng
pub fn signs(texts: &[String]) -> (i32, i32, Vec<u8>) {
    let (w, h, cw, ch) = (2048usize, 2048usize, 512usize, 128usize);
    let mut d = vec![255u8; w * h * 4];
    let fonts = [fontdue::Font::from_bytes(&include_bytes!("../../assets/fonts/BeVietnamPro-Bold.ttf")[..], Default::default()).unwrap(), fontdue::Font::from_bytes(&include_bytes!("../../assets/fonts/BeVietnamPro-SemiBold.ttf")[..], Default::default()).unwrap()];
    const S: [(u32, u32, u32); 6] = [(0xb5211c, 0xffe9a6, 0xffd24a), (0x1c4a94, 0xffffff, 0xffd84a), (0xf2b632, 0xa3180f, 0x7a1510), (0xf4efe2, 0xb5211c, 0x1f3f78), (0x17704a, 0xffffff, 0xffe28a), (0xe2661f, 0xffffff, 0x5a1c08)];
    let rgb = |c: u32| [(c >> 16) as u8, (c >> 8) as u8, c as u8];
    for i in 0..64 {
        let (x0, y0) = (i % 4 * cw, i / 4 * ch);
        let t: &str = match i { 60 => "XĂNG DẦU HỒNG HÀ", 61 => "RON 95   21.450", 62 => "NGHỈ TẾT · Mùng 6 bán lại", _ => texts.get(i % texts.len().max(1)).map(|s| s.as_str()).unwrap_or("") };
        let s = match i { 60 => (0xffffff, 0xd2342a, 0x1f4f96), 61 => (0x101418, 0x7dffa0, 0x101418), 62 => (0xf3ead2, 0x8d1c14, 0xf3ead2), _ => S[i % 6] };
        let bg = rgb(s.0);
        for y in 0..ch { for x in 0..cw { let k = ((y0 + y) * w + x0 + x) * 4; let e = x.min(cw - 1 - x).min(y.min(ch - 1 - y)); let c = if (6..10).contains(&e) && i != 62 { rgb(s.2) } else { let g = 1.06 - 0.16 * y as f32 / ch as f32; [(bg[0] as f32 * g).min(255.0) as u8, (bg[1] as f32 * g).min(255.0) as u8, (bg[2] as f32 * g).min(255.0) as u8] }; d[k..k + 3].copy_from_slice(&c); } }
        // chữ vừa khung, chữ dài chia hai dòng
        let sub = format!("ĐT: 09{} {} {}", i % 9 + 1, 100 + i * 37 % 899, 100 + i * 53 % 899);
        let lines: Vec<(&str, usize, f32)> = if i >= 60 { vec![(t, 0, 0.62)] } else { vec![(t, 0, 0.56), (&sub, 1, 0.20)] };
        let mut y = if i >= 60 { ch as f32 * 0.70 } else { ch as f32 * 0.62 };
        for (n, (t, f, big)) in lines.iter().enumerate() {
            let mut px = ch as f32 * big;
            let wd = |px: f32| t.chars().map(|c| fonts[*f].metrics(c, px).advance_width).sum::<f32>();
            let q = wd(px); if q > cw as f32 * 0.90 { px *= cw as f32 * 0.90 / q; }
            let mut x = (cw as f32 - wd(px)) * 0.5;
            if n == 1 { y = ch as f32 * 0.88; }
            let col = rgb(if n == 0 { s.1 } else { s.2 });
            for c in t.chars() {
                let (m, b) = fonts[*f].rasterize(c, px);
                for j in 0..m.height { for i in 0..m.width { let (px_, py) = (x as i32 + m.xmin + i as i32, y as i32 - m.ymin - m.height as i32 + j as i32); if px_ < 0 || py < 0 || px_ >= cw as i32 || py >= ch as i32 { continue; } let k = ((y0 + py as usize) * w + x0 + px_ as usize) * 4; let a = b[j * m.width + i] as f32 / 255.0; for q in 0..3 { d[k + q] = (d[k + q] as f32 * (1.0 - a) + col[q] as f32 * a) as u8; } } }
                x += m.advance_width;
            }
        }
    }
    (w as i32, h as i32, d)
}
