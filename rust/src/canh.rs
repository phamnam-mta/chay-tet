//! Cảnh nhìn gần: phòng 204, quán xá, bếp quê, ban công... Kịch bản dựng cây vật, chỗ này đi khắp cây rồi vẽ.
//! Phòng và quán có ánh sáng tính sẵn (ảnh sáng trên mặt, lưới cảm sáng cho người); cảnh khác dùng đèn trực tiếp.
use crate::gd::*;
use crate::gfx::*;
use crate::node::*;
use crate::{s, san};
use glam::*;
use miniquad::gl::*;
use std::collections::HashMap;
use std::rc::Rc;

#[repr(C)]
#[derive(Clone, Copy, bytemuck::Pod, bytemuck::Zeroable)]
struct P { p: [f32; 3], n: [i8; 4], u: [f32; 2], c: [u8; 4], w: [f32; 2] }
#[derive(Clone, Copy, Default)]
struct M { vao: u32, vbo: u32, ibo: u32, n: i32, a: Vec3, b: Vec3 }
#[derive(Clone, Copy, PartialEq)]
enum Pr { Room, Dyn, DynLa, Lit, LitLa, Flat, Fire, Text, Depth }
const DEFS: [&str; 9] = ["#define ROOM\n", "#define DYN\n", "#define DYN\n#define LEAF\n", "#define LIT\n", "#define LIT\n#define LEAF\n", "#define FLAT\n", "#define FIRE\n", "#define TEXT\n", "#define DEPTH\n"];
#[derive(Clone)]
struct Mt { pr: Pr, tint: Vec4, k: Vec4, k2: Vec4, tex: Option<Rc<str>>, lin: Option<(Rc<str>, Vec3, Vec3, Vec3, Vec3)>, add: bool }
struct It { m: M, x: Affine3A, t: Mt, d: f32 }
struct Lp { p: Vec3, r: f32, c: Vec3, at: f32, d: Vec3, cos: f32, sh: bool }
#[derive(Default)]
pub struct Canh { prog: Vec<Option<Prog>>, hq: bool, mesh: Vec<M>, free: Vec<u32>, prim: HashMap<String, u32>, tex: HashMap<String, u32>, room: HashMap<String, Vec<(String, M)>>, row: HashMap<String, GMesh>, mat: HashMap<usize, (Rc<Obj>, Mt)>, stream: M, key: String }
const NAMES: [&str; 36] = ["u_vp", "u_m", "u_svp", "u_org", "u_tex", "u_lm", "u_probe", "u_arr", "u_smap", "u_cam", "u_time", "u_exp", "u_tint", "u_k", "u_k2", "u_g0", "u_g1", "u_gn", "u_ln", "u_lp", "u_lc", "u_ld", "u_amb", "u_room", "u_key", "u_win", "u_wbox", "u_bar", "u_lamp", "u_lamp_p", "u_bn", "u_b", "u_x1", "u_x2", "u_x3", "u_x4"];

fn lin(c: Vec4) -> Vec4 { let f = |x: f32| if x <= 0.04045 { x / 12.92 } else { ((x + 0.055) / 1.055).powf(2.4) }; vec4(f(c.x), f(c.y), f(c.z), c.w) }
fn c8(c: Vec4) -> [u8; 4] { let c = c.clamp(Vec4::ZERO, Vec4::ONE) * 255.0 + 0.5; [c.x as u8, c.y as u8, c.z as u8, c.w as u8] }
/// đường cong AgX như bản cũ, cho màu nền
fn agx(c: Vec3, e: f32) -> Vec3 {
    let m = Mat3::from_cols_array(&[0.544908, 0.140440, 0.088827, 0.373779, 0.754110, 0.178877, 0.081385, 0.105434, 0.732250]) * (c * e);
    let f = |x: f32| { let c = ((x.max(1e-10).log2() + 12.47393) / 16.5).clamp(0.0, 1.0); let (a, b) = (c * c, c * c * c * c); (0.021 * c + 4.0111 * a - 25.682 * a * c + 70.359 * b - 74.778 * b * c + 27.069 * b * a).max(0.0).powf(2.4) };
    let q = Mat3::from_cols_array(&[1.964551, -0.299322, -0.164368, -0.855858, 1.326451, -0.238225, -0.108867, -0.027084, 1.402665]) * vec3(f(m.x), f(m.y), f(m.z));
    let g = |x: f32| { let x = x.clamp(0.0, 1.0); if x <= 0.0031308 { x * 12.92 } else { 1.055 * x.powf(1.0 / 2.4) - 0.055 } };
    vec3(g(q.x), g(q.y), g(q.z))
}
fn upload(v: &[P], ix: Option<&[u32]>, usage: u32) -> M {
    let (mut a, mut b) = (Vec3::splat(1e9), Vec3::splat(-1e9)); for q in v { a = a.min(q.p.into()); b = b.max(q.p.into()); }
    unsafe {
        let mut vao = 0; glGenVertexArrays(1, &mut vao); glBindVertexArray(vao);
        let vbo = buf(GL_ARRAY_BUFFER, bytemuck::cast_slice(v), usage);
        let ibo = ix.map(|i| buf(GL_ELEMENT_ARRAY_BUFFER, bytemuck::cast_slice(i), usage)).unwrap_or(0);
        glVertexAttribPointer(0, 3, GL_FLOAT, 0, 36, std::ptr::null()); glVertexAttribPointer(1, 4, GL_BYTE, 1, 36, 12 as *const _); glVertexAttribPointer(2, 2, GL_FLOAT, 0, 36, 16 as *const _);
        glVertexAttribPointer(3, 4, GL_UNSIGNED_BYTE, 1, 36, 24 as *const _); glVertexAttribPointer(4, 2, GL_FLOAT, 0, 36, 28 as *const _);
        for k in 0..5 { glEnableVertexAttribArray(k); }
        glBindVertexArray(0);
        M { vao, vbo, ibo, n: ix.map(|i| i.len()).unwrap_or(v.len()) as i32, a, b }
    }
}
fn pt(p: Vec3, u: Vec2, c: [u8; 4], w: [f32; 2]) -> P { P { p: p.into(), n: [0, 127, 0, 0], u: u.into(), c, w } }
fn from_tri(t: &san::Tri) -> Vec<P> { t.v.iter().map(|q| { let n = q.n.normalize_or_zero() * 127.0; P { p: q.p.into(), n: [n.x as i8, n.y as i8, n.z as i8, 0], u: q.u.into(), c: c8(q.c), w: [0.0; 2] } }).collect() }
pub fn jpg(d: &[u8]) -> Option<(i32, i32, Vec<u8>)> {
    use zune_jpeg::{zune_core::{bytestream::ZCursor, colorspace::ColorSpace, options::DecoderOptions}, JpegDecoder};
    let mut j = JpegDecoder::new_with_options(ZCursor::new(d), DecoderOptions::default().jpeg_set_out_colorspace(ColorSpace::RGBA));
    let v = j.decode().ok()?; let (w, h) = j.dimensions()?; Some((w as i32, h as i32, v))
}

impl Canh {
    fn t2(&mut self, n: &str, map: bool) -> Option<u32> {
        if let Some(t) = self.tex.get(n) { return Some(*t); }
        let d = crate::kho::get(&format!("canh/{n}.jpg"))?; let (w, h, px) = jpg(&d)?;
        let t = Gfx::tex_rgba(w, h, &px, !map, !map);
        if !map { unsafe { for k in [GL_TEXTURE_WRAP_S, GL_TEXTURE_WRAP_T] { glTexParameteri(GL_TEXTURE_2D, k, GL_REPEAT as _); } glTexParameterf(GL_TEXTURE_2D, 0x84FE, 8.0); } }
        self.tex.insert(n.into(), t); Some(t)
    }
    fn t3(&mut self, n: &str) -> Option<u32> {
        let k = format!("3:{n}"); if let Some(t) = self.tex.get(&k) { return Some(*t); }
        let d = crate::kho::get(&format!("canh/luoi_{n}.bin"))?; let u = |i: usize| i32::from_le_bytes(d[i..i + 4].try_into().unwrap());
        // ảnh xếp dọc: 4 dải, mỗi dải gn.z lát, lát cao gn.y = 7
        let (w, hh, h) = (u(0), u(4), 7); let mut t = 0;
        unsafe { glGenTextures(1, &mut t); glBindTexture(TEX3, t); glTexImage3D(TEX3, 0, 0x881A, w, h, hh / h, 0, GL_RGBA, 0x140B, d[8..].as_ptr() as *const _);
            for (k, v) in [(GL_TEXTURE_MIN_FILTER, GL_LINEAR), (GL_TEXTURE_MAG_FILTER, GL_LINEAR), (GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE), (GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE), (0x8072, GL_CLAMP_TO_EDGE)] { glTexParameteri(TEX3, k, v as _); } }
        self.tex.insert(k, t); Some(t)
    }
    fn room(&mut self, n: &str) -> bool {
        if self.room.contains_key(n) { return true; }
        let Some(d) = crate::kho::get(&format!("canh/{n}.bin")) else { return false };
        let mut at = 0; let mut u = |at: &mut usize| { *at += 4; u32::from_le_bytes(d[*at - 4..*at].try_into().unwrap()) as usize }; let mut l = vec![];
        for _ in 0..u(&mut at) { let k = u(&mut at); let name = String::from_utf8_lossy(&d[at..at + k]).into_owned(); at += k; let (nv, ni) = (u(&mut at), u(&mut at));
            let mut v = vec![<P as bytemuck::Zeroable>::zeroed(); nv]; bytemuck::cast_slice_mut::<P, u8>(&mut v).copy_from_slice(&d[at..at + nv * 36]); at += nv * 36;
            let mut i = vec![0u32; ni]; bytemuck::cast_slice_mut::<u32, u8>(&mut i).copy_from_slice(&d[at..at + ni * 4]); at += ni * 4;
            l.push((name, upload(&v, Some(&i), GL_STATIC_DRAW))); }
        self.room.insert(n.into(), l); true
    }
    fn slot(&mut self, m: M) -> u32 { if let Some(i) = self.free.pop() { self.mesh[i as usize - 1] = m; i } else { self.mesh.push(m); self.mesh.len() as u32 } }
    /// lưới của một vật: khối có sẵn (nhớ theo số đo) hoặc lưới kịch bản dựng
    fn get(&mut self, vm: &Vm, me: &Rc<Obj>, out: &mut Vec<M>) {
        let c = &*vm.cls[me.class].name;
        if c == "ArrayMesh" { for t in me.g(s!(_s)).list() { let i = san::with(&t, |t| t.up).unwrap_or(0);
                let i = if i > 0 { i } else { let v = san::with(&t, |t| from_tri(t)).unwrap_or_default(); if v.is_empty() { continue; } let i = self.slot(upload(&v, None, GL_STATIC_DRAW)); san::with(&t, |t| t.up = i); i };
                out.push(self.mesh[i as usize - 1]); } return; }
        let f = |k: Sym| me.n(k);
        let key = match c { "BoxMesh" => format!("b{}", me.v3(s!(size))), "QuadMesh" => format!("q{}", me.v2(s!(size))), "PlaneMesh" => format!("p{}", me.v2(s!(size))),
            _ => format!("{c}{} {} {} {} {} {}", f(s!(radius)), f(s!(height)), f(s!(top_radius)), f(s!(bottom_radius)), f(s!(radial_segments)), f(s!(rings))) };
        let i = if let Some(i) = self.prim.get(&key) { *i } else { let v = from_tri(&san::prim(c, me)); if v.is_empty() { return; } let i = self.slot(upload(&v, None, GL_STATIC_DRAW)); self.prim.insert(key, i); i };
        out.push(self.mesh[i as usize - 1]);
    }
    fn mat(&mut self, vm: &Vm, o: &Rc<Obj>) -> Mt {
        let id = Rc::as_ptr(o) as usize; if let Some(m) = self.mat.get(&id) { return m.1.clone(); }
        let mut m = Mt { pr: Pr::Lit, tint: Vec4::ONE, k: Vec4::ZERO, k2: vec4(5.0, 0.0, 0.0, 1.0), tex: None, lin: None, add: false };
        let stem = |v: V| -> Option<Rc<str>> { let p = v.at("path").str(); let n = p.rsplit('/').next().unwrap_or(""); let n = n.split('.').next().unwrap_or(""); if n.is_empty() || n == "<null>" { None } else { Some(n.into()) } };
        if &*vm.cls[o.class].name == "ShaderMaterial" {
            let q = o.g(s!(_pr)); let sh = stem(o.g(s!(shader))).unwrap_or("".into()); let f = |n: &str| q.at(n).f32();
            if let V::S(n) = q.at("probe") { m.lin = Some((n, q.at("g0").v3(), q.at("g1").v3(), q.at("gn").v3(), q.at("origin").v3())); }
            m.pr = match &*sh { "room_dyn" | "room_clear" => Pr::Dyn, "room_glow" => Pr::Flat, "lua" => { m.add = true; Pr::Fire } "room_la" => if m.lin.is_some() { Pr::DynLa } else { Pr::LitLa }, "la" => Pr::LitLa, _ => { m.k.x = 1.0; m.k.z = 1.0; m.tex = Some("vai".into()); Pr::Lit } };
            if let V::C(c) = q.at("tint") { m.tint = lin(c); }
            if m.pr == Pr::Dyn { m.k = vec4(f("by_vertex"), f("glow"), f("weave"), f("skin")); m.tex = stem(q.at("tex")); if f("weave_scale") > 0.0 { m.k2.x = f("weave_scale"); } }
            if m.pr == Pr::Flat { m.k2.w = f("power"); }
        } else {
            m.tint = lin(o.g(s!(albedo_color)).col());
            if o.b(s!(emission_enabled)) { m.k.y = o.n(s!(emission_energy_multiplier)); }
            if let Some(t) = stem(o.g(s!(albedo_texture))) { m.tex = Some(t); m.k.z = 1.0; m.k2.x = o.v3(s!(uv1_scale)).x; }
            if o.i(s!(shading_mode)) == 0 { m.pr = Pr::Flat; m.add = o.i(s!(blend_mode)) == 1; }
        }
        if let Some(t) = &m.tex { if self.t2(t, false).is_none() { return m; } }
        self.mat.insert(id, (o.clone(), m.clone())); m
    }
    fn pr(&mut self, p: Pr) -> &Prog {
        if self.prog.is_empty() { self.prog = (0..9).map(|_| None).collect(); }
        let hq = if self.hq { "#define HQ\n" } else { "" };
        self.prog[p as usize].get_or_insert_with(|| Prog::new(include_str!("glsl/canh.vert"), if p == Pr::Depth { "void main() {}" } else { include_str!("glsl/canh.frag") }, &format!("{}{hq}", DEFS[p as usize]), &NAMES))
    }

    /// bỏ các lưới không còn ai dùng, cả trong bộ nhớ lẫn trên card hình
    pub fn sweep(&mut self) { for i in san::sweep() { let m = self.mesh[i as usize - 1]; unsafe { glDeleteVertexArrays(1, &m.vao); glDeleteBuffers(1, &m.vbo); } self.mesh[i as usize - 1] = M::default(); self.free.push(i); } }
    pub fn draw(&mut self, g: &mut Gfx, vm: &mut Vm, st: &V, w: i32, h: i32, time: f32, now: f64) {
        self.sweep();
        let key = st.at("current").str(); if *key != *self.key { self.key = key.to_string(); self.mat.clear(); }
        if self.hq != g.q.hq { self.hq = g.q.hq; for p in self.prog.drain(..).flatten() { unsafe { glDeleteProgram(p.id) } } }
        let cam = vm.g("Viewport").at("cam"); let (Some(cam), Some(root)) = (cam.obj().cloned(), st.at("_set").obj().cloned()) else { return g.clear(w, h, Vec3::ZERO) };
        let env = st.at("env"); let ex = env.at("tonemap_exposure").f32();
        let (vp, eye, cx) = look(&cam, w as f32 / h.max(1) as f32);
        let (rt, up) = (Vec3::from(cx.matrix3.x_axis), Vec3::from(cx.matrix3.y_axis));
        // ---- đi khắp cây
        let (mut op, mut al, mut lp, mut soft, mut rows): (Vec<It>, Vec<It>, Vec<Lp>, Vec<(bool, P)>, Vec<GMesh>) = Default::default();
        let mut phong: Option<(V, Vec3, V)> = None; let mut text: Vec<(Affine3A, Vec4, Vec<P>)> = vec![]; let mut wait = false;
        let base = st.obj().map(global).unwrap_or(Affine3A::IDENTITY); let sp = Vec3::from(base.translation);
        let mut todo = vec![(root, base)];
        while let Some((o, px)) = todo.pop() {
            let kd = kind(&o); if kd.d3 && !o.b(s!(visible)) { continue; }
            let x = if kd.d3 { px * local(&o) } else { px }; let at = Vec3::from(x.translation);
            for k in o.kids() { todo.push((k, x)); }
            if !kd.d3 { continue; }
            let cls = vm.cls[o.class].name.clone();
            match &*cls {
                "MeshInstance3D" => {
                    let me = o.g(s!(mesh)); let Some(me) = me.obj().cloned() else { continue };
                    if &*me.g(s!(_res)).str() == "nha" { let mt = |n: &str| o.g(sy(n)); let (hf, ng, sd) = (mt("@half").f32(), mt("@night").truth(), mt("@seed").int() as u64); let k = format!("{} {hf} {ng} {sd}", at.z);
                        if !self.row.contains_key(&k) { let m = crate::city::row(hf, ng, sd, at); self.row.insert(k.clone(), g.mesh(&m)); }
                        let q = &self.row[&k]; rows.push(GMesh { vao: q.vao, vbo: 0, ibo: 0, n: q.n }); continue; }
                    let mo = o.g(s!(material_override)); let mo = if let V::O(m) = mo { Some(m) } else { me.g(s!(material)).obj().cloned() };
                    let t = match mo { Some(m) => self.mat(vm, &m), None => Mt { pr: Pr::Lit, tint: Vec4::ONE, k: vec4(1.0, 0.0, 1.0, 0.0), k2: vec4(5.0, 0.0, 0.0, 1.0), tex: Some("vai".into()), lin: None, add: false } };
                    let mut ms = vec![]; self.get(vm, &me, &mut ms);
                    // quầng sáng quanh bóng đèn
                    let e = if t.pr == Pr::Flat { t.k2.w } else { t.k.y };
                    if e >= 1.2 && !t.add { for m in &ms { let z = m.b - m.a; let r = z.max_element() * 0.5; let v: Vec<Vec3> = if r > 1.5 && z.y < 0.3 { crate::canh::bulbs(m) } else if r < 0.16 { vec![(m.a + m.b) * 0.5] } else { vec![] };
                        let c = if t.pr == Pr::Flat { vec4(1.0, 0.74, 0.42, 0.10 + 0.05 * e.min(5.0)) } else { let q = t.tint.truncate(); (q / q.max_element().max(0.01)).extend(0.10 + 0.05 * e.min(4.0)) }; let rr = (if r > 1.5 { 0.07 } else { r * 5.5 }).min(0.6);
                        for p in v { quad(&mut soft, true, x.transform_point3(p), rt * rr, up * rr, c8(c), [2.0, 0.0]); } } }
                    if t.pr == Pr::Fire { let b = rt.with_y(0.0).normalize(); let x = Affine3A::from_mat3_translation(Mat3::from_cols(b, Vec3::Y, b.cross(Vec3::Y)), at); for m in ms { al.push(It { m, x, t: t.clone(), d: at.distance(eye) }); } continue; }
                    let clear = t.add || t.tint.w < 0.999;
                    for m in ms { let d = x.transform_point3((m.a + m.b) * 0.5).distance(eye); let it = It { m, x, t: t.clone(), d }; if clear { al.push(it) } else { op.push(it) } }
                }
                "OmniLight3D" | "SpotLight3D" => { let e = o.n(s!(light_energy)); if e <= 0.001 { continue; } let c = lin(o.g(s!(light_color)).col()).truncate() * e; let sp = &*cls == "SpotLight3D";
                    lp.push(Lp { p: at, r: o.n(if sp { s!(spot_range) } else { s!(omni_range) }), c, at: o.n(if sp { s!(spot_attenuation) } else { s!(omni_attenuation) }), d: -Vec3::from(x.matrix3.z_axis).normalize(), cos: if sp { o.n(s!(spot_angle)).to_radians().cos() } else { -2.0 }, sh: sp && o.b(s!(shadow_enabled)) }); }
                "Label3D" => { let px = o.n(s!(font_size)); let q = o.n(s!(pixel_size)); let t = o.g(s!(text)).str(); let mut v = vec![]; let r = crate::gui::ui(|u| u.flat(&t, 2, px.min(96.0)));
                    let k = q * px / px.min(96.0); let wd = r.1; for (a, b) in r.0 { let [x0, y0, x1, y1] = a; let f = |x: f32, y: f32| vec3((x - wd * 0.5) * k, -(y - px.min(96.0) * 0.36) * k - px.min(96.0) * 0.0 * k, 0.0); let c = [255; 4];
                        for (p, u) in [(f(x0, y0), vec2(b[0], b[1])), (f(x1, y0), vec2(b[2], b[1])), (f(x1, y1), vec2(b[2], b[3])), (f(x0, y0), vec2(b[0], b[1])), (f(x1, y1), vec2(b[2], b[3])), (f(x0, y1), vec2(b[0], b[3]))] { v.push(pt(p, u, c, [0.0; 2])); } }
                    text.push((x, lin(o.g(s!(modulate)).col()), v)); }
                "CPUParticles3D" => self.dust(&o, x, eye, rt, up, now, &mut soft),
                _ => {}
            }
            if let V::D(_) = o.g(s!(_phong_)) { let p = o.g(s!(_phong_)); if !matches!(p.at("mesh"), V::Nil) { phong = Some((p, at, o.g(s!(balls_)))); } }
        }
        if let Some((p, ..)) = &phong { let (m, n) = (p.at("mesh").str(), p.at("map").str()); wait |= !self.room(&m); wait |= self.t2(&n, true).is_none(); }
        lp.sort_by_key(|l| !l.sh); lp.truncate(8);
        op.sort_by(|a, b| (a.t.pr as u8).cmp(&(b.t.pr as u8)).then(a.d.total_cmp(&b.d))); al.sort_by(|a, b| b.d.total_cmp(&a.d));
        if !text.is_empty() { crate::gui::ui(|u| u.sync(g)); }
        // ---- bóng của đèn chính trong cảnh không có sáng tính sẵn
        let mut svp = Mat4::IDENTITY; let shadow = phong.is_none() && lp.first().is_some_and(|l| l.sh);
        if shadow { let l = &lp[0]; let u = if l.d.y.abs() > 0.95 { Vec3::X } else { Vec3::Y };
            svp = Mat4::perspective_rh_gl((l.cos.acos() * 2.05).min(2.9), 1.0, 0.25, l.r) * Mat4::look_to_rh(l.p, l.d, u);
            let fb = g.dm.1; let p = self.pr(Pr::Depth); unsafe { glBindFramebuffer(GL_FRAMEBUFFER, fb); glViewport(0, 0, DYN, DYN); glDepthMask(1); glEnable(GL_DEPTH_TEST); glDepthFunc(GL_LEQUAL); glDisable(GL_BLEND); glDisable(GL_CULL_FACE); glClear(GL_DEPTH_BUFFER_BIT); glEnable(GL_POLYGON_OFFSET_FILL); glPolygonOffset(1.5, 2.0);
                p.on(); p.m("u_vp", &svp); for i in &op { if (i.t.pr == Pr::Lit) && (i.m.b - i.m.a).max_element() < 12.0 { p.m("u_m", &Mat4::from(i.x)); go(&i.m); } } glDisable(GL_POLYGON_OFFSET_FILL); } }
        // ---- khung hình
        let (rw, rh) = g.begin(w, h); let bg = agx(lin(env.at("background_color").col()).truncate(), ex);
        unsafe { glClearColor(bg.x, bg.y, bg.z, 1.0); glClear(GL_DEPTH_BUFFER_BIT | GL_COLOR_BUFFER_BIT); glDepthMask(1); glEnable(GL_DEPTH_TEST); glDepthFunc(GL_LEQUAL); glDisable(GL_BLEND); glDisable(GL_CULL_FACE); }
        g.tris = 0; g.calls = 0;
        let amb = lin(env.at("ambient_light_color").col()).truncate() * env.at("ambient_light_energy").f32();
        let (arr, dm, font) = (g.tex, g.dm.0, g.font);
        let set = |p: &Prog, org: Vec3| { p.on(); p.m("u_vp", &vp); p.m("u_svp", &svp); p.v3("u_cam", eye); p.v3("u_org", org); p.f("u_time", time); p.f("u_exp", ex); p.v3("u_amb", amb); for (n, i) in [("u_tex", 0), ("u_lm", 1), ("u_probe", 2), ("u_arr", 3), ("u_smap", 4)] { p.i(n, i); }
            let v = |f: &dyn Fn(&Lp) -> Vec4| lp.iter().flat_map(|l| f(l).to_array()).collect::<Vec<f32>>(); p.i("u_ln", lp.len() as i32);
            if !lp.is_empty() { p.v4s("u_lp", &v(&|l| (l.p - org).extend(l.r))); p.v4s("u_lc", &v(&|l| l.c.extend(l.at))); p.v4s("u_ld", &v(&|l| l.d.extend(l.cos))); } };
        unsafe { glActiveTexture(GL_TEXTURE0 + 3); glBindTexture(TEX_ARRAY, arr); glActiveTexture(GL_TEXTURE0 + 4); glBindTexture(GL_TEXTURE_2D, dm); glActiveTexture(GL_TEXTURE0); }
        if let (Some((ph, org, balls)), false) = (&phong, wait) {
            let (mn, mp) = (ph.at("mesh").str(), ph.at("map").str()); let lm = self.t2(&mp, true).unwrap(); let home = &*mn == "phong"; let ms = self.room[&*mn].clone();
            let tx: Vec<u32> = ms.iter().map(|q| if q.0 == "son" { g.white() } else { self.t2(&q.0, false).unwrap_or(g.white()) }).collect();
            let p = self.pr(Pr::Room); set(p, *org); let v3 = |n: &str| ph.at(n).v3();
            p.v3("u_key", v3("key")); p.v3("u_win", v3("win")); p.v4("u_wbox", { let b = ph.at("win_box").col(); vec4(b.x, b.y, b.z, b.w) }); p.f("u_bar", ph.at("bar").f32()); p.v3("u_lamp", v3("lamp")); p.v3("u_lamp_p", v3("lamp_pos"));
            let b: Vec<f32> = balls.list().iter().take(24).flat_map(|v| v.col().to_array()).collect(); p.i("u_bn", b.len() as i32 / 4); if !b.is_empty() { p.v4s("u_b", &b); }
            p.m("u_m", &Mat4::from_translation(*org));
            unsafe { glEnable(GL_CULL_FACE); glCullFace(GL_BACK); glFrontFace(0x0900); glActiveTexture(GL_TEXTURE0 + 1); glBindTexture(GL_TEXTURE_2D, lm); glActiveTexture(GL_TEXTURE0); }
            for ((n, m), t) in ms.iter().zip(tx) {
                let gl = if home { match &**n { "son" => 0.35, "go" => 0.4, "gach" => 0.85, "chieu" => 0.08, "men" => 1.0, "tranh" => 0.12, _ => 0.0 } } else { match &**n { "son" => 0.35, "go" => 0.3, "gach" => 0.8, "men" => 1.0, "via" => 0.22, "nen" => 0.12, "bien" => 0.3, _ => 0.0 } };
                let ro = if n == "men" || n == "son" { 0.10 } else if home { 0.16 } else { 0.20 };
                p.v4("u_room", vec4(ph.at("max").f32(), gl, ro, ph.at("win_z").f32())); unsafe { glBindTexture(GL_TEXTURE_2D, t); } go(m); g.tris += m.n as usize / 3; g.calls += 1;
            }
            unsafe { glDisable(GL_CULL_FACE); }
        }
        if !rows.is_empty() { let night = env.at("background_color").col().truncate().max_element() < 0.45; g.row(&rows, vp, eye, night, time); }
        let mut now_p = None;
        for (i, it) in op.iter().chain(al.iter()).enumerate() {
            let t = &it.t; let clear = i >= op.len();
            if clear { unsafe { glEnable(GL_BLEND); glDepthMask(0); glBlendFunc(GL_SRC_ALPHA, if t.add { GL_ONE } else { GL_ONE_MINUS_SRC_ALPHA }); } }
            let org = t.lin.as_ref().map(|l| l.4).unwrap_or(Vec3::ZERO);
            let tx = t.tex.as_ref().and_then(|n| self.t2(n, false)); let pb = t.lin.as_ref().map(|l| self.t3(&l.0)); if pb == Some(None) { continue; }
            let msaa = g.q.msaa > 0; let p = self.pr(t.pr);
            if now_p != Some(t.pr) { set(p, org); now_p = Some(t.pr); unsafe { if msaa { if matches!(t.pr, Pr::DynLa | Pr::LitLa) { glEnable(A2C); } else { glDisable(A2C); } } } }
            if let Some(l) = &t.lin { p.v3("u_g0", l.1); p.v3("u_g1", l.2); p.v3("u_gn", l.3); unsafe { glActiveTexture(GL_TEXTURE0 + 2); glBindTexture(TEX3, pb.unwrap().unwrap()); glActiveTexture(GL_TEXTURE0); } }
            p.v4("u_tint", t.tint); p.v4("u_k", if tx.is_some() { t.k } else { t.k.with_z(0.0) }); p.v4("u_k2", t.k2); p.m("u_m", &Mat4::from(it.x));
            if let Some(t) = tx { unsafe { glBindTexture(GL_TEXTURE_2D, t); } }
            go(&it.m); g.tris += it.m.n as usize / 3; g.calls += 1;
        }
        // ---- chữ trên tường, hơi nước, bụi, quầng đèn
        unsafe { if g.q.msaa > 0 { glDisable(A2C); } glEnable(GL_BLEND); glDepthMask(0); glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA); }
        if self.stream.vao == 0 { self.stream = upload(&[], None, GL_STREAM_DRAW); }
        let sm = self.stream; let put = |v: &[P]| unsafe { glBindVertexArray(sm.vao); glBindBuffer(GL_ARRAY_BUFFER, sm.vbo); glBufferData(GL_ARRAY_BUFFER, std::mem::size_of_val(v) as _, v.as_ptr() as *const _, GL_STREAM_DRAW); glDrawArrays(GL_TRIANGLES, 0, v.len() as i32); };
        if !text.is_empty() && font != 0 { let p = self.pr(Pr::Text); set(p, Vec3::ZERO); unsafe { glBindTexture(GL_TEXTURE_2D, font); } for (x, c, v) in &text { p.m("u_m", &Mat4::from(*x)); p.v4("u_tint", *c); put(v); } }
        if !soft.is_empty() { let p = self.pr(Pr::Flat); set(p, Vec3::ZERO); p.m("u_m", &Mat4::IDENTITY); p.v4("u_k2", Vec4::ONE);
            for add in [false, true] { let v: Vec<P> = soft.iter().filter(|q| q.0 == add).map(|q| q.1).collect(); if v.is_empty() { continue; } unsafe { glBlendFunc(GL_SRC_ALPHA, if add { GL_ONE } else { GL_ONE_MINUS_SRC_ALPHA }); } put(&v); } }
        unsafe { glDisable(GL_BLEND); glDepthMask(1); glFrontFace(GL_CCW); glBindVertexArray(0); }
        let _ = sp; g.finish(w, h, rw, rh);
    }
    /// hạt bay: tính thẳng theo thời gian, không cần nhớ từng hạt
    fn dust(&self, o: &Rc<Obj>, x: Affine3A, _eye: Vec3, rt: Vec3, up: Vec3, now: f64, out: &mut Vec<(bool, P)>) {
        let n = o.i(s!(amount)).max(1); let life = o.n(s!(lifetime)); let once = o.b(s!(one_shot)); if once && !o.b(s!(emitting)) { return; }
        let mut t0 = o.g(s!(_t0)).num(); if t0 < 0.0 { t0 = now; o.set(s!(_t0), V::F(now)); }
        let el = (now - t0) as f32 + o.n(s!(preprocess)); if once && el > life * 1.3 { return; }
        let me = o.g(s!(mesh)); let Some(me) = me.obj() else { return }; let mt = me.g(s!(material)); let sz = if matches!(me.g(s!(size)), V::V2(_)) { me.v2(s!(size)).x * 0.5 } else { me.n(s!(radius)) };
        let c = mt.at("albedo_color").col(); let glow = mt.at("emission_enabled").truth(); let add = glow || mt.at("blend_mode").int() == 1; let gr = mt.at("albedo_texture").at("gradient").at("colors").list();
        let c = if let Some(g) = gr.first() { g.col() } else { c }; let ex = o.n(s!(explosiveness)); let dir = o.v3(s!(direction)).normalize_or(Vec3::Y); let sp = o.n(s!(spread)).to_radians(); let grav = o.v3(s!(gravity));
        let (v0, v1) = (o.n(s!(initial_velocity_min)), o.n(s!(initial_velocity_max))); let dm = (o.n(s!(damping_min)) + o.n(s!(damping_max))) * 0.5; let sh = o.i(s!(emission_shape)); let (er, eb) = (o.n(s!(emission_sphere_radius)), o.v3(s!(emission_box_extents)));
        for i in 0..n {
            let ph = i as f32 / n as f32 * life * (1.0 - ex); let a = el + if once { -ph } else { ph }; if a < 0.0 { continue; } let cyc = (a / life).floor(); if once && cyc > 0.0 { continue; } let a = a - cyc * life;
            let mut r = crate::kit::Rng::new((i as u64 * 977 + cyc as u64 * 31 + if once { (t0 * 1000.0) as u64 } else { 7 }) ^ 0x5bd1); let mut f = || r.f() * 2.0 - 1.0;
            let q = vec3(f(), f(), f()); let e = match sh { 1 => q * er * 0.6, 3 => q * eb, _ => Vec3::ZERO };
            let ax = Quat::from_rotation_arc(Vec3::Y, dir); let (th, fi) = ((f() * 0.5 + 0.5).sqrt() * sp, f() * 3.14159); let th = if sp > 3.0 { (f()).acos() } else { th }; let d = ax * vec3(th.sin() * fi.cos(), th.cos(), th.sin() * fi.sin());
            let v = v0 + (v1 - v0) * (f() * 0.5 + 0.5); let trail = if glow { 6 } else { 1 };
            for j in 0..trail { let a = a - j as f32 * 0.045; if a < 0.0 { break; } let ta = if dm > 0.0 { a.min(v / dm) } else { a }; let p = e + d * (v * ta - 0.5 * dm * ta * ta) + grav * (0.5 * a * a);
                let k = a / life; let fade = 1.0 - j as f32 / trail as f32; let (al, sc) = if glow { ((1.0 - k * k) * fade, (1.0 - k * 0.4) * (0.5 + 0.5 * fade)) } else if gr.is_empty() { ((k * 6.0).min(1.0) * ((1.0 - k) * 6.0).min(1.0), 1.0) } else { ((k * 5.0).min(1.0) * (1.0 - k), 0.7 + k * 0.7) };
                let s = sz * sc * if glow { 4.2 } else { 1.0 }; let w = [if glow { 2.0 } else { 1.0 }, 0.0]; let q = x.transform_point3(p); quad(out, add, q, rt * s, up * s, c8(c.truncate().extend(c.w * al)), w);
                // pháo hoa soi xuống mặt hồ
                if glow && j == 0 { let y = -500.25; let m = vec3(q.x + (now as f32 * 3.0 + q.y * 5.0).sin() * 0.12, y + 0.05, (q.z + 0.0).max(-24.0) + (q.y - y) * 0.9); quad(out, true, m, rt * s * 1.6, Vec3::Z * s * 3.0, c8(c.truncate().extend(c.w * al * 0.45)), w); } }
        }
    }
}
/// máy quay của cảnh: ma trận chiếu, chỗ đứng, hướng
pub fn look(cam: &Rc<Obj>, asp: f32) -> (Mat4, Vec3, Affine3A) {
    let cx = global(cam); let eye = Vec3::from(cx.translation) + Vec3::from(cx.matrix3 * vec3a(cam.n(s!(h_offset)), cam.n(s!(v_offset)), 0.0));
    let view = Affine3A::from_mat3_translation(cx.matrix3.into(), eye).inverse();
    (Mat4::perspective_rh_gl(cam.n(s!(fov)).to_radians(), asp, 0.05, 120.0) * Mat4::from(view), eye, cx)
}
const TEX3: u32 = 0x806F;
fn go(m: &M) { unsafe { glBindVertexArray(m.vao); if m.ibo != 0 { glDrawElements(GL_TRIANGLES, m.n, GL_UNSIGNED_INT, std::ptr::null()); } else { glDrawArrays(GL_TRIANGLES, 0, m.n); } } }
fn quad(out: &mut Vec<(bool, P)>, add: bool, p: Vec3, r: Vec3, u: Vec3, c: [u8; 4], w: [f32; 2]) { for (a, b) in [(-1., -1.), (1., -1.), (1., 1.), (-1., -1.), (1., 1.), (-1., 1.)] { out.push((add, pt(p + r * a + u * b, vec2(a, b), c, w))); } }
/// chỗ các bóng của dây đèn nháy (như RoomView: hai mươi bóng trên một dây võng)
fn bulbs(m: &M) -> Vec<Vec3> { let _ = m; (1..41).step_by(2).map(|i| { let u = i as f32 / 40.0; vec3(-2.46 + 4.92 * u, 2.458 - 0.12 * (u * 12.566).sin().abs(), -1.771) }).collect() }
