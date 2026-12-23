//! Tiếng thu sẵn: giọng nói, nhạc, tiếng phố; và vài tiếng tổng hợp mà kịch bản gọi theo tên.
use crate::snd::{Clip, MIX};
use std::borrow::Cow;
use std::cell::RefCell;
use std::collections::HashMap;
use std::sync::Arc;

pub struct Pcm { pub d: Vec<f32>, pub sr: f32 }
struct Want { id: i64, path: String, db: f32, pitch: f32, age: u32 }
thread_local! { static WAIT: RefCell<Vec<Want>> = Default::default(); static NGAN: RefCell<HashMap<String, Arc<Pcm>>> = Default::default(); }
pub fn lengths() -> HashMap<String, f32> { include_str!("../data/giong.txt").lines().filter_map(|l| { let mut a = l.split(' '); Some((format!("{}.mp3", a.next()?), a.next()?.parse().ok()?)) }).collect() }
pub fn len_of(p: &str) -> f64 { if p.contains("music") { 32.6 } else if looped(p) { 1e9 } else if p.contains("chuong") { 1.0 } else { 0.6 } }
fn looped(p: &str) -> bool { p.ends_with(".wav") || p == "sfx:mua" }
fn lin(db: f32) -> f32 { if db < -75.0 { 0.0 } else { 10f32.powf(db / 20.0) } }

/// một câu trong gói giọng
fn pick(b: &[u8], name: &str) -> Option<(usize, usize)> {
    let k: Vec<u8> = (0..16).filter_map(|i| u8::from_str_radix(name.get(i * 2..i * 2 + 2)?, 16).ok()).collect(); if k.len() < 16 { return None; }
    let u = |o: usize| u32::from_le_bytes(b[o..o + 4].try_into().unwrap()) as usize; let n = u(0); let (mut l, mut h) = (0, n);
    while l < h { let m = (l + h) / 2; let o = 4 + m * 24; match b[o..o + 16].cmp(&k[..]) { std::cmp::Ordering::Equal => return Some((u(o + 16), u(o + 20))), std::cmp::Ordering::Less => l = m + 1, _ => h = m } } None
}
#[cfg(not(target_arch = "wasm32"))]
fn voice(name: &str) -> Option<Cow<'static, [u8]>> { static G: &[u8] = include_bytes!(concat!(env!("OUT_DIR"), "/giong.bin")); let (o, n) = pick(G, name)?; Some(Cow::Borrowed(&G[o..o + n])) }
#[cfg(target_arch = "wasm32")]
fn voice(name: &str) -> Option<Cow<'static, [u8]>> {
    thread_local! { static G: RefCell<HashMap<String, Vec<u8>>> = Default::default(); static T: HashMap<&'static str, &'static str> = include_str!("../data/giong.txt").lines().filter_map(|l| { let mut a = l.split(' '); Some((a.next()?, a.nth(1)?)) }).collect(); }
    let g = T.with(|t| t.get(name).copied())?;
    G.with(|m| { let mut m = m.borrow_mut(); if !m.contains_key(g) { let d = crate::store::fetch(&format!("giong_{g}"))?; if m.len() > 12 { m.clear(); } m.insert(g.into(), d); } let b = &m[g]; let (o, n) = pick(b, name)?; Some(Cow::Owned(b[o..o + n].to_vec())) })
}
/// tải trước gói giọng của người sắp nói (bản web)
pub fn warm(_k: &str) { #[cfg(target_arch = "wasm32")] { let _ = crate::store::fetch(&format!("giong_{_k}")); } }
fn stem(p: &str) -> &str { p.rsplit('/').next().unwrap_or(p).trim_end_matches(".mp3") }

pub fn play(id: i64, p: &str, db: f32, pitch: f32) { WAIT.with(|w| w.borrow_mut().push(Want { id, path: p.into(), db, pitch, age: 0 })); }
pub fn stop(id: i64) { WAIT.with(|w| w.borrow_mut().retain(|q| q.id != id)); if let Ok(mut m) = MIX.lock() { for c in &mut m.clips { if c.id == id { c.end = true; } } } }
pub fn vol(id: i64, db: f32) { WAIT.with(|w| for q in w.borrow_mut().iter_mut() { if q.id == id { q.db = db; } }); if let Ok(mut m) = MIX.lock() { for c in &mut m.clips { if c.id == id { c.to = lin(db); } } } }
pub fn bus(db: f32) { if let Ok(mut m) = MIX.lock() { m.vol = 0.8 * lin(db); } }
fn go(id: i64, s: Arc<Pcm>, db: f32, pitch: f32, looped: bool, talk: bool) { if let Ok(mut m) = MIX.lock() { if m.clips.len() < 24 { m.clips.push(Clip { id, s, at: 0.0, pitch, vol: if looped { 0.0 } else { lin(db) }, to: lin(db), looped, talk, end: false }); } } }
fn mp3(b: &[u8]) -> Pcm {
    let mut r = nanomp3::SliceReader::<f32>::new(b); let mut d = vec![]; while let Ok(Some(f)) = r.read_frame() { d.extend_from_slice(f); }
    let sr = r.sample_rate().max(8000) as f32; if r.channels().is_some_and(|c| c as usize == 2) { d = d.chunks_exact(2).map(|q| (q[0] + q[1]) * 0.5).collect(); } Pcm { d, sr }
}
fn wav(b: &[u8]) -> Pcm { let sr = u32::from_le_bytes(b[24..28].try_into().unwrap()) as f32; Pcm { d: b[44..].chunks_exact(2).map(|q| i16::from_le_bytes([q[0], q[1]]) as f32 / 32768.0).collect(), sr } }
/// mỗi khung hình: phát những tiếng đang đợi
pub fn tick() {
    let mut w = WAIT.with(|w| std::mem::take(&mut *w.borrow_mut()));
    w.retain_mut(|q| {
        q.age += 1; let p = q.path.as_str();
        if p == "sfx:engine.wav" { return false; } // tiếng máy xe đã có bộ tổng hợp riêng
        if let Some(n) = p.strip_prefix("sfx:") {
            if let Ok(m) = MIX.lock() { if (n == "coi" && m.horn) || ((n == "xoang" || n == "thich") && m.busy()) { return false; } }
            let have = NGAN.with(|k| k.borrow().get(n).cloned());
            let s = match have { Some(s) => s, None => { let s = if n.ends_with(".wav") { let Some(b) = crate::kho::get(&format!("tieng/{n}")) else { return q.age < 1200 }; wav(&b) } else { synth(n) }; let s = Arc::new(s); NGAN.with(|k| k.borrow_mut().insert(n.into(), s.clone())); s } };
            go(q.id, s, q.db, q.pitch, looped(p), false); return false;
        }
        let talk = !p.contains("music");
        let Some(b) = (if talk { voice(stem(p)) } else { crate::kho::get("tieng/music.mp3") }) else { return q.age < if talk { 90 } else { 3000 } };
        #[cfg(not(target_arch = "wasm32"))]
        if !cfg!(test) { let (id, db, pi) = (q.id, q.db, q.pitch); let late = LATE.lock().map(|mut l| { l.push(id); }).is_ok(); std::thread::spawn(move || { let s = Arc::new(mp3(&b)); let ok = !late || LATE.lock().map(|mut l| { let n = l.len(); l.retain(|x| *x != id); n != l.len() }).unwrap_or(true); if ok { go(id, s, db, pi, false, talk); } }); return false; }
        #[allow(unreachable_code)]
        { go(q.id, Arc::new(mp3(&b)), q.db, q.pitch, false, talk); false }
    });
    WAIT.with(|k| k.borrow_mut().extend(w));
}
#[cfg(not(target_arch = "wasm32"))]
static LATE: std::sync::Mutex<Vec<i64>> = std::sync::Mutex::new(vec![]);

/// các tiếng ngắn: chuông, còi, rung, huýt, sủa, thịch, mưa
fn synth(n: &str) -> Pcm {
    const R: f32 = 22050.0; let tau = std::f32::consts::TAU; let mut sd = 9u32; let mut nz = move || { sd ^= sd << 13; sd ^= sd >> 17; sd ^= sd << 5; sd as f32 / u32::MAX as f32 * 2.0 - 1.0 };
    let mut mk = |dur: f32, f: &mut dyn FnMut(f32, f32) -> f32| -> Vec<f32> { (0..(R * dur) as usize).map(|i| { let w = nz(); f(i as f32 / R, w) }).collect() };
    let (k, a) = n.split_once(',').unwrap_or((n, "")); let fs: Vec<f32> = a.split(',').filter_map(|x| x.parse().ok()).collect(); let mut lp = 0.0f32; let mut ph = 0.0f32;
    let mut d = match k {
        "chuong" => mk(0.11 * fs.len() as f32 + 0.3, &mut |t, _| fs.iter().enumerate().map(|(k, f)| { let t = t - k as f32 * 0.11; if t > 0.0 { (tau * f * t).sin() * (-t * 9.0).exp() * 0.35 } else { 0.0 } }).sum()),
        "coi" => mk(0.35, &mut |t, _| { let e = (t * 60.0).min(1.0) * ((0.35 - t) * 30.0).min(1.0); let s = |f: f32| (tau * f * t).sin() + (tau * f * 3.0 * t).sin() * 0.33 + (tau * f * 5.0 * t).sin() * 0.2; (s(415.0) * 0.2 + s(523.0) * 0.16) * e }),
        "rung" => mk(0.42, &mut |t, _| { let on = if t < 0.16 || (t > 0.24 && t < 0.4) { 0.7 } else { 0.0 }; let x = (t * tau * 165.0).sin(); lp += (x.signum() * 0.35 + x * 0.4 + (t * tau * 330.0).sin() * 0.2 - lp) * 0.4; lp * on }),
        "huyt" => mk(0.9, &mut |t, _| if t < 0.3 || (t > 0.45 && t < 0.85) { (tau * (2800.0 * t - 4.0 * (tau * 30.0 * t).cos() / tau)).sin() * 0.2 } else { 0.0 }),
        "sua" => mk(0.5, &mut |t, w| { let u = t % 0.26; let e = (u * 90.0).min(1.0) * (-u * 22.0).exp(); ph += tau * (520.0 - u * 1700.0) / R; (ph.sin() + 0.5 * (ph * 2.0).sin() + w * 0.35) * e * 0.6 }),
        "thich" => mk(0.22, &mut |t, w| (tau * 70.0 * t * (1.0 - t * 2.0)).sin() * (-t * 25.0).exp() * 0.9 + w * (-t * 60.0).exp() * 0.2),
        "tich" => mk(0.05, &mut |t, w| (tau * 900.0 * t).sin() * (-t * 70.0).exp() * 0.3 + w * (-t * 90.0).exp() * 0.1),
        "mua" => mk(3.0, &mut |_, w| { lp += (w - lp) * 0.38; lp * 0.3 }),
        _ => mk(0.45, &mut |t, w| { lp += (w - lp) * 0.32; lp * 0.9 * (-t * 13.0).exp() }),
    };
    if k == "mua" { let n = d.len(); let f = 2000; for i in 0..f { let a = i as f32 / f as f32; d[i] = d[i] * a.sqrt() + d[n - f + i] * (1.0 - a).sqrt(); } d.truncate(n - f); }
    Pcm { d, sr: R }
}
#[test]
fn clip_ok() {
    // mọi câu đều nằm trong gói và giải ra đúng độ dài
    let l = lengths(); let mut k: Vec<_> = l.iter().collect(); k.sort_by(|a, b| a.0.cmp(b.0));
    for (n, t) in k.iter().step_by(97) { let s = mp3(&voice(stem(n)).expect("thiếu câu")); assert!((s.d.len() as f32 / s.sr - **t).abs() < 0.2, "{n}"); let m = s.d.iter().fold(0f32, |a, b| a.max(b.abs())); assert!(m > 0.1 && m < 1.3, "{n} {m}"); }
    for n in ["chuong,880,1320", "coi", "rung", "huyt", "sua", "thich", "tich", "mua", "xoang"] { assert!(synth(n).d.iter().all(|x| x.abs() < 1.5), "{n}"); }
    assert!(wav(&crate::kho::get("tieng/street.wav").unwrap()).d.len() > 400000);
}
