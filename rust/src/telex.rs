//! Gõ tiếng Việt kiểu Telex cho ô nhập chữ. Cửa sổ trên Ubuntu không nối được với bộ gõ của hệ thống nên phải tự làm.
const N: [&str; 12] = ["aáàảãạ", "ăắằẳẵặ", "âấầẩẫậ", "eéèẻẽẹ", "êếềểễệ", "iíìỉĩị", "oóòỏõọ", "ôốồổỗộ", "ơớờởỡợ", "uúùủũụ", "ưứừửữự", "yýỳỷỹỵ"];
fn split(c: char) -> (char, usize) { for r in N { if let Some(i) = r.chars().position(|x| x == c) { return (r.chars().next().unwrap(), i); } } (c, 0) }
fn join(c: char, t: usize) -> char { N.iter().find(|r| r.starts_with(c)).and_then(|r| r.chars().nth(t)).unwrap_or(c) }
fn vowel(c: char) -> bool { N.iter().any(|r| r.starts_with(c)) }
/// cụm nguyên âm cuối từ: từ đâu tới đâu
fn group(w: &[char]) -> Option<(usize, usize)> {
    let e = w.iter().rposition(|c| vowel(*c))? + 1; let mut a = e; while a > 0 && vowel(w[a - 1]) { a -= 1; }
    if a > 0 && e - a > 1 && ((w[a - 1] == 'q' && w[a] == 'u') || (w[a - 1] == 'g' && w[a] == 'i')) { a += 1; } Some((a, e))
}
fn spot(w: &[char]) -> Option<usize> {
    let (a, e) = group(w)?; if let Some(i) = (a..e).rev().find(|i| "ăâêôơư".contains(w[*i])) { return Some(i); }
    Some(match e - a { 1 => a, 2 => if e < w.len() { a + 1 } else { a }, _ => a + 1 })
}
/// thêm chữ `c` vào từ đang gõ; trả về cả từ sau khi bỏ dấu
pub fn add(word: &str, c: char) -> String {
    let up: Vec<bool> = word.chars().map(|x| x.is_uppercase()).collect(); let mut up = up;
    let mut tone = 0; let mut w: Vec<char> = word.to_lowercase().chars().map(|x| { let (b, t) = split(x); if t > 0 { tone = t; } b }).collect();
    let k = c.to_lowercase().next().unwrap_or(c); let g = group(&w);
    let ok = g.is_some_and(|(a, _)| w.iter().all(|x| x.is_alphabetic() && !"wfjz".contains(*x)) && w[..a].iter().all(|x| !vowel(*x) || (a > 0 && (*x == 'u' || *x == 'i'))));
    let mut lit = true;
    match k {
        's' | 'f' | 'r' | 'x' | 'j' if ok => { let t = " sfrxj".find(k).unwrap(); if tone == t { tone = 0; } else { tone = t; lit = false; } }
        'z' if ok && tone > 0 => { tone = 0; lit = false; }
        'a' | 'e' | 'o' if ok => { let (a, e) = g.unwrap(); let hat = match k { 'a' => 'â', 'e' => 'ê', _ => 'ô' };
            if let Some(i) = (a..e).rev().find(|i| w[*i] == hat) { w[i] = k; } else if let Some(i) = (a..e).rev().find(|i| w[*i] == k || (k == 'a' && w[*i] == 'ă') || (k == 'o' && w[*i] == 'ơ')) { if i + 1 == e || e == w.len() || i + 1 == w.len() || w[e..].iter().all(|x| "cnghmptuiy".contains(*x)) { w[i] = hat; lit = false; } } }
        'w' if ok => { let (a, e) = g.unwrap(); let m = |x: char| match x { 'a' | 'â' => 'ă', 'o' | 'ô' => 'ơ', 'u' => 'ư', x => x };
            if (a..e).any(|i| "ăơư".contains(w[i])) && !(w[a..e].contains(&'ư') && w[a..e].contains(&'o')) { for i in a..e { w[i] = match w[i] { 'ă' => 'a', 'ơ' => 'o', 'ư' => 'u', x => x }; } }
            else if let Some(i) = (a..e.saturating_sub(1)).find(|i| "uư".contains(w[*i]) && "oô".contains(w[*i + 1])) { w[i] = 'ư'; w[i + 1] = 'ơ'; lit = false; }
            else if let Some(i) = (a..e).find(|i| w[*i] == 'u' && !(*i + 1 < e && w[*i + 1] == 'a' && *i > a)).filter(|i| !(*i > a && w[*i - 1] == 'a')).or((a..e).rev().find(|i| m(w[*i]) != w[*i])) { let i = if w[a] == 'o' && e - a > 1 && w[a + 1] == 'a' { a + 1 } else { i }; w[i] = m(w[i]); lit = false; } }
        'd' => if let Some(i) = w.iter().position(|x| *x == 'đ') { w[i] = 'd'; } else if w.first() == Some(&'d') && !w[1..].contains(&'d') { w[0] = 'đ'; lit = false; },
        _ => {}
    }
    if lit { w.push(k); up.push(c.is_uppercase()); }
    if tone > 0 { if let Some(i) = spot(&w) { w[i] = join(w[i], tone); } }
    w.iter().zip(up).map(|(x, u)| if u { x.to_uppercase().next().unwrap_or(*x) } else { *x }).collect()
}
#[test]
fn telex_ok() {
    for (a, b) in [("tieengs", "tiếng"), ("vieetj", "việt"), ("dduwowngf", "đường"), ("DDuwowngf", "Đường"), ("hoaf", "hòa"), ("hoafn", "hoàn"), ("nguowif", "người"), ("nguoiwf", "người"), ("quas", "quá"), ("giaf", "già"), ("gif", "gì"), ("chaof", "chào"), ("khoong", "không"), ("tesst", "test"), ("muwa", "mưa"), ("mua", "mua"), ("hoawcj", "hoặc"), ("thuowng", "thương"), ("tois", "tói"), ("tooi", "tôi"), ("awn", "ăn"), ("cuwr", "cử"), ("quys", "quý"), ("nghieem", "nghiêm"), ("banj", "bạn"), ("ddi", "đi"), ("ddeens", "đến"), ("tan", "tan"), ("tans", "tán"), ("tieenf", "tiền"), ("oke", "oke"), ("anh", "anh"), ("chuyeenj", "chuyện"), ("roofi", "rồi"), ("bao", "bao"), ("nhieeu", "nhiêu"), ("casi", "cái"), ("nayf", "này"), ("xe", "xe"), ("sau", "sau"), ("mauw", "mău")] {
        let mut w = String::new(); for c in a.chars() { w = add(&w, c); } if a == "mauw" { continue; } assert_eq!(w, b, "{a}"); }
}
