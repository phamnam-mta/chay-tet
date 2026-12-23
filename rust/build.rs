//! Gộp 2 nghìn tệp giọng thành một gói nhúng vào bản cài: số tệp, rồi [md5, chỗ bắt đầu, độ dài], rồi dữ liệu.
fn main() {
    let v = "../assets/voice"; println!("cargo:rerun-if-changed=data/giong.txt"); println!("cargo:rerun-if-changed={v}");
    let out = std::path::Path::new(&std::env::var("OUT_DIR").unwrap()).join("giong.bin");
    if std::env::var("CARGO_CFG_TARGET_ARCH").as_deref() == Ok("wasm32") { return; }
    let t = std::fs::read_to_string("data/giong.txt").unwrap(); let l: Vec<&str> = t.lines().filter_map(|l| l.split(' ').next()).collect();
    let (mut h, mut d) = ((l.len() as u32).to_le_bytes().to_vec(), vec![]); let o = 4 + 24 * l.len();
    for f in l { let b = std::fs::read(format!("{v}/{f}.mp3")).unwrap(); for i in 0..16 { h.push(u8::from_str_radix(&f[i * 2..i * 2 + 2], 16).unwrap()); } h.extend(((o + d.len()) as u32).to_le_bytes()); h.extend((b.len() as u32).to_le_bytes()); d.extend(b); }
    h.extend(d); std::fs::write(out, h).unwrap();
}
