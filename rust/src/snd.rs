//! Tiếng động tự tổng hợp: máy xe, gió, còi, va quẹt, phố xá. Không dùng tệp âm thanh.
use std::sync::Mutex;

#[derive(Clone, Copy, PartialEq)]
pub enum S { Bump, Scrape, Crash, Coin, Tick, Good, Horn }
/// một tiếng thu sẵn đang phát
pub struct Clip { pub id: i64, pub s: std::sync::Arc<crate::am::Pcm>, pub at: f64, pub pitch: f32, pub vol: f32, pub to: f32, pub looped: bool, pub talk: bool, pub end: bool }
pub struct Mix { pub clips: Vec<Clip>, duck: f32, pub rpm: f32, pub thr: f32, pub speed: f32, pub horn: bool, pub on: bool, pub vol: f32, pub walk: bool, pub skid: f32, pub pump: bool, pub night: f32,
    r: f32, t: f32, sp: f32, ph: f32, lp: [f32; 8], seed: u32, shots: Vec<(S, f32, f32)>, hv: f32, far: f32, far_p: f32, clock: f64, ev: f32 }
pub static MIX: Mutex<Mix> = Mutex::new(Mix { clips: vec![], duck: 0.0, rpm: 0.0, thr: 0.0, speed: 0.0, horn: false, on: false, vol: 0.8, walk: false, skid: 0.0, pump: false, night: 0.0, r: 0.0, t: 0.0, sp: 0.0, ph: 0.0, lp: [0.0; 8], seed: 7, shots: vec![], hv: 0.0, far: 3.0, far_p: 0.0, clock: 0.0, ev: 0.0 });
pub fn play(s: S, v: f32) { if let Ok(mut m) = MIX.lock() { if m.shots.len() < 12 { m.shots.push((s, 0.0, v)); } } }

impl Mix {
    fn n(&mut self) -> f32 { self.seed ^= self.seed << 13; self.seed ^= self.seed >> 17; self.seed ^= self.seed << 5; self.seed as f32 / u32::MAX as f32 * 2.0 - 1.0 }
    fn low(&mut self, i: usize, x: f32, k: f32) -> f32 { self.lp[i] += (x - self.lp[i]) * k; self.lp[i] }
    /// vừa có tiếng va chạm tổng hợp
    pub fn busy(&self) -> bool { self.shots.iter().any(|s| s.1 < 0.3 && matches!(s.0, S::Bump | S::Scrape | S::Crash)) }
    pub fn fill(&mut self, out: &mut [f32], ch: usize, sr: f32) {
        let dt = 1.0 / sr; let tau = std::f32::consts::TAU;
        for f in out.chunks_mut(ch) {
            self.clock += dt as f64;
            let k = 9.0 * dt;
            self.r += (self.rpm - self.r) * k; self.t += (self.thr - self.t) * k; self.sp += (self.speed - self.sp) * k;
            self.ev += ((if self.on { 1.0 } else { 0.0 }) - self.ev) * 5.0 * dt;
            let mut o = 0.0;
            // máy một xi lanh: mỗi kỳ nổ là một tiếng bụp tắt dần, ga càng sâu càng gắt
            let hz = self.r / 120.0;
            self.ph += hz * dt; if self.ph >= 1.0 { self.ph -= 1.0; }
            let t = self.ph / hz.max(1.0);
            let w = self.n();
            let nz = self.low(0, w, 0.22);
            let e = (-t * (55.0 + self.t * 40.0)).exp();
            let boom = (tau * (82.0 + self.r * 0.006) * t).sin() + 0.45 * (tau * (190.0 + self.r * 0.012) * t).sin();
            let whine = ((self.ph * tau * 4.0).sin() * 0.10 + (self.ph * tau * 7.0).sin() * 0.05) * (self.r / 7000.0);
            let x = (e * (boom * 0.55 + nz * (0.35 + self.t * 0.8)) + whine) * (0.20 + self.t * 0.26) * self.ev;
            o += self.low(1, x, 0.34);
            // gió và lốp
            let g = (self.sp / 32.0).clamp(0.0, 1.0);
            let w = self.n(); let a = self.low(2, w, 0.05 + g * 0.16); let b = self.low(3, a, 0.02);
            o += (a - b) * g * g * 0.55;
            if self.skid > 0.1 { let w = self.n(); let q = self.low(4, w, 0.5); o += (q * 0.2 + (tau * 1150.0 * (self.clock as f32 % 1.0)).sin() * 0.07) * self.skid * 0.5; }
            if self.pump { let w = self.n(); let q = self.low(5, w, 0.12); o += q * 0.12 * (1.0 + (tau * 9.0 * (self.clock as f32 % 1.0)).sin() * 0.4); }
            // còi mình, và thỉnh thoảng một tiếng còi xa
            self.hv += ((if self.horn { 1.0 } else { 0.0 }) - self.hv) * 60.0 * dt;
            let c = (self.clock % 1.0) as f32;
            let sq = |f: f32| { let s = (tau * f * c).sin(); s + (3.0 * tau * f * c).sin() * 0.4 + (5.0 * tau * f * c).sin() * 0.2 };
            if self.hv > 0.01 { o += (sq(420.0) + sq(505.0)) * 0.10 * self.hv; }
            self.far -= dt;
            if self.far < 0.0 { let q = self.n() * 0.5 + 0.5; self.far = 2.5 + q * 9.0 * (1.0 + self.night); self.far_p = 0.34; }
            if self.far_p > 0.0 { self.far_p -= dt; let p = self.far_p; if !(0.13..0.19).contains(&p) { let q = sq(470.0) * 0.012; o += q; } }
            // phố xá rì rào, rất khẽ
            let w = self.n(); let q = self.low(6, w, 0.035); let q2 = self.low(7, q, 0.006); o += (q - q2) * 0.05;
            let mut i = 0;
            while i < self.shots.len() {
                let (s, t, v) = self.shots[i];
                let w = { self.seed ^= self.seed << 13; self.seed ^= self.seed >> 17; self.seed ^= self.seed << 5; self.seed as f32 / u32::MAX as f32 * 2.0 - 1.0 };
                let (x, len) = match s {
                    S::Bump => ((tau * (70.0 - t * 90.0) * t).sin() * (-t * 16.0).exp() * 0.9 + w * (-t * 60.0).exp() * 0.25, 0.3),
                    S::Scrape => (w * (-t * 11.0).exp() * 0.28 * (0.6 + 0.4 * (tau * 37.0 * t).sin()) + (tau * 640.0 * t).sin() * (-t * 22.0).exp() * 0.12, 0.5),
                    S::Crash => ((tau * 58.0 * t).sin() * (-t * 9.0).exp() + w * (-t * 7.0).exp() * 0.55 + (tau * 1370.0 * t).sin() * (-t * 6.0).exp() * 0.10 + (tau * 2210.0 * t).sin() * (-t * 8.0).exp() * 0.07, 1.0),
                    S::Coin => ((tau * if t < 0.07 { 988.0 } else { 1319.0 } * t).sin() * (-t * 6.0).exp() * 0.28, 0.6),
                    S::Tick => ((tau * 1500.0 * t).sin() * (-t * 90.0).exp() * 0.2, 0.08),
                    S::Good => { let q = [523.0, 659.0, 784.0, 1047.0][((t / 0.09) as usize).min(3)]; ((tau * q * t).sin() * (-(t % 0.09) * 5.0 - t * 1.6).exp() * 0.22, 0.9) }
                    S::Horn => (if (0.12..0.17).contains(&t) { 0.0 } else { ((tau * 455.0 * t).sin() + (tau * 1365.0 * t).sin() * 0.4 + (tau * 540.0 * t).sin()) * 0.10 }, 0.32),
                };
                o += x * v; self.shots[i].1 += dt;
                if t > len { self.shots.swap_remove(i); } else { i += 1; }
            }
            // có người nói thì tiếng máy, tiếng phố nhường bớt
            let mut c = 0.0; let mut talk = false; let kv = 40.0 * dt;
            for q in &mut self.clips {
                let i = q.at as usize; let d = &q.s.d; if i + 1 >= d.len() { if q.looped && !q.end && d.len() > 1 { q.at = 0.0; } else { q.end = true; q.vol = 0.0; } continue; }
                let f = (q.at - i as f64) as f32; q.vol += ((if q.end { 0.0 } else { q.to }) - q.vol) * kv; c += (d[i] + (d[i + 1] - d[i]) * f) * q.vol; talk |= q.talk && !q.end; q.at += (q.s.sr * q.pitch * dt) as f64;
            }
            self.duck += ((if talk { 1.0 } else { 0.0 }) - self.duck) * if talk { 8.0 } else { 2.0 } * dt;
            let o = ((o * 1.2 * (1.0 - self.duck * 0.55) + c) * self.vol).tanh();
            for q in f { *q = o; }
        }
        self.clips.retain(|q| !(q.end && q.vol < 0.002));
    }
}
#[cfg(not(target_arch = "wasm32"))]
pub fn start() {
    // luồng riêng giữ thiết bị; máy không có loa thì bỏ qua
    std::thread::spawn(|| {
        use cpal::traits::*;
        let Some(d) = cpal::default_host().default_output_device() else { return };
        let Ok(c) = d.default_output_config() else { return };
        let (ch, sr) = (c.channels() as usize, c.sample_rate() as f32);
        let cfg = cpal::StreamConfig { channels: c.channels(), sample_rate: c.sample_rate(), buffer_size: cpal::BufferSize::Default };
        if let Ok(s) = d.build_output_stream(&cfg, move |o: &mut [f32], _: &_| { if let Ok(mut m) = MIX.lock() { m.fill(o, ch, sr); } }, |_| {}, None) { if s.play().is_ok() { loop { std::thread::park(); } } }
    });
}
#[cfg(target_arch = "wasm32")]
pub fn start() {}
#[cfg(target_arch = "wasm32")]
#[no_mangle]
pub extern "C" fn snd_fill(n: i32, sr: f32) -> *const f32 { static B: Mutex<Vec<f32>> = Mutex::new(vec![]); let mut b = B.lock().unwrap(); b.resize(n as usize, 0.0); MIX.lock().unwrap().fill(&mut b, 1, sr); b.as_ptr() }
#[test]
fn sound_ok() { let mut m = MIX.lock().unwrap(); m.on = true; m.rpm = 5000.0; m.thr = 1.0; m.speed = 25.0; m.horn = true; for s in [S::Bump, S::Crash, S::Coin, S::Good, S::Scrape] { m.shots.push((s, 0.0, 1.0)); } let mut b = vec![0f32; 96000]; m.fill(&mut b, 2, 48000.0); let r = (b.iter().map(|x| x * x).sum::<f32>() / b.len() as f32).sqrt(); println!("độ to {r}"); assert!(b.iter().all(|x| x.is_finite()) && r > 0.02 && r < 0.6); }
