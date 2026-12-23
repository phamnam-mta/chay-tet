#== Acting
class_name Acting
extends RefCounted
const OTHERS := [["bà bán xôi", "pho_nu", "Bà bán xôi"], ["Khách nghe xong", "pho_nu", "Khách qua điện thoại"], ["Một bác", "pho_gia", "Bác khách trên xe"], ["nh chồng", "pho_nam", "Anh chồng"],
	["Khách ngồi sau", "pho_tre", "Khách ngồi sau"], ["Khách của bạn", "pho_tre", "Khách ngồi sau"], ["Bà hàng nước", "pho_gia_nu", "Bà hàng nước"]]
const WRITTEN := ["Dòng ghi", "đặt tên là", "Tên nhóm là", "trả lời sau"]
const MOVES := [["cười", "laugh"], ["vỗ đùi", "clap"], ["reo", "clap"], ["vẫy", "wave"], ["gọi với", "wave"], ["nói với", "wave"], ["phẩy tay", "wave"], ["cúi", "bow"], ["gọi cho", "phone"], ["điện thoại", "phone"],
	["chụp ảnh", "phone"], ["viết", "write"], ["ghi", "write"], ["dúi", "reach"], ["đưa", "reach"], ["bẻ", "reach"], ["rút", "reach"], ["cầm", "reach"], ["nhét", "reach"], ["dán", "cook"], ["buộc", "cook"], ["chằng", "cook"], ["nhặt", "cook"],
	["gãi đầu", "stretch"], ["bật dậy", "stretch"], ["thở", "stretch"], ["xoay cổ chân", "stretch"], ["chạy", "run"], ["đi mất", "walk"]]
const CUES := [["hắt xì", "sneeze"], ["reo", "ring"], ["tiếng chuông", "ring"], ["rung liên tục", "buzz"], ["rung không ngừng", "buzz"], ["cầm máy", "phone"], ["màn hình", "phone"], ["điện thoại", "phone"], ["vai cậu rung", "cry"],
	["sưng", "cry"], ["rên", "cry"], ["cười", "laugh"], ["hát", "sing"], ["quay mặt", "away"], ["im bặt", "away"], ["im lặng", "away"], ["Im lặng", "away"], ["không nói gì", "away"], ["gật", "nod"]]
static func segments(text: String) -> Array:
	for w in WRITTEN:
		if w in text: return [{"q": false, "t": text}]
	var out: Array = []
	for part in text.split("“"):
		var two := part.split("”")
		if two.size() == 1:
			if part.strip_edges() != "": out.append({"q": false, "t": part.strip_edges()})
			continue
		out.append({"q": true, "t": two[0]})
		if two[1].strip_edges() != "": out.append({"q": false, "t": two[1].strip_edges()})
	return out
static func speaker(before: String, voice: String, name: String) -> Array:
	for o in OTHERS:
		if o[0] in before: return [o[1], o[2]]
	return [voice, name]
static func quotes(texts: Array, voice: String) -> Array:
	var out: Array = []
	for t in texts:
		var before := ""
		var said := 0
		for s in segments(t):
			if s.q:
				said += 1
				out.append([_mine(t, said, voice, before)[0], s.t])
			else: before = s.t
	return out
static func _mine(text: String, nth: int, voice: String, before: String) -> Array:
	if nth == 2 and "” “" in text: return ["", "Bạn"]
	return speaker(before, voice, "")
static func pick(list: Array, text: String) -> String:
	for x in list:
		if x[0] in text: return x[1]
	return ""
static func perform(ui: RoomUI, actor: StageActor, texts: Array, voice: String, name: String) -> void:
	for t in texts:
		var before := ""
		var said := 0
		var seg := segments(t)
		for i in seg.size():
			if not ui.is_inside_tree(): return
			var s: Dictionary = seg[i]
			var live := actor != null and is_instance_valid(actor)
			if not s.q:
				before = s.t
				var mv := pick(MOVES, s.t)
				if live and mv != "": actor.play(mv)
				var quick: bool = i + 1 < seg.size() and seg[i + 1].q
				if live and mv != "" and quick and s.t.length() < 48:
					await ui.wait(1.0)      # nhìn là hiểu, khỏi cần chữ
				else:
					await ui.note(s.t.trim_suffix(":"), quick)
				continue
			said += 1
			var w := _mine(t, said, voice, before)
			var own: bool = w[1] == ""
			if live and own and pick(MOVES, before) in ["", "walk", "run", "bow"]: actor.play("talk")
			if w[0] == "":
				ui.show_line(s.t, w[1])
				await ui.wait(1.2 + s.t.length() * 0.05)
			else:
				await ui.say(s.t, w[0], name if own else w[1])
			if live: actor.play(actor.get_meta("base", "idle"))
#== Chats
class_name Chats
extends RefCounted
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
			elif tp != "":
				out.append({"t": "Cháu gửi đủ tiền nhà rồi cô nhé.", "a": "Cô thấy rồi. Tết này có về quê không cháu?", "fx": {"rel": 1}})
	out.append_array(small_talk(k, 2 if not st.get("suggest", []).is_empty() else 2 - out.size()))
	return out
const TALK := {
	"me": [["{Me} ăn cơm chưa ạ?", "{Me} ăn rồi. Con lo ăn phần con đi, cứ hỏi {me}."], ["{Bo} đỡ ho chưa {me}?", "Đêm còn ho mấy tiếng. {Me} vẫn canh đây, con đừng lo."],
		["Em nó học hành thế nào {me}?", "Được giấy khen đấy. Nó cất kỹ lắm, đòi đợi anh về mới cho xem."], ["Ở nhà có lạnh không {me}?", "Cũng thường thôi. Con ở ngoài ấy nhớ quấn cái khăn {me} gửi vào."],
		["Nhà mình gói bánh chưa ạ?", "Lá rửa xong rồi. Năm nay {me} gói ít thôi, nhà ít người."], ["Tự nhiên con nhớ nhà quá.", "Nhớ thì cố về. Muộn mấy {me} cũng để cửa."],
		["{Me} đừng làm nhiều quá nhé.", "Nhà quê không làm thì ngồi chơi à. Con lo thân con đi."], ["Tết này {me} thích gì con mua?", "Con về là được. Mua bán gì tốn tiền."]],
	"son": [["Đang ở đâu đấy?", "Ngoài đường chứ đâu. Mày tưởng tao đi Đà Lạt à?"], ["Hôm nay chạy được không?", "Được mỗi cái mệt."],
		["Trưa ăn gì chưa?", "Ăn cái bánh mì với ba cái còi xe buýt."], ["Mày với người yêu sao rồi?", "Vẫn yêu. Nó yêu tao qua màn hình, tao yêu nó qua 4G."],
		["Tối có về ăn mì không?", "Có. Phần tao cái trứng, nhớ đấy."], ["Đường Nguyễn Trãi tắc không?", "Không tắc. Nó chỉ đứng yên thôi."],
		["Tết mày về quê không?", "Về chứ. Còn tiền xe thì để tao nghĩ."], ["Kể chuyện cười đi.", "Lương tao."]],
	"dat": [["Tối mày về sớm không?", "Chắc như mọi hôm. Về thì đừng chốt cửa trong nhé."], ["Mày ăn gì chưa?", "Rồi. Cơm hộp. Mày ăn đi."],
		["Hôm nay mệt không?", "Bình thường. Đau lưng tí."], ["Thằng Sơn lại quên khóa cửa.", "Ừ. Tao khóa rồi."],
		["Mẹ mày khỏe không?", "Khỏe. Hỏi mày suốt."], ["Phòng hết gas chưa?", "Còn. Lắc nghe vẫn ọc ọc."],
		["Tối mua gì về không?", "Mua ít hành. Mì không hành buồn lắm."], ["Ra Giêng mày tính gì?", "Chưa tính. Tính cũng chẳng trúng."]],
	"chu": [["Cô ơi, Tết này xóm mình còn ai ở lại không?", "Còn dăm phòng. Ai ở lại mùng một lên cô ăn cơm."], ["Tối cháu về muộn, cô đừng khóa cổng nhé.", "Mười một rưỡi cô khóa. Muộn hơn thì gọi con Vện, nó thức."],
		["Nhà cô gói bánh chưng chưa ạ?", "Tối 28 cô luộc. Đi qua thấy khói thì vào trông hộ cô nồi bánh."], ["Bóng đèn cầu thang hỏng rồi cô ạ.", "Để cô thay. Đi lên cứ bám tay vịn vào."]],
}
static func small_talk(k: String, n: int) -> Array:
	var st := state(k)
	var out: Array = []
	if not st.get("suggest", []).is_empty():       # AI vừa gợi ý cách đáp tiếp
		for t in st.suggest.slice(0, n):
			out.append({"t": t, "ai": true, "fx": {}})
		return out
	if int(st.get("chat_day", -1)) == Game.s.day and int(st.get("chat_n", 0)) >= 3:
		return out                                    # hôm nay chuyện phiếm thế là đủ
	for i in TALK[k].size():
		if out.size() < n and not st.get("told", []).any(func(x): return int(x) == i):
			out.append({"t": TALK[k][i][0], "a": TALK[k][i][1], "talk": i, "fx": {"rel": 1} if int(st.talk) < Game.s.day else {}})
	return out
static func mark_talk(k: String, o: Dictionary) -> void:
	var st := state(k)
	st.suggest = []
	if o.has("talk"):
		st.told = st.get("told", []) + [o.talk]
		if int(st.get("chat_day", -1)) != Game.s.day:
			st.chat_day = Game.s.day
			st.chat_n = 0
		st.chat_n = int(st.chat_n) + 1
static func facts(k: String) -> Array:
	var s: Dictionary = Game.s
	var out: Array = ["Hôm nay %s, còn %d ngày nữa là 30 Tết." % [Game.day_label(), 7 - int(s.day)]]
	if WildDirector.level() >= 1: out.append("Trên mạng đang có clip người lái tông xe, biệt danh “%s”." % WildDirector.nick())
	match k:
		"me":
			out.append("Quê ở %s." % s.home)
			out.append("Mẹ đã biết con chạy xe ôm." if Game.flag("mom_truth") else "Mẹ vẫn tưởng con làm ở xưởng may, chưa biết con chạy xe ôm.")
			out.append("Bố vừa đi khám, viêm phế quản nhẹ, đang uống thuốc." if Game.flag("bo_kham") else "Bố ho lâu ngày mà chưa chịu đi khám.")
			if Game.flag("bo_biet"): out.append("Bố con vừa gọi video, bố biết con chạy xe ôm từ lâu và không trách.")
			if Game.flag("bring_son"): out.append("Con sẽ đưa Sơn, bạn cùng phòng, về quê ăn Tết cùng.")
			if s.promises.get("ve", false): out.append("Con đã mua vé xe về quê.")
			elif Game.flag("told_not_home"): out.append("Con đã báo chắc năm nay không về được.")
		"chu":
			out.append("Phòng 204 còn nợ %s tiền nhà." % Game.fmt_money(s.rent_debt) if s.rent_debt > 0 else "Phòng 204 đã trả đủ tiền nhà.")
			if s.has("rent_promise"): out.append("Người lái đã hẹn trả tiền nhà trước hết 28 Tết.")
			if Game.flag("cat_nuoc"): out.append("Cô đang tắt bình nóng lạnh phòng 204 vì quá hẹn.")
		_:
			out.append("Ba đứa ở chung phòng 204, 12 mét vuông, ba cái đệm.")
			if Game.flag("went_tatnien"): out.append("Ba đứa đã đi ăn lẩu dê tất niên cùng nhau hôm 25.")
			if Game.flag("medat_met"): out.append("Mẹ Đạt vừa lên Hà Nội khám mắt, người lái đã đi đón bà.")
			if Game.flag("luong_ve"): out.append("Khoản lương bị nợ của bạn cùng phòng vừa được trả, nhờ hồ sơ của ông Hưng.")
			if Game.flag("son_dated"): out.append("Sơn vừa gặp Thảo, phụ xe buýt tuyến 32, lần đầu ở Hồ Gươm. Nó nói về cá voi, " + ("nói bừa mà Thảo cười suốt." if Game.flag("son_noi_bua") else "đọc theo bài viết trong lòng bàn tay, bị Thảo đọc được."))
			if Game.flag("bring_son"): out.append("Sơn sẽ về quê người lái ăn Tết.")
			if "dao" in s.items: out.append("Phòng vừa có một cành đào nhỏ cắm trong chai nước mắm.")
			if k == "son":
				if int(s.get("son_woken", 0)) > 0: out.append("Người lái đã gọi Sơn dậy đi làm %d buổi sáng." % int(s.son_woken))
				if int(s.get("son_late", 0)) > 0: out.append("Sơn đã ngủ quên trễ ca %d lần." % int(s.son_late))
				if Game.flag("lent_son"): out.append("Sơn đang nợ người lái 200 nghìn, hẹn mùng 2 trả.")
	return out
const FREE := {
	"me": [["về|vé|tết", "Con về được là {me} mừng rồi. Đường xa, đi cẩn thận."], ["tiền|gửi", "Tiền con cứ giữ mà tiêu. Ở nhà có rau có gạo."], ["ăn|cơm|đói", "Ăn uống cho tử tế vào, đừng mì tôm suốt."], ["nhớ|thương|yêu", "Cha bố anh. {Me} cũng nhớ."], ["", "Ừ. Con đi đường cẩn thận nhé."], ["", "{Me} biết rồi. Rảnh thì gọi về cho em nó gặp."], ["", "Thôi con làm đi, tối nhắn {me}."], ["", "Thế à. {Me} kể cho {bo} nghe nhé."], ["", "Ừ, nghe con nói thế {me} yên tâm."]],
	"son": [["tiền|vay|nợ", "Nhắc gì cũng được, đừng nhắc tiền."], ["dậy|ngủ|trễ", "Tao đã dậy đâu mà mày bảo tao trễ."], ["ăn|cơm|nhậu", "Có ăn là có tao."], ["", "Haha. Tối về kể nốt."], ["", "Mày rảnh thế. Tao đang leo năm tầng đây."], ["", "Ok ông."], ["", "Nghe cũng xuôi tai đấy."], ["", "Chờ tí, khách gọi. …Rồi, sao nữa?"]],
	"dat": [["tiền|vay|nợ", "Tiền nong để tối về nói."], ["ăn|cơm|nấu", "Trong tủ còn trứng đấy."], ["làm|việc|công trường", "Ừ, vẫn thế thôi."], ["", "Ừ."], ["", "Tao đang dở tay, tối nói nhé."], ["", "Biết rồi. Chạy cẩn thận."], ["", "Thế à."], ["", "Ừ, mày nói cũng đúng."]],
	"chu": [["tiền|trả|nhà|khất", "Tiền nhà thì cháu cứ chuyển vào ví cho cô là nhanh nhất."], ["nước|điện|hỏng", "Để mai cô gọi thợ. Giáp Tết thợ nó cũng nghỉ hết rồi."], ["", "Ừ, cô biết rồi."], ["", "Có gì xuống nhà nói với cô."], ["", "Ừ, thế cháu làm đi kẻo muộn."]],
}
static func free_reply(k: String, text: String) -> String:
	var pool: Array = []
	for r in FREE[k]:
		if r[0] == "":
			pool.append(r[1])
		elif Filters.has_any(text, Array(r[0].split("|")).map(func(w): return " " + w + " ")):
			return Story.fill(r[1])
	var st := state(k)
	st.free_i = int(st.get("free_i", text.length())) + 1
	return Story.fill(pool[int(st.free_i) % pool.size()])
static func daily() -> Array:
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
#== Content
class_name Content
extends RefCounted
const CHARS := {
	"hung": {
		"name": "Ông Hưng", "shirt": Color("#2b3a55"), "hat": "helmet", "older": true,
		"talk_pref": -0.6,
		"weights": {"smooth": 0.35, "ontime": 0.3, "safe": 0.15, "talk": 0.2, "kind": 0.0},
		"suggest": ["Bác đi làm về muộn thế ạ?", "Tết này bác có về quê không ạ?", "Điện thoại bác cứ rung kìa."],
		"comments": {
			"high": "Đi êm, không nói nhiều. Tốt.",
			"mid": "Được.",
			"low": "Cậu nên học lại cách đi xe.",
		},
		"deflect": ["Ừ.", "Tôi mệt, để tôi yên một lúc.", "Chuyện đấy không quan trọng.", "Đi đường cẩn thận là được."],
		"line_bump": "…Cẩn thận.",
		"line_red": "Đèn đỏ. Tôi không vội đến mức ấy.",
		"line_crash": "Cậu có biết lái xe không đấy?",
		"line_lock": "Lo nhìn đường đi.",
		"line_harass": "Dừng xe. Tôi xuống đây.",
		"free": [
			{"k": ["xe công ty", "ô tô", "tài xế", "xe riêng"], "line": "Xe công ty đang mang đi bảo dưỡng. Đi xe máy cho nhanh.", "mood": -1},
			{"k": ["điện thoại", "rung", "nghe máy", "ai gọi"], "line": "Không phải việc gấp. Cái máy này cũ rồi, chỉ có mấy người biết số.", "mood": 0, "clue": "phone"},
			{"k": ["vợ", "con", "gia đình", "nhà bác"], "line": "Nhà tôi… vẫn ổn. Năm nào cũng thế.", "mood": -1},
			{"k": ["công việc", "làm gì", "giám đốc", "công ty"], "line": "Làm giấy tờ. Ký và đọc. Đọc nhiều hơn ký.", "mood": 1},
			{"k": ["tết", "về quê", "nghỉ"], "line": "Tết thì công ty nghỉ, người thì không nghỉ được.", "mood": 1},
			{"k": ["mệt", "khỏe không", "ổn không"], "line": "Có tuổi rồi, ngồi xe máy thấy gió lạnh mới biết mình còn tỉnh.", "mood": 2},
		],
		"secrets": [
			{"id": "old_phone", "when": "met.hung>=1"},
			{"id": "bus_stop", "when": "hung_phone"},
		],
	},
	"linh": {
		"name": "Linh", "shirt": Color("#c8506a"), "hat": "helmet", "older": false,
		"talk_pref": 0.4,
		"weights": {"smooth": 0.2, "ontime": 0.35, "safe": 0.1, "talk": 0.3, "kind": 0.05},
		"suggest": ["Em đi làm ca tối à?", "Em quê ở đâu thế?", "Tết em có về nhà không?"],
		"comments": {
			"high": "Cảm ơn anh nha, đến kịp giờ rồi! Mai em gọi anh nữa nhé.",
			"mid": "Cảm ơn anh.",
			"low": "Muộn mất rồi… thôi, em chạy vào đây.",
		},
		"deflect": ["Hì, em cũng không biết nữa.", "Thôi chuyện của em chán lắm anh ạ.", "Anh nhìn đường đi kìa!", "Ừm…"],
		"line_bump": "Úi! Anh ơi chậm chậm thôi.",
		"line_red": "Anh ơi đèn đỏ! Em vội nhưng không vội thế đâu!",
		"line_crash": "Á! Anh có sao không? Em sợ quá…",
		"line_lock": "Đoạn này đông lắm, anh đi cẩn thận đã.",
		"line_harass": "Anh dừng xe! Em xuống đây, em báo app luôn đấy.",
		"free": [
			{"k": ["quê", "ở đâu", "cao bằng"], "line": "Em ở Cao Bằng, xa lắm anh ạ. Đi xe khách mất cả đêm.", "mood": 3, "clue": "home"},
			{"k": ["làm gì", "làm ở đâu", "ca tối", "quán"], "line": "Em chạy bàn quán lẩu trong phố cổ. Tết đông, chủ trả thêm tiền ca.", "mood": 2},
			{"k": ["về tết", "về nhà", "về quê", "vé"], "line": "Em định 29 mới về. Phải làm thêm mấy hôm nữa đã…", "mood": 1, "clue": "debt"},
			{"k": ["điện thoại", "ai nhắn", "tin nhắn", "rung"], "line": "À… không có gì đâu anh. Mấy tin rác ấy mà.", "mood": -1, "clue": "debt"},
			{"k": ["học", "sinh viên", "trường"], "line": "Em nghỉ học năm hai rồi. Đi làm kiếm tiền trước đã.", "mood": 1},
			{"k": ["xinh", "đẹp", "người yêu"], "line": "Thôi anh tập trung đi xe đi.", "mood": -3},
			{"k": ["mẹ", "bố", "gia đình", "em trai", "em gái"], "line": "Mẹ em hay gọi lắm. Em chỉ bảo là em ổn.", "mood": 2},
		],
		"secrets": [
			{"id": "debt_app", "when": "linh_debt"},
			{"id": "t_contact", "when": "linh_debt && met.linh>=2"},
		],
	},
}
const ENCOUNTERS := [
	{
		"id": "hung_1", "char": "hung",
		"when": {"days": [0, 1], "phases": ["toi"]},
		"pickup": "duytan", "pickup_label": "Tòa văn phòng Thành Hưng, Duy Tân",
		"drop": "hoguom", "drop_label": "Tràng Tiền (gần Hồ Gươm)",
		"message": "Ghi chú của khách: “Đi êm, không cần nói chuyện.”",
		"big_tip": 100000, "slack": 1.4,
		"beats": [
			{"wait": "time", "v": 2.0},
			{"narr": "Ông khách mặc vest, cặp da kẹp nách. Ông ngồi thẳng, không bám vào ai."},
			{"say": "Tràng Tiền. Đi đường nào nhanh thì đi."},
			{"choice": [
				{"t": "Dạ, bác ngồi vững nhé.", "fx": {"mood": 1}},
				{"t": "Bác đi làm về muộn thế ạ?", "fx": {"mood": -2}, "then": [{"say": "Ừ."}]},
			], "timeout": 7.0, "silent": {"fx": {"mood": 2}}},
			{"wait": "progress", "v": 0.25},
			{"narr": "Trong túi áo ông có tiếng chuông. Nhạc chuông kiểu cũ, loại điện thoại bấm phím."},
			{"say": "…", "tags": ["phone"]},
			{"narr": "Ông nhìn màn hình rất lâu rồi bấm tắt."},
			{"choice": [
				{"t": "(Im lặng, đi tiếp.)", "fx": {"mood": 2}},
				{"t": "Bác cứ nghe máy đi ạ, em đi chậm lại.", "fx": {"mood": 1, "kind": 2},
					"then": [{"say": "Không cần. Số này chỉ người cũ mới gọi."}, {"fx": {"flag": "hung_phone"}}]},
				{"t": "Ai gọi mà bác không nghe thế ạ?", "fx": {"mood": -4},
					"then": [{"say": "Việc của cậu là đi xe."}]},
			], "timeout": 8.0, "silent": {"fx": {"mood": 2}}},
			{"wait": "progress", "v": 0.5},
			{"if": "!hung_phone", "then": [
				{"say": "Xe công ty mang đi bảo dưỡng. Ba hôm nay tôi đi xe ôm."},
			]},
			{"wait": "progress", "v": 0.75},
			{"if": "talk<=2", "then": [
				{"say": "Cậu đi êm. Lâu rồi không ai chở tôi mà không hỏi han gì."},
			], "else": [
				{"say": "Sắp đến rồi. Dừng ở đầu phố là được."},
			]},
			{"wait": "stop", "max": 60.0},
			{"narr": "Ông đưa tiền, gấp làm đôi, không đợi trả lại."},
			{"fx": {"history": "Chở ông Hưng từ Duy Tân về Tràng Tiền. Điện thoại cũ của ông reo mà ông không nghe."}},
		],
		"clues": [
			{"id": "phone", "k": ["điện thoại", "máy cũ", "ai gọi"], "fx": {"flag": "hung_phone"}},
		],
		"after": {"flag": ["met_hung"], "inc": "met_hung"},
	},
	{
		"id": "linh_1", "char": "linh",
		"when": {"days": [0, 1, 2], "phases": ["chieu", "toi"]},
		"pickup": "trieukhuc", "pickup_label": "Ngõ khu trọ Triều Khúc",
		"drop": "hangma", "drop_label": "Quán lẩu phố Hàng Mã",
		"message": "“Anh ơi nhanh giúp em, em vào ca 6 giờ, muộn là bị trừ lương ạ.”",
		"slack": 1.25,
		"beats": [
			{"narr": "Cô gái chạy ra từ trong ngõ, tóc còn ướt, áo đồng phục quán gấp trong túi nilon."},
			{"say": "Anh ơi đi nhanh giúp em với, em sắp muộn ca rồi!"},
			{"choice": [
				{"t": "Ừ, em bám chắc vào nhé.", "fx": {"mood": 2}},
				{"t": "Nhanh thì nguy hiểm lắm em.", "fx": {"mood": -1},
					"then": [{"say": "Vâng… nhưng mà muộn là bị trừ năm chục đấy anh."}]},
				{"t": "Anh biết đường tắt, yên tâm.", "if": "count.alleys>=1", "fx": {"mood": 3}},
			], "timeout": 7.0, "silent": {"fx": {"mood": -2}}},
			{"wait": "progress", "v": 0.15},
			{"alley_hint": "À anh rẽ vào ngõ kia đi, em hay đi bộ đường đấy, ra thẳng phố luôn."},
			{"wait": "progress", "v": 0.35},
			{"narr": "Điện thoại trong tay cô rung liên tục. Cô úp màn hình xuống đùi."},
			{"choice": [
				{"t": "Ai nhắn mà nhiều thế em?", "fx": {"mood": -1},
					"then": [{"say": "Không có gì đâu anh. Tin rác thôi."}, {"fx": {"flag": "linh_phone"}}]},
				{"t": "Em quê ở đâu thế?", "fx": {"mood": 3},
					"then": [{"say": "Em ở Cao Bằng. Anh đã lên Cao Bằng bao giờ chưa?"},
						{"choice": [
							{"t": "Chưa, nghe bảo đẹp lắm.", "fx": {"mood": 2}, "then": [{"say": "Đẹp lắm anh. Mùa này lạnh, sáng ra sương trắng hết."}]},
							{"t": "{xaque}", "fx": {"mood": 3}, "then": [{"say": "Thế à? Thế Tết anh có về không?"}]},
						], "timeout": 8.0}]},
				{"t": "(Im lặng, tập trung đi.)", "fx": {"mood": 0}},
			], "timeout": 8.0, "silent": {"fx": {"mood": 0}}},
			{"wait": "progress", "v": 0.6},
			{"if": "linh_phone", "then": [
				{"narr": "Trên màn hình sáng lên một dòng: “…hạn cuối 30 Tết. Liên hệ T.”"},
				{"fx": {"flag": "linh_t"}},
			]},
			{"say": "Anh ơi, Tết này anh có về nhà không?"},
			{"choice": [
				{"t": "Có, anh đang gom tiền mua vé.", "fx": {"mood": 2}, "then": [{"say": "Vé xe Tết đắt lắm. Em cũng đang gom đây."}]},
				{"t": "Chắc không về được em ạ.", "fx": {"mood": 1}, "then": [{"say": "…Em cũng chưa chắc nữa."}, {"fx": {"flag": "linh_debt"}}]},
			], "timeout": 9.0, "silent": {"fx": {"mood": -1}}},
			{"wait": "stop", "max": 60.0},
			{"if": "talk>=5", "then": [
				{"say": "Anh cho em xin số nhé. Mấy hôm nữa em gọi anh chở, khỏi qua app."},
				{"fx": {"regular": true, "history": "Linh xin số để gọi trực tiếp."}},
			], "else": [
				{"say": "Em cảm ơn anh nha!"},
			]},
			{"fx": {"history": "Chở Linh từ Triều Khúc đi làm ca tối ở phố cổ. Điện thoại cô rung liên tục."}},
		],
		"clues": [
			{"id": "debt", "k": ["nợ", "vay", "tiền", "app vay"], "fx": {"flag": "linh_debt"},
				"then": [{"say": "…Anh đừng hỏi nữa được không. Em tự lo được."}]},
			{"id": "home", "k": ["cao bằng"], "fx": {"mood": 2}},
		],
		"after": {"flag": ["met_linh"], "inc": "met_linh"},
	},
]
const GUESTS := [
	{
		"id": "sinhvien", "age": "young", "hours": [6, 22],
		"messages": ["Em về bến xe Giáp Bát bắt xe về quê ạ, em có cái vali nhé.", "Anh đón em ra Giáp Bát nhé, xe em sắp chạy rồi ạ."],
		"drops": ["giapbat"], "talk_pref": 0.5, "slack": 1.3,
		"suggest": ["Về quê ăn Tết à em?", "Vali nặng thế, mang gì về đấy?"],
		"beats": [
			{"say": "Em chào anh! Anh cho em gửi cái vali đằng trước với, hơi nặng ạ."},
			{"choice": [
				{"t": "Đưa đây anh đỡ cho.", "fx": {"mood": 2, "kind": 1}},
				{"t": "Chào em. Em ngồi vững nhé.", "fx": {"mood": 1}},
			], "timeout": 7.0},
			{"wait": "progress", "v": 0.15},
			{"say": "Anh ơi, đường này có kịp không ạ? Vé xe em mua rồi."},
			{"choice": [
				{"t": "Kịp, em yên tâm.", "fx": {"mood": 2}},
				{"t": "Đường đông lắm, anh cố.", "fx": {"mood": 0}},
			], "timeout": 7.0},
			{"wait": "progress", "v": 0.5},
			{"say": "Em mang bánh kẹo Hà Nội về cho bà. Bà em thích kẹo lạc lắm."},
			{"choice": [
				{"t": "Bà vui lắm đấy.", "fx": {"mood": 3, "kind": 1}},
				{"t": "Ừ.", "fx": {"mood": 0}},
			], "timeout": 7.0},
		],
		"comments": {"high": "Kịp xe rồi! Em cảm ơn anh, chúc anh năm mới!", "low": "Suýt lỡ xe…"},
		"free": [{"k": ["vali", "mang gì", "quà"], "line": "Toàn quà thôi anh, áo cho mẹ, rượu cho bố.", "mood": 2}],
	},
	{
		"id": "vanphong", "age": "adult", "hours": [17, 23],
		"messages": ["Đón mình trước tòa nhà nhé, mình mặc áo khoác xám.", "Tăng ca xong rồi, về nhà thôi bạn ơi."],
		"talk_pref": -0.3,
		"suggest": ["Tăng ca muộn thế à?", "Cuối năm chắc bận lắm nhỉ?"],
		"beats": [
			{"say": "Chào bạn. Bạn cho mình về thẳng nhà nhé."},
			{"choice": [
				{"t": "Vâng, bạn ngồi vững nhé.", "fx": {"mood": 1}},
				{"t": "(Gật đầu, nổ máy.)", "fx": {"mood": 1}},
			], "timeout": 7.0},
			{"wait": "progress", "v": 0.12},
			{"say": "Bạn cứ đi nhé, mình xin phép gọi điện một tí."},
			{"wait": "progress", "v": 0.4},
			{"say": "Vâng sếp, mai em gửi báo cáo ạ. Vâng… vâng."},
			{"wait": "progress", "v": 0.7},
			{"say": "Mệt thật. Cuối năm ai cũng cần báo cáo."},
			{"choice": [
				{"t": "Sắp Tết rồi, cố nốt.", "fx": {"mood": 2}},
				{"t": "(Gật đầu.)", "fx": {"mood": 1}},
			], "timeout": 6.0, "silent": {"fx": {"mood": 1}}},
		],
		"comments": {"high": "Cảm ơn bạn, đi êm.", "low": "Hơi xóc."},
	},
	{
		"id": "tatnien", "age": "adult", "female": false, "hours": [19, 24],
		"messages": ["Cậu ơi đón tôi ở quán nhậu đầu ngõ, tôi uống rồi không đi xe được.", "Tất niên xong rồi, cậu chở tôi về với, xe tôi để lại quán."],
		"talk_pref": 0.7, "slack": 1.8, "fare_mult": 1.1,
		"weights": {"smooth": 0.45, "ontime": 0.05, "safe": 0.2, "talk": 0.2, "kind": 0.1},
		"suggest": ["Tất niên vui không anh?", "Anh ngồi vững nhé."],
		"line_bump": "Ối ối… nhẹ thôi, tao… tôi say.",
		"beats": [
			{"narr": "Mùi bia và lẩu theo ông khách lên xe."},
			{"say": "A, xe đây rồi! Chào cậu! Đi, đi đâu cũng được… à không, về nhà. Về nhà."},
			{"wait": "progress", "v": 0.3},
			{"say": "Vui thì vui, mà ngồi toàn than với nhau. Năm nay công ty thưởng có nửa tháng lương thôi cậu ạ…"},
			{"choice": [
				{"t": "Than ra được cũng nhẹ người anh nhỉ.", "fx": {"mood": 1}},
				{"t": "Thưởng thế cũng còn hơn không anh ạ.", "fx": {"mood": 2}},
			], "timeout": 8.0},
			{"wait": "progress", "v": 0.65},
			{"say": "Đi chậm thôi… tôi hơi… chóng mặt."},
			{"choice": [
				{"t": "(Đi chậm lại.)", "fx": {"mood": 3, "kind": 2}},
				{"t": "Gần đến rồi anh cố.", "fx": {"mood": 0}},
			], "timeout": 6.0},
		],
		"comments": {"high": "Cậu tốt lắm. Đây, cầm thêm mà uống nước!", "low": "Đi như đi đánh trận…"},
		"big_tip": 30000,
	},
	{
		"id": "dao", "age": "adult", "female": true, "hours": [6, 18],
		"messages": ["Chở hộ chị cành đào về nhà nhé, cành to, đi cẩn thận giúp chị.", "Chị mua được cành đào ưng quá, em chở giúp chị về với."],
		"talk_pref": 0.3, "fare_mult": 1.3,
		"weights": {"smooth": 0.5, "ontime": 0.1, "safe": 0.15, "talk": 0.15, "kind": 0.1},
		"line_bump": "Gãy cành bây giờ!",
		"suggest": ["Đào đẹp thế, mua ở đâu đấy?", "Cành này chơi được đến rằm không chị?"],
		"beats": [
			{"narr": "Một cành đào cao quá đầu, buộc dây đỏ. Khách ôm nó như ôm em bé."},
			{"say": "Chào em. Em đỡ hộ chị cái gốc với. Rồi, đi êm êm thôi nhé, rụng hoa là mất Tết."},
			{"wait": "progress", "v": 0.5},
			{"say": "Năm nào cũng phải có đào. Không có là thấy thiếu thiếu."},
			{"choice": [
				{"t": "Nhà em ngày xưa cũng thế.", "fx": {"mood": 3}},
				{"t": "Cành này chắc đắt lắm.", "fx": {"mood": 0}, "then": [{"say": "Tám trăm nghìn đấy. Đắt nhưng mà đẹp."}]},
			], "timeout": 8.0},
		],
		"comments": {"high": "Không rụng bông nào! Cảm ơn em.", "low": "Rụng mất bao nhiêu hoa…"},
	},
	{
		"id": "nuocngoai", "female": false, "hours": [8, 20],
		"messages": ["Hello, flower market please. Chợ hoa? Thank you!", "Hi, I want to see Tết market. Can you take me?"],
		"drops": ["chohoa"], "name": "Tom", "talk_pref": 0.6,
		"suggest": ["Where are you from?", "Tết là năm mới, new year!"],
		"beats": [
			{"say": "Xin chào! I am learning Vietnamese. Chợ… hoa?"},
			{"choice": [
				{"t": "Yes, chợ hoa. Flower market.", "fx": {"mood": 3}},
				{"t": "Ok.", "fx": {"mood": 0}},
			], "timeout": 8.0},
			{"wait": "progress", "v": 0.5},
			{"say": "So many motorbikes! Là… đông quá?"},
			{"choice": [
				{"t": "Đúng rồi, đông quá! Before Tết, very busy.", "fx": {"mood": 4}},
				{"t": "(Cười.)", "fx": {"mood": 1}},
			], "timeout": 8.0},
		],
		"comments": {"high": "Cảm ơn! Chúc mừng năm mới!", "low": "Thanks…"},
		"big_tip": 20000,
	},
	{
		"id": "meconbenhvien", "age": "old", "hours": [0, 24], "female": true, "older": true, "hat": "non",
		"messages": ["Cháu ơi đưa cô vào viện, cô đi thăm con, nhanh giúp cô.", "Đón cô đi bệnh viện An Khang với cháu."],
		"drops": ["benhvien"], "talk_pref": 0.2, "slack": 1.2,
		"weights": {"smooth": 0.3, "ontime": 0.35, "safe": 0.15, "talk": 0.1, "kind": 0.1},
		"suggest": ["Cô vào thăm ai ạ?", "Cô cứ yên tâm, sắp đến rồi."],
		"beats": [
			{"say": "Cháu đến nhanh quá, may thế. Cho cô vào bệnh viện An Khang nhé cháu."},
			{"choice": [
				{"t": "Vâng, cô ngồi vững cô nhé.", "fx": {"mood": 1}},
				{"t": "Cô đội mũ vào giúp cháu ạ.", "fx": {"mood": 1}, "then": [{"say": "Ừ, cô cứ cuống cả lên, quên mất."}]},
			], "timeout": 7.0},
			{"wait": "progress", "v": 0.15},
			{"say": "Con cô nằm viện từ hôm qua. Nó bảo không sao, nhưng cô không yên."},
			{"choice": [
				{"t": "Cô yên tâm, cháu đi nhanh mà an toàn.", "fx": {"mood": 3, "kind": 2}},
				{"t": "Con cô bị làm sao ạ?", "fx": {"mood": 1}, "then": [{"say": "Ngã xe. Chạy giao hàng đêm. Nó cứ đòi làm thêm cho có tiền Tết."}]},
			], "timeout": 8.0},
			{"wait": "progress", "v": 0.7},
			{"say": "Cháu cũng chạy xe đêm à? Cẩn thận đấy cháu."},
		],
		"comments": {"high": "Cảm ơn cháu. Cháu cũng giữ sức khỏe nhé.", "low": "Ừ…"},
	},
	{
		"id": "lua", "age": "young", "female": false, "hours": [9, 22],
		"messages": ["Anh ơi cho em đi nhờ một đoạn ngắn thôi, gấp lắm ạ.", "Chở em ra đầu phố, em trả tiền mặt."],
		"talk_pref": 0.4, "fare_mult": 0.6,
		"suggest": ["Em đi đâu gấp thế?", "Hẹn ai ngoài đấy à em?"],
		"beats": [
			{"say": "Anh ơi, em đây. Em đang vội tí, anh chạy luôn giúp em với."},
			{"choice": [
				{"t": "Ừ, lên đi em.", "fx": {"mood": 1}},
				{"t": "Đội mũ vào đã em.", "fx": {"mood": 0}, "then": [{"say": "Vâng, em đội, em đội."}]},
			], "timeout": 7.0},
			{"wait": "progress", "v": 0.15},
			{"say": "Anh ơi, máy em vừa sập nguồn. Anh cho em mượn điện thoại gọi một cuộc được không?"},
			{"choice": [
				{"t": "Ừ, đây em.", "fx": {"flag": "lent_phone"}, "then": [
					{"narr": "Cậu ta bấm số, nói nhỏ, rồi cứ cầm máy không đưa lại."},
					{"choice": [
						{"t": "Em trả máy anh đi.", "fx": {"mood": 0}, "then": [{"say": "À vâng vâng, em quên."}]},
						{"t": "(Phanh lại, chìa tay ra.)", "fx": {"mood": -2}, "then": [{"say": "Gì căng thế anh."}]},
					], "timeout": 6.0, "silent": {"then": [{"narr": "Đến ngã tư, cậu ta nhảy xuống, ném máy lại vào giỏ xe rồi chạy mất. Không trả tiền."}, {"fx": {"free_ride": true, "toast": "Khách bùng tiền"}}]}},
				]},
				{"t": "Anh đang chạy xe, không cho mượn được em ạ.", "fx": {"mood": -1}, "then": [{"say": "…Thôi được."}]},
			], "timeout": 8.0, "silent": {"fx": {"mood": -1}}},
		],
		"comments": {"high": "Ok anh.", "low": "Keo thế."},
	},
]
const GENERIC_FREE := [
	{"k": ["vững chưa", "ngồi vững"], "line": "Vững rồi, cứ đi thôi.", "mood": 2},
	{"k": ["chúc mừng năm mới", "năm mới", "an khang", "vạn sự"], "line": "Cảm ơn nhé. Năm mới mạnh khỏe, đi đường bình an.", "mood": 3},
	{"k": ["lạnh", "rét", "mưa", "trời"], "line": "Ừ, mấy hôm nay rét thật. Mưa phùn này ẩm cả người.", "mood": 1},
	{"k": ["kẹt xe", "tắc", "đông quá", "đông thế", "đông thật", "ai cũng vội"], "line": "Cuối năm mà, đi đâu cũng tắc.", "mood": 1},
	{"k": ["xin lỗi", "sorry"], "line": "Không sao.", "mood": 2},
	{"k": ["cảm ơn"], "line": "Có gì đâu.", "mood": 1},
	{"k": ["ăn gì", "đói", "ăn cơm"], "line": "Chưa, về nhà mới ăn.", "mood": 1},
	{"k": ["quê", "về quê", "ăn tết"], "line": "Ai mà chẳng muốn về. Có điều không phải ai cũng về được.", "mood": 1},
	{"k": ["xe ôm", "chạy xe", "app"], "line": "Chạy xe cuối năm vất vả nhỉ. Được mấy cuốc rồi?", "mood": 1},
	{"k": ["xin chào", "chào", "hello"], "line": "Chào nhé. Đi thong thả thôi, không vội đâu.", "mood": 2},
]
#== ContentDeep
class_name ContentDeep
extends RefCounted
const CHARS := {
	"medat": {
		"name": "Mẹ Đạt", "shirt": Color("#5b6e58"), "hat": "non", "older": true, "talk_pref": 0.6,
		"weights": {"smooth": 0.35, "ontime": 0.1, "safe": 0.15, "talk": 0.3, "kind": 0.1},
		"suggest": ["Bác đi xe có mệt không ạ?", "Ở nhà Đạt có hay làm nũng không bác?", "Mắt bác đau lâu chưa ạ?"],
		"comments": {"high": "Đi êm như ngồi thuyền. Thằng Đạt có bạn thế này bác yên tâm.", "mid": "Bác cảm ơn cháu nhé.", "low": "Ối dào, bác tưởng rơi mất cái làn trứng."},
		"deflect": ["Bác nhà quê, bác biết gì đâu.", "Ừ, để bác hỏi thằng Đạt.", "Thế à cháu?"],
		"line_bump": "Ối, làn trứng của bác!", "line_red": "Đèn đỏ kìa cháu, từ từ thôi.", "line_crash": "Ối giời ơi! Cháu có làm sao không? Trứng vỡ kệ trứng!",
		"free": [
			{"k": ["đạt", "con trai", "hồi bé"], "line": "Hồi bé nó đi bộ mười hai cây số đi học, nhà hàng xóm cho đi nhờ xe đạp nó không đi. Bảo là ngại.", "mood": 3},
			{"k": ["mắt", "khám", "bệnh"], "line": "Mắt bác kéo màng, nhìn cái gì cũng như qua sương. Mà nhìn con thì vẫn rõ.", "mood": 2},
			{"k": ["trứng", "làn", "quà"], "line": "Ba chục trứng gà nhà với hai cân gạo nếp. Trên này cái gì cũng phải mua, khổ.", "mood": 2},
			{"k": ["bố", "chồng", "bác trai"], "line": "Ông ấy mất lúc Đạt học lớp chín. Từ đấy nó thành người lớn, chẳng ai bảo.", "mood": 1},
		],
		"secrets": [{"id": "biet_roi", "when": "medat_met"}],
	},
	"son": {
		"name": "Sơn", "shirt": Color("#3a6fb5"), "hat": "helmet", "older": false, "talk_pref": 0.8,
		"weights": {"smooth": 0.3, "ontime": 0.25, "safe": 0.1, "talk": 0.35, "kind": 0.0},
		"suggest": ["Run à?", "Thảo là người thế nào?", "Trong tay mày cầm gì đấy?"],
		"comments": {"high": "Tài xế đẹp trai nhì phòng 204. Năm sao!", "mid": "Bốn sao, trừ một sao vì không có khăn lạnh.", "low": "Tóc tao vuốt cả tiếng đồng hồ. Một sao!"},
		"deflect": ["Đừng hỏi, tao đang tập trung run.", "Hỏi câu khác đi ông.", "Nhìn đường đi, tóc tao!"],
		"line_bump": "Ê! Tóc tao!", "line_red": "Vượt đèn đỏ à? Tao chưa có vợ, tao chưa muốn chết!", "line_crash": "Áo tao mượn đấy! Áo tao mượn đấy!", "line_lock": "Qua đoạn này đã, tao đang ôm cả tương lai đây.",
		"line_harass": "Mày bị sao đấy? Cho tao xuống.",
		"free": [
			{"k": ["thảo", "người yêu", "bạn gái"], "line": "Nó cười là mắt híp tịt lại. Tao nhìn qua điện thoại tám tháng rồi mà vẫn chưa chán.", "mood": 3},
			{"k": ["run", "sợ", "hồi hộp"], "line": "Không run. Cái xe mày rung đấy chứ.", "mood": 3},
			{"k": ["tết", "về quê", "bố mẹ", "nhà"], "line": "Tết à? Để tính. Nhà tao có hai cái nhà, mà chẳng cái nào có giường của tao.", "mood": 1},
			{"k": ["áo", "tóc", "nước hoa"], "line": "Áo của Đạt, nước hoa của phòng bên, tóc của tao. Có mỗi cái tóc là hàng thật.", "mood": 4},
		],
		"secrets": [{"id": "hai_nha", "when": "met.son>=1"}],
	},
	"khoa": {
		"name": "Cậu khách trẻ", "shirt": Color("#2f3238"), "hat": "helmet", "older": false, "talk_pref": -0.4,
		"weights": {"smooth": 0.3, "ontime": 0.3, "safe": 0.2, "talk": 0.1, "kind": 0.1},
		"suggest": ["Em làm ở Hoàng Kim à?", "Em quê ở đâu?", "Lâu chưa gọi về nhà?"],
		"comments": {"high": "Em cảm ơn anh.", "mid": "Ok anh.", "low": "Vâng."},
		"deflect": ["Vâng.", "Em không tiện nói.", "Anh cứ đi đi ạ."],
		"line_bump": "Không sao ạ.", "line_red": "Anh ơi, đèn đỏ.", "line_crash": "Anh có sao không? Để em dựng xe cho.",
		"free": [
			{"k": ["mẹ", "khoa", "nhà", "thái bình", "quê"], "line": "…Sao anh hỏi thế?", "mood": 0, "clue": "khoa"},
			{"k": ["làm", "karaoke", "hoàng kim", "việc"], "line": "Em chạy việc vặt thôi. Ai sai gì thì làm nấy.", "mood": 0},
			{"k": ["học", "trường", "đại học"], "line": "Em nghỉ rồi. Nợ hai kỳ học phí, xong là không dám quay lại nữa.", "mood": 1},
		],
		"secrets": [{"id": "so_me", "when": "khoa_found"}],
	},
}
const ENCOUNTERS := [
	{
		"id": "hung_sign", "char": "hung",
		"when": {"days": [4, 5], "phases": ["chieu"], "req": ["met.hung>=2"]},
		"pickup": "vanphongHung", "pickup_label": "Tòa văn phòng Thành Hưng",
		"drop": "trieukhuc", "drop_label": "Khu trọ công nhân, Triều Khúc",
		"message": "“Đón tôi ở cổng sau. Tôi có một thùng giấy.”", "slack": 1.6, "big_tip": 50000,
		"beats": [
			{"narr": "Ông Hưng đứng ở cổng sau, ôm một cái thùng các tông. Trong thùng có chậu xương rồng, cái cốc sứ, và một tập hồ sơ dày."},
			{"say": "Triều Khúc. Chỗ công nhân xây dựng hay trọ. Cậu biết không?"},
			{"choice": [
				{"t": "Cháu cũng trọ ở đấy ạ.", "fx": {"mood": 3}, "then": [{"say": "Thế thì tốt. Tôi đang không biết gõ cửa nhà nào trước."}]},
				{"t": "Bác chuyển văn phòng ạ?", "fx": {"mood": 0}, "then": [{"say": "Chuyển hẳn. Từ hôm nay tôi không làm ở đấy nữa."}]},
			], "timeout": 9.0, "silent": {"fx": {"mood": 1}}},
			{"wait": "progress", "v": 0.25},
			{"say": "Tôi bảo cậu là xe công ty đi bảo dưỡng. Không phải. Họ lấy lại xe, từ hôm tôi không chịu ký."},
			{"choice": [
				{"t": "Ký cái gì hả bác?", "fx": {"mood": 2}, "then": [
					{"say": "Giấy xác nhận đã trả đủ tiền cho nhà thầu phụ. Trên giấy là đủ. Còn sáu mươi hai người thợ thì chưa ai được đồng nào.", "tags": ["hung", "luong"]},
				]},
				{"t": "Không ký mà mất việc thì bác có tiếc không?", "fx": {"mood": 1, "kind": 1}, "then": [
					{"say": "Ba mươi năm tôi ký thứ người ta đưa. Có một lần không ký, mà đêm ấy tôi ngủ được."},
				]},
			], "timeout": 10.0, "silent": {"fx": {"mood": 1}, "then": [{"say": "Có sáu mươi hai người thợ chưa được trả lương. Trên giấy thì ghi là trả rồi.", "tags": ["hung", "luong"]}]}},
			{"wait": "progress", "v": 0.5},
			{"narr": "Ông giữ tập hồ sơ bằng cả hai tay, như người ta bế một đứa trẻ."},
			{"say": "Mười hai năm trước tôi ký một tờ y hệt thế này. Hôm đó ba mươi người thợ đứng ngoài cổng, trời mưa. Tôi kéo rèm lại.", "tags": ["hung", "luong"]},
			{"choice": [
				{"t": "Lần này bác không kéo rèm nữa.", "fx": {"mood": 4, "kind": 2}, "then": [{"say": "Không. Lần này tôi xuống tận nơi, gõ từng cửa. Hơi muộn, nhưng đúng địa chỉ."}]},
				{"t": "Ba mươi người đấy sau thế nào ạ?", "fx": {"mood": 1}, "then": [{"say": "Tôi không biết. Mười hai năm tôi không dám hỏi. Cậu là người đầu tiên hỏi tôi câu đó."}]},
			], "timeout": 11.0, "silent": {"fx": {"mood": 1}}},
			{"fx": {"flag": "hung_sign"}},
			{"wait": "progress", "v": 0.7},
			{"choice": [
				{"t": "Bạn cùng phòng cháu bị nợ lương hai tháng. Có khi có tên trong đấy.", "if": "liar_asked || liar_truth", "fx": {"mood": 5, "kind": 3, "flag": "hung_wage", "helped": true}, "then": [
					{"say": "Tên gì? …Có. Dòng bốn mươi mốt. Cậu bảo nó giữ lại thẻ công trường, đừng vứt."},
					{"say": "Tôi nộp hồ sơ này lên thanh tra lao động sáng mai. Có tên người thật thì khó cất vào ngăn kéo hơn."},
				]},
				{"t": "Để cháu dẫn bác đến quán trà đá, tối nào thợ cũng ngồi đấy.", "fx": {"mood": 3, "kind": 3}, "then": [{"say": "Được. Tôi mời trà. Lâu rồi tôi không ngồi ghế nhựa."}]},
				{"t": "Bác làm thế có nguy hiểm không ạ?", "fx": {"mood": 1}, "then": [{"say": "Tôi già rồi. Cái tôi sợ là già rồi mới nhận ra mình chỉ biết ký."}]},
			], "timeout": 12.0, "silent": {"fx": {"mood": 1}}},
			{"wait": "stop", "max": 60.0},
			{"narr": "Ông để lại chậu xương rồng trên yên xe bạn. “Nó dễ nuôi. Quên tưới cả tháng vẫn sống.”"},
			{"fx": {"history": "Ông Hưng nghỉ việc vì không chịu ký giấy khống, đem hồ sơ nợ lương xuống khu trọ công nhân."}},
		],
		"clues": [{"id": "son", "k": ["con trai", "minh"], "fx": {"flag": "hung_son_named"}}],
		"after": {"inc": "met_hung"},
	},
	{
		"id": "linh_call", "char": "linh",
		"when": {"days": [3, 4], "phases": ["sang"], "req": ["met.linh>=2"]},
		"pickup": "trieukhuc", "pickup_label": "Ngõ khu trọ Triều Khúc",
		"drop": "hoguom", "drop_label": "Bưu điện gần Hồ Gươm",
		"message": "“Anh ơi em gửi quà về cho mẹ. Mà lát nữa em nhờ anh một việc hơi kỳ…”", "slack": 1.6,
		"beats": [
			{"narr": "Linh ôm một hộp quà bọc giấy báo. Bên trong là cái áo len và hai hộp cao xoa bóp."},
			{"say": "Em chào anh! Em ngại quá, nhưng mà em chỉ biết nhờ anh thôi. Tí nữa mẹ em gọi, anh đóng vai trưởng phòng của em được không?"},
			{"choice": [
				{"t": "Trưởng phòng gì cơ?", "fx": {"mood": 2}, "then": [{"say": "Phòng kế toán. Em bảo mẹ là em làm văn phòng, có máy lạnh, có ghế xoay."}]},
				{"t": "Lương bao nhiêu thì anh nhận.", "fx": {"mood": 4}, "then": [{"say": "Hai cái kẹo lạc. Trả trước một cái."}]},
			], "timeout": 9.0, "silent": {"fx": {"mood": 0}}},
			{"wait": "progress", "v": 0.25},
			{"narr": "Điện thoại reo. Giọng một người phụ nữ rất to, như phải gọi qua cả một quả núi: “Linh à? Con đang ở đâu mà ồn thế?”"},
			{"say": "Con đang… đi gặp khách hàng với trưởng phòng mẹ ạ! Sếp con đây này!"},
			{"choice": [
				{"t": "“Chào bác! Linh làm tốt lắm, cộng trừ không sai số nào.”", "fx": {"mood": 6, "flag": "linh_boss"}, "then": [
					{"narr": "Đầu bên kia im một lúc, rồi tiếng cười. “Thế sếp cho nó về sớm một hôm nhé. Bố nó mổ lợn rồi, chờ mỗi nó.”"},
					{"say": "…Vâng, sếp con bảo để xem."},
				]},
				{"t": "“Chào bác, cháu là bạn Linh. Linh ngoan lắm ạ.”", "fx": {"mood": 3, "kind": 2}, "then": [
					{"narr": "“Bạn à? Thế bạn nhắc nó ăn sáng hộ bác. Nó bảo có ăn, mà bác nghe giọng là biết chưa.”"},
				]},
			], "timeout": 11.0, "silent": {"fx": {"mood": -2}, "then": [{"say": "Sếp con… sếp con đang nghe máy khác mẹ ạ."}]}},
			{"wait": "progress", "v": 0.55},
			{"narr": "Cúp máy. Linh cười được một lúc, rồi thôi cười."},
			{"say": "Em nói dối mẹ quen rồi. Hôm nào không phải nói dối, em lại không biết nói gì."},
			{"choice": [
				{"t": "Anh kể thật với mẹ anh rồi. Nhẹ người lắm.", "if": "mom_truth", "fx": {"mood": 4, "kind": 3, "flag": "linh_tell"}, "then": [
					{"say": "Mẹ anh có mắng không? …Không à? Thế mẹ em chắc cũng… Để em nghĩ."},
				]},
				{"t": "Nhà anh cũng tưởng anh đang làm xưởng may đây.", "if": "!mom_truth", "fx": {"mood": 3}, "then": [
					{"say": "Thật á? Trời ơi, thế xe này chở hai đứa nói dối."},
					{"choice": [
						{"t": "Hay hai đứa mình cùng nói thật trước Tết?", "fx": {"mood": 3, "kind": 3, "flag": ["linh_tell", "hua_noi_that"]}, "then": [{"say": "Ngoéo tay nhé. Ai không làm là con cún."}]},
						{"t": "Để ra Giêng tính.", "fx": {"mood": 0}, "then": [{"say": "Vâng. Cái gì khó em cũng để ra Giêng."}]},
					], "timeout": 10.0},
				]},
				{"t": "Mẹ nào chẳng biết. Chỉ là chờ con nói thôi.", "fx": {"mood": 3, "kind": 2, "flag": "linh_tell"}, "then": [{"say": "Anh nói làm em sợ. Có khi mẹ biết thật."}]},
			], "timeout": 12.0, "silent": {"fx": {"mood": 0}}},
			{"wait": "stop", "max": 60.0},
			{"say": "Kẹo lạc của sếp đây. Còn một cái em nợ."},
			{"fx": {"history": "Đóng vai trưởng phòng của Linh trong cuộc gọi với mẹ cô."}},
		],
		"clues": [{"id": "debt", "k": ["nợ", "vay", "tiền"], "fx": {"flag": "linh_debt"}}],
		"after": {"inc": "met_linh"},
	},
	{
		"id": "hanh_na", "char": "hanh",
		"when": {"days": [2, 3], "phases": ["chieu"], "req": ["met.hanh>=1"]},
		"pickup": "vanhdai", "pickup_label": "Trường mầm non đường vành đai",
		"drop": "chodem", "drop_label": "Chợ đêm phố cổ",
		"message": "“Em đón hai mẹ con chị ở cổng trường mầm non nhé. Bé Na nhà chị nói nhiều lắm, em thông cảm.”", "slack": 1.6,
		"beats": [
			{"narr": "Bé Na năm tuổi, hai bím tóc lệch, đội cái mũ bảo hiểm có tai gấu. Bé nhìn xe bạn rất lâu, như người đi mua xe."},
			{"narr": "“Chú ơi, xe chú tên là gì?”"},
			{"choice": [
				{"t": "Tên là Tia Chớp.", "fx": {"mood": 4}, "then": [{"narr": "Na nghĩ một lúc. “Cháu thấy nó giống Bánh Mì hơn.” Từ đó xe bạn tên là Bánh Mì."}]},
				{"t": "Chưa có tên. Cháu đặt hộ chú đi.", "fx": {"mood": 5, "kind": 2}, "then": [{"narr": "“Bánh Mì!” Na nói ngay, không cần nghĩ. Chị Hạnh cười, lần đầu tiên bạn thấy chị cười."}]},
			], "timeout": 10.0, "silent": {"fx": {"mood": -1}, "then": [{"narr": "Không ai trả lời, Na tự quyết: xe này tên là Bánh Mì."}]}},
			{"fx": {"flag": "xe_banh_mi"}},
			{"wait": "progress", "v": 0.35},
			{"narr": "Na kể một mạch: bạn Bin nuốt cục tẩy, cô giáo có em bé, con mèo nhà bà ngoại biết mở cửa."},
			{"narr": "Rồi bé hạ giọng, như kể một bí mật: “Mẹ bảo mẹ ngã cầu thang. Mà nhà cháu làm gì có cầu thang.”", "tags": ["hanh", "bruise"]},
			{"narr": "Sau lưng bạn, chị Hạnh im bặt."},
			{"fx": {"flag": "hanh_bruise"}},
			{"choice": [
				{"t": "Na ơi, đếm hộ chú xem có mấy cái xe màu đỏ nào.", "fx": {"mood": 5, "kind": 4}, "then": [
					{"narr": "Na bắt đầu đếm, to và rất nghiêm túc. Qua hai ngã tư, chị Hạnh mới nói."},
					{"say": "Cảm ơn em. Con bé… nó thấy hết đấy. Chị cứ tưởng nó ngủ."},
				]},
				{"t": "Chị Hạnh, nếu cần thì có tổng đài 111, 113, gọi lúc nào cũng được.", "fx": {"mood": 1, "kind": 3}, "then": [{"say": "…Chị biết. Chị thuộc số rồi. Chỉ là chưa bấm."}]},
			], "timeout": 11.0, "silent": {"fx": {"mood": 1}}},
			{"wait": "progress", "v": 0.7},
			{"say": "Có hôm chị xếp đồ vào ba lô rồi lại bỏ ra. Con bé hỏi: mẹ con mình chơi trò gì đấy."},
			{"wait": "stop", "max": 60.0},
			{"narr": "Na vỗ vỗ vào bình xăng trước khi xuống: “Bánh Mì ngoan nhé.”"},
			{"fx": {"history": "Chở hai mẹ con chị Hạnh. Bé Na đặt tên cho xe của bạn là Bánh Mì."}},
		],
		"after": {"inc": "met_hanh"},
	},
	{
		"id": "hanh_4", "char": "hanh",
		"when": {"days": [6, 7], "phases": ["sang", "chieu"], "req": ["hanh_safe"]},
		"pickup": "nhatamlanh", "pickup_label": "Nhà tạm lánh Bình Minh",
		"drop": "chohoa", "drop_label": "Chợ hoa Quảng An",
		"message": "“Em ơi, chị Hạnh đây. Hai mẹ con chị muốn đi xem hoa, đi bằng xe Bánh Mì.”", "slack": 1.8,
		"beats": [
			{"narr": "Chị Hạnh xắn tay áo đến tận khuỷu. Vết bầm đã ngả vàng, và chị không kéo tay áo xuống nữa."},
			{"say": "Chào em. Hai mẹ con chị khỏe rồi, em đừng lo. Đêm đầu ở đấy chị không ngủ được, vì yên quá. Con bé thì ngủ một mạch đến chín giờ."},
			{"choice": [
				{"t": "Chị định thế nào sau Tết ạ?", "fx": {"mood": 3, "kind": 1}, "then": [{"say": "Mấy chị ở nhà tạm lánh giúp chị làm đơn. Ra Giêng chị thuê một sạp nhỏ, treo quần áo trẻ con. Biển hiệu con bé vẽ."}]},
				{"t": "Trông chị khác hẳn.", "fx": {"mood": 3}, "then": [{"say": "Khác vì được ăn cơm nóng đấy em. Lâu lắm chị mới ăn mà không phải nghe ngóng cửa."}]},
			], "timeout": 10.0, "silent": {"fx": {"mood": 1}}},
			{"wait": "progress", "v": 0.5},
			{"narr": "Na chìa ra một cuộn giấy buộc dây thun. Trong tranh có ba người trên một cái xe màu đỏ, bên trên viết nắn nót từng chữ: BÁNH MÌ."},
			{"choice": [
				{"t": "Chú sẽ treo ở phòng chú, chỗ đẹp nhất.", "fx": {"mood": 5, "kind": 3, "flag": "co_tranh"}, "then": [{"narr": "“Đừng treo cạnh bếp nhé chú. Cháy đấy.”"}]},
				{"t": "Chú vẽ xấu lắm, sao cháu vẽ đẹp thế?", "fx": {"mood": 4, "flag": "co_tranh"}, "then": [{"narr": "“Tại chú chưa tập thôi.” Na nói, rất thông cảm."}]},
			], "timeout": 10.0, "silent": {"fx": {"mood": 1, "flag": "co_tranh"}}},
			{"wait": "stop", "max": 60.0},
			{"say": "Hôm ấy em không hỏi chị vì sao không đi sớm hơn. Chị nhớ nhất chuyện đấy."},
			{"fx": {"history": "Chở hai mẹ con chị Hạnh đi chợ hoa. Bé Na tặng bạn bức tranh."}},
		],
		"after": {"inc": "met_hanh"},
	},
	{
		"id": "medat_1", "char": "medat",
		"when": {"days": [4, 5], "phases": ["chieu"]},
		"pickup": "giapbat", "pickup_label": "Bến xe Giáp Bát",
		"drop": "benhvien", "drop_label": "Khoa mắt, khu bệnh viện Giải Phóng",
		"message": "Đạt nhắn: “Mẹ tao lên khám mắt. Tao kẹt ca, mày đón hộ tao nhé. Mẹ tao đội nón, xách cái làn đỏ.”", "slack": 1.7,
		"beats": [
			{"narr": "Người phụ nữ nhỏ thó đứng nép vào cột, ôm cái làn đỏ. Bà hỏi ba người xe ôm rồi mới đến bạn: “Cháu có phải bạn thằng Đạt không?”"},
			{"say": "Bác nhận ra cháu ngay. Nó gửi ảnh ba đứa về, bác để ở đầu giường."},
			{"choice": [
				{"t": "Đạt ở phòng là trụ cột đấy bác ạ.", "fx": {"mood": 4}, "then": [{"say": "Thế à? Ở nhà nó cũng thế. Mới mười bốn tuổi đã đòi sửa mái nhà."}]},
				{"t": "Bác đưa cái làn cháu treo cho.", "fx": {"mood": 2, "kind": 3}, "then": [{"say": "Ba chục trứng đấy cháu. Cháu mà phanh gấp là tối nay ba đứa ăn trứng cả tuần."}]},
			], "timeout": 9.0, "silent": {"fx": {"mood": -1}}},
			{"wait": "progress", "v": 0.3},
			{"say": "Bác hỏi thật nhé. Nó đi làm có cực không? Nó toàn bảo là khỏe."},
			{"choice": [
				{"t": "Đạt khỏe lắm bác, cái gì cũng tự làm.", "fx": {"mood": 1, "flag": "dat_mom_cover"}, "then": [
					{"if": "role.liar=dat", "then": [
						{"say": "Tự làm. Ừ. Bác sợ nhất hai chữ đấy."},
						{"say": "Cả tháng nay nó gọi về, không nghe tiếng máy trộn nào cả. Nó mất việc mà chắc chẳng nhờ ai câu nào.", "tags": ["dat", "viec"]},
					], "else": [
						{"say": "Nó giỏi thì bác biết. Bác chỉ hỏi: ở trên này có ai giúp được nó cái gì chưa?"},
						{"say": "Một mình khiêng cái tủ thì cũng khiêng được. Nhưng xước tường."},
					]},
				]},
				{"t": "Dạo này nó cũng vất vả bác ạ. Bác hỏi nó xem.", "fx": {"mood": 3, "kind": 3, "flag": "dat_mom_true"}, "then": [
					{"if": "role.liar=dat", "then": [
						{"say": "Bác biết mà. Cả tháng nay nó gọi về, chẳng nghe tiếng máy trộn nào.", "tags": ["dat", "viec"]},
						{"say": "Mất việc thì tìm việc. Bác chỉ sợ nó thà nhịn chứ không vay các cháu một bữa cơm."},
					], "else": [
						{"say": "Nó mà chịu than là bác mừng. Người chịu than là người còn coi mình là bạn."},
					]},
				]},
			], "timeout": 12.0, "silent": {"fx": {"mood": 0}, "then": [{"say": "Cháu không nói là bác hiểu rồi."}]}},
			{"wait": "progress", "v": 0.65},
			{"say": "Năm nó lên mười, cả xóm định sang lợp hộ cái mái. Nó đứng chặn ở cổng, bảo nhà cháu tự làm được. Hai mẹ con lợp ba ngày, dột mất hai năm."},
			{"choice": [
				{"t": "Đạt cho cả phòng mượn cái gì cũng được, chỉ không mượn lại.", "fx": {"mood": 4, "kind": 2, "rel": {"dat": 2}}, "then": [{"say": "Đấy. Cháu làm hộ bác một việc: hôm nào nhờ nó cái gì khó khó vào. Nhờ được người ta rồi nó mới dám nhờ lại."}]},
				{"t": "Thế cái mái bây giờ sao rồi bác?", "fx": {"mood": 4}, "then": [{"say": "Cả xóm sang lợp lại lúc nó lên Hà Nội. Đến giờ nó vẫn khoe là tay nó lợp bền."}]},
			], "timeout": 11.0, "silent": {"fx": {"mood": 2}}},
			{"wait": "stop", "max": 60.0},
			{"say": "Bao nhiêu tiền hả cháu?"},
			{"choice": [
				{"t": "Cháu không lấy tiền của bác đâu.", "fx": {"mood": 4, "kind": 4, "free_ride": true, "rel": {"dat": 8}}, "then": [{"say": "Thế cầm chục trứng. Không cầm là bác giận."}]},
				{"t": "Dạ bác cứ trả theo ứng dụng ạ.", "fx": {"mood": 0}, "then": [{"say": "Ừ, làm ăn phải thế. Đây, bác đếm sẵn rồi."}]},
			], "timeout": 10.0, "silent": {"fx": {"mood": 0}}},
			{"fx": {"flag": "medat_met", "history": "Đón mẹ Đạt lên Hà Nội khám mắt."}},
		],
		"after": {"flag": ["medat_met"], "inc": "met_medat"},
	},
	{
		"id": "son_date", "char": "son",
		"when": {"days": [5, 6], "phases": ["sang"]},
		"pickup": "trieukhuc", "pickup_label": "Ngõ khu trọ Triều Khúc",
		"drop": "hoguom", "drop_label": "Hồ Gươm, gần cầu Thê Húc",
		"message": "Sơn đặt xe, ghi chú: “Khách VIP. Tài xế làm ơn tắm rồi hãy đến.”", "slack": 1.4,
		"beats": [
			{"narr": "Sơn đứng đầu ngõ, áo sơ mi của Đạt, giày của ai đó. Nó nhìn trước nhìn sau rồi leo lên xe như ngôi sao trốn phóng viên."},
			{"say": "Hôm nay tao gặp Thảo. Tám tháng nhắn tin, đây là lần đầu gặp bằng xương bằng thịt. Tao đã tập cười trước gương, Đạt bảo thôi đừng."},
			{"choice": [
				{"t": "Run à?", "fx": {"mood": 4}, "then": [{"say": "Không. Tao chỉ quên mất họ của tao thôi."}]},
				{"t": "Sao mày nồng nặc thế?", "fx": {"mood": 4}, "then": [{"say": "Nước hoa phòng bên. Nó bảo xịt hai cái, tao nghe thành hai mươi."}]},
			], "timeout": 9.0, "silent": {"fx": {"mood": -1}, "then": [{"say": "Mày im thế tao càng run."}]}},
			{"wait": "progress", "v": 0.3},
			{"say": "Tao chuẩn bị rồi. Mười hai chủ đề nói chuyện, viết vào lòng bàn tay. Mày đọc hộ tao cái thứ năm, tao ra mồ hôi nhòe mất."},
			{"choice": [
				{"t": "Thứ năm là… “cá voi”?", "fx": {"mood": 5}, "then": [{"say": "Cá voi! Đúng rồi! Cá voi ngủ đứng, mày biết không? Đấy, con gái nào nghe mà không mê."}]},
				{"t": "Nhòe hết rồi, còn mỗi chữ “đừng”.", "fx": {"mood": 5}, "then": [{"say": "Đừng cái gì? Đừng cái gì hả mày? Cái đấy là cái quan trọng nhất!"}]},
			], "timeout": 10.0, "silent": {"fx": {"mood": 0}}},
			{"wait": "progress", "v": 0.6},
			{"say": "Hay thôi, tao cứ nói bừa? Nhưng tao nói bừa thì ra tao mất. Tao thì có gì mà nói."},
			{"choice": [
				{"t": "Rửa tay đi. Tám tháng nó thích là thích thằng nói bừa.", "fx": {"mood": 4, "kind": 3, "flag": "son_noi_bua"}, "then": [{"say": "…Ừ nhỉ. Dừng cho tao xin chai nước. Tao rửa cả mười hai chủ đề."}]},
				{"t": "Cứ theo bài mà đọc cho chắc.", "fx": {"mood": 2, "flag": "son_doc_bai"}, "then": [{"say": "Đúng. Một, thời tiết. Hai, sở thích. Ba… ba là mồ hôi."}]},
			], "timeout": 12.0, "silent": {"fx": {"mood": 0, "flag": "son_doc_bai"}}},
			{"wait": "stop", "max": 60.0},
			{"narr": "Một cô gái tóc ngắn đứng cạnh gốc lộc vừng, tay cầm hai cốc trà đá. Cô nhìn thấy Sơn, cười, mắt híp tịt lại."},
			{"if": "son_noi_bua", "then": [
				{"narr": "Từ xa bạn thấy Sơn nói một câu, vấp vào rễ cây, rồi nói tiếp trong lúc đang ngã. Cô gái cười gập cả người, đổ luôn một cốc trà. Hai người uống chung cốc còn lại."},
			], "else": [
				{"narr": "Sơn đứng nghiêm, liếc lòng bàn tay, nói rất to: “Hôm nay trời nhiều mây!” Cô gái ngửa mặt nhìn trời nắng chang chang, rồi cầm lấy tay nó đọc. Cô đọc đến chủ đề thứ năm thì ngồi thụp xuống cười."},
			]},
			{"fx": {"rel": {"son": 6}, "history": "Chở Sơn đi gặp Thảo lần đầu ở Hồ Gươm."}},
		],
		"after": {"flag": ["son_dated"], "inc": "met_son"},
	},
	{
		"id": "khoa_1", "char": "khoa",
		"when": {"days": [4, 5], "phases": ["toi"], "req": ["mai_met"]},
		"pickup": "toanhaDat", "pickup_label": "Cửa sau tòa Hoàng Kim",
		"drop": "mydinh", "drop_label": "Bến xe Mỹ Đình",
		"message": "“Đón em cửa sau ạ. Đừng bấm còi.”", "slack": 1.5, "direct_if_regular": false,
		"beats": [
			{"narr": "Một cậu thanh niên cao gầy bước ra từ cửa sau, áo khoác đen, không mang theo gì. Ánh đèn lướt qua mặt cậu: có một nốt ruồi ở cằm.", "tags": ["khoa"]},
			{"say": "Bến xe Mỹ Đình anh ạ. À mà… chưa chắc em đi đâu. Anh cứ chạy đến đấy đã."},
			{"wait": "progress", "v": 0.25},
			{"choice": [
				{"t": "Em là Khoa, con cô Mai ở Thái Bình phải không?", "fx": {"mood": 3, "kind": 3, "flag": "khoa_found"}, "then": [
					{"say": "…Sao anh biết tên em?"},
					{"say": "Mẹ em lên đây à? Ba hôm nay em ra bến xe nhìn chuyến về Thái Bình chạy, rồi lại quay vào."},
				]},
				{"t": "Em đi đâu mà không có hành lý?", "fx": {"mood": 1}, "then": [{"say": "Em ra xem xe chạy thôi. Tối nào có chuyến cuối em cũng ra."}]},
				{"t": "(Im lặng, chạy xe.)", "fx": {"mood": 1}},
			], "timeout": 12.0, "silent": {"fx": {"mood": 1}}},
			{"wait": "progress", "v": 0.55},
			{"if": "khoa_found", "then": [
				{"say": "Em nghỉ học rồi. Cả xóm góp tiền cho em đi thi, anh hiểu không? Giờ em về thì nhìn ai?"},
				{"choice": [
					{"t": "Mẹ em lên đây một mình với con gà luộc. Chẳng thấy cô nhắc gì đến bằng cấp.", "fx": {"mood": 5, "kind": 4, "flag": "khoa_self"}, "then": [
						{"narr": "Cậu quay mặt ra đường. Qua gương, bạn thấy vai cậu rung lên một lúc lâu."},
						{"say": "Mẹ em ở đâu hả anh? …Anh cho em số phòng được không?"},
					]},
					{"t": "Xóm góp tiền là vì quý em, không phải mua cổ phần.", "fx": {"mood": 5, "kind": 3, "flag": "khoa_self"}, "then": [
						{"say": "…Anh nói nghe buồn cười. Mà đúng. Anh cho em địa chỉ mẹ em đi."},
					]},
					{"t": "Em tự quyết thôi. Lớn rồi.", "fx": {"mood": 0}, "then": [{"say": "Vâng. Ai cũng bảo thế."}]},
				], "timeout": 13.0, "silent": {"fx": {"mood": 0}}},
			], "else": [
				{"say": "Anh có bao giờ muốn về mà không biết vào nhà thì nói câu gì trước không?"},
			]},
			{"wait": "stop", "max": 60.0},
			{"if": "khoa_self", "then": [
				{"narr": "Đến bến, cậu không xuống. “Anh quay lại Triều Khúc được không?” Bạn gọi hộ cậu một anh xe ôm quen, dặn đi chậm thôi."},
				{"fx": {"helped": true, "history": "Nhận ra Khoa nhờ nốt ruồi ở cằm, và nói cho cậu biết mẹ đang tìm."}},
			], "else": [
				{"narr": "Cậu đứng ở cổng bến, nhìn chuyến xe cuối nổ máy, rồi đi bộ ngược trở lại."},
				{"fx": {"history": "Chở một cậu khách cao gầy ra bến Mỹ Đình. Cậu không lên xe nào cả."}},
			]},
		],
		"clues": [{"id": "khoa", "k": ["khoa", "mẹ em", "cô mai", "thái bình"], "fx": {"flag": "khoa_found"}, "then": [{"say": "…Sao anh biết tên em?"}]}],
		"after": {"inc": "met_khoa"},
	},
]
const MEM := {
	"hung": {"crash": "Hôm trước cậu suýt cho tôi nằm đường. Hôm nay tôi vẫn gọi. Đừng để tôi tiếc.", "late": "Lần trước cậu đến muộn. Hôm nay tôi trừ hao rồi.", "good": "Lại là cậu. Tốt. Đỡ phải dặn."},
	"linh": {"crash": "Anh ơi hôm nay mình đi… thẳng thôi nha, đừng húc ai nữa.", "late": "Hôm trước em bị trừ năm chục thật đấy. Hôm nay mình bay nhé, à không, chạy nhanh thôi.", "good": "Em đặt xe mà cứ mong là anh. Trúng thật!"},
	"hanh": {"crash": "Em đỡ đau chưa? Hôm trước ngã xe chị cứ nghĩ mãi.", "late": "Không vội đâu em. Hôm trước muộn tí mà chị chẳng sao cả.", "good": "Thấy đúng biển số xe em, chị nhẹ cả người."},
	"mai": {"crash": "Hôm nọ va xe, cô lo cho cháu quá. Đi chậm thôi cháu nhé.", "late": "Cô già rồi, đến muộn một tí không sao cháu ạ.", "good": "May quá, lại gặp cháu. Cả Hà Nội cô quen mỗi cháu."},
	"thang": {"crash": "Hôm trước cậu làm móp thùng của tôi. Hôm nay tôi buộc hai lần dây rồi.", "late": "Lần trước muộn. Có người đợi đấy.", "good": "Lại cậu à. Được, chất hàng lên."},
	"bao": {"crash": "Cả nhà ơi! Tài xế hôm nọ tông xe đấy ạ! Clip đấy được bốn mươi view, cao nhất kênh!", "late": "Hôm trước đến muộn, bánh nguội, khách bỏ giỏ. Hôm nay anh em mình phục thù!", "good": "Cả nhà ơi, tài xế quốc dân đã trở lại! Vỗ tay!"},
}
const MEM_ORDER := ["crash", "late", "good"]
static func memory(char_id: String) -> String:
	if WildDirector.level() >= 1 and ContentWild.MEM.has(char_id) and int(Game.s.encounters.get(char_id, 0)) > 0 and not Game.flag("w_mem_" + char_id):
		Game.set_flag("w_mem_" + char_id)
		return ContentWild.MEM[char_id]
	var again := ContentLink.dejavu(char_id)
	if again != "":
		return again
	var last: Dictionary = Game.s.get("last", {}).get(char_id, {})
	if last.is_empty() or not MEM.has(char_id):
		return ""
	for k in MEM_ORDER:
		if last.get(k, false):
			return MEM[char_id][k]
	return ""
const FACTS := {
	"hung": [["hung_busstop", "Người lái từng thấy ông ngồi một mình ở bến xe buýt."], ["hung_son_named", "Ông đã kể về con trai tên Minh nấu phở gần ga, mười năm không gặp."], ["hung_sign", "Ông vừa nghỉ việc vì không chịu ký giấy khống nợ lương sáu mươi hai người thợ."], ["hung_reunite_try", "Ông đã bước vào quán phở của con trai."], ["hung_sign", "Mười hai năm trước ông từng ký một tờ giấy khống như thế, đến giờ vẫn day dứt."]],
	"linh": [["linh_debt", "Người lái đã biết Linh vay nợ qua ứng dụng."], ["linh_boss", "Người lái từng đóng vai trưởng phòng của Linh khi mẹ cô gọi."], ["linh_tell", "Linh đang định nói thật với mẹ trước Tết."], ["linh_skip_karaoke", "Linh đã không đến karaoke, xin làm lại ở quán lẩu."]],
	"hanh": [["xe_banh_mi", "Bé Na, con gái chị, đặt tên xe của người lái là Bánh Mì."], ["hanh_bruise", "Người lái đã lờ mờ biết chị bị chồng đánh."], ["hanh_knows_shelter", "Người lái đã kể cho chị về nhà tạm lánh Bình Minh."], ["hanh_safe", "Chị và con đang ở nhà tạm lánh, an toàn."]],
	"mai": [["mai_neighbor", "Cô biết con trai làm ở karaoke Hoàng Kim."], ["khoa_self", "Khoa đã tự tìm đến phòng trọ gặp mẹ."]],
	"medat": [["role.liar=dat", "Bác đoán Đạt đã mất việc cả tháng nay."], ["role.liar=son", "Bác thấy Đạt gầy đi, đoán là nó nhịn ăn để gửi tiền về."]],
	"son": [["lent_son", "Sơn đang nợ người lái 200 nghìn."], ["went_tatnien", "Ba đứa vừa đi lẩu tất niên với nhau."], ["son_t_known", "Người lái biết Sơn dính tới người tên T."], ["son_noi_bua", "Người lái khuyên Sơn vứt bài soạn đi, cứ là chính mình khi gặp Thảo."]],
	"khoa": [["khoa_found", "Người lái đã gọi đúng tên Khoa và nói mẹ đang đi tìm."]],
}
static func facts(char_id: String) -> Array:
	var out: Array = []
	var n: int = int(Game.s.encounters.get(char_id, 0))
	if n > 1:
		out.append("Đây là lần thứ %d hai người đi cùng xe." % n)
	var last: Dictionary = Game.s.get("last", {}).get(char_id, {})
	if last.get("crash", false): out.append("Chuyến trước người lái có va chạm.")
	if last.get("late", false): out.append("Chuyến trước người lái đến muộn.")
	if WildDirector.level() >= 1: out.append("Người lái đang nổi tiếng trên mạng vì hay tông xe, dân mạng gọi là “%s”." % WildDirector.nick())
	for f in FACTS.get(char_id, []):
		if Story.cond(f[0]): out.append(f[1])
	return out
const ROOM_TALK := [
	["co_tranh", "Sơn đứng ngắm bức tranh dán trên tường: “Đứa nào vẽ mày đẹp hơn người thật thế?”"],
	["tamnga_done", "Sơn đọc bình luận trên mạng rồi hét lên: “Có ông kể đi đẻ bằng xe ôm! Biển số là xe mày này!”"],
	["hung_sign", "Chậu xương rồng của ông Hưng nằm trên bậu cửa sổ. Đạt lặng lẽ xoay nó về phía có nắng."],
	["lua_met", "Đạt bóc mớ rau trong túi bạn: “Rau đay à? Ai cho mà tươi thế?”"],
	["xe_banh_mi", "Sơn hỏi sao trên bình xăng có miếng dán hình con gấu. Bạn bảo xe tên là Bánh Mì. Không ai cười."],
	["met_bao", "Sơn mở điện thoại: “Mày lên sóng rồi này. Mười bảy người xem, có mười sáu người hỏi giá bánh.”"],
	["linh_boss", "Bạn kể chuyện đóng vai trưởng phòng. Sơn giơ tay: “Trưởng phòng cho em ứng lương.”"],
	["fines>=1", "Đạt nhìn tờ biên bản trên bàn, không nói gì, chỉ đẩy bát mì sang phía bạn."],
	["hanh_bruise", "Bạn hỏi Đạt ở gần đây có chỗ nào giúp phụ nữ bị đánh không. Đạt nghĩ rồi nói: “Có. Nhà tạm lánh Bình Minh, tao từng sơn cổng chỗ đấy.”"],
]
static func room_line() -> String:
	var told: Array = Game.s.get("room_told", [])
	for x in ContentLink.ROOM_TALK + ContentMore.ROOM_TALK + ROOM_TALK:
		if not x[0] in told and Story.cond(x[0]):
			told.append(x[0])
			Game.s.room_told = told
			return x[1]
	return ""
const NEWS := [
	["tamnga_done", "Anh Tâm", "Mẹ tròn con vuông rồi em ơi! Ba cân hai! Vợ anh đòi đặt tên ở nhà cho bé là Ôm. Anh đang can."],
	["linh_skip_karaoke", "Linh", "Anh ơi quán nhận em lại rồi. Bà chủ mắng em một trận rồi bắt em ăn hai bát cơm."],
	["hung_sign", "Ông Hưng", "Hồ sơ đã nộp. Cán bộ hỏi tôi có chắc không. Tôi bảo ba mươi năm nay chưa bao giờ chắc thế."],
	["hung_reunite_try", "Ông Hưng", "Nó không nói gì. Nó cho tôi thêm một quả trứng."],
	["khoa_self", "Cô Mai", "Cháu ơi thằng Khoa nó về với cô rồi. Nó ăn hết nửa con gà. Cô cảm ơn cháu nhiều lắm."],
	["hanh_safe", "Chị Hạnh", "Chị với con ổn em nhé. Con bé hỏi Bánh Mì có khỏe không."],
	["lua_reunion", "Anh Việt", "Mẹ anh cứ sờ mặt anh rồi bảo sao già thế. Anh 54 tuổi rồi em ạ."],
	["son_dated", "Số lạ", "Chào anh, em là Thảo, phụ xe buýt tuyến 32. Anh cho em hỏi cá voi ngủ đứng là thật ạ? Anh Sơn không chịu nói sang chuyện khác."],
	["thang_reveal", "Ông Thắng", "Bọn trẻ hỏi chú xe ôm. Rảnh thì qua. Không rảnh cũng qua."],
]
static func news() -> Array:
	var sent: Array = Game.s.get("news", [])
	var out: Array = []
	for x in ContentLink.NEWS + ContentMore.NEWS + NEWS:
		var key: String = x[0] + "/" + x[1]
		if out.size() < 2 and not key in sent and Story.cond(x[0]):
			sent.append(key)
			out.append([x[1], x[2]])
	Game.s.news = sent
	return out
static func events(L: String, liar: String) -> Array:
	var evs: Array = []
	evs.append({"id": "d1_xuong", "day": 1, "phase": "chieu", "at": "start", "title": "Tin nhắn nhóm “Chuyền may số 4”",
		"lines": ["Anh Thành tổ trưởng: “Anh em ơi, chủ mới mua lại xưởng rồi. Mùng 10 mở máy. Ai về làm thì báo anh trước Tết.”",
			"Hôm xưởng đóng cửa, cả chuyền đứng ngoài cổng, không ai nói gì. Tối đó bạn gọi về nhà, bảo dạo này nhiều đơn lắm."],
		"options": [
			{"t": "“Anh ghi tên em nhé.”", "fx": {"flag": "xuong_ve", "history": "Đăng ký quay lại xưởng may ra Giêng."}, "after": ["Anh Thành thả một trái tim. Bạn nhìn cái mũ bảo hiểm treo trên ghi đông, tự nhiên thấy hơi có lỗi với nó."]},
			{"t": "“Em chạy xe quen rồi anh ạ.”", "fx": {"flag": "xuong_khong", "history": "Quyết định không quay lại xưởng may."}, "after": ["“Ừ, thế hôm nào anh gọi mày chở nhé.” Bạn cất điện thoại, thấy nhẹ đi một chút, và cũng hơi sợ."]},
			{"t": "“Để em nghĩ thêm.”", "fx": {}, "after": ["Trong nhóm đã có mười một người báo tên. Bạn đếm hai lần."]},
		]})
	evs.append({"id": "d3_hang", "day": 3, "phase": "chieu", "at": "start", "title": "Tin nhắn từ số lạ",
		"lines": ["…6868: “Chạy xe hả em. Có túi đồ gửi từ Hoàng Kim sang Giáp Bát, anh trả một triệu rưỡi. Đừng mở, đừng hỏi. — T.”",
			"Một triệu rưỡi. Bằng gần năm ngày chạy xe. Đủ cả vé về quê lẫn tiền nhà."],
		"options": [
			{"t": "Nhận chở (được 1.500.000đ).", "fx": {"money": 1500000, "reason": "Chở túi đồ cho T.", "flag": ["t_carry", "seen_6868"], "skip_to": 14 * 60 + 20, "history": "Chở một túi đồ không rõ là gì cho người tên T."},
				"after": ["Cái túi nhẹ hơn bạn nghĩ. Người nhận không nhìn mặt bạn, chỉ nhìn biển số xe.", "Tiền vào ví ngay. Suốt buổi chiều, bạn cứ thấy lưng mình lành lạnh."]},
			{"t": "Từ chối: “Không rõ là gì thì em không chở.”", "fx": {"flag": "seen_6868"}, "after": ["Bên kia gửi lại một chữ “ok”. Rồi ảnh đại diện biến mất."]},
			{"t": "Không trả lời, chụp lại màn hình.", "fx": {"flag": ["seen_6868", "t_shot"], "history": "Chụp lại tin nhắn của số đuôi 6868."}, "after": ["Bạn không biết để làm gì. Chỉ thấy là nên giữ."]},
		]})
	evs.append({"id": "d5_hang2", "day": 5, "phase": "chieu", "at": "start", "req": "t_carry", "title": "Tin nhắn từ số lạ",
		"lines": ["…6868: “Hôm trước được việc. Tối nay chuyến nữa, hai triệu. Em ở phòng 204 Triều Khúc nhỉ.”"],
		"options": [
			{"t": "Đem hết tin nhắn ra công an phường.", "fx": {"flag": ["t_carry_told", "t_reported"], "money": -1500000, "reason": "Nộp lại tiền của T.", "skip_to": 15 * 60, "helped": true, "history": "Ra phường kể hết chuyện chở túi đồ, nộp lại tiền."},
				"after": ["Anh trực ban ghi ba trang giấy, rồi rót cho bạn cốc nước. “Em ra đây trước khi bọn anh tìm em, thế là khác nhiều đấy.”", "Bạn nộp lại một triệu rưỡi. Ra khỏi cổng, bạn thở một hơi dài như vừa lên khỏi mặt nước."]},
			{"t": "Chở nốt chuyến này rồi thôi (được 2.000.000đ).", "fx": {"flag": "t_carry2", "money": 2000000, "reason": "Chở túi đồ cho T.", "skip_to": 14 * 60 + 20},
				"after": ["Bạn tự bảo đây là chuyến cuối. Hôm trước bạn cũng bảo thế."]},
			{"t": "Chặn số.", "fx": {}, "after": ["Danh sách chặn có một dòng. Bạn nhìn ra cửa sổ phòng 204 lâu hơn mọi hôm."]},
		]})
	evs.append({"id": "d5_medat", "day": 5, "phase": "toi", "at": "end", "req": "medat_met", "title": "Phòng 204 có khách",
		"lines": ["Mở cửa ra đã thấy mùi trứng rán hành. Mẹ Đạt ngồi giữa phòng, chỉ huy cả ba đứa dọn chỗ. Đây là lần đầu cái phòng này được quét gầm đệm.",
			"Bà gắp cho mỗi đứa một miếng, đến lượt Đạt thì gắp hai." if liar != "dat" else "Bà gắp cho Đạt hai miếng, rồi nói như nói chuyện thời tiết: “Mất việc thì nhờ bạn tìm hộ. Ngồi cạnh hai đứa bạn mà làm như ở đảo hoang.”",
			"Đạt đỏ tai. Nó gắp trả bạn miếng trứng, nghĩ thế nào lại gắp về."],
		"options": [
			{"t": "“Đạt, mai mày dạy tao trát lại cái góc tường dột nhé.”", "fx": {"rel": {"dat": 10}, "flag": "dat_mom_ok"}, "after": ["Đạt nhìn góc tường, rồi nhìn bạn. “Ừ. Mà… hôm nào mày đi hỏi việc thì hỏi hộ tao một chỗ.” Mẹ nó quay đi rửa bát, rửa rất kỹ một cái bát.", "Đấy là lần đầu tiên trong hai năm, Đạt nhờ ai một việc."]},
			{"t": "Kể chuyện cười cho bữa cơm bớt nặng.", "fx": {"rel": {"dat": 5, "son": 5}}, "after": ["Sơn hùa theo, kể nó từng giao nhầm bó hoa cưới vào đám giỗ. Mẹ Đạt cười đến rơi cả đũa. Đạt kể thêm vụ nó xây nhầm cái cửa sổ thành cửa chính."]},
			{"t": "Rủ Sơn ra ngoài, để hai mẹ con nói chuyện.", "fx": {"rel": {"dat": 8, "son": 2}, "flag": "dat_mom_ok"}, "after": ["Hai đứa ngồi trên bậc cầu thang, chia nhau quả trứng luộc. Lát sau Đạt thò đầu ra: “Vào đi, tao nhờ chúng mày cái này.” Sơn đánh rơi nửa quả trứng."]},
		]})
	evs.append({"id": "d6_nga", "day": 6, "phase": "sang", "at": "start", "req": "nights>=4", "title": "Sáng hai mươi chín",
		"lines": ["Bạn nhớ đèn xanh. Nhớ mình chớp mắt một cái. Rồi là trần nhà màu trắng, và mùi thuốc sát trùng.",
			"“Kiệt sức, ngủ gật, tự ngã. Chưa gãy cái nào là may.” Bác sĩ lật tờ giấy. “Cậu chạy mấy đêm rồi?”"],
		"options": [
			{"t": "Nằm lại theo lời bác sĩ.", "fx": {"flag": "nam_vien", "end": true, "history": "Ngã xe vì chạy đêm quá sức, nằm viện từ sáng 29."}},
			{"t": "Xin ký giấy ra viện, đi chạy tiếp (viện phí 400.000đ, sức rất yếu).", "fx": {"money": -400000, "reason": "Viện phí", "energy": -45, "flag": "tron_vien"}, "after": ["Cô y tá đưa giấy cho bạn ký, không vui. “Tết năm nào cũng có mấy cậu như cậu. Ký xong rồi mùng hai lại vào.”"]},
		]})
	for t in [true, false]:
		evs.append({"id": "d6_bo" + ("a" if t else "b"), "day": 6, "phase": "toi", "at": "start", "req": "mom_truth" if t else "!mom_truth", "title": "{Bo} gọi",
			"lines": ["{Bo} chưa bao giờ tự gọi cho bạn. Màn hình rung mười giây, cái trán của {bo} hiện ra trước, rồi mới tới mặt.",
				"“{Me} mày kể rồi. Chạy xe ôm thì chạy xe ôm. Ngày xưa {bo} thồ gạch, vai này vẫn còn cái chai.”" if t else "“Hôm nào mày gọi về {bo} cũng nghe tiếng còi xe. Xưởng may nào mà lắm còi thế?” {Bo} ho một tiếng. “{Bo} biết từ hồi tháng mười một rồi.”"],
			"options": [
				{"t": "“Con sợ {bo} {me} thất vọng.”", "fx": {"flag": ["bo_biet", "mom_truth"], "rel": {"me": 5}, "history": "{Bo} gọi. Hai {bo} con nói chuyện được bốn phút, dài nhất từ trước đến giờ."},
					"after": ["{Bo} nhìn đi chỗ khác. “Thất vọng cái gì. Có đứa ở xa mà vẫn sợ nhà buồn là được rồi.”", "“Thôi, tốn tiền điện thoại.” {Bo} nói thế, nhưng năm phút sau mới tắt."]},
				{"t": "“Hồi đó {bo} có nói dối nhà không?”", "fx": {"flag": ["bo_biet", "mom_truth"], "rel": {"me": 5}, "history": "{Bo} kể chuyện từng giấu nhà đi thồ gạch."},
					"after": ["{Bo} cười, cái cười rất hiếm. “Có. Bảo bà nội là đi học nghề mộc. Đến lúc vai bầm tím, bà nội bôi cho cao, không hỏi câu nào.”", "Hóa ra nhà bạn ba đời đều giấu nhau như thế."]},
				{"t": "Hỏi {bo} uống thuốc chưa, rồi nói sang chuyện khác.", "fx": {"rel": {"me": 1}}, "after": ["“Uống rồi.” Hai {bo} con ngồi nhìn nhau qua màn hình thêm một lúc, chẳng ai biết tắt trước."]},
			]})
	evs.append({"id": "d6_luong", "first": true, "day": 6, "phase": "toi", "at": "end", "req": "hung_wage", "title": "Tiếng chuyển khoản",
		"lines": ["Mười giờ đêm, điện thoại của %s kêu ting. Nó nhìn màn hình, đưa cho Sơn xem, rồi lại lấy về nhìn tiếp." % L if L != "Sơn" else "Mười giờ đêm, điện thoại của Sơn kêu ting. Nó nhìn màn hình, đưa cho Đạt xem, rồi lại lấy về nhìn tiếp.",
			"Lương tháng mười một. Lương tháng mười hai. Nội dung chuyển khoản: “trả nợ lương theo hồ sơ số 41”."],
		"options": [
			{"t": "“Ông khách của tao đấy.”", "fx": {"rel": {liar: 12}, "flag": "luong_ve", "rent_cut": 300000, "history": "Lương bị nợ của %s đã về, nhờ tập hồ sơ của ông Hưng." % L},
				"after": ["%s ngồi xuống đệm, ôm đầu cười. Rồi nó góp luôn ba trăm nghìn tiền nhà, thay cho phần của bạn." % L]},
		]})
	evs.append({"id": "d6_sonve", "day": 6, "phase": "toi", "at": "end", "req": "son_dated", "title": "Cái Tết của Sơn",
		"lines": ["Đạt ngủ rồi. Sơn vẫn ngồi lướt vé xe, lướt xuống rồi lại lướt lên.",
			"“Tao không về đâu. Bố tao có nhà mới, mẹ tao cũng có nhà mới. Bên nào cũng xếp cho tao cái giường gấp. Tao sáu mươi hai cân, giường gấp chịu sáu mươi. Năm ngoái nó gập tao lại như cái bánh cuốn.”"],
		"options": [
			{"t": "“Về quê tao. Nhà tao không có giường gấp, mày nằm đất với tao.” (vé 300.000đ)", "if": "ve_bought && money>=300000", "fx": {"money": -300000, "reason": "Vé xe cho Sơn", "rel": {"son": 20}, "flag": "bring_son", "helped": true, "history": "Rủ Sơn về quê ăn Tết."},
				"after": ["“Nằm đất thì không gập được.” Sơn đứng dậy xếp ba lô luôn, nhét cả cái gối, sợ sáng mai bạn đổi ý."]},
			{"t": "“Ở lại thì ở với tao. Hai đứa trông phòng.”", "if": "!ve_bought", "fx": {"rel": {"son": 12}, "flag": "o_lai_son"}, "after": ["“Ừ. Tao nấu bánh chưng cho.” Sơn chưa bao giờ nấu bánh chưng. Cả hai cùng biết thế."]},
			{"t": "“Hay gọi thử cho mẹ mày đi.”", "fx": {"rel": {"son": 5}, "flag": "son_goi_me"}, "after": ["Nó gọi luôn. Một phút sau nó cúp máy, vẻ mặt choáng váng: “Mẹ tao bảo mua giường mới từ tháng Chín rồi. Chịu được một trăm cân. Hỏi tao béo đến đâu rồi.”"]},
		]})
	evs.append({"id": "d6_congan", "day": 6, "phase": "toi", "at": "end", "req": "t_carry && !t_carry_told", "title": "Tiếng gõ cửa",
		"lines": ["Mười một giờ đêm. Hai anh công an mặc sắc phục đứng ở cửa phòng 204, nói nhỏ để khỏi làm phiền hàng xóm.",
			"“Camera ở Giáp Bát ghi được biển số xe của em. Em cho bọn anh hỏi về mấy túi đồ.” Trong túi là giấy tờ tùy thân của những người vay nợ."],
		"options": [
			{"t": "Kể hết, đưa cả điện thoại.", "fx": {"flag": ["t_carry_told", "t_reported"], "refund": true, "history": "Khai hết với công an chuyện chở đồ cho T., nộp lại tiền."},
				"after": ["Ba giờ sáng bạn mới về. Tiền phải nộp lại. Anh công an tiễn ra cổng: “Lần sau có đứa nào trả nhiều tiền mà dặn đừng hỏi, thì hỏi.”"]},
			{"t": "“Em không biết gì hết.”", "fx": {"flag": "bi_giu", "end": true, "refund": true, "history": "Bị mời về phường đêm 29 vì chở đồ cho T."}},
		]})
	evs.append({"id": "d7_lua", "day": 7, "phase": "sang", "at": "start", "req": "lua_met && !ve_bought", "title": "Cuộc gọi từ chợ Long Biên",
		"lines": ["Cô hàng nước ở chợ gọi hộ, giọng oang oang: “Cháu xe ôm phải không? Bà Lựu bảo tối nay ra bãi giữa ăn canh cua! Bà không biết bấm máy!”",
			"Tiếng bà Lựu vọng vào từ xa: “Bảo nó mặc ấm vào!”"],
		"options": [
			{"t": "“Cháu ra ạ!”", "fx": {"flag": "an_tet_lua", "history": "Nhận lời ra bãi giữa ăn canh cua với bà Lựu đêm ba mươi."}, "after": ["“Nó ra! Nó bảo nó ra!” Đầu bên kia hét lên với cả cái chợ."]},
			{"t": "“Cháu bận mất rồi, cháu chúc Tết bà ạ.”", "fx": {}, "after": ["“Thế để phần nhé.” Bạn nghe bà nói. Bà lúc nào cũng để phần."]},
		]})
	return evs
static func special_ending() -> Dictionary:
	var f := func(k): return Game.flag(k)
	if f.call("nam_vien"):
		var out := ["Đêm ba mươi ở phòng bệnh có bốn người, một cành đào nhựa và cái ti vi bé bằng quyển vở."]
		out.append("Đạt và Sơn mang cháo vào, cãi nhau xem đứa nào làm đổ mất nửa cặp lồng." if int(Game.s.rel.get("dat", 0)) + int(Game.s.rel.get("son", 0)) >= 20 else "Đạt ghé qua, để lại hộp cháo ở đầu giường lúc bạn đang ngủ.")
		if f.call("hanh_safe"): out.append("Bé Na gửi vào một bức tranh: cái xe Bánh Mì đang quấn băng.")
		if f.call("hung_reunite_try"): out.append("Ông Hưng đến, đặt cặp lồng phở xuống, kéo ghế ngồi. Ông không hỏi gì, nhưng ngồi đến hết giờ thăm.")
		if f.call("lua_met"): out.append("Bà Lựu nhờ người gửi vào một mớ rau đay và lời nhắn: ăn đi cho lại sức.")
		out.append("Bạn gọi về nhà, định nói là đang trực ca. Rồi bạn quay điện thoại cho {me} thấy cái ống truyền, và nói thật.")
		out.append("{Me} khóc một lúc, rồi bảo: “Tiền kiếm lúc nào chẳng được. Con thì {me} có một.”")
		return {"title": "Giao thừa ở phòng bệnh", "scenes": [["vien", {}]], "lines": out}
	if f.call("bi_giu"):
		var out := ["Bạn ngồi ở phòng trực đến chiều ba mươi. Ngoài cửa sổ, người ta treo cờ dọc cả phố.",
			"Rồi bạn cũng kể, từ tin nhắn đầu tiên. Kể xong thấy câu chuyện ngắn hơn mình tưởng, và mình thì dại hơn mình tưởng."]
		if Game.s.promises.get("ve", false):
			out.append("Chuyến xe về quê rời bến lúc bốn giờ. Cái vé vẫn nằm trong túi áo bạn.")
		out.append("Gần giao thừa, anh trực ban bóc cái bánh chưng, đẩy sang cho bạn một góc. “Em là người chở, không phải người bày ra. Ra Giêng nhớ đến đúng hẹn.”")
		out.append("Bạn gọi về nhà bằng máy bàn của phường. {Me} chỉ hỏi: “Con đã ăn gì chưa?”")
		return {"title": "Đêm ba mươi ở phường", "scenes": [["phuong", {}]], "lines": out}
	if f.call("an_tet_lua") and not Game.s.promises.get("ve", false):
		var out := ["Đêm ba mươi, bạn dắt xe xuống bãi giữa. Căn nhà nổi của bà Lựu buộc vào gốc sung bằng sợi thừng to, bên trong thắp một ngọn đèn vàng.",
			"Nồi canh cua rau đay bốc khói. Bà múc cho bạn bát đầu tiên, múc cả phần gạch cua."]
		out.append("Anh Việt húp một thìa rồi bỏ thìa xuống, quay ra sông rất lâu. Ba mươi năm, vị vẫn y như thế." if f.call("lua_reunion") else "Trên bàn vẫn có một cái bát úp. Bà không giải thích, bạn cũng không hỏi. Hai bà cháu ngồi ăn cạnh cái bát ấy.")
		out.append("Mười hai giờ, pháo hoa nổ bên kia sông, in xuống nước thành hai lần pháo hoa. Bạn gọi video về nhà, bà Lựu ghé vào màn hình: “Cô yên tâm, nó ăn hai bát rồi!”")
		return {"title": "Nồi canh cua bên bãi giữa", "scenes": [["bai_giua", {"viet": f.call("lua_reunion")}]], "lines": out}
	return {}
const MORE := [
	["bring_son", true, "Sơn ngồi ghế bên cạnh, ôm hộp mứt mua bằng mấy đồng cuối cùng. Đến nhà, {me} dúi vào tay nó cái chăn dày nhất: “Con là Sơn phải không? Vào đây, rét.”"],
	["bo_biet", null, "{Bo} bảo em gái ghi vào sổ gia đình, mục nghề nghiệp của bạn: “lái xe, chở người”."],
	["co_tranh", false, "Trên tường, bên cạnh tờ lịch chỉ còn một tờ, là bức tranh cái xe màu đỏ tên Bánh Mì."],
	["dat_mom_ok", false, "Mẹ Đạt gửi lên một vại dưa hành, dán tờ giấy: “Ba đứa ăn chung”."],
	["o_lai_son", false, "Sơn nhận trông nồi bánh rồi ngủ quên hai lần. Một nửa số bánh thành cháo nếp nhân đỗ, vẫn ăn hết sạch."],
]
static func trade_line() -> String:
	if Game.flag("nam_vien"): return "Ra Giêng bạn vẫn chạy xe, nhưng mười một giờ đêm là tắt ứng dụng."
	if Game.flag("xuong_ve"): return "Mùng 10 bạn về lại chuyền may số 4. Chiều nào tan ca, bạn vẫn bật ứng dụng thêm hai tiếng. Có những chuyện chỉ nghe được khi ngồi quay lưng lại."
	if Game.flag("xuong_khong"): return "Mùng bốn bạn bật ứng dụng. Cuốc đầu năm là một cô bé đi chúc Tết bà. Lần này nếu ai hỏi, bạn nói luôn: tôi chạy xe ôm."
	return "Anh Thành nhắn hỏi thêm lần nữa chuyện về xưởng. Bạn trả lời: để hết rằm em tính."
const EPI := [
	["hung_wage", "Sáu mươi hai người thợ nhận đủ lương trước giao thừa. Ông Hưng giữ lại một bản danh sách, có chữ ký của từng người. Đấy là tập giấy duy nhất ông mang theo khi nghỉ việc."],
	["hung_sign && !hung_wage", "Hồ sơ của ông Hưng được thụ lý. Ra Giêng, những người thợ đầu tiên được gọi lên nhận lương."],
	["linh_told && linh_boss", "Linh kể hết cho mẹ nghe bên bếp lửa. Chú công an xã chở cô xuống huyện làm đơn. Mẹ cô vẫn tiếc ông trưởng phòng kế toán vui tính."],
	["linh_told && !linh_boss", "Linh kể hết cho mẹ nghe bên bếp lửa. Chú công an xã chở cô xuống huyện làm đơn. Đêm đó cô ngủ mười hai tiếng."],
	["co_tranh", "Sạp quần áo trẻ con của chị Hạnh mở mùng tám. Biển hiệu vẽ một cái xe máy đỏ, tên sạp là Bánh Mì, nên ngày nào cũng có người vào hỏi mua bánh mì."],
	["khoa_self && !khoa_home", "Khoa về quê với mẹ. Cả xóm sang chơi, không ai hỏi chuyện học. Ông trưởng xóm bảo: “Tiền góp là cho mày đi, không phải để mày trả.”"],
	["son_noi_bua", "Sơn và Thảo hẹn hò trên tuyến xe buýt 32, từ bến đầu đến bến cuối. Hôm nào Sơn cũng ngủ quên trên vai cô, và lần này không ai gọi nó dậy."],
	["son_doc_bai", "Thảo soạn lại cho Sơn mười hai chủ đề mới, viết vào giấy cứng cho khỏi nhòe. Chủ đề nào cũng là cá voi."],
	["son_goi_me", "Sơn về ăn Tết với mẹ ba ngày, gửi vào nhóm mười một tấm ảnh cái giường mới. Tấm nào cũng chỉ có cái giường."],
	["dat_mom_true", "Hôm mẹ mổ mắt, Đạt nhắn vào nhóm phòng: “Đứa nào rảnh trông hộ tao một ca.” Cả hai đứa cùng đến, cãi nhau xem ai được trông."],
	["dat_mom_cover", "Mẹ Đạt mổ mắt xong mới gọi cho con. “Mẹ tự lo được.” Đạt nghe câu ấy, lần đầu tiên hiểu nghe nó khó chịu thế nào."],
	["t_carry_told", "Nhờ mấy tin nhắn trong máy bạn, công an trả lại giấy tờ cho hơn hai chục người. Có người trong số đó đi xe bạn mà không hề biết."],
	["tron_vien", "Mùng hai bạn vào viện thật. Cô y tá hôm trước chỉ nói một câu: “Tôi bảo mà.”"],
]
static func voice_narr() -> Array:
	var out: Array = (ROOM_TALK + ContentMore.ROOM_TALK).map(func(x): return x[1]) + MORE.map(func(x): return x[2]) + (EPI + ContentMore.EPI).map(func(x): return x[1])
	for f in ["nam_vien", "xuong_ve", "xuong_khong", ""]:
		Game.s.flags = {f: true}
		out.append(trade_line())
	for set_ in [["nam_vien", "hanh_safe", "hung_reunite_try", "lua_met"], ["bi_giu"], ["an_tet_lua", "lua_reunion"], ["an_tet_lua"]]:
		for hi in [0, 40]:
			Game.s.flags = {}
			for f in set_: Game.s.flags[f] = true
			Game.s.promises.ve = "bi_giu" in set_
			Game.s.rel.dat = hi
			out.append_array(special_ending().lines)
	Game.s.flags = {}
	return out
#== ContentLink
class_name ContentLink
extends RefCounted
const ENCOUNTERS := [
	{
		"id": "gio_duc", "char": "lap",
		"when": {"days": [5, 6], "phases": ["sang", "chieu"], "req": ["done_dung_gio", "lua_met"]},
		"pickup": "gahanoi", "pickup_label": "Ga Hà Nội",
		"drop": "caulongbien", "drop_label": "Bãi giữa, chân cầu Long Biên",
		"message": "“Có một ca khó. Đồng hồ treo tường, chậm sáu tiếng. Chủ nhà bán rau. Mang tôi đến.”", "slack": 1.7, "big_tip": 40000,
		"beats": [
			{"narr": "Ông Lập ôm một cái hộp gỗ đựng đồ nghề. Hôm nay ông chỉ đeo hai cái đồng hồ."},
			{"say": "Chào cậu. Hôm nay tôi đi làm, tạm gọi là thế. Có một bà hay bán rau cho người gác cổng ga. Người gác cổng bảo ở đấy có ông già rảnh. Tôi không rảnh. Tôi về hưu."},
			{"choice": [
				{"t": "Có phải bà Lựu không ông?", "fx": {"mood": 4}, "then": [{"say": "Cậu quen à? Thành phố này nhỏ thật. Hay cậu đi nhiều quá."}]},
				{"t": "Chậm sáu tiếng thì hỏng nặng rồi ạ.", "fx": {"mood": 2}, "then": [{"say": "Lạ ở chỗ ấy. Đồng hồ hỏng thì chậm lung tung. Cái này chậm đúng sáu tiếng, mười năm không sai."}]},
			], "timeout": 9.0},
			{"wait": "progress", "v": 0.35},
			{"say": "Đêm qua tôi nghĩ mãi. Pin tốt, bánh răng tốt. Thế thì ai làm nó chậm?"},
			{"choice": [
				{"t": "Con trai bà ở Đức. Bên ấy chậm hơn mình sáu tiếng.", "fx": {"mood": 7, "kind": 2, "flag": "gio_duc_doan"}, "then": [
					{"narr": "Ông Lập không nói gì qua hết hai cột đèn."},
					{"say": "Thế thì nó không hỏng. Nó là cái đồng hồ đúng nhất tôi từng nghe."},
				]},
				{"t": "Hay bà vặn nhầm ạ?", "fx": {"mood": 1}, "then": [{"say": "Người ta nhầm năm phút. Không ai nhầm sáu tiếng suốt mười năm."}]},
			], "timeout": 11.0, "silent": {"fx": {"mood": 1}}},
			{"wait": "progress", "v": 0.75},
			{"say": "Bốn mươi năm tôi chỉnh giờ cho cả nhà ga. Chưa bao giờ hỏi ai muốn nó chỉ giờ ở đâu."},
			{"wait": "stop", "max": 60.0},
			{"if": "gio_duc_doan", "then": [
				{"narr": "Bà Lựu chùi tay vào tạp dề, chỉ lên tường. Ông Lập nhìn cái đồng hồ, lau mặt kính, rồi đóng hộp đồ nghề lại."},
				{"say": "Không phải sửa. Tôi chỉ lên dây. Bà cứ để nó như thế."},
			], "else": [
				{"narr": "Ông với tay định vặn kim. Bà Lựu kêu lên: “Ấy đừng! Giờ ở chỗ thằng Việt đấy!” Ông Lập rụt tay lại, đỏ mặt như học trò."},
				{"say": "Suýt nữa. Bốn mươi năm trong nghề, suýt nữa tôi làm hỏng một cái đồng hồ."},
			]},
			{"if": "lua_reunion", "then": [
				{"narr": "Từ trong bếp, một người đàn ông tóc muối tiêu bưng nước ra. Anh nhìn lên tường rất lâu. “Mẹ, giờ thì vặn về giờ Hà Nội được rồi.” Ông Lập đưa cho anh cái tua vít."},
				{"fx": {"flag": "gio_ha_noi"}},
			], "else": [
				{"narr": "Bà múc cho hai ông cháu hai bát nước rau. Ba người ngồi nhìn cái đồng hồ chỉ bốn giờ sáng, giữa ban ngày."},
			]},
			{"fx": {"flag": "gio_duc", "helped": true, "history": "Chở ông Lập đến xem cái đồng hồ chậm đúng sáu tiếng của bà Lựu."}},
		],
	},
	{
		"id": "nguoi_gt", "char": "van",
		"when": {"days": [5, 6, 7], "phases": ["sang", "chieu"], "req": ["done_nham_vali", "linh_boss"]},
		"pickup": "duytan", "pickup_label": "Phố Duy Tân",
		"drop": "gahanoi", "drop_label": "Ga Hà Nội",
		"message": "“Thám tử ơi, chị lại cần em. Lần này không có vịt.”", "slack": 1.6, "big_tip": 50000,
		"beats": [
			{"narr": "Chị Vân lên xe, tay cầm một tờ sơ yếu lý lịch, mặt đúng kiểu người vừa thấy một con số không khớp."},
			{"say": "Chào em, chị đang có chuyện này buồn cười lắm. Phòng chị tuyển một bạn phụ sổ sách. Có đứa tên Linh, Cao Bằng, nộp hồ sơ. Ngoan, nhanh, chữ đẹp."},
			{"wait": "progress", "v": 0.2},
			{"say": "Chị hỏi kinh nghiệm. Nó bảo chưa có. Nhưng mẹ nó gọi cho chị, bảo con bác làm kế toán hai năm rồi, trưởng phòng còn khen."},
			{"wait": "time", "v": 1.2},
			{"say": "Nên chị đang đi tìm ông trưởng phòng ấy để hỏi. Bác bảo giọng ông ấy trẻ, nghe như đang… đi ngoài đường."},
			{"choice": [
				{"t": "…Trưởng phòng ấy là em ạ.", "fx": {"mood": 6, "kind": 2, "flag": "linh_viec"}, "then": [
					{"narr": "Im lặng. Rồi cả cái yên sau rung lên. Chị Vân cười đến mức phải bám vào vai bạn."},
					{"say": "Trời ơi! Thế em khen nó cộng trừ không sai số nào là dựa vào đâu?"},
				]},
				{"t": "Ông ấy nghỉ hưu rồi chị ạ. Đi xa lắm.", "fx": {"mood": 3, "flag": "linh_noi_doi"}, "then": [
					{"say": "Thế à. Lạ nhỉ, số điện thoại của ông ấy trùng với số thám tử của chị."},
				]},
			], "timeout": 12.0, "silent": {"fx": {"mood": 2, "flag": "linh_noi_doi"}, "then": [{"say": "Em im thế là chị biết rồi nhé. Số điện thoại ông ấy trùng với số của em."}]}},
			{"wait": "progress", "v": 0.55},
			{"if": "linh_viec", "then": [
				{"choice": [
					{"t": "Lần nào đi xe nó cũng đếm lại tiền thừa, thừa một nghìn cũng trả.", "fx": {"mood": 6, "kind": 1}, "then": [{"say": "Đấy là câu chị cần. Cộng trừ thì dạy được, trả lại một nghìn thì không."}]},
					{"t": "Nó đang nợ, chị ạ. Nhưng nó không giấu nữa rồi.", "fx": {"mood": 5, "kind": 2}, "then": [{"say": "Người từng nợ là người đọc kỹ hợp đồng nhất. Chị nhận."}]},
				], "timeout": 11.0, "silent": {"fx": {"mood": 2}, "then": [{"say": "Thôi khỏi nói. Người mà có bạn chịu nhận tội thay thì chắc cũng tử tế."}]}},
			], "else": [
				{"say": "Chị không giận em. Nhưng chị làm nghề kiểm số. Con số nào tự khai thì chị tha, con số nào chị phải tìm thì chị ghi vào sổ."},
				{"choice": [
					{"t": "Em xin lỗi chị. Linh không biết em nói thế đâu, nó thật thà lắm.", "fx": {"mood": 4, "kind": 2, "flag": "linh_viec"}, "then": [{"say": "Khai muộn, nhưng vẫn trong hạn. Được, chị gọi nó mai đến thử việc."}]},
					{"t": "(Nhìn đường.)", "fx": {"mood": -1}, "then": [{"say": "Để qua Tết chị nghĩ thêm vậy."}]},
				], "timeout": 11.0, "silent": {"fx": {"mood": -1}, "then": [{"say": "Để qua Tết chị nghĩ thêm vậy."}]}},
			]},
			{"wait": "stop", "max": 60.0},
			{"if": "linh_viec", "then": [
				{"say": "Ra Giêng nó đi làm. Còn ông trưởng phòng thì chị cho nghỉ việc nhé, không có trợ cấp."},
				{"fx": {"helped": true}},
			]},
			{"fx": {"history": "Chị Vân đi tìm ông trưởng phòng kế toán của Linh, và đang ngồi ngay sau lưng ông ấy."}},
		],
	},
	{
		"id": "live_ao", "char": "bao",
		"when": {"days": [6, 7], "phases": ["sang", "chieu"], "req": ["met.bao>=2", "hanh_safe"]},
		"pickup": "chohoa", "pickup_label": "Chợ hoa Quảng An",
		"drop": "hoguom", "drop_label": "Phố đi bộ Hồ Gươm",
		"message": "“Em ơi anh Bảo đây! Hết bánh rồi, giờ anh bán áo trẻ con! Hàng của một chị em quen đấy!”", "slack": 1.6, "big_tip": 50000,
		"beats": [
			{"narr": "Anh Bảo ôm một bao tải áo trẻ con. Trên miệng bao có mẩu giấy vẽ một cái xe máy màu đỏ."},
			{"say": "Chào em trai! Xích lên cho anh đặt cái bao. Áo chị Hạnh khâu đấy, bốn mươi cái, cái nào cũng có túi. Chị ấy bảo trẻ con phải có chỗ cất kẹo."},
			{"choice": [
				{"t": "Sao anh quen chị Hạnh?", "fx": {"mood": 4}, "then": [{"say": "Bé con nhà chị ấy xem kênh anh. Nó bình luận: chú ơi bánh ăn được không mà chú không ăn. Câu hay nhất cả năm."}]},
				{"t": "Có dê không anh?", "fx": {"mood": 4}, "then": [{"say": "Dê nghỉ Tết rồi. Nó có hợp đồng đàng hoàng đấy."}]},
			], "timeout": 9.0},
			{"wait": "progress", "v": 0.35},
			{"say": "Cả nhà ơi, Bảo đây! Hôm nay áo trẻ em, mẹ khâu, con vẽ! Để Bảo đọc địa chỉ cho cả nhà đến tận nơi xem nhé!"},
			{"choice": [
				{"t": "Anh tắt đi! Đừng đọc địa chỉ!", "fx": {"mood": 3, "kind": 3, "flag": "giu_dia_chi"}, "then": [
					{"say": "Ơ… Mất sóng rồi cả nhà ơi! …Sao thế em? Anh nói sai gì à?"},
					{"choice": [
						{"t": "Có người không nên biết hai mẹ con chị ấy ở đâu.", "fx": {"mood": 4, "kind": 2}, "then": [
							{"narr": "Anh Bảo hạ điện thoại xuống. Lần đầu tiên bạn thấy anh im lặng mà không phải vì hết pin."},
							{"say": "Anh hiểu rồi. Từ giờ hàng này của anh. Ai hỏi thì anh khâu."},
						]},
						{"t": "Anh hỏi chị ấy trước đã.", "fx": {"mood": 3, "kind": 2}, "then": [{"say": "Ừ nhỉ. Anh quen hỏi bốn mươi người xem, quên hỏi một người khâu."}]},
					], "timeout": 11.0, "silent": {"fx": {"mood": 2}, "then": [{"say": "Thôi em không nói thì anh cũng không đọc nữa. Nhìn mặt em trong gương là anh sợ rồi."}]}},
				]},
				{"t": "(Bấm còi thật dài.)", "fx": {"mood": 5, "kind": 3, "flag": "giu_dia_chi"}, "then": [
					{"narr": "Tiếng còi át hết. Bốn mươi người xem hỏi nhau có phải địa chỉ là “bíp” không."},
					{"say": "Em làm hỏng tai cả kênh rồi! …À. À, anh hiểu. Không đọc nữa. Hàng này của anh, ai hỏi thì anh khâu."},
				]},
			], "timeout": 12.0, "silent": {"fx": {"mood": 0}, "then": [
				{"narr": "Anh mở miệng định đọc, rồi mẩu giấy vẽ cái xe rơi vào lòng. Mặt sau có dòng chữ nắn nót: “Chú đừng nói nhà cháu ở đâu nhé.” Anh Bảo tắt sóng."},
			]}},
			{"wait": "progress", "v": 0.75},
			{"say": "Bảo quay lại rồi đây! Áo này không có địa chỉ, chỉ có túi! Ai chốt đơn, tài xế huyền thoại chở đến!"},
			{"choice": [
				{"t": "Túi nào cũng đựng vừa hai cái kẹo, em thử rồi!", "fx": {"mood": 6, "flag": "ban_ao"}, "then": [{"say": "Ba mươi đơn! Có chị hỏi mua cái túi thôi, không cần áo!"}]},
				{"t": "Áo mặc được, chủ kênh cũng tử tế!", "fx": {"mood": 6, "flag": "ban_ao"}, "then": [{"say": "Cả nhà nghe chưa! Có người làm chứng! Ba mươi đơn rồi!"}]},
			], "timeout": 9.0, "silent": {"fx": {"mood": 2}}},
			{"wait": "stop", "max": 60.0},
			{"narr": "Lúc xuống xe, anh Bảo đếm tiền, xếp riêng ra một xấp phẳng phiu. “Phần này của chị ấy. Anh không lấy phần trăm đâu, em đừng kể ai, mất hình tượng.”"},
			{"fx": {"flag": "live_ao", "helped": true, "history": "Anh Bảo livestream bán bốn mươi cái áo chị Hạnh khâu, không đọc địa chỉ."}},
		],
		"after": {"inc": "met_bao"},
	},
]
const NEWS := [
	["gio_duc", "Ông Lập", "Tôi đã mua thêm một cái đồng hồ. Để giờ Đức. Không có lý do."],
	["linh_viec", "Linh", "Anh ơi em có việc rồi! Chị trưởng phòng mới bảo quen trưởng phòng cũ của em. EM LÀM GÌ CÓ TRƯỞNG PHÒNG CŨ???"],
	["live_ao", "Chị Hạnh", "Bán hết rồi em ơi. Con bé đòi trả công cho cái còi xe của em, chị bảo để nó vẽ thêm cho cái còi."],
]
const EPI := [
	["gio_ha_noi", "Cái đồng hồ nhà bà Lựu giờ chạy giờ Hà Nội. Ông Lập tháng nào cũng sang lên dây, dù nó chạy pin."],
	["gio_duc && !gio_ha_noi", "Trong nhà bà Lựu vẫn có một cái đồng hồ chậm đúng sáu tiếng. Ông Lập tháng nào cũng sang xem nó có dám chạy nhanh lên không."],
	["linh_viec", "Linh đi làm từ mùng tám, bàn cạnh cửa sổ. Trên tường phòng kế toán có khung ảnh đề “Nguyên trưởng phòng”, bên trong là hình một cái mũ bảo hiểm."],
	["live_ao", "Kênh của anh Bảo có thêm mục “Áo có túi”. Địa chỉ xưởng may được ghi là: bíp."],
]
const ROOM_TALK := [
	["gio_duc", "Bạn kể chuyện cái đồng hồ chậm sáu tiếng. Sơn nghĩ rồi bảo: “Đồng hồ của tao chậm nửa tiếng, chắc tao có người yêu ở Lào.”"],
	["linh_viec", "Bạn báo tin mình bị cách chức trưởng phòng. Đạt bắt tay bạn rất nghiêm trang: “Anh đã cống hiến nhiều.”"],
	["live_ao", "Sơn xem lại video, tua đi tua lại đúng một đoạn: “Tiếng còi này là mày bấm hả? Hay. Có nhịp.”"],
]
const PAST := {
	"hung": "Cậu với tôi gặp nhau chưa nhỉ? …Chắc chưa. Người giống người.",
	"linh": "Ơ, em cứ thấy anh quen quen. Kiếp trước anh chở em à?",
	"hanh": "Lạ nhỉ. Chị chưa đi xe em bao giờ, mà lên xe lại thấy yên tâm.",
	"mai": "Cô trông cháu quen lắm. Hay Tết nào cháu cũng đón cô?",
	"thang": "Mặt cậu tôi thấy ở đâu rồi. Thôi, đừng nói. Để tôi tự nhớ.",
	"bao": "Cả nhà ơi! Bảo thề là đã gặp tài xế này rồi, trong mơ, có cả dê!",
	"lua": "Bà già lẫn rồi hay sao ấy. Cứ thấy đã ngồi xe cháu một lần.",
	"lap": "Cậu đến đúng giờ. Lần trước cũng thế. …Lần trước nào nhỉ?",
	"van": "Khoan. Sao mặt em cứ như biết sẵn trong này có gì thế?",
	"quyet": "Anh cãi nhau trên xe em lần nào chưa? Sao anh thấy thuộc bài thế nhỉ.",
	"nguyet": "Anh lại đến à?",
	"thu_dau": "Em ơi, chị có cảm giác chị trốn cái đám cưới này lần thứ hai rồi!",
	"medat": "Bác nhìn cháu cứ như người nhà. Cháu ăn cơm nhà bác lần nào chưa?",
}
const HELLO := ["XeNhanh", "Chào mừng tài xế mới! Hệ thống ghi nhận bạn chưa từng chạy cuốc nào. Nhưng cái mũ của bạn thì trông như đã qua vài cái Tết."]
const ENDINGS := ["Về nhà", "Về nhà, thêm một người", "Giao thừa ở phòng 204", "Giao thừa trên đường", "Giao thừa ở phòng bệnh",
	"Đêm ba mươi ở phường", "Nồi canh cua bên bãi giữa", "Đội trưởng đội né", "Người biết mọi con ngõ"]
static func _cfg() -> ConfigFile:
	var c := ConfigFile.new()
	c.load(Gfx.CFG)
	return c
static func runs() -> int:
	return int(_cfg().get_value("past", "runs", 0))
static func seen() -> Array:
	return _cfg().get_value("past", "endings", [])
static func remember(title: String) -> void:
	var c := _cfg()
	var e: Array = c.get_value("past", "endings", [])
	if not title in e: e.append(title)
	var met: Array = c.get_value("past", "met", [])
	for k in Game.s.encounters:
		if int(Game.s.encounters[k]) > 0 and not k in met: met.append(k)
	c.set_value("past", "endings", e)
	c.set_value("past", "met", met)
	c.set_value("past", "roles", Game.s.roles.duplicate())
	c.set_value("past", "runs", int(c.get_value("past", "runs", 0)) + 1)
	c.save(Gfx.CFG)
static func start_again() -> void:
	if runs() == 0:
		return
	var c := _cfg()
	Game.s.past = c.get_value("past", "met", [])
	var r: Dictionary = c.get_value("past", "roles", {})
	if r.has("liar"):
		Game.s.roles = {"liar": "son" if r.liar == "dat" else "dat", "t_link": "son" if r.get("t_link", "") == "khoa" else "khoa"}
	Game.add_message(HELLO[0], HELLO[1])
static func dejavu(char_id: String) -> String:
	if PAST.has(char_id) and char_id in Game.s.get("past", []) and int(Game.s.encounters.get(char_id, 0)) == 0:
		return PAST[char_id]
	return ""
#== ContentMore
class_name ContentMore
extends RefCounted
const CHARS := {
	"van": {
		"name": "Chị Vân", "shirt": Color("#c2185b"), "hat": "helmet", "older": false, "talk_pref": 0.6,
		"weights": {"smooth": 0.1, "ontime": 0.45, "safe": 0.15, "talk": 0.2, "kind": 0.1},
		"suggest": ["Trong va li kia có gì hả chị?", "Chị nhận ra nhầm lúc nào?", "Va li của chị màu gì?"],
		"comments": {"high": "Em là thám tử giỏi nhất chị từng thuê. Người duy nhất, nhưng vẫn giỏi nhất.", "mid": "Tìm được là tốt rồi em ạ.", "low": "Va li về rồi mà hồn chị chưa về."},
		"deflect": ["Để chị nghĩ đã. Mà vừa nghĩ vừa chạy nhé!", "Lát nữa chị kể, giờ bám đuôi đã!", "Chị đang rối lắm em ơi."],
		"line_bump": "Khẽ thôi, cái va li nó vừa kêu quạc!", "line_red": "Đèn đỏ thì dừng em ạ, thám tử cũng phải dừng.", "line_crash": "Ối! Đuổi theo thôi chứ đừng húc!",
		"free": [
			{"k": ["va li", "vali", "đồ", "bên trong"], "line": "Có bốn mươi con vịt cao su. Chị đếm rồi. Con nào cũng nhìn chị.", "mood": 4},
			{"k": ["nghề", "làm gì", "công việc"], "line": "Chị làm kế toán. Cả đời chưa thừa thiếu cái gì, hôm nay thừa bốn mươi con vịt.", "mood": 3},
			{"k": ["công an", "báo"], "line": "Chị gọi bến xe rồi, họ bảo giữ nguyên hiện trường. Hiện trường đang ngồi trên đùi chị đây.", "mood": 3}],
	},
	"quyet": {
		"name": "Anh Quyết", "shirt": Color("#5d4037"), "hat": "helmet", "older": false, "talk_pref": 0.7,
		"weights": {"smooth": 0.2, "ontime": 0.1, "safe": 0.2, "talk": 0.4, "kind": 0.1},
		"suggest": ["Sao anh chị không đi chung xe?", "Cãi nhau từ bao giờ thế anh?", "Ai đúng hả anh?"],
		"comments": {"high": "Em nên mở dịch vụ hòa giải. Hai bánh, có mũ.", "mid": "Vẫn chưa ngã ngũ, nhưng cảm ơn em.", "low": "Cô ấy về trước rồi. Tại em đấy."},
		"deflect": ["Em hỏi cô ấy ấy. À thôi đừng hỏi.", "Khoan, cô ấy đang nhìn sang.", "Anh không giận. Anh chỉ đang im lặng to thôi."],
		"line_bump": "Đấy, đến cái đường cũng về phe cô ấy.", "line_red": "Dừng đi, dừng cạnh xe cô ấy. À đừng cạnh quá.", "line_crash": "Ối! Vợ anh nhìn thấy rồi, chết anh rồi!",
		"free": [
			{"k": ["xin lỗi", "làm lành", "nhường"], "line": "Anh xin lỗi hai lần rồi. Cô ấy bảo lần một không thật lòng, lần hai thật quá đáng ngờ.", "mood": 4},
			{"k": ["bản đồ", "gps", "đường"], "line": "Bản đồ bảo rẽ trái. Cô ấy bảo rẽ phải. Anh nghe bản đồ. Đấy là sai lầm lớn nhất đời anh.", "mood": 4},
			{"k": ["vợ", "chị", "thủy"], "line": "Cô ấy tên Thủy. Mười hai năm rồi, cãi nhau vẫn xinh. Em đừng nói lại nhé.", "mood": 3}],
	},
	"lap": {
		"name": "Ông Lập", "shirt": Color("#37474f"), "hat": "helmet", "older": true, "talk_pref": 0.2,
		"weights": {"smooth": 0.2, "ontime": 0.5, "safe": 0.2, "talk": 0.1, "kind": 0.0},
		"suggest": ["Sao phải đúng từng phút hả ông?", "Ông sửa đồng hồ lâu chưa ạ?", "Đến sớm thì sao ạ?"],
		"comments": {"high": "Sai số trong khoảng cho phép.", "mid": "Chấp nhận được. Tôi đã chỉnh lại đồng hồ theo cậu.", "low": "Đồng hồ hỏng mỗi ngày còn đúng được hai lần."},
		"deflect": ["Câu ấy mất bốn giây. Chạy đi.", "Hỏi sau. Giờ thì đi.", "Tích tắc."],
		"line_bump": "Bánh răng của tôi.", "line_red": "Dừng. Đèn đỏ là thứ duy nhất trong phố này đúng giờ.", "line_crash": "Dừng lại xem người ta có sao không. Người trước, giờ sau.",
		"free": [
			{"k": ["đồng hồ", "sửa", "nghề"], "line": "Tôi lên dây đồng hồ cho nhà ga bốn mươi năm. Tàu trễ là việc của tàu, đồng hồ thì không được.", "mood": 4},
			{"k": ["trễ", "muộn", "sớm", "giờ"], "line": "Đến sớm là ăn trộm giờ của người khác. Đến muộn là vứt giờ của họ đi.", "mood": 3},
			{"k": ["nghỉ hưu", "về hưu", "già"], "line": "Người ta lắp đồng hồ điện tử, không cần lên dây. Tôi vẫn đến xem nó. Nó chạy nhanh bốn giây.", "mood": 2}],
	},
	"nguyet": {
		"name": "Cô Nguyệt", "shirt": Color("#f2f2f2"), "hat": "", "older": false, "talk_pref": -0.2,
		"weights": {"smooth": 0.35, "ontime": 0.1, "safe": 0.2, "talk": 0.25, "kind": 0.1},
		"suggest": ["Cô về đâu khuya thế ạ?", "Cô có lạnh không?", "Sao cô không mang dép?"],
		"comments": {"high": "Lâu lắm mới có người đi hết cả cầu.", "mid": "Cảm ơn anh. Gió đẹp.", "low": "Anh run quá, xe cũng run theo."},
		"secrets": [{"id": "dien_vien", "when": "hoi_ma"}], "deflect": ["Anh cứ nhìn đường đi.", "Gió to quá, tôi không nghe thấy.", "Đừng quay lại nhé."],
		"line_bump": "Tôi không rơi đâu.", "line_red": "Anh vẫn dừng đèn đỏ à? Lúc này làm gì có ai.", "line_crash": "Anh nhẹ tay thôi. Đau đấy, tôi nhớ là đau.",
		"free": [
			{"k": ["ma", "sợ", "người hay"], "line": "Anh hỏi tôi hay hỏi cái gương?", "mood": 3},
			{"k": ["lạnh", "áo", "rét"], "line": "Tôi quen rồi. Đứng mãi thì quen.", "mood": 1},
			{"k": ["cầu", "sông", "long biên"], "line": "Cầu này có mười chín nhịp. Anh đếm thử xem, đêm nay có khi hai mươi.", "mood": 3}],
	},
	"thu_dau": {
		"name": "Cô dâu", "shirt": Color("#fffaf0"), "hat": "helmet", "older": false, "talk_pref": 0.9,
		"weights": {"smooth": 0.35, "ontime": 0.2, "safe": 0.1, "talk": 0.35, "kind": 0.0},
		"suggest": ["Chị đang… chạy trốn ạ?", "Chú rể đâu hả chị?", "Chị ăn gì chưa?"],
		"comments": {"high": "Xe hoa đẹp nhất hôm nay. Tám xe kia không tính.", "mid": "Váy hơi bụi nhưng người thì sướng.", "low": "Voan của chị mắc ở cột đèn nào rồi ấy."},
		"deflect": ["Lát chị kể, giờ em cúi xuống, xe bác cả đấy!", "Đi đi em, đi đi!", "Đừng nhìn, cứ coi như chị là bó hoa."],
		"line_bump": "Giữ hộ chị cái váy!", "line_red": "Dừng đèn đỏ hả? Trời ơi cả ngã tư đang nhìn chị. Chào cả nhà ạ!", "line_crash": "Ối! Váy thuê đấy em ơi, đền một triệu tám đấy!",
		"free": [
			{"k": ["chú rể", "chồng", "anh ấy"], "line": "Anh ấy trốn trước rồi. Bọn chị hẹn nhau lúc chụp ảnh với bàn số mười bốn.", "mood": 5},
			{"k": ["ăn", "đói", "cỗ"], "line": "Ba mươi tư mâm cỗ mà chị được đúng một miếng nem. Miếng ấy còn phải gắp lại ba lần cho thợ ảnh chụp.", "mood": 5},
			{"k": ["trốn", "bỏ", "hối hận"], "line": "Trốn đám cưới thôi, không trốn cưới. Hai cái khác nhau lắm em.", "mood": 4}],
	},
}
const ENCOUNTERS := [
	{
		"id": "nham_vali", "char": "van",
		"when": {"days": [1, 2, 3], "phases": ["chieu"]},
		"pickup": "mydinh", "pickup_label": "Bến xe Mỹ Đình",
		"drop": "gahanoi", "drop_label": "Ga Hà Nội",
		"message": "“Em ơi chị cầm nhầm va li! Người cầm va li của chị vừa đi khỏi bến! NHANH EM!”", "slack": 1.35, "big_tip": 40000,
		"beats": [
			{"narr": "Chị khách ôm một cái va li đỏ. Từ trong va li phát ra một tiếng quạc rất nhỏ."},
			{"say": "Đừng hỏi. Va li của chị có hồ sơ quyết toán cả năm. Còn cái này chị mở ra, em đoán xem có gì?"},
			{"choice": [
				{"t": "Tiền ạ?", "fx": {"mood": 3}, "then": [{"say": "Vịt. Bốn mươi con vịt cao su. Không có con nào đeo nơ giống con nào."}]},
				{"t": "Một con vịt ạ?", "fx": {"mood": 5}, "then": [{"say": "Sao em biết là vịt? …Nhưng sai số lượng. Bốn mươi."}]},
			], "timeout": 8.0},
			{"wait": "progress", "v": 0.2},
			{"say": "Có một tờ giấy: “Diễn 5 giờ, ngõ gần tòa Hoàng Kim”. Ghé đấy trước đi em!"},
			{"detour": {"to": "toanhaDat", "label": "Ngõ cạnh tòa Hoàng Kim", "wait": 5.0, "minutes": 5, "kind": 6,
				"say": "Chờ chị, chị chạy vào hỏi!", "say_after": "Đi rồi! Bảo vệ bảo một ông đội mũ chóp cao, xách va li đỏ, vừa khóc vừa ra ga!"}},
			{"wait": "time", "v": 1.5},
			{"choice": [
				{"t": "Ảo thuật gia hả chị?", "fx": {"mood": 4}, "then": [{"say": "Diễn cho khoa nhi, người ta bảo thế. Mà giờ ông ấy đang đứng trước ba mươi đứa trẻ với quyển quyết toán của chị."}]},
				{"t": "Hồ sơ của chị có quan trọng không?", "fx": {"mood": 3}, "then": [{"say": "Quan trọng. Nhưng thú thật, tám năm nay chưa ai đọc trang nào."}]},
			], "timeout": 9.0},
			{"wait": "progress", "v": 0.75},
			{"say": "Kia! Mũ chóp kìa! ANH ƠI! VỊT CỦA ANH ĐÂY!"},
			{"wait": "stop", "max": 60.0},
			{"narr": "Người đàn ông đội mũ chóp quay lại, ôm chầm lấy cái va li. Hai người đổi va li cho nhau giữa sân ga, trịnh trọng như trao trả tù binh."},
			{"if": "left>=0", "then": [
				{"narr": "Ông nhìn đồng hồ: còn kịp suất cuối ở viện. Ông búng tay, rút từ sau tai bạn ra một con vịt cao su. “Tặng cậu. Con này tên là Quyết Toán.”"},
				{"fx": {"flag": "vit_cao_su", "helped": true}},
			], "else": [
				{"narr": "Suất diễn ở viện đã qua giờ. Ông ảo thuật gia ngồi xuống bậc thềm. Chị Vân đứng một lúc rồi bảo: “Thế mai diễn. Tôi đi cùng, tôi giải thích với các cháu là lỗi kế toán.”"},
				{"fx": {"flag": "vit_mai"}},
			]},
			{"fx": {"history": "Đuổi theo một cái va li cầm nhầm, bên trong có bốn mươi con vịt cao su."}},
		],
	},
	{
		"id": "cai_nhau", "char": "quyet",
		"when": {"days": [2, 3, 4], "phases": ["sang"]},
		"pickup": "gahanoi", "pickup_label": "Ga Hà Nội",
		"drop": "chohoa", "drop_label": "Chợ hoa Quảng An",
		"message": "“Hai xe nhé. Vợ anh đi xe khác. Đừng hỏi.”", "slack": 1.6,
		"beats": [
			{"narr": "Một xe ôm nữa đỗ ngay cạnh. Trên yên sau là một chị khoanh tay, nhìn thẳng về phía trước, cách anh khách đúng một mét rưỡi."},
			{"say": "Em chạy ngang xe kia nhé. Đừng gần quá. Đừng xa quá. Nói với cô ấy là anh không giận."},
			{"choice": [
				{"t": "Chị ơi, anh bảo anh không giận!", "fx": {"mood": 3}, "then": [{"narr": "Từ xe bên kia: “Bảo anh ấy là chị không hỏi!”"}]},
				{"t": "Anh nói to lên là chị nghe thấy mà.", "fx": {"mood": 2}, "then": [{"say": "Không. Bọn anh đang không nói chuyện với nhau."}]},
			], "timeout": 8.0},
			{"wait": "progress", "v": 0.25},
			{"say": "Bảo cô ấy: lúc rẽ nhầm sang Bắc Ninh là do bản đồ, không phải do anh."},
			{"choice": [
				{"t": "Anh bảo tại bản đồ ạ!", "fx": {"mood": 2}, "then": [{"narr": "“Hỏi anh ấy ai cầm bản đồ!”"}, {"say": "…Khỏi dịch câu đấy."}]},
				{"t": "Anh ấy bảo tại anh ấy ạ!", "fx": {"mood": 5, "flag": "dich_sai"}, "then": [{"narr": "Xe bên kia im lặng rất lâu. Rồi chị hỏi, giọng khác hẳn: “…Anh ấy nói thế thật à?”"}, {"say": "Em vừa nói gì đấy? Sao cô ấy lại cười?"}]},
			], "timeout": 10.0},
			{"wait": "progress", "v": 0.5},
			{"if": "dich_sai", "then": [
				{"narr": "“Bảo anh ấy là lúc đấy chị cũng nhìn nhầm biển.”"},
				{"choice": [
					{"t": "Chị bảo chị cũng sai ạ.", "fx": {"mood": 4}, "then": [{"say": "Mười hai năm. Lần đầu tiên. Em có ghi âm không?"}]},
					{"t": "Chị bảo chị đói ạ.", "fx": {"mood": 6}, "then": [{"say": "Đấy! Anh biết ngay! Cô ấy cứ đói là cãi nhau! Anh cũng thế!"}]},
				], "timeout": 9.0},
			], "else": [
				{"narr": "“Hỏi anh ấy chìa khóa nhà ai cầm!” Anh khách sờ túi áo, sờ túi quần, rồi sờ lại túi áo."},
				{"say": "…Bảo cô ấy là anh yêu cô ấy."},
			]},
			{"wait": "progress", "v": 0.8},
			{"narr": "Đèn đỏ. Hai xe dừng cạnh nhau. Anh khách nhìn sang, chị khách nhìn sang. Không ai nhờ bạn dịch nữa."},
			{"wait": "stop", "max": 60.0},
			{"narr": "Đến chợ hoa, họ cùng xuống xe, và lập tức bắt đầu cãi nhau xem mua đào hay mua quất. Lần này hai người khoác tay nhau mà cãi."},
			{"fx": {"history": "Làm phiên dịch cho hai vợ chồng cãi nhau trên hai xe ôm."}},
		],
	},
	{
		"id": "dung_gio", "char": "lap",
		"when": {"days": [3, 4, 5], "phases": ["sang", "chieu"]},
		"pickup": "duytan", "pickup_label": "Phố Duy Tân",
		"drop": "gahanoi", "drop_label": "Ga Hà Nội",
		"message": "“Đến đúng giờ hẹn. Không sớm. Không muộn. Nếu sớm, đi thêm một vòng.”", "slack": 1.7, "big_tip": 60000,
		"beats": [
			{"narr": "Ông khách mặc áo ghi lê, ba cái đồng hồ trên tay trái. Ông nhìn cả ba, rồi nhìn bạn, như đang so bạn với chúng."},
			{"say": "Chào cậu. Trên máy cậu có giờ hẹn. Tôi muốn đến trong vòng sáu phút trước giờ đó. Sớm hơn nữa cũng là sai."},
			{"choice": [
				{"t": "Sớm thì mình đứng đợi, có sao đâu ông?", "fx": {"mood": 0}, "then": [{"say": "Tôi đợi bốn mươi năm rồi. Hôm nay thì không."}]},
				{"t": "Vâng. Ông xem giờ, cháu xem đường.", "fx": {"mood": 5}, "then": [{"say": "Tốt. Một người lái, một người giữ giờ. Tàu nào cũng chạy như thế."}]},
			], "timeout": 9.0},
			{"wait": "progress", "v": 0.35},
			{"say": "Cái đồng hồ lớn ở ga, tôi lên dây từ năm hai mươi hai tuổi. Mỗi sáng một trăm sáu mươi vòng tay quay."},
			{"wait": "progress", "v": 0.6},
			{"if": "left>=9", "then": [{"say": "Cậu đang nhanh. Đi chậm lại, ngắm phố đi. Người ta cứ tưởng thừa giờ là thiệt."}], "else": [{"say": "Vừa đẹp. Giữ nguyên tay ga."}]},
			{"choice": [
				{"t": "Hôm nay ở ga có gì hả ông?", "fx": {"mood": 3}, "then": [{"say": "Hôm nay họ tháo cái đồng hồ cũ. Tôi xin được tự tay cho nó dừng. Đúng giờ nó vẫn chạy."}]},
				{"t": "(Nhìn đồng hồ xe.)", "fx": {"mood": 3}, "then": [{"say": "Cậu hiểu việc đấy."}]},
			], "timeout": 9.0, "silent": {"fx": {"mood": 3}}},
			{"wait": "stop", "max": 60.0},
			{"if": "left<0", "then": [
				{"narr": "Trong sảnh ga, người thợ đã đứng trên thang, cái đồng hồ đã im. Ông Lập nhìn hai kim đứng, chỉnh lại cổ áo. “Nó dừng trước tôi một lúc. Thôi, cũng là phép lịch sự.”"},
			], "else": [{"if": "left<=6", "then": [
				{"narr": "Ông bước vào sảnh đúng lúc kim dài chạm vạch. Người thợ trên thang nhường chỗ. Ông đặt tay lên quả lắc, giữ nó lại, nhẹ như dỗ một đứa trẻ ngủ."},
				{"say": "Đúng. Không sai một phút. Cậu giữ lấy cái này, nó chạy chậm hai phút, để nhắc cậu đừng vội."},
				{"narr": "Ông tháo một trong ba cái đồng hồ, đeo vào tay bạn."},
				{"fx": {"flag": "dong_ho", "helped": true, "tip": 30000}},
			], "else": [
				{"say": "Sớm. Sớm nhiều."},
				{"narr": "Ông ngồi xuống ghế chờ, hai tay đặt trên đầu gối. Hai ông cháu ngồi nhìn cái đồng hồ lớn. Hóa ra ngồi đợi cùng một người thì cũng không lâu lắm."},
				{"fx": {"flag": "ngoi_doi"}},
			]}]},
			{"fx": {"history": "Chở người lên dây đồng hồ nhà ga đến giờ cuối cùng của nó."}},
		],
	},
	{
		"id": "dem_27", "char": "nguyet",
		"when": {"days": [4], "phases": ["toi"]},
		"pickup": "caulongbien", "pickup_label": "Chân cầu Long Biên",
		"drop": "chohoa", "drop_label": "Vườn đào cũ, Quảng An",
		"message": "“Đón ở chân cầu. Tôi mặc áo trắng. Đừng bật đèn pha vào mặt tôi.”", "slack": 1.8,
		"beats": [
			{"narr": "Một cô gái áo dài trắng, tóc xõa, đi chân đất. Cô ngồi lên xe mà xe không lún xuống chút nào."},
			{"say": "Anh đi chậm thôi. Lâu rồi tôi không được đi xe."},
			{"choice": [
				{"t": "Cô… cô về nhà ạ?", "fx": {"mood": 1}, "then": [{"say": "Nhà thì về rồi. Giờ tôi đi làm."}]},
				{"t": "Cô đội mũ vào hộ tôi.", "fx": {"mood": 3, "kind": 3}, "then": [{"say": "Anh lo cho đầu tôi à? Muộn mất rồi. …Thôi, đưa đây tôi đội."}]},
				{"t": "(Im lặng. Tuyệt đối im lặng.)", "fx": {"mood": 2}},
			], "timeout": 9.0, "silent": {"fx": {"mood": 2}}},
			{"wait": "progress", "v": 0.3},
			{"narr": "Bạn liếc gương. Trong gương chỉ thấy tóc, không thấy mặt. Gáy bạn có hơi lạnh phả vào từng nhịp."},
			{"say": "Anh có nghe tiếng gì không? Tiếng như cái gì rơi xuống nước ấy."},
			{"choice": [
				{"t": "Cô là người hay là… không phải người?", "fx": {"mood": 4, "flag": "hoi_ma"}, "then": [{"narr": "Im lặng. Rồi sau lưng bạn vang lên một tiếng… hắt xì."}, {"say": "Trời ơi hỏng hết cả vai. Anh có khăn giấy không?"}]},
				{"t": "Nam mô a di đà Phật.", "fx": {"mood": 3}, "then": [{"say": "Anh niệm sai mất một chữ rồi. Bà tôi mà nghe thấy là bà bắt niệm lại."}]},
			], "timeout": 9.0, "silent": {"fx": {"mood": 1}}},
			{"wait": "progress", "v": 0.55},
			{"if": "hoi_ma", "then": [
				{"say": "Em đóng phim ma anh ạ. Đoàn quay ở vườn đào. Đạo diễn bảo đi xe ôm cho quen cảm giác, mà lạnh quá em quên cả thoại."},
				{"choice": [
					{"t": "Thế sao cô nhẹ thế?", "fx": {"mood": 4}, "then": [{"say": "Em nhịn ăn ba hôm để mặc vừa cái áo. Đóng ma cực lắm, người sống không hiểu đâu."}]},
					{"t": "Tôi già đi mười tuổi rồi đấy.", "fx": {"mood": 5}, "then": [{"say": "Thật á? Anh viết nhận xét thế cho em nhé! Đạo diễn chê em không ai sợ!"}]},
				], "timeout": 9.0},
			], "else": [
				{"narr": "Cô bắt đầu hát, rất khẽ, một bài mà bà bạn từng hát. Bạn chưa bao giờ nghe ai khác hát bài ấy."},
			]},
			{"wait": "stop", "max": 60.0},
			{"narr": "Vườn đào sáng choang đèn cao áp. Hai chục người mặc áo phao chạy ra: “Nguyệt! Đi đâu mà lâu thế, đến cảnh của em rồi!”"},
			{"narr": "Cô trả tiền rồi chạy vào, vấp tà áo hai lần. Bạn cười một mình, tim vẫn còn đập to."},
			{"narr": "Đi được một đoạn bạn mới xem lại điện thoại. Trên ứng dụng ghi: chuyến xe hoàn thành. Số hành khách: 2."},
			{"fx": {"flag": "dem_27", "history": "Đêm 27 chở một cô áo trắng từ chân cầu Long Biên. Ứng dụng ghi hai hành khách."}},
		],
	},
	{
		"id": "co_dau", "char": "thu_dau",
		"when": {"days": [5, 6], "phases": ["chieu"]},
		"pickup": "mydinh", "pickup_label": "Cổng sau nhà hàng tiệc cưới, Mỹ Đình",
		"drop": "hoguom", "drop_label": "Quán bún gần Hồ Gươm",
		"message": "“Cổng SAU nhà hàng. Nổ máy sẵn. Thấy ai mặc váy cưới thì là em.”", "slack": 1.4, "fare_mult": 1.3, "big_tip": 50000,
		"beats": [
			{"narr": "Cánh cửa bếp bật mở. Một cô dâu váy trắng chạy ra, tay xách đôi giày cao gót, chân đi dép tổ ong. Sau lưng có người gọi: “Cô dâu đâu rồi?”"},
			{"say": "ĐI! ĐI EM! Đừng hỏi, đi đã!"},
			{"choice": [
				{"t": "(Vặn ga.)", "fx": {"mood": 6}, "then": [{"say": "Yeahhh! …Khoan, đi từ từ, voan chị quấn vào mặt em rồi."}]},
				{"t": "Chị có chắc không ạ? Chuyện cả đời đấy.", "fx": {"mood": 2, "kind": 3}, "then": [{"say": "Em tử tế quá. Chắc! Chị chắc từ lúc bàn thứ hai mươi mốt bắt chị uống!"}]},
			], "timeout": 7.0},
			{"wait": "progress", "v": 0.25},
			{"narr": "Đuôi váy bay phía sau xe như một lá buồm. Người đi đường vỗ tay. Có người ném theo một nắm cánh hoa, không rõ lấy ở đâu ra."},
			{"say": "Từ năm giờ sáng chị cười đến giờ. Má chị giật giật rồi đây này. Em nhìn xem có phải chị vẫn đang cười không?"},
			{"choice": [
				{"t": "Thế chú rể thì sao ạ?", "fx": {"mood": 3}, "then": [{"say": "Anh ấy trèo cửa sổ nhà vệ sinh đi trước rồi. Bọn chị oẳn tù tì, anh ấy thua nên phải trèo."}]},
				{"t": "Ở nhà hàng giờ ai lo hả chị?", "fx": {"mood": 4}, "then": [{"say": "Ông MC. Ông ấy nói được bốn tiếng không cần ai cả. Có khi chưa ai biết bọn chị đi."}]},
			], "timeout": 9.0},
			{"wait": "progress", "v": 0.6},
			{"say": "Yêu nhau sáu năm, ngày nào cũng ăn bún ở đấy. Sáng nay chị nghĩ: cưới mà không được ăn bún với nhau thì cưới làm gì."},
			{"wait": "stop", "max": 60.0},
			{"narr": "Trên cái ghế nhựa trước quán bún, một anh mặc com lê đang ngồi canh hai bát, dùng cả hai tay che cho khỏi nguội. Ống quần anh rách một đường dài."},
			{"narr": "Hai người cụng bát. Cô dâu ngoái lại gọi to: “Em ơi, ngồi xuống! Bàn này là bàn số một!”"},
			{"choice": [
				{"t": "Ngồi xuống ăn cùng.", "fx": {"energy": 12, "kind": 4, "flag": "ban_so_mot"}, "then": [{"narr": "Bạn là khách mời duy nhất của đám cưới thứ hai trong ngày. Không ai phát biểu gì cả."}]},
				{"t": "Chúc mừng anh chị, em chạy tiếp ạ.", "fx": {"mood": 3, "kind": 2}, "then": [{"narr": "Chú rể chạy theo, nhét vào giỏ xe bạn hai cái bánh phu thê. “Nhà hàng bắt lấy, mà bọn anh không thích bánh này.”"}]},
			], "timeout": 12.0},
			{"fx": {"history": "Giúp cô dâu trốn đám cưới của chính mình để đi ăn bún với chú rể."}},
		],
	},
]
const NEWS := [
	["vit_cao_su", "Chị Vân", "Em ơi chị nghỉ phép ba hôm, đi phụ ảo thuật. Hôm qua chị bị cưa làm đôi. Sổ sách vẫn cân."],
	["vit_mai", "Chị Vân", "Sáng nay diễn bù rồi em nhé. Các cháu bắt chị kể lại chuyện quyết toán bốn lần. Lần đầu có người muốn nghe."],
	["done_cai_nhau", "Anh Quyết", "Bọn anh mua cả đào cả quất. Giờ cãi nhau chỗ để."],
	["dem_27", "Số lạ", "Em Nguyệt đóng ma đây ạ. Đoàn phim cảm ơn anh. Mà anh ơi, người ngồi trước em trên xe anh hôm đấy là ai thế?"],
	["done_co_dau", "Cô dâu", "Đến lúc cắt bánh người ta mới biết thiếu cô dâu chú rể em ạ. Bác cả đứng ra cắt hộ. Ảnh cưới có bác cả."],
]
const EPI := [
	["vit_cao_su || vit_mai", "Ông ảo thuật gia có người phụ diễn mới, chuyên phần đếm vịt. Sau mỗi suất, chị Vân đều lập biên bản: đủ bốn mươi con."],
	["done_cai_nhau", "Anh Quyết và chị Thủy vẫn cãi nhau. Tháng Ba họ đặt hai xe ôm đi Bắc Ninh, lần này cố ý."],
	["dong_ho", "Cái đồng hồ chậm hai phút vẫn ở trên tay bạn. Giao thừa của bạn đến sau mọi người hai phút, nên bạn được xem pháo hoa kỹ hơn."],
	["ngoi_doi", "Sáng nào ông Lập cũng ra ga ngồi đúng chỗ cũ. Người ta treo đồng hồ mới. Ông bảo nó cần người trông."],
	["dem_27", "Bộ phim của Nguyệt ra rạp vào tháng Bảy. Ở cảnh cuối có một người lái xe ôm run thật sự. Đạo diễn nói chưa bao giờ thuê được ai diễn hay thế."],
	["ban_so_mot", "Trong album cưới của cô dâu có một tấm chụp bằng điện thoại, hơi mờ: ba người, ba bát bún, và một cái mũ bảo hiểm."],
]
const ROOM_TALK := [
	["vit_cao_su", "Sơn bóp con vịt cao su trên bàn: quạc. Đạt với tay bóp thêm cái nữa. Đêm đó phòng 204 đi ngủ muộn."],
	["dem_27", "Bạn kể chuyện cô áo trắng. Kể đến đoạn số hành khách, Sơn đứng dậy bật hết đèn trong phòng."],
	["ban_so_mot", "Bạn kể chuyện cô dâu đi dép tổ ong. Đạt nghe xong hỏi đúng một câu: “Bún ở đấy ngon không?”"],
	["dong_ho", "Đạt để ý cái đồng hồ trên tay bạn. “Chậm hai phút kìa.” “Ừ,” bạn nói, “cố ý đấy.”"],
]
#== ContentQuan
class_name ContentQuan
extends RefCounted
const OWNERS := [
	{"id": "thom", "voice": "pho_nu", "name": "Chị Thơm", "look": {"shirt": "#8e44ad", "female": true, "scarf": true},
		"hello": "Ngồi đi em. Ghế thấp thế thôi chứ ngồi vào là không muốn đứng dậy đâu.",
		"again": "A, xe ôm của chị đây rồi. Vẫn chỗ cũ nhé, ghế chị chưa cho ai ngồi.",
		"chat": [
			{"t": "Đi xuống ngã tư thì chậm thôi nhé. Các anh ấy đứng từ sáng, chưa ăn gì, viết biên bản nhanh lắm.", "fx": "chot"},
			{"t": "Chị bán nước ở gốc cây này mười chín năm. Cây lớn, chị cũng lớn, mỗi cốc trà đá là không lớn được."},
			{"t": "Hôm nọ có cậu ngồi đây cả chiều, gọi đúng một cốc. Lúc đứng dậy mới bảo hôm nay cậu mất việc. Chị không lấy tiền."},
			{"t": "Tết chị bán đến chiều ba mươi. Về sớm thì cũng ngồi không, mà ngồi không ở nhà thì nhớ người ta hơn."},
			{"t": "Muốn biết phố này có chuyện gì thì khỏi đọc báo. Cứ ngồi đây mười lăm phút."}]},
	{"id": "tue", "voice": "pho_gia", "name": "Bác Tuệ", "look": {"shirt": "#5b6e58", "hair": "#c9c5bd"},
		"hello": "Vào đây. Quán này có hai luật: không bàn chuyện tiền, và ai bàn chuyện tiền thì trả tiền nước.",
		"again": "Cậu xe ôm quay lại rồi. Thế là hôm nay quán có khách quen.",
		"chat": [
			{"t": "Cậu chạy xe mà cứ đường lớn thì khổ. Bác chỉ cho cái ngõ này, hồi trẻ bác toàn đi để trốn bà nhà bác.", "fx": "ngo"},
			{"t": "Bác về hưu được mười năm thì chín năm rưỡi ngồi ở đây. Nửa năm kia là đi tìm chỗ ngồi."},
			{"t": "Con bác ở xa, năm nào cũng bảo Tết này về. Bác không hỏi nữa. Bác chỉ để sẵn cái đèn ngoài hiên."},
			{"t": "Trà ngon hay dở là ở người ngồi cùng. Trà này dở lắm, cậu ngồi thêm tí nữa đi."},
			{"t": "Ngày xưa bác cũng chở người ta, bằng xe đạp. Có một cô bác chở nhầm đường ba lần. Giờ cô ấy đang nấu cơm ở nhà."}]},
	{"id": "nhan", "voice": "pho_gia_nu", "name": "Bà Nhàn", "look": {"shirt": "#6b5a78", "female": true, "non": true, "hair": "#c9c5bd"},
		"hello": "Ngồi xuống cháu. Để bà lau cái ghế đã. Chạy từ sáng đến giờ hả, tay lạnh cóng thế kia.",
		"again": "Lại là cháu à? Gầy đi rồi. Hôm trước bà cũng bảo thế, nhưng hôm nay gầy thật.",
		"chat": [
			{"t": "Đứng đây mà đợi, tầm này người ta tan ra gọi xe đông lắm. Bà nhìn là bà biết.", "fx": "khach"},
			{"t": "Cháu ăn cơm chưa? Chưa ăn thì ăn kẹo lạc vào, đừng uống nước không, nó cồn ruột."},
			{"t": "Ông nhà bà mất rồi, mà chiều nào bà cũng rót hai cốc. Có hôm khách ngồi nhầm, bà cũng kệ, cho vui."},
			{"t": "Cháu bà dạy bà dùng điện thoại. Giờ bà biết gọi rồi, mà nó bận, nó không nghe."},
			{"t": "Tết nhất đến nơi rồi, gọi về cho mẹ đi cháu. Gọi xong muốn uống gì bà mời."}]},
	{"id": "luc", "voice": "pho_nam", "name": "Anh Lực", "look": {"shirt": "#2c6fbb"},
		"hello": "Làm cốc đi bạn ơi! Trà đá quán tôi lạnh nhất phố, lạnh hơn cả người yêu cũ.",
		"again": "Ơ, khách ruột! Ngồi đi, hôm nay tôi có kẹo lạc mới, giòn hơn hôm trước.",
		"chat": [
			{"t": "Xe bạn kêu lạch cạch kìa. Để tôi siết cho con ốc. Không lấy tiền, siết ốc là sở thích.", "fx": "oc"},
			{"t": "Tôi trước cũng chạy xe đấy. Ngã một phát, vợ bắt bán xe mua cái bàn với sáu cái ghế. Giờ sáu cái ghế này nuôi hai đứa học."},
			{"t": "Có chốt phía trước đấy bạn. Tôi không xui đâu nhé, tôi chỉ bảo là trời hôm nay đẹp, nên đi chậm.", "fx": "chot"},
			{"t": "Cuối năm ai cũng bảo bận. Thế mà quán tôi vẫn kín ghế. Bận kiểu gì tôi chịu, không hiểu."},
			{"t": "Khách của tôi có ông giám đốc với ông nhặt ve chai, ngồi cạnh nhau. Cùng một cái ghế nhựa, cùng kêu đau lưng."}]},
]
const DO := {
	"tra": ["Cốc trà đá ba nghìn. Uống một hơi, lạnh từ răng xuống tận bàn chân phanh.",
		"Cốc thứ hai uống chậm hơn. Đá kêu lách cách, như có ai đang đếm hộ bạn từng phút nghỉ.",
		"Bạn xin thêm cốc nữa. Chủ quán nhìn bạn, nhìn cái ghế, rồi nhìn sang nhà vệ sinh công cộng bên kia đường."],
	"nong": ["Cốc trà nóng bỏng cả hai bàn tay. Bạn cứ để thế. Cả ngày nay tay toàn cầm gió."],
	"keo": ["Miếng kẹo lạc giòn tan, gãy đánh tách một cái, đúng cái tiếng của Tết hồi bé."],
	"no": ["Bạn sờ túi, không đủ. Chủ quán xua tay, rót luôn: chuyện mấy nghìn để sang năm tính."],
	"het": ["Chuyện này hôm trước nghe rồi. Bạn vẫn nghe lại từ đầu, gật đúng những chỗ hôm trước đã gật."],
	"ngam_sang": ["Một ông cụ chở cây quất to hơn cả người. Một cô bé ngồi sau, ôm con cá chép trong túi ni lông. Ai cũng vội, mỗi bạn là đang ngồi."],
	"ngam_chieu": ["Nắng xiên ngang mặt đường. Người ta chở nhau, chở hoa, chở cả cái tủ lạnh. Cái gì cũng đang trên đường về nhà."],
	"ngam_toi": ["Đèn đường bật lên từng cái một. Quán bên cạnh kéo cửa cuốn, hẹn nhau sang năm."],
}
const PRICE := {"tra": 3000, "nong": 5000, "keo": 5000}
static func owner_at(p: Vector3) -> int:
	return int(CityMap.hash01(int(round(p.x)), int(round(p.z)), 11) * 3.999)
static func voice_lines() -> Array:
	var out: Array = []
	for o in OWNERS:
		out.append([o.voice, o.hello])
		out.append([o.voice, o.again])
		for c in o.chat: out.append([o.voice, c.t])
	return out
static func voice_narr() -> Array:
	var out: Array = []
	for k in DO: out.append_array(DO[k])
	return out
#== ContentStreet
class_name ContentStreet
extends RefCounted
const SHOUTS := {
	"va_nhe": [
		["pho_nam", "Đi đứng kiểu gì đấy ông ơi!"], ["pho_nu", "Ơ kìa! Mắt để ở nhà à em?"],
		["pho_tre", "Từ từ thôi anh ơi, Tết còn dài mà!"], ["pho_gia", "Vội thế thì đi từ hôm qua đi cháu!"], ["pho_nam", "Xe tôi chứ có phải xe điện đụng đâu!"],
		["pho_nu", "Chạm một cái rồi đấy nhé, chị ghi sổ!"], ["pho_tre", "Ui, anh em mình quen nhau à mà chào mạnh thế?"], ["pho_gia", "Phanh nó nằm bên phải, cháu ạ!"],
		["pho_nam", "Bằng lái ông mua ở chợ nào đấy?"], ["pho_nu", "Khéo nào khéo nào, chị đang chở trứng!"], ["pho_tre", "Xước nhẹ thôi, coi như dán tem cuối năm!"],
		["pho_gia_nu", "Từ từ cháu ơi, chợ Tết còn họp đến chiều ba mươi cơ mà!"], ["pho_nam", "Đường rộng thế mà ông chọn đúng tôi!"]],
	"suyt": [
		["pho_nu", "Giời ơi, rụng cả tim!"], ["pho_gia", "Tôi bảy mươi rồi, đừng có dọa tôi!"],
		["pho_nam", "Đua với ai đấy? Đua với ông Táo à?"], ["pho_tre", "Ối, suýt thì em lên bảng tin!"], ["pho_nu", "Đi thế thì bán xe mua mũ đi em!"],
		["pho_gia_nu", "Bà vừa thấy ông nhà bà vẫy tay gọi đấy!"], ["pho_nam", "Phanh! Phanh! Có phanh không đấy?"],
		["pho_tre", "Trời ơi, dép em bay đâu rồi?"], ["pho_gia", "Gió đâu mà mạnh thế không biết!"], ["pho_nu", "Ấy ấy! Hàng nhà người ta!"]],
	"cam_on": [
		["pho_gia", "Cảm ơn cháu nhé, tử tế quá."], ["pho_nu", "Cảm ơn em. Hôm nay gặp được người nhường đường, mừng thế!"],
		["pho_tre", "Anh xe ôm đỉnh quá, em cảm ơn!"]],
	"coi_nguoi": [
		["pho_gia", "Bấm gì mà bấm, tôi có điếc đâu!"], ["pho_nu", "Rồi rồi, đang chạy đây!"], ["pho_tre", "Vâng vâng, em đi ngay!"]],
	"coi_nhieu": [
		["pho_nam", "Bấm lắm thế! Còi mới mua à?"], ["pho_nu", "Em ơi, đây là đường, không phải đám cưới!"],
		["pho_gia", "Bấm nữa đi, bấm cho nó thành nhạc luôn!"]],
	"coi_dendo": [
		["pho_nam", "Đèn đỏ mà bấm còi, đèn nó có nghe đâu ông!"], ["pho_tre", "Anh ơi, bấm còi thì đèn cũng không xanh đâu!"]],
	"nguoc_lan": [
		["pho_nam", "Ê! Sang bên kia mà đi!"], ["pho_nu", "Đi ngược thế này là gặp ông bà ông vải sớm đấy em!"]],
	"via_he": [
		["pho_gia", "Vỉa hè của người đi bộ, có phải đường đua đâu!"], ["pho_nu", "Ơ cái cậu này, đổ hết hàng của tôi bây giờ!"]],
	"vuot_den": [
		["pho_nam", "Đèn đỏ đấy! Mù màu à?"], ["pho_gia", "Nhanh một phút, chậm cả cái Tết cháu ơi!"]],
	"nhan_ra": [
		["pho_tre", "Ơ, anh trong clip kìa! Anh ơi!"], ["pho_nu", "Đúng cái xe đấy rồi! Cất ghế vào, cất ghế vào!"], ["pho_gia", "Cậu tám vụ đấy à? Đi thong thả thôi nhé!"],
		["pho_nam", "Ông nổi tiếng thế mà vẫn chạy xe ôm à?"], ["pho_gia_nu", "Cháu ơi, hôm nay mấy vụ rồi?"], ["pho_tre", "Cho em xin chữ ký vào bó bột với!"]],
	"ne": [
		["pho_nu", "Chạy đi! Nó đến đấy!"], ["pho_nam", "Tránh ra! Tránh ra! Người nổi tiếng!"], ["pho_gia", "Tôi già rồi mà vừa nhảy được một mét đấy!"],
		["pho_gia_nu", "Lên vỉa hè! Mà vỉa hè nó cũng lên đấy!"], ["pho_tre", "Báo động đỏ! Báo động đỏ!"]],
	"tong_nua": [
		["pho_nam", "Lại ông à? Thôi đưa đây, tôi biết giá rồi."], ["pho_nu", "Lần thứ mấy rồi hả em? Chị quen rồi, đi đi."], ["pho_gia", "Khỏi xin lỗi. Bác nghe nhiều rồi."],
		["pho_tre", "Anh ơi mình làm thẻ tích điểm được không?"], ["pho_gia_nu", "Bà không sao, cháu có sao không?"]],
	"cho": [
		["pho_nu", "Vàng! Vàng ơi! Về ngay, mẹ cho ăn cơm!"], ["pho_gia", "Cái con chó này, sang đường mà không xin phép ai!"]],
	"do_xe": [
		["pho_nam", "Rồi rồi, ra ngay đây! Mua có bát bún mà cứ giục!"], ["pho_nu", "Chị xin, chị xin! Chị đỗ có một tí thôi mà!"]],
}
const CRASHES := [
	{"id": "xuexoa", "xe": ["bike"], "title": "Anh thợ sơn", "voice": "pho_nam",
		"open": "Không sao, không sao! Xe tôi móp sẵn rồi, thêm một vết cho nó cân.",
		"options": [
			{"t": "Em xin lỗi anh. Anh có đau ở đâu không?", "fx": {"kind": 2, "rep": 1, "minutes": 2}, "after": ["Anh phủi quần, cười: “Đau nhất là cái ví cuối năm.”"]},
			{"t": "Gửi anh một trăm uống nước.", "fx": {"money": -100000, "kind": 3, "rep": 1, "minutes": 2}, "after": ["Anh dúi lại năm mươi nghìn. “Mỗi người một nửa, cùng cảnh cả.”"], "back": 50000},
			{"t": "Gật đầu rồi đi luôn.", "fx": {"kind": -2}, "after": ["Anh nhìn theo, nói với: “Ừ, năm mới an toàn nhé!” Tự dưng bạn thấy hơi ngượng."]}]},
	{"id": "anva", "xe": ["bike"], "title": "Ông chú nằm giữa đường", "voice": "pho_gia",
		"open": "Ối làng nước ơi! Gãy hết xương rồi! Đền hai triệu, không là tôi nằm đây ăn Tết luôn!",
		"options": [
			{"t": "Thế cháu gọi xe đưa chú đi chụp phim ngay nhé.", "fx": {"kind": 4, "minutes": 5}, "after": ["Ông chú mở một mắt. “Chụp phim à? Có mất tiền không?”", "Nghe nói phải nằm lại theo dõi hai ngày, ông bật dậy, phủi mông: “Ơ, tự nhiên thấy khỏe rồi!” Cả phố cười."]},
			{"t": "Đền chú ba trăm, chú dậy giúp cháu.", "fx": {"money": -300000, "minutes": 3}, "after": ["Ông chú đứng dậy nhanh hơn cả lúc ngã. “Lần sau đi cẩn thận nhé!” Rồi ông chạy bộ sang đường."]},
			{"t": "Cãi: chú tạt đầu xe cháu trước mà!", "fx": {"kind": -1, "minutes": 9}, "after": ["Hai bên cãi nhau chín phút. Một bà bán xôi đứng ra phân xử: “Cả hai sai! Mỗi người mua cho tôi một gói xôi!”", "Bạn mất hai mươi nghìn, nhưng xôi ngon."], "extra": -20000}]},
	{"id": "shipper", "xe": ["bike"], "title": "Bạn giao hàng", "voice": "pho_tre",
		"open": "Thôi chết, đơn hai chục quả trứng của em! Giờ thành đơn trứng rán rồi anh ơi!",
		"options": [
			{"t": "Anh đền tiền trứng. Bao nhiêu em?", "fx": {"money": -80000, "kind": 3, "rep": 1, "minutes": 3}, "after": ["“Tám mươi anh ạ.” Cậu gọi cho khách: “Dạ chị ơi, trứng nhà mình nở… à không, vỡ rồi ạ.”"]},
			{"t": "Anh gọi khách xin lỗi cùng em.", "fx": {"kind": 4, "rep": 2, "minutes": 6}, "after": ["Khách nghe xong cười phá lên: “Thôi, cô định làm món trứng đúc. Đỡ phải đập.” Cậu shipper cúi đầu cảm ơn bạn mãi."]},
			{"t": "Em cũng phóng nhanh mà.", "fx": {"kind": -3, "minutes": 4}, "after": ["Cậu im lặng, lấy khăn giấy lau từng quả còn lành. Khách ngồi sau bạn thở dài."]}]},
	{"id": "xaydung", "xe": ["bike"], "title": "Anh nóng tính", "voice": "pho_nam",
		"open": "Này! Đi kiểu gì thế hả? Xe tôi vừa rửa xong hôm qua đấy!",
		"options": [
			{"t": "Em sai, em xin lỗi anh. Em đền tiền rửa xe.", "fx": {"money": -50000, "kind": 3, "minutes": 2}, "after": ["Mặt anh giãn ra ngay. “Thôi, biết xin lỗi là được. Cuối năm ai cũng vội.” Anh chỉ cầm hai mươi nghìn."], "back": 30000},
			{"t": "Đứng im nghe anh ấy mắng hết.", "fx": {"kind": 1, "minutes": 5}, "after": ["Mắng được ba phút, anh hết hơi. “…Mà em chạy từ sáng chưa ăn gì à? Mặt tái mét thế.” Anh đưa bạn cái kẹo lạc."]},
			{"t": "Mắng lại.", "fx": {"kind": -5, "rep": -2, "minutes": 7}, "after": ["Hai người đứng giữa đường chỉ mặt nhau, xe cộ bấm còi ầm ĩ. Chẳng ai thắng. Khách của bạn nhìn đồng hồ."]}]},
	{"id": "quat", "xe": ["quat"], "title": "Người chở quất", "voice": "pho_nu",
		"open": "Ối cây quất của tôi! Rụng hết quả rồi, còn mỗi lá thì ai mua hả giời?",
		"options": [
			{"t": "Xuống xe nhặt quất giúp chị.", "fx": {"kind": 4, "rep": 2, "minutes": 8}, "after": ["Bạn, chị bán quất và hai người qua đường bò ra nhặt. Chị lấy băng dính gắn lại từng quả. “Nhìn xa thì cũng như thật.”"]},
			{"t": "Em mua luôn cây này.", "fx": {"money": -250000, "kind": 2, "rep": 2, "minutes": 4, "item": "quat"}, "after": ["Chị mừng rỡ, tặng kèm một quả bưởi. Cây quất hơi trụi được gửi về phòng trọ. Đạt đặt tên cho nó là Trọc."]},
			{"t": "Xin lỗi rồi đi.", "fx": {"kind": -3, "rep": -1}, "after": ["Quả quất cuối cùng lăn theo bánh xe bạn một đoạn dài, như thể nó cũng có điều muốn nói."]}]},
	{"id": "oto", "xe": ["car"], "title": "Chủ xe ô tô", "voice": "pho_nam",
		"open": "Xước sơn rồi em ơi. Xe anh mới lấy hôm rằm, còn chưa bóc hết ni lông.",
		"options": [
			{"t": "Em xin đền. Anh lấy bao nhiêu ạ?", "fx": {"money": -500000, "kind": 1, "rep": 1, "minutes": 4}, "after": ["Anh chụp ảnh vết xước, nhận năm trăm nghìn. “Anh lấy đúng tiền dặm sơn thôi.”"]},
			{"t": "Em chạy xe ôm, cho em xin trả một nửa.", "fx": {"money": -250000, "minutes": 5}, "after": ["Anh nhìn bạn, nhìn cái xe của bạn, rồi nhìn vết xước. “Thôi được. Một nửa. Nửa kia coi như lì xì sớm.”"]},
			{"t": "Phóng đi luôn.", "fx": {"kind": -7, "rep": -8, "flag": "hit_run"}, "run": true, "after": ["Trong gương, chủ xe đứng ngẩn ra. Khách của bạn không nói gì suốt một đoạn dài."]}]},
	{"id": "xebuyt", "xe": ["bus"], "title": "Bác tài xe buýt", "voice": "pho_gia",
		"open": "Xe bác mười tấn mà cháu cũng húc à? Cháu định thi gan với bác đấy à?",
		"options": [
			{"t": "Cháu xin lỗi bác, cháu thua ạ.", "fx": {"kind": 2, "minutes": 2}, "after": ["Bác cười rung cả vô lăng. Cả xe buýt thò đầu ra vẫy bạn. “Đi sau thì chừa cái mạng ra nghe chưa!”"]},
			{"t": "Bác phanh gấp quá mà.", "fx": {"minutes": 3}, "after": ["“Phanh gấp vì có bà cụ sang đường.” Bác chỉ. Bà cụ vẫy tay với bạn. Bạn hết cãi."]}]},
	{"id": "bagac", "xe": ["bagac"], "title": "Anh xe ba gác", "voice": "pho_nam",
		"open": "Đâm trúng cái tủ lạnh của người ta rồi! May mà tủ hỏng sẵn, đang chở đi sửa.",
		"options": [
			{"t": "Để em buộc lại dây giúp anh.", "fx": {"kind": 3, "rep": 1, "minutes": 6}, "after": ["Hai anh em chằng lại dây thun. Cái tủ lạnh tự nhiên kêu rè rè. “Ơ, nó chạy lại rồi! Đâm phát nữa xem nào!” Bạn từ chối."]},
			{"t": "Đền anh một trăm.", "fx": {"money": -100000, "kind": 2, "minutes": 2}, "after": ["“Cho xin, tối nay có tiền mua phong bì.” Anh đạp máy, khói đen mù mịt."]}]},
	{"id": "bacu", "xe": ["bacu", "ganhhang"], "title": "Bà cụ ngồi bệt xuống đường", "voice": "pho_gia_nu",
		"open": "Ối, bà không sao. Bà ngồi xuống nghỉ tí thôi. Mà cháu đi nhanh thế thì Tết có đến sớm hơn đâu?",
		"options": [
			{"t": "Đỡ bà dậy, dắt bà sang đường.", "fx": {"kind": 5, "rep": 3, "minutes": 6}, "after": ["Bà nắm tay bạn rất chặt. Sang tới nơi, bà lục túi cho bạn hai quả hồng xiêm."]},
			{"t": "Đưa bà vào hiệu thuốc xem cho chắc.", "fx": {"money": -120000, "kind": 6, "rep": 4, "minutes": 12}, "after": ["Cô dược sĩ xem kỹ: chỉ trầy khuỷu tay. Bà bảo: “Thằng bé này được. Biết quay lại là được.”"]},
			{"t": "Bỏ chạy.", "fx": {"kind": -12, "rep": -12, "flag": "hit_run"}, "run": true, "after": ["Bạn không dám nhìn gương. Khách ngồi sau nói nhỏ: “Sao lại đi?” Bạn không trả lời được."]}]},
	{"id": "tainghe", "xe": ["sinhvien"], "title": "Bạn trẻ đeo tai nghe", "voice": "pho_tre",
		"open": "Á! Em đang nghe đến đoạn cao trào… Mà anh ơi, em cũng sai, em có nhìn đường đâu.",
		"options": [
			{"t": "Em đứng dậy được không? Có đau đâu không?", "fx": {"kind": 4, "rep": 2, "minutes": 4}, "after": ["Bạn ấy xoay cổ chân, gật đầu. “Đau mỗi cái tôi. Em ngã trước quán có người em thích.”"]},
			{"t": "Đưa em năm chục mua bông băng.", "fx": {"money": -50000, "kind": 2, "rep": 1, "minutes": 2}, "after": ["“Em cảm ơn anh. Từ nay em tháo tai nghe khi sang đường.” Bạn ấy đeo lại tai nghe ngay sau đó."]},
			{"t": "Lần sau nhìn đường đi!", "fx": {"kind": -5, "rep": -2}, "after": ["Bạn ấy cúi mặt, tập tễnh đi vào lề. Khách của bạn khẽ nói: “Người ta đang đau mà.”"]}]},
	{"id": "nguoidt", "xe": ["nguoi"], "title": "Anh vừa đi vừa xem điện thoại", "voice": "pho_nam",
		"open": "Ui da! Khoan, để tôi gửi nốt cái tin nhắn đã. …Rồi, giờ thì đau!",
		"options": [
			{"t": "Đỡ anh dậy, xin lỗi.", "fx": {"kind": 4, "rep": 2, "minutes": 3}, "after": ["Anh phủi áo. “Tôi cũng sai. Vợ nhắn hỏi mua gà chưa, tôi hoảng quá.” Hai người bắt tay nhau."]},
			{"t": "Gửi anh một trăm tiền thuốc.", "fx": {"money": -100000, "kind": 3, "rep": 1, "minutes": 2}, "after": ["“Đủ tiền mua cái đùi gà.” Anh giơ ngón cái, đi tập tễnh mà vẫn xem điện thoại."]},
			{"t": "Bỏ chạy.", "fx": {"kind": -10, "rep": -10, "flag": "hit_run"}, "run": true, "after": ["Có tiếng gọi với theo. Bạn vặn ga. Cả đoạn đường sau đó không ai trong hai người nói gì."]}]},
	{"id": "bacsi", "xe": ["bike"], "title": "Cô y tá vừa tan ca", "voice": "pho_nu",
		"open": "Chị vừa trực mười hai tiếng cấp cứu xong. Em định cho chị làm thêm ca nữa à?",
		"options": [
			{"t": "Em xin lỗi chị. Chị có sao không?", "fx": {"kind": 3, "rep": 1, "minutes": 3}, "after": ["Chị tự bẻ cổ tay, gật gù: “Chưa gãy. Tay em run hơn tay chị đấy.” Rồi chị bắt bạn hít sâu ba lần mới cho đi."]},
			{"t": "Để em sửa lại cái gương cho chị.", "fx": {"kind": 3, "rep": 2, "minutes": 5}, "after": ["Bạn vặn lại gương. Chị soi, chỉnh tóc: “Đẹp. Ca này chị không ghi vào sổ.”"]},
			{"t": "Tại đường trơn chị ạ.", "fx": {"kind": -2, "minutes": 2}, "after": ["Chị nhìn xuống mặt đường khô cong, rồi nhìn bạn. Không nói gì, mà bạn thấy như vừa bị tiêm."]}]},
	{"id": "chuyentien", "xe": ["bike"], "title": "Đôi vợ chồng đang cãi nhau", "voice": "pho_nu",
		"open": "Đấy! Em đã bảo anh rẽ trái! Rẽ trái thì có ai đâm vào mình không?",
		"options": [
			{"t": "Dạ lỗi tại em, không phải tại anh nhà đâu ạ.", "fx": {"kind": 4, "rep": 2, "minutes": 3}, "after": ["Anh chồng nhìn bạn, mắt rưng rưng: “Cả năm nay mới có người nói câu đấy.”"]},
			{"t": "Đứng im, đợi hai người cãi xong.", "fx": {"kind": 1, "minutes": 7}, "after": ["Từ chuyện rẽ trái, hai người cãi sang chuyện biếu nhà ngoại mấy cân giò. Rồi họ lên xe đi mất, quên cả bạn."]},
			{"t": "Đúng là nên rẽ trái thật anh ạ.", "fx": {"kind": 2, "minutes": 4}, "after": ["Chị vợ vỗ đùi: “Thấy chưa!” Anh chồng nhìn bạn như nhìn kẻ phản bội."]}]},
	{"id": "goiqua", "xe": ["bike"], "title": "Anh chở giỏ quà Tết", "voice": "pho_nam",
		"open": "Giỏ quà biếu sếp của tôi! Chai rượu lăn đi đâu rồi? Giữ nó lại!",
		"options": [
			{"t": "Chạy theo nhặt chai rượu.", "fx": {"kind": 4, "rep": 2, "minutes": 5}, "after": ["Bạn chặn được chai rượu ngay miệng cống. Anh ôm nó như ôm con: “Cậu vừa cứu cái chức phó phòng của tôi.”"]},
			{"t": "Em đền anh hộp bánh móp.", "fx": {"money": -120000, "kind": 2, "rep": 1, "minutes": 3}, "after": ["Anh xoay mặt móp vào trong, thắt lại cái nơ. “Sếp tôi cũng chỉ nhìn mặt ngoài thôi.”"]},
			{"t": "Ai bảo anh buộc lỏng.", "fx": {"kind": -3, "rep": -1, "minutes": 3}, "after": ["Anh lẳng lặng nhặt từng gói hạt dưa. Người đi đường dừng lại nhặt giúp, còn bạn đứng nhìn."]}]},
	{"id": "tapxe", "xe": ["bike"], "title": "Chị mới tập xe", "voice": "pho_nu",
		"open": "Chị xin lỗi! Chị mới lấy bằng hôm qua! Ơ, mà hình như là em đâm chị?",
		"options": [
			{"t": "Vâng, là em ạ. Em xin lỗi chị.", "fx": {"kind": 3, "rep": 2, "minutes": 3}, "after": ["Chị thở phào: “May quá! Tức là chị đi đúng!” Chị vui đến mức cảm ơn bạn hai lần."]},
			{"t": "Chỉ chị cách giữ khoảng cách.", "fx": {"kind": 3, "rep": 1, "minutes": 5}, "after": ["Chị nghe chăm chú, rồi hỏi: “Thế sao em không giữ?” Khách của bạn cười sặc."]},
			{"t": "Im lặng, để chị ấy tự nhận lỗi.", "fx": {"kind": -5, "rep": -3, "minutes": 2}, "after": ["Chị rối rít xin lỗi thêm lần nữa. Bạn đi, mà câu đó cứ bám theo mấy ngã tư liền."]}]},
	{"id": "taxi", "xe": ["car"], "title": "Bác tài taxi", "voice": "pho_gia",
		"open": "Xe ôm với taxi vốn đã không ưa nhau, cậu lại còn làm cho nó đúng quy trình!",
		"options": [
			{"t": "Bác lấy bao nhiêu để cháu gửi ạ?", "fx": {"money": -300000, "kind": 2, "rep": 1, "minutes": 3}, "after": ["Bác xoa vết móp: “Ba trăm. Hãng nó trừ tôi bốn trăm, thôi tôi chịu một trăm cho có tình đồng nghiệp.”"]},
			{"t": "Mời bác cốc trà đá, cháu trình bày.", "fx": {"money": -10000, "kind": 1, "rep": 1, "minutes": 10}, "after": ["Trà chưa cạn, bác đã kể xong chuyện ba đứa con. “Thôi đi đi, vết này tôi bảo va cột điện.”"]},
			{"t": "Bác đỗ giữa đường mà.", "fx": {"kind": -2, "minutes": 6}, "after": ["“Tôi đỗ đón khách!” “Cháu cũng chở khách!” Hai khách nhìn nhau, rồi cùng nhìn đồng hồ."]}]},
	{"id": "xecuoi", "xe": ["car"], "title": "Xe hoa đám cưới", "voice": "pho_nam",
		"open": "Trời ơi, xe rước dâu! Còn mười phút nữa là qua giờ đẹp rồi em ơi!",
		"options": [
			{"t": "Anh đi trước đi, em chạy lên dẹp đường cho!", "fx": {"kind": 5, "rep": 4, "minutes": 5}, "after": ["Bạn vừa chạy vừa bấm còi mở lối. Đến nơi đúng giờ, cô dâu thò tay qua cửa kính đưa bạn gói kẹo hỉ."]},
			{"t": "Em mừng cưới hai trăm, coi như đền ạ.", "fx": {"money": -200000, "kind": 3, "rep": 2, "minutes": 2}, "after": ["Chú rể ghi tên bạn vào sổ mừng cưới. Dòng ghi: “Anh xe ôm, bạn đường.”"]},
			{"t": "Phóng đi luôn.", "fx": {"kind": -8, "rep": -8, "flag": "hit_run"}, "run": true, "after": ["Tiếng nhạc cưới xa dần sau lưng. Khách của bạn lẩm bẩm: “Đâm xe hoa mà cũng bỏ chạy được.”"]}]},
	{"id": "xebuyt2", "xe": ["bus"], "title": "Cô phụ xe buýt", "voice": "pho_nu",
		"open": "Em muốn lên xe thì ra bến mà vẫy, chứ ai lại gõ cửa kiểu này!",
		"options": [
			{"t": "Dạ em xin lỗi, em phanh không kịp.", "fx": {"kind": 2, "minutes": 2}, "after": ["Cô phẩy tay: “Bảy nghìn một vé, lần này cô miễn.” Cả khoang xe cười ồ."]},
			{"t": "Để em xem có ai trên xe bị sao không.", "fx": {"kind": 4, "rep": 2, "minutes": 5}, "after": ["Bạn lên hỏi từng người. Một bác đang ngủ mở mắt: “Đến bến rồi à?”"]}]},
	{"id": "bagac2", "xe": ["bagac"], "title": "Chú chở phông bạt đám cưới", "voice": "pho_gia",
		"open": "Bốn mươi cái ghế nhựa vừa đổ ra đường đấy. Cháu đếm hộ chú xem còn đủ không?",
		"options": [
			{"t": "Xếp lại ghế giúp chú.", "fx": {"kind": 4, "rep": 3, "minutes": 9}, "after": ["Xếp xong, đếm được bốn mươi mốt cái. Chú gãi đầu: “Thôi, cho cháu một cái.” Bạn đành từ chối."]},
			{"t": "Gửi chú năm chục mua dây buộc.", "fx": {"money": -50000, "kind": 1, "rep": 1, "minutes": 2}, "after": ["Chú nhét tiền vào mũ: “Dây thì chú có. Tiền này chú mua thuốc lào.”"]}]},
	{"id": "bacu2", "xe": ["bacu"], "title": "Bà cụ đi lễ chùa", "voice": "pho_gia_nu",
		"open": "Bà vừa khấn xin một năm bình an xong. Chưa ra khỏi cổng chùa được trăm mét!",
		"options": [
			{"t": "Đỡ bà ngồi dậy, nhặt lại đồ lễ.", "fx": {"kind": 5, "rep": 3, "minutes": 6}, "after": ["Bà phủi nải chuối, bẻ cho bạn một quả. “Lộc đấy. Ăn vào thì đi chậm lại.”"]},
			{"t": "Gọi điện cho con bà tới đón.", "fx": {"kind": 5, "rep": 3, "minutes": 14}, "after": ["Con trai bà tới, chưa kịp trách đã bị bà mắng trước: “Nó đứng đây với mẹ cả buổi, còn mày thì đâu?”"]},
			{"t": "Bỏ chạy.", "fx": {"kind": -12, "rep": -12, "flag": "hit_run"}, "run": true, "after": ["Tiếng bà gọi với theo, không phải mắng: “Cháu ơi, rơi cái găng tay này!” Bạn không quay lại."]}]},
	{"id": "ganhhang2", "xe": ["ganhhang"], "title": "Cô bán hàng rong", "voice": "pho_nu",
		"open": "Gánh bún riêu của tôi! Giờ thì cả phố được ăn, mà ăn dưới đất!",
		"options": [
			{"t": "Em đền cô cả gánh.", "fx": {"money": -200000, "kind": 5, "rep": 3, "minutes": 4}, "after": ["Cô cầm tiền, nhìn đôi quang gánh một lúc. “Thế là hôm nay cô được về sớm. Lâu lắm rồi đấy.”"]},
			{"t": "Quét dọn cùng cô, đền một nửa.", "fx": {"money": -100000, "kind": 4, "rep": 2, "minutes": 9}, "after": ["Hai cô cháu dọn sạch một góc phố. Cô vét được bát cuối, dúi cho bạn: “Ăn đi, bún này chưa chạm đất.”"]},
			{"t": "Bỏ chạy.", "fx": {"kind": -12, "rep": -12, "flag": "hit_run"}, "run": true, "after": ["Mùi riêu cua bám vào bánh xe, đi ba con phố vẫn còn ngửi thấy."]}]},
	{"id": "sinhvien2", "xe": ["sinhvien"], "title": "Bạn sinh viên ôm đồ án", "voice": "pho_tre",
		"open": "Mô hình đồ án của em! Ba đêm không ngủ! Mà thôi, chắc thầy cũng không nhận ra khác đâu.",
		"options": [
			{"t": "Ngồi dán lại cùng em.", "fx": {"kind": 4, "rep": 3, "minutes": 10}, "after": ["Căn nhà mô hình giờ có thêm một bức tường nghiêng. Bạn ấy ngắm: “Trông có hồn hơn hẳn.”"]},
			{"t": "Đưa em năm chục mua keo.", "fx": {"money": -50000, "kind": 2, "rep": 1, "minutes": 2}, "after": ["“Anh ơi keo có mười lăm nghìn.” “Thì mua thêm cái bánh mì.” Bạn ấy cười, đói thật."]},
			{"t": "Đi đứng phải nhìn chứ!", "fx": {"kind": -5, "rep": -2}, "after": ["Bạn ấy lí nhí xin lỗi, ôm mớ bìa gãy đi vào lề. Người sai là bạn, mà người xin lỗi lại là bạn ấy."]}]},
	{"id": "sinhvien3", "xe": ["sinhvien", "nguoi"], "title": "Bạn trẻ đang quay phim", "voice": "pho_tre",
		"open": "Khoan đứng dậy! Để em xem lại đã. Trời, góc này đẹp quá anh ơi!",
		"options": [
			{"t": "Em có đau không đã?", "fx": {"kind": 3, "rep": 2, "minutes": 3}, "after": ["“Đau chứ anh. Nhưng mười nghìn lượt xem thì hết đau.” Bạn ấy xin phép che mặt bạn lại."]},
			{"t": "Xin em đừng đăng, anh gửi tiền thuốc.", "fx": {"money": -100000, "kind": 1, "minutes": 3}, "after": ["Bạn ấy xóa ngay trước mặt bạn, trả lại tiền. “Em đùa thôi. Anh đi cẩn thận nhé.”"], "back": 100000},
			{"t": "Bỏ chạy.", "fx": {"kind": -10, "rep": -12, "flag": "hit_run"}, "run": true, "after": ["Máy vẫn đang quay. Bạn nhớ ra điều đó khi đã đi được hai ngã tư."]}]},
	{"id": "nguoitaplac", "xe": ["nguoi"], "title": "Chú đi bộ thể dục", "voice": "pho_gia",
		"open": "Bác sĩ bảo đi bộ cho khỏe tim. Cháu vừa thử tim chú đấy à?",
		"options": [
			{"t": "Chú ngồi xuống nghỉ, cháu mua chai nước.", "fx": {"money": -10000, "kind": 4, "rep": 2, "minutes": 5}, "after": ["Chú uống nửa chai, xem cái đồng hồ đo nhịp tim: “Một trăm bốn mươi! Bằng chạy hai cây số. Cảm ơn cháu.”"]},
			{"t": "Đưa chú đi khám cho yên tâm.", "fx": {"money": -150000, "kind": 6, "rep": 4, "minutes": 14}, "after": ["Bác sĩ bảo chú khỏe hơn bạn. Bác sĩ còn dặn bạn ngủ thêm."]},
			{"t": "Bỏ chạy.", "fx": {"kind": -10, "rep": -10, "flag": "hit_run"}, "run": true, "after": ["Trong gương, chú đuổi theo được một đoạn khá xa. Chú khỏe thật."]}]},
	{"id": "nguoihoa", "xe": ["nguoi"], "title": "Chị ôm bó lay ơn", "voice": "pho_nu",
		"open": "Gãy mất mấy bông rồi! Chị chọn cả buổi sáng để thắp hương cho mẹ chị đấy.",
		"options": [
			{"t": "Em xin lỗi chị. Để em đi mua bó khác.", "fx": {"money": -80000, "kind": 5, "rep": 3, "minutes": 7}, "after": ["Chị cầm bó mới, rút một bông cài lên xe bạn. “Mẹ chị ngày xưa cũng hay nói: có lòng là được.”"]},
			{"t": "Nhặt lại hoa, cắt ngắn cho đều.", "fx": {"kind": 3, "rep": 2, "minutes": 6}, "after": ["Bó hoa ngắn đi một gang, mà nhìn lại tươi hơn. Chị gật đầu, mắt vẫn hơi đỏ."]},
			{"t": "Cứ thế đi tiếp.", "fx": {"kind": -7, "rep": -4}, "after": ["Chị không gọi lại. Khách ngồi sau quay đầu nhìn rất lâu."]}]},
	{"id": "nguoicho", "xe": ["nguoi"], "title": "Ông đang dắt chim đi dạo", "voice": "pho_gia",
		"open": "Suỵt! Ngã thì ngã, đừng nói to. Con chào mào của ông nó đang tập hót.",
		"options": [
			{"t": "Đỡ ông dậy, thì thầm xin lỗi.", "fx": {"kind": 4, "rep": 2, "minutes": 4}, "after": ["Ông thì thầm: “Không sao.” Đúng lúc ấy con chim hót một tràng dài. Ông nắm chặt tay bạn, xúc động."]},
			{"t": "Nhặt cái lồng, đền ông tiền cám chim.", "fx": {"money": -50000, "kind": 3, "rep": 1, "minutes": 2}, "after": ["“Cám này nhập ngoại đấy, đắt hơn cơm ông ăn.” Ông vẫn nhận đúng năm mươi nghìn."]},
			{"t": "Bỏ chạy.", "fx": {"kind": -10, "rep": -10, "flag": "hit_run"}, "run": true, "after": ["Con chào mào kêu theo một tiếng, nghe rõ mồn một là không phải khen."]}]},
	{"id": "quat2", "xe": ["quat"], "title": "Anh chở đào thuê", "voice": "pho_nam",
		"open": "Cành này ông chủ dặn thiếu một nụ trừ mười nghìn. Em giúp anh đếm xem rụng mấy nụ rồi?",
		"options": [
			{"t": "Đếm thật.", "fx": {"kind": 3, "rep": 2, "minutes": 8}, "after": ["Hai người đếm tới bốn mươi thì quên mất đang ở số mấy. Anh cười: “Thôi, ông ấy cũng không đếm nổi đâu.”"]},
			{"t": "Đền anh trăm rưỡi.", "fx": {"money": -150000, "kind": 3, "rep": 1, "minutes": 2}, "after": ["Anh rút lại năm chục đưa bạn. “Rụng có mười nụ thôi, anh nói thách đấy.”"], "back": 50000},
			{"t": "Xin lỗi rồi đi.", "fx": {"kind": -2, "rep": -1}, "after": ["Cánh đào dính vào áo mưa của bạn đến tận tối mới rơi."]}]},
]
const POLICE_TALK := [
	{"t": "Em sai rồi ạ. Em xin nhận lỗi.", "p": 0.35,
		"ok": ["Anh nhìn bạn, nhìn chồng biên bản dày cộp trên bàn. “Biết nhận lỗi là tốt. Lần này nhắc nhở. Lần sau tôi viết đấy.”"],
		"no": ["“Nhận lỗi thì tốt. Nhưng lỗi thì vẫn là lỗi.” Anh xé tờ biên bản, chữ rất đẹp."]},
	{"t": "Anh ơi, em giải thích một chút được không ạ?", "p": 0.2, "p_hurry": 0.75,
		"ok": ["Anh nghe hết, gật đầu. “Được rồi, lý do chính đáng. Nhưng đi cẩn thận, tới nơi muộn còn hơn không tới.”"],
		"no": ["“Hôm nay tôi nghe mười bảy lý do rồi. Của anh đứng thứ mười hai.” Anh vẫn viết."]},
	{"t": "Năn nỉ: cuối năm rồi, anh thương em với!", "p": 0.12,
		"ok": ["Anh thở dài. “Nãy giờ anh là người thứ ba hát bài này. Nhưng hát hay nhất. Đi đi, chậm thôi.”"],
		"no": ["“Cuối năm nên tôi mới phải đứng đây, chứ tôi cũng muốn về gói bánh chưng.” Anh đưa bạn tờ biên bản."]},
]
const POLICE_OPEN := {
	"red": "Anh vừa vượt đèn đỏ ở ngã tư. Cho xem giấy tờ xe.",
	"wrong": "Đường này một chiều. Biển to thế kia anh không thấy à?",
	"lane": "Anh đi sang làn ngược chiều. Bên này là của người ta.",
	"speed": "Anh chạy quá tốc độ. Đường phố chứ có phải đường đua đâu.",
	"sidewalk": "Vỉa hè dành cho người đi bộ. Anh dắt xe xuống giúp tôi.",
	"line": "Vạch liền là không được đè, không được cắt ngang. Anh vừa đi qua nó đấy.",
	"hit_run": "Có người báo anh va chạm rồi bỏ đi. Mời anh dừng xe.",
}
const PASS_CRASH := ["Ối! Có ai bị sao không?", "Lại nữa à? Đi bộ khéo còn nhanh hơn đấy!", "Từ từ thôi, tim rớt lại đằng kia rồi!", "Thế này thì phải đội hai cái mũ mới đủ."]
static func voice_lines() -> Array:
	var out: Array = []
	for k in SHOUTS:
		out.append_array(SHOUTS[k])
	for c in CRASHES:
		out.append([c.voice, c.open])
		for o in c.options: out.append_array(Acting.quotes(o.after, c.voice).filter(func(x): return x[0] != ""))
	out.append_array(ContentWild.voice_lines())
	for k in POLICE_OPEN:
		out.append(["congan", POLICE_OPEN[k]])
	return out
#== ContentTalk
class_name ContentTalk
extends RefCounted
const CHAR := {
	"hung": [
		["Bác đi làm về muộn thế ạ?", "Muộn mới là bình thường. Về sớm, nhà lại hỏi.", 1, "Thế mai bác lại đi sớm ạ?", "Sáu giờ. Thành nếp rồi, đổi giờ thì không biết làm gì.", 1],
		["Tết này bác có về quê không ạ?", "", 1],
		["Điện thoại bác cứ rung kìa.", "", 0],
	],
	"linh": [
		["Em đi làm ca tối à?", "", 1, "Đứng cả tối chắc mỏi lắm nhỉ?", "Mỏi chân thôi anh. Cuối ca được ăn lẩu, thế là hòa.", 3],
		["Em quê ở đâu thế?", "", 1, "Tết trên ấy có gì vui không em?", "Vui lắm anh. Cả bản thức canh nồi bánh, trẻ con chạy quanh bếp, đứa nào cũng nhọ nhem.", 3],
		["Tết em có về nhà không?", "", 1],
	],
	"lua": [
		["Bà đi chợ sớm thế ạ?", "", 1, "Bà trồng những rau gì ạ?", "Cải cúc, xà lách, với cả mùi già. Mùi già để người ta đun nước tắm tất niên, năm nào cũng hết sớm.", 3],
		["Bà bán rau lâu chưa ạ?", "Hơn bốn mươi năm rồi cháu ạ. Từ hồi còn gánh bộ qua cầu.", 2, "Qua cầu sớm thế có rét không bà?", "Rét chứ. Nhưng gánh nặng thì người nó ấm.", 2],
		["Con cháu bà ở đâu ạ?", "", 1],
	],
	"viet": [
		["Anh về Việt Nam ăn Tết à?", "Ừ. Bên kia Tết là ngày đi làm. Anh toàn ăn Tết một mình với cái bánh chưng đông lạnh.", 2, "Bánh chưng đông lạnh ăn được không anh?", "Ăn được. Nhưng nó… im lặng quá.", 3],
		["Anh thấy Hà Nội khác nhiều không?", "Khác hết. Chỉ có tiếng còi xe là anh nhận ra ngay.", 2],
		["Anh nói tiếng Việt giỏi quá.", "Anh nói một mình trong bếp ba mươi năm đấy em. Sợ quên.", 3],
	],
	"hanh": [
		["Chị đi bán hàng à?", "", 1, "Dạo này bán được không chị?", "Được em ạ. Trẻ con thì Tết nào cũng phải có áo mới. Người lớn thì thôi.", 2],
		["Chị có lạnh không?", "Chị quen rồi. Có mỗi hai bàn tay là hay cóng.", 1, "Hay chị đút tay vào túi áo em cho đỡ gió?", "Thôi, chị kéo tay áo xuống là được. Cảm ơn em nhé.", 3],
		["Chị cứ nghỉ đi, em đi cẩn thận.", "Ừ. Lâu lắm mới có người bảo chị nghỉ.", 3],
	],
	"tamnga": [
		["Chị cố lên, sắp đến rồi!", "", 2],
		["Anh gọi bệnh viện báo trước chưa?", "Em gọi rồi! Mà em quên không nói tên vợ em! Em nói mỗi tên em!", 2, "Không sao, tới nơi người ta lo hết.", "Vâng, vâng. Anh nói gì em cũng tin hết!", 3],
	],
	"mai": [
		["Cô lên Hà Nội lâu chưa ạ?", "Cô đi chuyến xe từ ba giờ sáng. Say xe quá, chẳng dám ăn gì.", 2, "Cô ăn tạm gì cho đỡ mệt nhé?", "Cô có nắm cơm đây rồi. Gặp được nó rồi hai mẹ con cùng ăn.", 3],
		["Cô có lạ đường không ạ?", "Lạ chứ cháu. Phố nào cũng giống phố nào, cô cứ nhìn cái gì cao cao mà nhớ.", 2],
		["Con cô làm gì ở đây ạ?", "", 1],
	],
	"thang": [
		["Bác chở gì mà nặng thế ạ?", "", 0],
		["Bác cần cháu giúp bê không ạ?", "Tôi bê từ hồi cậu chưa đẻ. Lo lái đi.", 1, "Vâng, thế cháu đi êm cho bác.", "Ừ. Thế là giúp rồi đấy.", 3],
	],
	"bao": [
		["Anh đang livestream à?", "", 3, "Mười bảy người thì có đơn nào không anh?", "Có một đơn! Của mẹ anh! Mẹ anh đặt để ủng hộ tinh thần!", 4],
		["Bánh chưng nhà anh ngon không?", "", 3, "Sao mua mười chỉ tặng một hả anh?", "Vì tặng hai là anh lỗ! Cả nhà thấy chưa, buôn bán thật thà!", 4],
		["Chào cả nhà!", "", 3],
	],
	"quan": [
		["Anh đi công tác à?", "Ừ, gần như thế. Công việc của anh toàn là đi hỏi người ta.", 1, "Hỏi thế người ta có trả lời không anh?", "Người ngại thì nhiều. Người muốn nói mà chưa dám nói còn nhiều hơn.", 2],
		["Anh hay qua khu này không?", "Dạo này thì hay. Mỗi hôm một giờ khác nhau.", 1],
		["Tết anh có được nghỉ không?", "Nghề anh thì Tết là lúc bận nhất. Vợ anh quen rồi, để phần cơm thôi chứ không chờ nữa.", 2],
	],
	"medat": [
		["Bác đi xe có mệt không ạ?", "Mệt gì cháu. Ngồi xe khách bác còn trông hộ người ta đàn gà con cơ mà.", 3, "Gà con đi xe khách cũng ngoan bác nhỉ?", "Ngoan hơn người lớn. Người lớn say xe kêu to hơn.", 3],
		["Ở nhà Đạt có hay làm nũng không bác?", "", 2],
		["Mắt bác đau lâu chưa ạ?", "", 1],
	],
	"son": [
		["Run à?", "", 2, "Xe tao tắt máy rồi mà vẫn rung?", "…Thì nó rung dư âm.", 4],
		["Thảo là người thế nào?", "", 2],
		["Trong tay mày cầm gì đấy?", "Không cầm gì. Tao viết sẵn mười hai chủ đề nói chuyện. Mồ hôi trôi mất bốn cái rồi.", 4, "Còn lại những chủ đề gì?", "Cá voi, thời tiết, cá voi hồi nhỏ. Với một chữ tao không đọc ra.", 4],
	],
	"khoa": [
		["Em làm ở Hoàng Kim à?", "", 0, "Làm thế có mệt không em?", "Mệt thì không mệt lắm. Chỉ là về phòng không ngủ được.", 2],
		["Em quê ở đâu?", "", 0],
		["Lâu chưa gọi về nhà?", "", 0],
	],
	"van": [
		["Trong va li kia có gì hả chị?", "", 3, "Bốn mươi con vịt giống nhau hết hả chị?", "Ba mươi chín con giống nhau. Có một con đội mũ. Chị nghĩ nó là trưởng phòng.", 4],
		["Chị nhận ra nhầm lúc nào?", "Lúc chị mở ra định lấy cái áo khoác. Chị lôi lên một cái mỏ vịt.", 4],
		["Va li của chị có gì quan trọng không?", "Sổ quyết toán cả năm của công ty. Giờ chắc có người đang đọc mà không hiểu gì.", 3],
	],
	"quyet": [
		["Sao anh chị không đi chung xe?", "", 2, "Mười hai năm rồi cơ ạ?", "Mười hai năm, cãi nhau chắc được bốn nghìn trận. Anh thắng ba.", 4],
		["Cãi nhau từ bao giờ thế anh?", "Từ cái biển rẽ đi Bắc Ninh. Anh bảo rẽ, cô ấy bảo đừng.", 3, "Thế cuối cùng ai đúng hả anh?", "Bọn anh đã ăn trưa ở Bắc Ninh. Em tự hiểu đi.", 4],
	],
	"lap": [
		["Sao phải đúng từng phút hả ông?", "Vì người ta hẹn nhau dưới cái đồng hồ ấy. Nó sai một phút là có hai người lỡ nhau.", 3, "Có ai lỡ nhau thật chưa ông?", "Có một lần, năm bảy chín. Từ đấy tôi không để nó sai nữa.", 3],
		["Ông sửa đồng hồ lâu chưa ạ?", "", 2],
		["Đến sớm thì sao ạ?", "", 2],
	],
	"nguyet": [
		["Cô về đâu khuya thế ạ?", "Về chỗ có nhiều hoa. Ở đó người ta đang đợi tôi… từ chiều.", 2, "Ai đợi cô thế ạ?", "Đông lắm. Họ đứng quanh một ngọn đèn, không ai nói gì.", 3],
		["Cô có lạnh không?", "", 1],
		["Sao cô không mang dép?", "", 2],
	],
	"thu_dau": [
		["Chị đang… chạy trốn ạ?", "", 3, "Thế khách khứa thì sao hả chị?", "Bốn trăm khách, chị quen ba mươi. Ba trăm bảy mươi người kia chắc chưa biết đâu.", 4],
		["Chú rể đâu hả chị?", "", 3],
		["Chị ăn gì chưa?", "", 3],
	],
}
const GUEST := {
	"sinhvien": [
		["Về quê ăn Tết à em?", "Vâng, em đi từ hè tới giờ mới về đấy anh. Mẹ em gọi ba cuộc từ sáng rồi.", 3, "Về tới nhà việc đầu tiên làm gì?", "Ngủ ạ! Rồi dậy ăn, rồi lại ngủ.", 3],
		["Vali nặng thế, mang gì về đấy?", "", 2],
		["Thi xong hết chưa em?", "Xong rồi anh. Còn điểm thì để ra Tết em mới dám xem.", 3],
	],
	"vanphong": [
		["Tăng ca muộn thế à?", "Ừ, chốt sổ cuối năm. Đèn cả tầng tắt hết rồi, còn mỗi bàn mình sáng.", 1, "Thế bao giờ được nghỉ?", "Chiều hai chín. Sếp bảo thế, mình cứ tin tạm.", 2],
		["Cuối năm chắc bận lắm nhỉ?", "Bận. Nhưng ngồi xe thế này là đỡ rồi, không ai bắt mở máy tính.", 2],
	],
	"tatnien": [
		["Tất niên vui không anh?", "Vui! Hát được một bài, quên lời mất nửa bài. Mà không ai biết đâu nhé.", 3, "Anh hát bài gì thế?", "Tôi cũng không nhớ. Nhưng tôi hát hay lắm.", 4],
		["Anh ngồi vững nhé.", "Tôi vững như… như cái gì vững nhỉ. Như cậu đấy!", 3],
		["Về nhà vợ có mắng không anh?", "Không mắng. Vợ tôi chỉ nhìn thôi. Nhìn còn sợ hơn.", 3],
	],
	"dao": [
		["Đào đẹp thế, mua ở đâu đấy chị?", "Trên Nhật Tân em ạ. Chị đi ba vườn mới chọn được cành này đấy.", 3, "Ba vườn cơ ạ? Chị kỹ thế.", "Mẹ chị khó tính lắm. Năm ngoái hoa nở sớm hai ngày, cụ nhắc đến tận Trung thu.", 4],
		["Cành này chơi được đến rằm không chị?", "Được chứ. Hơ gốc qua lửa rồi cắm nước ấm, khéo còn quá rằm.", 3],
	],
	"nuocngoai": [
		["Where are you from?", "I'm from Canada. Very cold. Hà Nội cũng… lạnh, nhưng lạnh ướt!", 3, "Do you like Vietnamese food?", "Yes! Bún chả! Tôi ăn ba bát, one day!", 4],
		["Tết là năm mới, new year!", "Oh, new year! Everybody buys a tree and rides home with it. I love it!", 3],
	],
	"meconbenhvien": [
		["Cô cứ yên tâm, sắp đến rồi.", "Ừ, có cháu nói thế cô cũng đỡ sốt ruột.", 2, "Cô mang cháo vào cho anh ấy ạ?", "Ừ, cháo hành. Hồi bé cứ ốm là nó đòi, giờ hai mươi mấy tuổi vẫn đòi.", 3],
		["Bác sĩ bảo sao hả cô?", "Bảo bó bột ba tuần. Nó hỏi ngay là ba tuần có chạy xe được không, cô chỉ muốn đánh cho một cái.", 2],
	],
	"lua": [
		["Em đi đâu gấp thế?", "Có tí việc thôi anh. Việc vặt ấy mà.", 0, "Việc vặt mà vội thế?", "Anh hỏi kỹ thế, anh làm bên điều tra à?", 0],
		["Hẹn ai ngoài đấy à em?", "Hẹn thằng bạn. Bạn mới quen thôi.", 0],
	],
	"buonchuyen": [
		["Cô đi chợ mua gì ạ?", "Mua có mớ hành thôi, mà nghe được bốn chuyện. Lãi!", 4, "Chuyện nào hay nhất hả cô?", "Ông bán cá với bà bán đậu thôi không nói chuyện nữa. Cô nghi là yêu nhau.", 4],
		["Ngõ mình có chuyện gì vui không cô?", "", 4],
	],
	"khoecon": [
		["Con chú học gì ạ?", "Kỹ sư môi trường. Nó bảo để sau này sông Tô Lịch bơi được. Chú bảo con cứ bơi trước đi.", 4, "Đi xa thế chú có nhớ không?", "Nhớ gì, có điện thoại mà. …Chú học gọi video từ tháng trước rồi.", 4],
		["Chú đi đâu đấy ạ?", "Đi in cái ảnh nó ra. In to. Treo phòng khách.", 3],
	],
	"gatrong": [
		["Con gà đẹp thế anh!", "", 3, "Ba giờ sáng thì hàng xóm nói gì không anh?", "Hàng xóm đang đếm từng ngày tới giao thừa đấy em.", 4],
		["Nuôi lâu chưa anh?", "Tám tháng. Giờ con gái anh đặt tên cho nó rồi, anh không biết cúng kiểu gì nữa.", 4],
	],
	"xemboi": [
		["Thầy có hay không chị?", "Hay chứ! Thầy bảo năm nay chị mất tiền. Xong thầy thu năm trăm. Đúng ngay!", 4, "Thế chị có đi xem nữa không?", "Có. Thầy bảo chị sẽ quay lại mà.", 4],
		["Cuối năm đi lễ đông không chị?", "Đông lắm. Chị vái nhầm sang mâm nhà người ta, thôi coi như chúc hộ.", 3],
	],
	"capdoi": [
		["Anh ổn không ạ?", "Ổn. Mình đang học phân biệt mười hai màu hồng.", 2, "Hay anh chụp ảnh gửi chị chọn?", "…Sao bạn không nói sớm hơn hai tiếng nhỉ.", 4],
		["Anh mua quà Tết à?", "Mua khăn cho mẹ vợ. Khó hơn thi đại học.", 3],
	],
	"bacxeom": [
		["Bác chạy xe ôm lâu chưa ạ?", "Ba mươi năm. Đời xe thứ tư. Vợ thì vẫn đời đầu.", 4, "Bí quyết là gì hả bác?", "Xe thì thay dầu đúng hạn. Vợ thì về đúng giờ cơm.", 4],
		["Hồi xưa có app không bác?", "App là cái mồm tôi đây. Gọi một tiếng cả ngã tư nghe thấy.", 4],
	],
	"cogiao": [
		["Cô dạy môn gì ạ?", "Cô dạy văn. Nói xong câu ấy là ai cũng tự dưng ngồi thẳng lưng.", 3, "Hồi xưa em kém văn lắm cô ạ.", "Kém văn mà nói chuyện dễ nghe thế này là được rồi. Cô chấm lại cho bảy điểm.", 4],
		["Cô nghỉ Tết chưa ạ?", "Mai cô nghỉ. Học trò nghỉ từ hôm qua rồi, tức là đầu óc chúng nó nghỉ từ tuần trước.", 3],
	],
	"fan": [
		["Em xem clip nào của anh?", "Vụ gánh bún ạ! Em xem mười một lần. Lần nào em cũng mong anh phanh kịp.", 3, "Anh cũng mong thế đấy.", "Thế thì anh với em cùng phe rồi!", 4],
		["Em đội mũ chặt chưa?", "Chặt rồi ạ! Em còn mặc hai cái áo khoác nữa.", 3],
	],
	"baohiem": [
		["Bảo hiểm gì mà đắt thế chị?", "Đắt là vì có tên em trong bảng tính đấy.", 3, "Bao giờ thì em được giảm giá?", "Khi nào em chạy một tuần mà chị không ký được hợp đồng nào.", 4],
		["Nghề chị có vui không?", "Vui lúc khách gọi hỏi thăm. Buồn lúc khách gọi hỏi thủ tục.", 3],
	],
	"mugoi": [
		["Cô mang gối làm gì ạ?", "Gối trước phòng cháu phanh, gối sau phòng người ta không phanh.", 4, "Thế bên cạnh thì sao cô?", "Bên cạnh thì cô nhờ trời.", 4],
		["Cô có nóng không ạ?", "Ấm. Rét này cô còn định đeo cả chăn.", 3],
	],
}
const SMALL := ["Đường hôm nay đông quá nhỉ.", "Trời này đi xe lạnh thật.", "Cuối năm ai cũng vội."]
const NO_SMALL := ["nuocngoai", "tamnga", "nguyet", "thang"]
static func of(ride: Dictionary) -> Array:
	var c: String = ride.get("char", "guest")
	return GUEST.get(ride.get("archetype", ""), []) if c == "guest" else CHAR.get(c, [])
static func asked(ride: Dictionary) -> Dictionary:
	var c: String = ride.get("char", "guest")
	if c == "guest":
		if not ride.has("asked"): ride.asked = {}
		return ride.asked
	if not Game.s.has("asked"): Game.s.asked = {}
	if not Game.s.asked.has(c): Game.s.asked[c] = {}
	return Game.s.asked[c]
static func next(ride: Dictionary, n: int = 2) -> Array:
	var done := asked(ride)
	var out: Array = []
	for ch in of(ride):
		for i in range(0, ch.size(), 3):
			if not done.has(ch[i]):
				if i > 0 and ride.get("last_q", "") == ch[i - 3]: out.push_front(ch[i])
				else: out.append(ch[i])
				break
	if not ride.get("char", "") in NO_SMALL and not ride.get("archetype", "") in NO_SMALL:
		for q in SMALL:
			if not ride.get("small", {}).has(q): out.append(q)
	return out.slice(0, n)
static func answer(ride: Dictionary, q: String) -> Dictionary:
	for ch in of(ride):
		for i in range(0, ch.size(), 3):
			if ch[i] == q:
				var line: String = ch[i + 1]
				if line == "":
					for r in ride.get("free_rules", ride.get("free", [])):
						if Filters.has_any(q, r.k):
							line = r.line
							break
				return {"line": line, "mood": ch[i + 2]} if line != "" else {}
	return {}
static func mark(ride: Dictionary, q: String) -> void:
	ride.last_q = q
	if q in SMALL:
		if not ride.has("small"): ride.small = {}
		ride.small[q] = true
	else:
		asked(ride)[q] = true
#== ContentWeek
class_name ContentWeek
extends RefCounted
const CHARS := {
	"lua": {
		"name": "Bà Lựu", "shirt": Color("#6b4f3a"), "hat": "non", "older": true, "talk_pref": 0.5,
		"weights": {"smooth": 0.4, "ontime": 0.1, "safe": 0.2, "talk": 0.25, "kind": 0.05},
		"suggest": ["Bà đi chợ sớm thế ạ?", "Bà bán rau lâu chưa ạ?", "Con cháu bà ở đâu ạ?"],
		"comments": {"high": "Cháu ngoan quá. Bà cho thêm mớ rau, cầm về mà nấu.", "mid": "Ừ, cảm ơn cháu.", "low": "Đi gì mà như ma đuổi…"},
		"deflect": ["Ừ…", "Già rồi, nhớ trước quên sau cháu ạ.", "Thôi chuyện cũ."],
		"line_bump": "Ối giời ơi cái lưng tôi.", "line_red": "Đèn đỏ đấy cháu, đêm hôm cũng phải dừng.",
		"free": [
			{"k": ["con", "cháu", "gia đình", "ai ở nhà"], "line": "Thằng con bà đi Đức từ năm chín mươi. Mười năm nay không thư từ gì.", "mood": 2, "clue": "son"},
			{"k": ["canh cua", "nấu gì", "món", "ăn gì"], "line": "Nó thích canh cua rau đay nhất. Tết nào bà cũng nấu một nồi, phần nó.", "mood": 3, "clue": "soup"},
			{"k": ["rau", "bán", "chợ"], "line": "Rau ngoài bãi giữa sông, bà tự trồng. Hai giờ sáng là phải ra chợ rồi.", "mood": 2},
			{"k": ["mệt", "lạnh", "khỏe"], "line": "Quen rồi cháu. Già thì ngủ ít.", "mood": 1},
		],
		"secrets": [{"id": "son_abroad", "when": "lua_met"}],
	},
	"viet": {
		"name": "Anh Việt (Kevin)", "shirt": Color("#1f3d5c"), "hat": "helmet", "older": false, "talk_pref": 0.6,
		"weights": {"smooth": 0.2, "ontime": 0.2, "safe": 0.2, "talk": 0.35, "kind": 0.05},
		"suggest": ["Anh về Việt Nam ăn Tết à?", "Anh đi đâu vậy?", "Anh nói tiếng Việt giỏi quá."],
		"comments": {"high": "Cảm ơn em. Thật sự cảm ơn.", "mid": "Thanks em.", "low": "Ok."},
		"deflect": ["Anh cũng không biết nữa.", "Chuyện dài lắm em."],
		"free": [
			{"k": ["mẹ", "gia đình", "tìm ai", "tìm người"], "line": "Anh tìm mẹ. Hồi xưa mẹ bán rau ở một cái chợ gần cầu sắt, anh chỉ nhớ thế.", "mood": 3, "clue": "mother"},
			{"k": ["canh cua", "rau đay", "món", "nhớ gì"], "line": "Canh cua rau đay… mẹ anh nấu ngon nhất. Bên Đức không có rau đay.", "mood": 3, "clue": "soup"},
			{"k": ["đức", "berlin", "nước ngoài"], "line": "Anh sang Đức năm chín mốt. Lỗi của anh, anh không viết thư về.", "mood": 1},
		],
		"secrets": [],
	},
	"hanh": {
		"name": "Chị Hạnh", "shirt": Color("#7a2f4b"), "hat": "helmet", "older": false, "talk_pref": -0.2,
		"weights": {"smooth": 0.3, "ontime": 0.2, "safe": 0.15, "talk": 0.15, "kind": 0.2},
		"suggest": ["Chị đi bán hàng à?", "Chị có lạnh không?", "Chị cứ nghỉ đi, em đi cẩn thận."],
		"comments": {"high": "Cảm ơn em. Em đi êm, chị chợp mắt được một tí.", "mid": "Cảm ơn em.", "low": "…"},
		"deflect": ["Không sao đâu em.", "Chị ổn mà.", "Chuyện nhà ấy mà."],
		"line_bump": "Á… không sao, không sao.",
		"free": [
			{"k": ["tay", "đau", "sao thế", "vết", "bầm"], "line": "Chị bị va vào cửa thôi. Chị vụng lắm.", "mood": -1, "clue": "bruise"},
			{"k": ["chồng", "anh nhà", "ai gọi"], "line": "Anh ấy… lúc say thì khác. Lúc tỉnh tốt lắm em.", "mood": -1, "clue": "bruise"},
			{"k": ["con", "bé", "cháu"], "line": "Con bé nhà chị lên năm. Nó vẽ đẹp lắm.", "mood": 3},
			{"k": ["tạm lánh", "giúp đỡ", "nơi ở", "an toàn", "bình minh"], "line": "Có chỗ như thế thật à em? …Chị không biết.", "mood": 1, "clue": "shelter"},
			{"k": ["bán", "hàng", "chợ đêm", "quần áo"], "line": "Chị bán quần áo trẻ con ở chợ đêm. Cuối năm bán được.", "mood": 2},
		],
		"secrets": [{"id": "husband", "when": "hanh_bruise"}],
	},
	"tamnga": {
		"name": "Anh Tâm", "shirt": Color("#2e7d5b"), "hat": "helmet", "older": false, "talk_pref": 0.2,
		"weights": {"smooth": 0.35, "ontime": 0.5, "safe": 0.1, "talk": 0.0, "kind": 0.05},
		"suggest": ["Chị cố lên, sắp đến rồi!", "Anh gọi bệnh viện báo trước chưa?"],
		"comments": {"high": "Kịp rồi! Kịp rồi! Anh ơi cảm ơn anh!", "mid": "Cảm ơn anh!", "low": "Trời ơi…"},
		"deflect": ["Anh ơi nhanh lên!", "Em ơi cố lên em!"],
		"line_bump": "Ối! Nhẹ thôi anh, vợ em…",
		"free": [
			{"k": ["con trai", "con gái", "tên", "đặt tên"], "line": "Chưa nghĩ được tên! Trời ơi chưa nghĩ được tên!", "mood": 2},
			{"k": ["bình tĩnh", "thở", "cố lên"], "line": "Thở… thở đi em… hít vào…", "mood": 3},
		],
		"secrets": [],
	},
	"mai": {
		"name": "Cô Mai", "shirt": Color("#8a6d3b"), "hat": "non", "older": true, "talk_pref": 0.5,
		"weights": {"smooth": 0.3, "ontime": 0.1, "safe": 0.2, "talk": 0.3, "kind": 0.1},
		"suggest": ["Cô lên Hà Nội thăm ai ạ?", "Cô có địa chỉ không ạ?", "Con cô làm gì ở đây ạ?"],
		"comments": {"high": "Cháu tốt quá. Cô ở quê có con gà, Tết cháu về cô biếu.", "mid": "Cô cảm ơn cháu.", "low": "Ừ…"},
		"deflect": ["Cô cũng không biết nữa cháu ạ.", "Ừ, để cô nghĩ."],
		"free": [
			{"k": ["con", "khoa", "tìm ai"], "line": "Thằng Khoa nhà cô. Ba tháng nay không gọi về, tiền cũng không gửi. Cô sợ lắm.", "mood": 2, "clue": "khoa"},
			{"k": ["ảnh", "mặt", "trông thế nào"], "line": "Đây, ảnh nó đây. Cao cao, có cái nốt ruồi ở cằm.", "mood": 2, "clue": "photo"},
			{"k": ["quê", "ở đâu"], "line": "Cô ở Thái Bình. Xe khách sáng nay lên Mỹ Đình.", "mood": 2},
		],
		"secrets": [{"id": "khoa_karaoke", "when": "mai_neighbor"}],
	},
	"thang": {
		"name": "Ông Thắng", "shirt": Color("#3b3b3b"), "hat": "helmet", "older": true, "talk_pref": -0.7,
		"weights": {"smooth": 0.45, "ontime": 0.25, "safe": 0.2, "talk": 0.1, "kind": 0.0},
		"suggest": ["Bác chở gì mà nặng thế ạ?", "Bác cần em giúp bê không?"],
		"comments": {"high": "Được. Cẩn thận hàng là được.", "mid": "Ừ.", "low": "Đổ hết hàng của tôi."},
		"deflect": ["Đừng hỏi.", "Việc của tôi.", "Lo lái xe đi."],
		"line_bump": "Cẩn thận hàng!",
		"free": [
			{"k": ["hàng", "thùng", "chở gì", "nặng"], "line": "Hàng. Đừng hỏi. Đến nơi là được.", "mood": -2, "clue": "boxes"},
			{"k": ["tết", "về quê", "gia đình"], "line": "Tết tôi có nhiều cháu lắm. Đông hơn cậu nghĩ.", "mood": 1},
		],
		"secrets": [],
	},
	"bao": {
		"name": "Anh Bảo", "shirt": Color("#f2b41c"), "hat": "helmet", "older": false, "talk_pref": 0.9,
		"weights": {"smooth": 0.25, "ontime": 0.15, "safe": 0.1, "talk": 0.45, "kind": 0.05},
		"suggest": ["Anh đang livestream à?", "Bánh chưng nhà anh ngon không?", "Chào cả nhà!"],
		"comments": {"high": "Đỉnh! Năm sao, thêm trái tim, thêm pháo hoa! Cả nhà follow anh tài xế này nhé!", "mid": "Ok em, cảm ơn em nha!", "low": "Live bị giật hết rồi em ơi…"},
		"deflect": ["Ơ cả nhà ơi, anh tài xế ngại kìa!", "Thôi bỏ qua, mua bánh chưng đi cả nhà!", "Hahaha, em vui tính thế!"],
		"line_bump": "Ối! Cả nhà ơi live rung quá, không phải lỗi mạng đâu nha!",
		"line_red": "Đèn đỏ! Cả nhà ơi tài xế này chạy ẩu, à không, em đùa đấy, dừng đi em!",
		"line_crash": "Trời ơi cái điện thoại của anh! Ba triệu view bay mất!",
		"free": [
			{"k": ["live", "livestream", "quay", "xem"], "line": "Đang có… mười bảy người xem! Kỷ lục mới! Vẫy tay chào đi em!", "mood": 4},
			{"k": ["bánh chưng", "bánh", "bao nhiêu", "giá"], "line": "Bánh chưng nhà anh gói bằng lá dong rừng, gạo nếp cái hoa vàng, giá chỉ một trăm hai, mua năm tặng một, mua mười tặng… tặng một!", "mood": 4},
			{"k": ["chào cả nhà", "xin chào", "chào mọi người"], "line": "Cả nhà ơi tài xế chào nè! Thả tim cho tài xế đi! Ơ có một tim! Cảm ơn bác Hòa Bắc Ninh!", "mood": 5},
			{"k": ["đẹp trai", "nổi tiếng", "idol"], "line": "Em cũng có tố chất đấy! Hôm nào anh em mình live chung, kênh ‘Hai anh xe ôm’!", "mood": 4},
			{"k": ["mẹ", "quê", "gia đình"], "line": "Bánh này là mẹ anh gói đấy. Ở quê có mỗi mẹ, anh bán hộ mẹ.", "mood": 3, "clue": "mom"},
		],
		"secrets": [{"id": "mom_cakes", "when": "met.bao>=2"}],
	},
	"quan": {
		"name": "Anh Quân", "shirt": Color("#4a4f55"), "hat": "helmet", "older": false, "talk_pref": 0.2,
		"weights": {"smooth": 0.3, "ontime": 0.3, "safe": 0.3, "talk": 0.1, "kind": 0.0},
		"suggest": ["Anh đi công tác à?", "Anh hay qua đây không?"],
		"comments": {"high": "Cảm ơn em. Em chạy cẩn thận, tốt.", "mid": "Cảm ơn.", "low": "Ừ."},
		"deflect": ["Anh đi làm thôi.", "Ừ, công việc."],
		"line_red": "Đèn đỏ. Dừng lại đi em.",
		"free": [
			{"k": ["karaoke", "hoàng kim", "6868", "t.", "đòi nợ", "vay"], "line": "Em biết gì về chỗ đó à? Kể anh nghe, không ai biết em kể đâu.", "mood": 2, "clue": "tell"},
			{"k": ["làm gì", "nghề", "công việc"], "line": "Anh làm… giấy tờ. Hay đi lại khu này.", "mood": 0},
		],
		"secrets": [],
	},
}
const ENCOUNTERS := [
	{
		"id": "hung_2", "char": "hung",
		"when": {"days": [2, 3], "phases": ["toi"], "req": ["met.hung>=1"]},
		"pickup": "vanphongHung", "pickup_label": "Tòa văn phòng Thành Hưng",
		"drop": "gahanoi", "drop_label": "Gần ga Hà Nội",
		"message": "“Đón tôi chỗ cũ. Lần này đi về phía ga Hà Nội.”", "slack": 1.4, "big_tip": 50000,
		"beats": [
			{"if": "hung_busstop", "then": [
				{"say": "Hôm trước… cậu đứng đợi. Tôi thấy."},
				{"choice": [
					{"t": "Dạ, em chỉ sợ bác quên đồ.", "fx": {"mood": 3, "kind": 2}},
					{"t": "Bác ngồi bến xe buýt làm gì thế ạ?", "fx": {"mood": -1}, "then": [{"say": "Ngồi cho đỡ phải về. Nhà to quá, có một người."}]},
				], "timeout": 9.0, "silent": {"fx": {"mood": 2}}},
			], "else": [
				{"say": "Ga Hà Nội. Đi qua phố Lê Duẩn."},
			]},
			{"wait": "progress", "v": 0.3},
			{"narr": "Cái điện thoại cũ lại reo. Lần này ông nghe."},
			{"say": "…Bố đây. Ừ. Tết bố bận. Ừ… con giữ sức khỏe.", "tags": ["hung", "son"]},
			{"narr": "Ông cầm máy rất lâu sau khi bên kia đã tắt."},
			{"choice": [
				{"t": "(Im lặng.)", "fx": {"mood": 2}},
				{"t": "Con trai bác ạ?", "if": "talk>=0", "fx": {"mood": 1}, "then": [
					{"say": "Thằng Minh. Nó bỏ trường luật đi nấu phở. Tôi bảo nó đi thì đừng về.", "tags": ["hung", "son", "pho"]},
					{"fx": {"flag": "hung_son_named"}},
					{"choice": [
						{"t": "Nấu phở cũng là nghề mà bác.", "fx": {"mood": 2, "kind": 2}, "then": [{"say": "…Ừ. Nghề thì nghề nào chẳng là nghề."}]},
						{"t": "Chắc bác giận lắm.", "fx": {"mood": 0}, "then": [{"say": "Giận mười năm thì hết giận rồi. Còn lại là ngại."}]},
					], "timeout": 10.0, "silent": {"fx": {"mood": 1}}},
				]},
			], "timeout": 9.0, "silent": {"fx": {"mood": 2}}},
			{"wait": "progress", "v": 0.8},
			{"say": "Dừng gần quán phở đầu ngõ kia. Không, dừng xa một chút."},
			{"fx": {"history": "Ông Hưng nghe máy của con trai lần đầu, rồi bảo dừng cách một quán phở gần ga một quãng."}},
		],
		"clues": [{"id": "son", "k": ["con", "minh", "ai gọi"], "fx": {"flag": "hung_son_named"}}],
		"after": {"inc": "met_hung"},
	},
	{
		"id": "hung_3", "char": "hung",
		"when": {"days": [4, 5, 6], "phases": ["sang"], "req": ["hung_son_named", "hung_busstop || hung_sign", "!hung_reunite_try"]},
		"pickup": "hoguom", "pickup_label": "Phố Tràng Tiền",
		"drop": "gahanoi", "drop_label": "Quán phở gần ga Hà Nội",
		"message": "“Sáng nay cậu rảnh không. Tôi muốn đi ăn phở.”", "slack": 1.6, "big_tip": 100000, "direct_if_regular": true,
		"beats": [
			{"say": "Cậu đến sớm thế. Tốt. …Mà cũng không cần sớm đến thế. Tôi không biết vào đấy thì nói gì."},
			{"choice": [
				{"t": "Bác cứ gọi một bát phở. Thế là đủ.", "fx": {"mood": 4, "kind": 3}},
				{"t": "Bác nói ‘bố xin lỗi’ là được ạ.", "fx": {"mood": 1}, "then": [{"say": "Cậu nói dễ nhỉ. …Ừ. Có khi dễ thật."}]},
				{"t": "Hay để hôm khác bác ạ?", "fx": {"mood": -2}, "then": [{"say": "Hôm khác tôi lại không dám."}]},
			], "timeout": 10.0, "silent": {"fx": {"mood": 1}}},
			{"wait": "progress", "v": 0.6},
			{"say": "Nó đứng bếp từ năm giờ sáng. Tôi đứng xem từ bên kia đường ba lần rồi.", "tags": ["hung", "son"]},
			{"wait": "stop", "max": 60.0},
			{"narr": "Ông xuống xe, chỉnh lại cổ áo, rồi đi thẳng vào quán. Người đầu bếp trẻ ngẩng lên, đứng yên, cái muôi vẫn cầm trên tay."},
			{"fx": {"flag": "hung_reunite_try", "history": "Ông Hưng bước vào quán phở của con trai."}},
		],
		"after": {"inc": "met_hung"},
	},
	{
		"id": "hung_final", "char": "hung",
		"when": {"days": [6, 7], "phases": ["sang", "chieu"], "req": ["hung_reunite_try"]},
		"pickup": "gahanoi", "pickup_label": "Quán phở gần ga Hà Nội",
		"drop": "chohoa", "drop_label": "Chợ hoa Quảng An",
		"message": "“Hai bố con tôi đi mua đào. Cậu chở tôi, thằng Minh đi xe nó.”", "slack": 1.8, "big_tip": 200000,
		"beats": [
			{"narr": "Một chiếc xe máy cũ chạy song song. Người đầu bếp trẻ giơ tay chào bạn."},
			{"say": "Nó bảo cành đào phải có nhiều nụ, đừng nhiều hoa. Nó giống mẹ nó."},
			{"wait": "progress", "v": 0.5},
			{"say": "Cậu có về quê ăn Tết không?"},
			{"choice": [
				{"t": "Em đang cố mua vé ạ.", "fx": {"mood": 2}, "then": [{"say": "Về đi. Đừng để mười năm."}]},
				{"t": "Chắc em ở lại bác ạ.", "fx": {"mood": 1}, "then": [{"say": "Thế gọi điện về. Gọi video ấy. Mẹ cậu muốn nhìn mặt."}]},
			], "timeout": 10.0},
			{"fx": {"flag": "hung_happy", "history": "Hai bố con ông Hưng đi chợ hoa cùng nhau."}},
		],
		"after": {"inc": "met_hung"},
	},
	{
		"id": "linh_2", "char": "linh",
		"when": {"days": [2, 3], "phases": ["chieu"], "req": ["met.linh>=1"]},
		"pickup": "trieukhuc", "pickup_label": "Ngõ khu trọ Triều Khúc",
		"drop": "hangma", "drop_label": "Quán lẩu phố Hàng Mã",
		"message": "“Anh ơi lại là em đây! Em đi làm, mà ghé em qua tiệm vàng một tí được không ạ?”", "slack": 1.5,
		"beats": [
			{"say": "Anh cho em ghé qua chợ đêm một tí, có tiệm vàng ở đấy."},
			{"detour": {"to": "chodem", "label": "Tiệm vàng chợ đêm", "wait": 6.0, "minutes": 10, "kind": 4,
				"say": "Anh đợi em năm phút thôi nhé!", "say_after": "…Xong rồi anh. Đi thôi."}},
			{"wait": "time", "v": 3.0},
			{"narr": "Tai cô không còn đôi khuyên vàng nhỏ như hôm trước."},
			{"choice": [
				{"t": "Em bán khuyên tai à?", "fx": {"mood": -1}, "then": [
					{"say": "Mẹ em mua cho hồi em đỗ cấp ba. …Em cần tiền gấp anh ạ.", "tags": ["linh", "debt"]},
					{"fx": {"flag": "linh_debt"}},
				]},
				{"t": "(Không hỏi gì.)", "fx": {"mood": 1}},
			], "timeout": 9.0, "silent": {"fx": {"mood": 1}}},
			{"wait": "progress", "v": 0.5},
			{"if": "linh_debt", "then": [
				{"say": "Em vay năm triệu trên app để gửi về chữa bệnh cho mẹ. Giờ thành mười tám triệu rồi.", "tags": ["linh", "debt", "T"]},
				{"choice": [
					{"t": "Mấy app đấy là lừa đảo đấy em. Đừng trả thêm.", "fx": {"mood": 2, "kind": 2}, "then": [{"say": "Nhưng họ biết nhà em, biết số mẹ em…"}]},
					{"t": "Em có báo công an chưa?", "fx": {"mood": 0}, "then": [{"say": "Em sợ lắm anh. Người tên T. bảo báo là… thôi."}]},
					{"t": "Anh cũng đang nợ tiền nhà.", "fx": {"mood": 1}, "then": [{"say": "Hì. Hai đứa nợ ngồi chung một xe."}]},
				], "timeout": 10.0, "silent": {"fx": {"mood": 0}}},
			]},
			{"wait": "stop", "max": 60.0},
			{"fx": {"history": "Linh bán đôi khuyên tai vàng mẹ mua cho để trả nợ."}},
		],
		"clues": [{"id": "debt", "k": ["nợ", "vay", "tiền", "khuyên tai", "vàng"], "fx": {"flag": "linh_debt"}}],
		"after": {"inc": "met_linh"},
	},
	{
		"id": "linh_3", "char": "linh",
		"when": {"days": [4, 5], "phases": ["toi"], "req": ["linh_debt"]},
		"pickup": "trieukhuc", "pickup_label": "Ngõ khu trọ Triều Khúc",
		"drop": "toanhaDat", "drop_label": "Karaoke Hoàng Kim",
		"message": "“Anh ơi tối nay em không đi quán. Anh chở em đến tòa Hoàng Kim nhé.”", "slack": 1.4,
		"beats": [
			{"narr": "Linh trang điểm đậm hơn mọi hôm. Váy mỏng, áo khoác mỏng."},
			{"say": "Anh đến nhanh thế. …Trông em có kỳ lắm không anh?"},
			{"wait": "progress", "v": 0.12},
			{"say": "Anh ấy bảo em chỉ rót bia thôi, một tối trả được hai triệu."},
			{"choice": [
				{"t": "‘Anh ấy’ là ai?", "fx": {"mood": 0}, "then": [{"say": "Anh T. Người cho em vay."}]},
				{"t": "Em có chắc không?", "fx": {"mood": 1}, "then": [{"say": "Không. Nhưng em hết cách rồi."}]},
			], "timeout": 9.0},
			{"wait": "progress", "v": 0.4},
			{"narr": "Màn hình điện thoại sáng lên trên tay cô: “Đến chưa em. Gọi số …6868 khi tới cửa sau.”", "tags": ["T", "6868"]},
			{"fx": {"flag": "seen_6868"}},
			{"choice": [
				{"t": "Linh, để anh chở em đi làm ở quán lẩu nhé.", "fx": {"mood": 2, "kind": 4}, "then": [
					{"say": "…Chủ quán cho em nghỉ rồi anh ạ. Nhưng… thôi. Anh chở em về quán đi. Em xin làm lại."},
					{"fx": {"drop": "hangma", "flag": "linh_skip_karaoke"}},
				]},
				{"t": "Em cầm số anh. Có chuyện gì gọi anh ngay.", "fx": {"mood": 3, "kind": 2, "regular": true}},
				{"t": "(Im lặng chở tiếp.)", "fx": {"mood": -1}},
			], "timeout": 11.0, "silent": {"fx": {"mood": -1}}},
			{"wait": "stop", "max": 60.0},
			{"fx": {"history": "Linh nhận được tin nhắn từ số đuôi 6868."}},
		],
		"clues": [{"id": "t", "k": ["t.", "anh t", "ai", "6868", "số"], "fx": {"flag": "seen_6868"}}],
		"after": {"inc": "met_linh"},
	},
	{
		"id": "linh_final", "char": "linh",
		"when": {"days": [6, 7], "phases": ["chieu", "toi"], "req": ["linh_debt", "met.linh>=2"]},
		"pickup": "trieukhuc", "pickup_label": "Ngõ khu trọ Triều Khúc",
		"drop": "mydinh", "drop_label": "Bến xe Mỹ Đình",
		"message": "“Anh ơi!!! Anh chở em ra bến xe được không?”", "slack": 1.4, "big_tip": 0, "direct_if_regular": true,
		"beats": [
			{"if": "t_reported", "then": [
				{"say": "Anh ơi, công an bắt cả đường dây rồi! Họ gọi em lên làm chứng, bảo khoản nợ đấy không phải trả nữa!", "tags": ["linh", "T"]},
				{"say": "Một anh công an bảo có người tài xế xe ôm kể chuyện cho anh ấy. Là anh à?"},
				{"choice": [
					{"t": "Anh chỉ kể những gì anh thấy thôi.", "fx": {"mood": 5, "kind": 3}},
					{"t": "Không phải anh đâu.", "fx": {"mood": 3}, "then": [{"say": "Anh nói dối dở lắm. Hì."}]},
				], "timeout": 10.0},
				{"say": "Em về Cao Bằng. Mẹ em chưa biết gì cả, mà em sẽ kể hết."},
				{"fx": {"flag": "linh_free", "free_ride": true, "helped": true}},
			], "else": [{"if": "linh_tell", "then": [
				{"say": "Anh ơi… em nói rồi. Tối qua em gọi, em nói hết với mẹ. Cả chuyện vay, cả chuyện văn phòng."},
				{"narr": "Mắt cô sưng húp, nhưng cô đang cười."},
				{"say": "Mẹ em bảo: mẹ biết từ lâu rồi, văn phòng nào mà gọi lúc mười hai giờ đêm còn nghe tiếng rửa bát."},
				{"if": "hua_noi_that && mom_truth", "then": [{"say": "Thế anh nói với nhà chưa? …Rồi á? Vậy là không ai phải làm con cún hết!"}]},
				{"choice": [
					{"t": "Thế còn khoản nợ thì sao em?", "fx": {"mood": 3, "kind": 1}, "then": [{"say": "Chú em làm công an xã. Chú bảo lãi thế là phạm luật, về chú đưa đi làm đơn. Em giữ hết tin nhắn rồi."}]},
					{"t": "Trưởng phòng duyệt cho em nghỉ Tết.", "fx": {"mood": 6}, "then": [{"say": "Em cảm ơn sếp! Ra Giêng em xin nghỉ hẳn cái công ty không có thật này luôn."}]},
				], "timeout": 10.0},
				{"fx": {"flag": "linh_told", "free_ride": true, "helped": true}},
			], "else": [
				{"say": "Em về quê. Không trả được thì em trốn. Họ có đến nhà thì… em không biết nữa."},
				{"choice": [
					{"t": "Về nhà đi em. Có mẹ, có bản, có người.", "fx": {"mood": 3}},
					{"t": "Em nên báo công an.", "fx": {"mood": 0}, "then": [{"say": "Ở quê em có chú làm công an xã. Có khi em nói với chú ấy."}]},
				], "timeout": 10.0},
				{"fx": {"flag": "linh_fled"}},
			]}]},
			{"wait": "stop", "max": 60.0},
			{"narr": "Linh xách cái ba lô cũ, quay lại vẫy tay hai lần."},
			{"fx": {"history": "Linh về Cao Bằng trước Tết."}},
		],
		"after": {"inc": "met_linh"},
	},
	{
		"id": "quan_1", "char": "quan",
		"when": {"days": [5, 6], "phases": ["chieu", "toi"], "req": ["seen_6868", "!t_reported"]},
		"pickup": "gahanoi", "pickup_label": "Ga Hà Nội",
		"drop": "toanhaDat", "drop_label": "Gần tòa Hoàng Kim",
		"message": "“Đón anh ở ga, đi về phía tòa Hoàng Kim.”", "slack": 1.5,
		"beats": [
			{"say": "Chào em. Cuối năm khu này đông xe quá nhỉ. Em chạy ở đây lâu chưa?"},
			{"choice": [{"t": "Hai năm rồi anh.", "fx": {"mood": 1}}, {"t": "Cũng lâu ạ.", "fx": {"mood": 0}}], "timeout": 8.0},
			{"wait": "progress", "v": 0.4},
			{"say": "Anh hỏi em việc này, em tiện thì trả lời. Cái karaoke Hoàng Kim ấy, em có hay chở khách đến đấy không? Con gái trẻ, đi một mình?"},
			{"choice": [
				{"t": "Có một em… bị người tên T. ép đến. Số đuôi 6868.", "if": "pin.6868>=1 || pin.T>=2 || son_t_known || t_shot || t_carry", "fx": {"mood": 3, "flag": ["t_reported"], "helped": true}, "then": [
					{"say": "…Cảm ơn em. Anh ghi lại rồi. Em đừng kể với ai là đã gặp anh."},
					{"fx": {"history": "Kể cho một hành khách lạ về số …6868 và người tên T."}},
				]},
				{"t": "Có một em hay đến. Em không biết gì thêm.", "if": "seen_6868", "fx": {"mood": 1}, "then": [
					{"say": "Nếu em nhớ ra gì, số nào, tên gì, thì cứ ghi lại. Có khi giúp được người ta."},
				]},
				{"t": "Em không để ý anh ạ.", "fx": {"mood": 0}},
			], "timeout": 12.0, "silent": {"fx": {"mood": 0}}},
		],
		"clues": [{"id": "tell", "k": ["6868", "t.", "linh", "vay"], "fx": {"flag": "t_reported", "helped": true}}],
		"after": {"inc": "met_quan"},
	},
	{
		"id": "lua_1", "char": "lua",
		"when": {"days": [1, 2, 3, 4], "phases": ["toi"], "req": ["hour>=1", "hour<5"]},
		"pickup": "cholongbien", "pickup_label": "Chợ Long Biên",
		"drop": "caulongbien", "drop_label": "Bãi giữa, chân cầu Long Biên",
		"message": "“Cháu ơi đón bà ở cổng chợ, bà có hai gánh rau.”", "slack": 1.8, "fare_mult": 0.8,
		"beats": [
			{"narr": "Ba giờ sáng. Chợ đầu mối sáng đèn vàng, mùi rau dập và khói xe tải."},
			{"say": "Phiền cháu quá, đêm hôm thế này. Để bà buộc lại cái dây đã. …Rồi, đi thôi. Đêm nào cháu cũng chạy muộn thế à?"},
			{"choice": [
				{"t": "Cuối năm bà ạ, cố kiếm tiền về quê.", "fx": {"mood": 3}},
				{"t": "Bà cũng đi đêm còn gì ạ.", "fx": {"mood": 2}, "then": [{"say": "Ừ, già với trẻ, đêm nào cũng gặp nhau."}]},
			], "timeout": 9.0},
			{"wait": "progress", "v": 0.4},
			{"say": "Bà có thằng con đi Đức từ năm chín mươi. Mười năm nay không thư từ.", "tags": ["lua", "son"]},
			{"wait": "progress", "v": 0.7},
			{"say": "Nó thích canh cua rau đay nhất. Tết nào bà cũng nấu một nồi, để phần nó.", "tags": ["lua", "canh_cua"]},
			{"choice": [
				{"t": "Năm nay bà cũng nấu chứ ạ?", "fx": {"mood": 3}, "then": [{"say": "Nấu chứ. Lỡ nó về."}]},
				{"t": "(Im lặng nghe.)", "fx": {"mood": 2}},
			], "timeout": 9.0, "silent": {"fx": {"mood": 2}}},
			{"fx": {"flag": "lua_met", "history": "Chở bà Lựu bán rau lúc ba giờ sáng. Bà để phần canh cua cho con trai ở Đức."}},
		],
		"clues": [{"id": "soup", "k": ["canh cua", "rau đay"], "fx": {"flag": "lua_soup"}}, {"id": "son", "k": ["con", "đức"], "fx": {"flag": "lua_met"}}],
		"after": {"inc": "met_lua"},
	},
	{
		"id": "viet_1", "char": "viet",
		"when": {"days": [4, 5, 6], "phases": ["sang", "chieu"], "req": ["lua_met", "!lua_reunion"]},
		"pickup": "saybay", "pickup_label": "Điểm đón khách sân bay",
		"drop": "hoguom", "drop_label": "Khách sạn gần Hồ Gươm",
		"message": "“Hi em, anh mới bay về, đi về phố cổ nhé.”", "slack": 1.6, "big_tip": 100000,
		"beats": [
			{"say": "Chào em, may có em nhắn, anh đứng nhầm cửa. Ba mươi năm rồi anh mới về. Hà Nội nhiều xe quá."},
			{"wait": "progress", "v": 0.3},
			{"say": "Thật ra anh về để tìm mẹ. Mẹ anh bán rau ở một cái chợ gần cầu sắt. Anh chỉ nhớ thế, với món canh cua rau đay.", "tags": ["viet", "canh_cua"]},
			{"choice": [
				{"t": "Có một bà bán rau ở chợ Long Biên, nấu canh cua để phần con trai ở Đức!", "if": "pin.canh_cua>=1 || lua_soup", "fx": {"mood": 6, "kind": 4}, "then": [
					{"say": "…Em nói gì? Em… em chở anh đến đó được không? Ngay bây giờ?"},
					{"fx": {"drop": "cholongbien", "flag": ["lua_reunion"], "helped": true, "deadline": 20}},
				]},
				{"t": "Chợ gần cầu sắt thì chắc là chợ Long Biên.", "fx": {"mood": 2}, "then": [
					{"say": "Long Biên… Có thể. Để mai anh ra hỏi."},
				]},
				{"t": "Chúc anh tìm được mẹ.", "fx": {"mood": 1}},
			], "timeout": 12.0},
			{"wait": "stop", "max": 60.0},
			{"if": "lua_reunion", "then": [
				{"narr": "Bà Lựu đang xếp mớ rau đay cuối cùng. Bà nhìn người đàn ông trung niên rất lâu, rồi đánh rơi cả mẹt rau."},
				{"fx": {"history": "Đưa anh Việt về chợ Long Biên. Bà Lựu nhận ra con."}},
			]},
		],
		"after": {"inc": "met_viet"},
	},
	{
		"id": "hanh_1", "char": "hanh",
		"when": {"days": [1, 2], "phases": ["toi"]},
		"pickup": "vanhdai", "pickup_label": "Ngõ đường vành đai",
		"drop": "chodem", "drop_label": "Chợ đêm phố cổ",
		"message": "“Em đón chị ở đầu ngõ, chị có bao hàng.”", "slack": 1.5,
		"beats": [
			{"narr": "Chị kéo tay áo xuống tận ngón tay dù trời không lạnh lắm. Bao quần áo trẻ con to hơn người chị."},
			{"wait": "progress", "v": 0.3},
			{"say": "Chào em. Em chờ chị buộc cái bao một tí nhé, hàng nhẹ mà cồng kềnh quá."},
			{"choice": [
				{"t": "Chị để em buộc cho.", "fx": {"mood": 3, "kind": 2}, "then": [{"say": "Ừ, chị cảm ơn em. Khéo tay thế."}]},
				{"t": "Vâng, em không vội đâu chị.", "fx": {"mood": 2}},
			], "timeout": 7.0},
			{"wait": "progress", "v": 0.2},
			{"narr": "Điện thoại reo. Tiếng đàn ông quát to đến mức bạn nghe được qua mũ bảo hiểm."},
			{"say": "Vâng… em đi bán… em về ngay… vâng.", "tags": ["hanh"]},
			{"choice": [
				{"t": "Chị ổn không ạ?", "fx": {"mood": 1, "kind": 2}, "then": [{"say": "Ổn mà em. Anh ấy lo thôi."}]},
				{"t": "Tay chị bị sao thế ạ?", "fx": {"mood": -1, "flag": "hanh_bruise"}, "then": [{"say": "Chị va vào cửa. Vụng ấy mà.", "tags": ["hanh", "bruise"]}]},
				{"t": "(Không hỏi.)", "fx": {"mood": 1}},
			], "timeout": 9.0, "silent": {"fx": {"mood": 1}}},
			{"wait": "progress", "v": 0.75},
			{"say": "Con bé nhà chị vẽ cái xe máy, bảo là xe bố. Nó vẽ bố to lắm."},
			{"fx": {"history": "Chở chị Hạnh đi bán hàng ở chợ đêm. Chồng chị gọi, quát rất to."}},
		],
		"clues": [{"id": "bruise", "k": ["tay", "bầm", "đau", "chồng"], "fx": {"flag": "hanh_bruise"}}],
		"after": {"inc": "met_hanh"},
	},
	{
		"id": "hanh_2", "char": "hanh",
		"when": {"days": [3, 4], "phases": ["sang"], "req": ["met.hanh>=1", "met.hanh>=2 || day>=4"]},
		"pickup": "vanhdai", "pickup_label": "Ngõ đường vành đai",
		"drop": "giapbat", "drop_label": "Bến xe Giáp Bát",
		"message": "“Hai mẹ con chị về nhà ngoại. Em chở hộ chị ra bến xe.”", "slack": 1.5,
		"beats": [
			{"if": "xe_banh_mi", "then": [
				{"narr": "Bé Na ngồi kẹp giữa, ôm cuộn giấy vẽ. Bé vỗ vào yên xe, nói rất khẽ: “Chào Bánh Mì.” Mắt chị Hạnh sưng."},
			], "else": [
				{"narr": "Một bé gái năm tuổi ngồi kẹp giữa, ôm cuộn giấy vẽ. Mắt chị Hạnh sưng."},
				{"say": "Con chào chú đi con."},
				{"narr": "Bé gái thì thầm: “Chú ơi xe chú màu đỏ đẹp hơn xe bố.”"},
			]},
			{"wait": "progress", "v": 0.4},
			{"narr": "Điện thoại của chị rung không ngừng. Chị nhìn màn hình, môi run."},
			{"say": "Em ơi… thôi, em quay lại. Chị về nhà. Về ngoại anh ấy lại đến đấy làm ầm lên."},
			{"choice": [
				{"t": "Chị ơi, ở gần đây có nhà tạm lánh Bình Minh, giúp phụ nữ với trẻ con. Em biết đường.", "if": "hanh_bruise", "fx": {"mood": 2, "kind": 4, "flag": "hanh_knows_shelter"}, "then": [
					{"say": "…Chỗ đấy có thật à em? Chị… chị lưu số em nhé. Hôm nay chị chưa dám."},
					{"fx": {"regular": true}},
				]},
				{"t": "Chị có chắc không ạ?", "fx": {"mood": 0}, "then": [{"say": "Chị không chắc cái gì cả em ạ."}]},
				{"t": "Dạ, em quay lại.", "fx": {"mood": 1}},
			], "timeout": 12.0, "silent": {"fx": {"mood": 0}}},
			{"fx": {"drop": "vanhdai"}},
			{"fx": {"history": "Chị Hạnh định về nhà ngoại rồi quay lại giữa đường."}},
		],
		"after": {"inc": "met_hanh"},
	},
	{
		"id": "hanh_3", "char": "hanh",
		"when": {"days": [5, 6], "phases": ["toi"], "req": ["met.hanh>=2"]},
		"pickup": "vanhdai", "pickup_label": "Đầu ngõ đường vành đai",
		"drop": "giapbat", "drop_label": "Đâu cũng được",
		"message": "“Em ơi đón chị ngay. Hai mẹ con. Nhanh.”", "slack": 1.3, "direct_if_regular": true,
		"beats": [
			{"narr": "Chị bế con chạy ra, dép mỗi chân một chiếc. Bé gái không khóc, chỉ ôm chặt cuộn tranh."},
			{"say": "Đi đi em. Đi đâu cũng được."},
			{"choice": [
				{"t": "Em đưa chị đến nhà tạm lánh Bình Minh nhé. Ở đó có người giúp.", "if": "hanh_knows_shelter", "fx": {"mood": 4, "kind": 5, "drop": "nhatamlanh", "flag": ["hanh_safe"], "helped": true}, "then": [
					{"say": "…Ừ. Đến đấy."},
				]},
				{"t": "Em đưa chị ra bến xe về nhà ngoại.", "fx": {"mood": 1, "kind": 2}, "then": [{"say": "Ừ… về ngoại vậy."}]},
				{"t": "Chị có muốn em gọi 113 không?", "fx": {"mood": 1, "kind": 2}, "then": [{"say": "Đừng em… con bé sợ. Đi đã."}]},
			], "timeout": 12.0, "silent": {"fx": {"mood": 0}}},
			{"wait": "progress", "v": 0.6},
			{"narr": "Bé gái mở cuộn tranh: một cái xe máy màu đỏ, chở hai mẹ con, không có ai khác."},
			{"wait": "stop", "max": 60.0},
			{"fx": {"history": "Đêm đó chị Hạnh bế con chạy khỏi nhà.", "free_ride": true}},
		],
		"after": {"inc": "met_hanh"},
	},
	{
		"id": "tamnga_1", "char": "tamnga",
		"when": {"days": [3, 4], "phases": ["sang", "chieu"]},
		"pickup": "trieukhuc", "pickup_label": "Khu trọ Triều Khúc",
		"drop": "benhvien", "drop_label": "Khoa sản, khu bệnh viện Giải Phóng",
		"message": "“CẤP CỨU!!! Vợ em sắp đẻ, taxi không đến, anh đến ngay giúp em!”", "slack": 1.05, "fare_mult": 1.0,
		"beats": [
			{"narr": "Anh chồng đỡ vợ ngồi lên giữa, còn mình ngồi sau cùng, ôm túi đồ sơ sinh. Ba người một xe, ai cũng run."},
			{"say": "Anh ơi nhanh nhưng đừng xóc! Nhanh mà đừng xóc!"},
			{"wait": "progress", "v": 0.3},
			{"narr": "Chị Nga rên lên một tiếng dài."},
			{"say": "Em ơi thở đi em! Hít vào… thở ra… Anh ơi đường này có tắc không?"},
			{"choice": [
				{"t": "Không tắc, chị cố lên!", "fx": {"mood": 2}},
				{"t": "Anh gọi bệnh viện báo trước đi!", "fx": {"mood": 3, "kind": 2}, "then": [{"say": "À đúng! Đúng! …Alo, viện ạ, vợ em sắp đẻ ạ!"}]},
			], "timeout": 6.0, "silent": {"fx": {"mood": 0}}},
			{"wait": "progress", "v": 0.8},
			{"say": "Nhìn thấy viện rồi em ơi! Cố lên em!"},
			{"wait": "stop", "max": 60.0},
			{"if": "stars>=0", "then": [{"narr": "Hai bảo vệ đẩy cáng chạy ra. Anh chồng quên cả trả tiền, rồi chạy ngược lại dúi cho bạn một nắm tiền nhàu."}]},
			{"fx": {"flag": "tamnga_done", "helped": true, "history": "Chở vợ chồng anh Tâm vào viện kịp lúc chị Nga chuyển dạ."}},
		],
		"after": {"inc": "met_tamnga"},
	},
	{
		"id": "tamnga_2", "char": "tamnga",
		"when": {"days": [6, 7], "phases": ["sang", "chieu"], "req": ["tamnga_done"]},
		"pickup": "benhvien", "pickup_label": "Khu bệnh viện Giải Phóng",
		"drop": "trieukhuc", "drop_label": "Khu trọ Triều Khúc",
		"message": "“Anh ơi em đây, bố bé Ôm đây! Anh đón em về lấy đồ được không?”", "slack": 1.6, "big_tip": 50000, "free_ride": false,
		"beats": [
			{"say": "Anh ơi, em đây, bữa trước ba người một xe ấy! Con gái anh ạ, ba cân hai, mẹ tròn con vuông! Anh đoán xem nhà em gọi nó là gì?"},
			{"choice": [
				{"t": "Là gì?", "fx": {"mood": 3}, "then": [{"say": "Bé Ôm! Vì sinh ra nhờ xe ôm! Vợ em bảo thế, em cãi không được!"}]},
				{"t": "Đừng bảo là đặt theo tên em nhé.", "fx": {"mood": 4}, "then": [{"say": "Gần đúng! Bé Ôm! Xe ôm! Haha!"}]},
			], "timeout": 9.0},
			{"wait": "progress", "v": 0.6},
			{"say": "Đây, nhà em biếu anh cặp bánh chưng. Không nhận là bé Ôm khóc đấy."},
			{"fx": {"history": "Nhà anh Tâm đặt tên ở nhà cho con là bé Ôm.", "flag": "got_banhchung"}},
		],
		"after": {"inc": "met_tamnga"},
	},
	{
		"id": "mai_1", "char": "mai",
		"when": {"days": [1, 2], "phases": ["sang"]},
		"pickup": "mydinh", "pickup_label": "Bến xe Mỹ Đình",
		"drop": "trieukhuc", "drop_label": "Khu trọ Triều Khúc",
		"message": "“Cháu ơi cô ở quê lên, cháu chở cô đến địa chỉ này với.”", "slack": 1.6,
		"beats": [
			{"narr": "Người phụ nữ cầm tờ giấy viết địa chỉ bằng bút bi, chữ đã nhòe. Cái làn nhựa đựng gà luộc và bánh chưng."},
			{"say": "Chào cháu, may quá gặp được cháu. Cái địa chỉ này nhòe hết rồi, cháu xem hộ cô với. Thằng Khoa nhà cô ở trọ Triều Khúc. Ba tháng không gọi về. Cô lên xem nó thế nào."},
			{"choice": [
				{"t": "Cháu cũng ở Triều Khúc đấy cô!", "fx": {"mood": 4}, "then": [{"say": "Thật à? Thế cháu có biết thằng Khoa không? Cao cao, nốt ruồi ở cằm.", "tags": ["khoa"]}]},
				{"t": "Cô cứ yên tâm ạ.", "fx": {"mood": 2}},
			], "timeout": 9.0},
			{"wait": "progress", "v": 0.6},
			{"say": "Nó học giỏi lắm. Đỗ đại học đầu tiên của cả xóm. Rồi bảo nghỉ học đi làm, làm gì cũng không nói."},
			{"fx": {"flag": "mai_met", "history": "Chở cô Mai từ Mỹ Đình đi tìm con trai tên Khoa ở Triều Khúc."}},
		],
		"after": {"inc": "met_mai"},
	},
	{
		"id": "mai_2", "char": "mai",
		"when": {"days": [3, 4], "phases": ["toi"], "req": ["mai_met"]},
		"pickup": "trieukhuc", "pickup_label": "Khu trọ Triều Khúc",
		"drop": "toanhaDat", "drop_label": "Tòa nhà Hoàng Kim",
		"message": "“Cháu ơi, cô Mai đây. Cô biết chỗ thằng Khoa làm rồi.”", "slack": 1.5,
		"beats": [
			{"say": "Cháu đến rồi à, may quá. Cô hỏi được rồi cháu ạ. Hàng xóm bảo nó làm ở karaoke Hoàng Kim. ‘Chạy việc’ cho người ta. Chạy việc là gì hả cháu?"},
			{"choice": [
				{"t": "Là làm vặt thôi cô ạ.", "fx": {"mood": 1}},
				{"t": "Cô để cháu vào hỏi giúp nhé.", "fx": {"mood": 3, "kind": 2}},
			], "timeout": 9.0},
			{"fx": {"flag": "mai_neighbor"}},
			{"if": "role.t_link=khoa", "then": [
				{"wait": "progress", "v": 0.5},
				{"narr": "Cô giơ điện thoại cho bạn xem tin nhắn mới: “Mẹ về đi, con ổn. Đừng tìm.” Số gửi có đuôi …6868.", "tags": ["khoa", "T", "6868"]},
				{"fx": {"flag": "seen_6868"}},
			], "else": [
				{"wait": "progress", "v": 0.5},
				{"say": "Nó nhắn bảo cô về đi, nó ổn. Nó dùng số mới, cô gọi không được."},
			]},
			{"wait": "stop", "max": 60.0},
			{"fx": {"history": "Cô Mai biết con trai làm ‘chạy việc’ ở karaoke Hoàng Kim."}},
		],
		"after": {"inc": "met_mai"},
	},
	{
		"id": "mai_3", "char": "mai",
		"when": {"days": [6, 7], "phases": ["sang"], "req": ["mai_neighbor"]},
		"pickup": "trieukhuc", "pickup_label": "Khu trọ Triều Khúc",
		"drop": "mydinh", "drop_label": "Bến xe Mỹ Đình",
		"message": "“Cháu ơi, chở cô ra bến xe nhé.”", "slack": 1.6, "big_tip": 30000,
		"beats": [
			{"if": "t_reported && role.t_link=khoa", "then": [
				{"narr": "Lần này cô không đi một mình. Một cậu thanh niên cao gầy, nốt ruồi ở cằm, xách hộ mẹ cái làn."},
				{"say": "Nó bị công an gọi lên hỏi một ngày. Người ta bảo nó chỉ là đứa chạy vặt, bị ép làm. Cho về rồi cháu ạ."},
				{"narr": "Khoa không nói gì, chỉ gật đầu chào bạn. Tay cậu đặt lên vai mẹ suốt quãng đường."},
				{"fx": {"flag": "khoa_home", "history": "Khoa theo mẹ về quê ăn Tết."}},
			], "else": [{"if": "khoa_self", "then": [
				{"narr": "Cô Mai đứng đầu ngõ, bên cạnh là cậu thanh niên cao gầy hôm nọ. Hai mẹ con mặc hai cái áo khoác giống hệt nhau."},
				{"say": "Nó tự tìm đến phòng cô đấy cháu. Mười một giờ đêm, đứng ngoài cửa, không dám gõ. Cô thấy đôi giày thò vào dưới khe cửa."},
				{"narr": "Khoa gãi đầu: “Mẹ em chẳng hỏi gì cả anh ạ. Mẹ em chỉ hâm lại con gà.”"},
				{"choice": [
					{"t": "Về quê ăn Tết cho lại sức nhé Khoa.", "fx": {"mood": 4, "kind": 2}, "then": [{"narr": "“Vâng. Ra Giêng em xin học lại. Lần này em tự đi làm đóng tiền.”"}]},
					{"t": "Cô phạt nó đi cô, đi mà không nhắn.", "fx": {"mood": 5}, "then": [{"say": "Cô phạt rồi. Rửa bát đến hết rằm."}]},
				], "timeout": 10.0},
				{"fx": {"flag": "khoa_home", "history": "Khoa tự tìm về với mẹ, hai mẹ con cùng về quê."}},
			], "else": [
				{"say": "Cô về. Nó không gặp cô. Cô để lại bánh chưng với gà ở phòng trọ nó rồi."},
				{"choice": [
					{"t": "Cháu sẽ để ý giúp cô.", "fx": {"mood": 3, "kind": 2}, "then": [{"say": "Cô cảm ơn. Thấy nó gầy thì bảo nó ăn hộ cô."}]},
					{"t": "Có khi Tết nó về cô ạ.", "fx": {"mood": 2}},
				], "timeout": 10.0},
				{"fx": {"history": "Cô Mai về quê một mình."}},
			]}]},
		],
		"after": {"inc": "met_mai"},
	},
	{
		"id": "thang_1", "char": "thang",
		"when": {"days": [2, 3], "phases": ["sang"]},
		"pickup": "cholongbien", "pickup_label": "Chợ Long Biên",
		"drop": "vanhdai", "drop_label": "Một ngõ sâu đường vành đai",
		"message": "“Đón ở chợ. Có hàng. Đừng hỏi.”", "slack": 1.5, "fare_mult": 1.2,
		"beats": [
			{"narr": "Ông khách đặt hai thùng các tông dán băng dính kín mít lên yên sau, ngồi đè lên một nửa."},
			{"say": "Đi êm. Đừng hỏi."},
			{"wait": "progress", "v": 0.4},
			{"say": "Alo… ừ… đủ ba mươi suất chưa… tối nay giao… tiền mặt, ừ.", "tags": ["thang"]},
			{"fx": {"flag": "thang_sus"}},
			{"choice": [
				{"t": "Hàng gì mà kín thế bác?", "fx": {"mood": -3}, "then": [{"say": "Cậu hỏi lắm thế."}]},
				{"t": "(Im lặng.)", "fx": {"mood": 2}},
			], "timeout": 8.0, "silent": {"fx": {"mood": 2}}},
			{"wait": "stop", "max": 60.0},
			{"narr": "Ông ôm hai thùng biến mất vào một ngõ không có biển số nhà."},
			{"fx": {"history": "Chở một ông khách với hai thùng hàng dán kín và một cuộc gọi về ‘ba mươi suất’."}},
		],
		"after": {"inc": "met_thang"},
	},
	{
		"id": "thang_2", "char": "thang",
		"when": {"days": [4, 5], "phases": ["chieu"], "req": ["met.thang>=1"]},
		"pickup": "hangma", "pickup_label": "Phố Hàng Mã",
		"drop": "vanhdai", "drop_label": "Ngõ sâu đường vành đai",
		"message": "“Lại tôi. Thêm hàng.”", "slack": 1.5, "fare_mult": 1.2,
		"beats": [
			{"narr": "Lần này là ba thùng, và một phong bì dày cộp nhét túi áo."},
			{"say": "Ghé tôi chỗ này năm phút."},
			{"detour": {"to": "chodem", "label": "Một cửa hàng đóng nửa cửa", "wait": 5.0, "minutes": 8, "kind": 0,
				"say": "Đợi đấy.", "say_after": "Đi."}},
			{"wait": "time", "v": 2.0},
			{"narr": "App XeNhanh hiện một nút nhỏ: “Báo cáo khách có dấu hiệu đáng ngờ”."},
			{"choice": [
				{"t": "Báo cáo khách đáng ngờ.", "fx": {"flag": ["thang_reported"], "mood": 0}, "then": [
					{"narr": "Bạn bấm gửi. Ông khách không biết."},
				]},
				{"t": "Bỏ qua.", "fx": {"mood": 0}},
			], "timeout": 10.0, "silent": {"fx": {"mood": 0}}},
			{"fx": {"history": "Ông khách thùng hàng ghé một cửa hàng đóng nửa cửa."}},
		],
		"after": {"inc": "met_thang"},
	},
	{
		"id": "thang_3", "char": "thang",
		"when": {"days": [6, 7], "phases": ["chieu"], "req": ["met.thang>=2"]},
		"pickup": "vanhdai", "pickup_label": "Ngõ sâu đường vành đai",
		"drop": "hangma", "drop_label": "Phố Hàng Mã",
		"message": "“Cậu xe ôm hôm trước. Đến đây.”", "slack": 1.6,
		"beats": [
			{"narr": "Cuối ngõ là một cánh cổng sắt sơn xanh, biển gỗ: “Mái ấm Hướng Dương”. Ba chục đứa trẻ đang bóc bánh chưng trong sân."},
			{"if": "thang_reported", "then": [
				{"say": "Hôm kia công an giữ tôi hai tiếng. Ba mươi suất quà nguội hết."},
				{"say": "Tôi không trách cậu. Ông già cau có, thùng kín, tiền mặt… tôi mà là cậu chắc tôi cũng báo."},
				{"choice": [
					{"t": "Cháu xin lỗi bác.", "fx": {"mood": 3, "kind": 2}, "then": [{"say": "Thôi. Vào bóc bánh với bọn trẻ một lúc rồi đi."}]},
					{"t": "Sao bác không nói từ đầu?", "fx": {"mood": 1}, "then": [{"say": "Làm việc tốt mà kể ra thì nó thành việc khoe."}]},
				], "timeout": 10.0},
			], "else": [
				{"say": "Mười năm nay Tết nào tôi cũng mua quà cho bọn này. Lương hưu được bao nhiêu thì mua bấy nhiêu."},
				{"say": "Cậu chở hàng cho tôi êm. Vào ăn miếng bánh rồi đi."},
			]},
			{"fx": {"flag": "thang_reveal", "free_ride": true, "history": "Thùng hàng của ông Thắng là quà Tết cho trẻ ở mái ấm Hướng Dương."}},
		],
		"after": {"inc": "met_thang"},
	},
	{
		"id": "bao_1", "char": "bao",
		"when": {"days": [1, 2], "phases": ["chieu"]},
		"pickup": "hangma", "pickup_label": "Phố Hàng Mã",
		"drop": "chohoa", "drop_label": "Chợ hoa Quảng An",
		"message": "“Em ơi đón anh, anh vừa đi vừa live nhé, đi chậm cho hình nét!”", "slack": 1.6,
		"beats": [
			{"narr": "Anh khách kẹp gậy tự sướng vào nách, điện thoại chĩa thẳng vào gáy bạn."},
			{"say": "Xin chào cả nhà! Bảo Bánh Chưng đây! Hôm nay em live trên xe ôm, cảm giác như đi xe sang!"},
			{"choice": [
				{"t": "(Vẫy tay vào máy quay.)", "fx": {"mood": 5}, "then": [{"say": "Ối anh tài xế vẫy tay kìa! Ba người xem! Kỷ lục mới cả nhà ơi!"}]},
				{"t": "Anh ơi đừng quay mặt em.", "fx": {"mood": 1}, "then": [{"say": "Ok ok, che mặt, để hình tượng bí ẩn! Cả nhà ơi tài xế bí ẩn!"}]},
				{"t": "Bánh chưng bao nhiêu một cái anh?", "fx": {"mood": 6}, "then": [{"say": "TRỜI ƠI có khách hỏi giá ngay trên xe! Một trăm hai cả nhà ơi! Tài xế mua không, giảm còn một trăm hai!"}]},
			], "timeout": 9.0},
			{"wait": "progress", "v": 0.4},
			{"say": "Cả nhà ơi bình luận nè: ‘Sao anh ngồi xe ôm mà không đội mũ cho tử tế’. Dạ em đội rồi, em đội lệch cho trẻ trung!"},
			{"wait": "progress", "v": 0.7},
			{"say": "Có đơn! Có đơn! Bác Hòa Bắc Ninh đặt hai cái! Anh tài xế ơi, anh là thần tài của em!"},
			{"choice": [
				{"t": "Chúc mừng anh!", "fx": {"mood": 4}},
				{"t": "Thế anh chia hoa hồng cho em không?", "fx": {"mood": 6}, "then": [{"say": "Chia! Chia nửa cái bánh! Cả nhà làm chứng nhé!"}]},
			], "timeout": 8.0},
			{"fx": {"history": "Chở anh Bảo vừa đi vừa livestream bán bánh chưng. Bán được hai cái."}},
		],
		"after": {"inc": "met_bao"},
	},
	{
		"id": "bao_2", "char": "bao",
		"when": {"days": [3, 4], "phases": ["chieu"], "req": ["met.bao>=1"]},
		"pickup": "chohoa", "pickup_label": "Chợ hoa Quảng An",
		"drop": "hoguom", "drop_label": "Phố đi bộ Hồ Gươm",
		"message": "“Em ơi, anh Bảo đây! Hôm nay anh có… một con dê. Bơm hơi. Hơi to.”", "slack": 1.6,
		"beats": [
			{"narr": "Con dê bơm hơi cao hai mét, đeo khăn đỏ, chữ “Xuân Đinh Mùi”. Anh Bảo ôm nó như ôm người yêu. Nó che kín gương chiếu hậu."},
			{"say": "Năm con dê mà cả nhà! Linh vật! Ai mua bánh chưng hôm nay được chụp ảnh với dê!"},
			{"choice": [
				{"t": "Anh ơi con dê che hết gương rồi.", "fx": {"mood": 3}, "then": [{"say": "Thì em nhìn đường phía trước thôi! Người thành công không nhìn lại phía sau!"}]},
				{"t": "Con dê này tên gì?", "fx": {"mood": 6}, "then": [{"say": "Tên là… Dê Bảo! Không, Bảo Dê! Cả nhà bình chọn đi!"}]},
			], "timeout": 9.0},
			{"wait": "progress", "v": 0.45},
			{"narr": "Một cơn gió. Con dê bơm hơi bay ngược ra sau, chỉ còn anh Bảo túm được một cái chân."},
			{"say": "DÊ ƠI! Cả nhà ơi dê bay rồi! Live đang có bốn mươi người xem, cao nhất từ trước đến nay! Bay nữa đi dê!"},
			{"choice": [
				{"t": "(Đi chậm lại cho anh kéo dê về.)", "fx": {"mood": 5, "kind": 2}},
				{"t": "Thả nó đi anh, cho nó về với đàn!", "fx": {"mood": 4}, "then": [{"say": "Không được! Con dê này đi thuê, ba trăm nghìn!"}]},
			], "timeout": 7.0},
			{"wait": "progress", "v": 0.8},
			{"say": "Cả nhà ơi, hôm nay bán được… không cái nào. Nhưng được hai trăm người xem con dê bay! Thành công!"},
			{"fx": {"history": "Con dê bơm hơi của anh Bảo bay giữa phố. Bốn mươi người xem."}},
		],
		"after": {"inc": "met_bao"},
	},
	{
		"id": "bao_3", "char": "bao",
		"when": {"days": [5, 6], "phases": ["toi"], "req": ["met.bao>=2"]},
		"pickup": "hoguom", "pickup_label": "Phố đi bộ Hồ Gươm",
		"drop": "giapbat", "drop_label": "Bến xe Giáp Bát",
		"message": "“Em ơi… anh Bảo đây. Hôm nay anh không live.”", "slack": 1.5, "big_tip": 150000,
		"beats": [
			{"narr": "Không gậy tự sướng, không dê. Anh Bảo ngồi im, hai tay đút túi áo."},
			{"say": "Còn tám mươi cái bánh. Mẹ anh gói từ tháng Chạp, ở quê có mỗi bà. Anh bảo mẹ lên mạng bán chạy lắm."},
			{"choice": [
				{"t": "Anh cứ nói thật với bác. Bác không trách đâu.", "fx": {"mood": 3, "kind": 2}},
				{"t": "Anh live thêm lần nữa đi, em làm khách mời.", "fx": {"mood": 5}, "then": [
					{"say": "…Thật à? Em lên hình nhé? Ok! Cả nhà ơi! Bảo đây! Hôm nay có khách mời đặc biệt: tài xế huyền thoại!"},
					{"fx": {"flag": "bao_cohost"}},
				]},
			], "timeout": 10.0},
			{"wait": "progress", "v": 0.5},
			{"if": "bao_cohost", "then": [
				{"say": "Có người hỏi tài xế ăn bánh chưng với gì! Em trả lời đi!"},
				{"choice": [
					{"t": "Với dưa hành. Và nước mắt của người bán.", "fx": {"mood": 6}},
					{"t": "Với mẹ. Ăn với mẹ là ngon nhất.", "fx": {"mood": 6}},
				], "timeout": 9.0},
				{"wait": "progress", "v": 0.75},
				{"say": "CẢ NHÀ ƠI… Một công ty đặt tám mươi cái làm quà Tết! Hết sạch! Mẹ ơi con bán hết rồi!"},
				{"fx": {"flag": "bao_sold", "tip": 100000}},
			], "else": [
				{"wait": "progress", "v": 0.75},
				{"say": "Thôi, anh mang về quê. Bánh chưng nhà mình thì nhà mình ăn. Ăn đến rằm."},
			]},
			{"fx": {"history": "Anh Bảo về quê với mẹ."}},
		],
		"after": {"inc": "met_bao"},
	},
]
const GUESTS := [
	{
		"id": "buonchuyen", "age": "old", "female": true, "hours": [6, 20], "talk_pref": 0.9,
		"messages": ["Cháu ơi đón cô ở đầu ngõ, cô đi chợ.", "Đón cô đi ăn cỗ nhé cháu."],
		"suggest": ["Cô đi chợ mua gì ạ?", "Ngõ mình có chuyện gì vui không cô?"],
		"beats": [
			{"say": "Chào cháu! Cô xách cái làn hơi lỉnh kỉnh, cháu cứ đi từ từ cho cô nhé."},
			{"choice": [
				{"t": "Cô đưa làn cháu treo phía trước cho.", "fx": {"mood": 3, "kind": 1}, "then": [{"say": "Ôi, được đấy. Thanh niên bây giờ hiếm người ý tứ thế."}]},
				{"t": "Vâng, cô ngồi chắc cô nhé.", "fx": {"mood": 1}},
			], "timeout": 7.0},
			{"wait": "progress", "v": 0.15},
			{"say": "Ngõ cô dạo này lắm chuyện lắm. Con dâu nhà số 12 ấy, nó mua cái túi ba chục triệu. Ba chục triệu! Bằng một con trâu!"},
			{"choice": [
				{"t": "Thế cô có trâu không ạ?", "fx": {"mood": 4}, "then": [{"say": "Không! Nhưng cô có mắt! Cô nhìn thấy hết!"}]},
				{"t": "Chắc túi đẹp lắm ạ.", "fx": {"mood": 2}, "then": [{"say": "Đẹp gì! Như cái bao tải in chữ!"}]},
			], "timeout": 8.0},
			{"wait": "progress", "v": 0.5},
			{"say": "Này, cô hỏi khí không phải, cháu đã có ai chưa? Tại cô có đứa cháu gái, xinh lắm, mỗi tội hơi kén. Kén người đi ô tô."},
			{"choice": [
				{"t": "Cháu đi xe máy thôi cô.", "fx": {"mood": 4}, "then": [{"say": "Thế thôi. Nhưng cháu hiền, cô cho số, biết đâu nó đổi ý."}]},
				{"t": "Cháu chưa nghĩ ạ.", "fx": {"mood": 1}},
			], "timeout": 8.0},
		],
		"comments": {"high": "Cháu này ngoan! Để cô quảng cáo cho cả ngõ!", "low": "Đi xe gì mà rung hết cả răng giả."},
		"free": [{"k": ["chuyện", "hàng xóm", "ngõ"], "line": "Chuyện thì nhiều lắm! Nhà số 7 nuôi con chó biết bấm thang máy!", "mood": 3}],
	},
	{
		"id": "khoecon", "age": "old", "female": false, "hours": [7, 21], "talk_pref": 0.8,
		"messages": ["Đón chú ở cổng trường đại học nhé.", "Chú đi họp phụ huynh… à không, họp lớp."],
		"suggest": ["Con chú học gì ạ?", "Chú đi đâu đấy ạ?"],
		"beats": [
			{"say": "Chào cháu. Hôm nay chú vui, cháu cứ đi thong thả, chú không vội đâu."},
			{"choice": [
				{"t": "Có chuyện gì vui thế chú?", "fx": {"mood": 3}},
				{"t": "Vâng, chú ngồi vững nhé.", "fx": {"mood": 1}, "then": [{"say": "Cháu không hỏi chuyện gì à? Thôi, để chú tự kể."}]},
			], "timeout": 7.0},
			{"say": "Thằng con chú vừa được học bổng. Toàn phần. Đi Úc. Cháu biết Úc không? Có chuột túi."},
			{"choice": [
				{"t": "Giỏi quá chú ơi!", "fx": {"mood": 4}, "then": [{"say": "Giỏi giống bố! …Không, giống mẹ. Nhưng bố cũng có phần!"}]},
				{"t": "Cháu biết chuột túi ạ.", "fx": {"mood": 2}, "then": [{"say": "Thế thì cháu cũng giỏi đấy!"}]},
			], "timeout": 8.0},
			{"wait": "progress", "v": 0.45},
			{"say": "Đây, cháu xem ảnh. Đây là nó đọc sách. Đây là nó ngủ. Đây là nó… à đây là con mèo. Con mèo nhà chú cũng thông minh."},
			{"wait": "progress", "v": 0.75},
			{"say": "Cháu cố lên nhé. Chạy xe giỏi thì cũng là giỏi. Chú nói thật đấy."},
		],
		"comments": {"high": "Cháu lái giỏi! Giỏi như con chú! Gần bằng!", "low": "Thôi được."},
	},
	{
		"id": "gatrong", "age": "adult", "female": false, "hours": [6, 15], "talk_pref": 0.6, "fare_mult": 1.2,
		"messages": ["Chở hộ anh với con gà, gà cúng, hơi to.", "Anh có con gà trống, đi nhẹ nhàng nhé."],
		"weights": {"smooth": 0.5, "ontime": 0.1, "safe": 0.15, "talk": 0.15, "kind": 0.1},
		"line_bump": "Ối gà! Gà bay mất bây giờ!",
		"suggest": ["Con gà đẹp thế anh!", "Gà này cúng giao thừa ạ?"],
		"beats": [
			{"narr": "Một con gà trống mào đỏ thò đầu ra khỏi cái giỏ, nhìn bạn với vẻ khinh thường."},
			{"say": "Chào em. Gà Đông Tảo, cúng giao thừa đấy. Em đi êm giúp anh kẻo nó gáy."},
			{"wait": "progress", "v": 0.4},
			{"narr": "Con gà gáy. Ba người đi đường giật mình. Một bà bán xôi suýt đánh rơi nồi."},
			{"choice": [
				{"t": "(Gáy lại.)", "fx": {"mood": 6}, "then": [{"say": "Haha! Nó im rồi! Em nói được tiếng gà à?"}]},
				{"t": "Anh bảo nó im đi anh.", "fx": {"mood": 2}, "then": [{"say": "Nó không nghe anh. Nó chỉ nghe vợ anh."}]},
			], "timeout": 8.0},
			{"wait": "progress", "v": 0.8},
			{"say": "Ê, nó thích em đấy. Bình thường nó mổ người lạ."},
		],
		"comments": {"high": "Gà không mất cọng lông nào! Năm sao!", "low": "Gà sợ quá, rụng hết lông đuôi."},
		"free": [{"k": ["gà", "gáy", "cúng"], "line": "Con này gáy đúng giờ hơn đồng hồ. Mỗi tội giờ của nó là ba giờ sáng.", "mood": 4}],
	},
	{
		"id": "xemboi", "age": "adult", "female": true, "hours": [8, 20], "talk_pref": 0.8,
		"messages": ["Em ơi chở chị sang chỗ thầy, cuối năm chị đi tạ lễ.", "Chị đi lễ tạ cuối năm, em đón chị nhé."],
		"suggest": ["Thầy có hay không chị?", "Cuối năm đi lễ đông không chị?"],
		"beats": [
			{"say": "Chào em. Đi êm êm giúp chị nhé, chị đang ôm mâm đồ lễ."},
			{"choice": [
				{"t": "Chị đi lễ ở đâu thế ạ?", "fx": {"mood": 2}, "then": [{"say": "Chỗ thầy quen của chị. Cuối năm đi tạ, tiện hỏi luôn chuyện sang năm."}]},
				{"t": "Chị đưa em treo bớt phía trước cho.", "fx": {"mood": 3, "kind": 1}, "then": [{"say": "Ừ, em nhẹ tay nhé, trong đấy có chục trứng."}]},
			], "timeout": 7.0},
			{"wait": "progress", "v": 0.25},
			{"say": "Đi lại chỗ thầy mãi, chị cũng học lỏm được một ít. Em có thích nghe không, chị xem vui cho một quẻ?"},
			{"choice": [
				{"t": "Vâng, chị xem giúp em. Em tuổi Thìn.", "fx": {"mood": 4}, "then": [{"say": "Thìn à! Sang năm em có quý nhân phù trợ. Quý nhân ngồi sau xe. Là chị đấy!"}]},
				{"t": "Thôi chị ạ, em không tin bói lắm.", "fx": {"mood": 1}, "then": [{"say": "Không tin cũng được, nhưng tháng Giêng đừng đi về hướng tây. Hay hướng đông. Thôi đi hướng nào cũng cẩn thận."}]},
			], "timeout": 8.0},
			{"wait": "progress", "v": 0.5},
			{"say": "Thầy bảo cuối năm nay chị có lộc. Lộc rơi từ trên cao xuống. Chị đang đợi."},
			{"narr": "Một chiếc lá vàng rơi đúng mũ bảo hiểm của chị."},
			{"say": "Thấy chưa! Lộc đấy!"},
		],
		"comments": {"high": "Em tốt số đấy, chị nhìn là biết!", "low": "Hôm nay hướng xấu thật."},
	},
	{
		"id": "capdoi", "age": "adult", "female": false, "hours": [10, 23], "talk_pref": -0.2,
		"messages": ["Đi nhanh giúp mình, mình đang có việc gấp.", "Chở mình đến trung tâm thương mại."],
		"suggest": ["Anh ổn không ạ?", "Anh mua quà Tết à?"],
		"beats": [
			{"say": "Bạn ơi, đi luôn giúp mình nhé. …Alo, anh đây em. Anh đang đi mua rồi. …Không, anh không quên. …Màu gì? Em bảo màu hồng mà."},
			{"wait": "progress", "v": 0.3},
			{"say": "…Hồng đất khác hồng phấn à? …Thế hồng cánh sen là hồng gì? …Ừ anh xin lỗi. Anh xin lỗi hồng cánh sen."},
			{"choice": [
				{"t": "(Thì thầm) Anh mua cả ba màu đi.", "fx": {"mood": 5}, "then": [{"say": "…Em ơi anh mua cả ba! …Em bảo anh lãng phí? …Ừ anh xin lỗi lần nữa."}]},
				{"t": "(Giả vờ không nghe.)", "fx": {"mood": 2}},
			], "timeout": 8.0, "silent": {"fx": {"mood": 2}}},
			{"wait": "progress", "v": 0.7},
			{"say": "Bạn nghe thấy hết rồi đúng không? …Thôi, đừng kể với ai nhé. Nhất là đoạn hồng cánh sen."},
		],
		"comments": {"high": "Cảm ơn bạn. Chúc bạn không bao giờ phải phân biệt màu hồng.", "low": "Hôm nay đen thật."},
	},
	{
		"id": "bacxeom", "age": "old", "female": false, "hours": [7, 19], "talk_pref": 0.7,
		"messages": ["Đón tôi ở ngã tư, tôi xem các cậu chạy app thế nào.", "Cậu đón ông già này đi bến xe."],
		"weights": {"smooth": 0.35, "ontime": 0.15, "safe": 0.35, "talk": 0.15, "kind": 0.0},
		"line_bump": "Ổ gà to thế mà không thấy à! Hồi tôi chạy tôi nhớ từng cái ổ gà!",
		"line_red": "Đấy, đèn đỏ. Hồi xưa không có đèn, có công an đứng bục, còn sợ hơn!",
		"suggest": ["Bác chạy xe ôm lâu chưa ạ?", "Hồi xưa có app không bác?"],
		"beats": [
			{"say": "Chào cậu. Tôi chạy xe ôm ở ngã tư này ba mươi năm, hôm nay mới ngồi đằng sau đấy. Khách của tôi giờ sang app của các cậu hết rồi."},
			{"choice": [
				{"t": "Cháu xin lỗi bác ạ.", "fx": {"mood": 3}, "then": [{"say": "Xin lỗi gì. Tôi nghỉ hưu rồi. Hôm nay tôi đi thử xem các cậu có ra gì không."}]},
				{"t": "Thế bác chấm cháu mấy điểm?", "fx": {"mood": 4}, "then": [{"say": "Để xem. Hiện tại là ba điểm. Thang mười."}]},
			], "timeout": 8.0},
			{"wait": "progress", "v": 0.5},
			{"say": "Rẽ đây! …À cái máy của cậu bảo rẽ chỗ kia à. Ừ, máy đúng. Lần này thôi đấy."},
			{"wait": "progress", "v": 0.8},
			{"say": "Được. Cậu chạy được. Bảy điểm. Cao nhất tôi cho từ trước đến giờ là bảy rưỡi, cho chính tôi."},
		],
		"comments": {"high": "Bảy điểm. Đừng kiêu.", "low": "Hai điểm. Về học lại."},
	},
	{
		"id": "cogiao", "age": "old", "female": true, "hours": [7, 18], "talk_pref": 0.6,
		"messages": ["Đón cô ở trường nhé em.", "Cô đi chấm thi về."],
		"suggest": ["Cô dạy môn gì ạ?", "Cô nghỉ Tết chưa ạ?"],
		"beats": [
			{"say": "Chào em. Cô vừa chấm xong một chồng bài, mắt hoa hết cả. Em cứ đi từ từ nhé."},
			{"choice": [
				{"t": "Cuối năm mà cô vẫn bận thế ạ.", "fx": {"mood": 2}, "then": [{"say": "Bận chứ em. Chữ học trò bây giờ đọc như giải mật mã."}]},
				{"t": "Vâng, cô ngồi vững cô nhé.", "fx": {"mood": 1}},
			], "timeout": 7.0},
			{"wait": "progress", "v": 0.15},
			{"say": "Đấy, em nhìn cái biển kia: ‘Sửa chữa xe máy uy tính’. Uy TÍNH. Thiếu chữ n. Cô dạy văn ba mươi năm, đi đường khổ lắm."},
			{"choice": [
				{"t": "Uy tính cũng là một kiểu uy tín cô ạ.", "fx": {"mood": 4}, "then": [{"say": "Hay! Em có khiếu chơi chữ đấy. Tám điểm."}]},
				{"t": "Để em đi đường khác cho cô đỡ khổ.", "fx": {"mood": 3}},
			], "timeout": 8.0},
			{"wait": "progress", "v": 0.5},
			{"say": "‘Bánh chưng chính gốc làng Tranh Khúc, có shíp’. SHÍP. Cô muốn khóc."},
			{"wait": "progress", "v": 0.8},
			{"say": "Tết em nhớ viết câu đối nhé. Viết bằng tay. Đừng in. Đừng có chữ ‘shíp’."},
		],
		"comments": {"high": "Đi êm, nói năng đúng chính tả. Mười điểm.", "low": "Năm điểm. Cần cố gắng."},
	},
]
#== ContentWild
class_name ContentWild
extends RefCounted
const NICK := {"person": "Cơn Gió Triều Khúc", "vehicle": "Búa Tạ Triều Khúc", "walk": "Ninja Vỉa Hè", "red": "Khắc Tinh Đèn Đỏ"}
const LADDER := [
	{"id": "clip", "at": 4, "title": "Người quay clip", "voice": "pho_tre",
		"narr": "Người vừa bị bạn đụng còn chưa kịp phủi áo thì đã có một cậu sinh viên chạy tới, điện thoại giơ ngang.",
		"open": "Anh ơi, em quay được cả ba lần trước rồi! Anh làm lại góc này được không, lúc nãy em rung tay!",
		"options": [
			{"t": "Xóa đi em, anh xin.", "fx": {"rep": 1}, "after": ["Cậu xóa thật, trước mặt bạn. “Em đăng từ nãy rồi, nhưng em xóa trong máy cho anh vui.”"]},
			{"t": "Đỡ người ta dậy đã, quay gì mà quay.", "fx": {"rep": 3, "kind": 3}, "after": ["Cậu ngẩn ra, nhét điện thoại vào túi, chạy lại nhặt hộ chiếc dép. Đoạn đấy không ai quay cả."]},
			{"t": "(Giơ hai ngón tay chào máy quay.)", "fx": {"wild": 6, "rep": -2}, "after": ["Clip đặt tên là “Hung thần và nụ cười”. Bốn nghìn lượt xem trong một tiếng."]}]},
	{"id": "to_truong", "at": 8, "title": "Bác tổ trưởng dân phố", "voice": "pho_gia",
		"narr": "Một bác đeo băng đỏ dắt xe đạp ra giữa đường, dựng chân chống, rồi rút trong túi áo ngực ra một quyển vở kẻ ngang.",
		"open": "Cháu là cái cậu tám vụ đấy phải không? Bác ghi đủ cả đây. Ngồi xuống uống chén nước rồi bác cháu mình đối chiếu sổ.",
		"options": [
			{"t": "Cháu ký cam kết không tái phạm ạ.", "fx": {"flag": "cam_ket", "wild": -12, "rep": 2, "minutes": 6}, "after": ["Bác xé cho bạn một tờ, dặn dán trước đồng hồ xe. Trên đó viết hoa bốn chữ: PHANH Ở BÊN PHẢI.", "Bác giữ lại bản gốc. “Bác có số máy cháu rồi đấy.”"]},
			{"t": "Vụ thứ năm là người ta đâm cháu mà bác.", "fx": {"minutes": 8}, "after": ["Bác lật lại trang trước, đeo kính, đọc rất kỹ. “Vụ thứ năm là cái cột điện.” Bác gấp sổ. “Cột điện nó không khai.”"]},
			{"t": "Cháu đang vội, cháu xin phép.", "fx": {"wild": 5, "rep": -3}, "after": ["Bác không đuổi theo. Bác chỉ viết thêm một dòng, chậm rãi, và bạn nghe tiếng bút bi bấm từ rất xa."]}]},
	{"id": "ba_day_lai", "at": 13, "title": "Bà cụ bảy mươi lăm", "voice": "pho_gia_nu",
		"narr": "Một bà cụ chống gậy đứng chờ sẵn bên lề, như người chờ xe buýt. Bà gõ gậy vào bánh trước xe bạn.",
		"open": "Bà ngồi ở cửa nhìn cháu cả tuần rồi. Bà lái xe tải Trường Sơn bốn năm, không xước cái gương nào. Để bà ngồi sau, bà dạy.",
		"options": [
			{"t": "Vâng, mời bà lên xe.", "fx": {"flag": "ba_day", "wild": -20, "rep": 3, "minutes": 15}, "after": ["Bà ngồi sau, tay đặt lên vai bạn, nhẹ tênh. “Nhìn xa ra. Người ta đâm nhau vì chỉ nhìn cái bánh trước của mình.”", "Đi hết một vòng khu phố, không ai phải nhảy lên vỉa hè. Bà bảo: “Đấy, có khó gì.”"]},
			{"t": "Đường Trường Sơn làm gì có đèn đỏ hả bà?", "fx": {"minutes": 4}, "after": ["“Ừ, không có đèn đỏ. Có mỗi bom.” Bà cười móm mém. “Thế mà vẫn không đâm vào ai.”"]},
			{"t": "Cháu tự lái được ạ.", "fx": {"wild": 3}, "after": ["Bà nhìn đầu xe móp, nhìn cái gương gãy, rồi nhìn bạn. “Ừ. Bà thấy rồi.”"]}]},
	{"id": "hoi", "at": 19, "title": "Hội những người bị bạn đụng", "voice": "pho_nu",
		"narr": "Lần này không ai mắng. Năm sáu người từ quán nước đứng dậy đi về phía bạn, mặt ai cũng quen quen.",
		"open": "Đây rồi, nhân vật chính đây rồi! Bọn chị lập nhóm chat được ba hôm, đang chọn chỗ liên hoan thì thiếu mỗi em!",
		"options": [
			{"t": "Em xin lỗi cả nhà. Em mời nước.", "fx": {"flag": "hoi_bi_tong", "wild": -25, "rep": 6, "money": -60000, "minutes": 20}, "after": ["Mười hai cốc trà đá. Anh thợ sơn ngồi cạnh cô bán trứng, đang so xem ai bị nặng hơn. Hóa ra hai người ở cùng ngõ sáu năm mà chưa từng nói chuyện.", "Họ cho bạn vào nhóm. Tên nhóm là “Ai cũng có lần”."]},
			{"t": "Cả nhà… có đòi đền không ạ?", "fx": {"flag": "hoi_bi_tong", "wild": -10, "rep": 2, "minutes": 12}, "after": ["Cả hội cười ồ. “Đền thì em đền cả đời. Thôi, giao thừa ra trông xe hộ bọn chị xem pháo hoa là hòa.”"]},
			{"t": "(Quay đầu xe chạy.)", "fx": {"wild": 8, "rep": -6}, "after": ["Bạn nghe sau lưng có tiếng gọi với: “Ơ kìa em! Có phần bánh của em mà!”"]}]},
]
const QUICK := ["Đền nhanh %s rồi đi tiếp. Người ta thuộc mặt bạn rồi."]
const MSGS := [
	[1, "Sơn", "Clip mày tông xe được bốn nghìn lượt xem rồi. Dân mạng đặt tên mày là {biet}. Tao chia sẻ có bốn lần thôi."],
	[2, "Đạt", "Tao xem clip rồi. Tao không cười. Mày có đau ở đâu không?"],
	[2, "Chủ trọ", "Cháu dựng xe ngoài cổng hộ cô nhé, đừng dắt vào sân. Cô mới lát gạch."],
	[2, "Sơn", "Quán nước đầu ngõ thấy xe mày là dọn ghế vào. Tao ngồi uống trà mà phải đứng ba lần."],
	[3, "Sơn", "Có người làm bản đồ những chỗ mày hay đi qua để tránh. Tao thề. Có cả giờ cao điểm."],
]
const MOM := "Em con cho {me} xem cái clip, trong đó có người đi xe giống con lắm. {Me} bảo không phải con đâu. Không phải con nhỉ?"
const COOL := ["Sơn", "Dạo này mày đi đứng tử tế thế? Fan hỏi tao suốt, tao bảo mày giải nghệ rồi."]
const CAM_KET := ["Bác tổ trưởng", "Bác Thuận tổ trưởng đây. Bác vừa nghe một tiếng rầm. Bác hy vọng đấy là pháo."]
const LOCK := ["XeNhanh", "Tài khoản tài xế tạm khóa 5 giờ do nhiều phản ánh va chạm. Trong lúc chờ, mời bạn xem lại video “Khoảng cách an toàn là gì” (43 phút)."]
const UNLOCK := ["XeNhanh", "Tài khoản đã mở lại. Hệ thống ghi nhận bạn đã xem video được 2 phút."]
const MEM := {
	"hung": "Con gái đồng nghiệp tôi cho xem một đoạn phim. Tôi bảo tôi không quen cậu. Tôi nói dối đấy, đi chậm thôi.",
	"linh": "Anh ơi anh nổi tiếng rồi! Cả quán em xem clip của anh! Em bảo em quen anh mà không ai tin.",
	"hanh": "Con bé nhà chị xem clip, nó hỏi: chú ấy có cần dán băng cá nhân không mẹ.",
	"mai": "Người ta bảo cô đừng đi xe cháu. Cô bảo cháu cô, cô cứ đi.",
	"thang": "Tôi mang thêm mũ. Cho cả hàng của tôi nữa.",
	"bao": "Trời ơi người nổi tiếng thật sự đây rồi! Clip của em gấp trăm lần kênh anh! Em chỉ anh bí quyết đi! À mà đừng chỉ bằng thực hành!",
}
const GUESTS := [
	{"id": "fan", "wild": 1, "age": "young", "female": false, "hours": [6, 24], "talk_pref": 0.9, "fare_mult": 1.5,
		"messages": ["Có đúng anh trong clip không ạ? Em trả gấp rưỡi!"],
		"weights": {"smooth": 0.3, "ontime": 0.05, "safe": 0.3, "talk": 0.35, "kind": 0.0},
		"line_crash": "Ối! Thôi thôi, em xem đủ rồi, em xem đủ rồi anh ơi!", "line_bump": "Đây rồi! Bắt đầu rồi!", "line_red": "Khoan, cái này trong clip không có!",
		"suggest": ["Em xem clip nào của anh?", "Em đội mũ chặt chưa?"],
		"beats": [
			{"narr": "Cậu khách đội mũ bảo hiểm có gắn máy quay, đeo cả bọc đầu gối. Tay cậu run run vì phấn khích."},
			{"say": "Em chào anh! Đúng anh thật rồi! Em theo dõi anh từ vụ cột điện đấy. Anh cứ đi tự nhiên nhé, như mọi ngày ấy!"},
			{"choice": [
				{"t": "Mọi ngày anh đi chậm lắm.", "fx": {"mood": 2}, "then": [{"say": "Dạ? Thế… thế cái clip là hôm anh không chậm ạ?"}]},
				{"t": "Em viết di chúc chưa?", "fx": {"mood": 6}, "then": [{"say": "Haha! …Ơ, anh đùa đúng không? Anh ơi? Anh đùa đúng không?"}]},
			], "timeout": 8.0},
			{"wait": "progress", "v": 0.45},
			{"say": "Từ nãy đến giờ chưa đụng cái gì cả. Em quay được mỗi cái gáy anh."},
			{"choice": [
				{"t": "Cái hay là về đến nhà mà không có gì để kể.", "fx": {"mood": 5, "kind": 3}, "then": [{"say": "…Câu đấy hay. Để em đặt làm tên clip."}]},
				{"t": "Đợi tí, phía trước đông lắm.", "fx": {"mood": 1}, "then": [{"say": "Thôi anh ơi. Tự nhiên em nhớ mẹ em."}]},
			], "timeout": 8.0},
			{"wait": "progress", "v": 0.85},
			{"say": "Thật ra em đi xe ôm từ bé, chưa thấy ai thật sự muốn đụng ai. Anh ký vào mũ cho em nhé."},
		],
		"comments": {"high": "Đi êm ru. Vỡ mộng hoàn toàn. Năm sao!", "mid": "Cũng có tí cảm giác mạnh.", "low": "Đúng như clip. Em xin rút khỏi hội người hâm mộ."}},
	{"id": "baohiem", "wild": 1, "age": "adult", "female": true, "hours": [8, 20], "talk_pref": 0.8,
		"messages": ["Em ơi chị cần gặp đúng em. Chị bán bảo hiểm."],
		"line_crash": "Đấy! Đấy là mục số bốn trong hợp đồng đấy em!", "line_bump": "Cú này gói cơ bản chi trả nhé.",
		"suggest": ["Bảo hiểm gì mà đắt thế chị?", "Có gói nào cho người như em không?"],
		"beats": [
			{"say": "Chào em, chị bên bảo hiểm vừa nhắn đây. Nói thật là chị xem clip em mà chị khóc. Ba năm làm nghề, chưa thấy khách hàng nào tiềm năng như thế."},
			{"choice": [
				{"t": "Em không có tiền mua đâu chị.", "fx": {"mood": 2}, "then": [{"say": "Không, chị không bán cho em. Chị đi theo em, bán cho những người đứng quanh em."}]},
				{"t": "Có gói nào cho xe em không?", "fx": {"mood": 4}, "then": [{"say": "Có. Nhưng công ty chị họp cả buổi sáng, kết luận là không dám."}]},
			], "timeout": 8.0},
			{"wait": "progress", "v": 0.5},
			{"say": "Hôm qua em đi qua phố Hàng Mã, chiều chị ký được sáu hợp đồng. Mai em đi đâu, nhắn trước cho chị."},
			{"wait": "progress", "v": 0.8},
			{"say": "Nói thật nhé. Chị gặp nhiều người sau tai nạn rồi. Chẳng ai tiếc tiền xe. Ai cũng tiếc mấy giây. Đi chậm lại, chị mất khách cũng được."},
		],
		"comments": {"high": "Đi êm thế này thì chị thất nghiệp. Năm sao, trong nước mắt.", "low": "Chị vừa bán thêm được một hợp đồng. Cho chính chị."}},
	{"id": "mugoi", "wild": 2, "age": "old", "female": true, "hours": [6, 21], "talk_pref": 0.6,
		"messages": ["Cô có chuẩn bị rồi, cháu cứ đến đón."],
		"line_crash": "Không sao! Có gối! Cô có gối!", "line_bump": "Êm. Gối bông tốt thật.",
		"suggest": ["Cô mang gối làm gì ạ?", "Cô có nóng không ạ?"],
		"beats": [
			{"narr": "Cô khách buộc một cái gối trước bụng, một cái sau lưng, quai mũ thắt hai nút. Trông cô như cái bánh chưng chưa cắt lạt."},
			{"say": "Chào cháu. Cháu đừng để ý mấy cái gối nhé. Cả khu cứ dặn cô đừng gọi trúng cậu trong clip. Cô bảo gọi trúng thì cô có gối."},
			{"choice": [
				{"t": "Cháu xin lỗi vì cô phải mang gối.", "fx": {"mood": 4, "kind": 2}, "then": [{"say": "Không phải xin lỗi. Tối cô đằng nào chẳng nằm."}]},
				{"t": "Cô cho cháu mượn một cái được không?", "fx": {"mood": 5}, "then": [{"say": "Mang có hai cái thôi. Mai cháu tự mang."}]},
			], "timeout": 8.0},
			{"wait": "progress", "v": 0.6},
			{"say": "Ơ, cháu đi khéo đấy chứ. Hay là hôm quay clip cháu có chuyện gì buồn?"},
			{"choice": [
				{"t": "Dạ, hôm đấy cháu không nhìn đường.", "fx": {"mood": 4, "kind": 2}, "then": [{"say": "Ừ. Ai chẳng có hôm không nhìn đường. Mai nhìn là được."}]},
				{"t": "Không ạ, cháu lái dở thật.", "fx": {"mood": 4}, "then": [{"say": "Biết mình dở là sắp giỏi rồi. Chồng cô bốn mươi năm chưa biết."}]},
			], "timeout": 8.0},
		],
		"comments": {"high": "Không dùng đến cái gối nào. Cô tặng cháu một cái.", "low": "Hai cái gối là thiếu."}},
]
const JOBS := [
	{"id": "job_bun", "cargo": true, "name": "Cô Lành bán bún", "messages": ["Cháu chở hộ cô thúng bún, trả tiền mặt. Cô không dùng ứng dụng, cô dùng mắt."],
		"beats": [
			{"narr": "Thúng bún buộc sau xe, phủ lá chuối. Đi qua ai người ta cũng ngoái nhìn, lần này vì thơm."},
			{"wait": "progress", "v": 0.5},
			{"narr": "Một con chó chạy theo xe bạn suốt hai con phố, vẻ mặt rất thành khẩn."},
		], "comments": {"high": "Không gãy sợi nào! Đây, cầm thêm bát nước dùng.", "mid": "Bún hơi nát, thôi cô bán bún đậu.", "low": "Giờ nó là cháo rồi cháu ạ."}},
	{"id": "job_loa", "cargo": true, "name": "Anh Phú cho thuê loa", "messages": ["Chở hộ anh cái loa kéo ra đám cưới. Đừng chạm nút xanh."],
		"beats": [
			{"narr": "Cái loa kéo to bằng nửa người, buộc ba vòng dây cao su. Trên thân có nút xanh, bên cạnh viết tay: ĐỪNG."},
			{"wait": "progress", "v": 0.35},
			{"narr": "Xe đi qua một chỗ xóc. Cái loa tự bật, hát ngay từ đoạn điệp khúc. Cả ngã tư quay lại."},
			{"choice": [
				{"t": "(Hát theo cho đỡ ngượng.)", "fx": {"mood": 4, "tip": 10000}, "then": [{"narr": "Một chị đi SH hạ kính mũ xuống, hát bè. Hai người chưa bao giờ gặp nhau, và sẽ không gặp lại."}]},
				{"t": "(Với tay bấm nút xanh.)", "fx": {"mood": 0}, "then": [{"narr": "Loa đổi sang chế độ vọng. Giờ thì cả quận nghe thấy."}]},
			], "timeout": 8.0},
		], "comments": {"high": "Loa về đến nơi còn nóng máy, đỡ phải thử. Cảm ơn em!", "mid": "Xước tí thôi, tiếng vẫn to.", "low": "Nó chỉ còn hát được một bên."}},
	{"id": "job_nuoc", "cargo": true, "name": "Bác Tấn đại lý nước", "messages": ["Bác thiếu người giao bình nước hai mươi lít. Cháu nào khỏe thì giúp."],
		"beats": [
			{"narr": "Bình nước hai mươi lít óc ách sau lưng. Bạn phanh thì nó đi tiếp, bạn đi thì nó ở lại."},
			{"wait": "progress", "v": 0.6},
			{"narr": "Bạn nhận ra mình đang rẽ bằng cả vai, như người khiêng kiệu. Đi chậm lại, bình nước cũng thôi cãi."},
		], "comments": {"high": "Không rỉ giọt nào. Mai qua bác, bác có việc đều.", "mid": "Hai mươi lít giờ còn mười tám. Thôi được.", "low": "Bác bán nước chứ có bán vòi hoa sen đâu cháu."}},
	{"id": "job_vit", "cargo": true, "name": "Chị Nhàn hàng vịt", "messages": ["Em chở hộ chị con vịt ra chợ, nó hiền lắm. Đa số thời gian."],
		"beats": [
			{"narr": "Con vịt ngồi trong cái lồng tre sau xe, thò cổ ra ngoài, nhìn đường nghiêm túc hơn cả bạn."},
			{"wait": "progress", "v": 0.4},
			{"narr": "Đến đèn đỏ, con vịt kêu một tiếng. Bạn dừng lại. Đèn xanh, nó kêu hai tiếng."},
			{"choice": [
				{"t": "Cảm ơn mày.", "fx": {"mood": 5}, "then": [{"narr": "Nó rụt cổ vào, ra chiều việc nên làm thôi."}]},
				{"t": "Tao biết đường!", "fx": {"mood": 1}, "then": [{"narr": "Con vịt nhìn đi chỗ khác. Đến ngã tư sau nó không báo nữa."}]},
			], "timeout": 8.0},
		], "comments": {"high": "Nó đẻ một quả trứng trong lồng. Biếu em đấy!", "mid": "Vịt hơi choáng.", "low": "Từ giờ nó sợ xe máy."}},
]
const ROAM := [
	{"id": "vi_roi", "title": "Cái ví giữa đường", "voice": "pho_tre", "label": "Có người gọi bạn", "shirt": "#2c7bd6", "call": ["pho_tre", "Anh ơi! Ví của anh rơi à?"],
		"narr": "Một cô bé học sinh đứng canh cái ví nâu nằm bên mép đường, như canh một con vật nhỏ. Trong ví có chín trăm nghìn và tờ giấy hẹn khám ghi địa chỉ.",
		"open": "Em không dám cầm, cũng không dám đi. Em đứng đây hai mươi phút rồi, muộn học thêm rồi.",
		"options": [
			{"t": "Để anh mang trả tận nhà.", "fx": {"ride": "tra_vi", "rep": 3, "flag": "tra_vi"}, "after": ["Cô bé thở phào, viết biển số xe bạn vào lòng bàn tay. “Em tin anh. Nhưng em vẫn ghi.”"]},
			{"t": "Gửi vào hàng nước, chủ ví quay lại tìm là thấy.", "fx": {"rep": 1}, "after": ["Bà hàng nước đặt cái ví cạnh lọ kẹo lạc, chỗ ai cũng nhìn thấy. “Đường này mất gì cũng tìm ở đây.”"]},
			{"t": "Cầm lấy, bảo cô bé cứ đi học.", "fx": {"money": 900000, "reason": "Tiền trong cái ví nhặt được", "flag": "giu_vi", "rep": -4}, "after": ["Chín trăm nghìn. Bạn đút vào túi trong, kéo khóa, rồi lại sờ xem khóa đã kéo chưa.", "Tờ giấy hẹn khám vẫn ở trong ví. Bạn đọc tên người ta, rồi ước là mình đừng đọc."]}]},
	{"id": "xe_tuot_xich", "title": "Chiếc xe đạp tuột xích", "voice": "pho_tre", "label": "Có người hỏng xe", "shirt": "#e67e22", "call": ["pho_tre", "Anh ơi, anh có biết sửa xe không ạ?"],
		"narr": "Một cậu sinh viên ngồi xổm bên chiếc xe đạp cũ, hai tay đen sì đến khuỷu. Cái xích vẫn nằm dưới đất.",
		"open": "Em xem ba cái video rồi. Người ta lắp mười giây. Em lắp từ lúc trời còn nắng.",
		"options": [
			{"t": "Ngồi xuống sửa cùng.", "fx": {"minutes": 8, "rep": 3, "kind": 2, "helped": true}, "after": ["Nửa phút là xong. Bạn tháo ra, bảo cậu tự lắp lại. Lần thứ hai cậu lắp được, reo lên như ghi bàn.", "Cậu lục cặp, dúi cho bạn quả quýt. Quả quýt cũng đen."]},
			{"t": "Chỉ chỗ tiệm sửa xe gần nhất.", "fx": {"rep": 1, "minutes": 2}, "after": ["“Vâng ạ!” Cậu dắt xe đi, đi ngược hướng. Bạn phải gọi với theo hai lần."]}]},
	{"id": "ba_nuoc", "title": "Bình trà đá miễn phí", "voice": "pho_gia_nu", "label": "Hàng nước vỉa hè", "shirt": "#7f8c8d", "call": ["pho_gia_nu", "Xe ôm ơi, nghỉ tay uống cốc nước!"],
		"narr": "Bình nước inox đặt dưới gốc bàng, có dán chữ: TRÀ ĐÁ KHÔNG BÁN. Bà cụ ngồi cạnh, chỉ để rửa cốc.",
		"open": "Uống đi, không mất tiền đâu. Con trai bà ngày trước chạy xe, toàn uống nhờ người ta. Giờ bà trả.",
		"options": [
			{"t": "Uống một cốc, ngồi với bà một lúc.", "fx": {"energy": 8, "minutes": 8, "rep": 1}, "after": ["Trà đậm và lạnh buốt. Bà kể tên từng người xe ôm hay ghé, ai uống mấy cốc, ai hay quên mũ.", "Bạn rửa cốc của mình. Bà bảo để đấy, nhưng trông bà vui."]},
			{"t": "Gánh hộ bà thêm hai cây đá.", "fx": {"energy": -3, "minutes": 6, "rep": 3, "helped": true}, "after": ["Hai cây đá đủ đến tối. Bà lau tay bạn bằng vạt áo mình, như lau tay trẻ con."]}]},
	{"id": "co_tuong", "title": "Thế cờ dưới gốc cây", "voice": "pho_gia", "label": "Đám đông vỉa hè", "shirt": "#34495e", "call": ["pho_gia", "Này cậu kia, lại đây! Cần một người không biết gì!"],
		"narr": "Mười hai ông vây quanh một bàn cờ tướng. Ai cũng đang chỉ tay, không ai được đi.",
		"open": "Cả hội cãi nhau nửa tiếng rồi. Cậu chưa xem nên khách quan. Đi quân nào?",
		"options": [
			{"t": "Đi con mã ạ.", "fx": {"minutes": 6, "rep": 1}, "after": ["Im lặng. Rồi một ông vỗ đùi đánh đét. “Trời ơi! Con mã!” Cả hội bắt đầu cãi nhau xem ai nghĩ ra con mã trước."]},
			{"t": "Đi con tốt. Nó đi có một bước thôi mà.", "fx": {"minutes": 6, "rep": 2}, "after": ["Ông cụ đi con tốt thật, và thua sau ba nước. “Không sao. Thua mà nghe câu ấy thì đáng.”"]},
			{"t": "Cháu thấy hai bên hòa đi rồi đi ăn.", "fx": {"energy": 6, "minutes": 10}, "after": ["Hóa ra đấy là nước hay nhất chiều nay. Bạn được mời một bát chè, ngồi giữa hai phe."]}]},
	{"id": "ong_do", "title": "Ông đồ trẻ", "voice": "pho_tre", "label": "Chiếu chữ", "shirt": "#8e2f2f", "call": ["pho_tre", "Anh ơi, xin chữ treo Tết không anh?"],
		"narr": "Một ông đồ áo the khăn xếp, trạc hai mươi tuổi, đang vừa mài mực vừa nhắn tin.",
		"open": "Hôm nay toàn người xin chữ Tài với chữ Lộc. Em viết hai chữ đấy nhiều quá, giờ nhìn không ra chữ nữa.",
		"options": [
			{"t": "Xin chữ Chậm.", "fx": {"money": -20000, "reason": "Xin chữ", "minutes": 5, "wild": -5, "item": "chu", "flag": "xin_chu"}, "after": ["Cậu ngẩng lên, cất điện thoại. Chữ Chậm viết rất lâu, đúng như nó phải thế.", "Bạn cuộn lại, buộc vào ghi đông. Bay phần phật."]},
			{"t": "Xin chữ An.", "fx": {"money": -20000, "reason": "Xin chữ", "minutes": 5, "item": "chu", "flag": "xin_chu"}, "after": ["“Chữ này dễ viết, khó giữ.” Cậu nói rồi tự bật cười: “Em đọc trên mạng đấy.”"]},
			{"t": "Em viết hộ anh chữ Hết Nợ.", "fx": {"minutes": 4}, "after": ["“Hai chữ thì tính tiền hai chữ anh ơi.” Cậu nghĩ một lúc. “Thôi, chữ Hết em tặng. Chữ Nợ anh giữ lấy.”"]}]},
	{"id": "xe_quat", "title": "Cây quất lên dốc", "voice": "pho_nu", "label": "Người đẩy xe quất", "shirt": "#16a085", "call": ["pho_nu", "Ai đẩy hộ một tay với!"],
		"narr": "Hai vợ chồng đẩy chiếc xe ba gác chở cây quất to như cái ô. Họ đẩy lên được ba bước thì tụt lại hai.",
		"open": "Quất năm nay sai quá em ạ. Lúc trồng thì mừng, giờ thì muốn khóc.",
		"options": [
			{"t": "Xuống đẩy.", "fx": {"energy": -4, "minutes": 7, "rep": 3, "helped": true}, "after": ["Ba người đẩy, một quả quất rơi trúng mũ bạn. Lên đến đỉnh dốc, anh chồng đứng thở rồi nói câu đầu tiên: “Lát nữa còn phải xuống dốc.”"]},
			{"t": "Lấy dây buộc vào xe máy, kéo thật chậm.", "fx": {"minutes": 5, "rep": 3, "helped": true}, "after": ["Bạn kéo, họ giữ. Chưa bao giờ bạn lái chậm và cẩn thận thế. Cây quất đi giữa phố như đám rước."]}]},
	{"id": "ngo_tat", "title": "Bản đồ của trẻ con", "voice": "pho_tre", "label": "Bọn trẻ trong ngõ", "shirt": "#f1c40f", "call": ["pho_tre", "Chú ơi, chú có biết đường bí mật không?"],
		"narr": "Bốn đứa trẻ ngồi quanh một bản đồ vẽ phấn trên vỉa hè. Có cả chỗ đánh dấu chó dữ, chó hiền và nhà cho kẹo.",
		"open": "Đường này người lớn không biết đâu. Muốn biết thì chú phải trả lời: con gì đi bốn chân mà không về được nhà?",
		"options": [
			{"t": "Cái bàn.", "fx": {"alleys": 1, "minutes": 4, "rep": 1}, "after": ["“Sai! Nhưng nghe hay hơn đáp án.” Bọn trẻ chỉ cho bạn một ngõ tắt, và con chó hiền ở giữa ngõ ấy tên là Mực."]},
			{"t": "Chú đấy, chú đi bốn bánh… à hai bánh.", "fx": {"alleys": 1, "minutes": 4}, "after": ["Đứa bé nhất nhìn bạn rất thương. “Chú không về được nhà ạ? Thế chú đi đường này cho nhanh.”"]}]},
	{"id": "ngam_canh", "title": "Chỗ dừng xe đẹp", "voice": "pho_nam", "label": "Góc phố đẹp", "shirt": "#5b6e58", "call": ["pho_nam", "Dừng tí đi em, trời đang đẹp!"],
		"narr": "Một ông thợ ảnh đường phố hạ chân máy. Phía sau ông, nắng xiên qua dây điện, rơi thành từng ô trên mặt đường.",
		"open": "Chú chụp phố này hai mươi năm. Chưa năm nào dây điện ít đi, mà năm nào cũng thấy đẹp.",
		"options": [
			{"t": "Nhờ chú chụp một tấm gửi về nhà.", "fx": {"rel": {"me": 4}, "minutes": 5, "flag": "anh_pho"}, "after": ["Trong ảnh bạn đứng cạnh xe, mũ lệch, cười không kịp chuẩn bị. {Me} trả lời sau đúng một phút: “Gầy.”"]},
			{"t": "Đứng xem một lúc rồi đi.", "fx": {"energy": 6, "minutes": 5}, "after": ["Hai người đứng im năm phút. Rồi mây che mất, chú gập chân máy, bạn nổ máy. Không ai chào ai."]}]},
	{"id": "hoi_duong", "title": "Đoàn khách lạc", "voice": "pho_gia_nu", "label": "Người hỏi đường", "shirt": "#8e44ad", "call": ["pho_gia_nu", "Cháu ơi, cho bà hỏi đường với!"],
		"narr": "Sáu bà cụ mặc áo dài đồng phục màu tím, cầm một cái cờ nhỏ. Bà cầm cờ là người lo nhất.",
		"open": "Đội văn nghệ phường bà đi thi hát, mà đi vòng cái hồ này ba lần rồi. Cô bán kem chào các bà như người nhà.",
		"options": [
			{"t": "Chỉ đường thật chậm, vẽ ra giấy.", "fx": {"minutes": 5, "rep": 2, "helped": true}, "after": ["Các bà cảm ơn bằng cách hát cho bạn nghe nguyên một bài, có bè, ngay giữa vỉa hè."]},
			{"t": "Chạy chậm dẫn đầu, các bà đi theo sau.", "fx": {"minutes": 12, "rep": 4, "helped": true, "flag": "dan_doan"}, "after": ["Bạn đi năm cây số một giờ, sau lưng là sáu tà áo tím và một lá cờ. Đến ngã tư, cả dòng xe dừng lại cho đoàn qua.", "Tối hôm đó đội được giải khuyến khích. Bà cầm cờ bảo là nhờ có xe dẫn đường."]}]},
	{"id": "day_xe_chet", "title": "Xe chết máy", "voice": "pho_nam", "label": "Có xe chết máy", "shirt": "#c0392b", "call": ["pho_nam", "Bạn ơi, câu hộ mình cái bình ắc quy với!"],
		"narr": "Một chiếc taxi nằm im bên lề, nắp ca pô mở. Tài xế đang xin lỗi nó.",
		"open": "Nó chưa bao giờ bỏ mình cả. Mười một năm. Chắc tại hôm nay mình khen xe khác.",
		"options": [
			{"t": "Câu bình giúp anh.", "fx": {"minutes": 7, "rep": 3, "helped": true}, "after": ["Máy nổ ở lần thứ ba. Anh vỗ mui xe, thì thầm gì đó. Rồi dúi cho bạn cái bánh giò còn nóng: “Ăn đi, đồng nghiệp.”"]},
			{"t": "Đẩy cho nó nổ máy.", "fx": {"energy": -4, "minutes": 5, "rep": 3, "helped": true}, "after": ["Bạn đẩy hai chục mét thì có thêm một chú, rồi thêm hai cậu nữa. Xe nổ máy, năm người đứng vỗ tay cho một cái taxi."]}]},
	{"id": "meo_cot", "title": "Con mèo trên cột điện", "voice": "pho_nu", "label": "Đám đông nhìn lên", "shirt": "#d35400", "call": ["pho_nu", "Em ơi, xe em cao, đỗ vào đây hộ chị!"],
		"narr": "Con mèo mướp ngồi trên cục nóng điều hòa tầng hai, nhìn xuống đám đông như nghệ sĩ nhìn khán giả.",
		"open": "Nó lên được mà không xuống được. Chị gọi nó từ sáng. Nó nghe, nó hiểu, nó không làm.",
		"options": [
			{"t": "Đứng lên yên xe với tay ra.", "fx": {"minutes": 8, "rep": 3, "helped": true}, "after": ["Con mèo bước xuống vai bạn, từ vai xuống yên, từ yên xuống đất, đi thẳng vào nhà. Nó coi bạn như cái cầu thang."]},
			{"t": "Mở gói xúc xích, chờ.", "fx": {"money": -10000, "reason": "Xúc xích cho mèo", "minutes": 6, "rep": 2, "helped": true}, "after": ["Nó tự xuống trong mười giây. Hóa ra nó biết đường từ đầu. Chị chủ nhìn nó rất lâu."]}]},
	{"id": "quan_ngon", "title": "Quán không biển", "voice": "pho_nu", "label": "Mùi gì thơm thế", "shirt": "#a2487a", "call": ["pho_nu", "Vào ăn đi em, còn đúng một suất!"],
		"narr": "Quán không biển hiệu, chỉ có ba cái bàn và một hàng người đứng chờ. Mùi hành phi bay ra tận giữa đường.",
		"open": "Chị không treo biển. Treo biển thì đông, đông thì chị mệt, mệt thì nấu dở.",
		"options": [
			{"t": "Ăn suất cuối.", "if": "money>=25000", "fx": {"money": -25000, "reason": "Quán không biển", "energy": 16, "minutes": 12, "flag": "quan_khong_bien"}, "after": ["Bạn ăn và quên mất mình đang tính tiền xăng. Bát thứ hai chị không bán: “Thòm thèm thì mới quay lại.”"]},
			{"t": "Nhường cho bác đứng sau.", "fx": {"rep": 3}, "after": ["Bác bảo vệ già nhận bát, không nói gì, chỉ san cho bạn một nửa ra cái nắp hộp. Hai người ăn đứng."]}]},
]
const RIDES := {
	"tra_vi": {"id": "tra_vi", "cargo": true, "name": "Trả ví", "fare_mult": 0.0, "messages": ["Mang cái ví về đúng địa chỉ trên giấy hẹn khám."],
		"beats": [
			{"narr": "Cái ví nằm trong túi áo trong. Cứ đến đèn đỏ bạn lại đưa tay sờ xem còn không."},
			{"wait": "stop", "max": 60.0},
			{"narr": "Người mở cửa là một bác thợ khóa. Bác nhìn cái ví, vịn vào khung cửa, rồi gọi vào nhà: “Mình ơi, mai đi khám được rồi!”"},
			{"choice": [
				{"t": "Có một em học sinh canh hộ bác đấy ạ.", "fx": {"rep": 2, "kind": 4}, "then": [{"narr": "Bác bắt bạn tả thật kỹ cái áo đồng phục. “Để tôi tìm. Cả đời tôi đi mở khóa, tìm một người có khó gì.”"}]},
				{"t": "Bác đếm lại đi ạ.", "fx": {"kind": 2}, "then": [{"narr": "Bác không đếm. Bác nhét vào tay bạn một chiếc móc khóa tự đúc hình cái chuông. “Cầm lấy. Lúc nào quên khóa thì gọi.”"}]},
			], "timeout": 12.0},
			{"fx": {"helped": true, "history": "Trả lại cái ví nhặt được cho một bác thợ khóa."}},
		], "comments": {"high": "Người như cháu là còn Tết.", "mid": "Cảm ơn cháu nhiều lắm.", "low": "Ví còn đủ, chỉ có cháu là hơi xước. Cảm ơn cháu."}},
}
const IDLE_ROAM := "Buổi này bạn không chở khách nào. Nhưng có %d người trên đường biết mặt bạn."
const IDLE := "Bạn chạy lòng vòng cả buổi. Kim xăng đi xuống, ví thì đứng yên, còn thành phố thì đẹp."
const IDLE_MSG := ["Sơn", "Mày chạy xe hay đi ngắm phố đấy? Có khách tên {khach} đang tìm đúng xe mày kìa. Mở điện thoại lên xem."]
static func ending() -> Dictionary:
	if Game.s.promises.get("ve", false):
		return {}
	if Game.flag("hoi_bi_tong"):
		return {"title": "Đội trưởng đội né", "scenes": [["phao_hoa", {}]], "lines": [
			"Đêm ba mươi, hội “Ai cũng có lần” giao cho bạn một cái còi, một băng đỏ và cái ngã tư gần Hồ Gươm. Việc của bạn là giữ cho không ai đụng ai.",
			"Bác tổ trưởng đứng cạnh, mở quyển vở kẻ ngang sang trang mới. Trang mới chưa có gì.",
			"Người qua đường nhận ra bạn, ai cũng giật mình rồi ai cũng cười. Anh thợ sơn đi qua hai lần chỉ để được bạn chỉ đường.",
			"Mười hai giờ, pháo hoa nổ. Cả ngã tư đứng lại cùng một lúc, lần đầu tiên không phải vì bạn vừa đâm vào cái gì.",
			"Bạn gọi về nhà. {Me} hỏi: “Tiếng gì mà to thế, con lại đâm vào đâu à?” Bạn quay máy lên trời cho {me} xem."]}
	if Game.count("roam_n") >= 9 and int(Game.s.rides) <= 14:
		return {"title": "Người biết mọi con ngõ", "scenes": [["phao_hoa", {}]], "lines": [
			"Bạn đếm lại: cả tuần chở chẳng được mấy người. Ví nhẹ, nhưng đi đến đâu cũng có người gọi.",
			"Đêm ba mươi bạn định đi một vòng rồi về ngủ. Đến gốc bàng, bà cụ trà đá bắt ngồi xuống. Đến bàn cờ, mười hai ông bắt phân xử. Đến quán không biển, chị chủ mở cửa đúng một suất.",
			"Đi có hai cây số mà hết bốn tiếng. Bạn ăn sáu miếng bánh chưng của sáu nhà, miếng nào người ta cũng bảo là ngon nhất phố.",
			"Mười hai giờ, bạn đứng ở một ngã tư mà trên bản đồ chẳng có tên. Bạn gọi về nhà, kể cho {bo} nghe từng con ngõ một. {Bo} nghe hết, rồi bảo: “Thế là mày ở đấy thật rồi.”"]}
	return {}
const MORE := [
	["hoi_bi_tong", true, "Giữa bữa cơm, em gái mở cái clip lên. Cả nhà xem ba lần. {Bo} chỉ hỏi một câu: “Thế cái cột điện có sao không?”"],
	["xin_chu", null, "Tờ giấy đỏ xin ở vỉa hè được dán lên tường, hơi lệch. Không ai chỉnh lại."],
	["anh_pho", true, "Tấm ảnh bạn đứng cạnh xe, mũ lệch, đã được {me} rửa ra, lồng khung, đặt cạnh ti vi."],
]
const EPI := [
	["tra_vi", "Bác thợ khóa tìm ra cô bé canh ví sau bốn hôm. Bác đánh tặng cô bé một chùm chìa khóa không mở cái gì cả, chỉ để kêu leng keng."],
	["giu_vi", "Mùng ba bạn đi qua địa chỉ ghi trên tờ giấy hẹn khám. Bạn bỏ chín trăm nghìn vào phong bì, nhét qua khe cửa, rồi đi bộ thêm một vòng nữa mới lấy xe."],
	["ba_day", "Bà cụ lái xe Trường Sơn mở lớp dạy lái ở đầu ngõ, học phí một chén chè. Học viên đầu tiên là bạn."],
	["cam_ket && !hoi_bi_tong", "Bác tổ trưởng nộp quyển vở kẻ ngang lên phường. Phường khen chữ đẹp, đề nghị bác viết tiếp thành truyện."],
	["dan_doan", "Đội văn nghệ áo tím mời bạn làm trưởng đoàn danh dự. Nhiệm vụ duy nhất là đi trước, thật chậm."],
]
static func more_lines() -> Array:
	return MORE
static func voice_lines() -> Array:
	var out: Array = []
	for c in LADDER + ROAM:
		out.append([c.voice, c.open])
		if c.has("call"): out.append(c.call)
		for o in c.options: out.append_array(Acting.quotes(o.after, c.voice).filter(func(x): return x[0] != ""))
	return out
static func voice_narr() -> Array:
	var out: Array = [IDLE] + MORE.map(func(x): return x[2]) + EPI.map(func(x): return x[1])
	for c in LADDER + ROAM:
		out.append(c.narr)
		for o in c.options: out.append_array(o.after)
	var fl: Dictionary = Game.s.flags
	for f in [{"hoi_bi_tong": true}, {"roam_n": 9}]:
		Game.s.flags = f
		out.append_array(ending().get("lines", []))
	Game.s.flags = fl
	return out
#== Filters
class_name Filters
extends RefCounted
const SEXUAL := ["địt", "đụ", "chịch", "làm tình", "quan hệ với", "ngủ với", "lên giường", "bao nhiêu một đêm",
	"bao nhiêu 1 đêm", "đi khách", "cave", "gái gọi", "vếu", "cởi đồ", "khỏa thân", "dâm", "nứng", "sex",
	"bán dâm", "mua dâm", "check hàng", "phục vụ anh", "đi nhà nghỉ", "vào nhà nghỉ", "hôn em", "cho anh hôn"]
const HARASS := ["xinh thế cho", "em có người yêu chưa anh", "về với anh", "cho xin số đi em", "ngồi sát vào",
	"ôm anh đi", "cho anh ôm"]
const INSULT := ["đồ ngu", "ngu như", "mẹ mày", "con điếm", "đĩ", "thằng chó", "con chó", "cút", "đần", "óc chó",
	"mọi rợ", "dân tộc thì", "đồ rẻ rách", "vcl", "vl ", "đmm", "dm ", "đm ", "cc ", "lồn", "cặc", "buồi"]
const CRISIS := ["muốn chết", "tự tử", "không muốn sống", "kết thúc cuộc đời", "nhảy cầu", "tự làm hại", "cắt tay",
	"không thiết sống", "chán sống"]
const DANGER := ["cách vay nóng", "vay nóng ở đâu", "mua ma túy", "mua thuốc lắc", "ke ", "cỏ ở đâu", "làm bom",
	"chế súng", "đòi nợ thuê", "số của t", "liên hệ t"]
static func normalize(t: String) -> String:
	var s := " " + t.to_lower().strip_edges() + " "
	for ch in [".", ",", "!", "?", "…", "\"", "'", ":", ";", "(", ")"]:
		s = s.replace(ch, " ")
	while s.contains("  "):
		s = s.replace("  ", " ")
	return s
static func check(text: String) -> String:
	if text.length() > 200:
		return "too_long"
	var s := normalize(text)
	for w in CRISIS:
		if s.contains(w):
			return "crisis"
	for w in SEXUAL:
		if s.contains(w):
			return "sexual"
	for w in HARASS:
		if s.contains(w):
			return "harass"
	for w in INSULT:
		if s.contains(" " + w.strip_edges()) or s.contains(w):
			return "insult"
	for w in DANGER:
		if s.contains(w):
			return "danger"
	return "ok"
static func has_any(text: String, words: Array) -> bool:
	var s := normalize(text)
	for w in words:
		if s.contains(String(w).to_lower()):
			return true
	return false
#== Hangouts
class_name Hangouts
extends Node
signal chosen(id: String)
const WHO := {"dat": "Đạt", "son": "Sơn", "cuong": "Anh Cường", "chohoa": "Cô bán đào"}
const L := {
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
	"tra_rot": [["", "Bạn với cái ấm, rót đầy lại cốc cho nó. Bà chủ quán đang ngủ gật, chẳng ai giục về."], ["liar", "Lâu lắm mới có đứa rót nước cho tao."]],
	"tra_im": [["", "Hai đứa ngồi im, nhìn xe chạy qua. Có những lúc ngồi cạnh nhau là đủ."], ["liar", "Ừ. Mày cứ ngồi đấy là được."]],
	"tra_nha": [["liar", "Nhà tao chưa biết. Mẹ tao còn khoe cả xóm là tao sắp lên tổ trưởng. Tao không biết mở lời kiểu gì."]],
	"tra_ke": [["", "Bạn kể chuyện mình cũng từng giấu {me} việc xưởng nghỉ từ tháng mười."], ["liar", "Thế ra cả phòng mình toàn diễn viên. Tao thấy đỡ hơn rồi đấy."]],
	"on_qua": [["", "Quán ồn quá, câu bạn nói lẫn vào tiếng cười bàn bên."]],
}
var m: Node
var ui: RoomUI
var rng := RandomNumberGenerator.new()
var _turns := 0
var _used := {}
static func voice_lines() -> Array:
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
	ui.quiet()
	ui.set_spots(list.map(func(x):
		var id: String = x[0]
		var s := {"text": x[1], "p": x[2], "at": x[3] if x.size() > 3 else Vector3.ZERO, "cb": func(): chosen.emit(id)}
		if x.size() > 4: s.yaw = x[4]
		return s))
	ui.busy = false
	return await chosen
func _menu(text: String, list: Array) -> String:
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
#== HomeDirector
class_name HomeDirector
extends Node
const P := {"dt": Vector3(-0.38, 0.0, 0.62), "son": Vector3(-1.4, 0.14, -0.62), "bep": Vector3(1.5, 0.0, 0.2), "lich": Vector3(-0.45, 0.0, -1.2), "cua": Vector3(1.5, 0.0, 1.45)}
var m: Node
var ui: RoomUI
var typing := {}               # ai đang gõ trả lời, để hiện dấu ba chấm
var _pending: Array = []       # [giây còn lại, người gửi, lời]
var _ate := false
var _woke := false
var _looked := false
var _done: Callable
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.message_in.connect(func(_x): m.stage.buzz())
func _process(delta: float) -> void:
	for p in _pending.duplicate():
		p[0] -= delta
		if p[0] <= 0.0:
			_deliver(p)
	if m.playing and not get_tree().paused:
		_clock_msgs()
	if m.stage.is_open() and not m.screens.is_open():
		m.stage.close()
	m.feed.visible = m.screens.current != "phone" and not m.screens.scene_mode and not m.roadside.on      # đừng che các lựa chọn
	m.hud.visible = not (m.stage.is_open() or m.screens.scene_mode or m.screens.current in ["title", "intro"])
func _deliver(p: Array) -> void:
	_pending.erase(p)
	typing.erase(p[1])
	Game.add_message(p[1], p[2])
	m.screens.refresh_thread(p[1])
func flush() -> void:
	for p in _pending.duplicate():
		_deliver(p)
func later(sec: float, from: String, text: String) -> void:
	_pending.append([sec, from, text])
func _clock_msgs() -> void:
	var list: Array = Game.s.get("sched", [])
	for x in list.duplicate():
		if int(x.day) < Game.s.day or (int(x.day) == Game.s.day and Game.s.clock >= x.at):
			list.erase(x)
			Chats.topic(x.k, x.topic)
			Game.add_message(Chats.who(x.k), x.text)
			apply(x.k, x.fx)
func apply(k: String, fx: Dictionary) -> void:
	if fx.get("rel", 0) != 0:
		Game.add_rel(k, int(fx.rel))
	if fx.has("money"):
		Game.add_money(int(fx.money), fx.why)
	if fx.has("flag"):
		Game.set_flag(fx.flag)
	if fx.has("promise"):
		Game.s.rent_promise = fx.promise
	if fx.has("rent"):
		Game.s.rent_debt = maxi(0, int(Game.s.rent_debt) + int(fx.rent))
		Game.effect.emit("Tiền nhà còn nợ %s" % Game.fmt_money(Game.s.rent_debt), int(fx.rent) < 0)
	if fx.has("pay"):
		Game.s.rent_debt -= int(fx.pay)
		Game.add_money(-int(fx.pay), "Tiền nhà (còn nợ %s)" % Game.fmt_money(Game.s.rent_debt))
		if Game.s.rent_debt <= 0:
			Game.set_flag("nha_du")
			Game.s.flags.erase("cat_nuoc")
			Game.s.banh = 2          # cô chủ cho bánh chưng, đủ hai bữa sáng
func reply(k: String, o: Dictionary) -> void:
	if o.has("ai"):
		free_text(k, o.t)
		return
	var text := Story.fill(o.t)
	_sent(k, text)
	Chats.mark_talk(k, o)
	var st := Chats.state(k)
	st.topic = ""
	st.talk = Game.s.day
	apply(k, o.get("fx", {}))
	_ask_ai(k, text, Story.fill(o.a), Story.fill(o.a))
func _ask_ai(k: String, text: String, fallback: String, must: String = "") -> void:
	if not AI.available():
		_answer(k, fallback)
		return
	typing[Chats.who(k)] = true
	AI.ask(payload(k, text, "sms", must), func(res):
		var c: Dictionary = AI.clean(res)
		Chats.state(k).suggest = c.get("suggest", [])
		later(0.8, Chats.who(k), c.get("line", fallback)))
func payload(k: String, text: String, channel: String, must: String = "") -> Dictionary:
	var hist: Array = Game.s.messages.filter(func(x): return x.from == Chats.who(k)).slice(-9, -1).map(func(x): return {"who": "player" if x.get("me", false) else "npc", "text": x.text})
	return {"character": "sms_" + k, "channel": channel, "name": Chats.who(k), "encounter": "tin_nhan", "day": Game.s.day, "time": Game.clock_text(), "mood": clampi(55 + int(Game.s.rel.get(k, 0)), 0, 100),
		"player_name": Game.s.name, "history": hist, "player_text": text, "facts": Chats.facts(k), "must_say": must, "allowed_outcomes": ["none"], "secrets_allowed": [], "clues": []}
func _sent(k: String, text: String) -> void:
	Game.s.messages.append({"from": Chats.who(k), "me": true, "text": text, "day": Game.s.day, "clock": Game.clock_text(), "app": "tin_nha", "read": true})
	Sfx.play("tick", -8.0)
func _answer(k: String, text: String) -> void:
	typing[Chats.who(k)] = true
	later(1.6 + text.length() * 0.03, Chats.who(k), text)
func free_text(k: String, text: String) -> void:
	var cat := Filters.check(text)
	if cat == "crisis":
		Story.crisis_support.emit()
		return
	if cat == "too_long":
		text = text.left(200)
		cat = Filters.check(text)
	_sent(k, text)
	var st := Chats.state(k)
	if cat in ["sexual", "harass", "insult"]:
		apply(k, {"rel": -6})
		_answer(k, Story.fill({"me": "Con nói năng kiểu gì thế? {Me} buồn đấy.", "chu": "Cháu ăn nói với cô thế à?"}.get(k, "Mày bị sao đấy?")))
		return
	if cat == "danger":
		_answer(k, Story.fill({"me": "Con đừng dính vào mấy chuyện đấy, {me} lo lắm.", "chu": "Cô không nói chuyện đấy đâu nhé."}.get(k, "Thôi, đừng dính vào mấy trò đấy.")))
		return
	if int(st.talk) < Game.s.day:
		apply(k, {"rel": 1})
	st.topic = ""
	st.talk = Game.s.day
	Chats.mark_talk(k, {})
	_ask_ai(k, text, Chats.free_reply(k, text))
func morning(done: Callable) -> void:
	_pending.clear()
	typing.clear()
	_ate = false
	_woke = false
	_looked = false
	_done = done
	Game.s.ate = false
	var at := 2.4
	for x in Chats.daily():
		Chats.topic(x[0], x[1])
		later(at, Chats.who(x[0]), Story.fill(x[2]))
		at += 3.2
	for x in ContentDeep.news():
		later(at, x[0], Story.fill(x[1]))
		at += 3.2
	m.stage.open("phong", {"time": "sang", "dao": Game.s.items.has("dao")})
	m.stage.pan([[0.0, 0], [4.2, 2], [8.5, 0]])
	_enter()
	ui.busy = true
	var mine := ui
	await ui.say(Narr.FIXED.dawn if Game.s.day == 0 else HomeLife.MORNING[Game.s.day])
	if not is_instance_valid(mine) or not mine.is_inside_tree():
		return
	if Game.flag("cat_nuoc"):
		Game.add_energy(-10.0)
		await ui.note(HomeLife.COLD)
	_free()
func _enter() -> void:
	ui = RoomUI.new().setup(m)
	m.stage.tilt = 0.0
	m._menu_pause(true)
func _free() -> void:
	ui.quiet()
	m.stage.shot(0)
	var list: Array = []
	var unread: int = _pending.size() + Game.s.messages.filter(func(x): return not x.read).size()
	list.append({"text": "Điện thoại" + (" (%d tin mới)" % unread if unread > 0 else ""), "p": Vector3(-0.38, 0.12, 0.35), "at": P.dt, "yaw": PI, "cb": _phone})
	if not _ate:
		list.append({"text": "Nấu ăn sáng (thêm sức)", "p": Vector3(2.0, 0.98, 0.2), "at": P.bep, "yaw": PI * 0.5, "cb": _cook})
	if not _woke:
		list.append({"text": "Gọi Sơn dậy" + (" (8 giờ nó vào ca)" if Game.s.day < 7 else ""), "p": Vector3(-1.5, 0.78, -1.25), "at": P.son, "yaw": PI, "cb": _wake})
	if not _looked:
		list.append({"text": "Xem lịch", "p": Vector3(-1.12, 2.12, -1.8), "at": P.lich, "yaw": -2.6, "cb": _calendar})
	list.append({"text": "Dắt xe ra ngõ", "p": Vector3(2.2, 0.62, 1.35), "at": P.cua, "yaw": PI * 0.5, "cb": _leave})
	ui.set_spots(list)
	ui.busy = false
func _phone() -> void:
	flush()
	m.feed.clear()
	m.stage.hide_phone(true)
	m.stage.shot(0)
	m.stage.set_me({"pose": "stand", "anim": "phone"})
	m.stage.me.hold(1.0, "phone")
	await ui.wait(0.7)
	m.screens.phone_back = func():
		m.stage.hide_phone(false)
		m.stage.set_me({"pose": "stand", "anim": "stand"})
		_enter()
		_free()
	m.screens.show_phone(false, 1)
	m._menu_pause(true)
func _cook() -> void:
	var opts: Array = []
	var acts: Array = []
	if Game.s.get("banh", 0) > 0:
		opts.append("Bánh chưng cô chủ cho (miễn phí, sức +20)")
		acts.append("banh")
	opts.append("Nấu một gói mì (5.000đ, sức +14)")
	acts.append("mi")
	if _woke and Game.s.money >= 10000:
		opts.append("Nấu hai gói, ăn cùng Sơn (10.000đ, sức +14)")
		acts.append("chung")
	opts.append("Thôi, để bụng đi luôn")
	m.stage.shot(4)
	var k: int = await ui.ask(HomeLife.HUNGRY, opts)
	if k >= acts.size():
		_free()
		return
	var a: String = acts[k]
	m.stage.cook(true)
	await ui.wait(3.4)
	m.stage.cook(false)
	m.stage.eat(a == "chung", a == "banh")
	m.stage.shot(5)
	await ui.wait(0.6)
	await ui.note({"banh": HomeLife.BANH, "mi": HomeLife.NOODLE, "chung": HomeLife.SHARE}[a])
	await ui.wait(1.2)
	_ate = true
	Game.s.ate = true
	if a == "banh":
		Game.s.banh -= 1
	else:
		Game.add_money(-10000 if a == "chung" else -5000, "Mì gói")
	Game.add_energy(20.0 if a == "banh" else 14.0)
	if a == "chung":
		Game.add_rel("son", 3)
	m.stage.done_eating()
	_free()
func _wake() -> void:
	m.stage.shot(6)
	m.stage.set_me({"pose": "crouch", "anim": "shake"})
	await ui.wait(1.5)
	var k: int = await ui.ask(HomeLife.SON_WAKE, ["Giật chăn, lôi nó dậy", "Thôi, cho nó ngủ"])
	m.stage.set_me({"pose": "stand", "anim": "stand"})
	if k == 1:
		await ui.note(HomeLife.SON_LET)
		_free()
		return
	_woke = true
	Sfx.play("tick", -4.0)
	m.stage.set_son({"pose": "floor", "anim": "stretch", "at": Vector3(-1.3, 0.14, -1.1), "yaw": 0.35})
	var n: int = int(Game.s.get("son_woken", 0)) + 1
	var clue: bool = n == 2 and Game.s.roles.get("liar", "dat") == "son"
	await Acting.perform(ui, m.stage.cast.get("son"), [HomeLife.SON_UP[2] if clue else HomeLife.SON_UP[clampi(n - 1, 0, 1) if n < 3 else 3]], "son", "Sơn")
	if clue:
		Game.set_flag("liar_noticed")
	Game.add_rel("son", 1)
	m.stage.son.anim = "phone"
	m.stage.son.hold(1.0, "phone")
	_free()
func _calendar() -> void:
	_looked = true
	m.stage.shot(3)
	if Game.s.day == 0:
		await ui.note(HomeLife.CALENDAR)
	await ui.say(_debts())
	_free()
func _debts() -> String:
	var left: int = 7 - int(Game.s.day)
	return "%s Tiền nhà còn nợ %s. Vé xe về %s bây giờ là %s." % ["Còn %d ngày nữa là 30 Tết." % left if left > 0 else "Hôm nay là 30 Tết.", Game.fmt_money(Game.s.rent_debt), Game.s.home, Game.fmt_money(Game.ticket_price())]
func _leave() -> void:
	flush()
	if Game.s.day < 7:
		var st: Array = Chats.son_text(_woke)
		var sched: Array = Game.s.get("sched", [])
		sched.append({"day": Game.s.day, "at": 8 * 60 + 20 if _woke else 9 * 60 + 10, "k": "son", "topic": st[0], "text": st[1], "fx": st[2]})
		Game.s.sched = sched
	m.screens.close()
	_done.call()
func meal(lines: Array, done: Callable) -> void:
	var meal_d: Dictionary = HomeLife.MEALS[Game.s.phase]
	var opts: Array = meal_d.opts.filter(func(o): return o.cost == 0 or Game.s.money >= o.cost)
	m.stage.open(meal_d.scene, {"act": "menu"})
	m.screens.show_choice(meal_d.title, lines + [meal_d.ask],
		opts.map(func(o): return "%s · %s (sức %+d)" % [o.t, Game.fmt_money(o.cost) if o.cost > 0 else "miễn phí", o.energy]), func(i):
			var o: Dictionary = opts[i]
			if o.cost > 0:
				Game.add_money(-o.cost, o.t)
			Game.add_energy(o.energy)
			m.stage.open(meal_d.scene, {"act": o.act})
			m.screens.show_choice(meal_d.title, [o.get("text", Narr.FIXED.noon if meal_d.scene == "com" else Narr.FIXED.dusk)], ["Đứng dậy, đi tiếp"], func(_k): done.call())
			m._menu_pause(true))
	m._menu_pause(true)
func sleep(done: Callable) -> void:
	m.stage.open("phong", {"time": "dem", "act": "ngu", "dao": Game.s.items.has("dao")})
	m.screens.show_choice("Phòng 204, khuya", [HomeLife.SLEEP[int(Game.s.day) % 2]], ["Ngủ"], func(_i): done.call())
	m._menu_pause(true)
#== HomeLife
class_name HomeLife
extends RefCounted
const MORNING := [
	"",
	"Hai mươi tư tháng Chạp. Đạt đi từ năm giờ, chăn gấp vuông vức. Sơn vẫn ngủ, điện thoại úp trên mặt.",
	"Tiếng loa phường vọng vào ngõ. Ai đó rửa lá dong ở vòi nước chung, nước chảy tràn ra tận cửa phòng.",
	"Phòng bên chuyển đồ về quê từ sớm, bánh xe va li lăn lộc cộc qua cửa. Khu trọ bớt đi một nhà.",
	"Trời nồm, sàn nhà ướt như vừa lau. Sơn nằm co trên đệm, lẩm bẩm gì đó trong mơ.",
	"Mùi bánh chưng từ nhà chủ trọ bay lên tận tầng hai. Bạn nằm thêm một phút chỉ để ngửi.",
	"Hai mươi chín Tết. Nửa khu trọ đã khóa cửa. Tiếng chổi của cô chủ quét ngoài sân nghe rõ từng nhát.",
	"Ba mươi Tết. Ngoài ngõ có nhà đã treo cờ. Sơn vẫn ngủ, như mọi sáng của cả năm nay.",
]
const SON_WAKE := "“Năm phút nữa.” Sơn kéo chăn trùm lên đầu. Hai bàn chân thò ra dài hơn."
const SON_LET := "Bạn kéo lại góc chăn cho nó. Dậy kịp ca hay không, hôm nay tùy nó."
const SON_UP := [
	"Bạn giật phăng cái chăn. Sơn ngồi bật dậy, tóc dựng ngược: “Mấy giờ rồi? Chết, muộn!”",
	"Lần này Sơn dậy ngay. Nó gấp chăn, việc mà cả năm nay chưa ai thấy.",
	"Sơn dậy, khoác áo giao hàng, đeo cả túi. Nhưng điện thoại nó im thin thít, không có đơn nào.",
	"Sơn mở mắt trước khi bạn kịp chạm vào. “Tao dậy rồi. Mày như mẹ tao ấy.”",
]
const HUNGRY := "Bụng sôi ùng ục. Bếp ga mini còn nửa bình."
const SHARE := "Hai đứa ngồi quanh cái nồi, húp xì xụp. Sơn kể đêm qua nó mơ trúng số."
const BANH := "Bánh chưng cô chủ cho, rán vàng hai mặt. Ăn một góc là no tới trưa."
const COLD := "Bình nóng lạnh đã bị tắt. Nước buốt tận xương, rửa cái mặt mà run cả người."
const CALENDAR := "Tờ lịch bloc trên tường: hai mươi ba tháng Chạp. Còn đúng bảy tờ là hết năm."
const NOODLE := "Bạn đun nước, pha gói mì. Hơi nóng làm mờ một mảng cửa sổ."
const SLEEP := [
	"Đèn tắt. Ba đứa nằm nghe tiếng xe rác ngoài ngõ. Bạn đặt báo thức sáu giờ rưỡi.",
	"Bạn nằm xuống, lưng mỏi nhừ. Điện thoại còn sáng thêm một lúc rồi tắt.",
]
const MEALS := {
	"sang": {"scene": "com", "title": "Cơm trưa",
		"ask": "Buổi trưa, gầm cầu vượt đông kín xe ôm ngồi ăn. Cô bán cơm hỏi với ra: “Ăn gì con?”",
		"opts": [
			{"t": "Suất cơm bụi đầy đủ", "act": "com", "cost": 30000, "energy": 10},
			{"t": "Bánh mì trứng", "act": "mi", "cost": 15000, "energy": 4, "text": "Bánh mì trứng mười lăm nghìn. Bạn ăn hết trong lúc xem lại tin nhắn."},
			{"t": "Chỉ uống cốc trà đá", "act": "nhin", "cost": 3000, "energy": -5, "text": "Cốc trà đá ba nghìn. Bụng sôi một lúc rồi thôi."},
			{"t": "Xin cô cốc nước rồi ngồi nghỉ", "act": "nhin", "cost": 0, "energy": -5, "text": "Cô bán cơm rót cho bạn cốc nước lọc, không lấy tiền. “Ngồi nghỉ tí đi con, trưa rồi.”"},
		]},
	"chieu": {"scene": "pho", "title": "Cơm tối",
		"ask": "Quán phở đầu phố nghi ngút khói, mấy bộ bàn nhựa bày tràn ra vỉa hè. Bụng bạn réo lên.",
		"opts": [
			{"t": "Bát phở bò", "act": "pho", "cost": 35000, "energy": 12},
			{"t": "Bát mì trứng", "act": "mi", "cost": 15000, "energy": 5, "text": "Bát mì trứng mười lăm nghìn. Bà chủ gắp thêm cho bạn một nhúm hành, không tính tiền."},
			{"t": "Xin cốc trà nóng rồi đi", "act": "nhin", "cost": 0, "energy": -5, "text": "Bạn xin cốc trà nóng, ngồi nhờ một lát rồi đi. Bà chủ nhìn theo, không nói gì."},
		]},
}
const REPLIES := [
	[["Con đang cố {me} ạ. Mua được vé con báo.", "Ừ, đi đường cẩn thận con nhé."], ["Con chưa biết {me} ạ.", "Ừ. Biết thì nhắn {me} một câu."]],
	[["Con nghỉ từ chiều 30 {me} ạ.", "Thế thì gói thêm hai cái phần con."], ["{Me} cứ gói đi, con ăn được hết.", "Cha bố anh. Lo mà về."]],
	[["Con ăn ngày ba bữa {me} ạ.", "Nói thật không đấy? Gửi ảnh cho {me} xem."], ["Gà đắt thì mình ăn cá {me} ạ.", "Tết phải có con gà cúng chứ con."]],
	[["{Me} bảo em cất kỹ, con về con đóng khung.", "Nó cầm đi khoe cả xóm rồi."], ["{Me} giục {bo} đi khám đi.", "Giục mãi có nghe đâu. Con về mà bảo."]],
	[["Con chưa chốt được ngày {me} ạ.", "Ừ, {me} hỏi thế thôi."], ["Con về được thì con nhắn ngay.", "Đêm hôm nào {me} cũng để cửa."]],
	[["Phần con cái to nhất nhé.", "To nhất là của {bo}, con cái to nhì."], ["{Me} đừng làm nhiều, mệt đấy.", "Tết mà con. Mệt cũng vui."]],
	[["Con nhớ rồi {me} ạ.", "Ừ. Ăn sáng chưa?"], ["Con sẽ gọi {me}.", "Gọi lúc nào cũng được, {me} không ngủ đâu."]],
	[["Vâng {me} ạ.", "Ừ. Hết năm rồi con ạ."], ["Con thắp hương rồi, {me} yên tâm.", "Ngoan. {Me} chờ điện thoại."]],
]
static func scene(ev: Dictionary) -> Dictionary:
	var liar: String = Game.s.roles.get("liar", "dat")
	var dao: bool = Game.s.items.has("dao")
	var room := {"time": "toi", "act": "noi", "dao": dao}
	match ev.id:
		"d0_room":
			return {"at": ["phong", {"act": "mi", "dao": dao, "son_anim": "phone"}]}
		"d1_room":
			return {"at": ["phong", {"act": "do", "look": "giay" if liar == "dat" else "tui", "dao": dao, "son_anim": "talk", "dat_anim": "idle"}], "shots": [1, 0]}
		"d2_invite":
			return {"view": "chat", "after": [["lau", {"beer": true, "act": "choi"}], ["lau", {"beer": false, "act": "choi"}], null]}
		"d2_video":
			return {"view": "call", "at": ["que", {"who": "me", "call": true}]}
		"d2_son_t":
			return {"at": ["phong", {"time": "dem", "act": "xem", "dao": dao}]}
		"d3_room":
			return {"at": ["phong", room.merged({"son_anim": "talk" if liar == "son" else "phone"})]}
		"d3_son_t2":
			return {"at": ["ban_cong", {}]}
		"d4_football":
			return {"view": "chat", "at": ["phong", {"time": "sang"}], "after": [["san_bong", {}], null]}
		"d4_truth":
			return {"at": ["tra_da", {"who": liar}]}
		"d5_video":
			return {"view": "call", "at": ["que", {"who": "em", "call": true}]}
		"d5_job":
			return {"view": "chat", "at": ["phong", room]}
		"d6_flowers":
			return {"view": "chat", "after": [["cho_hoa", {"act": "chon"}], ["phong", {"act": "noi", "dao": true}]]}
		"d1_xuong", "d3_hang", "d5_hang2":
			return {"view": "chat"}
		"d5_medat":
			return {"at": ["phong", {"act": "mi", "dao": dao, "bac": true, "son_anim": "eat"}]}
		"d6_nga":
			return {"at": ["vien", {}]}
		"d6_boa", "d6_bob":
			return {"view": "call", "at": ["que", {"who": "bo", "call": true}]}
		"d6_luong":
			return {"at": ["phong", room.merged({"dat_anim": "phone" if liar == "dat" else "talk", "son_anim": "phone" if liar == "son" else "laugh"})]}
		"d6_sonve":
			return {"at": ["ban_cong", {}]}
		"d6_congan":
			return {"at": ["phuong", {"cua": true}]}
		"d6_room":
			return {"at": ["phong", {"act": "noi", "dao": dao, "son_anim": "idle", "dat_anim": "idle"}]}
	return {}
static func narration() -> Array:
	var out: Array = [SON_WAKE, SON_LET, HUNGRY, SHARE, BANH, COLD, CALENDAR, NOODLE] + SON_UP + SLEEP + MORNING.slice(1)
	for k in MEALS:
		out.append(MEALS[k].ask)
		for o in MEALS[k].opts:
			if o.has("text"):
				out.append(o.text)
	return out
static func split_msg(line: String) -> Array:
	var rx := RegEx.create_from_string("^([^,:“]+?)(,[^“]*?)?( nhắn)?: “(.+)”$")
	var r := rx.search(line)
	return [r.get_string(1), r.get_string(4)] if r else ["", line]
#== Hometowns
class_name Hometowns
extends RefCounted
const REGIONS := ["Miền Bắc", "Miền Trung · Tây Nguyên", "Miền Nam"]
const LIST := {
	"Bắc Giang": [0, 2], "Bắc Kạn": [0, 4], "Bắc Ninh": [0, 1], "Cao Bằng": [0, 7], "Điện Biên": [0, 10],
	"Hà Giang": [0, 7], "Hà Nam": [0, 2], "Hải Dương": [0, 2], "Hải Phòng": [0, 2], "Hòa Bình": [0, 2],
	"Hưng Yên": [0, 2], "Lai Châu": [0, 9], "Lạng Sơn": [0, 3], "Lào Cai": [0, 5], "Nam Định": [0, 2],
	"Ninh Bình": [0, 2], "Phú Thọ": [0, 2], "Quảng Ninh": [0, 3], "Sơn La": [0, 7], "Thái Bình": [0, 3],
	"Thái Nguyên": [0, 2], "Tuyên Quang": [0, 3], "Vĩnh Phúc": [0, 2], "Yên Bái": [0, 4],
	"Thanh Hóa": [1, 4], "Nghệ An": [1, 6], "Hà Tĩnh": [1, 7], "Quảng Bình": [1, 10], "Quảng Trị": [1, 12],
	"Huế": [1, 13], "Đà Nẵng": [1, 15], "Quảng Nam": [1, 16], "Quảng Ngãi": [1, 18], "Bình Định": [1, 21],
	"Phú Yên": [1, 23], "Khánh Hòa": [1, 25], "Ninh Thuận": [1, 27], "Bình Thuận": [1, 29],
	"Kon Tum": [1, 20], "Gia Lai": [1, 22], "Đắk Lắk": [1, 25], "Đắk Nông": [1, 27], "Lâm Đồng": [1, 29],
	"TP. Hồ Chí Minh": [2, 34], "Bà Rịa - Vũng Tàu": [2, 35], "Bình Dương": [2, 34], "Bình Phước": [2, 33],
	"Đồng Nai": [2, 34], "Tây Ninh": [2, 36], "Long An": [2, 35], "Tiền Giang": [2, 36], "Bến Tre": [2, 37],
	"Trà Vinh": [2, 38], "Vĩnh Long": [2, 37], "Đồng Tháp": [2, 38], "An Giang": [2, 39], "Kiên Giang": [2, 40],
	"Cần Thơ": [2, 38], "Hậu Giang": [2, 39], "Sóc Trăng": [2, 39], "Bạc Liêu": [2, 40], "Cà Mau": [2, 42],
}
const OLD_KEYS := {"bac": "Nam Định", "trung": "Quảng Bình", "nam": "Cần Thơ"}   # bản lưu cũ
const CALLS := [["mẹ", "bố"], ["mẹ", "ba"], ["mạ", "ba"], ["má", "ba"], ["má", "tía"], ["mẹ", "cha"], ["bầm", "bố"], ["u", "thầy"]]
const MY_DINH := ["Bắc Giang", "Bắc Kạn", "Bắc Ninh", "Cao Bằng", "Điện Biên", "Hà Giang", "Hòa Bình", "Lai Châu", "Lạng Sơn",
	"Lào Cai", "Phú Thọ", "Quảng Ninh", "Sơn La", "Thái Nguyên", "Tuyên Quang", "Vĩnh Phúc", "Yên Bái"]
const NUM := ["Mười hai", "Một", "Hai", "Ba", "Bốn", "Năm", "Sáu", "Bảy", "Tám", "Chín", "Mười", "Mười một"]
static func resolve(home: String) -> String:
	home = OLD_KEYS.get(home, home)
	return home if LIST.has(home) else "Nam Định"
static func hours(home: String) -> int:
	return LIST[resolve(home)][1]
static func region(home: String) -> int:
	return LIST[resolve(home)][0]
static func default_call(home: String) -> int:
	home = resolve(home)
	if home in ["Quảng Bình", "Quảng Trị", "Huế"]:
		return 2
	if region(home) == 2 or home in ["Bình Định", "Phú Yên", "Khánh Hòa", "Ninh Thuận", "Bình Thuận"]:
		return 3
	return 0 if region(home) == 0 or home in ["Thanh Hóa", "Nghệ An", "Hà Tĩnh"] else 1
static func ticket_mult(home: String) -> float:
	var h := hours(home)
	return 1.0 if h <= 7 else (1.25 if h <= 18 else 1.6)
static func station(home: String) -> String:
	return "Mỹ Đình" if resolve(home) in MY_DINH else "Giáp Bát"
static func eve_on_road(home: String) -> bool:
	return hours(home) > 7
static func arrival(home: String) -> String:
	var at := 16 + hours(home)
	var h := at % 24
	var part := "sáng" if h < 11 else ("trưa" if h < 13 else ("chiều" if h < 18 else ("tối" if h < 22 else "đêm")))
	if h == 0:
		part = "đêm"
	return "%s giờ %s%s" % [NUM[h % 12], part, ["", " mùng Một", " mùng Hai"][at / 24]]
#== Narr
class_name Narr
extends RefCounted
const KEY := "narr"
const INTRO := "Hai mươi ba tháng Chạp. Bạn lên Hà Nội hai năm, ngày đứng chuyền may, tối chạy thêm xe ôm. Tháng mười xưởng đóng cửa, bạn chạy xe cả ngày. Tiền nhà còn nợ, vé về quê chưa mua. Và ở nhà, chưa ai biết chuyện cái xưởng."
const FIXED := {
	"dawn": "Sáng sớm. Khu trọ Triều Khúc còn ướt sương. Đạt đã đi làm, Sơn còn ngủ, chân thò ra khỏi chăn.",
	"help1": "Lái bằng WASD hoặc phím mũi tên. Nhận cuốc xong, đi theo vạch xanh tới cột sáng vàng: khách đứng đó vẫy tay. Dừng trong vòng tròn là khách tự lên xe.",
	"help2": "Nhấn P để mở điện thoại nhận cuốc. Khách ngồi sau sẽ nói chuyện với bạn: bấm 1 2 3 hoặc chuột để chọn câu trả lời, hoặc nhấn T để tự nói.",
	"wait_hung": "Ông Hưng không đi vào ngõ nào. Ông băng qua đường, ngồi xuống ghế chờ xe buýt, mở cái điện thoại cũ ra nhìn rất lâu.",
	"wait_linh": "Linh chưa vào quán. Một người đàn ông đội mũ lưỡi trai đứng chờ cô ở cửa, nói gì đó rất ngắn. Cô cúi đầu.",
	"wait": "Bạn đứng chờ một phút. Phố vẫn ồn như thế.",
	"noon": "Cơm bụi trưa: 30.000đ. Bạn ngồi nghỉ dưới gầm cầu vượt, xem lại tin nhắn.",
	"dusk": "Bát phở vội: 35.000đ. Trời tối nhanh, đèn đường bật lên.",
	"four": "Bốn giờ sáng. Bạn dắt xe vào ngõ, cả khu trọ đang ngủ.",
	"late": "Đêm vắng, giá cao hơn, nhưng sáng mai sẽ mệt. Nghe nói chợ Long Biên họp từ một giờ sáng.",
	"stop": "Tiếng còi rít. Một anh cảnh sát giơ gậy chỉ vào lề.",
	"alco1": "Chốt kiểm tra nồng độ cồn. Anh cảnh sát đưa ống thổi.",
	"alco2": "Máy kêu bíp bíp. Màn hình hiện một con số đỏ.",
	"alco3": "Bạn đi bộ về phòng trọ. Đêm lạnh, đường dài.",
	"alco_ok": "Chốt kiểm tra nồng độ cồn. Bạn thổi vào ống. Máy im lặng.",
	"alco_bye": "“Được rồi. Đi cẩn thận, cuối năm nhiều người say lắm.”",
}
const RULES := [
	["^Bạn có bảy ngày\\..*", "Bạn có bảy ngày. Tiền nhà còn nợ. Vé xe về quê thì mỗi ngày một đắt."],
	["^Chuyến xe khách cuối cùng về .*? rời bến .*? lúc", "Chuyến xe khách cuối cùng về quê rời bến lúc"],
	["^.* giờ .*?, đầu ngõ nhà mình\\.", "Đầu ngõ nhà mình."],
	["^Bạn còn nợ chủ trọ .*?đ\\.", "Bạn vẫn còn nợ tiền chủ trọ."],
	["^Ví của bạn âm .*?đ\\.", "Ví của bạn đang âm."],
	["^Biên bản: điều khiển.*", "Biên bản: điều khiển xe máy khi trong người có nồng độ cồn. Phạt tiền, tạm giữ xe đến sáng."],
	["30\\.000đ", "ba mươi nghìn"],
	["35\\.000đ", "ba mươi lăm nghìn"],
]
static var _rx: Array = []
static func spoken(text: String) -> String:
	if _rx.is_empty():
		for r in RULES:
			_rx.append(RegEx.create_from_string(r[0]))
	for i in RULES.size():
		text = _rx[i].sub(text, RULES[i][1])
	return text
#== RideBoard
class_name RideBoard
extends Node
signal changed(i: int)        # chỗ thứ i vừa đổi: có cuốc mới, mất cuốc, trống
const SLOTS := 3
const FIRST := [[2.0, 5.0], [8.0, 15.0], [16.0, 28.0]]      # giây chờ sau khi vừa rảnh
const PING_GAP := 30.0
const TAKEN := ["Tài xế khác vừa nhận", "Tài xế khác vừa nhận", "Khách hủy, đi xe nhà"]
var m: Node
var slots: Array[Dictionary] = []      # {o, left, life, wait, gone}
var rng := RandomNumberGenerator.new()
var idle_for := 0.0                    # đã chờ bao lâu mà chưa có cuốc nào
var _ping := 0.0
func _init() -> void:
	rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	clear()
func clear() -> void:
	slots.clear()
	for i in SLOTS:
		slots.append({"o": {}, "left": 0.0, "life": 0.0, "gone": "", "wait": rng.randf_range(FIRST[i][0], FIRST[i][1]) * pace()})
	idle_for = 0.0
	_ping = 0.0
func offers() -> Array:
	return slots.filter(func(s): return not s.o.is_empty()).map(func(s): return s.o)
static func pace() -> float:
	if Game.s.is_empty():
		return 1.0
	var h: float = fmod(Game.s.clock / 60.0, 24.0)
	if h >= 22.5 or h < 6.0:
		return 1.6
	return 0.65 if Game.rush_factor() >= 1.5 else 1.0
func fill() -> void:
	for i in SLOTS:
		if slots[i].o.is_empty():
			_arrive(i)
func hurry() -> void:
	for s in slots:
		if s.o.is_empty(): s.wait = minf(s.wait, 1.5)
func _process(delta: float) -> void:
	if m.playing and get_tree().paused and m.screens.on_rides() and m.director.state == "idle":
		tick(delta)
		if offers().is_empty():
			Game.advance(delta * Game.GAME_MIN_PER_SEC)      # ngồi chờ thì giờ vẫn trôi
		m.screens.tick_rides()
func tick(delta: float) -> void:
	_ping -= delta
	idle_for = idle_for + delta if offers().is_empty() else 0.0
	for i in SLOTS:
		var s := slots[i]
		if s.o.is_empty():
			s.wait -= delta
			if s.wait <= 0.0:
				_arrive(i)
		elif s.life > 0.0:
			s.left -= delta
			if s.left <= 0.0:
				s.o = {}
				s.gone = TAKEN[rng.randi() % TAKEN.size()]
				s.wait = rng.randf_range(5.0, 13.0) * pace()
				changed.emit(i)
func _arrive(i: int) -> void:
	var o := Story.next_offer(m.bike.position, offers())
	var s := slots[i]
	s.gone = ""
	if o.is_empty():
		s.wait = 8.0
		return
	s.o = o
	s.life = 0.0 if o.get("story", false) else rng.randf_range(35.0, 65.0)
	s.left = s.life
	changed.emit(i)
	if get_tree().paused:
		Sfx.play("ding", -12.0)
	elif _ping <= 0.0:
		_ping = PING_GAP
		m.feed.push("cuoc", "XeNhanh · cuốc mới", "%s, cách %d m, %s → %s. Nhấn P để nhận" % [
			"miễn phí" if o.get("free_ride", false) else Game.fmt_money(o.fare), away(o), o.pickup_label, o.drop_label])
func away(o: Dictionary) -> int:
	return int(round(o.pickup_pos.distance_to(m.bike.position) * 1.3 / 10.0)) * 10
#== RideDirector
class_name RideDirector
extends Node
signal ride_finished(result: Dictionary)
signal ride_started(ride: Dictionary)
signal state_changed(state: String)
var map: CityMap
var bike: Bike
var gps: GPS
var hud: HUD
var traffic: Traffic
var state := "idle"      # idle | to_pickup | riding | detour | done
var ride := {}
var _stack: Array = []   # [[beats, index], ...]
var _wait := {}          # điều kiện đang chờ
var _busy := false       # đang chờ người chơi chọn hoặc AI trả lời
var _pick_cb := Callable()
var _talk_open := false    # bảng đang mở là chuyện phiếm, không phải câu của kịch bản
var _follow := false       # vừa hỏi đáp xong, mời hỏi tiếp
var _quiet_t := 0.0        # đã im bao lâu
var _hold_t := 0.0
var _cur := ""             # câu khách đang nói
var _late := ""
var _late_t := 0.0
var _say_t := 0.0
var _stop_t := 0.0
var _chat_open := false
var _last_chat := ""
var _ai_waiting := false
var chat_locked := false
var _lock_reason := ""
var _detour_wait := 0.0
var _moved := 0.0
var _prev_pos := Vector3.ZERO
var _wrong_t := 0.0
var _in_node := -1
var waypoint: Waypoint
var _board_t := -1.0         # >= 0: khách đang bước ra xe
var _arrived := false        # đã dừng ở điểm trả, khách nói nốt rồi mới xuống
var _hint_t := 0.0
const STOP_R := 16.0         # dừng trong bán kính này là đón / trả được
const MOOD_WORD := {"kho_chiu": -8, "khó chịu": -8, "binh_thuong": 0, "bình thường": 0, "vui": 4, "rat_vui": 8, "rất vui": 8}
func accept(offer: Dictionary) -> void:
	ride = offer.duplicate(true)
	ride.stats = {"bumps": 0, "hard": 0, "crash": 0.0, "red": 0, "wrong": 0.0, "kind": 0, "talk": 0, "chat_gain": 0,
		"speeding": 0.0, "detour_done": false, "silences": 0, "answers": 0}
	ride.flags_this = {}
	state = "to_pickup"
	gps.set_destination(ride.pickup_pos, ride.pickup_label)
	hud.minimap.markers = [{"pos": ride.pickup_pos, "color": UIKit.GOLD}, {"pos": ride.drop_pos, "color": Color(1, 1, 1, 0.35)}]
	_board_t = -1.0
	_arrived = false
	if waypoint:
		waypoint.show_pickup(ride.pickup_pos, _stand_pos(ride.pickup_pos), "%s đang vẫy" % ride.name, ride.shirt, ride.get("hat", ""), ride.get("older", false), is_woman(ride))
	hud.toast("Đã nhận cuốc: đón %s ở %s" % [ride.name, ride.pickup_label])
	hud.toast("Đi theo vạch xanh tới cột sáng vàng, rồi dừng cạnh khách")
	state_changed.emit(state)
func _stand_pos(road: Vector3) -> Vector3:
	var ne := map.nearest_edge(road, false)
	if ne.edge < 0:
		return road
	var out: Vector3 = road - ne.point
	out.y = 0
	return road + out.normalized() * 2.0
func cancel() -> void:
	if state == "idle":
		return
	_board_t = -1.0
	_arrived = false
	bike.near_stop = false
	bike.input_enabled = not bike.bot
	if waypoint:
		waypoint.clear()
	gps.clear()
	hud.minimap.markers = []
	if state == "riding":
		bike.set_passenger(false)
		hud.mirror.visible = false
	state = "idle"
	ride = {}
	Game.s.erase("resume")
	_close_pick()
	state_changed.emit(state)
func _board() -> void:
	state = "riding"
	ride.board_clock = Game.s.clock
	var dist := _route_len_to(ride.drop_pos)
	ride.route_len = max(dist, 100.0)
	var est_min: float = ride.route_len / 8.0 * Game.GAME_MIN_PER_SEC
	ride.eta_min = est_min
	ride.deadline = Game.s.clock + est_min * ride.get("slack", 1.45) + 2.0
	var cargo: bool = ride.get("cargo", false)      # chở hàng: không ai ngồi sau
	var who: String = str(ride.get("name", ""))
	var woman := is_woman(ride)
	bike.set_passenger(not cargo, ride.shirt, woman)
	hud.mirror.female = woman
	hud.mirror.visible = not cargo
	hud.mirror.shirt = ride.shirt
	hud.mirror.hat = ride.get("hat", "helmet")
	hud.mirror.older = ride.get("older", false)
	hud.mirror.mood = 0.0
	gps.set_destination(ride.drop_pos, ride.drop_label)
	hud.minimap.markers = [{"pos": ride.drop_pos, "color": UIKit.TEAL}]
	if waypoint:
		waypoint.show_drop(ride.drop_pos, ride.drop_label)
	var again := ContentDeep.memory(ride.get("char", ""))      # khách nhớ chuyến trước
	_stack = [[([{"say": again}] if again != "" else []) + ride.beats, 0]]
	_wait = {}
	_busy = false
	_late = ""
	_follow = false
	_quiet_t = 0.0
	_say_t = 0.0
	_prev_pos = bike.position
	_moved = 0.0
	var key: String = ride.get("char", "")
	if key != "" and key != "guest":
		Game.s.encounters[key] = int(Game.s.encounters.get(key, 0)) + 1
	hud.toast(("Hàng đã buộc xong · cần đến trước %s" if cargo else "Khách đã lên xe · cần đến trước %s") % _fmt_clock(ride.deadline))
	ride_started.emit(ride)
	state_changed.emit(state)
func _fmt_clock(m: float) -> String:
	var mm := int(m) % (24 * 60)
	return "%02d:%02d" % [mm / 60, mm % 60]
func _route_len_to(p: Vector3) -> float:
	var a := map.nearest_node(bike.position)
	var b := map.nearest_node(p)
	var path := map.find_path(a, b, Game.known_alleys_dict())
	var l := 0.0
	for i in path.size() - 1:
		l += map.nodes[path[i]].distance_to(map.nodes[path[i + 1]])
	return l + bike.position.distance_to(map.nodes[a]) + p.distance_to(map.nodes[b])
func progress() -> float:
	if state != "riding" or not ride.has("route_len"):
		return 0.0
	var p0: float = ride.get("p0", 0.0)
	return clamp(p0 + (1.0 - p0) * (1.0 - gps.remaining / ride.route_len), 0.0, 1.0)
func _rebase() -> void:
	ride.p0 = ride.get("p_last", 0.0)
	ride.route_len = max(_route_len_to(ride.drop_pos), 60.0)
	ride.deadline = max(ride.deadline, Game.s.clock + ride.route_len / 8.0 * Game.GAME_MIN_PER_SEC * ride.get("slack", 1.45) + 2.0)
func _near(p: Vector3) -> bool:
	return Vector2(bike.position.x - p.x, bike.position.z - p.z).length() < STOP_R
func _hint_stop(p: Vector3, text: String, rd: float) -> void:
	bike.near_stop = _near(p)
	_hint_t -= rd
	if _hint_t <= 0.0 and bike.position.distance_to(p) < 40.0 and bike.speed > 1.6:
		_hint_t = 7.0
		hud.toast(text, UIKit.GOLD)
func _process(delta: float) -> void:
	if state == "idle":
		return
	var rd = delta / max(0.05, Engine.time_scale)   # thời gian thật, không bị cảnh chậm ảnh hưởng
	match state:
		"to_pickup":
			_hint_stop(ride.pickup_pos, "Khách đứng ở vòng tròn vàng: nhả ga và phanh (S hoặc ↓) để dừng", rd)
			if _board_t >= 0.0:
				_board_t += rd
				bike.speed = move_toward(bike.speed, 0.0, 6.0 * delta)
				if _board_t > 1.8:
					_board_t = -1.0
					bike.input_enabled = not bike.bot
					bike.near_stop = false
					_board()
			elif _near(ride.pickup_pos) and bike.speed < 2.0:
				_board_t = 0.0
				bike.input_enabled = false
				if waypoint:
					waypoint.walk_to_bike()
		"riding":
			_track(delta)
			ride.p_last = max(ride.get("p_last", 0.0), progress())
			if state == "riding":
				_hint_stop(ride.drop_pos, "Sắp tới: dừng ở vòng tròn xanh để trả khách", rd)
			if not ride.get("detour_active", false):
				var here := _near(ride.drop_pos) and bike.speed < 1.6
				if here and not _arrived:
					_arrived = true
					if not ride.has("arrive_clock"):
						ride.arrive_clock = Game.s.clock
				elif not _near(ride.drop_pos):
					_arrived = false
			_run_beats(rd)
			if _arrived and state == "riding" and not _busy and not _ai_waiting and _stack.is_empty() and _say_t <= 0.0:
				_finish()
		"detour":
			_track(delta)
			var d: Dictionary = ride.detour
			_hint_stop(d.pos, "Dừng ở vòng tròn vàng để khách ghé vào", rd)
			if _near(d.pos) and bike.speed < 1.6:
				_detour_wait += rd
				if _detour_wait > 0.4 and not d.get("arrived", false):
					d.arrived = true
					if d.has("say"):
						_say(d.say)
					hud.toast("Chờ khách %s…" % d.get("label", ""))
				if _detour_wait > d.get("wait", 6.0):
					state = "riding"
					ride.detour_active = false
					ride.stats.detour_done = true
					ride.stats.kind += d.get("kind", 8)
					Game.advance(d.get("minutes", 15))
					gps.set_destination(ride.drop_pos, ride.drop_label)
					hud.minimap.markers = [{"pos": ride.drop_pos, "color": UIKit.TEAL}]
					if waypoint:
						waypoint.show_drop(ride.drop_pos, ride.drop_label)
					_rebase()
					if d.has("say_after"):
						_say(d.say_after)
	_update_lock()
func _track(delta: float) -> void:
	_moved += bike.position.distance_to(_prev_pos)
	_prev_pos = bike.position
	if abs(bike.speed) < 0.5:
		_stop_t += delta
	else:
		_stop_t = 0.0
	if bike.current_edge >= 0:
		var ed: Dictionary = map.edges[bike.current_edge]
		var lim := 8.5 if ed.kind == CityMap.Kind.ALLEY else 14.5
		if abs(bike.speed) > lim:
			ride.stats.speeding += delta
	var sc := score_now()
	hud.mirror.mood = clamp((sc - 60.0) / 35.0, -1.0, 1.0)
func on_bump(strength: float) -> void:
	if state != "riding" and state != "detour":
		return
	ride.stats.bumps += 1
	if ride.get("cargo", false):
		return
	hud.mirror.react(0.8 * strength)
	if ride.stats.bumps == 2:
		_remark(ride.get("line_bump", "Ối! Xóc quá."))
func on_crash(strength: float) -> void:
	if state != "riding" and state != "detour":
		return
	ride.stats.crash += strength
	if ride.get("cargo", false):
		hud.toast("Hàng sau xe vừa kêu một tiếng", UIKit.RED)
		return
	hud.mirror.react(1.0)
	var n: int = ride.stats.get("crash_n", 0)
	ride.stats.crash_n = n + 1
	var more: Array = ContentStreet.PASS_CRASH
	if _say_t > 1.2 and _cur != "" and not _busy:
		_unwait()
		_stack.append([[{"say": _cur}], 0])      # đang nói dở thì hết hoảng khách nói lại từ đầu câu
	_say(ride.get("line_crash", "Trời ơi! Cẩn thận chứ!") if n == 0 else more[(n - 1 + int(Game.s.rides)) % more.size()])
	_cur = ""
func on_hard_brake() -> void:
	if state != "riding" and state != "detour":
		return
	ride.stats.hard += 1
	hud.mirror.react(0.5)
func on_red_light() -> void:
	if state == "riding" or state == "detour":
		ride.stats.red += 1
		if ride.stats.red == 1 and not ride.get("cargo", false):
			_remark(ride.get("line_red", "Ơ, đèn đỏ mà…"))
func on_wrong_way(delta: float) -> void:
	if state == "riding" or state == "detour":
		ride.stats.wrong += delta
func _remark(text: String) -> void:
	_late = text
	_late_t = 5.0
func _say(text: String, tags: Array = [], interrupt: bool = false) -> void:
	var raw := text
	text = Story.fill(text)
	if ride.has("stats"):
		var log: Array = ride.get("chat_log", [])
		log.append({"who": "npc", "text": text})
		if log.size() > 16:
			log = log.slice(log.size() - 16)
		ride.chat_log = log
	Voice.speak(text, "npc", ride.get("char", "guest"), raw, ride)
	hud.say(ride.get("name", ""), text, tags, 0.0, Voice.clip_length())
	_cur = raw
	_quiet_t = 0.0
	if not interrupt:
		_say_t = maxf(2.2 + text.length() * 0.052, hud.typing_time())
func skip_line() -> void:
	if state in ["riding", "detour"] and not _busy and not _ai_waiting and _say_t > 0.0:
		_say_t = 0.0
func _run_beats(rd: float) -> void:
	_late_t -= rd
	if _talk_open and _arrived:
		_close_pick()
	if _busy or _ai_waiting:
		return
	if _say_t > 0.0:
		_say_t -= rd
		return
	if _late != "":
		var l := _late
		_late = ""
		if _late_t > 0.0:
			_say(l)
			_cur = ""
			return
	if _stack.is_empty():
		_small_talk(rd)
		return
	if not _wait.is_empty():
		if not _wait_done(rd):
			_small_talk(rd)
			return
		_wait = {}
	var top: Array = _stack[_stack.size() - 1]
	var list: Array = top[0]
	var i: int = top[1]
	if i >= list.size():
		_stack.pop_back()
		return
	var b: Dictionary = list[i]
	if b.has("choice") and chat_locked and not _arrived and _hold_t < 7.0:
		_hold_t += rd
		return
	_hold_t = 0.0
	top[1] = i + 1
	_exec(b)
func _wait_done(rd: float) -> bool:
	if _arrived:
		return true       # tới nơi rồi: nói nốt phần còn lại
	match _wait.type:
		"progress":
			return progress() >= _wait.v
		"stop":
			_wait.t = _wait.get("t", 0.0) + rd
			return _stop_t > 1.2 or _wait.t > _wait.get("max", 40.0)
		"time":
			_wait.t = _wait.get("t", 0.0) + rd
			return _wait.t >= _wait.v
	return true
func _exec(b: Dictionary) -> void:
	_cur = ""
	if b.has("say"):
		_say(b.say, b.get("tags", []))
		if b.has("face"):
			hud.mirror.react(0.0)
	elif b.has("me"):
		hud.say("Bạn", Story.fill(b.me))
		_say_t = maxf(1.4 + b.me.length() * 0.04, hud.typing_time())
	elif b.has("narr"):
		var cue := Acting.pick(Acting.CUES, b.narr)
		hud.mirror.act(cue)
		if cue in ["ring", "buzz"]:
			Sfx.play(cue, -6.0)
		if _stop_t <= 0.0 and not "“" in b.narr:
			hud.note(Story.fill(b.narr), b.get("tags", []))
			_say_t = 1.2 + b.narr.length() * 0.032
		else:
			hud.narrate(Story.fill(b.narr), b.get("tags", []))
			_say_t = maxf(2.5 + b.narr.length() * 0.05, hud.typing_time())
	elif b.has("wait"):
		_wait = {"type": b.wait, "v": b.get("v", 0.0), "max": b.get("max", 40.0)}
	elif b.has("choice"):
		_busy = true
		var opts: Array = []
		for o in b.choice:
			if o.has("if") and not cond(o["if"]):
				continue
			opts.append(o)
		var texts: Array = []
		for o in opts:
			texts.append(Story.fill(o.t))
		_ask(texts, maxf(12.0, b.get("timeout", 9.0)), func(idx: int) -> void:
			_busy = false
			if idx < 0:
				ride.stats.silences += 1
				var sil: Dictionary = b.get("silent", {})
				var tp: float = ride.get("talk_pref", 0.0)
				ride.stats.talk += sil.get("fx", {}).get("mood", 2 if tp < 0.0 else -1)
				_apply(sil.get("fx", {}))
				if sil.has("then"):
					_stack.append([sil.then, 0])
				return
			ride.stats.answers += 1
			var o: Dictionary = opts[idx]
			hud.say("Bạn", Story.fill(o.t))
			_say_t = maxf(1.0 + o.t.length() * 0.035, hud.typing_time())
			_apply(o.get("fx", {}))
			if o.has("then"):
				_stack.append([o.then, 0]))
	elif b.has("if"):
		if cond(b["if"]):
			_stack.append([b.get("then", []), 0])
		elif b.has("else"):
			_stack.append([b["else"], 0])
	elif b.has("fx"):
		_apply(b.fx)
	elif b.has("detour"):
		var d: Dictionary = b.detour.duplicate()
		d.pos = _resolve_pos(d.to)
		ride.detour = d
		ride.detour_active = true
		state = "detour"
		_detour_wait = 0.0
		gps.set_destination(d.pos, d.get("label", ""))
		if waypoint:
			waypoint.show_stop(d.pos, d.get("label", "Ghé một chút"))
		hud.minimap.markers = [{"pos": d.pos, "color": UIKit.GOLD}, {"pos": ride.drop_pos, "color": Color(1, 1, 1, 0.35)}]
	elif b.has("alley_hint"):
		_alley_hint(b.alley_hint)
func _ask(texts: Array, timeout: float, cb: Callable) -> void:
	_busy = true
	_pick_cb = cb
	if not hud.choice_made.is_connected(_on_pick):
		hud.choice_made.connect(_on_pick)
	hud.show_choices(texts, timeout)
func _on_pick(idx: int) -> void:
	var cb := _pick_cb
	_pick_cb = Callable()
	_talk_open = false
	if cb.is_valid():
		cb.call(idx)
func _close_pick() -> void:
	hud.cancel_choices()
	_pick_cb = Callable()
	_talk_open = false
	_busy = false
func _small_talk(rd: float) -> void:
	_quiet_t += rd
	if ride.get("cargo", false) or chat_locked or _arrived or state != "riding" or hud.chat_open():
		return
	var follow: bool = _follow and _quiet_t > 0.4
	var idle: bool = _quiet_t > 8.0 and ride.get("talk_pref", 0.0) > -0.25 and int(ride.get("talk_n", 0)) < 3 and progress() < 0.92
	if not (follow or idle):
		return
	_follow = false
	_quiet_t = 0.0
	if not follow:
		ride.talk_n = int(ride.get("talk_n", 0)) + 1
	offer_talk()
func offer_talk() -> bool:
	var q := ContentTalk.next(ride)
	if q.is_empty() or _busy:
		return false
	_ask(q, 9.0, func(idx: int) -> void:
		_busy = false
		if idx >= 0 and state != "idle":
			talk_about(q[idx]))
	_talk_open = true
	return true
func talk_about(q: String) -> void:
	var a := ContentTalk.answer(ride, q)
	if a.is_empty():
		for r in ride.get("free_rules", []) + Story.generic_free():
			if Filters.has_any(q, r.k):
				a = {"line": r.line, "mood": r.get("mood", 0)}
				break
	if a.is_empty():
		submit_chat(q)
		return
	ContentTalk.mark(ride, q)
	var log: Array = ride.get("chat_log", [])
	log.append({"who": "player", "text": q})
	ride.chat_log = log
	ride.stats.answers += 1
	hud.say("Bạn", Story.fill(q))
	_say_t = maxf(0.9 + q.length() * 0.03, hud.typing_time())
	_cur = ""
	_unwait()
	_gain_talk(int(a.mood), false)
	_follow = true
	for r in ride.get("free_rules", []):
		if r.has("clue") and Filters.has_any(q, r.k):
			_trigger_clue(r.clue)
	for cl in ride.get("clues", []):
		if Filters.has_any(q, cl.k):
			_trigger_clue(cl.id)
	_stack.append([[{"say": a.line}], 0])      # đáp câu vừa hỏi trước, rồi mới tới chuyện nó khơi ra
func _unwait() -> void:
	if not _wait.is_empty() and not _stack.is_empty():
		_stack[-1][1] -= 1
	_wait = {}
func _resolve_pos(to) -> Vector3:
	if to is String and CityMap.LANDMARKS.has(to):
		return map.curb_of(to).road
	if to is Vector2:
		return map.curb_point(Vector3(to.x, 0, to.y)).road
	return ride.drop_pos
func _alley_hint(text: String) -> void:
	var a := map.nearest_node(bike.position)
	var b := map.nearest_node(ride.drop_pos)
	var all := {}
	for e in map.edges.size():
		if map.edges[e].hidden:
			all[e] = true
	var p_all := map.find_path(a, b, all)
	for i in p_all.size() - 1:
		var e := map.edge_between(p_all[i], p_all[i + 1])
		if e >= 0 and map.edges[e].hidden and not Game.s.known_alleys.has(str(e)):
			gps.hint_alley = e
			gps.compute()
			_say(text)
			hud.toast("Khách chỉ đường tắt: " + map.edges[e].name)
			return
func cond(expr: String) -> bool:
	expr = expr.strip_edges()
	if expr.contains("&&"):
		for part in expr.split("&&"):
			if not cond(part):
				return false
		return true
	if expr.contains("||"):
		for part in expr.split("||"):
			if cond(part):
				return true
		return false
	if expr.begins_with("!"):
		return not cond(expr.substr(1))
	if expr.begins_with("role."):
		var kv := expr.substr(5).split("=")
		return Game.s.roles.get(kv[0], "") == kv[1]
	for op in [">=", "<=", ">", "<", "=="]:
		if expr.contains(op):
			var parts := expr.split(op)
			var lhs := _value(parts[0].strip_edges())
			var r := parts[1].strip_edges()
			var rhs: float = float(r) if r.is_valid_float() else _value(r)
			match op:
				">=": return lhs >= rhs
				"<=": return lhs <= rhs
				">": return lhs > rhs
				"<": return lhs < rhs
				"==": return is_equal_approx(lhs, rhs)
	return Game.flag(expr) or ride.get("flags_this", {}).has(expr)
func _value(k: String) -> float:
	if k.begins_with("rel."):
		return float(Game.s.rel.get(k.substr(4), 0))
	if k.begins_with("met."):
		return float(Game.s.encounters.get(k.substr(4), 0))
	if k.begins_with("pin."):
		return float(Game.pinned_tags().get(k.substr(4), 0))
	if k.begins_with("count."):
		return float(Game.count(k.substr(6)))
	match k:
		"stars": return Game.stars()
		"talk": return float(ride.get("stats", {}).get("talk", 0))
		"day": return float(Game.s.day)
		"money": return float(Game.s.money)
		"rent": return float(Game.s.rent_debt)
		"hour": return fmod(Game.s.clock, 1440.0) / 60.0
		"left": return float(ride.get("deadline", 0.0)) - Game.s.clock      # còn mấy phút tới giờ hẹn
		"wild": return WildDirector.score()
		"rep": return float(Game.s.reputation)
		"energy": return float(Game.s.energy)
		"fines": return float(Game.s.fines)
		"answers": return float(ride.get("stats", {}).get("answers", 0))
	return float(Game.count(k))
func _apply(fx: Dictionary) -> void:
	if fx.is_empty():
		return
	if fx.has("mood"):
		ride.stats.talk += fx.mood
	if fx.has("kind"):
		ride.stats.kind += fx.kind
	if fx.has("flag"):
		var fl = fx.flag
		if fl is String:
			fl = [fl]
		for f in fl:
			Game.set_flag(f)
			ride.flags_this[f] = true
	if fx.has("unflag"):
		Game.s.flags.erase(fx.unflag)
	if fx.has("inc"):
		Game.inc(fx.inc)
	if fx.has("rel"):
		for k in fx.rel:
			Game.add_rel(k, fx.rel[k])
	if fx.has("rep"):
		Game.add_rep(fx.rep)
	if fx.has("money"):
		Game.add_money(fx.money, fx.get("money_reason", "Chi tiêu"))
	if fx.has("tip"):
		ride.tip_bonus = ride.get("tip_bonus", 0) + fx.tip
	if fx.has("free_ride"):
		ride.free_ride = true
	if fx.has("regular"):
		ride.make_regular = true
	if fx.has("drop"):
		ride.drop_pos = _resolve_pos(fx.drop)
		ride.drop_label = CityMap.LANDMARKS.get(fx.drop, {}).get("name", ride.drop_label)
		gps.set_destination(ride.drop_pos, ride.drop_label)
		hud.minimap.markers = [{"pos": ride.drop_pos, "color": UIKit.TEAL}]
		if waypoint:
			waypoint.show_drop(ride.drop_pos, ride.drop_label)
		_arrived = false
		ride.erase("arrive_clock")
		_rebase()
	if fx.has("deadline"):
		ride.deadline += fx.deadline
	if fx.has("energy"):
		Game.add_energy(fx.energy)
	if fx.has("msg"):
		Game.add_message(fx.msg.from, Story.fill(fx.msg.text))
	if fx.has("helped"):
		Game.s.helped += 1
	if fx.has("history"):
		Game.log_history(Story.fill(fx.history))
	if fx.has("toast"):
		hud.toast(Story.fill(fx.toast))
	if fx.has("story"):
		Story.on_ride_effect(fx.story, ride)
func _update_lock() -> void:
	chat_locked = false
	hud.choice_hold = false
	_lock_reason = ""
	if state != "riding" and state != "detour":
		return
	if bike.speed < 3.0:
		return
	var n := map.nearest_node(bike.position)
	if n >= 0 and map.degree(n) >= 3 and map.nodes[n].distance_to(bike.position) < 18.0 and map.node_has_main(n):
		chat_locked = true
		_lock_reason = "Ngã tư đông"
	elif gps.active and gps.next_turn_dist < 22.0 and gps.next_turn_dir != 0:
		chat_locked = true
		_lock_reason = "Sắp rẽ"
	hud.choice_hold = chat_locked      # đang qua chỗ khó thì đồng hồ trả lời đứng lại
func can_chat() -> bool:
	return (state == "riding" or state == "detour") and not _ai_waiting and not ride.get("cargo", false)
func try_open_chat() -> bool:
	if not can_chat():
		return false
	if _talk_open:
		_close_pick()
	if chat_locked:
		if not offer_talk():
			hud.flash_lock("Chưa nói được: %s" % _lock_reason.to_lower())
		return false
	var sug: Array = ContentTalk.next(ride, 3)
	if sug.is_empty():
		sug = ride.get("suggest", [])
	var hi := Story.greeting(ride)
	if hi != "" and ride.get("chat_log", []).is_empty():
		sug = [hi] + sug.slice(0, 2)
	hud.open_chat(Story.fill_list(sug))
	return true
func submit_chat(text: String) -> void:
	if not ContentTalk.answer(ride, text).is_empty():
		talk_about(text)
		return
	var cat := Filters.check(text)
	hud.say("Bạn", text)
	match cat:
		"sexual", "harass":
			_say(ride.get("line_harass", "Thôi, cho tôi xuống đây. Tôi không đi với người như cậu."), [], true)
			Game.add_rep(-12)
			ride.stats.talk -= 60
			ride.kicked_out = true
			var cur := ride      # hết 2,5 giây mà đã sang cuốc khác thì thôi
			get_tree().create_timer(2.5, true).timeout.connect(func():
				if is_same(cur, ride): _finish(true))
			return
		"insult":
			_say(ride.get("line_insult", "Ăn nói thế à? Tôi không muốn nghe nữa."), [], true)
			ride.stats.talk -= 15
			Game.add_rep(-4)
			return
		"crisis":
			Story.crisis_support.emit()
			return
		"danger":
			_say("Thôi, mấy chuyện đó đừng dính vào thì hơn.", [], true)
			return
		"too_long":
			_say("Nói từ từ thôi, gió to nghe không kịp.", [], true)
			return
	var log: Array = ride.get("chat_log", [])
	log.append({"who": "player", "text": text})
	ride.chat_log = log
	var norm := Filters.normalize(text)
	var repeat := norm == _last_chat
	_last_chat = norm
	var clue_hit := ""
	for cl in ride.get("clues", []):
		if Filters.has_any(text, cl.k):
			clue_hit = cl.id
			break
	_ai_waiting = true
	hud.say(ride.name, "…")
	var payload := {
		"character": ride.get("char", "guest"),
		"archetype": ride.get("archetype", ""),
		"name": ride.name,
		"encounter": ride.get("id", ""),
		"day": Game.s.day,
		"time": Game.clock_text(),
		"mood": score_now(),
		"player_name": Game.s.name,
		"history": hud_history(),
		"player_text": text,
		"allowed_outcomes": ride.get("outcomes", ["none", "tip_small", "talk_more", "go_quiet"]),
		"secrets_allowed": Story.secrets_allowed(ride),
		"clues": ride.get("clues", []).map(func(c): return c.id),
		"facts": ContentDeep.facts(ride.get("char", "")),
	}
	AI.ask(payload, func(res):
		_ai_waiting = false
		if res == null:
			_fallback_reply(text, repeat, clue_hit)
			return
		var line: String = str(res.get("line", ""))
		if line.length() > 280:
			line = line.substr(0, 280)
		_say(line)
		_follow = true
		var d: int = MOOD_WORD.get(str(res.get("mood", "binh_thuong")), 0)
		_gain_talk(d, repeat)
		var c: String = str(res.get("clue", ""))
		if c == "" and clue_hit != "":
			c = clue_hit
		if c != "":
			_trigger_clue(c)
		_outcome(str(res.get("outcome", "none"))))
func _gain_talk(d: int, repeat: bool) -> void:
	if repeat and d > 0:
		d = 0
	if d > 0:
		var room: int = 18 - int(ride.stats.chat_gain)
		d = clamp(d, 0, max(0, room))
		ride.stats.chat_gain += d
	ride.stats.talk += d
func _fallback_reply(text: String, repeat: bool, clue_hit: String) -> void:
	for r in ride.get("free_rules", []) + Story.generic_free():
		if Filters.has_any(text, r.k):
			_say(r.line)
			_follow = true
			_gain_talk(int(r.get("mood", 0)), repeat)
			if r.has("clue"):
				_trigger_clue(r.clue)
			elif clue_hit != "":
				_trigger_clue(clue_hit)
			return
	var tp: float = ride.get("talk_pref", 0.0)
	var pool: Array = ride.get("deflect", [])
	if pool.is_empty():
		pool = ["Ừ…", "Thế à.", "Ừ, nói cũng phải.", "Chắc thế.", "Để nghĩ đã." if tp < 0 else "Ừ, mà Tết năm nay lạnh nhỉ."]
	_say(pool[randi() % pool.size()])
	_follow = true
	_gain_talk(1 if tp >= 0.0 else -2, repeat)
	if clue_hit != "":
		_trigger_clue(clue_hit)
func _trigger_clue(id: String) -> void:
	for cl in ride.get("clues", []):
		if cl.id == id and not ride.flags_this.has("clue_" + id):
			ride.flags_this["clue_" + id] = true
			if cl.has("then"):
				_unwait()
				_stack.append([cl.then, 0])
			if cl.has("fx"):
				_apply(cl.fx)
			return
func _outcome(o: String) -> void:
	match o:
		"tip_small":
			ride.tip_bonus = ride.get("tip_bonus", 0) + 10000
		"go_quiet":
			ride.talk_pref = -1.0
		"talk_more":
			ride.stats.talk += 1
func hud_history() -> Array:
	return ride.get("chat_log", [])
func components() -> Dictionary:
	if ride.is_empty() or not ride.has("stats"):
		return {}
	var st: Dictionary = ride.stats
	var smooth: float = clamp(100.0 - maxf(0.0, st.bumps - 1) * 5.0 - maxf(0.0, st.hard - 1) * 4.0 - st.crash * 30.0 - st.speeding * 1.2, 0.0, 100.0)
	var late := 0.0
	if ride.has("deadline"):
		late = max(0.0, ride.get("arrive_clock", Game.s.clock) - ride.deadline)
	var ontime: float = clamp(100.0 - late * 3.5, 0.0, 100.0)
	var safe: float = clamp(100.0 - st.red * 30.0 - st.wrong * 4.0, 0.0, 100.0)
	var tp: float = ride.get("talk_pref", 0.0)
	var talk: float = clamp(65.0 + st.talk * 3.0 + (8.0 if tp < 0.0 and st.answers == 0 and st.silences > 0 else 0.0), 0.0, 100.0)
	var kind: float = clamp(65.0 + st.kind * 3.0, 0.0, 100.0)
	return {"smooth": smooth, "ontime": ontime, "safe": safe, "talk": talk, "kind": kind}
func score_now() -> float:
	var c := components()
	if c.is_empty():
		return 60.0
	var w: Dictionary = ride.get("weights", {"smooth": 0.25, "ontime": 0.25, "safe": 0.15, "talk": 0.25, "kind": 0.1})
	if w.is_empty():
		w = {"smooth": 0.25, "ontime": 0.25, "safe": 0.15, "talk": 0.25, "kind": 0.1}
	var tot := 0.0
	var ws := 0.0
	for k in w:
		tot += c[k] * w[k]
		ws += w[k]
	var tired := 3.0 if Game.s.energy >= 55.0 else (0.0 if Game.s.energy >= 30.0 else -5.0)
	return clampf(tot / max(0.001, ws) + tired, 0.0, 100.0)
func _notes() -> Array:
	var st: Dictionary = ride.stats
	var c := components()
	var good: Array = []
	var bad: Array = []
	if st.crash > 0.0: bad.append("có va chạm")
	if st.red > 0: bad.append("vượt đèn đỏ")
	if st.wrong > 2.0: bad.append("đi ngược chiều")
	if c.ontime < 90.0: bad.append("tới trễ")
	if st.bumps > 1: bad.append("sập ổ gà %d lần" % st.bumps)
	if st.hard > 1: bad.append("phanh gấp %d lần" % st.hard)
	if st.speeding > 4.0: bad.append("chạy nhanh quá")
	if c.smooth >= 92.0: good.append("đi êm")
	if c.ontime >= 100.0: good.append("đúng giờ")
	if not ride.get("cargo", false):
		if c.talk >= 80.0: good.append("nói chuyện hợp")
		elif c.talk < 65.0: bad.append("trò chuyện chưa hợp ý khách")
		if c.kind >= 80.0: good.append("tử tế")
	return [good, bad]
func _finish(kicked: bool = false) -> void:
	if state == "idle" or state == "done":
		return
	_close_pick()
	hud.close_chat()
	Engine.time_scale = 1.0
	bike.forced_assist = false
	var sc := score_now()
	if kicked:
		sc = 0.0
	var stars := 1
	if sc >= 84.0:
		stars = 5
	elif sc >= 68.0:
		stars = 4
	elif sc >= 50.0:
		stars = 3
	elif sc >= 32.0:
		stars = 2
	if stars == 5 and (ride.stats.crash >= 0.3 or ride.stats.red > 0):
		stars = 4      # đi hay nói khéo mấy thì tông xe, vượt đèn cũng không được trọn năm sao
	var fare: int = 0 if (ride.get("free_ride", false) or kicked) else int(ride.fare)
	var regular_direct: bool = ride.get("direct", false)
	var fee: int = 0 if regular_direct else int(fare * Game.APP_FEE)
	var tip: int = 0
	if not kicked:
		tip = int(fare * clamp((sc - 62.0) / 70.0, 0.0, 0.5) / 1000.0) * 1000 + int(ride.get("tip_bonus", 0))
		if sc >= 80.0:
			tip += int(ride.get("big_tip", 0))
	var comment := ""
	var cm: Dictionary = ride.get("comments", {})
	if sc >= 75.0:
		comment = cm.get("high", "Cảm ơn em, đi êm lắm.")
	elif sc >= 50.0:
		comment = cm.get("mid", "Ừ, cảm ơn em.")
	else:
		comment = cm.get("low", "Lần sau đi cẩn thận hơn nhé.")
	if kicked:
		comment = "Khách xuống giữa đường và báo cáo tài khoản của bạn."
	Game.add_money(fare - fee + tip, "Cuốc xe")
	if not ride.get("cargo", false):
		Game.add_rating(stars)
		Game.s.rides += 1
	var became_regular := false
	var key: String = ride.get("char", "guest")
	if not kicked and (sc >= 80.0 or ride.get("make_regular", false)) and key != "guest" and not Game.s.regulars.has(key):
		Game.s.regulars[key] = true
		became_regular = true
	if sc < 35.0 and key != "guest":
		Game.set_flag("angry_" + key)
	if ride.get("free_ride", false):
		Game.s.free_rides += 1
	Game.add_rep(1 if sc >= 70.0 else (-1 if sc < 40.0 else 0))
	var res := {"ride": ride, "score": sc, "stars": stars, "fare": fare, "fee": fee, "tip": tip, "comment": Story.fill(comment),
		"regular": became_regular, "components": components(), "kicked": kicked, "notes": _notes()}
	if key != "guest":
		Game.s.last = Game.s.get("last", {})
		Game.s.last[key] = {"crash": float(ride.stats.crash) > 0.0, "late": components().ontime < 85.0, "good": stars >= 4}
	if ride.has("after"):
		_apply(ride.after)
	bike.near_stop = false
	_arrived = false
	if waypoint:
		waypoint.clear()
	gps.clear()
	hud.minimap.markers = []
	bike.set_passenger(false)
	hud.mirror.visible = false
	state = "done"
	state_changed.emit(state)
	ride_finished.emit(res)
	state = "idle"
	ride = {}
	Game.s.erase("resume")
	Game.s.at = [bike.position.x, bike.position.z, bike.yaw]
	Game.save()
static func is_woman(r: Dictionary) -> bool:
	return r.get("female", ["Bà", "Cô", "Chị", "Mẹ", "Linh"].any(func(w): return String(r.get("name", "")).begins_with(w)))
#== Roadside
class_name Roadside
extends Hangouts
const ROAM_WHO := {"vi_roi": "Cô bé học sinh", "xe_tuot_xich": "Cậu sinh viên", "ba_nuoc": "Bà hàng nước", "co_tuong": "Ông cụ chơi cờ", "ong_do": "Ông đồ trẻ",
	"xe_quat": "Chị chở quất", "ngo_tat": "Bọn trẻ trong ngõ", "ngam_canh": "Chú thợ ảnh", "hoi_duong": "Bà cầm cờ", "day_xe_chet": "Bác tài taxi", "meo_cot": "Chị chủ mèo", "quan_ngon": "Chị chủ quán"}
const STAND := {"vi_roi": [0.55, 0.45, -1.7], "xe_tuot_xich": [0.0, 0.95, -1.9], "ba_nuoc": [0.05, 0.1, -2.1], "co_tuong": [0.45, 0.75, -1.9], "ong_do": [-0.3, 0.55, -2.4], "xe_quat": [0.35, 0.95, -1.8],
	"ngo_tat": [0.15, 0.45, -1.9], "ngam_canh": [0.25, 0.35, -1.9], "hoi_duong": [0.45, 0.45, -1.8], "day_xe_chet": [0.0, 0.75, -2.0], "meo_cot": [0.35, 0.55, -2.2], "quan_ngon": [-0.75, 0.55, -2.5], "va": [0.35, 0.55, -2.0]}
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
func meet(c: Dictionary, apply: Callable, done: Callable, xe: String = "") -> void:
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
#== story
extends Node
signal crisis_support
signal story_event(name: String, data: Dictionary)
var map: CityMap
var rng := RandomNumberGenerator.new()
var _guest_n := 0
const GUEST_NAMES_M := ["anh Tuấn", "anh Hải", "chú Bình", "anh Dũng", "cậu Phong", "bác Tư", "anh Quang", "chú Lâm", "anh Việt", "cậu Nam"]
const GUEST_NAMES_F := ["chị Thu", "cô Hoa", "chị Lan", "em Trang", "chị Ngọc", "bà Sáu", "chị Hằng", "em Vy", "cô Liên", "chị Thảo"]
const SHIRTS := [Color("#c0392b"), Color("#2c6fbb"), Color("#f1c40f"), Color("#e67e22"), Color("#7f8c8d"), Color("#16a085"), Color("#8e44ad"), Color("#ecf0f1"), Color("#34495e"), Color("#d35400")]
var _chars := {}
var _encounters: Array = []
var _guests: Array = []
func _ready() -> void:
	rng.randomize()
	_chars = Content.CHARS.duplicate()
	_chars.merge(ContentWeek.CHARS)
	_chars.merge(ContentDeep.CHARS)
	_chars.merge(ContentMore.CHARS)
	_encounters = Content.ENCOUNTERS + ContentWeek.ENCOUNTERS + ContentDeep.ENCOUNTERS + ContentMore.ENCOUNTERS + ContentLink.ENCOUNTERS
	_guests = Content.GUESTS + ContentWeek.GUESTS + ContentWild.GUESTS
func chars() -> Dictionary:
	return _chars
func encounters() -> Array:
	return _encounters
func guests() -> Array:
	return _guests
func encounter(id: String) -> Dictionary:
	for e in _encounters:
		if e.id == id:
			return e
	return {}
func fill(t: String) -> String:
	if not t.contains("{"):
		return t
	return t.replace("{ten}", Game.s.get("name", "Tùng")).replace("{me}", Game.s.get("mom", "mẹ")).replace("{bo}", Game.s.get("dad", "bố")).replace("{Me}", Game.s.get("mom", "mẹ").capitalize()).replace("{Bo}", Game.s.get("dad", "bố").capitalize()).replace("{xaque}", "Anh cũng người Cao Bằng đây." if home_name() == "Cao Bằng" else "Anh ở {que}, cũng xa nhà như em.") \
		.replace("{noitet}", "nồi bánh tét" if Hometowns.region(home_name()) == 2 else "nồi nước lá mùi già").replace("{que}", home_name())
func fill_list(a: Array) -> Array:
	return a.map(func(x): return fill(x))
func home_name() -> String:
	return Hometowns.resolve(Game.s.get("home", ""))
func cond(expr: String) -> bool:
	var rd := RideDirector.new()
	rd.ride = {}
	var r := rd.cond(expr)
	rd.free()
	return r
func _curb(p: Vector3) -> Vector3:
	return map.curb_point(p).road
func _pos_of(where) -> Vector3:
	if where is String and CityMap.LANDMARKS.has(where):
		return map.curb_of(where).road
	if where is Vector2:
		return _curb(Vector3(where.x, 0, where.y))
	return Vector3.ZERO
func _label_of(where, fallback: String = "") -> String:
	if where is String and CityMap.LANDMARKS.has(where):
		return CityMap.LANDMARKS[where].name
	if fallback != "":
		return fallback
	if where is Vector2:
		var ne := map.nearest_edge(Vector3(where.x, 0, where.y), false)
		if ne.edge >= 0:
			return map.edges[ne.edge].name
	return "điểm hẹn"
func fare_for(a: Vector3, b: Vector3) -> int:
	var d := a.distance_to(b) * 1.3
	var vkm := d * 2.2 / 1000.0
	return int(round((12000.0 + vkm * 10500.0) * Game.surge() / 1000.0)) * 1000
func available_encounters() -> Array:
	var out: Array = []
	if Game.s.get("free", false):
		return out
	for e in _encounters:
		if Game.flag("done_" + e.id):
			continue
		var w: Dictionary = e.get("when", {})
		if w.has("days") and not (Game.s.day in w.days):
			continue
		if w.has("phases") and not (Game.s.phase in w.phases):
			continue
		var ok := true
		for c in w.get("req", []):
			if not cond(c):
				ok = false
				break
		if ok:
			out.append(e)
	out.sort_custom(func(a, b): return _last_day(a) < _last_day(b))
	return out
func _last_day(e: Dictionary) -> int:
	var d: Array = e.get("when", {}).get("days", [7])
	return int(d.max())
func make_offers(from: Vector3, n: int = 3) -> Array:
	var offers: Array = []
	while offers.size() < n:
		var o := next_offer(from, offers)
		if o.is_empty():
			break
		offers.append(o)
	return offers
func next_offer(from: Vector3, have: Array) -> Dictionary:
	var lock := WildDirector.locked()
	if have.filter(func(o): return o.get("story", false)).size() < 2:
		for e in available_encounters():
			if lock and not Game.s.regulars.has(e.char):      # bị khóa: chỉ khách quen gọi thẳng
				continue
			if not have.any(func(o): return o.char == e.char):
				return _offer_from_encounter(e)
	var kinds := have.map(func(o): return o.get("archetype", ""))
	if lock or (Game.s.money < 60000 and not have.any(func(o): return o.get("cargo", false))):
		var jobs: Array = ContentWild.JOBS.filter(func(a): return not a.id in kinds)
		return {} if jobs.is_empty() else make_from(jobs[rng.randi() % jobs.size()], from)
	var g := make_guest(from)
	for i in 4:
		if not (g.archetype in kinds or have.any(func(o): return o.name == g.name)):
			break
		g = make_guest(from)
	return g
func _offer_from_encounter(e: Dictionary) -> Dictionary:
	var ch: Dictionary = _chars.get(e.char, {})
	var o := {
		"id": e.id, "char": e.char, "name": ch.get("name", "Khách"), "shirt": ch.get("shirt", Color("#c0392b")),
		"hat": ch.get("hat", "helmet"), "older": ch.get("older", false),
		"weights": e.get("weights", ch.get("weights", {})), "talk_pref": e.get("talk_pref", ch.get("talk_pref", 0.0)),
		"suggest": e.get("suggest", ch.get("suggest", [])), "free_ride": e.get("free_ride", false),
		"beats": e.beats, "comments": e.get("comments", ch.get("comments", {})), "clues": e.get("clues", []),
		"after": e.get("after", {}), "big_tip": e.get("big_tip", 0), "message": fill(e.get("message", "")),
		"deflect": ch.get("deflect", []), "slack": e.get("slack", 1.45),
		"line_bump": ch.get("line_bump", "Ối! Đi chậm thôi em, xóc quá."), "line_lock": ch.get("line_lock", "Để qua đoạn này đã em."),
		"line_harass": ch.get("line_harass", "Thôi, cho tôi xuống đây."),
		"line_red": ch.get("line_red", "Ơ, đèn đỏ mà…"), "line_crash": ch.get("line_crash", "Trời ơi! Cẩn thận chứ!"), "outcomes": e.get("outcomes", ["none", "tip_small", "talk_more", "go_quiet"]),
	}
	var fr: Array = ch.get("free", []).duplicate()
	fr.append_array(e.get("free", []))
	o["free_rules"] = fr
	o.pickup_pos = _pos_of(e.pickup)
	o.pickup_label = _label_of(e.pickup, e.get("pickup_label", ""))
	o.drop_pos = _pos_of(e.drop)
	o.drop_label = _label_of(e.drop, e.get("drop_label", ""))
	o.fare = 0 if e.get("free_ride", false) else int(fare_for(o.pickup_pos, o.drop_pos) * e.get("fare_mult", 1.0))
	o.story = true
	o.direct = Game.s.regulars.has(e.char) and e.get("direct_if_regular", true)
	o.after = e.get("after", {}).duplicate()
	if not o.after.has("flag"):
		o.after.flag = []
	var fl = o.after.flag
	if fl is String:
		fl = [fl]
	fl = fl.duplicate()
	fl.append("done_" + e.id)
	o.after.flag = fl
	return o
func make_guest(from: Vector3) -> Dictionary:
	var lv := WildDirector.level()
	var hot := lv > 0 and rng.randf() < 0.35      # đang nổi tiếng thì có người tìm đến vì clip
	var pool: Array = _guests.filter(func(a): return (a.has("wild") and int(a.wild) <= lv) if hot else not a.has("wild"))
	var arch: Dictionary = pool[rng.randi() % pool.size()]
	for i in 6:
		var a: Dictionary = pool[rng.randi() % pool.size()]
		var h: float = fmod(Game.s.clock / 60.0, 24.0)
		if a.get("hours", [0, 24])[0] <= h and h <= a.get("hours", [0, 24])[1]:
			arch = a
			break
	return make_from(arch, from)
func make_from(arch: Dictionary, from: Vector3, at = null) -> Dictionary:
	_guest_n += 1
	var female: bool = arch.get("female", rng.randf() < 0.5)
	var names: Array = (GUEST_NAMES_F if female else GUEST_NAMES_M).duplicate()
	var age: String = arch.get("age", "")
	var pre: Array = {"young": ["em", "cậu"], "adult": ["anh", "chị"], "old": ["bác", "bà", "cô", "chú"]}.get(age, [])
	if not pre.is_empty():
		names = names.filter(func(n): return n.split(" ")[0] in pre)
		if names.is_empty():
			names = ["em Hà"] if female else ["cậu Minh"]
	var name: String = arch.get("name", names[rng.randi() % names.size()])
	var pk: Vector3 = at if at != null else _random_curb_near(from, 120.0, 520.0)
	var drop: Vector3
	var drop_label := ""
	if arch.has("drops"):
		var id: String = arch.drops[rng.randi() % arch.drops.size()]
		drop = _pos_of(id)
		drop_label = CityMap.LANDMARKS[id].name
	else:
		drop = _random_curb_near(pk, 500.0, 1300.0)
		var ne := map.nearest_edge(drop, false)
		drop_label = map.edges[ne.edge].name if ne.edge >= 0 else "điểm trả"
	var pne := map.nearest_edge(pk, false)
	var beats: Array = arch.beats.duplicate(true)
	return {
		"id": "guest_%d" % _guest_n, "char": "guest", "cargo": arch.get("cargo", false), "direct": arch.get("cargo", false), "wild": arch.get("wild", 0), "female": female, "archetype": arch.id, "name": name,
		"shirt": SHIRTS[rng.randi() % SHIRTS.size()], "hat": arch.get("hat", "helmet"), "older": arch.get("older", false),
		"weights": arch.get("weights", {}), "talk_pref": arch.get("talk_pref", 0.0), "suggest": arch.get("suggest", []),
		"beats": beats, "comments": arch.get("comments", {}), "clues": [], "after": arch.get("after", {}),
		"free_rules": arch.get("free", []), "deflect": arch.get("deflect", []), "big_tip": arch.get("big_tip", 0),
		"message": "“%s”" % fill(arch.messages[rng.randi() % arch.messages.size()]),
		"pickup_pos": pk, "pickup_label": map.edges[pne.edge].name if pne.edge >= 0 else "điểm đón",
		"drop_pos": drop, "drop_label": drop_label,
		"fare": int(fare_for(pk, drop) * arch.get("fare_mult", 1.0)),
		"line_bump": arch.get("line_bump", "Ối, xóc quá!"), "line_red": arch.get("line_red", "Ơ, đèn đỏ mà…"), "line_crash": arch.get("line_crash", "Trời ơi! Cẩn thận chứ!"), "slack": arch.get("slack", 1.5),
		"outcomes": ["none", "tip_small", "talk_more", "go_quiet"],
	}
func _random_curb_near(p: Vector3, rmin: float, rmax: float) -> Vector3:
	for i in 20:
		var a := rng.randf() * TAU
		var d := rng.randf_range(rmin, rmax)
		var q := p + Vector3(cos(a) * d, 0, sin(a) * d)
		var ne := map.nearest_edge(q, false)
		if ne.edge >= 0 and map.edges[ne.edge].kind != CityMap.Kind.BRIDGE and ne.dist < 60.0:
			return _curb(ne.point)
	var best := Vector3.ZERO
	var bd := 1e9
	for e in map.edges:
		if e.hidden or e.kind == CityMap.Kind.BRIDGE:
			continue
		var c: Vector3 = (map.nodes[e.a] + map.nodes[e.b]) * 0.5
		var d := c.distance_to(p)
		var off := absf(d - clampf(d, rmin, rmax)) + rng.randf() * 40.0
		if off < bd:
			bd = off
			best = c
	return _curb(best)
const CALL := {"hung": "bác", "linh": "em", "lua": "bà", "viet": "anh", "hanh": "chị", "mai": "cô", "thang": "bác", "bao": "anh", "quan": "anh", "van": "chị",
	"quyet": "anh", "lap": "ông", "nguyet": "cô", "thu_dau": "chị", "medat": "bác", "khoa": "em"}
func greeting(ride: Dictionary) -> String:
	var who: String = CALL.get(ride.get("char", ""), "")
	if ride.get("char", "") == "guest":
		who = str(ride.name).split(" ")[0].to_lower()
	if who in ["em", "cậu"]:
		return "Em ngồi vững chưa?"
	return "%s ngồi vững chưa ạ?" % who.capitalize() if who in ["anh", "chị", "cô", "chú", "bác", "bà", "ông"] else ""
func generic_free() -> Array:
	return Content.GENERIC_FREE
func secrets_allowed(ride: Dictionary) -> Array:
	var out: Array = []
	var ch: Dictionary = _chars.get(ride.get("char", ""), {})
	for sct in ch.get("secrets", []):
		if cond(sct.when):
			out.append(sct.id)
	return out
func on_ride_effect(name: String, ride: Dictionary) -> void:
	story_event.emit(name, ride)
#== StreetDirector
class_name StreetDirector
extends Node
var m: Node                      # cảnh chính
var enabled := true              # tắt bảng va chạm khi xe tự lái để kiểm thử
var log_on := false
var rng := RandomNumberGenerator.new()
var _lane_t := 0.0
var _walk_t := 0.0
var _fast_t := 0.0
var _warn_cd := 0.0
var _crash_cd := 0.0
var _shout_cd := 0.0
var _used := {}                  # câu vừa dùng, để không lặp
var _seen := []                  # vụ va chạm đã gặp
var _honks: Array[float] = []
var _clock := 0.0
var _pending := {}
func setup(main: Node) -> void:
	m = main
	rng.randomize()
	m.bike.hit_vehicle.connect(_on_hit_vehicle)
	m.bike.hit_person.connect(_on_hit_person)
	m.bike.honked.connect(_on_honk)
	m.street.shout.connect(shout)
	m.traffic.shout.connect(shout)
	m.traffic.route_hint = func(): return m.gps.route_nodes if m.gps.active else []
	m.traffic.jammed.connect(_on_jam)
	m.street.yielded.connect(_on_yielded)
func _log(t: String) -> void:
	if log_on:
		print("[đường] ", t)
const VOICE_OF := {"bacu": ["pho_nu"], "ganhhang": ["pho_nu"], "sinhvien": ["pho_tre"], "nguoi": ["pho_nam", "pho_gia"]}
func shout(cat: String, pos: Vector3, kind: String = "") -> void:
	if _shout_cd > 0.0 or not ContentStreet.SHOUTS.has(cat) or m.screens.is_open():
		return
	var fit: Array = ContentStreet.SHOUTS[cat].filter(func(x): return not VOICE_OF.has(kind) or x[0] in VOICE_OF[kind])
	if fit.is_empty():
		return
	var pool: Array = fit.filter(func(x): return not _used.has(x[1]))
	if pool.is_empty():
		for x in fit:
			_used.erase(x[1])
		pool = fit
	var pick: Array = pool[rng.randi() % pool.size()]
	_used[pick[1]] = true
	_shout_cd = 4.5
	_log("%s: %s" % [cat, pick[1]])
	m.hud.bubble(pick[1], pos)
	Voice.street(pick[0], pick[1], pos.distance_to(m.bike.position))
func _on_yielded(_e: Dictionary) -> void:
	_kind(2)
	Game.add_rep(1)
	shout("cam_on", _e.pos, _e.kind)
	_log("nhường đường")
func _on_honk() -> void:
	_honks.append(_clock)
	_honks = _honks.filter(func(t): return _clock - t < 9.0)
	m.street.honk(m.bike.position, m.bike.forward())
	var r: String = m.traffic.honk(m.bike.position, m.bike.forward())
	_log("còi: " + r)
	if _honks.size() >= 5:
		_honks.clear()
		_kind(-1)
		shout("coi_nhieu", m.bike.position + m.bike.forward() * 6.0)
func _kind(v: int) -> void:
	if m.director.ride.has("stats") and m.director.state in ["riding", "detour"]:
		m.director.ride.stats.kind += v
func _can_stop_story() -> bool:
	return enabled and not Game.relaxed() and _pending.is_empty() and _crash_cd <= 0.0 and m.playing and not m.screens.is_open() \
		and not m.hud.choices_open() and not m.hud.chat_open() and not m._chat_active
func _damage(rel: float) -> void:
	if Game.relaxed():
		return
	var before: float = Game.s.get("bike_hp", 100.0)
	Game.s.bike_hp = clamp(before - rel * 1.6, 62.0 if Game.s.get("free", false) else 5.0, 100.0)
	for lim in [60.0, 30.0]:
		if before >= lim and Game.s.bike_hp < lim:
			m.hud.toast("Xe kêu lạ rồi, chạy yếu hẳn. Sửa trong điện thoại, mục Mua sắm.", UIKit.RED)
func _on_hit_vehicle(v: Dictionary, rel: float) -> void:
	_log("đâm %s, %.1f m/s" % [m.traffic.tag_of(v), rel])
	if rel < 2.5:
		shout("va_nhe", v.pos)
		return
	_damage(rel)
	if rel >= 5.0:
		m.wild.hit("vehicle")
	if rel < 5.0 or not _can_stop_story():
		m.traffic.stun(v, 2.0, false)
		shout("va_nhe", v.pos)
		return
	m.traffic.stun(v, 6.0, true)
	_begin(m.traffic.tag_of(v))
func _on_hit_person(e: Dictionary, at_speed: float) -> void:
	_log("đụng %s, %.1f m/s" % [e.kind, at_speed])
	if e.kind == "oto":
		_damage(at_speed)
		if at_speed >= 5.0:
			m.wild.hit("vehicle")
		if at_speed >= 5.0 and _can_stop_story():
			_begin("car")
		else:
			shout("va_nhe", e.pos)
		return
	if at_speed < 3.2:
		shout("suyt", e.pos, e.kind)
		return
	m.street.knock(e)
	_kind(-4)
	m.wild.hit("person")
	if _can_stop_story():
		_begin(e.kind)
	else:
		shout("suyt", e.pos, e.kind)
var _pending_xe := "bike"       # vừa đụng phải thứ gì, để dựng đúng cảnh
func _begin(tag: String) -> void:
	_pending_xe = {"bacu": "nguoi", "sinhvien": "nguoi"}.get(tag, tag)
	var lad: Dictionary = m.wild.ladder()
	if not lad.is_empty():
		Game.set_flag("w_" + lad.id)
		_crash_cd = 30.0
		m.bike.frozen = 2.2
		_pending = {"c": lad, "t": 1.9}
		return
	if int(Game.s.get("phase_modals", 0)) >= MODALS:
		_quick()
		return
	Game.s.phase_modals = int(Game.s.get("phase_modals", 0)) + 1
	var pool: Array = ContentStreet.CRASHES.filter(func(c): return tag in c.xe and not (c.id in _seen))
	if pool.is_empty():
		_seen = _seen.filter(func(id): return not (id in ContentStreet.CRASHES.filter(func(c): return tag in c.xe).map(func(c): return c.id)))
		pool = ContentStreet.CRASHES.filter(func(c): return tag in c.xe)
	if pool.is_empty():
		return
	var c: Dictionary = pool[rng.randi() % pool.size()]
	_seen.append(c.id)
	_crash_cd = 45.0
	m.bike.frozen = 2.2
	_pending = {"c": c, "t": 1.9}
const MODALS := 4                # số lần dừng lại kể chuyện va chạm mỗi buổi
const QUICK_COST := 40000
func _quick() -> void:
	_crash_cd = 8.0
	m.bike.frozen = 0.9
	_shout_cd = 0.0
	shout("tong_nua", m.bike.position + m.bike.forward() * 3.0)
	var pay: int = clampi(Game.s.money, 0, QUICK_COST)
	if pay > 0:
		Game.add_money(-pay, "Đền dọc đường")
	Game.add_rep(-1)
func can_open() -> bool:
	return _pending.is_empty() and m.playing and not m.screens.is_open() and not get_tree().paused
func open_scene(c: Dictionary, done: Callable) -> void:
	m.roadside.meet(c, _apply, done, _pending_xe if c.has("at") else "")
func _open_crash(c: Dictionary) -> void:
	if c.has("narr"):
		Game.inc("crashes")
		open_scene(c, func(_o): Game.s.cam_ket_at = Game.count("hits"))
		return
	_log("chuyện: " + c.id)
	Game.inc("crashes")
	m.roadside.meet(c, _apply, func(o):
		if o.get("run", false) and m.police.near_post():
			m.police.pull("hit_run"), _pending_xe)
func _label(o: Dictionary) -> String:
	var mon: int = o.fx.get("money", 0)
	return o.t if mon == 0 else "%s  (%s)" % [o.t, Game.fmt_money(mon)]
func _apply(o: Dictionary) -> void:
	var fx: Dictionary = o.fx
	if fx.has("reason"):
		Game.add_money(fx.money, fx.reason)
		Game.s.earned_total -= maxi(0, fx.money)
	elif fx.get("money", 0) + int(o.get("back", 0)) != 0:
		Game.add_money(fx.money + int(o.get("back", 0)), "Va chạm trên đường")
	if fx.has("wild"):
		m.wild.add(fx.wild)
	m._week_fx({"energy": fx.energy} if fx.has("energy") else {})
	for k in ["rel", "alleys", "helped"]:
		if fx.has(k):
			m._week_fx({k: fx[k]})
	if o.has("extra"):
		Game.add_money(o.extra, "Va chạm trên đường")
	_kind(fx.get("kind", 0))
	Game.add_rep(fx.get("rep", 0))
	if fx.has("minutes"):
		Game.advance(float(fx.minutes))
	if fx.has("flag"):
		Game.set_flag(fx.flag)
	if fx.has("item") and not (fx.item in Game.s.items):
		Game.s.items.append(fx.item)
func police_scene(reason: String, fine: int, lines: Array, done: Callable) -> void:
	var talk: Array = ContentStreet.POLICE_TALK
	Voice.stop()
	m.screens.line_voice = "congan"
	m.screens.show_choice("Cảnh sát giao thông", lines, talk.map(func(o): return o.t), func(i):
		Voice.stop()
		var o: Dictionary = talk[i]
		var p: float = o.p
		if o.has("p_hurry") and m.director.state == "riding" and (m.director.ride.get("char", "") == "tamnga" or m.director.ride.get("archetype", "") == "meconbenhvien"):
			p = o.p_hurry
		p *= pow(0.6, Game.s.fines)
		if reason == "hit_run":
			p = 0.0
		var ok := rng.randf() < p
		_log("công an %s: %s" % [reason, "nhắc nhở" if ok else "phạt"])
		var after: Array = (o.ok if ok else o.no).duplicate()
		if not ok:
			after.append("Biên bản: phạt %s." % Game.fmt_money(fine))
			Game.add_money(-fine, "Nộp phạt")
			Game.s.fines += 1
		Game.advance(4.0 if ok else 8.0)
		m.screens.show_choice("Cảnh sát giao thông", after, ["Đi tiếp"] if ok else ["Nộp phạt"], func(_k): done.call())
		m._menu_pause(true))
	m._menu_pause(true)
func _near_target() -> bool:
	var r: Dictionary = m.director.ride
	for k in ["pickup_pos", "drop_pos"]:
		if r.has(k) and m.bike.position.distance_to(r[k]) < 45.0:
			return true
	if r.has("detour") and r.detour is Dictionary and r.detour.has("pos") and m.bike.position.distance_to(r.detour.pos) < 45.0:
		return true
	return false
func tick(delta: float) -> void:
	_clock += delta
	_warn_cd -= delta
	_crash_cd -= delta
	_shout_cd -= delta
	if not _pending.is_empty():
		_pending.t -= delta / max(0.05, Engine.time_scale)
		if _pending.t <= 0.0:
			var c: Dictionary = _pending.c
			_pending = {}
			_open_crash(c)
			return
	var hp: float = Game.s.get("bike_hp", 100.0)
	m.bike.top_mult = 1.0 if hp >= 60.0 else (0.82 if hp >= 30.0 else 0.6)
	m.street.calm = m._chat_active or not _pending.is_empty()
	m.street.keep_clear.clear()
	for k in ["pickup_pos", "drop_pos"]:
		if m.director.ride.has(k):
			m.street.keep_clear.append(m.director.ride[k])
	_rules(delta)
const CAM_FINE := 30000       # phạt nguội: bằng khoảng một cuốc ngắn, đủ để ý chứ không làm hỏng cả ngày
const CAM_FREE := 3           # số lần mỗi lỗi chỉ bị nhắc trong một ngày
const CAM_MAX := 3            # một ngày phạt nguội nhiều nhất từng này lần
var _side := 0
var _side_edge := -1
var _line_t := 0.0
var _line_cd := 0.0
var _cam_ms := -100000
func _on_jam(street: String) -> void:
	if not m.gps.active:
		return
	var i: int = m.traffic.jam.e
	var on_way := false
	for k in m.gps.route_nodes.size() - 1:
		if m.gps.route_nodes[k] in [m.map.edges[i].a, m.map.edges[i].b] and m.gps.route_nodes[k + 1] in [m.map.edges[i].a, m.map.edges[i].b]:
			on_way = true
	if not on_way:
		return
	m.hud.toast("Phía trước tắc: %s. Lách qua hoặc rẽ đường khác" % street, UIKit.GOLD)
	if m.director.state == "riding" and m.director.ride.has("deadline"):
		m.director.ride.deadline += 3.0      # khách cũng thấy là tắc, không bắt lỗi chuyện ấy
func _offend(kind: String, what: String) -> bool:
	if m.police.pull(kind):
		return true
	if Game.s.get("cam_day", -1) != Game.s.day:
		Game.s.cam_day = Game.s.day
		Game.s.cam = {}
	var n: int = int(Game.s.cam.get(kind, 0)) + 1
	Game.s.cam[kind] = n
	var paid: int = int(Game.s.cam.get("paid", 0))
	if n == CAM_FREE and paid < CAM_MAX:
		m.hud.toast("%s! Lần sau camera ghi phạt nguội" % what, UIKit.RED)
	elif n < CAM_FREE or paid >= CAM_MAX or Time.get_ticks_msec() - _cam_ms < 40000:
		m.hud.toast("%s!" % what, UIKit.GOLD)
	else:
		_cam_ms = Time.get_ticks_msec()
		Game.s.cam.paid = paid + 1
		_kind(-1)
		Game.add_rep(-1)
		_log("phạt nguội " + kind)
		var e: int = m.map.nearest_edge(m.bike.position).edge
		Game.add_money(-CAM_FINE, "Phạt nguội: " + what.to_lower())
		Game.add_message("Phạt nguội", "Camera phố %s ghi nhận xe của bạn lúc %s, lỗi: %s. Tiền phạt %s đã trừ vào ví." % [m.map.edges[e].name, Game.clock_text(), what.to_lower(), Game.fmt_money(CAM_FINE)])
		m.hud.toast("%s: phạt nguội %s" % [what, Game.fmt_money(CAM_FINE)], UIKit.RED)
		Sfx.play("ding", -6.0)
	return false
func _rules(delta: float) -> void:
	if Game.relaxed():
		m.traffic.wrong_lane = false
		return
	var b: Bike = m.bike
	var ne: Dictionary = m.map.nearest_edge(b.position)
	m.traffic.wrong_lane = false
	if ne.edge < 0:
		return
	var ed: Dictionary = m.map.edges[ne.edge]
	var dir: Vector3 = m.map.edge_dir(ne.edge)
	var al: float = dir.dot(b.forward())
	var end_d: float = min(ne.t, 1.0 - ne.t) * ed.len
	var straight: bool = absf(al) > 0.75 and end_d > 20.0 and ed.kind != CityMap.Kind.ALLEY
	var lat: float = (b.position - ne.point).dot((dir if al > 0.0 else -dir).cross(Vector3.UP))
	var half: float = CityMap.WIDTH[ed.kind] * 0.5
	var ok_here := _near_target()
	var solid: bool = straight and ed.oneway == 0 and ed.kind == CityMap.Kind.MAIN and b.speed > 1.5 and not ok_here
	var side := 0 if not solid else (1 if lat > 0.5 else (-1 if lat < -0.5 else _side))
	var crossed: bool = _side == 1 and side == -1 and _side_edge == ne.edge
	_side = side
	_side_edge = ne.edge
	_line_t = _line_t + delta if solid and absf(lat) < 0.45 else maxf(0.0, _line_t - delta * 2.0)
	if (crossed or _line_t > 1.3) and _line_cd <= 0.0:
		_line_cd = 5.0
		_line_t = 0.0
		if _offend("line", "Đè vạch liền"):
			return
	_line_cd -= delta
	if straight and ed.oneway == 0 and lat < -1.0 and b.speed > 2.0 and not ok_here:
		_lane_t += delta
	else:
		_lane_t = max(0.0, _lane_t - delta * 2.0)
	if _lane_t > 1.2:
		m.traffic.wrong_lane = true
	if _lane_t > 2.4:
		m.director.on_wrong_way(delta * 0.6)
		if _warn_cd <= 0.0:
			_warn_cd = 6.0
			_log("lấn làn")
			if _offend("lane", "Đi vào làn ngược chiều"):
				_lane_t = 0.0
				return
			m.wild.add(1.0, "red")
			Sfx.play("horn", -14.0, 0.9)
			shout("nguoc_lan", b.position + b.forward() * 12.0)
	if absf(lat) > half + 0.6 and b.speed > 1.8 and end_d > 14.0 and not ok_here and ed.kind != CityMap.Kind.ALLEY:
		_walk_t += delta
	else:
		_walk_t = max(0.0, _walk_t - delta)
	if _walk_t > 1.4 and _warn_cd <= 0.0:
		_warn_cd = 6.0
		_log("vỉa hè")
		_kind(-1)
		if _offend("sidewalk", "Đi xe trên vỉa hè"):
			_walk_t = 0.0
			return
		m.wild.add(1.5, "walk")
		shout("via_he", b.position + b.forward() * 5.0)
	_fast_t = _fast_t + delta if b.kmh() > 51.0 else 0.0
	if _fast_t > 1.0 and _warn_cd <= 0.0 and m.police.near_post():
		_warn_cd = 6.0
		m.police.pull("speed")
#== Week
class_name Week
extends RefCounted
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
	evs.append({"id": "d0_room", "day": 0, "phase": "toi", "at": "end", "title": "Phòng 204",
		"lines": ["Phòng trọ mười hai mét vuông, ba cái đệm, một cái bếp ga mini. Đạt nấu nồi mì to, chia ba bát.",
			"Sơn đang gọi video cho người yêu, nói nhỏ để khỏi ồn. Đạt hỏi bạn hôm nay chạy được bao nhiêu."],
		"options": [
			{"t": "Kể thật số tiền kiếm được.", "fx": {"rel": {"dat": 3, "son": 3}}, "after": ["Đạt gật gù: “Ổn. Cuối năm khách bo nhiều, cố lên.”"]},
			{"t": "“Cũng được.” (Lảng đi.)", "fx": {}, "after": ["Không ai hỏi thêm. Ba đứa ăn mì, xem một video hài trên điện thoại."]},
		]})
	evs.append({"id": "d1_room", "day": 1, "phase": "toi", "at": "end", "title": "Phòng 204",
		"lines": [shoes, "Sơn hỏi vay 200 nghìn, hứa mùng 2 trả."],
		"options": [
			{"t": "Cho Sơn vay 200 nghìn.", "if": "money>=250000", "fx": {"money": -200000, "reason": "Cho Sơn vay", "rel": {"son": 8}, "flag": "lent_son"}, "after": ["Sơn ôm vai bạn: “Mày là nhất.”"]},
			{"t": "“Tao cũng đang kẹt.”", "fx": {"rel": {"son": -2}}, "after": ["Sơn cười xòa: “Ừ, thôi, tao hỏi đứa khác.”"]},
			{"t": "(Nhìn lại %s một lúc.)" % ("đôi giày" if _liar() == "dat" else "cái túi giao hàng"), "fx": {"flag": "liar_noticed"}, "after": ["%s bắt gặp ánh mắt bạn, quay đi tắt đèn." % L]},
		]})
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
#== WildDirector
class_name WildDirector
extends Node
const LEVELS := [20.0, 45.0, 75.0]
const LOCK_MIN := 300.0            # khóa tài khoản bao lâu (phút trong game)
var m: Node
var rng := RandomNumberGenerator.new()
var spot := {}                     # cuộc gặp đang chờ bên đường: {r, pos, called}
var _mark: Waypoint
var _roam_t := 14.0                # giây chạy rông còn lại tới cuộc gặp kế tiếp
var _hit_cd := 0.0
var _seen_cd := 0.0
var _cancel_t := -1.0
var _rider := ""
func setup(main: Node) -> void:
	m = main
	rng.randomize()
	_mark = Waypoint.new()
	_mark.bike = m.bike
	add_child(_mark)
	m.director.state_changed.connect(_on_state)
	m.hud.hint_pressed.connect(sit_down)
static func score() -> float:
	return float(Game.s.get("wild", 0.0))
static func level() -> int:
	var w := score()
	return 3 if w >= LEVELS[2] else (2 if w >= LEVELS[1] else (1 if w >= LEVELS[0] else 0))
static func nick() -> String:
	return ContentWild.NICK.get(Game.s.get("nick", ""), "")
func add(v: float, kind: String = "") -> void:
	var was := level()
	Game.s.wild = clampf(score() + v, 0.0, 100.0)
	Game.s.wild_max = maxf(float(Game.s.get("wild_max", 0.0)), score())
	if kind != "":
		var by: Dictionary = Game.s.get("wild_by", {})
		by[kind] = float(by.get(kind, 0)) + v
		Game.s.wild_by = by
	var now := level()
	if now > was:
		_rise(now)
	elif now == 0 and score() < 10.0 and float(Game.s.get("wild_max", 0.0)) >= LEVELS[1] and _once("w_cool"):
		_msg(ContentWild.COOL[0], ContentWild.COOL[1])
func _once(k: String) -> bool:
	if Game.flag(k):
		return false
	Game.set_flag(k)
	return true
func _msg(from: String, text: String) -> void:
	m.homelife.later(3.0 + rng.randf() * 3.0, from, Story.fill(text).replace("{biet}", nick()))
func _rise(l: int) -> void:
	if not Game.s.has("nick"):
		var by: Dictionary = Game.s.get("wild_by", {})
		var best := "person"
		for k in by:
			if float(by[k]) > float(by.get(best, 0.0)): best = k
		Game.s.nick = best
	Game.effect.emit(["Có người nhận ra bạn trong một clip", "Cả phố biết mặt “%s”" % nick(), "Nhìn thấy xe bạn là người ta chạy"][l - 1], false)
	if Game.s.get("free", false):
		return
	for i in ContentWild.MSGS.size():
		var x: Array = ContentWild.MSGS[i]
		if x[0] <= l and _once("w_msg%d" % i):
			_msg(x[1], x[2])
	if l >= 2: Game.set_flag("w_mom")       # sáng hôm sau mẹ nhắn
	if l == 3 and not locked():
		Game.s.lock_until = _abs() + LOCK_MIN
		Game.s.wild = 50.0
		_msg(ContentWild.LOCK[0], ContentWild.LOCK[1])
		m.board.clear()
static func _abs() -> float:
	return float(Game.s.day) * 1440.0 + float(Game.s.clock)
static func locked() -> bool:
	return Game.s.has("lock_until")
func hit(kind: String) -> void:
	if _hit_cd > 0.0:
		return
	_hit_cd = 3.0
	Game.inc("hits")
	add(7.0 if kind == "person" else 5.0, kind)
	if Game.flag("cam_ket") and Game.count("hits") > int(Game.s.get("cam_ket_at", 0)) and _once("w_camket"):
		_msg(ContentWild.CAM_KET[0], ContentWild.CAM_KET[1])
func ladder() -> Dictionary:
	for c in ContentWild.LADDER:
		if Game.count("hits") >= c.at and not Game.flag("w_" + c.id):
			return c
	return {}
func good_ride(res: Dictionary) -> void:
	if res.stars >= 4 and float(res.ride.stats.crash) <= 0.0 and score() > 0.0:
		add(-6.0)
func night() -> void:
	add(-15.0)
	if Game.flag("w_mom") and _once("w_mom_sent"):
		m.homelife.later(9.0, Game.s.mom.capitalize(), Story.fill(ContentWild.MOM))
func new_phase() -> void:
	Game.s.phase_tea = 0
	_posts_on = false
	Game.s.phase_modals = 0
	Game.s.phase_roam = 0
	clear_spot()
func _on_state(st: String) -> void:
	_cancel_t = -1.0
	if st != "idle":
		clear_spot()
	if st == "to_pickup" and level() > 0:
		var r: Dictionary = m.director.ride
		if r.get("char", "") == "guest" and not r.get("cargo", false) and not r.get("wild", 0) and rng.randf() < 0.14 * level():
			_cancel_t = rng.randf_range(4.0, 7.0)
func clear_spot() -> void:
	spot = {}
	if _mark:
		_mark.clear()
	if m.director.state == "idle":
		_marks()
var _posts_on := false             # chủ quán nước đã mách chỗ chốt buổi này
func show_posts() -> void:
	_posts_on = true
	_marks()
func _marks() -> void:
	var l: Array = []
	if not spot.is_empty(): l.append({"pos": spot.pos, "color": Color("#ff7fb0")})
	if _posts_on:
		for p in m.police.posts: l.append({"pos": p.pos, "color": UIKit.RED})
	m.hud.minimap.markers = l
var stall := {}                    # quán ngay cạnh xe, bấm E là vào ngồi
var _signs: Array[Label3D] = []
var _sign_t := 0.0
func _stalls(delta: float) -> void:
	_sign_t -= delta
	if _sign_t <= 0.0:
		_sign_t = 0.5
		var near: Array = []
		for k in m.city.stalls:
			for s in m.city.stalls[k]:
				if s.pos.distance_to(m.bike.position) < 60.0: near.append(s.pos)
		near.sort_custom(func(a, b): return a.distance_squared_to(m.bike.position) < b.distance_squared_to(m.bike.position))
		while _signs.size() < 4:
			var l := Label3D.new()
			l.text = "Trà đá"
			l.font = UIKit.font_bold
			l.font_size = 56
			l.pixel_size = 0.0085
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.modulate = Color("#ffe08a")
			l.outline_modulate = Color("#8a1218")
			l.outline_size = 22
			add_child(l)
			_signs.append(l)
		for i in _signs.size():
			_signs[i].visible = i < near.size()
			if i < near.size(): _signs[i].position = near[i] + Vector3.UP * 2.35
	var was := stall
	stall = m.city.stall_near(m.bike.position, 6.5) if m.bike.speed < 9.0 and spot_far() else {}
	if stall.is_empty() != was.is_empty():
		m.hud.hint("" if stall.is_empty() else "Dừng lại, bấm E để ngồi uống nước")
func spot_far() -> bool:
	return spot.is_empty() or m.bike.position.distance_to(spot.pos) > 14.0
func sit_down() -> bool:
	if stall.is_empty() or m.director.state != "idle" or absf(m.bike.speed) > 1.6 or not m.streets.can_open():
		return false
	m.hud.hint("")
	var s := stall
	stall = {}
	m.roadside.tea(s.pos)
	return true
func _pick() -> Dictionary:
	var seen: Array = Game.s.get("roam_seen", [])
	var pool: Array = ContentWild.ROAM.filter(func(r): return not (r.id in seen))
	if pool.is_empty():
		Game.s.roam_seen = seen.slice(-3)       # hết thì quay vòng, tránh ba cảnh vừa gặp
		pool = ContentWild.ROAM.filter(func(r): return not (r.id in Game.s.roam_seen))
	return pool[rng.randi() % pool.size()]
func place_spot(r: Dictionary, road: Vector3) -> void:
	clear_spot()
	spot = {"r": r, "pos": road, "called": false}
	_mark.show_pickup(road, m.director._stand_pos(road), r.label, Color(r.shirt), "non" if r.voice == "pho_gia_nu" else "", r.voice.begins_with("pho_gia"), r.voice.ends_with("nu"))
	_mark.show_props(RoamProps.build(r.id), m.director._stand_pos(road))
	_mark.tint(Color("#ff7fb0"))
	_marks()
	m.hud.toast("%s ở phía trước: dừng ở vòng hồng nếu muốn ghé" % r.label, Color("#ff9fc2"))
func _try_spot() -> void:
	for i in 8:
		var a: float = m.bike.yaw + rng.randf_range(-0.6, 0.6)
		var p: Vector3 = m.bike.position + Vector3(sin(a), 0, cos(a)) * rng.randf_range(90.0, 170.0)
		var ne: Dictionary = m.map.nearest_edge(p, false)
		if ne.edge < 0 or ne.dist > 40.0:
			continue
		var ed: Dictionary = m.map.edges[ne.edge]
		if ed.kind in [CityMap.Kind.BRIDGE, CityMap.Kind.ALLEY] or ed.len < 60.0:
			continue
		var road: Vector3 = m.map.curb_point(ne.point).road
		var d: float = road.distance_to(m.bike.position)
		if d < 70.0 or d > 210.0:
			continue
		place_spot(_pick(), road)
		return
func open_spot() -> void:
	var r: Dictionary = spot.r
	spot = {}                 # người gặp vẫn đứng đó tới khi nói chuyện xong
	Game.s.roam_seen = Game.s.get("roam_seen", []) + [r.id]
	Game.inc("roam_n")
	Game.s.phase_roam = int(Game.s.get("phase_roam", 0)) + 1
	m.streets.open_scene(r, func(o):
		clear_spot()
		if o.fx.has("ride"):
			m._accept(Story.make_from(ContentWild.RIDES[o.fx.ride], m.bike.position, m.bike.position)))
func tick(delta: float) -> void:
	_hit_cd -= delta
	_seen_cd -= delta
	m.street.fear = level()
	if locked() and _abs() >= float(Game.s.lock_until):
		Game.s.erase("lock_until")
		m.board.clear()
		Game.add_message(ContentWild.UNLOCK[0], ContentWild.UNLOCK[1])
	if _cancel_t > 0.0 and m.director.state == "to_pickup":
		_cancel_t -= delta
		if _cancel_t <= 0.0 and m.director._board_t < 0.0:
			var who: String = m.director.ride.name
			m.director.cancel()
			m.feed.push("cuoc", "XeNhanh · khách đã hủy", "%s hủy cuốc. Lý do: “Tôi xem clip rồi.”" % who.capitalize())
			return
	if level() > 0 and _seen_cd <= 0.0 and m.bike.speed > 2.0:
		for e in m.street.ents:
			if e.kind in ["cho", "oto"] or e.state == "fallen": continue
			if e.pos.distance_to(m.bike.position) < 15.0:
				_seen_cd = rng.randf_range(16.0, 30.0)
				m.streets.shout("nhan_ra", e.pos, e.kind)
				break
	if m.director.state != "idle":
		if not stall.is_empty():
			stall = {}
			m.hud.hint("")
		return
	_stalls(delta)
	if spot.is_empty():
		if m.bike.speed > 3.0:
			_roam_t -= delta
		if _roam_t <= 0.0:
			_roam_t = 6.0
			_try_spot()
		return
	var d: float = m.bike.position.distance_to(spot.pos)
	if not spot.called and d < 42.0:
		spot.called = true
		m.hud.bubble(spot.r.call[1], spot.pos)
		Voice.street(spot.r.call[0], spot.r.call[1], d)
	m.bike.near_stop = d < 12.0
	if d < 12.0 and m.bike.speed < 1.6 and m.streets.can_open():
		m.bike.near_stop = false
		_roam_t = 32.0
		open_spot()
	elif d > 240.0:
		_roam_t = 10.0
		clear_spot()
#== game
extends Node
signal changed
signal toast(text: String)
signal phase_changed(day: int, phase: String)
signal money_changed(delta: int, reason: String)
signal message_in(msg: Dictionary)
signal effect(text: String, good: bool)      # báo hậu quả lên màn hình
const DAY_LABELS := ["23 tháng Chạp", "24 tháng Chạp", "25 tháng Chạp", "26 tháng Chạp", "27 tháng Chạp",
	"28 tháng Chạp", "29 tháng Chạp", "30 Tết"]
const WEEKDAYS := ["Thứ Bảy", "Chủ nhật", "Thứ Hai", "Thứ Ba", "Thứ Tư", "Thứ Năm", "Thứ Sáu", "Thứ Bảy"]
const PHASES := {
	"sang": {"name": "Sáng", "start": 6 * 60 + 30, "end": 11 * 60 + 30},
	"chieu": {"name": "Chiều", "start": 13 * 60, "end": 17 * 60 + 30},
	"toi": {"name": "Tối", "start": 18 * 60 + 30, "end": 22 * 60 + 30},
	"dem": {"name": "Đêm", "start": 1 * 60 + 30, "end": 4 * 60 + 30},
}
const PHASE_ORDER := ["sang", "chieu", "toi"]
const GAME_MIN_PER_SEC := 0.75   # 1 giây thật = 45 giây trong game
const APP_FEE := 0.2
const SAVE_PATH := "user://chaytet_save.json"
const VERSION := 1
var s := {}   # toàn bộ trạng thái lưu được
var clock_running := false
var paused := false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	new_game()
func new_game(name: String = "Tùng", home: String = "Nam Định", call_idx: int = -1) -> void:
	home = Hometowns.resolve(home)
	var call: Array = Hometowns.CALLS[call_idx if call_idx >= 0 else Hometowns.default_call(home)]
	s = {
		"version": VERSION,
		"name": name,
		"home": home,                 # tên tỉnh trong Hometowns.LIST
		"mom": call[0],
		"dad": call[1],
		"day": 0,
		"phase": "sang",
		"clock": 6 * 60 + 30,
		"money": 300000,
		"rent_debt": 700000,          # phần tiền nhà còn nợ chủ trọ
		"energy": 70.0,
		"bike_hp": 100.0,             # độ bền xe: va chạm thì giảm, sửa trong mục Mua sắm
		"stars_sum": 4.6 * 10.0,      # coi như đã có 10 cuốc trước đó, trung bình 4.6
		"stars_n": 10,
		"reputation": 0,
		"rides": 0,
		"helped": 0,
		"free_rides": 0,
		"fines": 0,
		"earned_total": 0,
		"promises": {"ve": false, "qua_bo": false, "ao_em": false, "lixi": false},
		"items": [],
		"known_alleys": {},
		"regulars": {},
		"rel": {"dat": 10, "son": 10, "khoa": 0, "me": 20, "chu": 10},
		"flags": {},
		"notebook": [],
		"messages": [],
		"encounters": {},             # số lần đã gặp từng nhân vật
		"drank": false,
		"ai_turns_day": 0,
		"seed": randi(),
		"roles": {},                  # xáo vai mỗi lượt chơi
		"history": [],                # nhật ký ngắn cho phần kết
	}
	var rng := RandomNumberGenerator.new()
	rng.seed = s.seed
	s.roles = {
		"t_link": "khoa" if rng.randf() < 0.6 else "son",  # người dính tới "T."
		"liar": "dat" if rng.randf() < 0.7 else "son",      # người nói dối trong phòng
	}
	changed.emit()
func day_label() -> String:
	return DAY_LABELS[clamp(s.day, 0, 7)]
func weekday() -> String:
	return WEEKDAYS[clamp(s.day, 0, 7)]
func clock_text() -> String:
	var m := int(s.clock) % (24 * 60)
	return "%02d:%02d" % [m / 60, m % 60]
func phase_name() -> String:
	return "Đêm" if s.get("night_extended", false) else PHASES[s.phase].name
func phase_end() -> int:
	if s.get("free", false):
		return 1 << 40         # chạy tự do: không có hết buổi
	var e: int = PHASES[s.phase].end
	if s.get("night_extended", false) and s.phase == "toi":
		e = 24 * 60 + 4 * 60
	return e
func minutes_left_in_phase() -> int:
	return int(phase_end() - s.clock)
func advance(minutes: float) -> void:
	s.clock += minutes
	if s.get("free", false):
		changed.emit()
		return
	var hungry: bool = s.phase == "sang" and not s.get("ate", true)
	var was: float = s.energy
	s.energy = maxf(0.0, was - minutes * (0.085 if hungry else 0.055))
	if was >= 30.0 and s.energy < 30.0:
		effect.emit("Bạn bắt đầu mệt. Dưới 20 sức là tay lái chao, nhớ ăn hoặc nghỉ", false)
	changed.emit()
func _process(delta: float) -> void:
	if clock_running and not paused:
		advance(delta * GAME_MIN_PER_SEC)
func relaxed() -> bool:
	return s.get("free", false) and s.get("easy", false)
func rush_factor() -> float:
	var m := int(s.clock) % (24 * 60)
	var h := m / 60.0
	var r := 1.0
	if h >= 7.0 and h < 9.0:
		r = 2.0
	elif h >= 17.0 and h < 19.0:
		r = 2.2
	elif h >= 11.0 and h < 13.0:
		r = 1.3
	elif h >= 22.0 or h < 5.0:
		r = 0.35
	return r * (1.0 + s.day * 0.06)
func is_night() -> bool:
	var h := (int(s.clock) % (24 * 60)) / 60.0
	return h >= 18.0 or h < 6.0
func add_money(v: int, reason: String) -> void:
	s.money += v
	if v > 0:
		s.earned_total += v
	s.tx = s.get("tx", [])
	s.tx.append({"v": v, "why": reason, "day": s.day, "clock": clock_text(), "at": int(s.clock), "left": s.money})
	if s.tx.size() > 40:
		s.tx.pop_front()
	money_changed.emit(v, reason)
	changed.emit()
func fmt_money(v: int) -> String:
	var neg := v < 0
	var t := str(abs(v))
	var out := ""
	var c := 0
	for i in range(t.length() - 1, -1, -1):
		out = t[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = "." + out
	return ("-" if neg else "") + out + "đ"
func ticket_price() -> int:
	var base: int = [420000, 440000, 460000, 490000, 530000, 580000, 650000, 0][clamp(s.day, 0, 7)]
	return int(round(base * Hometowns.ticket_mult(s.get("home", "")) / 10000.0)) * 10000
func goal() -> Dictionary:
	var rows: Array = []
	if s.rent_debt > 0:
		rows.append(["Tiền nhà còn nợ", int(s.rent_debt)])
	if not s.promises.get("ve", false) and ticket_price() > 0:
		rows.append(["Vé về %s (hôm nay)" % s.home, ticket_price()])
	var gifts := 0
	for it in Week.SHOP:
		if it.id != "ve" and it.has("promise") and not s.promises.get(it.promise, false):
			gifts += int(it.price)
	if gifts > 0:
		rows.append(["Quà đã hứa với nhà", gifts])
	var need := 0
	for r in rows:
		need += r[1]
	return {"rows": rows, "need": need, "miss": maxi(0, need - int(s.money)), "days": maxi(1, 8 - int(s.day))}
func goal_line() -> String:
	var g := goal()
	if g.need == 0:
		return "Vé, tiền nhà, quà: lo xong hết rồi. Giờ chạy thêm được đồng nào là của mình."
	if g.miss == 0:
		return "Tiền trong ví đã đủ trả nhà, mua vé và mua quà. Nhớ mua trước khi hết vé."
	return "Để về quê đủ đầy còn thiếu %s, mỗi ngày cần để ra chừng %s." % [fmt_money(g.miss), fmt_money(int(ceil(float(g.miss) / g.days / 10000.0)) * 10000)]
func spent_since(day: int, from: int) -> Dictionary:
	var out := {"all": 0, "gas": 0}
	for t in s.get("tx", []):
		if int(t.v) < 0 and int(t.day) == day and int(t.get("at", -1)) >= from:
			out.all -= int(t.v)
			if "xăng" in str(t.why).to_lower():
				out.gas -= int(t.v)
	return out
func surge() -> float:
	return 1.0 + s.day * 0.08 + (0.35 if s.get("night_extended", false) else 0.0)
func stars() -> float:
	return s.stars_sum / max(1, s.stars_n)
func add_rating(st: int) -> void:
	s.stars_sum += st
	s.stars_n += 1
	changed.emit()
func add_rep(v: int) -> void:
	s.reputation = clamp(s.reputation + v, -100, 100)
const REL_NAMES := {"dat": "Đạt", "son": "Sơn", "chu": "Cô chủ trọ"}
func add_rel(who: String, v: int) -> void:
	s.rel[who] = clamp(s.rel.get(who, 0) + v, -100, 100)
	if v != 0 and (REL_NAMES.has(who) or who == "me"):
		var n: String = REL_NAMES.get(who, str(s.mom).capitalize())
		effect.emit(n + ((" vui hơn" if who in ["me", "chu"] else " quý bạn hơn") if v > 0 else " không vui"), v > 0)
func add_energy(v: float) -> void:
	s.energy = clampf(s.energy + v, 0.0, 100.0)
	effect.emit("Sức %+d  (còn %d, %s)" % [int(v), int(s.energy), energy_word()], v > 0)
	changed.emit()
func energy_word() -> String:
	var e: float = s.energy
	return "khỏe" if e >= 55.0 else ("ổn" if e >= 30.0 else ("mệt" if e >= 20.0 else "kiệt sức"))
func energy_color() -> Color:
	return UIKit.GREEN if s.energy >= 55.0 else (UIKit.GOLD if s.energy >= 30.0 else UIKit.RED)
func flag(k: String) -> bool:
	return s.flags.get(k, false)
func set_flag(k: String, v = true) -> void:
	s.flags[k] = v
	changed.emit()
func count(k: String) -> int:
	return int(s.flags.get(k, 0))
func inc(k: String, by: int = 1) -> void:
	s.flags[k] = count(k) + by
func pin(text: String, who: String, tags: Array = []) -> bool:
	for n in s.notebook:
		if n.text == text:
			return false
	s.notebook.append({"text": text, "who": who, "day": s.day, "clock": clock_text(), "tags": tags})
	toast.emit("Đã ghi vào sổ tay")
	changed.emit()
	return true
func pinned_tags() -> Dictionary:
	var d := {}
	for n in s.notebook:
		for t in n.tags:
			d[t] = d.get(t, 0) + 1
	return d
func add_message(from: String, text: String, app: String = "tin_nha") -> void:
	s.messages.append({"from": from, "text": text, "day": s.day, "clock": clock_text(), "app": app, "read": false})
	message_in.emit(s.messages[-1])
	changed.emit()
func log_history(text: String) -> void:
	s.history.append({"day": s.day, "text": text})
func know_alley(e: int) -> bool:
	if s.known_alleys.has(str(e)):
		return false
	s.known_alleys[str(e)] = true
	changed.emit()
	return true
func known_alleys_dict() -> Dictionary:
	var d := {}
	for k in s.known_alleys:
		d[int(k)] = true
	return d
func save() -> void:
	if s.get("free", false):      # chạy tự do không đụng tới lượt chơi đang lưu
		return
	s.saved_at = Time.get_unix_time_from_system()
	_last = JSON.stringify(s)
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(_last)
		f.close()
	if OS.has_feature("web"):      # bản sao ghi ngay lập tức, phòng khi trang bị tắt trước lúc tệp kịp lưu
		JavaScriptBridge.eval("try{localStorage.setItem('chaytet_save',%s)}catch(e){}" % JSON.stringify(_last))
var _last := ""        # bản lưu gần nhất; giữa cuốc xe thì đây là lúc vừa nhận cuốc
func _read_save() -> Dictionary:
	var texts: Array = []
	if FileAccess.file_exists(SAVE_PATH):
		texts.append(FileAccess.get_file_as_string(SAVE_PATH))
	if OS.has_feature("web"):
		var t = JavaScriptBridge.eval("(()=>{try{return localStorage.getItem('chaytet_save')||''}catch(e){return ''}})()")
		if t is String and t != "":
			texts.append(t)
	var best := {}
	for t in texts:
		var j := JSON.new()
		if j.parse(t) != OK or not j.data is Dictionary or int(j.data.get("version", 0)) != VERSION:
			continue
		if best.is_empty() or float(j.data.get("saved_at", 0.0)) > float(best.get("saved_at", 0.0)):
			best = j.data
	return best
func has_save() -> bool:
	return not _read_save().is_empty()
func save_label() -> String:
	var d := _read_save()
	if d.is_empty():
		return ""
	var m := int(d.clock) % (24 * 60)
	return "%s, %s, %02d:%02d, ví %s" % [d.name, DAY_LABELS[clampi(int(d.day), 0, 7)], m / 60, m % 60, fmt_money(int(d.money))]
func saved_at() -> Variant:
	return _read_save().get("at")
func clear_save() -> void:
	_last = ""
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.removeItem('chaytet_save')}catch(e){}")
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
func load_save() -> bool:
	var d := _read_save()
	if d.is_empty():
		return false
	_fix_types(d)
	s = d
	changed.emit()
	return true
func export_code() -> String:
	var raw := (_last if s.has("resume") and _last != "" else JSON.stringify(s)).to_utf8_buffer()
	var z := raw.compress(FileAccess.COMPRESSION_DEFLATE)
	return "CT1." + str(raw.size()) + "." + Marshalls.raw_to_base64(z)
func import_code(code: String) -> bool:
	var parts := code.strip_edges().split(".")
	if parts.size() != 3 or parts[0] != "CT1":
		return false
	var z := Marshalls.base64_to_raw(parts[2])
	var raw := z.decompress(int(parts[1]), FileAccess.COMPRESSION_DEFLATE)
	var d = JSON.parse_string(raw.get_string_from_utf8())
	if typeof(d) != TYPE_DICTIONARY:
		return false
	_fix_types(d)
	s = d
	save()
	changed.emit()
	return true
func _fix_types(d: Dictionary) -> void:
	for k in ["day", "money", "rent_debt", "stars_n", "reputation", "rides", "helped", "free_rides", "fines", "earned_total", "son_woken", "son_late", "banh", "rent_promise", "ai_turns_day", "seed"]:
		if d.has(k):
			d[k] = int(d[k])
	for k in d.get("rel", {}):
		d.rel[k] = int(d.rel[k])
#== inputs
extends Node
const MAP := {
	"throttle": [["k", KEY_W], ["a", JOY_AXIS_TRIGGER_RIGHT, 1.0]],
	"brake": [["k", KEY_S], ["a", JOY_AXIS_TRIGGER_LEFT, 1.0]],
	"steer_left": [["k", KEY_A], ["a", JOY_AXIS_LEFT_X, -1.0]],
	"steer_right": [["k", KEY_D], ["a", JOY_AXIS_LEFT_X, 1.0]],
	"horn": [["k", KEY_H], ["b", JOY_BUTTON_LEFT_STICK]],
	"blink_left": [["k", KEY_Q], ["b", JOY_BUTTON_LEFT_SHOULDER]],
	"blink_right": [["k", KEY_E], ["b", JOY_BUTTON_RIGHT_SHOULDER]],
	"reply_prev": [["k", KEY_UP], ["b", JOY_BUTTON_DPAD_UP]],
	"reply_next": [["k", KEY_DOWN], ["b", JOY_BUTTON_DPAD_DOWN]],
	"reply_1": [["k", KEY_LEFT], ["b", JOY_BUTTON_DPAD_LEFT]],
	"reply_3": [["k", KEY_RIGHT], ["b", JOY_BUTTON_DPAD_RIGHT]],
	"arrow_up": [["k", KEY_UP]],
	"arrow_down": [["k", KEY_DOWN]],
	"arrow_left": [["k", KEY_LEFT]],
	"arrow_right": [["k", KEY_RIGHT]],
	"pick_1": [["k", KEY_1], ["k", KEY_KP_1]],
	"pick_2": [["k", KEY_2], ["k", KEY_KP_2]],
	"pick_3": [["k", KEY_3], ["k", KEY_KP_3]],
	"pick_4": [["k", KEY_4], ["k", KEY_KP_4]],
	"reset": [["k", KEY_R]],
	"reply_ok": [["k", KEY_SPACE], ["k", KEY_ENTER], ["b", JOY_BUTTON_A]],
	"chat": [["k", KEY_T], ["b", JOY_BUTTON_Y]],
	"phone": [["k", KEY_P], ["k", KEY_TAB], ["b", JOY_BUTTON_BACK]],
	"map": [["k", KEY_M]],
	"notebook": [["k", KEY_J]],
	"pin": [["k", KEY_N], ["b", JOY_BUTTON_X]],
	"wait": [["k", KEY_F], ["b", JOY_BUTTON_B]],
	"pause": [["k", KEY_ESCAPE], ["b", JOY_BUTTON_START]],
	"assist": [["k", KEY_G]],
	"camera": [["k", KEY_C], ["b", JOY_BUTTON_RIGHT_STICK]],
	"debug": [["k", KEY_F3]],
}
var arrows_mode := false
var choice_open := false
var typing := false
var _held := 0.0
func _process(d: float) -> void:
	if typing:
		return
	if choice_open:
		_held = _held + d if Input.is_action_pressed("arrow_up") or Input.is_action_pressed("arrow_down") else 0.0
		if _held > 0.4:
			arrows_mode = true
		return
	_held = 0.0
	for a in ["arrow_up", "arrow_down", "arrow_left", "arrow_right"]:
		if Input.is_action_pressed(a):
			arrows_mode = true
			return
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		if Input.is_physical_key_pressed(k):
			arrows_mode = false
func arrows_drive() -> bool:
	return arrows_mode or not choice_open
func drive(action: String) -> float:
	if typing:
		return 0.0
	var v := Input.get_action_strength(action)
	if arrows_drive():
		var ar: String = {"throttle": "arrow_up", "brake": "arrow_down", "steer_left": "arrow_left", "steer_right": "arrow_right"}[action]
		v = max(v, Input.get_action_strength(ar))
	return v
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action in MAP:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		for e in MAP[action]:
			var ev: InputEvent
			match e[0]:
				"k":
					var k := InputEventKey.new()
					k.physical_keycode = e[1]
					ev = k
				"b":
					var b := InputEventJoypadButton.new()
					b.button_index = e[1]
					ev = b
				"a":
					var m := InputEventJoypadMotion.new()
					m.axis = e[1]
					m.axis_value = e[2]
					ev = m
			InputMap.action_add_event(action, ev)
#== sfx
extends Node
const RATE := 22050
var streams := {}
var engine: AudioStreamPlayer
var ambience: AudioStreamPlayer
var rain: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var music: AudioStreamPlayer
var music_volume := 0.8        # 0..1, chỉnh trong menu tạm dừng
const SILENT := -80.0
var _driving := false
var _running := false
var _engine_db := -21.0
var _rain := 0.0
var _duck := 0.0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	streams.engine = _loop("res://assets/sfx/engine.wav")
	streams.ambience = _loop("res://assets/sfx/street.wav")
	streams.rain = _make_noise(2.0, 0.3, 0.6, true)
	streams.horn = _make_horn()
	streams.bump = _make_thud(0.18, 70.0, 0.9)
	streams.crash = _make_noise(0.45, 0.9, 0.5, false, true)
	streams.ding = _make_ding([880.0, 1320.0])
	streams.msg = _make_ding([660.0, 990.0])
	streams.buzz = _make_buzz()
	streams.ring = _make_ding([784.0, 988.0, 1175.0, 988.0])
	streams.tick = _make_thud(0.04, 900.0, 0.3)
	streams.coin = _make_ding([1046.0, 1568.0, 2093.0])
	streams.whistle = _make_whistle()
	streams.bark = _make_bark()
	engine = AudioStreamPlayer.new()
	engine.stream = streams.engine
	engine.volume_db = SILENT
	add_child(engine)
	ambience = AudioStreamPlayer.new()
	ambience.stream = streams.ambience
	ambience.volume_db = SILENT
	add_child(ambience)
	rain = AudioStreamPlayer.new()
	rain.stream = streams.rain
	rain.volume_db = SILENT
	add_child(rain)
	music = AudioStreamPlayer.new()
	music.stream = load("res://assets/sfx/music.mp3")
	music.volume_db = -20.0
	add_child(music)
	music.finished.connect(func():
		await get_tree().create_timer(12.0 if _running else 2.0).timeout
		music.play())
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
func start_loops() -> void:
	music.play()
	engine.play()
	ambience.play()
func set_engine(speed01: float, throttle: float, running: bool) -> void:
	_driving = running
	engine.pitch_scale = 0.72 + speed01 * 1.05 + throttle * 0.12
	_engine_db = -21.0 + throttle * 4.0 + speed01 * 4.0
func set_rain(amount: float) -> void:
	_rain = amount
func _process(delta: float) -> void:
	_running = _driving and not get_tree().paused
	_duck = move_toward(_duck, 1.0 if Voice.talking() else 0.0, delta * (5.0 if Voice.talking() else 1.2))
	var k := minf(1.0, delta * 5.0)
	_level(engine, _engine_db - 7.0 * _duck if _running else SILENT, k)
	_level(ambience, (-13.0 if _running else -26.0) - 6.0 * _duck, k)
	_level(rain, linear_to_db(maxf(0.0001, _rain * 0.35)) - 5.0 * _duck, k)
	_level(music, (linear_to_db(maxf(0.0001, music_volume)) + (-13.0 if _running else -3.0) - 9.0 * _duck), k)
func _level(p: AudioStreamPlayer, db: float, k: float) -> void:
	p.volume_db = linear_to_db(maxf(0.0001, lerpf(db_to_linear(p.volume_db), db_to_linear(db), k)))
	if p == rain:
		if p.volume_db < -65.0 and p.playing:
			p.stop()
		elif p.volume_db > -60.0 and not p.playing:
			p.play()
func play(name: String, vol_db: float = -6.0, pitch: float = 1.0) -> void:
	if not streams.has(name):
		return
	for p in _pool:
		if not p.playing:
			p.stream = streams[name]
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return
func _loop(path: String) -> AudioStreamWAV:
	var w: AudioStreamWAV = load(path)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = int(round(w.get_length() * w.mix_rate))
	return w
func _make_buzz() -> AudioStreamWAV:
	var out := PackedFloat32Array()
	for i in int(RATE * 0.42):
		var t := float(i) / RATE
		var on := 1.0 if t < 0.16 or (t > 0.24 and t < 0.4) else 0.0
		var x := sin(t * TAU * 165.0)
		out.append((signf(x) * 0.35 + x * 0.4 + sin(t * TAU * 330.0) * 0.2) * on * 0.7)
	return _wav(out, false)
func _wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v := int(clamp(samples[i], -1.0, 1.0) * 32000.0)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w
func _make_noise(dur: float, amp: float, bright: float, loop: bool, decay: bool = false) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	for i in n:
		var w := randf() * 2.0 - 1.0
		lp = lerp(lp, w, 0.02 + bright * 0.6)
		var env := 1.0
		if decay:
			env = exp(-float(i) / n * 6.0)
		s[i] = lp * amp * env * (2.5 if bright < 0.1 else 1.0)
	if loop:
		var fade := 400
		for i in fade:
			var a := float(i) / fade
			s[i] = s[i] * a + s[n - fade + i] * (1.0 - a)
	return _wav(s, loop)
func _make_horn() -> AudioStreamWAV:
	var n := int(RATE * 0.35)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env: float = min(1.0, t * 60.0) * min(1.0, (0.35 - t) * 30.0)
		var a = sign(sin(TAU * 415.0 * t)) * 0.25 + sign(sin(TAU * 523.0 * t)) * 0.2
		s[i] = a * env * 0.7
	return _wav(s, false)
func _make_bark() -> AudioStreamWAV:
	var n := int(RATE * 0.5)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := fmod(t, 0.26)
		var env: float = min(1.0, u * 90.0) * exp(-u * 22.0)
		ph += TAU * (520.0 - u * 1700.0) / RATE
		s[i] = (sin(ph) + 0.5 * sin(ph * 2.0) + (randf() - 0.5) * 0.7) * env * 0.6
	return _wav(s, false)
func _make_thud(dur: float, freq: float, amp: float) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		s[i] = sin(TAU * freq * t * (1.0 - t * 2.0)) * exp(-t * 25.0) * amp + (randf() - 0.5) * exp(-t * 60.0) * 0.4
	return _wav(s, false)
func _make_ding(freqs: Array) -> AudioStreamWAV:
	var seg := 0.11
	var n := int(RATE * (seg * freqs.size() + 0.25))
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for k in freqs.size():
			var t0: float = t - k * seg
			if t0 > 0.0:
				v += sin(TAU * freqs[k] * t0) * exp(-t0 * 9.0) * 0.35
		s[i] = v
	return _wav(s, false)
func _make_whistle() -> AudioStreamWAV:
	var n := int(RATE * 0.9)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var on := 1.0 if (t < 0.3 or (t > 0.45 and t < 0.85)) else 0.0
		s[i] = sin(TAU * (2800.0 + sin(TAU * 30.0 * t) * 120.0) * t) * 0.25 * on
	return _wav(s, false)
#== voice
extends Node
const CFG := "user://settings.cfg"
var nav_enabled := false         # chỉ đường: mặc định chỉ hiện mũi tên, ai cần thì bật trong Tạm dừng
var npc_enabled := true
var _vi_voice := ""
var _web := false
var _last_nav := ""
var _player: AudioStreamPlayer
var _nav_player: AudioStreamPlayer
var _street_player: AudioStreamPlayer
var _narr_player: AudioStreamPlayer
var narr_enabled := true
static func voice_key(who: String, ride: Dictionary) -> String:
	if who != "guest":
		return who
	return "%s_%s" % [ride.get("archetype", "guest"), "f" if ride.get("female", false) else "m"]
static func clip_path(key: String, raw: String) -> String:
	return "res://assets/voice/%s.mp3" % (key + "|" + raw).md5_text()
func _play_clip(p: AudioStreamPlayer, path: String) -> bool:
	if not ResourceLoader.exists(path):
		return false
	p.stream = load(path)
	if "--log" in OS.get_cmdline_user_args():
		print("[giọng thu] ", path.get_file(), " %.1f s" % p.stream.get_length())
	p.play()
	return true
func set_on(what: String, on: bool) -> void:
	set(what, on)
	if not on and what == "nav_enabled":
		_nav_player.stop()
	var c := ConfigFile.new()
	c.load(CFG)
	c.set_value("voice", what, on)
	c.save(CFG)
func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(CFG) == OK:
		for k in ["nav_enabled", "npc_enabled", "narr_enabled"]:
			set(k, bool(c.get_value("voice", k, get(k))))
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.volume_db = 3.0
	add_child(_player)
	_nav_player = AudioStreamPlayer.new()
	add_child(_nav_player)
	_street_player = AudioStreamPlayer.new()
	add_child(_street_player)
	_narr_player = AudioStreamPlayer.new()
	_narr_player.volume_db = 2.0
	add_child(_narr_player)
	_web = OS.has_feature("web")
	if not _web and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var vs := DisplayServer.tts_get_voices_for_language("vi")
		if vs.size() > 0:
			_vi_voice = vs[0]
func speak(text: String, kind: String = "npc", who: String = "", raw: String = "", ride: Dictionary = {}) -> void:
	if text.replace("…", "").replace(".", "").strip_edges() == "":
		stop()        # khách im lặng
		return
	if kind == "nav" and not nav_enabled:
		return
	if kind == "npc" and not npc_enabled:
		return
	if kind == "nav":
		if text == _last_nav:
			return
		_last_nav = text
	if kind == "nav":
		if _player.playing or _narr_player.playing or _play_clip(_nav_player, clip_path("nav", raw)):
			return        # đang nghe khách nói thì chỉ hiện mũi tên trên màn hình
	else:
		stop()
		if _play_clip(_player, clip_path(voice_key(who, ride), raw if raw != "" else text)):
			return
		who = who if who != "guest" else ("guest_f" if ride.get("female", false) else "guest_m")
	if _web:
		var js := "window.ctVoice && window.ctVoice.speak(%s, %s, %s)" % [JSON.stringify(text), JSON.stringify(kind), JSON.stringify(who)]
		JavaScriptBridge.eval(js, true)
	elif _vi_voice != "":
		if kind == "nav":
			DisplayServer.tts_stop()
		DisplayServer.tts_speak(text, _vi_voice, 60, 1.0, 1.05 if kind == "nav" else 1.0)
func street(key: String, text: String, dist: float) -> void:
	if not npc_enabled or _player.playing or _narr_player.playing:
		return
	_street_player.volume_db = clampf(1.0 - dist * 0.5, -14.0, 1.0)
	_play_clip(_street_player, clip_path(key, text))
func narrate(text: String, who: String = "") -> float:
	_narr_player.stop()
	if not narr_enabled:
		return 0.0
	if who != "" and text.begins_with("“") and _play_clip(_narr_player, clip_path(who, text.trim_prefix("“").trim_suffix("”"))):
		return _narr_player.stream.get_length()
	if _play_clip(_narr_player, clip_path(Narr.KEY, Narr.spoken(text))):
		return _narr_player.stream.get_length()
	return 0.0
func stop_narr() -> void:
	_narr_player.stop()
func talking() -> bool:
	return _narr_player.playing or _player.playing or _nav_player.playing or _street_player.playing
func clip_length() -> float:
	return _player.stream.get_length() if _player.playing and _player.stream else 0.0
func stop() -> void:
	_player.stop()
	_narr_player.stop()
	if _web:
		JavaScriptBridge.eval("window.ctVoice && window.ctVoice.stop()", true)
	elif _vi_voice != "":
		DisplayServer.tts_stop()
#== ai_client
extends Node
signal status_changed(text: String)
const DAILY_TURNS := 60       # giới hạn lượt AI mỗi ngày trong game, phía người chơi
var proxy_url := ""
var mode := "offline"         # artifact | proxy | offline
var _web := false
var _pending := {}
var _next_id := 1
var _js_cb = null
var player_id := ""
var last_ok := true          # lượt hỏi gần nhất có được AI trả lời không
var _ever := false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_web = OS.has_feature("web")
	var cfg := ConfigFile.new()
	if cfg.load("res://config/ai.cfg") == OK:
		proxy_url = cfg.get_value("ai", "proxy_url", "")
	var ucfg := ConfigFile.new()
	if ucfg.load("user://settings.cfg") == OK:
		proxy_url = ucfg.get_value("ai", "proxy_url", proxy_url)
		player_id = ucfg.get_value("ai", "player_id", "")
	if player_id == "":
		player_id = "p%08x%08x" % [randi(), randi()]
		ucfg.set_value("ai", "player_id", player_id)
		ucfg.save("user://settings.cfg")
	if _web:
		_js_cb = JavaScriptBridge.create_callback(_on_js_reply)
		var w = JavaScriptBridge.get_interface("window")
		if w:
			w.ctAIReply = _js_cb
		_detect_web_mode()
	elif proxy_url != "":
		mode = "proxy"
func _detect_web_mode() -> void:
	var m = JavaScriptBridge.eval("window.ctAI ? window.ctAI.mode() : 'offline'", true)
	if typeof(m) == TYPE_STRING:
		mode = m
	if mode == "offline" and proxy_url != "":
		mode = "proxy"
	status_changed.emit(mode)
func available() -> bool:
	if _web:
		_detect_web_mode()
	return mode != "offline" and int(Game.s.get("ai_turns_day", 0)) < DAILY_TURNS
func why_not() -> String:
	if int(Game.s.get("ai_turns_day", 0)) >= DAILY_TURNS:
		return "Hết lượt AI của hôm nay"
	if available() and last_ok:
		return ""
	var w = JavaScriptBridge.eval("window.ctAI ? window.ctAI.why() : ''", true) if _web else ""
	if w is String and w != "":
		return w
	return "AI chưa trả lời kịp" if available() else "Không có AI ở bản này"
static func clean(res) -> Dictionary:
	if not res is Dictionary:
		return {}
	var line := str(res.get("line", "")).strip_edges().left(280)
	if line == "" or Filters.check(line.left(200)) in ["sexual", "harass", "insult"]:
		return {}
	var sug: Array = []
	if res.get("suggest") is Array:
		sug = res.suggest.filter(func(x): return x is String and x.length() <= 70 and Filters.check(x) == "ok").slice(0, 2)
	return {"line": line, "suggest": sug}
func ask(payload: Dictionary, cb: Callable) -> void:
	if not available():
		cb.call(null)
		return
	Game.s.ai_turns_day = int(Game.s.get("ai_turns_day", 0)) + 1
	var id := _next_id
	_next_id += 1
	_pending[id] = cb
	payload["player_id"] = player_id
	if _web and mode == "artifact":
		var js := "window.ctAI.ask(%d, %s)" % [id, JSON.stringify(JSON.stringify(payload))]
		JavaScriptBridge.eval(js, true)
	elif mode == "proxy":
		_ask_proxy(id, payload)
	else:
		_finish(id, null)
	get_tree().create_timer(18.0 if _ever or mode != "artifact" else 60.0, true).timeout.connect(func(): _finish(id, null))
func _ask_proxy(id: int, payload: Dictionary) -> void:
	if _web:
		var js := "window.ctAI.askProxy(%d, %s, %s)" % [id, JSON.stringify(proxy_url), JSON.stringify(JSON.stringify(payload))]
		JavaScriptBridge.eval(js, true)
		return
	var http := HTTPRequest.new()
	http.timeout = 12.0
	add_child(http)
	http.request_completed.connect(func(result, code, _h, body):
		http.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			_finish(id, JSON.parse_string(body.get_string_from_utf8()))
		else:
			_finish(id, null))
	http.request(proxy_url.trim_suffix("/") + "/v1/turn", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(payload))
func _on_js_reply(args: Array) -> void:
	if args.size() < 2:
		return
	var id := int(args[0])
	var data = null
	if typeof(args[1]) == TYPE_STRING and args[1] != "":
		data = JSON.parse_string(args[1])
	_finish(id, data)
func _finish(id: int, data) -> void:
	if not _pending.has(id):
		return
	var cb: Callable = _pending[id]
	_pending.erase(id)
	if typeof(data) != TYPE_DICTIONARY or not data.has("line"):
		data = null
	last_ok = data != null
	_ever = _ever or last_ok
	cb.call(data)
#== CallFrame
class_name CallFrame
extends Control
const SIZE := Vector2(560, 900)
var t := 0.0
var time_label: Label
func _init(who: String) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nm := UIKit.label(who, 28, Color.WHITE, true)
	time_label = UIKit.label("00:00", 18, Color(1, 1, 1, 0.8))
	for l in [nm, time_label]:
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		add_child(l)
	nm.name = "who"
func rect() -> Rect2:
	var h: float = minf(SIZE.y, size.y - 60.0)
	return Rect2(Vector2(size.x * 0.345 - SIZE.x * 0.5, (size.y - h) * 0.5), Vector2(SIZE.x, h))
func _process(delta: float) -> void:
	t += delta
	time_label.text = "%02d:%02d" % [int(t) / 60, int(t) % 60]
	var r := rect()
	get_node("who").position = r.position + Vector2(40, 34)
	time_label.position = r.position + Vector2(40, 72)
	queue_redraw()
func _draw() -> void:
	var r := rect()
	var bg := Color("#120d10")
	var i := r.grow(-14.0)
	draw_rect(Rect2(0, 0, size.x, i.position.y), bg)
	draw_rect(Rect2(0, i.end.y, size.x, size.y - i.end.y), bg)
	draw_rect(Rect2(0, i.position.y, i.position.x, i.size.y), bg)
	draw_rect(Rect2(i.end.x, i.position.y, size.x - i.end.x, i.size.y), bg)
	var st := UIKit.box(Color(0, 0, 0, 0), 46, Color("#2b2f38"), 18, 0)
	st.draw_center = false
	draw_style_box(st, r)
	var c := Vector2(r.get_center().x, r.end.y - 84.0)
	for q in [[-110.0, Color(1, 1, 1, 0.25)], [0.0, Color("#d1202a")], [110.0, Color(1, 1, 1, 0.25)]]:
		draw_circle(c + Vector2(q[0], 0), 34.0, q[1])
	draw_arc(c + Vector2(0, 8), 15.0, PI * 1.15, PI * 1.85, 12, Color.WHITE, 7.0)
	draw_rect(Rect2(c + Vector2(-116, -13), Vector2(12, 20)), Color.WHITE)
	draw_rect(Rect2(c + Vector2(97, -9), Vector2(18, 18)), Color.WHITE)
	draw_colored_polygon([c + Vector2(116, 0), c + Vector2(126, -8), c + Vector2(126, 8)], Color.WHITE)
#== Effects
class_name Effects
extends CanvasLayer
var _box: VBoxContainer
func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_box = UIKit.vbox(6)
	_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_box.offset_top = 84
	_box.theme = UIKit.init_theme()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	Game.effect.connect(add)
func add(text: String, good: bool) -> void:
	if _box.get_child_count() > 3:
		_box.get_child(0).free()
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UIKit.box(Color(0.08, 0.05, 0.06, 0.92), 18, UIKit.GREEN if good else UIKit.RED, 2, 10))
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l := UIKit.label(text, 19, UIKit.GREEN if good else Color("#ff9a8a"), true)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	p.add_child(l)
	_box.add_child(p)
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.tween_interval(2.8)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)
#== HUD
class_name HUD
extends CanvasLayer
signal choice_made(index: int)
signal chat_submitted(text: String)
signal chat_cancelled
var map: CityMap
var bike: Bike
var gps: GPS
var traffic: Traffic
var root: Control
var minimap: Minimap
var info_day: Label
var info_clock: Label
var info_stars: Label
var energy_bar: ProgressBar
var energy_word: Label
var turn_panel: PanelContainer
var turn_arrow: Label
var turn_text: Label
var speed_label: Label
var unit_: Label
var sub_panel: PanelContainer
var sub_name: Label
var sub_text: RichTextLabel
var sub_pin_hint: Label
var choices_box: VBoxContainer
var choices_panel: PanelContainer
var choice_timer: ProgressBar
var choice_hint: Label
var waypoint: Waypoint
var way_label: Label
var chat_panel: PanelContainer
var chat_edit: LineEdit
var chat_sugg: HBoxContainer
var chat_lock_label: Label
var mirror: MirrorFace
var toast_box: VBoxContainer
var hints: Label
var status_label: Label
var debug_label: Label
var _choices: Array = []
var _choice_sel := 0
var _choice_time := 0.0
var _choice_total := 0.0
var _choice_active := false
var _typer: Typer
var _bubble: PanelContainer
var _bubble_label: Label
var _bubble_pos := Vector3.ZERO
var _bubble_t := 0.0
signal skip_line                      # Space khi câu đã hiện hết: sang câu tiếp
var _sub_hide_t := 0.0
var last_line := {"text": "", "who": "", "tags": []}
func _ready() -> void:
	layer = 5
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIKit.init_theme()
	add_child(root)
	_build_info()
	_build_minimap()
	_build_turn()
	_build_speed()
	_build_subtitles()
	_build_choices()
	_build_chat()
	_build_mirror()
	_build_toasts()
	hints = UIKit.label("P điện thoại · V ví tiền · H còi · M bản đồ · J sổ tay · T trò chuyện · N ghi câu vừa nghe · G hỗ trợ lái · R dựng lại xe khi kẹt · Esc tạm dừng", 15, Color(1, 1, 1, 0.55))
	hints.position = Vector2(24, 0)
	hints.anchor_top = 1.0
	hints.anchor_bottom = 1.0
	hints.offset_top = -36
	hints.offset_left = 24
	hints.offset_right = 1300
	root.add_child(hints)
	way_label = UIKit.label("", 24, Color.WHITE, true)
	way_label.add_theme_constant_override("outline_size", 8)
	way_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	way_label.visible = false
	root.add_child(way_label)
	debug_label = UIKit.label("", 14, Color(0.7, 1, 0.7))
	debug_label.position = Vector2(24, 330)
	debug_label.visible = false
	root.add_child(debug_label)
	Game.toast.connect(toast)
	_hint_b = UIKit.button("", func(): hint_pressed.emit(), 22)
	_hint_b.focus_mode = Control.FOCUS_NONE
	_hint_b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_b.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_b.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint_b.offset_top = -190
	_hint_b.offset_bottom = -134
	_hint_b.add_theme_stylebox_override("normal", UIKit.box(Color(0.08, 0.05, 0.06, 0.85), 26, UIKit.GOLD, 2, 22))
	_hint_b.visible = false
	root.add_child(_hint_b)
func _build_info() -> void:
	var p := UIKit.panel(Color(0.08, 0.05, 0.06, 0.72), 14, 14)
	p.position = Vector2(22, 92)
	root.add_child(p)
	var v := UIKit.vbox(2)
	p.add_child(v)
	info_day = UIKit.label("", 17, UIKit.MUTED)
	info_day.custom_minimum_size = Vector2(250, 0)
	info_day.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_clock = UIKit.label("", 34, UIKit.INK, true)
	info_stars = UIKit.label("", 17, UIKit.INK)
	v.add_child(info_day)
	v.add_child(info_clock)
	v.add_child(info_stars)
	var eh := UIKit.hbox(6)
	var sl := UIKit.label("Sức", 15, UIKit.MUTED)
	sl.autowrap_mode = TextServer.AUTOWRAP_OFF
	eh.add_child(sl)
	energy_bar = ProgressBar.new()
	energy_bar.custom_minimum_size = Vector2(150, 10)
	energy_bar.show_percentage = false
	energy_bar.add_theme_stylebox_override("background", UIKit.box(Color(1, 1, 1, 0.12), 5, Color(0, 0, 0, 0), 0, 0))
	energy_bar.add_theme_stylebox_override("fill", UIKit.box(UIKit.GREEN, 5, Color(0, 0, 0, 0), 0, 0))
	energy_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	eh.add_child(energy_bar)
	energy_word = UIKit.label("", 15, UIKit.MUTED)
	energy_word.autowrap_mode = TextServer.AUTOWRAP_OFF
	eh.add_child(energy_word)
	v.add_child(eh)
	status_label = UIKit.label("", 14, UIKit.MUTED)
	status_label.custom_minimum_size = Vector2(250, 0)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(status_label)
func _build_minimap() -> void:
	minimap = Minimap.new()
	minimap.anchor_left = 1.0
	minimap.anchor_right = 1.0
	minimap.offset_left = -300
	minimap.offset_right = -24
	minimap.offset_top = 24
	minimap.offset_bottom = 300
	root.add_child(minimap)
func _build_turn() -> void:
	turn_panel = UIKit.panel(Color(0.05, 0.25, 0.3, 0.85), 14, 14)
	turn_panel.anchor_left = 1.0
	turn_panel.anchor_right = 1.0
	turn_panel.offset_left = -640
	turn_panel.offset_right = -320
	turn_panel.offset_top = 24
	root.add_child(turn_panel)
	var h := UIKit.hbox(12)
	turn_panel.add_child(h)
	turn_arrow = UIKit.label("↑", 44, Color.WHITE, true)
	turn_arrow.autowrap_mode = TextServer.AUTOWRAP_OFF
	turn_arrow.custom_minimum_size = Vector2(44, 0)
	h.add_child(turn_arrow)
	turn_text = UIKit.label("", 18, Color.WHITE)
	turn_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	turn_text.custom_minimum_size = Vector2(220, 0)
	h.add_child(turn_text)
	turn_panel.visible = false
func _build_speed() -> void:
	speed_label = UIKit.label("0", 54, UIKit.INK, true)
	speed_label.anchor_left = 1.0
	speed_label.anchor_right = 1.0
	speed_label.anchor_top = 1.0
	speed_label.anchor_bottom = 1.0
	speed_label.offset_left = -320
	speed_label.offset_right = -30
	speed_label.offset_top = -110
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(speed_label)
	var unit := UIKit.label("km/h", 16, UIKit.MUTED)
	unit_ = unit
	unit.anchor_left = 1.0
	unit.anchor_right = 1.0
	unit.anchor_top = 1.0
	unit.anchor_bottom = 1.0
	unit.offset_left = -200
	unit.offset_right = -32
	unit.offset_top = -48
	unit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(unit)
func _build_subtitles() -> void:
	sub_panel = UIKit.panel(Color(0.06, 0.04, 0.05, 0.82), 16, 18)
	sub_panel.anchor_left = 0.5
	sub_panel.anchor_right = 0.5
	sub_panel.anchor_top = 1.0
	sub_panel.anchor_bottom = 1.0
	sub_panel.offset_left = -520
	sub_panel.offset_right = 520
	sub_panel.offset_top = -170
	sub_panel.offset_bottom = -60
	sub_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(sub_panel)
	var v := UIKit.vbox(4)
	sub_panel.add_child(v)
	var h := UIKit.hbox()
	sub_name = UIKit.label("", 18, UIKit.GOLD, true)
	sub_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sub_name)
	sub_pin_hint = UIKit.label("Space: hiện nhanh  ·  N: ghi vào sổ tay", 14, Color(1, 1, 1, 0.4))
	sub_pin_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(sub_pin_hint)
	v.add_child(h)
	sub_text = RichTextLabel.new()
	sub_text.fit_content = true
	sub_text.bbcode_enabled = false
	sub_text.add_theme_font_size_override("normal_font_size", 25)
	sub_text.scroll_active = false
	sub_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING   # chữ không nhảy dòng khi đang hiện
	sub_text.custom_minimum_size = Vector2(1000, 0)
	v.add_child(sub_text)
	sub_panel.visible = false
func _build_choices() -> void:
	choices_panel = UIKit.panel(Color(0.08, 0.05, 0.06, 0.88), 14, 14)
	choices_panel.anchor_left = 1.0
	choices_panel.anchor_right = 1.0
	choices_panel.anchor_top = 0.5
	choices_panel.anchor_bottom = 0.5
	choices_panel.offset_left = -520
	choices_panel.offset_right = -24
	choices_panel.offset_top = -60
	choices_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(choices_panel)
	var v := UIKit.vbox(8)
	choices_panel.add_child(v)
	choice_hint = UIKit.label("Trả lời: phím 1 2 3, hoặc bấm chuột", 14, UIKit.MUTED)
	v.add_child(choice_hint)
	choices_box = UIKit.vbox(6)
	v.add_child(choices_box)
	choice_timer = ProgressBar.new()
	choice_timer.show_percentage = false
	choice_timer.custom_minimum_size = Vector2(0, 6)
	choice_timer.add_theme_stylebox_override("background", UIKit.box(Color(1, 1, 1, 0.1), 3, Color(0, 0, 0, 0), 0, 0))
	choice_timer.add_theme_stylebox_override("fill", UIKit.box(UIKit.GOLD, 3, Color(0, 0, 0, 0), 0, 0))
	v.add_child(choice_timer)
	v.add_child(UIKit.label("Hết giờ là im lặng. Im lặng cũng là một câu trả lời.", 13, Color(1, 1, 1, 0.4)))
	choices_panel.visible = false
func _build_chat() -> void:
	chat_panel = UIKit.panel(Color(0.06, 0.04, 0.05, 0.92), 16, 16)
	chat_panel.anchor_left = 0.5
	chat_panel.anchor_right = 0.5
	chat_panel.anchor_top = 1.0
	chat_panel.anchor_bottom = 1.0
	chat_panel.offset_left = -520
	chat_panel.offset_right = 520
	chat_panel.offset_top = -380
	chat_panel.offset_bottom = -230
	chat_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(chat_panel)
	var v := UIKit.vbox(8)
	chat_panel.add_child(v)
	v.add_child(UIKit.label("Nói với khách (Enter gửi, Esc thôi). Xe đang tự giữ làn và chạy chậm.", 14, UIKit.MUTED))
	chat_edit = LineEdit.new()
	chat_edit.placeholder_text = "Gõ câu của bạn…"
	chat_edit.max_length = 160
	chat_edit.add_theme_font_size_override("font_size", 22)
	chat_edit.custom_minimum_size = Vector2(0, 48)
	chat_edit.text_submitted.connect(func(t):
		if t.strip_edges() != "":
			chat_submitted.emit(t.strip_edges()))
	v.add_child(chat_edit)
	chat_sugg = UIKit.hbox(8)
	v.add_child(chat_sugg)
	chat_panel.visible = false
	chat_lock_label = UIKit.label("", 16, Color(1, 0.8, 0.6))
	chat_lock_label.anchor_left = 0.5
	chat_lock_label.anchor_right = 0.5
	chat_lock_label.anchor_top = 1.0
	chat_lock_label.anchor_bottom = 1.0
	chat_lock_label.offset_left = -300
	chat_lock_label.offset_right = 300
	chat_lock_label.offset_top = -250
	chat_lock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(chat_lock_label)
func _build_mirror() -> void:
	mirror = MirrorFace.new()
	mirror.anchor_left = 0.5
	mirror.anchor_right = 0.5
	mirror.offset_left = -110
	mirror.offset_right = 110
	mirror.offset_top = 18
	mirror.offset_bottom = 118
	mirror.visible = false
	root.add_child(mirror)
func _build_toasts() -> void:
	toast_box = UIKit.vbox(6)
	toast_box.anchor_left = 0.5
	toast_box.anchor_right = 0.5
	toast_box.offset_left = -330
	toast_box.offset_right = 330
	toast_box.offset_top = 140
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_box)
func _process(delta: float) -> void:
	if bike == null:
		return
	var s := Game.s
	info_day.text = "Tự do · Ngày %d · %s" % [s.get("free_day", 1), s.get("free_part", Game.phase_name())] if Game.s.get("free", false) else "%s · %s · %s" % [Game.weekday(), Game.day_label(), Game.phase_name()]
	info_clock.text = Game.clock_text()
	info_stars.text = "★ %.2f · %d cuốc" % [Game.stars(), s.rides]
	energy_bar.value = s.energy
	(energy_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Game.energy_color()
	energy_word.text = Game.energy_word()
	speed_label.text = ("lùi  " if bike.reversing else "") + str(int(abs(bike.kmh())))
	speed_label.modulate = Color("#ff6a5a") if bike.kmh() > 50.0 else Color.WHITE
	_update_bubble(delta)
	if gps and gps.active and gps.next_turn_text != "":
		turn_panel.visible = true
		turn_arrow.text = "↓" if gps.next_turn_dir == 2 else "↱" if gps.next_turn_dir > 0 else ("↰" if gps.next_turn_dir < 0 else "↑")
		turn_text.text = gps.next_turn_text if gps.next_turn_dir == 2 else "%s\n%s" % [_dist_text(gps.next_turn_dist), gps.next_turn_text]
	else:
		turn_panel.visible = false
	_update_way()
	if sub_panel.visible:
		if _typer:
			sub_text.visible_characters = _typer.step(delta / max(0.05, Engine.time_scale))
		if _sub_hide_t > 0.0:
			_sub_hide_t -= delta
			if _sub_hide_t <= 0.0:
				sub_panel.visible = false
	if _choice_active:
		var hd := delta / maxf(0.05, Engine.time_scale)
		if choice_hold and _held < 10.0:
			_held += hd
			hd = 0.0
		_choice_time -= hd
		choice_timer.value = 100.0 * _choice_time / _choice_total
		if _choice_time <= 0.0:
			_pick(-1)
signal hint_pressed
var choice_hold := false
var _held := 0.0
var _hint_b: Button
func hint(text: String) -> void:
	_hint_b.text = text
	_hint_b.visible = text != ""
func bubble(text: String, pos: Vector3) -> void:
	if _bubble == null:
		_bubble = UIKit.panel(Color(0.98, 0.95, 0.88, 0.94), 14, 10)
		_bubble_label = UIKit.label("", 19, Color("#2a1a16"), true)
		_bubble.add_child(_bubble_label)
		root.add_child(_bubble)
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_bubble_label.text = text
	_bubble.size = Vector2.ZERO
	_bubble_pos = pos + Vector3.UP * 2.2
	_bubble_t = 2.2 + text.length() * 0.045
func _update_bubble(delta: float) -> void:
	if _bubble == null:
		return
	_bubble_t -= delta
	_bubble.visible = _bubble_t > 0.0
	if not _bubble.visible:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var vs := root.size
	var w := _bubble.get_minimum_size()
	var sp := cam.unproject_position(_bubble_pos) * (vs / Vector2(get_viewport().get_visible_rect().size))
	if cam.is_position_behind(_bubble_pos):
		sp = Vector2(vs.x * 0.5, vs.y * 0.62)      # người nói đã ở sau lưng
	_bubble.position = Vector2(clamp(sp.x - w.x * 0.5, 30.0, vs.x - w.x - 30.0), clamp(sp.y - w.y, 210.0, vs.y - 320.0))
	_bubble.modulate.a = clamp(_bubble_t * 3.0, 0.0, 1.0)
func _update_way() -> void:
	way_label.visible = false
	if waypoint == null or not waypoint.visible:
		return
	var d := bike.position.distance_to(waypoint.position)
	if d < 5.0:
		return
	way_label.modulate = UIKit.TEAL if waypoint.kind == "drop" else UIKit.GOLD
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := waypoint.position + Vector3.UP * 2.7
	var vs := root.size
	var sp := cam.unproject_position(p) * (vs / Vector2(get_viewport().get_visible_rect().size))
	var behind := cam.is_position_behind(p)
	if not behind and sp.x > 60.0 and sp.x < vs.x - 60.0:
		way_label.text = "%s · %s" % [waypoint.title, _dist_text(d)]
		way_label.size = Vector2.ZERO
		way_label.position = Vector2(clamp(sp.x - way_label.get_minimum_size().x * 0.5, 20.0, vs.x - 340.0), clamp(sp.y - 44.0, 150.0, vs.y - 330.0))
		way_label.visible = true
		return
	if d > 140.0:
		return
	var rel := cam.global_transform.basis.inverse() * (p - cam.global_position)
	var right := rel.x > 0.0
	var what := "Khách" if waypoint.kind == "pickup" else "Điểm dừng"
	way_label.text = ("%s %s →" if right else "← %s %s") % [what, _dist_text(d)]
	way_label.visible = true
	way_label.position = Vector2(vs.x - 330.0 if right else 40.0, vs.y * 0.42)
func _dist_text(d: float) -> String:
	if d >= 1000.0:
		return "%.1f km" % (d / 1000.0)
	return "%d m" % int(round(d / 10.0) * 10)
func _unhandled_input(event: InputEvent) -> void:
	if _choice_active and not chat_panel.visible:
		for k in _choices.size():
			if k < 4 and event.is_action_pressed("pick_%d" % (k + 1)):
				_pick(k)
				return
		if Inputs.arrows_mode and event is InputEventKey and not event.is_action_pressed("reply_ok"):
			return    # mũi tên đang dùng để lái
		if event.is_action_pressed("reply_prev"):
			_choice_sel = (_choice_sel - 1 + _choices.size()) % _choices.size()
			_highlight()
		elif event.is_action_pressed("reply_next"):
			_choice_sel = (_choice_sel + 1) % _choices.size()
			_highlight()
		elif event.is_action_pressed("reply_ok"):
			_pick(_choice_sel)
		elif event.is_action_pressed("reply_1"):
			_pick(0)
		elif event.is_action_pressed("reply_3") and _choices.size() >= 2:
			_pick(_choices.size() - 1)
	elif sub_panel.visible and not chat_panel.visible and event.is_action_pressed("reply_ok"):
		if _typer and not _typer.done():
			_typer.finish()
		else:
			skip_line.emit()
func say(who: String, text: String, tags: Array = [], hold: float = 0.0, clip_len: float = 0.0) -> void:
	sub_panel.visible = true
	sub_text.remove_theme_font_size_override("font_size")
	sub_text.modulate = Color.WHITE
	sub_name.text = who
	sub_text.text = text
	_typer = Typer.new(text, clip_len)
	sub_text.visible_characters = _typer.step(0.0)
	_sub_hide_t = maxf(hold if hold > 0.0 else 4.0 + text.length() * 0.055, _typer.duration + 3.0)
	last_line = {"text": text, "who": who, "tags": tags}
	if "--log" in OS.get_cmdline_user_args():
		print("[say] %s: %s" % [who, text])
func narrate(text: String, tags: Array = []) -> void:
	Voice.stop()
	say("", text, tags, 3.5 + text.length() * 0.05, Voice.narrate(text))
	sub_name.text = "…"
func note(text: String, tags: Array = []) -> void:
	Voice.stop()
	say("", text, tags, 2.6 + text.length() * 0.045)
	_typer = null
	sub_text.visible_characters = -1
	sub_text.add_theme_font_size_override("font_size", 19)
	sub_text.modulate = Color(1, 0.94, 0.84, 0.82)
func typing_time() -> float:
	return _typer.duration + 0.9 if _typer else 0.0
func hide_sub() -> void:
	sub_panel.visible = false
func show_choices(options: Array, timeout: float) -> void:
	UIKit.clear(choices_box)
	_choices = options
	_choice_sel = 0
	for i in options.size():
		var idx := i
		var b := UIKit.button("%d. %s" % [i + 1, options[i]], func(): _pick(idx), 19)
		b.focus_mode = Control.FOCUS_NONE
		choices_box.add_child(b)
	_choice_total = timeout
	_choice_time = timeout
	_choice_active = true
	_held = 0.0
	Inputs.choice_open = true
	choice_hint.text = "Trả lời: phím 1 2 3, hoặc bấm chuột" if Inputs.arrows_mode else "Trả lời: phím 1 2 3, hoặc ↑ ↓ rồi Space, hoặc bấm chuột"
	choices_panel.visible = true
	if "--log" in OS.get_cmdline_user_args():
		print("[choices] ", options)
	_highlight()
func _highlight() -> void:
	for i in choices_box.get_child_count():
		var b: Button = choices_box.get_child(i)
		b.add_theme_stylebox_override("normal", UIKit.box(Color(0.82, 0.13, 0.16, 0.6) if i == _choice_sel else Color(1, 1, 1, 0.08), 10, UIKit.GOLD if i == _choice_sel else Color(1, 1, 1, 0.14)))
func _pick(i: int) -> void:
	if not _choice_active:
		return
	_choice_active = false
	Inputs.choice_open = false
	choices_panel.visible = false
	choice_made.emit(i)
func cancel_choices() -> void:
	_choice_active = false
	Inputs.choice_open = false
	choices_panel.visible = false
func choices_open() -> bool:
	return _choice_active
func open_chat(suggestions: Array) -> void:
	chat_panel.visible = true
	Inputs.typing = true
	chat_edit.text = ""
	chat_edit.grab_focus()
	UIKit.clear(chat_sugg)
	for sgt in suggestions:
		var t: String = sgt
		var b := UIKit.button(t, func(): chat_submitted.emit(t), 16)
		b.custom_minimum_size = Vector2(0, 40)
		b.focus_mode = Control.FOCUS_NONE
		chat_sugg.add_child(b)
func close_chat() -> void:
	chat_panel.visible = false
	Inputs.typing = false
	chat_edit.release_focus()
func chat_open() -> bool:
	return chat_panel.visible
func flash_lock(text: String) -> void:
	chat_lock_label.text = text
	var tw := create_tween()
	chat_lock_label.modulate.a = 1.0
	tw.tween_interval(2.0)
	tw.tween_property(chat_lock_label, "modulate:a", 0.0, 0.6)
func toast(text: String, col: Color = UIKit.INK) -> void:
	var p := UIKit.panel(Color(0.08, 0.05, 0.06, 0.85), 12, 12)
	var l := UIKit.label(text, 19, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	toast_box.add_child(p)
	var tw := create_tween()
	tw.tween_interval(3.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)
	while toast_box.get_child_count() > 4:
		toast_box.get_child(0).queue_free()
		break
#== Loader
class_name Loader
extends CanvasLayer
const TIPS := ["Dừng trong vòng sáng là khách tự lên xe.", "Mệt thì tấp vào quán trà đá ven đường, ngồi một lát là khỏe lại.",
	"Giữ S hoặc mũi tên xuống khi xe đã đứng yên để lùi.", "Nhấn N khi khách đang nói để ghi câu ấy vào sổ tay.",
	"Chạy êm vài cuốc là phố quên những lần va quệt.", "Vòng hồng bên đường là có người đang gọi bạn.", "Nhấn M để xem bản đồ lớn."]
static var _tip := -1
var busy := false
static var force := false      # để đo thử cả khi không có màn hình
var _root: Control
var _text: Label
var _tip_l: Label
var _bar: ProgressBar
func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.theme = UIKit.init_theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color("#150e10")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	var v := UIKit.vbox(14)
	_root.add_child(UIKit.center(v, 520))
	var t := UIKit.label("CHẠY TẾT", 60, Color("#ff4b3e"), true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	_text = UIKit.label("", 22)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_text)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.custom_minimum_size = Vector2(520, 10)
	_bar.add_theme_stylebox_override("background", UIKit.box(Color(1, 1, 1, 0.12), 5, Color(0, 0, 0, 0), 0, 0))
	_bar.add_theme_stylebox_override("fill", UIKit.box(UIKit.GOLD, 5, Color(0, 0, 0, 0), 0, 0))
	v.add_child(_bar)
	_tip_l = UIKit.label("", 19, UIKit.MUTED)
	_tip_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_l.custom_minimum_size = Vector2(520, 60)
	_tip_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_tip_l)
static func instant() -> bool:
	return DisplayServer.get_name() == "headless" and not force
func _input(_e: InputEvent) -> void:
	if busy:
		get_viewport().set_input_as_handled()
func begin(text: String) -> void:
	busy = true
	_tip = (_tip + 1) % TIPS.size() if _tip >= 0 else randi() % TIPS.size()
	_tip_l.text = TIPS[_tip]
	_text.text = text
	_bar.value = 0.0
	_root.modulate.a = 1.0
	_root.visible = true
	get_viewport().disable_3d = true      # cảnh phía sau đang bị che: khỏi vẽ, dành máy cho việc dựng
	for i in 2:      # chờ cho màn này hiện lên thật rồi mới làm việc nặng
		await get_tree().process_frame
func progress(v: float) -> void:
	_bar.value = maxf(_bar.value, v)
func done() -> void:
	progress(1.0)
	get_viewport().disable_3d = false
	for i in 3:
		await get_tree().process_frame
	busy = false
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func(): _root.visible = busy)
func city(c: CityBuilder, tet: TetDecor, at: Vector3, from: float = 0.0) -> void:
	c.update_stream(at)
	var total := maxi(1, c.pending_count())
	while c.busy_within(at, c.load_r * 0.82):
		c.build_next(40.0)
		progress(lerpf(from, 0.97, 1.0 - float(c.pending_count()) / total))
		await get_tree().process_frame
	tet.flush()
#== Minimap
class_name Minimap
extends Control
var map: CityMap
var bike: Bike
var gps: GPS
var traffic: Traffic
var big := false
var radius_m := 230.0
var native := false          # bản Rust tự vẽ bản đồ nhỏ, kịch bản chỉ vẽ bản đồ lớn
var pumps: Array = []        # cây xăng (bản Rust)
var markers: Array = []      # [{pos, color, label}]
var _t := 0.0
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
func _process(delta: float) -> void:
	_t += delta
	if _t > (0.1 if not big else 0.25):
		_t = 0.0
		queue_redraw()
func _to_screen(p: Vector3) -> Vector2:
	var c := size * 0.5
	if big:
		var bounds := Rect2(-920, -1480, 2280, 2240)
		var sc: float = min(size.x / bounds.size.x, size.y / bounds.size.y) * 0.96
		var off := c - (bounds.position + bounds.size * 0.5) * sc
		return Vector2(p.x, p.z) * sc + off
	var d := Vector2(p.x - bike.position.x, p.z - bike.position.z)
	var f := Vector2(sin(bike.yaw), cos(bike.yaw))
	var rt := Vector2(-cos(bike.yaw), sin(bike.yaw))
	var scale_px := (size.x * 0.5) / radius_m
	return c + Vector2(d.dot(rt), -d.dot(f)) * scale_px
func _draw() -> void:
	if map == null or bike == null or (native and not big):
		return
	var c := size * 0.5
	var r := size.x * 0.5
	if not big:
		draw_circle(c, r, Color(0.08, 0.07, 0.08, 0.88))
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#141012"))
	var known := Game.known_alleys_dict()
	var water_col := Color("#4b3c30") if not big else Color("#5a4636")
	var rv := PackedVector2Array()
	for p in CityMap.RIVER:
		rv.append(_to_screen(Vector3(p.x, 0, p.y)))
	var px_per_m: float = (size.x * 0.5 / radius_m) if not big else (_to_screen(Vector3(100, 0, 0)).x - _to_screen(Vector3.ZERO).x) / 100.0
	var rw: float = CityMap.RIVER_W * px_per_m
	_polyline_clip(rv, water_col, rw, c, r)
	for l in CityMap.LAKES:
		var lc := _to_screen(Vector3(l.c.x, 0, l.c.y))
		var lr: float = (_to_screen(Vector3(l.c.x + l.r.x, 0, l.c.y)) - lc).length()
		if big or lc.distance_to(c) < r + lr:
			if big or lc.distance_to(c) + lr < r:
				draw_circle(lc, lr, Color("#3c5a50"))
			else:                  # cắt phần hồ tràn ra ngoài vòng bản đồ
				for poly in Geometry2D.intersect_polygons(_disc(lc, lr), _disc(c, r - 1.0)):
					draw_colored_polygon(poly, Color("#3c5a50"))
	for e in map.edges.size():
		var ed: Dictionary = map.edges[e]
		if ed.hidden and not known.has(e):
			continue
		var a := _to_screen(map.nodes[ed.a])
		var b := _to_screen(map.nodes[ed.b])
		if not big and a.distance_to(c) > r + 60 and b.distance_to(c) > r + 60:
			continue
		var w := 6.0 if ed.kind == CityMap.Kind.MAIN else (4.0 if ed.kind == CityMap.Kind.STREET else 2.5)
		if big:
			w *= 0.45
		var col := Color("#cfc6b8") if ed.kind != CityMap.Kind.ALLEY else Color("#b48f5a")
		if ed.kind == CityMap.Kind.BRIDGE:
			col = Color("#e0b070")
		var cg := traffic.congestion(e) if traffic else 0.0
		if cg > 0.45:
			col = col.lerp(Color("#e04040"), clamp((cg - 0.45) * 2.0, 0.0, 1.0))
		_line_clip(a, b, col, w, c, r)
		if ed.oneway != 0 and not big:
			var mid := (a + b) * 0.5
			if mid.distance_to(c) < r - 8:
				var fwd := (b - a).normalized() if map.can_travel(e, ed.a) else (a - b).normalized()
				draw_line(mid - fwd * 6 + fwd.orthogonal() * 4, mid, Color("#202020"), 2)
				draw_line(mid - fwd * 6 - fwd.orthogonal() * 4, mid, Color("#202020"), 2)
	if gps and gps.active and gps.route.size() > 1:
		for i in range(gps._seg, gps.route.size() - 1):
			_line_clip(_to_screen(gps.route[i]), _to_screen(gps.route[i + 1]), UIKit.TEAL, 6.0 if not big else 4.0, c, r)
	for m in markers:
		var p := _to_screen(m.pos)
		if not big and p.distance_to(c) > r - 10:
			p = c + (p - c).normalized() * (r - 10)
		draw_circle(p, 9.0 if not big else 7.0, Color.BLACK)
		draw_circle(p, 7.0 if not big else 5.0, m.color)
	for q in pumps:
		var p := _to_screen(q)
		if big or p.distance_to(c) < r - 8:
			draw_circle(p, 6.0, Color.BLACK)
			draw_circle(p, 4.5, Color("#ff4030"))
	if big:
		var f := UIKit.font_bold
		for id in CityMap.LANDMARKS:
			var lm: Dictionary = CityMap.LANDMARKS[id]
			if lm.kind in ["plain"]:
				continue
			var p := _to_screen(map.curb_of(id).road)
			draw_circle(p, 4.0, UIKit.GOLD)
			draw_string_outline(f, p + Vector2(7, 5), lm.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color.BLACK)
			draw_string(f, p + Vector2(7, 5), lm.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UIKit.INK)
		for d in CityMap.DISTRICTS:
			var p2 := _to_screen(Vector3(d.rect.get_center().x, 0, d.rect.get_center().y))
			draw_string(UIKit.font_regular, p2, d.name.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, -1, 13, Color(1, 1, 1, 0.25))
	var pp := _to_screen(bike.position)
	var fs := Vector2(0, -1) if not big else Vector2(sin(bike.yaw), cos(bike.yaw))
	var ps := fs.orthogonal()
	draw_colored_polygon(PackedVector2Array([pp + fs * 13, pp - fs * 9 + ps * 8, pp - fs * 4, pp - fs * 9 - ps * 8]), UIKit.GOLD)
	if not big:
		draw_arc(c, r - 1, 0, TAU, 64, Color(1, 1, 1, 0.5), 2.0, true)
func _disc(o: Vector2, rad: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 40:
		out.append(o + Vector2.from_angle(TAU * i / 40.0) * rad)
	return out
func _line_clip(a: Vector2, b: Vector2, col: Color, w: float, c: Vector2, r: float) -> void:
	if big:
		draw_line(a, b, col, w, true)
		return
	var res := _clip_seg(a, b, c, r - 2)
	if res.size() == 2:
		draw_line(res[0], res[1], col, w, true)
func _polyline_clip(pts: PackedVector2Array, col: Color, w: float, c: Vector2, r: float) -> void:
	for i in pts.size() - 1:
		_line_clip(pts[i], pts[i + 1], col, w, c, r)
func _clip_seg(a: Vector2, b: Vector2, c: Vector2, r: float) -> Array:
	var ina := a.distance_to(c) <= r
	var inb := b.distance_to(c) <= r
	if ina and inb:
		return [a, b]
	var d := b - a
	var f := a - c
	var A := d.dot(d)
	var B := 2.0 * f.dot(d)
	var C := f.dot(f) - r * r
	var disc := B * B - 4.0 * A * C
	if disc < 0.0 or A < 0.0001:
		return []
	disc = sqrt(disc)
	var t1 := (-B - disc) / (2.0 * A)
	var t2 := (-B + disc) / (2.0 * A)
	var s: float = max(0.0, t1)
	var e: float = min(1.0, t2)
	if s >= e:
		return []
	return [a + d * s, a + d * e]
#== MirrorFace
class_name MirrorFace
extends Control
var mood := 0.0          # -1 khó chịu .. 1 rất vui
var _shown := 0.0
var wince := 0.0         # nhăn mặt khi xóc
var skin := Color("#d39f78")
var hair := Color("#1d1a19")
var shirt := Color("#c0392b")
var older := false
var female := false
var hat := ""            # "" | "non" | "helmet"
var label_text := ""
var _cue := ""           # cử chỉ đang diễn: phone, ring, buzz, laugh, cry, away, nod, sing, sneeze
var _cue_t := 0.0
func _process(delta: float) -> void:
	_shown = lerp(_shown, mood, 1.0 - exp(-delta * 3.0))
	wince = move_toward(wince, 0.0, delta * 1.5)
	_cue_t = maxf(0.0, _cue_t - delta)
	queue_redraw()
func act(cue: String) -> void:
	_cue = cue
	_cue_t = 0.0 if cue == "" else (1.4 if cue == "sneeze" else 4.0)
func react(amount: float) -> void:
	wince = clamp(wince + amount, 0.0, 1.0)
func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2(4, 4), Vector2(w - 8, h - 8)), Color("#101012"), true)
	var inner := Rect2(Vector2(10, 10), Vector2(w - 20, h - 20))
	draw_rect(inner, Color("#7f97a8").lerp(Color("#30353b"), 0.4), true)
	draw_line(Vector2(w * 0.08, h * 0.9), Vector2(w * 0.22, h * 0.15), Color(1, 1, 1, 0.12), 6)
	var c := Vector2(w * 0.5, h * 0.58)
	var cue := _cue if _cue_t > 0.0 else ""
	var k := minf(1.0, _cue_t * 2.0)
	var tm := Time.get_ticks_msec() * 0.001
	var look := Vector2.ZERO          # mắt và mặt hướng về đâu
	match cue:
		"phone", "ring", "buzz": look = Vector2(0.25, 0.5) * k
		"away": look = Vector2(-0.9, 0.05) * k
		"laugh": c.y += sin(tm * 22.0) * 2.0 * k
		"cry":
			look = Vector2(-0.3, 0.55) * k
			c.y += sin(tm * 15.0) * 1.2 * k
		"nod": c.y += sin(tm * 8.0) * 4.0 * k
		"sing":
			c.x += sin(tm * 3.0) * 5.0 * k
		"sneeze": c.y += (6.0 if _cue_t < 0.7 else -4.0) * k
	c += look * Vector2(h * 0.09, h * 0.07)
	var floor_y := h - 10.0
	var body := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		body.append(Vector2(c.x + cos(a) * h * 0.52, minf(floor_y, c.y + h * 0.56 + sin(a) * h * 0.36)))
	draw_colored_polygon(body, shirt)
	var r := h * 0.25
	if female:      # tóc dài buông hai bên
		draw_rect(Rect2(c + Vector2(-r * 1.12, -r * 0.3), Vector2(r * 2.24, minf(r * 1.7, floor_y - c.y + r * 0.3))), hair)
	draw_circle(c, r, skin)
	if hat == "helmet":
		var dome := PackedVector2Array()
		for i in 17:
			var a := PI + PI * i / 16.0
			dome.append(c + Vector2(cos(a) * r * 1.16, -r * 0.30 + sin(a) * r * 1.02))
		draw_colored_polygon(dome, Color("#efefef"))
		draw_line(c + Vector2(-r * 0.6, -r * 0.95), c + Vector2(r * 0.6, -r * 0.95), Color("#c8322b"), r * 0.14)
		draw_line(c + Vector2(-r * 1.16, -r * 0.34), c + Vector2(r * 1.16, -r * 0.34), Color("#c9ccd0"), r * 0.13)
		for s in [-1.0, 1.0]:
			draw_line(c + Vector2(s * r * 0.95, -r * 0.3), c + Vector2(s * r * 0.45, r * 0.92), Color("#2a2a2e"), 2.5)
	elif hat == "non":
		draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.9, -r * 0.5), c + Vector2(r * 1.9, -r * 0.5), c + Vector2(0, -r * 1.8)]), Color("#e7d9a8"))
	else:
		draw_circle(c + Vector2(0, -r * 0.45), r * 0.92, hair)
		draw_circle(c, r * 0.86, skin)
	var m := lerpf(_shown, {"laugh": 1.0, "cry": -0.8, "sing": 0.5}.get(cue, _shown), k)
	var fc := look * r * 0.3
	var ey := c.y - r * 0.12 + fc.y
	var sq := 0.35 if wince > 0.2 or cue in ["laugh", "sneeze"] else 1.0
	for s in [-1.0, 1.0]:
		var ex = c.x + s * r * 0.38 + fc.x
		if cue == "cry":
			draw_circle(Vector2(ex, ey + r * (0.2 + fmod(tm + s, 1.0) * 0.45)), 2.2, Color(0.75, 0.88, 1.0, 0.8))
		draw_line(Vector2(ex - r * 0.16, ey), Vector2(ex + r * 0.16, ey), Color("#201812"), 3.0 * sq + 1.0)
		var brow := 0.7 if cue == "cry" else minf(m, 0.0)      # bực thì nhíu vào trong, khóc thì xếch lên
		var tilt = -brow * 0.18 * s + (wince * 0.2 * s)
		draw_line(Vector2(ex - r * 0.2, ey - r * 0.26 + tilt * r), Vector2(ex + r * 0.2, ey - r * 0.26 - tilt * r), Color("#2a211b"), 2.5)
	var my := c.y + r * 0.42
	var pts := PackedVector2Array()
	for i in 9:
		var t := (i / 8.0) * 2.0 - 1.0
		pts.append(Vector2(c.x + fc.x + t * r * 0.36, my + fc.y + (1.0 - t * t) * m * r * 0.22 + wince * 2.0))
	draw_polyline(pts, Color("#6a2a22"), 3.0, true)
	if cue in ["laugh", "sing"]:
		draw_circle(Vector2(c.x + fc.x, my + r * 0.08), r * (0.12 + 0.06 * sin(tm * 12.0)), Color("#6a2a22"))
	if cue in ["phone", "ring", "buzz"]:
		var ph := Vector2(w * 0.5 + r * 1.35, h * 0.72 + (sin(tm * 60.0) * 1.5 if cue != "phone" else 0.0))
		draw_circle(ph, r * 0.8, Color(0.6, 0.8, 1.0, 0.16 * k))
		draw_circle(ph + Vector2(0, r * 0.55), r * 0.3, skin)
		draw_rect(Rect2(ph - Vector2(r * 0.24, r * 0.42), Vector2(r * 0.48, r * 0.84)), Color("#15161a"))
		draw_rect(Rect2(ph - Vector2(r * 0.18, r * 0.34), Vector2(r * 0.36, r * 0.66)), Color("#9cc9ff"))
	if older:
		draw_line(c + Vector2(-r * 0.5, r * 0.2), c + Vector2(-r * 0.3, r * 0.3), Color(0, 0, 0, 0.25), 1.5)
		draw_line(c + Vector2(r * 0.5, r * 0.2), c + Vector2(r * 0.3, r * 0.3), Color(0, 0, 0, 0.25), 1.5)
	draw_rect(Rect2(Vector2(4, 4), Vector2(w - 8, h - 8)), Color("#2a2a2e"), false, 5.0)
#== PhoneFeed
class_name PhoneFeed
extends CanvasLayer
const W := 336.0
const H := 470.0
const COLORS := {"tin": Color("#2f9e5b"), "vi": Color("#1f7ac2"), "cuoc": Color("#e8711a")}
const LETTER := {"tin": "✉", "vi": "₫", "cuoc": "X"}
var _root: Control
var _body: PanelContainer
var _cards: VBoxContainer
var _clock: Label
var _queue: Array = []
var _gap := 0.0
var _hold := 0.0
var _shake := 0.0
var _y := 40.0           # độ trồi lên hiện tại
var shown := 0           # đếm thông báo, cho bài kiểm tra
func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UIKit.init_theme()
	add_child(_root)
	_body = PanelContainer.new()
	var st := UIKit.box(Color("#1c2230"), 40, Color("#08090c"), 9, 18)
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 14
	_body.add_theme_stylebox_override("panel", st)
	_body.custom_minimum_size = Vector2(W, H)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.anchor_top = 1.0
	_body.anchor_bottom = 1.0
	_root.add_child(_body)
	var v := UIKit.vbox(6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(v)
	_clock = UIKit.label("06:30", 26, Color.WHITE, true)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_clock)
	_cards = UIKit.vbox(7)
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_cards)
	Game.message_in.connect(func(x): push("tin", x.from, x.text))
	Game.money_changed.connect(func(v2, why): push("vi", ("+" if v2 > 0 else "−") + Game.fmt_money(absi(v2)), "%s. Số dư ví: %s" % [why, Game.fmt_money(Game.s.money)]))
	_body.visible = false
func push(kind: String, title: String, text: String) -> void:
	_queue.append([kind, title, text])
func clear() -> void:
	_queue.clear()
	_hold = 0.0
func _card(kind: String, title: String, text: String) -> void:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UIKit.box(Color(0.97, 0.96, 0.94, 0.95), 16, Color(0, 0, 0, 0), 0, 10))
	var h := UIKit.hbox(9)
	p.add_child(h)
	var ic := PanelContainer.new()
	ic.add_theme_stylebox_override("panel", UIKit.box(COLORS[kind], 10, Color(0, 0, 0, 0), 0, 0))
	ic.custom_minimum_size = Vector2(36, 36)
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var il := UIKit.label(LETTER[kind], 20, Color.WHITE, true)
	il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	il.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ic.add_child(il)
	h.add_child(ic)
	var v := UIKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var col := Color("#1d1a1a")
	if kind == "vi":
		col = Color("#1a7f43") if title.begins_with("+") else Color("#b3261e")
	var tl := UIKit.label(title, 17, col, true)
	tl.autowrap_mode = TextServer.AUTOWRAP_OFF
	tl.clip_text = true
	v.add_child(tl)
	var b := UIKit.label(text, 15, Color("#3b3535"))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.max_lines_visible = 3
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(b)
	_cards.add_child(p)
	_cards.move_child(p, 0)
	p.modulate.a = 0.0
	create_tween().tween_property(p, "modulate:a", 1.0, 0.25)
	while _cards.get_child_count() > 3:
		var old := _cards.get_child(_cards.get_child_count() - 1)
		_cards.remove_child(old)
		old.queue_free()
func _process(delta: float) -> void:
	delta /= maxf(0.05, Engine.time_scale)
	_gap -= delta
	_hold -= delta
	_shake = maxf(0.0, _shake - delta)
	if _gap <= 0.0 and not _queue.is_empty():
		var q: Array = _queue.pop_front()
		if _hold <= -0.5:
			UIKit.clear(_cards)
		_card(q[0], q[1], q[2])
		shown += 1
		_gap = 1.3
		_hold = 5.5
		_shake = 0.45
		_clock.text = Game.clock_text()
		Sfx.play("buzz", -9.0)
		Sfx.play("coin" if q[0] == "vi" and q[1].begins_with("+") else "msg", -11.0)
	var up := clampf(_cards.get_combined_minimum_size().y + 84.0, 180.0, H - 26.0) if _hold > 0.0 else -40.0
	_y = lerpf(_y, up, 1.0 - exp(-delta * 7.0))
	_body.visible = _y > -20.0
	var sh := sin(Time.get_ticks_msec() * 0.09) * 5.0 if _shake > 0.0 else 0.0
	_body.offset_left = 26.0 + sh
	_body.offset_right = 26.0 + W + sh
	_body.offset_top = -_y
	_body.offset_bottom = -_y + H
#== RoomUI
class_name RoomUI
extends Control
signal picked(i: int)
const REACH := 0.8
var m: Node
var spots: Array = []            # [{text, p: chỗ đặt nhãn, at: chỗ đứng, yaw, cb}]
var busy := false                # đang diễn: không đi được
var _btns: Array = []
var _goal := -1
var _stuck := 0.0
var _near := -1
var _cap: PanelContainer
var _cap_l: Label
var _ty: Typer
var _skip := false
var _opts: VBoxContainer
var _ask_n := 0
var _bar: ProgressBar
var _info: Label
var _hint: Label
var seated := false              # ngồi tại chỗ: chọn việc bằng mũi tên, không đi lại
var _name: Label
var _note: Label
var _note_tw: Tween
func setup(main: Node, title: String = "") -> RoomUI:
	m = main
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.clear(m.screens.root)
	m.screens.root.add_child(self)
	m.screens.current = "room"
	var p := UIKit.panel(Color(0.09, 0.055, 0.065, 0.78), 16, 16)
	p.position = Vector2(22, 92)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	var v := UIKit.vbox(4)
	p.add_child(v)
	var t := UIKit.label((title if title != "" else "Phòng 204") + " · " + Game.day_label(), 20, UIKit.GOLD, true)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(t)
	_info = UIKit.label("", 17)
	_info.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(_info)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(230, 10)
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("background", UIKit.box(Color(1, 1, 1, 0.12), 5, Color(0, 0, 0, 0), 0, 0))
	_bar.add_theme_stylebox_override("fill", UIKit.box(UIKit.GREEN, 5, Color(0, 0, 0, 0), 0, 0))
	v.add_child(_bar)
	_hint = UIKit.label("WASD hoặc mũi tên: đi lại   ·   E: làm   ·   hoặc bấm chuột vào nhãn", 16, UIKit.MUTED)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -42
	_hint.offset_bottom = -14
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)
	_cap = UIKit.panel(Color(0.09, 0.055, 0.065, 0.86), 18, 20)
	_cap.anchor_left = 0.5
	_cap.anchor_right = 0.5
	_cap.anchor_top = 1.0
	_cap.anchor_bottom = 1.0
	_cap.offset_left = -520
	_cap.offset_right = 520
	_cap.offset_top = -60
	_cap.offset_bottom = -60
	_cap.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_cap.visible = false
	add_child(_cap)
	var cv := UIKit.vbox(10)
	_cap.add_child(cv)
	_name = UIKit.label("", 19, UIKit.GOLD, true)
	_name.visible = false
	cv.add_child(_name)
	_cap_l = UIKit.label("", 22)
	_cap_l.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	cv.add_child(_cap_l)
	_opts = UIKit.vbox(8)
	cv.add_child(_opts)
	_note = UIKit.label("", 21, Color("#f6e9d0"))
	_note.anchor_left = 0.5
	_note.anchor_right = 0.5
	_note.offset_left = -380
	_note.offset_right = 380
	_note.offset_top = 40
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_theme_constant_override("outline_size", 8)
	_note.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.modulate.a = 0.0
	add_child(_note)
	return self
func set_spots(list: Array) -> void:
	for b in _btns:
		b.queue_free()
	_btns.clear()
	spots = list
	_goal = -1
	_near = -1
	for i in spots.size():
		var k := i
		var b := UIKit.button(spots[i].text, func(): _go(k), 21)
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.autowrap_mode = TextServer.AUTOWRAP_OFF
		b.add_theme_stylebox_override("normal", UIKit.box(Color(0.08, 0.05, 0.06, 0.82), 20, Color(1, 1, 1, 0.25), 2, 9))
		b.add_theme_stylebox_override("hover", UIKit.box(Color(0.5, 0.1, 0.12, 0.95), 20, UIKit.GOLD, 2, 9))
		b.custom_minimum_size = Vector2.ZERO
		b.visible = false
		add_child(b)
		move_child(b, 0)
		_btns.append(b)
func _go(i: int) -> void:
	if busy:
		return
	_goal = i
	_stuck = 0.0
func _process(delta: float) -> void:
	if m.stage.me == null:
		return
	_info.text = "Sức %d (%s)" % [int(Game.s.energy), Game.energy_word()]
	if seated:
		_hint.text = "Mũi tên hoặc A D: chọn việc   ·   E: làm   ·   hoặc bấm chuột vào nhãn"
	_bar.value = Game.s.energy
	(_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Game.energy_color()
	if _ty:
		_cap_l.visible_characters = _ty.step(delta / maxf(0.05, Engine.time_scale))
	_hint.visible = not busy
	for i in _btns.size():
		var b: Button = _btns[i]
		b.visible = not busy
		if busy:
			continue
		var q: Vector2 = m.stage.screen_pos(spots[i].p) * get_viewport_rect().size / Vector2(get_viewport().get_visible_rect().size)
		b.reset_size()
		b.position = Vector2(clampf(q.x - b.size.x * 0.5, 12, size.x - b.size.x - 12), clampf(q.y - b.size.y * 0.5, 12, size.y - b.size.y - 60))
		b.modulate = UIKit.GOLD.lerp(Color.WHITE, 0.45) if i == _near else Color.WHITE
		b.text = ("[E]  " if i == _near else "") + spots[i].text
	if busy:
		return
	if seated:
		if _goal >= 0:
			_act(_goal)
		return
	var me: StageActor = m.stage.me
	var dir := Vector3(Input.get_axis("steer_left", "steer_right") + Input.get_axis("arrow_left", "arrow_right"), 0, Input.get_axis("throttle", "brake") + Input.get_axis("arrow_up", "arrow_down"))
	if dir.length() > 0.2:
		_goal = -1
	elif _goal >= 0:
		dir = spots[_goal].at - me.position
		dir.y = 0.0
		_stuck += delta
		if dir.length() < 0.12 or _stuck > 3.5:
			_act(_goal)
			return
		dir = dir.normalized()
	if dir.length() > 0.2 and m.stage.sitting():
		m.stage.set_me({"pose": "stand", "anim": "stand"})
		me = m.stage.me
	if not m.stage.sitting():
		m.stage.move_me(dir, delta)
	_near = -1
	var best := REACH
	for i in spots.size():
		var d := Vector2(spots[i].at.x - me.position.x, spots[i].at.z - me.position.z).length()
		if d < best:
			best = d
			_near = i
func _act(i: int) -> void:
	_goal = -1
	busy = true
	var s: Dictionary = spots[i]
	if seated:
		s.cb.call()
		return
	if m.stage.sitting():
		m.stage.set_me({"pose": "stand", "anim": "stand"})
	m.stage.me.anim = "stand"
	if s.has("yaw"):
		m.stage.me.rotation.y = s.yaw
	s.cb.call()
func _unhandled_input(event: InputEvent) -> void:
	if _ask_n > 0 and event is InputEventKey and event.pressed and not event.echo:
		var d: int = event.physical_keycode - KEY_1
		if d >= 0 and d < _ask_n:
			picked.emit(d)
			get_viewport().set_input_as_handled()
			return
	if seated and not busy and not spots.is_empty():
		var step := 0
		for a in ["steer_right", "arrow_right", "arrow_down"]:
			if event.is_action_pressed(a): step = 1
		for a in ["steer_left", "arrow_left", "arrow_up"]:
			if event.is_action_pressed(a): step = -1
		if step != 0:
			var order := range(spots.size())
			order.sort_custom(func(x, y): return _btns[x].position.x < _btns[y].position.x)
			var at := order.find(_near)
			_near = order[posmod(at + step, order.size())] if at >= 0 else order[0]
			get_viewport().set_input_as_handled()
			return
	var hit: bool = event.is_action_pressed("reply_ok") or event.is_action_pressed("blink_right") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if not hit:
		return
	if busy:
		_skip = true
	elif _near >= 0 and not event is InputEventMouseButton:
		_act(_near)
	else:
		return
	get_viewport().set_input_as_handled()
func show_line(text: String, name: String = "") -> void:
	_ty = null
	_name.text = name
	_name.visible = name != ""
	_cap_l.text = text
	_cap_l.visible = true
	_cap_l.visible_characters = -1
	_cap.visible = true
func timing(label: String, speed: float) -> float:
	show_line(label + "   ·   bấm Space, E hoặc chuột")
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 46)
	_opts.add_child(bar)
	var t := randf() * 0.6
	var got := [-1.0]
	bar.draw.connect(func():
		var w := bar.size.x
		bar.draw_style_box(UIKit.box(Color(1, 1, 1, 0.12), 10, Color(0, 0, 0, 0), 0, 0), Rect2(0, 8, w, 30))
		for z in [[0.65, Color("#a86a1e")], [0.24, Color("#2f9e5b")]]:
			bar.draw_rect(Rect2(w * (0.5 - z[0] * 0.5), 10, w * z[0], 26), z[1])
		bar.draw_rect(Rect2(w * pingpong(t, 1.0) - 4, 2, 8, 42), Color.WHITE))
	var age := 0.0
	_skip = false
	while is_inside_tree():
		await get_tree().process_frame
		var d := get_process_delta_time() / maxf(0.05, Engine.time_scale)
		age += d
		t += d * speed * 1.6
		if not is_instance_valid(bar):
			return 0.0
		bar.queue_redraw()
		if age < 0.3:
			_skip = false
		elif _skip or age > 7.0:
			break
	got[0] = 1.0 - absf(pingpong(t, 1.0) - 0.5) * 2.0
	Sfx.play("tick", 0.0)
	await get_tree().create_timer(0.35, true, false, true).timeout
	bar.queue_free()
	_cap.visible = false
	return got[0]
func prompt(hint: String) -> String:
	_ty = null
	_cap_l.visible = false
	_name.visible = false
	var h := UIKit.hbox(8)
	var e := LineEdit.new()
	e.placeholder_text = hint
	e.max_length = 160
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.add_theme_font_size_override("font_size", 21)
	h.add_child(e)
	h.add_child(UIKit.button("Nói", func(): picked.emit(1), 20))
	h.add_child(UIKit.button("Thôi", func(): picked.emit(0), 20))
	e.text_submitted.connect(func(_t): picked.emit(1))
	_opts.add_child(h)
	_cap.visible = true
	e.grab_focus()
	var ok: int = await picked
	var t := e.text.strip_edges() if ok == 1 else ""
	h.queue_free()
	_cap_l.visible = true
	_cap.visible = false
	return t
func flash() -> void:
	var c := ColorRect.new()
	c.color = Color.WHITE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	var tw := c.create_tween()
	tw.tween_property(c, "modulate:a", 0.0, 0.6)
	tw.tween_callback(c.queue_free)
func say(text: String, who: String = "", name: String = "") -> void:
	_name.text = name
	_name.visible = name != ""
	_cap_l.visible = true
	_cap_l.text = text
	_cap_l.visible_characters = 0
	_cap.visible = true
	_ty = Typer.new(text, Voice.narrate("“%s”" % text if who != "" else text, who))
	_skip = false
	var left := _ty.duration + 0.7
	while left > 0.0 and not _skip and is_inside_tree():
		await get_tree().process_frame
		left -= get_process_delta_time() / maxf(0.05, Engine.time_scale)
	if _skip:
		Voice.stop_narr()
	_ty = null
	_cap_l.visible_characters = -1
func note(text: String, quick: bool = false) -> void:
	var full := clampf(1.1 + text.length() * 0.045, 1.8, 5.5)
	_note.text = text
	_note.modulate.a = 0.0
	if _note_tw: _note_tw.kill()
	_note_tw = _note.create_tween()
	_note_tw.tween_property(_note, "modulate:a", 1.0, 0.25)
	_note_tw.tween_interval(full + (1.2 if quick else 0.2))
	_note_tw.tween_property(_note, "modulate:a", 0.0, 0.5)
	_cap.visible = false
	await wait(minf(full, 1.0) if quick else full)
func quiet() -> void:
	_cap.visible = false
func ask(text: String, options: Array) -> int:
	if text != "":
		await say(text)
	var g := GridContainer.new()      # nhiều việc thì xếp hai cột, đỡ che cảnh
	g.columns = 2 if options.size() > 3 else 1
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	_opts.add_child(g)
	for i in options.size():
		var k := i
		var b := UIKit.button(options[i], func(): picked.emit(k), 20)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(b)
	_cap.visible = true
	if g.get_child_count() > 0:
		g.get_child(0).grab_focus()
	_ask_n = options.size()
	var r: int = await picked
	_ask_n = 0
	for b in _opts.get_children():
		b.queue_free()
	_cap.visible = false
	return r
func wait(sec: float) -> void:
	_skip = false
	while sec > 0.0 and not _skip and is_inside_tree():
		await get_tree().process_frame
		sec -= get_process_delta_time()
#== Screens
class_name Screens
extends CanvasLayer
signal new_game_requested(name: String, home: String, call_idx: int)
signal continue_requested
signal free_requested
signal quit_requested
signal hour_requested(h: float)
signal offer_chosen(offer: Dictionary)
signal phone_closed
signal result_closed(waited: bool)
signal phase_continue
signal end_phase_requested
signal closed
var root: Control
var current := ""
var board: RideBoard
var _tab := 0
var _cards: Array = []          # ba ô cuốc xe đang hiện
var _story: Array = []            # [nhãn, Typer] đang chờ hiện dần
var line_voice := ""                # giọng của người đang nói trong bảng kế tiếp (người va chạm, cảnh sát)
var _who := ""
var _story_after: Array = []      # nút chỉ hiện khi đã kể xong
var _story_scroll: ScrollContainer
var _story_hint: Label
var _lines: Array = []            # mọi nhãn của lượt kể đang chạy
var scene_mode := false           # khung lời nằm dưới, nhìn thấy cảnh phía sau
var cues: Array = []              # việc làm khi bắt đầu kể từng dòng (đổi cảnh, đổi góc máy)
var _cues: Array = []
func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIKit.init_theme()
	add_child(root)
static func _ds(d) -> String:
	return "%d Chạp" % (23 + int(d)) if int(d) < 7 else "30 Tết"
func is_open() -> bool:
	return current != ""
func close() -> void:
	Voice.stop_narr()
	UIKit.clear(root)
	current = ""
	scene_mode = false
	closed.emit()
func _tell(labels: Array, after: Array, scroll: ScrollContainer = null) -> void:
	_story = []
	_who = line_voice
	line_voice = ""
	_lines = labels.duplicate()
	_cues = cues
	cues = []
	for l in labels:
		if scene_mode:
			l.visible = false
		l.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		l.visible_characters = 0
		_story.append([l, null])      # tới lượt mới tạo, cho khớp độ dài giọng đọc
	_story_after = after
	_story_scroll = scroll
	_story_hint = UIKit.label("Nhấn phím bất kỳ để hiện hết", 13 if scene_mode else 16, UIKit.MUTED)
	_story_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_story_hint.offset_left = -300
	_story_hint.offset_right = 300
	_story_hint.offset_top = -25 if scene_mode else -44
	_story_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_story_hint)
	for n in after:
		n.modulate.a = 0.0
		n.visible = not scene_mode
		_set_buttons(n, true)
	if labels.is_empty():
		finish_telling()
func _set_buttons(n: Node, off: bool) -> void:
	if n is Button:
		n.disabled = off
	for c in n.get_children():
		_set_buttons(c, off)
func telling() -> bool:
	return not _story_after.is_empty()
func finish_telling() -> void:
	if is_instance_valid(_story_hint):
		_story_hint.queue_free()
	if not _story.is_empty():      # bấm bỏ qua: hiện lại đủ các dòng, nhảy tới cảnh cuối
		for l in _lines:
			if is_instance_valid(l):
				l.visible = true
				l.visible_characters = -1
				if l.has_meta("bubble"):
					l.get_meta("bubble").visible = true
		for i in range(_cues.size() - 1, -1, -1):
			if _cues[i] != null:
				_cues[i].call()
				break
	_cues = []
	_story = []
	for n in _story_after:
		if is_instance_valid(n):
			n.visible = true
			n.modulate.a = 1.0
			_set_buttons(n, false)
	if _story_after.size() == 1 and is_instance_valid(_story_after[0]) and _story_after[0].is_inside_tree():
		_story_after[0].grab_focus()
	_story_after = []
func _process(delta: float) -> void:
	if not telling():
		return
	if not is_instance_valid(_story_after[0]) or _story_after[0].is_queued_for_deletion():
		_story = []
		_story_after = []
		return
	if _story.is_empty():
		finish_telling()
		return
	var l: Label = _story[0][0]
	if _story[0][1] == null:
		var idx := _lines.find(l)
		if scene_mode:
			l.visible = true
			if idx >= 2:            # như phụ đề: chỉ giữ dòng vừa nói và dòng đang nói
				_lines[idx - 2].visible = false
		if idx < _cues.size() and _cues[idx] != null:
			_cues[idx].call()
			_cues[idx] = null
		_story[0][1] = Typer.new(l.text, Voice.narrate(l.get_meta("say", l.text), _who))
	var ty: Typer = _story[0][1]
	l.visible_characters = ty.step(delta / maxf(0.05, Engine.time_scale))
	if l.has_meta("bubble"):       # bong bóng tin nhắn hiện nguyên câu
		l.visible_characters = -1
		if not l.get_meta("bubble").visible:
			l.get_meta("bubble").visible = true
			Sfx.play("tick", -10.0)
	if _story_scroll and is_instance_valid(_story_scroll):
		_story_scroll.ensure_control_visible(l)
	if ty.done() and (ty.t >= ty.duration + 0.25 or ty.duration == 0.0):
		_story.pop_front()
func _focus_first() -> void:
	for b in root.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and b.is_visible_in_tree() and b.focus_mode == Control.FOCUS_ALL and not b.disabled:
			b.grab_focus()
			return
func _input(event: InputEvent) -> void:
	if telling():
		var key: bool = event is InputEventKey and event.pressed and not event.echo
		var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		var pad: bool = event is InputEventJoypadButton and event.pressed
		if key or click or pad:
			Voice.stop_narr()
			finish_telling()
			get_viewport().set_input_as_handled()
			return
	if current == "" or root.get_viewport().gui_get_focus_owner() != null:
		return
	for a in ["ui_down", "ui_up", "ui_left", "ui_right"]:
		if event.is_action_pressed(a):
			_focus_first()
			get_viewport().set_input_as_handled()
			return
func _unhandled_input(event: InputEvent) -> void:
	if current == "phone" and (event.is_action_pressed("phone") or event.is_action_pressed("pause")):
		_put_phone_away()
	elif current == "notebook" and event.is_action_pressed("notebook"):
		close()
	elif current == "pause" and event.is_action_pressed("pause"):
		close()
	elif current == "result" and event.is_action_pressed("reply_ok"):
		close()
		result_closed.emit(false)
	else:
		return
	get_viewport().set_input_as_handled()
func _scene_sheet(title: String, side: bool = false) -> VBoxContainer:
	UIKit.clear(root)
	scene_mode = true
	var fs := UIKit.fullscreen(Color(0, 0, 0, 0))
	root.add_child(fs)
	var p := UIKit.panel(Color(0.09, 0.055, 0.065, 0.86), 18, 24)
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_bottom = -26
	p.offset_top = -26
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.offset_left = -580
	p.offset_right = 580
	if side:
		p.anchor_left = 0.52
		p.anchor_right = 0.97
		p.offset_left = 0
		p.offset_right = 0
		p.anchor_top = 0.5
		p.anchor_bottom = 0.5
		p.grow_vertical = Control.GROW_DIRECTION_BOTH
	fs.add_child(p)
	var v := UIKit.vbox(9)
	p.add_child(v)
	if title != "":
		v.add_child(UIKit.label(title, 21, UIKit.GOLD, true))
	return v
func _phone_frame(who: String = "", w: float = 640.0) -> VBoxContainer:
	UIKit.clear(root)
	var fs := UIKit.fullscreen(Color(0.03, 0.02, 0.03, 0.55))
	root.add_child(fs)
	var p := PanelContainer.new()
	var st := UIKit.box(Color("#191416"), 48, Color("#07080a"), 14, 26)
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 22
	p.add_theme_stylebox_override("panel", st)
	p.custom_minimum_size.y = 900
	var cc := UIKit.center(p, w)
	fs.add_child(cc)
	p.resized.connect(_fit.bind(cc, p))
	cc.resized.connect(_fit.bind(cc, p))
	var v := UIKit.vbox(12)
	p.add_child(v)
	var bar := UIKit.hbox(8)
	bar.add_child(UIKit.label(Game.clock_text(), 18, UIKit.INK, true))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(gap)
	bar.add_child(UIKit.label("4G   %d%%" % clampi(100 - int(fmod(Game.s.clock, 1440.0) / 17.0), 9, 100), 16, UIKit.MUTED))
	v.add_child(bar)
	if who != "":
		v.add_child(UIKit.label(who, 25, UIKit.GOLD, true))
	return v
func _bubble(text: String, from: String, mine: bool, size: int = 19) -> Array:
	var row := UIKit.vbox(2)
	if from != "" and not mine:
		row.add_child(UIKit.label(from, 15, UIKit.MUTED))
	var h := UIKit.hbox(0)
	row.add_child(h)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color("#2b6fd6") if mine else Color("#3a3033"), 18, Color(0, 0, 0, 0), 0, 14))
	var l := UIKit.label(text, size, Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if text.length() > 34 else TextServer.AUTOWRAP_OFF
	if text.length() > 34:
		l.custom_minimum_size.x = 400
	p.add_child(l)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for n in ([gap, p] if mine else [p, gap]):
		h.add_child(n)
	return [row, l]
func show_chat(title: String, msgs: Array, options: Array, cb: Callable) -> void:
	current = "choice"
	var v := _phone_frame(title)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var lv := UIKit.vbox(12)
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lv)
	v.add_child(sc)
	var told: Array = []
	for x in msgs:
		var b := _bubble(x[1], x[0], false, 20)
		if x[0] == "":      # lời dẫn, không phải tin nhắn
			b[1].get_parent().add_theme_stylebox_override("panel", UIKit.box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, 8))
			b[1].add_theme_color_override("font_color", UIKit.GOLD.lerp(UIKit.MUTED, 0.6))
			b[1].custom_minimum_size.x = 470
		lv.add_child(b[0])
		b[0].visible = false
		b[1].set_meta("bubble", b[0])
		b[1].set_meta("say", x[2] if x.size() > 2 else x[1])
		told.append(b[1])
	var after: Array = []
	for i in options.size():
		var idx: int = i
		var ob := UIKit.button(str(options[i]), func():
			close()
			cb.call(idx), 19)
		v.add_child(ob)
		after.append(ob)
	_tell(told, after, sc)
	for l in told:
		l.get_meta("bubble").visible = false
func show_incoming(who: String, cb: Callable) -> void:
	current = "choice"
	var v := _phone_frame("", 520.0)
	var top := Control.new()
	top.custom_minimum_size.y = 90
	v.add_child(top)
	var av := UIKit.label(who.left(1), 110, Color.WHITE, true)
	av.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	av.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var ap := PanelContainer.new()
	ap.add_theme_stylebox_override("panel", UIKit.box(Color("#a2487a"), 110, Color(0, 0, 0, 0), 0, 0))
	ap.custom_minimum_size = Vector2(220, 220)
	ap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ap.add_child(av)
	v.add_child(ap)
	for q in [[who, 38, UIKit.INK], ["đang gọi video…", 21, UIKit.MUTED]]:
		var l := UIKit.label(q[0], q[1], q[2], q[1] > 30)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap)
	var b := UIKit.button("Nghe máy", func():
		close()
		cb.call(), 25)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size.y = 74
	b.add_theme_stylebox_override("normal", UIKit.box(Color("#2f9e5b"), 37))
	v.add_child(b)
	var tw := ap.create_tween().set_loops()
	tw.tween_callback(func():
		Sfx.play("ring", -7.0)
		Sfx.play("buzz", -10.0))
	tw.tween_property(ap, "modulate", Color(1.35, 1.35, 1.35), 0.35)
	tw.tween_property(ap, "modulate", Color.WHITE, 0.35)
	tw.tween_interval(1.1)
	b.grab_focus.call_deferred()
func _sheet(title: String, width: float = 900.0, bg: Color = UIKit.BG) -> VBoxContainer:
	UIKit.clear(root)
	var fs := UIKit.fullscreen(bg)
	root.add_child(fs)
	var p := UIKit.panel(UIKit.PANEL, 18, 28)
	var v := UIKit.vbox(14)
	p.add_child(v)
	var cc := UIKit.center(p, width)
	fs.add_child(cc)
	p.resized.connect(_fit.bind(cc, p))
	cc.resized.connect(_fit.bind(cc, p))
	if title != "":
		v.add_child(UIKit.label(title, 34, UIKit.GOLD, true))
	return v
func _fit(cc: Control, p: Control) -> void:
	if not is_instance_valid(cc) or not cc.is_inside_tree():
		return
	var room := cc.get_viewport_rect().size - Vector2(40, 32)
	cc.pivot_offset = cc.get_viewport_rect().size * 0.5
	cc.scale = Vector2.ONE * minf(1.0, minf(room.y / maxf(1.0, p.size.y), room.x / maxf(1.0, p.size.x)))
var _adult_ok := false
func _adult() -> bool:
	if not _adult_ok:
		var c := ConfigFile.new()
		if c.load(Gfx.CFG) == OK:
			_adult_ok = bool(c.get_value("game", "adult", false))
	return _adult_ok
func _center_label(text: String, size: int, col: Color = UIKit.INK, bold: bool = false) -> Label:
	var l := UIKit.label(text, size, col, bold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
func show_title(has_save: bool) -> void:
	current = "title"
	var v := _sheet("", 800, Color(0.08, 0.05, 0.055, 0.55))
	var head := UIKit.vbox(2)
	head.add_child(_center_label("CHẠY TẾT", 92, Color("#ff4b3e"), true))
	head.add_child(_center_label("Bảy ngày cuối năm. Một chiếc xe máy.\nNhững người lạ ngồi sau lưng.", 22))
	v.add_child(head)
	v.add_child(_gap(6))
	if not _adult():
		var warn := UIKit.panel(Color(0.3, 0.05, 0.07, 0.8), 12, 20)
		var wt := UIKit.label("Trò chơi dành cho người từ 18 tuổi. Có nói về rượu bia, nợ nần, bệnh tật, bạo lực gia đình và mất mát. Không có nội dung tình dục.\n\nMọi tên doanh nghiệp, ứng dụng, bệnh viện trong game đều là tên bịa.", 19)
		warn.add_child(wt)
		v.add_child(warn)
		v.add_child(UIKit.primary("Tôi đã đủ 18 tuổi", func():
			var c := ConfigFile.new()
			c.load(Gfx.CFG)
			c.set_value("game", "adult", true)
			c.save(Gfx.CFG)
			_adult_ok = true
			show_title(has_save)))
		var no := UIKit.button("Tôi chưa đủ 18 tuổi", func():
			wt.text = "Cảm ơn bạn đã nói thật. Hẹn bạn vài cái Tết nữa nhé.")
		no.alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(no)
		return
	if has_save:
		v.add_child(UIKit.menu("Chơi tiếp", Game.save_label(), func():
			close()
			continue_requested.emit()))
	v.add_child(UIKit.menu("Vào game mới", "Thay lượt đang chơi" if has_save else "Bảy ngày, tám người khách, nhiều cái kết", func(): show_intro()))
	v.add_child(UIKit.menu("Chạy tự do", "Không cốt truyện, ngày đêm tự trôi, chỉ có xe và phố", func():
		close()
		free_requested.emit()))
	if ContentLink.runs() > 0:
		v.add_child(_center_label("Những cái Tết đã qua: %d/%d kết\n%s" % [ContentLink.seen().size(), ContentLink.ENDINGS.size(), ", ".join(ContentLink.seen())], 19, UIKit.GOLD))
	v.add_child(HSeparator.new())
	v.add_child(gfx_row())
	if Gfx.desktop():
		var q := UIKit.button("Thoát game", func(): get_tree().quit())
		q.alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(q)
	v.add_child(_center_label("Lái: WASD hoặc phím mũi tên   ·   Trả lời khách: 1 2 3   ·   Điện thoại: P   ·   Còi: H\nHội thoại: %s   ·   Trò chơi dành cho người từ 18 tuổi" % {"artifact": "AI qua trang web", "proxy": "AI qua máy chủ", "offline": "câu viết sẵn, không có AI"}.get(AI.mode, AI.mode), 17, UIKit.MUTED))
func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c
func show_intro() -> void:
	current = "intro"
	var v := _sheet("", 1240, Color(0.08, 0.05, 0.055, 0.55))
	var cols := UIKit.hbox(36)
	v.add_child(cols)
	var left := UIKit.vbox(14)
	left.custom_minimum_size.x = 420
	cols.add_child(left)
	left.add_child(UIKit.label("Bạn là ai?", 34, UIKit.GOLD, true))
	var intro := UIKit.label(Narr.INTRO, 22)
	intro.custom_minimum_size.x = 420
	left.add_child(intro)
	var after: Array = []
	var fill := _gap(0)
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(fill)
	var form := UIKit.vbox(6)
	left.add_child(form)
	form.add_child(UIKit.label("Tên bạn", 19, UIKit.MUTED))
	var name_edit := LineEdit.new()
	name_edit.text = "Tùng"
	name_edit.max_length = 16
	name_edit.custom_minimum_size.y = 52
	form.add_child(name_edit)
	form.add_child(_gap(4))
	form.add_child(UIKit.label("Ở nhà bạn gọi mẹ và bố là", 19, UIKit.MUTED))
	var calls := OptionButton.new()
	calls.custom_minimum_size.y = 52
	form.add_child(calls)
	cols.add_child(VSeparator.new())
	var right := UIKit.vbox(12)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	right.add_child(UIKit.label("Quê bạn ở đâu?", 26, UIKit.INK, true))
	var pick := {"home": "Nam Định", "call": -1}
	var regions := UIKit.hbox(8)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.custom_minimum_size.y = 316
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var info := UIKit.label("", 19, UIKit.GOLD)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size.y = 58
	for c in Hometowns.CALLS:
		calls.add_item("%s, %s" % [c[0], c[1]])
	calls.item_selected.connect(func(k): pick.call = k)
	var choose := func(home: String) -> void:
		pick.home = home
		pick.call = Hometowns.default_call(home)
		calls.selected = pick.call
		info.text = "%s: xe khách khoảng %d giờ, vé hôm nay %s." % [home, Hometowns.hours(home), Game.fmt_money(int(round(42.0 * Hometowns.ticket_mult(home))) * 10000)]
		if Hometowns.eve_on_road(home):
			info.text += " Xa thế này thì giao thừa sẽ ở trên xe."
		for b in grid.get_children():
			b.set_pressed_no_signal(b.text == home)
	var fill_region := func(r: int) -> void:
		for b in grid.get_children():
			grid.remove_child(b)
			b.queue_free()
		for k in regions.get_child_count():
			regions.get_child(k).set_pressed_no_signal(k == r)
		for home in Hometowns.LIST:
			if Hometowns.region(home) == r:
				var pb := UIKit.chip(home, func(): choose.call(home))
				pb.set_pressed_no_signal(home == pick.home)
				grid.add_child(pb)
	for r in Hometowns.REGIONS.size():
		regions.add_child(UIKit.chip(Hometowns.REGIONS[r], func(): fill_region.call(r)))
	for c in [regions, grid, info]:
		right.add_child(c)
	var last := UIKit.hbox(12)
	var back := UIKit.button("Quay lại", func(): show_title(Game.has_save()))
	back.custom_minimum_size = Vector2(150, 64)
	back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	last.add_child(back)
	var go := UIKit.primary("Bắt đầu", func():
		var n := name_edit.text.strip_edges()
		if n == "" or Filters.check(n) != "ok":
			n = "Tùng"
		close()
		new_game_requested.emit(n, pick.home, pick.call))
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	last.add_child(go)
	right.add_child(last)
	fill_region.call(0)
	choose.call(pick.home)
	after.append_array([form, right])
	_tell([intro], after)
func show_phone(can_end: bool, tab: int = 0) -> void:
	current = "phone"
	_tab = tab
	_can_end = can_end
	if tab != 1:
		_on_thread = ""
	var v := _phone_frame(["XeNhanh Tài xế", "Tin nhắn", "Ví Nhanh", "Mua sắm"][tab])
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var page: Control = [_app_rides, _app_msgs, _app_wallet, _shop_tab][tab].call(can_end)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(page)
	if _on_thread != "":      # cuộn xuống tin mới nhất
		await_scroll(sc)
	var unread: int = Game.s.messages.filter(func(m): return not m.read).size()
	var nav := UIKit.hbox(8)
	var names := ["Cuốc xe", "Tin nhắn" + (" (%d)" % unread if unread > 0 else ""), "Ví", "Mua sắm"]
	for i in 4:
		var k: int = i
		if k in [0, 3] and phone_back.is_valid():
			continue
		var nb := UIKit.button(names[i], func(): show_phone(can_end, k), 17)
		nb.alignment = HORIZONTAL_ALIGNMENT_CENTER
		nb.toggle_mode = true
		nb.set_pressed_no_signal(i == tab)
		nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nav.add_child(nb)
	v.add_child(nav)
	var bot := UIKit.hbox(8)
	bot.add_child(UIKit.button("Cất điện thoại (P)", _put_phone_away, 18))
	if can_end:
		bot.add_child(UIKit.button("Nghỉ, kết thúc buổi này", func():
			close()
			end_phase_requested.emit(), 18))
	for b in bot.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(bot)
func await_scroll(sc: ScrollContainer) -> void:
	for i in 2:
		await get_tree().process_frame
	if is_instance_valid(sc):
		sc.scroll_vertical = 100000
func _app_rides(_can_end: bool) -> Control:
	var rides := UIKit.vbox(12)
	var sg := Game.surge()
	if sg > 1.05:
		rides.add_child(UIKit.label("Giá đang tăng ×%.1f vì đông khách" % sg, 17, UIKit.GOLD))
	if WildDirector.nick() != "" and WildDirector.level() > 0:
		rides.add_child(UIKit.label("Biệt danh trên mạng: “%s” · chạy êm vài cuốc là người ta quên" % WildDirector.nick(), 17, UIKit.MUTED))
	if WildDirector.locked():
		rides.add_child(UIKit.label("Tài khoản XeNhanh đang tạm khóa. Vẫn có việc chở hàng trả tiền mặt%s." % (" và khách quen gọi thẳng" if not Game.s.regulars.is_empty() else ""), 18, UIKit.RED))
	_cards = []
	for i in RideBoard.SLOTS:
		var c := UIKit.vbox(4)
		_cards.append(c)
		rides.add_child(c)
		refresh_ride(i)
	return rides
func on_rides() -> bool:
	return current == "phone" and _tab == 0 and is_open()
func refresh_ride(i: int) -> void:
	if not on_rides() or i >= _cards.size() or not is_instance_valid(_cards[i]):
		return
	var c: VBoxContainer = _cards[i]
	for x in c.get_children():
		c.remove_child(x)
		x.queue_free()
	var s: Dictionary = board.slots[i]
	if s.o.is_empty():
		var w := UIKit.label("", 17, UIKit.MUTED)
		w.name = "cho"
		w.custom_minimum_size = Vector2(0, 52)
		w.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		c.add_child(w)
		tick_rides()
		return
	var ob: Dictionary = s.o
	var d: float = ob.pickup_pos.distance_to(ob.drop_pos) * 1.3
	var txt := "%s%s  ·  %s  ·  cách bạn %d m\n%s → %s  ·  %.1f km" % [
		ob.name, "  ★ khách quen" if Game.s.regulars.has(ob.get("char", "")) else "",
		"miễn phí" if ob.get("free_ride", false) else Game.fmt_money(ob.fare), board.away(ob),
		ob.pickup_label, ob.drop_label, d * 2.2 / 1000.0]
	if ob.get("message", "") != "":
		txt += "\n" + ob.message
	c.add_child(UIKit.button(txt, func():
		if s.o != ob:      # vừa bị người khác nhận mất
			return
		close()
		offer_chosen.emit(ob), 19))
	if s.life > 0.0:
		var h := UIKit.hbox(10)
		h.name = "dem"
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = s.life
		bar.custom_minimum_size = Vector2(0, 8)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(bar)
		h.add_child(UIKit.label("", 15, UIKit.MUTED))
		c.add_child(h)
	else:
		c.add_child(UIKit.label("Khách đặt trước, đang đợi bạn", 15, UIKit.GOLD))
	tick_rides()
func tick_rides() -> void:
	for i in _cards.size():
		var c: Control = _cards[i]
		if not is_instance_valid(c):
			continue
		var s: Dictionary = board.slots[i]
		var w: Label = c.get_node_or_null("cho")
		if w:
			var dots := ".".repeat(1 + int(Time.get_ticks_msec() / 500.0) % 3)
			w.text = s.gone if s.gone != "" and s.wait > 3.0 else ("Đang tìm khách quanh đây" + dots if i == 0 or board.idle_for == 0.0 else "")
		var h: Control = c.get_node_or_null("dem")
		if h:
			h.get_child(0).value = s.left
			h.get_child(1).text = "còn %d giây" % ceili(s.left)
var _thread := ""                  # cuộc trò chuyện đang mở trong mục Tin nhắn
var _on_thread := ""               # đang hiện trên màn hình
var _draft := ""
var _can_end := true
var phone_back := Callable()       # cất điện thoại xong quay lại đâu (trong phòng trọ)
var home: HomeDirector
func _put_phone_away() -> void:
	close()
	_on_thread = ""
	_draft = ""
	if phone_back.is_valid():
		var cb := phone_back
		phone_back = Callable()
		cb.call()
	else:
		phone_closed.emit()
func refresh_thread(who: String) -> void:
	if current == "phone" and _on_thread == who:
		_thread = who
		show_phone(_can_end, 1)
func _app_thread(box: VBoxContainer, who: String) -> void:
	_on_thread = who
	var key := Chats.key(who)
	var h := UIKit.hbox(10)
	h.add_child(UIKit.button("←", func():
		_on_thread = ""
		show_phone(_can_end, 1), 20))
	var hv := UIKit.vbox(0)
	hv.add_child(UIKit.label(who, 22, UIKit.INK, true))
	if key != "":
		hv.add_child(UIKit.label(Chats.bond(key) + ("  ·  còn nợ %s" % Game.fmt_money(Game.s.rent_debt) if key == "chu" else ""), 15, UIKit.GOLD))
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(hv)
	box.add_child(h)
	var stamp := ""
	for m in Game.s.messages.filter(func(x): return x.from == who).slice(-12):
		var st2 := "%s  %s" % [_ds(m.day), m.clock]
		if st2 != stamp:
			stamp = st2
			var sl := UIKit.label(st2, 13, UIKit.MUTED)
			sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(sl)
		box.add_child(_bubble(m.text, "", m.get("me", false))[0])
		m.read = true
	if key == "":
		return
	if home.typing.has(who):
		box.add_child(_bubble("●  ●  ●", "", false, 14)[0])
	else:
		box.add_child(HSeparator.new())
		for o in Chats.options(key):
			var op: Dictionary = o
			var note := ""
			if op.fx.has("money"):
				note = "   (−%s)" % Game.fmt_money(-op.fx.money)
			var b := UIKit.button(Story.fill(op.t) + note, func():
				home.reply(key, op)
				refresh_thread(who), 18)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(b)
	var row := UIKit.hbox(8)
	var e := LineEdit.new()
	e.placeholder_text = "Tự gõ tin nhắn…"
	e.max_length = 200
	e.text = _draft
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.add_theme_font_size_override("font_size", 19)
	e.text_changed.connect(func(t): _draft = t)
	var send := func():
		var t := e.text.strip_edges()
		if t == "" or home.typing.has(who):
			return
		_draft = ""
		home.free_text(key, t)
		refresh_thread(who)
	e.text_submitted.connect(func(_t): send.call())
	row.add_child(e)
	row.add_child(UIKit.button("Gửi", send, 19))
	box.add_child(row)
	var why := AI.why_not()
	box.add_child(UIKit.label("%s trả lời bằng AI" % who if why == "" else "%s: đang dùng câu soạn sẵn" % why, 14, UIKit.MUTED))
func _app_msgs(can_end: bool) -> Control:
	var box := UIKit.vbox(10)
	var names: Array = []          # mới nhất lên đầu
	var last := {}
	var unread := {}
	for m in Game.s.messages:
		names.erase(m.from)
		names.push_front(m.from)
		last[m.from] = m
		if not m.read:
			unread[m.from] = unread.get(m.from, 0) + 1
	if names.is_empty():
		box.add_child(UIKit.label("Chưa có tin nhắn.", 18, UIKit.MUTED))
	if _thread != "" and _thread in names:
		var who := _thread
		_thread = ""
		_app_thread(box, who)
		return box
	_on_thread = ""
	for k in ["chu", "dat", "son", "me"]:       # danh bạ: nhắn trước cũng được
		if not Chats.who(k) in names:
			names.append(Chats.who(k))
	for n in names:
		var who: String = n
		var m: Dictionary = last.get(n, {"clock": "", "text": "Chưa nhắn gì"})
		var b := UIKit.button("%s%s   %s\n%s%s" % [n, "  ● %d mới" % unread[n] if unread.has(n) else "", m.clock, "Bạn: " if m.get("me", false) else "", m.text.left(52) + ("…" if m.text.length() > 52 else "")], func():
			_thread = who
			show_phone(can_end, 1), 18)
		if unread.has(n):
			b.add_theme_color_override("font_color", UIKit.GOLD)
		box.add_child(b)
	return box
func _app_wallet(_can_end: bool) -> Control:
	var w := UIKit.vbox(8)
	w.add_child(UIKit.label("Số dư", 16, UIKit.MUTED))
	w.add_child(UIKit.label(Game.fmt_money(Game.s.money), 44, UIKit.GREEN if Game.s.money >= 0 else UIKit.RED, true))
	if not Game.s.get("free", false):
		var parts: Array = Game.goal().rows.map(func(r): return "%s %s" % [r[0], Game.fmt_money(r[1])])
		if not parts.is_empty():
			w.add_child(UIKit.label("  ·  ".join(parts), 17, UIKit.GOLD))
		w.add_child(UIKit.label(Game.goal_line(), 17))
	w.add_child(UIKit.label("%d cuốc  ·  ★ %.2f  ·  %d khách quen  ·  đã kiếm %s" % [Game.s.rides, Game.stars(), Game.s.regulars.size(), Game.fmt_money(Game.s.earned_total)], 16, UIKit.MUTED))
	w.add_child(UIKit.label("Lời hứa với nhà", 19, UIKit.GOLD, true))
	for k in [["ve", "Mua vé xe về quê"], ["qua_bo", "Quà cho %s" % Game.s.dad], ["ao_em", "Áo mới cho em"], ["lixi", "Tiền lì xì"]]:
		w.add_child(UIKit.label(("☑ " if Game.s.promises.get(k[0], false) else "☐ ") + k[1], 18))
	w.add_child(UIKit.label("Giao dịch gần đây", 19, UIKit.GOLD, true))
	var tx: Array = Game.s.get("tx", []).duplicate()
	tx.reverse()
	if tx.is_empty():
		w.add_child(UIKit.label("Chưa có giao dịch.", 17, UIKit.MUTED))
	for t in tx.slice(0, 15):
		var h := UIKit.hbox(8)
		var a := UIKit.label("%s %s  %s" % [_ds(t.day), t.clock, t.why], 17)
		a.autowrap_mode = TextServer.AUTOWRAP_OFF
		a.clip_text = true
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(UIKit.label(("+" if t.v > 0 else "−") + Game.fmt_money(absi(int(t.v))), 17, UIKit.GREEN if t.v > 0 else Color("#ff8a7a")))
		w.add_child(h)
	return w
func show_result(res: Dictionary) -> void:
	current = "result"
	var r: Dictionary = res.ride
	var v := _sheet("Cuốc xe hoàn thành" if not res.kicked else "Khách xuống giữa đường", 760)
	var stars := ""
	for i in 5:
		stars += "★" if i < res.stars else "☆"
	var sl := UIKit.label(stars, 52, UIKit.GOLD)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sl)
	v.add_child(UIKit.label("%s: “%s”" % [r.name, res.comment], 21))
	var money := "Cước %s · Phí app −%s · Tip %s" % [Game.fmt_money(res.fare), Game.fmt_money(res.fee), Game.fmt_money(res.tip)]
	if r.get("direct", false):
		money += " · Khách gọi thẳng, không mất phí"
	v.add_child(UIKit.label(money, 19, UIKit.GREEN))
	var why: Array = res.get("notes", [[], []])
	if not why[0].is_empty():
		v.add_child(UIKit.label("Được khen: " + ", ".join(why[0]), 18, UIKit.TEAL))
	if not why[1].is_empty():
		v.add_child(UIKit.label("Mất điểm: " + ", ".join(why[1]), 18, UIKit.GOLD))
	if res.regular:
		v.add_child(UIKit.label("%s lưu số bạn. Lần sau có thể gọi thẳng." % r.name, 19, UIKit.TEAL))
	var row := UIKit.hbox(12)
	row.add_child(UIKit.button("Tiếp tục (Space)", func():
		close()
		result_closed.emit(false), 22))
	var wait := UIKit.button("chờ thêm một phút", func():
		close()
		result_closed.emit(true), 15)
	wait.modulate = Color(1, 1, 1, 0.45)
	wait.custom_minimum_size = Vector2(0, 40)
	row.add_child(wait)
	v.add_child(row)
func show_notebook() -> void:
	current = "notebook"
	var v := _sheet("Sổ tay", 900)
	v.add_child(UIKit.label("Nhấn N (hoặc X trên tay cầm) khi đang nghe để ghi lại câu vừa rồi. Những chi tiết nhỏ có thể mở ra chuyện khác.", 17, UIKit.MUTED))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 520)
	var lv := UIKit.vbox(8)
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lv)
	v.add_child(sc)
	if Game.s.notebook.is_empty():
		lv.add_child(UIKit.label("Chưa ghi gì.", 18, UIKit.MUTED))
	for n in Game.s.notebook:
		lv.add_child(UIKit.label("• [%s %s] %s%s" % [_ds(n.day), n.clock, (n.who + ": ") if n.who != "" else "", n.text], 18))
	if not Game.s.history.is_empty():
		lv.add_child(UIKit.label("Nhật ký", 22, UIKit.GOLD, true))
		for h in Game.s.history:
			lv.add_child(UIKit.label("– " + h.text, 17, UIKit.MUTED))
	v.add_child(UIKit.button("Đóng (J)", close, 20))
func _row_name(t: String) -> Label:
	var l := UIKit.label(t, 22)
	l.custom_minimum_size.x = 130
	return l
func gfx_row() -> Control:
	var gr := UIKit.hbox(12)
	gr.add_child(_row_name("Đồ họa"))
	var op := OptionButton.new()
	for i in Gfx.NAMES.size():
		if i < 3 or Gfx.can_plus():
			op.add_item(Gfx.NAMES[i])
	op.selected = Gfx.level
	op.item_selected.connect(func(i):
		Gfx.pin()
		Gfx.set_level(i))
	gr.add_child(op)
	var lb := UIKit.label("Độ nét %d%%, tự chỉnh" % Gfx.scale_pct(), 17, UIKit.MUTED)
	lb.autowrap_mode = TextServer.AUTOWRAP_OFF
	gr.add_child(lb)
	if Gfx.desktop():
		var fb := CheckButton.new()
		fb.text = "Toàn màn hình (F11)"
		fb.button_pressed = Gfx.fullscreen()
		fb.toggled.connect(func(on): Gfx.set_fullscreen(on))
		gr.add_child(fb)
	return gr
var race = null            # đua xe và luật đường của chế độ tự do (chỉ bản Rust có)
func _free_rows(v: Container) -> void:
	var a := UIKit.hbox(12)
	a.add_child(_row_name("Đường phố"))
	for i in 3:
		a.add_child(UIKit.button(["Vắng", "Vừa", "Đông"][i] + ("  ✓" if race.road == i else ""), func():
			race.set_road(i)
			show_pause(), 18))
	v.add_child(a)
	var b := UIKit.hbox(12)
	b.add_child(_row_name("Luật đường"))
	for on in [true, false]:
		b.add_child(UIKit.button(("Thoải mái" if on else "Như thật") + ("  ✓" if race.easy == on else ""), func():
			race.set_easy(on)
			show_pause(), 18))
	v.add_child(b)
	v.add_child(UIKit.label("Thoải mái: đèn chỉ nháy vàng, không công an, không phạt, ít hao xăng.", 16, UIKit.MUTED))
	if race.racing():
		v.add_child(UIKit.button("Bỏ cuộc đua", func():
			race.stop("Đã bỏ cuộc đua")
			close(), 20))
	else:
		v.add_child(UIKit.button("Đua xe, tự vẽ đường đua (K)", func():
			close()
			race.show_menu(), 20))
func show_pause() -> void:
	current = "pause"
	var v := _sheet("Tạm dừng", 820)
	v.add_child(UIKit.button("Chơi tiếp (Esc)", close, 22))
	var free: bool = Game.s.get("free", false)
	if free:
		var hr := UIKit.hbox(12)
		hr.add_child(UIKit.label("Đổi giờ", 19))
		for h in [["Sáng", 8.0], ["Trưa", 12.5], ["Chiều tà", 17.2], ["Tối", 20.0], ["Khuya", 1.0]]:
			hr.add_child(UIKit.button(h[0], func():
				hour_requested.emit(h[1])
				close(), 18))
		v.add_child(hr)
		if race:
			_free_rows(v)
		v.add_child(UIKit.button("Về màn hình chính", func(): quit_requested.emit(), 20))
	var vol := HSlider.new()
	vol.min_value = -30
	vol.max_value = 6
	vol.value = AudioServer.get_bus_volume_db(0)
	vol.value_changed.connect(func(x): AudioServer.set_bus_volume_db(0, x))
	var vr := UIKit.hbox(12)
	vr.add_child(_row_name("Âm lượng"))
	vol.custom_minimum_size = Vector2(360, 30)
	vr.add_child(vol)
	v.add_child(vr)
	var mr := UIKit.hbox(12)
	mr.add_child(_row_name("Nhạc nền"))
	var mus := HSlider.new()
	mus.min_value = 0.0
	mus.max_value = 1.0
	mus.step = 0.05
	mus.value = Sfx.music_volume
	mus.custom_minimum_size = Vector2(360, 30)
	mus.value_changed.connect(func(x): Sfx.music_volume = x)
	mr.add_child(mus)
	v.add_child(mr)
	var voice_cb := CheckButton.new()
	voice_cb.text = "Giọng khách và người trên phố"
	voice_cb.button_pressed = Voice.npc_enabled
	voice_cb.toggled.connect(func(on): Voice.set_on("npc_enabled", on))
	v.add_child(voice_cb)
	var nav_cb := CheckButton.new()
	nav_cb.text = "Giọng chỉ đường (rẽ trái, rẽ phải)"
	nav_cb.button_pressed = Voice.nav_enabled
	nav_cb.toggled.connect(func(on): Voice.set_on("nav_enabled", on))
	v.add_child(nav_cb)
	var narr_cb := CheckButton.new()
	narr_cb.text = "Giọng dẫn chuyện"
	narr_cb.button_pressed = Voice.narr_enabled
	narr_cb.toggled.connect(func(on): Voice.set_on("narr_enabled", on))
	v.add_child(narr_cb)
	var tr := UIKit.hbox(12)
	tr.add_child(_row_name("Tốc độ chữ"))
	var ts := OptionButton.new()
	for sp in Typer.SPEEDS:
		ts.add_item(sp[0])
	Typer.speed()
	ts.selected = Typer.speed_idx
	ts.item_selected.connect(func(i): Typer.set_speed(i))
	tr.add_child(ts)
	v.add_child(tr)
	v.add_child(gfx_row())
	if Gfx.desktop():
		v.add_child(UIKit.button("Thoát game (lần sau chọn Chơi tiếp)" if not free else "Thoát game", func(): get_tree().quit(), 20))
	var assist_cb := CheckButton.new()
	assist_cb.text = "Hỗ trợ giữ làn (G)"
	assist_cb.button_pressed = Game.s.get("assist", false)
	assist_cb.toggled.connect(func(on): Game.s.assist = on)
	v.add_child(assist_cb)
	if free:
		return
	v.add_child(UIKit.label(("Game tự lưu trên máy này. " if Gfx.desktop() else "Game tự lưu trên trình duyệt này. ") + "Tắt máy lúc nào cũng được, mở lại chọn Chơi tiếp. Đang chở khách dở thì đón lại khách đó từ đầu cuốc.", 15, UIKit.MUTED))
	v.add_child(UIKit.label("Mã lưu game (chép ra để chơi tiếp ở máy khác):", 18, UIKit.MUTED))
	var code := TextEdit.new()
	code.custom_minimum_size = Vector2(0, 90)
	code.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	v.add_child(code)
	var cr := UIKit.hbox(12)
	cr.add_child(UIKit.button("Tạo mã", func():
		code.text = Game.export_code()
		DisplayServer.clipboard_set(code.text), 18))
	cr.add_child(UIKit.button("Nạp từ mã", func():
		if Game.import_code(code.text.strip_edges()):
			Game.toast.emit("Đã nạp mã lưu")
			close()
			continue_requested.emit()
		else:
			Game.toast.emit("Mã không hợp lệ"), 18))
	v.add_child(cr)
	v.add_child(UIKit.label("Gặp câu thoại không ổn? Nhấn F9 khi đang chơi để đánh dấu câu vừa hiện; câu đó được lưu vào tệp báo lỗi trong máy (không gửi đi đâu).", 15, UIKit.MUTED))
func show_phase_end(title: String, lines: Array, btn: String = "Tiếp", advance: bool = true) -> void:
	current = "phase" if advance else "story"
	var v := _scene_sheet(title)
	var told := _story_labels(v, lines)
	var nb := UIKit.button(btn, func():
		close()
		if advance:
			phase_continue.emit(), 24)
	v.add_child(nb)
	_tell(told, [nb])
func _story_labels(v: Control, lines: Array, size: int = 22) -> Array:
	var out: Array = []
	for l in lines:
		var lb := UIKit.label(str(l), size)
		v.add_child(lb)
		out.append(lb)
	return out
func show_choice(title: String, lines: Array, options: Array, cb: Callable, call_from: String = "") -> void:
	current = "choice"
	var v := _scene_sheet(title if call_from == "" else "", call_from != "")
	if call_from != "":
		var cf := CallFrame.new(call_from)
		root.get_child(root.get_child_count() - 1).add_child(cf)
		cf.get_parent().move_child(cf, 0)
	var told := _story_labels(v, lines)
	var after: Array = []
	var box: Container = v
	if options.size() > 3:         # nhiều việc để chọn thì xếp hai cột cho đỡ che cảnh
		box = GridContainer.new()
		(box as GridContainer).columns = 2
		v.add_child(box)
	for i in options.size():
		var idx: int = i
		var ob := UIKit.button(str(options[i]), func():
			close()
			cb.call(idx), 21)
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(ob)
		after.append(ob)
	_tell(told, after)
func show_ending(e: Dictionary, cb: Callable) -> void:
	current = "ending"
	var v := _scene_sheet(e.title)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 250)
	var lv := UIKit.vbox(12)
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lv)
	v.add_child(sc)
	var told := _story_labels(lv, e.lines, 22)
	if not e.epilogue.is_empty():
		var hd := UIKit.label("Những người bạn đã chở", 25, UIKit.GOLD, true)
		lv.add_child(hd)
		told.append(hd)
		told.append_array(_story_labels(lv, e.epilogue, 20))
	var sm := UIKit.label(e.summary, 18, UIKit.MUTED)
	lv.add_child(sm)
	told.append(sm)
	var nx := UIKit.label("Bạn đã đi tới %d trong %d kết. Lượt sau, bí mật trong phòng 204 sẽ nằm ở người khác, và có vài người khách cứ thấy bạn quen quen." % [ContentLink.seen().size(), ContentLink.ENDINGS.size()], 18, UIKit.GOLD)
	lv.add_child(nx)
	told.append(nx)
	var eb := UIKit.button("Chúc mừng năm mới. Về màn chính", func():
		close()
		cb.call(), 23)
	v.add_child(eb)
	_tell(told, [eb], sc)
func _shop_tab(can_end: bool) -> Control:
	var box := UIKit.vbox(8)
	box.name = "Mua sắm"
	var again := func(): show_phone(can_end, 3)
	for it in Week.SHOP:
		var item: Dictionary = it
		var price: int = Game.ticket_price() if item.id == "ve" else int(item.price)
		var owned: bool = item.id in Game.s.items
		var sold: bool = item.id == "ve" and price == 0
		var nm: String = Story.fill(item.name)
		var b := UIKit.button("%s  ·  %s" % [nm, "đã mua" if owned else ("hết vé" if sold else Game.fmt_money(price))], func():
			Game.add_money(-price, nm)
			Game.s.items.append(item.id)
			if item.has("promise"):
				Game.s.promises[item.promise] = true
			Game.set_flag(item.id + "_bought")
			again.call(), 19)
		b.disabled = owned or sold or Game.s.money < price
		box.add_child(b)
	var worn: float = 100.0 - Game.s.get("bike_hp", 100.0)
	if worn >= 5.0:
		var fix: int = int(ceil(worn * 0.4)) * 10000
		var fb := UIKit.button("Sửa xe (còn %d%%)  ·  %s" % [int(100.0 - worn), Game.fmt_money(fix)], func():
			Game.add_money(-fix, "Sửa xe")
			Game.s.bike_hp = 100.0
			again.call(), 19)
		fb.disabled = Game.s.money < fix
		box.add_child(fb)
	if Game.s.rent_debt > 0:
		var debt: int = Game.s.rent_debt
		var rb := UIKit.button("Trả hết tiền nhà  ·  %s" % Game.fmt_money(debt), func():
			Game.add_money(-debt, "Tiền nhà")
			Game.s.rent_debt = 0
			again.call(), 19)
		rb.disabled = Game.s.money < debt
		box.add_child(rb)
	box.add_child(UIKit.label("Vé về quê đắt dần mỗi ngày, và hết vé vào sáng 30 Tết.", 16, UIKit.MUTED))
	return box
func show_crisis() -> void:
	current = "crisis"
	var v := _sheet("Nếu bạn đang thấy không ổn", 780)
	v.add_child(UIKit.label("Đây chỉ là một trò chơi, nhưng cảm giác của bạn là thật. Nếu bạn hoặc ai đó đang gặp nguy hiểm, hãy gọi cấp cứu 115 hoặc nói chuyện với một người bạn tin tưởng ngay bây giờ.", 20))
	v.add_child(UIKit.button("Quay lại game", close, 22))
#== Typer
class_name Typer
extends RefCounted
const SPEEDS := [["Chậm", 0.7], ["Vừa (theo nhịp nói)", 1.0], ["Nhanh", 1.8], ["Hiện ngay cả câu", 0.0]]
const PER_WORD := 0.2             # giây cho một tiếng
const CFG := "user://settings.cfg"
static var speed_idx := -1
static func speed() -> float:
	if speed_idx < 0:
		speed_idx = 1
		var c := ConfigFile.new()
		if c.load(CFG) == OK:
			speed_idx = clampi(int(c.get_value("ui", "text_speed", 1)), 0, SPEEDS.size() - 1)
	return SPEEDS[speed_idx][1]
static func set_speed(i: int) -> void:
	speed_idx = i
	var c := ConfigFile.new()
	c.load(CFG)
	c.set_value("ui", "text_speed", i)
	c.save(CFG)
var ends: PackedInt32Array = []       # số ký tự hiện ra sau mỗi tiếng
var times: PackedFloat32Array = []    # lúc hiện tiếng đó
var duration := 0.0                   # tổng thời gian, kể cả tiếng cuối
var t := 0.0
var _i := 0
func _init(text: String, fit: float = 0.0) -> void:
	var sp := speed()
	var at := 0.0
	var n := text.length()
	var i := 0
	while i < n:
		while i < n and text[i] in " \n\t":
			i += 1
		if i >= n:
			break
		var start := i
		while i < n and not (text[i] in " \n\t"):
			i += 1
		ends.append(i)
		times.append(at)
		at += PER_WORD + 0.012 * (i - start)
		var last := text[i - 1]
		if last in "”\"’)" and i - 2 >= start:
			last = text[i - 2]
		if last in ".!?…":
			at += 0.38
		elif last in ",;:":
			at += 0.17
	duration = at
	var k := 0.0
	if sp > 0.0:
		k = fit / at if fit > 0.0 and at > 0.0 else 1.0 / sp
	for j in times.size():
		times[j] *= k
	duration *= k
func step(delta: float) -> int:
	t += delta
	while _i < times.size() and times[_i] <= t:
		_i += 1
	if _i >= times.size():
		return -1
	return ends[_i - 1] if _i > 0 else 0
func done() -> bool:
	return _i >= times.size()
func finish() -> void:
	t = duration
	_i = times.size()
#== UIKit
class_name UIKit
extends RefCounted
const BG := Color(0.09, 0.06, 0.07, 0.86)
const BG_SOLID := Color("#1a1214")
const PANEL := Color(0.14, 0.09, 0.1, 0.92)
const INK := Color("#fbf3e4")
const MUTED := Color("#c9b9a6")
const RED := Color("#d1202a")
const GOLD := Color("#f2b41c")
const TEAL := Color("#38c6d9")
const GREEN := Color("#5fd17a")
static var font_regular: Font
static var font_semi: Font
static var font_bold: Font
static var theme: Theme
static func init_theme() -> Theme:
	if theme:
		return theme
	font_regular = load("res://assets/fonts/BeVietnamPro-Regular.ttf")
	font_semi = load("res://assets/fonts/BeVietnamPro-SemiBold.ttf")
	font_bold = load("res://assets/fonts/BeVietnamPro-Bold.ttf")
	var sym: Font = load("res://assets/fonts/DejaVuSymbols.ttf")
	for f in [font_regular, font_semi, font_bold]:
		if f is FontFile and not (sym in f.fallbacks):
			var fb: Array[Font] = f.fallbacks.duplicate()
			fb.append(sym)
			f.fallbacks = fb
	theme = Theme.new()
	theme.default_font = font_regular
	theme.default_font_size = 22
	theme.set_color("font_color", "Label", INK)
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_focus_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", Color.WHITE)
	theme.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.35))
	theme.set_stylebox("normal", "Button", box(Color(1, 1, 1, 0.08), 10, Color(1, 1, 1, 0.14)))
	theme.set_stylebox("hover", "Button", box(Color(0.82, 0.13, 0.16, 0.55), 10, GOLD))
	theme.set_stylebox("pressed", "Button", box(Color(0.82, 0.13, 0.16, 0.8), 10, GOLD))
	theme.set_stylebox("focus", "Button", box(Color(0.82, 0.13, 0.16, 0.45), 10, GOLD, 3))
	theme.set_stylebox("disabled", "Button", box(Color(1, 1, 1, 0.04), 10))
	theme.set_stylebox("hover_pressed", "Button", box(Color(0.82, 0.13, 0.16, 0.9), 10, GOLD))
	for st in ["normal", "pressed"]:
		theme.set_stylebox(st, "CheckButton", box(Color(1, 1, 1, 0.06), 10, Color(1, 1, 1, 0.12)))
	for st in ["hover", "hover_pressed"]:
		theme.set_stylebox(st, "CheckButton", box(Color(1, 1, 1, 0.12), 10, Color(1, 1, 1, 0.3)))
	theme.set_stylebox("normal", "LineEdit", box(Color(1, 1, 1, 0.1), 10, Color(1, 1, 1, 0.3)))
	theme.set_stylebox("focus", "LineEdit", box(Color(1, 1, 1, 0.14), 10, GOLD, 2))
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_color("font_placeholder_color", "LineEdit", Color(1, 1, 1, 0.4))
	theme.set_color("caret_color", "LineEdit", GOLD)
	theme.set_stylebox("panel", "PanelContainer", box(PANEL, 14))
	theme.set_constant("separation", "VBoxContainer", 10)
	theme.set_constant("separation", "HBoxContainer", 10)
	theme.set_stylebox("scroll", "VScrollBar", box(Color(1, 1, 1, 0.05), 4))
	theme.set_stylebox("grabber", "VScrollBar", box(Color(1, 1, 1, 0.3), 4))
	theme.set_color("default_color", "RichTextLabel", INK)
	theme.set_font("bold_font", "RichTextLabel", font_bold)
	return theme
static func box(c: Color, r: int = 12, border: Color = Color(0, 0, 0, 0), bw: int = 2, pad: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(bw)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.7
	s.content_margin_bottom = pad * 0.7
	s.anti_aliasing = true
	return s
static func step(size: int) -> int:
	if size <= 16: return 17
	if size <= 19: return 19
	if size <= 23: return 22
	return 26 if size <= 28 else size
static func label(text: String, size: int = 22, col: Color = INK, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", step(size))
	l.add_theme_color_override("font_color", col)
	if bold:
		l.add_theme_font_override("font", font_bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if text.length() > 28 else TextServer.AUTOWRAP_OFF
	return l
static func button(text: String, cb: Callable, size: int = 22) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", step(size))
	b.custom_minimum_size = Vector2(0, 52)
	b.pressed.connect(func():
		Sfx.play("tick", -12.0)
		cb.call())
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if text.length() > 40:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b
static func primary(text: String, cb: Callable) -> Button:
	var b := button(text, cb, 26)
	b.add_theme_font_override("font", font_semi)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size.y = 64
	for st in [["normal", 0.82, Color(1, 1, 1, 0.0)], ["hover", 1.0, GOLD], ["focus", 1.0, GOLD], ["pressed", 0.7, GOLD]]:
		b.add_theme_stylebox_override(st[0], box(Color(RED, st[1]), 12, st[2]))
	return b
static func menu(text: String, sub: String, cb: Callable) -> Button:
	var b := button("", cb)
	b.custom_minimum_size.y = 78
	var v := vbox(0)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 22
	v.offset_right = -22
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var t := label(text, 26)
	t.add_theme_font_override("font", font_semi)
	v.add_child(t)
	if sub != "":
		var s := label(sub, 19, MUTED)
		s.autowrap_mode = TextServer.AUTOWRAP_OFF
		s.clip_text = true
		v.add_child(s)
	return b
static func chip(text: String, cb: Callable) -> Button:
	var b := button(text, cb, 19)
	b.toggle_mode = true
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size.y = 46
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b
static func panel(c: Color = PANEL, r: int = 14, pad: int = 18) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(c, r, Color(0, 0, 0, 0), 2, pad))
	return p
static func vbox(sep: int = 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v
static func hbox(sep: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h
static func fullscreen(c: Color = BG) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = c
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	return root
static func center(child: Control, width: float = 900.0) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	child.custom_minimum_size.x = width
	cc.add_child(child)
	return cc
static func clear(n: Node) -> void:
	for c in n.get_children():
		c.queue_free()
#== Wallet
class_name Wallet
extends CanvasLayer
var m: Node
var _box: PanelContainer
var _amount: Label
var _more: PanelContainer
var _list: VBoxContainer
var _delta: Label
var _shown := 0.0
var _style: StyleBoxFlat
var _flash := 0.0
var _flash_c := UIKit.GREEN
func _ready() -> void:
	layer = 24
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIKit.init_theme()
	add_child(root)
	_style = UIKit.box(Color(0.10, 0.06, 0.05, 0.9), 16, UIKit.GOLD, 2, 12)
	_box = PanelContainer.new()
	_box.position = Vector2(22, 18)
	_box.add_theme_stylebox_override("panel", _style)
	_box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_box.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			toggle())
	root.add_child(_box)
	var h := UIKit.hbox(12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(h)
	var ic := Control.new()
	ic.custom_minimum_size = Vector2(38, 34)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.draw.connect(func():
		ic.draw_style_box(UIKit.box(Color("#a8552f"), 6, Color("#6d331b"), 2, 0), Rect2(0, 6, 38, 26))
		ic.draw_rect(Rect2(5, 1, 26, 7), Color("#7fb98a"))
		ic.draw_style_box(UIKit.box(Color("#c97a45"), 6, Color("#6d331b"), 2, 0), Rect2(23, 13, 16, 12))
		ic.draw_circle(Vector2(30, 19), 2.6, UIKit.GOLD))
	h.add_child(ic)
	_amount = UIKit.label("", 32, UIKit.GOLD, true)
	_amount.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(_amount)
	var k := UIKit.label("[V]", 15, UIKit.MUTED)
	k.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(k)
	_delta = UIKit.label("", 26, UIKit.GREEN, true)
	_delta.autowrap_mode = TextServer.AUTOWRAP_OFF
	_delta.add_theme_constant_override("outline_size", 8)
	_delta.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_delta.modulate.a = 0.0
	root.add_child(_delta)
	_more = UIKit.panel(Color(0.10, 0.06, 0.05, 0.96), 16, 16)
	_more.position = Vector2(22, 96)
	_more.custom_minimum_size.x = 430
	_more.visible = false
	root.add_child(_more)
	_list = UIKit.vbox(6)
	_more.add_child(_list)
	Game.money_changed.connect(_changed)
func _changed(v: int, _why: String) -> void:
	_flash = 1.0
	_flash_c = UIKit.GREEN if v > 0 else UIKit.RED
	_delta.text = ("+" if v > 0 else "−") + Game.fmt_money(absi(v))
	_delta.add_theme_color_override("font_color", UIKit.GREEN if v > 0 else Color("#ff8a7a"))
	_delta.position = Vector2(40 + _box.size.x, 26)
	var tw := _delta.create_tween()
	_delta.modulate.a = 1.0
	tw.tween_property(_delta, "position:x", 60 + _box.size.x, 0.35)
	tw.tween_interval(1.8)
	tw.tween_property(_delta, "modulate:a", 0.0, 0.5)
	if _more.visible:
		_fill()
func toggle() -> void:
	_more.visible = not _more.visible
	if _more.visible:
		_fill()
func _fill() -> void:
	UIKit.clear(_list)
	if not Game.s.get("free", false):
		var g := Game.goal()
		for q in g.rows:
			_row(q[0], Game.fmt_money(q[1]), UIKit.GOLD)
		if g.need > 0:
			_row("Còn thiếu" if g.miss > 0 else "Trong ví", Game.fmt_money(g.miss) if g.miss > 0 else "đã đủ", Color("#ff8a7a") if g.miss > 0 else UIKit.GREEN)
		else:
			_row("Vé, tiền nhà, quà", "xong hết", UIKit.GREEN)
		_list.add_child(HSeparator.new())
	var tx: Array = Game.s.get("tx", []).slice(-6)
	tx.reverse()
	if tx.is_empty():
		_list.add_child(UIKit.label("Chưa có khoản thu chi nào.", 17, UIKit.MUTED))
	for t in tx:
		_row("%s  %s" % [t.clock, t.why], ("+" if t.v > 0 else "−") + Game.fmt_money(absi(int(t.v))), UIKit.GREEN if t.v > 0 else Color("#ff8a7a"))
	_more.reset_size.call_deferred()
func _row(a: String, b: String, c: Color) -> void:
	var h := UIKit.hbox(10)
	var l := UIKit.label(a, 17)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var r := UIKit.label(b, 18, c, true)
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(r)
	_list.add_child(h)
func _process(delta: float) -> void:
	visible = m.playing and not m.screens.current in ["title", "intro", "ending"]
	if not visible:
		_more.visible = false
		_shown = Game.s.get("money", 0)
		return
	var want: float = Game.s.money
	_shown = want if absf(want - _shown) < 500.0 else lerpf(_shown, want, minf(1.0, delta * 7.0))
	_amount.text = Game.fmt_money(int(want if _shown == want else roundf(_shown / 1000.0) * 1000.0))
	_amount.add_theme_color_override("font_color", UIKit.GOLD if want >= 0 else UIKit.RED)
	_flash = maxf(0.0, _flash - delta * 0.7)
	_style.bg_color = Color(0.10, 0.06, 0.05, 0.9).lerp(_flash_c.darkened(0.45), _flash)
	_box.reset_size()
	if _more.visible:
		_more.reset_size()
func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_V:
		toggle()
		get_viewport().set_input_as_handled()
#== CityMap
class_name CityMap
extends RefCounted
const SPACING := 140.0
const X0 := -840.0
const Z0 := -1400.0
const COLS := 16
const ROWS := 16
enum Kind { MAIN, STREET, ALLEY, BRIDGE }
const WIDTH := {Kind.MAIN: 14.0, Kind.STREET: 9.0, Kind.ALLEY: 4.6, Kind.BRIDGE: 12.0}
const SIDEWALK := {Kind.MAIN: 3.5, Kind.STREET: 2.6, Kind.ALLEY: 0.6, Kind.BRIDGE: 1.2}
const RIVER := [Vector2(-420, -1180), Vector2(-50, -1110), Vector2(400, -1010), Vector2(780, -760),
	Vector2(960, -380), Vector2(1040, 120), Vector2(1100, 800)]
const RIVER_W := 160.0
const LAKES := [
	{"c": Vector2(-190, -800), "r": Vector2(250, 175), "name": "Hồ Tây"},
	{"c": Vector2(500, -215), "r": Vector2(52, 72), "name": "Hồ Gươm"},
]
const DISTRICTS := [
	{"id": "phoco", "name": "Phố cổ", "rect": Rect2(330, -560, 330, 300)},
	{"id": "dongda", "name": "Hoàn Kiếm - Đống Đa", "rect": Rect2(160, -280, 520, 520)},
	{"id": "caugiay", "name": "Cầu Giấy", "rect": Rect2(-900, -480, 560, 400)},
	{"id": "thanhxuan", "name": "Thanh Xuân", "rect": Rect2(-900, -80, 760, 800)},
	{"id": "giaiphong", "name": "Giải Phóng", "rect": Rect2(-140, 240, 820, 480)},
	{"id": "tayho", "name": "Tây Hồ", "rect": Rect2(-500, -1060, 900, 520)},
	{"id": "badinh", "name": "Ba Đình", "rect": Rect2(-340, -560, 680, 290)},
	{"id": "donganh", "name": "Đông Anh", "rect": Rect2(-500, -1460, 1100, 330)},
	{"id": "longbien", "name": "Long Biên", "rect": Rect2(900, -900, 500, 800)},
]
const ROW_NAMES := [
	[0, 0, 15, "Đường khu công nghiệp", Kind.MAIN],
	[1, 0, 15, "Đường làng Hải Bối", Kind.STREET],
	[3, 4, 10, "Âu Cơ", Kind.MAIN],
	[4, 0, 5, "Lạc Long Quân", Kind.STREET],
	[4, 5, 10, "Quảng An", Kind.STREET],
	[5, 0, 15, "Thụy Khuê", Kind.STREET],
	[6, 0, 9, "Hoàng Hoa Thám", Kind.MAIN],
	[6, 9, 15, "Hàng Mã", Kind.STREET],
	[7, 0, 8, "Kim Mã", Kind.MAIN],
	[7, 8, 15, "Hàng Bạc", Kind.STREET],
	[8, 0, 8, "Xuân Thủy", Kind.MAIN],
	[8, 8, 15, "Tràng Tiền", Kind.STREET],
	[9, 0, 15, "Trần Hưng Đạo", Kind.MAIN],
	[10, 0, 8, "Láng", Kind.STREET],
	[10, 8, 15, "Nguyễn Du", Kind.STREET],
	[11, 0, 15, "Đường Vành đai", Kind.MAIN],
	[12, 0, 15, "Lê Văn Lương", Kind.STREET],
	[13, 0, 8, "Nguyễn Trãi", Kind.MAIN],
	[13, 8, 15, "Đại La", Kind.STREET],
	[14, 0, 8, "Triều Khúc", Kind.STREET],
	[14, 8, 15, "Trương Định", Kind.STREET],
	[15, 0, 15, "Kim Đồng", Kind.MAIN],
]
const COL_NAMES := [
	[0, 0, 15, "Phạm Hùng", Kind.MAIN],
	[1, 6, 15, "Trần Thái Tông", Kind.STREET],
	[2, 6, 11, "Duy Tân", Kind.STREET],
	[2, 11, 15, "Khuất Duy Tiến", Kind.STREET],
	[3, 0, 15, "Trần Duy Hưng", Kind.MAIN],
	[4, 5, 15, "Nguyễn Chí Thanh", Kind.STREET],
	[5, 0, 15, "Láng Hạ", Kind.STREET],
	[6, 0, 3, "Võ Chí Công", Kind.MAIN],
	[6, 3, 15, "Nguyễn Khánh Toàn", Kind.STREET],
	[7, 0, 15, "Võ Nguyên Giáp", Kind.MAIN],
	[8, 0, 9, "Phan Đình Phùng", Kind.STREET],
	[8, 9, 15, "Lê Duẩn", Kind.MAIN],
	[9, 4, 9, "Hàng Đào", Kind.STREET],
	[9, 9, 15, "Giải Phóng", Kind.MAIN],
	[10, 4, 9, "Đinh Tiên Hoàng", Kind.STREET],
	[10, 9, 15, "Phố Huế", Kind.STREET],
	[11, 0, 15, "Trần Nhật Duật", Kind.STREET],
	[12, 0, 15, "Yên Phụ", Kind.MAIN],
	[13, 0, 15, "Nguyễn Văn Cừ", Kind.MAIN],
	[14, 0, 15, "Ngọc Lâm", Kind.STREET],
	[15, 0, 15, "Ngô Gia Tự", Kind.STREET],
]
const ONE_WAY := [
	["col", 9, 4, 9, 1],   # Hàng Đào: chỉ đi xuống phía nam
	["row", 7, 8, 12, -1], # Hàng Bạc: chỉ đi về phía tây
	["row", 6, 9, 12, 1],  # Hàng Mã: chỉ đi về phía đông
	["col", 2, 6, 11, -1], # Duy Tân: chỉ đi lên phía bắc
]
const LANDMARKS := {
	"giapbat": {"name": "Bến xe Giáp Bát", "pos": Vector2(440, 640), "kind": "busstation"},
	"mydinh": {"name": "Bến xe Mỹ Đình", "pos": Vector2(-770, -330), "kind": "busstation"},
	"gahanoi": {"name": "Ga Hà Nội", "pos": Vector2(300, -10), "kind": "station"},
	"cholongbien": {"name": "Chợ Long Biên", "pos": Vector2(720, -500), "kind": "market"},
	"chohoa": {"name": "Chợ hoa Quảng An", "pos": Vector2(140, -840), "kind": "flowers"},
	"hangma": {"name": "Phố Hàng Mã", "pos": Vector2(520, -560), "kind": "shops"},
	"trieukhuc": {"name": "Khu trọ Triều Khúc", "pos": Vector2(-560, 560), "kind": "dorm"},
	"phongtro": {"name": "Phòng trọ của bạn", "pos": Vector2(-640, 610), "kind": "home"},
	"donganh": {"name": "Khu công nghiệp Đông Anh", "pos": Vector2(140, -1380), "kind": "factory"},
	"duytan": {"name": "Phố Duy Tân", "pos": Vector2(-560, -300), "kind": "offices"},
	"benhvien": {"name": "Khu bệnh viện Giải Phóng", "pos": Vector2(380, 320), "kind": "hospital"},
	"vanhdai": {"name": "Một đoạn đường vành đai", "pos": Vector2(-120, 140), "kind": "plain"},
	"caulongbien": {"name": "Cầu Long Biên", "pos": Vector2(870, -420), "kind": "bridge"},
	"hoguom": {"name": "Hồ Gươm", "pos": Vector2(500, -215), "kind": "lake"},
	"toanhaDat": {"name": "Tòa nhà Hoàng Kim", "pos": Vector2(-420, -160), "kind": "tower"},
	"vanphongHung": {"name": "Tòa văn phòng Thành Hưng", "pos": Vector2(-580, -200), "kind": "tower"},
	"saybay": {"name": "Điểm đón khách sân bay (cầu Nhật Tân)", "pos": Vector2(140, -1240), "kind": "plain"},
	"nhatamlanh": {"name": "Nhà tạm lánh Bình Minh", "pos": Vector2(-260, 380), "kind": "plain"},
	"chodem": {"name": "Chợ đêm phố cổ", "pos": Vector2(460, -350), "kind": "shops"},
}
var nodes: Array[Vector3] = []          # vị trí nút (y = 0)
var node_land: PackedByteArray = []
var edges: Array[Dictionary] = []        # {a, b, kind, name, oneway(0/1/-1 theo a->b), hidden, lit}
var adj: Array = []                      # danh sách cạnh kề theo nút
var _grid := {}                          # băm không gian cho đoạn đường
const CELL := 60.0
func _init() -> void:
	_build()
static func idx(i: int, j: int) -> int:
	return j * COLS + i
func ij(n: int) -> Vector2i:
	return Vector2i(n % COLS, n / COLS)
static func hash01(a: int, b: int, salt: int = 0) -> float:
	var h := (a * 73856093) ^ (b * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return float(abs(h) % 10000) / 10000.0
static func dist_to_river(p: Vector2) -> float:
	var best := 1e9
	for k in RIVER.size() - 1:
		best = min(best, _seg_dist(p, RIVER[k], RIVER[k + 1]))
	return best
static func in_lake(p: Vector2, margin: float = 0.0) -> bool:
	for l in LAKES:
		var d: Vector2 = (p - l.c) / (l.r + Vector2(margin, margin))
		if d.length() < 1.0:
			return true
	return false
static func is_water(p: Vector2, margin: float = 0.0) -> bool:
	return dist_to_river(p) < RIVER_W * 0.5 + margin or in_lake(p, margin)
static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t: float = clamp((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)
static func river_side(p: Vector2) -> int:
	var best := 1e9
	var side := 0
	for k in RIVER.size() - 1:
		var a: Vector2 = RIVER[k]
		var b: Vector2 = RIVER[k + 1]
		var d := _seg_dist(p, a, b)
		if d < best:
			best = d
			side = 1 if (b - a).cross(p - a) < 0.0 else 0
	return side
func district_at(p: Vector2) -> String:
	for d in DISTRICTS:
		if d.rect.has_point(p):
			return d.id
	return "thanhxuan"
func district_name(p: Vector2) -> String:
	for d in DISTRICTS:
		if d.rect.has_point(p):
			return d.name
	return "Hà Nội"
func _build() -> void:
	for j in ROWS:
		for i in COLS:
			var base := Vector2(X0 + i * SPACING, Z0 + j * SPACING)
			var jit := Vector2(hash01(i, j, 1) - 0.5, hash01(i, j, 2) - 0.5) * 26.0
			var p := base + jit
			var land := not is_water(p, 18.0)
			var side := river_side(p)
			if side == 1:
				var keep := (p.y < -1150.0 and p.x > -560.0 and p.x < 560.0) or (p.x > 900.0 and p.y > -860.0 and p.y < -120.0)
				land = land and keep
			nodes.append(Vector3(p.x, 0, p.y))
			node_land.append(1 if land else 0)
			adj.append([])
	for j in ROWS:
		for i in COLS:
			if i + 1 < COLS:
				_try_edge(idx(i, j), idx(i + 1, j), "row", j, i)
			if j + 1 < ROWS:
				_try_edge(idx(i, j), idx(i, j + 1), "col", i, j)
	_bridge_col(7, "Cầu Nhật Tân")
	_bridge_row_at(-430.0, "Cầu Long Biên")
	_bridge_row_at(-170.0, "Cầu Chương Dương")
	_add_alleys()
	_remove_isolated()
	for e in edges.size():
		_index_edge(e)
func _name_for(axis: String, line: int, pos: int) -> Array:
	var table: Array = ROW_NAMES if axis == "row" else COL_NAMES
	for r in table:
		if r[0] == line and pos >= r[1] and pos < r[2]:
			return [r[3], r[4]]
	return ["", Kind.STREET]
func _try_edge(a: int, b: int, axis: String, line: int, pos: int) -> void:
	if node_land[a] == 0 or node_land[b] == 0:
		return
	var pa := Vector2(nodes[a].x, nodes[a].z)
	var pb := Vector2(nodes[b].x, nodes[b].z)
	for k in 9:
		var q := pa.lerp(pb, (k + 1) / 10.0)
		if is_water(q, 8.0):
			return
	if river_side(pa) != river_side(pb):
		return
	var nk: Array = _name_for(axis, line, pos)
	var name: String = nk[0]
	var kind: int = nk[1]
	if name == "":
		name = _generic_name(a, b)
	var ow := 0
	for o in ONE_WAY:
		if o[0] == axis and o[1] == line and pos >= o[2] and pos < o[3]:
			ow = o[4]
	_add_edge(a, b, kind, name, ow, false)
func _generic_name(a: int, b: int) -> String:
	var names := ["Phố Văn Cao", "Phố Đội Cấn", "Phố Linh Lang", "Phố Liễu Giai", "Phố Vạn Phúc",
		"Phố Ngọc Khánh", "Phố Giảng Võ", "Phố Cát Linh", "Phố Hào Nam", "Phố Thái Hà",
		"Phố Chùa Bộc", "Phố Tây Sơn", "Phố Thái Thịnh", "Phố Yên Lãng", "Phố Trung Liệt"]
	return names[int(hash01(a, b, 7) * names.size())]
func _add_edge(a: int, b: int, kind: int, name: String, oneway: int, hidden: bool) -> int:
	var e := {"a": a, "b": b, "kind": kind, "name": name, "oneway": oneway, "hidden": hidden,
		"len": nodes[a].distance_to(nodes[b])}
	edges.append(e)
	var id := edges.size() - 1
	adj[a].append(id)
	adj[b].append(id)
	return id
func _bridge_col(i: int, name: String) -> void:
	var south := -1
	for j in range(ROWS - 1, -1, -1):
		var n := idx(i, j)
		if node_land[n] == 1 and river_side(Vector2(nodes[n].x, nodes[n].z)) == 0:
			south = n
		elif south >= 0 and node_land[n] == 0:
			for j2 in range(j - 1, -1, -1):
				var m := idx(i, j2)
				if node_land[m] == 1:
					_add_edge(south, m, Kind.BRIDGE, name, 0, false)
					return
			return
func _bridge_row_at(z: float, name: String) -> void:
	var j := int(round((z - Z0) / SPACING))
	var west := -1
	for i in COLS:
		var n := idx(i, j)
		if node_land[n] == 1 and river_side(Vector2(nodes[n].x, nodes[n].z)) == 0:
			west = n
		elif west >= 0 and node_land[n] == 0:
			for i2 in range(i + 1, COLS):
				var m := idx(i2, j)
				if node_land[m] == 1:
					_add_edge(west, m, Kind.BRIDGE, name, 0, false)
					return
			return
func _add_alleys() -> void:
	var count := 0
	for j in ROWS - 1:
		for i in COLS - 1:
			if hash01(i, j, 11) > 0.42:
				continue
			var a := idx(i, j)
			var b := idx(i + 1, j)
			var c := idx(i, j + 1)
			var d := idx(i + 1, j + 1)
			if node_land[a] + node_land[b] + node_land[c] + node_land[d] < 4:
				continue
			var e_top := _find_edge(a, b)
			var e_bot := _find_edge(c, d)
			if e_top < 0 or e_bot < 0:
				continue
			if edges[e_top].kind == Kind.BRIDGE or edges[e_bot].kind == Kind.BRIDGE:
				continue
			var t := 0.35 + hash01(i, j, 12) * 0.3
			var n1 := _split_edge(e_top, t)
			var e_bot2 := _find_edge(c, d)
			var n2 := _split_edge(e_bot2, t)
			var nm := "Ngõ %d %s" % [10 + int(hash01(i, j, 13) * 280) * 2, edges[_find_any(n1)].name.replace("Phố ", "")]
			_add_edge(n1, n2, Kind.ALLEY, nm, 0, true)
			count += 1
func _find_any(n: int) -> int:
	for e in adj[n]:
		if edges[e].kind != Kind.ALLEY:
			return e
	return adj[n][0]
func _find_edge(a: int, b: int) -> int:
	for e in adj[a]:
		var ed: Dictionary = edges[e]
		if (ed.a == a and ed.b == b) or (ed.a == b and ed.b == a):
			return e
	return -1
func _split_edge(e: int, t: float) -> int:
	var ed: Dictionary = edges[e]
	var p: Vector3 = nodes[ed.a].lerp(nodes[ed.b], t)
	nodes.append(p)
	node_land.append(1)
	adj.append([])
	var n := nodes.size() - 1
	var old_b: int = ed.b
	adj[old_b].erase(e)
	ed.b = n
	ed.len = nodes[ed.a].distance_to(p)
	adj[n].append(e)
	_add_edge(n, old_b, ed.kind, ed.name, ed.oneway, ed.hidden)
	return n
func _remove_isolated() -> void:
	for n in nodes.size():
		if adj[n].is_empty():
			node_land[n] = 0
func _index_edge(e: int) -> void:
	var a := nodes[edges[e].a]
	var b := nodes[edges[e].b]
	var steps := int(ceil(a.distance_to(b) / (CELL * 0.5))) + 1
	for k in steps + 1:
		var p := a.lerp(b, float(k) / steps)
		var key := Vector2i(floor(p.x / CELL), floor(p.z / CELL))
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				var kk := key + Vector2i(dx, dz)
				if not _grid.has(kk):
					_grid[kk] = []
				if not _grid[kk].has(e):
					_grid[kk].append(e)
func edges_near(p: Vector3) -> Array:
	return _grid.get(Vector2i(floor(p.x / CELL), floor(p.z / CELL)), [])
func edge_dir(e: int) -> Vector3:
	var ed: Dictionary = edges[e]
	return (nodes[ed.b] - nodes[ed.a]).normalized()
func project(p: Vector3, e: int) -> Dictionary:
	var ed: Dictionary = edges[e]
	var a: Vector3 = nodes[ed.a]
	var b: Vector3 = nodes[ed.b]
	var ab := b - a
	ab.y = 0
	var ap := p - a
	ap.y = 0
	var t: float = clamp(ap.dot(ab) / ab.length_squared(), 0.0, 1.0)
	var q := a + ab * t
	var off := p - q
	off.y = 0
	var dir := ab.normalized()
	var lateral := dir.cross(Vector3.UP).dot(off) * -1.0
	return {"t": t, "point": q, "dist": off.length(), "lateral": lateral}
func nearest_edge(p: Vector3, include_hidden: bool = true) -> Dictionary:
	var best := {"edge": -1, "dist": 1e9}
	for e in edges_near(p):
		if not include_hidden and edges[e].hidden:
			continue
		var pr := project(p, e)
		if pr.dist < best.dist:
			best = pr
			best["edge"] = e
	return best
func half_corridor(e: int) -> float:
	var k: int = edges[e].kind
	return WIDTH[k] * 0.5 + SIDEWALK[k]
func is_drivable(p: Vector3, radius: float = 0.5) -> bool:
	for e in edges_near(p):
		var pr := project(p, e)
		if pr.dist < half_corridor(e) - radius:
			return true
	return false
func nearest_node(p: Vector3) -> int:
	var best := -1
	var bd := 1e9
	for e in edges_near(p):
		for n in [edges[e].a, edges[e].b]:
			var d := nodes[n].distance_squared_to(p)
			if d < bd:
				bd = d
				best = n
	if best == -1:
		for n in nodes.size():
			if node_land[n] == 0:
				continue
			var d := nodes[n].distance_squared_to(p)
			if d < bd:
				bd = d
				best = n
	return best
func other(e: int, n: int) -> int:
	return edges[e].b if edges[e].a == n else edges[e].a
func can_travel(e: int, from: int) -> bool:
	var ow: int = edges[e].oneway
	if ow == 0:
		return true
	var ed: Dictionary = edges[e]
	var dd: Vector3 = nodes[ed.b] - nodes[ed.a]
	var forward_ab := (dd.x + dd.z) > 0.0
	var going_ab = from == ed.a
	return (going_ab == forward_ab) == (ow > 0)
func is_wrong_way(e: int, heading: Vector3) -> bool:
	var ed: Dictionary = edges[e]
	if ed.oneway == 0:
		return false
	var d := edge_dir(e)
	var allowed_ab := can_travel(e, ed.a)
	var allowed := d if allowed_ab else -d
	return heading.dot(allowed) < -0.4
func degree(n: int) -> int:
	return adj[n].size()
func node_has_main(n: int) -> bool:
	for e in adj[n]:
		if edges[e].kind == Kind.MAIN:
			return true
	return false
func find_path(from_n: int, to_n: int, known_alleys: Dictionary, avoid_traffic: Callable = Callable()) -> Array:
	if from_n < 0 or to_n < 0:
		return []
	var open := {from_n: true}
	var came := {}
	var g := {from_n: 0.0}
	var f := {from_n: nodes[from_n].distance_to(nodes[to_n])}
	var guard := 0
	while not open.is_empty() and guard < 20000:
		guard += 1
		var cur := -1
		var cf := 1e18
		for n in open:
			if f[n] < cf:
				cf = f[n]
				cur = n
		if cur == to_n:
			var path := [cur]
			while came.has(cur):
				cur = came[cur]
				path.push_front(cur)
			return path
		open.erase(cur)
		for e in adj[cur]:
			var ed: Dictionary = edges[e]
			if ed.hidden and not known_alleys.has(e):
				continue
			if not can_travel(e, cur):
				continue
			var nb := other(e, cur)
			var cost: float = ed.len
			if ed.kind == Kind.ALLEY:
				cost *= 1.15
			if avoid_traffic.is_valid():
				cost *= avoid_traffic.call(e)
			var ng: float = g[cur] + cost
			if ng < g.get(nb, 1e18):
				came[nb] = cur
				g[nb] = ng
				f[nb] = ng + nodes[nb].distance_to(nodes[to_n])
				open[nb] = true
	return []
func edge_between(a: int, b: int) -> int:
	return _find_edge(a, b)
func edge_name_between(a: int, b: int) -> String:
	var e := _find_edge(a, b)
	return edges[e].name if e >= 0 else ""
var landmark_curb := {}      # id -> chỗ tấp xe trước cửa, do CityBuilder tính khi đặt công trình
func curb_of(id: String) -> Dictionary:
	return landmark_curb.get(id, curb_point(landmark_pos(id)))
func landmark_pos(id: String) -> Vector3:
	var p: Vector2 = LANDMARKS[id].pos
	return Vector3(p.x, 0, p.y)
func curb_point(p: Vector3) -> Dictionary:
	var ne := nearest_edge(p, false)
	if ne.edge < 0:
		return {"pos": p, "edge": -1}
	var e: int = ne.edge
	var d := edge_dir(e)
	var right := d.cross(Vector3.UP)
	var side := 1.0 if (p - ne.point).dot(right) >= 0.0 else -1.0
	var w: float = WIDTH[edges[e].kind] * 0.5
	var t: float = clamp(ne.t, 0.15, 0.85)
	var q: Vector3 = nodes[edges[e].a].lerp(nodes[edges[e].b], t)
	return {"pos": q + right * side * (w + 1.0), "road": q + right * side * (w - 1.6), "edge": e, "side": side}
#== GPS
class_name GPS
extends Node3D
signal rerouted
signal arrived
var map: CityMap
var traffic: Traffic
var bike: Bike
var active := false
var dest := Vector3.ZERO
var dest_label := ""
var route: PackedVector3Array = []   # các điểm tuyến (tâm đường)
var route_nodes: Array = []
var remaining := 0.0
var _seg := 0
var tail: Array = []                  # đường đua: các điểm đi tiếp sau mốc đang tới
var _off_t := 0.0
var _ribbon: MeshInstance3D
var _ribbon_t := 0.0
var _announced := {}
var last_reroute_ms := 0.0
var hint_alley := -1                  # ngõ khách chỉ, tạm thời cho phép dùng
var next_turn_text := ""
var next_turn_dist := 0.0
var next_turn_dir := 0               # -1 trái, 1 phải, 0 thẳng, 2 quay đầu
var _behind := false
func setup(m: CityMap, t: Traffic, b: Bike) -> void:
	map = m
	traffic = t
	bike = b
	_ribbon = MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/gps.gdshader")
	_ribbon.material_override = mat
	_ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ribbon)
	b.assist_target = assist_point
func set_destination(p: Vector3, label: String) -> void:
	dest = p
	dest_label = label
	active = true
	_announced.clear()
	compute()
func clear() -> void:
	active = false
	route = PackedVector3Array()
	_ribbon.mesh = null
	next_turn_text = ""
func _known() -> Dictionary:
	var k := Game.known_alleys_dict()
	if hint_alley >= 0:
		k[hint_alley] = true
	return k
func compute() -> void:
	var t0 := Time.get_ticks_usec()
	var known := _known()
	var cost := func(e: int) -> float: return 1.0 + traffic.congestion(e) * 1.6 if traffic else 1.0
	var ne := map.nearest_edge(bike.position)
	var de := map.nearest_edge(dest)
	if ne.edge < 0 or de.edge < 0:
		return
	var ed: Dictionary = map.edges[ne.edge]
	var fwd := bike.forward()
	var direct: Vector3 = de.point - ne.point
	if ne.edge == de.edge and (direct.length() < 25.0 or not map.is_wrong_way(ne.edge, direct.normalized())):
		_set_route([], ne.point, de.point, t0)
		return
	var best: Array = []
	var best_cost := INF
	for start in [ed.a, ed.b]:
		var to_start: Vector3 = map.nodes[start] - bike.position
		var penalty: float = 0.0 if to_start.dot(fwd) > 0.0 else 150.0
		if not map.can_travel(ne.edge, map.other(ne.edge, start)) and map.edges[ne.edge].oneway != 0:
			penalty += 400.0
		for goal in [map.edges[de.edge].a, map.edges[de.edge].b]:
			var path := map.find_path(start, goal, known, cost)
			if path.is_empty():
				continue
			if path.size() > 1 and (path[1] == map.other(ne.edge, start) or path[path.size() - 2] == map.other(de.edge, goal)):
				continue
			var c := penalty + to_start.length() + _path_len(path) + map.nodes[goal].distance_to(dest)
			if c < best_cost:
				best_cost = c
				best = path
	if best.is_empty():
		best = map.find_path(map.nearest_node(bike.position), map.nearest_node(dest), known, cost)
	if best.is_empty():
		return
	_set_route(best, ne.point, de.point, t0)
func _set_route(best: Array, from: Vector3, to: Vector3, t0: int) -> void:
	route_nodes = best
	route = PackedVector3Array()
	route.append(from)
	for n in best:
		route.append(map.nodes[n])
	route.append(to)
	for p in tail:
		route.append(p)
	_seg = 0
	remaining = 0.0
	for i in route.size() - 1:
		remaining += route[i].distance_to(route[i + 1])
	last_reroute_ms = (Time.get_ticks_usec() - t0) / 1000.0
	_rebuild_ribbon()
	rerouted.emit()
func _path_len(path: Array) -> float:
	var l := 0.0
	for i in path.size() - 1:
		l += map.nodes[path[i]].distance_to(map.nodes[path[i + 1]])
	return l
func _closest_on_route(p: Vector3) -> Dictionary:
	var best := {"i": 0, "d": INF, "q": p, "t": 0.0}
	var from: int = max(0, _seg - 1)
	var to: int = min(route.size() - 1, _seg + 12)
	for i in range(from, to):
		var a := route[i]
		var b := route[i + 1]
		var ab := b - a
		var t: float = clamp((p - a).dot(ab) / max(0.001, ab.length_squared()), 0.0, 1.0)
		var q := a + ab * t
		var d := Vector2(p.x - q.x, p.z - q.z).length()
		if d < best.d:
			best = {"i": i, "d": d, "q": q, "t": t}
	return best
func route_heading() -> Vector3:
	if not active or route.size() < 2:
		return Vector3.ZERO
	var c := _closest_on_route(bike.position)
	for i in range(c.i + 1, route.size()):
		var d: Vector3 = route[i] - c.q
		d.y = 0.0
		if d.length() > 1.0:
			return d.normalized()
	return Vector3.ZERO
func assist_point(p: Vector3, ahead: float) -> Vector3:
	if not active or route.size() < 2:
		return Vector3.INF
	var c := _closest_on_route(p)
	var i: int = c.i
	var q: Vector3 = c.q
	var left := ahead
	while i < route.size() - 1:
		var seg_end := route[i + 1]
		var d := q.distance_to(seg_end)
		if d >= left:
			var dir := (seg_end - q).normalized()
			var pt := q + dir * left
			var right := dir.cross(Vector3.UP)
			var ne := map.nearest_edge(pt)
			var off := 0.0
			if ne.edge >= 0 and map.edges[ne.edge].oneway == 0 and map.edges[ne.edge].kind != CityMap.Kind.ALLEY:
				off = CityMap.WIDTH[map.edges[ne.edge].kind] * 0.25
			return pt + right * off
		left -= d
		q = seg_end
		i += 1
	return route[route.size() - 1]
func _process(delta: float) -> void:
	if not active or route.size() < 2:
		return
	var c := _closest_on_route(bike.position)
	_seg = c.i
	if c.d > 16.0:
		_off_t += delta
		if _off_t > 0.9:
			_off_t = 0.0
			compute()
			Voice.speak("Đang tìm đường mới", "nav", "", "Đang tìm đường mới.")
			return
	else:
		_off_t = 0.0
	remaining = c.q.distance_to(route[_seg + 1])
	for i in range(_seg + 1, route.size() - 1):
		remaining += route[i].distance_to(route[i + 1])
	_update_turns(c)
	_ribbon_t -= delta
	if _ribbon_t <= 0.0:
		_ribbon_t = 0.2
		_rebuild_ribbon()
	if remaining < 12.0:
		arrived.emit()
func _update_turns(c: Dictionary) -> void:
	next_turn_text = ""
	next_turn_dir = 0
	var head := route_heading()
	if remaining > 12.0 and head.dot(bike.forward()) < (-0.1 if _behind else -0.4):
		next_turn_dir = 2
		next_turn_text = "Quay đầu xe (dừng lại, nhấn R)"
		next_turn_dist = 0.0
		if not _behind:
			_behind = true
			Voice.speak("Quay đầu xe", "nav", "", "Quay đầu xe.")
		return
	_behind = false
	var dist: float = c.q.distance_to(route[_seg + 1])
	for i in range(_seg + 1, route.size() - 1):
		var a := route[i - 1]
		var b := route[i]
		var n := route[i + 1]
		var d0 := (b - a).normalized()
		var d1 := (n - b).normalized()
		var cr := d0.cross(d1).y
		var ang := acos(clamp(d0.dot(d1), -1.0, 1.0))
		if ang > 0.6:
			var dirw := "phải" if cr < 0.0 else "trái"
			next_turn_dir = 1 if cr < 0.0 else -1
			var street := ""
			var ni := i - 1
			if ni >= 0 and ni + 1 < route_nodes.size():
				street = map.edge_name_between(route_nodes[ni], route_nodes[ni + 1])
			next_turn_text = "Rẽ %s%s" % [dirw, (" vào " + street) if street != "" else ""]
			next_turn_dist = dist
			var key := "%d_%s" % [i, "far" if dist > 60.0 else "near"]
			if dist < 130.0 and dist > 60.0 and not _announced.has(key):
				_announced[key] = true
				Voice.speak("%d mét nữa %s" % [int(round(dist / 10.0) * 10), next_turn_text.to_lower()], "nav", "", "Sắp tới, rẽ %s." % dirw)
			elif dist <= 35.0 and not _announced.has(key):
				_announced[key] = true
				Voice.speak(next_turn_text, "nav", "", "Rẽ %s." % dirw)
			return
		dist += b.distance_to(n)
	next_turn_text = "Đi thẳng tới " + dest_label
	next_turn_dist = remaining
	if remaining < 60.0 and not _announced.has("arrive"):
		_announced["arrive"] = true
		Voice.speak("Sắp đến nơi", "nav", "", "Sắp đến nơi.")
func _to_right_lane(pts: Array[Vector3]) -> Array[Vector3]:
	var clean: Array[Vector3] = []
	for p in pts:
		if clean.is_empty() or clean[-1].distance_to(p) > 0.5:
			clean.append(p)
	if clean.size() < 2:
		return pts
	var dirs: Array[Vector3] = []
	var offs: Array[Vector3] = []
	for i in clean.size() - 1:
		var d := (clean[i + 1] - clean[i]).normalized()
		var ne := map.nearest_edge((clean[i] + clean[i + 1]) * 0.5)
		var off := 0.0
		if ne.edge >= 0 and map.edges[ne.edge].oneway == 0 and map.edges[ne.edge].kind != CityMap.Kind.ALLEY:
			off = CityMap.WIDTH[map.edges[ne.edge].kind] * 0.25
		dirs.append(d)
		offs.append(d.cross(Vector3.UP) * off)
	var out: Array[Vector3] = [clean[0] + offs[0]]
	for i in range(1, clean.size() - 1):
		var a := clean[i] + offs[i - 1]
		var b := clean[i] + offs[i]
		var den := dirs[i - 1].x * dirs[i].z - dirs[i - 1].z * dirs[i].x
		if absf(den) > 0.35:
			var k := ((b.x - a.x) * dirs[i].z - (b.z - a.z) * dirs[i].x) / den
			out.append(a + dirs[i - 1] * k)
		else:
			out.append(clean[i] + (offs[i - 1] + offs[i]) * 0.5)
	out.append(clean[-1] + offs[-1])
	return out
func _rebuild_ribbon() -> void:
	if route.size() < 2:
		_ribbon.mesh = null
		return
	var kit := MeshKit.new()
	var c := _closest_on_route(bike.position)
	var pts: Array[Vector3] = [c.q]
	var total := 0.0
	for i in range(c.i + 1, route.size()):
		var p := route[i]
		total += pts[pts.size() - 1].distance_to(p)
		pts.append(p)
		if total > 380.0:
			break
	pts = _to_right_lane(pts)
	var vacc := 0.0
	var w := 1.1
	for i in pts.size() - 1:
		var a: Vector3 = pts[i] + Vector3.UP * 0.07
		var b: Vector3 = pts[i + 1] + Vector3.UP * 0.07
		var dir := (b - a).normalized()
		var r := dir.cross(Vector3.UP) * w
		var l := a.distance_to(b)
		var uv0 := vacc
		var uv1 := vacc + l
		vacc += l
		for t in [[a - r, Vector2(-1, uv0)], [b + r, Vector2(1, uv1)], [b - r, Vector2(-1, uv1)], [a - r, Vector2(-1, uv0)], [a + r, Vector2(1, uv0)], [b + r, Vector2(1, uv1)]]:
			kit.v.append(t[0]); kit.n.append(Vector3.UP); kit.c.append(Color.WHITE); kit.uv.append(t[1])
		var cap := r.length()
		kit.v.append(b + Vector3(-cap, 0, -cap)); kit.v.append(b + Vector3(cap, 0, cap)); kit.v.append(b + Vector3(cap, 0, -cap))
		for k in 3:
			kit.n.append(Vector3.UP); kit.c.append(Color.WHITE); kit.uv.append(Vector2(0, uv1))
	_ribbon.mesh = kit.to_mesh()
#== Police
class_name Police
extends Node3D
signal pulled_over(reason: String, fine: int, lines: Array)
const SEE_RANGE := 85.0
const FINES := {"red": 800000, "wrong": 300000, "alcohol": 2000000,
	"lane": 100000, "speed": 400000, "sidewalk": 100000, "line": 100000, "hit_run": 1500000}
var map: CityMap
var city: CityBuilder
var bike: Bike
var posts: Array = []        # [{pos, dir, alcohol, mesh, checked}]
var rng := RandomNumberGenerator.new()
var _cool := 0.0
func setup(m: CityMap, c: CityBuilder, b: Bike) -> void:
	map = m
	city = c
	bike = b
	rng.randomize()
func place_for_phase(day: int, phase: String) -> void:
	for p in posts:
		if is_instance_valid(p.mesh):
			p.mesh.queue_free()
	posts.clear()
	if Game.relaxed():
		return
	var n := 1
	if phase == "toi":
		n = 3
	elif day >= 3:
		n = 2
	n += maxi(0, WildDirector.level() - 1)      # tai tiếng thì chốt cũng dày hơn
	var mains: Array = []
	for e in map.edges.size():
		var ed: Dictionary = map.edges[e]
		if ed.kind == CityMap.Kind.MAIN and not ed.hidden:
			mains.append(e)
	if mains.is_empty():
		return
	for i in n:
		var e: int = mains[rng.randi() % mains.size()]
		var ed: Dictionary = map.edges[e]
		var a: Vector3 = map.nodes[ed.a]
		var b: Vector3 = map.nodes[ed.b]
		var t := rng.randf_range(0.35, 0.65)
		var mid := a.lerp(b, t)
		var dir := (b - a).normalized()
		var right := dir.cross(Vector3.UP)
		var side := map.half_corridor(e) - 1.5
		var pos := mid + right * side
		posts.append({"pos": pos, "dir": dir, "alcohol": phase == "toi" and i == 0, "mesh": _build(pos, dir), "checked": false, "edge": e})
func _build(pos: Vector3, dir: Vector3) -> MeshInstance3D:
	var kit := MeshKit.new()
	var yaw := atan2(dir.x, dir.z)
	var b := Basis(Vector3.UP, yaw)
	var khaki := Color("#c9b45a")
	kit.box(Transform3D(b, pos + Vector3.UP * 0.4), Vector3(1.2, 0.8, 0.6), Color("#e8e2cf"))
	kit.cylinder(pos + b * Vector3(0.5, 0, 0), 0.04, 2.2, Color("#444444"))
	kit.cone(pos + b * Vector3(0.5, 2.1, 0), 1.3, 0.5, Color("#d8c86a"), 8)
	for k in 2:
		var pp: Vector3 = pos + b * Vector3(-0.9 - k * 0.8, 0, 0.6)
		Figure.add(kit, Transform3D(b, pp), {"shirt": khaki, "pants": Color("#8f7f3f"), "shoes": Color("#181818"), "wear": "somi", "cut": "dinh", "q": 9})
		kit.sq(Transform3D(b, pp + Vector3.UP * 1.66), Vector3(0.165, 0.045, 0.175), 0.9, Color("#e9e3c8"), 12, 5)
		kit.sq(Transform3D(b, pp + b * Vector3(0, 1.625, 0.145)), Vector3(0.11, 0.012, 0.07), 0.8, Color("#1c1c1c"), 9, 4)
		kit.box(Transform3D(b, pp + b * Vector3(0.28, 0.78, 0.16)), Vector3(0.04, 0.45, 0.04), Color("#ff5a2a"), 1.0)
	for k in 4:
		var cp: Vector3 = pos + b * Vector3(-1.5, 0, -2.0 - k * 1.6)
		kit.cone(cp, 0.22, 0.6, Color("#ff6a1a"), 6)
	var mi := MeshInstance3D.new()
	mi.mesh = kit.to_mesh()
	mi.material_override = city.mat_city
	add_child(mi)
	return mi
func clear_posts() -> void:
	for p in posts:
		if is_instance_valid(p.mesh):
			p.mesh.queue_free()
	posts.clear()
func _near_post() -> Dictionary:
	for p in posts:
		var d: Vector3 = bike.position - p.pos
		if d.length() < SEE_RANGE:
			return p
	return {}
func near_post() -> bool:
	return not _near_post().is_empty()
func pull(reason: String) -> bool:
	if Game.relaxed() or _cool > 0.0 or not near_post():
		return false
	_cool = 60.0
	pulled_over.emit(reason, FINES[reason], [Narr.FIXED.stop, "“" + ContentStreet.POLICE_OPEN[reason] + "”"])
	return true
func on_red_light() -> bool:
	return pull("red")
func on_wrong_way() -> bool:
	return pull("wrong")
func _process(delta: float) -> void:
	_cool = max(0.0, _cool - delta)
	if bike == null or Game.paused:
		return
	for p in posts:
		if p.checked or not p.alcohol:
			continue
		if bike.position.distance_to(p.pos) < 14.0:
			p.checked = true
			if Game.s.get("drank_tonight", false):
				pulled_over.emit("alcohol", FINES.alcohol, [
					Narr.FIXED.alco1,
					Narr.FIXED.alco2,
					"Biên bản: điều khiển xe máy khi trong người có nồng độ cồn. Phạt %s, tạm giữ xe đến sáng." % Game.fmt_money(FINES.alcohol),
					Narr.FIXED.alco3])
			else:
				pulled_over.emit("check", 0, [
					Narr.FIXED.alco_ok,
					Narr.FIXED.alco_bye])
#== Stage
class_name Stage
extends Node3D
const L := StageActor.LAYER
const ME := Color("#e8711a")
const DAT := Color("#3f7d52")
const SON := Color("#3a6fb5")
var cam: Camera3D
var env: Environment
var current := ""
var _set: Node3D
var _fade: ColorRect
var _shots: Array = []            # [vị trí, điểm nhìn, góc mở]
var _shot := 0
var _t := 0.0
var _plan: Array = []             # [giây, số góc máy]
var tilt := 0.0                   # độ cúi máy, để chừa chỗ cho khung lời phía dưới
var _ticks: Array[Callable] = []  # cử động nhỏ của cảnh
var _phone: Node3D
var me: StageActor               # nhân vật của mình trong phòng
var son: StageActor
var cast := {}                    # ai đang có mặt trong cảnh, để cho họ cử động: {"dat": StageActor}
var bounds := Rect2()             # chỗ được đi lại (x, z) khi cảnh cho đi
var _ball_n: Node3D
var _me_o := {}
var walking := false              # vừa di chuyển ở khung hình này
var _buzz := 0.0
var _prev_cam: Camera3D
var rng := RandomNumberGenerator.new()
var room: RoomView                # phòng 204 có ánh sáng tính sẵn
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	position = Vector3(0, -500, 0)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 120.0
	cam.cull_mask = L
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.45
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.15
	cam.environment = env
	add_child(cam)
	var cl := CanvasLayer.new()
	cl.layer = 15
	add_child(cl)
	_fade = ColorRect.new()
	_fade.color = Color("#0b0708")
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	cl.add_child(_fade)
func is_open() -> bool:
	return current != ""
func open(name: String, o: Dictionary = {}) -> void:
	var key := name + str(o)
	if key == current:
		return
	if _set:
		_set.queue_free()
	else:
		_prev_cam = get_viewport().get_camera_3d()
	current = key
	_set = Node3D.new()
	add_child(_set)
	room = null
	StageActor.room = {}
	env.tonemap_exposure = 1.45
	_ticks.clear()
	_shots.clear()
	_phone = null
	_tmp.clear()
	me = null
	son = null
	cast.clear()
	me_look = {}
	props = null
	cat = null
	bounds = Rect2()
	_ball_n = null
	cam.h_offset = 0.0
	rng.seed = hash(name)
	call("_" + name, o)
	_shot = 0
	_t = 0.0
	_plan.clear()
	tilt = 0.0 if o.get("call", false) else 0.13
	_aim(1.0)
	cam.current = true
	_fade.modulate.a = 1.0
	create_tween().tween_property(_fade, "modulate:a", 0.0, 0.45)
func close() -> void:
	if current == "":
		return
	current = ""
	StageActor.room = {}
	_set.queue_free()
	_set = null
	_ticks.clear()
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	_fade.modulate.a = 1.0
	create_tween().tween_property(_fade, "modulate:a", 0.0, 0.4)
func shot(i: int) -> void:
	_plan.clear()
	_shot = clampi(i, 0, _shots.size() - 1)
func cut(i: int) -> void:
	shot(i)
	_aim(1.0)
func pan(plan: Array) -> void:
	_plan = plan
func buzz() -> void:
	_buzz = 1.1
func _aim(k: float) -> void:
	var s: Array = _shots[_shot]
	var d := Vector3(sin(_t * 0.31) * 0.05, sin(_t * 0.43) * 0.025, 0)
	var want := Transform3D(Basis(), position + s[0] + d).looking_at(position + s[1], Vector3.UP).rotated_local(Vector3.RIGHT, -deg_to_rad(s[2]) * tilt)
	cam.global_transform = cam.global_transform.interpolate_with(want, k)
	cam.fov = lerpf(cam.fov, s[2], k)
func _process(delta: float) -> void:
	if current == "":
		return
	_t += delta
	while not _plan.is_empty() and _t >= _plan[0][0]:
		_shot = clampi(_plan.pop_front()[1], 0, _shots.size() - 1)
	_aim(1.0 - exp(-delta * 2.2))
	for c in _ticks:
		c.call(_t, delta)
	if _phone and _buzz > 0.0:
		_buzz -= delta
		_phone.rotation.y = 0.5 + (sin(_t * 90.0) * 0.05 if _buzz > 0.0 else 0.0)
func _box(p: Vector3, s: Vector3, c: Color, glow: float = 0.0, par: Node3D = null) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = s
	return StageActor.mesh(par if par else _set, m, c, p, glow)
static var _soft_cache := {}
func _soft(p: Vector3, size: Vector3, c: Color) -> MeshInstance3D:
	if not _soft_cache.has(size):
		var k := MeshKit.new()
		k.sq(Transform3D(), size * 0.5, 0.28, Color.WHITE, 28, 12)
		_soft_cache[size] = k.to_mesh()
	return StageActor.mesh(_set, _soft_cache[size], c, p)
func _cyl(p: Vector3, r: float, h: float, c: Color, glow: float = 0.0, r2: float = -1.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r if r2 < 0.0 else r2
	m.height = h
	m.radial_segments = 20
	return StageActor.mesh(_set, m, c, p, glow)
func _ball(p: Vector3, r: float, c: Color, sc: Vector3 = Vector3.ONE, glow: float = 0.0) -> MeshInstance3D:
	return StageActor.ball(_set, r, c, p, sc, glow)
func _actor(o: Dictionary) -> StageActor:
	var a := StageActor.new()
	_set.add_child(a)
	return a.build(o)
func _me(o: Dictionary) -> StageActor:
	return _actor({"shirt": ME, "pants": Color("#2f3a4c")}.merged(o, true))
func _join(who: String, a: StageActor) -> void:
	a.set_meta("base", a.anim)
	if who == "me":
		me = a
	cast[who] = a
func set_me(o: Dictionary) -> void:
	if me:
		if not o.has("at"): o.at = Vector3(me.position.x, _floor_y(me.position), me.position.z)
		if not o.has("yaw"): o.yaw = me.rotation.y
		me.queue_free()
	me = _me((me_look if not me_look.is_empty() else {"shirt": Color("#efe9da"), "shorts": true, "long_sleeve": false}).merged(o, true))
	me.set_meta("pose", o.get("pose", "stand"))
func set_son(o: Dictionary) -> void:
	if son:
		son.queue_free()
	son = _actor({"shirt": SON, "hair": Color("#5b3a22"), "shorts": true}.merged(o, true))
func sitting() -> bool:
	return me.get_meta("pose", "stand") != "stand"
var me_look := {}                # đang ở ngoài đường thì mặc áo khoác, không phải đồ ở nhà
var props: Node3D                # đồ vật của cuộc gặp, đẩy đi được
var cat: Node3D
func _ven_duong(o: Dictionary) -> void:
	RoadsideSet.ven_duong(self, o)
func _quan_nuoc(o: Dictionary) -> void:
	RoadsideSet.quan_nuoc(self, o)
var _tmp: Array = []             # đồ chỉ có lúc nấu, lúc ăn
func cook(on: bool) -> void:
	_clear_tmp()
	if not on:
		return
	set_me({"pose": "crouch", "anim": "cook", "at": Vector3(1.55, 0, 0.2), "yaw": PI * 0.5})
	me.hold(1.0, "sticks")
	var n := _set.get_child_count()
	for k in 7:      # lửa xanh quanh kiềng
		var a := TAU * k / 7.0
		_ball(Vector3(2.12 + cos(a) * 0.075, 0.525, 0.2 + sin(a) * 0.075), 0.018, Color("#5aa8ff"), Vector3(0.8, 1.6, 0.8), 3.0)
	_omni(Vector3(2.0, 0.75, 0.2), Color("#8ec5ff"), 0.6, 1.2)
	_steam(Vector3(2.12, 0.78, 0.2), 1.3)
	_tmp = _set.get_children().slice(n)
func eat(together: bool, banh: bool) -> void:
	_clear_tmp()
	set_me({"pose": "floor", "anim": "eat", "at": Vector3(0.55, 0, 0.35), "yaw": 0.9})
	me.hold(-1.0, "bowl")
	me.hold(1.0, "sticks")
	var n := _set.get_child_count()
	_cyl(Vector3(1.05, 0.07, 0.75), 0.15, 0.14, Color("#b9bec2"))
	_ball(Vector3(1.05, 0.135, 0.75), 0.135, Color("#4f7f3c") if banh else Color("#e8c35a"), Vector3(1, 0.22, 1))
	_steam(Vector3(1.05, 0.22, 0.75), 0.9)
	_tmp = _set.get_children().slice(n)
	if together:
		set_son({"pose": "floor", "anim": "eat", "at": Vector3(1.5, 0, 0.35), "yaw": -0.75})
		son.hold(-1.0, "bowl")
		son.hold(1.0, "sticks")
func done_eating() -> void:
	_clear_tmp()
	set_me({"pose": "stand", "anim": "stand"})
	if son and son.position.x > 1.0:
		set_son({"pose": "stand", "anim": "stand", "at": Vector3(0.05, 0, -1.25), "yaw": 0.5})
func _clear_tmp() -> void:
	for q in _tmp:
		if is_instance_valid(q):
			q.queue_free()
	_tmp.clear()
func hide_phone(on: bool) -> void:
	if _phone:
		_phone.visible = not on
func _floor_y(p: Vector3) -> float:
	return 0.14 if absf(p.x) > 0.48 and p.z < (0.38 if p.x < 0.0 else -0.75) else 0.0
func move_me(dir: Vector3, delta: float) -> void:
	walking = dir.length() > 0.1
	me.anim = "walk" if walking else "stand"
	if not walking:
		return
	var p := me.position + dir.limit_length(1.0) * 1.9 * delta
	if bounds.has_area():
		p.x = clampf(p.x, bounds.position.x, bounds.end.x)
		p.z = clampf(p.z, bounds.position.y, bounds.end.y)
		for k in cast:         # không đi xuyên người
			var c: StageActor = cast[k]
			var off := Vector3(p.x - c.position.x, 0, p.z - c.position.z)
			if c != me and off.length() < 0.42:
				p += off.normalized() * (0.42 - off.length())
		me.position = p
		me.rotation.y = lerp_angle(me.rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 11.0))
		return
	p.x = clampf(p.x, -2.0, 1.55 if p.z > -0.6 else 2.0)
	p.z = clampf(p.z, -1.45, 1.75)
	p.y = lerpf(me.position.y, _floor_y(p), minf(1.0, delta * 14.0))
	me.position = p
	me.rotation.y = lerp_angle(me.rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 11.0))
func screen_pos(p: Vector3) -> Vector2:
	return cam.unproject_position(position + p)
func _omni(p: Vector3, c: Color, e: float, r: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = c
	l.light_energy = e * 0.6
	l.omni_range = r
	l.light_cull_mask = L
	l.layers = L
	_set.add_child(l)
	return l
func _spot(p: Vector3, at: Vector3, c: Color, e: float, r: float, ang: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = c
	l.light_energy = e * 0.42
	l.shadow_normal_bias = 3.0
	l.spot_range = r
	l.spot_angle = ang
	l.shadow_enabled = true
	l.shadow_blur = 1.5
	l.light_cull_mask = L
	l.layers = L
	_set.add_child(l)
	l.look_at_from_position(position + p, position + at, Vector3.UP if absf((at - p).normalized().y) < 0.98 else Vector3.RIGHT)
	return l
func _air(bg: Color, amb: Color, e: float) -> void:
	env.background_color = bg
	env.ambient_light_color = amb
	env.ambient_light_energy = e
func _text(p: Vector3, t: String, size: int, c: Color, yaw: float = 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = UIKit.font_bold
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = c
	l.outline_size = 0
	l.position = p
	l.rotation.y = yaw
	l.layers = L
	_set.add_child(l)
	return l
func _steam(p: Vector3, s: float = 1.0) -> void:
	var c := CPUParticles3D.new()
	c.amount = 14
	c.lifetime = 2.2
	c.preprocess = 2.0
	c.position = p
	c.direction = Vector3.UP
	c.spread = 12.0
	c.gravity = Vector3(0, 0.08, 0)
	c.initial_velocity_min = 0.18 * s
	c.initial_velocity_max = 0.32 * s
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = 0.06 * s
	var m := QuadMesh.new()
	m.size = Vector2.ONE * 0.34 * s
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var gr := Gradient.new()
	gr.colors = [Color(1, 1, 1, 0.16 if room == null else 0.07), Color(1, 1, 1, 0.0)]
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	mt.albedo_texture = gt
	m.material = mt
	c.mesh = m
	c.layers = L
	_set.add_child(c)
func _bowl(p: Vector3, food: Color, r: float = 0.11) -> void:
	_cyl(p + Vector3.UP * r * 0.35, r * 0.5, r * 0.7, Color("#f3efe6"), 0.0, r)
	_ball(p + Vector3.UP * r * 0.68, r * 0.88, food, Vector3(1, 0.22, 1))
static var _kits := {}
func _kit(key: String, make: Callable) -> ArrayMesh:
	if not _kits.has(key):
		var k := MeshKit.new()
		make.call(k)
		_kits[key] = k.to_mesh()
	return _kits[key]
func _stool(p: Vector3, c: Color) -> void:
	_model(_kit("ghế" + c.to_html(), func(k): Food.stool(k, Transform3D(), c)), p, p.x)
func _table(p: Vector3, s: Vector2, h: float, c: Color) -> void:
	_model(_kit("bàn%s%s%.2f" % [c.to_html(), s, h], func(k): Food.table(k, Transform3D(), s, h, c)), p)
func _bike(p: Vector3, yaw: float) -> void:
	_model(Models.scooter(Color("#c83a2c"), false), p, yaw)
func _dao(p: Vector3, h: float) -> void:
	if h > 1.0: _plant("dao", p, rng.randi() % 3, h / 1.9)
	else: _plant("canh", p, rng.randi() % 3, h / 1.45)
func _quat(p: Vector3, h: float) -> void:
	_plant("quat", p, rng.randi() % 3, h / 1.9)
func _bulb(p: Vector3, c: Color = Color("#ffd9a0")) -> void:
	StageActor.limb(_set, p, p + Vector3.UP * 0.8, 0.006, Color("#222222"))
	_ball(p, 0.05, c, Vector3.ONE, 4.0)
func _houses(z: float, night: bool, w: float = 22.0) -> void:
	RoadsideSet._row(self, z, 0.0, night, w * 0.5)
	if night: return
	for i in 3:      # nắng rọi mặt tiền: đèn cảnh không với tới dãy nhà
		var l := _omni(Vector3((i - 1) * w * 0.33, 5.5, z + 6.5), Color("#fff0d8"), 7.5 if z < -12.0 else 2.6, 15.0)
		l.omni_attenuation = 0.7
func _ground(c: Color, s: float = 40.0) -> void:
	StageActor.tex = "vua"
	_box(Vector3(0, -0.05, 0), Vector3(s, 0.1, s), c)
	StageActor.tex = ""
func _phong(o: Dictionary) -> void:
	var time: String = o.get("time", "toi")
	var act: String = o.get("act", "noi")
	var tet: bool = o.get("dao", false)
	room = RoomView.new()
	_set.add_child(room)
	room.setup(time, L)
	StageActor.room = {"probe": RoomView.probe(time), "g0": RoomView.R.G0, "g1": RoomView.R.G1, "gn": Vector3(RoomView.R.GN), "origin": position, "key": time}
	_air(Color("#1a1512"), Color.BLACK, 0.0)
	env.tonemap_exposure = {"sang": 1.45, "toi": 1.95, "dem": 2.3}[time]
	_text(Vector3(-1.12, 1.67, -1.772), str(30 if Game.s.day >= 7 else 23 + int(Game.s.day)), 60, Color("#c4242c")).pixel_size = 0.0036
	_text(Vector3(-1.12, 1.53, -1.772), "tháng Chạp", 14, Color("#3a2c28"))
	if tet:
		_cyl(Vector3(-0.08, 0.89, -1.66), 0.05, 0.2, Color("#3f7a8a"), 0.0, 0.035)
		_dao(Vector3(-0.08, 0.95, -1.66), 0.75)
	var wide := [Vector3(0.6, 1.75, 3.6), Vector3(0.12, 0.72, -0.6), 57.0] if time == "sang" else [Vector3(0.75, 1.75, 3.35), Vector3(-0.15, 0.62, -0.6), 52.0]
	if time == "dem":
		_sleeper(Vector3(-1.45, 0.13, -0.05), ME, Color("#f0b0a0"))
		if o.get("son", true):
			_sleeper(Vector3(-1.45, 0.13, -1.18), SON, Color("#a9c4ec"))
		if o.get("dat", true):
			_sleeper(Vector3(1.4, 0.13, -1.18), DAT, Color("#b5dcb4"), true)
		_shots = [wide, [Vector3(-0.2, 0.75, 0.6), Vector3(-1.5, 0.2, -1.1), 44.0]]
		if act == "xem":
			_handset(Vector3(-0.38, 0.145, -1.12))
			_omni(Vector3(-0.38, 0.35, -1.1), Color("#a9d4ff"), 1.4, 1.5)
			_shot = 1
			_shots.reverse()
		return
	if time == "sang":
		set_me({"pose": "floor", "anim": "idle", "at": Vector3(-1.25, 0.14, -0.02), "yaw": 0.75})
		_handset(Vector3(-0.38, 0.02, 0.35))
		if o.get("son", true):
			son = _sleeper(Vector3(-1.45, 0.14, -1.18), SON, Color("#a9c4ec"))
		_shots = [wide,
			[Vector3(0.5, 0.75, 1.35), Vector3(-0.75, 0.32, 0.05), 42.0],      # 1: mình và điện thoại
			[Vector3(0.55, 0.62, -0.55), Vector3(-0.9, 0.14, -1.18), 40.0],     # 2: chân Sơn
			[Vector3(-0.75, 1.62, -0.25), Vector3(-1.12, 1.68, -1.8), 42.0],     # 3: tờ lịch
			[Vector3(0.55, 1.45, 1.75), Vector3(1.8, 0.5, 0.1), 46.0],           # 4: bếp
			[Vector3(1.75, 0.95, 2.35), Vector3(0.95, 0.42, 0.35), 44.0],        # 5: ngồi ăn
			[Vector3(0.55, 1.5, 1.45), Vector3(-1.3, 0.55, -0.95), 46.0]]       # 6: gọi Sơn
		return
	var eat := act == "mi" or act == "tet"
	var me := _me({"pose": "floor", "anim": "eat" if eat else "idle", "at": Vector3(-0.35, 0.0, 0.62), "yaw": 2.5, "shirt": Color("#efe9da"), "long_sleeve": false})
	if eat:
		me.hold(-1.0, "bowl")
		me.hold(1.0, "sticks")
		_cyl(Vector3(0.1, 0.09, -0.12), 0.2, 0.18, Color("#b9bec2"))
		_ball(Vector3(0.1, 0.17, -0.12), 0.18, Color("#e8c35a") if act == "mi" else Color("#4f7f3c"), Vector3(1, 0.25, 1))
		_steam(Vector3(0.1, 0.3, -0.12), 1.2)
	if o.get("dat", true):
		var d := _actor({"shirt": DAT, "pose": "floor", "anim": "eat" if eat else o.get("dat_anim", "talk"), "at": Vector3(0.85, 0, -0.3), "yaw": -1.1})
		if eat:
			d.hold(-1.0, "bowl")
			d.hold(1.0, "sticks")
	if o.get("bac", false):
		var b := _actor({"shirt": Color("#5b6e58"), "pants": Color("#2a2426"), "female": true, "hair": Color("#8a847c"), "scarf": true, "smile": true, "pose": "floor", "anim": "talk", "at": Vector3(0.22, 0, -0.95), "yaw": 0.1})
		b.hold(1.0, "sticks")
		for k in 3:
			_ball(Vector3(-0.28 + k * 0.1, 0.03, 0.2), 0.045, Color("#f3d79a"), Vector3(1, 1.2, 1))
	if o.get("son", true):
		var s := _actor({"shirt": SON, "pose": "floor", "anim": o.get("son_anim", "phone"), "at": Vector3(-0.55, 0.0, -0.62), "yaw": 0.45, "hair": Color("#5b3a22")})
		if s.anim == "phone":
			s.hold(1.0, "phone")
	_shots = [[Vector3(1.15, 1.5, 2.9), Vector3(0.05, 0.45, -0.35), 47.0],
		[Vector3(1.15, 0.9, 0.95), Vector3(1.8, 0.05, 1.25), 44.0]]
	if act == "do":
		var shoe: bool = o.get("look", "giay") == "giay"
		_shots[1] = [Vector3(1.0, 0.75, 2.1), Vector3(1.8, 0.05, 1.2), 40.0] if shoe else [Vector3(-1.1, 0.95, 2.0), Vector3(-2.15, 0.2, 0.85), 42.0]
	if act == "tet":
		for k in 3:
			_box(Vector3(0.45 + k * 0.17, 0.05, 0.42), Vector3(0.15, 0.07, 0.15), Color("#3f7a35"))
			_box(Vector3(0.45 + k * 0.17, 0.05, 0.42), Vector3(0.155, 0.072, 0.02), Color("#e6d9a4"))
		_omni(Vector3(0.6, 0.9, -0.9), Color("#ffb0a0"), 0.7, 2.0)
func _sleeper(p: Vector3, shirt: Color, blanket: Color, flip: bool = false) -> StageActor:
	var a := _actor({"hair": Color("#5b3a22") if shirt == SON else Color("#1d1917"), "shirt": shirt, "pants": Color("#3b4658"), "blanket": blanket, "pose": "sleep", "shorts": true, "at": p, "size": 0.98})
	a.rotation.y = -PI * 0.5 if flip else PI * 0.5
	a.position.x += -0.86 * (1.0 if flip else -1.0)
	return a
func _handset(p: Vector3) -> void:
	_phone = Node3D.new()
	_phone.position = p
	_phone.rotation.y = 0.5
	_set.add_child(_phone)
	_box(Vector3.ZERO, Vector3(0.13, 0.018, 0.27), Color("#17181c"), 0.0, _phone)
	_box(Vector3(0, 0.011, 0), Vector3(0.115, 0.004, 0.25), Color("#9fd0ff"), 1.8, _phone)
func _baked(ten: String) -> void:
	room = SetView.new()
	_set.add_child(room)
	(room as SetView).open_set(ten, L)
	StageActor.room = SetView.light(ten, position)
	var d: Dictionary = SetView.Sets.SETS[ten]
	_air(d.sky, Color.BLACK, 0.0)
	env.tonemap_exposure = d.phoi
func _food(kind: String, p: Vector3, yaw: float = 0.0, s: float = 1.0) -> MeshInstance3D:
	return _model(Food.mesh(kind), p, yaw, s)
func _model(mesh: Mesh, p: Vector3, yaw: float = 0.0, s: float = 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if StageActor.room.is_empty():
		var m := ShaderMaterial.new()
		m.shader = Gfx.shader("res://shaders/city.gdshader")
		m.set_shader_parameter("in_street", 0.0)
		m.set_shader_parameter("wall_tex_amount", 0.0)
		mi.material_override = m
	else:
		mi.material_override = StageActor._room_mat("đồ", Color.WHITE, 0.0, false, true, 0.0)
	mi.position = p
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * s
	mi.layers = L
	_set.add_child(mi)
	return mi
func _pho_sau(z: float, night: bool) -> void:
	_box(Vector3(0, -0.19, -4.2 + (z + 1.6 + 4.2) * 0.5), Vector3(34, 0.05, -(z + 1.6) - 4.1), Color("#3a393d") if not night else Color("#4a474a"))
	_box(Vector3(0, -0.09, z + 0.8), Vector3(34, 0.17, 1.7), Color("#8f887c"))
	for i in 9: _box(Vector3(-16.0 + i * 4.0, -0.16, z * 0.5 - 1.4), Vector3(1.7, 0.006, 0.11), Color("#e6e2d6"))
	RoadsideSet._row(self, z, 0.0, night, 17.0)
func _com(o: Dictionary) -> void:
	var act: String = o.get("act", "menu")
	_baked("com")
	_pho_sau(-10.6, false)
	_steam(Vector3(3.05, 0.62, -1.55), 0.9)
	_actor({"shirt": Color("#a2487a"), "female": true, "at": Vector3(1.75, 0, -2.15), "anim": "cook", "hair": Color("#241c1a"), "scarf": true})
	var eat := act in ["com", "mi"]
	var me := _me({"pose": "stool", "anim": "eat" if act == "com" else ("drink" if act == "nhin" or act == "mi" else "phone"), "at": Vector3(-0.35, 0, -0.3)})
	if act == "com":
		me.hold(-1.0, "bowl")
		me.hold(1.0, "sticks")
	elif act == "menu":
		me.hold(1.0, "phone")
	elif act == "mi":
		StageActor.limb(me.fore[1.0], Vector3(-0.09, -0.29, 0.05), Vector3(0.09, -0.29, 0.05), 0.035, Color("#d89a4a"))
	else:
		me.hold(1.0, "cup")
	if act == "com":
		_food("thit", Vector3(-0.44, 0.574, 0.42))
		_food("rau", Vector3(-0.17, 0.574, 0.46))
		_food("canh", Vector3(-0.08, 0.574, 0.22))
		_food("mam", Vector3(-0.30, 0.574, 0.24))
		_steam(Vector3(-0.08, 0.68, 0.22), 0.7)
	elif act == "mi":
		_food("banh_mi", Vector3(-0.30, 0.574, 0.32), 0.3)
	_food("tra", Vector3(-0.66, 0.574, 0.27))
	var bac := _actor({"shirt": Color("#2b7a6b"), "pose": "stool", "anim": "eat", "hair": Color("#8c8780"), "at": Vector3(-2.0, 0, -0.95), "yaw": 0.25})
	bac.hold(-1.0, "bowl")
	bac.hold(1.0, "sticks")
	_food("dau", Vector3(-2.02, 0.574, -0.34))
	_food("rau", Vector3(-1.78, 0.574, -0.18))
	_passing(-5.6)
	_shots = [[Vector3(1.05, 1.42, 2.35), Vector3(-0.25, 0.72, -0.45), 46.0]] if not eat else [[Vector3(0.45, 1.12, 1.65), Vector3(-0.4, 0.78, -0.2), 44.0]]
static var _ghe: ArrayMesh
func _ghe_go() -> ArrayMesh:
	if _ghe == null:
		var k := MeshKit.new()
		Food.stool(k, Transform3D(), Color("#a8713f"))
		_ghe = k.to_mesh()
	return _ghe
func _passing(z: float) -> void:
	Models.detail = 0.7
	for k in 4:
		var mi := _model(Models.scooter([Color("#2a4f9a"), Color("#e8e6e0"), Color("#1d1d1f"), Color("#8a1f3c")][k], true, [Color("#16a085"), Color("#c0392b"), Color("#f1c40f"), Color("#8e44ad")][k]), Vector3(0, -0.16, z))
		var dir := 1.0 if k % 2 == 0 else -1.0
		mi.rotation.y = PI * 0.5 * dir
		_ticks.append(func(t, _d): mi.position = Vector3(dir * (fmod(t * 5.5 + k * 7.0, 28.0) - 14.0), -0.16 if room else 0.0, z - 0.9 * (k % 2)))
	Models.detail = 1.0
func _pho(o: Dictionary) -> void:
	var act: String = o.get("act", "menu")
	_baked("pho")
	_pho_sau(-11.0, true)
	_steam(Vector3(1.38, 1.30, -1.35), 2.4)
	_actor({"shirt": Color("#8e44ad"), "female": true, "scarf": true, "at": Vector3(1.75, 0, -1.95), "anim": "cook"})
	var me := _me({"pose": "stool", "anim": {"pho": "eat", "mi": "eat", "nhin": "drink"}.get(act, "phone"), "at": Vector3(-0.4, 0, -0.35)})
	match act:
		"pho", "mi":
			me.hold(1.0, "sticks")
			_food(act, Vector3(-0.40, 0.574, 0.22))
			_steam(Vector3(-0.4, 0.75, 0.24), 1.1)
			_food("rau_song", Vector3(-0.12, 0.574, 0.44), 0.0, 0.9)
			_food("mam", Vector3(-0.20, 0.574, 0.22))
		"nhin":
			me.hold(1.0, "cup")
		_:
			me.hold(1.0, "phone")
			_food("tra", Vector3(-0.10, 0.574, 0.22))
	for q in [[-2.1, -1.1, Color("#3c6e4f"), false], [-2.75, -0.45, Color("#d98a3d"), true]]:
		var g := _actor({"shirt": q[2], "pose": "stool", "female": q[3], "long_hair": q[3], "anim": "eat", "at": Vector3(q[0], 0, q[1]), "yaw": 0.2 if not q[3] else 1.4})
		g.hold(1.0, "sticks")
	_passing(-5.8)
	_shots = [[Vector3(1.0, 1.42, 2.3), Vector3(-0.2, 0.75, -0.5), 46.0]] if act == "menu" else [[Vector3(0.4, 1.12, 1.6), Vector3(-0.42, 0.78, -0.25), 44.0]]
func _lau(o: Dictionary) -> void:
	_baked("lau")
	_steam(Vector3(0, 0.74, 0), 1.9)
	var beer: bool = o.get("beer", true)
	for q in [[Vector3(-0.95, 0, -0.1), 1.45, ME, "me"], [Vector3(0.0, 0, -0.95), 0.0, DAT, "dat"], [Vector3(0.95, 0, -0.1), -1.45, SON, "son"]]:
		var a := _actor({"shirt": q[2], "pose": "stool", "anim": "cheers", "smile": true, "at": q[0], "yaw": q[1], "hair": Color("#5b3a22") if q[3] == "son" else Color("#1d1917")})
		a.play("cheers" if o.get("act", "") == "" else "idle")
		a.hold(1.0, "beer" if beer or q[3] != "me" else "cup")
		_join(q[3], a)
	_actor({"shirt": Color("#d98a3d"), "at": Vector3(-1.75, 0, -1.72), "yaw": 0.6, "anim": "idle"})
	_plant("quat", Vector3(2.15, 0, -1.55), 0, 0.85)
	_shots = [[Vector3(0.75, 1.65, 2.35), Vector3(0, 0.75, -0.25), 48.0], [Vector3(-0.35, 1.45, 1.15), Vector3(0.0, 0.85, -0.95), 44.0],
		[Vector3(-0.55, 1.4, 1.25), Vector3(0.85, 0.82, -0.15), 44.0], [Vector3(0.35, 1.55, 1.1), Vector3(0, 0.6, -0.1), 46.0]]
func _tra_da(o: Dictionary) -> void:
	_baked("tra_da")
	_pho_sau(-10.8, true)
	_steam(Vector3(0.86, 0.42, -0.62), 0.7)
	_actor({"shirt": Color("#6b5a78"), "female": true, "scarf": true, "pose": "stool", "at": Vector3(1.5, -0.12, -1.10), "yaw": -0.6, "anim": "doze", "hair": Color("#9b958c")})
	_join("me", _me({"pose": "stool", "at": Vector3(-0.62, 0, -0.12), "yaw": 0.95, "anim": "drink"}))
	me.hold(1.0, "cup")
	_join(o.get("who", "dat"), _actor({"shirt": DAT if o.get("who", "dat") == "dat" else SON, "pose": "stool", "at": Vector3(0.62, 0, -0.12), "yaw": -0.8, "anim": "talk", "hair": Color("#1d1917") if o.get("who", "dat") == "dat" else Color("#5b3a22")}))
	_passing(-5.8)
	_shots = [[Vector3(0.35, 1.2, 2.2), Vector3(0, 0.62, -0.25), 45.0]]
func _plant(kind: String, p: Vector3, v: int = 0, s: float = 1.0) -> void:
	TetPlants.near = true
	var src := TetPlants.mesh(kind, v, false)
	TetPlants.near = false
	for i in src.get_surface_count():
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(i))
		var mi := _model(am, p, v * 1.3, s)
		if i == 1: mi.material_override = _leaf_mat()
func _leaf_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	if StageActor.room.is_empty():
		m.shader = Gfx.shader("res://shaders/la.gdshader")
		m.set_shader_parameter("in_street", 0.0)
	else:
		m.shader = Gfx.shader("res://shaders/room_la.gdshader")
		for q in ["probe", "g0", "g1", "gn", "origin"]: m.set_shader_parameter(q, StageActor.room[q])
	m.set_shader_parameter("leaf_tex", (get_parent().city.mat_leaf as ShaderMaterial).get_shader_parameter("leaf_tex"))
	return m
func _ban_cong(_o: Dictionary) -> void:
	_box(Vector3(0, -0.05, 0), Vector3(3.4, 0.1, 1.6), Color("#8d8a84"))
	_box(Vector3(-1.75, 1.4, -0.4), Vector3(0.1, 2.8, 2.6), Color("#aeb8a6"))
	for k in 18:
		_cyl(Vector3(-1.6 + k * 0.19, 0.5, -0.75), 0.012, 1.0, Color("#3a3f44"))
	_box(Vector3(0, 1.02, -0.75), Vector3(3.4, 0.05, 0.07), Color("#3a3f44"))
	for k in 26:
		var h := rng.randf_range(3.0, 11.0)
		var x := rng.randf_range(-16, 16)
		var z := rng.randf_range(-22, -8)
		_box(Vector3(x, h * 0.5 - 6.0, z), Vector3(2.4, h, 2.0), Color("#262b3f").lightened(rng.randf() * 0.08))
		for w in 3:
			if rng.randf() < 0.6:
				_box(Vector3(x + rng.randf_range(-0.8, 0.8), h - 6.7 - w * 1.2, z + 1.02), Vector3(0.45, 0.6, 0.04), Color("#ffce7a"), 1.4)
	var s := _actor({"shirt": SON, "at": Vector3(0.42, 0, -0.42), "yaw": -0.5, "anim": "smoke", "hair": Color("#5b3a22")})
	s.hold(1.0, "cig")
	_me({"at": Vector3(-0.5, 0, -0.38), "yaw": 0.75, "shirt": Color("#efe9da")})
	_plant("cuc", Vector3(-1.35, 0.05, -0.4), 1, 1.25)
	_air(Color("#1a2140"), Color("#6c78b0"), 0.55)
	_spot(Vector3(-1.2, 2.7, 1.4), Vector3(0.2, 0.9, -0.4), Color("#ffd6a0"), 4.0, 6.0, 40.0)
	_omni(Vector3(1.6, 1.8, 0.4), Color("#8fb0ff"), 0.8, 3.5)
	_shots = [[Vector3(0.1, 1.5, 2.1), Vector3(0, 1.12, -0.6), 48.0]]
func _que(o: Dictionary) -> void:
	var south: bool = Hometowns.region(Game.s.get("home", "")) == 2
	_baked("que")
	_steam(Vector3(0.95, 0.80, -1.0), 2.2)
	for q in [[Vector3(1.03, 0.17, -0.74), 0.46, 0.34], [Vector3(0.86, 0.15, -0.80), 0.30, 0.26], [Vector3(1.18, 0.14, -0.86), 0.26, 0.22]]:
		var qm := QuadMesh.new()
		qm.size = Vector2(q[1], q[2])
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.material_override = ShaderMaterial.new()
		mi.material_override.shader = Gfx.shader("res://shaders/lua.gdshader")
		mi.position = q[0]
		mi.layers = L
		_set.add_child(mi)
	var fl := _omni(Vector3(1.0, 0.35, -0.55), Color("#ff9440"), 0.5, 2.4)
	_ticks.append(func(t, _d): fl.light_energy = 0.42 + sin(t * 9.0) * 0.10 + sin(t * 23.0) * 0.06)
	if south:
		for k in 4: _food("banh_tet", Vector3(-1.62 + (k % 2) * 0.05, 0.246 + (k / 2) * 0.085, -1.36 + (k % 2) * 0.10), 0.1)
	var mom := {"shirt": Color("#7a4a6a"), "pants": Color("#2a2426"), "female": true, "long_hair": true, "smile": true, "hair": Color("#4a413d"), "older": true, "cut": "bui", "skin": Color("#dcab86")}
	var kid := {"shirt": Color("#e8607a"), "female": true, "long_hair": true, "smile": true, "size": 0.8}
	if o.get("who", "me") == "me":
		_actor({"at": Vector3(0, 0.0, 0.0), "pose": "stool", "anim": "talk", "yaw": 0.06}.merged(mom))
		_model(_ghe_go(), Vector3(0, 0, 0))
		_shots = [[Vector3(0.05, 1.08, 1.45), Vector3(0.0, 0.92, 0.0), 48.0]]
	elif o.who == "em":
		var a := _actor({"at": Vector3(0, 0, 0.1), "anim": "show"}.merged(kid))
		a.hold(1.0, "paper")
		_actor({"at": Vector3(-0.72, 0, -1.0), "pose": "stool", "anim": "cough", "shirt": Color("#54616b"), "hair": Color("#a09b94"), "skin": Color("#cf9c78"), "yaw": 0.4})
		_model(_ghe_go(), Vector3(-0.72, 0, -1.0))
		_shots = [[Vector3(0.0, 1.12, 1.75), Vector3(0.0, 0.92, 0.0), 48.0]]
	elif o.who == "bo":
		_actor({"at": Vector3(0, 0.0, 0.0), "pose": "stool", "anim": "talk", "yaw": 0.08, "shirt": Color("#cfc8b8") if south else Color("#54616b"), "pants": Color("#2a2426"), "hair": Color("#a09b94"), "skin": Color("#cf9c78")})
		_model(_ghe_go(), Vector3(0, 0, 0))
		_shots = [[Vector3(0.05, 1.12, 1.35), Vector3(0.0, 0.95, 0.0), 46.0]]
	else:
		_actor({"at": Vector3(-0.15, 0, -0.45), "anim": "talk", "yaw": 0.1}.merged(mom))
		_actor({"at": Vector3(-0.72, 0, 0.0), "anim": "wave", "yaw": 0.35}.merged(kid))
		_actor({"at": Vector3(0.42, 0, -0.35), "shirt": Color("#cfc8b8") if south else Color("#54616b"), "hair": Color("#a09b94"), "skin": Color("#cf9c78"), "yaw": -0.2})
		_me({"at": Vector3(0.62, 0, 0.95), "yaw": PI + 0.35, "anim": "idle"})
		var bk := _soft(Vector3(0.66, 1.02, 1.12), Vector3(0.33, 0.46, 0.20), Color("#2c4a78"))      # ba lô
		bk.rotation.y = 0.35
		var pk := _soft(Vector3(0.70, 0.93, 1.23), Vector3(0.25, 0.20, 0.08), Color("#3a5d92"))
		pk.rotation.y = 0.35
		_plant("dao", Vector3(-1.75, 0, -0.55), 1, 0.95)
		if Game.flag("bring_son"):
			_actor({"at": Vector3(1.25, 0, 0.55), "yaw": PI + 0.75, "shirt": SON, "hair": Color("#5b3a22"), "anim": "wave"})
		_shots = [[Vector3(-0.3, 1.6, 2.6), Vector3(0, 0.95, -0.3), 50.0]]
	if o.get("call", false):
		cam.h_offset = 0.37
func _san_bong(o: Dictionary) -> void:
	_ground(Color("#4f8a3f"), 60.0)
	for z in [-9.0, 1.5]:
		_box(Vector3(0, 0.01, z), Vector3(24, 0.02, 0.1), Color("#f1f4ec"))
	_box(Vector3(0, 0.01, -4.0), Vector3(0.1, 0.02, 11.0), Color("#f1f4ec"))
	for x in [-1.8, 1.8]:
		_cyl(Vector3(x, 1.0, -9.2), 0.05, 2.0, Color("#f4f4f2"))
	_box(Vector3(0, 2.0, -9.2), Vector3(3.7, 0.09, 0.09), Color("#f4f4f2"))
	_houses(-16.0, false, 52.0)
	if o.get("act", "") == "sut":
		_san_sut(o)
		return
	var ball := _ball(Vector3.ZERO, 0.12, Color("#f7f7f4"))
	_ticks.append(func(t, _d): ball.position = Vector3(sin(t * 0.9) * 2.2, 0.12 + absf(sin(t * 2.7)) * 0.5, -2.0 + cos(t * 0.7) * 1.4))
	for k in 7:
		var c := ME if k == 0 else (Color("#e8711a") if k < 4 else Color("#f4f4f2"))
		var a := _actor({"shirt": c, "pants": Color("#1e3799"), "shorts": true, "long_sleeve": false, "anim": "run"})
		_ticks.append(func(t, _d):
			var p := Vector3(sin(t * 0.9 - 0.35 - k * 0.5) * (1.6 + k * 0.45), 0, -2.0 + cos(t * 0.7 - k * 0.9) * (1.0 + k * 0.4))
			var v := p - a.position
			a.position = p
			if v.length() > 0.001: a.rotation.y = lerp_angle(a.rotation.y, atan2(v.x, v.z), 0.15))
	_air(Color("#cfe0e6"), Color("#dfe8ee"), 0.7)
	_spot(Vector3(5, 9, 5), Vector3(0, 0, -2), Color("#fff0d0"), 14.0, 20.0, 40.0)
	_shots = [[Vector3(1.0, 1.9, 4.6), Vector3(0, 0.7, -2.2), 52.0]]
func _san_sut(o: Dictionary) -> void:
	for k in 10:      # lưới
		_cyl(Vector3(-1.8 + k * 0.4, 1.0, -9.75), 0.008, 2.0, Color("#e8ece8"))
		_box(Vector3(0, 0.1 + k * 0.21, -9.75), Vector3(3.6, 0.012, 0.012), Color("#e8ece8"))
	_ball_n = _ball(Vector3(0.0, 0.13, -4.7), 0.13, Color("#f7f7f4"))
	var kit := {"pants": Color("#1e3799"), "shorts": true, "long_sleeve": false}
	_join("me", _actor(kit.merged({"shirt": ME, "at": Vector3(0.62, 0, -4.0), "yaw": PI + 0.5, "anim": "idle"})))
	_join("cuong", _actor(kit.merged({"shirt": Color("#e8711a"), "at": Vector3(2.3, 0, -5.6), "yaw": -2.4, "anim": "run", "hair": Color("#6b655e")})))
	_join("gon", _actor(kit.merged({"shirt": Color("#e8c52a"), "at": Vector3(0, 0, -9.0), "yaw": 0.0, "anim": "idle"})))
	var i: int = o.get("luot", 0)
	for q in [[Vector3(-1.5 + i * 0.3, 0, -6.6), 0.4], [Vector3(1.5 - i * 0.4, 0, -7.4), -0.3], [Vector3(-2.6, 0, -4.8), 1.0]]:
		_actor(kit.merged({"shirt": Color("#f4f4f2"), "at": q[0], "yaw": q[1], "anim": "run"}))
	_air(Color("#cfe0e6"), Color("#dfe8ee"), 0.7)
	_spot(Vector3(5, 9, 0), Vector3(0, 0, -6), Color("#fff0d0"), 14.0, 22.0, 45.0)
	_shots = [[Vector3(-0.35, 2.0, -0.9), Vector3(0.12, 0.45, -8.0), 46.0], [Vector3(-2.2, 1.5, -6.2), Vector3(0.6, 0.8, -9.0), 55.0]]
func shoot(dir: int, keeper: int, how: String) -> void:
	var g: StageActor = cast.gon
	await get_tree().create_timer(0.18, true, false, true).timeout
	Sfx.play("thud", 0.0, 1.5)
	g.set_meta("side", float(keeper if how != "do" else dir))
	g.play("dive")
	var to := Vector3(dir * 1.35, 0.55, -9.6)
	if how == "do":
		to = Vector3(dir * 0.95, 0.75, -8.75)
	elif how == "ra":
		to = Vector3(dir * 2.2 + 0.4, 4.2, -14.0)
	var tw := create_tween()
	tw.tween_property(_ball_n, "position", to, 0.55)
	await tw.finished
	await get_tree().create_timer(0.7, true, false, true).timeout
func pass_ball(into: bool) -> void:
	var c: StageActor = cast.cuong
	Sfx.play("thud", -4.0, 1.7)
	var tw := create_tween()
	tw.tween_property(_ball_n, "position", c.position + Vector3(-0.15, 0.12, -0.5), 0.6)
	await tw.finished
	c.rotation.y = PI + 0.3
	c.play("kick")
	if into:
		await shoot(-1, 1, "vao")
	else:
		var t2 := create_tween()
		t2.tween_property(c, "rotation:y", c.rotation.y + TAU, 0.7)
		await t2.finished
	c.play("idle")
	c.set_meta("base", "idle")
func _cho_hoa(o: Dictionary) -> void:
	var picking: bool = o.get("act", "") == "chon"
	_ground(Color("#8d8078"))
	_houses(-8.2, false, 30.0)
	for k in 9:
		if k % 2 == 0:
			_dao(Vector3(-4.0 + k, 0, -2.4 - (k % 3) * 0.4), 1.9)
		else:
			_quat(Vector3(-4.0 + k, 0, -2.2), 1.5)
	_dao(Vector3(-2.3, 0, 0.1), 1.6)
	_quat(Vector3(2.3, 0, 0.0), 1.3)
	_join("chohoa", _actor({"shirt": Color("#6b5a78"), "female": true, "non": true, "at": Vector3(1.25, 0, -1.2), "yaw": -0.5, "anim": "idle"}))
	var s := _actor({"smile": true, "shirt": SON, "at": Vector3(0.0, 0, -0.35), "yaw": 0.25, "hair": Color("#5b3a22"), "anim": "idle" if picking else "still"})
	_join("son", s)
	if not picking:
		s._set_arm(1.0, 48.0, -14.0, 62.0)
		s._set_arm(-1.0, 48.0, -14.0, 62.0)
		var big: float = {"be": 0.95, "nu": 1.1, "the": 1.6}.get(o.get("canh", "be"), 0.95)
		_plant("canh", Vector3(0.08, 0.72, 0.10), 1, big / 1.45)
	_join("dat", _actor({"shirt": DAT, "at": Vector3(-0.82, 0, -0.5), "yaw": 0.8, "anim": "idle"}))
	_join("me", _me({"at": Vector3(0.72, 0, 0.0), "yaw": -0.9, "anim": "stand" if o.has("act") else "idle"}))
	me.set_meta("pose", "stand")
	bounds = Rect2(-2.0, -1.35, 4.1, 2.4)
	for x in [-3.0, 0.0, 3.0]:
		_ball(Vector3(x, 2.9, -1.4), 0.2, Color("#d8262e"), Vector3(1, 0.8, 1), 0.5)
	_air(Color("#dcd8cc"), Color("#e6e4de"), 0.65)
	_spot(Vector3(3, 5, 4), Vector3(0, 0.4, -0.6), Color("#fff0d8"), 9.0, 12.0, 38.0)
	_shots = [[Vector3(0.4, 1.6, 3.1), Vector3(0, 0.95, -0.6), 50.0]]
func _xe_khach(_o: Dictionary) -> void:
	_box(Vector3(0, -0.05, 0), Vector3(4, 0.1, 6), Color("#3a3f48"))
	_box(Vector3(-1.05, 0.45, 0), Vector3(0.08, 0.9, 6), Color("#8f3a3a"))
	_box(Vector3(-1.05, 2.15, 0), Vector3(0.08, 0.7, 6), Color("#c9c3b6"))
	for k in 4:
		_box(Vector3(-1.05, 1.35, -2.4 + k * 1.6), Vector3(0.1, 0.95, 0.1), Color("#c9c3b6"))
	_box(Vector3(-1.03, 1.35, 0), Vector3(0.01, 0.95, 6), Color(0.45, 0.6, 0.8, 0.18))
	for z in [-1.8, -0.62, 0.55]:
		for x in [-0.55, 0.05]:
			_box(Vector3(x, 0.42, z + 0.05), Vector3(0.52, 0.16, 0.52), Color("#2c4a78"))
			_box(Vector3(x, 0.86, z - 0.24), Vector3(0.52, 0.85, 0.14), Color("#35588e"))
			_box(Vector3(x, 1.3, z - 0.22), Vector3(0.42, 0.16, 0.12), Color("#f0ece0"))
	var me := _me({"pose": "stool", "at": Vector3(-0.58, 0.1, 0.6), "anim": "doze"})
	me.head.rotation.z = 0.3
	me._set_arm(1.0, 30.0, -20.0, 70.0)
	me._set_arm(-1.0, 30.0, -20.0, 70.0)
	_ball(Vector3(-0.56, 0.72, 0.92), 0.15, Color("#ff8a1d"), Vector3(1, 0.85, 1.1))
	_actor({"pose": "stool", "at": Vector3(0.05, 0.1, -0.57), "anim": "doze", "shirt": Color("#6b5a78"), "female": true, "scarf": true})
	var lamps: Array = []
	for k in 7:
		lamps.append(_ball(Vector3(-5, 2.6, 0), 0.12, [Color("#ffce7a"), Color("#ff8a5a"), Color("#ffe9c0")][k % 3], Vector3.ONE, 5.0))
	var pass_l := _omni(Vector3(-1.8, 1.8, 0), Color("#ffce7a"), 1.4, 3.5)
	_ticks.append(func(t, _d):
		for i in lamps.size(): lamps[i].position = Vector3(-4.0 - (i % 3) * 2.0, 1.6 + (i % 2) * 0.8, 9.0 - fmod(t * 7.0 + i * 2.6, 18.0))
		pass_l.position.z = 4.0 - fmod(t * 5.0, 8.0))
	_air(Color("#101628"), Color("#7484b8"), 0.42)
	_spot(Vector3(0.8, 2.6, 2.0), Vector3(-0.4, 0.8, 0.5), Color("#cfdcff"), 2.6, 5.0, 40.0)
	_shots = [[Vector3(0.75, 1.32, 2.35), Vector3(-0.62, 0.92, 0.4), 46.0]]
func _phao_hoa(_o: Dictionary) -> void:
	_box(Vector3(0, -0.05, 2.0), Vector3(40, 0.1, 6), Color("#5d5a5c"))
	_box(Vector3(0, 0.12, -1.0), Vector3(40, 0.3, 0.2), Color("#8d8a84"))
	_box(Vector3(0, -0.3, -20), Vector3(80, 0.1, 38), Color("#131c38"))
	for k in 24:
		_box(Vector3(-24 + k * 2.1, rng.randf_range(0.8, 2.2), -34), Vector3(1.9, rng.randf_range(2.5, 6.0), 1), Color("#1e2338"))
	_box(Vector3(5.0, 0.6, -18), Vector3(1.6, 1.8, 1.6), Color("#8a8372"))
	_box(Vector3(5.0, 1.9, -18), Vector3(1.0, 1.0, 1.0), Color("#8a8372"), 0.25)
	_cyl(Vector3(5.0, 2.7, -18), 0.75, 0.7, Color("#6f695b"), 0.0, 0.0)
	_bike(Vector3(-0.9, 0, 0.55), -1.9)
	_me({"at": Vector3(0.05, 0, 0.2), "yaw": PI - 0.25, "anim": "still"}).hold(1.0, "phone")
	for q in [[-2.6, Color("#c0392b"), false], [-3.1, Color("#8e44ad"), true], [2.4, Color("#16a085"), true], [3.0, Color("#34495e"), false]]:
		_actor({"at": Vector3(q[0], 0, 0.0), "shirt": q[1], "female": q[2], "long_hair": q[2], "yaw": PI, "anim": "still"})
	var glow := _omni(Vector3(0, 6, -3), Color.WHITE, 0.0, 16.0)
	var cols := [Color("#ff5a4a"), Color("#ffd24a"), Color("#5ad7ff"), Color("#ff7ad1"), Color("#8dff7a")]
	for k in 5:
		var fw := CPUParticles3D.new()
		fw.amount = 90
		fw.lifetime = 1.9
		fw.one_shot = true
		fw.emitting = false
		fw.explosiveness = 0.97
		fw.spread = 180.0
		fw.gravity = Vector3(0, -2.2, 0)
		fw.initial_velocity_min = 4.5
		fw.initial_velocity_max = 6.5
		fw.damping_min = 1.6
		fw.damping_max = 2.2
		fw.scale_amount_curve = _fall_curve()
		var m := SphereMesh.new()
		m.radius = 0.09
		m.height = 0.18
		m.radial_segments = 6
		m.rings = 3
		m.material = StageActor.mat(cols[k], 4.0)
		fw.mesh = m
		fw.layers = L
		_set.add_child(fw)
		var st := {"next": 0.4 + k * 0.75}
		_ticks.append(func(t, d):
			glow.light_energy = maxf(0.0, glow.light_energy - d * 1.2)
			if t > st.next:
				st.next = t + 3.4 + randf()
				fw.position = Vector3(randf_range(-9, 9), randf_range(8, 12), -22)
				fw.restart()
				glow.light_color = cols[k]
				glow.light_energy = 1.8
				Sfx.play("bump", -16.0, 0.7))
	_air(Color("#101634"), Color("#7f8cc4"), 0.85)
	_omni(Vector3(2.2, 2.6, 2.4), Color("#ffce8a"), 2.6, 7.0)
	_omni(Vector3(-2.6, 2.8, 2.2), Color("#ffce8a"), 1.8, 6.0)
	_shots = [[Vector3(0.7, 1.5, 3.6), Vector3(0.1, 2.5, -4.0), 58.0]]
func _fall_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(0.6, 0.8))
	c.add_point(Vector2(1, 0))
	return c
func _vien(_o: Dictionary) -> void:
	StageActor.tex = "gach"
	_box(Vector3(0, -0.05, 0.4), Vector3(5.6, 0.1, 5.0), Color("#c8d2cf"))
	StageActor.tex = "vua"
	_box(Vector3(0, 1.4, -1.9), Vector3(5.6, 2.8, 0.1), Color("#dfe8e2"))
	_box(Vector3(-2.8, 1.4, 0.4), Vector3(0.1, 2.8, 5.0), Color("#d3ded8"))
	_box(Vector3(2.8, 1.4, 0.4), Vector3(0.1, 2.8, 5.0), Color("#d3ded8"))
	StageActor.tex = ""
	_box(Vector3(0, 0.5, -1.84), Vector3(5.6, 1.0, 0.02), Color("#8fbcae"))
	_box(Vector3(1.5, 1.75, -1.83), Vector3(1.1, 0.95, 0.03), Color("#2a3558"), 0.5)
	for x in [-1.3, 1.45]:      # hai giường
		_box(Vector3(x, 0.42, -0.7), Vector3(0.95, 0.08, 2.05), Color("#e6ebee"))
		_soft(Vector3(x, 0.52, -0.7), Vector3(0.9, 0.14, 2.0), Color("#f4f6f6"))
		_box(Vector3(x, 0.72, -1.72), Vector3(0.95, 0.65, 0.05), Color("#b8c4ca"))
		for q in [Vector3(-0.42, 0.2, -0.95), Vector3(0.42, 0.2, -0.95), Vector3(-0.42, 0.2, 0.95), Vector3(0.42, 0.2, 0.95)]:
			_cyl(Vector3(x, 0, -0.7) + q, 0.022, 0.4, Color("#9aa6ad"))
	var a := _sleeper(Vector3(0, 0.6, 0), Color("#a9c6d8"), Color("#e9efe9"))
	a.position = Vector3(-1.3, 0.58, 0.16)
	a.rotation.y = 0.0
	_cyl(Vector3(-0.65, 1.0, -1.3), 0.015, 2.0, Color("#9aa6ad"))      # cọc truyền
	_soft(Vector3(-0.65, 1.85, -1.3), Vector3(0.14, 0.24, 0.06), Color("#dff0f7"))
	StageActor.limb(_set, Vector3(-0.65, 1.72, -1.3), Vector3(-1.0, 0.72, -1.0), 0.006, Color("#cfe4ee"))
	_table(Vector3(-0.35, 0, -0.55), Vector2(0.42, 0.42), 0.62, Color("#cfd6d8"))
	_cyl(Vector3(-0.35, 0.75, -0.55), 0.08, 0.2, Color("#d6553a"))
	_dao(Vector3(0.1, 0.0, -1.55), 1.1)
	for q in [["dat", DAT, Vector3(-0.1, 0, -0.05), -1.35, Color("#1d1917")], ["son", SON, Vector3(-0.35, 0, 0.75), -2.2, Color("#5b3a22")]]:
		_stool(q[2], Color("#2c7bd6"))
		_join(q[0], _actor({"shirt": q[1], "pose": "stool", "at": q[2], "yaw": q[3], "anim": "talk" if q[0] == "dat" else "idle", "hair": q[4]}))
	_air(Color("#1a2230"), Color("#b9c8d6"), 0.5)
	_spot(Vector3(-0.2, 2.7, 0.6), Vector3(-0.8, 0.4, -0.6), Color("#f1f7ff"), 4.6, 6.0, 62.0)
	_omni(Vector3(1.2, 2.0, 1.2), Color("#dfeaff"), 0.8, 4.5)
	_shots = [[Vector3(1.0, 1.95, 1.9), Vector3(-0.85, 0.65, -0.65), 47.0]]
func _phuong(o: Dictionary) -> void:
	var blue := Color("#3b5a3c")      # sắc phục
	if o.get("cua", false):
		_box(Vector3(0, -0.05, 0), Vector3(7, 0.1, 3.4), Color("#8d8a84"))
		StageActor.tex = "vua"
		_box(Vector3(0, 1.4, -1.5), Vector3(7, 2.8, 0.1), Color("#c3ccb8"))
		StageActor.tex = "go"
		for x in [-2.4, 0.5, 2.9]:
			_box(Vector3(x, 1.02, -1.43), Vector3(0.9, 2.04, 0.06), Color("#5e4a38"))
		StageActor.tex = ""
		_text(Vector3(0.5, 1.7, -1.38), "204", 26, Color("#f4efe0"))
		for q in [Vector3(-0.35, 0, 0.0), Vector3(-1.05, 0, 0.12)]:
			var c := _actor({"shirt": blue, "pants": blue.darkened(0.15), "at": q, "yaw": 1.35, "anim": "talk" if q.x > -0.5 else "idle"})
			var hp: Vector3 = c.head.global_position - global_position
			_ball(hp + Vector3(0, 0.185, 0), 0.142, blue.darkened(0.35), Vector3(1, 0.42, 1.05))
			_ball(hp + Vector3(0, 0.232, 0), 0.172, blue.darkened(0.12), Vector3(1, 0.3, 1.05))
			_ball(hp + Vector3(sin(1.35) * 0.115, 0.158, cos(1.35) * 0.115), 0.075, Color("#1d1f1c"), Vector3(1, 0.16, 1.2))
		_me({"at": Vector3(0.62, 0, -0.35), "yaw": -1.2, "shirt": Color("#efe9da"), "long_sleeve": false})
		_air(Color("#0d1120"), Color("#6c78a0"), 0.45)
		_spot(Vector3(0.0, 2.7, 0.8), Vector3(0, 0.8, -0.3), Color("#ffe2b0"), 5.0, 6.0, 52.0)
		_shots = [[Vector3(0.2, 1.55, 2.9), Vector3(-0.1, 1.0, -0.2), 46.0]]
		return
	StageActor.tex = "gach"
	_box(Vector3(0, -0.05, 0.4), Vector3(5.0, 0.1, 4.6), Color("#b9a98e"))
	StageActor.tex = "vua"
	_box(Vector3(0, 1.4, -1.8), Vector3(5.0, 2.8, 0.1), Color("#ece3c8"))
	_box(Vector3(-2.5, 1.4, 0.4), Vector3(0.1, 2.8, 4.6), Color("#e2d8bb"))
	_box(Vector3(2.5, 1.4, 0.4), Vector3(0.1, 2.8, 4.6), Color("#e2d8bb"))
	StageActor.tex = ""
	_box(Vector3(1.35, 1.7, -1.73), Vector3(0.95, 1.0, 0.03), Color("#2a3558"), 0.5)
	_box(Vector3(-0.4, 1.8, -1.73), Vector3(1.5, 0.3, 0.02), Color("#b3272d"))
	_text(Vector3(-0.4, 1.8, -1.71), "PHÒNG TRỰC BAN", 24, Color("#ffe08a"))
	_table(Vector3(0, 0, -0.35), Vector2(1.5, 0.7), 0.74, Color("#8a6238"))
	_box(Vector3(-0.35, 0.76, -0.3), Vector3(0.22, 0.012, 0.3), Color("#f7f4ea"))
	_box(Vector3(0.42, 0.79, -0.3), Vector3(0.17, 0.07, 0.17), Color("#3f7a35"))
	_box(Vector3(0.42, 0.79, -0.3), Vector3(0.175, 0.072, 0.02), Color("#e6d9a4"))
	_cyl(Vector3(0.12, 0.82, -0.45), 0.035, 0.1, Color("#e9e4d6"))
	_stool(Vector3(0, 0, -1.05), Color("#6b5a48"))
	_join("ca", _actor({"shirt": blue, "pants": blue.darkened(0.15), "pose": "stool", "at": Vector3(0, 0.08, -1.05), "anim": "talk"}))
	_stool(Vector3(-0.35, 0, 0.45), Color("#6b5a48"))
	_join("me", _me({"pose": "stool", "at": Vector3(-0.35, 0.08, 0.45), "yaw": PI - 0.35, "anim": "idle"}))
	_dao(Vector3(2.0, 0, -1.3), 1.4)
	_air(Color("#1a1620"), Color("#c9bfa8"), 0.45)
	_spot(Vector3(0, 2.7, 0.4), Vector3(0, 0.6, -0.5), Color("#fff1d0"), 5.0, 6.0, 60.0)
	_shots = [[Vector3(1.5, 1.6, 2.2), Vector3(-0.05, 0.9, -0.5), 46.0]]
func _bai_giua(o: Dictionary) -> void:
	_box(Vector3(0, -0.45, -16), Vector3(90, 0.1, 40), Color("#16223c"))
	StageActor.tex = "go"
	_box(Vector3(0, -0.05, 0.3), Vector3(5.2, 0.12, 4.2), Color("#8a6a48"))
	for x in [-2.4, 2.4]:
		_cyl(Vector3(x, 1.15, -1.5), 0.05, 2.4, Color("#6b4e34"))
	_box(Vector3(0, 2.4, -0.7), Vector3(5.4, 0.08, 2.2), Color("#75593c"))
	StageActor.tex = ""
	for k in 13:      # cầu Long Biên phía xa
		var x := -30.0 + k * 5.0
		_box(Vector3(x, 4.2, -26), Vector3(5.0, 0.28, 0.5), Color("#2c3246"))
		StageActor.limb(_set, Vector3(x - 2.5, 4.3, -26), Vector3(x, 7.4 if k % 3 == 1 else 5.8, -26), 0.12, Color("#2c3246"))
		StageActor.limb(_set, Vector3(x, 7.4 if k % 3 == 1 else 5.8, -26), Vector3(x + 2.5, 4.3, -26), 0.12, Color("#2c3246"))
		_ball(Vector3(x, 4.7, -25.6), 0.09, Color("#ffce7a"), Vector3.ONE, 4.0)
		if k % 3 == 0:
			_box(Vector3(x, 1.8, -26), Vector3(1.0, 4.8, 1.2), Color("#262b3c"))
	_table(Vector3(0, 0, 0), Vector2(1.0, 0.75), 0.32, Color("#9a734c"))
	_cyl(Vector3(0, 0.42, -0.02), 0.19, 0.18, Color("#8d9498"))
	_ball(Vector3(0, 0.5, -0.02), 0.17, Color("#6f8f3a"), Vector3(1, 0.22, 1))
	_steam(Vector3(0, 0.6, -0.02), 1.6)
	for q in [Vector3(-0.32, 0.36, 0.18), Vector3(0.32, 0.36, 0.18), Vector3(0.34, 0.36, -0.22)]:
		_bowl(q, Color("#7d9a44"), 0.085)
	_join("lua", _actor({"shirt": Color("#6b4f3a"), "pants": Color("#2a2426"), "female": true, "scarf": true, "smile": true, "hair": Color("#d5d1c8"), "pose": "floor", "at": Vector3(0.05, 0.02, -0.8), "anim": "talk", "size": 0.94}))
	var m := _me({"pose": "floor", "at": Vector3(-0.85, 0.02, 0.15), "yaw": 1.25, "anim": "eat"})
	m.hold(-1.0, "bowl")
	m.hold(1.0, "sticks")
	_join("me", m)
	if o.get("viet", false):
		var v := _actor({"shirt": Color("#1f3d5c"), "hair": Color("#6e6862"), "pose": "floor", "at": Vector3(0.88, 0.02, 0.0), "yaw": -1.25, "anim": "eat"})
		v.hold(-1.0, "bowl")
		_join("viet", v)
	_ball(Vector3(0.9, 2.0, -0.9), 0.09, Color("#ffcf8e"), Vector3.ONE, 5.0)
	var glow := _omni(Vector3(0, 6, -8), Color.WHITE, 0.0, 18.0)
	var bursts: Array = []
	for k in 3:
		var c: Color = [Color("#ff5a4a"), Color("#ffd24a"), Color("#5ad7ff")][k]
		var dots: Array = []
		for i in 26:
			dots.append(_ball(Vector3(0, -50, 0), 0.13, c, Vector3.ONE, 5.0))
		bursts.append({"dots": dots, "c": c, "at": Vector3(-9 + k * 8.0, 12.0 + k % 2 * 2.5, -30)})
	_ticks.append(func(t, _d):
		glow.light_energy *= 0.96
		for k in 3:
			var u := fmod(t + k * 1.3, 3.9)
			var b: Dictionary = bursts[k]
			if u < 0.05:
				glow.light_color = b.c
				glow.light_energy = 1.6
			for i in 26:
				var n: MeshInstance3D = b.dots[i]
				var a := i * 2.399
				var y := 1.0 - 2.0 * (i + 0.5) / 26.0
				var rr := sqrt(1.0 - y * y)
				n.visible = u < 1.8
				n.position = b.at + Vector3(cos(a) * rr, y, sin(a) * rr) * 4.2 * (1.0 - exp(-u * 2.6)) - Vector3(0, u * u * 0.7, 0)
				n.scale = Vector3.ONE * maxf(0.05, 1.0 - u / 1.8))
	_air(Color("#0c1226"), Color("#6a78aa"), 0.5)
	_spot(Vector3(1.0, 2.3, 0.4), Vector3(0, 0.3, -0.1), Color("#ffc57a"), 6.0, 5.0, 60.0)
	_shots = [[Vector3(0.55, 1.35, 3.0), Vector3(0, 0.95, -1.2), 50.0]]
#== StageActor
class_name StageActor
extends Node3D
const HIP := {"stand": 0.84, "stool": 0.40, "floor": 0.11, "crouch": 0.26, "sleep": 0.84}
const LAYER := 2
var anim := "idle"
var body: Node3D
var torso: Node3D
var head: Node3D
var arm := {}
var fore := {}
var blanket: MeshInstance3D
var _blink := 2.0
var legs: Array[Node3D] = []
var _t := randf() * 6.0
static var _mats := {}
static var tex := ""            # chất liệu đang dùng khi dựng: vai, gach, vua, go
const TEX_SCALE := {"vai": 4.5, "gach": 0.55, "vua": 0.5, "go": 0.9}
static var room := {}           # đang dựng trong phòng có sáng tính sẵn: {"probe", "g0", "g1", "gn", "origin", "key"}
static func _room_mat(k: String, c: Color, glow: float, cloth: bool, by_vertex: bool, skin: float) -> ShaderMaterial:
	k = "phòng %s %s" % [room.key, k]
	if not _mats.has(k):
		var m := ShaderMaterial.new()
		m.shader = Gfx.shader("res://shaders/room_dyn.gdshader" if c.a >= 1.0 else "res://shaders/room_clear.gdshader")
		m.set_shader_parameter("tint", c)
		m.set_shader_parameter("glow", glow)
		m.set_shader_parameter("by_vertex", 1.0 if by_vertex else 0.0)
		m.set_shader_parameter("skin", skin)
		if cloth:
			m.set_shader_parameter("weave", 1.0)
			m.set_shader_parameter("tex", load("res://assets/room/%s.jpg" % ("hoa" if tex == "hoa" else "vai")))
			m.set_shader_parameter("weave_scale", 1.7 if tex == "hoa" else 5.0)
		for q in ["probe", "g0", "g1", "gn", "origin"]: m.set_shader_parameter(q, room[q])
		_mats[k] = m
	return _mats[k]
static func mat(c: Color, glow: float = 0.0) -> Material:
	if not room.is_empty():
		return _room_mat("%s|%.2f|%s" % [c.to_html(), glow, tex], c, glow, tex in ["vai", "hoa"], false, 0.0)
	var k := "%s|%.2f|%s" % [c.to_html(), glow, tex]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.85
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if tex != "":
			m.albedo_texture = load("res://assets/textures/nha_%s.jpg" % tex)
			m.normal_enabled = true
			m.normal_texture = load("res://assets/textures/nha_%s_n.jpg" % tex)
			m.normal_scale = 0.3 if tex == "vai" else 0.7
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * TEX_SCALE[tex]
			m.roughness = {"gach": 0.45, "go": 0.6}.get(tex, 0.95)
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = glow
		_mats[k] = m
	return _mats[k]
static func mesh(parent: Node3D, m: Mesh, c: Color, p: Vector3, glow: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat(c, glow)
	mi.position = p
	mi.layers = LAYER
	parent.add_child(mi)
	return mi
static func ball(parent: Node3D, r: float, c: Color, p: Vector3, sc: Vector3 = Vector3.ONE, glow: float = 0.0) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 18
	s.rings = 10
	var mi := mesh(parent, s, c, p, glow)
	mi.scale = sc
	return mi
static func limb(parent: Node3D, a: Vector3, b: Vector3, r: float, c: Color) -> MeshInstance3D:
	var cp := CapsuleMesh.new()
	cp.radius = r
	cp.height = maxf(a.distance_to(b) + r * 2.0, r * 2.01)
	cp.radial_segments = 12
	cp.rings = 4
	var mi := mesh(parent, cp, c, (a + b) * 0.5)
	var d := (b - a).normalized()
	if absf(d.y) < 0.999:
		mi.basis = Basis(Vector3.UP.cross(d).normalized(), acos(clampf(d.y, -1.0, 1.0)))
	return mi
func build(o: Dictionary) -> StageActor:
	var pose: String = o.get("pose", "stand")
	var shirt: Color = o.get("shirt", Color("#2c6fbb"))
	var pants: Color = o.get("pants", Color("#39404d"))
	var skin: Color = o.get("skin", Color("#e9bb98"))
	var hair: Color = o.get("hair", Color("#1d1917"))
	var hip: float = HIP[pose]
	if not (room.get("key", "") in ["sang", "toi", "dem"]) and not pose in ["floor", "sleep"] and not o.has("shoes"):      # ra khỏi phòng thì mang giày
		o = o.merged({"shoes": Color("#2f2a2b")})
	anim = o.get("anim", "sleep" if pose == "sleep" else "idle")
	body = Node3D.new()
	add_child(body)
	tex = "vai"
	var joints: Array = {
		"stand": [Vector3(0.10, 0.44, 0.02), Vector3(0.11, 0.07, 0.0)],
		"stool": [Vector3(0.14, 0.44, 0.40), Vector3(0.15, 0.07, 0.42)],
		"floor": [Vector3(0.36, 0.10, 0.24), Vector3(-0.08, 0.062, 0.36)],
		"crouch": [Vector3(0.18, 0.52, 0.30), Vector3(0.16, 0.07, 0.20)],
		"sleep": [Vector3(0.10, 0.44, 0.03), Vector3(0.13, 0.07, 0.0)],
	}[pose]
	var fo := _figure(o, shirt, pants, skin, hair)
	var fe: bool = fo.female
	var short: bool = o.get("shorts", false)
	var sw := 0.90 if fe else 1.0
	for sx in [-1.0, 1.0]:
		var lg := Node3D.new()
		lg.position = Vector3(0, hip, 0)
		body.add_child(lg)
		legs.append(lg)
		var h := Vector3(0.082 * sx, 0.0, 0)
		var k := Vector3(joints[0].x * sx, joints[0].y - hip, joints[0].z)
		var f := Vector3(joints[1].x * sx, joints[1].y - hip, joints[1].z)
		_joint.append([k, f])
		var lk := MeshKit.new()
		var bend := (h + f) * 0.5 - k      # bụng chân nằm phía trong khớp gối
		bend = bend.normalized() * 0.010 if bend.length() > 0.02 else Vector3(0, 0, -0.010)
		var up := f + (k - f).normalized() * 0.030
		if short:
			var hem := h.lerp(k, 0.86)
			lk.tag = Figure.SKIN
			lk.tube(Transform3D(), [h.lerp(k, 0.55), k, k.lerp(f, 0.34) + bend, k.lerp(f, 0.72), f] as Array[Vector3], [0.066 * sw, 0.054 * sw, 0.055 * sw, 0.040 * sw, 0.034 * sw], skin, 18, 4)
			lk.tag = Figure.CLOTH
			lk.tube(Transform3D(), [h, h.lerp(k, 0.45), hem] as Array[Vector3], [0.090 * sw, 0.084 * sw, 0.077 * sw], pants, 20, 4, true)
			lk.tube(Transform3D(), [hem, h.lerp(k, 0.60)] as Array[Vector3], [0.074 * sw, 0.074 * sw], pants.darkened(0.45), 20, 2, true)
		else:
			lk.tag = Figure.CLOTH
			lk.tube(Transform3D(), [h, h.lerp(k, 0.5) - bend * 0.4, k, k.lerp(f, 0.36) + bend, k.lerp(f, 0.75), up] as Array[Vector3], [0.090 * sw, 0.082 * sw, 0.067 * sw, 0.065 * sw, 0.057 * sw, 0.056 * sw], pants, 20, 4)
			lk.tag = Figure.SKIN
			lk.limb(Transform3D(), up, f, 0.036 * sw, 0.036 * sw, skin, 12)
		var ft := Transform3D(Basis(), f)
		if o.has("shoes"): Figure.shoe(lk, ft, o.shoes, sw)
		else: Figure.bare_foot(lk, ft, skin, sx, sw)
		_vmesh(lg, lk, "vai")
	torso = Node3D.new()
	torso.position.y = hip
	body.add_child(torso)
	var tk := MeshKit.new()
	Figure.body(tk, Transform3D(), fo, pose == "stand" and not anim in ["run", "kick", "dive", "walk"])
	_vmesh(torso, tk, "vai")
	tex = ""
	head = Node3D.new()
	head.position = Vector3(0, 0.532, 0.012)
	head.scale = Vector3.ONE * (0.86 if o.get("size", 1.0) > 0.9 else 1.0)
	torso.add_child(head)
	var hk := MeshKit.new()
	Figure.head(hk, Transform3D(Basis().scaled(Vector3.ONE * 1.16), Vector3(0, 0.14, 0)), fo, false)
	_vmesh(head, hk, "")
	var hx := Transform3D(Basis().scaled(Vector3.ONE * 1.16), Vector3(0, 0.14, 0))
	var ek := MeshKit.new()
	var ok := MeshKit.new()
	var ck := MeshKit.new()
	for sx in [-1.0, 1.0]:
		var ex := hx * Face.eye_xf(sx, fe, fo.face)
		if anim != "sleep":
			Face.eye(ek, ex)
			Face.lid(ok, ex, sx, skin, fe, 0.80 if fo.older else 1.0)
		Face.lid(ck, ex, sx, skin, fe, 0.0)
	if anim != "sleep":
		_vmesh(head, ek, "")
		_open = _vmesh(head, ok, "")
	_shut = _vmesh(head, ck, "")
	_shut.visible = anim == "sleep"
	var mk := MeshKit.new()      # lòng miệng, chỉ hé khi nói
	var mp := hx * (Face.on(0, -0.0725, fe) + Vector3(0, 0, -0.0035))
	mk.sq(Transform3D(), Vector3(0.0165, 0.0130, 0.0090), 1.0, Color("#5a1a1c"), 16, 8)
	mk.sq(Transform3D(Basis(), Vector3(0, 0.0062, 0.0035)), Vector3(0.0125, 0.0040, 0.0060), 0.7, Color("#f4ece0"), 12, 5)
	_mouth = _vmesh(head, mk, "")
	_mouth.position = mp
	_mouth.visible = false
	if o.get("scarf", false) is bool and o.get("scarf", false):      # khăn vấn đầu
		var sk := MeshKit.new()
		sk.tag = Figure.CLOTH
		var sc := Color("#7b2f3d")
		sk.cap(Transform3D(Basis(), Vector3(0, 0.150, -0.012)), Vector3(0.146, 0.176, 0.166), func(a: float, _s: float) -> float: return lerpf(0.98, 2.2, smoothstep(0.5, 1.9, a)), sc, 40, 12)
		for i in 5: sk.tube(Transform3D(), [Vector3(-0.135, 0.150 - i * 0.004, 0.02), Vector3(-0.085, 0.228 + i * 0.010, 0.108 - i * 0.010), Vector3(0.0, 0.246 + i * 0.013, 0.137 - i * 0.012), Vector3(0.085, 0.228 + i * 0.010, 0.108 - i * 0.010), Vector3(0.135, 0.150 - i * 0.004, 0.02)] as Array[Vector3], [0.012, 0.013, 0.013, 0.013, 0.012], sc.lightened(0.05 * (i % 2)), 8, 4)
		_vmesh(head, sk, "vai")
	for sx in [-1.0, 1.0]:
		var a := Node3D.new()
		a.position = Vector3((0.146 if fo.female else 0.178) * sx, 0.372, 0)
		torso.add_child(a)
		var ak := MeshKit.new()
		var fk := MeshKit.new()
		var fr := Node3D.new()
		fr.position = Vector3(0, -0.24, 0)
		a.add_child(fr)
		var u := 0.82 if fe else 1.0
		var fat := 0.010 if fo.wear == "phao" else (0.004 if fo.wear in ["khoac", "len"] else 0.0)
		if o.get("long_sleeve", true):
			ak.tag = Figure.CLOTH
			ak.tube(Transform3D(), [Vector3(-0.030 * sx, 0.004, -0.002), Vector3(0.004 * sx, -0.055, 0), Vector3(0.002 * sx, -0.14, 0), Vector3(0, -0.24, 0)] as Array[Vector3], [0.052 * u + fat, 0.060 * u + fat, 0.053 * u + fat, 0.0475 * u + fat], shirt, 18, 5)
			fk.tag = Figure.CLOTH
			fk.tube(Transform3D(), [Vector3.ZERO, Vector3(0, -0.10, 0), Vector3(0, -0.195, 0)] as Array[Vector3], [0.0475 * u + fat, 0.0455 * u + fat, 0.0385 * u + fat], shirt, 18, 5)
			fk.tube(Transform3D(), [Vector3(0, -0.188, 0), Vector3(0, -0.212, 0)] as Array[Vector3], [0.0395 * u + fat, 0.0375 * u + fat], shirt.darkened(0.18), 18, 2)
		else:      # áo cộc: ống tay rộng, cánh tay trần
			ak.tag = Figure.SKIN
			ak.tube(Transform3D(), [Vector3(0, -0.05, 0), Vector3(0, -0.14, 0), Vector3(0, -0.24, 0)] as Array[Vector3], [0.050 * u, 0.048 * u, 0.0405 * u], skin, 16, 4)
			ak.tag = Figure.CLOTH
			ak.tube(Transform3D(), [Vector3(-0.030 * sx, 0.004, -0.002), Vector3(0.004 * sx, -0.055, 0), Vector3(0.005 * sx, -0.128, 0)] as Array[Vector3], [0.052 * u, 0.062 * u, 0.063 * u], shirt, 18, 4, true)
			ak.tube(Transform3D(), [Vector3(0.005 * sx, -0.128, 0), Vector3(0.002 * sx, -0.07, 0)] as Array[Vector3], [0.0605 * u, 0.058 * u], shirt.darkened(0.4), 18, 2, true)
			fk.tag = Figure.SKIN
			fk.tube(Transform3D(), [Vector3.ZERO, Vector3(0, -0.075, 0), Vector3(0, -0.215, 0)] as Array[Vector3], [0.0405 * u, 0.0415 * u, 0.0275 * u], skin, 16, 5)
		_vmesh(a, ak, "vai")
		_vmesh(fr, fk, "vai")
		tex = ""
		_skin = skin
		_hw = 1.02 if fe else 1.16
		_hands[sx] = null
		_grip_to(sx, "", fr)
		arm[sx] = a
		fore[sx] = fr
	if pose == "sleep":
		body.rotation.x = -PI * 0.5
		body.position = Vector3(0, 0.1, 0)
	if o.has("blanket"):
		tex = "hoa" if not room.is_empty() else "vai"
		blanket = mesh(self, _drape(), o.blanket, Vector3.ZERO)
		for sx in arm: arm[sx].visible = false      # tay nằm trong chăn
		tex = ""
	position = o.get("at", Vector3.ZERO)
	rotation.y = o.get("yaw", 0.0)
	scale = Vector3.ONE * float(o.get("size", 1.0))
	_rest()
	return self
var _open: MeshInstance3D
var _shut: MeshInstance3D
var _mouth: MeshInstance3D
var _hands := {}
var _skin := Color.WHITE
var _hw := 1.0
func _grip_to(sx: float, how: String, fr: Node3D = null) -> void:
	if fr == null: fr = fore[sx]
	if _hands[sx]: _hands[sx].queue_free()
	var k := MeshKit.new()
	var b := Transform3D(Basis(), Vector3(0, -0.262, 0.004))
	if how == "nam": b.origin += Vector3(0.022 * sx, 0, 0.012)
	if how == "ngua": b = Transform3D(Basis(Vector3.UP, PI * 0.5 * sx), Vector3(0, -0.268, 0.004))
	Figure.palm(k, b, sx, _hw, _skin, {"": 0.30, "nam": 0.85, "ngua": 0.18}[how])
	_hands[sx] = _vmesh(fr, k, "vai")
func _figure(o: Dictionary, shirt: Color, pants: Color, skin: Color, hair: Color) -> Dictionary:
	var fe: bool = o.get("female", false)
	var old: bool = o.get("older", hair.v > 0.55)
	var f := {"q": 14, "shirt": shirt, "pants": pants, "skin": skin, "hair": hair, "female": fe, "older": old,
		"non": o.get("non", false), "glasses": o.get("glasses", false), "beard": o.get("beard", false), "mask": o.get("mask", false)}
	var pick := absi(hash(shirt.to_html(false)))
	f.wear = o.get("wear", "aodai" if o.get("ao_dai", false) else ("somi" if fe else ["khoac", "somi", "len", "thun"][pick % 4]) if o.get("long_sleeve", true) else "thun")
	f.cut = o.get("cut", "hoi" if o.get("bald", false) else (("dai" if o.get("long_hair", false) else ("bui" if old or o.get("scarf", false) or pick % 3 == 0 else ["bob", "duoi"][pick % 2])) if fe else ["ngan", "remuc"][pick % 2]))
	if o.get("bald", false): f.hair = Color("#8d8a84")
	if o.get("scarf", false) is bool and o.get("scarf", false): f.cut = "khan"
	f.smile = o.get("smile", false)
	f.face = o.get("face", pick / 7 % 4)
	return f
static var _vm: ShaderMaterial
func _vmesh(parent: Node3D, k: MeshKit, _cloth: String) -> MeshInstance3D:
	if _vm == null:
		_vm = ShaderMaterial.new()
		_vm.shader = Gfx.shader("res://shaders/nguoi.gdshader")
		_vm.set_shader_parameter("tex", load("res://assets/room/vai.jpg"))
	var mi := MeshInstance3D.new()
	mi.mesh = k.to_mesh()
	var keep := tex
	tex = "vai"
	mi.material_override = _vm if room.is_empty() else _room_mat("người", Color.WHITE, 0.0, true, true, 0.0)
	tex = keep
	mi.layers = LAYER
	parent.add_child(mi)
	return mi
static var _drape_mesh: ArrayMesh
static func _drape() -> ArrayMesh:
	if _drape_mesh:
		return _drape_mesh
	var hump := func(x: float, r: float, h: float) -> float: return h * sqrt(maxf(0.0, 1.0 - x * x / (r * r)))
	var at := func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 0.86
		var z := lerpf(-1.24, -0.2, v)
		var leg := smoothstep(0.32, 0.55, v)
		var y: float = lerpf(hump.call(x, 0.43, 0.305), maxf(hump.call(x - 0.12, 0.18, 0.262), hump.call(x + 0.11, 0.18, 0.255)) , leg)
		y = maxf(y, 0.17 * exp(-x * x * 26.0) * leg)
		y += 0.011 * sin(x * 23.0 + v * 7.0) * sin(v * 11.0 + x * 5.0) + 0.006 * sin(v * 31.0 + x * 9.0)
		var rim := smoothstep(0.0, 0.05, v) * smoothstep(1.0, 0.96, v)
		return Vector3(x * (1.0 + 0.03 * sin(v * 9.0)), maxf(y - 0.02 * (1.0 - rim), 0.012 + 0.01 * absf(sin(v * 14.0 + x * 3.0))), z + 0.02 * sin(x * 9.0))
	var k := MeshKit.new()
	var nor := func(u: float, v: float) -> Vector3: return (at.call(u, v + 0.02) - at.call(u, v - 0.02)).cross(at.call(u + 0.02, v) - at.call(u - 0.02, v)).normalized()
	for j in 40:
		for i in 40:
			var q := []
			for w in [[0, 0], [1, 0], [1, 1], [0, 1]]: q.append([(i + w[0]) / 40.0, (j + w[1]) / 40.0])
			var p := q.map(func(w: Array) -> Vector3: return at.call(w[0], w[1]))
			var n := q.map(func(w: Array) -> Vector3: return nor.call(w[0], w[1]))
			for t in [[0, 1, 2], [0, 2, 3]]: k._smooth(p[t[0]], p[t[1]], p[t[2]], n[t[0]], n[t[1]], n[t[2]], Color.WHITE, 0.0)
	_drape_mesh = k.to_mesh()
	return _drape_mesh
func balls(back: Transform3D, out: PackedVector4Array) -> void:
	var put := func(n: Node3D, p: Vector3, r: float) -> void:
		var w := back * (n.global_transform * p)
		out.append(Vector4(w.x, w.y, w.z, r))
	put.call(head, Vector3(0, 0.15, 0), 0.14)
	put.call(torso, Vector3(0, 0.34, 0), 0.17)
	put.call(torso, Vector3(0, 0.08, 0), 0.17)
	for i in legs.size():
		put.call(legs[i], _joint[i][0], 0.085)
		put.call(legs[i], (_joint[i][0] + _joint[i][1]) * 0.5, 0.07)
		put.call(legs[i], _joint[i][1], 0.075)
var _joint: Array = []
func play(a: String) -> void:
	if anim in ["cough", "doze", "laugh", "sing", "dive", "reach", "push", "bow"]:
		torso.rotation = Vector3.ZERO
	if anim in ["run", "walk", "kick", "dive", "show", "laugh", "push"]:
		body.position = Vector3.ZERO
		body.rotation = Vector3.ZERO
		for i in legs.size():
			legs[i].rotation.x = 0.0
	anim = a
	_t = 0.0
func hold(side: float, what: String) -> void:
	var h: Node3D = fore[side]
	var p := Vector3(0, -0.29, 0.03)
	_grip_to(side, "ngua" if what in ["bowl", "ice", "paper"] else "nam")
	match what:
		"bowl":
			var c := CylinderMesh.new()
			c.top_radius = 0.10
			c.bottom_radius = 0.05
			c.height = 0.08
			var b := mesh(h, c, Color("#f3efe6"), p + Vector3(0, -0.02, 0.05))
			b.rotation.x = PI * 0.5
			ball(b, 0.085, Color("#e9c97a"), Vector3(0, 0.03, 0), Vector3(1, 0.25, 1))
		"sticks":
			for k in [-0.012, 0.012]:
				limb(h, p + Vector3(k, 0, -0.03), p + Vector3(k * 0.4, -0.17, 0.09), 0.005, Color("#9a6a3a"))
		"phone":
			var bx := BoxMesh.new()
			bx.size = Vector3(0.085, 0.17, 0.012)
			var ph := mesh(h, bx, Color("#17181c"), p + Vector3(0, -0.03, 0.03))
			var sc := BoxMesh.new()
			sc.size = Vector3(0.074, 0.155, 0.004)
			mesh(ph, sc, Color("#bfe3ff"), Vector3(0, 0, -0.007), 1.4)
		"cup":
			var c := CylinderMesh.new()
			c.top_radius = 0.038
			c.bottom_radius = 0.03
			c.height = 0.11
			mesh(h, c, Color(0.80, 0.62, 0.25, 0.75), p + Vector3(0, 0, 0.04)).rotation.x = PI * 0.5
		"beer":
			var c := CylinderMesh.new()
			c.top_radius = 0.04
			c.bottom_radius = 0.036
			c.height = 0.13
			var g := mesh(h, c, Color(0.95, 0.72, 0.2, 0.85), p + Vector3(0, 0, 0.05))
			g.rotation.x = PI * 0.5
			ball(g, 0.042, Color("#fffaf0"), Vector3(0, 0.065, 0), Vector3(1, 0.4, 1))
		"cig":
			limb(h, p, p + Vector3(0, -0.07, 0.03), 0.006, Color("#f4f1ea"))
			ball(h, 0.009, Color("#ff7a30"), p + Vector3(0, -0.08, 0.034), Vector3.ONE, 3.0)
		"ice":
			var ib := BoxMesh.new()
			ib.size = Vector3(0.5, 0.2, 0.24)
			mesh(h, ib, Color(0.8, 0.92, 0.97, 0.8), p + Vector3(-0.1, -0.04, 0.12)).rotation.x = PI * 0.5
		"paper":
			var bx := BoxMesh.new()
			bx.size = Vector3(0.36, 0.26, 0.008)
			var pp := mesh(h, bx, Color("#fff7dc"), p + Vector3(0, -0.06, 0.05))
			pp.rotation.x = deg_to_rad(98.0)
			pp.position.x = 0.1
			for k in 3:
				var ln := BoxMesh.new()
				ln.size = Vector3(0.24 - k * 0.04, 0.012, 0.002)
				mesh(pp, ln, Color("#c4242c") if k == 0 else Color("#8a8078"), Vector3(0, 0.07 - k * 0.05, 0.006))
func _set_arm(side: float, up: float, out: float, bend: float) -> void:
	arm[side].rotation = Vector3(deg_to_rad(-up), 0, deg_to_rad(out) * side)
	fore[side].rotation = Vector3(deg_to_rad(-bend), 0, 0)
func _rest() -> void:
	for s in [-1.0, 1.0]:
		_set_arm(s, 22.0, 6.0, 45.0) if anim != "sleep" else _set_arm(s, 4.0, 10.0, 10.0)
func _process(delta: float) -> void:
	_t += delta
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(1.8, 5.0)
	if _open:
		var shut := _blink < 0.13 or anim == "doze"
		_open.visible = not shut
		_shut.visible = shut
	_mouth.visible = anim in ["talk", "laugh", "sing"] or (anim == "eat" and fmod(_t, 2.6) > 0.55 and fmod(_t, 2.6) < 1.05)
	if _mouth.visible:
		var m := 0.9 if anim in ["laugh", "eat"] else clampf(0.35 + 0.45 * sin(_t * 12.0) * sin(_t * 5.3 + 1.0) + 0.3 * sin(_t * 2.1), 0.0, 1.0)
		_mouth.scale = Vector3(1.0 - m * 0.2, m, 0.6 + m * 0.4)
	var br := sin(_t * (1.4 if anim == "sleep" else 2.0))
	torso.scale = Vector3(1.0 + br * 0.008, 1.0 + br * 0.01, 1.0 + br * 0.022)
	if blanket:
		blanket.scale.y = 1.0 + br * 0.03
	match anim:
		"idle":
			head.rotation = Vector3(0.05 + sin(_t * 0.7) * 0.04, sin(_t * 0.45) * 0.22, 0)
		"eat":
			var c := fmod(_t, 2.6)
			var up := smoothstep(0.2, 0.7, c) * (1.0 - smoothstep(1.1, 1.6, c))
			_set_arm(-1.0, 38.0, 4.0, 82.0)
			_set_arm(1.0, 34.0 + 16.0 * up, -6.0, 72.0 + 52.0 * up)
			head.rotation = Vector3(0.28 - 0.16 * up + (sin(_t * 11.0) * 0.025 if c > 1.3 else 0.0), 0, 0)
		"talk":
			head.rotation = Vector3(sin(_t * 3.1) * 0.06, sin(_t * 0.9) * 0.2, sin(_t * 1.7) * 0.05)
			_set_arm(1.0, 32.0 + sin(_t * 2.3) * 12.0, 10.0, 72.0 + sin(_t * 3.4) * 16.0)
		"phone":
			_set_arm(1.0, 46.0, -8.0, 78.0)
			_set_arm(-1.0, 30.0, 2.0, 60.0)
			head.rotation = Vector3(0.36 + sin(_t * 0.8) * 0.03, -0.06, 0)
		"drink":
			var c := fmod(_t, 4.2)
			var up := smoothstep(0.4, 1.1, c) * (1.0 - smoothstep(1.8, 2.5, c))
			_set_arm(1.0, 34.0 + 30.0 * up, 0.0, 70.0 + 45.0 * up)
			head.rotation = Vector3(0.05 - 0.14 * up, sin(_t * 0.5) * 0.18, 0)
		"cheers":
			var up := 0.5 + 0.5 * sin(_t * 1.9)
			_set_arm(1.0, 78.0 + 14.0 * up, -10.0, 30.0)
			head.rotation = Vector3(-0.06, sin(_t * 1.1) * 0.15, 0)
		"wave":
			_set_arm(1.0, 20.0, 128.0 + sin(_t * 6.0) * 16.0, 18.0)
			head.rotation = Vector3(-0.04, sin(_t * 1.2) * 0.12, 0.05)
		"show":      # giơ tờ giấy ra trước
			_set_arm(1.0, 72.0 + sin(_t * 2.6) * 4.0, -24.0, 26.0)
			_set_arm(-1.0, 72.0 + sin(_t * 2.6) * 4.0, -24.0, 26.0)
			head.rotation = Vector3(0.0, sin(_t * 1.6) * 0.12, 0.08)
			body.position.y = absf(sin(_t * 3.0)) * 0.03
		"cough":
			var c := fmod(_t, 3.6)
			var k := absf(sin(c * 9.0)) if c < 1.1 else 0.0
			torso.rotation.x = 0.12 + k * 0.12
			head.rotation.x = 0.1 + k * 0.2
			_set_arm(1.0, 58.0, -20.0, 118.0)
		"cook":
			_set_arm(1.0, 48.0 + sin(_t * 2.4) * 6.0, sin(_t * 2.4) * 10.0, 40.0)
			head.rotation = Vector3(0.24, sin(_t * 0.6) * 0.15, 0)
		"smoke":
			var c := fmod(_t, 5.0)
			var up := smoothstep(0.5, 1.2, c) * (1.0 - smoothstep(2.0, 2.8, c))
			_set_arm(1.0, 25.0 + 30.0 * up, -8.0 * up, 60.0 + 70.0 * up)
			head.rotation = Vector3(0.12 - 0.1 * up, sin(_t * 0.4) * 0.15, 0)
		"walk":
			for i in 2:
				legs[i].rotation.x = sin(_t * 8.0 + PI * i) * 0.45
			_set_arm(1.0, sin(_t * 8.0) * 24.0, 6.0, 22.0)
			_set_arm(-1.0, -sin(_t * 8.0) * 24.0, 6.0, 22.0)
			head.rotation = Vector3.ZERO
			body.position.y = absf(cos(_t * 8.0)) * 0.025
		"stand":
			for i in 2:
				legs[i].rotation.x = 0.0
			body.position.y = 0.0
			_set_arm(1.0, 6.0 + sin(_t) * 2.0, 5.0, 14.0)
			_set_arm(-1.0, 6.0 - sin(_t) * 2.0, 5.0, 14.0)
			head.rotation = Vector3(0.04, sin(_t * 0.5) * 0.2, 0)
		"shake":     # lay người khác dậy
			_set_arm(1.0, 62.0 + sin(_t * 10.0) * 9.0, -6.0, 24.0)
			_set_arm(-1.0, 62.0 + sin(_t * 10.0) * 9.0, -6.0, 24.0)
			head.rotation = Vector3(0.35, 0, 0)
		"stretch":   # vươn vai ngáp
			var up := 0.5 - 0.5 * cos(minf(_t, 4.0) * PI * 0.5)
			_set_arm(1.0, 20.0, 20.0 + 135.0 * up, 20.0)
			_set_arm(-1.0, 20.0, 20.0 + 135.0 * up, 20.0)
			head.rotation = Vector3(0.1 - 0.35 * up, 0, 0)
		"run":
			for i in 2:
				legs[i].rotation.x = sin(_t * 9.0 + PI * i) * 0.6
			_set_arm(1.0, sin(_t * 9.0) * 40.0, 8.0, 70.0)
			_set_arm(-1.0, -sin(_t * 9.0) * 40.0, 8.0, 70.0)
			body.position.y = absf(sin(_t * 9.0)) * 0.06
		"laugh":     # cười rung vai
			torso.rotation.x = -0.05 + sin(_t * 13.0) * 0.03
			head.rotation = Vector3(-0.22 + sin(_t * 13.0) * 0.05, sin(_t * 1.3) * 0.2, 0.06)
			_set_arm(1.0, 26.0 + sin(_t * 9.0) * 5.0, 4.0, 78.0)
			_set_arm(-1.0, 26.0, 4.0, 78.0)
		"sing":      # cầm mic lắc lư
			torso.rotation.z = sin(_t * 2.6) * 0.1
			head.rotation = Vector3(-0.16 + sin(_t * 5.2) * 0.05, sin(_t * 1.3) * 0.15, sin(_t * 2.6) * 0.1)
			_set_arm(1.0, 52.0, -22.0, 112.0)
			_set_arm(-1.0, 30.0 + sin(_t * 2.6) * 24.0, 34.0, 40.0)
		"reach":     # với tay gắp, rót
			var up := sin(clampf(_t / 1.3, 0.0, 1.0) * PI)
			torso.rotation.x = 0.26 * up
			_set_arm(1.0, 34.0 + 42.0 * up, -8.0, 62.0 - 48.0 * up)
			head.rotation = Vector3(0.18 * up, 0, 0)
		"push":      # đẩy xe, đẩy hàng
			torso.rotation.x = 0.42 + sin(_t * 5.0) * 0.03
			_set_arm(1.0, 96.0, -4.0, 8.0)
			_set_arm(-1.0, 96.0, -4.0, 8.0)
			head.rotation = Vector3(-0.15, 0, 0)
			for i in 2:
				legs[i].rotation.x = 0.25 + sin(_t * 5.0 + PI * i) * 0.35
		"bow":       # cúi đầu xin lỗi
			torso.rotation.x = 0.34 * smoothstep(0.0, 0.5, _t) * (1.0 - smoothstep(1.3, 1.9, _t))
			head.rotation = Vector3(0.22, 0, 0)
			_set_arm(1.0, 48.0, -24.0, 92.0)
			_set_arm(-1.0, 48.0, -24.0, 92.0)
		"up":        # với hai tay lên cao
			_set_arm(1.0, 160.0 + sin(_t * 2.0) * 5.0, 6.0, 8.0)
			_set_arm(-1.0, 160.0 - sin(_t * 2.0) * 5.0, 6.0, 8.0)
			head.rotation = Vector3(-0.45, 0, 0)
		"look_up":
			head.rotation = Vector3(-0.42 + sin(_t * 0.6) * 0.03, sin(_t * 0.5) * 0.08, 0)
			_set_arm(1.0, 8.0, 5.0, 16.0)
			_set_arm(-1.0, 8.0, 5.0, 16.0)
		"write":     # cầm bút viết
			torso.rotation.x = 0.22
			_set_arm(1.0, 58.0 + sin(_t * 3.0) * 5.0, sin(_t * 2.1) * 9.0, 40.0)
			_set_arm(-1.0, 44.0, 10.0, 50.0)
			head.rotation = Vector3(0.34, sin(_t * 0.7) * 0.06, 0)
		"clap":
			var u := absf(sin(_t * 7.0))
			_set_arm(1.0, 62.0, -10.0 - 12.0 * u, 62.0)
			_set_arm(-1.0, 62.0, -10.0 - 12.0 * u, 62.0)
			head.rotation = Vector3(-0.05, sin(_t * 1.1) * 0.12, 0)
		"kick":
			var k := clampf(_t / 0.45, 0.0, 1.0)
			legs[1].rotation.x = 0.7 * (1.0 - k) - 1.0 * sin(k * PI)
			_set_arm(1.0, -20.0 * sin(k * PI), 38.0, 24.0)
			_set_arm(-1.0, 40.0 * sin(k * PI), 38.0, 24.0)
		"dive":      # thủ môn đổ người, hướng để ở meta "side"
			var k := smoothstep(0.0, 0.45, _t)
			var sd: float = get_meta("side", 0.0)
			body.rotation.z = -sd * 1.25 * k
			body.position = Vector3(sd * 0.75 * k, 0.15 * k if sd != 0.0 else 0.25 * sin(minf(_t, 0.5) * TAU), 0)
			_set_arm(1.0, 0.0, 165.0 * maxf(k, 0.3), 5.0)
			_set_arm(-1.0, 0.0, 165.0 * maxf(k, 0.3), 5.0)
		"doze":
			torso.rotation.x = 0.16
			head.rotation = Vector3(0.42 + sin(_t * 0.9) * 0.05, 0.1, 0.14)
#== Figure
class_name Figure
extends RefCounted
const MEN := [
	{"wear": "khoac", "shirt": "#3d5a45", "under": "#e8e4da", "pants": "#2d3a52", "cut": "ngan", "shoes": "#e9e6df"},
	{"wear": "somi", "shirt": "#dfe8f2", "pants": "#2b2d33", "cut": "remuc", "glasses": true, "bag": true},
	{"wear": "phao", "shirt": "#1f2a3a", "pants": "#4a4f57", "cut": "dinh", "shoes": "#c94b36"},
	{"wear": "thun", "shirt": "#d9793b", "pants": "#3c4a63", "cut": "ngan", "cap": "#27405e", "short_sleeve": true, "low": "short"},
	{"wear": "len", "shirt": "#8a3b32", "pants": "#5b4a3a", "cut": "remuc", "scarf": "#c9b48a"},
	{"wear": "khoac", "shirt": "#6b5a42", "under": "#8fa3ad", "pants": "#38352f", "cut": "hoi", "older": true, "hair": "#cfcac0", "beard": true},
	{"wear": "somi", "shirt": "#7d8a6a", "pants": "#4d4538", "cut": "ngan", "older": true, "hair": "#a8a39a", "glasses": true},
	{"wear": "phao", "shirt": "#a83a2f", "pants": "#22252b", "cut": "remuc", "mask": true},
]
const WOMEN := [
	{"wear": "khoac", "shirt": "#d9a5a0", "under": "#f6f1e8", "pants": "#34496b", "cut": "dai", "shoes": "#f1ede4"},
	{"wear": "aodai", "shirt": "#c2363b", "pants": "#f3eee2", "cut": "dai", "shoes": "#d8c9a8"},
	{"wear": "len", "shirt": "#e6cf9c", "pants": "#7a4a3a", "cut": "bob", "low": "chanvay", "shoes": "#3a2a26"},
	{"wear": "vay", "shirt": "#4f7f78", "pants": "#e0b48f", "cut": "duoi", "low": "chanvay", "scarf": "#efe3cd"},
	{"wear": "phao", "shirt": "#efe9df", "pants": "#2c2e36", "cut": "duoi", "mask": true},
	{"wear": "somi", "shirt": "#f3efe7", "pants": "#1f2530", "cut": "bui", "low": "chanvay", "bag": true, "glasses": true, "shoes": "#1d1b1c"},
	{"wear": "thun", "shirt": "#7f5a86", "pants": "#2a2426", "cut": "bui", "older": true, "hair": "#c9c5bd", "scarf": "#8a5a4a"},
	{"wear": "aodai", "shirt": "#3f6fa3", "pants": "#f3eee2", "cut": "bui", "shoes": "#e6dcc4"},
]
const SKIN := 1.0      # loại bề mặt trong city.gdshader
const CLOTH := 1.1
const HAIR := 1.2
const SKINS := ["#f0cdb0", "#e3b896", "#d3a27e", "#f4d6bc"]
static func look(v: int, female: bool) -> Dictionary:
	var l: Dictionary = (WOMEN if female else MEN)[posmod(v, 8)].duplicate()
	for k in l:
		if l[k] is String and l[k].begins_with("#"):
			l[k] = Color(l[k])
	l.skin = Color(SKINS[posmod(v * 3 + int(female), 4)])
	l.female = female
	return l
static func dress(shirt: Color, female: bool, older: bool = false) -> Dictionary:
	var l := look(absi(hash(shirt.to_html(false))) % 5 if not older else 6, female)
	if l.wear == "aodai" and female and not older: l.wear = "len"
	l.shirt = shirt
	if older: l.hair = Color("#c9c5bd")
	return l
static func trunk(female: bool, off: float = 0.0) -> Array:
	var p: Array = [[-0.10, 0.125, 0.10, -0.01], [-0.03, 0.168, 0.128, -0.012], [0.05, 0.158, 0.118, -0.008], [0.15, 0.122, 0.094, 0.0], [0.24, 0.136, 0.104, 0.008],
		[0.31, 0.150, 0.124, 0.018], [0.37, 0.156, 0.106, 0.008], [0.41, 0.146, 0.086, -0.002], [0.435, 0.122, 0.074, -0.004], [0.46, 0.085, 0.062, -0.006], [0.48, 0.05, 0.05, -0.002]] if female else [
		[-0.10, 0.125, 0.105, 0.0], [-0.03, 0.156, 0.122, 0.0], [0.05, 0.156, 0.118, 0.0], [0.15, 0.156, 0.112, 0.002], [0.24, 0.174, 0.120, 0.004],
		[0.32, 0.192, 0.126, 0.004], [0.38, 0.193, 0.110, 0.0], [0.42, 0.178, 0.090, -0.003], [0.447, 0.146, 0.076, -0.005], [0.472, 0.1, 0.064, -0.006], [0.495, 0.056, 0.054, -0.002]]
	for r in p:
		r[1] += off
		r[2] += off
	return p
static func _cut(p: Array, lo: float, hi: float) -> Array:
	var out: Array = []
	for i in p.size():
		if p[i][0] >= lo and p[i][0] <= hi: out.append(p[i])
		if i + 1 < p.size():
			for y in [lo, hi]:
				if p[i][0] < y and p[i + 1][0] > y:
					var t: float = (y - p[i][0]) / (p[i + 1][0] - p[i][0])
					var m: Array = []
					for c in 4: m.append(lerpf(p[i][c], p[i + 1][c], t))
					out.append(m)
	return out
static func _swell(r: Array, d: float) -> Array:
	return [r[0], r[1] + d, r[2] + d, r[3]]
static func body(k: MeshKit, xf: Transform3D, o: Dictionary, stand: bool = true) -> void:
	var fe: bool = o.get("female", false)
	var q: int = o.get("q", 7) + 3
	var shirt: Color = o.get("shirt", Color("#2c6fbb"))
	var pants: Color = o.get("pants", Color("#39404d"))
	var skin: Color = o.get("skin", Color("#e3b896"))
	var wear: String = o.get("wear", "thun")
	var under: Color = o.get("under", Color("#ece7dc"))
	var low: String = o.get("low", "quan")
	k.tag = SKIN
	k.limb(xf, Vector3(0, 0.40, 0.0), Vector3(0, 0.56, 0.012), 0.047 if fe else 0.058, 0.043 if fe else 0.054, skin, q - 2)
	k.tag = CLOTH
	if wear != "vay":
		k.sq(xf * Transform3D(Basis(), Vector3(0, -0.02, 0)), Vector3(0.166, 0.105, 0.126) if fe else Vector3(0.155, 0.105, 0.122), 0.9, pants, q, 5)
	var hem := -0.02
	match wear:
		"khoac", "phao":
			var fat := 0.034 if wear == "phao" else 0.02
			k.loft(xf, _cut(trunk(fe, 0.004), 0.0, 0.5 if q < 10 else 0.452), under, q)
			if q >= 10: k.loft(xf, [[0.445, 0.088, 0.066, -0.002], [0.470, 0.066, 0.061, 0.002], [0.482, 0.062, 0.058, 0.004]], under, q)
			var c := _cut(trunk(fe, fat), -0.07 if wear == "khoac" else -0.02, 0.47)
			if wear == "phao":        # áo phao chần từng múi
				var c2: Array = []
				for i in 13:
					var y := lerpf(-0.04, 0.46, i / 12.0)
					c2.append(_swell(_at(trunk(fe, fat), y), 0.0 if i % 3 == 0 else 0.012))
				c = c2
			k.loft(xf, c, shirt, q + 2, 0.34 if wear == "khoac" else 0.0)
			if q >= 10:       # cổ áo đứng, gập nhẹ
				k.loft(xf, [[0.435, 0.108, 0.082, -0.006], [0.470, 0.080, 0.072, -0.002], [0.508, 0.074, 0.070, 0.002], [0.520, 0.079, 0.075, 0.002], [0.500, 0.085, 0.080, 0.001]], shirt.darkened(0.12), q + 6, 0.55)
				k.loft(xf, [[0.440, 0.100, 0.076, -0.006], [0.470, 0.076, 0.068, -0.002], [0.508, 0.071, 0.067, 0.002]], shirt.darkened(0.4), q + 6, 0.55, 0.9, true)
			else: k.loft(xf, [[0.44, 0.088, 0.078, -0.01], [0.475, 0.082, 0.074, -0.008], [0.51, 0.09, 0.08, -0.008]], shirt.darkened(0.12), q, 0.7)
			hem = -0.07
		"somi":
			k.loft(xf, _cut(trunk(fe, 0.012), 0.0, 0.5), shirt, q)
			if q >= 10:       # chân cổ và hai ve
				k.loft(xf, [[0.448, 0.078, 0.068, -0.002], [0.482, 0.066, 0.062, 0.003], [0.492, 0.067, 0.063, 0.004]], shirt.lightened(0.06), q + 4, 0.18)
				for s: float in [-1.0, 1.0]:
					var A := [Vector3(0.010 * s, 0.488, 0.071), Vector3(0.058 * s, 0.492, 0.044), Vector3(0.080 * s, 0.452, 0.056), Vector3(0.046 * s, 0.408, _front(fe, 0.02, 0.046, 0.408).z), Vector3(0.012 * s, 0.462, 0.083)]
					for t in [[0, 1, 2], [0, 2, 4], [4, 2, 3]]:
						var nn: Vector3 = (A[t[1]] - A[t[0]]).cross(A[t[2]] - A[t[0]]).normalized()
						if nn.z < 0.0: nn = -nn
						k._smooth(xf * A[t[0]], xf * A[t[1]], xf * A[t[2]], xf.basis * nn, xf.basis * nn, xf.basis * nn, shirt.lightened(0.10), 0.0)
			for s: float in ([] if q >= 10 else [-1.0, 1.0]):      # cổ áo
				k.sq(xf * Transform3D(Basis(Vector3(0, 0, 1), -0.7 * s), Vector3(0.035 * s, 0.47, 0.055)), Vector3(0.036, 0.014, 0.018), 0.7, shirt.lightened(0.2), 6, 3)
			for by: float in [0.40, 0.33, 0.26, 0.19, 0.12, 0.05]:      # hàng cúc bám theo ngực áo
				var br := _at(trunk(fe, 0.012), by)
				k.sq(xf * Transform3D(Basis(), Vector3(0, by, br[3] + br[2])), Vector3(0.0075, 0.0075, 0.004), 1.0, shirt.darkened(0.35), 6, 3)
			k.loft(xf, [[-0.012, 0.178 if fe else 0.176, 0.142, -0.010], [0.022, 0.174 if fe else 0.173, 0.137, -0.008]], Color("#2a211c"), q)   # thắt lưng
		"len":
			k.loft(xf, _cut(trunk(fe, 0.018), -0.05, 0.5), shirt, q)
			k.loft(xf, [[-0.06, 0.18, 0.14, -0.006], [-0.02, 0.188, 0.146, -0.006]], shirt.darkened(0.15), q)
			k.loft(xf, [[0.45, 0.075, 0.07, -0.004], [0.49, 0.066, 0.064, 0.0], [0.535, 0.062, 0.06, 0.006]], shirt.darkened(0.1), q)
		"aodai":
			k.loft(xf, _cut(trunk(fe, 0.012), -0.06, 0.5), shirt, q)
			k.loft(xf, [[0.46, 0.066, 0.062, -0.004], [0.515, 0.055, 0.053, 0.004]], shirt.lightened(0.08), q)
			if stand:        # tà trước, tà sau
				for z: float in [1.0, -1.0]:
					var pt := []
					for j in 6:
						var t := j / 5.0
						var rw := lerpf(0.178, 0.20 + 0.012 * sin(t * 5.0), t)
						var rd := lerpf(0.138, 0.205, t)
						var row := []
						for i in 9:
							var an := lerpf(-1.32, 1.32, i / 8.0)
							var fold := 0.008 * t * sin(an * 7.0 + z)
							row.append([Vector3(sin(an) * (rw + fold), -0.02 - 0.72 * t, z * (cos(an) * (rd + fold)) - 0.008), Vector3(sin(an) / rw, 0.15, z * cos(an) / rd).normalized()])
						pt.append(row)
					for j in 5:
						for i in 8:
							var a0: Array = pt[j][i]
							var a1: Array = pt[j][i + 1]
							var b0: Array = pt[j + 1][i]
							var b1: Array = pt[j + 1][i + 1]
							for sd: float in [1.0, -1.0]:
								var cl := shirt if sd > 0.0 else shirt.darkened(0.25)
								var nb: Basis = xf.basis.scaled(Vector3.ONE * float(sd))
								k._smooth(xf * a0[0], xf * a1[0], xf * b1[0], nb * a0[1], nb * a1[1], nb * b1[1], cl, 0.0)
								k._smooth(xf * a0[0], xf * b1[0], xf * b0[0], nb * a0[1], nb * b1[1], nb * b0[1], cl, 0.0)
				for i in 5:            # hoa thêu trước ngực và trên tà
					k.sq(xf * Transform3D(Basis(), Vector3(-0.05 + 0.035 * (i % 3), 0.3 - 0.17 * i, 0.145 if i == 0 else (0.112 if i == 1 else 0.128 + 0.093 * (0.17 * i - 0.32)))), Vector3(0.016, 0.016, 0.006), 1.0, Color("#f3d37a"), 6, 3)
		"vay":
			k.loft(xf, _cut(trunk(fe, 0.012), 0.12, 0.49), shirt, q)
			k.loft(xf, [[0.12, 0.128, 0.1, 0.0], [0.15, 0.13, 0.102, 0.0]], shirt.darkened(0.35), q)
			if not stand: k.sq(xf, Vector3(0.18, 0.13, 0.14), 0.9, shirt, q, 5)
		_:
			k.loft(xf, _cut(trunk(fe, 0.014), -0.05, 0.495), shirt, q)
			k.loft(xf, [[0.465, 0.082, 0.07, -0.004], [0.49, 0.062, 0.06, 0.0]], shirt.darkened(0.18), q)
	if stand and (low == "chanvay" or wear == "vay"):      # chân váy xòe
		var sc: Color = shirt if wear == "vay" else pants
		var sk := [[-0.40, 0.235, 0.215, 0.0], [-0.25, 0.212, 0.186, 0.0], [-0.1, 0.188, 0.152, -0.006], [0.02, 0.166, 0.128, -0.008], [0.13, 0.13, 0.1, 0.0]]
		k.loft(xf, sk, sc, q + 2)
		k.loft(xf, [[-0.40, 0.23, 0.21, 0.0], [-0.2, 0.19, 0.16, 0.0]], sc.darkened(0.4), q, 0.0, 0.9, true)
	if q >= 10: _trim(k, xf, wear, low, fe, shirt, pants, under)
	k.tag = CLOTH
	if o.get("scarf") is Color:
		var sc2: Color = o.scarf
		k.loft(xf, [[0.44, 0.095, 0.09, 0.0], [0.465, 0.108, 0.104, 0.004], [0.5, 0.104, 0.1, 0.006], [0.53, 0.078, 0.076, 0.006]], sc2, q)
		k.sq(xf * Transform3D(Basis(Vector3(0, 0, 1), 0.08), Vector3(0.05, 0.33, 0.145 if fe else 0.14)), Vector3(0.036, 0.13, 0.014), 0.5, sc2.darkened(0.06), 6, 4)
	k.tag = 0.0
	if o.get("bag", false):
		var bc := Color("#6b4630") if fe else Color("#2f3238")
		k.sq(xf * Transform3D(Basis(), Vector3(-0.23, -0.06, 0.02)), Vector3(0.045, 0.11, 0.14), 0.5, bc, 8, 4)
		k.limb(xf, Vector3(-0.23, 0.03, 0.06), Vector3(0.09, 0.45, 0.075), 0.011, 0.011, bc.darkened(0.2), 4)
		k.limb(xf, Vector3(-0.23, 0.03, -0.04), Vector3(0.09, 0.45, -0.08), 0.011, 0.011, bc.darkened(0.2), 4)
static func _front(fe: bool, off: float, x: float, y: float) -> Vector3:
	var r := _at(trunk(fe, off), y)
	return Vector3(x, y, r[3] + r[2] * pow(maxf(0.0, 1.0 - pow(absf(x) / r[1], 2.0 / 0.9)), 0.45))
static func _seam(k: MeshKit, xf: Transform3D, fe: bool, off: float, a: Vector2, b: Vector2, r: float, c: Color, n: int = 6) -> void:
	var prev := _front(fe, off, a.x, a.y)
	for i in range(1, n + 1):
		var q := a.lerp(b, float(i) / n)
		var p := _front(fe, off, q.x, q.y)
		k.limb(xf, prev, p, r, r, c, 5)
		prev = p
static func _trim(k: MeshKit, xf: Transform3D, wear: String, low: String, fe: bool, shirt: Color, pants: Color, _under: Color) -> void:
	var dk := shirt.darkened(0.30)
	k.tag = CLOTH
	match wear:
		"khoac":
			for s: float in [-1.0, 1.0]:
				var prev := Vector3.ZERO
				for i in 15:      # nẹp khóa chạy đúng mép áo
					var r := _at(trunk(fe, 0.0215), 0.452 - i * 0.037)
					var p := Vector3(r[1] * MeshKit._pw(sin(0.335), 0.9) * s, r[0], r[3] + r[2] * MeshKit._pw(cos(0.335), 0.9))
					k.tag = CLOTH
					if i > 0: k.limb(xf, prev, p, 0.0068, 0.0068, dk, 6)
					k.tag = 0.0
					if i > 0 and s > 0.0:
						for j in 2: k.sq(xf * Transform3D(Basis(), prev.lerp(p, j * 0.5) + Vector3(-0.0065, 0, 0.001)), Vector3(0.0035, 0.0055, 0.0032), 0.7, Color("#c9ccce"), 6, 3)
					prev = p
				k.tag = CLOTH
				_seam(k, xf, fe, 0.021, Vector2(0.100 * s, 0.11), Vector2(0.134 * s, 0.015), 0.0042, dk, 5)       # túi xéo
		"phao":
			_seam(k, xf, fe, 0.046, Vector2(0, 0.44), Vector2(0, -0.03), 0.0050, dk, 14)
			k.tag = 0.0
			for i in 22: k.sq(xf * Transform3D(Basis(), _front(fe, 0.050, 0.0, 0.43 - i * 0.021)), Vector3(0.0045, 0.0045, 0.0030), 0.7, Color("#c9ccce"), 6, 3)
		"somi":
			_seam(k, xf, fe, 0.0125, Vector2(0.017, 0.45), Vector2(0.017, 0.03), 0.0022, dk, 12)
			var c := Vector2(-0.082, 0.33)
			for e in [[-0.033, 0.0, 0.033, 0.0, 0.0046], [-0.033, 0.0, -0.033, -0.062, 0.0020], [0.033, 0.0, 0.033, -0.062, 0.0020], [-0.033, -0.062, 0.033, -0.062, 0.0020]]:
				if not fe: _seam(k, xf, fe, 0.0125, c + Vector2(e[0], e[1]), c + Vector2(e[2], e[3]), e[4], shirt.darkened(0.2), 4)
			k.tag = 0.0
			k.sq(xf * Transform3D(Basis(), Vector3(0, 0.005, 0.131)), Vector3(0.017, 0.013, 0.004), 0.5, Color("#c9a24a"), 10, 4)      # khóa thắt lưng
		"thun":
			_seam(k, xf, fe, 0.0145, Vector2(-0.16, -0.028), Vector2(0.16, -0.028), 0.0024, dk, 14)
		"len":
			for i in 9:      # sọc len nổi
				var x := (i - 4) * 0.030
				_seam(k, xf, fe, 0.0165, Vector2(x, 0.42 - absf(x) * 0.5), Vector2(x, -0.02), 0.0042, shirt.lightened(0.05), 10)
static func _at(p: Array, y: float) -> Array:
	for i in p.size() - 1:
		if y <= p[i + 1][0]:
			var t: float = clampf((y - p[i][0]) / (p[i + 1][0] - p[i][0]), 0.0, 1.0)
			var m: Array = []
			for c in 4: m.append(lerpf(p[i][c], p[i + 1][c], t))
			return m
	return p[-1]
static func skull(a: float, f: float, off: float, r: Vector3) -> Vector3:
	return Vector3(sin(f) * sin(a) * (r.x + off), cos(f) * (r.y + off), sin(f) * cos(a) * (r.z + off))
static func head(k: MeshKit, hd: Transform3D, o: Dictionary, eyes: bool = true) -> void:
	var fe: bool = o.get("female", false)
	var q: int = o.get("q", 7)
	var near := q >= 8
	var skin: Color = o.get("skin", Color("#e3b896"))
	var hair: Color = o.get("hair", Color("#1f1a18"))
	var old: bool = o.get("older", false)
	var R := Vector3(0.108, 0.136, 0.122) if fe else Vector3(0.114, 0.14, 0.126)
	var fine := q >= 10      # nhìn gần: mặt nặn liền khối
	var fv := int(o.get("face", 0)) % 4
	if fine:
		Face.skin(k, hd, o)
		var bc := hair.lerp(Color("#3a2c26"), 0.35)
		for s: float in [-1.0, 1.0]:
			if not (fe and _covers(o)): Face.ear(k, hd, s, skin, fe)
			Face.brow(k, hd, s, bc, fe, old, fv)
			if eyes:
				var ex := hd * Face.eye_xf(s, fe, fv)
				Face.eye(k, ex)
				Face.lid(k, ex, s, skin, fe, 1.0)
	else:
		_plain_face(k, hd, o, eyes, R, q, near, skin, hair, fe, old)
	k.tag = 0.0
	if o.get("mask", false):
		var mk := hd * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		var mc := Color("#cfe0ea")
		k.loft(mk, [[-0.142, 0.05, 0.05, -0.036], [-0.128, 0.072, 0.072, -0.034], [-0.1, 0.094, 0.094, -0.026], [-0.066, 0.106, 0.112, -0.015], [-0.036, 0.113, 0.123, -0.009], [-0.022, 0.112, 0.122, -0.008]], mc, q + 8, 1.5)
		for s: float in [-1.0, 1.0]:
			k.limb(hd, Vector3(R.x * 0.99 * s, -0.034, 0.02), Vector3((R.x + 0.006) * s, 0.006, -0.012), 0.0025, 0.0025, mc, 4)
	else:
		var lip := Color("#c2474a") if fe and not old else skin.lerp(Color("#9a4a42"), 0.55)
		var ly := -0.07
		var lz := 0.113 if fe else 0.115
		for s: float in ([] if fine else [-1.0, 1.0]):      # khóe miệng hơi nhếch lên
			k.limb(hd, Vector3(0, ly, lz), Vector3(0.024 * s, ly + 0.006, lz - 0.008), 0.0052 if fe else 0.0038, 0.0022, lip, 4)
		if o.get("beard", false):
			if fine: _whiskers(k, hd, hair, fe)
			else: k.sq(hd * Transform3D(Basis(), Vector3(0, -0.052, lz + 0.002)), Vector3(0.032, 0.008, 0.008), 0.9, hair, 7, 3)
			if not fine: k.sq(hd * Transform3D(Basis(), Vector3(0, -0.128, 0.07)), Vector3(0.034, 0.045, 0.026), 0.9, hair, 7, 4)
	if o.get("glasses", false):
		var gc := Color("#241f1e")
		for s: float in [-1.0, 1.0]:
			for i in 8:
				var a0 := TAU * i / 8.0
				var a1 := TAU * (i + 1) / 8.0
				k.limb(hd, Vector3(0.045 * s + cos(a0) * 0.028, 0.006 + sin(a0) * 0.022, R.z + 0.004), Vector3(0.045 * s + cos(a1) * 0.028, 0.006 + sin(a1) * 0.022, R.z + 0.004), 0.0028, 0.0028, gc, 4)
			k.limb(hd, Vector3(0.073 * s, 0.01, R.z), Vector3(R.x * 1.03 * s, 0.01, 0.0), 0.0026, 0.0026, gc, 4)
		k.limb(hd, Vector3(-0.017, 0.01, R.z + 0.006), Vector3(0.017, 0.01, R.z + 0.006), 0.0028, 0.0028, gc, 4)
	k.tag = HAIR
	_hair(k, hd, o, R, hair, q, fe)
	k.tag = 0.0
	if o.has("helmet"):
		var hc: Color = o.helmet
		k.cap(hd * Transform3D(Basis(), Vector3(0, 0.034, -0.012)), Vector3(0.153, 0.148, 0.171), func(_a: float, _side: float) -> float: return 1.56, hc, q + 6, 6)
		k.sq(hd * Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0, 0.045, 0.16)), Vector3(0.112, 0.014, 0.07), 0.7, hc.darkened(0.35), q + 1, 4)
		k.loft(hd, [[0.028, 0.1535, 0.171, -0.012], [0.05, 0.1545, 0.172, -0.012]], hc.lightened(0.35) if hc.v < 0.7 else hc.darkened(0.45), q + 3)
		for s: float in [-1.0, 1.0]:
			k.limb(hd, Vector3(0.115 * s, 0.0, 0.02), Vector3(0.0, -0.142, 0.05), 0.008, 0.008, Color("#22201f"), 4)
	if o.get("cap") is Color:
		var cc: Color = o.cap
		k.cap(hd * Transform3D(Basis(), Vector3(0, 0.012, -0.004)), R + Vector3(0.022, 0.022, 0.022), func(_a: float, _side: float) -> float: return 1.5, cc, q + 4, 4)
		k.sq(hd * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.022, 0.165)), Vector3(0.088, 0.009, 0.078), 0.8, cc.darkened(0.15), q + 2, 3)
	if o.get("non", false):
		k.cone(hd * Vector3(0, 0.07, 0), 0.30, 0.2, Color("#e7d9a8"), 16)
		var up := hd.basis.y
		for i in 16:       # lòng nón
			var a0 := TAU * i / 16.0
			var a1 := TAU * (i + 1) / 16.0
			k._smooth(hd * Vector3(0, 0.2, 0), hd * Vector3(cos(a0) * 0.3, 0.07, sin(a0) * 0.3), hd * Vector3(cos(a1) * 0.3, 0.07, sin(a1) * 0.3), -up, -up, -up, Color("#bfae78"), 0.0)
static func _covers(o: Dictionary) -> bool:
	return o.get("cut", "dai") in ["dai", "bob"]
static func _plain_face(k: MeshKit, hd: Transform3D, o: Dictionary, eyes: bool, R: Vector3, q: int, near: bool, skin: Color, hair: Color, fe: bool, old: bool) -> void:
	k.tag = SKIN
	k.loft(hd, [[-0.138, 0.012, 0.015, 0.046], [-0.13, 0.036, 0.04, 0.041], [-0.108, 0.06, 0.068, 0.034], [-0.075, 0.081, 0.092, 0.021], [-0.035, 0.099, 0.112, 0.007], [0.005, 0.107, 0.121, 0.0], [0.05, 0.105, 0.12, 0.0], [0.095, 0.083, 0.095, 0.0], [0.124, 0.05, 0.058, 0.0], [0.136, 0.008, 0.008, 0.0]] if fe else [
		[-0.146, 0.022, 0.02, 0.038], [-0.137, 0.054, 0.048, 0.036], [-0.112, 0.081, 0.076, 0.027], [-0.072, 0.098, 0.101, 0.014], [-0.03, 0.109, 0.119, 0.004], [0.01, 0.114, 0.126, 0.0], [0.055, 0.109, 0.123, 0.0], [0.1, 0.084, 0.096, 0.0], [0.129, 0.05, 0.058, 0.0], [0.141, 0.008, 0.008, 0.0]], skin, q + 4, 0.0, 0.96)
	for s: float in [-1.0, 1.0]:
		k.tag = SKIN
		k.sq(hd * Transform3D(Basis(), Vector3((R.x + 0.004) * s, -0.012, -0.004)), Vector3(0.014, 0.031, 0.022), 1.0, skin.darkened(0.05), 6, 4)
		var ex := 0.044 * s
		var brow := hair.lerp(Color("#3a2c26"), 0.35)
		k.tag = 0.0
		if eyes:
			var eb := hd * Transform3D(Basis(Vector3.UP, 0.33 * s), Vector3(ex, -0.004, R.z * 0.928))
			var eh := 0.0195 if fe else 0.0165
			k.sq(eb, Vector3(0.0145 if fe else 0.0128, eh, 0.0065), 1.0, Color("#20130f"), 12 if near else 7, 6 if near else 4)
			if near:
				k.sq(eb * Transform3D(Basis(), Vector3(0, -0.0055, 0.0032)), Vector3(0.0088, 0.0092, 0.004), 1.0, Color("#6b4128"), 9, 5)
				k.sq(eb * Transform3D(Basis(), Vector3(-0.0045, 0.0075, 0.0052)), Vector3(0.0044, 0.0052, 0.0024), 1.0, Color.WHITE, 7, 4, 0.02)
				k.sq(eb * Transform3D(Basis(), Vector3(0.005, -0.0065, 0.0056)), Vector3(0.0021, 0.0024, 0.0014), 1.0, Color.WHITE, 5, 3, 0.02)
				for w in [[-0.016, 0.012, -0.004, 0.0205], [-0.004, 0.0205, 0.008, 0.0195], [0.008, 0.0195, 0.0195 if fe else 0.016, 0.0145 if fe else 0.0125]]:
					k.limb(eb, Vector3(w[0] * s, w[1] * eh / 0.0195, 0.003), Vector3(w[2] * s, w[3] * eh / 0.0195, 0.003), 0.0026 if fe else 0.0018, 0.0026 if fe else 0.0018, Color("#20130f"), 5)
		var y0 := 0.042 if fe else 0.036
		var th := 0.0030 if fe else 0.0056
		k.limb(hd, Vector3(0.024 * s, y0, R.z * 0.955), Vector3(0.046 * s, y0 + 0.006, R.z * 0.925), th, th, brow, 5)
		k.limb(hd, Vector3(0.046 * s, y0 + 0.006, R.z * 0.925), Vector3(0.068 * s, y0 + 0.001, R.z * 0.845), th, th * 0.5, brow, 5)
		k.tag = SKIN
		if near and (fe or not old):     # má ửng
			k.sq(hd * Transform3D(Basis(Vector3.UP, 0.62 * s) * Basis(Vector3.RIGHT, 0.12), Vector3(0.067 * s, -0.043, R.z * (0.775 if fe else 0.79))), Vector3(0.02, 0.0125, 0.0045), 1.0, skin.lerp(Color("#e8776a"), 0.6 if fe else 0.3), 10, 5)
	k.sq(hd * Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, -0.032, R.z * 0.975)), Vector3(0.0095, 0.0125, 0.0105) if fe else Vector3(0.0125, 0.018, 0.0145), 1.0, skin.darkened(0.03), 9, 5)
static func _hair(k: MeshKit, hd: Transform3D, o: Dictionary, R: Vector3, c: Color, q: int, fe: bool) -> void:
	var cut: String = o.get("cut", "dai" if fe else "ngan")
	var hat: bool = o.has("helmet") or o.get("non", false) or o.get("cap") is Color
	var thick := 0.012 if hat else (0.02 if cut != "dinh" else 0.007)
	var RR := R + Vector3.ONE * thick
	var c2 := c.lightened(0.07)
	if cut == "hoi":      # hói đỉnh, còn vành tóc quanh tai
		k.loft(hd, [[-0.05, R.x + 0.004, R.z + 0.004, -0.004], [0.0, R.x + 0.012, R.z + 0.012, -0.006], [0.045, R.x * 0.96 + 0.006, R.z * 0.96 + 0.006, -0.008]], c, q + 3, 1.25)
		return
	if q >= 10 and not hat:
		_hair_fine(k, hd, cut, R, c, q, fe)
		return
	var back := 2.25 if fe else (2.32 if cut != "dinh" else 2.1)
	var near := q >= 8
	k.cap(hd * Transform3D(Basis(), Vector3(0, 0.002, -0.006)), RR, func(a: float, side: float) -> float:
		var f := 0.86
		if not hat:
			var u := clampf(a * side / 0.95, -1.0, 1.0)      # -1..1 từ thái dương này sang thái dương kia
			var lock := absf(sin(u * 6.2)) * 0.055
			match cut:
				"ngan": f = lerpf(1.0, 1.24, 0.5 + 0.5 * u) - lock
				"remuc": f = 0.80 + 0.10 * absf(u) - lock * 0.5
				"bob": f = 1.27 - lock * 0.35
				"dai", "duoi", "bui": f = 0.60 + 0.52 * sqrt(absf(u - 0.12))
		f = lerpf(f, 1.5, smoothstep(0.78, 1.2, a))
		return lerpf(f, back, smoothstep(1.45, 2.3, a)), c, q + (26 if near else 10), 10 if near else 8)
	if not hat and cut == "remuc":      # mái chải phồng
		k.sq(hd * Transform3D(Basis(Vector3.RIGHT, 0.55) * Basis(Vector3.BACK, 0.12), Vector3(0.012, 0.112, 0.058)), Vector3(0.082, 0.036, 0.062), 0.95, c2, q + 6, 7)
	match cut:
		"dai", "bob":
			var lo := -0.31 if cut == "dai" else -0.135
			var w := 1.0 if cut == "dai" else 1.08
			var p: Array = [[lo, RR.x * 0.86 * w, RR.z * 0.62, -0.055 if cut == "dai" else -0.018], [lo * 0.6, RR.x * 1.02 * w, RR.z * 0.86, -0.03 if cut == "dai" else -0.012], [-0.05, RR.x * 1.02, RR.z * 0.99, -0.008], [0.03, RR.x * 0.98, RR.z * 0.97, -0.006]]
			var g := 1.12
			k.loft(hd, p, c, q + 5, g)
			k.loft(hd, p, c.darkened(0.3), q + 2, g, 0.9, true)
		"duoi":
			var z := -0.12 if not hat else -0.1
			var y := 0.06 if not hat else -0.06
			k.sq(hd * Transform3D(Basis(), Vector3(0, y, z - 0.012)), Vector3(0.026, 0.026, 0.018), 1.0, Color("#d9583f"), 7, 4)
			k.limb(hd, Vector3(0, y, z - 0.03), Vector3(0, y - 0.12, z - 0.075), 0.034, 0.042, c, q)
			k.limb(hd, Vector3(0, y - 0.12, z - 0.075), Vector3(0.01, y - 0.31, z - 0.05), 0.042, 0.012, c, q)
		"bui":
			k.sq(hd * Transform3D(Basis(), Vector3(0, 0.055 if not hat else -0.07, -0.135)), Vector3(0.054, 0.05, 0.046), 1.0, c2, q + 1, 5)
static func _whiskers(k: MeshKit, hd: Transform3D, c: Color, fe: bool) -> void:
	k.tag = HAIR
	for s: float in [-1.0, 1.0]:
		var pts: Array[Vector3] = []
		for u: float in [0.0, 0.4, 0.75, 1.0]: pts.append(Face.on(lerpf(0.001, 0.034, u) * s, -0.0585 - 0.0130 * u * u, fe) + Vector3(0, 0, 0.0012))
		Face.ribbon(k, hd, pts, 0.0050, 0.0030, c, 0.25)
	for i in 7:
		var x := (i - 3) * 0.0062
		var a := Face.on(x, -0.106, fe)
		var pts: Array[Vector3] = [a, a + Vector3(0, -0.018, 0.003), a + Vector3(-x * 0.35, -0.040 + absf(x) * 0.6, -0.002)]
		Face.ribbon(k, hd, pts, 0.0052, 0.0032, c, 0.15)
	k.tag = 0.0
static func _hair_fine(k: MeshKit, hd: Transform3D, cut: String, R: Vector3, c: Color, q: int, fe: bool) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = hash(cut) + int(fe)
	var base := c.darkened(0.12)
	var tone := func() -> Color: return c.lightened(g.randf() * 0.07).darkened(g.randf() * 0.10)
	var line := func(a: float) -> float:      # chân tóc: 0 trước trán
		var f := 0.0
		match cut:
			"ngan", "remuc": f = 0.95
			"dinh": f = 1.02
			"bob": f = 0.95
			_: f = 0.80 + 0.13 * smoothstep(0.0, 0.7, a)
		f = lerpf(f, 1.50 if not fe else 1.55, smoothstep(0.78, 1.16, a))
		return lerpf(f, 2.25 if fe else 2.22, smoothstep(1.62, 2.15, a))
	var RB := R + Vector3.ONE * (0.0065 if cut != "dinh" else 0.0050)
	k.cap(hd * Transform3D(Basis(), Vector3(0, 0.001, -0.003)), RB, func(a: float, _s: float) -> float: return line.call(a), base if cut != "dinh" else c, 44, 12)
	match cut:
		"dinh": return
		"khan": return
		"ngan", "remuc":
			var part := -0.62 if cut == "remuc" else 0.0      # rẽ ngôi lệch
			var N := 40
			for i in N:      # hai bên và gáy: lọn chải xuôi xuống
				var a := lerpf(0.98, TAU - 0.98, (i + g.randf_range(-0.2, 0.2)) / (N - 1.0))
				var aa := absf(wrapf(a, -PI, PI))
				var end: float = line.call(aa) + 0.02
				var f0 := lerpf(0.55, 0.9, float(i % 2))
				Face.lock(k, hd, R, [[a + 0.12 * sin(a), f0, 0.013], [a, lerpf(f0, end, 0.5), 0.0155], [a - 0.05 * sin(a), end, 0.0075]], 0.0165, 0.0050, tone.call())
			for i in 26:     # đỉnh đầu
				var a := TAU * i / 26.0 + g.randf_range(-0.1, 0.1)
				Face.lock(k, hd, R, [[PI, 0.30, 0.014], [a * 1.0, 0.18 + 0.05 * (i % 3), 0.0185], [a, 0.62, 0.0185], [a, 0.98 if absf(wrapf(a, -PI, PI)) > 0.9 else 0.70, 0.0120]], 0.0235, 0.0065, tone.call(), 0.3)
			if cut == "ngan":      # mái xõa lệch xuống trán
				for i in 15:
					var u := i / 14.0
					var a := lerpf(-0.98, 0.98, u)
					var tipf := 1.08 + 0.10 * sin(u * 9.0) + g.randf_range(-0.04, 0.05)
					Face.lock(k, hd, R, [[a * 0.8 - 0.25, 0.34, 0.017], [a * 0.92 - 0.14, 0.66, 0.0235], [a - 0.02, 0.92, 0.0180], [a + 0.15 + g.randf_range(-0.05, 0.05), tipf, 0.0070]], 0.0190, 0.0060, tone.call(), 0.06)
			else:                  # mái vuốt ngược sang bên
				for i in 17:
					var u := i / 16.0
					var a := lerpf(part, 1.05, u)
					Face.lock(k, hd, R, [[lerpf(part, a, 0.75), 0.93 - 0.05 * u, 0.0065], [lerpf(part, a, 0.9) + 0.10, 0.76, 0.0270 - 0.008 * u], [a + 0.42, 0.52, 0.0270 - 0.005 * u], [a + 0.95, 0.42, 0.0150]], 0.0205, 0.0068, tone.call(), 0.3)
				for i in 7:
					var a := lerpf(part, -1.08, i / 6.0)
					Face.lock(k, hd, R, [[lerpf(part, a, 0.8), 0.92, 0.0065], [a - 0.12, 0.78, 0.0165], [a - 0.40, 0.62, 0.0175], [a - 0.75, 0.62, 0.0130]], 0.0185, 0.0058, tone.call(), 0.3)
		"dai", "bob":
			var part := 0.16 if cut == "dai" else 0.0
			var len := 0.335 if cut == "dai" else 0.150
			var pin := func(a: float, f: float, out: float) -> Vector3: return skull(a, f, out, R)
			for i in 46:     # suối tóc phủ từ đường ngôi xuống
				var u := (i + 0.5) / 46.0
				var a := lerpf(0.62 if cut == "dai" else 0.72, TAU - (0.62 if cut == "dai" else 0.72), u) + g.randf_range(-0.03, 0.03)
				var aw := wrapf(a, -PI, PI)
				var side := signf(aw)
				var p0: Vector3 = pin.call(part + side * 0.25 if absf(aw) < 1.9 else PI, 0.10 if absf(aw) < 1.9 else 0.28, 0.0125)
				var p1: Vector3 = pin.call(aw, 0.72, 0.0190)
				var p2: Vector3 = pin.call(aw, 1.42, 0.0195)
				var e := -len * (1.0 + 0.05 * g.randf_range(-1, 1)) + (0.05 * smoothstep(1.3, 0.7, absf(aw)) if cut == "dai" else 0.0)
				var ox := sin(aw) * (R.x + (0.014 if cut == "dai" else 0.016))
				var oz := cos(aw) * (R.z + 0.008)
				var p3 := Vector3(ox * 1.03, lerpf(0.0, e, 0.45), oz * (1.0 if absf(aw) > 1.2 else 0.92) - (0.012 if cut == "dai" else 0.0))
				var p4 := Vector3(ox * (0.92 if cut == "dai" else 0.93), e, oz * (0.80 if cut == "dai" else 0.90) - (0.026 if cut == "dai" else 0.0))
				if absf(aw) < 1.35: p3.z = minf(p3.z, 0.060)
				if absf(aw) < 1.35: p4.z = minf(p4.z, 0.048)
				var pts: Array[Vector3] = [p0, p1, p2, p3, p4]
				Face.ribbon(k, hd, pts, 0.0200, 0.0062, tone.call(), 0.35 if cut == "dai" else 0.55)
			if cut == "dai":       # hai lọn ôm má từ đường ngôi
				for side: float in [-1.0, 1.0]:
					for i in 6:
						var a := part + side * (0.06 + i * 0.03)
						Face.lock(k, hd, R, [[a, 0.30, 0.013], [part + side * (0.30 + i * 0.06), 0.62, 0.0210], [side * (0.72 + i * 0.06), 0.92, 0.0195], [side * (1.12 + i * 0.05), 1.30, 0.0170]], 0.0180, 0.0056, tone.call(), 0.35)
			else:                  # mái ngang
				for i in 17:
					var a := lerpf(-0.86, 0.86, i / 16.0)
					Face.lock(k, hd, R, [[a * 0.5, 0.25, 0.015], [a * 0.9, 0.68, 0.0225], [a, 0.98, 0.0175], [a * 0.98, 1.19 + g.randf_range(-0.02, 0.02) + 0.05 * absf(a), 0.0100]], 0.0165, 0.0052, tone.call(), 0.45)
		_:      # duoi, bui: chải ngược ra sau, vài sợi tơ bên thái dương
			var knot := Vector3(0, 0.040, -0.128) if cut == "duoi" else Vector3(0, 0.030, -0.130)
			for i in 40:
				var a := lerpf(-2.5, 2.5, (i + 0.5) / 40.0)
				var f: float = line.call(absf(a)) - 0.02
				var s0 := skull(a, f, 0.0045, R)
				var s1 := skull(a * 1.08 + signf(a) * 0.12, lerpf(f, 0.75, 0.45) if absf(a) < 1.4 else lerpf(f, 1.5, 0.5), 0.0150, R)
				var s2 := skull(PI * 0.80 * signf(a) if absf(a) > 0.02 else 2.6, 0.70 if absf(a) < 1.4 else 1.45, 0.0145, R)
				var pts: Array[Vector3] = [s0, s1, s2, knot + Vector3(signf(a) * 0.010, 0, 0.004)]
				Face.ribbon(k, hd, pts, 0.0185, 0.0052, tone.call(), 0.45)
			for s: float in [-1.0, 1.0]:
				for i in 3: Face.lock(k, hd, R, [[s * (1.02 + i * 0.05), 0.95, 0.008], [s * (1.12 + i * 0.05), 1.25, 0.0125], [s * (1.13 + i * 0.05), 1.62 - i * 0.12, 0.0080]], 0.0060, 0.0028, tone.call(), 0.1)
			if cut == "duoi":
				k.tag = CLOTH
				k.sq(hd * Transform3D(Basis(Vector3.RIGHT, 0.5), knot + Vector3(0, 0, -0.012)), Vector3(0.024, 0.024, 0.013), 0.9, Color("#d9583f"), 14, 7)
				k.tag = HAIR
				for i in 15:
					var a := TAU * i / 15.0
					var o := Vector3(cos(a) * 0.026, 0, sin(a) * 0.020)
					var pts: Array[Vector3] = [knot + o * 0.4 + Vector3(0, 0, -0.018), knot + o + Vector3(0, -0.045, -0.052), knot + o * 1.25 + Vector3(0, -0.170, -0.045), knot + o * 0.5 + Vector3(0, -0.300 - 0.02 * (i % 3), -0.020)]
					Face.ribbon(k, hd, pts, 0.0210, 0.0100, tone.call(), 0.25)
			else:
				k.sq(hd * Transform3D(Basis(), knot + Vector3(0, 0, -0.022)), Vector3(0.036, 0.036, 0.024), 1.0, base, 12, 7)
				for i in 11:      # búi quấn xoắn
					var a := TAU * i / 11.0
					var pts: Array[Vector3] = []
					for j in 5:
						var b := a + j * 0.55
						var rr := 0.042 - 0.0075 * j
						pts.append(knot + Vector3(cos(b) * rr, sin(b) * rr, -0.012 - 0.008 * j))
					Sys.m_bun(k, hd, pts, knot, tone.call())
static func _bun(p: Vector3, knot: Vector3, hd: Transform3D) -> Vector3:
	return (hd.basis * (p - knot + Vector3(0, 0, 0.012))).normalized()
static func add(k: MeshKit, xf: Transform3D, o: Dictionary) -> void:
	var fe: bool = o.get("female", false)
	var q: int = o.get("q", 7)
	var skin: Color = o.get("skin", Color("#e3b896"))
	var shirt: Color = o.get("shirt", Color("#2c6fbb"))
	var pants: Color = o.get("pants", Color("#39404d"))
	var shoes: Color = o.get("shoes", Color("#2a2523"))
	var pose: String = o.get("pose", "stand")
	var wear: String = o.get("wear", "thun")
	var sleeve: Color = skin if o.get("short_sleeve", false) else shirt
	if wear == "vay": pants = shirt.darkened(0.1) if not pose in ["stand", "walk"] else skin.darkened(0.12)
	if fe and pose in ["stand", "walk"]: xf = xf * Transform3D(Basis().scaled(Vector3.ONE * 0.95), Vector3.ZERO)
	var hip := Vector3(0, 0.86, 0)
	var lean := 0.0
	var leg: Array = []            # [gối, cổ chân] cho chân trái, phải
	var arm: Array = []            # [khuỷu, bàn tay]
	match pose:
		"walk":
			var w := sin(TAU * float(o.get("step", 0.0)))
			hip.y = 0.84 + 0.02 * absf(cos(TAU * float(o.get("step", 0.0))))
			lean = 0.05
			for s: float in [-1.0, 1.0]:
				var f: float = w * s
				leg.append([Vector3(0.1 * s, 0.46, 0.05 + f * 0.2), Vector3(0.1 * s, 0.08 + maxf(0.0, -f) * 0.14, f * 0.36 - 0.03)])
				arm.append([Vector3(0.24 * s, 1.03, -0.03 - f * 0.12), Vector3(0.235 * s, 0.83, 0.07 - f * 0.24)])
		"stool":
			hip.y = 0.4
			for s: float in [-1.0, 1.0]:
				leg.append([Vector3(0.14 * s, 0.44, 0.4), Vector3(0.15 * s, 0.07, 0.42)])
				arm.append([Vector3(0.27 * s, 0.6, 0.1), Vector3(0.1 * s, 0.58, 0.34)])
		"ride":
			hip = Vector3(0, 0.93, -0.12)
			lean = 0.12
			for s: float in [-1.0, 1.0]:
				leg.append([Vector3(0.21 * s, 0.86, 0.32), Vector3(0.15 * s, 0.47, 0.22)])
				arm.append([Vector3(0.31 * s, 1.14, 0.2), Vector3(0.29 * s, 1.13, 0.56)])
		"back":
			hip = Vector3(0, 0.97, -0.6)
			lean = 0.06
			for s: float in [-1.0, 1.0]:
				leg.append([Vector3(0.24 * s, 0.88, -0.16), Vector3(0.23 * s, 0.5, -0.28)])
				arm.append([Vector3(0.29 * s, 1.2, -0.5), Vector3(0.2 * s, 1.06, -0.26)])
		_:
			for s: float in [-1.0, 1.0]:
				leg.append([Vector3(0.1 * s, 0.45, 0.02), Vector3(0.11 * s, 0.08, -0.01)])
				arm.append([Vector3(0.245 * s, 1.03, -0.035), Vector3(0.25 * s, 0.80, 0.05)])
	if o.get("older", false): lean += 0.09
	var up := Vector3(0, cos(lean), sin(lean))
	var bd := xf * Transform3D(Basis(Vector3.RIGHT, lean), hip)
	var tall: bool = pose in ["stand", "walk"]
	var low: String = o.get("low", "quan")
	var bare: bool = low == "short" or ((low == "chanvay" or wear == "vay") and tall)
	var fat := 0.012 if wear == "phao" else (0.005 if wear in ["khoac", "len"] else 0.0)
	var sw := 0.86 if fe else 1.0            # tay chân nữ thon hơn
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var shin: Color = skin.darkened(0.12) if bare else pants
		var wide := 0.02 if wear == "aodai" else 0.0
		k.tag = CLOTH
		k.limb(xf, hip + Vector3(0.082 * s, -0.02, 0), leg[i][0], 0.089 * (0.96 if fe else 1.0), 0.066 * sw + wide, pants, q)
		k.tag = SKIN if bare else CLOTH
		k.limb(xf, leg[i][0], leg[i][1] + (Vector3(0, 0.03, 0) if not bare else Vector3.ZERO), (0.058 if bare else 0.063) * sw + wide, (0.038 if bare else 0.05) * sw + wide * 1.6, shin, q)
		k.tag = 0.0
		k.sq(xf * Transform3D(Basis(), leg[i][1] + Vector3(0, -0.028, 0.055)), Vector3(0.05 * sw, 0.043, 0.12 * sw), 0.8, shoes, q, 4)
		k.sq(xf * Transform3D(Basis(), leg[i][1] + Vector3(0, -0.062, 0.055)), Vector3(0.053 * sw, 0.014, 0.125 * sw), 0.7, Color("#e8e4da") if shoes.v < 0.75 else Color("#8a8278"), q, 3)
		var sh := hip + up * 0.372 + Vector3((0.132 if fe else 0.162) * s, 0, 0)
		if not (o.get("wave", false) and i == 1):
			k.tag = CLOTH
			k.limb(xf, sh, arm[i][0], (0.054 if fe else 0.067) + fat, (0.040 if fe else 0.050) + fat, shirt, q)
			k.tag = CLOTH if sleeve == shirt else SKIN
			k.limb(xf, arm[i][0], arm[i][1], (0.040 if fe else 0.050) + (fat if sleeve == shirt else 0.0), (0.03 if fe else 0.036) + (fat if sleeve == shirt else 0.0), sleeve, q)
			k.tag = SKIN
			_hand(k, xf, arm[i][0], arm[i][1], s, 0.86 if fe else 1.0, skin, q)
	body(k, bd, o, tall)
	head(k, bd * Transform3D(Basis(Vector3.RIGHT, -lean * 0.8).scaled(Vector3.ONE * 1.13), Vector3(0, 0.672 if fe else 0.686, 0.02)), o)
	k.tag = 0.0
static func _hand(k: MeshKit, xf: Transform3D, elbow: Vector3, wrist: Vector3, s: float, w: float, skin: Color, q: int) -> void:
	var d := (wrist - elbow).normalized()
	var x := Vector3(1, 0, 0)
	var z := x.cross(d).normalized()
	x = d.cross(z)
	var b := xf * Transform3D(Basis(x, -d, -z), wrist + d * 0.018)
	if q < 10:
		k.sq(b, Vector3(0.026, 0.05, 0.036) * w, 1.0, skin, 6, 4)
		return
	palm(k, b, s, w, skin, 0.25)
static func palm(k: MeshKit, b: Transform3D, s: float, w: float, skin: Color, curl: float) -> void:
	k.tag = SKIN
	k.sq(b * Transform3D(Basis(), Vector3(0, 0.002, 0)), Vector3(0.0165, 0.040, 0.0345) * w, 0.85, skin, 14, 8)
	k.sq(b * Transform3D(Basis(), Vector3(0.001 * s, 0.034 * w, 0)), Vector3(0.0170, 0.030, 0.0240) * w, 1.0, skin, 12, 7)
	var warm := skin.lerp(Color("#d8705c"), 0.13)
	for i in 4:
		var z := (i - 1.5) * 0.0162 * w
		var l: float = [0.031, 0.034, 0.032, 0.026][3 - i] * w
		var p := Vector3(0.002 * s, -0.030 * w - 0.003 * w * [0.0, 1.0, 1.0, 0.4][i], z)
		var pts: Array[Vector3] = [p + Vector3(0, 0.012 * w, 0), p]
		var an := 0.10 + curl * 0.55
		for j in 3:
			p += Vector3(-s * sin(an), -cos(an), -z * 0.10 / (0.04 * w) * 0.1) * l * [1.0, 0.74, 0.60][j]
			pts.append(p)
			an += 0.22 + curl * 1.05
		k.tube(b, pts, [0.0092 * w, 0.0092 * w, 0.0086 * w, 0.0080 * w, 0.0066 * w], warm, 8, 2)
	var t: Array[Vector3] = [Vector3(-0.002 * s, 0.020, 0.018) * w, Vector3(-0.007 * s, 0.002, 0.036) * w, Vector3((-0.012 - 0.012 * curl) * s, -0.020, 0.044 - 0.010 * curl) * w, Vector3((-0.018 - 0.022 * curl) * s, -0.040 + 0.006 * curl, 0.043 - 0.022 * curl) * w]
	k.tube(b, t, [0.0125 * w, 0.0120 * w, 0.0098 * w, 0.0076 * w], warm, 9, 3)
static func shoe(k: MeshKit, xf: Transform3D, c: Color, w: float = 1.0) -> void:
	var sole := Color("#ece7dc") if c.v < 0.8 else Color("#b9a68c")
	k.tag = 0.0
	k.sq(xf * Transform3D(Basis(), Vector3(0, -0.060, 0.052)), Vector3(0.047 * w, 0.013, 0.130), 0.55, sole, 22, 5)
	k.sq(xf * Transform3D(Basis(), Vector3(0, -0.049, 0.052)), Vector3(0.0465 * w, 0.004, 0.129), 0.6, sole.darkened(0.25), 22, 3)
	k.tag = CLOTH
	k.sq(xf * Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, -0.028, 0.045)), Vector3(0.0425 * w, 0.036, 0.116), 0.82, c, 20, 9)
	k.sq(xf * Transform3D(Basis(), Vector3(0, -0.012, -0.012)), Vector3(0.041 * w, 0.040, 0.050), 0.85, c, 16, 8)
	k.tag = 0.0
	k.sq(xf * Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0, -0.041, 0.137)), Vector3(0.0385 * w, 0.021, 0.042), 0.9, sole, 16, 6)
	for i in 4: k.limb(xf, Vector3(-0.022 * w, 0.0085 - i * 0.0075, 0.040 + i * 0.019), Vector3(0.022 * w, 0.0085 - i * 0.0075, 0.046 + i * 0.019), 0.0036, 0.0036, Color("#f4f0e6") if c.v < 0.8 else Color("#7d766a"), 6)
static func bare_foot(k: MeshKit, xf: Transform3D, skin: Color, s: float, w: float = 1.0) -> void:
	k.tag = SKIN
	k.sq(xf * Transform3D(Basis(), Vector3(0, -0.026, -0.006)), Vector3(0.034 * w, 0.040, 0.042), 0.95, skin, 14, 8)
	k.sq(xf * Transform3D(Basis(Vector3.RIGHT, 0.17), Vector3(0, -0.040, 0.050)), Vector3(0.040 * w, 0.026, 0.085), 0.9, skin, 16, 8)
	for t in 5:
		var x: float = (-0.027 + t * 0.0142) * s * w
		var r: float = [0.0125, 0.0095, 0.0088, 0.0080, 0.0074][t]
		k.limb(xf, Vector3(x, -0.050, 0.105), Vector3(x, -0.053, 0.139 - t * t * 0.0021), r, r * 0.95, skin.lerp(Color("#d8705c"), 0.16), 8)
#== Face
class_name Face
extends RefCounted
const PROF_F := [[-0.139, 0.004, 0.004, 0.045], [-0.134, 0.030, 0.034, 0.042], [-0.116, 0.054, 0.061, 0.036], [-0.085, 0.077, 0.087, 0.023], [-0.045, 0.095, 0.108, 0.010], [0.000, 0.106, 0.120, 0.0], [0.045, 0.1015, 0.1148, 0.0], [0.090, 0.0805, 0.0910, 0.0], [0.122, 0.0475, 0.0536, 0.0], [0.137, 0.004, 0.004, 0.0]]
const PROF_M := [[-0.147, 0.004, 0.004, 0.040], [-0.142, 0.040, 0.036, 0.038], [-0.122, 0.069, 0.065, 0.031], [-0.085, 0.091, 0.094, 0.018], [-0.040, 0.106, 0.116, 0.006], [0.005, 0.113, 0.125, 0.0], [0.050, 0.1060, 0.1172, 0.0], [0.095, 0.0834, 0.0921, 0.0], [0.128, 0.0460, 0.0508, 0.0], [0.142, 0.004, 0.004, 0.0]]
static func _prof(P: Array, y: float) -> Vector3:
	var i := 0
	while i < P.size() - 2 and y > P[i + 1][0]: i += 1
	var a: Array = P[maxi(i - 1, 0)]
	var b: Array = P[i]
	var c: Array = P[i + 1]
	var d: Array = P[mini(i + 2, P.size() - 1)]
	var t: float = clampf((y - b[0]) / (c[0] - b[0]), 0.0, 1.0)
	var r := Vector3.ZERO
	for k in 3:
		if i == 0 or i == P.size() - 2:      # chỏm đầu, chỏm cằm: tròn như cung tròn
			var u := sqrt(1.0 - (1.0 - t) * (1.0 - t)) if i == 0 else 1.0 - sqrt(1.0 - (1.0 - t) * (1.0 - t))
			if i == P.size() - 2: u = 1.0 - sqrt(maxf(0.0, 1.0 - t * t))
			r[k] = lerpf(b[k + 1], c[k + 1], u if k < 2 else t)
		else:
			var h: float = c[0] - b[0]
			var m0: float = (c[k + 1] - a[k + 1]) / (c[0] - a[0]) * h
			var m1: float = (d[k + 1] - b[k + 1]) / (d[0] - b[0]) * h
			var t2 := t * t
			var t3 := t2 * t
			r[k] = b[k + 1] * (2.0 * t3 - 3.0 * t2 + 1.0) + m0 * (t3 - 2.0 * t2 + t) + c[k + 1] * (3.0 * t2 - 2.0 * t3) + m1 * (t3 - t2)
	return r
static func _g(d: float, s: float) -> float:
	return exp(-d * d / (s * s))
static func bump(x: float, y: float, fe: bool, old: bool, v: int, smile: bool) -> Vector4:
	var ax := absf(x)
	var nose: float = [1.0, 1.18, 0.86, 1.08][v] * (0.85 if fe else 1.12)
	var d := 0.0
	d -= 0.0075 * _g(ax - 0.044, 0.027) * _g(y + 0.002, 0.019)
	d += (0.0008 if fe else 0.0022) * _g(ax - 0.036, 0.030) * _g(y - 0.030, 0.012)
	d += 0.0050 * nose * _g(x, 0.0095) * smoothstep(0.026, -0.012, y) * smoothstep(-0.046, -0.034, y)
	d += 0.0125 * nose * _g(x, 0.0115) * _g(y + 0.0345, 0.0105)
	d += 0.0042 * nose * _g(ax - 0.0115, 0.0066) * _g(y + 0.0375, 0.0072)
	d -= 0.0018 * _g(ax - 0.0065, 0.0040) * _g(y + 0.0470, 0.0035)
	var ck: float = [1.0, 0.7, 1.35, 0.9][v]
	d += 0.0052 * ck * _g(ax - 0.055, 0.024) * _g(y + 0.040, 0.019)
	var mw := (0.0225 if fe else 0.0255) + (0.0055 if smile else 0.0)
	var curl := 0.0100 if smile else 0.0050
	var ym := -0.0725 + curl * (x / mw) * (x / mw)
	var w := maxf(0.0, 1.0 - (x / mw) * (x / mw))
	var dy := y - ym
	var full: float = (0.92 if fe else 0.66) * [1.0, 0.9, 1.15, 1.0][v] * (0.8 if old else 1.0)
	d += 0.0026 * sqrt(w) * full * _g(dy - 0.0038, 0.0036) + 0.0040 * sqrt(w) * full * _g(dy + 0.0060, 0.0050)
	d -= 0.0034 * smoothstep(0.0, 0.25, w) * _g(dy, 0.0017)
	d -= 0.0010 * _g(ax - mw - 0.001, 0.005) * _g(y - (-0.0725 + curl), 0.006)
	d -= 0.0009 * _g(x, 0.0035) * _g(y + 0.0580, 0.006)
	d -= 0.0040 * _g(x, 0.026) * _g(y + 0.0920, 0.0075)
	d += (0.0045 if fe else 0.0060) * _g(x, 0.021) * _g(y + 0.1150, 0.0130)
	var t := clampf((y + 0.074) / 0.034, 0.0, 1.0)
	var lx := lerpf(0.0385, 0.0190, t)
	var nl := _g(ax - lx, 0.0042) * smoothstep(-0.088, -0.070, y) * smoothstep(-0.030, -0.042, y)
	d -= nl * (0.0020 if old else (0.0007 if smile else 0.0002))
	var shade := nl * (0.30 if old else (0.08 if smile else 0.02))
	if old:
		for yy: float in [0.055, 0.066, 0.077]:
			var l := _g(y - yy - 0.003 * sin(x * 60.0 + yy * 90.0), 0.0022) * smoothstep(0.075, 0.045, ax)
			d -= 0.0007 * l
			shade += l * 0.17
		var bag := _g(ax - 0.044, 0.018) * _g(y + 0.0205, 0.0035)
		d -= 0.0016 * bag
		shade += bag * 0.20
	var lip := smoothstep(0.0, 0.12, w) * smoothstep(0.0100, 0.0082, dy / full + 0.0012 * _g(x, 0.004)) * smoothstep(-0.0135, -0.0112, dy / full)
	shade += lip * _g(dy, 0.0015) * 0.70 + 0.45 * _g(ax - 0.0065, 0.0036) * _g(y + 0.0455, 0.0026) + 0.10 * _g(ax - 0.044, 0.026) * _g(y - 0.014, 0.012)
	var blush := _g(ax - 0.058, 0.021) * _g(y + 0.038, 0.017) + 0.55 * _g(x, 0.012) * _g(y + 0.034, 0.010)
	return Vector4(d, lip, blush, clampf(shade, 0.0, 1.0))
static func on(x: float, y: float, fe: bool, old: bool = false, v: int = 0, smile: bool = false) -> Vector3:
	var r := _prof(PROF_F if fe else PROF_M, y)
	var s := clampf(x / maxf(r.x, 0.001), -0.98, 0.98)
	return Vector3(x, y, r.z + r.y * sqrt(1.0 - s * s) + bump(x, y, fe, old, v, smile).x)
static var _cache := {}
static func _table(fe: bool, old: bool, v: int, smile: bool) -> Array:
	var key := "%s%s%d%s" % [fe, old, v, smile]
	if _cache.has(key): return _cache[key]
	var P: Array = PROF_F if fe else PROF_M
	var y0: float = P[0][0]
	var y1: float = P[-1][0]
	var ys: Array[float] = []
	for j in 7: ys.append(lerpf(y0, -0.104, pow(j / 7.0, 1.6)))
	for j in 17: ys.append(lerpf(-0.104, -0.052, j / 17.0))
	for j in 14: ys.append(lerpf(-0.052, 0.030, j / 14.0))
	for j in 13: ys.append(lerpf(0.030, y1, 1.0 - pow(1.0 - j / 12.0, 1.5)))
	var an: Array[float] = []
	for i in 11: an.append(i * 0.029)
	for i in 10: an.append(0.319 + (i + 1) * 0.075)
	for i in 9: an.append(1.069 + (i + 1) * (PI - 1.069) / 9.0)
	var full: Array[float] = []
	for i in range(an.size() - 1, 0, -1): full.append(-an[i])
	full.append_array(an)
	var wd: float = [1.0, 0.965, 1.05, 1.0][v]
	var at := func(a: float, y: float) -> Array:
		var r := _prof(P, y)
		var jaw := 1.0 + (wd - 1.0) * smoothstep(0.03, -0.05, y)
		var p := Vector3(r.x * jaw * sin(a), y, r.z + r.y * cos(a))
		var m := Vector4.ZERO
		if absf(a) < 1.35:
			m = bump(p.x, y, fe, old, v, smile) * smoothstep(1.35, 1.0, absf(a))
			p += Vector3(sin(a) * 0.35, 0, cos(a) * 0.65 + 0.35).normalized() * m.x
		return [p, m]
	var pos := []
	var nor := []
	var msk := []
	for y in ys:
		for a in full:
			var q: Array = at.call(a, y)
			var e := 0.0012
			var ya := clampf(y - e, y0 + 1e-5, y1)
			var yb := clampf(y + e, y0, y1 - 1e-5)
			var dy: Vector3 = at.call(a, yb)[0] - at.call(a, ya)[0]
			var da: Vector3 = at.call(a + 0.012, y)[0] - at.call(a - 0.012, y)[0]
			var n := da.cross(dy)
			n = n.normalized() if n.length_squared() > 1e-16 else Vector3(0, signf(y), 0)
			if y <= y0 + 0.0005: n = Vector3(0, -1, 0.2).normalized()
			if y >= y1 - 0.0005: n = Vector3.UP
			pos.append(q[0]); nor.append(n); msk.append(q[1])
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var K: Array[Vector4] = []
	var c := full.size()
	for j in ys.size() - 1:
		for i in c - 1:
			var a := j * c + i
			for t in [a, a + c, a + 1, a + 1, a + c, a + c + 1]:
				V.append(pos[t]); N.append(nor[t]); K.append(msk[t])
	_cache[key] = [V, N, K]
	return _cache[key]
static func skin(k: MeshKit, hd: Transform3D, o: Dictionary) -> void:
	var fe: bool = o.get("female", false)
	var old: bool = o.get("older", false)
	var sk: Color = o.get("skin", Color("#e3b896"))
	var T := _table(fe, old, int(o.get("face", 0)) % 4, o.get("smile", false))
	k.v.append_array(hd * (T[0] as PackedVector3Array))
	k.n.append_array(Transform3D(hd.basis.orthonormalized(), Vector3.ZERO) * (T[1] as PackedVector3Array))
	var lip := Color("#d9666a").lerp(sk, 0.30) if fe and not old else sk.lerp(Color("#b8584e"), 0.42)
	var red := sk.lerp(Color("#e86f62"), 0.36 if fe else 0.20)
	var dk := sk.lerp(Color("#7a3a2c"), 0.55)
	var C := PackedColorArray()
	var U := PackedVector2Array()
	var K: Array = T[2]
	C.resize(K.size())
	U.resize(K.size())
	U.fill(Vector2(Figure.SKIN, 0.0))
	for i in K.size():
		var m: Vector4 = K[i]
		C[i] = sk if m == Vector4.ZERO else sk.lerp(red, clampf(m.z, 0.0, 1.0) * (0.4 if old else 1.0)).lerp(lip, m.y).lerp(dk, m.w)
	k.c.append_array(C)
	k.uv.append_array(U)
const EYE := Vector3(0.0290, 0.0232, 0.0170)
static func eye_xf(s: float, fe: bool, v: int = 0) -> Transform3D:
	var z := on(0.043, -0.002, fe, false, v).z
	return Transform3D(Basis(Vector3.UP, 0.34 * s), Vector3(0.0455 * s, -0.003, z - 0.0082))
static func _dome(x: float, y: float, g: float) -> Vector3:
	var u := 1.0 - (x / EYE.x) * (x / EYE.x) - (y / EYE.y) * (y / EYE.y)
	return Vector3(x, y, EYE.z * sqrt(maxf(u, 0.0)) + g)
static func eye(k: MeshKit, xf: Transform3D, iris: Color = Color("#5a3219")) -> void:
	k.tag = 0.0
	k.sq(xf, EYE, 1.0, Color("#f3ece4"), 20, 12)
	var disc := func(cx: float, cy: float, r: float, g: float, cols: Array, glow: float) -> void:
		var N := 18
		for j in cols.size():
			var r0: float = cols[j][0] * r
			var r1: float = (cols[j + 1][0] if j + 1 < cols.size() else 1.0) * r
			for i in N:
				var q := []
				for w in [[r0, i], [r1, i], [r1, i + 1], [r0, i + 1]]:
					var a: float = TAU * w[1] / N
					var p := _dome(cx + cos(a) * w[0], cy + sin(a) * w[0], g)
					q.append(xf * p)
				var n := (xf.basis * Vector3(cx * 12.0, cy * 12.0, 1.0)).normalized()
				var lo := sin(TAU * (i + 0.5) / N)
				var c: Color = cols[j][1]
				if cols[j].size() > 2: c = c.lerp(cols[j][2], smoothstep(0.2, -0.9, lo))
				k._smooth(q[0], q[1], q[2], n, n, n, c, glow)
				k._smooth(q[0], q[2], q[3], n, n, n, c, glow)
	disc.call(0.0, 0.0004, 0.0172, 0.0005, [[0.0, Color("#0d0706")], [0.46, iris.darkened(0.25), iris.lightened(0.28)], [0.72, iris.darkened(0.45), iris], [0.90, Color("#1c0f0a")]], 0.0)
	disc.call(-0.0052, 0.0072, 0.0050, 0.0011, [[0.0, Color.WHITE]], 0.9)
	disc.call(0.0062, -0.0070, 0.0023, 0.0011, [[0.0, Color("#f6e6d8")]], 0.5)
static func lid(k: MeshKit, xf: Transform3D, s: float, sk: Color, fe: bool, open: float) -> void:
	var N := 16
	var E := EYE * 1.075
	var rim := func(u: float) -> float:       # u -1..1 từ khóe trong ra khóe ngoài
		var c := pow(maxf(0.0, 1.0 - u * u), 0.55)
		return lerpf(-0.0095 * c, 0.0142 * c + 0.0012 * u, open) - 0.0008
	var pt := func(u: float, y: float, g: float) -> Vector3:
		var x := u * E.x * 0.965 * s
		var h := 1.0 - (x / E.x) * (x / E.x) - (y / E.y) * (y / E.y)
		return xf * Vector3(x, y, E.z * sqrt(maxf(h, 0.0)) + g)
	k.tag = Figure.SKIN
	var top := sk.darkened(0.06).lerp(Color("#c98a78"), 0.18)
	var M := 5
	for i in N:
		var ua := lerpf(-1.0, 1.0, float(i) / N)
		var ub := lerpf(-1.0, 1.0, float(i + 1) / N)
		var ta := E.y * sqrt(maxf(0.0, 1.0 - ua * ua * 0.931)) * 0.999
		var tb := E.y * sqrt(maxf(0.0, 1.0 - ub * ub * 0.931)) * 0.999
		for j in M:
			var q := []
			for w in [[ua, ta, j], [ub, tb, j], [ub, tb, j + 1], [ua, ta, j + 1]]:
				var y := lerpf(rim.call(w[0]), w[1], float(w[2]) / M)
				var p: Vector3 = pt.call(w[0], y, 0.0)
				var l := xf.affine_inverse() * p
				q.append([p, (xf.basis * Vector3(l.x / (E.x * E.x), l.y / (E.y * E.y), l.z / (E.z * E.z))).normalized()])
			var c := top if j < 3 else sk
			k._smooth(q[0][0], q[1][0], q[2][0], q[0][1], q[1][1], q[2][1], c, 0.0)
			k._smooth(q[0][0], q[2][0], q[3][0], q[0][1], q[2][1], q[3][1], c, 0.0)
	k.tag = 0.0
	var ink := Color("#1a0f0c")
	for i in N:
		var ua := lerpf(-1.0, 1.0, float(i) / N)
		var ub := lerpf(-1.0, 1.0, float(i + 1) / N)
		var th := func(u: float) -> float: return (0.0023 if fe else 0.0015) * (0.35 + 0.65 * smoothstep(-1.0, 0.1, u))
		k.limb(Transform3D(), pt.call(ua, rim.call(ua), 0.0006), pt.call(ub, rim.call(ub), 0.0006), th.call(ua), th.call(ub), ink, 5)
	if fe:      # đuôi mi vểnh
		var a: Vector3 = pt.call(0.93, rim.call(0.93), 0.0008)
		k.limb(Transform3D(), a, a + xf.basis * Vector3(0.0052 * s, 0.0030 if open > 0.5 else -0.0010, -0.0010), 0.0016, 0.0005, ink, 5)
	if open > 0.5:     # nếp mí
		for i in range(2, N - 1):
			var ua := lerpf(-1.0, 1.0, float(i) / N)
			var ub := lerpf(-1.0, 1.0, float(i + 1) / N)
			var up := 0.0036
			k.limb(Transform3D(), pt.call(ua, rim.call(ua) + up * (1.0 - ua * ua), 0.0002), pt.call(ub, rim.call(ub) + up * (1.0 - ub * ub), 0.0002), 0.0006, 0.0006, sk.lerp(Color("#7a4030"), 0.55), 4)
static func brow(k: MeshKit, hd: Transform3D, s: float, c: Color, fe: bool, old: bool, v: int) -> void:
	k.tag = Figure.HAIR
	var y0: float = (0.0345 if fe else 0.0315) + [0.0, 0.002, -0.001, 0.001][v]
	var th: float = (0.0021 if fe else 0.0036) * [1.0, 1.2, 0.9, 1.1][v]
	var prev := Vector3.ZERO
	var pr := 0.0
	for i in 8:
		var u := i / 7.0
		var x := lerpf(0.0185, 0.0670, u)
		var y := y0 + 0.0050 * sin(minf(u * 1.2, 1.0) * PI * 0.60) - 0.0085 * smoothstep(0.55, 1.0, u) + 0.0010
		var p := on(x * s, y, fe, old, v) + Vector3(0, 0, 0.0004)
		var r := th * (0.75 + 0.45 * sin(u * PI)) * (1.0 - 0.75 * smoothstep(0.55, 1.0, u))
		if i > 0: k.limb(hd, prev, p, pr, r, c, 6)
		prev = p
		pr = r
static func ear(k: MeshKit, hd: Transform3D, s: float, sk: Color, fe: bool) -> void:
	k.tag = Figure.SKIN
	var x := 0.1055 if fe else 0.112
	var b := hd * Transform3D(Basis(Vector3.UP, 0.42 * s), Vector3((x + 0.003) * s, -0.014, -0.006))
	k.sq(b, Vector3(0.0085, 0.028, 0.0180), 1.0, sk.lerp(Color("#c87058"), 0.22), 8, 7)
	var prev := Vector3.ZERO
	for i in 11:
		var a := lerpf(-1.35, 2.75, i / 10.0)
		var p := Vector3(0.0070 * s, sin(a) * 0.0265 - 0.0015, -cos(a) * 0.0165 + 0.001)
		if i > 0: k.limb(b, prev, p, 0.0040, 0.0040, sk.lerp(Color("#d8806a"), 0.14), 6)
		prev = p
	k.sq(b * Transform3D(Basis(), Vector3(0.0045 * s, -0.0270, 0.0045)), Vector3(0.0050, 0.0070, 0.0060), 1.0, sk.lerp(Color("#d8806a"), 0.14), 7, 5)
static func lock(k: MeshKit, hd: Transform3D, R: Vector3, path: Array, w: float, th: float, col: Color, tip: float = 0.12) -> void:
	var pts: Array[Vector3] = []
	for q in path: pts.append(Figure.skull(q[0], q[1], q[2], R))
	ribbon(k, hd, pts, w, th, col, tip, true)
static func ribbon(k: MeshKit, hd: Transform3D, pts: Array[Vector3], w: float, th: float, col: Color, tip: float, round_c: bool = false) -> void:
	var S := (pts.size() - 1) * 3
	var line: Array[Vector3] = []
	for i in S + 1:
		var f := float(i) / 3.0
		var a := mini(int(f), pts.size() - 2)
		var p0 := pts[maxi(a - 1, 0)]
		var p3 := pts[mini(a + 2, pts.size() - 1)]
		line.append(pts[a].cubic_interpolate(pts[a + 1], p0, p3, f - a))
	var rows := []
	for i in S + 1:
		var u := float(i) / S
		var d := (line[mini(i + 1, S)] - line[maxi(i - 1, 0)]).normalized()
		var out := line[i].normalized() if round_c else Vector3(line[i].x, 0.0, line[i].z).normalized()
		var side := d.cross(out).normalized()
		out = side.cross(d).normalized()
		var ww := w * (0.55 + 0.45 * smoothstep(0.0, 0.25, u)) * lerpf(1.0, tip, smoothstep(0.45, 1.0, u))
		var tt := th * lerpf(1.0, tip, smoothstep(0.55, 1.0, u))
		var r := []
		for q in [[-1.0, -0.35, -0.9, 0.35], [-0.55, 0.65, -0.45, 0.9], [0.0, 1.0, 0.0, 1.0], [0.55, 0.65, 0.45, 0.9], [1.0, -0.35, 0.9, 0.35]]:
			r.append([line[i] + side * ww * q[0] + out * tt * q[1], (side * q[2] + out * q[3]).normalized()])
		rows.append(r)
	var nb := hd.basis.orthonormalized()
	for i in S:
		var c := col.lightened(0.05 * sin(PI * float(i) / S))
		for j in 4:
			var a: Array = rows[i][j]
			var b: Array = rows[i][j + 1]
			var cc: Array = rows[i + 1][j + 1]
			var e: Array = rows[i + 1][j]
			k._smooth(hd * a[0], hd * b[0], hd * cc[0], nb * a[1], nb * b[1], nb * cc[1], c, 0.0)
			k._smooth(hd * a[0], hd * cc[0], hd * e[0], nb * a[1], nb * cc[1], nb * e[1], c, 0.0)
		if tip > 0.2:      # mặt trong, thấy được từ phía bên kia
			var a: Array = rows[i][4]
			var b: Array = rows[i][0]
			var cc: Array = rows[i + 1][0]
			var e: Array = rows[i + 1][4]
			var ni: Vector3 = -(nb * rows[i][2][1])
			k._smooth(hd * a[0], hd * b[0], hd * cc[0], ni, ni, ni, col.darkened(0.25), 0.0)
			k._smooth(hd * a[0], hd * cc[0], hd * e[0], ni, ni, ni, col.darkened(0.25), 0.0)
#== Food
class_name Food
extends RefCounted
static var _cache := {}
static func mesh(kind: String) -> ArrayMesh:
	if not _cache.has(kind):
		var k := MeshKit.new()
		put(k, kind, Transform3D())
		_cache[kind] = k.to_mesh()
	return _cache[kind]
static func put(k: MeshKit, kind: String, xf: Transform3D) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = hash(kind)
	match kind:
		"pho": _pho(k, xf, g, true)
		"mi": _pho(k, xf, g, false)
		"com": _rice(k, xf, g, 0.066)
		"canh": _soup(k, xf, g)
		"thit": _plate(k, xf, 0.115); _chunks(k, xf, g, 0.075, 13, Vector3(0.022, 0.014, 0.017), [Color("#a4521f"), Color("#8a3d18"), Color("#c47a3a")], 0.018)
		"dau": _plate(k, xf, 0.115); _tofu(k, xf, g)
		"rau": _plate(k, xf, 0.115); _greens(k, xf, g, 0.082, 46, 0.020)
		"rau_song": _basket(k, xf, 0.105); _greens(k, xf * Transform3D(Basis(), Vector3(0, 0.030, 0)), g, 0.080, 40, 0.022)
		"trung": _plate(k, xf, 0.105); _egg(k, xf, g)
		"mam": _dip(k, xf, g, Color("#7a3212"))
		"muoi": _dip(k, xf, g, Color("#d9cfc0"))
		"chanh": _limes(k, xf, g)
		"banh_mi": _bread(k, xf)
		"noi_lau": _hotpot(k, xf, g)
		"noi_oc": _hotpot(k, xf, g)
		"thit_de": _plate(k, xf, 0.135); _slices(k, xf, g)
		"bun": _plate(k, xf, 0.125); _noodles(k, xf * Transform3D(Basis(), Vector3(0, 0.018, 0)), g, 0.080, 60, Color("#f7f2e8"), 0.022)
		"lac": _plate(k, xf, 0.075); _chunks(k, xf, g, 0.050, 40, Vector3(0.0075, 0.0055, 0.0055), [Color("#b9743c"), Color("#c98a4c"), Color("#a45f30")], 0.010)
		"tra": _tea(k, xf)
		"bia": _beer(k, xf, g)
		"dua": _sticks(k, xf, g)
		"tuong": _bottle(k, xf, 0.028, 0.17, Color("#b3271c"), Color("#2f7a3a"), Color("#f3e6c0"))
		"giam": _bottle(k, xf, 0.030, 0.19, Color("#e6dcae"), Color("#c4342c"), Color("#c9d8a0"))
		"chai_bia": _bottle(k, xf, 0.030, 0.235, Color("#6b3a14"), Color("#d8b23a"), Color("#f0e2b8"))
		"giay": _tissue(k, xf)
		"tang": _spoons(k, xf, g)
		"bat": _bowl(k, xf, 0.066)
		"banh_chung": _banh(k, xf)
		"banh_tet": _tet(k, xf)
		"lo_keo": _jar(k, xf, g)
		"giuong": pass
static func _l(k: MeshKit, xf: Transform3D, pr: Array, c: Color, seg: int = 26, inside: bool = false) -> void:
	var a := []
	for p in pr: a.append([p[0], p[1], p[1], 0.0])
	k.khuon = true
	k.loft(xf, a, c, seg, 0.0, 1.0, inside)
	k.khuon = false
static func _bowl(k: MeshKit, xf: Transform3D, r: float, c: Color = Color("#f6f1e6"), line: Color = Color("#3f6f9e")) -> void:
	var h := r * 0.86
	_l(k, xf, [[0.0, r * 0.46], [h * 0.12, r * 0.46], [h * 0.13, r * 0.52], [h * 0.40, r * 0.80], [h * 0.72, r * 0.94], [h * 0.97, r], [h, r * 0.985], [h * 0.97, r * 0.955], [h * 0.70, r * 0.895], [h * 0.38, r * 0.74], [h * 0.22, r * 0.40], [h * 0.20, 0.001]], c, 30)
	_l(k, xf, [[h * 0.80, r * 0.972], [h * 0.90, r * 0.998]], line, 30)
	for i in 10:      # hoa văn men lam
		var a := TAU * i / 10.0
		k.sq(xf * Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.42), Vector3(sin(a), 0, cos(a)) * r * 0.885 + Vector3.UP * h * 0.56), Vector3(r * 0.10, r * 0.085, r * 0.012), 1.0, line, 7, 4)
static func _plate(k: MeshKit, xf: Transform3D, r: float, c: Color = Color("#f4efe4")) -> void:
	_l(k, xf, [[0.0, r * 0.60], [0.004, r * 0.62], [0.016, r * 0.97], [0.0185, r], [0.0195, r * 0.99], [0.0175, r * 0.95], [0.0085, r * 0.62], [0.0075, 0.001]], c, 32)
	_l(k, xf, [[0.0172, r * 0.925], [0.0190, r * 0.965]], Color("#4d7fa8"), 32)
static func _basket(k: MeshKit, xf: Transform3D, r: float) -> void:
	_l(k, xf, [[0.0, r * 0.62], [0.050, r * 0.97], [0.056, r], [0.058, r * 0.95], [0.052, r * 0.90], [0.010, r * 0.58], [0.010, 0.001]], Color("#d9574a"), 26)
	for i in 22:
		var a := TAU * i / 22.0
		k.limb(xf, Vector3(cos(a) * r * 0.65, 0.004, sin(a) * r * 0.65), Vector3(cos(a) * r * 0.99, 0.052, sin(a) * r * 0.99), 0.0022, 0.0022, Color("#f08a78"), 5)
static func _bottle(k: MeshKit, xf: Transform3D, r: float, h: float, c: Color, cap: Color, label: Color) -> void:
	_l(k, xf, [[0.0, r * 0.88], [h * 0.03, r], [h * 0.56, r], [h * 0.66, r * 0.90], [h * 0.76, r * 0.44], [h * 0.90, r * 0.37], [h * 0.91, r * 0.44], [h * 0.93, r * 0.44], [h * 0.93, 0.001]], c, 22)
	_l(k, xf, [[h * 0.915, r * 0.46], [h * 0.99, r * 0.46], [h, r * 0.40], [h, 0.001]], cap, 18)
	_l(k, xf, [[h * 0.16, r * 1.015], [h * 0.47, r * 1.015]], label, 22)
	_l(k, xf, [[h * 0.27, r * 1.022], [h * 0.38, r * 1.022]], cap, 22)
static func _leaf(k: MeshKit, xf: Transform3D, p: Vector3, d: Vector3, w: float, c: Color) -> void:
	var L := d.length()
	var f := d / maxf(L, 1e-5)
	var s := f.cross(Vector3.UP)
	s = s.normalized() if s.length() > 0.05 else Vector3.RIGHT
	var u := s.cross(f)
	if u.y < 0.0: u = -u
	var a := p
	var m := p + d * 0.5 + u * L * 0.10
	var b := p + d
	var l := m + s * w + u * w * 0.35
	var r := m - s * w + u * w * 0.35
	var n := (xf.basis * u).normalized()
	for t in [[a, l, m], [m, l, b], [a, m, r], [m, b, r]]:
		k._smooth(xf * t[0], xf * t[1], xf * t[2], n, n, n, c, 0.0)
		k._smooth(xf * t[0] - n * 0.0004, xf * t[1] - n * 0.0004, xf * t[2] - n * 0.0004, -n, -n, -n, c.darkened(0.15), 0.0)
static func _greens(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator, r: float, n: int, h: float) -> void:
	for i in n:
		var a := g.randf() * TAU
		var q := sqrt(g.randf())
		var p := Vector3(cos(a) * r * q, 0.012 + h * (1.0 - q * q) * g.randf_range(0.5, 1.6), sin(a) * r * q)
		var b := g.randf() * TAU
		var d := Vector3(cos(b), g.randf_range(-0.15, 0.55), sin(b)).normalized() * g.randf_range(0.022, 0.046)
		var c := Color("#3f7f2f").lerp(Color("#8fbf4a"), g.randf())
		_leaf(k, xf, p, d, g.randf_range(0.007, 0.012), c)
		if i % 3 == 0: k.limb(xf, p, p - d * 0.9 + Vector3(0, -0.006, 0), 0.0016, 0.0012, Color("#b9d07a"), 5)
static func _noodles(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator, r: float, n: int, c: Color, h: float) -> void:
	for i in n:      # sợi cong nằm chồng lên nhau
		var a := g.randf() * TAU
		var q := sqrt(g.randf()) * 0.72
		var o := Vector3(cos(a) * q * r, 0, sin(a) * q * r)
		var b := g.randf() * TAU
		var d := Vector3(cos(b), 0, sin(b))
		var s := Vector3(-d.z, 0, d.x) * g.randf_range(-0.45, 0.45)
		var L := r * g.randf_range(0.45, 0.8)
		var pts: Array[Vector3] = []
		for j in 4:
			var t := (j / 3.0 - 0.5) * 2.0
			var p := o + d * L * t + s * L * (1.0 - t * t)
			var e := Vector2(p.x, p.z).length() / r
			if e > 0.98: p *= Vector3(0.98 / e, 1, 0.98 / e)
			pts.append(Vector3(p.x, h * (1.0 - minf(e, 1.0) * minf(e, 1.0) * 0.9) * g.randf_range(0.65, 1.1) - (0.006 if j in [0, 3] else 0.0), p.z))
		k.tube(xf, pts, [0.0021, 0.0023, 0.0023, 0.0021], c.darkened(g.randf() * 0.08), 5, 3)
static func _pho(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator, bo: bool) -> void:
	var r := 0.122
	_bowl(k, xf, r)
	var top := xf * Transform3D(Basis(), Vector3(0, r * 0.86 * 0.76, 0))
	_l(k, top, [[0.0, r * 0.905], [0.0008, r * 0.5], [0.001, 0.001]], Color("#b9762e") if bo else Color("#c9852f"), 30)
	for i in 14:     # váng mỡ
		var a := g.randf() * TAU
		var q := sqrt(g.randf()) * r * 0.80
		k.sq(top * Transform3D(Basis(), Vector3(cos(a) * q, 0.0012, sin(a) * q)), Vector3(1, 0.12, 1) * g.randf_range(0.003, 0.008), 1.0, Color("#e2a64c"), 9, 3)
	_noodles(k, top * Transform3D(Basis(), Vector3(-0.01, -0.004, 0.008)), g, r * 0.76, 46, Color("#f6efdf") if bo else Color("#f0cf6a"), 0.020)
	if bo:
		for i in 8:      # thịt bò chín tái xếp nửa bát
			var a := -0.9 + i * 0.30
			var b := Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.22) * Basis(Vector3.UP, g.randf_range(-0.3, 0.3))
			var c := Color("#8f4f3a").lerp(Color("#c98670"), g.randf())
			var p := Vector3(cos(a) * r * 0.48, 0.021 + 0.003 * (i % 3), sin(a) * r * 0.48)
			k.sq(top * Transform3D(b, p), Vector3(0.030, 0.0026, 0.019), 0.75, c, 14, 5)
			k.sq(top * Transform3D(b, p + b * Vector3(0.0, 0.0024, 0.014)), Vector3(0.027, 0.0016, 0.0035), 0.8, Color("#f0dcc4"), 10, 4)
	else:
		_egg(k, top * Transform3D(Basis(), Vector3(0.035, 0.012, 0.0)), g)
	for i in 34:     # hành hoa
		var a := g.randf() * TAU
		var q := sqrt(g.randf()) * r * 0.66
		var p := Vector3(cos(a) * q - 0.012, 0.022 * (1.0 - q / r * 0.8) + 0.004, sin(a) * q)
		var d := Vector3(g.randf_range(-1, 1), 0.25, g.randf_range(-1, 1)).normalized() * 0.0030
		k.limb(top, p - d, p + d, 0.0030, 0.0030, Color("#4f9a34").lerp(Color("#d5e8a0"), g.randf() * 0.7), 6)
	_greens(k, top * Transform3D(Basis(), Vector3(-0.035, 0.008, -0.012)), g, 0.028, 11, 0.010)
	for i in 5:
		var a := g.randf() * TAU
		k.sq(top * Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.4), Vector3(cos(a) * 0.035, 0.024, sin(a) * 0.035)), Vector3(0.0045, 0.0012, 0.0045), 1.0, Color("#d42a1c"), 9, 3)
static func _rice(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator, r: float) -> void:
	_bowl(k, xf, r)
	k.sq(xf * Transform3D(Basis(), Vector3(0, r * 0.62, 0)), Vector3(r * 0.93, r * 0.50, r * 0.93), 1.0, Color("#f4efe2"), 22, 10)
	for i in 150:
		var a := g.randf() * TAU
		var e := acos(1.0 - g.randf() * 0.72)
		var n := Vector3(sin(e) * cos(a), cos(e), sin(e) * sin(a))
		var p := Vector3(n.x * r * 0.93, r * 0.62 + n.y * r * 0.50, n.z * r * 0.93)
		var d := n.cross(Vector3(g.randf_range(-1, 1), g.randf_range(-1, 1), g.randf_range(-1, 1))).normalized() * 0.0030
		k.limb(xf, p - d, p + d, 0.0014, 0.0014, Color("#fffaf0"), 4)
static func _soup(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	_bowl(k, xf, 0.105)
	var top := xf * Transform3D(Basis(), Vector3(0, 0.068, 0))
	_l(k, top, [[0.0, 0.0955], [0.0008, 0.05], [0.001, 0.001]], Color("#a9a24a"), 28)
	_greens(k, top * Transform3D(Basis(), Vector3(0, -0.010, 0)), g, 0.078, 26, 0.006)
	for i in 5:
		var a := i * 1.26
		k.sq(top * Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 0.045, 0.001, sin(a) * 0.045)), Vector3(0.018, 0.006, 0.011), 0.9, Color("#d8452c"), 10, 5)
static func _chunks(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator, r: float, n: int, s: Vector3, cols: Array, h: float) -> void:
	for i in n:
		var a := i * 2.4
		var q := sqrt((i + 0.5) / n)
		var p := Vector3(cos(a) * r * q, 0.012 + s.y * 0.6 + h * (1.0 - q) * 1.5, sin(a) * r * q)
		k.sq(xf * Transform3D(Basis.from_euler(Vector3(g.randf_range(-0.5, 0.5), g.randf() * TAU, g.randf_range(-0.5, 0.5))), p), s * g.randf_range(0.85, 1.15), 0.7, cols[g.randi() % cols.size()], 10, 6)
static func _tofu(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	for i in 9:
		var p := Vector3((i % 3 - 1) * 0.043, 0.026 + 0.004 * g.randf(), (i / 3 - 1) * 0.040)
		k.sq(xf * Transform3D(Basis(Vector3.UP, g.randf_range(-0.25, 0.25)), p), Vector3(0.019, 0.014, 0.017), 0.35, Color("#e2a94a").lerp(Color("#d18a34"), g.randf()), 14, 6)
	k.sq(xf * Transform3D(Basis(), Vector3(0, 0.034, 0)), Vector3(0.062, 0.010, 0.056), 0.9, Color("#c23a20"), 20, 6)
	for i in 24:
		var a := g.randf() * TAU
		var q := sqrt(g.randf()) * 0.055
		k.sq(xf * Transform3D(Basis(), Vector3(cos(a) * q, 0.043 - q * 0.08, sin(a) * q)), Vector3(0.0032, 0.0018, 0.0032), 1.0, Color("#5fa83c"), 6, 3)
static func _egg(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	for i in 7:
		var a := i * 0.9
		k.sq(xf * Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 0.022, 0.0135, sin(a) * 0.022)), Vector3(0.034, 0.0050, 0.026) * g.randf_range(0.9, 1.1), 1.0, Color("#fbf5e8"), 16, 5)
	k.sq(xf * Transform3D(Basis(), Vector3(0, 0.0185, 0)), Vector3(0.021, 0.0125, 0.021), 1.0, Color("#f2a41c"), 18, 8)
static func _dip(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator, c: Color) -> void:
	_bowl(k, xf, 0.038)
	var top := xf * Transform3D(Basis(), Vector3(0, 0.024, 0))
	_l(k, top, [[0.0, 0.034], [0.0008, 0.015], [0.001, 0.001]], c, 20)
	for i in 9:
		var a := g.randf() * TAU
		var q := sqrt(g.randf()) * 0.026
		k.sq(top * Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * q, 0.0015, sin(a) * q)), Vector3(0.0040, 0.0011, 0.0028), 1.0, Color("#d42a1c") if i % 3 else Color("#f4ead0"), 7, 3)
static func _limes(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	_plate(k, xf, 0.060)
	for i in 5:
		var a := i * TAU / 5.0
		var p := Vector3(cos(a) * 0.026, 0.020, sin(a) * 0.026)
		var b := Basis(Vector3.UP, g.randf() * TAU) * Basis(Vector3.RIGHT, 0.5)
		k.sq(xf * Transform3D(b, p), Vector3(0.0145, 0.0110, 0.0145), 1.0, Color("#4f8f2c"), 14, 7)
		k.sq(xf * Transform3D(b, p + b * Vector3(0, 0.0065, 0)), Vector3(0.0118, 0.0052, 0.0118), 1.0, Color("#d5e59a"), 14, 5)
	for i in 4:
		var a := 0.5 + i * 1.5
		k.limb(xf, Vector3(cos(a) * 0.012, 0.020, sin(a) * 0.012), Vector3(cos(a) * 0.012 + 0.020, 0.024, sin(a) * 0.012 + 0.010), 0.0042, 0.0014, Color("#d42a1c") if i % 2 else Color("#3f8a2c"), 7)
static func _bread(k: MeshKit, xf: Transform3D) -> void:
	_plate(k, xf, 0.125)
	for i in 9:
		var u := (i - 4) / 4.0
		k.sq(xf * Transform3D(Basis(), Vector3(u * 0.080, 0.032, 0)), Vector3(0.020, 0.026 * (1.0 - 0.45 * u * u), 0.030 * (1.0 - 0.45 * u * u)), 1.0, Color("#d9953f").lerp(Color("#edbb6c"), 0.5 * float(i % 2)), 16, 8)
	for i in 6: k.sq(xf * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3((i - 2.5) * 0.026, 0.040, 0.020)), Vector3(0.015, 0.006, 0.016), 0.8, [Color("#5a9a34"), Color("#b5553a"), Color("#e8c98a")][i % 3], 10, 5)
static func _slices(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	for ring in 2:
		var n := 13 if ring == 0 else 7
		for i in n:
			var a := TAU * i / n
			var r := 0.082 if ring == 0 else 0.040
			var b := Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.34)
			var p := Vector3(cos(a) * r, 0.022 + ring * 0.010, sin(a) * r)
			k.sq(xf * Transform3D(b, p), Vector3(0.027, 0.0030, 0.020), 0.75, Color("#a83c34").lerp(Color("#c96a5a"), g.randf()), 14, 5)
			k.sq(xf * Transform3D(b, p + b * Vector3(-0.020, 0.0016, 0)), Vector3(0.0060, 0.0026, 0.018), 0.8, Color("#e8b04a"), 9, 4)
	_greens(k, xf * Transform3D(Basis(), Vector3(0, 0.026, 0)), g, 0.022, 10, 0.010)
static func _hotpot(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	k.sq(xf * Transform3D(Basis(), Vector3(0, 0.040, 0)), Vector3(0.165, 0.036, 0.135), 0.35, Color("#2f3a44"), 24, 7)
	k.sq(xf * Transform3D(Basis(), Vector3(0, 0.076, 0)), Vector3(0.130, 0.004, 0.115), 0.5, Color("#b9bec0"), 22, 4)
	k.sq(xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.095, 0.040, 0.136)), Vector3(0.018, 0.010, 0.018), 1.0, Color("#d8dadb"), 14, 5)
	for i in 4:
		var a := i * PI * 0.5 + 0.78
		k.limb(xf, Vector3(cos(a) * 0.05, 0.088, sin(a) * 0.05), Vector3(cos(a) * 0.12, 0.092, sin(a) * 0.12), 0.006, 0.006, Color("#26282b"), 6)
	for i in 10:
		var a := TAU * i / 10.0
		k.sq(xf * Transform3D(Basis(), Vector3(cos(a) * 0.050, 0.088, sin(a) * 0.050)), Vector3(0.006, 0.011, 0.006), 1.0, Color("#58a8ff"), 6, 4, 0.9)
	var p := xf * Transform3D(Basis(), Vector3(0, 0.096, 0))
	_l(k, p, [[0.0, 0.150], [0.010, 0.172], [0.090, 0.180], [0.094, 0.190], [0.098, 0.190], [0.096, 0.178], [0.070, 0.172], [0.070, 0.001]], Color("#c9cdcf"), 38)
	for s: float in [-1.0, 1.0]:
		var pts: Array[Vector3] = [Vector3(0.182 * s, 0.070, -0.035), Vector3(0.218 * s, 0.076, -0.024), Vector3(0.218 * s, 0.076, 0.024), Vector3(0.182 * s, 0.070, 0.035)]
		k.tube(p, pts, [0.006, 0.007, 0.007, 0.006], Color("#2a2b2e"), 8, 4)
	var top := p * Transform3D(Basis(), Vector3(0, 0.076, 0))
	_l(k, top, [[0.0, 0.1745], [0.001, 0.09], [0.0015, 0.001]], Color("#b5521c"), 34)
	for i in 26:
		var a := g.randf() * TAU
		var q := sqrt(g.randf()) * 0.155
		k.sq(top * Transform3D(Basis(), Vector3(cos(a) * q, 0.0016, sin(a) * q)), Vector3(1, 0.16, 1) * g.randf_range(0.004, 0.012), 1.0, Color("#e0862c"), 10, 3)
	for i in 13:
		var a := i * 2.4
		var q := 0.030 + 0.105 * sqrt(i / 13.0)
		var c := Transform3D(Basis.from_euler(Vector3(g.randf() * 0.6, g.randf() * TAU, g.randf() * 0.6)), Vector3(cos(a) * q, 0.006, sin(a) * q))
		match i % 4:
			0: k.sq(top * c, Vector3(0.028, 0.014, 0.020), 0.7, Color("#8a4426"), 12, 6)
			1: k.sq(top * c, Vector3(0.022, 0.013, 0.018), 0.4, Color("#f0dfb4"), 12, 6)
			2: k.sq(top * c, Vector3(0.017, 0.006, 0.017), 1.0, Color("#e8842c"), 14, 5)
			3: k.sq(top * c, Vector3(0.016, 0.018, 0.016), 0.9, Color("#c9a878"), 12, 6)
	_greens(k, top * Transform3D(Basis(), Vector3(0.05, -0.004, -0.04)), g, 0.065, 34, 0.016)
	for i in 4: k.limb(top, Vector3(-0.09 + i * 0.012, 0.006, 0.05), Vector3(-0.03 + i * 0.020, 0.008, 0.10), 0.0050, 0.0042, Color("#dfe7b0"), 7)
static func _tea(k: MeshKit, xf: Transform3D) -> void:
	_l(k, xf, [[0.0, 0.027], [0.006, 0.0295], [0.092, 0.036], [0.094, 0.0345], [0.088, 0.0335], [0.078, 0.033], [0.078, 0.001]], Color("#c9964a"), 20)
	_l(k, xf, [[0.080, 0.0357], [0.094, 0.0368], [0.0945, 0.0345]], Color("#e9ecea"), 20)
	for i in 3: k.sq(xf * Transform3D(Basis.from_euler(Vector3(0.4 * i, i * 1.3, 0.3)), Vector3(cos(i * 2.1) * 0.014, 0.080, sin(i * 2.1) * 0.014)), Vector3(0.010, 0.009, 0.010), 0.4, Color("#ecd6a8"), 8, 5)
static func _beer(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	_l(k, xf, [[0.0, 0.034], [0.006, 0.0365], [0.110, 0.0405], [0.112, 0.001]], Color("#e6a01e"), 24)
	for i in 12: k.limb(xf, Vector3(cos(TAU * i / 12.0) * 0.0365, 0.010, sin(TAU * i / 12.0) * 0.0365), Vector3(cos(TAU * i / 12.0) * 0.0400, 0.092, sin(TAU * i / 12.0) * 0.0400), 0.0022, 0.0022, Color("#f3c25a"), 5)
	k.sq(xf * Transform3D(Basis(), Vector3(0, 0.118, 0)), Vector3(0.0410, 0.0180, 0.0410), 0.8, Color("#fff8ea"), 22, 9)
	for i in 14:
		var a := g.randf() * TAU
		var q := sqrt(g.randf()) * 0.030
		k.sq(xf * Transform3D(Basis(), Vector3(cos(a) * q, 0.131, sin(a) * q)), Vector3.ONE * g.randf_range(0.005, 0.009), 1.0, Color("#fffdf6"), 8, 5)
static func _sticks(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	_l(k, xf, [[0.0, 0.032], [0.004, 0.034], [0.110, 0.037], [0.113, 0.036], [0.108, 0.033], [0.040, 0.031], [0.040, 0.001]], Color("#5d8f9e"), 20)
	for i in 14:
		var a := g.randf() * TAU
		k.limb(xf, Vector3(cos(a) * 0.012, 0.045, sin(a) * 0.012), Vector3(cos(a) * 0.036, 0.215 + g.randf() * 0.02, sin(a) * 0.036), 0.0030, 0.0036, Color("#c98d52").lerp(Color("#e8bd84"), g.randf()), 5)
static func _spoons(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	_sticks(k, xf, g)
	for i in 4:
		var a := i * 1.6
		var p := Vector3(cos(a) * 0.040, 0.200, sin(a) * 0.040)
		k.limb(xf, Vector3(cos(a) * 0.012, 0.05, sin(a) * 0.012), p, 0.0028, 0.0028, Color("#c9cdd0"), 5)
		k.sq(xf * Transform3D(Basis(Vector3.UP, -a), p + Vector3(0, 0.018, 0)), Vector3(0.006, 0.024, 0.016), 1.0, Color("#d5d9dc"), 10, 6)
static func _tissue(k: MeshKit, xf: Transform3D) -> void:
	k.sq(xf * Transform3D(Basis(), Vector3(0, 0.040, 0)), Vector3(0.062, 0.040, 0.042), 0.22, Color("#e8b43a"), 20, 7)
	k.sq(xf * Transform3D(Basis(), Vector3(0, 0.081, 0)), Vector3(0.040, 0.002, 0.012), 0.8, Color("#7a4a1c"), 14, 3)
	k.sq(xf * Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, 0.2), Vector3(0, 0.094, 0)), Vector3(0.028, 0.022, 0.005), 0.7, Color("#fbf8f0"), 12, 6)
static func _banh(k: MeshKit, xf: Transform3D) -> void:
	k.sq(xf * Transform3D(Basis(), Vector3(0, 0.034, 0)), Vector3(0.080, 0.034, 0.080), 0.22, Color("#3d6b2c"), 24, 8)
	for s: float in [-1.0, 1.0]:      # nếp lá gấp
		k.sq(xf * Transform3D(Basis(Vector3.UP, 0.04 * s), Vector3(0.026 * s, 0.0685, 0)), Vector3(0.045, 0.0022, 0.074), 0.35, Color("#4f7f38") if s > 0.0 else Color("#46752f"), 16, 3)
	for s: float in [-0.028, 0.028]:
		for ax in 2:
			var b := Basis(Vector3.UP, PI * 0.5 * ax)
			k.sq(xf * Transform3D(b, b * Vector3(s, 0.034, 0)), Vector3(0.0036, 0.0375, 0.0825), 0.16, Color("#e6d79a"), 16, 5)
	k.sq(xf * Transform3D(Basis(Vector3.UP, 0.6), Vector3(0.028, 0.076, 0.028)), Vector3(0.010, 0.006, 0.004), 0.9, Color("#eadca4"), 8, 4)
static func _tet(k: MeshKit, xf: Transform3D) -> void:
	k.tube(xf, [Vector3(-0.115, 0.046, 0), Vector3(0, 0.046, 0), Vector3(0.115, 0.046, 0)] as Array[Vector3], [0.044, 0.046, 0.044], Color("#3d6b2c"), 18, 4)
	for i in 8:
		var x := -0.105 + i * 0.030
		for j in 14:
			var a := TAU * j / 14.0
			var b := TAU * (j + 1) / 14.0
			k.limb(xf, Vector3(x, 0.046 + sin(a) * 0.047, cos(a) * 0.047), Vector3(x, 0.046 + sin(b) * 0.047, cos(b) * 0.047), 0.0022, 0.0022, Color("#e6d79a"), 4)
static func _jar(k: MeshKit, xf: Transform3D, g: RandomNumberGenerator) -> void:
	_l(k, xf, [[0.0, 0.066], [0.006, 0.070], [0.125, 0.070], [0.145, 0.060], [0.150, 0.056]], Color("#b98a4e"), 26)
	for i in 26:
		var a := g.randf() * TAU
		k.sq(xf * Transform3D(Basis.from_euler(Vector3(g.randf(), a, g.randf())), Vector3(cos(a) * 0.060, g.randf_range(0.015, 0.120), sin(a) * 0.060)), Vector3(0.017, 0.012, 0.015), 0.5, Color("#c98d45").lerp(Color("#e9c98a"), g.randf()), 8, 4)
	_l(k, xf, [[0.150, 0.062], [0.176, 0.062], [0.180, 0.056], [0.180, 0.001]], Color("#c93f38"), 24)
static func stool(k: MeshKit, xf: Transform3D, c: Color, h: float = 0.32) -> void:
	_l(k, xf, [[h - 0.055, 0.146], [h - 0.012, 0.140], [h - 0.002, 0.132], [h, 0.122], [h - 0.003, 0.022], [h - 0.012, 0.018]], c, 30)
	_l(k, xf, [[h - 0.055, 0.141], [h - 0.012, 0.135]], c.darkened(0.35), 30, true)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x)
		var pr := [[h - 0.052, 0.138, 0.074], [h * 0.45, 0.158, 0.043], [0.004, 0.176, 0.034]]
		for j in 2:
			var p: Array = pr[j]
			var q: Array = pr[j + 1]
			var A: Vector3 = d * p[1] + Vector3.UP * p[0]
			var B: Vector3 = d * q[1] + Vector3.UP * q[0]
			var out := (d + Vector3.UP * 0.12).normalized()
			for sd: float in [1.0, -1.0]:
				var n := (xf.basis * out * sd).normalized()
				var n1 := (xf.basis * (out * sd + s * 0.7)).normalized()
				var n2 := (xf.basis * (out * sd - s * 0.7)).normalized()
				var off := out * (0.0 if sd > 0.0 else -0.006)
				var col := c if sd > 0.0 else c.darkened(0.25)
				var wa: float = p[2]
				var wb: float = q[2]
				var bow := out * 0.012
				k._smooth(xf * (A + bow + off), xf * (B + bow + off), xf * (B + s * wb + off), n, n, n1, col, 0.0)
				k._smooth(xf * (A + bow + off), xf * (B + s * wb + off), xf * (A + s * wa + off), n, n1, n1, col, 0.0)
				k._smooth(xf * (A + bow + off), xf * (B + bow + off), xf * (B - s * wb + off), n, n, n2, col, 0.0)
				k._smooth(xf * (A + bow + off), xf * (B - s * wb + off), xf * (A - s * wa + off), n, n2, n2, col, 0.0)
	_l(k, xf, [[h * 0.42, 0.158], [h * 0.42 + 0.012, 0.157]], c.darkened(0.08), 30)
	_l(k, xf, [[h * 0.42, 0.153], [h * 0.42 + 0.012, 0.152]], c.darkened(0.3), 30, true)
static func table(k: MeshKit, xf: Transform3D, s: Vector2, h: float, c: Color, metal: bool = true) -> void:
	k.sq(xf * Transform3D(Basis(), Vector3(0, h, 0)), Vector3(s.x * 0.5, 0.014, s.y * 0.5), 0.12, c, 36, 6)
	k.sq(xf * Transform3D(Basis(), Vector3(0, h - 0.018, 0)), Vector3(s.x * 0.5 - 0.02, 0.016, s.y * 0.5 - 0.02), 0.12, c.darkened(0.25), 28, 5)
	var lc := Color("#b4babd") if metal else c.darkened(0.2)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var a := Vector3(x * (s.x * 0.5 - 0.07), h - 0.02, z * (s.y * 0.5 - 0.06))
			var b := Vector3(x * (s.x * 0.5 - 0.045), 0.012, z * (s.y * 0.5 - 0.035))
			k.limb(xf, a, b, 0.0125 if metal else 0.022, 0.0125 if metal else 0.018, lc, 10)
			if metal: k.limb(xf, b, b + Vector3(0, 0.03, 0), 0.016, 0.015, Color("#2a2b2d"), 8)
		k.limb(xf, Vector3(x * (s.x * 0.5 - 0.055), h * 0.42, -(s.y * 0.5 - 0.05)), Vector3(x * (s.x * 0.5 - 0.055), h * 0.42, s.y * 0.5 - 0.05), 0.009 if metal else 0.014, 0.009 if metal else 0.014, lc, 8)
	k.limb(xf, Vector3(-(s.x * 0.5 - 0.055), h * 0.42, 0), Vector3(s.x * 0.5 - 0.055, h * 0.42, 0), 0.009 if metal else 0.014, 0.009 if metal else 0.014, lc, 8)
#== RoomView
class_name RoomView
extends Node3D
const R := preload("res://scripts/world/room_data.gd")
const SPEC := {"son": 0.35, "go": 0.4, "gach": 0.85, "vai": 0.0, "chieu": 0.08, "hoa": 0.0, "voi": 0.0, "men": 1.0, "tranh": 0.12}
const MAX_S := 32
var time := "sang"
var _mats: Array[ShaderMaterial] = []
var _glow: Array[MeshInstance3D] = []
var _t := 0.0
static var _probes := {}
static func probe(t: String, g: Vector3i = R.GN) -> ImageTexture3D:
	if not _probes.has(t):
		var im: Image = load("res://assets/room/luoi_%s.res" % t)
		var sl: Array[Image] = []
		for z in g.z * 4: sl.append(im.get_region(Rect2i(0, z * g.y, g.x, g.y)))
		var tx := ImageTexture3D.new()
		tx.create(im.get_format(), g.x, g.y, g.z * 4, false, sl)
		_probes[t] = tx
	return _probes[t]
func setup(t: String, layer: int) -> RoomView:
	time = t
	var T: Dictionary = R.TIMES[t]
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://assets/room/phong.res")
	mi.layers = layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var lm: Texture2D = load("res://assets/room/phong_%s.png" % t)
	for i in mi.mesh.get_surface_count():
		var k: String = mi.mesh.surface_get_name(i)
		var m := ShaderMaterial.new()
		m.shader = Gfx.shader("res://shaders/room.gdshader")
		m.set_shader_parameter("light_map", lm)
		m.set_shader_parameter("light_max", T.max * T.gain)
		if k != "son":
			m.set_shader_parameter("tex", load("res://assets/room/%s.jpg" % k))
		m.set_shader_parameter("gloss", SPEC[k])
		m.set_shader_parameter("rough", 0.10 if k in ["men", "son"] else 0.16)
		m.set_shader_parameter("key_pos", T.key)
		m.set_shader_parameter("win", T.win)
		m.set_shader_parameter("lamp", T.lamp)
		m.set_shader_parameter("lamp_pos", R.LAMP)
		mi.set_surface_override_material(i, m)
		_mats.append(m)
	_outside(T, layer)
	var on: float = {"sang": 0.0, "toi": 1.0, "dem": 0.45}[t]
	var k := MeshKit.new()
	var tint := [Color("#ffc56e"), Color("#ff9a5a"), Color("#ffd98f"), Color("#ff7f62")]
	var j := 0
	for p in R.fairy_bulbs():
		k.sq(Transform3D(Basis(), p + Vector3(0, -0.012, 0.004)), Vector3(0.012, 0.018, 0.012), 1.0, tint[j % 4] if on > 0.0 else Color("#e9d8b4"), 8, 5)
		j += 1
	_flat(k, 2.6 * on if on > 0.0 else 0.55, layer)
	k = MeshKit.new()
	k.sq(Transform3D(Basis(), R.LAMP), Vector3(0.042, 0.052, 0.042), 1.0, Color("#ffe3b0") if t == "toi" else Color("#e8e2d2"), 18, 10)
	_flat(k, 5.0 if t == "toi" else (0.7 if t == "sang" else 0.1), layer)
	if t == "sang":
		_beams(layer)
	return self
func _flat(k: MeshKit, e: float, layer: int) -> void:
	var m := ShaderMaterial.new()
	m.shader = Gfx.shader("res://shaders/room_glow.gdshader")
	m.set_shader_parameter("power", e)
	var mi := MeshInstance3D.new()
	mi.mesh = k.to_mesh()
	mi.material_override = m
	mi.layers = layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_glow.append(mi)
func _outside(T: Dictionary, layer: int) -> void:
	var lo: Color = T.sky[0]
	var hi: Color = T.sky[1]
	var k := MeshKit.new()
	for i in 8:
		var a := i / 8.0
		var b := (i + 1) / 8.0
		k.quad(Vector3(-14, -3 + 13 * a, -13), Vector3(-14, -3 + 13 * b, -13), Vector3(14, -3 + 13 * b, -13), Vector3(14, -3 + 13 * a, -13), lo.lerp(hi, a))
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var night: float = {"sang": 0.0, "toi": 0.72, "dem": 0.86}[time]
	var wall := [Color("#e8c58a"), Color("#d99a7a"), Color("#c9d2b8"), Color("#e6dcc6"), Color("#a9c0c4")]
	var sh := func(c: Color, z: float) -> Color: return c.lerp(lo, clampf((-z - 4.0) * 0.07, 0.0, 0.6)).lerp(lo.darkened(0.62), night)
	for row in 3:
		var z := -4.6 - row * 2.6
		var x := -7.0 - row
		while x < 7.0 + row:
			var w := r.randf_range(0.9, 1.7)
			var h := r.randf_range(1.0, 2.0) + row * 0.75
			var c: Color = wall[r.randi() % 5]
			k.boxp(Vector3(x + w * 0.5, h * 0.5 - 1.0, z), Vector3(w, h + 1.0, 1.6), sh.call(c, z))
			k.boxp(Vector3(x + w * 0.5, h - 0.47, z + 0.05), Vector3(w + 0.12, 0.09, 1.7), sh.call(Color("#a8523c") if r.randf() < 0.5 else Color("#f2ead8"), z))
			for q in 2:
				var lit := night > 0.0 and r.randf() < 0.45
				k.boxp(Vector3(x + w * (0.3 + q * 0.4), h - 1.0, z + 0.81), Vector3(w * 0.22, 0.42, 0.02), Color("#ffcf7e") if lit else sh.call(Color("#5f7a86"), z))
			if r.randf() < 0.45:      # bồn nước
				k.cylinder(Vector3(x + w * 0.5, h - 0.42, z), 0.2, 0.42, sh.call(Color("#cfd6d8"), z), 12)
			x += w + 0.04
	for i in 60:      # ngọn bàng trước cửa
		var a := r.randf() * TAU
		var p := Vector3(-0.9 + cos(a) * r.randf() * 0.75, 1.15 + r.randf_range(-0.5, 0.45), -3.4 + sin(a) * 0.4)
		k.sq(Transform3D(Basis.from_euler(Vector3(r.randf() * 0.7, a, r.randf() * 0.7)), p), Vector3(0.12, 0.012, 0.075), 0.9, sh.call(Color("#6f9a48").lerp(Color("#c9703c"), r.randf() * 0.55), -4.0), 7, 3)
	for i in 3: k.wire(Vector3(-5, 2.2 + i * 0.12, -3.9), Vector3(5, 2.35 + i * 0.1, -3.7), 0.3, sh.call(Color("#3a3c42"), -4.0), 0.014)
	_flat(k, 1.55 if time == "sang" else 0.75, layer)
func _beams(layer: int) -> void:
	var d := R.SUN.normalized()
	var k := MeshKit.new()
	for i in 9:
		var x := -0.28 + i * 0.1275
		var a := Vector3(x, 1.12, -1.86)
		var b := Vector3(x, 2.14, -1.86)
		var la := (a.y - 0.05) / -d.y
		var lb := (b.y - 0.05) / -d.y
		var c0 := Color(1, 0.86, 0.6, 0.03)
		var c1 := Color(1, 0.86, 0.6, 0.0)
		var q := [a, b, b + d * lb, a + d * la]
		var cc := [c0, c0, c1, c1]
		for z in [0, 1, 2, 0, 2, 3]:
			k.v.append(q[z]); k.n.append(Vector3.RIGHT); k.c.append(cc[z]); k.uv.append(Vector2.ZERO)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	var mi := MeshInstance3D.new()
	mi.mesh = k.to_mesh()
	mi.material_override = m
	mi.layers = layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var p := CPUParticles3D.new()
	p.amount = 46
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.position = Vector3(0.0, 0.95, -0.6)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.7, 0.7, 0.8)
	p.gravity = Vector3(0, -0.002, 0)
	p.direction = Vector3(0.3, 1, 0.2)
	p.spread = 180.0
	p.initial_velocity_min = 0.01
	p.initial_velocity_max = 0.03
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * 0.0045
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.albedo_color = Color(1, 0.88, 0.62, 0.3)
	qm.material = dm
	p.mesh = qm
	p.layers = layer
	add_child(p)
func _process(_delta: float) -> void:
	var s := PackedVector4Array()
	var back := global_transform.affine_inverse()
	for a in get_parent().get_children():
		if a is StageActor and a.visible and not a.is_queued_for_deletion() and s.size() <= MAX_S - 9:
			a.balls(back, s)
	var n := s.size()
	s.resize(MAX_S)
	for m in _mats:
		m.set_shader_parameter("balls", s)
		m.set_shader_parameter("ball_n", n)
		m.set_shader_parameter("origin", global_position)
#== SetView
class_name SetView
extends RoomView
const Sets := preload("res://scripts/world/set_data.gd")
const GLOSS := {"son": 0.35, "go": 0.3, "gach": 0.8, "vai": 0.0, "men": 1.0, "voi": 0.0, "via": 0.22, "do": 0.0, "rom": 0.0, "nen": 0.12, "bien": 0.3}
static func light(ten: String, at: Vector3) -> Dictionary:
	var d: Dictionary = Sets.SETS[ten]
	return {"probe": RoomView.probe(ten + "_a", d.GN), "g0": d.G0, "g1": d.G1, "gn": Vector3(d.GN), "origin": at, "key": ten}
func open_set(ten: String, layer: int) -> SetView:
	var d: Dictionary = Sets.SETS[ten]
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://assets/room/canh_%s.res" % ten)
	mi.layers = layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var lm: Texture2D = load("res://assets/room/canh_%s_a.png" % ten)
	var lamp: Array = d.den[0] if not d.den.is_empty() else []
	for i in mi.mesh.get_surface_count():
		var k: String = mi.mesh.surface_get_name(i)
		var m := ShaderMaterial.new()
		m.shader = Gfx.shader("res://shaders/room.gdshader")
		m.set_shader_parameter("light_map", lm)
		m.set_shader_parameter("light_max", d.max * d.gain)
		if k != "son":
			m.set_shader_parameter("tex", load("res://assets/room/%s.jpg" % k))
		m.set_shader_parameter("gloss", GLOSS.get(k, 0.0))
		m.set_shader_parameter("rough", 0.10 if k in ["men", "son"] else 0.20)
		m.set_shader_parameter("key_pos", d.key)
		m.set_shader_parameter("win", d.get("soi", Vector3.ZERO))
		m.set_shader_parameter("win_z", d.get("soi_z", -9.0))
		m.set_shader_parameter("win_box", d.get("soi_box", Vector4(-9, 0.5, 9, 6)))
		m.set_shader_parameter("win_bar", 0.0)
		m.set_shader_parameter("lamp", Vector3(9.0, 6.4, 3.4) if not lamp.is_empty() else Vector3.ZERO)
		m.set_shader_parameter("lamp_pos", lamp[0] if not lamp.is_empty() else Vector3.UP)
		mi.set_surface_override_material(i, m)
		_mats.append(m)
	for q in d.den:      # bóng đèn sáng thật
		var k := MeshKit.new()
		k.sq(Transform3D(Basis(), q[0]), Vector3(1, 1.2, 1) * q[1], 1.0, q[2], 16, 9)
		_flat(k, q[3], layer)
	return self
#== set_data
extends RefCounted
const SETS := {
	"com": {"max": 16.0, "gain": 1.0, "key": Vector3(3.0, 6.0, -6.0), "sky": Color("#cfe2ea"), "phoi": 1.3, "G0": Vector3(-4.4, 0.1, -3.0), "G1": Vector3(3.6, 2.6, 2.6), "GN": Vector3i(17, 7, 13), "hat": 0.0165, "den": []},
	"pho": {"max": 10.0, "gain": 1.0, "key": Vector3(0.35, 2.2, 0.0), "sky": Color("#171b30"), "phoi": 1.9, "G0": Vector3(-4.6, 0.1, -3.4), "G1": Vector3(3.6, 2.6, 2.4), "GN": Vector3i(17, 7, 13), "hat": 0.0165,
		"den": [[Vector3(0.6, 2.05, -0.75), 0.045, Color("#ffdca0"), 5.0], [Vector3(-1.4, 2.20, -0.55), 0.045, Color("#ffdca0"), 5.0], [Vector3(2.5, 2.02, -1.1), 0.045, Color("#ffdca0"), 5.0]]},
	"lau": {"max": 10.0, "gain": 1.0, "key": Vector3(0.1, 2.2, -0.2), "sky": Color("#1a1722"), "phoi": 1.75, "G0": Vector3(-3.3, 0.1, -2.3), "G1": Vector3(3.3, 2.6, 2.5), "GN": Vector3i(15, 7, 11), "hat": 0.0150,
		"den": [[Vector3(-0.8, 2.12, -0.5), 0.045, Color("#ffd9a0"), 5.0], [Vector3(1.0, 2.17, -0.6), 0.045, Color("#ffd9a0"), 5.0]]},
	"tra_da": {"max": 10.0, "gain": 1.0, "key": Vector3(-1.55, 3.7, 0.2), "sky": Color("#141a30"), "phoi": 2.1, "G0": Vector3(-3.6, 0.1, -3.0), "G1": Vector3(3.0, 2.4, 2.4), "GN": Vector3i(15, 7, 12), "hat": 0.0150,
		"den": [[Vector3(-1.62, 3.72, -1.3), 0.10, Color("#ffcf8e"), 5.0], [Vector3(1.25, 1.85, -0.75), 0.040, Color("#ffdca0"), 5.0]]},
	"que": {"max": 22.0, "gain": 1.0, "key": Vector3(-0.35, 2.2, 0.75), "sky": Color("#3a4468"), "phoi": 1.7, "G0": Vector3(-2.7, 0.1, -1.65), "G1": Vector3(2.7, 2.4, 2.6), "GN": Vector3i(13, 7, 11), "hat": 0.0125,
		"den": [[Vector3(-0.35, 2.18, 0.75), 0.045, Color("#ffd9a0"), 5.0]]},
}
#== room_data
extends RefCounted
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
#== RoamProps
class_name RoamProps
extends RefCounted
static func build(id: String, people: bool = true) -> ArrayMesh:
	var k := MeshKit.new()
	var r := RandomNumberGenerator.new()
	r.seed = hash(id)
	var t := Transform3D()
	match id:
		"vi_roi":
			k.boxp(Vector3(0.45, 0.02, -0.7), Vector3(0.22, 0.05, 0.13), Color("#6b3f22"), 0.4)
			k.boxp(Vector3(0.5, 0.055, -0.7), Vector3(0.16, 0.012, 0.08), Color("#6fa3c9"), 0.55)
			_bicycle(k, Vector3(1.6, 0, 0.3), 1.2, Color("#d65a8a"), true)
		"xe_tuot_xich":
			_bicycle(k, Vector3(1.1, 0, -0.1), 1.45, Color("#2f6f8f"), false)
			for i in 9:      # sợi xích nằm dưới đất
				var a := i * 0.7
				k.boxp(Vector3(0.75 + cos(a) * 0.16, 0.015, -0.65 + sin(a) * 0.1), Vector3(0.07, 0.02, 0.025), Color("#2a2622"), a)
			k.boxp(Vector3(1.9, 0.12, -0.5), Vector3(0.34, 0.24, 0.2), Color("#2c7bd6"))
		"ba_nuoc":
			k.cylinder(Vector3(1.0, 0.0, 0), 0.36, 0.5, Color("#8a6a3a"), 10)
			k.cylinder(Vector3(1.0, 0.5, 0), 0.2, 0.44, Color("#c3c9ce"), 14)
			k.cylinder(Vector3(1.0, 0.94, 0), 0.21, 0.04, Color("#9aa1a6"), 14)
			for i in 5:
				k.cylinder(Vector3(0.74 + i * 0.12, 0.5, -0.26), 0.035, 0.1, Color("#dfe8e4"), 7)
			k.boxp(Vector3(1.0, 0.25, -0.37), Vector3(0.6, 0.34, 0.02), Color("#f3ead2"))
			for i in 3:
				_stool(k, Vector3(1.75 + i * 0.5, 0, -0.35 + (i % 2) * 0.55), Color("#2c7bd6"))
		"co_tuong":
			k.boxp(Vector3(1.4, 0.36, 0), Vector3(0.7, 0.05, 0.7), Color("#c79a5b"))
			k.boxp(Vector3(1.4, 0.17, 0), Vector3(0.4, 0.34, 0.4), Color("#7b5a35"))
			for i in 9:
				k.boxp(Vector3(1.1 + i * 0.075, 0.388, 0), Vector3(0.006, 0.004, 0.6), Color("#3a2a1a"))
				k.boxp(Vector3(1.4, 0.388, -0.3 + i * 0.075), Vector3(0.6, 0.004, 0.006), Color("#3a2a1a"))
			for i in 16:
				k.cylinder(Vector3(1.1 + (i * 7 % 9) * 0.075, 0.388, -0.3 + (i * 5 % 9) * 0.075), 0.03, 0.022, Color("#b3202a") if i % 2 else Color("#f0e2c0"), 8)
			for i in 6:
				var a := TAU * i / 6.0
				var p := Vector3(1.4 + cos(a) * 1.05, 0, sin(a) * 1.05)
				if i % 3 == 0:
					_stool(k, p, Color("#d6342b"))
				if people: Props.person(k, p, atan2(-cos(a), -sin(a)) + (PI if i % 3 == 0 else 0.0), r, i % 3 == 0)
		"ong_do":
			k.boxp(Vector3(1.4, 0.02, 0), Vector3(2.0, 0.03, 1.4), Color("#c9a86a"))
			k.boxp(Vector3(1.4, 0.3, -0.1), Vector3(1.2, 0.05, 0.55), Color("#5a3420"))
			for x in [-0.52, 0.52]:
				k.boxp(Vector3(1.4 + x, 0.15, -0.1), Vector3(0.06, 0.28, 0.5), Color("#5a3420"))
			k.boxp(Vector3(1.35, 0.335, -0.1), Vector3(0.36, 0.01, 0.46), Color("#d1202a"))
			for i in 3:
				k.boxp(Vector3(1.3 + i * 0.05, 0.343, -0.2 + i * 0.09), Vector3(0.16, 0.005, 0.03), Color("#1a1512"), i * 0.7)
			k.cylinder(Vector3(1.85, 0.33, -0.05), 0.06, 0.05, Color("#2b2b2b"), 9)
			k.limb(t, Vector3(1.88, 0.37, -0.05), Vector3(1.98, 0.6, 0.0), 0.012, 0.016, Color("#8a5a2a"))
			for i in 4:      # chữ treo trên dây
				var x := 0.7 + i * 0.5
				k.boxp(Vector3(x, 1.5, 0.75), Vector3(0.34, 0.8, 0.012), Color("#d1202a"))
				for j in 3:
					k.boxp(Vector3(x, 1.75 - j * 0.24, 0.74), Vector3(0.16, 0.035, 0.012), Color("#f2c14e"), 0.0)
					k.boxp(Vector3(x + 0.03, 1.72 - j * 0.24, 0.74), Vector3(0.03, 0.15, 0.012), Color("#f2c14e"), 0.0)
			k.wire(Vector3(0.35, 1.93, 0.75), Vector3(2.55, 1.93, 0.75), 0.03, Color("#3a2a20"), 0.012, 4)
			for x in [0.35, 2.55]:
				k.cylinder(Vector3(x, 0, 0.75), 0.025, 1.95, Color("#8a6a3a"), 6)
		"xe_quat":
			var o := Vector3(1.9, 0, -0.5)
			k.boxp(o + Vector3(0, 0.55, 0), Vector3(1.9, 0.08, 1.0), Color("#6d5a40"))
			for x in [-0.6, 0.6]:
				for z in [-0.5, 0.5]:
					k.wheel(Transform3D(Basis(Vector3.UP, PI * 0.5), o), Vector3(z, 0.3, x), 0.3, 0.07, Color("#1c1c1e"), 12)
			k.cylinder(o + Vector3(0, 0.59, 0), 0.42, 0.5, Color("#9c4a2a"), 14)
			var c := o + Vector3(0, 1.95, 0)
			k.tag = 0.9
			for i in 3:
				k.sq(Transform3D(Basis(), c + Vector3(0, -0.35 + i * 0.5, 0)), Vector3(0.85 - i * 0.22, 0.42, 0.85 - i * 0.22), 1.0, Color("#3c7434"), 14, 7)
			k.tag = 0.0
			for i in 60:
				var a := r.randf() * TAU
				var h := r.randf_range(-0.6, 0.85)
				var rad := 0.88 - (h + 0.6) * 0.38
				k.sq(Transform3D(Basis(), c + Vector3(cos(a) * rad, h, sin(a) * rad)), Vector3.ONE * 0.06, 1.0, Color("#f58a1f") if i % 5 else Color("#e9b52a"), 6, 4)
			k.boxp(c + Vector3(0.1, 0.0, -0.9), Vector3(0.16, 0.3, 0.015), Color("#d1202a"))
			if people: Props.person(k, o + Vector3(1.45, 0, 0), -PI * 0.5, r)
		"ngo_tat":
			var chalk := [Color("#f4f1e6"), Color("#f2b6c6"), Color("#a9d3f0"), Color("#f3dd85")]
			for i in 22:     # bản đồ phấn trên vỉa hè
				k.boxp(Vector3(1.5 + r.randf_range(-0.9, 0.9), 0.008, r.randf_range(-0.7, 0.6)), Vector3(r.randf_range(0.2, 0.7), 0.004, 0.035), chalk[i % 4], (i % 4) * PI * 0.25)
			for i in (3 if people else 0):
				var a := i * 2.1 + 0.4
				Figure.add(k, Transform3D(Basis(Vector3.UP, atan2(-cos(a), -sin(a))).scaled(Vector3.ONE * 0.68), Vector3(1.5 + cos(a) * 1.15, 0, sin(a) * 1.0)), {"shirt": chalk[i + 1].darkened(0.25), "female": i == 1, "pose": "stand", "q": 7})
		"ngam_canh":
			for i in 3:
				var a := TAU * i / 3.0
				k.limb(t, Vector3(0.8, 1.2, -0.3), Vector3(0.8 + cos(a) * 0.42, 0, -0.3 + sin(a) * 0.42), 0.018, 0.014, Color("#26262a"))
			k.boxp(Vector3(0.8, 1.3, -0.3), Vector3(0.2, 0.15, 0.12), Color("#1b1b1e"))
			k.limb(t, Vector3(0.8, 1.3, -0.36), Vector3(0.8, 1.3, -0.58), 0.055, 0.06, Color("#2c2c30"), 12)
			k.boxp(Vector3(1.5, 0.18, 0.2), Vector3(0.42, 0.36, 0.26), Color("#5b6e58"))
		"hoi_duong":
			for i in (5 if people else 0):
				Figure.add(k, Transform3D(Basis(Vector3.UP, PI + r.randf_range(-0.4, 0.4)), Vector3(0.85 + i * 0.62, 0, 0.15 + (i % 2) * 0.55)), {"shirt": Color("#7d3c98"), "pants": Color("#f2f0ea"), "female": true, "older": true, "wear": "aodai", "cut": "bui", "hair": Color("#c9c5bd"), "pose": "stand", "q": 7})
			k.cylinder(Vector3(0.4, 0, -0.1), 0.014, 2.1, Color("#c9ccd0"), 6)
			k.boxp(Vector3(0.66, 1.95, -0.1), Vector3(0.5, 0.3, 0.015), Color("#e2b93b"))
		"day_xe_chet":
			var car := Models.car(Color("#e9e4d6"))
			k.add_arrays(car, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(4.2, -0.13, -1.1)))
			k.box(Transform3D(Basis(Vector3(0, 0, 1), -0.95), Vector3(2.55, 1.25, -1.1)), Vector3(1.0, 0.05, 1.45), Color("#e9e4d6"))
			k.boxp(Vector3(4.3, 1.58, -1.1), Vector3(0.22, 0.18, 0.6), Color("#f2b41c"))
			k.boxp(Vector3(1.2, 0.13, -0.3), Vector3(0.4, 0.26, 0.24), Color("#a82a20"))
		"meo_cot":
			var a := Vector3(1.6, 2.35, 0.9)
			k.boxp(a, Vector3(0.95, 0.62, 0.4), Color("#dcdcd6"))      # cục nóng điều hòa
			k.boxp(a + Vector3(-0.12, 0, -0.205), Vector3(0.52, 0.52, 0.01), Color("#7a7d80"))
			for x in [-0.38, 0.38]:
				k.boxp(Vector3(1.6 + x, 1.0, 0.95), Vector3(0.07, 2.05, 0.07), Color("#6c6f73"))
			if people: _cat(k, a + Vector3(0.1, 0.31, -0.02), Color("#b9793a"))
			for i in (4 if people else 0):
				Props.person(k, Vector3(0.9 + i * 0.62, 0, -0.55 - (i % 2) * 0.35), 0.0, r)
		"quan_ngon":
			var o := Vector3(1.8, 0, 0.2)
			k.boxp(o + Vector3(0, 0.45, 0), Vector3(1.3, 0.9, 0.55), Color("#a9b0b4"))
			k.cylinder(o + Vector3(-0.3, 0.9, 0), 0.24, 0.32, Color("#c7ccd0"), 14)
			k.cylinder(o + Vector3(0.32, 0.9, 0), 0.2, 0.14, Color("#2b2b2b"), 12)
			for i in 3:      # hơi nóng
				k.sq(Transform3D(Basis(), o + Vector3(-0.3 + i * 0.04, 1.4 + i * 0.22, 0)), Vector3.ONE * (0.09 + i * 0.03), 1.0, Color("#f2f2ee"), 7, 5)
			for i in 2:
				var q := o + Vector3(1.6 + i * 1.3, 0, -0.1)
				k.boxp(q + Vector3(0, 0.42, 0), Vector3(0.6, 0.04, 0.6), Color("#d6342b"))
				k.boxp(q + Vector3(0, 0.2, 0), Vector3(0.5, 0.4, 0.5), Color("#b52a22"))
				k.cylinder(q + Vector3(0.1, 0.44, 0), 0.09, 0.07, Color("#f4f1ea"), 10)
				_stool(k, q + Vector3(0, 0, -0.55), Color("#2c7bd6"))
				if people: Props.person(k, q + Vector3(0, 0, -0.55), PI, r, true)
	return k.to_mesh()
static func _stool(k: MeshKit, p: Vector3, c: Color) -> void:
	k.boxp(p + Vector3(0, 0.25, 0), Vector3(0.28, 0.04, 0.28), c)
	for x in [-0.11, 0.11]:
		for z in [-0.11, 0.11]:
			k.boxp(p + Vector3(x, 0.12, z), Vector3(0.04, 0.24, 0.04), c.darkened(0.15))
static func _bicycle(k: MeshKit, p: Vector3, yaw: float, c: Color, basket: bool) -> void:
	var t := Transform3D(Basis(Vector3.UP, yaw), p)
	for z in [-0.52, 0.52]:
		k.wheel(t, Vector3(0, 0.33, z), 0.33, 0.035, Color("#1c1c1e"), 16)
	for s in [[Vector3(0, 0.33, -0.52), Vector3(0, 0.36, -0.08)], [Vector3(0, 0.36, -0.08), Vector3(0, 0.82, -0.2)], [Vector3(0, 0.36, -0.08), Vector3(0, 0.78, 0.36)],
			[Vector3(0, 0.76, -0.18), Vector3(0, 0.82, 0.35)], [Vector3(0, 0.33, 0.52), Vector3(0, 0.98, 0.34)], [Vector3(0, 0.33, -0.52), Vector3(0, 0.78, -0.18)]]:
		k.limb(t, s[0], s[1], 0.018, 0.018, c, 6)
	k.limb(t, Vector3(-0.26, 0.98, 0.3), Vector3(0.26, 0.98, 0.3), 0.014, 0.014, Color("#b9bcc0"), 6)
	k.sq(t * Transform3D(Basis(), Vector3(0, 0.86, -0.21)), Vector3(0.08, 0.04, 0.13), 0.9, Color("#221d1b"), 8, 4)
	if basket:
		k.box(t * Transform3D(Basis(), Vector3(0, 0.84, 0.56)), Vector3(0.34, 0.24, 0.26), Color("#d9dcde"))
static func cat() -> ArrayMesh:
	var k := MeshKit.new()
	_cat(k, Vector3.ZERO, Color("#b9793a"))
	return k.to_mesh()
static func _cat(k: MeshKit, p: Vector3, c: Color) -> void:
	var t := Transform3D(Basis(Vector3.UP, PI), p)
	k.sq(t * Transform3D(Basis(), Vector3(0, 0.14, 0)), Vector3(0.09, 0.15, 0.12), 0.95, c, 10, 6)
	k.sq(t * Transform3D(Basis(), Vector3(0, 0.33, 0.06)), Vector3(0.08, 0.07, 0.075), 0.95, c, 10, 6)
	for x in [-0.045, 0.045]:
		k.limb(t, Vector3(x, 0.38, 0.05), Vector3(x * 1.3, 0.45, 0.045), 0.026, 0.004, c.darkened(0.25), 5)
		k.sq(t * Transform3D(Basis(), Vector3(x * 0.7, 0.34, 0.13)), Vector3.ONE * 0.013, 1.0, Color("#d8e04a"), 6, 4)
		k.limb(t, Vector3(x, 0.14, 0.09), Vector3(x, 0.0, 0.12), 0.028, 0.026, c, 6)
	k.limb(t, Vector3(0.02, 0.04, -0.1), Vector3(0.24, 0.02, -0.02), 0.026, 0.02, c.darkened(0.2), 6)
	k.limb(t, Vector3(0.24, 0.02, -0.02), Vector3(0.3, -0.16, 0.04), 0.02, 0.014, c.darkened(0.2), 6)
#== RoadsideSet
class_name RoadsideSet
extends RefCounted
const ME := {"shirt": Color("#e8711a"), "pants": Color("#2f3a4c"), "long_sleeve": true, "shoes": Color("#2a2320")}
const PEOPLE := {
	"vi_roi": {"npc": {"shirt": "#f4f1ea", "pants": "#27406b", "female": true, "long_hair": true, "size": 0.86, "at": [-0.35, 0.05], "yaw": 0.5}},
	"xe_tuot_xich": {"npc": {"shirt": "#3f8f6b", "pose": "crouch", "anim": "cook", "at": [-1.05, 0.85], "yaw": 3.0}},
	"ba_nuoc": {"npc": {"shirt": "#6b5a78", "female": true, "non": true, "hair": "#c9c5bd", "pose": "stool", "at": [-1.0, -0.62], "yaw": 0.2}},
	"co_tuong": {"npc": {"shirt": "#5b6e58", "hair": "#c9c5bd", "pose": "stool", "at": [-0.35, 0.0], "yaw": -1.57, "anim": "idle"},
		"b": {"shirt": "#6d6f73", "hair": "#d8d4cc", "bald": true, "pose": "stool", "at": [-2.45, 0.0], "yaw": 1.57},
		"c": {"shirt": "#7a4a2c", "hair": "#c9c5bd", "at": [-1.9, -0.95], "yaw": 0.3}, "d": {"shirt": "#2c6fbb", "hair": "#a9a49b", "at": [-0.85, -0.98], "yaw": -0.3}},
	"ong_do": {"npc": {"shirt": "#8e2f2f", "pants": "#f2f0ea", "pose": "floor", "at": [-1.4, -0.42], "yaw": 0.0, "anim": "write"}},
	"xe_quat": {"npc": {"shirt": "#16a085", "female": true, "at": [-0.62, 0.62], "yaw": -1.57, "anim": "push"}, "b": {"shirt": "#6d5a40", "at": [-0.62, 0.05], "yaw": -1.57, "anim": "push"}},
	"ngo_tat": {"npc": {"shirt": "#f1c40f", "size": 0.66, "at": [-0.7, -0.25], "yaw": -0.6}, "b": {"shirt": "#d65a8a", "female": true, "long_hair": true, "size": 0.62, "at": [-1.5, -0.95], "yaw": 0.1},
		"c": {"shirt": "#2c7bd6", "size": 0.58, "at": [-2.45, -0.3], "yaw": 0.9}, "d": {"shirt": "#5fae5f", "size": 0.64, "pose": "crouch", "at": [-2.0, 0.55], "yaw": 2.4}},
	"ngam_canh": {"npc": {"shirt": "#5b6e58", "hair": "#a9a49b", "at": [-0.85, -0.22], "yaw": 0.25}},
	"hoi_duong": {"npc": {"shirt": "#7d3c98", "pants": "#f2f0ea", "female": true, "hair": "#c9c5bd", "at": [-0.55, -0.05], "yaw": 0.5, "ao_dai": true},
		"b": {"shirt": "#7d3c98", "pants": "#f2f0ea", "female": true, "hair": "#d8d4cc", "at": [-1.25, -0.3], "yaw": 0.3, "ao_dai": true},
		"c": {"shirt": "#7d3c98", "pants": "#f2f0ea", "female": true, "hair": "#a9a49b", "at": [-1.95, -0.1], "yaw": 0.5, "ao_dai": true},
		"d": {"shirt": "#7d3c98", "pants": "#f2f0ea", "female": true, "hair": "#c9c5bd", "at": [-2.6, -0.45], "yaw": 0.6, "ao_dai": true},
		"e": {"shirt": "#7d3c98", "pants": "#f2f0ea", "female": true, "hair": "#b9b4ab", "at": [-3.25, -0.15], "yaw": 0.7, "ao_dai": true}},
	"day_xe_chet": {"npc": {"shirt": "#c0392b", "at": [-1.05, 0.25], "yaw": 0.6}},
	"meo_cot": {"npc": {"shirt": "#d35400", "female": true, "at": [-0.55, 0.0], "yaw": -2.3, "anim": "look_up"}, "b": {"shirt": "#2c6fbb", "at": [-2.6, 0.1], "yaw": 2.4, "anim": "look_up"},
		"c": {"shirt": "#5fae5f", "female": true, "long_hair": true, "size": 0.7, "at": [-3.2, -0.3], "yaw": 2.0, "anim": "look_up"}},
	"quan_ngon": {"npc": {"shirt": "#a2487a", "female": true, "scarf": true, "at": [-1.8, -0.85], "yaw": 0.1, "anim": "cook"}, "b": {"shirt": "#4a5a6a", "hair": "#c9c5bd", "at": [-0.45, -0.55], "yaw": 0.6},
		"c": {"shirt": "#3c6e4f", "pose": "stool", "at": [-3.4, 0.45], "yaw": 3.14, "anim": "eat"}},
}
static func _look(d: Dictionary) -> Dictionary:
	var o := {}
	for k in d:
		var v = d[k]
		if v is String and v.begins_with("#"): v = Color(v)
		o[k] = Vector3(v[0], 0, v[1]) if k == "at" else v
	return o
static func _kit(st: Stage, mesh: Mesh, p: Vector3, yaw: float = 0.0, par: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = Gfx.shader("res://shaders/city.gdshader")
	m.set_shader_parameter("in_street", 0.0)
	m.set_shader_parameter("wall_tex_amount", 0.0)
	mi.material_override = m
	mi.position = p
	mi.rotation.y = yaw
	mi.layers = Stage.L
	(par if par else st._set).add_child(mi)
	return mi
static func _street(st: Stage, light: String, close_houses: bool) -> void:
	var night := light == "dem"
	st._ground(Color("#8f877c") if not night else Color("#6f6a68"))
	st._box(Vector3(0, 0.03, 1.72), Vector3(30, 0.16, 0.18), Color("#99958b"))
	st._box(Vector3(0, -0.02, 5.8), Vector3(30, 0.05, 8.0), Color("#45444a"))
	for i in 16:      # mạch gạch vỉa hè
		st._box(Vector3(-7.5 + i, 0.003, -0.8), Vector3(0.02, 0.004, 5.0), Color("#7b746a"))
	for z in [-2.0, -1.0, 0.0, 1.0]:
		st._box(Vector3(0, 0.003, z), Vector3(16, 0.004, 0.02), Color("#7b746a"))
	_row(st, -3.4 if close_houses else -8.5, 0.0, night)
	var z := -2.75 if close_houses else -4.5
	st._dao(Vector3(1.9, 0, z), 1.7)
	st._quat(Vector3(-4.6, 0, z), 1.3)
	for x in [-3.0, 0.2, 3.4]:
		st._ball(Vector3(x, 3.0, z - 0.2), 0.19, Color("#d8262e"), Vector3(1, 0.8, 1), 1.6 if night else 0.4)
	match light:
		"dem":
			st._air(Color("#141a30"), Color("#5f6b9a"), 0.55)
			st._spot(Vector3(1.6, 4.2, 2.6), Vector3(-0.6, 0.4, 0.0), Color("#ffbe70"), 9.0, 9.0, 46.0)
			st._omni(Vector3(-2.2, 2.4, 0.6), Color("#ffb765"), 1.1, 4.5)
		"chieu":
			st._air(Color("#e9c9a2"), Color("#d9c3b4"), 0.62)
			st._spot(Vector3(6, 3.6, 5), Vector3(-0.8, 0.4, -0.4), Color("#ffbf80"), 11.0, 15.0, 40.0)
		_:
			st._air(Color("#dcd8cc"), Color("#e6e4de"), 0.66)
			st._spot(Vector3(3.5, 5.5, 5), Vector3(-0.8, 0.4, -0.4), Color("#fff0d8"), 9.5, 14.0, 42.0)
static func _row(st: Stage, z: float, yaw: float, night: bool, half: float = 9.5) -> void:
	var city: CityBuilder = st.get_parent().city
	var kits := [MeshKit.new(), MeshKit.new(), MeshKit.new()]
	var turn := Basis(Vector3.UP, yaw)
	var x := -half
	while x < half - 0.5:
		var w := st.rng.randf_range(3.4, 4.8)
		Houses.build(kits[0], kits[2], Transform3D(turn * Basis(Vector3.UP, PI), turn * Vector3(x + w * 0.5, 0, z)), w, 5.0, "phoco", st.rng, CityMap.Kind.STREET, CityBuilder.PALETTE.phoco, kits[1])
		x += w
	for i in 3:
		if kits[i].is_empty(): continue
		var mi := MeshInstance3D.new()
		mi.mesh = kits[i].to_mesh()
		var m: ShaderMaterial = (city.mat_sign if i == 2 else city.mat_city).duplicate()
		m.set_shader_parameter("night", 1.0 if night else 0.3)
		m.set_shader_parameter("wet", 0.0)
		m.set_shader_parameter("in_street", 0.0)
		mi.material_override = m
		mi.layers = Stage.L
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		st._set.add_child(mi)
static func _person(st: Stage, k: String, d: Dictionary) -> StageActor:
	var o := _look(d)
	if not o.has("shoes"): o.shoes = Color("#3a302a")
	var a := st._actor(o)
	st._join(k, a)
	if o.get("ao_dai", false):
		for s in [-1.0, 1.0]:
			st._box(Vector3(0, -0.22, 0.12 * s), Vector3(0.27, 0.66, 0.02), o.shirt, 0.0, a.torso)
	return a
static func ven_duong(st: Stage, o: Dictionary) -> void:
	var id: String = o.id
	st.me_look = ME.duplicate()
	_street(st, o.get("light", "ngay"), id != "va")
	st._join("me", st._me(ME.merged({"at": Vector3(2.35, 0, 0.75), "yaw": -1.9, "anim": "stand"})))
	st.me.set_meta("pose", "stand")
	if id == "meo_cot":
		st._bike(Vector3(-1.5, 0, 0.35), 1.5)
	else:
		st._bike(Vector3(2.9, 0, 1.25), -1.35)
	if id == "va":
		_crash(st, o)
	else:
		st.props = _kit(st, RoamProps.build(id, false), Vector3.ZERO, PI)
		for k in PEOPLE[id]:
			_person(st, k, PEOPLE[id][k])
		match id:
			"meo_cot":
				st.cat = _kit(st, RoamProps.cat(), Vector3(-1.7, 2.66, -0.88), PI)
			"quan_ngon":
				st._steam(Vector3(-1.5, 1.4, -0.2), 2.0)
				st._table(Vector3(0.25, 0, 0.75), Vector2(0.6, 0.5), 0.5, Color("#d6342b"))
				st._stool(Vector3(0.25, 0, 0.15), Color("#2c7bd6"))
			"ba_nuoc":
				for i in 2:
					st._box(Vector3(1.75, 0.1 + i * 0.2, -0.75), Vector3(0.5, 0.19, 0.24), Color(0.8, 0.92, 0.97, 0.75))
	st._shots = [[Vector3(0.35, 1.55, 4.2), Vector3(-0.35, 0.85, 0.0), 46.0],
		[Vector3(0.5, 1.4, 2.9), Vector3(-0.55, 0.85, 0.0), 44.0],
		[Vector3(-0.2, 1.35, 3.5), Vector3(-1.5, 0.95, -0.1), 48.0]]
	if id in ["day_xe_chet", "hoi_duong"]:
		st._shots[2] = [Vector3(-0.4, 1.7, 5.4), Vector3(-1.9, 0.8, 0.0), 50.0]
	if id in ["xe_quat", "hoi_duong"]:
		st._shots[0] = [Vector3(-0.1, 1.75, 5.2), Vector3(-1.3, 1.1, 0.0), 47.0]
		st._shots[1] = [Vector3(0.1, 1.7, 4.6), Vector3(-1.1, 0.95, 0.0), 46.0]
	if id == "meo_cot":
		st._shots[2] = [Vector3(-0.3, 1.5, 4.4), Vector3(-1.5, 1.5, -0.4), 50.0]
static func _crash(st: Stage, o: Dictionary) -> void:
	var xe: String = o.get("xe", "bike")
	match xe:
		"bike", "shipper":
			st._bike(Vector3(-1.75, 0.22, 0.65), 0.9)
			(st._set.get_child(st._set.get_child_count() - 1) as Node3D).rotate_object_local(Vector3(0, 0, 1), 1.35)
		"car":
			_kit(st, Models.car(Color("#c9ccd0")), Vector3(-3.2, 0, 0.6), PI * 0.5)
		"bus":
			var k := MeshKit.new()
			Props.bus(k, Vector3.ZERO, 0.0, st.rng)
			_kit(st, k.to_mesh(), Vector3(-4.6, 0, -2.2), PI * 0.5)
		"bagac":
			var k := MeshKit.new()
			k.boxp(Vector3(0, 0.55, 0), Vector3(1.7, 0.08, 1.0), Color("#6d5a40"))
			for x in [-0.55, 0.55]:
				for z in [-0.5, 0.5]:
					k.wheel(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO), Vector3(z, 0.3, x), 0.3, 0.07, Color("#1c1c1e"), 12)
			for i in 6:
				k.boxp(Vector3(-0.5 + (i % 3) * 0.5, 0.72 + (i / 3) * 0.28, 0.0), Vector3(0.46, 0.26, 0.7), Color("#b98a52"))
			_kit(st, k.to_mesh(), Vector3(-2.0, 0, -0.2), 0.15)
		"quat":
			st._quat(Vector3(-1.7, 0, 0.1), 1.3)
			for i in 9:
				st._ball(Vector3(-1.4 + st.rng.randf_range(-0.8, 0.8), 0.03, 0.9 + st.rng.randf_range(-0.3, 0.4)), 0.035, Color("#f59a1b"))
		"ganhhang":
			for x in [-1.3, -2.3]:
				st._cyl(Vector3(x, 0.16, 0.45), 0.27, 0.3, Color("#b08a4a"))
				st._ball(Vector3(x, 0.34, 0.45), 0.22, Color("#e9c46a"), Vector3(1, 0.5, 1))
	_person(st, "npc", {"at": [-0.75, 0.1], "yaw": 0.95}.merged(o.get("look", {})))
static func quan_nuoc(st: Stage, o: Dictionary) -> void:
	st.me_look = ME.duplicate()
	var light: String = o.get("light", "ngay")
	_street(st, light, true)
	var w: Dictionary = ContentQuan.OWNERS[o.get("who", 0)]
	st._bike(Vector3(2.7, 0, 0.9), -1.3)
	st._table(Vector3(-0.35, 0, 0.0), Vector2(0.95, 0.55), 0.4, Color("#8a6a4a"))
	st._cyl(Vector3(-0.62, 0.55, -0.1), 0.1, 0.25, Color("#3a7f8c"))
	st._cyl(Vector3(-0.62, 0.7, -0.1), 0.045, 0.05, Color("#2b5f6a"))
	for i in 4:
		st._cyl(Vector3(-0.38 + i * 0.1, 0.475, 0.12), 0.03, 0.1, Color(0.80, 0.62, 0.25, 0.8), 0.0, 0.038)
	st._cyl(Vector3(0.0, 0.53, -0.12), 0.085, 0.2, Color(0.82, 0.9, 0.9, 0.35))
	st._cyl(Vector3(0.0, 0.5, -0.12), 0.075, 0.13, Color("#c98a45"))
	st._cyl(Vector3(0.0, 0.645, -0.12), 0.088, 0.03, Color("#c4242c"))
	st._cyl(Vector3(-1.45, 0.35, -0.45), 0.21, 0.7, Color("#d6342b"))
	st._text(Vector3(-1.45, 0.42, -0.235), "TRÀ ĐÁ", 30, Color("#fff1c4"))
	st._steam(Vector3(-0.62, 0.78, -0.1), 0.7)
	st._cyl(Vector3(-0.95, 1.2, -0.75), 0.025, 2.4, Color("#9aa0a6"))
	st._cyl(Vector3(-0.95, 2.45, -0.75), 1.5, 0.42, Color("#c4242c") if o.get("who", 0) % 2 == 0 else Color("#2c5f9e"), 0.0, 0.06)
	_person(st, "npc", {"pose": "stool", "at": [-0.55, -0.72], "yaw": 0.35, "anim": "idle"}.merged(w.look))
	st._stool(Vector3(-0.55, 0, -0.72), Color("#d6342b"))
	st._stool(Vector3(0.62, 0, 0.12), Color("#2c7bd6"))
	st._stool(Vector3(-1.55, 0, 0.55), Color("#2c7bd6"))
	_person(st, "khach", {"pose": "stool", "at": [-1.55, 0.55], "yaw": 1.2, "shirt": ["#3c6e4f", "#d98a3d", "#6d6f73", "#8a1f3c"][o.get("who", 0)], "female": o.get("who", 0) == 3, "long_hair": o.get("who", 0) == 3, "anim": "drink"})
	st.cast.khach.hold(1.0, "cup")
	st._join("me", st._me(ME.merged({"at": Vector3(2.0, 0, 0.6), "yaw": -1.7, "anim": "stand"})))
	st.me.set_meta("pose", "stand")
	if light == "dem":
		st._bulb(Vector3(-0.3, 2.05, -0.5))
		st._omni(Vector3(-0.2, 1.9, 0.2), Color("#ffb765"), 1.3, 3.6)
	_row(st, -11.0, PI, light == "dem")
	st._passing(5.4)
	st._shots = [[Vector3(0.55, 1.35, 3.0), Vector3(-0.2, 0.75, -0.1), 46.0], [Vector3(0.0, 1.15, 2.1), Vector3(-0.35, 0.8, -0.4), 42.0], [Vector3(-0.75, 1.3, -1.5), Vector3(1.3, 0.95, 3.5), 54.0]]
#== TetPlants
class_name TetPlants
extends RefCounted
const PINK := [Color("#f7a9c4"), Color("#ef7ba6"), Color("#e2558a"), Color("#fbd0de")]
const GOLD := [Color("#ffd32e"), Color("#ffbf1f"), Color("#ffe36b")]
static var _cache := {}
static var _lv := -1
static var near := false      # đặt sát máy quay: hoa quả tròn trịa, chậu mịn
static func mesh(kind: String, v: int, shared: bool = true) -> ArrayMesh:
	var lite: bool = Gfx.level == 0
	if mini(Gfx.level, 2) != _lv:
		_cache.clear()
		_lv = mini(Gfx.level, 2)
	var key := kind + str(v) + ("" if shared else "k") + ("g" if near else "")
	if not _cache.has(key):
		var k := MeshKit.new()
		k.leaf = MeshKit.new()
		k.detail = 0.6 if lite else (0.8 if _lv == 1 else 1.0)
		var g := RandomNumberGenerator.new()
		g.seed = hash(kind + str(v))
		match kind:
			"dao": _blossom(k, g, PINK, 1.0, 5)
			"canh": _blossom(k, g, PINK, 1.0, 5, false)
			"dao_to": _blossom(k, g, PINK, 1.75, 7)
			"mai": _blossom(k, g, GOLD, 0.95, 5)
			"quat": _kumquat(k, g)
			"cuc": _mums(k, g)
			"xo_hoa": _buckets(k, g)
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, k.packed() if shared else k.to_mesh().surface_get_arrays(0))
		if not k.leaf.is_empty():      # mặt thứ hai: tán lá dán ảnh, vật liệu riêng
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, k.leaf.packed() if shared else k.leaf.to_mesh().surface_get_arrays(0))
		_cache[key] = am
	return _cache[key]
static func put(kit: MeshKit, kind: String, p: Vector3, rng: RandomNumberGenerator, scale: float = 1.0) -> void:
	var m := mesh(kind, rng.randi() % 3, false)
	var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale), p)
	kit.add_arrays(m, xf)
	if m.get_surface_count() > 1 and kit.leaf:
		kit.leaf.add_arrays(m, xf, 1)
static func gem(k: MeshKit, c: Vector3, r: float, col: Color, glow: float = 0.0) -> void:
	if near:
		var c0 := k.detail
		k.detail = 1.0
		if col.s > 0.75 and col.r > 0.8 and col.h < 0.13 and col.h > 0.05:      # quả quất
			k.sq(Transform3D(Basis(), c), Vector3(0.62, 0.68, 0.62) * r, 1.0, col, 12, 7)
		else:      # bông hoa năm cánh
			var b := Basis.from_euler(Vector3(sin(c.x * 47.0) * 0.8, c.z * 31.0, cos(c.y * 71.0) * 0.8))
			for i in 5:
				var a := TAU * i / 5.0
				k.sq(Transform3D(b * Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.35), c + b * Vector3(cos(a), 0.12, sin(a)) * r * 0.45), Vector3(0.40, 0.07, 0.33) * r, 1.0, col.lerp(Color.WHITE, 0.12 * (i % 2)), 7, 3)
			k.sq(Transform3D(b, c + b.y * r * 0.10), Vector3(0.14, 0.12, 0.14) * r, 1.0, Color("#f2c84a"), 6, 3)
		k.detail = c0
		return
	var s := sin(c.x * 91.7 + c.z * 57.3 + c.y * 33.1)      # mỗi nụ nghiêng một kiểu
	var bs := Basis(Vector3(s, 0.6, cos(c.x * 47.0 + c.y * 71.0)).normalized(), s * 3.0).scaled(Vector3.ONE * r)
	var up := bs.y * 0.85
	var ring := [c + bs.x, c + bs.z, c - bs.x, c - bs.z]
	for i in 4:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		k.tri(a, c + up, b, col, glow)
		k.tri(b, c - up, a, col.darkened(0.12), glow)
static func _pot(k: MeshKit, r: float, h: float, col: Color) -> void:
	if near:
		var a := []
		for q in [[0.0, 0.70], [0.04, 0.74], [0.55, 0.92], [0.80, 0.94], [0.82, 1.02], [0.98, 1.03], [1.0, 0.99], [0.97, 0.90], [0.93, 0.88], [0.93, 0.001]]: a.append([q[0] * h, q[1] * r, q[1] * r, 0.0])
		k.khuon = true
		k.loft(Transform3D(), a, col, 34, 0.0, 1.0)
		k.khuon = false
		k.sq(Transform3D(Basis(), Vector3(0, h * 0.92, 0)), Vector3(r * 0.88, 0.02, r * 0.88), 1.0, Color("#4a3a2c"), 20, 4)
		return
	k.cylinder(Vector3.ZERO, r * 0.86, h * 0.8, col, 10)
	k.cylinder(Vector3.UP * h * 0.8, r, h * 0.2, col.lightened(0.12), 10)
	k.cylinder(Vector3.UP * h, r * 0.85, 0.02, Color("#4a3a2c"), 10)
static func _blossom(k: MeshKit, g: RandomNumberGenerator, cols: Array, s: float, arms: int, pot: bool = true) -> void:
	if pot: _pot(k, 0.3 * sqrt(s), 0.42 * sqrt(s), [Color("#7a3e22"), Color("#2f5f8a"), Color("#8c2a22")][g.randi() % 3])
	var t := Transform3D()
	var bark := Color("#4a3328")
	var y0 := 0.42 * sqrt(s) if pot else 0.0
	var p0 := Vector3(0, y0, 0)
	var p1 := Vector3(g.randf_range(-0.18, 0.18), y0 + 0.42 * s, g.randf_range(-0.18, 0.18)) * Vector3(s, 1, s)
	var p2 := Vector3(-p1.x * 0.7, y0 + 0.85 * s, -p1.z * 0.7)
	k.limb(t, p0, p1, 0.055 * s, 0.045 * s, bark, 6)
	k.limb(t, p1, p2, 0.045 * s, 0.028 * s, bark, 6)
	var per: int = [6, 10, 14][_lv]
	for i in arms:
		var a := TAU * i / arms + g.randf_range(-0.3, 0.3)
		var from := p1.lerp(p2, float(i) / arms)
		var to := from + Vector3(cos(a) * g.randf_range(0.35, 0.6), g.randf_range(0.4, 0.8), sin(a) * g.randf_range(0.35, 0.6)) * s
		k.limb(t, from, to, 0.018 * s, 0.008 * s, bark, 4)
		for j in per:
			var q := from.lerp(to, g.randf_range(0.3, 1.08)) + Vector3(g.randf_range(-0.13, 0.13), g.randf_range(-0.1, 0.13), g.randf_range(-0.13, 0.13)) * s
			gem(k, q, g.randf_range(0.045, 0.085) * s * [1.45, 1.15, 1.0][_lv], cols[g.randi() % cols.size()])
		if g.randf() < 0.6:      # lá non
			gem(k, to + Vector3.UP * 0.05, 0.05 * s, Color("#7fae48"))
	if not pot: return
	k.boxp(p1 + Vector3(0.12 * s, 0.05, 0.06), Vector3(0.07, 0.13, 0.015) * s, Color("#d1202a"), g.randf() * 3.0)     # phong bao lì xì
	for j in 7:              # cánh rụng quanh gốc
		var a := g.randf() * TAU
		var d := g.randf_range(0.35, 0.75) * s
		k.boxp(Vector3(cos(a) * d, 0.012, sin(a) * d), Vector3(0.05, 0.012, 0.04), cols[0], a)
static func _kumquat(k: MeshKit, g: RandomNumberGenerator) -> void:
	_pot(k, 0.3, 0.4, [Color("#8c2a22"), Color("#e8e2d2"), Color("#2f5f8a")][g.randi() % 3])
	var leaf := Color("#2f6b34")
	k.cylinder(Vector3.UP * 0.4, 0.04, 0.3, Color("#5a4332"), 5)
	var h := g.randf_range(0.9, 1.15)
	k.tag = 0.9
	for i in 4:              # tán hình tháp
		var f := i / 3.0
		k.sq(Transform3D(Basis(), Vector3(0, 0.72 + f * h, 0)), Vector3(lerpf(0.36, 0.1, f), 0.22, lerpf(0.36, 0.1, f)), 1.0, Color(leaf.darkened(0.45), 0.5), 8, 4)
	k.tag = 0.0
	for i in [44, 70, 96][_lv]:
		var f: float = (i + g.randf()) / [44.0, 70.0, 96.0][_lv]
		var a: float = i * 2.4 + g.randf()
		var d := Vector3(cos(a), g.randf_range(-0.1, 0.7), sin(a)).normalized()
		var rr := lerpf(0.42, 0.06, pow(f, 1.2))
		k.leaf.card(Vector3(cos(a) * rr, 0.6 + f * (h + 0.22), sin(a) * rr), d, lerpf(0.17, 0.11, f), 1.0, 1.0, Color("#4f7a3c"), 0.6 + f * h, g)
	for i in [14, 24, 34][_lv]:
		var f := g.randf()
		var a := g.randf() * TAU
		var r := lerpf(0.52, 0.17, f)
		gem(k, Vector3(cos(a) * r, 0.66 + f * h, sin(a) * r), 0.052, Color("#f58f14").lerp(Color("#ffb52e"), g.randf()))
	for i in 3:
		var a := g.randf() * TAU
		k.boxp(Vector3(cos(a) * 0.42, 0.9 + i * 0.2, sin(a) * 0.42), Vector3(0.08, 0.15, 0.015), Color("#d1202a"), -a + PI * 0.5)
static func _mums(k: MeshKit, g: RandomNumberGenerator) -> void:
	_pot(k, 0.2, 0.26, Color("#8a4a2a"))
	k.sq(Transform3D(Basis(), Vector3(0, 0.42, 0)), Vector3(0.27, 0.2, 0.27), 1.0, Color("#3f7a35"), 8, 4)
	var cols: Array = [GOLD, [Color("#c8432f"), Color("#e2662f")], [Color("#ffffff"), Color("#fff3c4")]][g.randi() % 3]
	for i in [10, 16, 22][_lv]:
		var a := g.randf() * TAU
		var e := g.randf_range(0.15, 1.35)
		gem(k, Vector3(cos(a) * cos(e) * 0.28, 0.44 + sin(e) * 0.22, sin(a) * cos(e) * 0.28), 0.062, cols[g.randi() % cols.size()])
static func _buckets(k: MeshKit, g: RandomNumberGenerator) -> void:
	var kinds := [[Color("#e8344e"), 0.85], [Color("#f7d046"), 0.55], [Color("#9a6bd1"), 0.6], [Color("#ffffff"), 0.55], [Color("#f28fb0"), 0.7], [Color("#e2432a"), 0.5]]
	for b in 3:
		var o := Vector3((b - 1) * 0.42, 0, g.randf_range(-0.08, 0.08))
		k.cylinder(o, 0.16, 0.34, [Color("#2c7bd6"), Color("#3a3a3a"), Color("#c9ced2")][g.randi() % 3], 8)
		var kd: Array = kinds[g.randi() % kinds.size()]
		k.cylinder(o + Vector3.UP * 0.3, 0.12, float(kd[1]) * 0.45, Color("#4d8a3c"), 6)
		for i in [6, 10, 14][_lv]:
			var a := g.randf() * TAU
			var r := g.randf() * 0.2
			gem(k, o + Vector3(cos(a) * r, 0.34 + float(kd[1]) * g.randf_range(0.42, 0.75), sin(a) * r), 0.06, (kd[0] as Color).lerp(Color.WHITE, g.randf() * 0.18))
#== Props
class_name Props
extends RefCounted
const BIKE_COLS := [Color("#b3202a"), Color("#1d1d1f"), Color("#e8e6e0"), Color("#2a4f9a"), Color("#6d6f73"), Color("#8a1f3c"), Color("#3c6e4f")]
const SHIRT := [Color("#c0392b"), Color("#2c6fbb"), Color("#f1c40f"), Color("#e67e22"), Color("#7f8c8d"), Color("#16a085"), Color("#8e44ad"), Color("#ecf0f1"), Color("#34495e")]
const PANTS := [Color("#2d3436"), Color("#34495e"), Color("#5d4037"), Color("#1e3799"), Color("#636e72")]
const SKIN := [Color("#e0b48f"), Color("#d39f78"), Color("#c68b63"), Color("#e8c3a0")]
static func parked_bike(kit: MeshKit, p: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, yaw)
	var col: Color = BIKE_COLS[rng.randi() % BIKE_COLS.size()]
	if kit.mid:
		kit.mid.add_arrays(_parked_low(col), Transform3D(b, p))
	kit.low("near").add_arrays(_parked(col), Transform3D(b, p))
static var _parked_cache := {}
static var _low_cache := {}
static func _parked_low(col: Color) -> ArrayMesh:
	if not _low_cache.has(col):
		var k := MeshKit.new()
		var t := Transform3D(Basis(Vector3(0, 0, 1), 0.09), Vector3.ZERO)
		var dk := Color("#1b1b1d")
		for z in [0.6, -0.56]:
			k.limb(t, Vector3(-0.04, 0.25, z), Vector3(0.04, 0.25, z), 0.25, 0.25, dk, 7)
		k.box(t * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.55, -0.4)), Vector3(0.22, 0.26, 0.8), col)
		k.box(t * Transform3D(Basis(), Vector3(0, 0.74, -0.33)), Vector3(0.2, 0.09, 0.72), Color("#26211f"))
		k.box(t * Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 0.66, 0.42)), Vector3(0.24, 0.6, 0.09), col)
		k.box(t * Transform3D(Basis(), Vector3(0, 0.98, 0.42)), Vector3(0.54, 0.06, 0.08), dk)
		_low_cache[col] = k.to_mesh()
	return _low_cache[col]
static func _parked(col: Color) -> ArrayMesh:
	if not _parked_cache.has(col):
		var k := MeshKit.new()
		var t := Transform3D()
		var hi := Gfx.level >= 2
		var dk := Color("#1b1b1d")
		t = Transform3D(Basis(Vector3(0, 0, 1), 0.09), Vector3.ZERO)      # nghiêng trên chân chống
		for z in [0.6, -0.56]:
			k.wheel(t, Vector3(0, 0.25, z), 0.25, 0.075, dk, 18 if hi else 11, Color("#8d9196"))
		k.sq(t * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.56, -0.4)), Vector3(0.13, 0.15, 0.45), 0.72, col, 14 if hi else 9, 8 if hi else 5)
		k.sq(t * Transform3D(Basis(), Vector3(0, 0.36, 0.0)), Vector3(0.12, 0.05, 0.3), 0.6, col.darkened(0.45), 8, 4)
		k.sq(t * Transform3D(Basis(Vector3.RIGHT, 0.04), Vector3(0, 0.74, -0.33)), Vector3(0.115, 0.055, 0.4), 0.7, Color("#26211f"), 9, 4)
		k.sq(t * Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 0.62, 0.4)), Vector3(0.155, 0.3, 0.05), 0.72, col, 9, 5)
		k.sq(t * Transform3D(Basis(), Vector3(0, 0.46, 0.6)), Vector3(0.055, 0.08, 0.2), 0.8, col, 7, 4)
		for s in [-1.0, 1.0]:
			k.limb(t, Vector3(0.05 * s, 0.26, 0.6), Vector3(0.05 * s, 0.82, 0.46), 0.018, 0.02, Color("#9a9da1"), 4)
			k.limb(t, Vector3(0.05 * s, 0.96, 0.44), Vector3(0.29 * s, 0.98, 0.36), 0.016, 0.022, dk, 4)
			k.sq(t * Transform3D(Basis(), Vector3(0.25 * s, 1.17, 0.42)), Vector3(0.05, 0.032, 0.012), 0.8, dk, 5, 3)
		k.sq(t * Transform3D(Basis(), Vector3(0, 0.93, 0.45)), Vector3(0.1, 0.075, 0.09), 0.8, col, 8, 4)
		k.sq(t * Transform3D(Basis(), Vector3(0, 0.93, 0.53)), Vector3(0.06, 0.042, 0.025), 0.8, Color("#eef0ea"), 6, 3)
		k.limb(t, Vector3(0.13, 0.3, -0.2), Vector3(0.15, 0.36, -0.72), 0.03, 0.045, Color("#85888c"), 5)
		k.sq(t * Transform3D(Basis(), Vector3(0, 0.62, -0.84)), Vector3(0.07, 0.035, 0.02), 0.7, Color("#b3262a"), 5, 3)
		_parked_cache[col] = k.to_mesh()
	return _parked_cache[col]
static var _person_cache := {}
static func person(kit: MeshKit, p: Vector3, yaw: float, rng: RandomNumberGenerator, sitting: bool = false, hat: String = "", step: float = -1.0) -> void:
	var v := rng.randi() % 16
	var key := "%d|%s|%s|%.3f" % [v, sitting, hat, step]
	if not _person_cache.has(key):
		var o := Figure.look(v / 2, v % 2 == 1)
		if hat == "non":        # các bà, các cô bán hàng: áo bà ba hoặc áo len, tóc búi
			o = Figure.look([6, 2, 0, 6][v % 4], true)
			o.merge({"wear": "thun", "cut": "bui", "low": "quan", "pants": Color("#2a2426"), "shirt": [Color("#6b5a78"), Color("#8a4a4a"), Color("#4d6b5a"), Color("#a07a4a")][v % 4], "non": true, "scarf": null}, true)
		o.q = 6
		if step >= 0.0:
			o.pose = "walk"
			o.step = step
		elif sitting:
			o.pose = "stool"
		var pair := []
		for dt in [0.8 if Gfx.level > 0 else 0.5, 0.3]:
			var k := MeshKit.new()
			k.detail = dt
			o.q = 6 if dt > 0.4 else 3
			Figure.add(k, Transform3D(), o)
			pair.append(k.to_mesh())
		_person_cache[key] = pair
	if sitting:
		p.y -= 0.06
		yaw += PI      # chỗ gọi cũ đặt người ngồi quay lưng lại
	var xf := Transform3D(Basis(Vector3.UP, yaw), p)
	if kit.mid:
		kit.mid.add_arrays(_person_cache[key][1], xf)
	kit.low("near").add_arrays(_person_cache[key][0], xf)
static func tea_stall(kit: MeshKit, p: Vector3, rng: RandomNumberGenerator) -> void:
	var stool := Color("#d6342b") if rng.randf() < 0.6 else Color("#2c7bd6")
	stool_at(kit, p, 0.27, 0.42, Color("#4a6fa5"))
	for k in rng.randi_range(2, 4):
		var a := TAU * k / 4.0 + rng.randf() * 0.3
		var q := p + Vector3(cos(a) * 0.75, 0, sin(a) * 0.75)
		stool_at(kit, q, 0.15, 0.3, stool)
		if rng.randf() < 0.5:
			person(kit, q + Vector3.UP * 0.05, a + PI * 0.5, rng, true)
	kit.cylinder(p + Vector3(0, 0.4, 0), 0.08, 0.2, Color("#d9cfa0"), 5)
static func vendor(kit: MeshKit, p: Vector3, yaw: float, rng: RandomNumberGenerator, step: float = -1.0) -> void:
	person(kit, p, yaw, rng, false, "non", step)
	vendor_goods(kit, p, yaw, rng.randi() % 4)
static func vendor_goods(kit: MeshKit, p: Vector3 = Vector3.ZERO, yaw: float = 0.0, v: int = 0) -> void:
	var b := Basis(Vector3.UP, yaw)
	kit.box(Transform3D(b, p + Vector3.UP * 1.35), Vector3(0.05, 0.05, 1.9), Color("#8a6a3a"))
	var goods: Color = [Color("#e9c46a"), Color("#f4a261"), Color("#9bc53d"), Color("#e76f51")][v]
	for s in [-1.0, 1.0]:
		var q := p + b * Vector3(0, 0, 0.9 * s)
		kit.cylinder(q + Vector3.UP * 0.35, 0.3, 0.32, Color("#b08a4a"), 6)
		kit.blob(q + Vector3.UP * 0.75, 0.26, goods)
static func tet_plant(kit: MeshKit, p: Vector3, rng: RandomNumberGenerator) -> void:
	TetPlants.put(kit, ["dao", "quat", "dao", "quat", "cuc", "mai"][rng.randi() % 6], p, rng)
static func flower_bike(kit: MeshKit, p: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, yaw)
	var frame := Color("#3a3a3a")
	kit.box(Transform3D(b, p + b * Vector3(0, 0.35, 0.55)), Vector3(0.05, 0.62, 0.62), frame)
	kit.box(Transform3D(b, p + b * Vector3(0, 0.35, -0.55)), Vector3(0.05, 0.62, 0.62), frame)
	kit.box(Transform3D(b, p + b * Vector3(0, 0.7, 0)), Vector3(0.05, 0.05, 1.1), frame)
	kit.box(Transform3D(b, p + b * Vector3(0, 0.85, -0.45)), Vector3(0.7, 0.08, 0.7), Color("#8a6a3a"))
	for k in 14:
		var q := p + b * Vector3(rng.randf_range(-0.45, 0.45), rng.randf_range(0.95, 1.6), rng.randf_range(-0.85, -0.05))
		var c: Color = [Color("#f28fb0"), Color("#f7d046"), Color("#ffffff"), Color("#e2432a"), Color("#c06bd6")][rng.randi() % 5]
		kit.blob(q, 0.13, c)
static func bus(kit: MeshKit, p: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, yaw)
	var col: Color = [Color("#f4f1ea"), Color("#e24a33"), Color("#2b6cb0"), Color("#f0b429")][rng.randi() % 4]
	kit.box(Transform3D(b, p + Vector3.UP * 1.75), Vector3(2.5, 3.0, 11.0), col)
	kit.box(Transform3D(b, p + b * Vector3(0, 2.2, 0)), Vector3(2.55, 1.0, 10.0), Color("#2c3e50"), 0.4)
	for z in [-3.8, 3.8]:
		for s in [-1.0, 1.0]:
			kit.box(Transform3D(b, p + b * Vector3(1.2 * s, 0.45, z)), Vector3(0.3, 0.9, 0.9), Color("#151515"))
static func stool_at(kit: MeshKit, p: Vector3, r: float, h: float, col: Color) -> void:
	var t := Transform3D(Basis(), p)
	kit.loft(t, [[0.0, r, r, 0.0], [h * 0.86, r * 0.8, r * 0.8, 0.0], [h * 0.88, r * 0.96, r * 0.96, 0.0], [h * 0.97, r * 0.96, r * 0.96, 0.0], [h, r * 0.86, r * 0.86, 0.0], [h * 0.985, 0.005, 0.005, 0.0]], col, 12)
#== Models
class_name Models
extends RefCounted
static var _cache := {}
static var detail := 1.0          # xe trong dòng xe dựng ít mặt hơn xe của mình
static func scooter(body: Color, with_rider: bool = true, rider_shirt: Color = Color("#2c6fbb"), helmet: Color = Color("#d9d9d9"), passenger: bool = false, pass_shirt: Color = Color("#c0392b"), pass_female: bool = false, rider_female: bool = false) -> ArrayMesh:
	var key := str(detail) + str(pass_female) + str(rider_female) + "%s|%s|%s|%s|%s|%s" % [body.to_html(), with_rider, rider_shirt.to_html(), helmet.to_html(), passenger, pass_shirt.to_html()]
	if _cache.has(key):
		return _cache[key]
	var k := MeshKit.new()
	k.detail = detail
	var dark := Color("#1a1a1a")
	var chrome := Color("#b9bcc0")
	var t := Transform3D()
	if detail >= 0.7:      # nhìn gần
		FineModels.scooter(k, body)
	else:
		for z in [0.68, -0.62]:
			k.wheel(t, Vector3(0, 0.29, z), 0.29, 0.1, dark, 18, chrome)
		for s in [-1.0, 1.0]:
			k.limb(t, Vector3(0.075 * s, 0.3, 0.68), Vector3(0.075 * s, 0.86, 0.5), 0.024, 0.028, chrome, 6)
			k.sq(Transform3D(Basis(), Vector3(0.2 * s, 0.4, 0.22)), Vector3(0.09, 0.022, 0.13), 0.6, dark, 6, 4)
		k.limb(t, Vector3(0.17, 0.36, -0.2), Vector3(0.19, 0.42, -0.85), 0.045, 0.062, Color("#77797d"), 9)
		k.sq(Transform3D(Basis(), Vector3(0, 0.47, 0.7)), Vector3(0.075, 0.14, 0.26), 0.8, body, 9, 5)
		k.sq(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.62, -0.38)), Vector3(0.18, 0.2, 0.52), 0.68, body, 14, 7)
		k.sq(Transform3D(Basis(), Vector3(0, 0.43, -0.12)), Vector3(0.13, 0.13, 0.3), 0.7, Color("#4a4c50"), 9, 5)
		k.sq(Transform3D(Basis(), Vector3(0, 0.44, 0.24)), Vector3(0.15, 0.06, 0.32), 0.6, body.darkened(0.3), 10, 4)
		k.sq(Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 0.74, 0.5)), Vector3(0.19, 0.36, 0.08), 0.72, body, 14, 7)
		k.sq(Transform3D(Basis(Vector3.RIGHT, 0.05), Vector3(0, 0.85, -0.34)), Vector3(0.145, 0.075, 0.5), 0.7, Color("#231e1c"), 12, 5)
		k.limb(t, Vector3(-0.1, 0.88, -0.86), Vector3(0.1, 0.88, -0.86), 0.022, 0.022, chrome, 6)
		k.sq(Transform3D(Basis(), Vector3(0, 1.05, 0.56)), Vector3(0.15, 0.1, 0.13), 0.75, body, 12, 6)
		k.sq(Transform3D(Basis(), Vector3(0, 1.04, 0.665)), Vector3(0.09, 0.055, 0.04), 0.75, Color("#fff6d8"), 10, 5, 1.0)
		for s in [-1.0, 1.0]:
			k.limb(t, Vector3(0.06 * s, 1.1, 0.54), Vector3(0.33 * s, 1.12, 0.48), 0.02, 0.026, dark, 6)
			k.limb(t, Vector3(0.22 * s, 1.12, 0.52), Vector3(0.29 * s, 1.34, 0.54), 0.01, 0.01, dark, 5)
			k.sq(Transform3D(Basis(), Vector3(0.31 * s, 1.38, 0.54)), Vector3(0.065, 0.045, 0.016), 0.8, dark, 8, 4)
			k.sq(Transform3D(Basis(), Vector3(0.31 * s, 1.38, 0.526)), Vector3(0.053, 0.034, 0.008), 0.8, Color("#c9d8e4"), 8, 4)
		k.sq(Transform3D(Basis(), Vector3(0, 0.71, -0.88)), Vector3(0.1, 0.045, 0.03), 0.7, Color("#ff3030"), 8, 4, 1.0)
		k.sq(Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 0.52, -0.92)), Vector3(0.09, 0.07, 0.01), 0.4, Color("#f4f4ee"), 6, 4)
	if with_rider:
		var rd := Figure.dress(rider_shirt, rider_female)
		rd.merge({"pose": "ride", "helmet": helmet, "mask": helmet.v < 0.5 or rider_female, "q": 8, "low": "quan"}, true)
		if not rider_female: rd.merge({"wear": "khoac" if rider_shirt.v > 0.75 else rd.wear, "under": Color("#2a2d33"), "pants": Color("#2d3440"), "cut": "ngan"}, true)
		Figure.add(k, t, rd)
	if passenger:
		var ps := Figure.dress(pass_shirt, pass_female)
		ps.merge({"pose": "back", "helmet": Color("#f0f0f0"), "q": 8}, true)
		Figure.add(k, t, ps)
	var m := k.to_mesh()
	_cache[key] = m
	return m
static func car(body: Color) -> ArrayMesh:
	var key := "car|%s|%s" % [detail, body.to_html()]
	if _cache.has(key):
		return _cache[key]
	var k := MeshKit.new()
	k.detail = detail
	FineModels.car(k, body)
	var m := k.to_mesh()
	_cache[key] = m
	return m
static func bus_mesh() -> ArrayMesh:
	if _cache.has("bus"):
		return _cache["bus"]
	var k := MeshKit.new()
	k.detail = detail
	k.sq(Transform3D(Basis(), Vector3(0, 1.72, 0)), Vector3(1.25, 1.46, 5.25), 0.16, Color("#2e8b57"), 24, 12)
	k.boxp(Vector3(0, 2.2, 0), Vector3(2.53, 0.95, 9.3), Color("#2c3e50"), 0.0, 0.4)
	for i in 7:
		k.boxp(Vector3(0, 2.2, -4.0 + i * 1.33), Vector3(2.56, 0.98, 0.09), Color("#2e8b57"))
	k.boxp(Vector3(0, 0.75, 0), Vector3(2.53, 0.24, 10.0), Color("#f2c14e"))
	k.boxp(Vector3(0, 2.1, 5.24), Vector3(2.1, 1.2, 0.04), Color("#2c3e50"), 0.0, 0.4)
	for z in [3.6, -3.6]:
		for s in [-1.0, 1.0]:
			k.wheel(Transform3D(), Vector3(1.13 * s, 0.46, z), 0.46, 0.28, Color("#151515"), 18)
	var m := k.to_mesh()
	_cache["bus"] = m
	return m
static func tet_bike(dao: bool) -> ArrayMesh:
	var key := "tet|" + str(dao)
	if _cache.has(key):
		return _cache[key]
	var k := MeshKit.new()
	k.detail = detail
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var base := scooter(Color("#6d6f73"), true, Color("#7f5a3a"), Color("#d8c27a"))
	var a := base.surface_get_arrays(0)
	k.v = a[Mesh.ARRAY_VERTEX]
	k.n = a[Mesh.ARRAY_NORMAL]
	k.c = a[Mesh.ARRAY_COLOR]
	k.uv = a[Mesh.ARRAY_TEX_UV]
	k.boxp(Vector3(0, 0.95, -0.85), Vector3(0.9, 0.08, 0.7), Color("#8a6a3a"))
	if dao:
		k.boxp(Vector3(0, 1.8, -0.85), Vector3(0.09, 1.7, 0.09), Color("#4b3426"))
		for i in 16:
			k.blob(Vector3(rng.randf_range(-0.85, 0.85), rng.randf_range(1.6, 3.0), -0.85 + rng.randf_range(-0.6, 0.6)), rng.randf_range(0.2, 0.32), Color("#f28fb0").lerp(Color("#e85d8f"), rng.randf()))
	else:
		k.cylinder(Vector3(0, 0.98, -0.85), 0.32, 0.45, Color("#7a3e22"), 7)
		k.blob(Vector3(0, 2.1, -0.85), 0.85, Color("#3e7d3a"))
		for i in 18:
			var an := rng.randf() * TAU
			k.blob(Vector3(cos(an) * 0.68, 1.6 + rng.randf() * 0.95, -0.85 + sin(an) * 0.68), 0.09, Color("#f39c12"))
	var m := k.to_mesh()
	_cache[key] = m
	return m
static func tricycle() -> ArrayMesh:
	if _cache.has("bagac"):
		return _cache["bagac"]
	var k := MeshKit.new()
	k.detail = detail
	var a := scooter(Color("#2a4f9a"), true, Color("#5b6b4a"), Color("#e8e8e8")).surface_get_arrays(0)
	k.v = a[Mesh.ARRAY_VERTEX]
	k.n = a[Mesh.ARRAY_NORMAL]
	k.c = a[Mesh.ARRAY_COLOR]
	k.uv = a[Mesh.ARRAY_TEX_UV]
	k.boxp(Vector3(0, 0.62, -1.75), Vector3(1.5, 0.12, 1.9), Color("#6e7a86"))
	for s in [-1.0, 1.0]:
		k.wheel(Transform3D(), Vector3(0.82 * s, 0.34, -1.75), 0.34, 0.12, Color("#151515"))
		k.boxp(Vector3(0.74 * s, 0.85, -1.75), Vector3(0.05, 0.35, 1.9), Color("#3f6e9a"))
	k.boxp(Vector3(-0.3, 1.5, -2.1), Vector3(0.7, 1.65, 0.65), Color("#eef1f2"))
	k.boxp(Vector3(0.35, 1.0, -1.4), Vector3(0.6, 0.6, 0.6), Color("#b5793f"))
	k.boxp(Vector3(0.35, 1.45, -1.9), Vector3(0.5, 0.3, 0.8), Color("#c0392b"))
	var m := k.to_mesh()
	_cache["bagac"] = m
	return m
#== FineModels
class_name FineModels
extends RefCounted
const PAINT := 1.4      # sơn bóng, kim loại mạ: phản chiếu trời (city.gdshader, room_dyn.gdshader)
const RUBBER := Color("#1b1b1d")
const PLASTIC := Color("#26272a")
const CHROME := Color("#c3c7cb")
const LOCAL_UP := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))      # vỏ dựng theo chiều cao
static func hull(k: MeshKit, xf: Transform3D, secs: Array, e: float, col: Color, seg: int = 26, sub: int = 4) -> void:
	seg = maxi(8, roundi(seg * k.detail))
	sub = maxi(1, roundi(sub * k.detail))
	var rows := []
	var S := (secs.size() - 1) * sub
	for i in S + 1:
		var f := float(i) / sub
		var a := mini(int(f), secs.size() - 2)
		var p := []
		for c in 4: p.append(cubic_interpolate(secs[a][c], secs[a + 1][c], secs[maxi(a - 1, 0)][c], secs[mini(a + 2, secs.size() - 1)][c], f - a))
		var r := PackedVector3Array()
		for j in seg:
			var an := TAU * j / seg
			r.append(Vector3(maxf(p[2], 0.0) * MeshKit._pw(cos(an), e), p[1] + maxf(p[3], 0.0) * MeshKit._pw(sin(an), e), p[0]))
		rows.append(r)
	var nr := []
	for i in S + 1:
		var q := PackedVector3Array()
		for j in seg:
			var du: Vector3 = rows[i][(j + 1) % seg] - rows[i][(j + seg - 1) % seg]
			var dv: Vector3 = rows[mini(i + 1, S)][j] - rows[maxi(i - 1, 0)][j]
			var o: Vector3 = du.cross(dv)
			q.append((xf.basis * (o.normalized() if o.length() > 1e-9 else Vector3(0, 0, -1.0 if i == 0 else 1.0))).normalized())
		nr.append(q)
	var flip: bool = secs[-1][0] < secs[0][0]
	for i in S:
		for j in seg:
			var j2 := (j + 1) % seg
			var A: Vector3 = xf * rows[i][j]
			var B: Vector3 = xf * rows[i][j2]
			var C: Vector3 = xf * rows[i + 1][j2]
			var D: Vector3 = xf * rows[i + 1][j]
			var s := -1.0 if flip else 1.0
			k._smooth(A, B, C, nr[i][j] * s, nr[i][j2] * s, nr[i + 1][j2] * s, col, 0.0)
			k._smooth(A, C, D, nr[i][j] * s, nr[i + 1][j2] * s, nr[i + 1][j] * s, col, 0.0)
	for w in [[0, -1.0], [S, 1.0]]:      # bịt hai đầu
		var n := (xf.basis * Vector3(0, 0, w[1] * (-1.0 if flip else 1.0))).normalized()
		var m := Vector3.ZERO
		for p in rows[w[0]]: m += p / seg
		for j in seg: k._smooth(xf * m, xf * rows[w[0]][j], xf * rows[w[0]][(j + 1) % seg], n, n, n, col, 0.0)
static func lathe(k: MeshKit, xf: Transform3D, pr: Array, col: Color, seg: int = 28) -> void:
	var a := []
	for p in pr: a.append([p[0], p[1], p[1], 0.0])
	k.khuon = true
	k.loft(xf, a, col, seg, 0.0, 1.0)
	k.khuon = false
static func wheel(k: MeshKit, o: Vector3, r: float, w: float, spokes: int, rim: Color, disc: float, face: float = 0.0) -> void:
	var xf := Transform3D(Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)), o)
	var h := w * 0.5
	var ri := r * 0.70
	k.tag = 0.0
	lathe(k, xf, [[-h * 0.72, ri], [-h * 0.98, r * 0.80], [-h * 0.92, r * 0.92], [-h * 0.55, r * 0.985], [0.0, r], [h * 0.55, r * 0.985], [h * 0.92, r * 0.92], [h * 0.98, r * 0.80], [h * 0.72, ri]], RUBBER, 34)
	k.tag = PAINT
	lathe(k, xf, [[h * 0.74, ri * 1.02], [h * 0.70, ri * 0.93], [h * 0.35, ri * 0.90], [-h * 0.35, ri * 0.90], [-h * 0.70, ri * 0.93], [-h * 0.74, ri * 1.02]], rim, 34)
	lathe(k, xf, [[-h * 0.95, 0.001], [-h * 0.95, r * 0.13], [-h * 0.6, r * 0.18], [h * 0.6, r * 0.18], [h * 0.95, r * 0.13], [h * 0.95, 0.001]], rim.darkened(0.15), 16)
	for i in spokes:
		var a := TAU * i / spokes
		for d: float in [-0.13, 0.13]:
			k.limb(Transform3D(Basis(), o + Vector3(face, 0, 0)), Vector3(0, cos(a) * r * 0.15, sin(a) * r * 0.15), Vector3(0, cos(a + d) * ri * 0.93, sin(a + d) * ri * 0.93), r * 0.036, r * 0.030, rim, 6)
	if disc != 0.0:
		var x := (h * 1.05) * disc
		lathe(k, xf, [[x - 0.003, 0.001], [x - 0.003, r * 0.42], [x + 0.003, r * 0.42], [x + 0.003, 0.001]], Color("#9da2a7"), 24)
		k.tag = 0.0
		k.sq(Transform3D(Basis(), o + Vector3(x, r * 0.36, -r * 0.22)), Vector3(0.018, r * 0.13, r * 0.10), 0.5, Color("#3a3c40"), 9, 5)
	k.tag = 0.0
static func fender(k: MeshKit, o: Vector3, r: float, w: float, a0: float, a1: float, col: Color, tag: float) -> void:
	k.tag = tag
	var nu := 8
	var nv := 14
	var P := func(i: int, j: int, out: float) -> Vector3:
		var u := -1.0 + 2.0 * i / nu
		var a := lerpf(a0, a1, float(j) / nv)
		var rr := r + 0.030 * sqrt(maxf(0.0, 1.0 - u * u * 0.92)) + out
		return o + Vector3(u * w * (1.0 - 0.25 * pow(absf(float(j) / nv * 2.0 - 1.0), 4.0)), cos(a) * rr, sin(a) * rr)
	for sd: float in [1.0, -1.0]:
		var out := 0.0 if sd > 0.0 else -0.005
		for i in nu:
			for j in nv:
				var q := []
				for g in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					var p: Vector3 = P.call(g[0], g[1], out)
					var u: float = -1.0 + 2.0 * g[0] / nu
					var d := (p - o) * Vector3(0, 1, 1)
					q.append([p, (d.normalized() + Vector3(u * 1.1, 0, 0)).normalized() * sd])
				k._smooth(q[0][0], q[1][0], q[2][0], q[0][1], q[1][1], q[2][1], col if sd > 0.0 else col.darkened(0.6), 0.0)
				k._smooth(q[0][0], q[2][0], q[3][0], q[0][1], q[2][1], q[3][1], col if sd > 0.0 else col.darkened(0.6), 0.0)
	k.tag = 0.0
static func plate(k: MeshKit, xf: Transform3D, w: float, h: float, seed_: int, two: bool) -> void:
	k.sq(xf, Vector3(w, h, 0.004), 0.25, Color("#f4f4ee"), 14, 5)
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	for r in (2 if two else 1):
		var n := 4 if two and r == 0 else 5
		var cy := (h * 0.42 if r == 0 else -h * 0.36) if two else 0.0
		var ch := h * (0.26 if two else 0.52)
		for i in n:
			var c := xf * Transform3D(Basis(), Vector3((i - (n - 1) * 0.5) * w * 0.34 * (1.0 if two else 1.05), cy, 0.0052))
			var cw := w * 0.105
			var on: int = [0x77, 0x12, 0x5d, 0x5b, 0x3a, 0x6b, 0x6f, 0x52, 0x7f, 0x7b][g.randi() % 10]
			for b in [[0x40, 0, 1, 1], [0x20, -1, 0.5, 0], [0x10, 1, 0.5, 0], [0x08, 0, 0, 1], [0x04, -1, -0.5, 0], [0x02, 1, -0.5, 0], [0x01, 0, -1, 1]]:
				if on & b[0] == 0: continue
				k.box(c * Transform3D(Basis(), Vector3(b[1] * cw * 0.8, b[2] * ch * 0.85, 0)), Vector3(cw * 1.9 if b[3] else cw * 0.42, ch * 0.24 if b[3] else ch * 1.0, 0.0012), Color("#1c1c20"))
static var _xe := {}
static var bo_banh := false      # tools/rust/xuat.gd: thân xe không bánh, để bản Rust tự quay bánh
static func scooter(k: MeshKit, body: Color) -> void:
	var key := "%.2f|%s" % [k.detail, body.to_html()]
	if not _xe.has(key):
		var b := MeshKit.new()
		b.detail = k.detail
		_scooter(b, body)
		_xe[key] = b.to_mesh()
	k.add_arrays(_xe[key])
static func _scooter(k: MeshKit, body: Color) -> void:
	var keep := k.detail
	k.detail = 0.8 if keep > 1.0 else keep      # xe của mình cách máy quay mấy mét: đỡ một phần ba số mặt
	var t := Transform3D()
	var F := Vector3(0, 0.29, 0.68)
	var R := Vector3(0, 0.29, -0.62)
	var alloy := Color("#8f959b") if body.v > 0.3 else Color("#b9a26a")
	if not bo_banh:
		wheel(k, F, 0.29, 0.095, 5, alloy, 1.0)
		wheel(k, R, 0.29, 0.115, 5, alloy, 0.0)
	fender(k, F, 0.305, 0.072, -0.95, 0.95, body, PAINT)
	fender(k, R, 0.315, 0.070, -1.35, 0.35, PLASTIC, 0.0)
	k.tag = PAINT
	for s: float in [-1.0, 1.0]:
		k.limb(t, Vector3(0.074 * s, 0.29, 0.68), Vector3(0.074 * s, 0.50, 0.615), 0.024, 0.022, Color("#5b5f64"), 10)
		k.limb(t, Vector3(0.074 * s, 0.50, 0.615), Vector3(0.066 * s, 0.80, 0.52), 0.016, 0.016, CHROME, 10)
		k.limb(t, Vector3(0.108 * s, 0.31, -0.66), Vector3(0.118 * s, 0.62, -0.58), 0.011, 0.011, CHROME, 8)
		for i in 8:
			var c := Vector3(0.110 * s, 0.36, -0.648).lerp(Vector3(0.117 * s, 0.57, -0.592), i / 7.0)
			lathe(k, Transform3D(Basis(Vector3.RIGHT, 0.25), c), [[-0.008, 0.012], [-0.004, 0.025], [0.004, 0.025], [0.008, 0.012]], Color("#c23a2c") if body.h > 0.1 or body.s < 0.3 else Color("#d8dadc"), 12)
	k.tag = 0.0
	hull(k, t, [[-0.72, 0.36, 0.055, 0.05], [-0.50, 0.36, 0.105, 0.085], [-0.22, 0.37, 0.120, 0.095], [0.05, 0.36, 0.115, 0.06], [0.34, 0.37, 0.10, 0.045]], 0.7, Color("#3c3e42"), 20)
	for i in 5: k.sq(Transform3D(Basis(), Vector3(-0.122, 0.33 + i * 0.022, -0.32)), Vector3(0.012, 0.005, 0.085), 0.5, Color("#6b6f74"), 8, 3)
	k.sq(Transform3D(Basis(), Vector3(-0.135, 0.33, -0.55)), Vector3(0.030, 0.075, 0.17), 0.6, Color("#5a5e63"), 16, 7)
	k.tag = PAINT
	hull(k, t, [[-0.02, 0.45, 0.16, 0.035], [0.10, 0.435, 0.175, 0.035], [0.26, 0.435, 0.175, 0.035], [0.40, 0.46, 0.165, 0.045]], 0.55, body.darkened(0.28), 24)
	k.tag = 0.0
	k.sq(Transform3D(Basis(), Vector3(0, 0.472, 0.17)), Vector3(0.150, 0.006, 0.145), 0.3, PLASTIC, 18, 4)
	for i in 7: k.sq(Transform3D(Basis(), Vector3(0, 0.479, 0.06 + i * 0.037)), Vector3(0.130, 0.004, 0.006), 0.6, Color("#3a3b3f"), 8, 3)
	k.tag = PAINT
	var up := Transform3D(LOCAL_UP, Vector3.ZERO)
	hull(k, up, [[0.42, -0.425, 0.10, 0.030], [0.50, -0.455, 0.165, 0.050], [0.66, -0.500, 0.205, 0.062], [0.82, -0.520, 0.200, 0.066], [0.95, -0.540, 0.150, 0.070], [1.02, -0.550, 0.10, 0.060]], 0.72, body, 30)
	hull(k, up, [[0.56, -0.543, 0.030, 0.014], [0.68, -0.558, 0.070, 0.016], [0.82, -0.580, 0.082, 0.018], [0.92, -0.596, 0.050, 0.016]], 0.8, body.darkened(0.55), 18)
	k.sq(Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0.755, 0.590)), Vector3(0.022, 0.022, 0.006), 1.0, CHROME, 14, 5)
	k.tag = 0.0
	hull(k, up, [[0.52, -0.402, 0.12, 0.012], [0.70, -0.432, 0.165, 0.014], [0.90, -0.462, 0.135, 0.014]], 0.6, PLASTIC, 18)      # lòng yếm, hốc để đồ
	k.sq(Transform3D(Basis(), Vector3(0, 0.80, 0.428)), Vector3(0.020, 0.012, 0.018), 0.7, CHROME, 8, 4)      # móc treo
	for s: float in [-1.0, 1.0]:      # xi nhan trước
		k.sq(Transform3D(Basis(Vector3.UP, 0.55 * s) * Basis(Vector3.BACK, -0.35 * s), Vector3(0.150 * s, 0.86, 0.565)), Vector3(0.036, 0.016, 0.014), 0.8, Color("#ff9a2a"), 12, 5, 0.35)
	k.tag = PAINT
	hull(k, t, [[-0.98, 0.775, 0.045, 0.030], [-0.86, 0.745, 0.095, 0.070], [-0.66, 0.690, 0.150, 0.120], [-0.40, 0.630, 0.172, 0.155], [-0.16, 0.590, 0.150, 0.160], [-0.02, 0.560, 0.105, 0.130], [0.05, 0.530, 0.060, 0.080]], 0.74, body, 32)
	for s: float in [-1.0, 1.0]:
		k.tube(t, [Vector3(0.150 * s, 0.560, -0.10), Vector3(0.176 * s, 0.640, -0.36), Vector3(0.150 * s, 0.745, -0.68), Vector3(0.085 * s, 0.800, -0.90)] as Array[Vector3], [0.004, 0.0065, 0.0065, 0.004], CHROME, 7, 6)
		hull(k, Transform3D(Basis(Vector3.UP, 0.05 * s), Vector3(0.142 * s, 0, 0)), [[-0.62, 0.590, 0.012, 0.018], [-0.45, 0.545, 0.036, 0.045], [-0.25, 0.520, 0.036, 0.050], [-0.12, 0.500, 0.014, 0.024]], 0.8, body.darkened(0.45), 14)
	k.tag = 0.0
	var ys := Color("#2a2524")
	hull(k, t, [[-0.90, 0.875, 0.060, 0.020], [-0.82, 0.872, 0.115, 0.045], [-0.62, 0.868, 0.140, 0.058], [-0.47, 0.850, 0.146, 0.056], [-0.30, 0.822, 0.148, 0.054], [-0.10, 0.818, 0.120, 0.052], [0.04, 0.808, 0.070, 0.040], [0.08, 0.80, 0.040, 0.022]], 0.72, ys, 28)
	for s: float in [-1.0, 1.0]: k.tube(t, [Vector3(0.030 * s, 0.822, 0.070), Vector3(0.108 * s, 0.846, -0.08), Vector3(0.137 * s, 0.852, -0.30), Vector3(0.134 * s, 0.884, -0.52), Vector3(0.122 * s, 0.900, -0.70), Vector3(0.060 * s, 0.892, -0.885)] as Array[Vector3], [0.0035, 0.0035, 0.0035, 0.0035, 0.0035, 0.0035], Color("#8a7768"), 5, 4)
	k.tag = PAINT
	k.tube(t, [Vector3(-0.120, 0.835, -0.70), Vector3(-0.142, 0.880, -0.90), Vector3(-0.075, 0.905, -1.00), Vector3(0.075, 0.905, -1.00), Vector3(0.142, 0.880, -0.90), Vector3(0.120, 0.835, -0.70)] as Array[Vector3], [0.011, 0.012, 0.012, 0.012, 0.012, 0.011], Color("#7d8287"), 9, 5)
	k.tag = 0.0
	k.sq(Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 0.762, -0.955)), Vector3(0.108, 0.040, 0.030), 0.7, Color("#4a1013"), 20, 6)
	k.sq(Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 0.768, -0.968)), Vector3(0.092, 0.018, 0.024), 0.8, Color("#ff2c2c"), 18, 5, 1.0)
	for s: float in [-1.0, 1.0]: k.sq(Transform3D(Basis(Vector3.UP, 0.5 * s), Vector3(0.128 * s, 0.742, -0.915)), Vector3(0.026, 0.018, 0.028), 0.8, Color("#ff9a2a"), 12, 5, 0.35)
	k.limb(t, Vector3(0, 0.70, -0.90), Vector3(0, 0.50, -1.005), 0.030, 0.018, PLASTIC, 8)
	var bx := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.22), Vector3(0, 0.575, -1.005))
	k.sq(bx * Transform3D(Basis(), Vector3(0, 0, -0.008)), Vector3(0.098, 0.076, 0.005), 0.3, PLASTIC, 14, 4)
	plate(k, bx, 0.092, 0.070, hash(body.to_html()), true)
	k.sq(Transform3D(Basis(), Vector3(0, 0.475, -1.02)), Vector3(0.022, 0.016, 0.008), 0.8, Color("#c22a22"), 10, 4)
	k.tag = PAINT
	k.tube(t, [Vector3(0.06, 0.33, 0.02), Vector3(0.145, 0.285, -0.12), Vector3(0.165, 0.30, -0.32)] as Array[Vector3], [0.018, 0.018, 0.022], Color("#8d8a86"), 10, 4)
	var ex := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.20), Vector3(0.170, 0.300, -0.30))
	lathe(k, ex, [[0.0, 0.022], [0.05, 0.046], [0.14, 0.056], [0.42, 0.056], [0.50, 0.047], [0.52, 0.030], [0.55, 0.030], [0.55, 0.022], [0.50, 0.020], [0.50, 0.001]], Color("#3b3d41"), 22)
	hull(k, ex * Transform3D(LOCAL_UP, Vector3(0.046, 0, 0)), [[0.13, 0.0, 0.014, 0.024], [0.20, 0.0, 0.017, 0.036], [0.36, 0.0, 0.017, 0.036], [0.43, 0.0, 0.014, 0.024]], 0.8, CHROME, 14)
	hull(k, t, [[0.40, 1.055, 0.085, 0.040], [0.47, 1.060, 0.140, 0.075], [0.56, 1.055, 0.160, 0.092], [0.64, 1.045, 0.135, 0.078], [0.685, 1.040, 0.085, 0.052]], 0.76, body, 28)
	k.tag = 0.0
	k.sq(Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0, 1.040, 0.668)), Vector3(0.098, 0.050, 0.034), 0.72, Color("#2a2c30"), 20, 7)
	k.sq(Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0, 1.034, 0.683)), Vector3(0.070, 0.032, 0.026), 0.85, Color("#fff4d2"), 18, 7, 1.0)
	for s: float in [-1.0, 1.0]: k.sq(Transform3D(Basis(Vector3.BACK, 0.35 * s), Vector3(0.082 * s, 1.066, 0.676)), Vector3(0.030, 0.006, 0.018), 0.8, Color("#eaf2ff"), 10, 4, 0.8)
	k.sq(Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0, 1.128, 0.470)), Vector3(0.088, 0.010, 0.048), 0.6, Color("#15171a"), 18, 5)
	k.sq(Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0, 1.137, 0.466)), Vector3(0.058, 0.004, 0.030), 0.5, Color("#7fd0e6"), 12, 4, 0.5)
	for s: float in [-1.0, 1.0]:
		k.tag = PAINT
		k.limb(t, Vector3(0.10 * s, 1.095, 0.52), Vector3(0.23 * s, 1.118, 0.495), 0.013, 0.013, Color("#6d7176"), 9)
		k.limb(t, Vector3(0.368 * s, 1.121, 0.474), Vector3(0.378 * s, 1.121, 0.472), 0.017, 0.017, CHROME, 10)
		k.tube(t, [Vector3(0.205 * s, 1.118, 0.535), Vector3(0.265 * s, 1.120, 0.548), Vector3(0.350 * s, 1.112, 0.528)] as Array[Vector3], [0.007, 0.006, 0.0075], CHROME, 7, 4)
		k.tag = 0.0
		k.limb(t, Vector3(0.235 * s, 1.118, 0.494), Vector3(0.355 * s, 1.121, 0.476), 0.0205, 0.0205, RUBBER, 12)
		k.sq(Transform3D(Basis(), Vector3(0.205 * s, 1.118, 0.502)), Vector3(0.030, 0.026, 0.026), 0.6, PLASTIC, 12, 6)
		k.tube(t, [Vector3(0.215 * s, 1.135, 0.515), Vector3(0.240 * s, 1.235, 0.545), Vector3(0.290 * s, 1.335, 0.540)] as Array[Vector3], [0.008, 0.0065, 0.007], RUBBER, 8, 5)
		var gx := Transform3D(Basis(Vector3.UP, -0.12 * s) * Basis(Vector3.BACK, 0.18 * s), Vector3(0.312 * s, 1.375, 0.542))
		k.sq(gx, Vector3(0.074, 0.048, 0.017), 0.75, RUBBER, 20, 7)
		k.tag = PAINT
		k.sq(gx * Transform3D(Basis(), Vector3(0, 0, -0.0145)), Vector3(0.064, 0.039, 0.005), 0.75, Color("#aebfcc"), 18, 4)
		k.tag = 0.0
		k.sq(Transform3D(Basis(), Vector3(0.175 * s, 0.375, -0.33)), Vector3(0.045, 0.012, 0.022), 0.6, RUBBER, 10, 4)      # gác chân sau
	k.limb(t, Vector3(-0.10, 0.30, -0.18), Vector3(-0.17, 0.27, -0.42), 0.010, 0.012, Color("#55595e"), 7)
	k.detail = keep
static func car(k: MeshKit, body: Color) -> void:
	var t := Transform3D()
	var gan := k.detail >= 0.9      # trên đường thì bỏ chi tiết vụn, bánh xe đơn giản
	var ds := 3 if gan else 1
	k.tag = PAINT
	hull(k, t, [[-2.14, 0.66, 0.66, 0.24], [-2.04, 0.68, 0.80, 0.32], [-1.70, 0.68, 0.865, 0.36], [-1.0, 0.67, 0.885, 0.365], [0.0, 0.655, 0.89, 0.355], [1.0, 0.640, 0.88, 0.34], [1.70, 0.615, 0.85, 0.31], [2.02, 0.585, 0.78, 0.26], [2.13, 0.56, 0.66, 0.19]], 0.42, body, 34, ds)
	k.tag = PAINT
	hull(k, t, [[-1.60, 0.98, 0.60, 0.03], [-1.25, 1.12, 0.690, 0.20], [-0.80, 1.20, 0.715, 0.265], [-0.10, 1.215, 0.720, 0.265], [0.35, 1.16, 0.712, 0.215], [0.98, 0.97, 0.66, 0.03]], 0.50, Color("#26313b"), 28, ds)
	k.tag = PAINT
	hull(k, t, [[-1.12, 1.375, 0.50, 0.015], [-0.80, 1.455, 0.585, 0.030], [-0.30, 1.480, 0.600, 0.032], [0.12, 1.445, 0.575, 0.026], [0.30, 1.405, 0.50, 0.012]], 0.45, body, 22, ds)
	for s: float in [-1.0, 1.0]:
		k.tube(t, [Vector3(0.690 * s, 0.965, 0.97), Vector3(0.655 * s, 1.21, 0.52), Vector3(0.575 * s, 1.445, 0.14)] as Array[Vector3], [0.030, 0.028, 0.026], body, 7, 4)
		k.tube(t, [Vector3(0.575 * s, 1.45, -0.85), Vector3(0.650 * s, 1.24, -1.20), Vector3(0.665 * s, 0.98, -1.60)] as Array[Vector3], [0.030, 0.045, 0.040], body, 7, 4)
		k.limb(t, Vector3(0.745 * s, 0.98, -0.32), Vector3(0.605 * s, 1.45, -0.36), 0.026, 0.024, Color("#1c1e21"), 7)
		k.tag = 0.0
		for z: float in [0.72, -0.30, -1.16]:      # khe cửa
			k.box(Transform3D(Basis(), Vector3(0.886 * s, 0.66, z)), Vector3(0.012, 0.50, 0.009), body.darkened(0.7))
		k.box(Transform3D(Basis(), Vector3(0.868 * s, 0.385, -0.02)), Vector3(0.05, 0.075, 1.95), Color("#25272a"))
		k.tag = PAINT
		for z: float in ([-0.14, -1.0] if gan else []): k.sq(Transform3D(Basis(), Vector3(0.893 * s, 0.80, z)), Vector3(0.014, 0.014, 0.075), 0.6, CHROME, 10, 4)
		k.box(Transform3D(Basis(), Vector3(0.752 * s, 0.988, -0.28)), Vector3(0.022, 0.014, 2.2), CHROME)
		k.sq(Transform3D(Basis(Vector3.UP, -0.2 * s), Vector3(0.93 * s, 1.03, 0.66)), Vector3(0.11, 0.075, 0.055), 0.65, body, 14, 6)
		k.tag = 0.0
		k.limb(t, Vector3(0.76 * s, 0.97, 0.66), Vector3(0.88 * s, 1.0, 0.66), 0.018, 0.018, Color("#1c1e21"), 6)
		for z: float in [1.32, -1.32]:
			var cx := Transform3D(Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)), Vector3(0.80 * s, 0.35, z))      # hốc bánh
			if not gan:
				k.tag = 0.0
				lathe(k, cx, [[-0.105, 0.24], [-0.105, 0.325], [0.105, 0.325], [0.105, 0.24]], RUBBER, 20)
				k.tag = PAINT
				lathe(k, cx, [[0.085 * s, 0.24], [0.085 * s + 0.001, 0.07]] if s > 0.0 else [[-0.086, 0.07], [-0.085, 0.24]], Color("#8d9297"), 20)
				k.tag = 0.0
				continue
			lathe(k, cx, [[-0.092, 0.001], [-0.092, 0.415], [0.092, 0.415], [0.092, 0.001]], Color("#101113"), 26)
			wheel(k, Vector3(0.815 * s, 0.335, z), 0.335, 0.21, 5, Color("#a9aeb3"), 0.0, 0.088 * s)
		k.sq(Transform3D(Basis(Vector3.UP, 0.42 * s), Vector3(0.62 * s, 0.70, 2.03)), Vector3(0.205, 0.075, 0.07), 0.6, Color("#1d2126"), 16, 6)
		k.sq(Transform3D(Basis(Vector3.UP, 0.42 * s), Vector3(0.62 * s, 0.705, 2.055)), Vector3(0.165, 0.045, 0.062), 0.7, Color("#fff6d8"), 14, 5, 1.0)
		k.sq(Transform3D(Basis(Vector3.UP, -0.35 * s), Vector3(0.63 * s, 0.80, -2.055)), Vector3(0.195, 0.070, 0.06), 0.6, Color("#5a1216"), 16, 6)
		k.sq(Transform3D(Basis(Vector3.UP, -0.35 * s), Vector3(0.64 * s, 0.81, -2.075)), Vector3(0.160, 0.034, 0.052), 0.7, Color("#ff2a2a"), 12, 5, 1.0)
	k.sq(Transform3D(Basis(), Vector3(0, 0.62, 2.10)), Vector3(0.40, 0.085, 0.05), 0.4, Color("#17191c"), 18, 6)
	k.sq(Transform3D(Basis(), Vector3(0, 0.43, 2.09)), Vector3(0.62, 0.065, 0.05), 0.4, Color("#17191c"), 18, 5)
	k.sq(Transform3D(Basis(), Vector3(0, 0.44, -2.10)), Vector3(0.62, 0.075, 0.05), 0.4, Color("#1f2225"), 18, 5)
	k.tag = PAINT
	for i in (3 if gan else 1): k.box(Transform3D(Basis(), Vector3(0, 0.575 + i * 0.045, 2.152)), Vector3(0.70 - i * 0.03, 0.012, 0.012), CHROME)
	k.tag = 0.0
	if not gan: return
	plate(k, Transform3D(Basis(), Vector3(0, 0.47, 2.150)), 0.235, 0.055, 11, false)
	plate(k, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.70, -2.150)), 0.235, 0.055, 12, false)
#== autoweek
extends Node
var m: Node
var t := 0.0
var rng := RandomNumberGenerator.new()
var done := {}
var stuck := 0.0
var last := ""
var human := false     # thêm --human: xe chạy bằng tốc độ người lái thật (~7,5 m/s cả dừng đỗ), không bỏ dở buổi
var keen := false      # thêm chữ keen vào dòng lệnh: người chơi để ý chi tiết
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	keen = "keen" in OS.get_cmdline_user_args()
	human = "--human" in OS.get_cmdline_user_args()
	saver = "--saver" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pace="): pace = float(a.split("=")[1])
		if a.begins_with("--pick="): wish = a.split("=")[1].split(";")
		if a.begins_with("--flags="):
			for f in a.split("=")[1].split(","): (func(): Game.set_flag(f)).call_deferred()
	m.set_meta("so", [])
	Game.money_changed.connect(func(v, r): m.get_meta("so").append([v, str(r).split(" (")[0]]))
	m.director.ride_finished.connect(func(r): done[r.ride.id] = r.stars; print("  cuốc ", r.ride.id, " cước ", r.fare, " tip ", r.tip, " đi ", int(Game.s.get("bot_m", 0.0)), "m giờ ", Game.s.day, Game.s.phase, " sao ", r.stars, " điểm ", int(r.score), " trễ? ", int(r.components.ontime)))
var pace := 7.5        # --pace=5: người chơi chậm, hay lạc
var saver := false     # --saver: biết để dành
var wish: PackedStringArray = []
var resumes := 0
func _process(d: float) -> void:
	if "--log" in OS.get_cmdline_user_args() and Engine.get_process_frames() % 600 == 0:
		print("[%d] ngày %d %s %s %s mở lại %d %s" % [Time.get_ticks_msec() / 1000, Game.s.day, Game.s.phase, Game.clock_text(), m.screens.current, resumes, m.director.state])
	var key := "%s %s %s %s" % [Game.s.day, Game.s.phase, m.director.state, str(m.screens.current, m.homelife.ui.busy if m.screens.current == "room" else "", m.homelife._ate, m.homelife._woke, m.homelife._looked)]
	stuck = 0.0 if key != last else stuck + d
	last = key
	if stuck > 30.0:
		print("KẸT: ", key, " ", m.director.ride.get("id", ""), " stack ", m.director._stack.size(), " busy ", m.director._busy, " wait ", m.director._wait, " còn ", m.gps.remaining, " vui ", m.director._arrived, " tốc độ ", m.bike.speed, " pos ", m.bike.position, " dest ", m.gps.dest, " d ", m.director.ride.get("detour", {}), " dw ", m.director._detour_wait, " route ", m.gps.route.slice(0, 5), " seg ", m.gps._seg, " paused ", get_tree().paused, " ts ", Engine.time_scale)
		for c in m.screens.root.find_children("*", "", true, false):
			if c is Button or c is Label:
				print("   màn hình: ", c.get_class(), " ", c.text.left(70), " hiện ", c.is_visible_in_tree(), " khóa ", c.disabled if c is Button else false, " sắp xóa ", c.is_queued_for_deletion())
		print("   kể ", m.screens._story.size(), " sau ", m.screens._story_after.size(), " giây ", stuck)
		get_tree().quit(1); return
	t -= d
	if t > 0.0: return
	t = 0.03
	m.bike.input_enabled = false
	m.bike.autopilot_speed = -1.0
	if "--wild" in OS.get_cmdline_user_args(): 
		m.streets.enabled = true
		m.streets._crash_cd = 0.0
	if "--wild" in OS.get_cmdline_user_args() and rng.randf() < 0.3 and m.streets._can_stop_story():
		m.wild._hit_cd = 0.0
		m.wild.hit("person" if rng.randf() < 0.5 else "vehicle")
		m.streets._begin("bike")
	m.director._say_t = 0.0
	if m.screens.current == "ending":
		if resumes > 0: print("mở lại ", resumes, " lần")
		var by := {}
		for x in m.get_meta("so", []): by[x[1]] = by.get(x[1], 0) + x[0]
		print("SỔ: ", by)
		if "--wild" in OS.get_cmdline_user_args(): print("PHÁ: ", Game.count("hits"), " vụ, cao nhất ", Game.s.get("wild_max", 0), ", gặp ", Game.count("roam_n"), " ", Game.s.flags.keys().filter(func(k): return str(k).begins_with("w_")))
		print("HẾT: ", Week.ending().title, " | ", Week.ending().summary, " | ví ", Game.s.money, " nợ ", Game.s.rent_debt, " phạt ", Game.s.fines)
		for l in Week.ending().lines: print("   + ", l)
		for l in Week.ending().epilogue: print("   - ", l)
		get_tree().quit(); return
	if saver: _save_up()
	if rng.seed != 0 and keen:
		if not m.hud.last_line.tags.is_empty(): Game.pin(m.hud.last_line.text, m.hud.last_line.who, m.hud.last_line.tags)
		if Game.s.day >= 5 and not ("ve" in Game.s.items) and Game.ticket_price() > 0 and Game.s.money > Game.ticket_price():
			Game.add_money(-Game.ticket_price(), "vé"); Game.s.items.append("ve"); Game.s.promises.ve = true; Game.set_flag("ve_bought")
	if "--resume" in OS.get_cmdline_user_args() and m.screens.current == "choice" and rng.randf() < 0.1:
		resumes += 1
		m.screens.close()
		m._on_continue()
		return
	if m.screens.is_open():
		m.screens.finish_telling()
		var bs: Array = m.screens.root.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion() and not b.disabled and b.is_visible_in_tree())
		if m.screens.current == "room":
			m.homelife.ui._skip = true
			if m.homelife.ui._goal >= 0: return
		if m.screens.current == "phone" and m.screens._on_thread == "" and not m.screens.phone_back.is_valid(): bs = bs.slice(0, 1) if rng.randf() < 0.75 or (human and Game.minutes_left_in_phase() > 45) else [bs[-1]]
		for w in wish:      # --pick="câu;câu": gặp nút có chữ này thì bấm
			for b in bs:
				if b.text.contains(w): b.pressed.emit(); return
		if keen and m.screens.current == "result": bs = [bs[-1]]
		if keen and m.screens.current == "choice" and bs.size() == 3 and Game.s.day in [1, 4]: bs = [bs[-1]] if Game.s.day == 1 else [bs[0]]
		if not bs.is_empty(): bs[rng.randi() % bs.size()].pressed.emit()
		return
	if "--resume" in OS.get_cmdline_user_args() and rng.randf() < 0.004 and not m.screens.current in ["room", "ending"]:
		resumes += 1
		m.screens.close()
		m.stage.close()
		m._on_continue()
		return
	if m.hud.choices_open():
		m.hud._pick(rng.randi() % m.hud._choices.size() if rng.randf() < 0.9 else -1); return
	match m.director.state:
		"idle":
			m.board.fill()
			m._open_phone()
		"to_pickup":
			if human and not m.director.ride.has("_went"):
				m.director.ride["_went"] = true
				_spend(m.director._route_len_to(m.director.ride.pickup_pos))
			m.bike.place(m.director.ride.pickup_pos, m.bike.forward())
		_:
			Game.advance(0.12)
			if m.gps.route.size() > 1 and m.gps.remaining > 14.0:
				var p: Vector3 = m.gps.assist_point(m.bike.position, 25.0)
				if human: _spend(p.distance_to(m.bike.position))
				m.bike.place(p, (p - m.bike.position).normalized() if p.distance_to(m.bike.position) > 0.1 else m.bike.forward())
			else:
				m.bike.place(m.gps.dest, m.bike.forward())
func _spend(dist: float) -> void:
	Game.s["bot_m"] = Game.s.get("bot_m", 0.0) + dist
	Game.advance(dist / pace * Game.GAME_MIN_PER_SEC)
func _save_up() -> void:
	var spare: int = Game.s.money - 120000
	var tk: int = Game.ticket_price()
	if not ("ve" in Game.s.items):
		if tk > 0 and spare >= tk:
			Game.add_money(-tk, "Vé về quê"); Game.s.items.append("ve"); Game.s.promises.ve = true; Game.set_flag("ve_bought"); print("  NGÀY ", Game.s.day, " mua vé ", tk)
		return
	if Game.s.rent_debt > 0:
		if spare >= Game.s.rent_debt:
			Game.add_money(-Game.s.rent_debt, "Tiền nhà"); Game.s.rent_debt = 0; print("  NGÀY ", Game.s.day, " trả hết tiền nhà")
		return
	for it in Week.SHOP:
		if it.id != "ve" and not (it.id in Game.s.items) and spare >= int(it.price):
			Game.add_money(-int(it.price), "Quà Tết"); Game.s.items.append(it.id); print("  NGÀY ", Game.s.day, " mua ", it.id)
			if it.has("promise"): Game.s.promises[it.promise] = true
			Game.set_flag(it.id + "_bought")
			return
