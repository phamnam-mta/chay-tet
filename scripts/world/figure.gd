class_name Figure
extends RefCounted
## Người dùng chung cho cả thành phố: cùng dáng tròn, có khớp với nhân vật trong các cảnh ở nhà.
## Mặt quay về +Z, chân chạm y = 0.

## o: pose (stand, walk, stool, ride, back), step (0..1, nhịp bước), shirt, pants, skin, hair, shoes,
##    helmet, female, non, mask, short_sleeve, q (độ mịn)
static func add(k: MeshKit, xf: Transform3D, o: Dictionary) -> void:
	var q: int = o.get("q", 7)
	var skin: Color = o.get("skin", Color("#d9a27c"))
	var shirt: Color = o.get("shirt", Color("#2c6fbb"))
	var pants: Color = o.get("pants", Color("#39404d"))
	var hair: Color = o.get("hair", Color("#1f1a18"))
	var shoes: Color = o.get("shoes", Color("#2a2523"))
	var pose: String = o.get("pose", "stand")
	var sleeve: Color = skin if o.get("short_sleeve", false) else shirt
	var hip := Vector3(0, 0.86, 0)
	var lean := 0.0
	var leg: Array = []            # [gối, cổ chân] cho chân trái, phải
	var arm: Array = []            # [khuỷu, bàn tay]
	match pose:
		"walk":
			var w := sin(TAU * float(o.get("step", 0.0)))
			hip.y = 0.84 + 0.02 * absf(cos(TAU * float(o.get("step", 0.0))))
			lean = 0.05
			for s in [-1.0, 1.0]:
				var f: float = w * s
				leg.append([Vector3(0.1 * s, 0.46, 0.05 + f * 0.2), Vector3(0.1 * s, 0.08 + maxf(0.0, -f) * 0.14, f * 0.36 - 0.03)])
				arm.append([Vector3(0.27 * s, 1.09, -0.03 - f * 0.12), Vector3(0.27 * s, 0.88, 0.07 - f * 0.24)])
		"stool":
			hip.y = 0.4
			for s in [-1.0, 1.0]:
				leg.append([Vector3(0.14 * s, 0.44, 0.4), Vector3(0.15 * s, 0.07, 0.42)])
				arm.append([Vector3(0.27 * s, 0.6, 0.1), Vector3(0.1 * s, 0.58, 0.34)])
		"ride":
			hip = Vector3(0, 0.93, -0.12)
			lean = 0.12
			for s in [-1.0, 1.0]:
				leg.append([Vector3(0.21 * s, 0.86, 0.32), Vector3(0.15 * s, 0.47, 0.22)])
				arm.append([Vector3(0.31 * s, 1.14, 0.2), Vector3(0.29 * s, 1.13, 0.56)])
		"back":
			hip = Vector3(0, 0.97, -0.6)
			lean = 0.06
			for s in [-1.0, 1.0]:
				leg.append([Vector3(0.24 * s, 0.88, -0.16), Vector3(0.23 * s, 0.5, -0.28)])
				arm.append([Vector3(0.29 * s, 1.2, -0.5), Vector3(0.2 * s, 1.06, -0.26)])
		_:
			for s in [-1.0, 1.0]:
				leg.append([Vector3(0.1 * s, 0.45, 0.02), Vector3(0.11 * s, 0.08, -0.01)])
				arm.append([Vector3(0.29 * s, 1.1, -0.03), Vector3(0.28 * s, 0.86, 0.07)])
	var up := Vector3(0, cos(lean), sin(lean))
	var body := xf * Transform3D(Basis(Vector3.RIGHT, lean), hip)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		k.limb(xf, hip + Vector3(0.085 * s, 0, 0), leg[i][0], 0.088, 0.07, pants, q)
		k.limb(xf, leg[i][0], leg[i][1], 0.068, 0.048, pants, q)
		k.sq(xf * Transform3D(Basis(), leg[i][1] + Vector3(0, -0.03, 0.055)), Vector3(0.055, 0.045, 0.125), 0.8, shoes, q, 4)
		var sh := hip + up * 0.41 + Vector3(0.18 * s, 0, 0)
		if not (o.get("wave", false) and i == 1):
			k.limb(xf, sh, arm[i][0], 0.062, 0.05, shirt, q)
			k.limb(xf, arm[i][0], arm[i][1], 0.047, 0.036, sleeve, q)
			k.sq(xf * Transform3D(Basis(), arm[i][1]), Vector3(0.042, 0.05, 0.045), 1.0, skin, q, 4)
	# thân: vai rộng hơn eo
	k.sq(body * Transform3D(Basis(), Vector3(0, 0.0, 0)), Vector3(0.165, 0.11, 0.13), 0.85, pants, q + 1, 5)
	k.sq(body * Transform3D(Basis(), Vector3(0, 0.25, 0)), Vector3(0.195 if o.get("female", false) else 0.215, 0.25, 0.135), 0.72, shirt, q + 2, 6)
	k.limb(body, Vector3(0, 0.46, 0.0), Vector3(0, 0.56, 0.01), 0.055, 0.05, skin, q)
	var hd := body * Transform3D(Basis(Vector3.RIGHT, -lean * 0.8), Vector3(0, 0.66, 0.02))
	k.sq(hd, Vector3(0.118, 0.142, 0.13), 0.95, skin, q + 2, 6)
	for s in [-1.0, 1.0]:
		k.sq(hd * Transform3D(Basis(), Vector3(0.043 * s, 0.015, 0.119)), Vector3(0.013, 0.018, 0.009), 1.0, Color("#1b1412"), 5, 3)
		k.sq(hd * Transform3D(Basis(), Vector3(0.12 * s, 0.0, -0.005)), Vector3(0.016, 0.034, 0.024), 1.0, skin, 5, 3)
	k.sq(hd * Transform3D(Basis(), Vector3(0, -0.018, 0.132)), Vector3(0.014, 0.022, 0.016), 1.0, skin.darkened(0.05), 5, 3)
	if o.get("mask", false):
		k.sq(hd * Transform3D(Basis(), Vector3(0, -0.055, 0.04)), Vector3(0.107, 0.062, 0.103), 0.8, Color("#dfe7ee"), q + 1, 4)
	if o.has("helmet"):
		var hc: Color = o.helmet
		k.sq(hd * Transform3D(Basis(), Vector3(0, 0.065, -0.012)), Vector3(0.158, 0.135, 0.175), 0.92, hc, q + 3, 6)
		k.sq(hd * Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0, 0.045, 0.165)), Vector3(0.115, 0.014, 0.07), 0.7, hc.darkened(0.35), q + 1, 4)
		k.limb(hd, Vector3(-0.122, 0.0, 0.02), Vector3(0.0, -0.142, 0.05), 0.009, 0.009, Color("#22201f"), 4)
		k.limb(hd, Vector3(0.122, 0.0, 0.02), Vector3(0.0, -0.142, 0.05), 0.009, 0.009, Color("#22201f"), 4)
	else:
		k.sq(hd * Transform3D(Basis(), Vector3(0, 0.045, -0.024)), Vector3(0.127, 0.123, 0.128), 0.95, hair, q + 2, 6)
		k.sq(hd * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.02, 0.105, 0.075)), Vector3(0.098, 0.034, 0.055), 0.9, hair, q, 4)
	if o.get("female", false):
		k.limb(hd, Vector3(0, 0.03, -0.11), Vector3(0, -0.2, -0.13), 0.075, 0.035, hair, q)
	if o.get("non", false):
		k.cone(hd * Vector3(0, 0.075, 0), 0.31, 0.2, Color("#e7d9a8"), 14)
