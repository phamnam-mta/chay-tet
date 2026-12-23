class_name ContentTalk
extends RefCounted
## Chuyện phiếm dọc đường: mỗi mạch là [câu mình hỏi, câu khách đáp, mức vui, câu hỏi tiếp, câu đáp, mức vui…].
## Đáp xong thì mình có câu hỏi tiếp cùng mạch, nên cuộc nói chuyện đi được vài lượt chứ không cụt.
## Câu đáp "" là dùng câu đã có trong "free" của nhân vật.

const CHAR := {
	"hung": [
		["Bác đi làm về muộn thế ạ?", "Muộn mới là bình thường. Về sớm, nhà lại hỏi.", 1, "Thế mai bác lại đi sớm ạ?", "Sáu giờ. Thành nếp rồi, đổi giờ thì không biết làm gì.", 1],
		["Tết này bác có về quê không ạ?", "", 1],
		["Điện thoại bác cứ rung kìa.", "", 0],
	],
	"linh": [
		["Em đi làm ca tối à?", "", 1, "Đứng cả tối chắc mỏi lắm nhỉ?", "Mỏi chân thôi anh. Cuối ca được ăn lẩu, thế là hòa.", 3],
		["Em quê ở đâu thế?", "", 1, "Tết trên ấy có gì vui không em?", "Vui lắm anh. Cả bản thức canh nồi bánh, trẻ con chạy quanh bếp, đứa nào cũng nhọ nhem.", 3],
		["Tết em có về nhà không?", "", 1],
	],
	"lua": [
		["Bà đi chợ sớm thế ạ?", "", 1, "Bà trồng những rau gì ạ?", "Cải cúc, xà lách, với cả mùi già. Mùi già để người ta đun nước tắm tất niên, năm nào cũng hết sớm.", 3],
		["Bà bán rau lâu chưa ạ?", "Hơn bốn mươi năm rồi cháu ạ. Từ hồi còn gánh bộ qua cầu.", 2, "Qua cầu sớm thế có rét không bà?", "Rét chứ. Nhưng gánh nặng thì người nó ấm.", 2],
		["Con cháu bà ở đâu ạ?", "", 1],
	],
	"viet": [
		["Anh về Việt Nam ăn Tết à?", "Ừ. Bên kia Tết là ngày đi làm. Anh toàn ăn Tết một mình với cái bánh chưng đông lạnh.", 2, "Bánh chưng đông lạnh ăn được không anh?", "Ăn được. Nhưng nó… im lặng quá.", 3],
		["Anh thấy Hà Nội khác nhiều không?", "Khác hết. Chỉ có tiếng còi xe là anh nhận ra ngay.", 2],
		["Anh nói tiếng Việt giỏi quá.", "Anh nói một mình trong bếp ba mươi năm đấy em. Sợ quên.", 3],
	],
	"hanh": [
		["Chị đi bán hàng à?", "", 1, "Dạo này bán được không chị?", "Được em ạ. Trẻ con thì Tết nào cũng phải có áo mới. Người lớn thì thôi.", 2],
		["Chị có lạnh không?", "Chị quen rồi. Có mỗi hai bàn tay là hay cóng.", 1, "Hay chị đút tay vào túi áo em cho đỡ gió?", "Thôi, chị kéo tay áo xuống là được. Cảm ơn em nhé.", 3],
		["Chị cứ nghỉ đi, em đi cẩn thận.", "Ừ. Lâu lắm mới có người bảo chị nghỉ.", 3],
	],
	"tamnga": [
		["Chị cố lên, sắp đến rồi!", "", 2],
		["Anh gọi bệnh viện báo trước chưa?", "Em gọi rồi! Mà em quên không nói tên vợ em! Em nói mỗi tên em!", 2, "Không sao, tới nơi người ta lo hết.", "Vâng, vâng. Anh nói gì em cũng tin hết!", 3],
	],
	"mai": [
		["Cô lên Hà Nội lâu chưa ạ?", "Cô đi chuyến xe từ ba giờ sáng. Say xe quá, chẳng dám ăn gì.", 2, "Cô ăn tạm gì cho đỡ mệt nhé?", "Cô có nắm cơm đây rồi. Gặp được nó rồi hai mẹ con cùng ăn.", 3],
		["Cô có lạ đường không ạ?", "Lạ chứ cháu. Phố nào cũng giống phố nào, cô cứ nhìn cái gì cao cao mà nhớ.", 2],
		["Con cô làm gì ở đây ạ?", "", 1],
	],
	"thang": [
		["Bác chở gì mà nặng thế ạ?", "", 0],
		["Bác cần cháu giúp bê không ạ?", "Tôi bê từ hồi cậu chưa đẻ. Lo lái đi.", 1, "Vâng, thế cháu đi êm cho bác.", "Ừ. Thế là giúp rồi đấy.", 3],
	],
	"bao": [
		["Anh đang livestream à?", "", 3, "Mười bảy người thì có đơn nào không anh?", "Có một đơn! Của mẹ anh! Mẹ anh đặt để ủng hộ tinh thần!", 4],
		["Bánh chưng nhà anh ngon không?", "", 3, "Sao mua mười chỉ tặng một hả anh?", "Vì tặng hai là anh lỗ! Cả nhà thấy chưa, buôn bán thật thà!", 4],
		["Chào cả nhà!", "", 3],
	],
	"quan": [
		["Anh đi công tác à?", "Ừ, gần như thế. Công việc của anh toàn là đi hỏi người ta.", 1, "Hỏi thế người ta có trả lời không anh?", "Người ngại thì nhiều. Người muốn nói mà chưa dám nói còn nhiều hơn.", 2],
		["Anh hay qua khu này không?", "Dạo này thì hay. Mỗi hôm một giờ khác nhau.", 1],
		["Tết anh có được nghỉ không?", "Nghề anh thì Tết là lúc bận nhất. Vợ anh quen rồi, để phần cơm thôi chứ không chờ nữa.", 2],
	],
	"medat": [
		["Bác đi xe có mệt không ạ?", "Mệt gì cháu. Ngồi xe khách bác còn trông hộ người ta đàn gà con cơ mà.", 3, "Gà con đi xe khách cũng ngoan bác nhỉ?", "Ngoan hơn người lớn. Người lớn say xe kêu to hơn.", 3],
		["Ở nhà Đạt có hay làm nũng không bác?", "", 2],
		["Mắt bác đau lâu chưa ạ?", "", 1],
	],
	"son": [
		["Run à?", "", 2, "Xe tao tắt máy rồi mà vẫn rung?", "…Thì nó rung dư âm.", 4],
		["Thảo là người thế nào?", "", 2],
		["Trong tay mày cầm gì đấy?", "Không cầm gì. Tao viết sẵn mười hai chủ đề nói chuyện. Mồ hôi trôi mất bốn cái rồi.", 4, "Còn lại những chủ đề gì?", "Cá voi, thời tiết, cá voi hồi nhỏ. Với một chữ tao không đọc ra.", 4],
	],
	"khoa": [
		["Em làm ở Hoàng Kim à?", "", 0, "Làm thế có mệt không em?", "Mệt thì không mệt lắm. Chỉ là về phòng không ngủ được.", 2],
		["Em quê ở đâu?", "", 0],
		["Lâu chưa gọi về nhà?", "", 0],
	],
	"van": [
		["Trong va li kia có gì hả chị?", "", 3, "Bốn mươi con vịt giống nhau hết hả chị?", "Ba mươi chín con giống nhau. Có một con đội mũ. Chị nghĩ nó là trưởng phòng.", 4],
		["Chị nhận ra nhầm lúc nào?", "Lúc chị mở ra định lấy cái áo khoác. Chị lôi lên một cái mỏ vịt.", 4],
		["Va li của chị có gì quan trọng không?", "Sổ quyết toán cả năm của công ty. Giờ chắc có người đang đọc mà không hiểu gì.", 3],
	],
	"quyet": [
		["Sao anh chị không đi chung xe?", "", 2, "Mười hai năm rồi cơ ạ?", "Mười hai năm, cãi nhau chắc được bốn nghìn trận. Anh thắng ba.", 4],
		["Cãi nhau từ bao giờ thế anh?", "Từ cái biển rẽ đi Bắc Ninh. Anh bảo rẽ, cô ấy bảo đừng.", 3, "Thế cuối cùng ai đúng hả anh?", "Bọn anh đã ăn trưa ở Bắc Ninh. Em tự hiểu đi.", 4],
	],
	"lap": [
		["Sao phải đúng từng phút hả ông?", "Vì người ta hẹn nhau dưới cái đồng hồ ấy. Nó sai một phút là có hai người lỡ nhau.", 3, "Có ai lỡ nhau thật chưa ông?", "Có một lần, năm bảy chín. Từ đấy tôi không để nó sai nữa.", 3],
		["Ông sửa đồng hồ lâu chưa ạ?", "", 2],
		["Đến sớm thì sao ạ?", "", 2],
	],
	"nguyet": [
		["Cô về đâu khuya thế ạ?", "Về chỗ có nhiều hoa. Ở đó người ta đang đợi tôi… từ chiều.", 2, "Ai đợi cô thế ạ?", "Đông lắm. Họ đứng quanh một ngọn đèn, không ai nói gì.", 3],
		["Cô có lạnh không?", "", 1],
		["Sao cô không mang dép?", "", 2],
	],
	"thu_dau": [
		["Chị đang… chạy trốn ạ?", "", 3, "Thế khách khứa thì sao hả chị?", "Bốn trăm khách, chị quen ba mươi. Ba trăm bảy mươi người kia chắc chưa biết đâu.", 4],
		["Chú rể đâu hả chị?", "", 3],
		["Chị ăn gì chưa?", "", 3],
	],
}

const GUEST := {
	"sinhvien": [
		["Về quê ăn Tết à em?", "Vâng, em đi từ hè tới giờ mới về đấy anh. Mẹ em gọi ba cuộc từ sáng rồi.", 3, "Về tới nhà việc đầu tiên làm gì?", "Ngủ ạ! Rồi dậy ăn, rồi lại ngủ.", 3],
		["Vali nặng thế, mang gì về đấy?", "", 2],
		["Thi xong hết chưa em?", "Xong rồi anh. Còn điểm thì để ra Tết em mới dám xem.", 3],
	],
	"vanphong": [
		["Tăng ca muộn thế à?", "Ừ, chốt sổ cuối năm. Đèn cả tầng tắt hết rồi, còn mỗi bàn mình sáng.", 1, "Thế bao giờ được nghỉ?", "Chiều hai chín. Sếp bảo thế, mình cứ tin tạm.", 2],
		["Cuối năm chắc bận lắm nhỉ?", "Bận. Nhưng ngồi xe thế này là đỡ rồi, không ai bắt mở máy tính.", 2],
	],
	"tatnien": [
		["Tất niên vui không anh?", "Vui! Hát được một bài, quên lời mất nửa bài. Mà không ai biết đâu nhé.", 3, "Anh hát bài gì thế?", "Tôi cũng không nhớ. Nhưng tôi hát hay lắm.", 4],
		["Anh ngồi vững nhé.", "Tôi vững như… như cái gì vững nhỉ. Như cậu đấy!", 3],
		["Về nhà vợ có mắng không anh?", "Không mắng. Vợ tôi chỉ nhìn thôi. Nhìn còn sợ hơn.", 3],
	],
	"dao": [
		["Đào đẹp thế, mua ở đâu đấy chị?", "Trên Nhật Tân em ạ. Chị đi ba vườn mới chọn được cành này đấy.", 3, "Ba vườn cơ ạ? Chị kỹ thế.", "Mẹ chị khó tính lắm. Năm ngoái hoa nở sớm hai ngày, cụ nhắc đến tận Trung thu.", 4],
		["Cành này chơi được đến rằm không chị?", "Được chứ. Hơ gốc qua lửa rồi cắm nước ấm, khéo còn quá rằm.", 3],
	],
	"nuocngoai": [
		["Where are you from?", "I'm from Canada. Very cold. Hà Nội cũng… lạnh, nhưng lạnh ướt!", 3, "Do you like Vietnamese food?", "Yes! Bún chả! Tôi ăn ba bát, one day!", 4],
		["Tết là năm mới, new year!", "Oh, new year! Everybody buys a tree and rides home with it. I love it!", 3],
	],
	"meconbenhvien": [
		["Cô cứ yên tâm, sắp đến rồi.", "Ừ, có cháu nói thế cô cũng đỡ sốt ruột.", 2, "Cô mang cháo vào cho anh ấy ạ?", "Ừ, cháo hành. Hồi bé cứ ốm là nó đòi, giờ hai mươi mấy tuổi vẫn đòi.", 3],
		["Bác sĩ bảo sao hả cô?", "Bảo bó bột ba tuần. Nó hỏi ngay là ba tuần có chạy xe được không, cô chỉ muốn đánh cho một cái.", 2],
	],
	"lua": [
		["Em đi đâu gấp thế?", "Có tí việc thôi anh. Việc vặt ấy mà.", 0, "Việc vặt mà vội thế?", "Anh hỏi kỹ thế, anh làm bên điều tra à?", 0],
		["Hẹn ai ngoài đấy à em?", "Hẹn thằng bạn. Bạn mới quen thôi.", 0],
	],
	"buonchuyen": [
		["Cô đi chợ mua gì ạ?", "Mua có mớ hành thôi, mà nghe được bốn chuyện. Lãi!", 4, "Chuyện nào hay nhất hả cô?", "Ông bán cá với bà bán đậu thôi không nói chuyện nữa. Cô nghi là yêu nhau.", 4],
		["Ngõ mình có chuyện gì vui không cô?", "", 4],
	],
	"khoecon": [
		["Con chú học gì ạ?", "Kỹ sư môi trường. Nó bảo để sau này sông Tô Lịch bơi được. Chú bảo con cứ bơi trước đi.", 4, "Đi xa thế chú có nhớ không?", "Nhớ gì, có điện thoại mà. …Chú học gọi video từ tháng trước rồi.", 4],
		["Chú đi đâu đấy ạ?", "Đi in cái ảnh nó ra. In to. Treo phòng khách.", 3],
	],
	"gatrong": [
		["Con gà đẹp thế anh!", "", 3, "Ba giờ sáng thì hàng xóm nói gì không anh?", "Hàng xóm đang đếm từng ngày tới giao thừa đấy em.", 4],
		["Nuôi lâu chưa anh?", "Tám tháng. Giờ con gái anh đặt tên cho nó rồi, anh không biết cúng kiểu gì nữa.", 4],
	],
	"xemboi": [
		["Thầy có hay không chị?", "Hay chứ! Thầy bảo năm nay chị mất tiền. Xong thầy thu năm trăm. Đúng ngay!", 4, "Thế chị có đi xem nữa không?", "Có. Thầy bảo chị sẽ quay lại mà.", 4],
		["Cuối năm đi lễ đông không chị?", "Đông lắm. Chị vái nhầm sang mâm nhà người ta, thôi coi như chúc hộ.", 3],
	],
	"capdoi": [
		["Anh ổn không ạ?", "Ổn. Mình đang học phân biệt mười hai màu hồng.", 2, "Hay anh chụp ảnh gửi chị chọn?", "…Sao bạn không nói sớm hơn hai tiếng nhỉ.", 4],
		["Anh mua quà Tết à?", "Mua khăn cho mẹ vợ. Khó hơn thi đại học.", 3],
	],
	"bacxeom": [
		["Bác chạy xe ôm lâu chưa ạ?", "Ba mươi năm. Đời xe thứ tư. Vợ thì vẫn đời đầu.", 4, "Bí quyết là gì hả bác?", "Xe thì thay dầu đúng hạn. Vợ thì về đúng giờ cơm.", 4],
		["Hồi xưa có app không bác?", "App là cái mồm tôi đây. Gọi một tiếng cả ngã tư nghe thấy.", 4],
	],
	"cogiao": [
		["Cô dạy môn gì ạ?", "Cô dạy văn. Nói xong câu ấy là ai cũng tự dưng ngồi thẳng lưng.", 3, "Hồi xưa em kém văn lắm cô ạ.", "Kém văn mà nói chuyện dễ nghe thế này là được rồi. Cô chấm lại cho bảy điểm.", 4],
		["Cô nghỉ Tết chưa ạ?", "Mai cô nghỉ. Học trò nghỉ từ hôm qua rồi, tức là đầu óc chúng nó nghỉ từ tuần trước.", 3],
	],
	"fan": [
		["Em xem clip nào của anh?", "Vụ gánh bún ạ! Em xem mười một lần. Lần nào em cũng mong anh phanh kịp.", 3, "Anh cũng mong thế đấy.", "Thế thì anh với em cùng phe rồi!", 4],
		["Em đội mũ chặt chưa?", "Chặt rồi ạ! Em còn mặc hai cái áo khoác nữa.", 3],
	],
	"baohiem": [
		["Bảo hiểm gì mà đắt thế chị?", "Đắt là vì có tên em trong bảng tính đấy.", 3, "Bao giờ thì em được giảm giá?", "Khi nào em chạy một tuần mà chị không ký được hợp đồng nào.", 4],
		["Nghề chị có vui không?", "Vui lúc khách gọi hỏi thăm. Buồn lúc khách gọi hỏi thủ tục.", 3],
	],
	"mugoi": [
		["Cô mang gối làm gì ạ?", "Gối trước phòng cháu phanh, gối sau phòng người ta không phanh.", 4, "Thế bên cạnh thì sao cô?", "Bên cạnh thì cô nhờ trời.", 4],
		["Cô có nóng không ạ?", "Ấm. Rét này cô còn định đeo cả chăn.", 3],
	],
}

## Hỏi hết chuyện riêng thì còn mấy câu xã giao này, có câu đáp trong Content.GENERIC_FREE.
const SMALL := ["Đường hôm nay đông quá nhỉ.", "Trời này đi xe lạnh thật.", "Cuối năm ai cũng vội."]
const NO_SMALL := ["nuocngoai", "tamnga", "nguyet", "thang"]

static func of(ride: Dictionary) -> Array:
	var c: String = ride.get("char", "guest")
	return GUEST.get(ride.get("archetype", ""), []) if c == "guest" else CHAR.get(c, [])

static func asked(ride: Dictionary) -> Dictionary:
	## Khách quen thì nhớ cả những chuyến trước, để lần sau không hỏi lại câu cũ.
	var c: String = ride.get("char", "guest")
	if c == "guest":
		if not ride.has("asked"): ride.asked = {}
		return ride.asked
	if not Game.s.has("asked"): Game.s.asked = {}
	if not Game.s.asked.has(c): Game.s.asked[c] = {}
	return Game.s.asked[c]

static func next(ride: Dictionary, n: int = 2) -> Array:
	## Những câu có thể hỏi tiếp, câu cùng mạch vừa nói đứng đầu.
	var done := asked(ride)
	var out: Array = []
	for ch in of(ride):
		for i in range(0, ch.size(), 3):
			if not done.has(ch[i]):
				if i > 0 and ride.get("last_q", "") == ch[i - 3]: out.push_front(ch[i])
				else: out.append(ch[i])
				break
	if not ride.get("char", "") in NO_SMALL and not ride.get("archetype", "") in NO_SMALL:
		for q in SMALL:
			if not ride.get("small", {}).has(q): out.append(q)
	return out.slice(0, n)

static func answer(ride: Dictionary, q: String) -> Dictionary:
	## {line, mood} cho câu q, rỗng nếu không phải câu có sẵn.
	for ch in of(ride):
		for i in range(0, ch.size(), 3):
			if ch[i] == q:
				var line: String = ch[i + 1]
				if line == "":
					for r in ride.get("free_rules", ride.get("free", [])):
						if Filters.has_any(q, r.k):
							line = r.line
							break
				return {"line": line, "mood": ch[i + 2]} if line != "" else {}
	return {}

static func mark(ride: Dictionary, q: String) -> void:
	ride.last_q = q
	if q in SMALL:
		if not ride.has("small"): ride.small = {}
		ride.small[q] = true
	else:
		asked(ride)[q] = true
