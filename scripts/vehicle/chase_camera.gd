class_name ChaseCamera
extends Camera3D
## Camera sau lưng xe: theo mềm, nhìn trước theo tốc độ, rung khi xóc.

var target: Bike
var mode := 0          # 0 xa, 1 gần
var _shake := 0.0
var _pos := Vector3.ZERO
var _look := Vector3.ZERO
var cinematic := false # cảnh chậm khi chat
var _yaw_smooth := 0.0

func _ready() -> void:
	fov = 68.0
	near = 0.1
	far = 900.0
	current = true

func shake(amount: float) -> void:
	_shake = max(_shake, amount)

func snap() -> void:
	if target == null:
		return
	_yaw_smooth = target.yaw
	_pos = _desired_pos()
	_look = target.position + target.forward() * 6.0 + Vector3.UP * 1.2
	global_position = _pos
	look_at(_look, Vector3.UP)

func _desired_pos() -> Vector3:
	var back := 4.6 if mode == 0 else 3.0
	var up := 2.15 if mode == 0 else 1.75
	if cinematic:
		back = 3.6
		up = 1.6
	var fwd := Vector3(sin(_yaw_smooth), 0, cos(_yaw_smooth))
	var side := fwd.cross(Vector3.UP)
	var p := target.position - fwd * back + Vector3.UP * up
	if cinematic:
		p += side * 1.4
	return p

func _process(delta: float) -> void:
	if target == null:
		return
	var d: float = min(delta, 0.05)
	_yaw_smooth = lerp_angle(_yaw_smooth, target.yaw, 1.0 - exp(-d * 5.0))
	if Input.is_action_just_pressed("camera"):
		mode = 1 - mode
	var want := _desired_pos()
	_pos = _pos.lerp(want, 1.0 - exp(-d * 9.0))
	var ahead: float = 5.0 + abs(target.speed) * 0.45
	var look_want := target.position + target.forward() * ahead + Vector3.UP * 1.25
	_look = _look.lerp(look_want, 1.0 - exp(-d * 8.0))
	var sh := Vector3.ZERO
	if _shake > 0.0:
		sh = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * 0.12
		_shake = move_toward(_shake, 0.0, d * 2.5)
	global_position = _pos + sh
	look_at(_look, Vector3.UP)
	var fov_want = 66.0 + clamp(target.speed / Bike.MAX_SPEED, 0.0, 1.0) * 12.0
	if cinematic:
		fov_want = 58.0
	fov = lerp(fov, fov_want, 1.0 - exp(-d * 3.0))
