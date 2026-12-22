class_name ContentWeek
extends RefCounted
## Nội dung cả tuần: thêm 6 khách chính, khách ẩn, khách vãng lai hài.
## Ngày: 0 = 23 tháng Chạp … 7 = 30 Tết. Buổi: sang | chieu | toi (đêm = toi khi bật ca đêm, giờ 1–5).
## Cờ quan trọng của các nhánh ẩn:
##   hung_busstop → hung_son_named → hung_reunite_try          (nhánh 1: con trai ông Hưng)
##   linh_debt → seen_6868 → t_reported                         (nhánh 2: đường dây "T.")
##   lua_met (+ ghi "canh cua" vào sổ) → lua_reunion           (nhánh 3: mẹ con bà Lựu)
##   hanh_bruise → hanh_knows_shelter → hanh_safe               (nhánh 4: chị Hạnh)
##   dat_dry_shoes → dat_truth                                   (nhánh 5: bí mật của người nói dối trong phòng)
##   thang_sus → thang_reported (dẫn sai)                        (nhánh 6: ông Thắng)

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
	# ---------------------------------------------------------------- ÔNG HƯNG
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
	# ---------------------------------------------------------------- LINH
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
	# ---------------------------------------------------------------- ANH QUÂN (khách ẩn)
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
	# ---------------------------------------------------------------- BÀ LỰU (chỉ có khi chạy ca đêm)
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
	# ---------------------------------------------------------------- CHỊ HẠNH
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
	# ---------------------------------------------------------------- TÂM & NGA (cấp cứu)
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
	# ---------------------------------------------------------------- CÔ MAI & KHOA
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
	# ---------------------------------------------------------------- ÔNG THẮNG (dẫn sai)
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
	# ---------------------------------------------------------------- ANH BẢO (mạch hài)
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

## Khách vãng lai, phần hài.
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
