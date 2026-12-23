extends RefCounted
## Số đo của các cảnh có sáng tính sẵn (tools/bake/canh.gd), dùng cả lúc tính lẫn lúc chơi.
## den: bóng đèn thấy được [vị trí, bán kính, màu, độ sáng]; key: nguồn sáng chính để tính bóng người.

const SETS := {
	"com": {"max": 16.0, "gain": 1.0, "key": Vector3(3.0, 6.0, -6.0), "sky": Color("#cfe2ea"), "phoi": 1.3, "G0": Vector3(-4.4, 0.1, -3.0), "G1": Vector3(3.6, 2.6, 2.6), "GN": Vector3i(17, 7, 13), "hat": 0.0165, "den": []},
	"pho": {"max": 10.0, "gain": 1.0, "key": Vector3(0.35, 2.2, 0.0), "sky": Color("#171b30"), "phoi": 1.9, "G0": Vector3(-4.6, 0.1, -3.4), "G1": Vector3(3.6, 2.6, 2.4), "GN": Vector3i(17, 7, 13), "hat": 0.0165,
		"den": [[Vector3(0.6, 2.05, -0.75), 0.045, Color("#ffdca0"), 5.0], [Vector3(-1.4, 2.20, -0.55), 0.045, Color("#ffdca0"), 5.0], [Vector3(2.5, 2.02, -1.1), 0.045, Color("#ffdca0"), 5.0]]},
	"lau": {"max": 10.0, "gain": 1.0, "key": Vector3(0.1, 2.2, -0.2), "sky": Color("#1a1722"), "phoi": 1.75, "G0": Vector3(-3.3, 0.1, -2.3), "G1": Vector3(3.3, 2.6, 2.5), "GN": Vector3i(15, 7, 11), "hat": 0.0150,
		"den": [[Vector3(-0.8, 2.12, -0.5), 0.045, Color("#ffd9a0"), 5.0], [Vector3(1.0, 2.17, -0.6), 0.045, Color("#ffd9a0"), 5.0]]},
	"tra_da": {"max": 10.0, "gain": 1.0, "key": Vector3(-1.55, 3.7, 0.2), "sky": Color("#141a30"), "phoi": 2.1, "G0": Vector3(-3.6, 0.1, -3.0), "G1": Vector3(3.0, 2.4, 2.4), "GN": Vector3i(15, 7, 12), "hat": 0.0150,
		"den": [[Vector3(-1.62, 3.72, -1.3), 0.10, Color("#ffcf8e"), 5.0], [Vector3(1.25, 1.85, -0.75), 0.040, Color("#ffdca0"), 5.0]]},
	"que": {"max": 22.0, "gain": 1.0, "key": Vector3(-0.35, 2.2, 0.75), "sky": Color("#3a4468"), "phoi": 1.7, "G0": Vector3(-2.7, 0.1, -1.65), "G1": Vector3(2.7, 2.4, 2.6), "GN": Vector3i(13, 7, 11), "hat": 0.0125,
		"den": [[Vector3(-0.35, 2.18, 0.75), 0.045, Color("#ffd9a0"), 5.0]]},
}
