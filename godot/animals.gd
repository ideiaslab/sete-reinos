extends Node3D

# Animais que andam perto das vilas e das planícies.
# Quadrúpedes com corpo, cabeça, orelhas, rabo e quatro pernas animadas.

const KINDS := {
	"vaca": {"body": Color(0.94, 0.92, 0.87), "head": Color(0.30, 0.26, 0.24), "size": Vector3(0.95, 0.95, 1.85), "speed": 1.3, "head_size": 0.34, "ears": 0.22},
	"ovelha": {"body": Color(0.96, 0.95, 0.92), "head": Color(0.32, 0.30, 0.30), "size": Vector3(0.80, 0.78, 1.35), "speed": 1.4, "head_size": 0.24, "ears": 0.18},
	"galinha": {"body": Color(0.93, 0.88, 0.76), "head": Color(0.86, 0.42, 0.32), "size": Vector3(0.34, 0.42, 0.52), "speed": 2.0, "head_size": 0.15, "ears": 0.0},
	"cervo": {"body": Color(0.62, 0.44, 0.28), "head": Color(0.55, 0.39, 0.25), "size": Vector3(0.62, 0.78, 1.55), "speed": 1.9, "head_size": 0.22, "ears": 0.30},
	"javali": {"body": Color(0.34, 0.29, 0.26), "head": Color(0.28, 0.24, 0.22), "size": Vector3(0.66, 0.70, 1.30), "speed": 1.6, "head_size": 0.25, "ears": 0.14},
	"coelho": {"body": Color(0.78, 0.72, 0.64), "head": Color(0.74, 0.68, 0.60), "size": Vector3(0.28, 0.30, 0.46), "speed": 2.2, "head_size": 0.13, "ears": 0.36},
	"cavalo": {"body": Color(0.44, 0.30, 0.19), "head": Color(0.36, 0.24, 0.15), "size": Vector3(0.78, 1.0, 2.05), "speed": 2.6, "head_size": 0.26, "ears": 0.20},
}

var terrain: Node3D
var rng := RandomNumberGenerator.new()
var _animals: Array = []


func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain")
	if terrain == null:
		return
	rng.seed = 31337
	_spawn_animals()


func _spawn_animals() -> void:
	var kinds := KINDS.keys()
	var centers: Array = terrain.CENTERS.values()
	for c in centers:
		var count := rng.randi_range(1, 2)
		for i in range(count):
			var a := rng.randf_range(0.0, TAU)
			var r := rng.randf_range(18.0, 70.0)
			var x: float = c.x + cos(a) * r
			var z: float = c.y + sin(a) * r
			var y: float = terrain.terrain_height(x, z)
			if y < 1.5:
				continue
			var kind := String(kinds[rng.randi_range(0, kinds.size() - 1)])
			_make_animal(kind, Vector3(x, y, z))
	# Animais garantidos perto de cada vila: ovelha e galinha em todos os reinos,
	# e cavalo em três reinos para o jogador sempre achar.
	var realm_names := ["Guilherme", "Lincoln", "Taracha", "Tadeu", "Matheus", "Isaac", "Silas"]
	for i in range(realm_names.size()):
		var c2: Vector2 = terrain.CENTERS[realm_names[i]]
		var a1 := float(i) * 1.3 + 0.4
		_place_near(c2, "ovelha", a1, 12.0)
		_place_near(c2, "galinha", a1 + 1.5, 10.0)
		if i == 3 or i == 5 or i == 0:
			_place_near(c2, "cavalo", a1 + 3.0, 14.0)


func _place_near(center: Vector2, kind: String, ang: float, dist: float) -> void:
	for k in range(8):
		var a := ang + float(k) * 0.8
		for j in range(6):
			var r := dist + float(j) * 9.0
			var x := center.x + cos(a) * r
			var z := center.y + sin(a) * r
			var y: float = terrain.terrain_height(x, z)
			if y < 1.8:
				continue
			if not terrain.point_in_poly(x, z, terrain.CONTINENT):
				continue
			_make_animal(kind, Vector3(x, y, z))
			return


func _mat(c: Color, rough: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, rot: Vector3 = Vector3.ZERO, sc: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.scale = sc
	parent.add_child(mi)
	return mi


func _make_animal(kind: String, pos: Vector3) -> void:
	var info: Dictionary = KINDS[kind]
	var root := Node3D.new()
	var size0: Vector3 = info["size"]
	# As patas ficam um pouco abaixo da raiz: baixa o animal para pisar no chão.
	var foot: float = size0.y * 0.29
	# Usa a mesma altura da grade que o andar usa: sem degrau ao acordar.
	var gy: float = pos.y
	if terrain != null:
		gy = terrain.height_fast(pos.x, pos.z)
	root.position = Vector3(pos.x, gy - foot, pos.z)

	var size: Vector3 = info["size"]
	var hs: float = info["head_size"]
	var body_c: Color = info["body"]
	var head_c: Color = info["head"]
	var leg_h := size.y * 0.62
	var body_y := leg_h + size.y * 0.50

	# Corpo (elipsoide).
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.5
	body_mesh.height = 1.0
	body_mesh.radial_segments = 10
	body_mesh.rings = 5
	body_mesh.material = _mat(body_c)
	var body := _part(root, body_mesh, Vector3(0.0, body_y, 0.0), Vector3.ZERO, Vector3(size.x, size.y, size.z))

	# Pescoço e cabeça.
	var neck_mesh := CylinderMesh.new()
	neck_mesh.top_radius = hs * 0.55
	neck_mesh.bottom_radius = hs * 0.75
	neck_mesh.height = size.y * 0.55
	neck_mesh.radial_segments = 8
	neck_mesh.rings = 1
	neck_mesh.material = _mat(body_c)
	var neck_pos := Vector3(0.0, body_y + size.y * 0.30, size.z * 0.42)
	_part(root, neck_mesh, neck_pos, Vector3(0.55, 0.0, 0.0))

	var head_node := Node3D.new()
	head_node.position = Vector3(0.0, body_y + size.y * 0.52, size.z * 0.58)
	root.add_child(head_node)
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.5
	head_mesh.height = 1.0
	head_mesh.radial_segments = 10
	head_mesh.rings = 5
	head_mesh.material = _mat(head_c)
	_part(head_node, head_mesh, Vector3.ZERO, Vector3.ZERO, Vector3(hs * 2.0, hs * 1.9, hs * 2.1))

	var snout_mesh := BoxMesh.new()
	snout_mesh.size = Vector3(hs * 1.0, hs * 0.72, hs * 0.9)
	snout_mesh.material = _mat(head_c.lightened(0.08))
	_part(head_node, snout_mesh, Vector3(0.0, -hs * 0.30, hs * 0.95))

	# Olhos.
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = hs * 0.13
	eye_mesh.height = hs * 0.26
	eye_mesh.radial_segments = 6
	eye_mesh.rings = 3
	eye_mesh.material = _mat(Color(0.06, 0.05, 0.05), 0.25)
	_part(head_node, eye_mesh, Vector3(hs * 0.62, hs * 0.22, hs * 0.70))
	_part(head_node, eye_mesh, Vector3(-hs * 0.62, hs * 0.22, hs * 0.70))

	# Orelhas (ou chifres curtos no cervo).
	var ear_len: float = info["ears"]
	if ear_len > 0.0:
		var ear_mesh := CylinderMesh.new()
		ear_mesh.top_radius = 0.02
		ear_mesh.bottom_radius = hs * 0.30
		ear_mesh.height = ear_len
		ear_mesh.radial_segments = 6
		ear_mesh.rings = 1
		ear_mesh.material = _mat(head_c.darkened(0.08))
		_part(head_node, ear_mesh, Vector3(hs * 0.62, hs * 0.95 + ear_len * 0.4, 0.0), Vector3(0.0, 0.0, -0.25))
		_part(head_node, ear_mesh, Vector3(-hs * 0.62, hs * 0.95 + ear_len * 0.4, 0.0), Vector3(0.0, 0.0, 0.25))

	# Rabo.
	var tail_mesh := CapsuleMesh.new()
	tail_mesh.radius = hs * 0.16
	tail_mesh.height = hs * 1.5
	tail_mesh.radial_segments = 6
	tail_mesh.rings = 2
	tail_mesh.material = _mat(body_c.darkened(0.08))
	_part(root, tail_mesh, Vector3(0.0, body_y - size.y * 0.02, -size.z * 0.49), Vector3(-1.25, 0.0, 0.0))

	# Quatro pernas com articulação no quadril.
	var leg_r := maxf(0.06, size.x * 0.15)
	var legs: Array = []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(size.x * 0.36 * sx, body_y - size.y * 0.22, size.z * 0.30 * sz)
			root.add_child(pivot)
			var leg_mesh := CapsuleMesh.new()
			leg_mesh.radius = leg_r
			leg_mesh.height = leg_h * 1.05
			leg_mesh.radial_segments = 7
			leg_mesh.rings = 2
			leg_mesh.material = _mat(body_c.darkened(0.06))
			_part(pivot, leg_mesh, Vector3(0.0, -leg_h * 0.42, 0.0))
			var hoof_mesh := BoxMesh.new()
			hoof_mesh.size = Vector3(leg_r * 2.2, leg_h * 0.16, leg_r * 2.6)
			hoof_mesh.material = _mat(head_c.darkened(0.2), 0.6)
			_part(pivot, hoof_mesh, Vector3(0.0, -leg_h * 0.86, leg_r * 0.3))
			legs.append(pivot)

	add_child(root)
	_animals.append({
		"node": root,
		"body": body,
		"head": head_node,
		"legs": legs,
		"kind": kind,
		"home": pos,
		"target": _wander_point(pos),
		"wait": rng.randf_range(0.0, 2.0),
		"phase": rng.randf_range(0.0, TAU),
		"base_y": gy - foot,
		"foot": foot,
		"speed": float(info["speed"]),
		"radius": maxf(size.x, size.z) * 0.45 + 0.15,
		"ready": 0.0,
		"mounted": false,
	})


func _wander_point(home: Vector3) -> Vector3:
	var a := rng.randf_range(0.0, TAU)
	var r := rng.randf_range(6.0, 32.0)
	var x := home.x + cos(a) * r
	var z := home.z + sin(a) * r
	var y: float = terrain.height_fast(x, z)
	return Vector3(x, maxf(y, 1.2), z)


func _process(delta: float) -> void:
	for a in _animals:
		if float(a["ready"]) > 0.0:
			a["ready"] = float(a["ready"]) - delta
		if bool(a["mounted"]):
			continue
		var node: Node3D = a["node"]
		if not is_instance_valid(node):
			continue
		var legs: Array = a["legs"]
		var head: Node3D = a["head"]
		var phase: float = float(a["phase"])
		var wait: float = a["wait"]
		if wait > 0.0:
			a["wait"] = wait - delta
			# Parado: olha em volta devagar e relaxa as pernas.
			head.rotation.y = sin(phase) * 0.35
			for k in range(legs.size()):
				legs[k].rotation.x = lerp_angle(legs[k].rotation.x, 0.0, clampf(delta * 5.0, 0.0, 1.0))
			a["phase"] = phase + delta * 1.2
			continue
		var target: Vector3 = a["target"]
		var to := Vector3(target.x - node.position.x, 0.0, target.z - node.position.z)
		if to.length() < 1.0:
			a["target"] = _wander_point(a["home"])
			a["wait"] = rng.randf_range(1.5, 4.5)
			continue
		var dir := to.normalized()
		var speed: float = a["speed"]
		node.position.x += dir.x * speed * delta
		node.position.z += dir.z * speed * delta
		var y: float = terrain.height_fast(node.position.x, node.position.z)
		a["base_y"] = maxf(y, 1.2) - float(a["foot"])
		node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.z), clampf(delta * 6.0, 0.0, 1.0))
		phase += delta * (4.0 + speed * 2.4)
		a["phase"] = phase
		head.rotation.y = sin(phase * 0.5) * 0.12
		# Passada diagonal: pernas opostas balançam juntas.
		var swing := sin(phase) * 0.55
		legs[0].rotation.x = swing
		legs[1].rotation.x = -swing
		legs[2].rotation.x = -swing
		legs[3].rotation.x = swing
		node.position.y = float(a["base_y"]) + absf(sin(phase)) * 0.045


# Animal mais próximo que o jogador pode usar (ovelha, galinha ou cavalo).
func nearest_actor(p: Vector3, radius: float) -> Dictionary:
	var best := {}
	var best_d := radius
	for a in _animals:
		var kind: String = a["kind"]
		if kind != "ovelha" and kind != "galinha" and kind != "cavalo":
			continue
		if bool(a["mounted"]):
			continue
		var node: Node3D = a["node"]
		if not is_instance_valid(node):
			continue
		var d := Vector2(node.position.x - p.x, node.position.z - p.z).length()
		if d < best_d and absf(node.position.y - p.y) < 4.0:
			best_d = d
			best = a
	return best


# Tosquia a ovelha mais próxima. Devolve true se ainda tinha lã.
func shear(p: Vector3, radius: float) -> bool:
	for a in _animals:
		if String(a["kind"]) != "ovelha" or bool(a["mounted"]) or float(a["ready"]) > 0.0:
			continue
		var node: Node3D = a["node"]
		if not is_instance_valid(node):
			continue
		if Vector2(node.position.x - p.x, node.position.z - p.z).length() > radius:
			continue
		if absf(node.position.y - p.y) > 4.0:
			continue
		a["ready"] = 30.0
		return true
	return false


# Recolhe o ovo da galinha mais próxima. Devolve true se achou ovo.
func take_egg(p: Vector3, radius: float) -> bool:
	for a in _animals:
		if String(a["kind"]) != "galinha" or bool(a["mounted"]) or float(a["ready"]) > 0.0:
			continue
		var node: Node3D = a["node"]
		if not is_instance_valid(node):
			continue
		if Vector2(node.position.x - p.x, node.position.z - p.z).length() > radius:
			continue
		if absf(node.position.y - p.y) > 4.0:
			continue
		a["ready"] = 14.0
		return true
	return false


# Monta o cavalo mais próximo. Devolve o nó do cavalo ou null.
func mount_near(p: Vector3, radius: float) -> Node3D:
	for a in _animals:
		if String(a["kind"]) != "cavalo" or bool(a["mounted"]):
			continue
		var node: Node3D = a["node"]
		if not is_instance_valid(node):
			continue
		if Vector2(node.position.x - p.x, node.position.z - p.z).length() > radius:
			continue
		if absf(node.position.y - p.y) > 4.0:
			continue
		return node
	return null


func set_mounted(node: Node3D, on: bool) -> void:
	for a in _animals:
		if a["node"] == node:
			a["mounted"] = on


func _anim_idle(a: Dictionary, delta: float) -> void:
	var head: Node3D = a["head"]
	var legs: Array = a["legs"]
	var phase: float = float(a["phase"]) + delta * 1.2
	a["phase"] = phase
	if is_instance_valid(head):
		head.rotation.y = sin(phase) * 0.35
	for k in range(legs.size()):
		legs[k].rotation.x = lerp_angle(legs[k].rotation.x, 0.0, clampf(delta * 5.0, 0.0, 1.0))


# O jogador não atravessa os animais.
func resolve_collision(p: Vector3, radius: float) -> Vector3:
	var out := p
	for a in _animals:
		if bool(a["mounted"]):
			continue
		var node: Node3D = a["node"]
		if not is_instance_valid(node):
			continue
		var pos: Vector3 = node.position
		if absf(pos.y - p.y) > 4.0:
			continue
		var dx := p.x - pos.x
		var dz := p.z - pos.z
		var rr := float(a["radius"]) + radius
		var d2 := dx * dx + dz * dz
		if d2 < rr * rr:
			var d := sqrt(d2)
			if d < 0.001:
				dx = 1.0
				dz = 0.0
				d = 1.0
			out.x = pos.x + dx / d * rr
			out.z = pos.z + dz / d * rr
	return out
