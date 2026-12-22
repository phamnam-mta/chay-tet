class_name Chats
extends RefCounted
## Nhắn tin qua lại với mẹ, chủ trọ, Đạt, Sơn. Mỗi câu trả lời có hậu quả: tình cảm, tiền nhà, chuyện sau này.
##
## Game.s.chat[khóa] = {"topic": chuyện đang chờ trả lời, "since": ngày, "talk": ngày gần nhất đã chuyện trò}

const NAMES := {"son": "Sơn", "dat": "Đạt", "chu": "Chủ trọ"}

static func who(key: String) -> String:
	return Game.s.mom.capitalize() if key == "me" else NAMES.get(key, "")

static func key(name: String) -> String:
	for k in ["me", "son", "dat", "chu"]:
		if who(k) == name:
			return k
	return ""

static func state(k: String) -> Dictionary:
	if not Game.s.has("chat"):
		Game.s.chat = {}
	if not Game.s.chat.has(k):
		Game.s.chat[k] = {"topic": "", "since": 0, "talk": -1}
	return Game.s.chat[k]

static func topic(k: String, id: String) -> void:
	state(k).merge({"topic": id, "since": Game.s.day}, true)

static func bond(k: String) -> String:
	var v: int = int(Game.s.rel.get(k, 0))
	if k == "chu":
		return "Quý bạn" if v >= 20 else ("Bình thường" if v >= 0 else "Khó chịu với bạn")
	return "Rất thân" if v >= 35 else ("Thân" if v >= 15 else ("Bình thường" if v >= 0 else "Đang giận bạn"))

## Các câu trả lời lúc này: [{t: câu mình nhắn, a: câu họ đáp, fx}]
static func options(k: String) -> Array:
	var st := state(k)
	var out: Array = []
	var tp: String = st.topic
	match k:
		"me":
			if tp.begins_with("me"):
				var d := int(tp.trim_prefix("me"))
				for i in 2:
					var r: Array = HomeLife.REPLIES[d][i]
					out.append({"t": r[0], "a": r[1], "fx": {"rel": 2}})
				if d == 3:
					out[1].fx.flag = "giuc_kham"
			elif tp == "lo":
				out.append({"t": "Con xin lỗi {me}, hôm qua con chạy muộn quá.", "a": "Ừ, {me} chỉ sợ con làm sao thôi.", "fx": {"rel": 3}})
			elif tp == "kham":
				out.append({"t": "Thế là tốt rồi {me}. {Bo} nhớ uống thuốc đều.", "a": "{Me} canh rồi, không trốn được đâu.", "fx": {"rel": 2}})
			elif int(st.talk) < Game.s.day:
				out.append({"t": "{Me} ăn cơm chưa ạ?", "a": "{Me} ăn rồi. Con lo ăn phần con đi, cứ hỏi {me}.", "fx": {"rel": 1}})
		"son":
			if tp == "kip":
				out.append({"t": "Về mua cho tao cốc trà đá là được.", "a": "Hai cốc luôn. Hôm nay tao giàu.", "fx": {"rel": 1}})
				out.append({"t": "Mai tao gọi tiếp.", "a": "Gọi nhẹ tay thôi, tim tao yếu.", "fx": {"rel": 2}})
			elif tp == "tre":
				out.append({"t": "Lỗi tao. Mai tao gọi mày dậy.", "a": "Nhớ đấy. Không dậy thì lôi chân.", "fx": {"rel": 2}})
				out.append({"t": "Tự đặt báo thức đi ông.", "a": "Đặt rồi. Tao tắt trong mơ.", "fx": {}})
			elif tp == "ganh":
				out.append({"t": "Ừ, tao gánh cho. Ra Giêng tính.", "a": "Tao nhớ. Thật đấy.", "fx": {"rel": 5}})
				out.append({"t": "Tao cũng đang nợ ngập đầu đây.", "a": "Tao biết. Tao xin lỗi.", "fx": {"rel": -3}})
			elif int(st.talk) < Game.s.day:
				out.append({"t": "Đang ở đâu đấy?", "a": "Ngoài đường chứ đâu. Mày tưởng tao đi Đà Lạt à?", "fx": {"rel": 1}})
		"dat":
			if tp == "com":
				out.append({"t": "Tao mua thêm vỉ trứng về nhé.", "a": "Có trứng là ấm rồi. Mì để tao nấu.", "fx": {"rel": 3, "money": -15000, "why": "Vỉ trứng cho phòng"}})
				out.append({"t": "Tao chạy tối, mày nấu giúp nhé.", "a": "Ừ, tao nấu mì. Đừng về muộn quá.", "fx": {"rel": 1}})
			elif tp == "bangdinh":
				out.append({"t": "Ừ, để tao mua cho.", "a": "Cảm ơn mày. Tao gói quà cho mẹ tao.", "fx": {"rel": 4, "money": -12000, "why": "Cuộn băng dính cho Đạt"}})
				out.append({"t": "Tao kẹt khách, mày tự mua nhé.", "a": "Ừ, không sao.", "fx": {}})
			elif tp == "tet":
				out.append({"t": "Tao cố về. Còn mày?", "a": "Tao chưa biết. Mày về thì nhớ khóa ga.", "fx": {"rel": 1}})
				out.append({"t": "Chắc tao ở lại. Có gì ăn Tết với mày.", "a": "Thế tao mua thêm cân gạo nếp.", "fx": {"rel": 4}})
			elif int(st.talk) < Game.s.day:
				out.append({"t": "Tối mày về sớm không?", "a": "Chắc như mọi hôm. Về thì đừng chốt cửa trong nhé.", "fx": {"rel": 1}})
		"chu":
			var debt: int = Game.s.rent_debt
			if debt > 0:
				var pay := mini(200000, debt)
				if Game.s.money >= pay:
					out.append({"t": "Cháu gửi cô %s ạ." % Game.fmt_money(pay), "a": "Cô nhận được rồi. Cháu giữ lời thế là cô yên tâm.", "fx": {"pay": pay, "rel": 5}})
				if debt > pay and Game.s.money >= debt:
					out.append({"t": "Cháu trả nốt %s cô nhé." % Game.fmt_money(debt), "a": "Đủ rồi nhé cháu. Tối cô treo cho hai cái bánh chưng ở cửa phòng.", "fx": {"pay": debt, "rel": 12}})
				if not Game.s.has("rent_promise") and Game.s.day < 5:
					out.append({"t": "Cô cho cháu khất tới hết 28 được không ạ?", "a": "Ừ, 28 nhé. Hẹn rồi thì đừng để cô phải nhắc.", "fx": {"rel": 3, "promise": 5}})
				elif tp != "":
					out.append({"t": "Cháu nhớ rồi cô ạ.", "a": "Ừ. Nhớ thôi chưa đủ đâu đấy.", "fx": {}})
			elif tp != "" or int(st.talk) < Game.s.day:
				out.append({"t": "Cháu gửi đủ tiền nhà rồi cô nhé.", "a": "Cô thấy rồi. Tết này có về quê không cháu?", "fx": {"rel": 1}})
	return out

## Đáp khi người chơi tự gõ mà không có AI.
const FREE := {
	"me": [["về|vé|tết", "Con về được là {me} mừng rồi. Đường xa, đi cẩn thận."], ["tiền|gửi", "Tiền con cứ giữ mà tiêu. Ở nhà có rau có gạo."], ["ăn|cơm|đói", "Ăn uống cho tử tế vào, đừng mì tôm suốt."], ["nhớ|thương|yêu", "Cha bố anh. {Me} cũng nhớ."], ["", "Ừ. Con đi đường cẩn thận nhé."], ["", "{Me} biết rồi. Rảnh thì gọi về cho em nó gặp."], ["", "Thôi con làm đi, tối nhắn {me}."]],
	"son": [["tiền|vay|nợ", "Nhắc gì cũng được, đừng nhắc tiền."], ["dậy|ngủ|trễ", "Tao đã dậy đâu mà mày bảo tao trễ."], ["ăn|cơm|nhậu", "Có ăn là có tao."], ["", "Haha. Tối về kể nốt."], ["", "Mày rảnh thế. Tao đang leo năm tầng đây."], ["", "Ok ông."]],
	"dat": [["tiền|vay|nợ", "Tiền nong để tối về nói."], ["ăn|cơm|nấu", "Trong tủ còn trứng đấy."], ["làm|việc|công trường", "Ừ, vẫn thế thôi."], ["", "Ừ."], ["", "Tao đang dở tay, tối nói nhé."], ["", "Biết rồi. Chạy cẩn thận."]],
	"chu": [["tiền|trả|nhà|khất", "Tiền nhà thì cháu cứ chuyển vào ví cho cô là nhanh nhất."], ["nước|điện|hỏng", "Để mai cô gọi thợ. Giáp Tết thợ nó cũng nghỉ hết rồi."], ["", "Ừ, cô biết rồi."], ["", "Có gì xuống nhà nói với cô."]],
}

static func free_reply(k: String, text: String) -> String:
	var pool: Array = []
	for r in FREE[k]:
		if r[0] == "":
			pool.append(r[1])
		elif Filters.has_any(text, Array(r[0].split("|")).map(func(w): return " " + w + " ")):
			return Story.fill(r[1])
	return Story.fill(pool[(text.length() + int(Game.s.clock)) % pool.size()])

## ---------------------------------------------------------------- mỗi sáng
static func daily() -> Array:
	## Hậu quả của hôm qua và tin mới hôm nay: [[khóa, chủ đề, lời]]
	var d: int = Game.s.day
	var out: Array = []
	for k in ["me", "chu", "dat"]:
		var st := state(k)
		if st.topic != "" and int(st.since) < d:
			if k == "me":
				Game.add_rel("me", -2)
			elif k == "chu" and Game.s.rent_debt > 0:
				Game.add_rel("chu", -6)
	var mom_waiting: bool = state("me").topic != "" and int(state("me").since) < d
	if mom_waiting and not d in [5, 7]:
		out.append(["me", "lo", "Hôm qua {me} nhắn mà không thấy con trả lời. Con bận hay con ốm?"])
	elif d == 5 and Game.flag("giuc_kham"):
		out.append(["me", "kham", "{Bo} con đi khám rồi. Bác sĩ bảo viêm phế quản, uống thuốc hai tuần là đỡ. Con giục mới chịu đi đấy."])
		Game.set_flag("bo_kham")
	elif d == 0:
		out.append(["me", "me0", "Con ơi, Tết này con về được không? Em nó hỏi mãi. {Bo} con dạo này ho nhiều."])
	else:
		out.append(["me", "me%d" % d, Week.MOM_MSGS[d]])
	var debt: int = Game.s.rent_debt
	if d == 0:
		out.append(["chu", "nha", "Phòng 204 còn thiếu %s tiền nhà tháng này nhé, trước 30 Tết gửi cô." % Game.fmt_money(debt)])
	elif debt > 0:
		if d > 5 and Game.s.has("rent_promise") and not Game.flag("cat_nuoc"):
			Game.add_rel("chu", -15)
			Game.set_flag("cat_nuoc")
			out.append(["chu", "nha", "Cháu hẹn hết 28 mà cô vẫn chưa thấy tiền. Cô tạm tắt bình nóng lạnh phòng 204 nhé."])
		elif state("chu").topic != "" and int(state("chu").since) < d:
			out.append(["chu", "nha", "Cô nhắn mà chưa thấy cháu trả lời. Còn %s đấy, có khó khăn gì thì nói với cô." % Game.fmt_money(debt)])
		elif d == 4:
			out.append(["chu", "nha", "Phòng 204 còn %s. Cháu gửi dần cũng được, đừng để dồn." % Game.fmt_money(debt)])
	if d in [0, 2, 5]:
		out.append(["dat", {0: "com", 2: "bangdinh", 5: "tet"}[d], {0: "Tối nay ai nấu cơm? Tao về muộn.", 2: "Chạy qua chợ thì mua hộ tao cuộn băng dính nhé. Tao gói ít đồ.", 5: "Tết này mày về quê hay ở lại? Tao tính xem mua bao nhiêu gạo."}[d]])
	return out

## Sơn nhắn trong ngày, tùy sáng nay bạn có gọi nó dậy không: [chủ đề, lời, fx]
static func son_text(woke: bool) -> Array:
	var liar: bool = Game.s.roles.get("liar", "dat") == "son"
	var s: Dictionary = Game.s
	if woke:
		s.son_woken = int(s.get("son_woken", 0)) + 1
		match int(s.son_woken):
			1: return ["kip", "Kịp ca rồi nhé. Trễ lần nữa là mất toi 50 nghìn.", {"rel": 2}]
			2: return ["kip", "Đi làm rồi nhé. Hôm nay đông đơn lắm, không nghe máy được đâu." if liar else "Quản lý khen tao đi sớm. Tao bảo tại cái báo thức phòng tao biết chửi.", {"rel": 2}]
			3:
				if liar:
					return ["kip", "Sáng nào mày cũng gọi tao. Có chuyện này tao chưa kể được. Để hôm nào.", {"rel": 4, "flag": "liar_asked"}]
				return ["kip", "Ba hôm không trễ, được thưởng chuyên cần. Tao góp thêm 100 nghìn tiền nhà, trừ vào phần mày nhé.", {"rel": 3, "rent": -100000}]
		return ["kip", "Dậy rồi, đi rồi, cảm ơn mẹ trẻ.", {"rel": 1}]
	s.son_late = int(s.get("son_late", 0)) + 1
	match int(s.son_late):
		1: return ["tre", "Sao không gọi tao? Trễ ca, bị trừ 50 nghìn rồi.", {"rel": -2}]
		2: return ["tre", "Tao ngủ tới trưa. Thôi kệ, hôm nay chắc cũng ít đơn." if liar else "Lại trễ. Quản lý bảo lần nữa là cắt ca.", {"rel": -2}]
		3: return ["ganh", ("Tháng này tao kẹt quá. " if liar else "Tao bị cắt ca rồi. ") + "Tiền nhà tao góp thiếu 100 nghìn, mày gánh hộ nhé.", {"rel": -1, "rent": 100000, "flag": "son_cat_ca"}]
	return ["tre", "Mười giờ mới dậy. Đời còn gì.", {"rel": -1}]
