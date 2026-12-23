extends SceneTree
## Chụp người nhìn gần: godot -s tools/face_show.gd -- <thư mục> [--than]
func _initialize() -> void:
	await process_frame
	var w: Node = load("res://tools/face_show_in.gd").new()
	w.dir = OS.get_cmdline_user_args()[0]
	root.add_child(w)
