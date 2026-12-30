extends Node3D

# Chuva: quando o relógio do dia marca período de chuva, a névoa sobe,
# o céu escurece e caem gotas finas em volta do jogador, com respingos no chão.

const DROPS := 800
const SPLASHES := 160

var day: Node
var player: Node3D
var _rain: CPUParticles3D
var _splash: CPUParticles3D


func _ready() -> void:
	day = get_parent().get_node_or_null("DayCycle")
	_build_rain()
	_build_splash()


func _build_rain() -> void:
	_rain = CPUParticles3D.new()
	_rain.name = "Rain"
	_rain.amount = DROPS
	_rain.lifetime = 0.80
	_rain.emitting = false
	_rain.local_coords = false
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var drop := BoxMesh.new()
	drop.size = Vector3(0.016, 0.42, 0.016)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.84, 0.96, 0.34)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	drop.material = mat
	_rain.mesh = drop

	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(26.0, 0.5, 26.0)
	_rain.direction = Vector3(0.12, -1.0, 0.05)
	_rain.spread = 2.0
	_rain.initial_velocity_min = 20.0
	_rain.initial_velocity_max = 28.0
	_rain.gravity = Vector3(0.0, -4.0, 0.0)
	_rain.scale_amount_min = 0.8
	_rain.scale_amount_max = 1.3
	add_child(_rain)


func _build_splash() -> void:
	_splash = CPUParticles3D.new()
	_splash.name = "RainSplash"
	_splash.amount = SPLASHES
	_splash.lifetime = 0.32
	_splash.emitting = false
	_splash.local_coords = false
	_splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var ring := SphereMesh.new()
	ring.radius = 0.07
	ring.height = 0.05
	ring.radial_segments = 6
	ring.rings = 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.82, 0.90, 0.98, 0.45)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material = mat
	_splash.mesh = ring

	_splash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_splash.emission_box_extents = Vector3(24.0, 0.03, 24.0)
	_splash.direction = Vector3(0.0, 1.0, 0.0)
	_splash.spread = 75.0
	_splash.initial_velocity_min = 0.5
	_splash.initial_velocity_max = 1.3
	_splash.gravity = Vector3(0.0, -7.0, 0.0)
	_splash.scale_amount_min = 0.8
	_splash.scale_amount_max = 1.8
	add_child(_splash)


func _process(_delta: float) -> void:
	if day == null:
		return
	var rain := float(day.get("rain"))
	var raining := rain > 0.04
	if _rain.emitting != raining:
		_rain.emitting = raining
		_splash.emitting = raining
	if not raining:
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		if player == null:
			return
	_rain.global_position = player.global_position + Vector3(0.0, 13.0, 0.0)
	_rain.emission_box_extents = Vector3(24.0 + rain * 8.0, 1.0, 24.0 + rain * 8.0)
	# Respingos na altura do chão, em volta do jogador.
	_splash.global_position = player.global_position + Vector3(0.0, 0.08, 0.0)
	_splash.emission_box_extents = Vector3(22.0 + rain * 6.0, 0.03, 22.0 + rain * 6.0)
