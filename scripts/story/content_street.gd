class_name ContentStreet
extends RefCounted
## Lời của người đi đường, các vụ va chạm và cách nói chuyện với cảnh sát giao thông.
## Giọng: pho_nam, pho_nu, pho_gia, pho_tre, congan (xem tools/make_voices.py).

## Câu buông ra giữa đường, theo tình huống: [giọng, câu].
const SHOUTS := {
	"va_nhe": [
		["pho_nam", "Đi đứng kiểu gì đấy ông ơi!"], ["pho_nu", "Ơ kìa! Mắt để ở nhà à em?"],
		["pho_tre", "Từ từ thôi anh ơi, Tết còn dài mà!"], ["pho_gia", "Vội thế thì đi từ hôm qua đi cháu!"]],
	"suyt": [
		["pho_nu", "Giời ơi, rụng cả tim!"], ["pho_gia", "Tôi bảy mươi rồi, đừng có dọa tôi!"],
		["pho_nam", "Đua với ai đấy? Đua với ông Táo à?"], ["pho_tre", "Ối, suýt thì em lên bảng tin!"]],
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
	"cho": [
		["pho_nu", "Vàng! Vàng ơi! Về ngay, mẹ cho ăn cơm!"], ["pho_gia", "Cái con chó này, sang đường mà không xin phép ai!"]],
	"do_xe": [
		["pho_nam", "Rồi rồi, ra ngay đây! Mua có bát bún mà cứ giục!"], ["pho_nu", "Chị xin, chị xin! Chị đỗ có một tí thôi mà!"]],
}

## Va chạm nặng. "xe" là loại xe bị đâm; "nguoi" là đâm phải người đi bộ.
## fx: money, kind (khách đang chở đánh giá), rep, minutes, hp (độ bền xe), flag.
const CRASHES := [
	{"id": "xuexoa", "xe": ["bike"], "title": "Anh thợ sơn", "voice": "pho_nam",
		"open": "Không sao, không sao! Xe tôi móp sẵn rồi, thêm một vết cho nó cân.",
		"options": [
			{"t": "Em xin lỗi anh. Anh có đau ở đâu không?", "fx": {"kind": 2, "rep": 1, "minutes": 2}, "after": ["Anh phủi quần, cười: “Đau nhất là cái ví cuối năm.” Rồi anh nổ máy đi mất."]},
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
		"open": "Xe tao mười tấn mày cũng húc à cháu? Cháu đang thi gan với tao đấy à?",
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
			{"t": "Đưa bà vào hiệu thuốc xem cho chắc.", "fx": {"money": -120000, "kind": 6, "rep": 4, "minutes": 12}, "after": ["Cô dược sĩ xem kỹ: chỉ trầy khuỷu tay. Bà bảo: “Thằng bé này được. Có vợ chưa?” Cả hiệu thuốc cười."]},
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
]

## Nói chuyện với cảnh sát giao thông. p: khả năng chỉ bị nhắc nhở. Không có chuyện đưa tiền riêng.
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
	"hit_run": "Có người báo anh va chạm rồi bỏ đi. Mời anh dừng xe.",
}

static func voice_lines() -> Array:
	## [giọng, câu] cho công cụ thu giọng.
	var out: Array = []
	for k in SHOUTS:
		out.append_array(SHOUTS[k])
	for c in CRASHES:
		out.append([c.voice, c.open])
	for k in POLICE_OPEN:
		out.append(["congan", POLICE_OPEN[k]])
	return out
