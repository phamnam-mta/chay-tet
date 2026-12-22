class_name Narr
extends RefCounted
## Người dẫn chuyện: các đoạn cố định nằm ngoài dữ liệu truyện, và cách đọc những câu có
## số tiền hoặc tên quê thay đổi theo từng người chơi (đọc bản gọn không có số, chữ vẫn hiện đủ).

const KEY := "narr"
const INTRO := "Hai mươi ba tháng Chạp. Bạn lên Hà Nội hai năm, ngày đứng chuyền may, tối chạy thêm xe ôm. Tháng mười xưởng đóng cửa, bạn chạy xe cả ngày. Tiền nhà còn nợ, vé về quê chưa mua. Và ở nhà, chưa ai biết chuyện cái xưởng."
const FIXED := {
	"dawn": "Sáng sớm. Khu trọ Triều Khúc còn ướt sương. Đạt đã đi làm, Sơn còn ngủ, chân thò ra khỏi chăn.",
	"help1": "Lái bằng WASD hoặc phím mũi tên. Nhận cuốc xong, đi theo vạch xanh tới cột sáng vàng: khách đứng đó vẫy tay. Dừng trong vòng tròn là khách tự lên xe.",
	"help2": "Nhấn P để mở điện thoại nhận cuốc. Khách ngồi sau sẽ nói chuyện với bạn: bấm 1 2 3 hoặc chuột để chọn câu trả lời, hoặc nhấn T để tự nói.",
	"wait_hung": "Ông Hưng không đi vào ngõ nào. Ông băng qua đường, ngồi xuống ghế chờ xe buýt, mở cái điện thoại cũ ra nhìn rất lâu.",
	"wait_linh": "Linh chưa vào quán. Một người đàn ông đội mũ lưỡi trai đứng chờ cô ở cửa, nói gì đó rất ngắn. Cô cúi đầu.",
	"wait": "Bạn đứng chờ một phút. Phố vẫn ồn như thế.",
	"noon": "Cơm bụi trưa: 30.000đ. Bạn ngồi nghỉ dưới gầm cầu vượt, xem lại tin nhắn.",
	"dusk": "Bát phở vội: 35.000đ. Trời tối nhanh, đèn đường bật lên.",
	"four": "Bốn giờ sáng. Bạn dắt xe vào ngõ, cả khu trọ đang ngủ.",
	"late": "Đêm vắng, giá cao hơn, nhưng sáng mai sẽ mệt. Nghe nói chợ Long Biên họp từ một giờ sáng.",
	"stop": "Tiếng còi rít. Một anh cảnh sát giơ gậy chỉ vào lề.",
	"alco1": "Chốt kiểm tra nồng độ cồn. Anh cảnh sát đưa ống thổi.",
	"alco2": "Máy kêu bíp bíp. Màn hình hiện một con số đỏ.",
	"alco3": "Bạn đi bộ về phòng trọ. Đêm lạnh, đường dài.",
	"alco_ok": "Chốt kiểm tra nồng độ cồn. Bạn thổi vào ống. Máy im lặng.",
	"alco_bye": "“Được rồi. Đi cẩn thận, cuối năm nhiều người say lắm.”",
}
## [mẫu tìm, câu đọc]
const RULES := [
	["^Bạn có bảy ngày\\..*", "Bạn có bảy ngày. Tiền nhà còn nợ. Vé xe về quê thì mỗi ngày một đắt."],
	["^Chuyến xe khách cuối cùng về .*? rời bến .*? lúc", "Chuyến xe khách cuối cùng về quê rời bến lúc"],
	["^.* giờ .*?, đầu ngõ nhà mình\\.", "Đầu ngõ nhà mình."],
	["^Bạn còn nợ chủ trọ .*?đ\\.", "Bạn vẫn còn nợ tiền chủ trọ."],
	["^Ví của bạn âm .*?đ\\.", "Ví của bạn đang âm."],
	["^Biên bản: điều khiển.*", "Biên bản: điều khiển xe máy khi trong người có nồng độ cồn. Phạt tiền, tạm giữ xe đến sáng."],
	["30\\.000đ", "ba mươi nghìn"],
	["35\\.000đ", "ba mươi lăm nghìn"],
]
static var _rx: Array = []

static func spoken(text: String) -> String:
	if _rx.is_empty():
		for r in RULES:
			_rx.append(RegEx.create_from_string(r[0]))
	for i in RULES.size():
		text = _rx[i].sub(text, RULES[i][1])
	return text
