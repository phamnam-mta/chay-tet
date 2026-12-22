class_name Police
extends Node3D
## Chốt cảnh sát giao thông: mỗi buổi đặt vài chốt trên đường lớn, gần chỗ người chơi hay qua.
## Vượt đèn đỏ, ngược chiều, lấn làn, leo vỉa hè, quá tốc độ trong tầm nhìn của chốt thì bị dừng xe và phạt.
## Buổi tối có chốt kiểm tra nồng độ cồn.

signal pulled_over(reason: String, fine: int, lines: Array)

const SEE_RANGE := 85.0
const FINES := {"red": 800000, "wrong": 300000, "alcohol": 2000000,
	"lane": 300000, "speed": 400000, "sidewalk": 300000, "hit_run": 1500000}

var map: CityMap
var city: CityBuilder
var bike: Bike
var posts: Array = []        # [{pos, dir, alcohol, mesh, checked}]
var rng := RandomNumberGenerator.new()
var _cool := 0.0

func setup(m: CityMap, c: CityBuilder, b: Bike) -> void:
	map = m
	city = c
	bike = b
	rng.randomize()

func place_for_phase(day: int, phase: String) -> void:
	for p in posts:
		if is_instance_valid(p.mesh):
			p.mesh.queue_free()
	posts.clear()
	var n := 1
	if phase == "toi":
		n = 3
	elif day >= 3:
		n = 2
	var mains: Array = []
	for e in map.edges.size():
		var ed: Dictionary = map.edges[e]
		if ed.kind == CityMap.Kind.MAIN and not ed.hidden:
			mains.append(e)
	if mains.is_empty():
		return
	for i in n:
		var e: int = mains[rng.randi() % mains.size()]
		var ed: Dictionary = map.edges[e]
		var a: Vector3 = map.nodes[ed.a]
		var b: Vector3 = map.nodes[ed.b]
		var t := rng.randf_range(0.35, 0.65)
		var mid := a.lerp(b, t)
		var dir := (b - a).normalized()
		var right := dir.cross(Vector3.UP)
		var side := map.half_corridor(e) - 1.5
		var pos := mid + right * side
		posts.append({"pos": pos, "dir": dir, "alcohol": phase == "toi" and i == 0, "mesh": _build(pos, dir), "checked": false, "edge": e})

func _build(pos: Vector3, dir: Vector3) -> MeshInstance3D:
	var kit := MeshKit.new()
	var yaw := atan2(dir.x, dir.z)
	var b := Basis(Vector3.UP, yaw)
	var khaki := Color("#c9b45a")
	# bàn, ô che, hai người, cọc tiêu
	kit.box(Transform3D(b, pos + Vector3.UP * 0.4), Vector3(1.2, 0.8, 0.6), Color("#e8e2cf"))
	kit.cylinder(pos + b * Vector3(0.5, 0, 0), 0.04, 2.2, Color("#444444"))
	kit.cone(pos + b * Vector3(0.5, 2.1, 0), 1.3, 0.5, Color("#d8c86a"), 8)
	for k in 2:
		var pp: Vector3 = pos + b * Vector3(-0.9 - k * 0.8, 0, 0.6)
		kit.box(Transform3D(b, pp + Vector3.UP * 0.42), Vector3(0.32, 0.84, 0.2), Color("#2f3a2e"))
		kit.box(Transform3D(b, pp + Vector3.UP * 1.17), Vector3(0.44, 0.64, 0.26), khaki, 0.0)
		kit.box(Transform3D(b, pp + Vector3.UP * 1.62), Vector3(0.22, 0.26, 0.22), Color("#d39f78"))
		kit.box(Transform3D(b, pp + Vector3.UP * 1.8), Vector3(0.3, 0.1, 0.3), Color("#e9e3c8"))
		# gậy chỉ huy phát sáng
		kit.box(Transform3D(b, pp + b * Vector3(0.28, 1.1, 0.1)), Vector3(0.05, 0.45, 0.05), Color("#ff5a2a"), 1.0)
	for k in 4:
		var cp: Vector3 = pos + b * Vector3(-1.5, 0, -2.0 - k * 1.6)
		kit.cone(cp, 0.22, 0.6, Color("#ff6a1a"), 6)
	var mi := MeshInstance3D.new()
	mi.mesh = kit.to_mesh()
	mi.material_override = city.mat_city
	add_child(mi)
	return mi

func _near_post() -> Dictionary:
	for p in posts:
		var d: Vector3 = bike.position - p.pos
		if d.length() < SEE_RANGE:
			return p
	return {}

func near_post() -> bool:
	return not _near_post().is_empty()

func pull(reason: String) -> bool:
	## Dừng xe nếu có chốt gần đó nhìn thấy. Trả về true khi bị dừng.
	if _cool > 0.0 or not near_post():
		return false
	_cool = 60.0
	pulled_over.emit(reason, FINES[reason], ["Tiếng còi rít. Một anh cảnh sát giơ gậy chỉ vào lề.", "“" + ContentStreet.POLICE_OPEN[reason] + "”"])
	return true

func on_red_light() -> bool:
	return pull("red")

func on_wrong_way() -> bool:
	return pull("wrong")

func _process(delta: float) -> void:
	_cool = max(0.0, _cool - delta)
	if bike == null or Game.paused:
		return
	for p in posts:
		if p.checked or not p.alcohol:
			continue
		if bike.position.distance_to(p.pos) < 14.0:
			p.checked = true
			if Game.s.get("drank_tonight", false):
				pulled_over.emit("alcohol", FINES.alcohol, [
					"Chốt kiểm tra nồng độ cồn. Anh cảnh sát đưa ống thổi.",
					"Máy kêu bíp bíp. Màn hình hiện một con số đỏ.",
					"Biên bản: điều khiển xe máy khi trong người có nồng độ cồn. Phạt %s, tạm giữ xe đến sáng." % Game.fmt_money(FINES.alcohol),
					"Bạn đi bộ về phòng trọ. Đêm lạnh, đường dài."])
			else:
				pulled_over.emit("check", 0, [
					"Chốt kiểm tra nồng độ cồn. Bạn thổi vào ống. Máy im lặng.",
					"“Được rồi. Đi cẩn thận, cuối năm nhiều người say lắm.”"])
