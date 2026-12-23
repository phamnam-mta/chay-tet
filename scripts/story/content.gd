class_name Content
extends RefCounted
## Nội dung kịch bản: nhân vật chính, các lần gặp (encounter), khách vãng lai,
## câu trả lời viết sẵn khi không có AI. Mọi tên doanh nghiệp, ứng dụng, bệnh viện đều là tên bịa.
##
## Nhịp (beat): {say} khách nói · {me} mình nói · {narr} dẫn truyện · {wait: progress|stop|time, v}
## {choice:[{t, fx, then, if}], timeout, silent:{fx, then}} · {if, then, else} · {fx} · {detour} · {alley_hint}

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

## Khách vãng lai. Mỗi loại có giờ hay đi, câu nhắn trên app, vài nhịp thoại ngắn.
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

## Câu đáp chung khi không có AI (khách nào cũng có thể nói).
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
