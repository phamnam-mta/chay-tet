extends Node
## Đo từng lần chuyển cảnh: mất bao lâu, khung hình nào khựng lâu nhất. -- --load-test
var m: Node
var _last := 0
var worst := 0.0
var bad := 0

func _process(_d: float) -> void:
	var n := Time.get_ticks_usec()
	if _last > 0: worst = maxf(worst, (n - _last) / 1000.0)
	_last = n

func lap(name: String, f: Callable) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	worst = 0.0
	_last = Time.get_ticks_usec()
	var t := Time.get_ticks_usec()
	f.call()
	var sync := (Time.get_ticks_usec() - t) / 1000.0
	for i in 12:
		await get_tree().process_frame
	while m.loader.busy:
		await get_tree().process_frame
	print("CHUYỂN %-22s đứng hình ngay lúc bấm %6.0f ms, khung lâu nhất %6.0f ms, tổng %6.0f ms" % [name, sync, worst, (Time.get_ticks_usec() - t) / 1000.0])

func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().create_timer(1.0).timeout
	await lap("chạy tự do", func(): m.screens.close(); m._on_free())
	await lap("về màn chính", func(): m.screens.show_title(true))
	await lap("vào game mới", func(): m.screens.close(); m._on_new_game("Tùng", "Nam Định"))
	for s in [["com", {}], ["pho", {}], ["lau", {}], ["tra_da", {}], ["que", {}], ["cho_hoa", {}], ["phong", {"time": "toi"}]]:
		await lap("cảnh " + s[0], func(): m.stage.open(s[0], s[1]))
	await lap("rời cảnh ra phố", func(): m.stage.close())
	await lap("chơi tiếp", func(): m.screens.close(); m._on_continue())
	get_tree().quit()
