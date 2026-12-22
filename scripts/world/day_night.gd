class_name DayNight
extends Node3D
## Mặt trời, bầu trời, sương, mưa phùn theo đồng hồ trong game.

var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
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
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_cover = load("res://assets/textures/may.png")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# màu nền tự tính theo giờ: không trễ, và máy khỏi dựng lại ảnh phản chiếu bầu trời mỗi khung hình
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_sky_affect = 0.12
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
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
	sun.light_color = Color(1.0, 0.95, 0.88).lerp(Color(1.0, 0.68, 0.42), warm)
	sun.light_energy = lerp(1.25, 0.0, night) * (0.55 if drizzle_today else 1.0)
	sun.shadow_enabled = night < 0.8
	# bầu trời: ngày xám nhạt kiểu Hà Nội tháng Chạp, hoàng hôn cam, đêm xanh thẫm
	var day_top := Color("#6f9cc9") if not drizzle_today else Color("#9aa3ab")
	var day_hor := Color("#c3d3dc") if not drizzle_today else Color("#c4c7c4")
	var dusk_top := Color("#4b5d86")
	var dusk_hor := Color("#f0a46a")
	var night_top := Color("#1b2440")
	var night_hor := Color("#4a3f55")
	var top := day_top.lerp(dusk_top, warm * 0.8)
	var hor := day_hor.lerp(dusk_hor, warm * 0.85 * (1.0 - night))
	top = top.lerp(night_top, night)
	hor = hor.lerp(night_hor, night)
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = hor
	sky_mat.ground_horizon_color = hor.darkened(0.1)
	sky_mat.ground_bottom_color = hor.darkened(0.4)
	sky_mat.sun_angle_max = 20.0
	var cl := Color(1, 1, 1).lerp(Color("#ffb98a"), warm).lerp(Color("#39405c"), night) * (0.75 if drizzle_today else 0.5)
	sky_mat.sky_cover_modulate = Color(cl, 1.0)
	env.fog_light_color = hor.lerp(Color("#1a1a24"), night * 0.6)
	env.fog_density = 0.6
	env.fog_depth_begin = 90.0 if drizzle_today else 140.0
	env.fog_depth_end = 360.0 if drizzle_today else 440.0
	env.ambient_light_color = hor.lerp(top, 0.3).lerp(Color(0.9, 0.86, 0.8), 0.35).lerp(Color(0.62, 0.6, 0.78), night)
	env.ambient_light_energy = lerp(0.95, 0.34, night)
	env.tonemap_exposure = lerp(1.0, 1.2, night)
	wet = move_toward(wet, 1.0 if rain_amount > 0.1 else 0.0, 0.002)

func set_rain(on: bool) -> void:
	rain_amount = 1.0 if on else 0.0
	rain.emitting = on

func _process(_d: float) -> void:
	if follow:
		rain.global_position = follow.global_position + Vector3.UP * 12.0
