class_name Hometowns
extends RefCounted
## Quê của người chơi: 62 tỉnh thành (tên quen gọi trước khi sáp nhập, trừ Hà Nội).
## Quê quyết định giá vé, giờ về tới nhà ở đoạn kết, và cách gọi bố mẹ mặc định.

const REGIONS := ["Miền Bắc", "Miền Trung · Tây Nguyên", "Miền Nam"]
# tên: [vùng, số giờ xe khách từ Hà Nội (ước chừng)]
const LIST := {
	"Bắc Giang": [0, 2], "Bắc Kạn": [0, 4], "Bắc Ninh": [0, 1], "Cao Bằng": [0, 7], "Điện Biên": [0, 10],
	"Hà Giang": [0, 7], "Hà Nam": [0, 2], "Hải Dương": [0, 2], "Hải Phòng": [0, 2], "Hòa Bình": [0, 2],
	"Hưng Yên": [0, 2], "Lai Châu": [0, 9], "Lạng Sơn": [0, 3], "Lào Cai": [0, 5], "Nam Định": [0, 2],
	"Ninh Bình": [0, 2], "Phú Thọ": [0, 2], "Quảng Ninh": [0, 3], "Sơn La": [0, 7], "Thái Bình": [0, 3],
	"Thái Nguyên": [0, 2], "Tuyên Quang": [0, 3], "Vĩnh Phúc": [0, 2], "Yên Bái": [0, 4],
	"Thanh Hóa": [1, 4], "Nghệ An": [1, 6], "Hà Tĩnh": [1, 7], "Quảng Bình": [1, 10], "Quảng Trị": [1, 12],
	"Huế": [1, 13], "Đà Nẵng": [1, 15], "Quảng Nam": [1, 16], "Quảng Ngãi": [1, 18], "Bình Định": [1, 21],
	"Phú Yên": [1, 23], "Khánh Hòa": [1, 25], "Ninh Thuận": [1, 27], "Bình Thuận": [1, 29],
	"Kon Tum": [1, 20], "Gia Lai": [1, 22], "Đắk Lắk": [1, 25], "Đắk Nông": [1, 27], "Lâm Đồng": [1, 29],
	"TP. Hồ Chí Minh": [2, 34], "Bà Rịa - Vũng Tàu": [2, 35], "Bình Dương": [2, 34], "Bình Phước": [2, 33],
	"Đồng Nai": [2, 34], "Tây Ninh": [2, 36], "Long An": [2, 35], "Tiền Giang": [2, 36], "Bến Tre": [2, 37],
	"Trà Vinh": [2, 38], "Vĩnh Long": [2, 37], "Đồng Tháp": [2, 38], "An Giang": [2, 39], "Kiên Giang": [2, 40],
	"Cần Thơ": [2, 38], "Hậu Giang": [2, 39], "Sóc Trăng": [2, 39], "Bạc Liêu": [2, 40], "Cà Mau": [2, 42],
}
const OLD_KEYS := {"bac": "Nam Định", "trung": "Quảng Bình", "nam": "Cần Thơ"}   # bản lưu cũ
const CALLS := [["mẹ", "bố"], ["mẹ", "ba"], ["mạ", "ba"], ["má", "ba"], ["má", "tía"], ["mẹ", "cha"], ["bầm", "bố"], ["u", "thầy"]]
const MY_DINH := ["Bắc Giang", "Bắc Kạn", "Bắc Ninh", "Cao Bằng", "Điện Biên", "Hà Giang", "Hòa Bình", "Lai Châu", "Lạng Sơn",
	"Lào Cai", "Phú Thọ", "Quảng Ninh", "Sơn La", "Thái Nguyên", "Tuyên Quang", "Vĩnh Phúc", "Yên Bái"]
const NUM := ["Mười hai", "Một", "Hai", "Ba", "Bốn", "Năm", "Sáu", "Bảy", "Tám", "Chín", "Mười", "Mười một"]

static func resolve(home: String) -> String:
	home = OLD_KEYS.get(home, home)
	return home if LIST.has(home) else "Nam Định"

static func hours(home: String) -> int:
	return LIST[resolve(home)][1]

static func region(home: String) -> int:
	return LIST[resolve(home)][0]

static func default_call(home: String) -> int:
	home = resolve(home)
	if home in ["Quảng Bình", "Quảng Trị", "Huế"]:
		return 2
	if region(home) == 2 or home in ["Bình Định", "Phú Yên", "Khánh Hòa", "Ninh Thuận", "Bình Thuận"]:
		return 3
	return 0 if region(home) == 0 or home in ["Thanh Hóa", "Nghệ An", "Hà Tĩnh"] else 1

static func ticket_mult(home: String) -> float:
	var h := hours(home)
	return 1.0 if h <= 7 else (1.25 if h <= 18 else 1.6)

static func station(home: String) -> String:
	return "Mỹ Đình" if resolve(home) in MY_DINH else "Giáp Bát"

static func eve_on_road(home: String) -> bool:
	## Xe rời bến 16 giờ ngày 30: đi quá 7 tiếng thì giao thừa còn ở trên xe.
	return hours(home) > 7

static func arrival(home: String) -> String:
	## "Sáu giờ tối", "Hai giờ sáng mùng Một"...
	var at := 16 + hours(home)
	var h := at % 24
	var part := "sáng" if h < 11 else ("trưa" if h < 13 else ("chiều" if h < 18 else ("tối" if h < 22 else "đêm")))
	if h == 0:
		part = "đêm"
	return "%s giờ %s%s" % [NUM[h % 12], part, ["", " mùng Một", " mùng Hai"][at / 24]]
