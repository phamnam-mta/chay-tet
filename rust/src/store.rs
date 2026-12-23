//! Lưu ván: tệp trong thư mục người dùng, hoặc bộ nhớ trình duyệt.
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
