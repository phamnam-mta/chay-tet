class_name Week
extends RefCounted
## Đời sống ngoài cuốc xe: tin nhắn của nhà, lời mời của bạn, cảnh phòng trọ (có lựa chọn),
## gọi video với mẹ, đồ cần mua, và phần kết.
##
## Sự kiện: {id, day, phase, at: start|end, req, title, lines, options:[{t, fx, after, if}]}
## fx: money, reason, rel{}, flag, energy, skip_to (phút trong ngày), alleys (số ngõ tắt mở),
##     drank, end_phase, history, rent (trả nợ nhà), item, msg{from,text}

const MOM_MSGS := {
	1: "Con ơi {bo} hỏi con được nghỉ hôm nào. {Me} muốn biết để còn gói bánh.",
	2: "Hôm nay {me} đi chợ huyện, giá gà lên 180 nghìn một cân rồi con ạ. Con ăn uống đầy đủ không?",
	3: "Em con được giấy khen, nó bảo anh về thì cho anh xem. {Bo} con vẫn ho, mà không chịu đi khám.",
	4: "Con ơi, nhà bác Tư bảo con trai bác ấy về từ 25. Con về được hôm nào thì nhắn {me}.",
	5: "{Me} gói xong bánh rồi. Để phần con hai cái to nhất.",
	6: "Mai ba mươi rồi con. Con về được thì tốt, không về được thì cũng nhớ gọi về nhé.",
	7: "Con ơi, giao thừa nhớ thắp hương ở chỗ con, {me} thắp ở nhà.",
}

const SHOP := [
	{"id": "ve", "name": "Vé xe khách về quê (chuyến chiều 30 Tết)", "promise": "ve"},
	{"id": "qua_bo", "name": "Hộp thuốc bổ phổi cho {bo}", "price": 250000, "promise": "qua_bo"},
	{"id": "ao_em", "name": "Áo khoác mới cho em", "price": 180000, "promise": "ao_em"},
	{"id": "lixi", "name": "Tiền lì xì (phong bao đỏ)", "price": 300000, "promise": "lixi"},
	{"id": "dao", "name": "Cành đào nhỏ cho phòng trọ", "price": 90000},
]

static func events(day: int, phase: String, at: String) -> Array:
	var out: Array = []
	for e in _all_events():
		if int(e.day) != day or e.phase != phase or e.get("at", "start") != at:
			continue
		if e.has("req") and not Story.cond(e.req):
			continue
		if Game.flag("ev_" + e.id):
			continue
		out.append(e)
	return out

static func _liar() -> String:
	return Game.s.roles.get("liar", "dat")

static func _liar_name() -> String:
	return "Đạt" if _liar() == "dat" else "Sơn"

static func _all_events() -> Array:
	var L := _liar_name()
	var shoes := "Đạt cởi đôi giày công trường để ở cửa. Chiều nay mưa phùn suốt, mà đôi giày khô cong, đế không dính tí đất nào." if _liar() == "dat" \
		else "Sơn kêu hôm nay giao bốn mươi đơn, mệt rã người. Cái túi giao hàng to của nó vẫn gấp gọn dưới gầm giường, nguyên nếp."
	var evs: Array = []
	# ---------------------------------------------------------------- ngày 0
	evs.append({"id": "d0_room", "day": 0, "phase": "toi", "at": "end", "title": "Phòng 204",
		"lines": ["Phòng trọ mười hai mét vuông, ba cái đệm, một cái bếp ga mini. Đạt nấu nồi mì to, chia ba bát.",
			"Sơn đang gọi video cho người yêu, nói nhỏ để khỏi ồn. Đạt hỏi bạn hôm nay chạy được bao nhiêu."],
		"options": [
			{"t": "Kể thật số tiền kiếm được.", "fx": {"rel": {"dat": 3, "son": 3}}, "after": ["Đạt gật gù: “Ổn. Cuối năm khách bo nhiều, cố lên.”"]},
			{"t": "“Cũng được.” (Lảng đi.)", "fx": {}, "after": ["Không ai hỏi thêm. Ba đứa ăn mì, xem một video hài trên điện thoại."]},
		]})
	# ---------------------------------------------------------------- ngày 1
	evs.append({"id": "d1_room", "day": 1, "phase": "toi", "at": "end", "title": "Phòng 204",
		"lines": [shoes, "Sơn hỏi vay 200 nghìn, hứa mùng 2 trả."],
		"options": [
			{"t": "Cho Sơn vay 200 nghìn.", "if": "money>=250000", "fx": {"money": -200000, "reason": "Cho Sơn vay", "rel": {"son": 8}, "flag": "lent_son"}, "after": ["Sơn ôm vai bạn: “Mày là nhất.”"]},
			{"t": "“Tao cũng đang kẹt.”", "fx": {"rel": {"son": -2}}, "after": ["Sơn cười xòa: “Ừ, thôi, tao hỏi đứa khác.”"]},
			{"t": "(Nhìn lại %s một lúc.)" % ("đôi giày" if _liar() == "dat" else "cái túi giao hàng"), "fx": {"flag": "liar_noticed"}, "after": ["%s bắt gặp ánh mắt bạn, quay đi tắt đèn." % L]},
		]})
	# ---------------------------------------------------------------- ngày 2
	evs.append({"id": "d2_invite", "day": 2, "phase": "toi", "at": "start", "title": "Tin nhắn nhóm “Phòng 204”",
		"lines": ["Sơn: “Tối nay tất niên phòng! Quán lẩu dê đầu ngõ, góp 80 nghìn. Không đi là nghỉ chơi.”",
			"Đạt: “Đi đi. Cả năm có một lần.”"],
		"options": [
			{"t": "Đi tất niên (mất cả buổi tối, có uống bia).", "fx": {"money": -80000, "reason": "Tất niên phòng", "rel": {"dat": 10, "son": 10}, "drank": true, "skip_to": 21 * 60 + 15, "flag": "went_tatnien", "history": "Tất niên phòng 204 ở quán lẩu dê đầu ngõ."},
				"hang": "lau_bia", "open": ["Ba đứa ngồi ghế nhựa, nồi lẩu sôi lục bục. Sơn hát karaoke trên điện thoại, sai lời cả bài."],
				"after": [					"Đạt nâng cốc: “Năm sau ba đứa mình vẫn ở chung nhé.” Không ai trả lời, nhưng ai cũng uống.",
					"Bạn đã uống bia. Chạy xe tiếp lúc này là phạm luật, và nguy hiểm."]},
			{"t": "Đi, nhưng chỉ uống trà đá.", "fx": {"money": -80000, "reason": "Tất niên phòng", "rel": {"dat": 6, "son": 4}, "skip_to": 20 * 60 + 45, "flag": "went_tatnien"},
				"hang": "lau_tra", "open": ["Ba đứa ngồi ghế nhựa, nồi lẩu sôi lục bục. Sơn hát karaoke trên điện thoại, sai lời cả bài."],
				"after": ["Sơn chê bạn nhạt, nhưng vẫn gắp cho bạn miếng dê to nhất. Bạn về sớm để chạy nốt buổi tối."]},
			{"t": "Không đi, tối nay cần chạy xe.", "fx": {"rel": {"dat": -3, "son": -5}},
				"after": ["Sơn gửi một cái ảnh nồi lẩu kèm chữ “tiếc chưa”."]},
		]})
	evs.append({"id": "d2_video", "day": 2, "phase": "chieu", "at": "start", "title": "{Me} gọi video",
		"lines": ["Màn hình rung. {Me} gọi video. Sau lưng {me} là cái bếp củi, {noitet} đang sôi.",
			"“Con đang ở đâu đấy? Sao nghe ồn thế? Con bảo con làm ở xưởng may cơ mà?”"],
		"options": [
			{"t": "“Con chạy xe ôm {me} ạ. Xưởng nghỉ từ tháng mười rồi.”", "fx": {"flag": "mom_truth", "rel": {"me": 8}, "history": "Nói thật với {me} chuyện chạy xe ôm."},
				"after": ["{Me} im lặng một lúc. “Thế con đội mũ cẩn thận vào. Đường Hà Nội đông lắm.”", "“Sao không nói với {me} sớm? …Thôi. Con ăn cơm chưa?”"]},
			{"t": "“Con đang đi giao hàng cho xưởng thôi {me}.”", "fx": {"flag": "mom_lie", "rel": {"me": -2}},
				"after": ["“Ừ, thế con làm đi. Nhớ ăn uống.” {Me} cười, mắt nheo lại như mọi lần {me} tin con."]},
		]})
	evs.append({"id": "d2_son_t", "day": 2, "phase": "toi", "at": "end", "req": "role.t_link=son", "title": "Phòng 204, nửa đêm",
		"lines": ["Bạn thức dậy đi vệ sinh. Điện thoại của Sơn sáng trên đệm: “Mai thu tiền khu Triều Khúc. Thiếu là mày trả thay. — T.” Số gửi có đuôi …6868."],
		"options": [
			{"t": "(Nhớ lấy số đó.)", "fx": {"flag": ["seen_6868", "son_t_known"]}, "after": ["Sơn trở mình. Bạn nằm xuống, mắt mở thao láo đến sáng."]},
			{"t": "(Úp điện thoại xuống, đi ngủ.)", "fx": {"flag": "seen_6868"}},
		]})
	# ---------------------------------------------------------------- ngày 3
	evs.append({"id": "d3_room", "day": 3, "phase": "toi", "at": "end", "title": "Phòng 204",
		"lines": ["%s bảo hôm nay tăng ca, mười một giờ đêm mới về. Tay %s sạch trơn, áo không có mùi gì." % [L, "nó"],
			"Chủ trọ nhắn vào nhóm: “Phòng 204 nhớ tiền nhà trước 30 nhé.”"],
		"options": [
			{"t": "Hỏi thẳng: “Mày còn đi làm không đấy?”", "if": "liar_noticed", "fx": {"flag": "liar_asked", "rel": {_liar(): -3}},
				"after": ["%s nhìn bạn rất lâu. “…Mai tao kể. Đừng nói với ai.”" % L]},
			{"t": "Đi ngủ sớm.", "fx": {"energy": 5}},
		]})
	evs.append({"id": "d3_son_t2", "day": 3, "phase": "toi", "at": "end", "req": "son_t_known", "title": "Ban công",
		"lines": ["Sơn đứng hút thuốc ở ban công, tay run. “Tao vay T. ba triệu từ hồi tháng sáu. Giờ nó bắt tao đi thu tiền mấy đứa khác để trừ nợ.”",
			"“Mấy đứa đấy toàn sinh viên, công nhân. Tao ghét tao lắm.”"],
		"options": [
			{"t": "“Mày kể với công an đi. Mày cũng là nạn nhân.”", "fx": {"rel": {"son": 5}, "flag": "son_t_confessed"}, "after": ["“Kể thế nào? Ai tin thằng đi thu nợ?”"]},
			{"t": "“Có ai hỏi thì tao làm chứng cho mày.”", "fx": {"rel": {"son": 10}, "flag": "son_t_confessed"}, "after": ["Sơn quay đi, quệt mắt bằng tay áo."]},
		]})
	# ---------------------------------------------------------------- ngày 4
	evs.append({"id": "d4_football", "day": 4, "phase": "sang", "at": "start", "title": "Hội xe ôm Triều Khúc",
		"lines": ["Anh Cường, xe ôm lâu năm ở đầu ngõ, nhắn: “Sáng nay hội anh em đá bóng giao hữu ở sân Thanh Xuân, thiếu một người. Đá xong anh chỉ cho mấy cái ngõ tắt.”"],
		"options": [
			{"t": "Đi đá bóng (mất buổi sáng, biết thêm ngõ tắt).", "fx": {"skip_to": 11 * 60 + 15, "alleys": 3, "energy": -10, "rel": {"cuong": 10}, "history": "Đá bóng với hội xe ôm, được chỉ mấy ngõ tắt."},
				"hang": "bong", "after": ["Anh Cường vẽ cho bạn ba cái ngõ tắt lên tờ lịch cũ.", "“Ngõ này nhỏ nhưng thông, giờ cao điểm cứu mạng đấy.”"]},
			{"t": "Từ chối, đi chạy xe.", "fx": {}, "after": ["“Ừ, thế lúc khác.”"]},
		]})
	evs.append({"id": "d4_truth", "day": 4, "phase": "toi", "at": "end", "req": "liar_asked", "title": "Quán trà đá đầu ngõ",
		"lines": ["%s kéo bạn ra quán trà đá. “Công ty tao phá sản từ tháng trước. Nợ lương hai tháng. Sáng nào tao cũng đi như đi làm, ngồi quán net đến tối.”" % L,
			"“Tao không kể vì biết kể ra là chúng mày góp tiền nhà hộ tao. Tao thà ngồi quán net.”"],
		"options": [
			{"t": "Đưa %s 300 nghìn: “Gửi về cho nhà đi.”" % L, "if": "money>=350000", "fx": {"money": -300000, "reason": "Giúp " + L, "rel": {_liar(): 15}, "flag": ["liar_truth", "liar_helped"], "history": "%s thú nhận đã mất việc. Bạn giúp một ít tiền." % L},
				"hang": "tra", "open": ["%s không nói gì, chỉ gật đầu, rồi gọi thêm hai cốc trà." % L], "after": ["Hai đứa đi bộ về, bóng đổ dài trên mặt ngõ."]},
			{"t": "“Có một ông khách của tao làm giám đốc. Để tao hỏi việc cho.”", "if": "met.hung>=2", "fx": {"rel": {_liar(): 12}, "flag": ["liar_truth", "liar_job"], "history": "Hứa hỏi việc cho %s qua ông Hưng." % L},
				"hang": "tra", "open": ["“Thật à? …Mày đừng hứa nếu không chắc nhé.”"], "after": ["Hai đứa đi bộ về, bóng đổ dài trên mặt ngõ."]},
			{"t": "“Tao không nói với ai đâu.”", "fx": {"rel": {_liar(): 6}, "flag": "liar_truth"}, "hang": "tra", "open": ["“Ừ. Cảm ơn mày.”"], "after": ["Hai đứa đi bộ về, bóng đổ dài trên mặt ngõ."]},
		]})
	# ---------------------------------------------------------------- ngày 5
	evs.append({"id": "d5_video", "day": 5, "phase": "toi", "at": "start", "title": "Em gái gọi video",
		"lines": ["Em gái cầm máy, giơ tờ giấy khen sát màn hình. “Anh ơi anh về chưa? Em để dành pháo que đợi anh!”",
			"Đằng sau, {bo} ho mấy tiếng dài."],
		"options": [
			{"t": "“Anh đang cố mua vé, em đợi anh nhé.”", "if": "!ve_bought", "fx": {"rel": {"me": 2}}, "after": ["“Anh hứa đấy nhé!” Nó ngoéo tay vào màn hình."]},
			{"t": "“Anh có vé rồi. Chiều ba mươi anh về.”", "if": "ve_bought", "fx": {"rel": {"me": 5}}, "after": ["Nó hét lên một tiếng, chạy đi báo cả nhà. Màn hình chỉ còn cái trần nhà."]},
			{"t": "“Năm nay chắc anh không về được.”", "fx": {"rel": {"me": -3}, "flag": "told_not_home"}, "after": ["Nó im lặng, rồi bảo: “Thế anh gọi video lúc giao thừa nhé.”"]},
		]})
	evs.append({"id": "d5_job", "day": 5, "phase": "toi", "at": "end", "req": "liar_job && hung_reunite_try", "title": "Tin nhắn",
		"lines": ["Ông Hưng nhắn: “Chỗ bạn cũ của tôi cần người trông kho, trả lương đúng ngày. Ra Giêng bảo bạn cậu đến gặp họ, nói là người quen của tôi.”"],
		"options": [{"t": "Chuyển tin cho %s." % L, "fx": {"flag": "liar_job_ok", "rel": {_liar(): 10}, "history": "Ông Hưng giới thiệu việc cho %s ra Giêng." % L}, "after": ["%s đọc xong, đứng dậy đi rửa mặt hai lần." % L]}]})
	# ---------------------------------------------------------------- ngày 6
	evs.append({"id": "d6_flowers", "day": 6, "phase": "chieu", "at": "start", "title": "Tin nhắn nhóm “Phòng 204”",
		"lines": ["Đạt: “Chiều nay đi chợ hoa không? Mua cành đào cho phòng. Năm nay phòng mình phải có đào.”"],
		"options": [
			{"t": "Đi chợ hoa cùng hai đứa (mất nửa buổi chiều).", "fx": {"skip_to": 15 * 60 + 15, "rel": {"dat": 8, "son": 8}, "item": "dao", "history": "Ba đứa phòng 204 đi chợ hoa, mua một cành đào nhỏ."},
				"hang": "hoa", "after": ["Sơn ôm cành đào trên xe như ôm em bé. Đi đến đâu người ta tránh đường đến đấy."]},
			{"t": "“Tao chạy nốt, góp tiền thôi.”", "fx": {"money": -30000, "reason": "Góp tiền đào", "item": "dao"}, "after": ["Tối về, trên bàn đã có một cành đào nhỏ cắm trong chai nước mắm rửa sạch."]},
		]})
	evs.append({"id": "d6_room", "day": 6, "phase": "toi", "at": "end", "title": "Đêm 29",
		"lines": ["Khu trọ vãn người. Nhiều phòng đã khóa cửa về quê. Đạt dọn đồ, Sơn lau cành đào bằng giấy ăn."],
		"options": [
			{"t": "Trả hết tiền nhà cho cô chủ.", "if": "rent>0 && money>=rent", "fx": {"rent": true}, "after": ["Cô chủ trọ đếm tiền, rút lại một tờ năm mươi nghìn đưa bạn: “Lì xì sớm.”"]},
			{"t": "Đi ngủ.", "fx": {}},
		]})
	var deep := ContentDeep.events(L, _liar())
	return deep.filter(func(e): return e.has("first")) + evs + deep.filter(func(e): return not e.has("first"))

# ------------------------------------------------------------------ phần kết
static func ending() -> Dictionary:
	var f := func(k): return Game.flag(k)
	var pr: Dictionary = Game.s.promises
	var lines: Array = []
	var scenes: Array = []      # cảnh đổi khi kể tới dòng tương ứng, null là giữ nguyên
	var title := ""
	var kept := 0
	for k in ["qua_bo", "ao_em", "lixi"]:
		if pr.get(k, false):
			kept += 1
	var roommates: int = int(Game.s.rel.get("dat", 0)) + int(Game.s.rel.get("son", 0))
	var sp := ContentDeep.special_ending()
	if sp.is_empty(): sp = ContentWild.ending()
	if not sp.is_empty():
		title = sp.title
		scenes = sp.scenes
		lines = sp.lines
	elif pr.get("ve", false):
		title = "Về nhà, thêm một người" if Game.flag("bring_son") else "Về nhà"
		var home: String = Story.home_name()
		var on_road := Hometowns.eve_on_road(home)
		lines.append("Chuyến xe khách cuối cùng về %s rời bến %s lúc bốn giờ chiều. Bạn ngủ gục vào cửa kính, mũ bảo hiểm ôm trong lòng." % [home, Hometowns.station(home)])
		scenes = [["xe_khach", {}]] + ([null] if on_road else []) + [["que", {"who": "ve"}]]
		if on_road:
			lines.append("Giao thừa, xe còn trên đường. Bác tài tấp vào trạm nghỉ, bật ti vi. Cả xe toàn người lạ đứng đếm ngược, rồi chia nhau gói hạt dưa.")
		lines.append(Hometowns.arrival(home) + ", đầu ngõ nhà mình. Em gái chạy ra trước, rồi {me}, rồi {bo} khoác cái " + ("áo sơ mi" if Hometowns.region(home) == 2 else "áo bông") + " cũ.")
		if kept == 3:
			lines.append("Thuốc cho {bo}, áo cho em, phong bao đỏ cho cả nhà. Lời hứa nào cũng giữ được.")
		elif kept > 0:
			lines.append("Bạn không mua được đủ quà như đã hứa. {Me} bảo: “Con về là quà rồi.”")
		else:
			lines.append("Bạn về tay không. {Me} nắm tay bạn rất chặt, không hỏi gì.")
		if Game.flag("mom_truth"):
			lines.append(("Bữa cơm đầu năm" if on_road else "Giao thừa") + ", {bo} rót cho bạn chén rượu đầu tiên: “Xe ôm cũng là nghề. {Bo} chạy xe thồ mười năm đấy thôi.”")
		elif Game.flag("mom_lie"):
			lines.append("{Me} hỏi chuyện xưởng may. Bạn nói dối thêm một lần nữa, rồi tự hứa là lần cuối.")
	elif roommates >= 45 or Game.s.items.has("dao") or Game.flag("o_lai_son"):
		title = "Giao thừa ở phòng 204"
		scenes = [["phong", {"act": "tet", "dao": true}]]
		lines.append("Bạn không về quê. Ba đứa ngồi quanh cành đào nhỏ, nồi bánh chưng nấu bằng bếp ga mini mất mười tiếng.")
		lines.append("Đến giao thừa, cả ba cùng gọi video về ba nhà, ba cái màn hình dựng vào cái ấm siêu tốc.")
		if Game.flag("anh_cho_hoa"):
			lines.append("Tấm ảnh ba đứa ở chợ hoa dán trên tường, tấm duy nhất Sơn mở mắt.")
		if Game.flag("told_not_home"):
			lines.append("Em gái giơ que pháo bông lên màn hình, châm, rồi để nó cháy hết trong im lặng cho bạn xem.")
	else:
		title = "Giao thừa trên đường"
		scenes = [["phao_hoa", {}]]
		lines.append("Bạn không về được. Đêm ba mươi, bạn vẫn bật app. Phố vắng, khách toàn người đi xem pháo hoa.")
		lines.append("Mười hai giờ, bạn dừng xe trên một con phố gần Hồ Gươm. Pháo hoa nổ, ai cũng ngẩng lên. Bạn gọi video về nhà, nói to hơn tiếng pháo.")
	if sp.is_empty() and title != "Giao thừa trên đường":
		for x in ContentDeep.MORE + ContentWild.MORE:
			if (x[1] == null or x[1] == pr.get("ve", false)) and Game.flag(x[0]):
				lines.append(x[2])
	if Game.s.rent_debt > 0:
		var chu: String = "Ra Giêng trả cũng được, ăn Tết đi đã." if int(Game.s.rel.get("chu", 10)) >= 0 else "Mùng sáu cô lên thu. Cô không muốn phải nhắc nữa đâu."
		lines.append("Bạn còn nợ chủ trọ %s. Cô nhắn: “%s”" % [Game.fmt_money(Game.s.rent_debt), chu])
	else:
		lines.append("Tiền nhà đã trả đủ.")
	if Game.s.money < 0:
		lines.append("Ví của bạn âm %s. Năm mới bắt đầu bằng một khoản nợ." % Game.fmt_money(-Game.s.money))
	lines.append(ContentDeep.trade_line())
	# ------------------------- những người bạn đã chở
	var epi: Array = []
	if f.call("hung_happy"):
		epi.append("Ông Hưng và con trai mở thêm một quán phở thứ hai ra Giêng. Ông ký giấy tờ thuê nhà, lần này ký nhanh hơn đọc.")
	elif f.call("hung_reunite_try"):
		epi.append("Ông Hưng bước vào quán phở. Bạn không biết chuyện gì xảy ra sau đó, nhưng đêm giao thừa ông gửi cho bạn một tin: “Cảm ơn.”")
	elif f.call("hung_busstop"):
		epi.append("Có những tối bạn vẫn thấy ông Hưng ngồi ở bến xe buýt, cầm cái điện thoại cũ.")
	elif Game.s.encounters.get("hung", 0) > 0:
		epi.append("Ông Hưng vẫn đặt xe lúc tối muộn, vẫn chấm sao mà không viết gì. Có những chuyện ông chưa kể, và bạn chưa hỏi.")
	if f.call("linh_free"):
		epi.append("Linh về Cao Bằng, kể hết với mẹ. Ra Giêng cô đi học lại lớp kế toán buổi tối.")
	elif f.call("linh_fled"):
		epi.append("Linh về quê. Số …6868 vẫn nhắn tin cho cô mỗi tuần. Bạn không biết cô có trả lời không.")
	elif Game.s.encounters.get("linh", 0) > 0 and not f.call("linh_told"):
		epi.append("Bạn không gặp lại Linh. Quán lẩu nói cô đã nghỉ.")
	if f.call("lua_reunion"):
		epi.append("Năm nay nồi canh cua rau đay ở bãi giữa sông có người ăn. Anh Việt ở lại đến rằm tháng Giêng.")
	elif f.call("lua_met"):
		epi.append("Bà Lựu vẫn nấu canh cua để phần con. Đâu đó trong thành phố, một người đàn ông từ Đức về đang đi hỏi từng chợ.")
	if f.call("hanh_safe"):
		epi.append("Chị Hạnh và bé gái ở nhà tạm lánh qua Tết. Bé vẽ tặng bạn một cái xe máy màu đỏ, có ba người ngồi.")
	elif Game.s.encounters.get("hanh", 0) >= 3:
		epi.append("Chị Hạnh và con về nhà ngoại. Chị lưu số của bạn với tên “Em xe ôm tốt bụng”.")
	elif Game.s.encounters.get("hanh", 0) > 0:
		epi.append("Bạn không biết chị Hạnh giờ ra sao. Có lần bạn chạy qua ngõ ấy, cửa nhà đóng.")
	if f.call("t_reported"):
		epi.append("Đường dây cho vay của “T.” bị triệt phá ngay trước giao thừa. Mười chín người được xóa nợ.")
	if f.call("khoa_home"):
		epi.append("Khoa về Thái Bình với mẹ. Cô Mai gửi cho bạn một con gà luộc qua xe khách, kèm tờ giấy: “Cảm ơn cháu.”")
	elif f.call("mai_met") and not f.call("khoa_self"):
		epi.append("Cô Mai về quê một mình. Bánh chưng để ở phòng trọ của Khoa vẫn chưa ai bóc.")
	if Game.s.roles.get("t_link", "") == "son" and f.call("son_t_known"):
		if f.call("t_reported"):
			epi.append("Sơn được gọi lên làm chứng rồi cho về. Lần đầu tiên sau nửa năm, nó ngủ một mạch đến trưa.")
		else:
			epi.append("Sơn vẫn đi thu tiền cho T. Có hôm nó về, ngồi im cả tối.")
	if f.call("thang_reveal"):
		if f.call("thang_reported"):
			epi.append("Ông Thắng vẫn gọi bạn chở hàng cho mái ấm. Ông bảo: “Lần sau nghi thì hỏi tôi trước, đừng hỏi app.”")
		else:
			epi.append("Tết nào ông Thắng cũng gọi bạn chở quà đến mái ấm Hướng Dương. Bọn trẻ gọi bạn là “chú xe ôm của ông”.")
	if f.call("bao_sold"):
		epi.append("Kênh “Bảo Bánh Chưng” lên được ba nghìn người theo dõi. Video được xem nhiều nhất là con dê bay.")
	elif Game.s.encounters.get("bao", 0) > 0:
		epi.append("Anh Bảo vẫn livestream mỗi tối. Hôm nào có mười người xem, anh lại hét lên “kỷ lục mới”.")
	if f.call("tamnga_done"):
		epi.append("Bé Ôm khỏe mạnh. Ảnh đầy tháng của bé có một góc chụp cái xe máy của bạn.")
	if f.call("bo_kham"):
		epi.append("{Bo} uống thuốc được hai tuần thì đỡ ho. {Me} kể với cả họ là nhờ con trai giục.")
	if int(Game.s.get("son_woken", 0)) >= 5 and _liar() != "son":
		epi.append("Sơn không trễ ca buổi nào nữa. Kho hàng giữ nó lại làm chính thức. Trong máy nó, bạn được lưu tên là “Báo thức”.")
	elif f.call("son_cat_ca") and _liar() != "son":
		epi.append("Sơn mất việc giáp Tết vì đi trễ. Ra Giêng nó xin chỗ mới, lần này đặt liền bốn cái báo thức.")
	var L := _liar_name()
	if f.call("liar_job_ok"):
		epi.append("%s đi làm ở cái kho ông Hưng giới thiệu từ mùng 8. Lần này đi làm thật, về giày dính đầy bụi." % L)
	elif f.call("liar_helped"):
		epi.append("%s gửi tiền về nhà, rồi gọi điện nói thật với bố mẹ. Không ai mắng cả." % L)
	elif f.call("liar_truth"):
		epi.append("%s vẫn đi tìm việc. Ít nhất trong phòng 204 không còn ai phải giả vờ." % L)
	for x in ContentDeep.EPI + ContentMore.EPI + ContentLink.EPI + ContentWild.EPI:
		if Story.cond(x[0]):
			epi.append(x[1])
	var summary := "Bảy ngày: %d cuốc, kiếm %s, giúp %d người, %d khách quen, sao trung bình %.2f." % [
		Game.s.rides, Game.fmt_money(Game.s.earned_total), Game.s.helped, Game.s.regulars.size(), Game.stars()]
	return {"title": title, "scenes": scenes, "lines": Story.fill_list(lines), "epilogue": Story.fill_list(epi), "summary": summary}
