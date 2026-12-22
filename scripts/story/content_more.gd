class_name ContentMore
extends RefCounted
## Năm vị khách có chuyện khác hẳn mạch gia đình: nhầm va li, cãi nhau trên hai xe, ông hẹn đúng giờ,
## cuốc xe đêm 27, cô dâu giữa đám cưới. Mỗi người một cuốc.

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
	# ---------------------------------------------------------------- CHỊ VÂN: nhầm va li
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
	# ---------------------------------------------------------------- ANH QUYẾT: cãi nhau trên hai xe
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
	# ---------------------------------------------------------------- ÔNG LẬP: đúng giờ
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
	# ---------------------------------------------------------------- CÔ NGUYỆT: cuốc xe đêm 27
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
	# ---------------------------------------------------------------- CÔ DÂU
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
