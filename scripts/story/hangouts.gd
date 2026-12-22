class_name Hangouts
extends Node
## Đi chơi mà được làm chứ không chỉ ngồi xem: tất niên quán lẩu, đá bóng, chợ hoa, trà đá.
## Mỗi cảnh có vài việc để chọn, mỗi việc có cử động, lời đáp và hậu quả.

signal chosen(id: String)

const WHO := {"dat": "Đạt", "son": "Sơn", "cuong": "Anh Cường", "chohoa": "Cô bán đào"}

## Mọi lời trong các cảnh: khóa -> [[ai nói, lời]]. "" là lời dẫn, "liar" là Đạt hoặc Sơn tùy lượt chơi.
const L := {
	# ---- tất niên
	"lau_o_chung": [["dat", "Năm sau vẫn phòng này, vẫn ba cái đệm này nhé."], ["son", "Thêm cái máy giặt nữa là thành gia đình."]],
	"lau_het_no": [["son", "Uống vì câu đấy! Câu này năm nào tao cũng chúc."], ["dat", "Năm nào cũng chúc, năm nào cũng nợ. Thôi, uống."]],
	"lau_day_som": [["dat", "Chúc cái khó quá, trời nào thực hiện nổi."], ["son", "Tao dậy sớm mà. Tại buổi sáng nó đến sớm hơn."]],
	"lau_cham": [["", "Bạn cạn thêm một cốc. Mặt nóng bừng, cái biển hiệu đối diện hơi nghiêng."], ["dat", "Từ từ thôi. Uống nữa là tao với Sơn phải khiêng mày về đấy."]],
	"lau_tra": [["son", "Có đứa nâng trà đá mà mặt nghiêm trọng như ký hợp đồng."]],
	"lau_gap": [["", "Bạn gắp miếng dê ngon nhất vào bát Đạt. Nó nhìn miếng thịt, rồi nhìn bạn."], ["dat", "Mày ăn đi. …Thôi được, để tao ăn. Cảm ơn."]],
	"lau_gap_son": [["son", "Ơ, gắp cho tao thật à? Mày định vay tiền đúng không?"], ["", "Nói thế nhưng nó ăn hết trong một miếng."]],
	"lau_hoi_dat_lieu": [["dat", "Công trường à? Thì… vẫn thế. Vẫn đổ mái tầng năm."], ["", "Tuần trước nó bảo đổ mái tầng năm rồi. Đạt cúi xuống khuấy nồi lẩu, dù chẳng có gì để khuấy."]],
	"lau_hoi_dat_that": [["dat", "Chủ thầu hứa 28 trả đủ lương. Tao chụp ảnh cái lời hứa lại rồi."], ["son", "Chụp thế nào được lời hứa?"], ["dat", "Tao bắt ông ấy viết ra giấy."]],
	"lau_hoi_son_lieu": [["son", "Giao hàng thì có gì mà kể. Đi, giao, về. Ăn đi, thịt chín quá rồi kìa."], ["", "Bình thường Sơn kể chuyện khách cả buổi không hết. Hôm nay nó chỉ rót thêm nước."]],
	"lau_hoi_son_that": [["son", "Hôm nay có bà khách đặt một quả chanh. Tầng chín, thang máy hỏng. Một quả chanh!"], ["dat", "Thế có được tiền bo không?"], ["son", "Có. Bà ấy cho tao nửa quả."]],
	"lau_treu": [["", "Bạn kể cho cả bàn nghe tiếng chuông báo thức của Sơn kêu bốn mươi phút mà chủ nó vẫn ngáy theo nhịp."], ["dat", "Tao còn quay lại được. Để Tết tao gửi cho mẹ nó."], ["son", "Hai đứa mày có phải bạn tao không đấy?"]],
	"lau_an": [["", "Thịt dê mềm, rau cần còn giòn, nước lẩu cay xè. Bụng bạn ấm dần lên, lâu lắm mới được ăn chậm thế này."]],
	"lau_rau": [["", "Chủ quán bê ra đĩa rau đầy có ngọn, còn khuyến mãi thêm ba miếng đậu."], ["son", "Mày gọi rau mà oai như gọi cua hoàng đế."]],
	"lau_hat_hay": [["", "Hai đứa vào nhịp đúng từng câu. Bàn bên cạnh vỗ tay, có người giơ điện thoại lên soi đèn."], ["son", "Bỏ xe ôm đi mày! Lập ban nhạc! Tao làm bầu sô!"]],
	"lau_hat_vua": [["", "Đoạn đầu lệch, đoạn sau đỡ lệch. Đến điệp khúc thì cả quán hát theo nên không ai nghe thấy chỗ sai."], ["dat", "Cũng được. Tao nghe đến hết là quý lắm rồi."]],
	"lau_hat_do": [["", "Hai đứa hát hai bài khác nhau trên cùng một cái nhạc. Con chó của quán đứng dậy bỏ đi."], ["dat", "Chủ quán bảo hát nữa thì giảm giá cho mình về sớm."]],
	# ---- đá bóng
	"bong_mo": [["cuong", "Chú mày đá tiền đạo nhé! Không cần kỹ thuật, chạy khỏe là được. Anh em cả năm ngồi yên xe rồi."]],
	"bong_1": [["", "Mười phút đầu, bóng lăn đúng vào chân bạn. Trước mặt chỉ còn thủ môn, ngày thường đứng đón khách ở bến xe."]],
	"bong_2": [["", "Anh Cường cướp được bóng, chọc khe cho bạn rồi hét to như gọi khách. Anh ấy cũng đang băng lên bên phải."]],
	"bong_3": [["", "Phút cuối. Cả hai đội đều thở bằng miệng. Bóng bật ra, lại đến chân bạn."]],
	"bong_vao": [["cuong", "Vào! Vào rồi! Trời ơi, thằng này mà chở khách thì khách bay luôn!"]],
	"bong_vao2": [["", "Bóng nằm gọn trong lưới. Bạn chạy một vòng, tự nhiên thấy mình mười lăm tuổi."]],
	"bong_do": [["", "Thủ môn đổ người ôm gọn bóng, rồi nằm luôn đấy mà thở."], ["cuong", "Không sao! Nó đứng đón khách cả năm, bắt cái gì chả dính!"]],
	"bong_ra": [["", "Bóng bay qua xà, qua hàng rào, sang quán bún bên kia. Cả đội đứng đợi cô bán bún ném trả."], ["cuong", "Chú mày sút hay gửi xe thế?"]],
	"bong_chuyen_vao": [["", "Bạn chuyền sang phải. Anh Cường sút một chân, dép văng một nơi, bóng vào một nẻo."], ["cuong", "Đấy! Đá bóng là phải có anh có em!"]],
	"bong_chuyen_hut": [["", "Bạn chuyền đẹp. Anh Cường sút hụt, xoay đúng một vòng rồi ngồi bệt xuống cỏ."], ["cuong", "Đẹp! Chuyền đẹp! Anh lỗi. Đừng kể với vợ anh."]],
	"bong_kq_0": [["", "Đội bạn thua hai bốn. Không ai buồn quá một chai nước."]],
	"bong_kq_1": [["", "Đội bạn thua ba bốn. Anh Cường vẫn vui, bảo thua sát nút là thua đẹp."]],
	"bong_kq_2": [["", "Hòa bốn bốn. Hai đội cãi nhau xem ai trả tiền nước, cuối cùng ai uống nấy trả."]],
	"bong_kq_3": [["", "Đội bạn thắng năm bốn. Cả hội tung bạn lên trời, chỉ có một người quên đỡ."]],
	# ---- chợ hoa
	"hoa_mo": [["", "Chợ hoa chật kín người và xe chở quất. Mùi đất ướt, mùi nhang, tiếng mặc cả nhau râm ran."], ["dat", "Mày chọn đi. Tao với Sơn mà chọn là cãi nhau tới mùng một."]],
	"hoa_be": [["", "Cành nhỏ, hoa nở quá nửa, cắm vừa cái chai nước mắm."], ["son", "Bé mà xinh. Giống tao."]],
	"hoa_nu": [["", "Cành này còn nhiều nụ, cầm lên thấy chắc tay."], ["dat", "Nụ thế này mùng một mới nở. Được đấy."]],
	"hoa_the": [["", "Cành thế uốn cong như rồng, to gần bằng cái đệm của Sơn."], ["son", "Mua cành này thì một đứa phải ra ngoài ngủ."]],
	"hoa_chao": [["chohoa", "Mua đi các cháu. Đào Nhật Tân cô vừa cắt sáng nay đấy."]],
	"hoa_nua_duoc": [["chohoa", "Trả thế thì cô lỗ tiền xe. …Thôi, sinh viên hả? Cầm đi, cô cũng muốn về sớm."]],
	"hoa_nua_khong": [["chohoa", "Trả giá thế thì cô bán cho mỗi cái lá thôi nhé."]],
	"hoa_khen": [["chohoa", "Thằng này dẻo mồm. Rồi, cô bớt cho, lấy cái lộc bán hàng cuối năm."]],
	"hoa_di_goi": [["", "Ba đứa quay lưng, đi thật chậm, đếm nhẩm từng bước."], ["chohoa", "Này! Ba đứa kia! Quay lại đây, cô bán!"]],
	"hoa_di_ke": [["", "Ba đứa đi được mười bước. Không ai gọi. Sơn ngoái lại, cô bán hàng đang vẫy tay chào."], ["son", "Thôi quay lại. Tao đã bảo tao diễn không đạt mà."]],
	"hoa_mua": [["", "Sơn nhận cành đào bằng hai tay, đi giữa chợ mà ai chạm vào cũng lườm."]],
	"hoa_dat_mua": [["dat", "Thôi muộn rồi, lấy cành này đi. Tao trả, về chia ba."]],
	"hoa_anh": [["", "Đạt giơ máy, ba cái đầu chụm lại quanh cành đào. Chụp năm tấm thì bốn tấm Sơn nhắm mắt."], ["son", "Gửi tấm tao mở mắt thôi nhé. Tấm kia là bằng chứng giả."]],
	"hoa_son": [["son", "Ở quê tao Tết toàn hoa cải. Vàng cả triền sông, chả mất đồng nào."]],
	"hoa_dat": [["dat", "Bố tao ngày trước năm nào cũng mua đào chiều ba mươi. Ông bảo mua rẻ, mà tao biết là ông đợi có lương."]],
	# ---- trà đá
	"tra_rot": [["", "Bạn với cái ấm, rót đầy lại cốc cho nó. Bà chủ quán đang ngủ gật, chẳng ai giục về."], ["liar", "Lâu lắm mới có đứa rót nước cho tao."]],
	"tra_im": [["", "Hai đứa ngồi im, nhìn xe chạy qua. Có những lúc ngồi cạnh nhau là đủ."], ["liar", "Ừ. Mày cứ ngồi đấy là được."]],
	"tra_nha": [["liar", "Nhà tao chưa biết. Mẹ tao còn khoe cả xóm là tao sắp lên tổ trưởng. Tao không biết mở lời kiểu gì."]],
	"tra_ke": [["", "Bạn kể chuyện mình cũng từng giấu {me} việc xưởng nghỉ từ tháng mười."], ["liar", "Thế ra cả phòng mình toàn diễn viên. Tao thấy đỡ hơn rồi đấy."]],
	# ---- khi trò chuyện tự do mà AI không đáp kịp
	"on_qua": [["", "Quán ồn quá, câu bạn nói lẫn vào tiếng cười bàn bên."]],
}

var m: Node
var ui: RoomUI
var rng := RandomNumberGenerator.new()
var _turns := 0
var _used := {}

static func voice_lines() -> Array:
	## Mọi câu trong L theo [khóa giọng, lời], để thu giọng.
	var out: Array = []
	for k in L:
		for x in L[k]:
			for w in (["dat", "son"] if x[0] == "liar" else [x[0]]):
				out.append([w, x[1]])
	return out

func run(id: String, open: Array, done: Callable) -> void:
	rng.randomize()
	_used.clear()
	_enter()
	for t in open:
		await ui.say(t)
	await call("_" + id)
	done.call()

func _enter() -> void:
	ui = RoomUI.new().setup(m, {"lau": "Quán lẩu dê đầu ngõ", "san": "Sân bóng Thanh Xuân", "cho": "Chợ hoa Nhật Tân", "tra": "Quán trà đá đầu ngõ"}.get(m.stage.current.left(3), "Đi chơi"))
	ui.seated = true
	m.homelife.ui = ui
	m.stage.tilt = 0.07
	m._menu_pause(true)

func _choose(list: Array) -> String:
	## list: [[id, nhãn, chỗ đặt nhãn, (chỗ đứng), (hướng)]]
	ui.quiet()
	ui.set_spots(list.map(func(x):
		var id: String = x[0]
		var s := {"text": x[1], "p": x[2], "at": x[3] if x.size() > 3 else Vector3.ZERO, "cb": func(): chosen.emit(id)}
		if x.size() > 4: s.yaw = x[4]
		return s))
	ui.busy = false
	return await chosen

func _menu(text: String, list: Array) -> String:
	## Bảng con khi bấm vào một người: list [[id, nhãn]], tự bỏ việc đã làm.
	var l: Array = list.filter(func(x): return not _used.has(x[0]))
	var k: int = await ui.ask(text, l.map(func(x): return x[1]) + ["Thôi"])
	if k >= l.size():
		return ""
	_used[l[k][0]] = true
	return l[k][0]

func _say(key: String) -> void:
	for i in L[key].size():
		await _line(L[key][i][0], L[key][i][1], i + 1 < L[key].size() and L[key][i + 1][0] != "")

func _line(who: String, text: String, quick: bool = false) -> void:
	if who == "liar":
		who = Game.s.roles.get("liar", "dat")
	var a: StageActor = m.stage.cast.get(who)
	if a:
		a.play("talk")
	if who == "":
		await ui.note(Story.fill(text), quick)
	else:
		await ui.say(text, who, WHO.get(who, who))
	if a and is_instance_valid(a):
		a.play(a.get_meta("base", "idle"))

func _all(anim: String) -> void:
	for k in m.stage.cast:
		m.stage.cast[k].play(anim if anim != "" else m.stage.cast[k].get_meta("base", "idle"))

func _me_do(anim: String, sec: float) -> void:
	m.stage.me.play(anim)
	await ui.wait(sec)
	m.stage.me.play(m.stage.me.get_meta("base", "idle"))

func _chat(who: String, place: String) -> void:
	## Tự gõ điều muốn nói với người ngồi cạnh; AI đáp, không chờ được thì quán ồn quá.
	var hist: Array = []
	var next: Array = []
	for i in 5:
		var text := ""
		if not next.is_empty():
			var k: int = await ui.ask("", next + ["Nói câu khác…", "Thôi, ăn tiếp"])
			if k > next.size():
				return
			text = next[k] if k < next.size() else ""
		if text == "":
			text = await ui.prompt("Nói với %s…" % WHO[who])
		if text == "":
			return
		var cat := Filters.check(text)
		if cat == "crisis":
			Story.crisis_support.emit()
			await m.screens.closed
			_enter.call_deferred()
			await get_tree().process_frame
			return
		if cat != "ok":
			Game.add_rel(who, -4 if cat != "danger" else 0)
			ui.show_line("Mày nói cái gì đấy? Thôi, nói chuyện khác đi.", WHO[who])
			await ui.wait(2.6)
			return
		ui.show_line(text, "Bạn")
		m.stage.me.play("talk")
		var p: Dictionary = m.homelife.payload(who, text, "face")
		p.history = hist.duplicate()
		p.place = place
		hist.append({"who": "player", "text": text})
		var box: Array = []
		AI.ask(p, func(r): box.append(AI.clean(r)))
		while box.is_empty():
			await get_tree().process_frame
		m.stage.me.play(m.stage.me.get_meta("base", "idle"))
		if box[0].is_empty():
			await _say("on_qua")
			return
		hist.append({"who": "npc", "text": box[0].line})
		next = box[0].suggest
		if i == 0:
			Game.add_rel(who, 1)
		m.stage.cast[who].play("talk")
		ui.show_line(box[0].line, WHO[who])
		await ui.wait(1.2 + box[0].line.length() * 0.055)
		m.stage.cast[who].play(m.stage.cast[who].get_meta("base", "idle"))
		if next.is_empty():
			return

# ------------------------------------------------------------------ tất niên ở quán lẩu
func _lau_bia() -> void:
	await _lau(true)

func _lau_tra() -> void:
	await _lau(false)

func _lau(beer: bool) -> void:
	var liar: String = Game.s.roles.get("liar", "dat")
	var cups := 0
	_turns = 6
	while _turns > 0:
		_turns -= 1
		m.stage.shot(0)
		var list: Array = [["dat", "Đạt", Vector3(0, 1.42, -0.95)], ["son", "Sơn", Vector3(1.0, 1.4, -0.1)], ["noi", "Nồi lẩu", Vector3(0, 0.82, 0.1)], ["ve", "Đứng dậy về", Vector3(-1.75, 0.35, 0.55)]]
		if cups < 3:
			list.append(["coc", "Nâng cốc" if cups == 0 else "Nâng cốc nữa", Vector3(-0.95, 1.4, -0.1)])
		match await _choose(list):
			"ve":
				return
			"coc":
				var k: int = 3
				if cups == 0:
					k = await ui.ask("Chúc gì bây giờ?", ["“Năm sau ba đứa vẫn ở chung!”", "“Chúc cả phòng hết nợ!”", "“Chúc Sơn dậy đúng giờ!”"])
				cups += 1
				_all("cheers")
				Sfx.play("tick", 2.0, 1.6)
				await ui.wait(1.4)
				if cups > 1:
					await _say("lau_cham" if beer and cups == 3 else ("lau_tra" if not beer and cups == 2 else "lau_het_no"))
				else:
					await _say(["lau_o_chung", "lau_het_no", "lau_day_som"][k])
				_all("")
				if beer and cups > 1:
					Game.add_energy(-5.0)
				Game.add_rel("dat" if k == 0 else "son", 2)
			"dat":
				m.stage.shot(1)
				var opts: Array = [["gap", "Gắp cho Đạt miếng ngon nhất"], ["hoi_dat", "Hỏi: “Công trường dạo này sao?”"]]
				if AI.available(): opts.append(["noi_dat", "Nói gì đó với Đạt…"])
				match await _menu("Đạt đang ăn, ngồi thẳng lưng như ở nhà.", opts):
					"gap":
						await _me_do("reach", 1.4)
						await _say("lau_gap")
						Game.add_rel("dat", 3)
					"hoi_dat":
						await _say("lau_hoi_dat_lieu" if liar == "dat" else "lau_hoi_dat_that")
						if liar == "dat": Game.set_flag("liar_noticed")
						else: Game.add_rel("dat", 2)
					"noi_dat":
						await _chat("dat", "quán lẩu dê đầu ngõ, đang ăn tất niên với cả Sơn")
						_used.erase("noi_dat")
			"son":
				m.stage.shot(2)
				var opts: Array = [["hat", "Hát karaoke cùng Sơn"], ["treu", "Kể tội ngủ quên của Sơn"], ["hoi_son", "Hỏi: “Hôm nay giao hàng có gì vui?”"], ["gap_son", "Gắp cho Sơn một miếng"]]
				if AI.available(): opts.append(["noi_son", "Nói gì đó với Sơn…"])
				match await _menu("Sơn vừa nhai vừa dò bài hát trên điện thoại.", opts):
					"hat":
						await _sing()
					"treu":
						_all("laugh")
						await _say("lau_treu")
						Game.add_rel("dat", 2)
						Game.add_rel("son", 1)
					"hoi_son":
						await _say("lau_hoi_son_lieu" if liar == "son" else "lau_hoi_son_that")
						if liar == "son": Game.set_flag("liar_noticed")
						else: Game.add_rel("son", 2)
					"gap_son":
						await _me_do("reach", 1.4)
						await _say("lau_gap_son")
						Game.add_rel("son", 3)
					"noi_son":
						await _chat("son", "quán lẩu dê đầu ngõ, đang ăn tất niên với cả Đạt")
						_used.erase("noi_son")
			"noi":
				m.stage.shot(3)
				var opts: Array = [["an", "Ăn cho đã (sức +8)"]]
				if Game.s.money >= 30000: opts.append(["rau", "Gọi thêm rau với đậu (30.000đ, sức +6)"])
				match await _menu("Nồi lẩu sôi lục bục, khói bay mờ cả mặt ba đứa.", opts):
					"an":
						await _me_do("eat", 2.4)
						await _say("lau_an")
						Game.add_energy(8.0)
					"rau":
						Game.add_money(-30000, "Gọi thêm rau, đậu")
						await _say("lau_rau")
						Game.add_energy(6.0)
						Game.add_rel("son", 1)
						Game.add_rel("dat", 1)

func _sing() -> void:
	m.stage.me.play("sing")
	m.stage.cast.son.play("sing")
	m.stage.cast.dat.play("laugh")
	m.stage.shot(0)
	var sum := 0.0
	for i in 3:
		sum += await ui.timing(["Vào nhịp câu một", "Câu hai lên cao", "Điệp khúc!"][i], 0.55 + i * 0.2)
	await _say("lau_hat_hay" if sum > 2.1 else ("lau_hat_vua" if sum > 1.2 else "lau_hat_do"))
	Game.add_rel("son", 4 if sum > 2.1 else 2)
	_all("")

# ------------------------------------------------------------------ đá bóng
func _bong() -> void:
	await _say("bong_mo")
	var goals := 0
	for i in 3:
		m.stage.open("san_bong", {"act": "sut", "luot": i})
		m.stage.tilt = 0.07
		await ui.wait(0.8)
		await _say("bong_%d" % (i + 1))
		var k: int = await ui.ask("Làm gì với quả bóng này?", ["Sút góc trái", "Sút chính giữa", "Sút góc phải", "Chuyền cho anh Cường"])
		var into := false
		if k == 3:
			into = rng.randf() < 0.6
			m.stage.me.play("kick")
			await m.stage.pass_ball(into)
			await _say("bong_chuyen_vao" if into else "bong_chuyen_hut")
			Game.add_rel("cuong", 3)
		else:
			var acc: float = await ui.timing("Canh lực: bấm khi vạch vào giữa", 0.8 + i * 0.15)
			var dir := k - 1
			var keeper := rng.randi_range(-1, 1)
			into = acc > 0.35 and (dir != keeper or acc > 0.88)
			m.stage.me.play("kick")
			await m.stage.shoot(dir, keeper, "vao" if into else ("ra" if acc <= 0.35 else "do"))
			if into:
				_all("cheers")
			await _say(("bong_vao" if goals == 0 else "bong_vao2") if into else ("bong_ra" if acc <= 0.35 else "bong_do"))
		if into:
			goals += 1
	m.stage.open("san_bong", {})
	m.stage.tilt = 0.07
	await _say("bong_kq_%d" % goals)
	if goals == 3:
		Game.add_rel("cuong", 5)
	Game.log_history("Đá bóng với hội xe ôm, đội mình ghi thêm %d bàn." % goals)

# ------------------------------------------------------------------ chợ hoa
func _hoa() -> void:
	ui.seated = false
	await _say("hoa_mo")
	const TREES := {"be": ["Cành nhỏ đang nở", 90000], "nu": ["Cành nhiều nụ", 120000], "the": ["Cành thế to", 240000]}
	var pick := ""
	var paid := 0
	_turns = 9
	while _turns > 0:
		_turns -= 1
		m.stage.shot(0)
		var list: Array = []
		if paid == 0:
			for q in [["be", Vector3(-2.3, 1.75, 0.1), Vector3(-1.75, 0, 0.55), -2.2], ["nu", Vector3(-0.95, 2.05, -1.9), Vector3(-1.1, 0, -1.25), PI], ["the", Vector3(2.35, 2.15, -1.7), Vector3(1.9, 0, -0.75), 2.6]]:
				if pick != q[0]:
					list.append([q[0], "%s (%s)" % [TREES[q[0]][0], Game.fmt_money(TREES[q[0]][1])], q[1], q[2], q[3]])
			list.append(["ban", "Mặc cả: " + TREES[pick][0].to_lower() if pick != "" else "Hỏi cô bán hàng", Vector3(1.0, 1.72, -1.3), Vector3(0.75, 0, -0.65), PI * 0.93])
		else:
			list.append(["ve", "Chở đào về", Vector3(2.4, 0.5, 0.9), Vector3(1.9, 0, 0.8), 1.2])
		if not _used.has("anh"):
			list.append(["anh", "Chụp ảnh ba đứa", Vector3(-0.35, 0.45, 0.9), Vector3(-0.3, 0, 0.35), 0.0])
		if not _used.has("son"):
			list.append(["son", "Sơn", Vector3(0.1, 1.5, -0.35), Vector3(0.45, 0, 0.35), PI])
		if not _used.has("dat"):
			list.append(["dat", "Đạt", Vector3(-0.85, 1.2, -0.4), Vector3(-0.75, 0, 0.35), PI])
		var a: String = await _choose(list)
		match a:
			"ve":
				return
			"be", "nu", "the":
				pick = a
				await _say("hoa_" + a)
			"ban":
				if pick == "":
					await _say("hoa_chao")
					_turns += 0 if _used.has("chao") else 1
					_used.chao = true
				else:
					paid = await _haggle(int(TREES[pick][1]))
					await _buy(pick, paid)
			"anh":
				_used.anh = true
				_all("cheers")
				await ui.wait(0.5)
				ui.flash()
				Sfx.play("tick", 4.0, 1.4)
				await _say("hoa_anh")
				_all("")
				Game.set_flag("anh_cho_hoa")
				Game.add_rel("dat", 2)
				Game.add_rel("son", 2)
			"son", "dat":
				_used[a] = true
				await _say("hoa_" + a)
				Game.add_rel(a, 2)
	if paid == 0:
		if pick == "": pick = "be"
		await _say("hoa_dat_mua")
		await _buy(pick, int(TREES[pick][1]))

func _haggle(price: int) -> int:
	var base := price
	var tries := 0
	while tries < 4:
		tries += 1
		var opts: Array = [["mua", "Lấy với giá này"]]
		for q in [["nua", "Trả một nửa"], ["khen", "Khen đào đẹp, xin bớt"], ["di", "Rủ hai đứa giả vờ bỏ đi"]]:
			if not _used.has("mc_" + q[0]): opts.append(q)
		if opts.size() == 1:
			break
		var k: int = await ui.ask("Cô đang để giá %s, chia ba mỗi đứa %s." % [Game.fmt_money(price), Game.fmt_money(_share(price))], opts.map(func(x): return x[1]))
		var a: String = opts[k][0]
		_used["mc_" + a] = true
		match a:
			"mua":
				break
			"nua":
				if rng.randf() < 0.4:
					await _say("hoa_nua_duoc")
					return int(base * 0.55)
				await _say("hoa_nua_khong")
			"khen":
				await _say("hoa_khen")
				price = int(price * 0.85)
			"di":
				if rng.randf() < 0.55:
					await _say("hoa_di_goi")
					price = int(price * 0.75)
				else:
					await _say("hoa_di_ke")
	return price

func _share(price: int) -> int:
	return int(ceilf(price / 3000.0)) * 1000

func _buy(pick: String, price: int) -> void:
	Game.add_money(-_share(price), "Góp tiền đào")
	m.stage.open("cho_hoa", {"act": "mua", "canh": pick})
	m.stage.tilt = 0.07
	await _say("hoa_mua")
	Game.add_rel("son" if pick == "be" else "dat", 3)

# ------------------------------------------------------------------ trà đá, nghe bạn kể
func _tra() -> void:
	var who: String = Game.s.roles.get("liar", "dat")
	_turns = 3
	while _turns > 0:
		_turns -= 1
		var list: Array = [["ve", "Đứng dậy về", Vector3(-1.5, 0.25, 0.5)]]
		for q in [["rot", "Rót thêm trà", Vector3(0.05, 0.75, 0.0)], ["im", "Ngồi im cùng nó", Vector3(-0.65, 1.32, -0.1)], ["hoi", WHO[who], Vector3(0.7, 1.32, -0.1)]]:
			if not _used.has(q[0]): list.append(q)
		var a: String = await _choose(list)
		match a:
			"ve":
				return
			"rot":
				await _me_do("reach", 1.4)
				await _say("tra_rot")
				Game.add_rel(who, 2)
			"im":
				m.stage.me.play("drink")
				await ui.wait(2.0)
				await _say("tra_im")
				Game.add_rel(who, 2)
			"hoi":
				var opts: Array = [["nha", "Hỏi: “Nhà mày biết chưa?”"], ["ke", "Kể chuyện mình cũng từng giấu nhà"]]
				if AI.available(): opts.append(["noi", "Nói gì đó với nó…"])
				var b: String = await _menu("Nó xoay cái cốc trong tay, chờ bạn nói gì đó.", opts)
				if b == "noi":
					await _chat(who, "quán trà đá đầu ngõ, đêm khuya, nhân vật vừa thú nhận đã mất việc và nợ lương hai tháng")
					_used.erase("noi")
				elif b != "":
					await _say("tra_" + b)
					Game.add_rel(who, 3)
				continue
		_used[a] = true
