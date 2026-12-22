class_name ContentDeep
extends RefCounted
## Phần chiều sâu: cuốc xe nối tiếp cho khách chính, mạch riêng của Đạt và Sơn, chuyện của chính người lái,
## trí nhớ của khách, lời bạn cùng phòng nhắc lại chuyện trong ngày, tin nhắn hôm sau, các đoạn kết.
##
## Mạch mới (cờ):
##   hung_sign → hung_wage → (đêm 29) lương về                 ông Hưng không chịu ký, tập hồ sơ nợ lương
##   linh_boss / linh_tell → linh_told                          Linh thôi giấu mẹ
##   khoa_found → khoa_self                                     nhận ra Khoa qua nốt ruồi ở cằm
##   medat_met → dat_mom_true | dat_mom_cover                   mẹ Đạt lên khám mắt
##   son_noi_bua | son_doc_bai → bring_son                      Sơn, Thảo, mười hai chủ đề, và cái Tết thiếu giường
##   t_carry → t_carry_told | bi_giu                            chở hàng cho "T."
##   xuong_ve | xuong_khong, bo_biet                            xưởng may cũ, và bố
##   nights >= 4 → nam_vien                                     chạy đêm quá sức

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
	# ---------------------------------------------------------------- ÔNG HƯNG: tập hồ sơ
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
	# ---------------------------------------------------------------- LINH: cuộc gọi của mẹ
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
	# ---------------------------------------------------------------- CHỊ HẠNH: đón bé Na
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
	# ---------------------------------------------------------------- MẸ ĐẠT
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
	# ---------------------------------------------------------------- SƠN đi gặp người yêu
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
	# ---------------------------------------------------------------- KHOA: nốt ruồi ở cằm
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

## ------------------------------------------------------------------ khách nhớ chuyến trước
## Câu mở đầu khi gặp lại, theo chuyện của chuyến gần nhất: crash | late | good. {n} không dùng, để thu giọng được.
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

## ------------------------------------------------------------------ điều nhân vật đang biết, gửi cho AI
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

## ------------------------------------------------------------------ buổi tối, bạn cùng phòng nhắc lại chuyện của bạn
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

## ------------------------------------------------------------------ tin nhắn khách gửi sáng hôm sau (một lần)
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

## ------------------------------------------------------------------ sự kiện thêm trong tuần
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

## ------------------------------------------------------------------ phần kết
static func special_ending() -> Dictionary:
	## Kết riêng, thay cho ba kết thường. Rỗng nếu không có.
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

## Thêm vào phần chính của kết: [điều kiện, có vé (true/false/null), câu]
const MORE := [
	["bring_son", true, "Sơn ngồi ghế bên cạnh, ôm hộp mứt mua bằng mấy đồng cuối cùng. Đến nhà, {me} dúi vào tay nó cái chăn dày nhất: “Con là Sơn phải không? Vào đây, rét.”"],
	["bo_biet", null, "{Bo} bảo em gái ghi vào sổ gia đình, mục nghề nghiệp của bạn: “lái xe, chở người”."],
	["co_tranh", false, "Trên tường, bên cạnh tờ lịch chỉ còn một tờ, là bức tranh cái xe màu đỏ tên Bánh Mì."],
	["dat_mom_ok", false, "Mẹ Đạt gửi lên một vại dưa hành, dán tờ giấy: “Ba đứa ăn chung”."],
	["o_lai_son", false, "Sơn nhận trông nồi bánh rồi ngủ quên hai lần. Một nửa số bánh thành cháo nếp nhân đỗ, vẫn ăn hết sạch."],
]

## Lời khép lại về chuyện nghề của người lái. Đúng một câu.
static func trade_line() -> String:
	if Game.flag("nam_vien"): return "Ra Giêng bạn vẫn chạy xe, nhưng mười một giờ đêm là tắt ứng dụng."
	if Game.flag("xuong_ve"): return "Mùng 10 bạn về lại chuyền may số 4. Chiều nào tan ca, bạn vẫn bật ứng dụng thêm hai tiếng. Có những chuyện chỉ nghe được khi ngồi quay lưng lại."
	if Game.flag("xuong_khong"): return "Mùng bốn bạn bật ứng dụng. Cuốc đầu năm là một cô bé đi chúc Tết bà. Lần này nếu ai hỏi, bạn nói luôn: tôi chạy xe ôm."
	return "Anh Thành nhắn hỏi thêm lần nữa chuyện về xưởng. Bạn trả lời: để hết rằm em tính."

## Thêm vào "Những người bạn đã chở": [điều kiện, câu]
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
	## Mọi câu dẫn trong tệp này nằm ngoài sự kiện và cuốc xe, để thu giọng.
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
