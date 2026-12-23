//! Lớp chữ và bảng trên màn hình: vẽ bằng một lượt, phông Be Vietnam Pro dựng ngay khi cần.
use crate::gfx::{Gfx, UiV};
use glam::*;
use std::collections::HashMap;

pub const A: usize = 2048;
#[derive(Clone, Copy)]
struct G { uv: [f32; 4], w: f32, h: f32, ox: f32, oy: f32, adv: f32 }
/// Tọa độ vào là đơn vị màn hình 1920×1080, `s` là số điểm ảnh mỗi đơn vị.
pub struct Ui { fonts: Vec<fontdue::Font>, g: HashMap<(char, u8, u16), G>, adv: HashMap<(char, u8, u16), f32>, img: Vec<u8>, x: usize, y: usize, row: usize, dirty: (usize, usize), pub epoch: u32, pub v: Vec<UiV>, pub s: f32, clips: Vec<[f32; 4]>, pub cut: Vec<(usize, Option<[f32; 4]>)>, off: bool }
fn c8(c: Vec4) -> [u8; 4] { let c = c.clamp(Vec4::ZERO, Vec4::ONE) * 255.0 + 0.5; [c.x as u8, c.y as u8, c.z as u8, c.w as u8] }

impl Ui {
    pub fn new() -> Ui {
        let f = |b: &[u8]| fontdue::Font::from_bytes(b, fontdue::FontSettings { scale: 40.0, ..Default::default() }).unwrap();
        Ui { fonts: vec![f(include_bytes!("../../assets/fonts/BeVietnamPro-Regular.ttf")), f(include_bytes!("../../assets/fonts/BeVietnamPro-SemiBold.ttf")), f(include_bytes!("../../assets/fonts/BeVietnamPro-Bold.ttf")), f(include_bytes!("../../assets/fonts/DejaVuSymbols.ttf"))], g: HashMap::new(), adv: HashMap::new(), img: vec![0; A * A], x: 1, y: 1, row: 0, dirty: (0, A), epoch: 0, v: vec![], s: 1.0, clips: vec![], cut: vec![], off: false }
    }
    pub fn start(&mut self) { self.v.clear(); self.clips.clear(); self.cut.clear(); self.cut.push((0, None)); }
    pub fn end(&mut self, g: &mut Gfx, w: i32, h: i32) {
        self.sync(g);
        g.draw_ui(w, h, &self.v, &self.cut);
    }
    /// đưa chữ mới dựng lên card hình
    pub fn sync(&mut self, g: &mut Gfx) {
        if g.font == 0 { g.font = Gfx::tex_r8(A as i32, A as i32, &self.img); } else if self.dirty.0 < self.dirty.1 { g.update_font(A as i32, self.dirty.0 as i32, &self.img[self.dirty.0 * A..self.dirty.1 * A]); } self.dirty = (A, 0);
    }
    fn px(&self, px: f32) -> u16 { (px * self.s).round().max(6.0) as u16 }
    fn pick(&self, ch: char, f: u8) -> u8 { if self.fonts[f as usize].lookup_glyph_index(ch) == 0 && self.fonts[3].lookup_glyph_index(ch) != 0 { 3 } else { f } }
    pub fn adv(&mut self, ch: char, f: u8, px: f32) -> f32 { let q = self.px(px); let a = if let Some(a) = self.adv.get(&(ch, f, q)) { *a } else { let k = self.pick(ch, f); let a = self.fonts[k as usize].metrics(ch, q as f32).advance_width; self.adv.insert((ch, f, q), a); a }; a / self.s }
    fn glyph(&mut self, ch: char, f: u8, px: u16) -> G {
        if let Some(g) = self.g.get(&(ch, f, px)) { return *g; }
        let k = self.pick(ch, f); let (m, b) = self.fonts[k as usize].rasterize(ch, px as f32);
        if self.x + m.width + 2 > A { self.x = 1; self.y += self.row + 2; self.row = 0; }
        if self.y + m.height + 2 > A { self.g.clear(); self.img.fill(0); self.x = 1; self.y = 1; self.row = 0; self.epoch += 1; self.dirty = (0, A); }
        for j in 0..m.height { let k = (self.y + j) * A + self.x; self.img[k..k + m.width].copy_from_slice(&b[j * m.width..(j + 1) * m.width]); }
        self.dirty = (self.dirty.0.min(self.y), self.dirty.1.max(self.y + m.height)); let a = A as f32;
        let g = G { uv: [self.x as f32 / a, self.y as f32 / a, (self.x + m.width) as f32 / a, (self.y + m.height) as f32 / a], w: m.width as f32, h: m.height as f32, ox: m.xmin as f32, oy: m.ymin as f32 + m.height as f32, adv: m.advance_width };
        self.x += m.width + 2; self.row = self.row.max(m.height); self.g.insert((ch, f, px), g); g
    }
    fn quad(&mut self, p: [Vec2; 4], uv: [[f32; 2]; 4], c: [u8; 4], r: [f32; 4]) { for i in [0, 1, 2, 0, 2, 3] { self.v.push(UiV { p: p[i].into(), uv: uv[i], c, r }); } }
    fn shape(&mut self, p: Vec2, z: Vec2, r: f32, c: Vec4, kind: f32) {
        if c.w <= 0.002 { return; } let s = self.s; let e = 1.0; let h = z * 0.5 * s; let m = p * s + h; let q = |a: f32, b: f32| { let d = vec2(a * (h.x + e), b * (h.y + e)); (m + d, [d.x, d.y]) };
        let v = [q(-1., -1.), q(1., -1.), q(1., 1.), q(-1., 1.)]; self.quad([v[0].0, v[1].0, v[2].0, v[3].0], [v[0].1, v[1].1, v[2].1, v[3].1], c8(c), [h.x, h.y, (r * s).min(h.x).min(h.y), kind]);
    }
    pub fn fill(&mut self, p: Vec2, z: Vec2, r: f32, c: Vec4) { self.shape(p, z, r, c, 0.0); }
    pub fn ring(&mut self, p: Vec2, z: Vec2, r: f32, b: f32, c: Vec4) { self.shape(p, z, r, c, -(b * self.s).max(1.0)); }
    pub fn glow(&mut self, p: Vec2, z: Vec2, r: f32, c: Vec4, soft: f32) { self.shape(p, z, r, c, soft * self.s + 2.0); }
    pub fn seg(&mut self, a: Vec2, b: Vec2, t: f32, c: Vec4) {
        let d = (b - a).normalize_or(Vec2::X); let n = vec2(-d.y, d.x); let s = self.s; let t = (t * s).max(1.0); let (l, e, m) = ((b - a).length() * 0.5 * s, 1.0, (a + b) * 0.5 * s); let (hx, hy) = (l + if t > 2.5 { t * 0.25 } else { 0.0 }, t * 0.5);
        let q = |u: f32, v: f32| { let (x, y) = (u * (hx + e), v * (hy + e)); (m + d * x + n * y, [x, y]) }; let v = [q(-1., -1.), q(1., -1.), q(1., 1.), q(-1., 1.)]; self.quad([v[0].0, v[1].0, v[2].0, v[3].0], [v[0].1, v[1].1, v[2].1, v[3].1], c8(c), [hx, hy, 0.0, 0.0]);
    }
    /// đa giác bất kỳ, cắt tai; mép có một nét mảnh cho đỡ răng cưa
    pub fn poly(&mut self, q: &[Vec2], c: Vec4) {
        if q.len() < 3 { return; } let ar: f32 = (0..q.len()).map(|i| q[i].perp_dot(q[(i + 1) % q.len()])).sum(); let mut id: Vec<usize> = if ar >= 0.0 { (0..q.len()).collect() } else { (0..q.len()).rev().collect() }; let col = c8(c); let s = self.s; let mut left = q.len() * 3;
        while id.len() > 2 && left > 0 { left -= 1; let n = id.len(); let mut cut = None; for i in 0..n { let (a, b, d) = (q[id[(i + n - 1) % n]], q[id[i]], q[id[(i + 1) % n]]); if (b - a).perp_dot(d - b) < -1e-4 { continue; } if n > 3 && id.iter().any(|k| { let p = q[*k]; p != a && p != b && p != d && (b - a).perp_dot(p - a) > 0.0 && (d - b).perp_dot(p - b) > 0.0 && (a - d).perp_dot(p - d) > 0.0 }) { continue; } cut = Some((i, a, b, d)); break; }
            let Some((i, a, b, d)) = cut else { break }; for p in [a, b, d] { self.v.push(UiV { p: (p * s).into(), uv: [0.0, 0.0], c: col, r: [99.0, 99.0, 0.0, 0.0] }); } id.remove(i); }
        if c.w > 0.98 { for i in 0..q.len() { self.seg(q[i], q[(i + 1) % q.len()], 1.0 / s, c); } }
    }
    /// chữ từ chân chữ `p`; trả về hoành độ cuối
    pub fn glyphs(&mut self, t: &[(char, u8)], p: Vec2, px: f32, c: Vec4) -> f32 {
        let q = self.px(px); let mut x = p.x * self.s; let y = (p.y * self.s).round(); let col = c8(c);
        for (ch, f) in t { if *ch == ' ' { x += self.adv(' ', *f, px) * self.s; continue; } let g = self.glyph(*ch, *f, q); if g.w > 0.0 { let (x0, y0) = ((x + g.ox).round(), y - g.oy); let [a, b, d, e] = g.uv; self.quad([vec2(x0, y0), vec2(x0 + g.w, y0), vec2(x0 + g.w, y0 + g.h), vec2(x0, y0 + g.h)], [[a, b], [d, b], [d, e], [a, e]], col, [0.0, 0.0, 0.0, 1.0]); } x += g.adv; }
        x / self.s
    }
    /// chữ trải phẳng cho biển trong cảnh 3D: (khung theo điểm ảnh, chỗ trên bảng chữ), bề rộng
    pub fn flat(&mut self, t: &str, f: u8, px: f32) -> (Vec<([f32; 4], [f32; 4])>, f32) { let q = px as u16; let mut x = 0.0; let mut o = vec![]; for ch in t.chars() { let g = self.glyph(ch, f, q); if g.w > 0.0 { o.push(([x + g.ox, -g.oy, x + g.ox + g.w, -g.oy + g.h], g.uv)); } x += g.adv; } (o, x) }
    pub fn text(&mut self, t: &str, p: Vec2, f: u8, px: f32, c: Vec4, al: f32) { let g: Vec<(char, u8)> = t.chars().map(|x| (x, f)).collect(); let w: f32 = g.iter().map(|x| self.adv(x.0, x.1, px)).sum(); self.glyphs(&g, p - vec2(w * al, 0.0), px, c); }
    pub fn push_clip(&mut self, p: Vec2, z: Vec2) { let s = self.s; let mut r = [p.x * s, p.y * s, (p.x + z.x) * s, (p.y + z.y) * s]; if let Some(q) = self.clips.last() { r = [r[0].max(q[0]), r[1].max(q[1]), r[2].min(q[2]), r[3].min(q[3])]; } self.clips.push(r); self.note(); }
    pub fn pop_clip(&mut self) { self.clips.pop(); self.note(); }
    fn note(&mut self) { if self.off { return; } let n = self.v.len(); let c = self.clips.last().copied(); if let Some(l) = self.cut.last_mut() { if l.0 == n { l.1 = c; return; } } self.cut.push((n, c)); }
    pub fn mark(&mut self) { self.off = true; }
    pub fn unmark(&mut self) { self.off = false; }
    pub fn warp(&mut self, from: usize, c: Vec2, sc: Vec2, ro: f32) { let c = c * self.s; let (s, k) = ro.sin_cos(); for q in &mut self.v[from..] { let d = (Vec2::from(q.p) - c) * sc; q.p = (c + vec2(d.x * k - d.y * s, d.x * s + d.y * k)).into(); } }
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
