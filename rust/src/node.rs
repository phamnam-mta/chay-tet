//! Phần gốc cho kịch bản: phép tính hình học, cây các vật, thuộc tính vị trí của nút giao diện và vật 3D.
use crate::gd::*;
use glam::*;
use std::cell::RefCell;
use std::rc::Rc;

thread_local! {
    /// lớp -> loại, để phần vẽ khỏi phải lần theo tên
    pub static KIND: RefCell<Vec<K>> = const { RefCell::new(vec![]) };
}
#[derive(Clone, Copy, PartialEq, Debug, Default)]
pub enum C { #[default] No, Node, Layer, Item, Ctl, Color, Label, Rich, Button, Check, Option, Line, Area, Prog, Slide, Panel, PanelBox, Center, VBox, HBox, Grid, Scroll, HSep, VSep, Margin, N3, Mesh, Text3, Omni, Spot, Cam, Part }
#[derive(Clone, Copy, Default)]
pub struct K { pub c: C, pub node: bool, pub ctl: bool, pub d3: bool, pub proc_: bool, pub draw: bool, pub keys: bool, pub inp: bool, pub ukey: bool }
pub fn kind(o: &Rc<Obj>) -> K { KIND.with(|k| k.borrow().get(o.class).copied().unwrap_or_default()) }

macro_rules! syms { ($($i:ident),*) => { #[allow(non_snake_case)] pub struct Sy { $(pub $i: Sym),* } impl Sy { fn new() -> Sy { Sy { $($i: sy(stringify!($i))),* } } } } }
syms!(_p, _s, _g, _th, _ch, _up, _in, _q, _hov, _dn, _open, _items, _max, anchor_left, anchor_top, anchor_right, anchor_bottom, offset_left, offset_top, offset_right, offset_bottom, custom_minimum_size, size_flags_horizontal, size_flags_vertical, size_flags_stretch_ratio, grow_horizontal, grow_vertical, mouse_filter, focus_mode, visible, modulate, self_modulate, text, autowrap_mode, horizontal_alignment, vertical_alignment, visible_characters, clip_text, text_overrun_behavior, max_lines_visible, disabled, toggle_mode, button_pressed, alignment, placeholder_text, min_value, max_value, value, columns, scroll_vertical, vertical_scroll_mode, clip_contents, color, position, rotation, scale, size, process_mode, layer, layers, _process, _unhandled_input, _unhandled_key_input, _input, _draw, theme, content_margin_left, content_margin_right, content_margin_top, content_margin_bottom, bg_color, border_color, _r, _b, shadow_color, shadow_size, draw_center, id, pivot_offset, rot_, selected, z_index, _k, bottom_radius, detail, height, khuon, radial_segments, radius, rings, tag, top_radius, _rd, draw, flat, horizontal_scroll_mode, max_length, step, uppercase, visible_ratio, _meta, _phong_, _pr, _res, _t0, albedo_color, albedo_texture, amount, balls_, blend_mode, damping_max, damping_min, direction, emission_box_extents, emission_enabled, emission_energy_multiplier, emission_shape, emission_sphere_radius, emitting, explosiveness, font_size, fov, gravity, h_offset, initial_velocity_max, initial_velocity_min, lifetime, light_color, light_energy, material, material_override, mesh, omni_attenuation, omni_range, one_shot, pixel_size, preprocess, shader, shading_mode, shadow_enabled, spot_angle, spot_attenuation, spot_range, spread, uv1_scale, v_offset );
thread_local! { pub static SY: Sy = Sy::new(); }
#[macro_export]
macro_rules! s { ($i:ident) => { $crate::node::SY.with(|s| s.$i) }; }

impl Obj {
    pub fn g(&self, s: Sym) -> V { self.f.borrow().get(&s).cloned().unwrap_or(V::Nil) }
    pub fn n(&self, s: Sym) -> f32 { self.f.borrow().get(&s).map(|v| v.f32()).unwrap_or(0.0) }
    pub fn i(&self, s: Sym) -> i64 { self.f.borrow().get(&s).map(|v| v.int()).unwrap_or(0) }
    pub fn b(&self, s: Sym) -> bool { self.f.borrow().get(&s).is_some_and(|v| v.truth()) }
    pub fn v2(&self, s: Sym) -> Vec2 { self.f.borrow().get(&s).map(|v| v.v2()).unwrap_or_default() }
    pub fn v3(&self, s: Sym) -> Vec3 { self.f.borrow().get(&s).map(|v| v.v3()).unwrap_or_default() }
    pub fn set(&self, s: Sym, v: V) { self.f.borrow_mut().insert(s, v); }
    pub fn kids(&self) -> Vec<Rc<Obj>> { match self.f.borrow().get(&s!(_ch)) { Some(V::A(a)) => a.borrow().iter().filter_map(|v| v.obj().cloned()).collect(), _ => vec![] } }
    pub fn up(&self) -> Option<Rc<Obj>> { self.f.borrow().get(&s!(_up)).and_then(|v| v.obj().cloned()) }
}
pub fn local(o: &Rc<Obj>) -> Affine3A { let r = o.v3(s!(rotation)); let m = euler(r); let sc = o.v3(s!(scale)); Affine3A::from_mat3_translation(m * Mat3::from_diagonal(sc), o.v3(s!(position))) }
pub fn euler(r: Vec3) -> Mat3 { Mat3::from_rotation_y(r.y) * Mat3::from_rotation_x(r.x) * Mat3::from_rotation_z(r.z) }
pub fn global(o: &Rc<Obj>) -> Affine3A { let mut m = local(o); let mut u = o.up(); while let Some(p) = u { if !kind(&p).d3 { break; } m = local(&p) * m; u = p.up(); } m }
fn put(o: &Rc<Obj>, m: Affine3A) { let b = Mat3::from(m.matrix3); let sc = vec3(b.x_axis.length(), b.y_axis.length(), b.z_axis.length()) * vec3(1.0, 1.0, if b.determinant() < 0.0 { -1.0 } else { 1.0 }); let r = Mat3::from_cols(b.x_axis / sc.x, b.y_axis / sc.y, b.z_axis / sc.z); o.set(s!(position), V::V3(m.translation.into())); o.set(s!(scale), V::V3(sc)); o.set(s!(rotation), V::V3(to_euler(&r))); }
fn to_euler(m: &Mat3) -> Vec3 { let m12 = m.z_axis.y; if m12 < 0.99999 { if m12 > -0.99999 { vec3((-m12).asin(), m.z_axis.x.atan2(m.z_axis.z), m.x_axis.y.atan2(m.y_axis.y)) } else { vec3(std::f32::consts::FRAC_PI_2, m.y_axis.x.atan2(m.x_axis.x), 0.0) } } else { vec3(-std::f32::consts::FRAC_PI_2, -m.y_axis.x.atan2(m.x_axis.x), 0.0) } }
fn look(from: Vec3, at: Vec3, up: Vec3) -> Mat3 { let z = (from - at).normalize_or(Vec3::Z); let x = up.cross(z).normalize_or(Vec3::X); Mat3::from_cols(x, z.cross(x), z) }
pub fn upsize(o: &Rc<Obj>, root: Vec2) -> Vec2 { match o.up() { Some(p) if kind(&p).ctl => p.v2(s!(_s)), _ => root } }

impl Vm {
    pub fn kinds(&mut self) {
        let mut v = vec![];
        for i in 0..self.cls.len() {
            let mut k = K::default(); let mut c = Some(i);
            while let Some(j) = c {
                let q = match &*self.cls[j].name { "Node" => { k.node = true; C::Node } "CanvasLayer" => C::Layer, "CanvasItem" => C::Item, "Control" => { k.ctl = true; C::Ctl } "ColorRect" => C::Color, "Label" => C::Label, "RichTextLabel" => C::Rich, "Button" => C::Button, "CheckButton" => C::Check, "OptionButton" => C::Option, "LineEdit" => C::Line, "TextEdit" => C::Area, "ProgressBar" => C::Prog, "HSlider" => C::Slide, "PanelContainer" => C::PanelBox, "Panel" => C::Panel, "CenterContainer" => C::Center, "MarginContainer" => C::Margin, "VBoxContainer" => C::VBox, "HBoxContainer" => C::HBox, "GridContainer" => C::Grid, "ScrollContainer" => C::Scroll, "HSeparator" => C::HSep, "VSeparator" => C::VSep, "Node3D" => { k.d3 = true; C::N3 } "MeshInstance3D" => C::Mesh, "Label3D" => C::Text3, "OmniLight3D" => C::Omni, "SpotLight3D" => C::Spot, "Camera3D" => C::Cam, "CPUParticles3D" => C::Part, _ => C::No };
                if k.c == C::No { k.c = q; } c = self.cls[j].up;
            }
            let f = &self.cls[i].fns; k.proc_ = f.contains_key(&s!(_process)); k.draw = f.contains_key(&s!(_draw)); k.keys = f.contains_key(&s!(_unhandled_input)); k.ukey = f.contains_key(&s!(_unhandled_key_input)); k.inp = f.contains_key(&s!(_input));
            v.push(k);
        }
        KIND.with(|k| *k.borrow_mut() = v);
    }
    pub fn root_size(&self) -> Vec2 { self.g("Viewport").obj().map(|o| o.v2(s!(size))).unwrap_or(vec2(1920.0, 1080.0)) }
    pub fn nget(&mut self, m: &Rc<Obj>, n: Sym) -> Option<V> {
        let k = kind(m); let s = nm(n);
        if k.ctl { return Some(match &*s { "position" => m.g(s!(_p)), "size" => m.g(s!(_s)), "global_position" => m.g(s!(_g)), _ => return None }); }
        if k.d3 { return Some(match &*s { "transform" => local(m).into(), "global_transform" => global(m).into(), "global_position" => Vec3::from(global(m).translation).into(), "basis" => Mat3::from(local(m).matrix3).into(), "global_basis" => Mat3::from(global(m).matrix3).into(), "quaternion" => return None, "current" => V::B(self.g("Viewport").at("cam").eq(&V::O(m.clone()))), _ => return None }); }
        None
    }
    pub fn nset(&mut self, m: &Rc<Obj>, n: Sym, v: &V) -> bool {
        let k = kind(m); let s = nm(n);
        if k.ctl {
            let pr = upsize(m, self.root_size());
            match &*s {
                "position" | "global_position" => { let mut p = v.v2(); if s.starts_with('g') { p -= m.v2(s!(_g)) - m.v2(s!(_p)); } let z = m.v2(s!(_s)); m.set(s!(_p), p.into()); m.set(s!(offset_left), (p.x - m.n(s!(anchor_left)) * pr.x).into()); m.set(s!(offset_top), (p.y - m.n(s!(anchor_top)) * pr.y).into()); m.set(s!(offset_right), (p.x + z.x - m.n(s!(anchor_right)) * pr.x).into()); m.set(s!(offset_bottom), (p.y + z.y - m.n(s!(anchor_bottom)) * pr.y).into()); }
                "size" => { let p = m.v2(s!(_p)); let mn = crate::gui::min_of(m); let z = v.v2().max(mn); m.set(s!(_s), z.into()); m.set(s!(offset_right), (p.x + z.x - m.n(s!(anchor_right)) * pr.x).into()); m.set(s!(offset_bottom), (p.y + z.y - m.n(s!(anchor_bottom)) * pr.y).into()); }
                _ => return false,
            }
            return true;
        }
        if k.d3 {
            let up = |m: &Rc<Obj>| m.up().filter(|p| kind(p).d3).map(|p| global(&p)).unwrap_or(Affine3A::IDENTITY);
            match &*s {
                "transform" => put(m, v.xf()), "global_transform" => { let u = up(m); put(m, u.inverse() * v.xf()) } "global_position" => { let u = up(m); m.set(s!(position), V::V3(u.inverse().transform_point3(v.v3()))); }
                "basis" => { let mut x = v.xf(); x.translation = m.v3(s!(position)).into(); put(m, x); }
                "current" => { let w = self.g("Viewport"); if v.truth() { w.put("cam", V::O(m.clone())); } }
                _ => return false,
            }
            return true;
        }
        false
    }
    pub fn nodem(&mut self, m: &Rc<Obj>, s: &str, a: &[V]) -> Result<Option<V>, String> {
        Ok(Some(match s {
            "is_class" => V::B(self.isa(m.class, &a[0].str())),
            "get_indexed" => { let p = a[0].str(); let mut v = V::O(m.clone()); for q in p.split(':') { v = self.field(&v, q); } v }
            "set_indexed" => { let p = a[0].str(); match p.split_once(':') { None => { self.set_attr(V::O(m.clone()), sy(&p), a[1].clone())?; } Some((h, t)) => { let v = self.field(&V::O(m.clone()), h); let v = self.set_attr(v, sy(t), a[1].clone())?; if !matches!(v, V::O(_) | V::D(_)) { self.set_attr(V::O(m.clone()), sy(h), v)?; } } } V::Nil }
            "_can_" => { let mut n = Some(m.clone()); let mut r = 1; while let Some(o) = n { let k = o.i(s!(process_mode)); if k != 0 { r = k; break; } n = o.up(); } let p = self.g("SceneTree").at("paused").truth(); V::B(match r { 3 => true, 4 => false, 2 => p, _ => !p }) }
            "to_global" => global(m).transform_point3(a[0].v3()).into(), "to_local" => global(m).inverse().transform_point3(a[0].v3()).into(),
            "translate" => { let t = local(m) * Affine3A::from_translation(a[0].v3()); put(m, t); V::Nil }
            _ => return Ok(None),
        }))
    }
    pub fn res(&mut self, p: &str) -> Result<V, String> {
        let stem = p.rsplit('/').next().unwrap_or(p); let ext = stem.rsplit('.').next().unwrap_or(""); let base = stem.strip_suffix(&format!(".{ext}")).unwrap_or(stem);
        if ext == "gd" { return match self.glob.get(&sy(base)) { Some(v) => Ok(v.clone()), None => Err(format!("thiếu tệp {p}")) }; }
        let key = sy(&format!("res:{p}")); if let Some(v) = self.glob.get(&key) { return Ok(v.clone()); }
        let c = match ext { "ttf" => "FontFile", "mp3" | "wav" | "ogg" => "AudioStream", "res" => "ArrayMesh", _ => "Resource" };
        let V::Cl(c) = self.g(c) else { return Err("thiếu lớp gốc".into()) };
        let o = self.make(c, vec![]); o.put("path", V::s(p));
        match ext { "ttf" => o.put("id", V::I(if stem.contains("Bold") && !stem.contains("Semi") { 2 } else if stem.contains("Semi") { 1 } else if stem.contains("DejaVu") { 3 } else { 0 })), "res" => o.put("_res", V::s(base)), "mp3" | "wav" | "ogg" => { let l = self.host.clone().borrow_mut().sys("a_len", &[V::s(p)])?; o.put("len", l); } _ => {} }
        self.glob.insert(key, o.clone()); Ok(o)
    }
}

pub fn konst(s: &str) -> Option<i64> {
    if let Some(k) = s.strip_prefix("KEY_") { let k = match k { "SPACE" => 32, "ESCAPE" => 4194305, "TAB" => 4194306, "BACKSPACE" => 4194308, "ENTER" => 4194309, "KP_ENTER" => 4194310, "DELETE" => 4194312, "HOME" => 4194317, "END" => 4194318, "LEFT" => 4194319, "UP" => 4194320, "RIGHT" => 4194321, "DOWN" => 4194322, "SHIFT" => 4194325, "CTRL" => 4194326, _ => if k.len() == 1 { k.as_bytes()[0] as i64 } else if let Some(n) = k.strip_prefix("KP_") { 4194438 + n.parse::<i64>().ok()? } else if let Some(n) = k.strip_prefix('F') { 4194331 + n.parse::<i64>().ok()? } else { return None } }; return Some(k); }
    if s.starts_with("JOY_") { return Some(0); }
    Some(match s { "HORIZONTAL_ALIGNMENT_LEFT" | "VERTICAL_ALIGNMENT_TOP" => 0, "HORIZONTAL_ALIGNMENT_CENTER" | "VERTICAL_ALIGNMENT_CENTER" => 1, "HORIZONTAL_ALIGNMENT_RIGHT" | "VERTICAL_ALIGNMENT_BOTTOM" => 2, "MOUSE_BUTTON_LEFT" => 1, "MOUSE_BUTTON_RIGHT" => 2, "MOUSE_BUTTON_WHEEL_UP" => 4, "MOUSE_BUTTON_WHEEL_DOWN" => 5, _ => return None })
}
pub fn mget(o: &V, n: &str) -> Option<V> {
    Some(match (o, n) {
        (V::X(x), "origin") => Vec3::from(x.translation).into(), (V::X(x), "basis") => Mat3::from(x.matrix3).into(),
        (V::M(m), "x") => m.x_axis.into(), (V::M(m), "y") => m.y_axis.into(), (V::M(m), "z") => m.z_axis.into(),
        (V::R(r), "position") => vec2(r.x, r.y).into(), (V::R(r), "size") => vec2(r.z, r.w).into(), (V::R(r), "end") => vec2(r.x + r.z, r.y + r.w).into(),
        (V::V4(r), "x") => r.x.into(), (V::V4(r), "y") => r.y.into(), (V::V4(r), "z") => r.z.into(), (V::V4(r), "w") => r.w.into(), _ => return None })
}
pub fn mset(o: &V, n: &str, v: &V) -> Option<V> {
    Some(match (o, n) {
        (V::X(x), "origin") => { let mut x = **x; x.translation = v.v3().into(); x.into() } (V::X(x), "basis") => { let mut x = **x; x.matrix3 = v.xf().matrix3; x.into() }
        (V::M(m), _) => { let mut m = **m; match n { "x" => m.x_axis = v.v3(), "y" => m.y_axis = v.v3(), _ => m.z_axis = v.v3() } m.into() }
        (V::R(r), "position") => V::R(vec4(v.v2().x, v.v2().y, r.z, r.w)), (V::R(r), "size") => V::R(vec4(r.x, r.y, v.v2().x, v.v2().y)), _ => return None })
}
pub fn mbin(o: Bi, x: &V, y: &V) -> Option<V> {
    Some(match (o, x, y) {
        (Bi::Mul, V::X(a), V::X(b)) => (**a * **b).into(), (Bi::Mul, V::X(a), V::V3(b)) => a.transform_point3(*b).into(), (Bi::Mul, V::M(a), V::M(b)) => (**a * **b).into(), (Bi::Mul, V::M(a), V::V3(b)) => (**a * *b).into(), (Bi::Mul, V::V3(b), V::M(a)) => (a.transpose() * *b).into(),
        (Bi::Mul, V::M(a), V::I(_) | V::F(_)) => (**a * y.f32()).into(),
        (Bi::Mul, V::C(a), V::I(_) | V::F(_)) => V::C(*a * y.f32()), (Bi::Mul, V::C(a), V::C(b)) => V::C(*a * *b), (Bi::Add, V::C(a), V::C(b)) => V::C(*a + *b), (Bi::Mul, V::V2(a), V::V2(b)) => (*a * *b).into(), (Bi::Div, V::V2(a), V::V2(b)) => (*a / *b).into(), (Bi::Div, V::V2(a), V::I(_) | V::F(_)) => (*a / y.f32()).into(), (Bi::Mul, V::I(_) | V::F(_), V::V2(a)) => (*a * x.f32()).into(), (Bi::Div, V::V3(a), V::V3(b)) => (*a / *b).into(),
        _ => return None })
}
pub fn mcall(o: &V, s: &str, a: &[V]) -> Option<V> {
    let f = |i: usize| a.get(i).map(|v| v.f32()).unwrap_or(0.0);
    Some(match (o, s) {
        (V::X(x), "affine_inverse" | "inverse") => x.inverse().into(), (V::X(x), "looking_at") => { let t = Vec3::from(x.translation); let up = if a.len() > 1 { a[1].v3() } else { Vec3::Y }; Affine3A::from_mat3_translation(look(t, a[0].v3(), up), t).into() }
        (V::X(x), "rotated_local") => (**x * Affine3A::from_axis_angle(a[0].v3().normalize(), f(1))).into(), (V::X(x), "translated_local") => (**x * Affine3A::from_translation(a[0].v3())).into(), (V::X(x), "translated") => (Affine3A::from_translation(a[0].v3()) * **x).into(), (V::X(x), "scaled_local") => (**x * Affine3A::from_scale(a[0].v3())).into(), (V::X(x), "orthonormalized") => { let m = mcall(&Mat3::from(x.matrix3).into(), s, a)?; Affine3A::from_mat3_translation(Mat3::from(m.xf().matrix3), x.translation.into()).into() }
        (V::X(x), "interpolate_with") => { let y = a[0].xf(); let k = f(1); let (s0, r0, t0) = x.to_scale_rotation_translation(); let (s1, r1, t1) = y.to_scale_rotation_translation(); Affine3A::from_scale_rotation_translation(s0.lerp(s1, k), r0.slerp(r1, k), t0.lerp(t1, k)).into() }
        (V::M(m), "inverse") => m.inverse().into(), (V::M(m), "transposed") => m.transpose().into(), (V::M(m), "scaled") => (Mat3::from_diagonal(a[0].v3()) * **m).into(), (V::M(m), "scaled_local") => (**m * Mat3::from_diagonal(a[0].v3())).into(), (V::M(m), "get_euler") => to_euler(m).into(), (V::M(m), "rotated") => (Mat3::from_axis_angle(a[0].v3().normalize(), f(1)) * **m).into(), (V::M(m), "determinant") => m.determinant().into(),
        (V::M(m), "orthonormalized") => { let x = m.x_axis.normalize(); let y = (m.y_axis - x * x.dot(m.y_axis)).normalize(); let z = m.z_axis; let z = (z - x * x.dot(z) - y * y.dot(z)).normalize(); Mat3::from_cols(x, y, z).into() }
        (V::R(r), "has_point") => { let p = a[0].v2(); V::B(p.x >= r.x && p.y >= r.y && p.x < r.x + r.z && p.y < r.y + r.w) } (V::R(r), "get_center") => vec2(r.x + r.z * 0.5, r.y + r.w * 0.5).into(), (V::R(r), "grow") => V::R(vec4(r.x - f(0), r.y - f(0), r.z + 2.0 * f(0), r.w + 2.0 * f(0))), (V::R(r), "has_area") => V::B(r.z > 0.0 && r.w > 0.0), (V::R(r), "intersects") => { let q = a[0].col(); V::B(r.x < q.x + q.z && r.x + r.z > q.x && r.y < q.y + q.w && r.y + r.w > q.y) } (V::R(r), "get_area") => (r.z * r.w).into(), (V::R(r), "expand") => { let p = a[0].v2(); let (x, y) = (r.x.min(p.x), r.y.min(p.y)); V::R(vec4(x, y, (r.x + r.z).max(p.x) - x, (r.y + r.w).max(p.y) - y)) }
        (V::R(r), "merge") => { let q = a[0].col(); let (x, y) = (r.x.min(q.x), r.y.min(q.y)); V::R(vec4(x, y, (r.x + r.z).max(q.x + q.z) - x, (r.y + r.w).max(q.y + q.w) - y)) }
        (V::V3(v), "rotated") => (Quat::from_axis_angle(a[0].v3().normalize(), f(1)) * *v).into(), (V::V3(v), "limit_length") => v.clamp_length_max(if a.is_empty() { 1.0 } else { f(0) }).into(), (V::V3(v), "angle_to") => v.angle_between(a[0].v3()).into(), (V::V3(v), "move_toward") => { let d = a[0].v3() - *v; (*v + d.clamp_length_max(f(1))).into() } (V::V3(v), "is_equal_approx") => V::B(v.distance(a[0].v3()) < 1e-4), (V::V3(v), "is_finite") => V::B(v.is_finite()), (V::V3(v), "snapped") => { let q = a[0].v3(); ((*v / q).round() * q).into() }
        (V::V3(v), "cubic_interpolate") => { let (b, p, q, t) = (a[0].v3(), a[1].v3(), a[2].v3(), f(3)); let c = b; let b = *v; ((b * 2.0 + (c - p) * t + (p * 2.0 - b * 5.0 + c * 4.0 - q) * t * t + (b * 3.0 - p - c * 3.0 + q) * t * t * t) * 0.5).into() }
        (V::V2(v), "angle") => v.y.atan2(v.x).into(), (V::V2(v), "rotated") => { let (s, c) = f(0).sin_cos(); vec2(v.x * c - v.y * s, v.x * s + v.y * c).into() } (V::V2(v), "dot") => v.dot(a[0].v2()).into(), (V::V2(v), "cross") => v.perp_dot(a[0].v2()).into(), (V::V2(v), "orthogonal") => vec2(v.y, -v.x).into(), (V::V2(v), "lerp") => v.lerp(a[0].v2(), f(1)).into(), (V::V2(v), "length_squared") => v.length_squared().into(), (V::V2(v), "distance_squared_to") => v.distance_squared(a[0].v2()).into(), (V::V2(v), "angle_to_point") => { let d = a[0].v2() - *v; d.y.atan2(d.x).into() } (V::V2(v), "limit_length") => v.clamp_length_max(if a.is_empty() { 1.0 } else { f(0) }).into(), (V::V2(v), "max" ) => v.max(a[0].v2()).into(), (V::V2(v), "abs") => v.abs().into(), (V::V2(v), "round") => v.round().into(), (V::V2(v), "floor") => v.floor().into(),
        _ => return None })
}
pub fn tcall(t: &str, s: &str, a: &[V]) -> Option<V> { Some(match (t, s) { ("Basis", "from_euler") => euler(a[0].v3()).into(), ("Basis", "looking_at") => look(Vec3::ZERO, a[0].v3(), if a.len() > 1 { a[1].v3() } else { Vec3::Y }).into(), ("Basis", "from_scale") => Mat3::from_diagonal(a[0].v3()).into(), ("Vector2", "from_angle") => { let (s, c) = a[0].f32().sin_cos(); vec2(c, s).into() } _ => return None }) }
pub fn tnew(s: &str, a: &[V]) -> Option<V> {
    let f = |i: usize| a.get(i).map(|v| v.f32()).unwrap_or(0.0);
    Some(match s {
        "Transform3D" => match a.len() { 0 => Affine3A::IDENTITY.into(), 2 => Affine3A::from_mat3_translation(Mat3::from(a[0].xf().matrix3), a[1].v3()).into(), 4 => Affine3A::from_mat3_translation(Mat3::from_cols(a[0].v3(), a[1].v3(), a[2].v3()), a[3].v3()).into(), _ => a[0].clone() },
        "Basis" => match a.len() { 0 => Mat3::IDENTITY.into(), 2 => Mat3::from_axis_angle(a[0].v3().normalize_or(Vec3::Y), f(1)).into(), 3 => Mat3::from_cols(a[0].v3(), a[1].v3(), a[2].v3()).into(), _ => a[0].clone() },
        "Rect2" | "Rect2i" => match a.len() { 0 => V::R(Vec4::ZERO), 2 => V::R(vec4(a[0].v2().x, a[0].v2().y, a[1].v2().x, a[1].v2().y)), _ => V::R(vec4(f(0), f(1), f(2), f(3))) }, "Vector4" => V::V4(vec4(f(0), f(1), f(2), f(3))), "Vector2i" => V::V2(vec2(f(0).trunc(), f(1).trunc())), "Vector3i" => if a.len() == 1 { a[0].clone() } else { V::V3(vec3(f(0), f(1), f(2))) },
        "PackedVector3Array" | "PackedVector2Array" | "PackedColorArray" | "PackedVector4Array" | "PackedInt32Array" | "PackedFloat32Array" | "PackedStringArray" | "PackedByteArray" => V::arr(a.first().map(|v| v.list()).unwrap_or_default()), _ => return None })
}
/// đường cong của chuyển động
pub fn ease(u: f64, tr: i64, es: i64) -> f64 {
    let f = |x: f64| match tr { 1 => 1.0 - (x * std::f64::consts::FRAC_PI_2).cos(), 2 => x.powi(5), 3 => x.powi(4), 4 => x * x, 5 => if x == 0.0 { 0.0 } else { 2f64.powf(10.0 * (x - 1.0)) }, 7 => x.powi(3), 8 => 1.0 - (1.0 - x * x).sqrt(), 10 => x * x * (2.70158 * x - 1.70158), _ => x };
    match es { 0 => f(u), 1 => 1.0 - f(1.0 - u), _ => if u < 0.5 { f(u * 2.0) * 0.5 } else { 1.0 - f(2.0 - u * 2.0) * 0.5 } }
}
pub fn mix(a: &V, b: &V, k: f64) -> V { let q = k as f32; match (a, b) { (V::V2(x), V::V2(y)) => (*x + (*y - *x) * q).into(), (V::V3(x), V::V3(y)) => (*x + (*y - *x) * q).into(), (V::C(x), V::C(y)) => V::C(*x + (*y - *x) * q), (V::X(_), V::X(_)) => mcall(a, "interpolate_with", &[b.clone(), k.into()]).unwrap(), _ => V::F(a.num() + (b.num() - a.num()) * k) } }
