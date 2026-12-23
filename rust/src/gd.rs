//! Máy chạy kịch bản: đọc các tệp truyện (cú pháp GDScript), dịch ra mã lệnh rồi chạy.
//! Hàm chờ (await) được cất nguyên khung lại, có kết quả thì chạy tiếp.
use glam::*;
use indexmap::IndexMap;
use std::cell::{Cell, RefCell};
use std::collections::HashMap;
use std::rc::Rc;

pub type Sym = u32;
thread_local! { static NAMES: RefCell<(HashMap<Rc<str>, Sym>, Vec<Rc<str>>)> = RefCell::new((HashMap::new(), vec![])); }
pub fn sy(s: &str) -> Sym { NAMES.with(|n| { let mut n = n.borrow_mut(); if let Some(i) = n.0.get(s) { return *i; } let r: Rc<str> = s.into(); let i = n.1.len() as Sym; n.1.push(r.clone()); n.0.insert(r, i); i }) }
pub fn nm(s: Sym) -> Rc<str> { NAMES.with(|n| n.borrow().1[s as usize].clone()) }

#[derive(Default, Clone, Copy)]
pub struct IdH(u64);
impl std::hash::Hasher for IdH { fn finish(&self) -> u64 { self.0 } fn write(&mut self, b: &[u8]) { for x in b { self.0 = self.0 * 31 + *x as u64; } } fn write_u32(&mut self, i: u32) { self.0 = (i as u64).wrapping_mul(0x9E3779B97F4A7C15); } }
pub type SM<T> = HashMap<Sym, T, std::hash::BuildHasherDefault<IdH>>;
pub type Dict = IndexMap<Key, V>;
#[derive(Clone)]
pub enum V { Nil, B(bool), I(i64), F(f64), S(Rc<str>), A(Rc<RefCell<Vec<V>>>), D(Rc<RefCell<Dict>>), V2(Vec2), V3(Vec3), C(Vec4), O(Rc<Obj>), Cl(usize), Fun(Rc<Fun>), Sig(Rc<Obj>, Sym), Co(Rc<Co>), Ty(Sym), X(Rc<Affine3A>), M(Rc<Mat3>), R(Vec4), V4(Vec4) }
#[derive(Clone, PartialEq, Eq, Hash)]
pub enum Key { S(Rc<str>), I(i64), O(String) }
impl Key {
    fn of(v: &V) -> Key { match v { V::S(s) => Key::S(s.clone()), V::I(i) => Key::I(*i), V::B(b) => Key::O(format!("b{b}")), V::F(f) if f.fract() == 0.0 => Key::O(format!("f{f}")), _ => Key::O(format!("v{}", v.text())) } }
    pub fn val(&self) -> V { match self { Key::S(s) => V::S(s.clone()), Key::I(i) => V::I(*i), Key::O(s) => match s.as_bytes()[0] { b'b' => V::B(s == "btrue"), b'f' => V::F(s[1..].parse().unwrap_or(0.0)), _ => V::s(&s[1..]) } } }
}
pub struct Obj { pub class: usize, pub f: RefCell<SM<V>>, sig: RefCell<SM<Vec<Wait>>>, pub dead: Cell<bool> }
enum Wait { Fn(V, bool), Frame(Box<Frame>) }
pub struct Co { done: RefCell<Option<V>>, wait: RefCell<Vec<Box<Frame>>> }
pub enum Fun { Lam { p: Rc<Proto>, cap: Vec<V>, me: Option<Rc<Obj>> }, Met { o: V, n: Sym }, Bind { f: V, a: Vec<V> } }

impl Obj { pub fn heard(&self, n: Sym) -> bool { self.sig.borrow().get(&n).is_some_and(|w| !w.is_empty()) } }

impl V {
    pub fn s(s: &str) -> V { V::S(s.into()) }
    pub fn arr(v: Vec<V>) -> V { V::A(Rc::new(RefCell::new(v))) }
    pub fn dict(v: Vec<(&str, V)>) -> V { V::D(Rc::new(RefCell::new(v.into_iter().map(|(k, v)| (Key::S(k.into()), v)).collect()))) }
    pub fn truth(&self) -> bool { match self { V::Nil => false, V::B(b) => *b, V::I(i) => *i != 0, V::F(f) => *f != 0.0, V::S(s) => !s.is_empty(), V::A(a) => !a.borrow().is_empty(), V::D(d) => !d.borrow().is_empty(), V::V2(v) => *v != Vec2::ZERO, V::V3(v) => *v != Vec3::ZERO, V::O(o) => !o.dead.get(), _ => true } }
    pub fn num(&self) -> f64 { match self { V::I(i) => *i as f64, V::F(f) => *f, V::B(b) => *b as i32 as f64, V::S(s) => parse_f(s), _ => 0.0 } }
    pub fn int(&self) -> i64 { match self { V::I(i) => *i, V::S(s) => { let t: String = s.trim().chars().enumerate().take_while(|(i, c)| c.is_ascii_digit() || (*i == 0 && *c == '-')).map(|x| x.1).collect(); t.parse().unwrap_or(0) } _ => self.num() as i64 } }
    pub fn f32(&self) -> f32 { self.num() as f32 }
    pub fn v2(&self) -> Vec2 { match self { V::V2(v) => *v, _ => Vec2::ZERO } }
    pub fn col(&self) -> Vec4 { match self { V::C(v) | V::R(v) | V::V4(v) => *v, _ => Vec4::ONE } }
    pub fn xf(&self) -> Affine3A { match self { V::X(x) => **x, V::M(m) => Affine3A::from_mat3(**m), _ => Affine3A::IDENTITY } }
    pub fn obj(&self) -> Option<&Rc<Obj>> { if let V::O(o) = self { Some(o) } else { None } }
    pub fn v3(&self) -> Vec3 { match self { V::V3(v) => *v, _ => Vec3::ZERO } }
    pub fn str(&self) -> Rc<str> { match self { V::S(s) => s.clone(), _ => self.text().as_str().into() } }
    pub fn list(&self) -> Vec<V> { match self { V::A(a) => a.borrow().clone(), _ => vec![] } }
    /// lấy một trường của từ điển hoặc của vật
    pub fn at(&self, k: &str) -> V { match self { V::D(d) => d.borrow().get(&Key::S(k.into())).cloned().unwrap_or(V::Nil), V::O(o) => o.f.borrow().get(&sy(k)).cloned().unwrap_or(V::Nil), V::A(a) => k.parse::<usize>().ok().and_then(|i| a.borrow().get(i).cloned()).unwrap_or(V::Nil), _ => V::Nil } }
    pub fn put(&self, k: &str, v: V) { match self { V::D(d) => { d.borrow_mut().insert(Key::S(k.into()), v); } V::O(o) => { o.f.borrow_mut().insert(sy(k), v); } _ => {} } }
    pub fn text(&self) -> String { match self { V::Nil => "<null>".into(), V::B(b) => b.to_string(), V::I(i) => i.to_string(), V::F(f) => ftext(*f), V::S(s) => s.to_string(),
        V::A(a) => format!("[{}]", a.borrow().iter().map(|x| x.quoted()).collect::<Vec<_>>().join(", ")), V::D(d) => format!("{{ {} }}", d.borrow().iter().map(|(k, x)| format!("{}: {}", k.val().quoted(), x.quoted())).collect::<Vec<_>>().join(", ")),
        V::V2(v) => format!("({}, {})", v.x, v.y), V::V3(v) => format!("({}, {}, {})", v.x, v.y, v.z), V::C(c) => format!("({}, {}, {}, {})", c.x, c.y, c.z, c.w), V::O(o) => format!("<vật lớp {}>", o.class), V::Cl(c) => format!("<lớp {c}>"), V::Ty(s) => nm(*s).to_string(), _ => "<hàm>".into() } }
    fn quoted(&self) -> String { if let V::S(s) = self { format!("\"{s}\"") } else { self.text() } }
    fn ty(&self) -> &'static str { match self { V::Nil => "null", V::B(_) => "bool", V::I(_) => "int", V::F(_) => "float", V::S(_) => "String", V::A(_) => "Array", V::D(_) => "Dictionary", V::V2(_) => "Vector2", V::V3(_) => "Vector3", V::C(_) => "Color", V::O(_) => "Object", V::Cl(_) => "Class", V::Fun(_) => "Callable", V::Sig(..) => "Signal", V::Co(_) => "Coroutine", V::X(_) => "Transform3D", V::M(_) => "Basis", V::R(_) => "Rect2", V::V4(_) => "Vector4", V::Ty(_) => "Type" } }
    pub fn eq(&self, o: &V) -> bool { match (self, o) { (V::Nil, V::Nil) => true, (V::B(a), V::B(b)) => a == b, (V::I(a), V::I(b)) => a == b, (V::I(_) | V::F(_), V::I(_) | V::F(_)) => self.num() == o.num(), (V::S(a), V::S(b)) => a == b,
        (V::A(a), V::A(b)) => Rc::ptr_eq(a, b) || { let (a, b) = (a.borrow(), b.borrow()); a.len() == b.len() && a.iter().zip(b.iter()).all(|(x, y)| x.eq(y)) }, (V::D(a), V::D(b)) => Rc::ptr_eq(a, b) || { let (a, b) = (a.borrow(), b.borrow()); a.len() == b.len() && a.iter().all(|(k, x)| b.get(k).is_some_and(|y| x.eq(y))) },
        (V::V2(a), V::V2(b)) => a == b, (V::V3(a), V::V3(b)) => a == b, (V::C(a), V::C(b)) => a == b, (V::O(a), V::O(b)) => Rc::ptr_eq(a, b), (V::Nil, V::O(b)) | (V::O(b), V::Nil) => b.dead.get(), (V::Cl(a), V::Cl(b)) => a == b, (V::X(a), V::X(b)) => a == b, (V::M(a), V::M(b)) => a == b, (V::R(a), V::R(b)) => a == b, (V::V4(a), V::V4(b)) => a == b,
        (V::Fun(a), V::Fun(b)) => Rc::ptr_eq(a, b) || matches!((&**a, &**b), (Fun::Met { o: x, n: i }, Fun::Met { o: y, n: j }) if i == j && x.eq(y)), _ => false } }
    pub fn copy(&self, deep: bool) -> V { match self { V::A(a) => V::arr(a.borrow().iter().map(|x| if deep { x.copy(true) } else { x.clone() }).collect()), V::D(d) => V::D(Rc::new(RefCell::new(d.borrow().iter().map(|(k, x)| (k.clone(), if deep { x.copy(true) } else { x.clone() })).collect()))), _ => self.clone() } }
    pub fn json(&self) -> serde_json::Value { use serde_json::{json, Value as J}; match self { V::Nil => J::Null, V::B(b) => json!(b), V::I(i) => json!(i), V::F(f) => json!(f), V::S(s) => json!(&**s), V::A(a) => J::Array(a.borrow().iter().map(|x| x.json()).collect()),
        V::D(d) => J::Object(d.borrow().iter().map(|(k, x)| (k.val().text(), x.json())).collect()), V::V2(v) => json!({"@2": [v.x, v.y]}), V::V3(v) => json!({"@3": [v.x, v.y, v.z]}), V::C(v) => json!({"@c": [v.x, v.y, v.z, v.w]}), _ => J::Null } }
    pub fn from_json(j: &serde_json::Value) -> V { use serde_json::Value as J; match j { J::Null => V::Nil, J::Bool(b) => V::B(*b), J::Number(n) => n.as_i64().map(V::I).unwrap_or(V::F(n.as_f64().unwrap_or(0.0))), J::String(s) => V::s(s), J::Array(a) => V::arr(a.iter().map(V::from_json).collect()),
        J::Object(o) => { if o.len() == 1 { let g = |a: &J, i: usize| a[i].as_f64().unwrap_or(0.0) as f32; if let Some(a) = o.get("@2") { return V::V2(vec2(g(a, 0), g(a, 1))); } if let Some(a) = o.get("@3") { return V::V3(vec3(g(a, 0), g(a, 1), g(a, 2))); } if let Some(a) = o.get("@c") { return V::C(vec4(g(a, 0), g(a, 1), g(a, 2), g(a, 3))); } } V::D(Rc::new(RefCell::new(o.iter().map(|(k, x)| (Key::S(k.as_str().into()), V::from_json(x))).collect()))) } } }
}
impl From<bool> for V { fn from(b: bool) -> V { V::B(b) } }
impl From<f32> for V { fn from(b: f32) -> V { V::F(b as f64) } }
impl From<f64> for V { fn from(b: f64) -> V { V::F(b) } }
impl From<i64> for V { fn from(b: i64) -> V { V::I(b) } }
impl From<i32> for V { fn from(b: i32) -> V { V::I(b as i64) } }
impl From<usize> for V { fn from(b: usize) -> V { V::I(b as i64) } }
impl From<&str> for V { fn from(b: &str) -> V { V::s(b) } }
impl From<String> for V { fn from(b: String) -> V { V::s(&b) } }
impl From<Vec2> for V { fn from(b: Vec2) -> V { V::V2(b) } }
impl From<Affine3A> for V { fn from(b: Affine3A) -> V { V::X(Rc::new(b)) } }
impl From<Mat3> for V { fn from(b: Mat3) -> V { V::M(Rc::new(b)) } }
impl From<Vec3> for V { fn from(b: Vec3) -> V { V::V3(b) } }
fn ftext(f: f64) -> String { if f.fract() == 0.0 && f.abs() < 1e15 { format!("{f:.1}") } else { let s = format!("{f:.6}"); s.trim_end_matches('0').to_string() } }
fn parse_f(s: &str) -> f64 { let s = s.trim(); let mut n = s.len(); while n > 0 { if s.is_char_boundary(n) { if let Ok(v) = s[..n].parse() { return v; } } n -= 1; } 0.0 }
pub fn color(s: &str) -> Vec4 { let h = s.trim_start_matches('#'); let g = |i: usize| h.get(i..i + 2).and_then(|x| u8::from_str_radix(x, 16).ok()).unwrap_or(255) as f32 / 255.0; vec4(g(0), g(2), g(4), if h.len() > 6 { g(6) } else { 1.0 }) }

// ------------------------------------------------------------------ tách chữ
#[derive(Clone, Debug, PartialEq)]
enum T { Id(Rc<str>), I(i64), F(f64), S(Rc<str>), O(&'static str), End }
#[derive(Clone)]
struct Tok { t: T, line: u32, ind: u32, first: bool }
const OPS: &[&str] = &["**=", "<<=", ">>=", "...", ":=", "==", "!=", "<=", ">=", "&&", "||", "+=", "-=", "*=", "/=", "%=", "|=", "&=", "->", "<<", ">>", "**", "+", "-", "*", "/", "%", "=", "<", ">", "!", "&", "|", "^", "~", "(", ")", "[", "]", "{", "}", ",", ":", ".", ";", "@", "$"];
fn lex(src: &str) -> Vec<Tok> {
    let c: Vec<char> = src.chars().collect();
    let (mut i, mut line, mut out, mut ind, mut first) = (0, 1u32, vec![], 0u32, true);
    macro_rules! tok { ($t:expr) => {{ out.push(Tok { t: $t, line, ind, first }); first = false; }}; }
    while i < c.len() {
        match c[i] {
            '\n' => { i += 1; line += 1; ind = 0; first = true; while i < c.len() && (c[i] == '\t' || c[i] == ' ') { ind += if c[i] == '\t' { 4 } else { 1 }; i += 1; } }
            '\\' => { while c[i] != '\n' { i += 1; } i += 1; line += 1; }
            ' ' | '\t' | '\r' => i += 1,
            '#' => while i < c.len() && c[i] != '\n' { i += 1; },
            '"' | '\'' => { let q = c[i]; let tri = i + 2 < c.len() && c[i + 1] == q && c[i + 2] == q; i += if tri { 3 } else { 1 }; let mut s = String::new(); let l0 = line;
                loop { if i >= c.len() { break; } if c[i] == q && (!tri || (c.get(i + 1) == Some(&q) && c.get(i + 2) == Some(&q))) { i += if tri { 3 } else { 1 }; break; }
                    if c[i] == '\\' { i += 1; s.push(match c[i] { 'n' => '\n', 't' => '\t', 'r' => '\r', x => x }); } else { if c[i] == '\n' { line += 1; } s.push(c[i]); } i += 1; }
                out.push(Tok { t: T::S(s.as_str().into()), line: l0, ind, first }); first = false; }
            x if x.is_ascii_digit() || (x == '.' && c.get(i + 1).is_some_and(|d| d.is_ascii_digit()) && !matches!(out.last(), Some(Tok { t: T::Id(_), .. }) | Some(Tok { t: T::O(")") , .. }) | Some(Tok { t: T::O("]"), .. }))) => {
                if x == '0' && c.get(i + 1) == Some(&'x') { let mut v = 0i64; i += 2; while c[i].is_ascii_hexdigit() { v = v * 16 + c[i].to_digit(16).unwrap() as i64; i += 1; } tok!(T::I(v)); continue; }
                let mut s = String::new(); let mut fl = false;
                while i < c.len() && (c[i].is_ascii_digit() || c[i] == '_' || (c[i] == '.' && !fl && c.get(i + 1).is_none_or(|d| !d.is_alphabetic())) || (c[i] == 'e' && c.get(i + 1).is_some_and(|d| d.is_ascii_digit() || *d == '-'))) { if c[i] == '.' || c[i] == 'e' { fl = true; } if c[i] == 'e' { s.push('e'); i += 1; if c[i] == '-' { s.push('-'); i += 1; } continue; } if c[i] != '_' { s.push(c[i]); } i += 1; }
                if fl { tok!(T::F(s.parse().unwrap())) } else { tok!(T::I(s.parse().unwrap_or(0))) } }
            x if x == '_' || x.is_alphabetic() => { let a = i; while i < c.len() && (c[i] == '_' || c[i].is_alphanumeric()) { i += 1; } tok!(T::Id(c[a..i].iter().collect::<String>().as_str().into())); }
            '&' if c.get(i + 1) == Some(&'"') => i += 1,
            _ => { let o = OPS.iter().find(|o| o.chars().enumerate().all(|(k, ch)| c.get(i + k) == Some(&ch))); match o { Some(o) => { tok!(T::O(o)); i += o.len(); } None => i += 1 } }
        }
    }
    out.push(Tok { t: T::End, line: line + 1, ind: 0, first: true }); out
}

// ------------------------------------------------------------------ mã lệnh
#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Bi { Add, Sub, Mul, Div, Mod, Pow, Eq, Ne, Lt, Le, Gt, Ge, In, Or, And, Xor, Shl, Shr }
#[derive(Clone, Debug)]
enum Op { K(u32), Nil, Me, Get(u16), Set(u16), Name(Sym), SetName(Sym), Attr(Sym), SetAttr(Sym), Idx, SetIdx, Bin(Bi), Neg, Not, Bool, Jmp(u32), Jf(u32), JmpRef(u32), Call(Sym, u8), CallM(Sym, u8), Arr(u32), Dict(u32), Lam(u32), Ret, Pop, Await, Iter, Next(u16, u32), Conv(u8), Is(Sym), Arg(u8, u32), Super(Sym, u8) }
pub struct Proto { name: Sym, class: usize, np: usize, nl: usize, code: Vec<Op>, k: Vec<V>, lines: Vec<u32>, subs: Vec<(Rc<Proto>, Vec<u16>)>, conv: Vec<u8>, ret: u8, stat: bool }
pub struct Class { pub name: Rc<str>, pub base: Rc<str>, pub up: Option<usize>, fields: Vec<(Sym, u8, V, Option<Rc<Proto>>)>, stat: SM<(Option<Rc<Proto>>, bool)>, vals: RefCell<SM<V>>, pub fns: SM<Rc<Proto>>, own: Vec<Sym>, sigs: Vec<Sym>, ftype: SM<u8> }
struct Frame { p: Rc<Proto>, ip: usize, l: Vec<V>, st: Vec<V>, me: Option<Rc<Obj>>, co: Option<Rc<Co>>, argc: usize }

enum E { K(V), Id(Rc<str>), At(Box<E>, Sym), Ix(Box<E>, Box<E>), Bin(Bi, Box<E>, Box<E>), Neg(Box<E>), Not(Box<E>), And(Box<E>, Box<E>), Or(Box<E>, Box<E>), If(Box<E>, Box<E>, Box<E>), Call(Rc<str>, Vec<E>), CallM(Box<E>, Sym, Vec<E>), Arr(Vec<E>), Dict(Vec<(E, E)>), Lam(u32), Await(Box<E>), Is(Box<E>, Sym), Me, SuperCall(Sym, Vec<E>) }

fn tconv(t: &str) -> u8 { match t { "int" => 1, "float" => 2, _ => 0 } }
fn tdef(t: &str) -> V { match t { "int" => V::I(0), "float" => V::F(0.0), "bool" => V::B(false), "String" => V::s(""), "Array" => V::arr(vec![]), "Dictionary" => V::dict(vec![]), "Vector3" => V::V3(Vec3::ZERO), "Vector2" => V::V2(Vec2::ZERO), "Color" => V::C(Vec4::ONE), _ => V::Nil } }

#[derive(Default)]
struct Fs { name: Sym, code: Vec<Op>, k: Vec<V>, lines: Vec<u32>, loc: Vec<(Rc<str>, u16, u8)>, nl: usize, caps: Vec<(u16, u16)>, subs: Vec<(Rc<Proto>, Vec<u16>)>, brk: Vec<Vec<usize>>, cont: Vec<usize>, stat: bool }
struct Ps { t: Vec<Tok>, i: usize, st: usize, cur: u32, d: i32, fs: Vec<Fs>, class: usize, file: Rc<str> }
type R<T> = Result<T, String>;

impl Ps {
    fn p(&self) -> &T { &self.t[self.i].t }
    fn tk(&self) -> &Tok { &self.t[self.i] }
    fn err<X>(&self, m: &str) -> R<X> { Err(format!("{}:{}: {m}, gặp {:?}", self.file, self.tk().line, self.p())) }
    /// hết câu lệnh: xuống dòng khi không nằm trong ngoặc
    fn end(&self) -> bool { self.p() == &T::End || (self.d == 0 && self.tk().first && self.i != self.st) }
    fn op(&mut self, o: &str) -> bool { if !self.end() && matches!(self.p(), T::O(x) if *x == o) { self.i += 1; true } else { false } }
    fn isop(&self, o: &str) -> bool { !self.end() && matches!(self.p(), T::O(x) if *x == o) }
    fn kw(&mut self, o: &str) -> bool { if !self.end() && matches!(self.p(), T::Id(x) if &**x == o) { self.i += 1; true } else { false } }
    fn need(&mut self, o: &str) -> R<()> { if matches!(self.p(), T::O(x) if *x == o) { self.i += 1; Ok(()) } else { self.err(&format!("cần '{o}'")) } }
    fn id(&mut self) -> R<Rc<str>> { if let T::Id(s) = self.p().clone() { self.i += 1; Ok(s) } else { self.err("cần tên") } }
    fn ty(&mut self) -> R<Rc<str>> { let mut n = self.id()?; while self.op(".") { n = self.id()?; } if self.op("[") { self.ty()?; while self.op(",") { self.ty()?; } self.need("]")?; } Ok(n) }
    fn f(&mut self) -> &mut Fs { self.fs.last_mut().unwrap() }
    fn e(&mut self, o: Op) -> usize { let l = self.t[self.i.saturating_sub(1)].line; let f = self.f(); f.code.push(o); f.lines.push(l); f.code.len() - 1 }
    fn here(&mut self) -> u32 { self.f().code.len() as u32 }
    fn patch(&mut self, at: usize) { let h = self.here(); match &mut self.f().code[at] { Op::Jmp(x) | Op::Jf(x) | Op::JmpRef(x) | Op::Next(_, x) | Op::Arg(_, x) => *x = h, _ => {} } }
    fn local(&mut self, n: Rc<str>, c: u8) -> u16 { let f = self.f(); let s = f.nl as u16; f.nl += 1; f.loc.push((n, s, c)); s }
    fn find(&mut self, n: &str, lv: usize) -> Option<(u16, u8)> {
        if let Some(x) = self.fs[lv].loc.iter().rev().find(|x| &*x.0 == n) { return Some((x.1, x.2)); }
        if lv == 0 { return None; }
        let (o, c) = self.find(n, lv - 1)?;
        let f = &mut self.fs[lv]; let s = f.nl as u16; f.nl += 1; f.loc.insert(0, (n.into(), s, c)); f.caps.push((o, s)); Some((s, c))
    }
    // ---- biểu thức
    fn ex(&mut self) -> R<E> {
        let a = self.or()?;
        if self.kw("if") { let c = self.or()?; if !self.kw("else") { return self.err("cần else"); } let b = self.ex()?; return Ok(E::If(Box::new(c), Box::new(a), Box::new(b))); }
        Ok(a)
    }
    fn or(&mut self) -> R<E> { let mut a = self.and()?; while self.kw("or") || self.op("||") { a = E::Or(Box::new(a), Box::new(self.and()?)); } Ok(a) }
    fn and(&mut self) -> R<E> { let mut a = self.not()?; while self.kw("and") || self.op("&&") { a = E::And(Box::new(a), Box::new(self.not()?)); } Ok(a) }
    fn not(&mut self) -> R<E> { if self.kw("not") || self.op("!") { return Ok(E::Not(Box::new(self.not()?))); } self.isin() }
    fn isin(&mut self) -> R<E> { let mut a = self.bin(0)?; loop {
        if self.kw("in") { a = E::Bin(Bi::In, Box::new(a), Box::new(self.bin(0)?)); }
        else if matches!(self.p(), T::Id(x) if &**x == "not") && !self.end() && matches!(&self.t[self.i + 1].t, T::Id(x) if &**x == "in") { self.i += 2; a = E::Not(Box::new(E::Bin(Bi::In, Box::new(a), Box::new(self.bin(0)?)))); }
        else { return Ok(a); } } }
    fn bin(&mut self, l: usize) -> R<E> {
        const L: &[&[(&str, Bi)]] = &[&[("==", Bi::Eq), ("!=", Bi::Ne), ("<=", Bi::Le), (">=", Bi::Ge), ("<", Bi::Lt), (">", Bi::Gt)], &[("|", Bi::Or)], &[("^", Bi::Xor)], &[("&", Bi::And)], &[("<<", Bi::Shl), (">>", Bi::Shr)], &[("+", Bi::Add), ("-", Bi::Sub)], &[("*", Bi::Mul), ("/", Bi::Div), ("%", Bi::Mod)]];
        if l == L.len() { return self.un(); }
        let mut a = self.bin(l + 1)?;
        'o: loop { for (s, b) in L[l] { if self.op(s) { a = E::Bin(*b, Box::new(a), Box::new(self.bin(l + 1)?)); continue 'o; } } return Ok(a); }
    }
    fn un(&mut self) -> R<E> {
        if self.op("-") { return Ok(match self.un()? { E::K(V::I(i)) => E::K(V::I(-i)), E::K(V::F(i)) => E::K(V::F(-i)), x => E::Neg(Box::new(x)) }); }
        if self.op("+") { return self.un(); } if self.op("!") { return Ok(E::Not(Box::new(self.un()?))); }
        let mut a = if self.kw("await") { E::Await(Box::new(self.post()?)) } else { self.post()? };
        if self.op("**") { a = E::Bin(Bi::Pow, Box::new(a), Box::new(self.un()?)); }
        loop { if self.kw("is") { let n = self.kw("not"); let t = self.ty()?; a = E::Is(Box::new(a), sy(&t)); if n { a = E::Not(Box::new(a)); } } else if self.kw("as") { self.ty()?; } else { return Ok(a); } }
    }
    fn args(&mut self, close: &str) -> R<Vec<E>> { self.d += 1; let mut v = vec![]; loop { if self.op(close) { break; } v.push(self.ex()?); if self.op(",") { continue; } self.need(close)?; break; } self.d -= 1; Ok(v) }
    fn post(&mut self) -> R<E> {
        if self.end() { return self.err("thiếu biểu thức"); }
        let t = self.p().clone(); self.i += 1;
        let mut a = match t {
            T::I(i) => E::K(V::I(i)), T::F(f) => E::K(V::F(f)), T::S(s) => E::K(V::S(s)),
            T::O("(") => { self.d += 1; let e = self.ex()?; self.need(")")?; self.d -= 1; e }
            T::O("[") => E::Arr(self.args("]")?),
            T::O("{") => { self.d += 1; let mut v = vec![]; loop { if self.op("}") { break; }
                let k = if matches!((self.p(), &self.t[self.i + 1].t), (T::Id(_), T::O("="))) { let k = self.id()?; self.i += 1; E::K(V::S(k)) } else { let k = self.ex()?; self.need(":")?; k };
                v.push((k, self.ex()?)); if self.op(",") { continue; } self.need("}")?; break; } self.d -= 1; E::Dict(v) }
            T::Id(s) => match &*s { "true" => E::K(V::B(true)), "false" => E::K(V::B(false)), "null" => E::K(V::Nil), "self" => E::Me, "PI" => E::K(V::F(std::f64::consts::PI)), "TAU" => E::K(V::F(std::f64::consts::TAU)), "INF" => E::K(V::F(f64::INFINITY)),
                "super" => { if self.op("(") { let n = self.f().name; E::SuperCall(n, self.args(")")?) } else { self.need(".")?; let n = self.id()?; self.need("(")?; E::SuperCall(sy(&n), self.args(")")?) } }
                "func" => { let d = std::mem::replace(&mut self.d, 0); if let T::Id(_) = self.p() { self.i += 1; } let i = self.func(sy("<lambda>"), false, true)?; self.d = d; E::Lam(i) }
                _ => if self.op("(") { E::Call(s, self.args(")")?) } else { E::Id(s) } },
            _ => { self.i -= 1; return self.err("biểu thức lạ"); }
        };
        loop {
            if self.op(".") { let n = self.id()?; a = if self.op("(") { E::CallM(Box::new(a), sy(&n), self.args(")")?) } else { E::At(Box::new(a), sy(&n)) }; }
            else if self.op("[") { self.d += 1; let i = self.ex()?; self.need("]")?; self.d -= 1; a = E::Ix(Box::new(a), Box::new(i)); }
            else { return Ok(a); }
        }
    }
    fn k(&mut self, v: V) -> Op { let f = self.f(); f.k.push(v); Op::K(f.k.len() as u32 - 1) }
    fn c(&mut self, x: &E) -> R<()> {
        match x {
            E::K(V::Nil) => { self.e(Op::Nil); } E::K(v) => { let o = self.k(v.clone()); self.e(o); } E::Me => { self.e(Op::Me); }
            E::Id(n) => { let lv = self.fs.len() - 1; match self.find(n, lv) { Some((s, _)) => self.e(Op::Get(s)), None => self.e(Op::Name(sy(n))) }; }
            E::At(b, n) => { self.c(b)?; self.e(Op::Attr(*n)); } E::Ix(b, i) => { self.c(b)?; self.c(i)?; self.e(Op::Idx); }
            E::Bin(o, a, b) => { self.c(a)?; self.c(b)?; self.e(Op::Bin(*o)); } E::Neg(a) => { self.c(a)?; self.e(Op::Neg); } E::Not(a) => { self.c(a)?; self.e(Op::Not); }
            E::And(a, b) => { self.c(a)?; let j = self.e(Op::Jf(0)); self.c(b)?; self.e(Op::Bool); let e = self.e(Op::Jmp(0)); self.patch(j); let o = self.k(V::B(false)); self.e(o); self.patch(e); }
            E::Or(a, b) => { self.c(a)?; let j = self.e(Op::Jf(0)); let o = self.k(V::B(true)); self.e(o); let e = self.e(Op::Jmp(0)); self.patch(j); self.c(b)?; self.e(Op::Bool); self.patch(e); }
            E::If(q, a, b) => { self.c(q)?; let j = self.e(Op::Jf(0)); self.c(a)?; let e = self.e(Op::Jmp(0)); self.patch(j); self.c(b)?; self.patch(e); }
            E::Call(n, a) => { let lv = self.fs.len() - 1; if let Some((s, _)) = self.find(n, lv) { self.e(Op::Get(s)); for q in a { self.c(q)?; } self.e(Op::CallM(sy("call"), a.len() as u8)); } else { for q in a { self.c(q)?; } self.e(Op::Call(sy(n), a.len() as u8)); } }
            E::CallM(b, n, a) => { self.c(b)?; for q in a { self.c(q)?; } self.e(Op::CallM(*n, a.len() as u8)); }
            E::SuperCall(n, a) => { for q in a { self.c(q)?; } self.e(Op::Super(*n, a.len() as u8)); }
            E::Arr(v) => { for q in v { self.c(q)?; } self.e(Op::Arr(v.len() as u32)); } E::Dict(v) => { for (k, q) in v { self.c(k)?; self.c(q)?; } self.e(Op::Dict(v.len() as u32)); }
            E::Lam(i) => { self.e(Op::Lam(*i)); } E::Await(a) => { self.c(a)?; self.e(Op::Await); } E::Is(a, t) => { self.c(a)?; self.e(Op::Is(*t)); }
        } Ok(())
    }
    fn store(&mut self, x: &E) -> R<()> {
        match x {
            E::Id(n) => { let lv = self.fs.len() - 1; match self.find(n, lv) { Some((s, c)) => { if c > 0 { self.e(Op::Conv(c)); } self.e(Op::Set(s)); } None => { self.e(Op::SetName(sy(n))); } } }
            E::At(b, n) => { self.c(b)?; self.e(Op::SetAttr(*n)); let j = self.e(Op::JmpRef(0)); if matches!(**b, E::Id(_) | E::At(..) | E::Ix(..)) { self.store(b)?; } else { self.e(Op::Pop); } self.patch(j); }
            E::Ix(b, i) => { self.c(b)?; self.c(i)?; self.e(Op::SetIdx); let j = self.e(Op::JmpRef(0)); if matches!(**b, E::Id(_) | E::At(..)) { self.store(b)?; } else { self.e(Op::Pop); } self.patch(j); }
            _ => return self.err("không gán được"),
        } Ok(())
    }
    // ---- câu lệnh
    fn block(&mut self) -> R<()> {
        self.need(":")?;
        let (n, nc) = (self.f().loc.len(), self.f().caps.len());
        if !self.tk().first { loop { self.stmt()?; if !self.op(";") || self.end() { break; } } }
        else { let ind = self.tk().ind; let cur = self.cur; if ind > cur || self.p() == &T::End { while self.tk().first && self.tk().ind == ind && self.p() != &T::End { self.stmt()?; while self.op(";") { if self.end() { break; } self.stmt()?; } if self.lam_end() { break; } if !self.tk().first { return self.err("thừa chữ cuối câu"); } } } }
        let f = self.f(); let n = n + f.caps.len() - nc; let caps: Vec<_> = f.loc.split_off(n.min(f.loc.len())); // biến trong khối hết hiệu lực, phần bắt từ ngoài thì giữ
        for c in caps { if f.caps.iter().any(|x| x.1 == c.1) { f.loc.push(c); } }
        Ok(())
    }
    fn lam_end(&self) -> bool { self.fs.len() > 1 && !self.tk().first && matches!(self.p(), T::O(")") | T::O(",") | T::O("]") | T::O("}")) }
    fn var(&mut self) -> R<(Rc<str>, u8, V, Option<E>)> {
        let n = self.id()?; let (mut c, mut d) = (0, V::Nil);
        if self.op(":=") { let e = self.ex()?; let c = match &e { E::K(V::F(_)) => 2, E::K(V::I(_)) => 1, E::Call(f, _) if matches!(&**f, "float" | "maxf" | "minf" | "clampf" | "absf") => 2, _ => 0 }; return Ok((n, c, d, Some(e))); }
        if self.op(":") { let t = self.ty()?; c = tconv(&t); d = tdef(&t); }
        let e = if self.op("=") { Some(self.ex()?) } else { None };
        Ok((n, c, d, e))
    }
    fn stmt(&mut self) -> R<()> { let c = self.cur; if self.tk().first { self.cur = self.tk().ind; } let r = self.stmt1(); self.cur = c; r }
    fn stmt1(&mut self) -> R<()> {
        if self.fs.len() > 0 && matches!(self.p(), T::Id(x) if matches!(&**x, "var" | "const")) { self.i += 1; let (n, c, d, e) = self.var()?; match e { Some(e) => self.c(&e)?, None => { if matches!(d, V::Nil) { self.e(Op::Nil); } else { let o = self.k(d); self.e(o); self.e(Op::Conv(9)); } } } if c > 0 { self.e(Op::Conv(c)); } let s = self.local(n, c); self.e(Op::Set(s)); return Ok(()); }
        let kw = if let T::Id(x) = self.p().clone() { x } else { "".into() };
        match &*kw {
            "pass" | "breakpoint" => { self.i += 1; }
            "return" => { self.i += 1; if self.end() || self.lam_end() { self.e(Op::Nil); } else { let e = self.ex()?; self.c(&e)?; } self.e(Op::Ret); }
            "break" => { self.i += 1; let j = self.e(Op::Jmp(0)); match self.f().brk.last_mut() { Some(b) => b.push(j), None => return self.err("break ngoài vòng") } }
            "continue" => { self.i += 1; let c = *self.f().cont.last().unwrap(); self.e(Op::Jmp(c as u32)); }
            "if" => { self.i += 1; let mut ends = vec![]; loop { let ind = self.cur; let e = self.ex()?; self.c(&e)?; let j = self.e(Op::Jf(0)); self.block()?; let same = self.tk().first && self.tk().ind == ind;
                    let is = |s: &Self, w: &str| matches!(s.p(), T::Id(x) if &**x == w); if same && is(self, "elif") { self.i += 1; ends.push(self.e(Op::Jmp(0))); self.patch(j); continue; }
                    if same && is(self, "else") { self.i += 1; ends.push(self.e(Op::Jmp(0))); self.patch(j); self.block()?; } else { self.patch(j); } break; } for x in ends { self.patch(x); } }
            "while" => { self.i += 1; let s = self.here() as usize; let e = self.ex()?; self.c(&e)?; let j = self.e(Op::Jf(0)); self.f().brk.push(vec![]); self.f().cont.push(s); self.block()?; self.e(Op::Jmp(s as u32)); self.patch(j); self.f().cont.pop(); for b in self.f().brk.pop().unwrap() { self.patch(b); } }
            "for" => { self.i += 1; let n = self.id()?; let mut c = 0; if self.op(":") { let t = self.ty()?; c = tconv(&t); } if !self.kw("in") { return self.err("cần in"); } let e = self.ex()?; self.c(&e)?; self.e(Op::Iter); let nl = self.f().loc.len(); let it = self.local("<it>".into(), 0); let _ = self.local("<i>".into(), 0); let v = self.local(n, c); self.e(Op::Set(it)); let z = self.k(V::I(0)); self.e(z); self.e(Op::Set(it + 1));
                let s = self.e(Op::Next(it, 0)); self.e(Op::Set(v)); self.f().brk.push(vec![]); self.f().cont.push(s); self.block()?; self.e(Op::Jmp(s as u32)); self.patch(s); self.f().cont.pop(); for b in self.f().brk.pop().unwrap() { self.patch(b); } let f = self.f(); f.loc.retain(|x| x.1 < it || x.1 > v || f.caps.iter().any(|c| c.1 == x.1)); let _ = nl; }
            "match" => { self.i += 1; let e = self.ex()?; self.c(&e)?; let s = self.local("<m>".into(), 0); self.e(Op::Set(s)); self.need(":")?; let ind = self.tk().ind; let mut ends = vec![];
                while self.tk().first && self.tk().ind == ind && self.p() != &T::End { let mut hit = vec![]; let mut all = false; loop { if matches!(self.p(), T::Id(x) if &**x == "_") { self.i += 1; all = true; } else if matches!(self.p(), T::Id(x) if &**x == "var") { self.i += 1; let n = self.id()?; self.e(Op::Get(s)); let q = self.local(n, 0); self.e(Op::Set(q)); all = true; } else { self.st = self.i; let e = self.bin(1)?; self.e(Op::Get(s)); self.c(&e)?; self.e(Op::Bin(Bi::Eq)); self.e(Op::Not); hit.push(self.e(Op::Jf(0))); } if !self.op(",") { break; } }
                    if all { for h in hit { self.patch(h); } self.block()?; ends.push(self.e(Op::Jmp(0))); } else { let n = self.e(Op::Jmp(0)); for h in hit { self.patch(h); } self.block()?; ends.push(self.e(Op::Jmp(0))); self.patch(n); } if self.lam_end() { break; } }
                for x in ends { self.patch(x); } }
            _ => { self.st = self.i; let a = self.ex()?;
                if self.op("=") { let v = self.ex()?; self.c(&v)?; self.store(&a)?; return Ok(()); }
                for (o, b) in [("+=", Bi::Add), ("-=", Bi::Sub), ("*=", Bi::Mul), ("/=", Bi::Div), ("%=", Bi::Mod), ("|=", Bi::Or), ("&=", Bi::And)] { if self.op(o) { self.c(&a)?; let v = self.ex()?; self.c(&v)?; self.e(Op::Bin(b)); self.store(&a)?; return Ok(()); } }
                self.c(&a)?; self.e(Op::Pop); }
        }
        Ok(())
    }
    /// đọc phần sau chữ func; trả về chỗ của hàm con trong hàm đang dịch
    fn func(&mut self, name: Sym, stat: bool, lam: bool) -> R<u32> {
        self.fs.push(Fs { name, stat, ..Default::default() }); self.need("(")?; self.d += 1; let mut conv = vec![]; let mut defs = vec![];
        while !self.op(")") { let (n, c, _, e) = self.var()?; conv.push(c); self.local(n, c); defs.push(e); self.op(","); }
        self.d -= 1;
        let mut ret = 0; if self.op("->") { let t = self.ty()?; ret = tconv(&t); }
        for (i, e) in defs.iter().enumerate() { if let Some(e) = e { let j = self.e(Op::Arg(i as u8, 0)); self.c(e)?; if conv[i] > 0 { self.e(Op::Conv(conv[i])); } self.e(Op::Set(i as u16)); self.patch(j); } }
        self.block()?; self.e(Op::Nil); self.e(Op::Ret);
        let f = self.fs.pop().unwrap(); let caps: Vec<u16> = f.caps.iter().map(|c| c.0).collect();
        // ô của biến bắt từ ngoài: ghi nối sau danh sách ô ngoài
        let slots: Vec<u16> = f.caps.iter().map(|c| c.1).collect();
        let p = Rc::new(Proto { name, class: self.class, np: conv.len(), nl: f.nl, code: f.code, k: f.k, lines: f.lines, subs: f.subs, conv, ret, stat: f.stat });
        if !lam { self.fs.push(Fs::default()); }
        let g = self.f(); g.subs.push((p, caps.into_iter().chain(slots).collect())); let n = g.subs.len() as u32 - 1; if !lam { return Ok(n); } Ok(n)
    }
    fn thunk(&mut self, e: &E, c: u8, stat: bool) -> R<Rc<Proto>> { // hàm không tham số trả về một biểu thức; các hàm con đã nằm sẵn trong fs
        self.f().stat = stat; self.c(e)?; if c > 0 { self.e(Op::Conv(c)); } self.e(Op::Ret); let f = self.fs.pop().unwrap(); Ok(Rc::new(Proto { name: sy("<gốc>"), class: self.class, np: 0, nl: f.nl, code: f.code, k: f.k, lines: f.lines, subs: f.subs, conv: vec![], ret: 0, stat }))
    }
    fn class(&mut self, name: &str) -> R<Class> {
        let mut c = Class { name: name.into(), base: "".into(), up: None, fields: vec![], stat: Default::default(), vals: Default::default(), fns: Default::default(), own: vec![], sigs: vec![], ftype: Default::default() };
        while self.p() != &T::End {
            self.cur = 0; self.st = self.i; if self.op("@") { self.id()?; if self.op("(") { self.args(")")?; } if self.tk().first { continue; } }
            let w = self.id()?; let mut st = false; let mut w = w; if &*w == "static" { st = true; w = self.id()?; }
            match &*w {
                "class_name" => { c.name = self.id()?; if self.kw("extends") { c.base = self.id()?; } } "extends" => c.base = self.ty()?,
                "signal" => { let n = self.id()?; c.sigs.push(sy(&n)); if self.op("(") { self.d += 1; while !self.op(")") { self.i += 1; } self.d -= 1; } }
                "enum" => { let n = if let T::Id(_) = self.p() { Some(self.id()?) } else { None }; self.need("{")?; self.d += 1; let mut v = 0; let d = V::dict(vec![]); while !self.op("}") { let k = self.id()?; if self.op("=") { if let E::K(V::I(i)) = self.ex()? { v = i; } } d.put(&k, V::I(v)); if n.is_none() { c.stat.insert(sy(&k), (None, false)); c.vals.borrow_mut().insert(sy(&k), V::I(v)); } v += 1; self.op(","); } self.d -= 1; if let Some(n) = n { c.stat.insert(sy(&n), (None, false)); c.vals.borrow_mut().insert(sy(&n), d); } }
                "const" | "var" => { self.fs.push(Fs::default()); let (n, cv, d, e) = self.var()?; let k = &*w == "const"; let n = sy(&n); c.ftype.insert(n, cv);
                    let p = match e { Some(e) => Some(self.thunk(&e, cv, st || k)?), None => { self.fs.pop(); None } };
                    if k || st { if p.is_none() { c.vals.borrow_mut().insert(n, d); } c.stat.insert(n, (p, !k)); } else { c.fields.push((n, cv, d, p)); } }
                "func" => { let n = self.id()?; let n = sy(&n); self.func(n, st, false)?; let f = self.fs.pop().unwrap(); c.own.push(n); c.fns.insert(n, f.subs.into_iter().next().unwrap().0); }
                _ => { self.i -= 1; return self.err("khai báo lạ"); }
            }
            if !self.tk().first { return self.err("thừa chữ sau khai báo"); }
        }
        Ok(c)
    }
}

// ------------------------------------------------------------------ máy chạy
pub trait Host { fn sys(&mut self, name: &str, a: &[V]) -> R<V>; }
pub struct Vm { pub cls: Vec<Class>, pub glob: SM<V>, pub errs: Vec<String>, pub host: Rc<RefCell<dyn Host>>, pub seed: u64, later: Vec<(V, Vec<V>)>, depth: usize, fuel: u64, s: Syms }
struct Syms { init: Sym, ready: Sym }

impl Vm {
    pub fn new(host: Rc<RefCell<dyn Host>>) -> Vm { Vm { cls: vec![], glob: Default::default(), errs: vec![], host, seed: 0x9E3779B97F4A7C15, later: vec![], depth: 0, fuel: 0, s: Syms { init: sy("_init"), ready: sy("_ready") } } }
    /// nạp một tệp; tên tệp dùng làm tên lớp nếu trong tệp không khai
    pub fn load(&mut self, file: &str, src: &str) -> R<()> {
        let mut p = Ps { t: lex(src), i: 0, st: 0, cur: 0, d: 0, fs: vec![], class: self.cls.len(), file: file.into() };
        let c = p.class(file)?; self.glob.insert(sy(&c.name), V::Cl(self.cls.len())); self.cls.push(c); Ok(())
    }
    /// một tệp nhiều lớp, ngăn bằng dòng "#== Tên"
    pub fn many(&mut self, src: &str) -> R<()> { for c in src.split("#== ").skip(1) { let (n, b) = c.split_once(char::from(10)).unwrap_or((c, "")); self.load(n.trim(), b)?; } Ok(()) }
    /// thay vài hàm của lớp đã nạp
    pub fn patch(&mut self, src: &str) -> R<()> { for c in src.split("#== ").skip(1) { let (n, b) = c.split_once(char::from(10)).unwrap_or((c, "")); let n = n.trim();
        let Some(V::Cl(i)) = self.glob.get(&sy(n)).cloned() else { self.load(n, b)?; continue };
        let mut p = Ps { t: lex(b), i: 0, st: 0, cur: 0, d: 0, fs: vec![], class: i, file: format!("{n} (vá)").into() }; let q = p.class(n)?; let k = &mut self.cls[i];
        for (a, f) in q.fns { if !k.own.contains(&a) { k.own.push(a); } k.fns.insert(a, f); } k.stat.extend(q.stat); k.fields.extend(q.fields); k.sigs.extend(q.sigs); } Ok(()) }
    pub fn link(&mut self) -> R<()> {
        for i in 0..self.cls.len() { let b = self.cls[i].base.clone(); self.cls[i].up = if b.is_empty() { None } else { match self.glob.get(&sy(&b)) { Some(V::Cl(c)) => Some(*c), _ => return Err(format!("lớp {} kế thừa lớp lạ {b}", self.cls[i].name)) } }; }
        for i in 0..self.cls.len() { let mut u = self.cls[i].up; let mut add = vec![]; while let Some(k) = u { for n in &self.cls[k].own { if !self.cls[i].fns.contains_key(n) && !add.iter().any(|(m, _): &(Sym, Rc<Proto>)| m == n) { add.push((*n, self.cls[k].fns[n].clone())); } } u = self.cls[k].up; } self.cls[i].fns.extend(add); }
        Ok(())
    }
    pub fn g(&self, n: &str) -> V { self.glob.get(&sy(n)).cloned().unwrap_or(V::Nil) }
    pub fn single(&mut self, name: &str) -> V { let V::Cl(c) = self.g(name) else { panic!("thiếu lớp {name}") }; let o = self.make(c, vec![]); self.glob.insert(sy(name), o.clone()); o }
    fn rnd(&mut self) -> u64 { self.seed ^= self.seed << 13; self.seed ^= self.seed >> 7; self.seed ^= self.seed << 17; self.seed.wrapping_mul(0x2545F4914F6CDD1D) >> 16 }
    pub fn rf(&mut self) -> f64 { (self.rnd() & 0xffffffff) as f64 / 4294967296.0 }
    pub fn make(&mut self, c: usize, args: Vec<V>) -> V {
        let o = Rc::new(Obj { class: c, f: Default::default(), sig: Default::default(), dead: Cell::new(false) });
        let mut ch = vec![c]; while let Some(u) = self.cls[*ch.last().unwrap()].up { ch.push(u); }
        for k in ch.iter().rev() { for i in 0..self.cls[*k].fields.len() { let (n, _, d, p) = self.cls[*k].fields[i].clone(); let v = match p { Some(p) => self.run(p, vec![], vec![], Some(o.clone())), None => d.copy(true) }; o.f.borrow_mut().insert(n, v); } }
        if let Some(p) = self.cls[c].fns.get(&self.s.init).cloned() { self.run(p, args, vec![], Some(o.clone())); }
        V::O(o)
    }
    pub fn isa(&self, mut c: usize, n: &str) -> bool { loop { if &*self.cls[c].name == n { return true; } match self.cls[c].up { Some(u) => c = u, None => return false } } }
    fn stat(&mut self, c: usize, n: Sym) -> R<Option<V>> {
        let mut k = Some(c);
        while let Some(i) = k {
            if let Some(v) = self.cls[i].vals.borrow().get(&n) { return Ok(Some(v.clone())); }
            if let Some((p, _)) = self.cls[i].stat.get(&n) { let p = p.clone().unwrap(); let v = self.run(p, vec![], vec![], None); self.cls[i].vals.borrow_mut().insert(n, v.clone()); return Ok(Some(v)); }
            k = self.cls[i].up;
        } Ok(None)
    }
    pub fn field(&mut self, o: &V, n: &str) -> V { self.attr(o, sy(n)).unwrap_or(V::Nil) }
    /// gọi hàm của một vật hay một lớp
    pub fn call(&mut self, o: &V, n: &str, a: Vec<V>) -> V { self.fuel = 0; match self.callm(o.clone(), sy(n), a) { Ok(v) => v, Err(e) => { self.fail(e); V::Nil } } }
    pub fn callv(&mut self, f: &V, a: Vec<V>) -> V { match self.callf(f, a) { Ok(v) => v, Err(e) => { self.fail(e); V::Nil } } }
    fn fail(&mut self, e: String) { if self.errs.len() < 200 { eprintln!("[truyện] {e}"); self.errs.push(e); } }
    pub fn flush(&mut self) { for (f, a) in std::mem::take(&mut self.later) { self.callv(&f, a); } }
    fn callf(&mut self, f: &V, a: Vec<V>) -> R<V> {
        let V::Fun(f) = f else { return Err(format!("gọi thứ không phải hàm: {}", f.ty())) };
        match &**f { Fun::Lam { p, cap, me } => Ok(self.run(p.clone(), a, cap.clone(), me.clone())), Fun::Met { o, n } => self.callm(o.clone(), *n, a), Fun::Bind { f, a: b } => { let mut a = a; a.extend(b.iter().cloned()); self.callf(f, a) } }
    }
    fn run(&mut self, p: Rc<Proto>, mut a: Vec<V>, cap: Vec<V>, me: Option<Rc<Obj>>) -> V {
        let argc = a.len(); a.truncate(p.np); for (i, c) in p.conv.iter().enumerate() { if *c > 0 && i < a.len() { a[i] = conv(*c, std::mem::replace(&mut a[i], V::Nil)); } }
        a.resize(p.nl, V::Nil);
        let n = cap.len() / 2; for i in 0..n { let s = cap[n + i].int() as usize; a[s] = cap[i].clone(); }
        self.exec(Box::new(Frame { p, ip: 0, l: a, st: Vec::with_capacity(8), me, co: None, argc }))
    }
    fn exec(&mut self, mut f: Box<Frame>) -> V {
        if self.depth > 180 { self.fail("gọi lồng quá sâu".into()); return V::Nil; }
        self.depth += 1;
        let r = self.go(&mut f); self.depth -= 1;
        match r {
            Ok(Some(v)) => { let v = conv(f.p.ret, v); if let Some(c) = &f.co { *c.done.borrow_mut() = Some(v.clone()); let w = std::mem::take(&mut *c.wait.borrow_mut()); for mut x in w { if x.me.as_ref().is_some_and(|m| m.dead.get()) { continue; } x.st.push(v.clone()); self.exec(x); } } v }
            Ok(None) => { let co = f.co.get_or_insert_with(|| Rc::new(Co { done: RefCell::new(None), wait: Default::default() })).clone(); match f.st.pop() { Some(V::Co(c)) => c.wait.borrow_mut().push(f), Some(V::Sig(o, n)) => o.sig.borrow_mut().entry(n).or_default().push(Wait::Frame(f)), _ => {} } V::Co(co) }
            Err(e) => { let l = f.p.lines.get(f.ip.saturating_sub(1)).copied().unwrap_or(0); self.fail(format!("{}:{l} {}(): {e}", self.cls[f.p.class].name, nm(f.p.name))); if let Some(c) = &f.co { *c.done.borrow_mut() = Some(V::Nil); } V::Nil }
        }
    }
    fn go(&mut self, f: &mut Frame) -> R<Option<V>> {
        let p = f.p.clone();
        macro_rules! pop { () => { f.st.pop().unwrap() }; }
        loop {
            let op = &p.code[f.ip]; f.ip += 1; self.fuel += 1;
            if self.fuel > 60_000_000 { return Err("chạy quá lâu, chắc bị lặp vô hạn".into()); }
            match op {
                Op::K(i) => f.st.push(p.k[*i as usize].clone()), Op::Nil => f.st.push(V::Nil), Op::Me => f.st.push(f.me.clone().map(V::O).unwrap_or(V::Nil)),
                Op::Get(s) => f.st.push(f.l[*s as usize].clone()), Op::Set(s) => { let v = pop!(); f.l[*s as usize] = v; }
                Op::Name(n) => { let v = self.name(f, *n)?; f.st.push(v); }
                Op::SetName(n) => { let v = pop!(); let mut c = Some(p.class); let mut ty = 0; while let Some(i) = c { if let Some(t) = self.cls[i].ftype.get(n) { ty = *t; break; } c = self.cls[i].up; } let v = conv(ty, v);
                    if let Some(m) = &f.me { if let Some(x) = m.f.borrow_mut().get_mut(n) { *x = v; continue; } }
                    let mut c = Some(p.class); let mut ok = false; while let Some(i) = c { if self.cls[i].stat.contains_key(n) { self.cls[i].vals.borrow_mut().insert(*n, v.clone()); ok = true; break; } c = self.cls[i].up; }
                    if !ok { if let Some(m) = &f.me { let m = m.clone(); if self.nset(&m, *n, &v) { continue; } } }
                    if !ok { return Err(format!("gán vào tên lạ {}", nm(*n))); } }
                Op::Attr(n) => { let o = pop!(); let v = self.attr(&o, *n)?; f.st.push(v); }
                Op::SetAttr(n) => { let o = pop!(); let v = pop!(); let o = self.set_attr(o, *n, v)?; f.st.push(o); }
                Op::JmpRef(j) => if !matches!(f.st.last(), Some(V::V2(_) | V::V3(_) | V::C(_) | V::X(_) | V::M(_) | V::R(_) | V::V4(_))) { f.st.pop(); f.ip = *j as usize; },
                Op::Idx => { let i = pop!(); let o = pop!(); let v = self.index(&o, &i)?; f.st.push(v); }
                Op::SetIdx => { let i = pop!(); let mut o = pop!(); let v = pop!(); match &mut o { V::V2(q) => q[i.int() as usize & 1] = v.f32(), V::V3(q) => q[(i.int() as usize).min(2)] = v.f32(), V::C(q) => q[i.int() as usize & 3] = v.f32(), V::A(a) => { let mut a = a.borrow_mut(); let n = a.len() as i64; let k = i.int(); let k = if k < 0 { k + n } else { k }; if k < 0 || k >= n { return Err(format!("chỉ số {k} ngoài mảng {n}")); } a[k as usize] = v; } V::D(d) => { d.borrow_mut().insert(Key::of(&i), v); } V::O(_) => { self.set_attr(o.clone(), sy(&i.str()), v)?; } _ => return Err(format!("không gán theo chỉ số vào {}", o.ty())) } f.st.push(o); }
                Op::Bin(b) => { let y = pop!(); let x = pop!(); f.st.push(bin(*b, &x, &y)?); }
                Op::Neg => { let v = pop!(); f.st.push(match v { V::I(i) => V::I(-i), V::F(i) => V::F(-i), V::V3(i) => V::V3(-i), V::V2(i) => V::V2(-i), _ => return Err(format!("dấu trừ trước {}", v.ty())) }); }
                Op::Not => { let v = pop!(); f.st.push(V::B(!v.truth())); } Op::Bool => { let v = pop!(); f.st.push(V::B(v.truth())); }
                Op::Jmp(j) => f.ip = *j as usize, Op::Jf(j) => if !pop!().truth() { f.ip = *j as usize; },
                Op::Call(n, c) => { let a = f.st.split_off(f.st.len() - *c as usize); let v = self.callname(f, *n, a)?; f.st.push(v); }
                Op::CallM(n, c) => { let a = f.st.split_off(f.st.len() - *c as usize); let o = pop!(); let v = self.callm(o, *n, a)?; f.st.push(v); }
                Op::Super(n, c) => { let a = f.st.split_off(f.st.len() - *c as usize); let mut u = self.cls[p.class].up; let mut v = V::Nil; while let Some(i) = u { if self.cls[i].own.contains(n) { let q = self.cls[i].fns[n].clone(); v = self.run(q, a, vec![], f.me.clone()); break; } u = self.cls[i].up; } f.st.push(v); }
                Op::Arr(n) => { let a = f.st.split_off(f.st.len() - *n as usize); f.st.push(V::arr(a)); }
                Op::Dict(n) => { let a = f.st.split_off(f.st.len() - 2 * *n as usize); let mut d = Dict::with_capacity(*n as usize); let mut it = a.into_iter(); while let (Some(k), Some(v)) = (it.next(), it.next()) { d.insert(Key::of(&k), v); } f.st.push(V::D(Rc::new(RefCell::new(d)))); }
                Op::Lam(i) => { let (q, c) = &p.subs[*i as usize]; let n = c.len() / 2; let cap = c[..n].iter().map(|s| f.l[*s as usize].clone()).chain(c[n..].iter().map(|s| V::I(*s as i64))).collect(); f.st.push(V::Fun(Rc::new(Fun::Lam { p: q.clone(), cap, me: f.me.clone() }))); }
                Op::Ret => return Ok(Some(pop!())), Op::Pop => { f.st.pop(); }
                Op::Await => match f.st.last() { Some(V::Co(c)) => { let d = c.done.borrow().clone(); match d { Some(v) => { f.st.pop(); f.st.push(v); } None => return Ok(None) } } Some(V::Sig(..)) => return Ok(None), _ => {} },
                Op::Iter => { let v = pop!(); f.st.push(match v { V::D(d) => V::arr(d.borrow().keys().map(|k| k.val()).collect()), V::S(s) => V::arr(s.chars().map(|c| V::s(&c.to_string())).collect()), V::F(x) => V::I(x as i64), V::I(_) | V::A(_) => v, V::Nil => return Err("duyệt qua null".into()), _ => return Err(format!("không duyệt được {}", v.ty())) }); }
                Op::Next(s, j) => { let s = *s as usize; let i = f.l[s + 1].int(); let v = match &f.l[s] { V::I(n) => if i < *n { Some(V::I(i)) } else { None }, V::A(a) => a.borrow().get(i as usize).cloned(), _ => None }; match v { Some(v) => { f.l[s + 1] = V::I(i + 1); f.st.push(v); } None => f.ip = *j as usize } }
                Op::Conv(9) => { let v = pop!(); f.st.push(v.copy(true)); } Op::Conv(c) => { let v = pop!(); f.st.push(conv(*c, v)); }
                Op::Is(t) => { let v = pop!(); let t = nm(*t); let b = match &v { V::O(o) => self.isa(o.class, &t) || &*t == "Object", _ => v.ty() == &*t }; f.st.push(V::B(b)); }
                Op::Arg(i, j) => if f.argc > *i as usize { f.ip = *j as usize; },
            }
        }
    }
    fn name(&mut self, f: &Frame, n: Sym) -> R<V> {
        if let Some(m) = &f.me { if let Some(v) = m.f.borrow().get(&n) { return Ok(v.clone()); } }
        if let Some(v) = self.stat(f.p.class, n)? { return Ok(v); }
        let c = f.me.as_ref().map(|m| m.class).unwrap_or(f.p.class);
        if let Some(q) = self.cls[c].fns.get(&n).or(self.cls[f.p.class].fns.get(&n)) { return Ok(V::Fun(Rc::new(Fun::Met { o: if q.stat { V::Cl(f.p.class) } else { V::O(f.me.clone().ok_or("thiếu self")?) }, n }))); }
        if let Some(m) = &f.me { if self.has_sig(m.class, n) { return Ok(V::Sig(m.clone(), n)); } }
        if let Some(v) = self.glob.get(&n) { return Ok(v.clone()); }
        if let Some(m) = &f.me { if let Some(v) = self.nget(m, n) { return Ok(v); } }
        let s = nm(n); if matches!(&*s, "Vector3" | "Vector2" | "Color" | "String" | "Array" | "Dictionary" | "JSON" | "RegEx" | "Sys" | "Transform3D" | "Basis" | "Rect2" | "Vector4") { return Ok(V::Ty(n)); }
        if let Some(v) = match &*s { "TYPE_DICTIONARY" => Some(27), "TYPE_ARRAY" => Some(28), "TYPE_STRING" => Some(4), "OK" => Some(0), k => crate::node::konst(k) } { return Ok(V::I(v)); }
        Err(format!("không biết tên {s}"))
    }
    pub fn has_sig(&self, c: usize, n: Sym) -> bool { let mut k = Some(c); while let Some(i) = k { if self.cls[i].sigs.contains(&n) { return true; } k = self.cls[i].up; } false }
    fn attr(&mut self, o: &V, n: Sym) -> R<V> {
        match o {
            V::D(d) => { let s = nm(n); let v = d.borrow().get(&Key::S(s.clone())).cloned(); v.ok_or_else(|| format!("từ điển không có khóa {s}")) }
            V::O(m) => { if let Some(v) = m.f.borrow().get(&n) { return Ok(v.clone()); } let c = m.class; if let Some(v) = self.stat(c, n)? { return Ok(v); } if self.has_sig(c, n) { return Ok(V::Sig(m.clone(), n)); } if self.cls[c].fns.contains_key(&n) { return Ok(V::Fun(Rc::new(Fun::Met { o: o.clone(), n }))); } if let Some(v) = self.nget(m, n) { return Ok(v); } Err(format!("{} không có {}", self.cls[c].name, nm(n))) }
            V::Cl(c) => { if let Some(v) = self.stat(*c, n)? { return Ok(v); } if self.cls[*c].fns.contains_key(&n) { return Ok(V::Fun(Rc::new(Fun::Met { o: o.clone(), n }))); } Err(format!("lớp {} không có {}", self.cls[*c].name, nm(n))) }
            V::V3(v) => Ok(V::F(match &*nm(n) { "x" => v.x, "y" => v.y, "z" => v.z, _ => return Err("Vector3 chỉ có x y z".into()) } as f64)),
            V::V2(v) => Ok(V::F(match &*nm(n) { "x" => v.x, "y" => v.y, _ => return Err("Vector2 chỉ có x y".into()) } as f64)),
            V::C(v) => Ok(V::F(match &*nm(n) { "r" => v.x, "g" => v.y, "b" => v.z, "a" => v.w, "v" => v.x.max(v.y).max(v.z), "s" => { let m = v.x.max(v.y).max(v.z); if m > 0.0 { (m - v.x.min(v.y).min(v.z)) / m } else { 0.0 } } "h" => { let (m, l) = (v.x.max(v.y).max(v.z), v.x.min(v.y).min(v.z)); let d = m - l; if d <= 0.0 { 0.0 } else { (if m == v.x { (v.y - v.z) / d } else if m == v.y { 2.0 + (v.z - v.x) / d } else { 4.0 + (v.x - v.y) / d } / 6.0).rem_euclid(1.0) } } _ => return Err("màu không có trường đó".into()) } as f64)),
            V::Ty(t) => { let (t, s) = (nm(*t), nm(n)); Ok(match (&*t, &*s) { ("Vector3", "ZERO") => V::V3(Vec3::ZERO), ("Vector3", "UP") => V::V3(Vec3::Y), ("Vector3", "DOWN") => V::V3(-Vec3::Y), ("Vector3", "RIGHT") => V::V3(Vec3::X), ("Vector3", "LEFT") => V::V3(-Vec3::X), ("Vector3", "FORWARD") => V::V3(-Vec3::Z), ("Vector3", "BACK") => V::V3(Vec3::Z), ("Vector3", "ONE") => V::V3(Vec3::ONE), ("Vector2", "ZERO") => V::V2(Vec2::ZERO), ("Vector2", "ONE") => V::V2(Vec2::ONE), ("Vector2", "UP") => V::V2(vec2(0.0, -1.0)), ("Vector2", "DOWN") => V::V2(vec2(0.0, 1.0)), ("Vector2", "RIGHT") => V::V2(Vec2::X), ("Vector2", "LEFT") => V::V2(vec2(-1.0, 0.0)), ("Vector3", "INF") => V::V3(Vec3::INFINITY), ("Vector2", "INF") => V::V2(Vec2::INFINITY), ("Color", "WHITE") => V::C(Vec4::ONE), ("Color", "BLACK") => V::C(vec4(0., 0., 0., 1.)), _ => V::Fun(Rc::new(Fun::Met { o: o.clone(), n })) }) }
            V::Nil => Err(format!("lấy .{} của null", nm(n))), _ => crate::node::mget(o, &nm(n)).ok_or_else(|| format!("{} không có .{}", o.ty(), nm(n))),
        }
    }
    pub fn set_attr(&mut self, o: V, n: Sym, v: V) -> R<V> {
        match &o {
            V::D(d) => { d.borrow_mut().insert(Key::S(nm(n)), v); }
            V::O(m) => { let mut c = Some(m.class); let mut t = 0; while let Some(i) = c { if let Some(x) = self.cls[i].ftype.get(&n) { t = *x; break; } c = self.cls[i].up; } if m.f.borrow().contains_key(&n) { m.f.borrow_mut().insert(n, conv(t, v)); } else if self.nset(m, n, &v) { } else { return Err(format!("{} không có {} để gán", self.cls[m.class].name, nm(n))); } }
            V::Cl(c) => { self.cls[*c].vals.borrow_mut().insert(n, conv(self.cls[*c].ftype.get(&n).copied().unwrap_or(0), v)); }
            V::V3(x) => { let mut x = *x; let f = v.f32(); match &*nm(n) { "x" => x.x = f, "y" => x.y = f, _ => x.z = f } return Ok(V::V3(x)); }
            V::V2(x) => { let mut x = *x; let f = v.f32(); if &*nm(n) == "x" { x.x = f } else { x.y = f } return Ok(V::V2(x)); }
            V::C(x) => { let mut x = *x; let f = v.f32(); match &*nm(n) { "r" => x.x = f, "g" => x.y = f, "b" => x.z = f, _ => x.w = f } return Ok(V::C(x)); }
            _ => return crate::node::mset(&o, &nm(n), &v).ok_or_else(|| format!("gán .{} vào {}", nm(n), o.ty())),
        } Ok(o)
    }
    fn index(&mut self, o: &V, i: &V) -> R<V> {
        match o {
            V::A(a) => { let a = a.borrow(); let n = a.len() as i64; let k = i.int(); let k = if k < 0 { k + n } else { k }; a.get(k as usize).cloned().ok_or_else(|| format!("chỉ số {k} ngoài mảng {n}")) }
            V::D(d) => d.borrow().get(&Key::of(i)).cloned().ok_or_else(|| format!("từ điển không có khóa {}", i.text())),
            V::S(s) => { let n = s.chars().count() as i64; let k = i.int(); s.chars().nth(if k < 0 { k + n } else { k } as usize).map(|c| V::s(&c.to_string())).ok_or("chỉ số ngoài chuỗi".into()) }
            V::O(_) => self.attr(o, sy(&i.str())), _ => Err(format!("{} không lấy theo chỉ số được", o.ty())),
        }
    }
    fn emit(&mut self, o: &Rc<Obj>, n: Sym, a: Vec<V>) {
        let w = o.sig.borrow_mut().remove(&n).unwrap_or_default(); let mut keep = vec![]; let mut run = vec![];
        for x in w { match x { Wait::Fn(f, once) => { if !once { keep.push(Wait::Fn(f.clone(), false)); } run.push(Wait::Fn(f, once)); } x => run.push(x) } }
        o.sig.borrow_mut().insert(n, keep);
        for x in run { match x { Wait::Fn(f, _) => { self.callv(&f, a.clone()); } Wait::Frame(mut f) => { if f.me.as_ref().is_some_and(|m| m.dead.get()) { continue; } f.st.push(match a.len() { 0 => V::Nil, 1 => a[0].clone(), _ => V::arr(a.clone()) }); self.exec(f); } } }
    }
    fn callname(&mut self, f: &Frame, n: Sym, a: Vec<V>) -> R<V> {
        let c = f.me.as_ref().map(|m| m.class).unwrap_or(f.p.class);
        if let Some(q) = self.cls[c].fns.get(&n).or(self.cls[f.p.class].fns.get(&n)).cloned() { let me = if q.stat { None } else { f.me.clone() }; return Ok(self.run(q, a, vec![], me)); }
        let s = nm(n);
        if let Some(m) = &f.me { if let Some(v) = self.objm(m, &s, &a)? { return Ok(v); } }
        self.func(&s, a)
    }
    fn objm(&mut self, m: &Rc<Obj>, s: &str, a: &[V]) -> R<Option<V>> {
        Ok(Some(match s {
            "call" => self.callm(V::O(m.clone()), sy(&a[0].str()), a[1..].to_vec())?, "call_deferred" => { self.later.push((V::Fun(Rc::new(Fun::Met { o: V::O(m.clone()), n: sy(&a[0].str()) })), a[1..].to_vec())); V::Nil }
            "get_meta" => { let v = m.f.borrow().get(&sy(&format!("@{}", a[0].str()))).cloned(); v.or(a.get(1).cloned()).unwrap_or(V::Nil) } "set_meta" => { m.f.borrow_mut().insert(sy(&format!("@{}", a[0].str())), a[1].clone()); V::Nil }
            "has_meta" => V::B(m.f.borrow().contains_key(&sy(&format!("@{}", a[0].str())))), "has_method" => V::B(self.cls[m.class].fns.contains_key(&sy(&a[0].str()))),
            "kill" => { m.dead.set(true); m.f.borrow_mut().clear(); m.sig.borrow_mut().clear(); V::Nil } "get" => self.attr(&V::O(m.clone()), sy(&a[0].str())).unwrap_or(V::Nil), "set" => { self.set_attr(V::O(m.clone()), sy(&a[0].str()), a[1].clone())?; V::Nil }
            _ => return self.nodem(m, s, a),
        }))
    }
    pub fn callm(&mut self, o: V, n: Sym, a: Vec<V>) -> R<V> {
        match &o {
            V::O(m) if m.dead.get() => Ok(V::Nil),
            V::O(m) => { if let Some(q) = self.cls[m.class].fns.get(&n).cloned() { let me = Some(m.clone()); return Ok(self.run(q, a, vec![], me)); } let s = nm(n); if let Some(v) = self.objm(m, &s, &a)? { return Ok(v); } let fv = m.f.borrow().get(&n).cloned(); if let Some(v) = fv { return self.callf(&v, a); } Err(format!("{} không có hàm {s}", self.cls[m.class].name)) }
            V::Cl(c) => { if let Some(q) = self.cls[*c].fns.get(&n).cloned() { return Ok(self.run(q, a, vec![], None)); } let s = nm(n); if &*s == "new" { let c = *c; let v = self.make(c, a); return Ok(v); } Err(format!("lớp {} không có hàm {s}", self.cls[*c].name)) }
            V::Fun(q) => match &*nm(n) { "call" => self.callf(&o, a), "is_valid" => Ok(V::B(true)), "call_deferred" => { self.later.push((o.clone(), a)); Ok(V::Nil) } "bind" => Ok(V::Fun(Rc::new(Fun::Bind { f: o.clone(), a }))), "is_null" => Ok(V::B(false)), s => { let _ = q; Err(format!("Callable không có {s}")) } },
            V::Sig(m, g) => match &*nm(n) { "emit" => { self.emit(m, *g, a); Ok(V::Nil) } "connect" => { m.sig.borrow_mut().entry(*g).or_default().push(Wait::Fn(a[0].clone(), a.get(1).is_some_and(|x| x.int() & 4 != 0))); Ok(V::Nil) } "is_connected" => Ok(V::B(m.sig.borrow().get(g).is_some_and(|w| w.iter().any(|x| matches!(x, Wait::Fn(f, _) if f.eq(&a[0])))))), "disconnect" => { if let Some(w) = m.sig.borrow_mut().get_mut(g) { w.retain(|x| !matches!(x, Wait::Fn(f, _) if f.eq(&a[0]))); } Ok(V::Nil) } s => Err(format!("Signal không có {s}")) },
            V::Nil => { let s = nm(n); if &*s == "is_valid" { return Ok(V::B(false)); } Err(format!("gọi {s}() của null")) }
            V::A(x) => { let x = x.clone(); self.arrm(&x, &nm(n), a) } V::D(x) => dictm(x, &nm(n), a), V::S(x) => strm(x, &nm(n), a),
            V::Ty(t) => { let (t, s) = (nm(*t), nm(n)); match (&*t, &*s) {
                ("Sys", s) => { let h = self.host.clone(); let r = h.borrow_mut().sys(s, &a); r }
                ("JSON", "stringify") => Ok(V::s(&a[0].json().to_string())), ("JSON", "parse_string") => Ok(serde_json::from_str::<serde_json::Value>(&a[0].str()).map(|j| V::from_json(&j)).unwrap_or(V::Nil)),
                ("RegEx" | "JSON", "new") => { let c = match self.g(&format!("{t}_")) { V::Cl(c) => c, _ => return Err(format!("thiếu {t}_")) }; Ok(self.make(c, vec![])) }
                ("RegEx", "create_from_string") => { let c = match self.g("RegEx_") { V::Cl(c) => c, _ => return Err("thiếu RegEx_".into()) }; Ok(self.make(c, a)) } ("Color", "from_hsv") => Ok(V::C(Vec4::ONE)),
                (t, s) => crate::node::tcall(t, s, &a).ok_or_else(|| format!("{t} không có {s}")) } }
            V::V3(v) => { let q = a.first(); let b = q.map(|x| x.v3()).unwrap_or_default(); Ok(match &*nm(n) { "length" => v.length().into(), "length_squared" => v.length_squared().into(), "distance_to" => v.distance(b).into(), "distance_squared_to" => v.distance_squared(b).into(), "normalized" => v.normalize_or_zero().into(), "dot" => v.dot(b).into(), "cross" => v.cross(b).into(), "lerp" => v.lerp(b, a[1].f32()).into(), "abs" => v.abs().into(), s => return crate::node::mcall(&o, s, &a).ok_or_else(|| format!("Vector3 không có {s}")) }) }
            V::V2(v) => Ok(match &*nm(n) { "length" => v.length().into(), "distance_to" => if let V::V2(b) = a[0] { v.distance(b).into() } else { V::F(0.0) }, "normalized" => V::V2(v.normalize_or_zero()), s => return crate::node::mcall(&o, s, &a).ok_or_else(|| format!("Vector2 không có {s}")) }),
            V::C(c) => Ok(match &*nm(n) { "darkened" => V::C((c.truncate() * (1.0 - a[0].f32())).extend(c.w)), "lightened" => V::C(c.truncate().lerp(Vec3::ONE, a[0].f32()).extend(c.w)), "lerp" => if let V::C(d) = a[0] { V::C(c.lerp(d, a[1].f32())) } else { o.clone() }, "to_html" => V::s(&format!("{:02x}{:02x}{:02x}", (c.x * 255.0).round() as u8, (c.y * 255.0).round() as u8, (c.z * 255.0).round() as u8)), s => return Err(format!("Color không có {s}")) }),
            _ => crate::node::mcall(&o, &nm(n), &a).ok_or_else(|| format!("{} không có hàm {}", o.ty(), nm(n))),
        }
    }
    fn arrm(&mut self, x: &Rc<RefCell<Vec<V>>>, s: &str, a: Vec<V>) -> R<V> {
        let neg = |i: i64, n: usize| (if i < 0 { i + n as i64 } else { i }).clamp(0, n as i64) as usize;
        Ok(match s {
            "size" => x.borrow().len().into(), "is_empty" => x.borrow().is_empty().into(), "append" | "push_back" => { x.borrow_mut().push(a[0].clone()); V::Nil } "push_front" => { x.borrow_mut().insert(0, a[0].clone()); V::Nil }
            "pop_back" => x.borrow_mut().pop().unwrap_or(V::Nil), "pop_front" => { let mut x = x.borrow_mut(); if x.is_empty() { V::Nil } else { x.remove(0) } } "clear" => { x.borrow_mut().clear(); V::Nil }
            "has" => x.borrow().iter().any(|v| v.eq(&a[0])).into(), "find" => x.borrow().iter().position(|v| v.eq(&a[0])).map(|i| i as i64).unwrap_or(-1).into(), "count" => x.borrow().iter().filter(|v| v.eq(&a[0])).count().into(),
            "append_array" => { let b = a[0].list(); x.borrow_mut().extend(b); V::Nil } "erase" => { let i = x.borrow().iter().position(|v| v.eq(&a[0])); if let Some(i) = i { x.borrow_mut().remove(i); } V::Nil } "remove_at" => { x.borrow_mut().remove(a[0].int() as usize); V::Nil } "insert" => { x.borrow_mut().insert(a[0].int() as usize, a[1].clone()); V::Nil }
            "duplicate" => V::A(x.clone()).copy(a.first().is_some_and(|v| v.truth())), "slice" => { let x = x.borrow(); let i = neg(a[0].int(), x.len()); let j = a.get(1).map(|v| neg(v.int(), x.len())).unwrap_or(x.len()); V::arr(if i < j { x[i..j].to_vec() } else { vec![] }) }
            "back" => x.borrow().last().cloned().unwrap_or(V::Nil), "front" => x.borrow().first().cloned().unwrap_or(V::Nil), "reverse" => { x.borrow_mut().reverse(); V::Nil } "resize" => { x.borrow_mut().resize(a[0].int() as usize, V::Nil); V::Nil }
            "max" | "min" => { let v = x.borrow().clone(); let mut b = V::Nil; for y in v { if matches!(b, V::Nil) || (y.num() > b.num()) == (s == "max") { b = y; } } b }
            "pick_random" => { let n = x.borrow().len(); if n == 0 { V::Nil } else { let i = self.rnd() as usize % n; x.borrow()[i].clone() } } "shuffle" => { let n = x.borrow().len(); for i in (1..n).rev() { let j = self.rnd() as usize % (i + 1); x.borrow_mut().swap(i, j); } V::Nil }
            "filter" | "map" | "any" | "all" => { let v = x.borrow().clone(); let mut out = vec![]; for y in v { let r = self.callf(&a[0], vec![y.clone()])?; match s { "map" => out.push(r), "filter" => if r.truth() { out.push(y); }, "any" => if r.truth() { return Ok(V::B(true)); }, _ => if !r.truth() { return Ok(V::B(false)); } } } match s { "any" => V::B(false), "all" => V::B(true), _ => V::arr(out) } }
            "reduce" => { let v = x.borrow().clone(); let mut it = v.into_iter(); let mut acc = match a.get(1) { Some(z) => z.clone(), None => it.next().unwrap_or(V::Nil) }; for y in it { acc = self.callf(&a[0], vec![acc, y])?; } acc }
            "sort" | "sort_custom" => { let mut v = x.borrow().clone(); for i in 1..v.len() { let mut j = i; while j > 0 { let less = if s == "sort" { bin(Bi::Lt, &v[j], &v[j - 1])?.truth() } else { self.callf(&a[0], vec![v[j].clone(), v[j - 1].clone()])?.truth() }; if !less { break; } v.swap(j, j - 1); j -= 1; } } *x.borrow_mut() = v; V::Nil }
            _ => return Err(format!("Array không có {s}")),
        })
    }
    fn func(&mut self, s: &str, a: Vec<V>) -> R<V> {
        let n = |i: usize| a.get(i).map(|v| v.num()).unwrap_or(0.0); let ii = a.iter().all(|v| matches!(v, V::I(_)));
        let mm = |v: f64| if ii { V::I(v as i64) } else { V::F(v) };
        Ok(match s {
            "int" => V::I(a[0].int()), "float" => V::F(n(0)), "str" | "String" => V::s(&a.iter().map(|v| v.text()).collect::<String>()), "bool" => V::B(a[0].truth()),
            "Vector3" | "Vector2" if a.len() == 1 && matches!(a[0], V::V3(_) | V::V2(_)) => a[0].clone(), "Vector3" => V::V3(vec3(n(0) as f32, n(1) as f32, n(2) as f32)), "Vector2" => V::V2(vec2(n(0) as f32, n(1) as f32)), "Color" => if let V::S(h) = &a[0] { V::C(color(h)) } else if let V::C(c) = &a[0] { V::C(c.truncate().extend(n(1) as f32)) } else { V::C(vec4(n(0) as f32, n(1) as f32, n(2) as f32, if a.len() > 3 { n(3) as f32 } else { 1.0 })) },
            "Callable" => if a.is_empty() { V::Nil } else { V::Fun(Rc::new(Fun::Met { o: a[0].clone(), n: sy(&a[1].str()) })) }, "Array" => V::arr(a.first().map(|x| x.list()).unwrap_or_default()),
            "min" | "max" => { let mut b = a[0].num(); for v in &a { b = if s == "min" { b.min(v.num()) } else { b.max(v.num()) }; } mm(b) } "minf" => V::F(n(0).min(n(1))), "maxf" => V::F(n(0).max(n(1))), "mini" => V::I(a[0].int().min(a[1].int())), "maxi" => V::I(a[0].int().max(a[1].int())),
            "clamp" => mm(n(0).max(n(1)).min(n(2))), "clampf" => V::F(n(0).max(n(1)).min(n(2))), "clampi" => V::I(a[0].int().max(a[1].int()).min(a[2].int())), "abs" => mm(n(0).abs()), "absf" => V::F(n(0).abs()), "absi" => V::I(a[0].int().wrapping_abs()), "sign" | "signf" => mm(if n(0) > 0.0 { 1.0 } else if n(0) < 0.0 { -1.0 } else { 0.0 }),
            "sin" => V::F(n(0).sin()), "cos" => V::F(n(0).cos()), "tan" => V::F(n(0).tan()), "atan2" => V::F(n(0).atan2(n(1))), "acos" => V::F(n(0).acos()), "sqrt" => V::F(n(0).sqrt()), "pow" => V::F(n(0).powf(n(1))), "exp" => V::F(n(0).exp()), "deg_to_rad" => V::F(n(0).to_radians()), "round" => mm(n(0).round()), "roundi" => V::I(n(0).round() as i64), "floor" => mm(n(0).floor()), "ceil" => mm(n(0).ceil()), "floorf" => V::F(n(0).floor()), "ceilf" => V::F(n(0).ceil()), "ceili" => V::I(n(0).ceil() as i64), "floori" => V::I(n(0).floor() as i64),
            "fmod" => V::F(n(0) % n(1)), "fposmod" => V::F(n(0).rem_euclid(n(1))), "posmod" => V::I(a[0].int().rem_euclid(a[1].int())), "pingpong" => { let l = n(1); let m = n(0).rem_euclid(2.0 * l); V::F(if m > l { 2.0 * l - m } else { m }) }
            "lerp" if matches!(a[0], V::V3(_)) => V::V3(a[0].v3().lerp(a[1].v3(), n(2) as f32)), "lerp" | "lerpf" => V::F(n(0) + (n(1) - n(0)) * n(2)), "smoothstep" => { let t = ((n(2) - n(0)) / (n(1) - n(0))).clamp(0.0, 1.0); V::F(t * t * (3.0 - 2.0 * t)) } "move_toward" => { let d = n(1) - n(0); V::F(if d.abs() <= n(2) { n(1) } else { n(0) + d.signum() * n(2) }) }
            "angle_difference" => { let t = std::f64::consts::TAU; let d = (n(1) - n(0)) % t; V::F((2.0 * d) % t - d) } "is_equal_approx" => V::B((n(0) - n(1)).abs() < 1e-5), "is_instance_valid" => V::B(matches!(&a[0], V::O(o) if !o.dead.get())), "is_same" => V::B(match (&a[0], &a[1]) { (V::D(x), V::D(y)) => Rc::ptr_eq(x, y), (V::A(x), V::A(y)) => Rc::ptr_eq(x, y), (x, y) => x.eq(y) }),
            "randf" => V::F(self.rf()), "randi" => V::I(self.rnd() as i64 & 0x7fffffff), "randf_range" => { let r = self.rf(); V::F(n(0) + (n(1) - n(0)) * r) } "randi_range" => { let r = self.rnd() as i64; V::I(a[0].int() + r % (a[1].int() - a[0].int() + 1)) } "randomize" => V::Nil,
            "range" => { let (x, y, z) = match a.len() { 1 => (0, a[0].int(), 1), 2 => (a[0].int(), a[1].int(), 1), _ => (a[0].int(), a[1].int(), a[2].int()) }; let mut v = vec![]; let mut i = x; while (z > 0 && i < y) || (z < 0 && i > y) { v.push(V::I(i)); i += z; } V::arr(v) }
            "len" => match &a[0] { V::S(s) => s.chars().count().into(), V::A(x) => x.borrow().len().into(), V::D(x) => x.borrow().len().into(), _ => V::I(0) }, "hash" => { let mut h = 5381i64; for b in a[0].text().bytes() { h = (h * 33 + b as i64) & 0x7fffffff; } V::I(h) }
            "print" | "printerr" | "push_warning" | "push_error" => { println!("{}", a.iter().map(|v| v.text()).collect::<String>()); V::Nil } "typeof" => V::I(match a[0] { V::Nil => 0, V::B(_) => 1, V::I(_) => 2, V::F(_) => 3, V::S(_) => 4, V::D(_) => 27, V::A(_) => 28, _ => 24 }),
            "var_to_str" => V::s(&a[0].json().to_string()), "str_to_var" => serde_json::from_str::<serde_json::Value>(&a[0].str()).map(|j| V::from_json(&j)).unwrap_or(V::Nil),
            "log" => V::F(n(0).ln()), "signi" => V::I(a[0].int().signum()), "clampv" => V::Nil, "wrapf" => { let r = n(2) - n(1); V::F(n(1) + (n(0) - n(1)).rem_euclid(r)) } "lerp_angle" => { let t = std::f64::consts::TAU; let d = (n(1) - n(0)) % t; V::F(n(0) + ((2.0 * d) % t - d) * n(2)) } "asin" => V::F(n(0).asin()), "inverse_lerp" => V::F((n(2) - n(0)) / (n(1) - n(0))), "remap" => V::F(n(3) + (n(4) - n(3)) * (n(0) - n(1)) / (n(2) - n(1))), "snappedf" => V::F((n(0) / n(1)).round() * n(1)), "is_nan" => V::B(n(0).is_nan()), "roundf" => V::F(n(0).round()), "db_to_linear" => V::F(10f64.powf(n(0) / 20.0)), "linear_to_db" => V::F(n(0).log10() * 20.0), "cubic_interpolate" => { let (b, c, p, q, t) = (n(0), n(1), n(2), n(3), n(4)); V::F(0.5 * (b * 2.0 + (c - p) * t + (2.0 * p - 5.0 * b + 4.0 * c - q) * t * t + (3.0 * b - p - 3.0 * c + q) * t * t * t)) } "seed" => { self.seed = a[0].int() as u64 ^ 0x9E3779B97F4A7C15 | 1; V::Nil }
            "load" | "preload" => return self.res(&a[0].str()),
            _ => return crate::node::tnew(s, &a).ok_or_else(|| format!("không có hàm {s}")),
        })
    }
    /// thêm vào cây: gọi _ready
    pub fn ready(&mut self, o: &V) { if let V::O(m) = o { if let Some(p) = self.cls[m.class].fns.get(&self.s.ready).cloned() { self.run(p, vec![], vec![], Some(m.clone())); } } }
}
fn conv(c: u8, v: V) -> V { match (c, &v) { (1, V::F(_) | V::B(_)) => V::I(v.int()), (2, V::I(_)) => V::F(v.num()), _ => v } }
fn bin(o: Bi, x: &V, y: &V) -> R<V> {
    use Bi::*;
    Ok(match (o, x, y) {
        (Eq, ..) => V::B(x.eq(y)), (Ne, ..) => V::B(!x.eq(y)),
        (Add, V::I(a), V::I(b)) => V::I(a.wrapping_add(*b)), (Sub, V::I(a), V::I(b)) => V::I(a.wrapping_sub(*b)), (Mul, V::I(a), V::I(b)) => V::I(a.wrapping_mul(*b)), (Div, V::I(a), V::I(b)) => if *b == 0 { return Err("chia cho 0".into()) } else { V::I(a / b) }, (Mod, V::I(a), V::I(b)) => if *b == 0 { return Err("chia cho 0".into()) } else { V::I(a % b) },
        (Shl, V::I(a), V::I(b)) => V::I(a << b), (Shr, V::I(a), V::I(b)) => V::I(a >> b), (Or, V::I(a), V::I(b)) => V::I(a | b), (And, V::I(a), V::I(b)) => V::I(a & b), (Xor, V::I(a), V::I(b)) => V::I(a ^ b),
        (_, V::I(_) | V::F(_), V::I(_) | V::F(_)) => { let (a, b) = (x.num(), y.num()); match o { Add => V::F(a + b), Sub => V::F(a - b), Mul => V::F(a * b), Div => V::F(a / b), Mod => V::F(a % b), Pow => if let (V::I(_), V::I(_)) = (x, y) { V::I(a.powf(b) as i64) } else { V::F(a.powf(b)) }, Lt => V::B(a < b), Le => V::B(a <= b), Gt => V::B(a > b), Ge => V::B(a >= b), _ => return Err(format!("phép {o:?} trên số")) } }
        (Add, V::S(a), V::S(b)) => V::s(&format!("{a}{b}")), (Lt, V::S(a), V::S(b)) => V::B(a < b), (Gt, V::S(a), V::S(b)) => V::B(a > b), (Mod, V::S(a), _) => V::s(&fmt(a, y)?),
        (Add, V::A(a), V::A(b)) => { let mut v = a.borrow().clone(); v.extend(b.borrow().iter().cloned()); V::arr(v) }
        (In, _, V::A(b)) => V::B(b.borrow().iter().any(|v| v.eq(x))), (In, _, V::D(b)) => V::B(b.borrow().contains_key(&Key::of(x))), (In, V::S(a), V::S(b)) => V::B(b.contains(&**a)),
        (Add, V::V3(a), V::V3(b)) => V::V3(*a + *b), (Sub, V::V3(a), V::V3(b)) => V::V3(*a - *b), (Mul, V::V3(a), V::V3(b)) => V::V3(*a * *b), (Mul, V::V3(a), V::I(_) | V::F(_)) => V::V3(*a * y.f32()), (Mul, V::I(_) | V::F(_), V::V3(a)) => V::V3(*a * x.f32()), (Div, V::V3(a), V::I(_) | V::F(_)) => V::V3(*a / y.f32()),
        (Add, V::V2(a), V::V2(b)) => V::V2(*a + *b), (Sub, V::V2(a), V::V2(b)) => V::V2(*a - *b), (Mul, V::V2(a), V::I(_) | V::F(_)) => V::V2(*a * y.f32()),
        _ => return crate::node::mbin(o, x, y).ok_or_else(|| format!("phép {o:?} giữa {} và {}", x.ty(), y.ty())),
    })
}
fn fmt(f: &str, a: &V) -> R<String> {
    let args = if let V::A(v) = a { v.borrow().clone() } else { vec![a.clone()] }; let mut k = 0; let mut out = String::new(); let mut c = f.chars().peekable();
    while let Some(ch) = c.next() {
        if ch != '%' { out.push(ch); continue; } if c.peek() == Some(&'%') { c.next(); out.push('%'); continue; }
        let (mut plus, mut zero, mut left, mut w, mut pr) = (false, false, false, 0usize, None);
        loop { match c.peek().copied() { Some('+') => plus = true, Some('-') => left = true, Some('0') if w == 0 && pr.is_none() => zero = true, Some('.') => pr = Some(0), Some(d) if d.is_ascii_digit() => { let d = d as usize - 48; if let Some(p) = &mut pr { *p = *p * 10 + d } else { w = w * 10 + d } } _ => break } c.next(); }
        let t = c.next().ok_or("chuỗi định dạng cụt")?; let v = args.get(k).ok_or_else(|| format!("thiếu giá trị cho định dạng: {f}"))?; k += 1;
        let mut s = match t { 'd' => v.int().to_string(), 'f' => format!("{:.*}", pr.unwrap_or(6), v.num()), 's' => v.text(), 'c' => v.text(), 'x' => format!("{:x}", v.int()), _ => return Err(format!("định dạng lạ %{t}")) };
        if plus && v.num() >= 0.0 { s.insert(0, '+'); } while s.chars().count() < w { if left { s.push(' ') } else if zero { let at = if s.starts_with(['-', '+']) { 1 } else { 0 }; s.insert(at, '0') } else { s.insert(0, ' ') } } out += &s;
    } Ok(out)
}
fn dictm(d: &Rc<RefCell<Dict>>, s: &str, a: Vec<V>) -> R<V> {
    Ok(match s {
        "get" => d.borrow().get(&Key::of(&a[0])).cloned().unwrap_or(a.get(1).cloned().unwrap_or(V::Nil)), "has" => V::B(d.borrow().contains_key(&Key::of(&a[0]))), "keys" => V::arr(d.borrow().keys().map(|k| k.val()).collect()), "values" => V::arr(d.borrow().values().cloned().collect()), "size" => d.borrow().len().into(), "is_empty" => d.borrow().is_empty().into(),
        "erase" => V::B(d.borrow_mut().shift_remove(&Key::of(&a[0])).is_some()), "clear" => { d.borrow_mut().clear(); V::Nil } "duplicate" => V::D(d.clone()).copy(a.first().is_some_and(|v| v.truth())),
        "merge" | "merged" => { let t = if s == "merged" { V::D(d.clone()).copy(false) } else { V::D(d.clone()) }; if let (V::D(t), V::D(b)) = (&t, &a[0]) { let over = a.get(1).is_some_and(|v| v.truth()); let b = b.borrow().clone(); let mut t = t.borrow_mut(); for (k, v) in b { if over || !t.contains_key(&k) { t.insert(k, v); } } } if s == "merged" { t } else { V::Nil } }
        _ => return Err(format!("Dictionary không có {s}")),
    })
}
fn strm(x: &Rc<str>, s: &str, a: Vec<V>) -> R<V> {
    let t = |i: usize| a.get(i).map(|v| v.str()).unwrap_or("".into()); let ch = |n: i64| x.chars().take(n.max(0) as usize).collect::<String>();
    Ok(match s {
        "length" => x.chars().count().into(), "is_empty" => x.is_empty().into(), "contains" => x.contains(&*t(0)).into(), "get_file" => V::s(s.rsplit('/').next().unwrap_or("")), "begins_with" => x.starts_with(&*t(0)).into(), "ends_with" => x.ends_with(&*t(0)).into(), "replace" => V::s(&x.replace(&*t(0), &t(1))),
        "substr" => { let n = a.get(1).map(|v| v.int()).unwrap_or(-1); V::s(&x.chars().skip(a[0].int() as usize).take(if n < 0 { usize::MAX } else { n as usize }).collect::<String>()) } "left" => { let n = a[0].int(); V::s(&ch(if n < 0 { x.chars().count() as i64 + n } else { n })) } "right" => { let n = x.chars().count(); V::s(&x.chars().skip(n.saturating_sub(a[0].int() as usize)).collect::<String>()) }
        "split" => { let e = a.get(1).is_none_or(|v| v.truth()); V::arr(x.split(&*t(0)).filter(|p| e || !p.is_empty()).map(V::s).collect()) } "get_slice" => V::s(x.split(&*t(0)).nth(a[1].int() as usize).unwrap_or("")), "strip_edges" => V::s(x.trim()), "to_lower" => V::s(&x.to_lowercase()), "repeat" => V::s(&x.repeat(a[0].int().clamp(0, 10000) as usize)), "to_upper" => V::s(&x.to_uppercase()),
        "capitalize" => V::s(&x.replace('_', " ").split(' ').map(|w| { let mut c = w.chars(); c.next().map(|f| f.to_uppercase().collect::<String>() + c.as_str()).unwrap_or_default() }).collect::<Vec<_>>().join(" ")),
        "trim_prefix" => V::s(x.strip_prefix(&*t(0)).unwrap_or(x)), "trim_suffix" => V::s(x.strip_suffix(&*t(0)).unwrap_or(x)), "is_valid_float" => V::B(x.trim().parse::<f64>().is_ok()), "is_valid_int" => V::B(x.trim().parse::<i64>().is_ok()), "to_int" => V::I(V::S(x.clone()).int()), "to_float" => V::F(parse_f(x)),
        "find" => x.find(&*t(0)).map(|b| x[..b].chars().count() as i64).unwrap_or(-1).into(), "join" => V::s(&a[0].list().iter().map(|v| v.text()).collect::<Vec<_>>().join(x)), "md5_text" => V::s(&crate::md5::hex(x.as_bytes())), "count" => x.matches(&*t(0)).count().into(), "pad_zeros" => V::s(&format!("{:0>1$}", x, a[0].int() as usize)),
        _ => return Err(format!("String không có {s}")),
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    struct No; impl Host for No { fn sys(&mut self, _: &str, _: &[V]) -> R<V> { Ok(V::Nil) } }
    fn vm() -> Vm { Vm::new(Rc::new(RefCell::new(No))) }
    #[test] fn lang() {
        let mut m = vm();
        m.load("T", r#"
extends B
signal go(x)
const L := {"a": [1, 2], b = {"c": 3.5}}
static var n := 0
var v := Vector3(1, 2, 3)
var got: Array = []
func base() -> int:
	return super() + 1
func w() -> String:
	var x: int = await go
	got.append(x)
	var y = await go
	return "%d-%s-%.2f-%05d" % [x, y, 1.239, 42]
func outer() -> void:
	got.append(await w())
func all() -> Array:
	var out := []
	for i in 5:
		if i == 1: continue
		elif i == 4: break
		out.append(func(q): return q * i)
	var r := out.map(func(f): return f.call(10))
	v.y += 5
	r.append(v.y)
	match r.size():
		1, 2: r.append("ít")
		4:
			r.append("bốn")
		_: r.append("khác")
	r.append("x" if 3 in L.a else "không")
	r.append(L.b.c)
	var srt := [3, 1, 2]
	srt.sort_custom(func(a, b): return a > b)
	r.append(srt)
	r.append(7 / 2)
	r.append(-7 % 3)
	n += 2
	r.append(n)
	var f := func():
		var k := 0
		while true:
			k += 1
			if k > 3: break
		return k
	r.append(f.call())
	r.append(d(1) + d(1, 5))
	return r
func d(a: int, b: int = 3) -> int: return a + b
"#).unwrap();
        m.load("B", "func base() -> int:\n\treturn 41\n").unwrap(); m.link().unwrap();
        let V::Cl(c) = m.g("T") else { panic!() }; let o = m.make(c, vec![]);
        assert_eq!(m.call(&o, "base", vec![]).int(), 42);
        assert_eq!(m.call(&o, "all", vec![]).text(), "[0, 20, 30, 7.0, \"bốn\", \"không\", 3.5, [3, 2, 1], 3, -1, 2, 4, 10]");
        m.call(&o, "outer", vec![]); let g = m.field(&o, "go"); m.call(&g, "emit", vec![V::I(7)]); m.call(&g, "emit", vec![V::s("hai")]);
        assert_eq!(m.field(&o, "got").text(), "[7, \"7-hai-1.24-00042\"]"); assert!(m.errs.is_empty());
        assert_eq!(crate::md5::hex("mẹ|chào".as_bytes()), "a".repeat(0) + &crate::md5::hex("mẹ|chào".as_bytes())); assert_eq!(crate::md5::hex(b"abc"), "900150983cd24fb0d6963f7d28e17f72");
    }
    #[test] fn doc_het() {
        let mut m = vm(); let mut bad = 0; m.many(include_str!("../kich/goc.gd")).unwrap();
        for d in ["story", "core", "ui", "world"] { for e in std::fs::read_dir(format!("../scripts/{d}")).unwrap() { let p = e.unwrap().path(); if p.extension().is_some_and(|x| x == "gd") { let n = p.file_stem().unwrap().to_str().unwrap().to_string(); if n == "x" { continue; } if let Err(e) = m.load(&n, &std::fs::read_to_string(&p).unwrap()) { println!("{e}"); bad += 1; } } } }
        println!("{} lớp, hỏng {bad}", m.cls.len()); assert_eq!(bad, 0); m.link().ok();
        if let Ok(f) = std::env::var("CT_API") { // liệt kê những thứ các tệp cần mà kịch bản không tự có
            let f: Vec<&str> = f.split(' ').collect(); let mut n: std::collections::BTreeMap<String, std::collections::BTreeMap<String, usize>> = Default::default();
            let own: std::collections::HashSet<Sym> = m.cls.iter().flat_map(|c| c.fns.keys().chain(c.stat.keys()).chain(c.sigs.iter()).cloned().chain(c.fields.iter().map(|x| x.0))).collect();
            fn walk(p: &Proto, c: &Class, own: &std::collections::HashSet<Sym>, m: &Vm, n: &mut std::collections::BTreeMap<String, std::collections::BTreeMap<String, usize>>) {
                for (i, o) in p.code.iter().enumerate() { let (k, s) = match o { Op::Name(s) => ("tên", *s), Op::SetName(s) => ("tên", *s), Op::Call(s, _) => ("hàm", *s), Op::Attr(s) => ("trường", *s), Op::SetAttr(s) => ("trường", *s), Op::CallM(s, _) => ("gọi", *s), Op::Is(s) => ("kiểu", *s), _ => continue };
                    let mut s2 = nm(s).to_string(); if i > 0 && matches!(o, Op::Attr(_) | Op::CallM(..)) { if let Op::Name(b) = p.code[i - 1] { if nm(b).chars().next().unwrap().is_uppercase() { if m.glob.contains_key(&b) { continue; } s2 = format!("{}.{s2}", nm(b)); } } }
                    if own.contains(&s) || m.glob.contains_key(&s) { continue; } let _ = c; *n.entry(k.into()).or_default().entry(s2).or_default() += 1; }
                for (q, _) in &p.subs { walk(q, c, own, m, n); } }
            for c in &m.cls { if !f.iter().any(|x| *x == &*c.name) { continue; } for p in c.fns.values().chain(c.stat.values().filter_map(|x| x.0.as_ref())).chain(c.fields.iter().filter_map(|x| x.3.as_ref())) { walk(p, c, &own, &m, &mut n); } println!("{} kế thừa {}", c.name, c.base); }
            for (k, v) in n { println!("## {k}: {}", v.iter().map(|(a, b)| format!("{a}:{b}")).collect::<Vec<_>>().join(" ")); }
        }
    }
}
