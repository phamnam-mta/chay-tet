class_name HomeLife
extends RefCounted
## Nội dung đời thường: sáng ở phòng trọ, bữa ăn, tin nhắn trả lời nhà, và cảnh nào đi với sự kiện nào.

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
## Trả lời tin nhắn của mẹ mỗi sáng: [câu của mình, mẹ nhắn lại]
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

## Cảnh của từng sự kiện: [tên cảnh, tùy chọn]. view: chat (tin nhắn), call (gọi video).
## after: cảnh cho từng lựa chọn, null là giữ nguyên; "street" là quay ra phố.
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
	## Mọi câu dẫn ở đây, để thu giọng và kiểm tra.
	var out: Array = [SON_WAKE, SON_LET, HUNGRY, SHARE, BANH, COLD, CALENDAR, NOODLE] + SON_UP + SLEEP + MORNING.slice(1)
	for k in MEALS:
		out.append(MEALS[k].ask)
		for o in MEALS[k].opts:
			if o.has("text"):
				out.append(o.text)
	return out

## Tách "Đạt: “Đi đi.”" thành [người gửi, lời]; không phải lời nhắn thì người gửi rỗng.
static func split_msg(line: String) -> Array:
	var rx := RegEx.create_from_string("^([^,:“]+?)(,[^“]*?)?( nhắn)?: “(.+)”$")
	var r := rx.search(line)
	return [r.get_string(1), r.get_string(4)] if r else ["", line]
