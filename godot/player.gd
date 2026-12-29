extends CharacterBody3D

const SPEED = 16.0
const GRAVITY = 24.0
const JUMP_V = 9.8

var _spawned := false


func _ready() -> void:
	floor_snap_length = 0.6
	floor_max_angle = deg_to_rad(50.0)
	var terrain := get_parent().get_node_or_null("Terrain")
	if terrain != null and terrain.has_method("spawn_point"):
		global_position = terrain.spawn_point()
	_spawned = true


func _physics_process(delta: float) -> void:
	if not _spawned:
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("ui_accept"):
		velocity.y = JUMP_V
	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var dir := Vector3(input.x, 0.0, input.y)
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
