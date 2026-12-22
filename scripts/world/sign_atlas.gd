class_name SignAtlas
extends Node
## Vẽ sẵn chữ biển hiệu vào một tấm ảnh lớn (mỗi biển một ô 512x128).
## Tên cửa hàng đều tự đặt hoặc là từ chung, không dùng thương hiệu thật.

const TEXTS := ["PHỞ GIA TRUYỀN", "BÚN CHẢ", "CƠM BÌNH DÂN", "BÁNH MÌ PATE", "TẠP HÓA MINH AN",
	"SỬA XE MÁY", "CẮT TÓC NAM", "ĐIỆN THOẠI - SIM", "VÀNG BẠC KIM HOA", "MỨT TẾT - BÁNH KẸO",
	"HOA TƯƠI NGỌC LAN", "ĐÈN LỒNG - HÀNG MÃ", "NHÀ THUỐC AN KHANG", "PHOTO - IN ẤN", "QUẦN ÁO TRẺ EM",
	"GIẶT LÀ", "BIA HƠI HÀ THÀNH", "CHÁO SƯỜN", "BÚN RIÊU CUA", "ÁO DÀI MAY ĐO",
	"ĐẶT VÉ XE TẾT", "CHÚC MỪNG NĂM MỚI", "NHÀ TRỌ", "CÀ PHÊ PHỐ", "XÔI XÉO",
	"BÁNH CHƯNG - GIÒ CHẢ", "KHÓA - CHÌA", "ĐỒ ĐIỆN DÂN DỤNG", "BẾN XE GIÁP BÁT", "GA HÀ NỘI",
	"CHỢ LONG BIÊN", "BỆNH VIỆN", "CHỢ HOA XUÂN", "NHÀ TẠM LÁNH BÌNH MINH", "TÒA NHÀ HOÀNG KIM",
	"THÀNH HƯNG GROUP", "KHU CÔNG NGHIỆP", "TRÀ CHANH", "NEM CHUA RÁN", "BÚN ĐẬU"]
const COLS := 4
const ROWS := 10
const CW := 512
const CH := 128
const SCHEMES := [
	[Color("#c8102e"), Color("#ffd54a")], [Color("#1f4fa3"), Color("#ffffff")],
	[Color("#ffd54a"), Color("#b3001b")], [Color("#f4f1e8"), Color("#1d3f8f")],
	[Color("#0f7a5a"), Color("#fff6d6")], [Color("#e2601f"), Color("#ffffff")]]

static var texture: Texture2D
static var is_ready := false
signal built

static func uv_for(index: int) -> Rect2:
	var i := index % (COLS * ROWS)
	var x := i % COLS
	var y := i / COLS
	return Rect2(Vector2(float(x) / COLS, float(y) / ROWS), Vector2(1.0 / COLS, 1.0 / ROWS))

static func index_of(text: String) -> int:
	return max(0, TEXTS.find(text))

func build() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(CW * COLS, CH * ROWS)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var font: Font = load("res://assets/fonts/BeVietnamPro-Bold.ttf")
	for k in TEXTS.size():
		var sch: Array = SCHEMES[k % SCHEMES.size()] if TEXTS[k] != "CHÚC MỪNG NĂM MỚI" else SCHEMES[0]
		var bg := ColorRect.new()
		bg.color = sch[0]
		bg.position = Vector2((k % COLS) * CW, (k / COLS) * CH)
		bg.size = Vector2(CW, CH)
		vp.add_child(bg)
		var border := ReferenceRect.new()
		border.border_color = sch[1]
		border.border_width = 5
		border.editor_only = false
		border.position = bg.position + Vector2(8, 8)
		border.size = bg.size - Vector2(16, 16)
		vp.add_child(border)
		var l := Label.new()
		l.text = TEXTS[k]
		l.add_theme_font_override("font", font)
		var fs := 58 if TEXTS[k].length() < 13 else (46 if TEXTS[k].length() < 18 else 36)
		l.add_theme_font_size_override("font_size", fs)
		l.add_theme_color_override("font_color", sch[1])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = bg.position
		l.size = bg.size
		vp.add_child(l)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if img and not img.is_empty():
		img.generate_mipmaps()
		texture = ImageTexture.create_from_image(img)
	else:
		var fallback := Image.create(8, 8, false, Image.FORMAT_RGB8)
		fallback.fill(Color("#c8102e"))
		texture = ImageTexture.create_from_image(fallback)
	vp.queue_free()
	is_ready = true
	built.emit()
