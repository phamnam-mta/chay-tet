class_name ContentStreet
extends RefCounted
## Lời của người đi đường, các vụ va chạm và cách nói chuyện với cảnh sát giao thông.
## Giọng: pho_nam, pho_nu, pho_gia, pho_tre, congan (xem tools/make_voices.py).

## Câu buông ra giữa đường, theo tình huống: [giọng, câu].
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

## Va chạm nặng. "xe" là loại xe bị đâm; "nguoi" là đâm phải người đi bộ.
## fx: money, kind (khách đang chở đánh giá), rep, minutes, hp (độ bền xe), flag.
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
	"line": "Vạch liền là không được đè, không được cắt ngang. Anh vừa đi qua nó đấy.",
	"hit_run": "Có người báo anh va chạm rồi bỏ đi. Mời anh dừng xe.",
}

## Khách ngồi sau, từ lần va chạm thứ hai trong một cuốc (lần đầu là câu riêng của từng người).
const PASS_CRASH := ["Ối! Có ai bị sao không?", "Lại nữa à? Đi bộ khéo còn nhanh hơn đấy!", "Từ từ thôi, tim rớt lại đằng kia rồi!", "Thế này thì phải đội hai cái mũ mới đủ."]

static func voice_lines() -> Array:
	## [giọng, câu] cho công cụ thu giọng.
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
