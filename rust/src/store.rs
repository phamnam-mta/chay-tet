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
pub fn event() -> Option<String> { None }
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
mod web {
    // mọi thứ trả về chữ hay dữ liệu đều nằm trong `box` bên trang, rồi chép sang bằng ct_box
    #[link(wasm_import_module = "env")]
    extern "C" { fn ct_get(p: *const u8, n: i32) -> i32; fn ct_put(p: *const u8, n: i32, v: *const u8, m: i32); fn ct_box(p: *mut u8); fn ct_now() -> f64; fn ct_post_http(u: *const u8, n: i32, b: *const u8, m: i32) -> i32; fn ct_reply(id: i32) -> i32; fn ct_js(p: *const u8, n: i32) -> i32; fn ct_open(p: *const u8, n: i32); fn ct_fetch(p: *const u8, n: i32) -> i32; fn ct_event() -> i32; }
    fn grab(n: i32) -> Vec<u8> { let mut b = vec![0u8; n.max(0) as usize]; if n > 0 { unsafe { ct_box(b.as_mut_ptr()) } } b }
    fn text(n: i32) -> String { String::from_utf8(grab(n)).unwrap_or_default() }
    pub fn get(n: &str) -> String { text(unsafe { ct_get(n.as_ptr(), n.len() as i32) }) }
    pub fn put(n: &str, t: &str) { unsafe { ct_put(n.as_ptr(), n.len() as i32, t.as_ptr(), t.len() as i32) } }
    pub fn now() -> f64 { unsafe { ct_now() } }
    pub fn post(u: &str, b: &str) -> i64 { unsafe { ct_post_http(u.as_ptr(), u.len() as i32, b.as_ptr(), b.len() as i32) as i64 } }
    pub fn reply(id: i64) -> Option<String> { let n = unsafe { ct_reply(id as i32) }; (n >= 0).then(|| text(n)) }
    /// chạy một câu lệnh trong trang, trả về JSON
    pub fn js(c: &str) -> Option<String> { let n = unsafe { ct_js(c.as_ptr(), c.len() as i32) }; (n >= 0).then(|| text(n)) }
    pub fn open(u: &str) { if u.starts_with("https://") { unsafe { ct_open(u.as_ptr(), u.len() as i32) } } }
    /// None: đang tải hoặc không có
    pub fn fetch(n: &str) -> Option<Vec<u8>> { let k = unsafe { ct_fetch(n.as_ptr(), n.len() as i32) }; (k >= 0).then(|| grab(k)) }
    /// việc trang gửi vào: câu trả lời AI, thẻ bị ẩn
    pub fn event() -> Option<String> { let n = unsafe { ct_event() }; (n >= 0).then(|| text(n)) }
}
#[cfg(target_arch = "wasm32")]
pub use web::*;
#[cfg(target_arch = "wasm32")]
pub fn load() -> String { get("xe") }
#[cfg(target_arch = "wasm32")]
pub fn save(s: &str) { put("xe", s) }
