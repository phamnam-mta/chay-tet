class_name ContentWild
extends RefCounted
## Cho người chơi không theo mạch truyện: thành phố phản ứng khi hay tông xe, chuyện gặp dọc đường khi chạy rông,
## việc lặt vặt lúc tài khoản bị khóa hoặc hết tiền, và hai kết riêng. Logic ở wild_director.gd.
## Ai bị tông cũng không sao; tiếng cười luôn nhằm vào người lái.

## ------------------------------------------------------------------ biệt danh, theo kiểu phá hay gặp nhất
const NICK := {"person": "Cơn Gió Triều Khúc", "vehicle": "Búa Tạ Triều Khúc", "walk": "Ninja Vỉa Hè", "red": "Khắc Tinh Đèn Đỏ"}

## ------------------------------------------------------------------ chuyện lớn dần, theo số lần tông (cả lượt chơi)
## Cùng dạng với ContentStreet.CRASHES. "narr" là câu dẫn trước lời nói.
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

## Đụng nhiều quá trong một buổi thì không dừng lại nói chuyện nữa, chỉ trả tiền rồi đi.
const QUICK := ["Đền nhanh %s rồi đi tiếp. Người ta thuộc mặt bạn rồi."]

## ------------------------------------------------------------------ tin nhắn theo mức tai tiếng: [mức, người gửi, lời]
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

## Khách quen mở lời khi bạn đang nổi tiếng (mỗi người một lần).
const MEM := {
	"hung": "Con gái đồng nghiệp tôi cho xem một đoạn phim. Tôi bảo tôi không quen cậu. Tôi nói dối đấy, đi chậm thôi.",
	"linh": "Anh ơi anh nổi tiếng rồi! Cả quán em xem clip của anh! Em bảo em quen anh mà không ai tin.",
	"hanh": "Con bé nhà chị xem clip, nó hỏi: chú ấy có cần dán băng cá nhân không mẹ.",
	"mai": "Người ta bảo cô đừng đi xe cháu. Cô bảo cháu cô, cô cứ đi.",
	"thang": "Tôi mang thêm mũ. Cho cả hàng của tôi nữa.",
	"bao": "Trời ơi người nổi tiếng thật sự đây rồi! Clip của em gấp trăm lần kênh anh! Em chỉ anh bí quyết đi! À mà đừng chỉ bằng thực hành!",
}

## ------------------------------------------------------------------ khách tìm đến vì bạn nổi tiếng ("wild" là mức tối thiểu)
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

## ------------------------------------------------------------------ chở hàng: không người ngồi sau, trả tiền mặt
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

## ------------------------------------------------------------------ gặp dọc đường khi đang rảnh
## call: câu gọi với ra khi xe tới gần [giọng, câu]. label: chữ trên bản đồ. fx.ride: mở một chuyến trong RIDES.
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

## Chuyến mở ra từ các cuộc gặp trên.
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

## Chạy cả buổi mà không chở ai.
const IDLE_ROAM := "Buổi này bạn không chở khách nào. Nhưng có %d người trên đường biết mặt bạn."
const IDLE := "Bạn chạy lòng vòng cả buổi. Kim xăng đi xuống, ví thì đứng yên, còn thành phố thì đẹp."
const IDLE_MSG := ["Sơn", "Mày chạy xe hay đi ngắm phố đấy? Có khách tên {khach} đang tìm đúng xe mày kìa. Mở điện thoại lên xem."]

## ------------------------------------------------------------------ kết riêng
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

## Thêm vào kết thường: [điều kiện, có vé (true/false/null), câu]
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
