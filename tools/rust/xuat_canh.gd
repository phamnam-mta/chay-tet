extends SceneTree
## Xuất các cảnh có sáng tính sẵn: godot --headless -s tools/rust/xuat_canh.gd
## Mỗi lưới: số mặt, từng mặt {tên, số đỉnh, số chỉ mục}, rồi đỉnh 36 byte (vị trí, pháp tuyến, uv, màu, uv2) và chỉ mục.
func _init() -> void:
	for f in ["phong", "canh_com", "canh_pho", "canh_lau", "canh_tra_da", "canh_que"]:
		var m: ArrayMesh = load("res://assets/room/%s.res" % f)
		var o := StreamPeerBuffer.new()
		o.put_32(m.get_surface_count())
		var total := 0
		for i in m.get_surface_count():
			var a := m.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var c = a[Mesh.ARRAY_COLOR]
			var u = a[Mesh.ARRAY_TEX_UV]
			var w = a[Mesh.ARRAY_TEX_UV2]
			var ix = a[Mesh.ARRAY_INDEX]
			var name := m.surface_get_name(i).to_utf8_buffer()
			o.put_32(name.size()); o.put_data(name)
			var cnt: int = ix.size() if ix else v.size()
			o.put_32(v.size()); o.put_32(cnt)
			total += cnt / 3
			for j in v.size():
				o.put_float(v[j].x); o.put_float(v[j].y); o.put_float(v[j].z)
				o.put_8(roundi(n[j].x * 127)); o.put_8(roundi(n[j].y * 127)); o.put_8(roundi(n[j].z * 127)); o.put_8(0)
				o.put_float(u[j].x if u else 0.0); o.put_float(u[j].y if u else 0.0)
				var q: Color = c[j] if c else Color.WHITE
				o.put_u8(q.r8); o.put_u8(q.g8); o.put_u8(q.b8); o.put_u8(q.a8)
				o.put_float(w[j].x if w else 0.0); o.put_float(w[j].y if w else 0.0)
			for j in cnt: o.put_32(ix[j] if ix else j)
		var fl := FileAccess.open("res://rust/data/canh/%s.bin" % f, FileAccess.WRITE)
		fl.store_buffer(o.data_array)
		print(f, " ", m.get_surface_count(), " mặt ", total, " tam giác ", o.data_array.size())
	for f in ["sang", "toi", "dem", "com_a", "pho_a", "lau_a", "tra_da_a", "que_a"]:
		var im: Image = load("res://assets/room/luoi_%s.res" % f)
		im.convert(Image.FORMAT_RGBAH)
		var fl := FileAccess.open("res://rust/data/canh/luoi_%s.bin" % f, FileAccess.WRITE)
		fl.store_32(im.get_width()); fl.store_32(im.get_height())
		fl.store_buffer(im.get_data())
	quit()
