extends SceneTree
## Chờ các autoload sẵn sàng rồi mới nạp bộ xuất dữ liệu cho bản Rust.
func _process(_d: float) -> bool:
	load("res://tools/rust/xuat.gd").new().run(OS.get_cmdline_user_args()[0])
	return true
