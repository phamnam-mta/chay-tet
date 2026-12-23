//! Lưu ván: tệp trong thư mục người dùng, hoặc bộ nhớ trình duyệt.
#[cfg(not(target_arch = "wasm32"))]
mod nat {
    use std::sync::Mutex; use std::collections::HashMap;
    static R: Mutex<Option<HashMap<i64, String>>> = Mutex::new(None);
    fn dir() -> Option<std::path::PathBuf> { super::file().map(|f| f.with_file_name("chaytet")) }
    pub fn get(n: &str) -> String { dir().and_then(|d| std::fs::read_to_string(d.join(n)).ok()).unwrap_or_default() }
    pub fn put(n: &str, t: &str) { if let Some(d) = dir() { let _ = std::fs::create_dir_all(&d); let (f, q) = (d.join(n), d.join(format!("{n}.tmp"))); if std::fs::write(&q, t).is_ok() { let _ = std::fs::rename(q, f); } } }
    pub fn now() -> f64 { std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs_f64()).unwrap_or(0.0) }
    /// gửi câu hỏi tới máy chủ trung gian bằng lệnh curl có sẵn của hệ điều hành
    pub fn post(url: &str, body: &str) -> i64 {
        static N: std::sync::atomic::AtomicI64 = std::sync::atomic::AtomicI64::new(1); let id = N.fetch_add(1, std::sync::atomic::Ordering::Relaxed); let (u, b) = (url.to_string(), body.to_string());
        std::thread::spawn(move || { use std::io::Write; let r = (|| -> Option<String> { if !u.starts_with("https://") && !u.starts_with("http://127.0.0.1") { return None; }
            let mut c = std::process::Command::new("curl").args(["-sf", "-m", "12", "-H", "Content-Type: application/json", "--data-binary", "@-", "--", &u]).stdin(std::process::Stdio::piped()).stdout(std::process::Stdio::piped()).stderr(std::process::Stdio::null()).spawn().ok()?;
            c.stdin.take()?.write_all(b.as_bytes()).ok()?; let o = c.wait_with_output().ok()?; String::from_utf8(o.stdout).ok() })().unwrap_or_default(); R.lock().unwrap().get_or_insert_default().insert(id, r); }); id
    }
    pub fn open(url: &str) { if !url.starts_with("https://") { return; } let (c, a): (&str, &[&str]) = if cfg!(windows) { ("rundll32", &["url.dll,FileProtocolHandler"]) } else { ("xdg-open", &[]) }; let _ = std::process::Command::new(c).args(a).arg(url).spawn(); }
    pub fn reply(id: i64) -> Option<String> { R.lock().unwrap().get_or_insert_default().remove(&id) }
}
#[cfg(not(target_arch = "wasm32"))]
pub use nat::*;
#[cfg(not(target_arch = "wasm32"))]
fn file() -> Option<std::path::PathBuf> {
    let e = |k: &str| std::env::var_os(k).map(std::path::PathBuf::from);
    Some(e("APPDATA").or_else(|| e("XDG_DATA_HOME")).or_else(|| e("HOME").map(|h| h.join(".local/share")))?.join("chaytet-rust.json"))
}
#[cfg(not(target_arch = "wasm32"))]
pub fn load() -> String { file().and_then(|f| std::fs::read_to_string(f).ok()).unwrap_or_default() }
#[cfg(not(target_arch = "wasm32"))]
pub fn save(s: &str) { if let Some(f) = file() { if let Some(d) = f.parent() { let _ = std::fs::create_dir_all(d); } let t = f.with_extension("tmp"); if std::fs::write(&t, s).is_ok() { let _ = std::fs::rename(t, f); } } }
#[cfg(target_arch = "wasm32")]
#[link(wasm_import_module = "env")]
extern "C" { fn ct_save(p: *const u8, n: i32); fn ct_load(p: *mut u8, max: i32) -> i32; }
#[cfg(target_arch = "wasm32")]
pub fn load() -> String { let mut b = vec![0u8; 65536]; let n = unsafe { ct_load(b.as_mut_ptr(), 65536) }; b.truncate(n.max(0) as usize); String::from_utf8(b).unwrap_or_default() }
#[cfg(target_arch = "wasm32")]
pub fn save(s: &str) { unsafe { ct_save(s.as_ptr(), s.len() as i32) } }
