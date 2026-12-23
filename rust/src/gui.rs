//! Giao diện: xếp chỗ, vẽ và nhận phím chuột cho cây nút của kịch bản, theo cách của bản cũ.
use crate::gd::*;
use crate::kich::Kich;
use crate::node::{kind, C, K};
use crate::s;
use crate::ui::Ui;
use glam::*;
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::Rc;

type O = Rc<Obj>;
#[derive(Clone)]
struct Line { g: Vec<(char, u8)>, w: f32 }
struct Lay { t: Rc<str>, key: (i32, u8, i32, u32), l: Rc<Vec<Line>>, seen: u32 }
#[derive(Clone, Copy, Default)]
struct Skin { bg: Vec4, bc: Vec4, r: f32, b: f32, m: Vec4, sh: Vec4, ss: f32, on: bool, center: bool }
#[derive(Default)]
pub struct Tx { pub ui: Option<Ui>, lay: HashMap<usize, Lay>, theme: HashMap<String, V>, org: Vec2, pics: HashMap<usize, (Vec<crate::gfx::UiV>, Vec2, u32, f32, u32)>, tick: u32, fire: Vec<O>, bars: Vec<(O, Vec4)> }
thread_local! { static T: RefCell<Tx> = Default::default(); }
fn key(o: &O) -> usize { Rc::as_ptr(o) as usize }
pub fn init() { T.with(|t| { let t = &mut *t.borrow_mut(); if t.ui.is_none() { t.ui = Some(Ui::new()); } }) }
pub fn ui<R>(f: impl FnOnce(&mut Ui) -> R) -> R { T.with(|t| { let t = &mut *t.borrow_mut(); f(t.ui.get_or_insert_with(Ui::new)) }) }
pub fn set_theme(v: &V) { if let V::D(d) = v.at("_c") { let m = d.borrow().iter().map(|(k, v)| (k.val().str().to_string(), v.clone())).collect(); T.with(|t| t.borrow_mut().theme = m); } }

fn ov(o: &O, n: &str) -> Option<V> { if let V::D(d) = o.g(s!(_th)) { d.borrow().get(&Key::S(n.into())).cloned() } else { None } }
fn th(o: &O, c: &str, n: &str) -> Option<V> { ov(o, n).or_else(|| T.with(|t| t.borrow().theme.get(&format!("{c}/{n}")).cloned())) }
fn thc(o: &O, c: &str, n: &str, d: Vec4) -> Vec4 { th(o, c, n).map(|v| v.col()).unwrap_or(d) }
fn font(o: &O) -> u8 { match ov(o, "font") { Some(V::O(f)) => f.i(s!(id)) as u8, _ => 0 } }
fn fsz(o: &O) -> f32 { ov(o, "font_size").or_else(|| ov(o, "normal_font_size")).map(|v| v.f32()).unwrap_or(22.0) }
fn con(o: &O, n: &str, d: f32) -> f32 { ov(o, n).map(|v| v.f32()).unwrap_or(d) }
fn skin(v: Option<V>) -> Skin {
    let Some(V::O(q)) = v else { return Skin::default() }; let c = |n: Sym| q.n(n); let b = c(s!(_b)); let mg = |n: Sym| { let m = c(n); if m < 0.0 { b } else { m } };
    let on = q.f.borrow().contains_key(&s!(bg_color)); let m = vec4(mg(s!(content_margin_left)), mg(s!(content_margin_top)), mg(s!(content_margin_right)), mg(s!(content_margin_bottom)));
    if !on { return Skin { m: m.max(Vec4::ZERO), ..Default::default() }; }
    Skin { bg: q.g(s!(bg_color)).col(), bc: q.g(s!(border_color)).col(), r: c(s!(_r)), b, m, sh: q.g(s!(shadow_color)).col(), ss: c(s!(shadow_size)), on, center: q.b(s!(draw_center)) }
}
fn sk(o: &O, c: &str, n: &str) -> Skin { skin(th(o, c, n)) }
fn lh(px: f32) -> f32 { (px * 1.265).round() }
const ASC: f32 = 1.0;

fn runs(t: &str, f: u8, rich: bool) -> Vec<(char, u8)> {
    if !rich { return t.chars().map(|c| (c, f)).collect(); }
    let mut o = vec![]; let mut b = f; let mut it = t; while let Some(i) = it.find('[') { o.extend(it[..i].chars().map(|c| (c, b))); it = &it[i..]; if let Some(r) = it.strip_prefix("[b]") { b = 2; it = r; } else if let Some(r) = it.strip_prefix("[/b]") { b = f; it = r; } else { o.push(('[', b)); it = &it[1..]; } } o.extend(it.chars().map(|c| (c, b))); o
}
/// chia dòng; w <= 0 là không tự xuống dòng
fn lines(o: &O, t: &Rc<str>, px: f32, f: u8, w: f32, rich: bool) -> Rc<Vec<Line>> {
    T.with(|q| { let q = &mut *q.borrow_mut(); let u = q.ui.get_or_insert_with(Ui::new); let k = (px as i32, f, (w * 2.0) as i32, u.s.to_bits()); let id = key(o); let tick = q.tick;
        if let Some(l) = q.lay.get_mut(&id) { if l.key == k && l.t == *t { l.seen = tick; return l.l.clone(); } }
        let mut out = vec![];
        for p in t.split('\n') { let g = runs(p, f, rich); let mut cur: Vec<(char, u8)> = vec![]; let mut cw = 0.0; let mut i = 0;
            if w <= 0.0 { let wd = g.iter().map(|c| u.adv(c.0, c.1, px)).sum(); out.push(Line { g, w: wd }); continue; }
            while i < g.len() { let mut j = i; while j < g.len() && g[j].0 != ' ' { j += 1; } let e = (j + 1).min(g.len()); let ww: f32 = g[i..j].iter().map(|c| u.adv(c.0, c.1, px)).sum(); let sp: f32 = g[j..e].iter().map(|c| u.adv(c.0, c.1, px)).sum();
                if cw + ww > w + 0.5 && !cur.is_empty() { while cur.last().is_some_and(|c| c.0 == ' ') { let c = cur.pop().unwrap(); cw -= u.adv(c.0, c.1, px); } out.push(Line { g: std::mem::take(&mut cur), w: cw }); cw = 0.0; }
                if ww > w { for c in &g[i..e] { let a = u.adv(c.0, c.1, px); if cw + a > w && !cur.is_empty() { out.push(Line { g: std::mem::take(&mut cur), w: cw }); cw = 0.0; } cur.push(*c); cw += a; } } else { cur.extend(&g[i..e]); cw += ww + sp; }
                i = e; }
            while cur.last().is_some_and(|c| c.0 == ' ') { let c = cur.pop().unwrap(); cw -= u.adv(c.0, c.1, px); }
            out.push(Line { g: cur, w: cw }); }
        let l = Rc::new(out); q.lay.insert(id, Lay { t: t.clone(), key: k, l: l.clone(), seen: tick }); l })
}
fn wrap(o: &O, k: C) -> bool { matches!(k, C::Label | C::Rich | C::Button) && o.i(s!(autowrap_mode)) != 0 }
fn ltext(o: &O) -> Rc<str> { match o.g(s!(text)) { V::S(s) => s, v => v.str() } }
fn tlines(o: &O, k: C, w: f32) -> Rc<Vec<Line>> { let f = font(o); lines(o, &ltext(o), fsz(o), f, if wrap(o, k) { w.max(1.0) } else { 0.0 }, k == C::Rich) }
fn vis(o: &O) -> bool { o.b(s!(visible)) }
fn kids(o: &O) -> Vec<O> { o.kids().into_iter().filter(|c| kind(c).ctl && vis(c) && !c.b(s!(_q))).collect() }
fn sep(o: &O) -> f32 { con(o, "separation", 10.0) }
fn bclass(k: C) -> &'static str { match k { C::Check => "CheckButton", _ => "Button" } }

pub fn min_w(o: &O) -> f32 {
    let k = kind(o).c; let c = o.v2(s!(custom_minimum_size)).x;
    let m = match k {
        C::Label | C::Rich => if wrap(o, k) || o.b(s!(clip_text)) || o.i(s!(text_overrun_behavior)) != 0 { 1.0 } else { tlines(o, k, 0.0).iter().map(|l| l.w).fold(0.0, f32::max).ceil() },
        C::Button | C::Check | C::Option => { if k == C::Option { let i = o.i(s!(selected)); let t = o.g(s!(_items)).list().get(i.max(0) as usize).cloned(); if let (Some(t), true) = (t, i >= 0) { o.set(s!(text), t); } } let s = sk(o, bclass(k), "normal"); let t = if wrap(o, k) || o.b(s!(clip_text)) || o.i(s!(text_overrun_behavior)) != 0 { 0.0 } else { tlines(o, k, 0.0).iter().map(|l| l.w).fold(0.0, f32::max).ceil() }; s.m.x + s.m.z + t + match k { C::Check => 64.0, C::Option => 26.0, _ => 0.0 } }
        C::Line => 96.0, C::Area => 60.0, C::Prog => { let s = sk(o, "ProgressBar", "background"); s.m.x + s.m.z } C::Slide => 24.0, C::HSep | C::VSep => 4.0,
        C::PanelBox => { let s = sk(o, "PanelContainer", "panel"); s.m.x + s.m.z + kids(o).iter().map(min_w).fold(0.0, f32::max) } C::Margin => con(o, "margin_left", 0.0) + con(o, "margin_right", 0.0) + kids(o).iter().map(min_w).fold(0.0, f32::max),
        C::VBox | C::Center => kids(o).iter().map(min_w).fold(0.0, f32::max), C::HBox => { let q = kids(o); q.iter().map(min_w).sum::<f32>() + sep(o) * (q.len().max(1) - 1) as f32 }
        C::Grid => { let n = o.i(s!(columns)).max(1) as usize; let q = kids(o); let mut w = vec![0.0f32; n.min(q.len().max(1))]; for (i, c) in q.iter().enumerate() { w[i % n] = w[i % n].max(min_w(c)); } w.iter().sum::<f32>() + con(o, "h_separation", 4.0) * (w.len() - 1) as f32 }
        C::Scroll => if o.i(s!(horizontal_scroll_mode)) == 0 { kids(o).iter().map(min_w).fold(0.0, f32::max) + 14.0 } else { 0.0 },
        _ => 0.0 };
    m.max(c)
}
/// bề ngang từng con trong một hàng
fn spread(q: &[O], total: f32, sp: f32, v: bool, mins: &[f32]) -> Vec<f32> {
    let f = |o: &O| o.i(if v { s!(size_flags_vertical) } else { s!(size_flags_horizontal) }) & 2 != 0; let free = total - sp * (q.len().max(1) - 1) as f32; let mut w = mins.to_vec(); let mut ex: Vec<bool> = q.iter().map(f).collect();
    loop { let used: f32 = w.iter().zip(&ex).filter(|x| !x.1).map(|x| x.0).sum(); let r: f32 = q.iter().zip(&ex).filter(|x| *x.1).map(|x| x.0.n(s!(size_flags_stretch_ratio))).sum(); if r <= 0.0 { return w; } let left = (free - used).max(0.0); let mut again = false; for i in 0..q.len() { if ex[i] { let z = left * q[i].n(s!(size_flags_stretch_ratio)) / r; if z < mins[i] - 0.01 { ex[i] = false; w[i] = mins[i]; again = true; break; } w[i] = z; } } if !again { return w; } }
}
pub fn min_h(o: &O, w: f32) -> f32 {
    let k = kind(o).c; let c = o.v2(s!(custom_minimum_size)).y; let px = fsz(o); let th = |n: usize| n.max(1) as f32 * lh(px) + (n.max(1) - 1) as f32 * 3.0;
    let m = match k {
        C::Label | C::Rich => th(tlines(o, k, w).len()),
        C::Button | C::Check | C::Option => { let s = sk(o, bclass(k), "normal"); s.m.y + s.m.w + th(tlines(o, k, w - s.m.x - s.m.z).len()) } C::Line => { let s = sk(o, "LineEdit", "normal"); s.m.y + s.m.w + lh(px) } C::Area => { let s = sk(o, "LineEdit", "normal"); s.m.y + s.m.w }
        C::Prog => { let s = sk(o, "ProgressBar", "background"); s.m.y + s.m.w } C::Slide => 24.0, C::HSep | C::VSep => 4.0,
        C::PanelBox => { let s = sk(o, "PanelContainer", "panel"); let w = w - s.m.x - s.m.z; s.m.y + s.m.w + kids(o).iter().map(|c| ch(c, w)).fold(0.0, f32::max) } C::Margin => { let w = w - con(o, "margin_left", 0.0) - con(o, "margin_right", 0.0); con(o, "margin_top", 0.0) + con(o, "margin_bottom", 0.0) + kids(o).iter().map(|c| ch(c, w)).fold(0.0, f32::max) }
        C::VBox => { let q = kids(o); q.iter().map(|c| ch(c, w)).sum::<f32>() + sep(o) * (q.len().max(1) - 1) as f32 } C::Center => kids(o).iter().map(|c| min_h(c, min_w(c))).fold(0.0, f32::max),
        C::HBox => { let q = kids(o); let m: Vec<f32> = q.iter().map(min_w).collect(); let z = spread(&q, w, sep(o), false, &m); q.iter().zip(z).map(|(c, w)| ch(c, w)).fold(0.0, f32::max) }
        C::Grid => { let (_, h) = grid(o, w); h.iter().sum::<f32>() + con(o, "v_separation", 4.0) * (h.len().max(1) - 1) as f32 }
        _ => 0.0 };
    m.max(c)
}
/// chiều cao một con khi ô rộng w (con co lại thì dùng bề ngang nhỏ nhất của nó)
fn ch(c: &O, w: f32) -> f32 { min_h(c, if c.i(s!(size_flags_horizontal)) & 1 != 0 { w } else { min_w(c) }) }
fn grid(o: &O, w: f32) -> (Vec<f32>, Vec<f32>) {
    let q = kids(o); let n = (o.i(s!(columns)).max(1) as usize).min(q.len().max(1)); let mut m = vec![0.0f32; n]; let mut ex = vec![false; n]; for (i, c) in q.iter().enumerate() { m[i % n] = m[i % n].max(min_w(c)); ex[i % n] |= c.i(s!(size_flags_horizontal)) & 2 != 0; }
    let hs = con(o, "h_separation", 4.0) * (n - 1) as f32; let e = ex.iter().filter(|x| **x).count(); if e > 0 { let fixed: f32 = m.iter().zip(&ex).filter(|x| !x.1).map(|x| x.0).sum(); let mx = m.iter().zip(&ex).filter(|x| *x.1).map(|x| *x.0).fold(0.0, f32::max); let z = ((w - hs - fixed) / e as f32).max(0.0); if z >= mx { for i in 0..n { if ex[i] { m[i] = z; } } } else { let sum: f32 = m.iter().sum(); let left = (w - hs - sum).max(0.0) / e as f32; for i in 0..n { if ex[i] { m[i] += left; } } } }
    let mut h = vec![0.0f32; q.len().div_ceil(n)]; for (i, c) in q.iter().enumerate() { h[i / n] = h[i / n].max(ch(c, m[i % n])); } (m, h)
}
pub fn min_of(o: &O) -> Vec2 { let mw = min_w(o); let k = kind(o).c; let w = if wrap(o, k) || matches!(k, C::PanelBox | C::VBox | C::HBox | C::Margin | C::Grid) { mw.max(if wrap(o, k) { o.v2(s!(_s)).x } else { 0.0 }) } else { mw }; vec2(mw, min_h(o, w)) }

fn put(o: &O, p: Vec2, g: Vec2, z: Vec2) {
    let was = o.v2(s!(_s)); o.set(s!(_p), p.into()); o.set(s!(_g), g.into());
    if (was - z).abs().max_element() > 0.01 { o.set(s!(_s), z.into()); T.with(|t| t.borrow_mut().fire.push(o.clone())); }
}
fn cell(c: &O, base: Vec2, p: Vec2, z: Vec2) {
    let (fh, fv) = (c.i(s!(size_flags_horizontal)), c.i(s!(size_flags_vertical))); let mw = min_w(c); let w = if fh & 1 != 0 { z.x.max(mw) } else { mw }; let mh = min_h(c, w); let h = if fv & 1 != 0 { z.y.max(mh) } else { mh };
    let al = |f: i64, a: f32, b: f32| if f & 1 != 0 { 0.0 } else if f & 4 != 0 { (a - b) * 0.5 } else if f & 8 != 0 { a - b } else { 0.0 }; let q = p + vec2(al(fh, z.x, w), al(fv, z.y, h)); put(c, q, base + q, vec2(w, h)); inner(c);
}
/// đặt một nút theo neo và khoảng lệch
fn free(c: &O, base: Vec2, pr: Vec2) {
    let n = |s: Sym| c.n(s); let (mut l, mut r) = (n(s!(anchor_left)) * pr.x + n(s!(offset_left)), n(s!(anchor_right)) * pr.x + n(s!(offset_right))); let mw = min_w(c);
    if r - l < mw { match c.i(s!(grow_horizontal)) { 0 => l = r - mw, 2 => { let m = (l + r) * 0.5; l = m - mw * 0.5; r = m + mw * 0.5; } _ => r = l + mw } } let w = (r - l).max(mw);
    let (mut t, mut b) = (n(s!(anchor_top)) * pr.y + n(s!(offset_top)), n(s!(anchor_bottom)) * pr.y + n(s!(offset_bottom))); let mh = min_h(c, w);
    if b - t < mh { match c.i(s!(grow_vertical)) { 0 => t = b - mh, 2 => { let m = (t + b) * 0.5; t = m - mh * 0.5; b = m + mh * 0.5; } _ => b = t + mh } }
    let p = vec2(l, t); put(c, p, base + p, vec2(w, (b - t).max(mh))); inner(c);
}
fn inner(o: &O) {
    let k = kind(o).c; let (g, z) = (o.v2(s!(_g)), o.v2(s!(_s)));
    match k {
        C::PanelBox => { let s = sk(o, "PanelContainer", "panel").m; for c in kids(o) { cell(&c, g, vec2(s.x, s.y), z - vec2(s.x + s.z, s.y + s.w)); } }
        C::Margin => { let m = |n: &str| con(o, n, 0.0); let (a, b) = (vec2(m("margin_left"), m("margin_top")), vec2(m("margin_right"), m("margin_bottom"))); for c in kids(o) { cell(&c, g, a, z - a - b); } }
        C::Center => for c in kids(o) { let w = min_w(&c); let m = vec2(w, min_h(&c, w)); let p = ((z - m) * 0.5).round(); put(&c, p, g + p, m); inner(&c); },
        C::VBox => { let q = kids(o); let m: Vec<f32> = q.iter().map(|c| ch(c, z.x)).collect(); let h = spread(&q, z.y, sep(o), true, &m); let sum = h.iter().sum::<f32>() + sep(o) * (q.len().max(1) - 1) as f32; let mut y = match o.i(s!(alignment)) { 1 => ((z.y - sum) * 0.5).max(0.0), 2 => (z.y - sum).max(0.0), _ => 0.0 }; for (c, h) in q.iter().zip(h) { cell(c, g, vec2(0.0, y), vec2(z.x, h)); y += h + sep(o); } }
        C::HBox => { let q = kids(o); let m: Vec<f32> = q.iter().map(min_w).collect(); let w = spread(&q, z.x, sep(o), false, &m); let sum = w.iter().sum::<f32>() + sep(o) * (q.len().max(1) - 1) as f32; let mut x = match o.i(s!(alignment)) { 1 => ((z.x - sum) * 0.5).max(0.0), 2 => (z.x - sum).max(0.0), _ => 0.0 }; for (c, w) in q.iter().zip(w) { cell(c, g, vec2(x, 0.0), vec2(w, z.y)); x += w + sep(o); } }
        C::Grid => { let (w, h) = grid(o, z.x); let (hs, vs) = (con(o, "h_separation", 4.0), con(o, "v_separation", 4.0)); let mut y = 0.0; let q = kids(o); for (j, r) in q.chunks(w.len()).enumerate() { let mut x = 0.0; for (i, c) in r.iter().enumerate() { cell(c, g, vec2(x, y), vec2(w[i], h[j])); x += w[i] + hs; } y += h[j] + vs; } }
        C::Scroll => for c in kids(o) { let bar = if o.i(s!(vertical_scroll_mode)) != 0 { 14.0 } else { 0.0 }; let mut w = z.x; let mut h = ch(&c, w).max(min_h(&c, w)); if h > z.y + 0.5 { w -= bar; h = min_h(&c, w); } let mx = (h - z.y).max(0.0); o.set(s!(_max), mx.into()); let v = o.n(s!(scroll_vertical)).clamp(0.0, mx); if v != o.n(s!(scroll_vertical)) { o.set(s!(scroll_vertical), V::I(v as i64)); }
            let hz = if c.i(s!(size_flags_vertical)) & 2 != 0 { h.max(z.y) } else { h }; let p = vec2(0.0, -v); let w = w.max(min_w(&c)); put(&c, p, g + p, vec2(w, hz)); inner(&c); },
        _ => for c in kids(o) { free(&c, g, z); },
    }
}
pub fn scroll_to(o: &O, c: &O) { let (a, b) = (o.v2(s!(_g)).y, c.v2(s!(_g)).y); let (h, k) = (o.v2(s!(_s)).y, c.v2(s!(_s)).y); let v = o.n(s!(scroll_vertical)); let n = if b < a { v - (a - b) } else if b + k > a + h { v + (b + k - a - h) } else { v }; o.set(s!(scroll_vertical), V::I(n.max(0.0).round() as i64)); }

// ------------------------------------------------------------------ vẽ
fn boxd(u: &mut Ui, s: &Skin, p: Vec2, z: Vec2, m: Vec4) {
    if !s.on || z.x <= 0.0 || z.y <= 0.0 { return; } let r = s.r.min(z.x * 0.5).min(z.y * 0.5);
    if s.ss > 0.0 && s.sh.w > 0.0 { u.glow(p - s.ss, z + s.ss * 2.0, r + s.ss, s.sh * m, s.ss * 1.4); }
    let b = if s.bc.w > 0.0 { s.b } else { 0.0 }; let i = if b > 0.0 { b - 0.5 } else { 0.0 }; if s.center && s.bg.w > 0.0 { u.fill(p + i, z - i * 2.0, (r - i).max(0.0), s.bg * m); } if b > 0.0 { u.ring(p, z, r, b, s.bc * m); }
}
fn write(u: &mut Ui, l: &[Line], p: Vec2, z: Vec2, px: f32, al: i64, va: i64, c: Vec4, out: Option<(Vec4, f32)>, mut left: i64, most: i64, ell: bool) {
    let n = if most > 0 { l.len().min(most as usize) } else { l.len() }; let h = n as f32 * lh(px) + (n.max(1) - 1) as f32 * 3.0; let mut y = p.y + match va { 1 => (z.y - h) * 0.5, 2 => z.y - h, _ => 0.0 } + ASC * px;
    for q in &l[..n] { let mut w = q.w; let mut g = &q.g[..]; let mut dots = false; if ell && w > z.x + 0.5 { let d = u.adv('…', q.g.first().map(|x| x.1).unwrap_or(0), px); w = d; let mut k = 0; for c in &q.g { let a = u.adv(c.0, c.1, px); if w + a > z.x { break; } w += a; k += 1; } g = &q.g[..k]; dots = true; }
        let x = p.x + match al { 1 => ((z.x - w) * 0.5).max(if w > z.x { -1e9 } else { 0.0 }), 2 => z.x - w, _ => 0.0 };
        let take = if left < 0 { g.len() } else { (left as usize).min(g.len()) }; if left >= 0 { left = (left - g.len() as i64).max(0); }
        if let Some((oc, ow)) = out { let r = ow * 0.42; for k in 0..10 { let (s, c) = (k as f32 * 0.6283).sin_cos(); u.glyphs(&g[..take], vec2(x + c * r, y + s * r), px, oc); } }
        let e = u.glyphs(&g[..take], vec2(x, y), px, c); if dots { u.glyphs(&[('…', g.first().map(|x| x.1).unwrap_or(0))], vec2(e, y), px, c); } y += lh(px) + 3.0; }
}
/// lệnh vẽ tay từ _draw của kịch bản
pub fn paint(n: &str, a: &[V]) -> V {
    T.with(|t| { let t = &mut *t.borrow_mut(); let o = t.org; let Some(u) = t.ui.as_mut() else { return V::Nil }; let p = |i: usize| a[i].v2() + o; let f = |i: usize| a.get(i).map(|v| v.f32()).unwrap_or(0.0); let c = |i: usize| a.get(i).map(|v| v.col()).unwrap_or(Vec4::ONE); let fid = |v: &V| v.obj().map(|x| x.i(s!(id)) as u8).unwrap_or(0);
        match n {
            "line" => u.seg(p(0), p(1), f(3).max(1.0), c(2)), "circle" => u.fill(p(0) - f(1), Vec2::splat(f(1) * 2.0), f(1), c(2)),
            "rect" => { let r = a[0].col(); let (q, z) = (vec2(r.x, r.y) + o, vec2(r.z, r.w)); if a[2].truth() { u.fill(q, z, 0.0, c(1)); } else { u.ring(q - f(3) * 0.5, z + f(3), 0.0, f(3).max(1.0), c(1)); } }
            "arc" => { let k = (a[4].int() as usize).clamp(2, 128); let q = |i: usize| { let g = f(2) + (f(3) - f(2)) * i as f32 / k as f32; p(0) + vec2(g.cos(), g.sin()) * f(1) }; for i in 0..k { u.seg(q(i), q(i + 1), f(6).max(1.0), c(5)); } }
            "poly" => { let q: Vec<Vec2> = a[0].list().iter().map(|v| v.v2() + o).collect(); u.poly(&q, c(1)); } "pline" => { let q = a[0].list(); for w in q.windows(2) { u.seg(w[0].v2() + o, w[1].v2() + o, f(2).max(1.0), c(1)); } }
            "text" | "textline" => { let (px, cc) = if n == "text" { (f(5), c(6)) } else { (f(5), c(7)) }; let g: Vec<(char, u8)> = a[2].str().chars().map(|x| (x, fid(&a[0]))).collect(); let w: f32 = g.iter().map(|x| u.adv(x.0, x.1, px)).sum(); let x = if f(4) > 0.0 { match a[3].int() { 1 => (f(4) - w) * 0.5, 2 => f(4) - w, _ => 0.0 } } else { 0.0 }; let q = p(1) + vec2(x, 0.0); if n == "text" { u.glyphs(&g, q, px, cc); } else { let r = f(6) * 0.42; for k in 0..10 { let (s, c) = (k as f32 * 0.6283).sin_cos(); u.glyphs(&g, q + vec2(c, s) * r, px, cc); } } }
            "box" => { let r = a[1].col(); let s = skin(Some(a[0].clone())); boxd(u, &s, vec2(r.x, r.y) + o, vec2(r.z, r.w), Vec4::ONE); }
            "size" => { let px = f(1); let k = fid(&a[0]); let w: f32 = a[2].str().chars().map(|x| u.adv(x, k, px)).sum(); return vec2(w, lh(px)).into(); }
            _ => {} } V::Nil })
}
#[derive(Default)]
pub struct Gui { down: Option<O>, hover: Option<O>, drag: Option<(O, Vec2, f32, bool)>, bar: Option<(O, f32, f32)>, pub scale: f32, blink: f32, edit: Option<O>, caret: usize, top: Vec<O> }
struct Dr<'a> { vm: &'a mut Vm, focus: Option<O>, blink: f32, caret: usize, wants: Vec<(O, Vec2, Vec4, usize)>, pop: Option<O> }
impl Gui {
    fn tops(root: &O) -> Vec<O> {
        fn go(o: &O, lay: i64, out: &mut Vec<(i64, usize, O)>) { if o.b(s!(_q)) { return; } let k = kind(o); if k.ctl { if vis(o) { let n = out.len(); out.push((lay, n, o.clone())); } return; } let l = if k.c == C::Layer { if !vis(o) { return; } o.i(s!(layer)) } else { lay }; if k.d3 && !matches!(k.c, C::N3) { return; } for c in o.kids() { go(&c, l, out); } }
        let mut v = vec![]; go(root, 0, &mut v); v.sort_by_key(|x| (x.0, x.1)); v.into_iter().map(|x| x.2).collect()
    }
    /// xếp chỗ cho cả màn hình; phát resized
    pub fn layout(k: &mut Kich, w: f32, h: f32) {
        let sc = (w / 1920.0).min(h / 1080.0).max(0.2); let z = vec2(w, h) / sc; k.gui.scale = sc; k.view.put("size", z.into()); init();
        T.with(|t| { let t = &mut *t.borrow_mut(); t.tick += 1; let n = t.tick; if n % 512 == 0 { t.lay.retain(|_, l| n - l.seen < 512); t.pics.retain(|_, l| n - l.4 < 512); } let u = t.ui.as_mut().unwrap(); if u.s != sc { u.s = sc; t.lay.clear(); t.pics.clear(); } });
        for _ in 0..2 { k.gui.top = Self::tops(&k.root); for o in &k.gui.top { free(o, Vec2::ZERO, z); }
            let f = T.with(|t| std::mem::take(&mut t.borrow_mut().fire)); if f.is_empty() { break; } for o in f { let s = V::Sig(o, sy("resized")); k.vm.call(&s, "emit", vec![]); } }
        T.with(|t| t.borrow_mut().fire.clear());
    }
    pub fn typing(&self, k: &Kich) -> bool { self.edit.as_ref().is_some_and(|e| !e.dead.get() && k.view.at("focus").obj().is_some_and(|f| Rc::ptr_eq(f, e))) }
    pub fn draw(k: &mut Kich, dt: f32, first: impl FnOnce(&mut Ui)) {
        let fo = k.view.at("focus"); let fo = fo.obj().filter(|o| !o.dead.get() && o.b(s!(_in)) && shown(o)).cloned(); if fo.is_none() { k.view.put("focus", V::Nil); }
        if fo.as_ref().map(key) != k.gui.edit.as_ref().map(key) { k.gui.edit = fo.clone().filter(|o| matches!(kind(o).c, C::Line | C::Area)); if let Some(e) = &k.gui.edit { k.gui.caret = ltext(e).chars().count(); } }
        k.gui.blink += dt; let tops = k.gui.top.clone(); ui(|u| { u.start(); first(u); }); T.with(|t| t.borrow_mut().bars.clear());
        let mut d = Dr { vm: &mut k.vm, focus: fo, blink: k.gui.blink, caret: k.gui.caret, wants: vec![], pop: None };
        for o in &tops { d.item(o, Vec4::ONE); }
        if let Some(o) = d.pop.take() { popup(&o, |r, i, on| { let t = o.g(s!(_items)).list()[i].str(); ui(|u| { u.fill(vec2(r.x, r.y), vec2(r.z, r.w), 6.0, if on { vec4(0.82, 0.13, 0.16, 0.8) } else { vec4(0.13, 0.10, 0.11, 0.98) }); }); let g: Vec<(char, u8)> = t.chars().map(|c| (c, 0)).collect(); ui(|u| { u.glyphs(&g, vec2(r.x + 14.0, r.y + 29.0), 20.0, Vec4::ONE); }); }, k.view.at("mouse").v2()); }
    }
}
fn popup(o: &O, mut f: impl FnMut(Vec4, usize, bool), m: Vec2) -> Option<usize> { let n = o.g(s!(_items)).list().len(); let (g, z) = (o.v2(s!(_g)), o.v2(s!(_s))); let h = 42.0; let cols = (n as f32 * h / 640.0).ceil().max(1.0) as usize; let per = n.div_ceil(cols); let th = per as f32 * h; let y0 = (g.y + z.y + 4.0).min(1080.0 - th - 8.0).max(8.0); let w = z.x.max(220.0); let mut hit = None; for i in 0..n { let r = vec4(g.x + (i / per) as f32 * w, y0 + (i % per) as f32 * h, w, h); let on = m.x >= r.x && m.x < r.x + r.z && m.y >= r.y && m.y < r.y + r.w; if on { hit = Some(i); } f(r, i, on); } hit }
fn shown(o: &O) -> bool { let mut n = Some(o.clone()); while let Some(q) = n { if q.f.borrow().contains_key(&s!(visible)) && !vis(&q) { return false; } n = q.up(); } true }
impl Dr<'_> {
    fn item(&mut self, o: &O, m: Vec4) {
        if !vis(o) || o.b(s!(_q)) { return; } let m = m * o.g(s!(modulate)).col(); if m.w <= 0.003 { return; } let k = kind(o); let (p, z) = (o.v2(s!(_g)), o.v2(s!(_s))); let start = ui(|u| u.v.len());
        let clip = k.c == C::Scroll || o.b(s!(clip_contents)); let me = m * o.g(s!(self_modulate)).col(); self.me(o, k, p, z, me);
        if clip { ui(|u| u.push_clip(p, z)); } for c in o.kids() { if kind(&c).ctl { self.item(&c, m); } } if clip { ui(|u| u.pop_clip()); }
        if k.c == C::Scroll { let mx = o.n(s!(_max)); if mx > 0.5 && o.i(s!(vertical_scroll_mode)) != 0 { let h = (z.y * z.y / (z.y + mx)).max(30.0); let y = (z.y - h) * o.n(s!(scroll_vertical)) / mx; ui(|u| { u.fill(p + vec2(z.x - 8.0, 0.0), vec2(8.0, z.y), 4.0, vec4(1., 1., 1., 0.05) * m); u.fill(p + vec2(z.x - 8.0, y), vec2(8.0, h), 4.0, vec4(1., 1., 1., 0.3) * m); }); T.with(|t| t.borrow_mut().bars.push((o.clone(), vec4(p.x + z.x - 14.0, p.y, 18.0, z.y)))); } }
        let (sc, ro) = (o.v2(s!(scale)), o.n(s!(rotation))); if sc != Vec2::ONE || ro != 0.0 { let c = p + o.v2(s!(pivot_offset)); ui(|u| u.warp(start, c, sc, ro)); }
    }
    fn me(&mut self, o: &O, k: K, p: Vec2, z: Vec2, m: Vec4) {
        match k.c {
            C::Color => { let c = o.g(s!(color)).col() * m; ui(|u| u.fill(p, z, 0.0, c)); }
            C::Panel | C::PanelBox => { let s = sk(o, "PanelContainer", "panel"); ui(|u| boxd(u, &s, p, z, m)); }
            C::Label | C::Rich => { let l = tlines(o, k.c, z.x); let px = fsz(o); let c = thc(o, if k.c == C::Rich { "RichTextLabel" } else { "Label" }, if k.c == C::Rich { "default_color" } else { "font_color" }, Vec4::ONE) * m; if o.b(s!(uppercase)) { } if let Some(V::O(_)) = ov(o, "normal") { let s = skin(ov(o, "normal")); ui(|u| boxd(u, &s, p, z, m)); }
                let os = con(o, "outline_size", 0.0); let out = if os > 0.0 { Some((ov(o, "font_outline_color").map(|v| v.col()).unwrap_or(vec4(0., 0., 0., 1.)) * m, os)) } else { None }; let n: i64 = l.iter().map(|x| x.g.len() as i64).sum(); let mut left = o.i(s!(visible_characters)); if left < 0 { let r = o.n(s!(visible_ratio)); if r < 1.0 { left = (r * n as f32) as i64; } }
                let ell = o.i(s!(text_overrun_behavior)) != 0; let clip = o.b(s!(clip_text)) && !ell; ui(|u| { if clip { u.push_clip(p, z); } write(u, &l, p, z, px, o.i(s!(horizontal_alignment)), o.i(s!(vertical_alignment)), c, out, left, o.i(s!(max_lines_visible)), ell); if clip { u.pop_clip(); } }); }
            C::Button | C::Check | C::Option => { let (dis, dn, hov) = (o.b(s!(disabled)), o.b(s!(_dn)), o.b(s!(_hov))); let on = o.b(s!(button_pressed)) && k.c != C::Check; let fo = self.focus.as_ref().is_some_and(|f| Rc::ptr_eq(f, o)); let cn = bclass(k.c);
                let st = if dis { "disabled" } else if dn || on { if hov { "hover_pressed" } else { "pressed" } } else if hov { "hover" } else { "normal" }; let mut s = sk(o, cn, st); if !s.on { s = sk(o, "Button", st); } if ov(o, "normal").is_some() && st != "hover" && ov(o, st).is_none() && !dis { s = sk(o, cn, "normal"); }
                if !o.b(s!(flat)) || dn || hov { ui(|u| boxd(u, &s, p, z, m)); } if fo && !dis { let f = sk(o, "Button", "focus"); ui(|u| boxd(u, &f, p, z, m)); }
                let c = if dis { thc(o, "Button", "font_disabled_color", vec4(1., 1., 1., 0.35)) } else if hov || dn || on || fo { ov(o, "font_hover_color").map(|v| v.col()).unwrap_or(Vec4::ONE) } else { thc(o, "Button", "font_color", Vec4::ONE) } * m;
                let g = sk(o, cn, "normal").m; let mut zz = z - vec2(g.x + g.z, g.y + g.w); if k.c == C::Check { zz.x -= 60.0; } if k.c == C::Option { zz.x -= 24.0; } let l = tlines(o, k.c, zz.x); let px = fsz(o); let al = if k.c == C::Button { o.i(s!(alignment)) } else { 0 }; let clip = o.b(s!(clip_text)); let ell = o.i(s!(text_overrun_behavior)) != 0;
                ui(|u| { if clip { u.push_clip(p, z); } write(u, &l, p + vec2(g.x, g.y), zz, px, al, 1, c, None, -1, 0, ell); if clip { u.pop_clip(); }
                    if k.c == C::Check { let on = o.b(s!(button_pressed)); let q = p + vec2(z.x - g.z - 46.0, z.y * 0.5 - 12.0); u.fill(q, vec2(46.0, 24.0), 12.0, if on { vec4(0.95, 0.70, 0.24, 1.0) } else { vec4(1., 1., 1., 0.22) } * m); u.fill(q + vec2(if on { 24.0 } else { 2.0 }, 2.0), vec2(20.0, 20.0), 10.0, m); }
                    if k.c == C::Option { let q = p + vec2(z.x - g.z - 9.0, z.y * 0.5 - 2.0); u.seg(q + vec2(-6.0, -2.0), q + vec2(0.0, 4.0), 2.5, c); u.seg(q + vec2(6.0, -2.0), q + vec2(0.0, 4.0), 2.5, c); } });
                if k.c == C::Option && o.b(s!(_open)) { self.pop = Some(o.clone()); } }
            C::Line | C::Area => { let fo = self.focus.as_ref().is_some_and(|f| Rc::ptr_eq(f, o)); let s = sk(o, "LineEdit", if fo { "focus" } else { "normal" }); let px = fsz(o); let t = ltext(o); let ph = t.is_empty(); let sh: Rc<str> = if ph { o.g(s!(placeholder_text)).str() } else { t.clone() }; let area = k.c == C::Area; let g = s.m; let zz = z - vec2(g.x + g.z, g.y + g.w); let c = if ph { thc(o, "LineEdit", "font_placeholder_color", vec4(1., 1., 1., 0.4)) } else { thc(o, "LineEdit", "font_color", Vec4::ONE) } * m;
                let l = lines(o, &sh, px, 0, if area { zz.x } else { 0.0 }, false); let blink = self.blink.fract() < 0.55; let caret = self.caret.min(t.chars().count());
                ui(|u| { boxd(u, &s, p, z, m); u.push_clip(p + vec2(g.x - 2.0, 0.0), vec2(zz.x + 4.0, z.y)); let cx: f32 = if ph || area { 0.0 } else { t.chars().take(caret).map(|c| u.adv(c, 0, px)).sum() }; let dx = if area { 0.0 } else { (cx - zz.x + 2.0).max(0.0) }; let al = o.i(s!(alignment)); let ax = if al == 1 && !area { ((zz.x - l[0].w) * 0.5).max(0.0) } else { 0.0 };
                    write(u, &l, p + vec2(g.x - dx + ax, g.y), zz, px, 0, if area { 0 } else { 1 }, c, None, -1, 0, false); if fo && blink && !area { u.fill(p + vec2(g.x + cx - dx + ax, z.y * 0.5 - px * 0.6), vec2(2.0, px * 1.2), 0.0, vec4(0.95, 0.70, 0.24, 1.0) * m); } u.pop_clip(); }); }
            C::Prog => { let (a, b) = (skin(ov(o, "background")), skin(ov(o, "fill"))); let r = ((o.n(s!(value)) - o.n(s!(min_value))) / (o.n(s!(max_value)) - o.n(s!(min_value))).max(1e-6)).clamp(0.0, 1.0); ui(|u| { boxd(u, &a, p, z, m); let w = (z.x * r).max(if r > 0.0 { z.y.min(b.r * 2.0) } else { 0.0 }); if r > 0.0 { boxd(u, &b, p, vec2(w, z.y), m); } }); }
            C::Slide => { let r = ((o.n(s!(value)) - o.n(s!(min_value))) / (o.n(s!(max_value)) - o.n(s!(min_value))).max(1e-6)).clamp(0.0, 1.0); let fo = self.focus.as_ref().is_some_and(|f| Rc::ptr_eq(f, o)); ui(|u| { let y = p.y + z.y * 0.5; u.fill(vec2(p.x, y - 4.0), vec2(z.x, 8.0), 4.0, vec4(1., 1., 1., 0.18) * m); u.fill(vec2(p.x, y - 4.0), vec2(z.x * r, 8.0), 4.0, vec4(0.95, 0.70, 0.24, 1.0) * m); let q = vec2(p.x + 11.0 + (z.x - 22.0) * r, y); if fo { u.fill(q - 14.0, Vec2::splat(28.0), 14.0, vec4(1., 1., 1., 0.25) * m); } u.fill(q - 11.0, Vec2::splat(22.0), 11.0, m); }); }
            C::HSep => ui(|u| u.fill(p + vec2(0.0, z.y * 0.5 - 1.0), vec2(z.x, 2.0), 0.0, vec4(1., 1., 1., 0.14) * m)), C::VSep => ui(|u| u.fill(p + vec2(z.x * 0.5 - 1.0, 0.0), vec2(2.0, z.y), 0.0, vec4(1., 1., 1., 0.14) * m)),
            _ => {} }
        let sig = o.heard(s!(draw)); if !k.draw && !sig { return; }
        let ep = ui(|u| u.epoch); let id = key(o); let again = o.b(s!(_rd)) || T.with(|t| t.borrow().pics.get(&id).is_none_or(|c| c.1 != z || c.2 != ep));
        if again { o.set(s!(_rd), V::B(false)); T.with(|t| t.borrow_mut().org = Vec2::ZERO); let st = ui(|u| { u.mark(); u.v.len() }); if k.draw { self.vm.call(&V::O(o.clone()), "_draw", vec![]); } if sig { self.vm.call(&V::Sig(o.clone(), s!(draw)), "emit", vec![]); } let v = ui(|u| { let v = u.v.split_off(st); u.unmark(); v }); T.with(|t| { let t = &mut *t.borrow_mut(); let n = t.tick; t.pics.insert(id, (v, z, ep, 0.0, n)); }); }
        T.with(|t| { let t = &mut *t.borrow_mut(); let n = t.tick; let c = t.pics.get_mut(&id).unwrap(); c.4 = n; let u = t.ui.as_mut().unwrap(); let d = p * u.s; let mk = |i: usize| m[i]; u.v.extend(c.0.iter().map(|q| { let mut q = *q; q.p[0] += d.x; q.p[1] += d.y; if m != Vec4::ONE { for i in 0..4 { q.c[i] = (q.c[i] as f32 * mk(i)).min(255.0) as u8; } } q })); });
    }
}

// ------------------------------------------------------------------ chuột, phím
fn hit(o: &O, m: Vec2) -> Option<O> {
    if !vis(o) || o.b(s!(_q)) { return None; } let (p, z) = (o.v2(s!(_g)), o.v2(s!(_s))); let inb = m.x >= p.x && m.y >= p.y && m.x < p.x + z.x && m.y < p.y + z.y; if !inb && (kind(o).c == C::Scroll || o.b(s!(clip_contents))) { return None; }
    for c in o.kids().iter().rev() { if kind(c).ctl { if let Some(h) = hit(c, m) { return Some(h); } } } if inb && o.i(s!(mouse_filter)) != 2 { Some(o.clone()) } else { None }
}
fn chain(o: &O) -> Vec<O> { let mut v = vec![]; let mut n = Some(o.clone()); while let Some(q) = n { if !kind(&q).ctl { break; } let f = q.i(s!(mouse_filter)); if f != 2 { v.push(q.clone()); } let cont = matches!(kind(&q).c, C::VBox | C::HBox | C::Grid | C::Center | C::Margin | C::Scroll); if f == 0 && !cont { break; } n = q.up(); } v }
fn btn(c: C) -> bool { matches!(c, C::Button | C::Check | C::Option) }
impl Gui {
    fn pick(&self, m: Vec2) -> Option<O> { self.top.iter().rev().find_map(|o| hit(o, m)) }
    fn ev(k: &mut Kich, c: &str, f: &[(&str, V)]) -> V { let V::Cl(c) = k.vm.g(c) else { return V::Nil }; let e = k.vm.make(c, vec![]); for (n, v) in f { e.put(n, v.clone()); } e }
    fn slide(k: &mut Kich, o: &O, m: Vec2) { let (p, z) = (o.v2(s!(_g)), o.v2(s!(_s))); let r = ((m.x - p.x - 11.0) / (z.x - 22.0)).clamp(0.0, 1.0); let (a, b, st) = (o.n(s!(min_value)), o.n(s!(max_value)), o.n(s!(step)).max(1e-5)); Self::val(k, o, a + ((b - a) * r / st).round() * st); }
    fn val(k: &mut Kich, o: &O, v: f32) { let v = v.clamp(o.n(s!(min_value)), o.n(s!(max_value))); if (v - o.n(s!(value))).abs() > 1e-6 { o.set(s!(value), v.into()); k.vm.call(&V::Sig(o.clone(), sy("value_changed")), "emit", vec![v.into()]); } }
    pub fn mouse(k: &mut Kich, px: Vec2) -> bool {
        let m = px / k.gui.scale.max(0.01); k.view.put("mouse", m.into());
        if let Some((o, y, v)) = k.gui.bar.clone() { let z = o.v2(s!(_s)).y; let mx = o.n(s!(_max)); let h = (z * z / (z + mx)).max(30.0); o.set(s!(scroll_vertical), V::I((v + (m.y - y) * mx / (z - h).max(1.0)).clamp(0.0, mx) as i64)); return true; }
        if let Some((o, a, v, mv)) = k.gui.drag.clone() { if mv || (m.y - a.y).abs() > 10.0 { if !mv { if let Some(d) = k.gui.down.take() { d.set(s!(_dn), V::B(false)); } } k.gui.drag = Some((o.clone(), a, v, true)); o.set(s!(scroll_vertical), V::I((v - (m.y - a.y)).clamp(0.0, o.n(s!(_max))) as i64)); } }
        if let Some(d) = k.gui.down.clone() { if kind(&d).c == C::Slide { Self::slide(k, &d, m); return true; } }
        let h = k.gui.pick(m); let b = h.as_ref().and_then(|h| chain(h).into_iter().find(|o| btn(kind(o).c) || o.heard(sy("mouse_entered")))); if b.as_ref().map(key) != k.gui.hover.as_ref().map(key) { if let Some(o) = k.gui.hover.take() { o.set(s!(_hov), V::B(false)); k.vm.call(&V::Sig(o, sy("mouse_exited")), "emit", vec![]); } if let Some(o) = &b { o.set(s!(_hov), V::B(true)); k.vm.call(&V::Sig(o.clone(), sy("mouse_entered")), "emit", vec![]); } k.gui.hover = b; }
        h.is_some_and(|h| chain(&h).iter().any(|o| o.i(s!(mouse_filter)) == 0))
    }
    /// nút chuột: trả về true khi giao diện đã nhận
    pub fn click(k: &mut Kich, bt: i64, px: Vec2, down: bool) -> bool {
        Self::mouse(k, px); let m = px / k.gui.scale.max(0.01); let e = Self::ev(k, "InputEventMouseButton", &[("button_index", V::I(bt)), ("pressed", V::B(down)), ("position", m.into())]); k.view.put("handled", V::B(false));
        for o in k.able(&|q| q.inp).into_iter().rev() { k.vm.call(&V::O(o), "_input", vec![e.clone()]); if k.view.at("handled").truth() { k.vm.flush(); return true; } }
        if bt == 1 && Self::left(k, m, down, &e) { k.vm.flush(); return true; }
        if bt >= 4 && down { if let Some(h) = k.gui.pick(m) { let mut n = Some(h); while let Some(o) = n { if kind(&o).c == C::Scroll && o.n(s!(_max)) > 0.5 { let v = o.n(s!(scroll_vertical)) + if bt == 4 { -90.0 } else { 90.0 }; o.set(s!(scroll_vertical), V::I(v.clamp(0.0, o.n(s!(_max))) as i64)); return true; } n = o.up(); } } }
        for o in k.able(&|q| q.keys).into_iter().rev() { k.vm.call(&V::O(o), "_unhandled_input", vec![e.clone()]); if k.view.at("handled").truth() { k.vm.flush(); return true; } } k.vm.flush(); false
    }
    fn left(k: &mut Kich, m: Vec2, down: bool, e: &V) -> bool {
        if std::env::var("CT_CHUOT").is_ok() { let h = k.gui.pick(m); println!("chuột {m} {down} {:?}", h.map(|h| chain(&h).iter().map(|o| format!("{:?} {} {}", kind(o).c, o.v2(s!(_g)), o.v2(s!(_s)))).collect::<Vec<_>>())); }
        if !down { k.gui.bar = None; k.gui.drag = None; let Some(d) = k.gui.down.take() else { return false }; d.set(s!(_dn), V::B(false)); if d.dead.get() { return true; } let h = k.gui.pick(m); if btn(kind(&d).c) { k.vm.call(&V::Sig(d.clone(), sy("button_up")), "emit", vec![]); if h.is_some_and(|h| chain(&h).iter().any(|o| Rc::ptr_eq(o, &d))) { k.vm.call(&V::O(d), "_click_", vec![]); } } return true; }
        if let Some(o) = Self::open(&k.gui.top) { if let Some(i) = popup(&o, |_, _, _| {}, m) { k.vm.call(&V::O(o), "_choose_", vec![V::I(i as i64)]); } else { o.set(s!(_open), V::B(false)); } return true; }
        let bar = T.with(|t| t.borrow().bars.iter().rev().find(|b| m.x >= b.1.x && m.x < b.1.x + b.1.z && m.y >= b.1.y && m.y < b.1.y + b.1.w).map(|b| b.0.clone())); if let Some(o) = bar { let v = o.n(s!(scroll_vertical)); k.gui.bar = Some((o, m.y, v)); return true; }
        let Some(h) = k.gui.pick(m) else { k.view.put("focus", V::Nil); return false }; let ch = chain(&h); let mut n = Some(h.clone()); while let Some(o) = n { if kind(&o).c == C::Scroll && o.n(s!(_max)) > 0.5 { let v = o.n(s!(scroll_vertical)); k.gui.drag = Some((o, m, v, false)); break; } n = o.up(); }
        for o in &ch { let c = kind(o).c; let gi = sy("gui_input"); if o.heard(gi) { k.vm.call(&V::Sig(o.clone(), gi), "emit", vec![e.clone()]); }
            if btn(c) { if o.b(s!(disabled)) { return true; } if o.i(s!(focus_mode)) != 0 { k.vm.call(&V::O(o.clone()), "grab_focus", vec![]); } o.set(s!(_dn), V::B(true)); k.gui.down = Some(o.clone()); k.vm.call(&V::Sig(o.clone(), sy("button_down")), "emit", vec![]); return true; }
            if c == C::Slide { k.gui.down = Some(o.clone()); k.gui.drag = None; k.vm.call(&V::O(o.clone()), "grab_focus", vec![]); Self::slide(k, o, m); return true; }
            if matches!(c, C::Line | C::Area) { k.vm.call(&V::O(o.clone()), "grab_focus", vec![]); k.gui.blink = 0.0; k.gui.edit = Some(o.clone()); let (p, px) = (o.v2(s!(_g)), fsz(o)); let x = m.x - p.x - 14.0; let t = ltext(o); k.gui.caret = ui(|u| { let mut a = 0.0; let mut i = 0; for c in t.chars() { let w = u.adv(c, 0, px); if a + w * 0.5 > x { break; } a += w; i += 1; } i }); return true; } }
        if ch.iter().any(|o| o.i(s!(mouse_filter)) == 0 && !matches!(kind(o).c, C::VBox | C::HBox | C::Grid | C::Center | C::Margin)) { if !ch.iter().any(|o| o.i(s!(focus_mode)) != 0) { k.view.put("focus", V::Nil); } return true; } false
    }
    fn open(t: &[O]) -> Option<O> { fn f(o: &O) -> Option<O> { if !vis(o) { return None; } if kind(o).c == C::Option && o.b(s!(_open)) { return Some(o.clone()); } o.kids().iter().find_map(f) } t.iter().rev().find_map(f) }
    fn focusable(o: &O, out: &mut Vec<O>) { if !vis(o) { return; } if kind(o).ctl && o.i(s!(focus_mode)) == 2 && !o.b(s!(disabled)) { out.push(o.clone()); } for c in o.kids() { Self::focusable(&c, out); } }
    /// chữ gõ vào ô nhập
    pub fn char(k: &mut Kich, c: char) -> bool { let Some(o) = k.gui.edit.clone().filter(|o| !o.dead.get() && k.view.at("focus").obj().is_some_and(|f| Rc::ptr_eq(f, o))) else { return false }; if c.is_control() { return true; }
        if cfg!(target_os = "linux") && c.is_ascii_alphabetic() { // bỏ dấu kiểu Telex cho từ ngay trước con trỏ
            let t: Vec<char> = ltext(&o).chars().collect(); let i = k.gui.caret.min(t.len()); let mut a = i; while a > 0 && t[a - 1].is_alphabetic() { a -= 1; }
            let old: String = t[a..i].iter().collect(); let new = crate::telex::add(&old, c); if new != format!("{old}{c}") { let q: String = t[..a].iter().copied().chain(new.chars()).chain(t[i..].iter().copied()).collect(); k.gui.caret = a + new.chars().count(); k.gui.blink = 0.0; o.set(s!(text), V::s(&q)); k.vm.call(&V::Sig(o.clone(), sy("text_changed")), "emit", vec![V::s(&q)]); return true; }
        }
        Self::ins(k, &o, &c.to_string()); true }
    fn ins(k: &mut Kich, o: &O, s: &str) { let t: Vec<char> = ltext(o).chars().collect(); let i = k.gui.caret.min(t.len()); let mx = o.i(s!(max_length)); let mut n: Vec<char> = t[..i].to_vec(); let mut j = i; for c in s.chars().filter(|c| !c.is_control() || *c == '\n') { if mx > 0 && n.len() + t.len() - i >= mx as usize { break; } n.push(c); j += 1; } n.extend(&t[i..]); k.gui.caret = j; k.gui.blink = 0.0; let q: String = n.into_iter().collect(); o.set(s!(text), V::s(&q)); k.vm.call(&V::Sig(o.clone(), sy("text_changed")), "emit", vec![V::s(&q)]); }
    /// phím bấm: 1 đã nhận
    pub fn key(k: &mut Kich, code: i64) -> bool {
        let fo = k.view.at("focus").obj().filter(|o| !o.dead.get() && o.b(s!(_in)) && shown(o)).cloned();
        if let Some(o) = &fo { let c = kind(o).c;
            if matches!(c, C::Line | C::Area) { let t: Vec<char> = ltext(o).chars().collect(); let i = k.gui.caret.min(t.len()); k.gui.blink = 0.0;
                match code { K_ESC => return false, K_BACK if i > 0 => { let mut n = t.clone(); n.remove(i - 1); k.gui.caret = i - 1; let q: String = n.into_iter().collect(); o.set(s!(text), V::s(&q)); k.vm.call(&V::Sig(o.clone(), sy("text_changed")), "emit", vec![V::s(&q)]); } K_DEL if i < t.len() => { let mut n = t.clone(); n.remove(i); let q: String = n.into_iter().collect(); o.set(s!(text), V::s(&q)); } K_LEFT => k.gui.caret = i.saturating_sub(1), K_RIGHT => k.gui.caret = (i + 1).min(t.len()), K_HOME => k.gui.caret = 0, K_END => k.gui.caret = t.len(),
                    K_ENTER | K_KPENTER => { if c == C::Area { Self::ins(k, o, "\n"); } else { let v = o.g(s!(text)); k.vm.call(&V::Sig(o.clone(), sy("text_submitted")), "emit", vec![v]); } } K_TAB => { Self::go(k, Some(o.clone()), 0); } _ => { if code == 86 && (k.held(K_CTRL)) { if let Some(t) = miniquad_clip(k) { Self::ins(k, o, &t); } } } }
                return true; }
            if c == C::Slide && matches!(code, K_LEFT | K_RIGHT) { let st = (o.n(s!(step))).max((o.n(s!(max_value)) - o.n(s!(min_value))) / 20.0); let v = o.n(s!(value)) + if code == K_LEFT { -st } else { st }; Self::val(k, o, v); return true; }
            if btn(c) && matches!(code, K_ENTER | K_KPENTER | 32) { if c == C::Option && o.b(s!(_open)) { o.set(s!(_open), V::B(false)); return true; } if !o.b(s!(disabled)) { k.vm.call(&V::O(o.clone()), "_click_", vec![]); k.vm.flush(); } return true; }
            if c == C::Option && matches!(code, K_LEFT | K_RIGHT) { let n = o.g(s!(_items)).list().len() as i64; if n > 0 { let i = (o.i(sy("selected")) + if code == K_LEFT { n - 1 } else { 1 }) % n; k.vm.call(&V::O(o.clone()), "_choose_", vec![V::I(i)]); } return true; }
        }
        match code { K_TAB => Self::go(k, fo, 0), K_UP | K_DOWN if fo.is_none() && k.tree.at("paused").truth() => Self::go(k, None, 0), K_UP if fo.is_some() => Self::go(k, fo, 1), K_DOWN if fo.is_some() => Self::go(k, fo, 2), K_LEFT if fo.is_some() => Self::go(k, fo, 3), K_RIGHT if fo.is_some() => Self::go(k, fo, 4), _ => false }
    }
    fn go(k: &mut Kich, from: Option<O>, d: i32) -> bool {
        let top = |o: &O| { let mut n = o.clone(); while let Some(u) = n.up() { if !kind(&u).ctl { break; } n = u; } key(&n) }; let mut all = vec![]; for t in k.gui.top.iter().rev() { let mut v = vec![]; Self::focusable(t, &mut v); if from.as_ref().is_some_and(|f| top(f) == key(t)) { all = v; break; } if from.is_none() && !v.is_empty() { all = v; break; } } if all.is_empty() { return false; }
        let n = match &from { None => all.first().cloned(), Some(f) if d == 0 => { let i = all.iter().position(|o| Rc::ptr_eq(o, f)).map(|i| (i + 1) % all.len()).unwrap_or(0); Some(all[i].clone()) }
            Some(f) => { let r = |o: &O| (o.v2(s!(_g)), o.v2(s!(_g)) + o.v2(s!(_s))); let (a0, a1) = r(f); let mut best = None; let mut bd = f32::MAX; for o in &all { if Rc::ptr_eq(o, f) { continue; } let (b0, b1) = r(o); let (fw, gap) = match d { 1 => (a0.y - b1.y, (b0.x - a1.x).max(a0.x - b1.x).max(0.0)), 2 => (b0.y - a1.y, (b0.x - a1.x).max(a0.x - b1.x).max(0.0)), 3 => (a0.x - b1.x, (b0.y - a1.y).max(a0.y - b1.y).max(0.0)), _ => (b0.x - a1.x, (b0.y - a1.y).max(a0.y - b1.y).max(0.0)) }; if fw < -4.0 { continue; } let q = fw.max(0.0) + gap * 3.0 + ((a0 + a1 - b0 - b1) * 0.5).length() * 0.05; if q < bd { bd = q; best = Some(o.clone()); } } best } };
        let Some(o) = n else { return from.is_some() && d != 0 }; k.vm.call(&V::O(o.clone()), "grab_focus", vec![]); let mut u = o.up(); while let Some(s) = u { if kind(&s).c == C::Scroll { scroll_to(&s, &o); } u = s.up(); } true
    }
}
fn miniquad_clip(k: &Kich) -> Option<String> { if k.sh.borrow().mem { None } else { miniquad::window::clipboard_get() } }
pub const K_ESC: i64 = 4194305; pub const K_TAB: i64 = 4194306; pub const K_BACK: i64 = 4194308; pub const K_ENTER: i64 = 4194309; pub const K_KPENTER: i64 = 4194310; pub const K_DEL: i64 = 4194312; pub const K_HOME: i64 = 4194317; pub const K_END: i64 = 4194318; pub const K_LEFT: i64 = 4194319; pub const K_UP: i64 = 4194320; pub const K_RIGHT: i64 = 4194321; pub const K_DOWN: i64 = 4194322; pub const K_CTRL: i64 = 4194326;
