class_name Weather
extends Node3D

const DAY_SECONDS := 720.0
const STATES: Array = [
	{"nome": "Céu limpo", "chuva": 0.0, "nuvem": 0.0, "nevoa": 0.003, "vento": 0.3},
	{"nome": "Nublado", "chuva": 0.0, "nuvem": 0.7, "nevoa": 0.006, "vento": 0.5},
	{"nome": "Neblina", "chuva": 0.0, "nuvem": 0.5, "nevoa": 0.05, "vento": 0.1},
	{"nome": "Vento forte", "chuva": 0.0, "nuvem": 0.3, "nevoa": 0.004, "vento": 1.6},
	{"nome": "Chuva fraca", "chuva": 0.4, "nuvem": 0.8, "nevoa": 0.01, "vento": 0.6},
	{"nome": "Chuva forte", "chuva": 1.0, "nuvem": 0.95, "nevoa": 0.018, "vento": 1.0},
	{"nome": "Tempestade", "chuva": 1.0, "nuvem": 1.0, "nevoa": 0.022, "vento": 2.0},
]

var hora := 8.0
var estado := 0
var timer := 90.0
var chuva := 0.0
var nuvem := 0.0
var flash := 0.0
var thunder_in := 0.0
var sun := DirectionalLight3D.new()
var env := Environment.new()
var sky := ProceduralSkyMaterial.new()
var rain := CPUParticles3D.new()

func _ready() -> void:
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.72
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.18
	env.fog_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var drop := QuadMesh.new()
	drop.size = Vector2(0.012, 0.45)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.albedo_color = Color(0.7, 0.78, 0.9, 0.4)
	drop.material = m
	rain.mesh = drop
	rain.amount = 700
	rain.lifetime = 0.8
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(14, 1, 14)
	rain.direction = Vector3.DOWN
	rain.spread = 2.0
	rain.gravity = Vector3.ZERO
	rain.initial_velocity_min = 14.0
	rain.initial_velocity_max = 18.0
	rain.emitting = false
	add_child(rain)

func noite() -> bool:
	return hora < 5.5 or hora > 19.0

func nome() -> String:
	return STATES[estado].nome

func tick(delta: float, focus: Vector3, world: World, sfx: Sfx) -> void:
	hora = fmod(hora + delta * 24.0 / DAY_SECONDS, 24.0)
	timer -= delta
	if timer <= 0.0:
		timer = randf_range(60.0, 150.0)
		estado = randi() % STATES.size()
	var s: Dictionary = STATES[estado]
	chuva = move_toward(chuva, float(s.chuva), delta * 0.1)
	nuvem = move_toward(nuvem, float(s.nuvem), delta * 0.1)
	env.fog_density = move_toward(env.fog_density, float(s.nevoa), delta * 0.004)

	var angle := (hora - 6.0) / 24.0 * TAU
	var day := clampf(sin(angle) * 2.5 + 0.2, 0.0, 1.0)
	var moon := day <= 0.02
	sun.rotation = Vector3(-absf(sin(angle)) * 1.2 - 0.15, angle * 0.5, 0)
	if estado == 6 and randf() < delta * 0.12:
		flash = 1.0
		thunder_in = randf_range(0.6, 2.5)
	flash = maxf(flash - delta * 5.0, 0.0)
	sun.light_energy = (0.45 if moon else 1.0 * day) * (1.0 - nuvem * 0.7) + flash * 3.0
	var warm := Color(1.0, 0.62, 0.35).lerp(Color(1.0, 0.95, 0.88), clampf(sin(angle) * 2.0, 0.0, 1.0))
	sun.light_color = Color(0.45, 0.55, 0.85) if moon else warm
	var top := Color(0.01, 0.015, 0.045).lerp(Color(0.14, 0.32, 0.66), day)
	var horizon := Color(0.03, 0.04, 0.08).lerp(Color(0.5, 0.62, 0.74), day)
	var grey := Color(0.32, 0.35, 0.38) * (0.15 + day * 0.85)
	sky.sky_top_color = top.lerp(grey, nuvem)
	sky.sky_horizon_color = horizon.lerp(grey, nuvem)
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = sky.sky_horizon_color * 0.4
	env.fog_light_color = sky.sky_horizon_color
	env.ambient_light_energy = 0.75
	env.ambient_light_color = Color(0.3, 0.4, 0.65)
	# à noite, luz azulada de lua em vez do céu quase preto
	env.ambient_light_sky_contribution = day

	rain.position = focus + Vector3(0, 9, 0)
	rain.emitting = chuva > 0.05
	world.terrain_mat.set_shader_parameter("wetness", chuva)
	world.foliage_mat.set_shader_parameter("wind", float(s.vento))
	sfx.rain.volume_db = linear_to_db(maxf(chuva * 0.5, 0.001))
	# o trovão chega depois do clarão
	if thunder_in > 0.0:
		thunder_in -= delta
		if thunder_in <= 0.0:
			sfx.thunder.pitch_scale = randf_range(0.6, 1.0)
			sfx.thunder.play()
	sfx.night.volume_db = linear_to_db(maxf((1.0 - day) * (1.0 - chuva) * 0.25, 0.001))
	sfx.wind.volume_db = linear_to_db(0.08 + float(s.vento) * 0.15)
