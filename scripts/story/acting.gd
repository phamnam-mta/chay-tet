class_name Acting
extends RefCounted
## Diễn thay cho đọc: tách câu dẫn "Anh phủi quần, cười: “…”" thành cử động của nhân vật và lời nói bằng giọng của chính họ.
## Phần tả còn lại chỉ hiện chữ nhỏ, không đọc, không bắt người chơi chờ.

## Lời trong ngoặc là của người khác chứ không phải nhân vật chính của cảnh: [dấu hiệu, giọng, tên]
const OTHERS := [["bà bán xôi", "pho_nu", "Bà bán xôi"], ["Khách nghe xong", "pho_nu", "Khách qua điện thoại"], ["Một bác", "pho_gia", "Bác khách trên xe"], ["nh chồng", "pho_nam", "Anh chồng"],
	["Khách ngồi sau", "pho_tre", "Khách ngồi sau"], ["Khách của bạn", "pho_tre", "Khách ngồi sau"], ["Bà hàng nước", "pho_gia_nu", "Bà hàng nước"]]
## Chữ viết ra chứ không phải lời nói: để nguyên trong câu dẫn.
const WRITTEN := ["Dòng ghi", "đặt tên là", "Tên nhóm là", "trả lời sau"]
## Dấu hiệu trong lời dẫn -> cử động của người đang nói chuyện với mình. Xét từ trên xuống.
const MOVES := [["cười", "laugh"], ["vỗ đùi", "clap"], ["reo", "clap"], ["vẫy", "wave"], ["gọi với", "wave"], ["nói với", "wave"], ["phẩy tay", "wave"], ["cúi", "bow"], ["gọi cho", "phone"], ["điện thoại", "phone"],
	["chụp ảnh", "phone"], ["viết", "write"], ["ghi", "write"], ["dúi", "reach"], ["đưa", "reach"], ["bẻ", "reach"], ["rút", "reach"], ["cầm", "reach"], ["nhét", "reach"], ["dán", "cook"], ["buộc", "cook"], ["chằng", "cook"], ["nhặt", "cook"],
	["gãi đầu", "stretch"], ["bật dậy", "stretch"], ["thở", "stretch"], ["xoay cổ chân", "stretch"], ["chạy", "run"], ["đi mất", "walk"]]
## Khách ngồi sau: dấu hiệu -> cử chỉ trong gương.
const CUES := [["hắt xì", "sneeze"], ["reo", "ring"], ["tiếng chuông", "ring"], ["rung liên tục", "buzz"], ["rung không ngừng", "buzz"], ["cầm máy", "phone"], ["màn hình", "phone"], ["điện thoại", "phone"], ["vai cậu rung", "cry"],
	["sưng", "cry"], ["rên", "cry"], ["cười", "laugh"], ["hát", "sing"], ["quay mặt", "away"], ["im bặt", "away"], ["im lặng", "away"], ["Im lặng", "away"], ["không nói gì", "away"], ["gật", "nod"]]

static func segments(text: String) -> Array:
	## [{q: có phải lời nói, t: chữ}]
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
	## Mọi lời nói nằm trong lời dẫn, theo [giọng, câu], để thu giọng.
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
	## Hai câu liền nhau kiểu đối đáp “…” “…”: câu sau là của người chơi, không có giọng.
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
				# có lời nói ngay sau thì chỉ chờ một nhịp cho cử động, chữ vẫn nằm đó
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
