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
const EYE_FIRST := 1.68
const EYE_THIRD := 2.1
const CAM_DIST := 6.5

var inv := {"madeira": 0, "pedra": 0, "fibra": 0}
var coins := 10
var near_npc: Node3D = null
var dialogue_open := false
var first_person := false

var _spawned := false
var _yaw := 0.0
var _pitch := -0.28
var _touch: Node = null
var _cam: Camera3D = null
var _pivot: Node3D = null
var _avatar: Node3D = null
var _interact := 0.0
var _walk_phase := 0.0


func _ready() -> void:
	add_to_group("player")
	floor_snap_length = 0.6
	floor_max_angle = deg_to_rad(50.0)
	_pivot = get_node_or_null("CamPivot")
	_cam = get_node_or_null("CamPivot/Camera3D")
	_touch = get_tree().get_first_node_in_group("touch_controls")
	_build_avatar()
	_apply_view()
	var terrain := get_parent().get_node_or_null("Terrain")
	if terrain != null and terrain.has_method("spawn_point"):
		global_position = terrain.spawn_point()
	_apply_look()
	_spawned = true


func _build_avatar() -> void:
	_avatar = load("res://humanoid.gd").new()
	_avatar.name = "Avatar"
	_avatar.tunic = Color(0.22, 0.40, 0.29)
	_avatar.pants = Color(0.28, 0.23, 0.18)
	_avatar.boots = Color(0.20, 0.14, 0.10)
	_avatar.hair = Color(0.30, 0.19, 0.10)
	_avatar.build()
	add_child(_avatar)


func _apply_view() -> void:
	if _pivot != null:
		_pivot.position.y = EYE_FIRST if first_person else EYE_THIRD
	if _cam != null:
		_cam.position.z = 0.0 if first_person else CAM_DIST
	if _avatar != null:
		_avatar.visible = not first_person
	if first_person:
		_pitch = clampf(_pitch, deg_to_rad(-75.0), deg_to_rad(75.0))
	else:
		_pitch = clampf(_pitch, deg_to_rad(-70.0), deg_to_rad(15.0))
	if _touch != null:
		_touch.set("view_label", "1ª" if first_person else "3ª")
	_apply_look()


func toggle_view() -> void:
	first_person = not first_person
	_apply_view()


func _apply_look() -> void:
	rotation.y = _yaw
	if _pivot != null:
		_pivot.rotation.x = _pitch


func add_item(kind: String, amount: int) -> void:
	if not inv.has(kind):
		return
	inv[kind] = int(inv[kind]) + amount
	item_collected.emit(kind, int(inv[kind]))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V:
		toggle_view()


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
			if first_person:
				_pitch = clampf(_pitch - ld.y * LOOK_SENS, deg_to_rad(-75.0), deg_to_rad(75.0))
			else:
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
		if bool(_touch.get("view_queued")):
			_touch.set("view_queued", false)
			toggle_view()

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

	# Colisão com árvores, moradores e animais (as casas e os postes já têm corpo sólido).
	_resolve_soft_collisions()

	# Animação do corpo: pernas e braços balançam conforme a velocidade.
	var speed_now := Vector2(velocity.x, velocity.z).length()
	var moving := clampf(speed_now / SPEED, 0.0, 1.0)
	if moving > 0.04 and is_on_floor():
		_walk_phase += delta * (5.0 + speed_now * 0.72)
	if _avatar != null:
		_avatar.animate(_walk_phase, moving, delta, 0.0 if is_on_floor() else 1.0)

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


func _resolve_soft_collisions() -> void:
	var parent := get_parent()
	var p := global_position
	var scenery := parent.get_node_or_null("Scenery")
	if scenery != null and scenery.has_method("resolve_collision"):
		p = scenery.resolve_collision(p, 0.42)
	var npcs := parent.get_node_or_null("Npcs")
	if npcs != null and npcs.has_method("resolve_collision"):
		p = npcs.resolve_collision(p, 0.40)
	var animals := parent.get_node_or_null("Animals")
	if animals != null and animals.has_method("resolve_collision"):
		p = animals.resolve_collision(p, 0.40)
	if p.x != global_position.x or p.z != global_position.z:
		global_position.x = p.x
		global_position.z = p.z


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
