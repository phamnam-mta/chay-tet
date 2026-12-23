class_name Waypoint
extends Node3D
## Điểm đón / trả nhìn thấy được từ xa: cột sáng, vòng tròn dưới đất, tên khách,
## và người khách đứng ở mép đường vẫy tay.

var _beam: MeshInstance3D
var _ring: MeshInstance3D
var title := ""
var _person: Node3D
var _body: MeshInstance3D
var _arm: MeshInstance3D
var _mat: ShaderMaterial
var _t := 0.0
var bike: Bike
var kind := ""            # pickup | drop | stop
var _walking := false
var _look := {}
var _female := false
var _frames: Array[Mesh] = []
var _props: MeshInstance3D

func _ready() -> void:
	_beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.9
	cyl.bottom_radius = 0.9
	cyl.height = 60.0
	cyl.radial_segments = 10
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	_beam.mesh = cyl
	_beam.position.y = 30.0
	_beam.material_override = _glow(0.2, true)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	_ring = MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 2.5
	tor.outer_radius = 3.0
	tor.rings = 32
	tor.ring_segments = 6
	_ring.mesh = tor
	_ring.scale = Vector3(1, 0.15, 1)
	_ring.position.y = 0.12
	_ring.material_override = _glow(0.85, false)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_mat = ShaderMaterial.new()
	_mat.shader = Gfx.shader("res://shaders/city.gdshader")
	_mat.set_shader_parameter("wall_tex_amount", 0.0)
	_person = Node3D.new()
	add_child(_person)
	_body = MeshInstance3D.new()
	_body.material_override = _mat
	_person.add_child(_body)
	_arm = MeshInstance3D.new()
	_arm.material_override = _mat
	_arm.position = Vector3(0.18, 1.27, 0)
	_person.add_child(_arm)
	_props = MeshInstance3D.new()
	_props.material_override = _mat
	add_child(_props)
	visible = false

func _glow(alpha: float, through: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(UIKit.GOLD, alpha)
	m.no_depth_test = through
	m.disable_fog = true
	return m

func show_pickup(road: Vector3, stand: Vector3, who: String, shirt: Color, hat: String, older: bool, female: bool = false) -> void:
	_female = female
	_place("pickup", road, Color("#ffae00"), who)
	_build_person(shirt, hat, older)
	_person.visible = true
	_person.position = stand - road
	_walking = false

func show_props(mesh: Mesh, stand: Vector3) -> void:
	## Đồ vật quanh người gọi, quay mặt ra đường.
	_props.mesh = mesh
	_props.position = stand - position
	_props.position.y = 0.16
	var out := _props.position * Vector3(1, 0, 1)
	_props.rotation.y = atan2(out.x, out.z)
	_props.position += out.normalized() * 0.5      # lùi hẳn vào vỉa hè

func tint(c: Color) -> void:
	(_beam.material_override as StandardMaterial3D).albedo_color = Color(c, 0.2)
	(_ring.material_override as StandardMaterial3D).albedo_color = Color(c, 0.85)

func show_drop(road: Vector3, text: String) -> void:
	_place("drop", road, UIKit.TEAL, text)
	_person.visible = false

func show_stop(road: Vector3, text: String) -> void:
	_place("stop", road, UIKit.GOLD, text)
	_person.visible = false

func _place(k: String, p: Vector3, col: Color, text: String) -> void:
	kind = k
	position = Vector3(p.x, 0, p.z)
	title = text
	(_beam.material_override as StandardMaterial3D).albedo_color = Color(col, 0.2)
	(_ring.material_override as StandardMaterial3D).albedo_color = Color(col, 0.85)
	visible = true

func clear() -> void:
	_props.mesh = null
	visible = false
	kind = ""

func walk_to_bike() -> void:
	_walking = true

func set_night(f: float) -> void:
	_mat.set_shader_parameter("night", f)

func _build_person(shirt: Color, hat: String, older: bool) -> void:
	_look = Figure.dress(shirt, hat == "non" or _female, older)
	_look.merge({"non": hat == "non", "wave": true, "q": 10}, true)
	_frames.clear()
	for i in 9:       # khung 0 đứng, 1..8 bước đi
		var kit := MeshKit.new()
		Figure.add(kit, Transform3D(), _look.merged({"pose": "stand" if i == 0 else "walk", "step": (i - 1) / 8.0}))
		_frames.append(kit.to_mesh())
	_body.mesh = _frames[0]
	var ak := MeshKit.new()
	var t := Transform3D()
	var th := 0.82 if _look.female else 1.0
	ak.limb(t, Vector3.ZERO, Vector3(0.03, -0.24, 0), 0.062 * th, 0.05 * th, shirt, 10)
	ak.limb(t, Vector3(0.03, -0.24, 0), Vector3(0.0, -0.46, 0.03), 0.047 * th, 0.036 * th, shirt, 10)
	ak.sq(Transform3D(Basis(), Vector3(0, -0.51, 0.03)), Vector3(0.042, 0.055, 0.03), 1.0, _look.skin, 10, 5)
	_arm.mesh = ak.to_mesh()

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var s := 1.0 + 0.08 * sin(_t * 3.0)
	_ring.scale = Vector3(s, 0.15, s)
	if bike == null:
		return
	# cột sáng: xa thì rõ, tới gần thì nhạt để không che đường
	var d := bike.position.distance_to(position)
	(_beam.material_override as StandardMaterial3D).albedo_color.a = clamp(d / 90.0, 0.1, 0.5)
	if _person.visible:
		var to := bike.position - _person.global_position
		to.y = 0
		_person.rotation.y = atan2(to.x, to.z)
		if _walking:
			_arm.rotation = Vector3(sin(_t * 8.0) * 0.4, 0, 0)
			if to.length() > 0.7:
				_person.position += to.normalized() * min(3.2 * delta, to.length())
				_body.mesh = _frames[1 + int(_t * 10.0) % 8]
		else:
			_body.mesh = _frames[0]
			_arm.rotation = Vector3(-0.1, 0, PI - 0.55 + 0.35 * sin(_t * 7.0))      # giơ tay vẫy
