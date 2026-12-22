class_name Roadside
extends Hangouts
## Dừng xe bên đường thì xuống xe thật: đi tới chỗ người ta, làm đúng việc đã chọn, xong mới lên xe đi tiếp.
## Bối cảnh ở roadside_set.gd, lời ở content_wild.gd, content_street.gd và content_quan.gd.

const ROAM_WHO := {"vi_roi": "Cô bé học sinh", "xe_tuot_xich": "Cậu sinh viên", "ba_nuoc": "Bà hàng nước", "co_tuong": "Ông cụ chơi cờ", "ong_do": "Ông đồ trẻ",
	"xe_quat": "Chị chở quất", "ngo_tat": "Bọn trẻ trong ngõ", "ngam_canh": "Chú thợ ảnh", "hoi_duong": "Bà cầm cờ", "day_xe_chet": "Bác tài taxi", "meo_cot": "Chị chủ mèo", "quan_ngon": "Chị chủ quán"}

## Chỗ mình đứng khi tới nói chuyện: [x, z, hướng]
const STAND := {"vi_roi": [0.55, 0.45, -1.7], "xe_tuot_xich": [0.0, 0.95, -1.9], "ba_nuoc": [0.05, 0.1, -2.1], "co_tuong": [0.45, 0.75, -1.9], "ong_do": [-0.3, 0.55, -2.4], "xe_quat": [0.35, 0.95, -1.8],
	"ngo_tat": [0.15, 0.45, -1.9], "ngam_canh": [0.25, 0.35, -1.9], "hoi_duong": [0.45, 0.45, -1.8], "day_xe_chet": [0.0, 0.75, -2.0], "meo_cot": [0.35, 0.55, -2.2], "quan_ngon": [-0.75, 0.55, -2.5], "va": [0.35, 0.55, -2.0]}

## Việc làm theo từng lựa chọn. Bước:
## go x z hướng · me cử_động giây · pose tư_thế cử_động giây [đồ cầm] · npc ai cử_động · all cử_động · walk ai x z hướng (không chờ)
## sit x z hướng cử_động giây [đồ] · give (đưa nhau) · push dx giây · cam số · flash · snd tên · cat [chặng] · wait giây
const ACT := {
	"vi_roi": [
		[["go", -0.05, 0.95, -2.4], ["pose", "crouch", "reach", 1.3], ["pose", "stand", "show", 0.9, "paper"], ["npc", "npc", "write"], ["wait", 0.8]],
		[["go", -0.05, 0.95, -2.4], ["pose", "crouch", "reach", 1.2], ["pose", "stand", "stand", 0.2], ["go", 1.5, -0.5, 2.2], ["me", "reach", 1.2], ["npc", "npc", "wave"]],
		[["go", -0.05, 0.95, -2.4], ["pose", "crouch", "reach", 1.3], ["pose", "stand", "stand", 0.3], ["walk", "npc", 3.4, -0.6, 1.6], ["wait", 1.0], ["me", "reach", 1.2]]],
	"xe_tuot_xich": [
		[["go", -0.45, 0.95, -2.2], ["pose", "crouch", "cook", 2.6], ["npc", "npc", "laugh"], ["snd", "tick"], ["wait", 0.6], ["give"]],
		[["me", "wave", 1.4], ["npc", "npc", "idle"], ["wait", 0.5]]],
	"ba_nuoc": [
		[["sit", 0.0, 0.3, -2.0, "drink", 2.4, "cup"], ["npc", "npc", "talk"]],
		[["go", 1.75, -0.35, 1.9], ["pose", "crouch", "reach", 0.9], ["pose", "stand", "show", 0.3, "ice"], ["carry", -1.5, 0.35, -2.8], ["pose", "crouch", "reach", 1.0], ["npc", "npc", "wave"], ["wait", 0.4]]],
	"co_tuong": [
		[["pose", "crouch", "reach", 1.4], ["snd", "tick"], ["all", "clap"], ["wait", 1.2]],
		[["pose", "crouch", "reach", 1.4], ["snd", "tick"], ["npc", "npc", "laugh"], ["wait", 1.0]],
		[["me", "talk", 1.2], ["all", "laugh"], ["sit", 0.45, 0.65, -1.9, "eat", 2.0, "bowl"]]],
	"ong_do": [
		[["pose", "crouch", "idle", 0.6], ["cam", 1], ["npc", "npc", "write"], ["wait", 2.2], ["give"], ["pose", "stand", "show", 1.0, "paper"]],
		[["pose", "crouch", "idle", 0.6], ["cam", 1], ["npc", "npc", "write"], ["wait", 1.8], ["give"], ["pose", "stand", "show", 1.0, "paper"]],
		[["me", "laugh", 1.4], ["npc", "npc", "laugh"], ["wait", 0.6]]],
	"xe_quat": [
		[["go", -0.2, 0.95, -1.57], ["me+", "push"], ["push", -1.5, 2.6], ["snd", "tick"], ["me", "stretch", 1.2]],
		[["go", 0.3, 0.95, -1.57], ["pose", "crouch", "cook", 1.6], ["pose", "stand", "stand", 0.2], ["me+", "push"], ["push", -1.7, 2.8]]],
	"ngo_tat": [
		[["pose", "crouch", "talk", 1.4], ["all", "laugh"], ["wait", 1.3], ["npc", "npc", "wave"]],
		[["pose", "crouch", "talk", 1.4], ["npc", "npc", "idle"], ["wait", 0.8], ["npc", "npc", "wave"]]],
	"ngam_canh": [
		[["go", 0.35, 1.05, -0.3], ["me+", "wave"], ["npc", "npc", "cook"], ["wait", 0.9], ["flash"], ["wait", 0.8]],
		[["go", 0.0, 0.0, 0.1], ["cam", 1], ["me+", "stand"], ["wait", 2.2]]],
	"hoi_duong": [
		[["me+", "write"], ["wait", 1.5], ["me", "show", 1.1, "paper"], ["cam", 2], ["all", "sing"], ["wait", 1.4]],
		[["cam", 2], ["go", 0.6, 0.7, -1.57], ["me+", "walk"], ["all", "walk"], ["march", -1.6, 3.0], ["all", "wave"], ["wait", 0.6]]],
	"day_xe_chet": [
		[["go", -1.55, 0.35, -1.7], ["me+", "cook"], ["npc", "npc", "cook"], ["wait", 2.2], ["snd", "tick"], ["npc", "npc", "clap"], ["wait", 0.7], ["give"]],
		[["cam", 2], ["go", -1.65, 1.1, -1.57], ["me+", "push"], ["push", -1.8, 2.8], ["npc", "npc", "clap"], ["me", "clap", 1.0]]],
	"meo_cot": [
		[["cam", 2], ["go", -1.5, 0.8, 3.1], ["climb", 0.86, 0.35], ["me+", "up"], ["wait", 1.4], ["cat", 0], ["cat", 1], ["cat", 2], ["climb", 0.0, 0.8], ["all", "clap"], ["wait", 0.6]],
		[["cam", 2], ["go", -1.0, 0.7, -2.6], ["pose", "crouch", "show", 1.4], ["cat", 3], ["cat", 2], ["all", "laugh"], ["wait", 0.7]]],
	"quan_ngon": [
		[["npc", "npc", "cook"], ["go", 0.25, 0.1, 0.0], ["sit", 0.25, 0.15, 0.0, "eat", 3.0, "sticks"]],
		[["me", "wave", 1.0], ["walk", "b", -0.95, 0.35, 1.2], ["wait", 1.3], ["npc", "b", "eat"], ["me", "eat", 1.8, "bowl"]]],
}
const CAT := [Vector3(-1.45, 2.15, 0.15), Vector3(-0.95, 0.85, 0.6), Vector3(-0.2, 0.0, -1.9), Vector3(-0.75, 0.0, 0.45)]

var on := false                     # đang diễn bên đường

func light() -> String:
	if m.sky.night > 0.45: return "dem"
	var h: float = fmod(Game.s.clock, 1440.0) / 60.0
	return "chieu" if h > 16.0 or h < 6.5 else "ngay"

func _open(scene: String, o: Dictionary, title: String) -> void:
	rng.randomize()
	_used.clear()
	m.hud.cancel_choices()
	Voice.stop()
	Voice.stop_narr()
	m.stage.open(scene, o)
	ui = RoomUI.new().setup(m, title)
	ui.seated = true
	ui.busy = true
	m.homelife.ui = ui
	on = true
	m.stage.tilt = 0.09
	m._menu_pause(true)

func _leave(to_bike: bool = true) -> void:
	ui.quiet()
	if to_bike and m.stage.me:
		await _go(2.2, 0.8, 1.9)
	m.homelife.ui = null
	on = false
	m.stage.close()
	m.screens.close()
	m._menu_pause(false)

func _speak(text: String, voice: String, name: String) -> void:
	var a: StageActor = m.stage.cast.get("npc")
	if a: a.play("talk")
	await ui.say(text, voice, name)
	if a and is_instance_valid(a): a.play(a.get_meta("base", "idle"))

# ------------------------------------------------------------------ gặp dọc đường và va chạm
func meet(c: Dictionary, apply: Callable, done: Callable, xe: String = "") -> void:
	## c: một mục trong ROAM, LADDER hoặc CRASHES. xe khác rỗng là vụ va chạm.
	var id: String = "va" if xe != "" else c.id
	var o := {"id": id, "light": light()}
	if id == "va":
		o.merge({"xe": xe, "look": _crash_look(c), "n": c.id})
	_open("ven_duong", o, c.title)
	var who: String = ROAM_WHO.get(id, c.title)
	var st: Array = STAND[id]
	if c.has("narr"):
		ui.note(Story.fill(c.narr), true)      # vừa đi tới vừa thấy, không đứng nghe tả
	await _go(st[0], st[1], st[2])
	m.stage.shot(1)
	if c.has("narr"):
		await ui.wait(1.5)
	await _speak(c.open, c.voice, who)
	var opts: Array = c.options.filter(func(x): return not x.has("if") or Story.cond(x["if"]))
	var i: int = await ui.ask("", opts.map(func(x): return m.streets._label(x)))
	var p: Dictionary = opts[i]
	m.stage.shot(0)
	apply.call(p)
	await _run_steps(ACT[id][c.options.find(p)] if ACT.has(id) else _crash_steps(p))
	await Acting.perform(ui, m.stage.cast.get("npc"), Story.fill_list(p.after), c.voice, who)
	await _leave(not p.get("run", false))
	done.call(p)

func _crash_look(c: Dictionary) -> Dictionary:
	var l := {"shirt": ["#2c6fbb", "#c98a35", "#7f8c8d", "#16a085", "#8a1f3c"][absi(hash(c.id)) % 5]}
	match c.voice:
		"pho_nu": l.merge({"female": true, "long_hair": true})
		"pho_gia": l.merge({"hair": "#c9c5bd"})
		"pho_gia_nu": l.merge({"hair": "#d8d4cc", "female": true, "scarf": true})
	if "bacu" in c.get("xe", []): l.merge({"pose": "floor", "at": [-0.75, 0.3]})
	return l

func _crash_steps(o: Dictionary) -> Array:
	## Va chạm: việc làm suy từ lựa chọn: chạy, đền tiền, giúp một tay, hay xin lỗi.
	if o.get("run", false):
		return [["npc", "npc", "wave"], ["go", 3.6, 1.2, 1.57]]
	var fx: Dictionary = o.fx
	if int(fx.get("money", 0)) < 0:
		return [["me", "bow", 1.3], ["give"]]
	if int(fx.get("minutes", 0)) >= 5:
		return [["go", -0.45, 1.0, -2.4], ["pose", "crouch", "cook", 1.8], ["pose", "stand", "stand", 0.2], ["npc", "npc", "idle"]]
	if int(fx.get("rep", 0)) > 0 or int(fx.get("kind", 0)) > 0:
		return [["me", "bow", 1.7]]
	return [["me", "talk", 1.2]]

# ------------------------------------------------------------------ diễn
func _run_steps(steps: Array) -> void:
	ui.quiet()
	for s in steps:
		if not is_inside_tree() or m.stage.me == null:
			return
		var me: StageActor = m.stage.me
		match s[0]:
			"go": await _go(s[1], s[2], s[3])
			"me":
				if s.size() > 3: me.hold(1.0, s[3])
				me.play(s[1])
				await ui.wait(s[2])
				me.play("stand")
			"me+": me.play(s[1])
			"pose":
				m.stage.set_me({"pose": s[1], "anim": s[2]})
				if s.size() > 4: m.stage.me.hold(1.0, s[4])
				await ui.wait(s[3])
			"sit":
				if Vector2(me.position.x - s[1], me.position.z - s[2]).length() > 0.3:
					await _go(s[1], s[2], s[3])
				_sit(Vector3(s[1], 0, s[2]), s[3], s[4], s[6] if s.size() > 6 else "")
				await ui.wait(s[5])
			"npc":
				if m.stage.cast.has(s[1]): m.stage.cast[s[1]].play(s[2])
			"all":
				for k in m.stage.cast:
					if k != "me": m.stage.cast[k].play(s[1])
			"walk": _walk(m.stage.cast[s[1]], s[2], s[3], s[4])
			"give":
				var n: StageActor = m.stage.cast.get("npc")
				me.play("reach")
				if n: n.play("reach")
				await ui.wait(1.2)
				m.stage.me.play(me.anim if me.anim != "reach" else ("idle" if m.stage.sitting() else "stand"))
				if n: n.play("idle")
			"push", "march":
				var tw := create_tween().set_parallel()
				var list: Array = m.stage.cast.values() if s[0] == "march" else [me] + [m.stage.cast.get("npc"), m.stage.cast.get("b")].filter(func(a): return a != null and a.anim == "push")
				if m.stage.props and s[0] == "push": list.append(m.stage.props)
				for a in list:
					tw.tween_property(a, "position:x", a.position.x + s[1], s[2]).set_trans(Tween.TRANS_SINE)
				await _tween(tw, s[2])
				for a in list:
					if a is StageActor: a.play("stand" if a == me else "idle")
			"climb":
				var tw := create_tween()
				tw.tween_property(me, "position", Vector3(me.position.x, s[1], s[2]), 0.45).set_trans(Tween.TRANS_SINE)
				await _tween(tw, 0.45)
				if s[1] == 0.0: me.play("stand")
			"carry":     # bê đồ đi, tay vẫn giữ đồ
				var tw := create_tween()
				me.rotation.y = atan2(s[1] - me.position.x, s[2] - me.position.z)
				tw.tween_property(me, "position", Vector3(s[1], 0, s[2]), 1.5)
				await _tween(tw, 1.5)
				me.rotation.y = s[3]
			"cat":
				var from: Vector3 = m.stage.cat.position
				var to: Vector3 = CAT[s[1]]
				var c: Node3D = m.stage.cat
				c.rotation.y = atan2(to.x - from.x, to.z - from.z)
				var tw := create_tween()
				tw.tween_method(func(k): c.position = from.lerp(to, k) + Vector3.UP * sin(k * PI) * 0.25, 0.0, 1.0, 0.55)
				await _tween(tw, 0.55)
			"cam": m.stage.shot(s[1])
			"flash":
				Sfx.play("tick", 0.0)
				ui.flash()
			"snd": Sfx.play(s[1], -4.0)
			"wait": await ui.wait(s[1])

func _tween(tw: Tween, sec: float) -> void:
	await ui.wait(sec)
	if tw.is_valid(): tw.custom_step(60.0)      # bấm bỏ qua thì nhảy tới chỗ cuối

func _sit(p: Vector3, yaw: float, anim: String, what: String) -> void:
	if p.x > -0.1 and m.stage.current.begins_with("ven_duong") and not "quan_ngon" in m.stage.current:
		m.stage._stool(p, Color("#2c7bd6"))
	if "quan_ngon" in m.stage.current:
		m.stage._bowl(Vector3(0.25, 0.52, 0.72), Color("#d9b36a"), 0.15)
		m.stage._steam(Vector3(0.25, 0.68, 0.72), 1.0)
	m.stage.set_me({"pose": "stool", "at": p, "yaw": yaw, "anim": anim})
	m.stage.me.set_meta("base", anim)
	if what != "": m.stage.me.hold(1.0, what)

func _go(x: float, z: float, yaw: float) -> void:
	if m.stage.sitting():
		m.stage.set_me({"pose": "stand", "anim": "stand"})
	await _walk(m.stage.me, x, z, yaw)

func _walk(a: StageActor, x: float, z: float, yaw: float) -> void:
	var to := Vector3(x, a.position.y, z)
	var d := to - a.position
	var sec := clampf(d.length() / 1.7, 0.15, 1.6)
	if d.length() > 0.05:
		a.play("walk")
		a.rotation.y = atan2(d.x, d.z)
		var tw := create_tween()
		tw.tween_property(a, "position", to, sec)
		await _tween(tw, sec)
	if not is_instance_valid(a): return
	a.play("stand" if a == m.stage.me else "idle")
	var tr := create_tween()
	tr.tween_property(a, "rotation:y", a.rotation.y + angle_difference(a.rotation.y, yaw), 0.25)

# ------------------------------------------------------------------ quán trà đá
func tea(at: Vector3) -> void:
	var k := ContentQuan.owner_at(at)
	var w: Dictionary = ContentQuan.OWNERS[k]
	var known: Dictionary = Game.s.get("quan", {})
	Game.s.quan = known
	_open("quan_nuoc", {"who": k, "light": light()}, "Quán nước của " + w.name)
	await _go(0.62, 0.35, -1.9)
	m.stage.set_me({"pose": "stool", "at": Vector3(0.62, 0, 0.12), "yaw": -1.5, "anim": "idle"})
	m.stage.me.set_meta("base", "idle")
	await _speak(w.again if known.has(w.id) else w.hello, w.voice, w.name)
	if not known.has(w.id): known[w.id] = 0
	var talked := 0
	while true:
		m.stage.shot(0)
		var list := [["tra", "Trà đá · %s" % Game.fmt_money(3000), Vector3(0.05, 0.62, 0.2)]]
		if not _used.has("nong"): list.append(["nong", "Trà nóng · %s" % Game.fmt_money(5000), Vector3(-0.95, 0.75, -0.05)])
		if not _used.has("keo"): list.append(["keo", "Kẹo lạc · %s" % Game.fmt_money(5000), Vector3(0.2, 0.95, -0.2)])
		if talked < 2: list.append(["chuyen", "Hỏi chuyện " + w.name.to_lower().replace(w.name.split(" ")[1].to_lower(), w.name.split(" ")[1]), Vector3(-0.55, 1.45, -0.72)])
		if not _used.has("ngam"): list.append(["ngam", "Ngồi ngắm phố", Vector3(1.35, 1.45, 0.3)])
		list.append(["di", "Đứng dậy đi tiếp", Vector3(1.75, 0.55, 0.6)])
		var pick := await _choose(list)
		_used[pick] = true
		match pick:
			"tra", "nong", "keo": await _order(pick)
			"chuyen":
				talked += 1
				m.stage.shot(1)
				var n: int = known[w.id]
				if n >= w.chat.size():
					await ui.note(ContentQuan.DO.het[0])
				else:
					known[w.id] = n + 1
					await _speak(w.chat[n].t, w.voice, w.name)
					_tip(w.chat[n].get("fx", ""))
				Game.advance(3.0)
			"ngam":
				m.stage.cut(2)
				m.stage.me.rotation.y = 0.25
				await ui.wait(1.2)
				await ui.note(ContentQuan.DO["ngam_" + str(Game.s.phase)][0])
				Game.advance(4.0)
				Game.add_energy(2.0)
				m.stage.me.rotation.y = -1.5
				m.stage.cut(0)
			_: break
	await _leave()

func _order(what: String) -> void:
	var price: int = ContentQuan.PRICE[what]
	var short: bool = Game.s.money < price
	var npc: StageActor = m.stage.cast.npc
	npc.play("reach")
	await ui.wait(1.1)
	npc.play("idle")
	m.stage.set_me({"pose": "stool", "anim": "eat" if what == "keo" else "drink"})
	m.stage.me.set_meta("base", "idle" if what == "keo" else "drink")
	if what != "keo": m.stage.me.hold(1.0, "cup")
	await ui.wait(1.2)
	if short:
		await ui.note(ContentQuan.DO.no[0])
	else:
		Game.add_money(-price, "Quán nước")
	# càng ngồi lâu trong một buổi thì càng ít lại sức, để quán nước không thay được bữa cơm
	var n: int = int(Game.s.get("phase_tea", 0))
	Game.s.phase_tea = n + 1
	var up: float = [4.0, 2.0][n] if n < 2 else 0.0
	await ui.note(ContentQuan.DO[what][mini(n, 2) if what == "tra" else 0])
	Game.advance(4.0)
	if up > 0.0: Game.add_energy(up)

func _tip(fx: String) -> void:
	match fx:
		"chot":
			m.wild.show_posts()
			m.hud.toast("Chốt công an buổi này đã hiện trên bản đồ (chấm đỏ)", UIKit.GOLD)
		"ngo": m._week_fx({"alleys": 1})
		"khach": m.board.hurry()
		"oc":
			Game.s.bike_hp = minf(100.0, float(Game.s.get("bike_hp", 100.0)) + 15.0)
			m.hud.toast("Xe đỡ kêu hơn rồi", UIKit.GREEN)
