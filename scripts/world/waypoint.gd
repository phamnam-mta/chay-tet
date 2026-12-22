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
	_mat.shader = load("res://shaders/city.gdshader")
	_mat.set_shader_parameter("wall_tex_amount", 0.0)
	_person = Node3D.new()
	add_child(_person)
	_body = MeshInstance3D.new()
	_body.material_override = _mat
	_person.add_child(_body)
	_arm = MeshInstance3D.new()
	_arm.material_override = _mat
	_arm.position = Vector3(0.27, 1.42, 0)
	_person.add_child(_arm)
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

func show_pickup(road: Vector3, stand: Vector3, who: String, shirt: Color, hat: String, older: bool) -> void:
	_place("pickup", road, Color("#ffae00"), who)
	_build_person(shirt, hat, older)
	_person.visible = true
	_person.position = stand - road
	_walking = false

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
	visible = false
	kind = ""

func walk_to_bike() -> void:
	_walking = true

func set_night(f: float) -> void:
	_mat.set_shader_parameter("night", f)

func _build_person(shirt: Color, hat: String, older: bool) -> void:
	var kit := MeshKit.new()
	var pants := Color("#39404d")
	var skin := Color("#d39f78")
	var hair := Color("#c9c5bd") if older else Color("#1c1c1c")
	for sx in [-0.1, 0.1]:
		kit.boxp(Vector3(sx, 0.42, 0), Vector3(0.15, 0.84, 0.19), pants)
		kit.boxp(Vector3(sx, 0.05, 0.05), Vector3(0.15, 0.1, 0.3), Color("#20201f"))
	kit.boxp(Vector3(0, 1.16, 0), Vector3(0.44, 0.64, 0.25), shirt)
	kit.boxp(Vector3(-0.28, 1.13, 0), Vector3(0.12, 0.6, 0.14), shirt)
	kit.boxp(Vector3(-0.28, 0.79, 0), Vector3(0.1, 0.12, 0.11), skin)
	kit.boxp(Vector3(0, 1.63, 0), Vector3(0.22, 0.27, 0.22), skin)
	kit.boxp(Vector3(0, 1.79, -0.02), Vector3(0.25, 0.09, 0.26), hair)
	if hat == "non":
		kit.cone(Vector3(0, 1.8, 0), 0.4, 0.28, Color("#e7d9a8"), 10)
	_body.mesh = kit.to_mesh()
	var ak := MeshKit.new()
	ak.boxp(Vector3(0, 0.27, 0), Vector3(0.12, 0.54, 0.14), shirt)
	ak.boxp(Vector3(0, 0.6, 0), Vector3(0.11, 0.15, 0.09), skin)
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
			_arm.rotation.z = PI
			if to.length() > 0.7:
				_person.position += to.normalized() * min(3.2 * delta, to.length())
				_person.position.y = 0.05 * absf(sin(_t * 11.0))
		else:
			_arm.rotation.z = -0.35 + 0.45 * sin(_t * 7.0)
