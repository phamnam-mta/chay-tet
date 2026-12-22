extends SceneTree
## Chụp mô hình người và xe ngoài phố: godot -s tools/model_show.gd -- <thư mục>
func _init() -> void:
	var root3 := Node3D.new()
	root.add_child(root3)
	root.size = Vector2i(1500, 800)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	root3.add_child(sun)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("#a9b8c4")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.5
	root3.add_child(we)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/city.gdshader")
	mat.set_shader_parameter("wall_tex_amount", 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var ms: Array = [Models.scooter(Color("#c83a2c"), true, Color("#e8711a"), Color("#ff8a1d"), true)]
	ms.append(Models.scooter(Color("#2a4f9a"), true, Color("#c0392b"), Color("#222222")))
	for i in 5:
		var k := MeshKit.new()
		Props.person(k, Vector3.ZERO, 0.0, rng, i == 4, "non" if i == 1 else "", i / 8.0 if i in [2, 3] else -1.0)
		ms.append(k.to_mesh())
	var kv := MeshKit.new()
	Props.vendor(kv, Vector3.ZERO, 0.0, rng, 0.2)
	ms.append(kv.to_mesh())
	ms.append(Models.car(Color("#8b1e24")))
	var t0 := Time.get_ticks_usec()
	for i in 8:
		var kk := MeshKit.new()
		Props.person(kk, Vector3.ZERO, 0.0, rng, false, "", i / 8.0)
	print("dung nguoi tam: ", (Time.get_ticks_usec() - t0) / 8000.0, " ms/nguoi")
	t0 = Time.get_ticks_usec()
	var kc := MeshKit.new()
	for i in 100: Props.parked_bike(kc, Vector3.ZERO, 0.3, rng)
	print("chep xe dung tam: ", (Time.get_ticks_usec() - t0) / 100000.0, " ms/xe, tam giac ", kc.v.size() / 300)
	Models.detail = 0.62
	print("xe trong dong tam giac: ", Models.scooter(Color.RED).surface_get_array_len(0) / 3)
	Models.detail = 1.0
	var x := -4.6
	for m in ms:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = mat
		mi.position = Vector3(x, 0, 0)
		mi.rotation.y = 0.6
		root3.add_child(mi)
		x += 1.15
		print("tam giac ", m.surface_get_array_len(0) / 3)
	var cam := Camera3D.new()
	cam.fov = 38
	root3.add_child(cam)
	cam.look_at_from_position(Vector3(0.6, 2.0, 9.5), Vector3(0.4, 0.85, 0))
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/model.png")
	quit()
