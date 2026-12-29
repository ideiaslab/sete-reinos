extends CharacterBody3D

const SPEED = 16.0
const GRAVITY = 24.0
const JUMP_V = 9.8
const LOOK_SENS = 0.22

var _spawned := false
var _yaw := 0.0
var _pitch := -0.28
var _touch: Node = null
var _cam: Camera3D = null
var _pivot: Node3D = null


func _ready() -> void:
	floor_snap_length = 0.6
	floor_max_angle = deg_to_rad(50.0)
	_pivot = get_node_or_null("CamPivot")
	_cam = get_node_or_null("CamPivot/Camera3D")
	_touch = get_tree().get_first_node_in_group("touch_controls")
	var terrain := get_parent().get_node_or_null("Terrain")
	if terrain != null and terrain.has_method("spawn_point"):
		global_position = terrain.spawn_point()
	_apply_look()
	_spawned = true


func _apply_look() -> void:
	rotation.y = _yaw
	if _pivot != null:
		_pivot.rotation.x = _pitch


func _physics_process(delta: float) -> void:
	if not _spawned:
		return
	# O HUD pode ficar pronto depois do jogador: procura o controle de toque aqui.
	if _touch == null:
		_touch = get_tree().get_first_node_in_group("touch_controls")

	var jump_pressed := Input.is_action_just_pressed("ui_accept")
	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

	if _touch != null:
		var ld: Vector2 = _touch.get("look_delta")
		if ld != Vector2.ZERO:
			_yaw -= ld.x * LOOK_SENS
			_pitch = clampf(_pitch - ld.y * LOOK_SENS, deg_to_rad(-70.0), deg_to_rad(15.0))
			_touch.set("look_delta", Vector2.ZERO)
			_apply_look()
		var mv: Vector2 = _touch.get("move")
		if mv != Vector2.ZERO:
			input = mv
		if bool(_touch.get("jump_queued")):
			_touch.set("jump_queued", false)
			jump_pressed = true

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif jump_pressed:
		velocity.y = JUMP_V

	var dir := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, _yaw)
	if dir.length() > 1.0:
		dir = dir.normalized()
	if dir != Vector3.ZERO:
		velocity.x = dir.x * SPEED
		velocity.z = dir.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED * 4.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, SPEED * 4.0 * delta)
	move_and_slide()
	# Se por algum motivo escapar do mapa, volta para o ponto inicial.
	if global_position.y < -60.0:
		var terrain := get_parent().get_node_or_null("Terrain")
		if terrain != null and terrain.has_method("spawn_point"):
			global_position = terrain.spawn_point()
			velocity = Vector3.ZERO
