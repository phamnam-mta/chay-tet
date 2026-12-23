//! Tệp tiếng thu sẵn: danh sách và độ dài.
use std::collections::HashMap;
pub fn lengths() -> HashMap<String, f32> { include_str!("../data/giong.txt").lines().filter_map(|l| { let (a, b) = l.split_once(' ')?; Some((format!("{a}.mp3"), b.parse().ok()?)) }).collect() }

pub fn play(_id: i64, _p: &str, _db: f32, _pitch: f32) {}
pub fn stop(_id: i64) {}
pub fn vol(_id: i64, _db: f32) {}
pub fn bus(_db: f32) {}
