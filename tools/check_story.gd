extends Node
## Soát dữ liệu truyện: godot --headless -- --check-story [--dump-voice=<tệp.json>]
## Kiểm tra địa danh, điều kiện, manh mối, độ dài câu; chạy thử mọi cảnh ngoài cuốc xe và mọi kiểu kết.
var bad := 0
var lines := {}

func fail(t: String) -> void:
	bad += 1
	print("LỖI: ", t)

func run() -> void:
	var flags_set := {}
	var flags_read := {}
	for e in Story.encounters():
		for k in ["pickup", "drop"]:
			if not CityMap.LANDMARKS.has(e[k]): fail("%s: %s không có trên bản đồ" % [e.id, e[k]])
		if not Story.chars().has(e.char): fail(e.id + ": thiếu nhân vật")
		_beats(e.id, e.char, e.beats, flags_set, flags_read)
		for c in e.get("clues", []): _fx(e.id, c.get("fx", {}), flags_set)
		_fx(e.id, e.get("after", {}), flags_set)
		for c in e.get("clues", []): _beats(e.id, e.char, c.get("then", []), flags_set, flags_read)
		for c in e.when.get("req", []): _cond(c, flags_read)
		Story._offer_from_encounter(e)
	for id in Story.chars():
		var ch: Dictionary = Story.chars()[id]
		_extra(id, ch)
		_talk([id], ch, {"char": id})
		for x in ContentStreet.PASS_CRASH: _line(id, x)
		for k in ["line_bump", "line_red", "line_crash", "line_lock", "line_harass"]:
			_line(id, ch.get(k, {"line_bump": "Ối! Đi chậm thôi em, xóc quá.", "line_lock": "Để qua đoạn này đã em.", "line_harass": "Thôi, cho tôi xuống đây.", "line_red": "Ơ, đèn đỏ mà…", "line_crash": "Trời ơi! Cẩn thận chứ!"}[k]))
	for g in Story.guests():
		_talk([g.id + "_f"] if g.get("female", false) else ([g.id + "_m"] if g.has("female") else [g.id + "_f", g.id + "_m"]), g, {"char": "guest", "archetype": g.id})
		for sex in (["f" if g.female else "m"] if g.has("female") else ["f", "m"]):
			var key: String = g.id + "_" + sex
			_beats(g.id, key, g.beats, flags_set, flags_read)
			_extra(key, g)
			_line(key, g.get("line_bump", "Ối, xóc quá!"))
			_line(key, g.get("line_red", "Ơ, đèn đỏ mà…"))
			_line(key, g.get("line_crash", "Trời ơi! Cẩn thận chứ!"))
			for x in ContentStreet.PASS_CRASH: _line(key, x)
	for l in ["Rẽ trái.", "Rẽ phải.", "Sắp tới, rẽ trái.", "Sắp tới, rẽ phải.", "Đang tìm đường mới.", "Sắp đến nơi.", "Quay đầu xe."]:
		_line("nav", l)
	for c in ContentLink.PAST: _line(c, ContentLink.PAST[c])
	for c in ContentWild.MEM: _line(c, ContentWild.MEM[c])
	for g in ContentWild.JOBS + ContentWild.RIDES.values(): _beats(g.id, "", g.beats, flags_set, flags_read)
	for c in ContentWild.LADDER + ContentWild.ROAM:
		if c.options.size() < 2 or c.options.all(func(o): return o.has("if")): fail(c.id + ": ít lựa chọn")
		for o in c.options:
			_fx(c.id, o.fx, flags_set)
			if o.fx.has("ride") and not ContentWild.RIDES.has(o.fx.ride): fail(c.id + ": chuyến lạ")
	for c in ContentDeep.MEM:
		for k in ContentDeep.MEM[c]: _line(c, ContentDeep.MEM[c][k])
	for vl in Hangouts.voice_lines():
		if vl[0] == "": _narr(Story.fill(vl[1]))
		else: _line(vl[0], vl[1])
	for vl in Acting.quotes(HomeLife.SON_UP, "son"): _line(vl[0], vl[1])
	for vl in ContentQuan.voice_lines(): _line(vl[0], vl[1])
	for r in ContentWild.ROAM:
		if not Roadside.ACT.has(r.id) or Roadside.ACT[r.id].size() < r.options.size(): fail(r.id + ": thiếu hành động cho lựa chọn")
	for vl in ContentStreet.voice_lines():
		_line(vl[0], vl[1])
	for c in ContentStreet.CRASHES:
		if c.options.size() < 2: fail(c.id + ": ít lựa chọn")
		for o in c.options:
			if o.after.is_empty() or not o.has("fx"): fail(c.id + ": thiếu kết quả")
	for t in ["khoa", "son"]:
		for l in ["dat", "son"]:
			Game.new_game()
			Game.s.roles = {"t_link": t, "liar": l}
			for f in ["liar_noticed", "liar_asked", "liar_job", "son_t_known", "hung_reunite_try"]: Game.set_flag(f)
			for e in Week._all_events():
				if e.has("req"): _cond(e.req, flags_read)
				var n := 0
				for o in e.options:
					_fx(e.id, o.get("fx", {}), flags_set)
					if o.has("if"): _cond(o["if"], flags_read); Story.cond(o["if"])
					else: n += 1
				if n == 0: fail(e.id + ": có thể không còn lựa chọn nào")
				for x in Story.fill_list(e.lines) + [Story.fill(e.title)]:
					if x.contains("{"): fail("chưa thay chỗ trống: " + x)
	for f in ["ve_bought", "hung_phone", "linh_t", "hung_busstop", "linh_saw_man"]: flags_set[f] = true
	for e in Story.encounters(): flags_set["done_" + e.id] = true
	for f in flags_read:
		if not flags_set.has(f): fail("cờ được đọc mà không nơi nào bật: " + f)
	for pr in [{"ve": true}, {}]:
		Game.new_game("Tùng", "trung")
		Game.s.promises.merge(pr, true)
		if not Week.ending().title in ContentLink.ENDINGS: fail("kết chưa có trong danh sách: " + Week.ending().title)
		print("KẾT: ", Week.ending().title, " | ", Week.ending().summary)
		for f in flags_set: Game.set_flag(f)
		var en: Dictionary = Week.ending()
		for x in en.lines + en.epilogue:
			if x.contains("{"): fail("chưa thay chỗ trống: " + x)
	for home in Hometowns.LIST:
		Game.new_game("Tùng", home)
		Game.s.promises.ve = true
		print("%s · %s-%s · %s · vé %d" % [home, Game.s.mom, Game.s.dad, Hometowns.arrival(home), Game.ticket_price()])
		for x in Week.ending().lines + [Story.fill("{xaque} {noitet}")]:
			if x.contains("{"): fail("chưa thay chỗ trống: " + x)
	for tb in [ContentDeep.ROOM_TALK, ContentDeep.NEWS, ContentDeep.EPI, ContentDeep.MORE, ContentWild.EPI, ContentWild.MORE, ContentMore.NEWS, ContentMore.EPI, ContentMore.ROOM_TALK, ContentLink.NEWS, ContentLink.EPI, ContentLink.ROOM_TALK] + ContentDeep.FACTS.values():
		for x in tb:
			for part in str(x[0]).replace("||", "&&").split("&&"):
				var fk := part.strip_edges().trim_prefix("!")
				if not (fk.contains(">") or fk.contains("=") or fk.begins_with("met_") or fk.begins_with("done_") or flags_set.has(fk)): fail("cờ không nơi nào bật: " + fk)
	_narr_all(flags_set)
	var no_clip := 0
	for k in lines:
		var l = lines[k] if lines is Dictionary else k
		if not ResourceLoader.exists("res://assets/voice/" + l.file): no_clip += 1
	print("câu chưa có tệp giọng: ", no_clip)
	print("câu thoại cần giọng: ", lines.size(), " · lỗi: ", bad)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dump-voice="):
			var out: Array = lines.values()
			FileAccess.open(a.split("=")[1], FileAccess.WRITE).store_string(JSON.stringify(out, " "))
	get_tree().quit(1 if bad else 0)

func _line(key: String, t: String) -> void:
	if t.strip_edges() == "…": return      # im lặng, không thu
	if t.length() > 230: fail("câu quá dài: " + t)
	var p := Voice.clip_path(key, t)
	lines[p] = {"file": p.get_file(), "voice": key, "text": t}

func _narr(t: String) -> void:
	if t.contains("{"): fail("câu dẫn chưa thay chỗ trống: " + t)
	_line(Narr.KEY, Narr.spoken(t))

func _narr_all(flags: Dictionary) -> void:
	## Gom mọi đoạn dẫn chuyện, kể cả các cách gọi bố mẹ và mọi kiểu kết.
	_narr(Narr.INTRO)
	for k in Narr.FIXED: _narr(Narr.FIXED[k])
	_narr("Bạn có bảy ngày.")
	for x in ContentQuan.voice_narr(): _narr(x)
	_narr("Biên bản: điều khiển")
	for c in ContentStreet.CRASHES:
		for o in c.options:
			for x in o.after: _narr(x)
	for o in ContentStreet.POLICE_TALK:
		for x in o.ok + o.no: _narr(x)
	var r := RandomNumberGenerator.new()
	r.seed = 1
	var keys := flags.keys()
	for home in ["Nam Định", "Cao Bằng", "Cần Thơ"]:
		for call in Hometowns.CALLS.size():
			for liar in ["dat", "son"]:
				Game.new_game("Tùng", home, call)
				Game.s.roles = {"t_link": "son", "liar": liar}
				for x in HomeLife.narration(): _narr(Story.fill(x))
				var fl: Dictionary = Game.s.flags
				for x in ContentDeep.voice_narr() + ContentWild.voice_narr(): _narr(Story.fill(x))
				Game.s.flags = fl
				Game.s.promises.ve = false
				for e in Week._all_events():
					for x in e.lines: _narr(Story.fill(x))
					for o in e.options:
						for x in o.get("open", []) + o.get("after", []): _narr(Story.fill(x))
				for i in 60:
					Game.s.flags = {}
					var p := r.randf()
					for f in keys:
						if r.randf() < p: Game.s.flags[f] = true
					for q in ["ve", "qua_bo", "ao_em", "lixi"]: Game.s.promises[q] = r.randf() < 0.6
					Game.s.items = ["dao"] if r.randf() < 0.5 else []
					Game.s.rent_debt = r.randi_range(0, 1) * 200000
					Game.s.money = 100000 - r.randi_range(0, 1) * 300000
					for c in ["hung", "linh", "hanh", "bao"]: Game.s.encounters[c] = r.randi_range(0, 3)
					Game.s.son_woken = r.randi_range(0, 1) * 6
					Game.s.rel.chu = r.randi_range(-1, 1) * 10
					for f in ["bo_kham", "son_cat_ca"]:
						if r.randf() < 0.5: Game.s.flags[f] = true
					var en: Dictionary = Week.ending()
					if not en.title in ContentLink.ENDINGS: fail("kết chưa có trong danh sách: " + en.title)
					for x in en.lines + en.epilogue: _narr(x)

func _extra(key: String, d: Dictionary) -> void:
	for f in d.get("free", []): _line(key, f.line)
	for f in d.get("deflect", []): _line(key, f)
	for f in Story.generic_free(): _line(key, f.line)

func _talk(ids: Array, d: Dictionary, ride: Dictionary) -> void:
	## Câu hỏi nào cũng phải có lời đáp, không thì nói chuyện nghe rời rạc.
	var r := {"free": d.get("free", [])}
	r.merge(ride)
	var chains := ContentTalk.of(r)
	if chains.size() < 2: fail("%s: ít chuyện để nói" % ids[0])
	for ch in chains:
		if ch.size() % 3 != 0: fail("%s: mạch chuyện thiếu phần" % ids[0])
		for i in range(0, ch.size(), 3):
			var a := ContentTalk.answer(r, ch[i])
			if a.is_empty(): fail("%s: câu hỏi chưa có lời đáp: %s" % [ids[0], ch[i]])
			else:
				for k in ids: _line(k, a.line)
	for q in ContentTalk.SMALL:
		if not Story.generic_free().any(func(x): return Filters.has_any(q, x.k)): fail("câu xã giao chưa có lời đáp: " + q)

func _cond(c: String, read: Dictionary) -> void:
	for part in c.replace("||", "&&").split("&&"):
		var p := part.strip_edges().trim_prefix("!")
		if not (p.contains(">") or p.contains("<") or p.contains("=")): read[p] = true

func _fx(id: String, fx: Dictionary, st: Dictionary) -> void:
	if fx.has("flag"):
		for f in (fx.flag if fx.flag is Array else [fx.flag]): st[f] = true
	if fx.has("drop") and not CityMap.LANDMARKS.has(fx.drop): fail(id + ": điểm trả lạ")

func _beats(id: String, key: String, bs: Array, st: Dictionary, rd: Dictionary) -> void:
	for b in bs:
		if b.has("say"): _line(key, b.say)
		if b.has("narr"): _narr(b.narr)
		if b.has("alley_hint"): _line(key, b.alley_hint)
		if b.has("fx"): _fx(id, b.fx, st)
		if b.has("if"): _cond(b["if"], rd)
		if b.has("detour"):
			if not CityMap.LANDMARKS.has(b.detour.to): fail(id + ": điểm ghé lạ")
			for k in ["say", "say_after"]:
				if b.detour.has(k): _line(key, b.detour[k])
		for k in ["then", "else"]:
			if b.has(k): _beats(id, key, b[k], st, rd)
		if b.has("silent"):
			_fx(id, b.silent.get("fx", {}), st)
			_beats(id, key, b.silent.get("then", []), st, rd)
		if b.has("choice"):
			var free := 0
			for o in b.choice:
				_fx(id, o.get("fx", {}), st)
				if o.has("if"): _cond(o["if"], rd)
				else: free += 1
				_beats(id, key, o.get("then", []), st, rd)
			if free == 0: fail(id + ": lựa chọn có thể trống")
