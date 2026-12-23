//! Nạp dần phố xá quanh người chơi: dựng ở luồng phụ, đưa lên card từng ít một.
use crate::city::{self, Built, Cell, Light};
use crate::gfx::*;
use crate::kit::*;
use crate::map::*;
use glam::*;
use std::collections::{HashMap, HashSet};
use std::sync::Arc;

#[derive(Clone, Copy, PartialEq, Eq, Hash, Debug)]
pub enum Job { Edge(usize), Node(usize), Fill(i32, i32) }
pub struct GCell { pub c: Vec3, pub r: f32, near: GMesh, det: GMesh, far: GMesh, tiny: GMesh, leaf: GMesh, props: Vec<(u32, Inst, Vec3, f32, f32)> }
#[derive(Default)]
pub struct Area { cells: Vec<GCell>, pub lights: Vec<Light>, pub lanterns: Vec<Vec3>, pub stalls: Vec<Vec3>, pub solids: Vec<(Vec3, f32)>, wait: Vec<Cell> }
pub struct World {
    pub map: Arc<Map>, pub areas: HashMap<Job, Area>, asked: HashSet<Job>, pub todo: usize,
    tx: std::sync::mpsc::Sender<(Job, Built)>, rx: std::sync::mpsc::Receiver<(Job, Built)>,
    #[cfg(not(target_arch = "wasm32"))] work: Arc<(std::sync::Mutex<Vec<Job>>, std::sync::Condvar)>,
    pub near_lights: Vec<Light>, nl_at: Vec3, marks: Vec<(Vec3, GMesh, GMesh, GMesh)>, water: GMesh, pub solids: Vec<(Vec3, f32)>,
}
pub fn run(m: &Map, j: Job) -> Built {
    match j {
        Job::Edge(e) => city::build(m, e),
        Job::Node(n) => { let mut near = m.node_mesh(n); city::shade(&mut near, &[], &m.node_lights(n), &mut Default::default()); for v in &mut near.v { v.col[3] = 225; } let c = m.nodes[n]; Built { cells: vec![Cell { c, r: 26.0, near, ..Default::default() }], ..Default::default() } }
        Job::Fill(i, j) => { let near = city::fill(m, i, j); Built { cells: vec![Cell { c: vec3(-840.0 + (i as f32 + 0.5) * 140.0, 8.0, -1400.0 + (j as f32 + 0.5) * 140.0), r: 105.0, near, ..Default::default() }], ..Default::default() } }
    }
}
impl World {
    pub fn new(map: Arc<Map>, g: &Gfx, models: &HashMap<String, Mesh>) -> World {
        let (tx, rx) = std::sync::mpsc::channel();
        #[cfg(not(target_arch = "wasm32"))]
        let work = {
            let w: Arc<(std::sync::Mutex<Vec<Job>>, std::sync::Condvar)> = Default::default();
            let n = std::thread::available_parallelism().map(|n| n.get()).unwrap_or(2).saturating_sub(2).clamp(1, 4);
            for _ in 0..n { let (w, m, tx) = (w.clone(), map.clone(), tx.clone());
                std::thread::spawn(move || loop { let j = { let mut q = w.0.lock().unwrap(); while q.is_empty() { q = w.1.wait(q).unwrap(); } q.pop().unwrap() }; if tx.send((j, run(&m, j))).is_err() { return; } }); }
            w
        };
        let sky = |m: &mut Mesh, base: f32| for v in &mut m.v { v.col[3] = b8((base + v.pos[1] * 0.10).min(0.97)); };
        let marks = map.marks.iter().filter_map(|l| {
            let mut a = models.get(&format!("moc_{}", l.id))?.clone();
            let mut b = models.get(&format!("moc_{}_bien", l.id)).cloned().unwrap_or_default();
            sky(&mut a, 0.62); sky(&mut b, 0.7);
            for v in &mut b.v { v.lit[3] = 220; }
            Some((l.o, g.mesh(&a), g.mesh(&b), GMesh::default()))
        }).collect::<Vec<_>>();
        let mut marks = marks;
        if let Some(c) = models.get("cau") { let mut c = c.clone(); sky(&mut c, 0.7); marks.push((vec3(1e9, 0.0, 0.0), g.mesh(&c), GMesh::default(), GMesh::default())); }
        let mut k = Kit::new(); k.mat(kind::WATER, 0, 1.0); let q = 2600.0f32; let y = -1.15; k.quad(vec3(-q, y, q), vec3(q, y, q), vec3(q, y, -q), vec3(-q, y, -q), hex(0x5d6a58));
        World { map, areas: HashMap::new(), asked: HashSet::new(), todo: 0, tx, rx, #[cfg(not(target_arch = "wasm32"))] work, near_lights: vec![], nl_at: Vec3::splat(1e9), marks, water: g.mesh(&k.m), solids: vec![] }
    }
    fn dist(&self, j: &Job, p: Vec3) -> f32 {
        match j { Job::Edge(e) => self.map.project(p, *e).dist, Job::Node(n) => self.map.nodes[*n].distance(p), Job::Fill(i, j) => { let c = vec3(-840.0 + (*i as f32 + 0.5) * 140.0, 0.0, -1400.0 + (*j as f32 + 0.5) * 140.0); let d = (c - p).abs(); (d.x - 70.0).max(d.z - 70.0).max(0.0) } }
    }
    /// chọn phần cần dựng, nhận phần đã xong. `all`: chờ xong hết (lúc tải đầu)
    pub fn stream(&mut self, g: &mut Gfx, p: Vec3, look: Vec3, reach: f32, budget: usize, md: &Models) {
        let c = p + look * 40.0;
        let mut want: Vec<(f32, Job)> = vec![];
        for e in 0..self.map.edges.len() { let j = Job::Edge(e); let d = self.dist(&j, c); if d < reach { want.push((d, j)); } }
        for n in 0..self.map.nodes.len() { let j = Job::Node(n); let d = self.dist(&j, c); if d < reach { want.push((d - 5.0, j)); } }
        for i in -1..17 { for k in -1..17 { let j = Job::Fill(i, k); let d = self.dist(&j, c); if d < reach { want.push((d + 30.0, j)); } } }
        want.retain(|w| !self.areas.contains_key(&w.1) && !self.asked.contains(&w.1));
        want.sort_by(|a, b| a.0.total_cmp(&b.0));
        self.todo = want.len() + self.asked.len() + self.areas.values().filter(|a| !a.wait.is_empty()).count();
        #[cfg(not(target_arch = "wasm32"))]
        { // chỉ giao một ít việc để thứ tự gần xa luôn đúng
            let mut q = self.work.0.lock().unwrap();
            if q.len() < 3 { for (_, j) in want.iter().take(6) { self.asked.insert(*j); q.insert(0, *j); } self.work.1.notify_all(); }
        }
        #[cfg(target_arch = "wasm32")]
        {
            let busy = self.asked.len();
            for (_, j) in want.iter().take(4usize.saturating_sub(busy)) { self.asked.insert(*j); let (k, a, b) = match j { Job::Edge(e) => (0, *e as i32, 0), Job::Node(n) => (1, *n as i32, 0), Job::Fill(a, b) => (2, *a, *b) }; unsafe { crate::pack::web::ct_post(k, a, b); } }
            // mỗi lần nhận một phần để khung hình không khựng
            if let Some(d) = crate::pack::web::poll() { let g = |i: usize| i32::from_le_bytes(d[i..i + 4].try_into().unwrap()); let j = match g(0) { 0 => Job::Edge(g(4) as usize), 1 => Job::Node(g(4) as usize), _ => Job::Fill(g(4), g(8)) }; let _ = self.tx.send((j, crate::pack::read(&d[12..]))); }
        }
        while let Ok((j, b)) = self.rx.try_recv() {
            self.asked.remove(&j);
            self.areas.insert(j, Area { cells: vec![], lights: b.lights, lanterns: b.lanterns, stalls: b.stalls, solids: b.solids, wait: b.cells });
            self.nl_at = Vec3::splat(1e9);
        }
        let mut left = budget;
        let mut fresh = false;
        for a in self.areas.values_mut() {
            while left > 0 { let Some(c) = a.wait.pop() else { break }; left -= 1;
                let ls = &a.lights;
                let props = c.props.iter().filter(|q| md.ids.contains_key(&q.model)).map(|q| { let o = Vec3::from(q.xf.translation); (md.id(&q.model), Inst::new(&q.xf, q.tint, 0.0, light_at(ls, o + Vec3::Y * 0.5)), o, q.r, q.far) }).collect();
                if c.c.distance(p) < 140.0 { fresh = true; }
                a.cells.push(GCell { c: c.c, r: c.r, near: g.mesh(&c.near), det: g.mesh(&c.det), far: g.mesh(&c.far), tiny: g.mesh(&c.tiny), leaf: g.mesh(&c.leaf), props }); }
        }
        if fresh { g.sun_dirty = true; }
        let drop: Vec<Job> = self.areas.keys().filter(|j| self.dist(j, p) > reach + 90.0).copied().collect();
        for j in drop { if let Some(a) = self.areas.remove(&j) { for c in a.cells { g.free(&c.near); g.free(&c.det); g.free(&c.far); g.free(&c.tiny); g.free(&c.leaf); } } }
        if self.nl_at.distance(p) > 12.0 { self.nl_at = p; self.near_lights = self.areas.values().flat_map(|a| a.lights.iter()).filter(|l| l.p.distance_squared(p) < 130.0 * 130.0).copied().collect(); self.solids = self.areas.values().flat_map(|a| a.solids.iter()).filter(|s| s.0.distance_squared(p) < 1600.0).copied().collect(); }
    }
    pub fn light(&self, p: Vec3) -> Vec3 { light_at(&self.near_lights, p) }
    /// gom lưới tĩnh thấy được
    pub fn collect<'a>(&'a self, cam: Vec3, planes: &[Vec4; 5], q: &Quality, st: &mut Vec<&'a GMesh>, leaves: &mut Vec<&'a GMesh>, b: &mut Batch) {
        let seen = |c: Vec3, r: f32| planes.iter().all(|p| p.xyz().dot(c) + p.w > -r);
        let mut order: Vec<(f32, &GCell, bool)> = vec![];
        for (j, a) in &self.areas { for c in &a.cells { if !seen(c.c, c.r) { continue; } order.push((c.c.distance(cam), c, matches!(j, Job::Edge(_)))); } }
        order.sort_by(|a, b| a.0.total_cmp(&b.0));
        for (d, c, edge) in order {
            if !edge { if d - c.r < q.far { st.push(&c.near); } continue; }
            if d - 20.0 < q.near { st.push(&c.near); if d - 20.0 < q.near * 0.42 { st.push(&c.det); } } else if d < q.near * 1.9 { st.push(&c.far); } else { st.push(&c.tiny); }
            if d < q.near * 1.9 { leaves.push(&c.leaf); }
            if d < 110.0 { for (m, i, p, r, far) in &c.props { let l = p.distance(cam); if l < far * (q.near / 75.0).max(0.6) && seen(*p, *r + 1.0) { b.add(*m, l, *i); } } }
        }
        for (p, a, s, _) in &self.marks { if p.x > 1e8 || p.distance(cam) < q.far + 60.0 && seen(*p + Vec3::Y * 15.0, 90.0) { st.push(a); st.push(s); } }
        st.push(&self.water);
    }
    /// vật đổ bóng nắng
    pub fn casters(&self, c: Vec3, f: &mut dyn FnMut(&GMesh)) {
        for a in self.areas.values() { for q in &a.cells { if q.c.distance(c) < 150.0 { let d = q.c.distance(c); if q.tiny.n > 0 && d > 60.0 { f(&q.tiny); } else { f(if q.far.n > 0 { &q.far } else { &q.near }); f(&q.leaf); } } } }
        for (p, a, ..) in &self.marks { if p.x > 1e8 || p.distance(c) < 170.0 { f(a); } }
    }
    pub fn glows(&self, cam: Vec3, night: f32, out: &mut Vec<Glow>) {
        if night < 0.1 { return; }
        for a in self.areas.values() {
            for l in &a.lights { if l.c.x < 14.0 { continue; } let d = l.p.distance(cam); if d < 260.0 { out.push(Glow { p: l.p, r: 1.9, c: vec4(1.0, 0.70, 0.40, 0.75 * night) }); } }
            for l in &a.lanterns { if l.distance(cam) < 110.0 { out.push(Glow { p: *l, r: 1.15, c: vec4(1.0, 0.30, 0.12, 0.42 * night) }); } }
        }
    }
}
pub fn light_at(ls: &[Light], p: Vec3) -> Vec3 {
    let mut e = Vec3::ZERO;
    for l in ls { let d = l.p - p; let r2 = d.length_squared(); if r2 > 400.0 { continue; } let mut f = 0.55; if l.n != Vec3::ZERO { f *= (-l.n.dot(d / r2.sqrt()) * 1.1 + 0.15).clamp(0.0, 1.0); } e += l.c * f / (r2 + 0.6); }
    e.min(Vec3::splat(2.2))
}
