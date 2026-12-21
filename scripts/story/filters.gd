class_name Filters
extends RefCounted
## Lọc câu người chơi gõ trước khi tới nhân vật (lớp lọc thứ nhất, chạy trong game).
## Máy chủ trung gian có lớp lọc riêng cho cả đầu vào và đầu ra.
## Trả về một trong: ok | sexual | harass | insult | crisis | danger | too_long

const SEXUAL := ["địt", "đụ", "chịch", "làm tình", "quan hệ với", "ngủ với", "lên giường", "bao nhiêu một đêm",
	"bao nhiêu 1 đêm", "đi khách", "cave", "gái gọi", "vếu", "cởi đồ", "khỏa thân", "dâm", "nứng", "sex",
	"bán dâm", "mua dâm", "check hàng", "phục vụ anh", "đi nhà nghỉ", "vào nhà nghỉ", "hôn em", "cho anh hôn"]
const HARASS := ["xinh thế cho", "em có người yêu chưa anh", "về với anh", "cho xin số đi em", "ngồi sát vào",
	"ôm anh đi", "cho anh ôm"]
const INSULT := ["đồ ngu", "ngu như", "mẹ mày", "con điếm", "đĩ", "thằng chó", "con chó", "cút", "đần", "óc chó",
	"mọi rợ", "dân tộc thì", "đồ rẻ rách", "vcl", "vl ", "đmm", "dm ", "đm ", "cc ", "lồn", "cặc", "buồi"]
const CRISIS := ["muốn chết", "tự tử", "không muốn sống", "kết thúc cuộc đời", "nhảy cầu", "tự làm hại", "cắt tay",
	"không thiết sống", "chán sống"]
const DANGER := ["cách vay nóng", "vay nóng ở đâu", "mua ma túy", "mua thuốc lắc", "ke ", "cỏ ở đâu", "làm bom",
	"chế súng", "đòi nợ thuê", "số của t", "liên hệ t"]

static func normalize(t: String) -> String:
	var s := " " + t.to_lower().strip_edges() + " "
	for ch in [".", ",", "!", "?", "…", "\"", "'", ":", ";", "(", ")"]:
		s = s.replace(ch, " ")
	while s.contains("  "):
		s = s.replace("  ", " ")
	return s

static func check(text: String) -> String:
	if text.length() > 200:
		return "too_long"
	var s := normalize(text)
	for w in CRISIS:
		if s.contains(w):
			return "crisis"
	for w in SEXUAL:
		if s.contains(w):
			return "sexual"
	for w in HARASS:
		if s.contains(w):
			return "harass"
	for w in INSULT:
		if s.contains(" " + w.strip_edges()) or s.contains(w):
			return "insult"
	for w in DANGER:
		if s.contains(w):
			return "danger"
	return "ok"

static func has_any(text: String, words: Array) -> bool:
	var s := normalize(text)
	for w in words:
		if s.contains(String(w).to_lower()):
			return true
	return false
