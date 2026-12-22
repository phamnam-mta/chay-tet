extends Node
## Đo cảm giác lái bằng phím mũi tên giả lập: godot --headless --fixed-fps 60 -- --drive-test
var m: Node
func key(k: int, on: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k; e.keycode = k; e.pressed = on
	Input.parse_input_event(e)
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func run() -> void:
	for tx in ["Em ơi, cho chị về Giáp Bát nhé!", "Hai mươi ba tháng Chạp. Bạn chạy xe ôm công nghệ ở Hà Nội đã hai năm, ở trọ Triều Khúc với Đạt và Sơn."]:
		var ty := Typer.new(tx)
		var seen: Array = []
		while not ty.done():
			var n := ty.step(1.0 / 60.0)
			var part: String = tx if n < 0 else tx.substr(0, n)
			if seen.is_empty() or seen[-1] != part: seen.append(part)
		print("chữ: %d tiếng, hiện %d lần, %.1f s; độ dài khớp tệp 4 s: %.2f; 3 lần đầu %s" % [tx.split(" ").size(), seen.size(), ty.duration, Typer.new(tx, 4.0).duration, seen.slice(0, 3)])
	var b: Bike = m.bike
	m.traffic.process_mode = Node.PROCESS_MODE_DISABLED
	b.traffic = null
	await wait(0.5)
	var p0 := b.position
	key(KEY_UP, true); await wait(1.0)
	var y := b.yaw; key(KEY_RIGHT, true); await wait(0.15); key(KEY_RIGHT, false); await wait(0.5)
	print("nhấp phải 0,15 s ở %.0f km/h: xoay %.1f độ" % [b.kmh(), rad_to_deg(y - b.yaw)])
	y = b.yaw; key(KEY_LEFT, true); await wait(0.15); key(KEY_LEFT, false); await wait(0.5)
	print("nhấp trái 0,15 s ở %.0f km/h: xoay %.1f độ" % [b.kmh(), rad_to_deg(y - b.yaw)])
	key(KEY_UP, false); key(KEY_DOWN, true); await wait(4.0)
	var lo := b.speed; var p1 := b.position; await wait(2.0); key(KEY_DOWN, false)
	print("giữ phanh thêm 2 s sau khi dừng: tốc độ %.2f, trôi %.2f m (đã đi %.0f m)" % [lo, b.position.distance_to(p1), p0.distance_to(p1)])
	y = b.yaw; key(KEY_UP, true); key(KEY_LEFT, true); await wait(2.0); key(KEY_UP, false); key(KEY_LEFT, false)
	print("đứng yên, giữ ga + trái 2 s: xoay %.0f độ" % rad_to_deg(b.yaw - y))
	# tuyến ở sau lưng: phải nhắc quay đầu, nhấn R thì xe quay đúng hướng
	b.back_to_road()
	m.gps.set_destination(b.position - b.forward() * 30.0, "thử")
	await wait(0.3)
	print("tuyến sau lưng: ", m.gps.next_turn_text, " dir ", m.gps.next_turn_dir)
	key(KEY_R, true); await wait(0.1); key(KEY_R, false); await wait(0.3)
	print("sau khi nhấn R: ", m.gps.next_turn_text, " độ khớp hướng %.2f" % m.gps.route_heading().dot(b.forward()))
	get_tree().quit()
