use crate::gd::*; use std::rc::Rc; use glam::*; use crate::kich::Kich;
#[derive(Default)] pub struct Gui {}
impl Gui { pub fn key(_: &mut Kich, _: i64) -> bool { false } }
pub fn min_of(_: &Rc<Obj>) -> Vec2 { Vec2::ZERO }
pub fn paint(_: &str, _: &[V]) -> V { V::Nil }
pub fn scroll_to(_: &Rc<Obj>, _: &Rc<Obj>) {}
