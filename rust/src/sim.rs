//! Luật chuyển động: xe của mình (bốc đầu, vọt ga, xăng, ngã), xe cộ, người đi bộ, đèn giao thông.
use crate::kit::Rng;
use crate::map::*;
use glam::*;

pub const TANK: f32 = 4.0;            // lít
pub const PRICE: f32 = 21450.0;
pub const BOTTLE: i64 = 30000;       // chai xăng một lít bán ven đường
/// Lít mỗi giây. Đi thường 100 m hết chừng 330 đồng, vọt ga hết chừng 520: một bình được khoảng 13 cuốc, vọt ga suốt thì 8.
pub fn burn(v: f32, thr: f32, boost: bool) -> f32 { 0.0002 + v * (0.00006 + thr * 0.00008 * if boost { 2.2 } else { 1.0 }) }
pub const TOP: f32 = 17.5;            // 63 km/h ga thường
pub const TOP_MAX: f32 = 32.0;        // 115 km/h hết ga
#[derive(Default, Clone, Copy)]
pub struct Input { pub gas: f32, pub brake: f32, pub steer: f32, pub boost: bool, pub wheelie: bool, pub hand: bool }
#[derive(Clone, Debug)]
pub enum Ev { Bump(f32), Scrape(f32), Crash(f32), Hit(usize, f32), Dodge(usize), Person(usize, f32), Cover, Wheelie(f32, f32), Dry, LowFuel, Flip, Horn(usize) }

pub struct Bike {
    pub pos: Vec3, pub yaw: f32, pub v: f32, pub steer: f32, pub lean: f32, pub y: f32, pub vy: f32,
    pub pitch: f32, pub pv: f32, pub wh_t: f32, pub wh_d: f32, pub roll: f32, pub thr: f32, pub dip: f32,
    pub thrift: f32, pub fuel: f32, pub dry: bool, pub down: f32, pub slide: Vec3, pub spin: f32, pub thrown: Vec3, pub step: f32, pub rider: bool, pub load: f32,
    warned: bool, cd: f32, pub skid: f32, pub ev: Vec<Ev>, pub odo: f32,
    /// do kịch bản đặt: xe hỏng thì yếu, mệt thì chao tay, sát khách thì tự hãm, vừa va chạm thì đứng lại
    pub weak: f32, pub wobble: f32, pub near: bool, pub hold: bool,
}
impl Bike {
    pub fn new(pos: Vec3, yaw: f32) -> Bike { Bike { pos, yaw, v: 0.0, steer: 0.0, lean: 0.0, y: 0.0, vy: 0.0, pitch: 0.0, pv: 0.0, wh_t: 0.0, wh_d: 0.0, roll: 0.0, thr: 0.0, dip: 0.0, thrift: 1.0, fuel: 2.6, dry: false, down: 0.0, slide: Vec3::ZERO, spin: 0.0, thrown: Vec3::ZERO, step: 0.0, rider: true, load: 0.0, warned: false, cd: 0.0, skid: 0.0, ev: vec![], odo: 0.0, weak: 1.0, wobble: 0.0, near: false, hold: false } }
    pub fn fwd(&self) -> Vec3 { vec3(self.yaw.sin(), 0.0, self.yaw.cos()) }
    pub fn fall(&mut self, hard: f32) {
        if self.down > 0.0 { return; }
        self.down = 2.6; self.slide = self.fwd() * self.v * 0.55; self.thrown = self.fwd() * self.v * 0.8 + Vec3::Y * (1.5 + hard * 0.12);
        self.spin = if self.steer >= 0.0 { 1.0 } else { -1.0 }; self.v = 0.0; self.pitch = 0.0; self.pv = 0.0; self.wh_t = 0.0; self.wh_d = 0.0;
        self.ev.push(Ev::Crash(hard));
    }
    pub fn tick(&mut self, m: &Map, mut i: Input, solids: &[(Vec3, f32)], dt: f32) {
        if self.hold { i = Input { brake: if self.v > 0.2 { 1.0 } else { 0.0 }, ..Default::default() }; }
        if self.wobble > 0.0 { i.steer += (self.odo * 0.35).sin() * self.wobble * 0.12; }
        self.cd = (self.cd - dt).max(0.0); self.skid = (self.skid - dt * 3.0).max(0.0);
        let ground = if m.on_walk(self.pos) { 0.15 } else { 0.0 };
        if self.down > 0.0 { // đang ngã: xe trượt, người lăn rồi dậy
            self.down -= dt;
            let n = self.pos + self.slide * dt;
            if m.drivable(n, 0.4) { self.pos = n; self.yaw += self.spin * self.slide.length() * 0.25 * dt; }
            self.slide *= (-2.2 * dt).exp();
            self.roll += (self.spin * 1.35 - self.roll) * (1.0 - (-9.0 * dt).exp());
            if self.down <= 0.0 { self.down = 0.0; self.roll = 0.0; }
            self.y = ground; return;
        }
        self.dry = self.fuel <= 0.0;
        self.rider = !self.dry || self.v > 2.5;
        let gas = if self.dry { 0.0 } else { i.gas };
        self.thr += (gas - self.thr) * (1.0 - (-7.0 * dt).exp());
        let top = (if i.boost && gas > 0.0 { TOP_MAX } else { TOP }) * (1.0 - 0.06 * self.load) * self.weak;
        // gần hết xăng thì máy giật
        let cough = if self.fuel < 0.12 && (self.odo * 0.9).sin() > 0.35 { 0.25 } else { 1.0 };
        let wheel_up = self.pitch > 0.05;
        if self.thr > 0.05 && self.v >= -0.2 {
            let a = if i.boost { 7.6 } else { 4.6 } * (1.0 - self.load * 0.12) * (1.0 - (self.v / top).clamp(0.0, 1.0).powf(1.8)) * cough;
            self.v += a * self.thr * dt;
        }
        if self.dry && !self.rider { // dắt bộ
            let t = if i.gas > 0.0 { 1.45 } else if i.brake > 0.0 { -0.8 } else { 0.0 };
            self.v += (t - self.v) * (1.0 - (-5.0 * dt).exp());
            self.step = (self.step + self.v.abs() * dt / 1.35).fract();
        } else {
            let drag = if self.v > top { 1.6 } else { 0.35 + if self.thr < 0.05 { if self.near { 3.4 } else { 0.9 } } else { 0.0 } };
            self.v -= self.v.signum() * (drag * dt).min(self.v.abs());
            if i.brake > 0.0 || i.hand {
                if self.v > 0.3 { let b = (if i.hand { 11.0 } else { 8.5 }) * if wheel_up { 0.55 } else { 1.0 }; if self.v > 9.0 && i.hand { self.skid = 1.0; } self.v = (self.v - b * dt).max(0.0); }
                else if i.brake > 0.0 { self.v = (self.v - 3.0 * dt).max(-2.2); }
            } else if self.v < 0.0 { self.v = (self.v + 4.0 * dt).min(0.0); }
        }
        // xăng: ga càng sâu càng hao
        if !self.dry { let use_ = burn(self.v.abs(), self.thr, i.boost) * dt * self.thrift; self.fuel = (self.fuel - use_).max(0.0);
            if self.fuel == 0.0 { self.ev.push(Ev::Dry); } else if self.fuel < 0.6 && !self.warned { self.warned = true; self.ev.push(Ev::LowFuel); } if self.fuel > 1.0 { self.warned = false; } }
        // lái: xe càng nhanh càng đằm
        let t = i.steer * if wheel_up { 0.45 } else { 1.0 };
        self.steer += (t - self.steer) * (1.0 - (-(if t == 0.0 { 8.0 } else { 4.6 }) * dt).exp());
        let sp = self.v.abs();
        let rate = if sp < 0.4 && self.rider { 1.1 } else { (0.9 + sp * 0.55).min(2.5) / (1.0 + (sp / 11.0).powi(2) * 0.95) };
        let dir = if self.v < -0.1 { -1.0 } else { 1.0 };
        self.yaw -= self.steer * rate * dir * dt;
        let lt = (self.steer * rate * sp * 0.075).clamp(-0.62, 0.62);
        self.lean += (lt - self.lean) * (1.0 - (-7.0 * dt).exp());
        // bốc đầu: giữ phím và ga, nhả ga hoặc phanh để hạ
        let lift = i.wheelie && self.v > 3.0 && self.thr > 0.3 && !self.dry;
        let g = -(3.4 - self.pitch * 2.3);       // sức nặng đầu xe, giảm dần tới điểm cân bằng
        let mut acc = if self.pitch > 0.0 || lift { g } else { 0.0 };
        if lift { acc += 5.6 * self.thr + if self.pitch < 0.25 { 2.8 } else { 0.0 }; }
        if i.brake > 0.0 || i.hand { acc -= 7.0; }
        self.pv += acc * dt; self.pv *= (-2.6 * dt).exp(); self.pitch += self.pv * dt;
        if self.pitch <= 0.0 { if self.pv < -1.0 { self.dip = 0.09; } self.pitch = 0.0; self.pv = 0.0; if self.wh_t > 0.7 { self.ev.push(Ev::Wheelie(self.wh_t, self.wh_d)); } self.wh_t = 0.0; self.wh_d = 0.0; }
        else if self.pitch > 0.12 { self.wh_t += dt; self.wh_d += sp * dt; }
        if self.pitch > 1.36 { self.ev.push(Ev::Flip); self.fall(6.0); return; }
        // đi, lên vỉa, nảy trên ổ gà
        let f = self.fwd();
        let mv = f * self.v * dt;
        self.odo += sp * dt;
        let r = 0.42;
        let mut n = self.pos + mv;
        if !m.drivable(n, r) && m.room(n) <= m.room(self.pos) + 1e-5 {
            let (x, z) = (self.pos + vec3(mv.x, 0.0, 0.0), self.pos + vec3(0.0, 0.0, mv.z));
            let e = m.nearest(self.pos, true);
            // trượt dọc theo tường
            let al = e.map(|q| m.edges[q.e].dir).unwrap_or(f);
            let s = self.pos + al * mv.dot(al);
            let head = 1.0 - f.dot(al).abs();
            n = if m.drivable(s, r) { s } else if m.drivable(x, r) { x } else if m.drivable(z, r) { z } else { self.pos };
            if sp > 11.0 && head > 0.42 { self.fall(sp); return; }
            if sp > 2.0 { if self.cd <= 0.0 { self.cd = 0.4; self.ev.push(Ev::Scrape(sp)); } self.v *= (-(1.2 + head * 9.0) * dt).exp(); }
        }
        for (p, q) in solids { let d = vec3(n.x - p.x, 0.0, n.z - p.z); let l = d.length(); let k = q + 0.30; if l < k && l > 1e-4 {
            let hit = -f.dot(d / l) * self.v; if hit > 8.5 { self.fall(sp); return; }
            n += d / l * (k - l); if hit > 0.5 { if self.cd <= 0.0 { self.cd = 0.5; self.ev.push(Ev::Scrape(hit)); } self.v *= 0.3; } } }
        self.pos = vec3(n.x, 0.0, n.z);
        self.y += (ground - self.y) * (1.0 - (-18.0 * dt).exp());
        if self.cd <= 0.0 && sp > 2.5 && !wheel_up { for (p, s) in m.bumps(self.pos) { if p.distance_squared(self.pos) < 0.62 { self.cd = 0.35; self.dip = 0.05 + 0.007 * sp * s; self.ev.push(if *s > 0.9 { Ev::Bump((sp / 10.0).clamp(0.3, 1.2)) } else { Ev::Cover }); if *s > 0.9 { self.v *= 0.93; } } } }
        self.dip += (0.0 - self.dip) * (1.0 - (-8.0 * dt).exp());
    }
}

// ------------------------------------------------------------------ đèn giao thông
/// 0 đỏ, 1 vàng, 2 xanh cho hướng đi `d`. Chu kỳ 26 giây: xanh 11, vàng 2, đỏ 13.
fn phase(n: usize, d: Vec3, t: f32) -> f32 { (t + n as f32 * 5.3 + if d.x.abs() > d.z.abs() { 0.0 } else { 13.0 }).rem_euclid(26.0) }
pub fn signal(n: usize, d: Vec3, t: f32) -> u8 { let q = phase(n, d, t); if q < 11.0 { 2 } else if q < 13.0 { 1 } else { 0 } }
pub fn signal_left(n: usize, d: Vec3, t: f32) -> i32 { let q = phase(n, d, t); (if q < 11.0 { 11.0 - q } else if q < 13.0 { 13.0 - q } else { 26.0 - q }).ceil() as i32 }

pub struct Car { pub id: usize, pub jam: bool, pub kind: usize, pub car: bool, pub e: usize, pub from: usize, pub s: f32, pub lat: f32, pub v: f32, pub vmax: f32, pub pos: Vec3, pub yaw: f32, pub lean: f32, pub tint: Vec3, turn: Option<([Vec3; 3], f32, f32, usize, usize, f32)>, pub stun: f32, pub roll: f32, seed: f32, pub brake: bool }
pub struct Ped { pub id: usize, pub fell: f32, pub cd: f32, pub kind: usize, pub e: usize, pub side: f32, pub lat: f32, pub s: f32, pub dir: f32, pub v: f32, pub step: f32, pub pos: Vec3, pub yaw: f32, pub jump: f32, pub off: f32 }
pub struct Life { pub cars: Vec<Car>, pub peds: Vec<Ped>, pub t: f32, rng: Rng, pub want: (usize, usize), next: usize, pub jam: Option<(usize, usize)>, pub flash: bool }
impl Life {
    pub fn new() -> Life { Life { cars: vec![], peds: vec![], t: 0.0, rng: Rng::new(4242), want: (46, 34), next: 0, jam: None, flash: false } }
    fn lat_for(r: &mut Rng, k: usize, car: bool, one: bool) -> f32 { let h = WIDTH[k] * 0.5; if car { if one { r.r(-h * 0.3, h * 0.4) } else { h * 0.45 } } else if one { r.r(-h + 1.2, h - 1.1) } else { r.r(h * 0.30, h - 0.9) } }
    fn put(&mut self, m: &Map, c: Vec3, rmin: f32, rmax: f32) {
        let r = &mut self.rng;
        for _ in 0..12 {
            let a = r.f() * 6.283; let q = c + vec3(a.cos(), 0.0, a.sin()) * r.r(rmin, rmax);
            let Some(n) = m.nearest(q, false) else { continue };
            if n.point.distance(c) < rmin { continue; }
            let e = &m.edges[n.e];
            let from = if e.oneway > 0 { e.a } else if e.oneway < 0 { e.b } else if r.p(0.5) { e.a } else { e.b };
            let s = if from == e.a { n.t } else { 1.0 - n.t } * e.len;
            if s < 12.0 || s > e.len - 16.0 { continue; }
            let car = e.kind != ALLEY && r.p(0.2);
            let kind = if car { if r.p(0.12) && e.kind == MAIN { 1 } else { 0 } } else { let q = r.n(20); if q < 15 { q % 6 } else if q == 15 { 6 } else if q == 16 { 7 } else if q == 17 { 8 } else { q % 6 } };
            let lat = Self::lat_for(r, e.kind, car, e.oneway != 0);
            let d = if from == e.a { e.dir } else { -e.dir };
            let pos = m.nodes[from] + d * s + d.cross(Vec3::Y) * lat;
            if self.cars.iter().any(|o| o.pos.distance(pos) < 7.0) { continue; }
            let tint = crate::kit::hex(r.pick(&[0xf0f0ee, 0x26282c, 0x8d9196, 0xa3211f, 0x24427a, 0xd8d3c6, 0x3f4a44]));
            let vm = if car { r.r(8.0, 11.5) } else { r.r(7.5, 13.0) } * if e.kind == ALLEY { 0.55 } else { 1.0 };
            self.next += 1; self.cars.push(Car { id: self.next, jam: false, kind, car, e: n.e, from, s, lat, v: vm * 0.7, vmax: vm, pos, yaw: d.x.atan2(d.z), lean: 0.0, tint, turn: None, stun: 0.0, roll: 0.0, seed: r.f() * 6.28, brake: false });
            return;
        }
    }
    /// dồn một hàng xe chật cứng trên đoạn đường, nhích từng chút
    pub fn start_jam(&mut self, m: &Map, e: usize, from: usize) {
        self.end_jam(); self.jam = Some((e, from)); let q = &m.edges[e]; let d = if from == q.a { q.dir } else { -q.dir }; let r = &mut self.rng;
        let to = m.other(e, from); let end = q.len - m.node_r(to) * 1.25 - 5.0; let mut s = 16.0f32; let h = WIDTH[q.kind] * 0.5;
        while s < end { let car = r.p(0.4); let lats: Vec<f32> = if car { vec![h * 0.42] } else { vec![h * 0.22, h * 0.55, h * 0.85] };
            for l in lats { if r.p(0.12) { continue; } let lat = l + r.r(-0.15, 0.15); let pos = m.nodes[from] + d * s + d.cross(Vec3::Y) * lat; self.next += 1;
                self.cars.push(Car { id: self.next, jam: true, kind: if car { if r.p(0.15) { 1 } else { 0 } } else { r.n(6) }, car, e, from, s: s + if car { 0.0 } else { r.r(-0.5, 0.5) }, lat, v: 0.0, vmax: r.r(0.5, 1.1), pos, yaw: d.x.atan2(d.z), lean: 0.0, tint: crate::kit::hex(r.pick(&[0xf0f0ee, 0x26282c, 0x8d9196, 0xa3211f, 0x24427a, 0xd8d3c6])), turn: None, stun: 0.0, roll: 0.0, seed: r.f() * 6.28, brake: true }); }
            s += if car { 6.6 } else { 2.9 }; }
    }
    pub fn end_jam(&mut self) { self.jam = None; for a in &mut self.cars { if a.jam { a.jam = false; a.vmax = if a.car { 9.0 } else { 10.0 }; } } }
    fn put_ped(&mut self, m: &Map, c: Vec3, rmin: f32, rmax: f32) {
        let r = &mut self.rng;
        for _ in 0..10 {
            let a = r.f() * 6.283; let q = c + vec3(a.cos(), 0.0, a.sin()) * r.r(rmin, rmax);
            let Some(n) = m.nearest(q, true) else { continue };
            let e = &m.edges[n.e]; let k = e.kind;
            if k == BRIDGE || n.point.distance(c) < rmin || n.t * e.len < 12.0 || n.t * e.len > e.len - 12.0 { continue; }
            let side = if r.p(0.5) { 1.0 } else { -1.0 };
            let lat = if k == ALLEY { WIDTH[k] * 0.5 - 0.25 } else { WIDTH[k] * 0.5 + r.r(0.45, WALK[k] * 0.55) };
            self.next += 1; self.peds.push(Ped { id: self.next, fell: 0.0, cd: 0.0, kind: r.n(10), e: n.e, side, lat, s: n.t * e.len, dir: if r.p(0.5) { 1.0 } else { -1.0 }, v: if r.p(0.14) { 0.0 } else { r.r(0.85, 1.4) }, step: r.f(), pos: Vec3::splat(1e6), yaw: 0.0, jump: 0.0, off: 0.0 });
            return;
        }
    }
    pub fn tick(&mut self, m: &Map, b: &mut Bike, dt: f32, first: bool, horn: bool) {
        self.t += dt;
        let c = b.pos;
        self.cars.retain(|a| a.pos.distance(c) < if a.jam { 360.0 } else { 210.0 }); self.peds.retain(|a| a.pos.x > 1e5 || a.pos.distance(c) < 105.0);
        for _ in 0..if first { 60 } else { 1 } {
            if self.cars.iter().filter(|a| !a.jam).count() < self.want.0 { self.put(m, c, if first { 18.0 } else { 120.0 }, 190.0); }
            if self.peds.len() < self.want.1 { self.put_ped(m, c, if first { 5.0 } else { 55.0 }, 95.0); }
        }
        let bf = b.fwd();
        let snap: Vec<(Vec3, f32, f32, bool)> = self.cars.iter().map(|a| (a.pos, a.yaw, a.v, a.car)).collect();
        for i in 0..self.cars.len() {
            let a = &mut self.cars[i];
            if a.stun > 0.0 { a.stun -= dt; a.v = 0.0; a.roll += (if a.car { 0.0 } else if a.stun > 0.8 { 1.2 } else { 0.0 } - a.roll) * (1.0 - (-6.0 * dt).exp()); continue; }
            a.roll *= (-6.0 * dt).exp();
            let f = vec3(a.yaw.sin(), 0.0, a.yaw.cos()); let rt = f.cross(Vec3::Y);
            let mut want = a.vmax;
            let me = if a.car { 2.3 } else { 1.0 };
            let mut look = |p: Vec3, v: f32, half: f32, wide: f32| { let d = p - a.pos; let ah = d.dot(f); if ah > 0.0 && ah < 26.0 && d.dot(rt).abs() < wide { let gap = ah - me - half - 0.9; want = want.min((v + (gap * 0.9)).max(0.0)).max(0.0); if gap < 0.4 { want = 0.0; } } };
            for (j, s) in snap.iter().enumerate() { if j != i { look(s.0, s.2 * (s.1 - a.yaw).cos().max(0.0), if s.3 { 2.3 } else { 1.0 }, if a.car || s.3 { 1.5 } else { 0.75 }); } }
            look(b.pos, if b.down > 0.0 { 0.0 } else { b.v * bf.dot(f).max(0.0) }, 1.0, if a.car { 1.35 } else { 0.8 });
            if let Some((p, l, s, ne, nf, nl)) = &mut a.turn {
                want = want.min(5.5);
                a.v += (want - a.v).clamp(-9.0 * dt, 3.0 * dt);
                *s += a.v * dt;
                let t = (*s / *l).min(1.0);
                let q = p[0] * (1.0 - t) * (1.0 - t) + p[1] * 2.0 * t * (1.0 - t) + p[2] * t * t;
                let d = (p[1] - p[0]) * (1.0 - t) + (p[2] - p[1]) * t;
                let ny = d.x.atan2(d.z); let dy = (ny - a.yaw + 9.4248).rem_euclid(6.2832) - 3.1416;
                a.lean += ((-dy * 6.0).clamp(-0.4, 0.4) - a.lean) * (1.0 - (-5.0 * dt).exp());
                a.yaw = ny; a.pos = q;
                if t >= 1.0 { a.e = *ne; a.from = *nf; a.lat = *nl; let e = &m.edges[a.e]; let d = if a.from == e.a { e.dir } else { -e.dir }; a.s = (a.pos - m.nodes[a.from]).dot(d); a.turn = None; }
                continue;
            }
            let e = &m.edges[a.e];
            let to = m.other(a.e, a.from);
            let d = if a.from == e.a { e.dir } else { -e.dir };
            let stop = e.len - m.node_r(to) * 1.25 - 4.0;
            let gap = stop - a.s;
            if !self.flash && m.lights.contains(&to) && gap > -1.0 && gap < 40.0 { let g = signal(to, d, self.t); if g == 0 || g == 1 && gap > a.v * 1.0 { want = want.min((gap * 0.8).max(0.0)); if gap < 0.5 { want = 0.0; } } }
            else if gap < 14.0 { want = want.min(6.0); }
            a.brake = want < a.v - 0.5;
            a.v += (want - a.v).clamp(-9.0 * dt, 2.6 * dt);
            a.s += a.v * dt;
            let sway = if a.car { 0.0 } else { (self.t * 0.5 + a.seed).sin() * 0.28 * (a.v / 8.0).min(1.0) };
            let p = m.nodes[a.from] + d * a.s + d.cross(Vec3::Y) * (a.lat + sway);
            a.pos = p; a.yaw = d.x.atan2(d.z); a.lean *= (-4.0 * dt).exp();
            if a.s > e.len - m.node_r(to) * 1.1 - 1.0 {
                let opts: Vec<usize> = m.adj[to].iter().copied().filter(|q| *q != a.e && !m.edges[*q].hidden && m.can_go(*q, to) && (!a.car || m.edges[*q].kind != ALLEY)).collect();
                if opts.is_empty() { a.pos = Vec3::splat(1e5); continue; }
                let straight = opts.iter().copied().max_by(|x, y| { let g = |q: usize| { let e = &m.edges[q]; (if e.a == to { e.dir } else { -e.dir }).dot(d) }; g(*x).total_cmp(&g(*y)) }).unwrap();
                let ne = if self.rng.p(0.6) { straight } else { self.rng.pick(&opts) };
                let q = &m.edges[ne]; let nd = if q.a == to { q.dir } else { -q.dir };
                let nl = Self::lat_for(&mut self.rng, q.kind, a.car, q.oneway != 0);
                let end = m.nodes[to] + nd * (m.node_r(to) * 1.1 + 2.0) + nd.cross(Vec3::Y) * nl;
                let w = end - a.pos;
                let cr = d.x * nd.z - d.z * nd.x;
                let mid = if cr.abs() < 0.2 { (a.pos + end) * 0.5 } else { a.pos + d * ((w.x * nd.z - w.z * nd.x) / cr).clamp(0.5, 22.0) };
                let l = a.pos.distance(mid) + mid.distance(end);
                a.turn = Some(([a.pos, mid, end], l.max(1.0), 0.0, ne, to, nl));
            }
        }
        // va với xe của mình
        if b.down <= 0.0 {
            for i in 0..self.cars.len() {
                let a = &mut self.cars[i];
                let f = vec3(a.yaw.sin(), 0.0, a.yaw.cos()); let d = b.pos - a.pos;
                let (x, z) = (d.dot(f.cross(Vec3::Y)), d.dot(f));
                let (hx, hz) = if a.car { (1.15, 2.6) } else { (0.52, 1.35) };
                if x.abs() < hx && z.abs() < hz {
                    let rel = (bf * b.v - f * a.v).length();
                    let px = (hx - x.abs()) < (hz - z.abs());
                    let push = if px { f.cross(Vec3::Y) * x.signum() * (hx - x.abs() + 0.02) } else { f * z.signum() * (hz - z.abs() + 0.02) };
                    if m.drivable(b.pos + push, 0.4) { b.pos += push; }
                    if rel > 1.5 && a.stun <= 0.0 { b.ev.push(Ev::Hit(a.id, rel)); if rel > 9.0 { a.stun = if a.car { 1.5 } else { 2.6 }; b.fall(rel); break; } a.stun = 0.7; }
                    let k = bf.dot(push.normalize_or_zero()); if k < 0.0 { b.v *= if px { 0.92 } else { 0.25 }; }
                }
            }
        }
        for i in 0..self.peds.len() {
            let p = &mut self.peds[i];
            let e = &m.edges[p.e];
            let old = p.pos;
            p.s += p.v * p.dir * dt;
            if p.s < 9.0 { p.dir = 1.0; } if p.s > e.len - 9.0 { p.dir = -1.0; }
            p.step = (p.step + p.v * dt / 1.32).fract();
            let q = m.nodes[e.a] + e.dir * p.s + e.right * (p.side * (p.lat + p.off));
            // thấy xe lao tới thì né vào trong
            let d = q - b.pos; let ah = d.dot(bf);
            if p.fell > 0.0 { p.fell -= dt; p.jump = 0.0; p.pos = vec3(q.x, if e.kind == ALLEY { 0.0 } else { 0.15 }, q.z); p.s -= p.v * p.dir * dt; continue; }
            p.cd -= dt; if d.length_squared() < 0.36 && b.v.abs() > 1.2 && b.down <= 0.0 && p.cd <= 0.0 && p.jump < 0.9 { p.cd = 3.0; b.ev.push(Ev::Person(p.id, b.v.abs())); b.v *= 0.35; continue; }
            let slow = p.id % 5 == 0;       // có người mải bấm điện thoại, không kịp tránh
            let danger = !slow && b.v > 3.0 && ah > -0.5 && ah < b.v * 0.8 + 1.5 && d.dot(bf.cross(Vec3::Y)).abs() < 1.1;
            if danger && p.jump <= 0.0 { p.jump = 1.3; if d.length() < 5.0 { b.ev.push(Ev::Dodge(p.id)); } }
            p.jump = (p.jump - dt).max(0.0);
            let room = WIDTH[e.kind] * 0.5 + WALK[e.kind] - 0.35 - p.lat;
            let t = if p.jump > 0.3 || horn && d.length() < 9.0 { room.max(0.0) } else { 0.0 };
            p.off += (t - p.off) * (1.0 - (-7.0 * dt).exp());
            p.pos = vec3(q.x, if e.kind == ALLEY { 0.0 } else { 0.15 } + if p.jump > 0.9 { ((1.3 - p.jump) / 0.4 * 3.14).sin() * 0.3 } else { 0.0 }, q.z);
            let h = if p.v > 0.0 { e.dir * p.dir } else { -e.right * p.side };
            let ty = h.x.atan2(h.z); if old.x > 1e5 { p.yaw = ty; } let dy = (ty - p.yaw + 9.4248).rem_euclid(6.2832) - 3.1416; p.yaw += dy * (1.0 - (-6.0 * dt).exp());
        }
    }
}
