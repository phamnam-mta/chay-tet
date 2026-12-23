extends Node3D
var dir := ""
const CAST := [
	{"shirt": Color("#e8711a"), "pants": Color("#2f3a4c")}, {"shirt": Color("#3f7d52")}, {"shirt": Color("#3a6fb5"), "hair": Color("#5b3a22")},
	{"shirt": Color("#54616b"), "hair": Color("#8c8780"), "beard": true}, {"shirt": Color("#efe9da"), "long_sleeve": false, "shorts": true, "cut": "dinh"},
	{"shirt": Color("#7a4a6a"), "female": true, "long_hair": true, "smile": true, "hair": Color("#3a3230")}, {"shirt": Color("#c2363b"), "female": true, "cut": "bob"},
	{"shirt": Color("#e0b23c"), "female": true, "cut": "duoi"}, {"shirt": Color("#4f7f78"), "female": true, "cut": "bui"},
	{"shirt": Color("#6b4f3a"), "female": true, "scarf": true, "smile": true, "hair": Color("#d5d1c8")}]
func _ready() -> void:
	get_tree().root.size = Vector2i(1920, 1080)
	var than := "--than" in OS.get_cmdline_user_args()
	var st := Stage.new()
	add_child(st)
	var probe := not "--den" in OS.get_cmdline_user_args()
	st._set = Node3D.new()
	st.add_child(st._set)
	if probe:
		StageActor.room = {"probe": RoomView.probe("toi"), "g0": RoomView.R.G0, "g1": RoomView.R.G1, "gn": Vector3(RoomView.R.GN), "origin": st.position, "key": "toi"}
		st._air(Color("#5a5048"), Color.BLACK, 0.0)
		st.env.tonemap_exposure = 1.95
	else:
		st._air(Color("#8a8a88"), Color("#e6e4de"), 0.6)
		st._spot(Vector3(2.5, 3.5, 5), Vector3(0, 0.5, 0), Color("#fff0d8"), 9.0, 12.0, 40.0)
	var i := 0
	for o in CAST:
		var a := StageActor.new()
		st._set.add_child(a)
		var row := i / 5
		var at := Vector3(-0.92 + (i % 5) * 0.46, 1.05 - row * 0.52, 0.3 + row * 0.35) if not than else Vector3(-2.0 + i * 0.44, 0, 0.2)
		a.build(o.merged({"at": at, "yaw": 0.35 if i % 2 else -0.3, "anim": "stand" if i % 3 else "talk", "pose": "stool" if than and i in [1, 6] else "stand"}))
		if than and i in [0, 5]: a.hold(1.0, "cup")
		if than and i == 1:
			a.play("eat")
			a.hold(1.0, "sticks")
			a.hold(-1.0, "bowl")
		if not than:
			for l in a.legs: l.visible = false
			a.torso.position.y = -0.40
			a._t = 0.4
		i += 1
	st._shots = [[Vector3(0.0, 1.05, 2.85), Vector3(0.0, 1.0, 0), 28.0]] if not than else [[Vector3(0.0, 1.15, 5.6), Vector3(0.0, 0.78, 0), 26.0]]
	st.current = "x"
	st.tilt = 0.0
	st._aim(1.0)
	st.cam.current = true
	for k in 12: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir + ("/mat_than" if than else "/mat") + ("" if probe else "_den") + ".png")
	get_tree().quit()
