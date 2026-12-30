extends CharacterBody3D

signal dialogue_requested(title: String, text: String)
signal item_collected(kind: String, total: int)
signal tree_felled(count: int)
signal stepped()
signal splashed()

const SPEED = 16.0
const GRAVITY = 24.0
const JUMP_V = 9.8
# Sensibilidade do olhar: radianos por pixel de arrasto.
const LOOK_SENS = 0.0055
const LOOK_SENS_MOUSE = 0.0035
const EYE_FIRST := 1.68
const EYE_THIRD := 2.1
const CAM_DIST := 6.5
const BOAT_SPEED := 12.0
const BOAT_Y := -0.58

var inv := {"madeira": 0, "pedra": 0, "fibra": 0, "peixe": 0, "ovo": 0}
var coins := 10
var near_npc: Node3D = null
var dialogue_open := false
var first_person := false
var in_boat := false
var riding := false
var torch_on := true
var action_label := ""
var interact_kind := ""
var interact_target: Node3D = null

var _spawned := false
var _yaw := 0.0
var _pitch := -0.28
var _touch: Node = null
var _cam: Camera3D = null
var _pivot: Node3D = null
var _avatar: Node3D = null
var _interact := 0.0
var _walk_phase := 0.0
var _step_t := 0.0
var _torch_root: Node3D = null
var _torch_light: OmniLight3D = null
var _torch_t := 0.0
var _horse: Node3D = null
var _cam_dist := CAM_DIST


func _ready() -> void:
	add_to_group("player")
	floor_snap_length = 0.6
	floor_max_angle = deg_to_rad(50.0)
	_pivot = get_node_or_null("CamPivot")
	_cam = get_node_or_null("CamPivot/Camera3D")
	_touch = get_tree().get_first_node_in_group("touch_controls")
	_build_avatar()
	_build_torch()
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
	# O modelo olha para +Z; o jogador anda para -Z. Gira para ver as costas de 3ª pessoa.
	_avatar.rotation.y = PI
	add_child(_avatar)


# Tocha na mão: só aparece depois de criada. A luz acompanha o jogador.
func _build_torch() -> void:
	_torch_root = Node3D.new()
	_torch_root.name = "Torch"
	_torch_root.position = Vector3(-0.42, 1.25, -0.32)
	add_child(_torch_root)

	var handle := CylinderMesh.new()
	handle.top_radius = 0.035
	handle.bottom_radius = 0.045
	handle.height = 0.7
	handle.radial_segments = 6
	handle.rings = 1
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color(0.30, 0.21, 0.13)
	hm.roughness = 0.85
	handle.material = hm
	var hi := MeshInstance3D.new()
	hi.mesh = handle
	hi.position = Vector3(0.0, 0.0, 0.0)
	hi.rotation = Vector3(0.35, 0.0, -0.15)
	_torch_root.add_child(hi)

	var flame := SphereMesh.new()
	flame.radius = 0.10
	flame.height = 0.30
	flame.radial_segments = 6
	flame.rings = 3
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1.0, 0.72, 0.30)
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.62, 0.22)
	fm.emission_energy_multiplier = 2.8
	fm.roughness = 0.3
	flame.material = fm
	var fi := MeshInstance3D.new()
	fi.mesh = flame
	fi.position = Vector3(0.0, 0.44, 0.14)
	_torch_root.add_child(fi)
	_torch_root.set_meta("flame", fi)

	_torch_light = OmniLight3D.new()
	_torch_light.position = Vector3(0.0, 0.5, 0.0)
	_torch_light.light_color = Color(1.0, 0.76, 0.44)
	_torch_light.omni_range = 14.0
	_torch_light.omni_attenuation = 1.4
	_torch_light.shadow_enabled = false
	_torch_root.add_child(_torch_light)
	_torch_root.visible = false


func _apply_view() -> void:
	if _pivot != null:
		_pivot.position.y = (EYE_FIRST if first_person else EYE_THIRD) + (0.85 if riding else 0.0)
	_cam_dist = CAM_DIST
	if _cam != null:
		_cam.position = Vector3(0.0, 0.0, 0.0 if first_person else CAM_DIST)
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
		inv[kind] = 0
	inv[kind] = int(inv[kind]) + amount
	item_collected.emit(kind, int(inv[kind]))


func add_coins(n: int) -> void:
	coins = max(0, coins + n)


func _game() -> Node:
	return get_parent()


func _crafted() -> Dictionary:
	var g := _game()
	if g != null and g.get("crafted") != null:
		return g.crafted
	return {}


func move_speed() -> float:
	if in_boat:
		return BOAT_SPEED
	var s := SPEED
	var c := _crafted()
	if bool(c.get("botas", false)):
		s *= 1.3
	if riding:
		s *= 1.6
	return s


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V:
			toggle_view()
		elif event.keycode == KEY_T:
			torch_on = not torch_on


func _physics_process(delta: float) -> void:
	if not _spawned:
		return
	# O HUD pode ficar pronto depois do jogador: procura o controle de toque aqui.
	if _touch == null:
		_touch = get_tree().get_first_node_in_group("touch_controls")
	var g := _game()
	var terrain := get_parent().get_node_or_null("Terrain")

	var jump_pressed := Input.is_action_just_pressed("ui_accept")
	var action_pressed := Input.is_action_just_pressed("ui_accept")
	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

	if _touch != null:
		var ld: Vector2 = _touch.get("look_delta")
		if ld != Vector2.ZERO:
			_touch.set("look_delta", Vector2.ZERO)
			if not dialogue_open:
				_yaw -= ld.x * LOOK_SENS
				if first_person:
					_pitch = clampf(_pitch - ld.y * LOOK_SENS, deg_to_rad(-75.0), deg_to_rad(75.0))
				else:
					_pitch = clampf(_pitch - ld.y * LOOK_SENS, deg_to_rad(-70.0), deg_to_rad(15.0))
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

	# Com uma conversa aberta o jogador fica parado e o botão de ação não responde.
	if dialogue_open:
		input = Vector2.ZERO
		jump_pressed = false
		action_pressed = false

	var dir := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, _yaw)
	if dir.length() > 1.0:
		dir = dir.normalized()
	var spd := move_speed()

	if in_boat:
		# Barco: anda na linha da água e não entra em terra.
		velocity.y = 0.0
		if dir != Vector3.ZERO:
			var next := global_position + dir * spd * delta
			var h_next := 0.45
			if terrain != null:
				h_next = terrain.height_fast(next.x, next.z)
			if h_next < 0.80 or not terrain.point_in_poly(next.x, next.z, terrain.CONTINENT):
				velocity.x = dir.x * spd
				velocity.z = dir.z * spd
			else:
				velocity.x = move_toward(velocity.x, 0.0, spd * 6.0 * delta)
				velocity.z = move_toward(velocity.z, 0.0, spd * 6.0 * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, spd * 4.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, spd * 4.0 * delta)
		position.y = lerpf(position.y, BOAT_Y, clampf(delta * 4.0, 0.0, 1.0))
		move_and_slide()
		global_position.y = lerpf(global_position.y, BOAT_Y, clampf(delta * 4.0, 0.0, 1.0))
	else:
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		elif jump_pressed and not action_pressed:
			velocity.y = JUMP_V
		if dir != Vector3.ZERO:
			velocity.x = dir.x * spd
			velocity.z = dir.z * spd
		else:
			velocity.x = move_toward(velocity.x, 0.0, spd * 4.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, spd * 4.0 * delta)
		move_and_slide()
		# Colisão com árvores, moradores e animais (as casas e os postes já têm corpo sólido).
		_resolve_soft_collisions()

	# Câmera em 3ª pessoa: não atravessa casa, árvore, pedra nem chão.
	_update_camera(delta)

	# Tocha: luz mais forte à noite, chama balançando de leve.
	_update_torch(delta)

	# Animação do corpo: pernas e braços balançam conforme a velocidade.
	var speed_now := Vector2(velocity.x, velocity.z).length()
	var moving := clampf(speed_now / maxf(SPEED, 1.0), 0.0, 1.0)
	if moving > 0.04 and (is_on_floor() or in_boat):
		_walk_phase += delta * (5.0 + speed_now * 0.72)
		if not in_boat:
			_step_t -= delta
			if _step_t <= 0.0:
				_step_t = 0.34
				stepped.emit()
	if _avatar != null:
		_avatar.animate(_walk_phase, moving, delta, 0.0 if (is_on_floor() or in_boat) else 1.0)

	_interact -= delta
	if _interact <= 0.0:
		_interact = 0.12
		_try_interact()

	if action_pressed and not dialogue_open:
		_do_action()

	# Se por algum motivo escapar do mapa, volta para o ponto inicial.
	if global_position.y < -60.0:
		if terrain != null and terrain.has_method("spawn_point"):
			global_position = terrain.spawn_point()
			velocity = Vector3.ZERO


func _update_camera(delta: float) -> void:
	if _cam == null or _pivot == null or first_person:
		return
	var origin: Vector3 = _pivot.global_position
	var back: Vector3 = _pivot.global_transform.basis.z
	var want := CAM_DIST
	var space := get_world_3d().direct_space_state
	if space != null:
		var q := PhysicsRayQueryParameters3D.create(origin, origin + back * CAM_DIST)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			want = clampf(origin.distance_to(hit["position"]) - 0.4, 1.1, CAM_DIST)
	# Encurta na hora quando bate; volta devagar quando o caminho fica livre.
	if want < _cam_dist:
		_cam_dist = want
	else:
		_cam_dist = lerpf(_cam_dist, want, clampf(delta * 4.0, 0.0, 1.0))
	_cam.position = Vector3(0.0, 0.0, _cam_dist)
	# Nunca fica abaixo do chão.
	var terrain := get_parent().get_node_or_null("Terrain")
	if terrain != null:
		var cg := _cam.global_position
		var min_y: float = terrain.height_fast(cg.x, cg.z) + 0.55
		if cg.y < min_y:
			_cam.global_position = Vector3(cg.x, min_y, cg.z)


func _update_torch(delta: float) -> void:
	if _torch_root == null:
		return
	var on := bool(_crafted().get("tocha", false)) and torch_on
	if _torch_root.visible != on:
		_torch_root.visible = on
	if not on:
		return
	_torch_t -= delta
	if _torch_t > 0.0:
		return
	_torch_t = 0.12
	var day := 1.0
	var day_node := get_parent().get_node_or_null("DayCycle")
	if day_node != null:
		day = float(day_node.get("day_factor"))
	if _torch_light != null:
		var flick := 0.9 + 0.2 * sin(_walk_phase * 3.1)
		_torch_light.light_energy = lerpf(2.4, 0.55, day) * flick
	var flame = _torch_root.get_meta("flame") if _torch_root.has_meta("flame") else null
	if flame != null and is_instance_valid(flame):
		var s := 1.0 + 0.12 * sin(_walk_phase * 5.0)
		flame.scale = Vector3(s, 1.0 + 0.2 * sin(_walk_phase * 7.0), s)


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
	var guardians := parent.get_node_or_null("Guardians")
	if guardians != null and guardians.has_method("resolve_guardians"):
		p = guardians.resolve_guardians(p, 0.45)
	if p.x != global_position.x or p.z != global_position.z:
		global_position.x = p.x
		global_position.z = p.z


func _try_interact() -> void:
	var parent := get_parent()
	if dialogue_open:
		action_label = ""
		interact_kind = ""
		interact_target = null
		near_npc = null
		return

	var p := global_position
	var c_now := _crafted()
	var has_axe := bool(c_now.get("machado", false))
	var has_pick := bool(c_now.get("picareta", false))
	# Corta árvores perto (só com machado) e recolhe itens do chão.
	var scenery := parent.get_node_or_null("Scenery")
	var tree_near := false
	if scenery != null and not in_boat:
		if has_axe and scenery.has_method("chop_near"):
			var chopped: int = int(scenery.chop_near(p))
			if chopped > 0:
				for i in range(chopped):
					add_item("madeira", 3)
				tree_felled.emit(chopped)
		if scenery.has_method("nearest_tree"):
			tree_near = bool(scenery.nearest_tree(p, 4.6))

	var reach := 2.8 + (0.9 if bool(c_now.get("cajado", false)) else 0.0)
	var pickups := parent.get_node_or_null("Pickups")
	var stone_near := false
	if pickups != null and pickups.has_method("collect_near"):
		for kind in pickups.collect_near(p, reach, has_pick):
			add_item(String(kind), 1)
		if not has_pick and pickups.has_method("near_kind"):
			stone_near = bool(pickups.near_kind("pedra", p, reach))

	# Cristais e fragmentos: recolhe ao passar perto.
	var guardians := parent.get_node_or_null("Guardians")
	if guardians != null:
		if guardians.has_method("collect_near"):
			guardians.collect_near(p, reach + (1.2 if bool(_crafted().get("cajado", false)) else 0.0))

	# Quem está ao alcance para o botão de ação.
	near_npc = null
	interact_kind = ""
	interact_target = null
	action_label = ""
	var best_d := 9999.0
	var npcs := parent.get_node_or_null("Npcs")
	if npcs != null and npcs.has_method("nearest"):
		var n: Node3D = npcs.nearest(p)
		if n != null:
			var d := Vector2(n.position.x - p.x, n.position.z - p.z).length()
			if d < best_d:
				best_d = d
				near_npc = n
				interact_kind = "npc"
				interact_target = n
	if guardians != null and guardians.has_method("nearest_guardian") and not in_boat:
		var gn: Node3D = guardians.nearest_guardian(p, 7.5)
		if gn != null:
			var d2 := Vector2(gn.position.x - p.x, gn.position.z - p.z).length()
			if d2 < best_d:
				best_d = d2
				near_npc = null
				interact_kind = "guardian"
				interact_target = gn

	var animals := parent.get_node_or_null("Animals")
	if in_boat:
		interact_kind = "boat_action"
		interact_target = null
		if _near_shore(terrain_of(parent), p):
			action_label = "SAIR"
		else:
			action_label = "PESCAR"
		return
	elif riding:
		interact_kind = "dismount"
		interact_target = _horse
		action_label = "DESCER"
		return
	else:
		if animals != null and animals.has_method("nearest_actor"):
			var act: Dictionary = animals.nearest_actor(p, 3.4)
			if not act.is_empty():
				var an: Node3D = act["node"]
				var d3 := Vector2(an.position.x - p.x, an.position.z - p.z).length()
				if d3 < best_d:
					best_d = d3
					var kind: String = act["kind"]
					near_npc = null
					interact_target = an
					if kind == "ovelha":
						interact_kind = "sheep"
						action_label = "TOSQUIAR"
					elif kind == "galinha":
						interact_kind = "chicken"
						action_label = "PEGAR OVO"
					elif kind == "cavalo":
						interact_kind = "horse"
						action_label = "MONTAR"
		var boat := parent.get_node_or_null("Boat")
		if interact_kind == "" and boat != null and boat.has_method("near_boat"):
			if boat.near_boat(p, 4.0):
				interact_kind = "enter_boat"
				interact_target = boat
				action_label = "BARCO"
		if interact_kind == "" and terrain_of(parent) != null:
			# Pescador de praia: perto do mar, na areia.
			var t := terrain_of(parent)
			if p.y < 2.7 and t.height_fast(p.x, p.z) < 2.6:
				interact_kind = "fish"
				action_label = "PESCAR"
		if interact_kind == "":
			if tree_near and not has_axe:
				interact_kind = "need_machado"
				action_label = "CORTAR"
			elif stone_near and not has_pick:
				interact_kind = "need_picareta"
				action_label = "PEDRA"
	if interact_kind != "":
		if interact_kind == "npc":
			action_label = "FALAR"
		elif interact_kind == "guardian":
			action_label = "FALAR"
		elif interact_kind == "need_machado":
			action_label = "CORTAR"
		elif interact_kind == "need_picareta":
			action_label = "PEDRA"


func terrain_of(parent: Node) -> Node3D:
	return parent.get_node_or_null("Terrain")


func _near_shore(terrain: Node3D, p: Vector3) -> bool:
	if terrain == null:
		return false
	for i in range(8):
		var a := float(i) * TAU / 8.0
		for r: float in [2.5, 4.0]:
			var x := p.x + cos(a) * r
			var z := p.z + sin(a) * r
			if terrain.height_fast(x, z) >= 0.70:
				return true
	return false


func _do_action() -> void:
	var g := _game()
	if interact_kind == "":
		return
	if g != null and g.has_method("do_action"):
		g.do_action(interact_kind, interact_target)


# Chamado pelo jogo: avisa quando o botão de ação foi usado.
func _talk() -> void:
	if dialogue_open or near_npc == null or not is_instance_valid(near_npc):
		return
	var npcs := get_parent().get_node_or_null("Npcs")
	if npcs == null:
		return
	dialogue_open = true
	dialogue_requested.emit(String(near_npc.name), npcs.line_for(near_npc))


# Entra no barco ou sai dele (chamado pelo jogo).
func set_in_boat(on: bool) -> void:
	in_boat = on
	velocity = Vector3.ZERO
	if on:
		global_position.y = BOAT_Y
		if _avatar != null:
			_avatar.position.y = 0.0
	else:
		global_position.y = maxf(global_position.y, -0.4) + 0.8


# Monta no cavalo: o corpo sobe, as pernas somem e o cavalo vem junto.
func set_riding(horse: Node3D) -> void:
	riding = horse != null
	_horse = horse
	if _avatar != null and _avatar.has_method("set_sitting"):
		_avatar.set_sitting(riding)
	if _pivot != null:
		_pivot.position.y = (EYE_FIRST if first_person else EYE_THIRD) + (0.85 if riding else 0.0)
	velocity = Vector3.ZERO


func gather_state() -> Dictionary:
	return {
		"inv": inv.duplicate(),
		"coins": coins,
		"pos": [global_position.x, global_position.y, global_position.z],
		"yaw": _yaw,
		"pitch": _pitch,
		"first_person": first_person,
	}


func apply_state(st: Dictionary) -> void:
	var inv_s: Dictionary = st.get("inv", {})
	for k in inv.keys():
		if inv_s.has(k):
			inv[k] = int(inv_s[k])
	coins = int(st.get("coins", coins))
	var pos: Array = st.get("pos", [])
	if pos.size() == 3:
		global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
		velocity = Vector3.ZERO
	_yaw = float(st.get("yaw", _yaw))
	_pitch = float(st.get("pitch", _pitch))
	first_person = bool(st.get("first_person", first_person))
	_apply_view()
