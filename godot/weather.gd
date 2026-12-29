extends Node3D

# Chuva: quando o relógio do dia marca período de chuva, a névoa sobe,
# o céu escurece e caem gotas em volta do jogador. São 600 gotas em um só
# nó de partículas, então o custo no celular é baixo.

const DROPS := 600

var day: Node
var player: Node3D
var _rain: CPUParticles3D


func _ready() -> void:
	day = get_parent().get_node_or_null("DayCycle")
	_rain = CPUParticles3D.new()
	_rain.name = "Rain"
	_rain.amount = DROPS
	_rain.lifetime = 0.85
	_rain.emitting = false
	_rain.local_coords = false
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var drop := BoxMesh.new()
	drop.size = Vector3(0.025, 0.55, 0.025)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.78, 0.86, 0.96, 0.42)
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
	_rain.scale_amount_max = 1.4
	add_child(_rain)


func _process(_delta: float) -> void:
	if day == null:
		return
	var rain := float(day.get("rain"))
	var raining := rain > 0.04
	if _rain.emitting != raining:
		_rain.emitting = raining
	if not raining:
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		if player == null:
			return
	# A nuvem de chuva acompanha o jogador, acima da cabeça.
	_rain.global_position = player.global_position + Vector3(0.0, 13.0, 0.0)
	_rain.emission_box_extents = Vector3(24.0 + rain * 8.0, 1.0, 24.0 + rain * 8.0)
