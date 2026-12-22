extends Node
## Đếm người trên phố: cho xe chạy đều 29 km/h theo tuyến trong 1,5 phút giờ game sáng, xem gặp bao nhiêu người.
## godot --headless --fixed-fps 10 -- --crowd-test [--gfx=N]
var m: Node
const SECS := 90.0

func run() -> void:
	m.bike.input_enabled = false
	Game.s.day = 4
	Game.s.clock = 600.0
	var map: CityMap = m.map
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	m.street.rng.seed = 5
	var seen := {}
	var near := {}
	var t := 0.0
	var sum := 0.0
	var frames := 0
	m.gps.clear()
	while t < SECS:
		await get_tree().process_frame
		var d := get_process_delta_time()
		t += d
		Game.s.clock = 600.0
		if m.gps.route.size() < 2 or m.gps.remaining < 20.0:
			m.gps.set_destination(map.nodes[rng.randi() % map.nodes.size()], "thử")
			continue
		var p: Vector3 = m.gps.assist_point(m.bike.position, 3.0)
		var dir: Vector3 = p - m.bike.position
		dir.y = 0.0
		if dir.length() > 0.05:
			m.bike.place(m.bike.position + dir.normalized() * 8.0 * d, dir.normalized())
		m.bike.speed = 8.0
		var ahead := 0
		for e in m.street.ents:
			var o: Vector3 = e.pos - m.bike.position
			if e.kind != "oto" and o.length() < 60.0 and o.dot(m.bike.forward()) > 0.0:
				ahead += 1
				seen[e.node.get_instance_id()] = true
				if e.state == "cross":
					near[e.node.get_instance_id()] = true
		sum += ahead
		frames += 1
	print("ĐÔNG mức %d: %d người gặp, %d người sang đường trước mặt trong %d giây; trung bình %.1f người trong 60 m phía trước" % [Gfx.level, seen.size(), near.size(), int(SECS), sum / maxf(frames, 1.0)])
	get_tree().quit()
