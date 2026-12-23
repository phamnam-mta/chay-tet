class_name DayNight
extends Node3D
## Mặt trời, bầu trời, sương, mưa phùn theo đồng hồ trong game.

var sun: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial
var night := 0.0
var wet := 0.0
var rain_amount := 0.0
var drizzle_today := false
var rain: CPUParticles3D
var follow: Node3D

func _ready() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 120.0
	sun.shadow_blur = 1.2
	add_child(sun)
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# màu nền tự tính theo giờ: không trễ, và máy khỏi dựng lại ảnh phản chiếu bầu trời mỗi khung hình
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_sky_affect = 0.12
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 0.92
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 120.0
	env.fog_depth_end = 430.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	rain = CPUParticles3D.new()
	rain.amount = 900
	rain.lifetime = 1.1
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(22, 1, 22)
	rain.direction = Vector3(0.1, -1, 0)
	rain.spread = 3.0
	rain.gravity = Vector3(0, -14, 0)
	rain.initial_velocity_min = 8.0
	rain.initial_velocity_max = 10.0
	var drop := BoxMesh.new()
	drop.size = Vector3(0.012, 0.35, 0.012)
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.8, 0.85, 0.9, 0.35)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = dm
	rain.mesh = drop
	rain.emitting = false
	add_child(rain)
	apply_gfx()

## Buổi có mưa phùn: [ngày, buổi]. Đêm 27 mưa phùn cho hợp chuyện cô áo trắng.
const DRIZZLE := [[1, "chieu"], [4, "toi"], [5, "sang"]]

var _sky_ms := -9999

func apply_gfx() -> void:
	sun.shadow_enabled = Gfx.q("shadow") > 0
	sun.directional_shadow_max_distance = maxf(40.0, Gfx.q("shadow_dist"))
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if Gfx.level >= 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	env.glow_enabled = Gfx.q("glow")
	rain.amount = 350 if Gfx.level == 0 else (900 if Gfx.level == 1 else 1600)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	if not Gfx.plus:
		return
	# Forward+: bóng tiếp xúc, đường ướt phản chiếu, sương bắt ánh đèn
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 1.5
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0
	env.volumetric_fog_length = 90.0
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_sky_affect = 0.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_bloom = 0.0
	env.glow_intensity = 0.32
	env.glow_hdr_threshold = 1.25
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.28
	env.adjustment_contrast = 1.12
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sun.light_angular_distance = 0.6

func weather(day: int, phase: String) -> void:
	var on := [day, phase] in DRIZZLE
	if on != drizzle_today:
		drizzle_today = on
		set_rain(on)

func update_time(minutes: float, day: int) -> void:
	var h := fmod(minutes / 60.0, 24.0)
	# góc mặt trời: mọc 6h, lặn 18h
	var t := (h - 6.0) / 12.0
	var elev := sin(clamp(t, 0.0, 1.0) * PI)
	night = clamp(1.0 - smoothstep(-0.05, 0.22, elev if (t > 0.0 and t < 1.0) else -0.2), 0.0, 1.0)
	if h < 6.0 or h > 18.0:
		night = 1.0
	var az := lerp(-1.2, 1.2, clamp(t, 0.0, 1.0))
	sun.rotation = Vector3(-max(0.12, elev) * 1.25, az + PI * 0.25, 0)
	var warm = 1.0 - clamp(elev * 2.0, 0.0, 1.0)
	sun.light_color = Color(1.0, 0.93, 0.82).lerp(Color(1.0, 0.62, 0.34), warm)
	sun.light_energy = lerp(1.75, 0.0, night) * (0.35 if drizzle_today else 1.0) * (0.5 if Gfx.q("shadow") == 0 else 1.0)      # không có bóng đổ thì nắng dịu lại, khỏi cháy
	sun.shadow_enabled = night < 0.8 and Gfx.q("shadow") > 0
	# bầu trời: ngày xanh dịu kiểu Hà Nội tháng Chạp, hoàng hôn hồng cam, đêm xanh thẫm
	var dz := drizzle_today
	var zen := _mix3(Color("#8fa3b0") if dz else Color("#74a9da"), Color("#6a78a8"), Color("#233056"), warm * 0.85)
	var hor := _mix3(Color("#c2c9c8") if dz else Color("#d3dfe2"), Color("#f3b98a"), Color("#5a4f68"), warm * 0.9)
	var haze := _mix3(Color("#b9c2c3") if dz else Color("#c3d3da"), Color("#e8b48e"), Color("#4a4258"), warm * 0.9)
	var glow := _mix3(Color("#40403c") if dz else Color("#c9a878"), Color("#ff9a55"), Color("#000000"), warm)
	var sd := sun.basis.z
	if not Gfx.plus or Time.get_ticks_msec() - _sky_ms > 700:
		_sky_ms = Time.get_ticks_msec()
		sky_mat.set_shader_parameter("zen", _v(zen, 1.0))
		sky_mat.set_shader_parameter("hor", _v(hor, 1.0))
		sky_mat.set_shader_parameter("glow", _v(glow, 0.9))
		sky_mat.set_shader_parameter("cloud_lit", _v(_mix3(Color("#d9dcdb") if dz else Color("#fbf8f2"), Color("#ffd0a4"), Color("#3a3d58"), warm), 1.05))
		sky_mat.set_shader_parameter("cloud_dark", _v(_mix3(Color("#a3acb0") if dz else Color("#cdd6de"), Color("#a88aa0"), Color("#1c2138"), warm), 1.0))
		sky_mat.set_shader_parameter("sun_dir", sd)
		sky_mat.set_shader_parameter("cover", 0.95 if dz else 0.42)
		sky_mat.set_shader_parameter("stars", night * (0.0 if dz else 1.0))
		sky_mat.set_shader_parameter("drift", minutes * 0.004)
	env.fog_light_color = haze
	env.fog_density = 0.6
	# sương sớm: dày nhất lúc 6 giờ, tan dần tới 9 giờ
	var mist := clampf(1.0 - absf(h - 6.0) / 3.0, 0.0, 1.0)
	var fk: float = Gfx.q("fog")
	env.fog_depth_begin = lerpf(90.0 if dz else 140.0, 35.0, mist) * fk
	env.fog_depth_end = lerpf(360.0 if dz else 440.0, 300.0, mist) * fk
	if Gfx.plus:
		env.volumetric_fog_density = 0.004 + 0.012 * mist + (0.012 if dz else 0.004) * night
		env.volumetric_fog_albedo = Color(0.9, 0.9, 0.92)
	# ánh nền theo hướng: trời mát ở trên, đất và tường nhà hắt ấm từ dưới lên
	var lit := 1.0 - night
	var rs := RenderingServer
	rs.global_shader_parameter_set("g_zen", _v(_mix3(Color("#c9d3d8") if dz else Color("#c3d2e2"), Color("#b9b2cc"), Color("#5a6496"), warm), lerpf(0.75, 1.45, lit)))
	rs.global_shader_parameter_set("g_hor", _v(_mix3(Color("#c9cfd0") if dz else Color("#dbe0e2"), Color("#e6c3b4"), Color("#7a6c90"), warm), lerpf(0.75, 1.15, lit)))
	rs.global_shader_parameter_set("g_bounce", _v(_mix3(Color("#a9a49b") if dz else Color("#dcc4a4"), Color("#d99f7c"), Color("#96705a"), warm), lerpf(0.6, 1.0, lit)))
	rs.global_shader_parameter_set("g_haze", _v(haze, 1.0))
	rs.global_shader_parameter_set("g_glow", _v(glow, 0.8))
	rs.global_shader_parameter_set("g_sun", sd)
	rs.global_shader_parameter_set("g_air", Vector4((0.0026 if dz else 0.0016) * (1.0 + 1.8 * mist) / fk, lerpf(45.0, 14.0, mist), 0.85, 1.0))
	env.ambient_light_color = hor.lerp(zen, 0.4)
	env.ambient_light_energy = lerpf(0.9, 0.4, night)
	env.tonemap_exposure = lerpf(1.75, 2.3, night) if not Gfx.plus else lerpf(1.5, 1.9, night)
	wet = move_toward(wet, 1.0 if rain_amount > 0.1 else (0.35 if night > 0.5 and Gfx.level >= 2 else 0.0), 0.004)

func set_rain(on: bool) -> void:
	rain_amount = 1.0 if on else 0.0
	rain.emitting = on

func _process(_d: float) -> void:
	if follow:
		rain.global_position = follow.global_position + Vector3.UP * 12.0

func _mix3(day: Color, dusk: Color, dark: Color, warm: float) -> Color:
	return day.lerp(dusk, warm).lerp(dark, night)

static func _v(c: Color, e: float) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b) * e
