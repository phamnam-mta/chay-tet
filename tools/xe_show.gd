extends SceneTree
## Chụp xe nhìn gần: godot -s tools/xe_show.gd -- <thư mục>
func _init() -> void:
	root.size = Vector2i(1600, 900)
	var w := Node3D.new()
	root.add_child(w)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	sun.light_energy = 1.6
	w.add_child(sun)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("#a9b8c4")
	we.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment.tonemap_exposure = 1.3
	w.add_child(we)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/city.gdshader")
	mat.set_shader_parameter("wall_tex_amount", 0.0)
	mat.set_shader_parameter("in_street", 0.0)
	Models.detail = 0.62
	var duong := Models.car(Color("#f4f4f2"))
	Models.detail = 1.0
	var red := Color("#c83a2c")
	for q in [[Models.scooter(red, false), Vector3(-1.75, 0, 0), 0.9], [Models.scooter(red, false), Vector3(-0.35, 0, 0), 3.7], [Models.scooter(Color("#2a4f9a"), true, Color("#e8711a"), Color("#ff8a1d")), Vector3(1.0, 0, -0.2), 2.6], [Models.car(Color("#8b1e24")), Vector3(3.6, 0, -2.0), 0.7], [duong, Vector3(-2.4, 0, -4.0), 2.5]]:
		var mi := MeshInstance3D.new()
		mi.mesh = q[0]
		mi.material_override = mat
		mi.position = q[1]
		mi.rotation.y = q[2]
		w.add_child(mi)
		print("tam giac ", q[0].surface_get_array_len(0) / 3)
	var cam := Camera3D.new()
	cam.fov = 40
	w.add_child(cam)
	cam.look_at_from_position(Vector3(0.4, 1.5, 4.6), Vector3(0.4, 0.62, 0))
	for i in 6: await process_frame
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/xe.png")
	quit()
