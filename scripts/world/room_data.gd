extends RefCounted
## Số đo dùng chung giữa lúc tính sáng (tools/bake) và lúc chơi (RoomView).

const LAMP := Vector3(0.12, 2.03, 0.05)
const SUN := Vector3(-0.42, -1.5, 1.85)
const MOON := Vector3(-0.55, -1.7, 1.6)
const GN := Vector3i(13, 7, 13)
const G0 := Vector3(-2.35, 0.12, -1.65)
const G1 := Vector3(2.35, 2.6, 3.0)
const TIMES := {
	"sang": {"max": 20.0, "gain": 1.0, "key": Vector3(0.3, 1.7, -2.2), "lamp": Vector3.ZERO, "win": Vector3(6.0, 6.2, 6.0), "sky": [Color("#ffe9c4"), Color("#a9cfe8")]},
	"toi": {"max": 9.0, "gain": 1.0, "key": Vector3(0.12, 2.0, 0.05), "lamp": Vector3(9.0, 6.0, 3.0), "win": Vector3(0.12, 0.16, 0.34), "sky": [Color("#4a4468"), Color("#1d2748")]},
	"dem": {"max": 8.0, "gain": 1.0, "key": Vector3(0.3, 1.8, -2.2), "lamp": Vector3.ZERO, "win": Vector3(0.14, 0.20, 0.40), "sky": [Color("#27304f"), Color("#101730")]},
}
static func fairy() -> Array:
	## Dây đèn hạt vắt dọc tường sau, võng thành nhịp.
	var r := []
	for i in 41:
		var u := i / 40.0
		r.append(Vector3(lerpf(-2.46, 2.46, u), 2.47 - 0.12 * absf(sin(u * PI * 4.0)), -1.775))
	return r

static func fairy_bulbs() -> Array:
	var p := fairy()
	var r := []
	for i in range(1, p.size(), 2): r.append(p[i])
	return r
