class_name ContentQuan
extends RefCounted
## Quán trà đá ven đường: bốn người chủ quán, mỗi người một kho chuyện. Quán nào của ai thì cố định theo chỗ.
## Chuyện nào có "fx": chot (thấy chốt công an trên bản đồ), ngo (biết thêm ngõ tắt), khach (có khách gọi), oc (xe đỡ hỏng).

const OWNERS := [
	{"id": "thom", "voice": "pho_nu", "name": "Chị Thơm", "look": {"shirt": "#8e44ad", "female": true, "scarf": true},
		"hello": "Ngồi đi em. Ghế thấp thế thôi chứ ngồi vào là không muốn đứng dậy đâu.",
		"again": "A, xe ôm của chị đây rồi. Vẫn chỗ cũ nhé, ghế chị chưa cho ai ngồi.",
		"chat": [
			{"t": "Đi xuống ngã tư thì chậm thôi nhé. Các anh ấy đứng từ sáng, chưa ăn gì, viết biên bản nhanh lắm.", "fx": "chot"},
			{"t": "Chị bán nước ở gốc cây này mười chín năm. Cây lớn, chị cũng lớn, mỗi cốc trà đá là không lớn được."},
			{"t": "Hôm nọ có cậu ngồi đây cả chiều, gọi đúng một cốc. Lúc đứng dậy mới bảo hôm nay cậu mất việc. Chị không lấy tiền."},
			{"t": "Tết chị bán đến chiều ba mươi. Về sớm thì cũng ngồi không, mà ngồi không ở nhà thì nhớ người ta hơn."},
			{"t": "Muốn biết phố này có chuyện gì thì khỏi đọc báo. Cứ ngồi đây mười lăm phút."}]},
	{"id": "tue", "voice": "pho_gia", "name": "Bác Tuệ", "look": {"shirt": "#5b6e58", "hair": "#c9c5bd"},
		"hello": "Vào đây. Quán này có hai luật: không bàn chuyện tiền, và ai bàn chuyện tiền thì trả tiền nước.",
		"again": "Cậu xe ôm quay lại rồi. Thế là hôm nay quán có khách quen.",
		"chat": [
			{"t": "Cậu chạy xe mà cứ đường lớn thì khổ. Bác chỉ cho cái ngõ này, hồi trẻ bác toàn đi để trốn bà nhà bác.", "fx": "ngo"},
			{"t": "Bác về hưu được mười năm thì chín năm rưỡi ngồi ở đây. Nửa năm kia là đi tìm chỗ ngồi."},
			{"t": "Con bác ở xa, năm nào cũng bảo Tết này về. Bác không hỏi nữa. Bác chỉ để sẵn cái đèn ngoài hiên."},
			{"t": "Trà ngon hay dở là ở người ngồi cùng. Trà này dở lắm, cậu ngồi thêm tí nữa đi."},
			{"t": "Ngày xưa bác cũng chở người ta, bằng xe đạp. Có một cô bác chở nhầm đường ba lần. Giờ cô ấy đang nấu cơm ở nhà."}]},
	{"id": "nhan", "voice": "pho_gia_nu", "name": "Bà Nhàn", "look": {"shirt": "#6b5a78", "female": true, "non": true, "hair": "#c9c5bd"},
		"hello": "Ngồi xuống cháu. Để bà lau cái ghế đã. Chạy từ sáng đến giờ hả, tay lạnh cóng thế kia.",
		"again": "Lại là cháu à? Gầy đi rồi. Hôm trước bà cũng bảo thế, nhưng hôm nay gầy thật.",
		"chat": [
			{"t": "Đứng đây mà đợi, tầm này người ta tan ra gọi xe đông lắm. Bà nhìn là bà biết.", "fx": "khach"},
			{"t": "Cháu ăn cơm chưa? Chưa ăn thì ăn kẹo lạc vào, đừng uống nước không, nó cồn ruột."},
			{"t": "Ông nhà bà mất rồi, mà chiều nào bà cũng rót hai cốc. Có hôm khách ngồi nhầm, bà cũng kệ, cho vui."},
			{"t": "Cháu bà dạy bà dùng điện thoại. Giờ bà biết gọi rồi, mà nó bận, nó không nghe."},
			{"t": "Tết nhất đến nơi rồi, gọi về cho mẹ đi cháu. Gọi xong muốn uống gì bà mời."}]},
	{"id": "luc", "voice": "pho_nam", "name": "Anh Lực", "look": {"shirt": "#2c6fbb"},
		"hello": "Làm cốc đi bạn ơi! Trà đá quán tôi lạnh nhất phố, lạnh hơn cả người yêu cũ.",
		"again": "Ơ, khách ruột! Ngồi đi, hôm nay tôi có kẹo lạc mới, giòn hơn hôm trước.",
		"chat": [
			{"t": "Xe bạn kêu lạch cạch kìa. Để tôi siết cho con ốc. Không lấy tiền, siết ốc là sở thích.", "fx": "oc"},
			{"t": "Tôi trước cũng chạy xe đấy. Ngã một phát, vợ bắt bán xe mua cái bàn với sáu cái ghế. Giờ sáu cái ghế này nuôi hai đứa học."},
			{"t": "Có chốt phía trước đấy bạn. Tôi không xui đâu nhé, tôi chỉ bảo là trời hôm nay đẹp, nên đi chậm.", "fx": "chot"},
			{"t": "Cuối năm ai cũng bảo bận. Thế mà quán tôi vẫn kín ghế. Bận kiểu gì tôi chịu, không hiểu."},
			{"t": "Khách của tôi có ông giám đốc với ông nhặt ve chai, ngồi cạnh nhau. Cùng một cái ghế nhựa, cùng kêu đau lưng."}]},
]

## Lời dẫn khi làm từng việc.
const DO := {
	"tra": ["Cốc trà đá ba nghìn. Uống một hơi, lạnh từ răng xuống tận bàn chân phanh.",
		"Cốc thứ hai uống chậm hơn. Đá kêu lách cách, như có ai đang đếm hộ bạn từng phút nghỉ.",
		"Bạn xin thêm cốc nữa. Chủ quán nhìn bạn, nhìn cái ghế, rồi nhìn sang nhà vệ sinh công cộng bên kia đường."],
	"nong": ["Cốc trà nóng bỏng cả hai bàn tay. Bạn cứ để thế. Cả ngày nay tay toàn cầm gió."],
	"keo": ["Miếng kẹo lạc giòn tan, gãy đánh tách một cái, đúng cái tiếng của Tết hồi bé."],
	"no": ["Bạn sờ túi, không đủ. Chủ quán xua tay, rót luôn: chuyện mấy nghìn để sang năm tính."],
	"het": ["Chuyện này hôm trước nghe rồi. Bạn vẫn nghe lại từ đầu, gật đúng những chỗ hôm trước đã gật."],
	"ngam_sang": ["Một ông cụ chở cây quất to hơn cả người. Một cô bé ngồi sau, ôm con cá chép trong túi ni lông. Ai cũng vội, mỗi bạn là đang ngồi."],
	"ngam_chieu": ["Nắng xiên ngang mặt đường. Người ta chở nhau, chở hoa, chở cả cái tủ lạnh. Cái gì cũng đang trên đường về nhà."],
	"ngam_toi": ["Đèn đường bật lên từng cái một. Quán bên cạnh kéo cửa cuốn, hẹn nhau sang năm."],
}

const PRICE := {"tra": 3000, "nong": 5000, "keo": 5000}

static func owner_at(p: Vector3) -> int:
	return int(CityMap.hash01(int(round(p.x)), int(round(p.z)), 11) * 3.999)

static func voice_lines() -> Array:
	var out: Array = []
	for o in OWNERS:
		out.append([o.voice, o.hello])
		out.append([o.voice, o.again])
		for c in o.chat: out.append([o.voice, c.t])
	return out

static func voice_narr() -> Array:
	var out: Array = []
	for k in DO: out.append_array(DO[k])
	return out
