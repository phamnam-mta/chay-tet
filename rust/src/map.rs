//! Bản đồ Hà Nội thu gọn, đọc từ data/city.json (xuất từ bản Godot, cùng tên phố và vị trí).
use glam::*;
use serde_json::Value;
use std::collections::HashMap;

pub const MAIN: usize = 0;
pub const STREET: usize = 1;
pub const ALLEY: usize = 2;
pub const BRIDGE: usize = 3;
pub const WIDTH: [f32; 4] = [14.0, 9.0, 4.6, 12.0];
pub const WALK: [f32; 4] = [3.5, 2.6, 0.6, 1.2];

#[derive(Clone, Debug)]
pub struct Edge { pub a: usize, pub b: usize, pub kind: usize, pub name: String, pub oneway: i32, pub hidden: bool, pub grade: i32, pub len: f32, pub dir: Vec3, pub right: Vec3 }
#[derive(Clone, Debug)]
pub struct Mark { pub id: String, pub name: String, pub kind: String, pub pos: Vec3, pub curb: Vec3, pub road: Vec3, pub edge: usize, pub o: Vec3, pub x: Vec3, pub z: Vec3 }
pub struct District { pub id: String, pub name: String, pub r: [f32; 4] }
#[derive(Clone, Copy, Debug)]
pub struct Near { pub e: usize, pub t: f32, pub point: Vec3, pub dist: f32, pub lat: f32 }

pub struct Map {
    pub nodes: Vec<Vec3>, pub edges: Vec<Edge>, pub adj: Vec<Vec<usize>>, pub marks: Vec<Mark>, pub reserved: Vec<[f32; 4]>, pub districts: Vec<District>,
    pub river: Vec<Vec2>, pub river_w: f32, pub lakes: Vec<(Vec2, Vec2)>,
    pub potholes: Vec<Vec3>, pub covers: Vec<Vec3>, pub patches: Vec<(Vec3, Vec3, f32, f32)>, pub lights: Vec<usize>, pub signs: Vec<String>,
    grid: HashMap<(i32, i32), Vec<usize>>, bumps: HashMap<(i32, i32), Vec<(Vec3, f32)>>,
    /// trạm xăng: đoạn đường, bên, khoảng cách từ đầu đoạn
    pub pumps: Vec<Pump>,
}
#[derive(Clone, Copy, Debug)]
pub struct Pump { pub e: usize, pub side: f32, pub s: f32, pub pos: Vec3, pub out: Vec3 }
const CELL: f32 = 60.0;

fn f(v: &Value) -> f32 { v.as_f64().unwrap_or(0.0) as f32 }
fn p3(v: &Value) -> Vec3 { vec3(f(&v[0]), f(&v[1]), f(&v[2])) }

impl Map {
    pub fn load(s: &str) -> Map {
        let j: Value = serde_json::from_str(s).expect("city.json");
        let arr = |k: &str| j[k].as_array().unwrap();
        let nodes: Vec<Vec3> = arr("nodes").iter().map(|n| vec3(f(&n[0]), 0.0, f(&n[1]))).collect();
        let edges: Vec<Edge> = arr("edges").iter().map(|e| {
            let (a, b) = (e["a"].as_u64().unwrap() as usize, e["b"].as_u64().unwrap() as usize);
            let d = nodes[b] - nodes[a];
            let dir = d.normalize();
            Edge { a, b, kind: e["k"].as_u64().unwrap() as usize, name: e["n"].as_str().unwrap().into(), oneway: e["ow"].as_i64().unwrap() as i32, hidden: e["h"].as_bool().unwrap(), grade: e["g"].as_i64().unwrap() as i32, len: d.length(), dir, right: dir.cross(Vec3::Y) }
        }).collect();
        let mut adj = vec![vec![]; nodes.len()];
        let mut grid: HashMap<(i32, i32), Vec<usize>> = HashMap::new();
        for (i, e) in edges.iter().enumerate() {
            adj[e.a].push(i); adj[e.b].push(i);
            let n = (e.len / 30.0).ceil() as i32 + 1;
            for k in 0..=n {
                let p = nodes[e.a].lerp(nodes[e.b], k as f32 / n as f32);
                let (x, z) = ((p.x / CELL).floor() as i32, (p.z / CELL).floor() as i32);
                for dx in -1..=1 { for dz in -1..=1 { let g = grid.entry((x + dx, z + dz)).or_default(); if !g.contains(&i) { g.push(i); } } }
            }
        }
        let marks = j["lm"].as_object().unwrap().iter().map(|(id, l)| Mark { id: id.clone(), name: l["name"].as_str().unwrap().into(), kind: l["kind"].as_str().unwrap().into(), pos: vec3(f(&l["pos"][0]), 0.0, f(&l["pos"][1])), curb: p3(&l["curb"]), road: p3(&l["road"]), edge: l["edge"].as_i64().unwrap().max(0) as usize, o: p3(&l["o"]), x: p3(&l["x"]), z: p3(&l["z"]) }).collect();
        let r4 = |v: &Value| [f(&v[0]), f(&v[1]), f(&v[2]), f(&v[3])];
        let potholes: Vec<Vec3> = arr("potholes").iter().map(p3).collect();
        let covers: Vec<Vec3> = arr("covers").iter().map(p3).collect();
        let mut bumps: HashMap<(i32, i32), Vec<(Vec3, f32)>> = HashMap::new();
        for (l, s) in [(&potholes, 1.0), (&covers, 0.35)] { for p in l { for dx in [-1.0, 1.0] { for dz in [-1.0, 1.0] {
            let v = bumps.entry((((p.x + dx) / 8.0).floor() as i32, ((p.z + dz) / 8.0).floor() as i32)).or_default();
            if !v.iter().any(|q| q.0 == *p) { v.push((*p, s)); }
        } } } }
        let mut m = Map {
            marks, reserved: arr("reserved").iter().map(r4).collect(),
            districts: arr("districts").iter().map(|d| District { id: d["id"].as_str().unwrap().into(), name: d["name"].as_str().unwrap().into(), r: r4(&d["r"]) }).collect(),
            river: arr("river").iter().map(|r| vec2(f(&r[0]), f(&r[1]))).collect(), river_w: f(&j["river_w"]),
            lakes: arr("lakes").iter().map(|l| (vec2(f(&l["c"][0]), f(&l["c"][1])), vec2(f(&l["r"][0]), f(&l["r"][1])))).collect(),
            patches: arr("patches").iter().map(|p| (p3(&p[0]), p3(&p[1]), f(&p[2]), f(&p[3]))).collect(),
            lights: thin(arr("lights").iter().map(|n| n.as_u64().unwrap() as usize).collect(), &edges),
            signs: arr("signs").iter().map(|n| n.as_str().unwrap().into()).collect(),
            nodes, edges, adj, potholes, covers, grid, bumps, pumps: vec![],
        };
        m.place_pumps();
        m
    }
    /// Rải trạm xăng: phố đủ rộng, không trùng công trình, cách nhau ít nhất 330 m
    fn place_pumps(&mut self) {
        let mut out: Vec<Pump> = vec![];
        for (i, e) in self.edges.iter().enumerate() {
            if e.kind > STREET || e.len < 95.0 { continue; }
            for side in [1.0f32, -1.0] {
                let s = e.len * 0.5;
                let o = e.right * side;
                let front = self.nodes[e.a] + e.dir * s + o * (WIDTH[e.kind] * 0.5 + WALK[e.kind]);
                let c = front + o * 8.0;
                if out.iter().any(|p| p.pos.distance(front) < 330.0) { continue; }
                let mut ok = true;
                for a in [-11.0, -5.0, 0.0, 5.0, 11.0] { for b in [-6.5, 0.0, 9.0] { let q = c + e.dir * a + o * b; if self.drivable(q, 0.0) || self.water(vec2(q.x, q.z), 6.0) || self.in_reserved(q) { ok = false; } } }
                if ok { out.push(Pump { e: i, side, s, pos: front, out: o }); }
            }
        }
        self.pumps = out;
    }
    pub fn in_reserved(&self, p: Vec3) -> bool { self.reserved.iter().any(|r| p.x > r[0] && p.z > r[1] && p.x < r[0] + r[2] && p.z < r[1] + r[3]) }
    pub fn river_dist(&self, p: Vec2) -> f32 { self.river.windows(2).map(|w| { let ab = w[1] - w[0]; let t = ((p - w[0]).dot(ab) / ab.length_squared()).clamp(0.0, 1.0); p.distance(w[0] + ab * t) }).fold(1e9, f32::min) }
    pub fn water(&self, p: Vec2, m: f32) -> bool { self.river_dist(p) < self.river_w * 0.5 + m || self.lakes.iter().any(|(c, r)| ((p - *c) / (*r + Vec2::splat(m))).length() < 1.0) }
    pub fn district(&self, p: Vec3) -> &District { let d = self.districts.iter().find(|d| p.x >= d.r[0] && p.z >= d.r[1] && p.x < d.r[0] + d.r[2] && p.z < d.r[1] + d.r[3]); d.unwrap_or(&self.districts[3]) }
    pub fn near_edges(&self, p: Vec3) -> &[usize] { self.grid.get(&((p.x / CELL).floor() as i32, (p.z / CELL).floor() as i32)).map(|v| &v[..]).unwrap_or(&[]) }
    pub fn project(&self, p: Vec3, e: usize) -> Near {
        let d = &self.edges[e];
        let a = self.nodes[d.a];
        let ap = vec3(p.x - a.x, 0.0, p.z - a.z);
        let t = (ap.dot(d.dir) / d.len).clamp(0.0, 1.0);
        let q = a + d.dir * (t * d.len);
        let o = vec3(p.x - q.x, 0.0, p.z - q.z);
        Near { e, t, point: q, dist: o.length(), lat: o.dot(d.right) }
    }
    pub fn nearest(&self, p: Vec3, hidden: bool) -> Option<Near> {
        self.near_edges(p).iter().filter(|e| hidden || !self.edges[**e].hidden).map(|e| self.project(p, *e)).min_by(|a, b| a.dist.total_cmp(&b.dist))
    }
    pub fn half(&self, e: usize) -> f32 { let k = self.edges[e].kind; WIDTH[k] * 0.5 + WALK[k] }
    pub fn drivable(&self, p: Vec3, r: f32) -> bool { if self.pumps.iter().any(|q| { let d = p - q.pos; let o = d.dot(q.out); o > -1.0 && o < 12.4 - r && d.dot(q.out.cross(Vec3::Y)).abs() < 10.4 - r }) { return true; } self.near_edges(p).iter().any(|e| self.project(p, *e).dist < self.half(*e) - r) }
    /// còn cách mép nhà bao xa (âm: đã lấn vào nhà)
    pub fn room(&self, p: Vec3) -> f32 { if self.drivable(p, 0.42) && !self.near_edges(p).iter().any(|e| self.project(p, *e).dist < self.half(*e) - 0.42) { return 0.42; } self.near_edges(p).iter().map(|e| self.half(*e) - self.project(p, *e).dist).fold(-9.0, f32::max) }
    pub fn on_walk(&self, p: Vec3) -> bool {
        let mut up = false;
        for e in self.near_edges(p) {
            let k = self.edges[*e].kind;
            let q = self.project(p, *e);
            if q.dist <= WIDTH[k] * 0.5 { return false; }
            if k == ALLEY || k == BRIDGE || q.dist > self.half(*e) { continue; }
            if q.t.min(1.0 - q.t) * self.edges[*e].len > self.half(*e) { up = true; }
        }
        up
    }
    pub fn bumps(&self, p: Vec3) -> &[(Vec3, f32)] { self.bumps.get(&((p.x / 8.0).floor() as i32, (p.z / 8.0).floor() as i32)).map(|v| &v[..]).unwrap_or(&[]) }
    pub fn other(&self, e: usize, n: usize) -> usize { if self.edges[e].a == n { self.edges[e].b } else { self.edges[e].a } }
    pub fn can_go(&self, e: usize, from: usize) -> bool { let d = &self.edges[e]; d.oneway == 0 || (d.oneway > 0) == (d.a == from) }
    pub fn node_r(&self, n: usize) -> f32 { self.adj[n].iter().map(|e| WIDTH[self.edges[*e].kind] * 0.5).fold(2.3, f32::max) }
    pub fn nearest_node(&self, p: Vec3) -> usize { (0..self.nodes.len()).filter(|n| !self.adj[*n].is_empty()).min_by(|a, b| self.nodes[*a].distance_squared(p).total_cmp(&self.nodes[*b].distance_squared(p))).unwrap() }
    /// đường ngắn nhất qua các nút (A*), tôn trọng một chiều, không đi ngõ ẩn
    pub fn path(&self, from: usize, to: usize) -> Vec<usize> {
        let n = self.nodes.len();
        let mut g = vec![f32::MAX; n];
        let mut came = vec![usize::MAX; n];
        let mut open: Vec<usize> = vec![from];
        g[from] = 0.0;
        while !open.is_empty() {
            let k = (0..open.len()).min_by(|a, b| (g[open[*a]] + self.nodes[open[*a]].distance(self.nodes[to])).total_cmp(&(g[open[*b]] + self.nodes[open[*b]].distance(self.nodes[to])))).unwrap();
            let c = open.swap_remove(k);
            if c == to { let mut p = vec![c]; let mut c = c; while came[c] != usize::MAX { c = came[c]; p.push(c); } p.reverse(); return p; }
            for e in &self.adj[c] {
                if self.edges[*e].hidden || !self.can_go(*e, c) { continue; }
                let o = self.other(*e, c);
                let q = g[c] + self.edges[*e].len;
                if q < g[o] { g[o] = q; came[o] = c; if !open.contains(&o) { open.push(o); } }
            }
        }
        vec![]
    }
    pub fn len_of(&self, p: &[usize]) -> f32 { p.windows(2).map(|w| self.nodes[w[0]].distance(self.nodes[w[1]])).sum() }
}

/// thưa bớt đèn: hai ngã tư kề nhau thì chỉ một nơi có đèn, đi vài khối nhà mới gặp một lần
fn thin(all: Vec<usize>, edges: &[Edge]) -> Vec<usize> {
    let mut o: Vec<usize> = vec![];
    for n in all { if !edges.iter().any(|e| e.a == n && o.contains(&e.b) || e.b == n && o.contains(&e.a)) { o.push(n); } }
    o
}
