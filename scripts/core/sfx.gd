extends Node
## Âm thanh tổng hợp bằng code (không cần tệp âm thanh): tiếng máy xe, phố xá,
## còi, xóc ổ gà, va chạm, chuông điện thoại, tiếng tiền.
## Chế độ âm thanh mặc định trên web không có vang, nên giữ âm đơn giản.

const RATE := 22050
var streams := {}
var engine: AudioStreamPlayer
var ambience: AudioStreamPlayer
var rain: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var master_volume := 0.8

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	streams.engine = _make_engine()
	streams.ambience = _make_noise(2.0, 0.16, 0.02, true)
	streams.rain = _make_noise(2.0, 0.3, 0.6, true)
	streams.horn = _make_horn()
	streams.bump = _make_thud(0.18, 70.0, 0.9)
	streams.crash = _make_noise(0.45, 0.9, 0.5, false, true)
	streams.ding = _make_ding([880.0, 1320.0])
	streams.msg = _make_ding([660.0, 990.0])
	streams.tick = _make_thud(0.04, 900.0, 0.3)
	streams.coin = _make_ding([1046.0, 1568.0, 2093.0])
	streams.whistle = _make_whistle()
	streams.bark = _make_bark()
	engine = AudioStreamPlayer.new()
	engine.stream = streams.engine
	engine.volume_db = -14.0
	add_child(engine)
	ambience = AudioStreamPlayer.new()
	ambience.stream = streams.ambience
	ambience.volume_db = -20.0
	add_child(ambience)
	rain = AudioStreamPlayer.new()
	rain.stream = streams.rain
	rain.volume_db = -80.0
	add_child(rain)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)

func start_loops() -> void:
	if not engine.playing:
		engine.play()
	if not ambience.playing:
		ambience.play()
	if not rain.playing:
		rain.play()

func set_engine(speed01: float, throttle: float) -> void:
	engine.pitch_scale = 0.7 + speed01 * 1.1 + throttle * 0.15
	engine.volume_db = -18.0 + throttle * 5.0 + speed01 * 3.0

func set_rain(amount: float) -> void:
	rain.volume_db = linear_to_db(max(0.0001, amount * 0.5))

func play(name: String, vol_db: float = -6.0, pitch: float = 1.0) -> void:
	if not streams.has(name):
		return
	for p in _pool:
		if not p.playing:
			p.stream = streams[name]
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return

func _wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v := int(clamp(samples[i], -1.0, 1.0) * 32000.0)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w

func _make_engine() -> AudioStreamWAV:
	# tiếng máy xe số: chuỗi nổ đều 50 Hz có hài, thêm chút nhiễu
	var n := int(RATE * 0.4)
	var s := PackedFloat32Array()
	s.resize(n)
	var f := 50.0
	for i in n:
		var t := float(i) / RATE
		var ph := fmod(t * f, 1.0)
		var pulse := exp(-ph * 9.0)
		s[i] = (pulse * 0.6 + sin(TAU * f * 2.0 * t) * 0.15 + (randf() - 0.5) * 0.08) * 0.8
	return _wav(s, true)

func _make_noise(dur: float, amp: float, bright: float, loop: bool, decay: bool = false) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	for i in n:
		var w := randf() * 2.0 - 1.0
		lp = lerp(lp, w, 0.02 + bright * 0.6)
		var env := 1.0
		if decay:
			env = exp(-float(i) / n * 6.0)
		s[i] = lp * amp * env * (2.5 if bright < 0.1 else 1.0)
	if loop:
		# làm mượt chỗ nối vòng
		var fade := 400
		for i in fade:
			var a := float(i) / fade
			s[i] = s[i] * a + s[n - fade + i] * (1.0 - a)
	return _wav(s, loop)

func _make_horn() -> AudioStreamWAV:
	var n := int(RATE * 0.35)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env: float = min(1.0, t * 60.0) * min(1.0, (0.35 - t) * 30.0)
		var a = sign(sin(TAU * 415.0 * t)) * 0.25 + sign(sin(TAU * 523.0 * t)) * 0.2
		s[i] = a * env * 0.7
	return _wav(s, false)

func _make_bark() -> AudioStreamWAV:
	## Hai tiếng sủa ngắn.
	var n := int(RATE * 0.5)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := fmod(t, 0.26)
		var env: float = min(1.0, u * 90.0) * exp(-u * 22.0)
		ph += TAU * (520.0 - u * 1700.0) / RATE
		s[i] = (sin(ph) + 0.5 * sin(ph * 2.0) + (randf() - 0.5) * 0.7) * env * 0.6
	return _wav(s, false)

func _make_thud(dur: float, freq: float, amp: float) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		s[i] = sin(TAU * freq * t * (1.0 - t * 2.0)) * exp(-t * 25.0) * amp + (randf() - 0.5) * exp(-t * 60.0) * 0.4
	return _wav(s, false)

func _make_ding(freqs: Array) -> AudioStreamWAV:
	var seg := 0.11
	var n := int(RATE * (seg * freqs.size() + 0.25))
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for k in freqs.size():
			var t0: float = t - k * seg
			if t0 > 0.0:
				v += sin(TAU * freqs[k] * t0) * exp(-t0 * 9.0) * 0.35
		s[i] = v
	return _wav(s, false)

func _make_whistle() -> AudioStreamWAV:
	# còi công an thổi hai tiếng
	var n := int(RATE * 0.9)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var on := 1.0 if (t < 0.3 or (t > 0.45 and t < 0.85)) else 0.0
		s[i] = sin(TAU * (2800.0 + sin(TAU * 30.0 * t) * 120.0) * t) * 0.25 * on
	return _wav(s, false)
