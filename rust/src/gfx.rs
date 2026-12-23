//! Bộ vẽ: một lượt sáng trực tiếp ra khung hình khử răng cưa, bóng nắng tĩnh vẽ lại khi cần.
use crate::kit::{Mesh, V};
use glam::*;
use miniquad::gl::*;
use std::collections::HashMap;

pub const TEX_ARRAY: u32 = 0x8C1A;
const SRGB8_A8: u32 = 0x8C43;
const DEPTH24: u32 = 0x81A6;
pub const A2C: u32 = 0x809E;
pub const SHADOW: i32 = 2048;
pub const DYN: i32 = 1024;

#[repr(C)]
#[derive(Clone, Copy, bytemuck::Pod, bytemuck::Zeroable)]
pub struct Inst { pub m: [[f32; 4]; 3], pub tint: [f32; 4], pub light: [f32; 4] }
impl Inst {
    pub fn new(x: &Affine3A, tint: Vec3, all: f32, light: Vec3) -> Inst {
        let m = x.matrix3; let t = x.translation;
        Inst { m: [[m.x_axis.x, m.y_axis.x, m.z_axis.x, t.x], [m.x_axis.y, m.y_axis.y, m.z_axis.y, t.y], [m.x_axis.z, m.y_axis.z, m.z_axis.z, t.z]], tint: [tint.x, tint.y, tint.z, all], light: [light.x, light.y, light.z, 0.0] }
    }
}
#[derive(Default)]
pub struct GMesh { pub vao: u32, pub vbo: u32, pub ibo: u32, pub n: i32 }
pub struct Prog { pub id: u32, pub u: HashMap<&'static str, i32> }

#[derive(Clone, Copy)]
pub struct Env { pub sun: Vec3, pub sun_c: Vec3, pub zen: Vec3, pub hor: Vec3, pub amb_u: Vec3, pub amb_d: Vec3, pub night: f32, pub fog: f32, pub wet: f32 }

/// màu trời, nắng theo giờ trong ngày
pub fn env(h: f32) -> Env {
    // các mốc: giờ, màu nắng, đỉnh trời, chân trời, sáng trên, sáng dưới, đêm
    type K = (f32, [f32; 3], [f32; 3], [f32; 3], [f32; 3], [f32; 3], f32);
    const T: [K; 9] = [
        (0.0, [0.10, 0.13, 0.22], [0.008, 0.013, 0.034], [0.040, 0.040, 0.060], [0.055, 0.070, 0.125], [0.028, 0.026, 0.036], 1.0),
        (5.0, [0.10, 0.13, 0.22], [0.012, 0.020, 0.050], [0.060, 0.055, 0.075], [0.060, 0.075, 0.130], [0.030, 0.028, 0.040], 1.0),
        (6.2, [1.9, 0.95, 0.42], [0.14, 0.22, 0.42], [0.78, 0.50, 0.36], [0.34, 0.38, 0.52], [0.17, 0.14, 0.13], 0.35),
        (7.6, [2.7, 1.95, 1.22], [0.16, 0.32, 0.64], [0.72, 0.68, 0.62], [0.66, 0.76, 0.95], [0.34, 0.30, 0.26], 0.0),
        (11.5, [2.75, 2.40, 1.90], [0.14, 0.33, 0.70], [0.62, 0.70, 0.76], [0.66, 0.77, 0.95], [0.35, 0.32, 0.28], 0.0),
        (15.5, [2.85, 2.20, 1.46], [0.15, 0.31, 0.64], [0.74, 0.70, 0.62], [0.72, 0.80, 0.96], [0.38, 0.33, 0.28], 0.0),
        (17.3, [2.9, 1.40, 0.56], [0.14, 0.20, 0.42], [0.95, 0.56, 0.32], [0.54, 0.53, 0.68], [0.30, 0.23, 0.19], 0.18),
        (18.4, [0.25, 0.16, 0.18], [0.035, 0.050, 0.13], [0.30, 0.17, 0.17], [0.12, 0.14, 0.23], [0.06, 0.05, 0.06], 0.88),
        (19.5, [0.10, 0.13, 0.22], [0.010, 0.016, 0.042], [0.055, 0.046, 0.062], [0.058, 0.072, 0.125], [0.030, 0.027, 0.036], 1.0),
    ];
    let h = h.rem_euclid(24.0);
    let i = T.iter().rposition(|k| k.0 <= h).unwrap();
    let (a, b) = (&T[i], &T[(i + 1) % T.len()]);
    let t = ((h - a.0) / ((if b.0 > a.0 { b.0 } else { 24.0 }) - a.0)).clamp(0.0, 1.0);
    let m = |x: [f32; 3], y: [f32; 3]| Vec3::from(x).lerp(Vec3::from(y), t);
    let night = a.6 + (b.6 - a.6) * t;
    let q = (h - 6.0) / 12.0 * std::f32::consts::PI;
    let sun = if h > 5.9 && h < 18.2 { vec3(q.cos() * 0.92, (q.sin() * 0.90).max(0.10), 0.42) } else { vec3(-0.42, 0.72, 0.38) }.normalize();
    Env { sun, sun_c: m(a.1, b.1), zen: m(a.2, b.2), hor: m(a.3, b.3), amb_u: m(a.4, b.4), amb_d: m(a.5, b.5), night, fog: 0.0030 + 0.0012 * night, wet: 0.25 + 0.6 * night }
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub struct Quality { pub msaa: i32, pub scale: f32, pub hq: bool, pub bump: bool, pub near: f32, pub far: f32, pub aniso: f32 }
pub const LEVELS: [Quality; 4] = [
    Quality { msaa: 0, scale: 1.0, hq: false, bump: false, near: 42.0, far: 230.0, aniso: 2.0 },
    Quality { msaa: 2, scale: 1.0, hq: false, bump: true, near: 55.0, far: 330.0, aniso: 4.0 },
    Quality { msaa: 4, scale: 1.0, hq: true, bump: true, near: 75.0, far: 430.0, aniso: 8.0 },
    Quality { msaa: 4, scale: 1.0, hq: true, bump: true, near: 110.0, far: 620.0, aniso: 16.0 },
];

pub struct Glow { pub p: Vec3, pub r: f32, pub c: Vec4 }
/// kho mẫu: mỗi mẫu ba mức chi tiết theo khoảng cách
#[derive(Default)]
pub struct Models { pub ids: HashMap<String, u32>, m: Vec<[GMesh; 3]> }
impl Models {
    pub fn add(&mut self, g: &Gfx, name: &str, m: &Mesh) {
        let n = m.i.len() / 3;
        let leaf = name.ends_with("_la");
        let l = [g.mesh(m), if n > 900 && !leaf { g.mesh(&crate::kit::thin(m, 0.030)) } else { GMesh::default() }, if n > 300 && !leaf { g.mesh(&crate::kit::thin(m, 0.075)) } else { GMesh::default() }];
        self.ids.insert(name.into(), self.m.len() as u32); self.m.push(l);
    }
    /// thay mẫu ở một chỗ có sẵn, không có thì thêm
    pub fn set(&mut self, g: &Gfx, name: &str, m: &Mesh, thin: bool) {
        let Some(i) = self.ids.get(name).copied() else { self.m.push(Default::default()); self.ids.insert(name.into(), self.m.len() as u32 - 1); return self.set(g, name, m, thin); };
        for q in &self.m[i as usize] { g.free(q); }
        let n = m.i.len() / 3; let t = |c: f32, k: usize| if thin && n > k { g.mesh(&crate::kit::thin(m, c)) } else { GMesh::default() }; self.m[i as usize] = [g.mesh(m), t(0.030, 900), t(0.075, 300)];
    }
    pub fn id(&self, n: &str) -> u32 { *self.ids.get(n).unwrap_or_else(|| panic!("thiếu mẫu {n}")) }
    fn get(&self, id: u32, lod: usize) -> &GMesh { let l = &self.m[id as usize]; (0..=lod).rev().map(|k| &l[k]).find(|m| m.n > 0).unwrap_or(&l[0]) }
}
#[derive(Default)]
pub struct Batch { pub list: HashMap<(u32, u8), Vec<Inst>> }
impl Batch { pub fn add(&mut self, m: u32, d: f32, i: Inst) { self.list.entry((m, if d < 6.0 { 0 } else if d < 24.0 { 1 } else { 2 })).or_default().push(i); } }

pub struct Gfx {
    scene: Prog, depth: Prog, sky: Prog, glow: Prog, ui: Prog, copy: Prog,
    pub tex: u32, nrm: u32, sign: u32, pub font: u32, one: u32,
    ident: u32, stream: u32, tri: u32, glow_vao: u32, ui_vao: u32, ui_vbo: u32,
    sm: (u32, u32), pub dm: (u32, u32),
    msaa: (u32, u32, u32), res: (u32, u32), size: (i32, i32),
    pub q: Quality, built: Option<(bool, bool, i32)>,
    pub sun_vp: Mat4, dyn_vp: Mat4, pub sun_at: Vec3, sun_dir: Vec3, pub sun_dirty: bool,
    pub gpu: String, pub tris: usize, pub calls: usize, pub web: bool, pub screen_fbo: u32,
}

unsafe fn shader(kind: u32, src: &str) -> u32 {
    let s = glCreateShader(kind);
    let c = std::ffi::CString::new(src).unwrap();
    glShaderSource(s, 1, &(c.as_ptr() as *const _), std::ptr::null());
    glCompileShader(s);
    let mut ok = 0; glGetShaderiv(s, GL_COMPILE_STATUS, &mut ok);
    if ok == 0 { let mut b = vec![0u8; 4096]; let mut n = 0; glGetShaderInfoLog(s, 4096, &mut n, b.as_mut_ptr() as *mut _); panic!("shader: {}\n{}", String::from_utf8_lossy(&b[..n.max(0) as usize]), src.lines().take(6).collect::<Vec<_>>().join("\n")); }
    s
}
impl Prog {
    pub fn new(vs: &str, fs: &str, defs: &str, names: &[&'static str]) -> Prog {
        let head = if cfg!(target_arch = "wasm32") { "#version 300 es\nprecision highp float;\nprecision highp int;\nprecision highp sampler2DArray;\nprecision highp sampler2DShadow;\n" } else { "#version 330 core\n" };
        unsafe {
            let id = glCreateProgram();
            let (v, f) = (shader(GL_VERTEX_SHADER, &format!("{head}{defs}{vs}")), shader(GL_FRAGMENT_SHADER, &format!("{head}{defs}{fs}")));
            glAttachShader(id, v); glAttachShader(id, f); glLinkProgram(id);
            let mut ok = 0; glGetProgramiv(id, GL_LINK_STATUS, &mut ok);
            if ok == 0 { let mut b = vec![0u8; 4096]; let mut n = 0; glGetProgramInfoLog(id, 4096, &mut n, b.as_mut_ptr() as *mut _); panic!("link: {}", String::from_utf8_lossy(&b[..n.max(0) as usize])); }
            glDeleteShader(v); glDeleteShader(f);
            let u = names.iter().map(|n| { let c = std::ffi::CString::new(*n).unwrap(); (*n, glGetUniformLocation(id, c.as_ptr() as *const _)) }).collect();
            Prog { id, u }
        }
    }
    pub fn on(&self) { unsafe { glUseProgram(self.id) } }
    pub fn m(&self, n: &str, m: &Mat4) { unsafe { glUniformMatrix4fv(self.u[n], 1, 0, m.to_cols_array().as_ptr()) } }
    pub fn v3(&self, n: &str, v: Vec3) { unsafe { glUniform3f(self.u[n], v.x, v.y, v.z) } }
    pub fn v4(&self, n: &str, v: Vec4) { unsafe { glUniform4f(self.u[n], v.x, v.y, v.z, v.w) } }
    pub fn f(&self, n: &str, v: f32) { unsafe { glUniform1f(self.u[n], v) } }
    pub fn v4s(&self, n: &str, v: &[f32]) { unsafe { glUniform4fv(self.u[n], v.len() as i32 / 4, v.as_ptr()) } }
    pub fn i(&self, n: &str, v: i32) { unsafe { glUniform1i(self.u[n], v) } }
}
const SCENE_U: [&str; 24] = ["u_vp", "u_time", "u_sun_vp", "u_dyn_vp", "u_cam", "u_night", "u_sun", "u_sun_c", "u_zen", "u_hor", "u_tex", "u_nrm", "u_sign", "u_sm", "u_dm", "u_amb_u", "u_amb_d", "u_fog", "u_head", "u_head_d", "u_wet", "u_ivp", "u_right", "u_up"];
const FS_TRI: &str = "out vec2 v_p; void main() { v_p = vec2(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0); gl_Position = vec4(v_p, 1.0, 1.0); }";
const VERT: &str = include_str!("glsl/scene.vert");
const SKY: &str = include_str!("glsl/sky.inc");

pub unsafe fn buf(kind: u32, d: &[u8], usage: u32) -> u32 { let mut b = 0; glGenBuffers(1, &mut b); glBindBuffer(kind, b); glBufferData(kind, d.len() as _, d.as_ptr() as *const _, usage); b }
unsafe fn shadow_target(n: i32) -> (u32, u32) {
    let (mut t, mut f) = (0, 0);
    glGenTextures(1, &mut t); glBindTexture(GL_TEXTURE_2D, t);
    glTexImage2D(GL_TEXTURE_2D, 0, DEPTH24 as _, n, n, 0, 0x1902, 0x1405, std::ptr::null());
    for (k, v) in [(GL_TEXTURE_MIN_FILTER, GL_LINEAR), (GL_TEXTURE_MAG_FILTER, GL_LINEAR), (GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE), (GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE), (0x884C, 0x884E), (0x884D, 0x0203)] { glTexParameteri(GL_TEXTURE_2D, k, v as _); }
    glGenFramebuffers(1, &mut f); glBindFramebuffer(GL_FRAMEBUFFER, f);
    glFramebufferTexture2D(GL_FRAMEBUFFER, GL_DEPTH_ATTACHMENT, GL_TEXTURE_2D, t, 0);
    let none = [0u32]; glDrawBuffers(1, none.as_ptr()); glReadBuffer(0);
    glViewport(0, 0, n, n); glDepthMask(1); glClearDepthf(1.0); glClear(GL_DEPTH_BUFFER_BIT);
    (t, f)
}
unsafe fn inst_attr(off: usize) {
    for k in 0..5u32 { glVertexAttribPointer(6 + k, 4, GL_FLOAT, 0, 80, (off + k as usize * 16) as *const _); }
}

impl Gfx {
    pub fn new(layers: &[(Vec<u8>, Vec<u8>)], q: Quality) -> Gfx {
        unsafe {
            let mut fbo = 0; glGetIntegerv(0x8CA6, &mut fbo);
            let gpu = { let p = glGetString(0x1F01); if p.is_null() { String::new() } else { std::ffi::CStr::from_ptr(p as *const _).to_string_lossy().into_owned() } };
            let n = crate::tex::N as i32;
            let mk = |srgb: bool| {
                let mut t = 0; glGenTextures(1, &mut t); glBindTexture(TEX_ARRAY, t);
                glTexImage3D(TEX_ARRAY, 0, if srgb { SRGB8_A8 } else { 0x8058 } as _, n, n, layers.len() as i32, 0, GL_RGBA, GL_UNSIGNED_BYTE, std::ptr::null());
                for (i, l) in layers.iter().enumerate() { let d = if srgb { &l.0 } else { &l.1 }; glTexSubImage3D(TEX_ARRAY, 0, 0, 0, i as i32, n, n, 1, GL_RGBA, GL_UNSIGNED_BYTE, d.as_ptr() as *const _); }
                glGenerateMipmap(TEX_ARRAY);
                for (k, v) in [(GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR), (GL_TEXTURE_MAG_FILTER, GL_LINEAR), (GL_TEXTURE_WRAP_S, GL_REPEAT), (GL_TEXTURE_WRAP_T, GL_REPEAT)] { glTexParameteri(TEX_ARRAY, k, v as _); }
                t
            };
            let (tex, nrm) = (mk(true), mk(false));
            let one = [Inst::new(&Affine3A::IDENTITY, Vec3::ONE, 0.0, Vec3::ZERO)];
            let ident = buf(GL_ARRAY_BUFFER, bytemuck::cast_slice(&one), GL_STATIC_DRAW);
            let stream = buf(GL_ARRAY_BUFFER, &[], GL_STREAM_DRAW);
            let mut tri = 0; glGenVertexArrays(1, &mut tri);
            // đốm sáng
            let mut glow_vao = 0; glGenVertexArrays(1, &mut glow_vao); glBindVertexArray(glow_vao);
            buf(GL_ARRAY_BUFFER, bytemuck::cast_slice(&[-1.0f32, -1.0, 1.0, -1.0, 1.0, 1.0, -1.0, -1.0, 1.0, 1.0, -1.0, 1.0]), GL_STATIC_DRAW);
            glEnableVertexAttribArray(0); glVertexAttribPointer(0, 2, GL_FLOAT, 0, 8, std::ptr::null());
            for k in [6, 7] { glEnableVertexAttribArray(k); glVertexAttribDivisor(k, 1); }
            let mut ui_vao = 0; glGenVertexArrays(1, &mut ui_vao); glBindVertexArray(ui_vao);
            let ui_vbo = buf(GL_ARRAY_BUFFER, &[], GL_STREAM_DRAW);
            for (k, s, o) in [(0, 2, 0usize), (1, 2, 8), (3, 4, 20)] { glEnableVertexAttribArray(k); glVertexAttribPointer(k, s, GL_FLOAT, 0, 36, o as *const _); }
            glEnableVertexAttribArray(2); glVertexAttribPointer(2, 4, GL_UNSIGNED_BYTE, 1, 36, 16 as *const _);
            glBindVertexArray(0);
            let p = |v: &str, f: &str| Prog::new(v, f, "", &SCENE_U);
            let g = Gfx {
                scene: Prog::new(VERT, &format!("{SKY}{}", include_str!("glsl/scene.frag")), "", &SCENE_U),
                depth: Prog::new(VERT, include_str!("glsl/depth.frag"), "#define DEPTH\n", &SCENE_U),
                sky: p(FS_TRI, &format!("{SKY}{}", include_str!("glsl/sky.frag"))), glow: p(include_str!("glsl/glow.vert"), include_str!("glsl/glow.frag")),
                ui: Prog::new(include_str!("glsl/ui.vert"), include_str!("glsl/ui.frag"), "", &["u_res", "u_font"]), copy: Prog::new(FS_TRI, include_str!("glsl/copy.frag"), "", &["u_src", "u_px", "u_sharp"]),
                tex, nrm, sign: 0, font: 0, one: 0, ident, stream, tri, glow_vao, ui_vao, ui_vbo, sm: shadow_target(SHADOW), dm: shadow_target(DYN),
                msaa: (0, 0, 0), res: (0, 0), size: (0, 0), q, built: None, sun_vp: Mat4::IDENTITY, dyn_vp: Mat4::IDENTITY, sun_at: Vec3::splat(1e9), sun_dir: Vec3::Y, sun_dirty: true,
                gpu, tris: 0, calls: 0, web: cfg!(target_arch = "wasm32"), screen_fbo: fbo as u32,
            };
            g
        }
    }
    pub fn tex_rgba(w: i32, h: i32, d: &[u8], srgb: bool, mips: bool) -> u32 {
        unsafe {
            let mut t = 0; glGenTextures(1, &mut t); glBindTexture(GL_TEXTURE_2D, t);
            glTexImage2D(GL_TEXTURE_2D, 0, if srgb { SRGB8_A8 } else { 0x8058 } as _, w, h, 0, GL_RGBA, GL_UNSIGNED_BYTE, d.as_ptr() as *const _);
            if mips { glGenerateMipmap(GL_TEXTURE_2D); }
            for (k, v) in [(GL_TEXTURE_MIN_FILTER, if mips { GL_LINEAR_MIPMAP_LINEAR } else { GL_LINEAR }), (GL_TEXTURE_MAG_FILTER, GL_LINEAR), (GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE), (GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE)] { glTexParameteri(GL_TEXTURE_2D, k, v as _); }
            t
        }
    }
    pub fn set_sign(&mut self, w: i32, h: i32, d: &[u8]) { self.sign = Self::tex_rgba(w, h, d, true, true); unsafe { glTexParameterf(GL_TEXTURE_2D, 0x84FE, 4.0); } }
    pub fn tex_r8(w: i32, h: i32, d: &[u8]) -> u32 { unsafe { let mut t = 0; glGenTextures(1, &mut t); glBindTexture(GL_TEXTURE_2D, t); glPixelStorei(GL_UNPACK_ALIGNMENT, 1); glTexImage2D(GL_TEXTURE_2D, 0, 0x8229, w, h, 0, GL_RED, GL_UNSIGNED_BYTE, d.as_ptr() as *const _); for (k, v) in [(GL_TEXTURE_MIN_FILTER, GL_LINEAR), (GL_TEXTURE_MAG_FILTER, GL_LINEAR), (GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE), (GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE)] { glTexParameteri(GL_TEXTURE_2D, k, v as _); } t } }
    pub fn update_font(&self, w: i32, y: i32, d: &[u8]) { unsafe { glBindTexture(GL_TEXTURE_2D, self.font); glPixelStorei(GL_UNPACK_ALIGNMENT, 1); glTexSubImage2D(GL_TEXTURE_2D, 0, 0, y, w, d.len() as i32 / w, GL_RED, GL_UNSIGNED_BYTE, d.as_ptr() as *const _); } }

    /// bắt đầu một khung hình vào vùng khử răng cưa; trả về cỡ thật
    pub fn begin(&mut self, w: i32, h: i32) -> (i32, i32) { let (rw, rh) = (((w as f32 * self.q.scale) as i32).max(16), ((h as f32 * self.q.scale) as i32).max(16)); self.targets(rw, rh); unsafe { glBindFramebuffer(GL_FRAMEBUFFER, self.msaa.0); glViewport(0, 0, rw, rh); } (rw, rh) }
    pub fn finish(&mut self, w: i32, h: i32, rw: i32, rh: i32) {
        unsafe {
            // ra màn hình
            glBindFramebuffer(0x8CA8, self.msaa.0);
            glBindFramebuffer(0x8CA9, self.res.0);
            glBlitFramebuffer(0, 0, rw, rh, 0, 0, rw, rh, GL_COLOR_BUFFER_BIT, GL_NEAREST);
            glBindFramebuffer(GL_FRAMEBUFFER, self.screen_fbo); glViewport(0, 0, w, h);
            glDisable(GL_DEPTH_TEST);
            let s = &self.copy; s.on(); s.i("u_src", 0); glUniform2f(s.u["u_px"], 1.0 / rw as f32, 1.0 / rh as f32); s.f("u_sharp", if self.q.scale < 0.99 { 0.22 } else { 0.10 });
            glBindTexture(GL_TEXTURE_2D, self.res.1); glBindVertexArray(self.tri); glDrawArrays(GL_TRIANGLES, 0, 3);
            glBindVertexArray(0);
        }
    }
    pub fn white(&mut self) -> u32 { if self.one == 0 { self.one = Self::tex_rgba(1, 1, &[255; 4], true, false); } self.one }
    /// dãy nhà làm nền trong cảnh nhìn gần
    pub fn row(&mut self, ms: &[GMesh], vp: Mat4, cam: Vec3, night: bool, time: f32) {
        let mut e = env(if night { 20.0 } else { 9.0 }); if !night { e.sun = vec3(0.45, 0.62, 0.64).normalize(); } e.fog = 0.004;
        let s = &self.scene; s.on(); s.m("u_vp", &vp); s.m("u_sun_vp", &Mat4::from_translation(Vec3::splat(9.0))); s.m("u_dyn_vp", &Mat4::from_translation(Vec3::splat(9.0))); s.v3("u_cam", cam); s.f("u_time", time);
        s.v3("u_sun", e.sun); s.v3("u_sun_c", e.sun_c); s.v3("u_zen", e.zen); s.v3("u_hor", e.hor); s.f("u_night", e.night); s.v3("u_amb_u", e.amb_u); s.v3("u_amb_d", e.amb_d); s.f("u_fog", e.fog); s.f("u_wet", 0.0); s.v4("u_head", Vec4::ZERO); s.v3("u_head_d", Vec3::Z);
        unsafe { for (i, (n, k, t)) in [("u_tex", TEX_ARRAY, self.tex), ("u_nrm", TEX_ARRAY, self.nrm), ("u_sign", GL_TEXTURE_2D, self.sign), ("u_sm", GL_TEXTURE_2D, self.sm.0), ("u_dm", GL_TEXTURE_2D, self.dm.0)].iter().enumerate() { s.i(n, i as i32); glActiveTexture(GL_TEXTURE0 + i as u32); glBindTexture(*k, *t); }
            for m in ms { self.draw(m); }
            glActiveTexture(GL_TEXTURE0 + 3); glBindTexture(TEX_ARRAY, self.tex); glActiveTexture(GL_TEXTURE0); }
    }
    pub fn mesh(&self, m: &Mesh) -> GMesh {
        if m.i.is_empty() { return GMesh::default(); }
        unsafe {
            let mut vao = 0; glGenVertexArrays(1, &mut vao); glBindVertexArray(vao);
            let vbo = buf(GL_ARRAY_BUFFER, bytemuck::cast_slice::<V, u8>(&m.v), GL_STATIC_DRAW);
            let ibo = buf(GL_ELEMENT_ARRAY_BUFFER, bytemuck::cast_slice(&m.i), GL_STATIC_DRAW);
            let st = std::mem::size_of::<V>() as i32;
            glVertexAttribPointer(0, 3, GL_FLOAT, 0, st, std::ptr::null());
            glVertexAttribPointer(1, 4, GL_BYTE, 1, st, 12 as *const _);
            glVertexAttribPointer(2, 2, GL_FLOAT, 0, st, 16 as *const _);
            glVertexAttribPointer(3, 4, GL_UNSIGNED_BYTE, 1, st, 24 as *const _);
            glVertexAttribPointer(4, 4, GL_UNSIGNED_BYTE, 1, st, 28 as *const _);
            glVertexAttribPointer(5, 4, GL_UNSIGNED_BYTE, 0, st, 32 as *const _);
            for k in 0..11 { glEnableVertexAttribArray(k); }
            glBindBuffer(GL_ARRAY_BUFFER, self.ident); inst_attr(0);
            for k in 6..11 { glVertexAttribDivisor(k, 1); }
            glBindVertexArray(0);
            GMesh { vao, vbo, ibo, n: m.i.len() as i32 }
        }
    }
    pub fn free(&self, m: &GMesh) { if m.n > 0 { unsafe { glDeleteVertexArrays(1, &m.vao); glDeleteBuffers(1, &m.vbo); glDeleteBuffers(1, &m.ibo); } } }

    fn targets(&mut self, w: i32, h: i32) {
        let key = (self.q.hq, self.q.bump, self.q.msaa);
        if self.built != Some(key) {
            let mut d = String::new();
            if key.0 { d += "#define HQ\n"; } if key.1 { d += "#define BUMP\n"; } if key.2 > 0 { d += "#define A2C\n"; }
            self.scene = Prog::new(VERT, &format!("{SKY}{}", include_str!("glsl/scene.frag")), &d, &SCENE_U);
            unsafe { for t in [self.tex, self.nrm] { glBindTexture(TEX_ARRAY, t); glTexParameterf(TEX_ARRAY, 0x84FE, self.q.aniso); } }
            self.built = Some(key); self.size = (0, 0);
        }
        if self.size == (w, h) { return; }
        self.size = (w, h);
        unsafe {
            let (f, c, z) = self.msaa; if f != 0 { glDeleteFramebuffers(1, &f); glDeleteRenderbuffers(1, &c); glDeleteRenderbuffers(1, &z); }
            let (f, t) = self.res; if f != 0 { glDeleteFramebuffers(1, &f); glDeleteTextures(1, &t); }
            let (mut f, mut c, mut z) = (0, 0, 0);
            glGenFramebuffers(1, &mut f); glBindFramebuffer(GL_FRAMEBUFFER, f);
            glGenRenderbuffers(1, &mut c); glBindRenderbuffer(GL_RENDERBUFFER, c);
            let ms = |fmt: u32| if self.q.msaa > 0 { glRenderbufferStorageMultisample(GL_RENDERBUFFER, self.q.msaa, fmt, w, h) } else { glRenderbufferStorage(GL_RENDERBUFFER, fmt, w, h) };
            ms(0x8058); glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_RENDERBUFFER, c);
            glGenRenderbuffers(1, &mut z); glBindRenderbuffer(GL_RENDERBUFFER, z);
            ms(DEPTH24); glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_DEPTH_ATTACHMENT, GL_RENDERBUFFER, z);
            self.msaa = (f, c, z);
            let mut f = 0;
            let t = Self::tex_rgba(w, h, &vec![0u8; (w * h * 4) as usize], false, false);
            glGenFramebuffers(1, &mut f); glBindFramebuffer(GL_FRAMEBUFFER, f);
            glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, t, 0);
            self.res = (f, t);
        }
    }
    unsafe fn draw(&mut self, m: &GMesh) { if m.n > 0 { glBindVertexArray(m.vao); glDrawElementsInstanced(GL_TRIANGLES, m.n, GL_UNSIGNED_INT, std::ptr::null(), 1); self.tris += m.n as usize / 3; self.calls += 1; } }
    unsafe fn draw_inst(&mut self, models: &Models, b: &Batch) {
        let mut data: Vec<Inst> = vec![]; let mut runs = vec![];
        for (k, v) in &b.list { if v.is_empty() { continue; } runs.push((models.get(k.0, k.1 as usize), data.len(), v.len())); data.extend(v); }
        if data.is_empty() { return; }
        glBindVertexArray(0);
        glBindBuffer(GL_ARRAY_BUFFER, self.stream);
        glBufferData(GL_ARRAY_BUFFER, (data.len() * 80) as _, data.as_ptr() as *const _, GL_STREAM_DRAW);
        for (m, o, n) in runs { if m.n == 0 { continue; } glBindVertexArray(m.vao); inst_attr(o * 80); glDrawElementsInstanced(GL_TRIANGLES, m.n, GL_UNSIGNED_INT, std::ptr::null(), n as i32); self.tris += m.n as usize / 3 * n; self.calls += 1; }
    }
    fn light_vp(sun: Vec3, c: Vec3, half: f32, depth: f32, px: i32) -> Mat4 {
        let up = if sun.y > 0.95 { Vec3::X } else { Vec3::Y };
        let v = Mat4::look_to_rh(Vec3::ZERO, -sun, up);
        let q = v.transform_point3(c);
        let s = half * 2.0 / px as f32;
        let q = vec3((q.x / s).round() * s, (q.y / s).round() * s, q.z);
        Mat4::orthographic_rh_gl(q.x - half, q.x + half, q.y - half, q.y + half, -q.z - depth, -q.z + depth) * v
    }
    /// bóng nắng của cảnh tĩnh, chỉ vẽ lại khi đi xa, nắng đổi hướng hoặc có ô phố mới
    pub fn shadow_static(&mut self, sun: Vec3, c: Vec3, list: &dyn Fn(&mut dyn FnMut(&GMesh)), time: f32) -> bool {
        if self.sun_at.distance(c) < 22.0 && self.sun_dir.dot(sun) > 0.99985 && !self.sun_dirty { return false; }
        self.sun_at = c; self.sun_dir = sun; self.sun_dirty = false;
        self.sun_vp = Self::light_vp(sun, c, 95.0, 130.0, SHADOW);
        unsafe {
            glBindFramebuffer(GL_FRAMEBUFFER, self.sm.1); glViewport(0, 0, SHADOW, SHADOW);
            glDepthMask(1); glEnable(GL_DEPTH_TEST); glDepthFunc(GL_LEQUAL); glClear(GL_DEPTH_BUFFER_BIT);
            self.depth.on(); self.depth.m("u_vp", &self.sun_vp); self.depth.f("u_time", time); self.depth.i("u_tex", 0);
            glActiveTexture(GL_TEXTURE0); glBindTexture(TEX_ARRAY, self.tex);
            glDisable(GL_CULL_FACE); glDisable(GL_BLEND); glEnable(GL_POLYGON_OFFSET_FILL); glPolygonOffset(1.6, 3.0);
            let mut ms: Vec<(u32, i32)> = vec![];
            list(&mut |m| ms.push((m.vao, m.n)));
            for (v, n) in ms { if n > 0 { glBindVertexArray(v); glDrawElementsInstanced(GL_TRIANGLES, n, GL_UNSIGNED_INT, std::ptr::null(), 1); } }
            glDisable(GL_POLYGON_OFFSET_FILL);
        }
        true
    }
    #[allow(clippy::too_many_arguments)]
    pub fn frame(&mut self, w: i32, h: i32, vp: Mat4, cam: Vec3, focus: Vec3, right: Vec3, up: Vec3, e: &Env, time: f32, head: (Vec4, Vec3),
        statics: &[&GMesh], leaves: &[&GMesh], models: &Models, near: &Batch, dynamic: &Batch, glows: &[Glow]) {
        self.tris = 0; self.calls = 0;
        let (rw, rh) = (((w as f32 * self.q.scale) as i32).max(16), ((h as f32 * self.q.scale) as i32).max(16));
        self.targets(rw, rh);
        unsafe {
            // bóng của xe, người quanh mình
            self.dyn_vp = Self::light_vp(e.sun, focus, 15.0, 40.0, DYN);
            glBindFramebuffer(GL_FRAMEBUFFER, self.dm.1); glViewport(0, 0, DYN, DYN);
            glDepthMask(1); glEnable(GL_DEPTH_TEST); glDepthFunc(GL_LEQUAL); glDisable(GL_BLEND); glDisable(GL_CULL_FACE); glClear(GL_DEPTH_BUFFER_BIT);
            self.depth.on(); self.depth.m("u_vp", &self.dyn_vp); self.depth.f("u_time", time); self.depth.i("u_tex", 0);
            glActiveTexture(GL_TEXTURE0); glBindTexture(TEX_ARRAY, self.tex);
            glEnable(GL_POLYGON_OFFSET_FILL); glPolygonOffset(1.5, 2.0);
            let mut b = Batch::default();
            for src in [near, dynamic] { for (k, v) in &src.list { for i in v { let p = vec3(i.m[0][3], i.m[1][3], i.m[2][3]); if p.distance_squared(focus) < 260.0 { b.list.entry((k.0, k.1.max(1))).or_default().push(*i); } } } }
            self.draw_inst(models, &b);
            glDisable(GL_POLYGON_OFFSET_FILL);
            // cảnh chính
            glBindFramebuffer(GL_FRAMEBUFFER, self.msaa.0); glViewport(0, 0, rw, rh);
            glClearColor(0.0, 0.0, 0.0, 1.0); glClear(GL_DEPTH_BUFFER_BIT | GL_COLOR_BUFFER_BIT);
            let s = &self.scene;
            s.on(); s.m("u_vp", &vp); s.m("u_sun_vp", &self.sun_vp); s.m("u_dyn_vp", &self.dyn_vp); s.v3("u_cam", cam); s.f("u_time", time);
            for p in [&self.scene] { p.v3("u_sun", e.sun); p.v3("u_sun_c", e.sun_c); p.v3("u_zen", e.zen); p.v3("u_hor", e.hor); p.f("u_night", e.night); }
            s.v3("u_amb_u", e.amb_u); s.v3("u_amb_d", e.amb_d); s.f("u_fog", e.fog); s.f("u_wet", e.wet); s.v4("u_head", head.0); s.v3("u_head_d", head.1);
            for (i, (n, k, t)) in [("u_tex", TEX_ARRAY, self.tex), ("u_nrm", TEX_ARRAY, self.nrm), ("u_sign", GL_TEXTURE_2D, self.sign), ("u_sm", GL_TEXTURE_2D, self.sm.0), ("u_dm", GL_TEXTURE_2D, self.dm.0)].iter().enumerate() { s.i(n, i as i32); glActiveTexture(GL_TEXTURE0 + i as u32); glBindTexture(*k, *t); }
            glActiveTexture(GL_TEXTURE0);
            glEnable(GL_CULL_FACE); glCullFace(GL_BACK); glFrontFace(GL_CCW);
            for m in statics { self.draw(m); }
            glDisable(GL_CULL_FACE);
            self.draw_inst(models, near);
            self.draw_inst(models, dynamic);
            if self.q.msaa > 0 { glEnable(A2C); }
            for m in leaves { self.draw(m); }
            if self.q.msaa > 0 { glDisable(A2C); }
            // trời vẽ sau cùng, chỉ chỗ trống
            glDepthMask(0);
            let s = &self.sky; s.on(); s.m("u_ivp", &vp.inverse()); s.f("u_time", time); s.v3("u_sun", e.sun); s.v3("u_sun_c", e.sun_c); s.v3("u_zen", e.zen); s.v3("u_hor", e.hor); s.f("u_night", e.night);
            glBindVertexArray(self.tri); glDrawArrays(GL_TRIANGLES, 0, 3);
            if !glows.is_empty() {
                glEnable(GL_BLEND); glBlendFunc(GL_ONE, GL_ONE);
                let s = &self.glow; s.on(); s.m("u_vp", &vp); s.v3("u_right", right); s.v3("u_up", up); s.v3("u_cam", cam);
                let (mut add, mut mix): (Vec<[f32; 8]>, Vec<[f32; 8]>) = (vec![], vec![]);
                for g in glows { let v = [g.p.x, g.p.y, g.p.z, g.r, g.c.x, g.c.y, g.c.z, g.c.w]; if g.c.w > 1.5 { mix.push(v) } else { add.push(v) } }
                glBindVertexArray(self.glow_vao);
                for (l, m) in [(mix, true), (add, false)] { if l.is_empty() { continue; }
                    if m { glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA) } else { glBlendFunc(GL_ONE, GL_ONE) }
                    glBindBuffer(GL_ARRAY_BUFFER, self.stream); glBufferData(GL_ARRAY_BUFFER, (l.len() * 32) as _, l.as_ptr() as *const _, GL_STREAM_DRAW);
                    glVertexAttribPointer(6, 4, GL_FLOAT, 0, 32, std::ptr::null()); glVertexAttribPointer(7, 4, GL_FLOAT, 0, 32, 16 as *const _);
                    glDrawArraysInstanced(GL_TRIANGLES, 0, 6, l.len() as i32); self.calls += 1; }
                glDisable(GL_BLEND);
            }
            glDepthMask(1);
        }
        self.finish(w, h, rw, rh);
    }
    pub fn clear(&mut self, w: i32, h: i32, c: Vec3) { unsafe { glBindFramebuffer(GL_FRAMEBUFFER, self.screen_fbo); glViewport(0, 0, w, h); glClearColor(c.x, c.y, c.z, 1.0); glClear(GL_COLOR_BUFFER_BIT); } }
    pub fn draw_ui(&mut self, w: i32, h: i32, v: &[UiV], cut: &[(usize, Option<[f32; 4]>)]) {
        if v.is_empty() { return; }
        unsafe {
            glBindFramebuffer(GL_FRAMEBUFFER, self.screen_fbo); glViewport(0, 0, w, h);
            glDisable(GL_DEPTH_TEST); glDisable(GL_CULL_FACE); glEnable(GL_BLEND); glBlendFuncSeparate(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA, GL_ONE, GL_ONE);
            self.ui.on(); glUniform2f(self.ui.u["u_res"], w as f32, h as f32); self.ui.i("u_font", 0);
            glActiveTexture(GL_TEXTURE0); glBindTexture(GL_TEXTURE_2D, self.font);
            glBindVertexArray(self.ui_vao); glBindBuffer(GL_ARRAY_BUFFER, self.ui_vbo);
            glBufferData(GL_ARRAY_BUFFER, (v.len() * 36) as _, v.as_ptr() as *const _, GL_STREAM_DRAW);
            for (i, (a, r)) in cut.iter().enumerate() { let e = cut.get(i + 1).map(|c| c.0).unwrap_or(v.len()); if e <= *a { continue; }
                if let Some(r) = r { let (x0, y0, x1, y1) = (r[0].floor(), r[1].floor(), r[2].ceil(), r[3].ceil()); if x1 <= x0 || y1 <= y0 { continue; } glEnable(GL_SCISSOR_TEST); glScissor(x0 as i32, h - y1 as i32, (x1 - x0) as i32, (y1 - y0) as i32); } else { glDisable(GL_SCISSOR_TEST); }
                glDrawArrays(GL_TRIANGLES, *a as i32, (e - a) as i32); }
            glDisable(GL_SCISSOR_TEST); glDisable(GL_BLEND); glBindVertexArray(0);
        }
    }
    pub fn shot(&self, w: i32, h: i32) -> Vec<u8> { let mut d = vec![0u8; (w * h * 4) as usize]; unsafe { glBindFramebuffer(GL_FRAMEBUFFER, self.screen_fbo); glReadPixels(0, 0, w, h, GL_RGBA, GL_UNSIGNED_BYTE, d.as_mut_ptr() as *mut _); } let r = (w * 4) as usize; d.chunks(r).rev().flatten().copied().collect() }
}
#[repr(C)]
#[derive(Clone, Copy, bytemuck::Pod, bytemuck::Zeroable)]
pub struct UiV { pub p: [f32; 2], pub uv: [f32; 2], pub c: [u8; 4], pub r: [f32; 4] }
