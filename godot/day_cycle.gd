extends Node

# Ciclo de dia e noite. O sol nasce a leste, sobe, e se põe a oeste.

const DAY_LENGTH := 420.0
const SKY_TOP_DAY := Color(0.243, 0.412, 0.667)
const SKY_TOP_NIGHT := Color(0.045, 0.065, 0.160)
const SKY_HORIZON_DAY := Color(0.851, 0.780, 0.690)
const SKY_HORIZON_NIGHT := Color(0.105, 0.135, 0.245)
const FOG_DAY := Color(0.729, 0.769, 0.831)
const FOG_NIGHT := Color(0.115, 0.145, 0.245)

var phase := 0.30
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial


func _ready() -> void:
	var parent := get_parent()
	sun = parent.get_node_or_null("Sun") as DirectionalLight3D
	var world_env := parent.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_env != null:
		env = world_env.environment
		if env != null and env.sky != null:
			sky_mat = env.sky.sky_material as ProceduralSkyMaterial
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
	var dir := Vector3(cos(ang), alt, -0.32).normalized()
	if sun != null:
		# A luz viaja no -Z do nó; o nó aponta para o sol.
		sun.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), Vector3.ZERO)
		sun.light_energy = lerpf(0.22, 1.35, day)
		sun.light_color = Color(0.58, 0.68, 1.0).lerp(Color(1.0, 0.94, 0.84), day)
		# Pôr do sol: a luz fica laranja quando o sol está baixo.
		var warm := clampf(1.0 - alt * 3.0, 0.0, 1.0) * day
		sun.light_color = sun.light_color.lerp(Color(1.0, 0.66, 0.42), warm * 0.7)
	if sky_mat != null:
		sky_mat.sky_top_color = SKY_TOP_NIGHT.lerp(SKY_TOP_DAY, day)
		sky_mat.sky_horizon_color = SKY_HORIZON_NIGHT.lerp(SKY_HORIZON_DAY, day)
		sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
		sky_mat.ground_bottom_color = Color(0.18, 0.24, 0.33).lerp(Color(0.04, 0.05, 0.09), 1.0 - day)
	if env != null:
		env.ambient_light_energy = lerpf(0.62, 1.0, day)
		env.fog_light_color = FOG_NIGHT.lerp(FOG_DAY, day)
		env.fog_density = lerpf(0.00036, 0.00028, day)


func time_text() -> String:
	var total := int(phase * 24.0 * 60.0)
	var h := total / 60
	var m := total % 60
	return "%02d:%02d" % [h, m]
