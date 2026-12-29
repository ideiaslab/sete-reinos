extends CharacterBody3D

signal dialogue_requested(title: String, text: String)
signal item_collected(kind: String, total: int)
signal tree_felled(count: int)

const SPEED = 16.0
const GRAVITY = 24.0
const JUMP_V = 9.8
# Sensibilidade do olhar: radianos por pixel de arrasto.
const LOOK_SENS = 0.0055
const LOOK_SENS_MOUSE = 0.0035

var inv := {"madeira": 0, "pedra": 0, "fibra": 0}
var coins := 10
var near_npc: Node3D = null
var dialogue_open := false

var _spawned := false
var _yaw := 0.0
var _pitch := -0.28
var _touch: Node = null
var _cam: Camera3D = null
var _pivot: Node3D = null
var _interact := 0.0


func _ready() -> void:
	add_to_group("player")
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


func add_item(kind: String, amount: int) -> void:
	if not inv.has(kind):
		return
	inv[kind] = int(inv[kind]) + amount
	item_collected.emit(kind, int(inv[kind]))


func _physics_process(delta: float) -> void:
	if not _spawned:
		return
	# O HUD pode ficar pronto depois do jogador: procura o controle de toque aqui.
	if _touch == null:
		_touch = get_tree().get_first_node_in_group("touch_controls")

	var jump_pressed := Input.is_action_just_pressed("ui_accept")
	var action_pressed := Input.is_action_just_pressed("ui_accept")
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
		if bool(_touch.get("action_queued")):
			_touch.set("action_queued", false)
			action_pressed = true

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif jump_pressed and not action_pressed:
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

	_interact -= delta
	if _interact <= 0.0:
		_interact = 0.12
		_try_interact()

	if action_pressed:
		_talk()

	# Se por algum motivo escapar do mapa, volta para o ponto inicial.
	if global_position.y < -60.0:
		var terrain := get_parent().get_node_or_null("Terrain")
		if terrain != null and terrain.has_method("spawn_point"):
			global_position = terrain.spawn_point()
			velocity = Vector3.ZERO


func _try_interact() -> void:
	var parent := get_parent()
	var scenery := parent.get_node_or_null("Scenery")
	if scenery != null and scenery.has_method("chop_near"):
		var chopped: int = scenery.chop_near(global_position)
		if chopped > 0:
			add_item("madeira", 2 * chopped)
			tree_felled.emit(chopped)

	var pickups := parent.get_node_or_null("Pickups")
	if pickups != null and pickups.has_method("collect_near"):
		for kind in pickups.collect_near(global_position):
			add_item(String(kind), 1)

	near_npc = null
	var npcs := parent.get_node_or_null("Npcs")
	if npcs != null and npcs.has_method("nearest"):
		near_npc = npcs.nearest(global_position)


func _talk() -> void:
	if dialogue_open or near_npc == null or not is_instance_valid(near_npc):
		return
	var npcs := get_parent().get_node_or_null("Npcs")
	if npcs == null:
		return
	dialogue_open = true
	dialogue_requested.emit(String(near_npc.name), npcs.line_for(near_npc))
