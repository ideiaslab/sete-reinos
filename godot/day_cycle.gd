extends Node

# Ciclo de dia e noite. O sol nasce a leste, sobe, e se põe a oeste.
# A névoa é de chuva: tom cinza-azulado carregado, mais fechada ao amanhecer e à noite.

const DAY_LENGTH := 420.0

const SKY_TOP_DAY := Color(0.180, 0.400, 0.720)
const SKY_TOP_NIGHT := Color(0.030, 0.045, 0.095)
const SKY_HORIZON_DAY := Color(0.680, 0.750, 0.820)
const SKY_HORIZON_NIGHT := Color(0.085, 0.105, 0.165)
const SKY_HORIZON_DUSK := Color(0.660, 0.440, 0.300)
const SKY_GROUND_DAY := Color(0.440, 0.490, 0.550)
const SKY_GROUND_NIGHT := Color(0.070, 0.085, 0.125)
const CLOUD_DARK_DAY := Color(0.460, 0.500, 0.560)
const CLOUD_DARK_NIGHT := Color(0.050, 0.060, 0.095)
const CLOUD_LIGHT_DAY := Color(0.960, 0.970, 0.985)
const CLOUD_LIGHT_NIGHT := Color(0.160, 0.180, 0.240)
const FOG_DAY := Color(0.560, 0.630, 0.700)
const FOG_NIGHT := Color(0.115, 0.140, 0.195)
const FOG_DUSK := Color(0.520, 0.460, 0.450)
const FOG_RAIN := Color(0.330, 0.370, 0.420)
const RAIN_TOP := Color(0.220, 0.260, 0.320)
const RAIN_HORIZON := Color(0.420, 0.460, 0.510)
const RAIN_CLOUD_DARK := Color(0.250, 0.280, 0.330)
const RAIN_CLOUD_LIGHT := Color(0.560, 0.600, 0.650)

var phase := 0.30
var rain := 0.0
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial
var day_factor := 1.0
var mist := 0.0
var _lamps: Array = []
var _lamp_energy := 0.0


func _ready() -> void:
	var parent := get_parent()
	sun = parent.get_node_or_null("Sun") as DirectionalLight3D
	var world_env := parent.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_env != null:
		env = world_env.environment
		if env != null and env.sky != null:
			sky_mat = env.sky.sky_material as ShaderMaterial
	_apply()


func _process(delta: float) -> void:
	phase = fmod(phase + delta / DAY_LENGTH, 1.0)
	_apply()


func _apply() -> void:
	var ang := (phase - 0.25) * TAU
	var alt := sin(ang)
	# Sobe rápido de manhã e desce devagar à tarde, com crepúsculo curto.
	var day := clampf((alt + 0.08) / 0.5, 0.0, 1.0)
	day = day * day * (3.0 - 2.0 * day)
	day_factor = day
	# Direção do sol vista da terra (aponta para o sol).
	var to_sun := Vector3(cos(ang), alt, -0.32).normalized()
	if sun != null:
		# De noite a luz vem da lua, de cima, para o chão não ficar preto.
		var from := to_sun
		if alt < 0.0:
			from = Vector3(cos(ang), absf(alt), -0.32).normalized()
		# A luz sai pelo -Z do nó: o -Z precisa apontar do sol para o chão (-from).
		sun.global_transform = Transform3D(Basis.looking_at(-from, Vector3.UP), Vector3.ZERO)
		# De noite a lua ilumina mais para a cena não sumir no escuro.
		sun.light_energy = lerpf(0.40, 1.30, day) * (1.0 - rain * 0.60)
		sun.light_color = Color(0.58, 0.68, 1.0).lerp(Color(1.0, 0.94, 0.84), day)
		# Pôr do sol: a luz fica laranja quando o sol está baixo.
		var warm := clampf(1.0 - alt * 3.0, 0.0, 1.0) * day
		sun.light_color = sun.light_color.lerp(Color(1.0, 0.66, 0.42), warm * 0.7)
	var warm2 := clampf(1.0 - absf(alt) * 3.0, 0.0, 1.0)
	var horizon := SKY_HORIZON_NIGHT.lerp(SKY_HORIZON_DAY, day).lerp(SKY_HORIZON_DUSK, warm2 * 0.55)
	horizon = horizon.lerp(RAIN_HORIZON, rain * 0.75)
	var top := SKY_TOP_NIGHT.lerp(SKY_TOP_DAY, day).lerp(RAIN_TOP, rain * 0.70)
	if sky_mat != null:
		sky_mat.set_shader_parameter("top_color", top)
		sky_mat.set_shader_parameter("horizon_color", horizon)
		sky_mat.set_shader_parameter("ground_color", SKY_GROUND_NIGHT.lerp(SKY_GROUND_DAY, day))
		sky_mat.set_shader_parameter("cloud_dark", CLOUD_DARK_NIGHT.lerp(CLOUD_DARK_DAY, day).lerp(RAIN_CLOUD_DARK, rain * 0.8))
		sky_mat.set_shader_parameter("cloud_light", CLOUD_LIGHT_NIGHT.lerp(CLOUD_LIGHT_DAY, day).lerp(RAIN_CLOUD_LIGHT, rain * 0.85))
		sky_mat.set_shader_parameter("sun_color", Color(1.0, 0.86, 0.68))
		sky_mat.set_shader_parameter("sun_dir", to_sun)
		sky_mat.set_shader_parameter("sun_strength", clampf(day * 1.1, 0.0, 1.0) * (1.0 - rain * 0.85))
		sky_mat.set_shader_parameter("cloud_cover", 0.46 + rain * 0.46)
	# Chuva: período de 30 a 80 segundos por dia, em horário que muda a cada dia.
	var total_t := phase * DAY_LENGTH
	var day_i := int(floor(total_t / DAY_LENGTH))
	var frac := phase
	var r1 := _hash_day(day_i, 1)
	var r2 := _hash_day(day_i, 2)
	var rain_start := 0.34 + r1 * 0.50
	var rain_len := 0.08 + r2 * 0.09
	rain = 0.0
	if frac >= rain_start and frac <= rain_start + rain_len:
		var u := (frac - rain_start) / rain_len
		rain = clampf(sin(u * PI) * 1.6, 0.0, 1.0)
	if env != null:
		env.ambient_light_energy = lerpf(1.05, 1.55, day)
		var fog_col := FOG_NIGHT.lerp(FOG_DAY, day).lerp(FOG_DUSK, warm2 * 0.45)
		fog_col = fog_col.lerp(FOG_RAIN, rain * 0.55)
		env.fog_light_color = fog_col
		# Névoa de chuva: mais fechada de madrugada, ao anoitecer e na chuva.
		env.fog_density = lerpf(0.00048, 0.00058, day) * (1.0 + rain * 0.55)
		# O horizonte funde com o céu fechado, sem faixa azul no meio.
		env.fog_sky_affect = lerpf(0.62, 0.70, day)
		mist = clampf(1.0 - day + warm2 * 0.35 + rain * 0.45, 0.0, 1.0)
	# Lampiões: acendem no crepúsculo e ficam fortes à noite.
	_lamp_energy = 1.0 - smoothstep(0.30, 0.78, day)
	for l in _lamps:
		if is_instance_valid(l):
			l.light_energy = float(l.get_meta("base_energy")) * _lamp_energy


func register_lamp(light: OmniLight3D, base_energy: float) -> void:
	light.set_meta("base_energy", base_energy)
	light.light_energy = base_energy * _lamp_energy
	_lamps.append(light)


func _hash_day(d: int, k: int) -> float:
	var x := sin(float(d) * 12.9898 + float(k) * 78.233) * 43758.5453
	return x - floor(x)


# Dorme até o amanhecer: o dia recomeça às 7h.
func sleep_until_morning() -> void:
	if phase > 0.55 or phase < 0.2:
		phase = 0.295
	_apply()


func is_night() -> bool:
	return day_factor < 0.35


func time_text() -> String:
	var total := int(phase * 24.0 * 60.0)
	var h := total / 60
	var m := total % 60
	return "%02d:%02d" % [h, m]
