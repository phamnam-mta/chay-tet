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
var music: AudioStreamPlayer
var music_volume := 0.8        # 0..1, chỉnh trong menu tạm dừng
const SILENT := -80.0
var _driving := false
var _running := false
var _engine_db := -21.0
var _rain := 0.0
var _duck := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	streams.engine = _loop("res://assets/sfx/engine.wav")
	streams.ambience = _loop("res://assets/sfx/street.wav")
	streams.rain = _make_noise(2.0, 0.3, 0.6, true)
	streams.horn = _make_horn()
	streams.bump = _make_thud(0.18, 70.0, 0.9)
	streams.crash = _make_noise(0.45, 0.9, 0.5, false, true)
	streams.ding = _make_ding([880.0, 1320.0])
	streams.msg = _make_ding([660.0, 990.0])
	streams.buzz = _make_buzz()
	streams.ring = _make_ding([784.0, 988.0, 1175.0, 988.0])
	streams.tick = _make_thud(0.04, 900.0, 0.3)
	streams.coin = _make_ding([1046.0, 1568.0, 2093.0])
	streams.whistle = _make_whistle()
	streams.bark = _make_bark()
	engine = AudioStreamPlayer.new()
	engine.stream = streams.engine
	engine.volume_db = SILENT
	add_child(engine)
	ambience = AudioStreamPlayer.new()
	ambience.stream = streams.ambience
	ambience.volume_db = SILENT
	add_child(ambience)
	rain = AudioStreamPlayer.new()
	rain.stream = streams.rain
	rain.volume_db = SILENT
	add_child(rain)
	music = AudioStreamPlayer.new()
	music.stream = load("res://assets/sfx/music.mp3")
	music.volume_db = -20.0
	add_child(music)
	# hết bài thì nghỉ một lúc rồi mới chơi lại
	music.finished.connect(func():
		await get_tree().create_timer(12.0 if _running else 2.0).timeout
		music.play())
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)

func start_loops() -> void:
	music.play()
	engine.play()
	ambience.play()

func set_engine(speed01: float, throttle: float, running: bool) -> void:
	## running = đang lái thật. Ở màn hình chính và lúc tạm dừng thì máy tắt, phố lùi xa, nhạc lên.
	_driving = running
	engine.pitch_scale = 0.72 + speed01 * 1.05 + throttle * 0.12
	_engine_db = -21.0 + throttle * 4.0 + speed01 * 4.0

func set_rain(amount: float) -> void:
	_rain = amount

func _process(delta: float) -> void:
	## Đổi âm lượng từ từ; có người nói thì mọi thứ khác nhỏ xuống nhường.
	_running = _driving and not get_tree().paused
	_duck = move_toward(_duck, 1.0 if Voice.talking() else 0.0, delta * (5.0 if Voice.talking() else 1.2))
	var k := minf(1.0, delta * 5.0)
	_level(engine, _engine_db - 7.0 * _duck if _running else SILENT, k)
	_level(ambience, (-13.0 if _running else -26.0) - 6.0 * _duck, k)
	_level(rain, linear_to_db(maxf(0.0001, _rain * 0.35)) - 5.0 * _duck, k)
	_level(music, (linear_to_db(maxf(0.0001, music_volume)) + (-13.0 if _running else -3.0) - 9.0 * _duck), k)

func _level(p: AudioStreamPlayer, db: float, k: float) -> void:
	# tính theo biên độ để tắt/mở nghe đều; chỉ cho phát khi thật sự nghe được
	p.volume_db = linear_to_db(maxf(0.0001, lerpf(db_to_linear(p.volume_db), db_to_linear(db), k)))
	if p == rain:
		if p.volume_db < -65.0 and p.playing:
			p.stop()
		elif p.volume_db > -60.0 and not p.playing:
			p.play()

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

func _loop(path: String) -> AudioStreamWAV:
	var w: AudioStreamWAV = load(path)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = int(round(w.get_length() * w.mix_rate))
	return w

func _make_buzz() -> AudioStreamWAV:
	## Điện thoại rung hai nhịp trên mặt bàn.
	var out := PackedFloat32Array()
	for i in int(RATE * 0.42):
		var t := float(i) / RATE
		var on := 1.0 if t < 0.16 or (t > 0.24 and t < 0.4) else 0.0
		var x := sin(t * TAU * 165.0)
		out.append((signf(x) * 0.35 + x * 0.4 + sin(t * TAU * 330.0) * 0.2) * on * 0.7)
	return _wav(out, false)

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
