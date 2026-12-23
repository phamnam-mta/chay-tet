"""Ghi src/kho.rs: bảng các tệp kèm theo trò chơi (bản cài nhúng thẳng, bản web tải khi cần)."""
import os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','rust')
o=["//! Tệp kèm theo: do tools/rust/kho.py ghi.","use std::borrow::Cow;","#[cfg(not(target_arch = \"wasm32\"))]","pub fn get(n: &str) -> Option<Cow<'static, [u8]>> { Some(Cow::Borrowed(match n {"]
for d in ['canh','tieng']:
    p=os.path.join(R,'data',d)
    if os.path.isdir(p):
        for f in sorted(os.listdir(p)): o.append(f'    "{d}/{f}" => include_bytes!("../data/{d}/{f}"),')
o+=["    _ => return None }))","}","#[cfg(target_arch = \"wasm32\")]","pub fn get(n: &str) -> Option<Cow<'static, [u8]>> { crate::store::fetch(n).map(Cow::Owned) }"]
open(os.path.join(R,'src','kho.rs'),'w').write('\n'.join(o)+'\n')
