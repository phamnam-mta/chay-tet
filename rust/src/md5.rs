//! Tên tệp giọng đọc đặt theo md5 của câu.
pub fn hex(d: &[u8]) -> String {
    const S: [[u32; 4]; 4] = [[7, 12, 17, 22], [5, 9, 14, 20], [4, 11, 16, 23], [6, 10, 15, 21]];
    let mut h = [0x67452301u32, 0xefcdab89, 0x98badcfe, 0x10325476];
    let mut m = d.to_vec(); m.push(128); while m.len() % 64 != 56 { m.push(0); } m.extend((d.len() as u64 * 8).to_le_bytes());
    for c in m.chunks(64) {
        let w: Vec<u32> = c.chunks(4).map(|b| u32::from_le_bytes([b[0], b[1], b[2], b[3]])).collect(); let [mut a, mut b, mut e, mut f] = h;
        for i in 0..64 {
            let (g, k) = match i / 16 { 0 => ((b & e) | (!b & f), i), 1 => ((f & b) | (!f & e), (5 * i + 1) % 16), 2 => (b ^ e ^ f, (3 * i + 5) % 16), _ => (e ^ (b | !f), 7 * i % 16) };
            let t = (((i + 1) as f64).sin().abs() * 4294967296.0) as u32; let x = a.wrapping_add(g).wrapping_add(t).wrapping_add(w[k]);
            a = f; f = e; e = b; b = b.wrapping_add(x.rotate_left(S[i / 16][i % 4]));
        }
        for (x, y) in h.iter_mut().zip([a, b, e, f]) { *x = x.wrapping_add(y); }
    }
    h.iter().flat_map(|x| x.to_le_bytes()).map(|b| format!("{b:02x}")).collect()
}
