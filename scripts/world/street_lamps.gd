class_name StreetLamps
extends Node3D
## Đèn đường chiếu sáng thật quanh người chơi (mức Cao trở lên): vài cái đèn dời chỗ theo xe.

var city: CityBuilder
var bike: Node3D
var _pool: Array[SpotLight3D] = []
var _t := 0.0

func setup() -> void:
	for l in _pool:
		l.queue_free()
	_pool.clear()
	for i in int(Gfx.q("lamps")):
		var l := SpotLight3D.new()
		l.light_color = Color("#ffbe73")
		l.spot_range = 15.0
		l.spot_angle = 64.0
		l.spot_attenuation = 0.6
		l.spot_angle_attenuation = 0.7
		l.rotation.x = -PI * 0.5
		l.shadow_enabled = false
		l.light_specular = 1.6
		l.light_volumetric_fog_energy = 1.4
		l.visible = false
		add_child(l)
		_pool.append(l)

func tick(delta: float, night: float) -> void:
	if _pool.is_empty():
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.4
		var c := bike.position + Vector3(sin(bike.yaw), 0, cos(bike.yaw)) * 22.0
		var near: Array = city.lamps.filter(func(p): return p.distance_squared_to(c) < 6400.0)
		near.sort_custom(func(a, b): return a.distance_squared_to(c) < b.distance_squared_to(c))
		var seen := {}
		var i := 0
		for p in near:
			var k := Vector3i(p)
			if i >= _pool.size(): break
			if seen.has(k): continue
			seen[k] = true
			_pool[i].position = p - Vector3.UP * 0.2
			_pool[i].set_meta("on", true)
			i += 1
		for j in range(i, _pool.size()):
			_pool[j].set_meta("on", false)
	for l in _pool:
		l.visible = night > 0.05 and l.get_meta("on", false)
		l.light_energy = (9.0 if Gfx.plus else 7.0) * night
