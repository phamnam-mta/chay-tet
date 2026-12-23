extends SceneTree
## Chụp dàn người ngoài phố, nam hàng trên nữ hàng dưới: godot -s tools/people_show.gd -- <thư mục>
func _init() -> void:
	var r3 := Node3D.new()
	root.add_child(r3)
	root.size = Vector2i(1600, 1100)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.shadow_enabled = true
	r3.add_child(sun)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("#b9c4c8")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color("#dfe6f0")
	we.environment.ambient_light_energy = 0.6
	we.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment.tonemap_exposure = 1.0
	sun.light_energy = 1.1
	sun.light_color = Color(1.0, 0.93, 0.82)
	RenderingServer.global_shader_parameter_set("g_sun", sun.basis.z)
	r3.add_child(we)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/city.gdshader")
	mat.set_shader_parameter("wall_tex_amount", 0.0)
	var back := "--back" in OS.get_cmdline_user_args()
	var t0 := Time.get_ticks_usec()
	var n := 0
	var tris := 0
	for row in 3:
		for i in 8:
			var k := MeshKit.new()
			var o := Figure.look(i, row == 1)
			o.q = 14 if row < 2 else 6
			if row == 2:
				o = Figure.look(i, i % 2 == 1)
				o.merge({"q": 6, "pose": ["walk", "walk", "stool", "stool", "ride", "ride", "back", "back"][i], "step": 0.2})
				if i > 3: o.helmet = Color(["#d9d9d9", "#e8607a"][i % 2])
			Figure.add(k, Transform3D(), o)
			var mi := MeshInstance3D.new()
			mi.mesh = k.to_mesh()
			mi.material_override = mat
			mi.position = Vector3(-3.7 + i * 1.05, 4.0 - row * 2.0, 0)
			mi.rotation.y = 0.3 + (PI if back else 0.0)
			r3.add_child(mi)
			if row == 2:
				n += 1
				tris += k.v.size() / 3
	print("dựng: ", (Time.get_ticks_usec() - t0) / 24000.0, " ms/người · người qua đường ", tris / n, " tam giác")
	var cam := Camera3D.new()
	cam.fov = 32
	r3.add_child(cam)
	cam.look_at_from_position(Vector3(0, 3.0, 11.2), Vector3(0, 2.95, 0))
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + ("/nguoi_sau.png" if back else "/nguoi.png"))
	if not back:
		cam.fov = 13
		cam.look_at_from_position(Vector3(-1.6, 3.3, 11.2), Vector3(-1.6, 3.0, 0))
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/nguoi_gan.png")
	quit()
