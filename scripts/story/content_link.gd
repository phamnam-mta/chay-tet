class_name ContentLink
extends RefCounted
## Những người từng ngồi sau lưng bạn tìm thấy nhau: ba cuốc nối các mạch truyện.
## Và lượt chơi sau: khách cứ thấy bạn quen quen, bí mật trong phòng trọ đổi người, màn chính ghi lại những cái Tết đã qua.

const ENCOUNTERS := [
	# ---------------------------------------------------------------- ÔNG LẬP + BÀ LỰU: cái đồng hồ chậm sáu tiếng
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
	# ---------------------------------------------------------------- CHỊ VÂN + LINH: người giới thiệu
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
	# ---------------------------------------------------------------- ANH BẢO + CHỊ HẠNH: phiên live không có địa chỉ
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

## ------------------------------------------------------------------ lượt chơi sau
## Lần đầu gặp ở lượt này, khách đã gặp ở lượt trước cứ thấy bạn quen quen.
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
## Tên mọi kết, để màn chính đếm. Thêm kết mới thì thêm vào đây.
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
	## Gọi khi hết một lượt chơi.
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
	## Gọi ngay sau khi tạo lượt mới có cốt truyện. Bí mật trong phòng sang tay người khác so với lượt trước.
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
