extends ColorRect

# Efeito de baixa visão: ao entrar na névoa fechada, a tela ganha
# desfoque (blur) e um brilho suave (bloom). O HUD fica em outra camada e não borra.

var _mat: ShaderMaterial
var _day: Node
var _player: Node3D
var _t := 0.0
var _enabled := true
var _base := 0.10


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_mat = material as ShaderMaterial


func set_enabled(on: bool) -> void:
	_enabled = on
	visible = on
	if not on and _mat != null:
		_mat.set_shader_parameter("strength", 0.0)


func set_base(v: float) -> void:
	_base = v


func _process(delta: float) -> void:
	if _mat == null or not _enabled:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.15
	if _day == null:
		_day = get_parent().get_parent().get_node_or_null("DayCycle")
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	var mist := 0.0
	if _day != null:
		mist = float(_day.get("mist"))
	var low := 0.0
	if _player != null:
		# Perto do mar e nos vales a névoa é mais fechada.
		low = clampf(1.0 - _player.global_position.y / 55.0, 0.0, 1.0)
	var strength := clampf(_base + mist * 0.42 + low * 0.20 + mist * low * 0.18, 0.0, 0.85)
	_mat.set_shader_parameter("strength", strength)
