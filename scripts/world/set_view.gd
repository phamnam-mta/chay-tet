class_name SetView
extends RoomView
## Quán cơm, phở, lẩu, trà đá, bếp quê: khung cảnh và ánh sáng tính sẵn (tools/bake/lam_canh.sh), cách làm như phòng 204.

const Sets := preload("res://scripts/world/set_data.gd")
const GLOSS := {"son": 0.35, "go": 0.3, "gach": 0.8, "vai": 0.0, "men": 1.0, "voi": 0.0, "via": 0.22, "do": 0.0, "rom": 0.0, "nen": 0.12, "bien": 0.3}

static func light(ten: String, at: Vector3) -> Dictionary:
	## Cho StageActor.room: người và đồ rời lấy sáng từ lưới của cảnh này.
	var d: Dictionary = Sets.SETS[ten]
	return {"probe": RoomView.probe(ten + "_a", d.GN), "g0": d.G0, "g1": d.G1, "gn": Vector3(d.GN), "origin": at, "key": ten}

func open_set(ten: String, layer: int) -> SetView:
	var d: Dictionary = Sets.SETS[ten]
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://assets/room/canh_%s.res" % ten)
	mi.layers = layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var lm: Texture2D = load("res://assets/room/canh_%s_a.png" % ten)
	var lamp: Array = d.den[0] if not d.den.is_empty() else []
	for i in mi.mesh.get_surface_count():
		var k: String = mi.mesh.surface_get_name(i)
		var m := ShaderMaterial.new()
		m.shader = Gfx.shader("res://shaders/room.gdshader")
		m.set_shader_parameter("light_map", lm)
		m.set_shader_parameter("light_max", d.max * d.gain)
		if k != "son":
			m.set_shader_parameter("tex", load("res://assets/room/%s.jpg" % k))
		m.set_shader_parameter("gloss", GLOSS.get(k, 0.0))
		m.set_shader_parameter("rough", 0.10 if k in ["men", "son"] else 0.20)
		m.set_shader_parameter("key_pos", d.key)
		m.set_shader_parameter("win", d.get("soi", Vector3.ZERO))
		m.set_shader_parameter("win_z", d.get("soi_z", -9.0))
		m.set_shader_parameter("win_box", d.get("soi_box", Vector4(-9, 0.5, 9, 6)))
		m.set_shader_parameter("win_bar", 0.0)
		m.set_shader_parameter("lamp", Vector3(9.0, 6.4, 3.4) if not lamp.is_empty() else Vector3.ZERO)
		m.set_shader_parameter("lamp_pos", lamp[0] if not lamp.is_empty() else Vector3.UP)
		mi.set_surface_override_material(i, m)
		_mats.append(m)
	for q in d.den:      # bóng đèn sáng thật
		var k := MeshKit.new()
		k.sq(Transform3D(Basis(), q[0]), Vector3(1, 1.2, 1) * q[1], 1.0, q[2], 16, 9)
		_flat(k, q[3], layer)
	return self
