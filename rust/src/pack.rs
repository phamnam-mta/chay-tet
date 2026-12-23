//! Gói kết quả dựng phố thành byte để luồng phụ của trình duyệt gửi về.
#![allow(dead_code)]
use crate::city::*;
use crate::kit::*;
use glam::*;

fn u(o: &mut Vec<u8>, v: usize) { o.extend((v as u32).to_le_bytes()); }
fn f(o: &mut Vec<u8>, v: &[f32]) { for x in v { o.extend(x.to_le_bytes()); } }
fn mesh(o: &mut Vec<u8>, m: &Mesh) { u(o, m.v.len()); u(o, m.i.len()); o.extend(bytemuck::cast_slice::<V, u8>(&m.v)); o.extend(bytemuck::cast_slice::<u32, u8>(&m.i)); }
pub fn write(b: &Built) -> Vec<u8> {
    let mut o = vec![];
    u(&mut o, b.cells.len());
    for c in &b.cells {
        f(&mut o, &[c.c.x, c.c.y, c.c.z, c.r]);
        for m in [&c.near, &c.det, &c.far, &c.tiny, &c.leaf] { mesh(&mut o, m); }
        u(&mut o, c.props.len());
        for p in &c.props { u(&mut o, p.model.len()); o.extend(p.model.as_bytes()); f(&mut o, &p.xf.to_cols_array()); f(&mut o, &[p.tint.x, p.tint.y, p.tint.z, p.r, p.far]); }
    }
    u(&mut o, b.lights.len()); for l in &b.lights { f(&mut o, &[l.p.x, l.p.y, l.p.z, l.n.x, l.n.y, l.n.z, l.c.x, l.c.y, l.c.z]); }
    for l in [&b.lanterns, &b.stalls] { u(&mut o, l.len()); for p in l { f(&mut o, &p.to_array()); } }
    u(&mut o, b.solids.len()); for (p, r) in &b.solids { f(&mut o, &[p.x, p.y, p.z, *r]); }
    o
}
fn col<T: bytemuck::Pod>(b: &[u8]) -> Vec<T> { let mut v = vec![T::zeroed(); b.len() / std::mem::size_of::<T>()]; bytemuck::cast_slice_mut::<T, u8>(&mut v).copy_from_slice(b); v }
struct R<'a>(&'a [u8], usize);
impl R<'_> {
    fn u(&mut self) -> usize { let v = u32::from_le_bytes(self.0[self.1..self.1 + 4].try_into().unwrap()); self.1 += 4; v as usize }
    fn f<const N: usize>(&mut self) -> [f32; N] { std::array::from_fn(|_| f32::from_bits(self.u() as u32)) }
    fn v(&mut self) -> Vec3 { self.f::<3>().into() }
    fn b(&mut self, n: usize) -> &[u8] { self.1 += n; &self.0[self.1 - n..self.1] }
    fn mesh(&mut self) -> Mesh { let (a, b) = (self.u(), self.u()); Mesh { v: col::<V>(self.b(a * std::mem::size_of::<V>())), i: col::<u32>(self.b(b * 4)) } }
}
pub fn read(b: &[u8]) -> Built {
    let mut r = R(b, 0);
    let mut o = Built::default();
    for _ in 0..r.u() {
        let c = r.v(); let rad = r.f::<1>()[0];
        let (near, det, far, tiny, leaf) = (r.mesh(), r.mesh(), r.mesh(), r.mesh(), r.mesh());
        let n = r.u();
        let props = (0..n).map(|_| { let l = r.u(); let model = String::from_utf8_lossy(r.b(l)).into_owned(); let xf = Affine3A::from_cols_array(&r.f::<12>()); let tint = r.v(); let [a, b] = r.f::<2>(); Prop { model, xf, tint, r: a, far: b } }).collect();
        o.cells.push(Cell { c, r: rad, near, det, far, tiny, leaf, props });
    }
    for _ in 0..r.u() { o.lights.push(Light { p: r.v(), n: r.v(), c: r.v() }); }
    for _ in 0..r.u() { let v = r.v(); o.lanterns.push(v); }
    for _ in 0..r.u() { let v = r.v(); o.stalls.push(v); }
    for _ in 0..r.u() { let v = r.v(); let q = r.f::<1>()[0]; o.solids.push((v, q)); }
    o
}
#[cfg(target_arch = "wasm32")]
pub mod web {
    use crate::{map::Map, world::*};
    use std::cell::RefCell;
    thread_local! { static M: RefCell<Option<Map>> = RefCell::new(None); static O: RefCell<Vec<u8>> = RefCell::new(vec![]); }
    #[link(wasm_import_module = "env")]
    extern "C" { pub fn ct_post(k: i32, a: i32, b: i32); fn ct_poll() -> i32; fn ct_take(p: *mut u8); }
    /// phía luồng phụ: dựng một phần rồi để lại trong O
    #[no_mangle] pub extern "C" fn w_build(k: i32, a: i32, b: i32) -> i32 {
        M.with(|m| { let mut m = m.borrow_mut(); let m = m.get_or_insert_with(|| Map::load(include_str!("../data/city.json")));
            let j = match k { 0 => Job::Edge(a as usize), 1 => Job::Node(a as usize), _ => Job::Fill(a, b) };
            let d = super::write(&run(m, j)); O.with(|o| { *o.borrow_mut() = d; o.borrow().len() as i32 }) })
    }
    #[no_mangle] pub extern "C" fn w_ptr() -> *const u8 { O.with(|o| o.borrow().as_ptr()) }
    pub fn poll() -> Option<Vec<u8>> { unsafe { let n = ct_poll(); if n <= 0 { return None; } let mut v = vec![0u8; n as usize]; ct_take(v.as_mut_ptr()); Some(v) } }
}
