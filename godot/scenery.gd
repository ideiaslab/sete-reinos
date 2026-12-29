extends Node3D

# Árvores e mato do continente. Tudo em MultiMesh: poucas chamadas de desenho,
# o que ajuda no celular. A árvore cortada tomba com animação e volta a crescer.

const GRASS_COUNT := 7000
const GRASS_RADIUS := 70.0
const CHOP_DIST := 3.4
const REGROW_TIME := 45.0

var terrain: Node3D
var rng := RandomNumberGenerator.new()
var _trees: Array = []
var _trunk_mm: MultiMesh
var _crown_a: MultiMesh
var _crown_b: MultiMesh
var _grass_mm: MultiMesh
var _grass_center := Vector3(999999.0, 0.0, 0.0)
var _player: Node3D


func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain")
	if terrain == null:
		return
	rng.seed = 4711
	_build_trees()
	_build_grass()


func _process(delta: float) -> void:
	_animate_trees(delta)
	_keep_grass_near_player()


# ---------- Árvores ----------
func _new_multi(mesh: Mesh, count: int, colors: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = mesh
	mm.instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)
	return mm


func _build_trees() -> void:
	var spots := _tree_spots()
	var n := spots.size()
	if n == 0:
		return

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.17
	trunk_mesh.bottom_radius = 0.36
	trunk_mesh.height = 5.0
	trunk_mesh.radial_segments = 6
	trunk_mesh.rings = 1
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.36, 0.25, 0.16)
	trunk_mat.roughness = 0.95
	trunk_mesh.material = trunk_mat

	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 2.2
	crown_mesh.height = 3.3
	crown_mesh.radial_segments = 8
	crown_mesh.rings = 4
	var crown_mat := StandardMaterial3D.new()
	crown_mat.albedo_color = Color(1, 1, 1)
	crown_mat.vertex_color_use_as_albedo = true
	crown_mat.vertex_color_is_srgb = true
	crown_mat.roughness = 0.9
	crown_mesh.material = crown_mat

	var top_mesh := SphereMesh.new()
	top_mesh.radius = 1.45
	top_mesh.height = 2.4
	top_mesh.radial_segments = 8
	top_mesh.rings = 4
	top_mesh.material = crown_mat

	_trunk_mm = _new_multi(trunk_mesh, n, false)
	_crown_a = _new_multi(crown_mesh, n, true)
	_crown_b = _new_multi(top_mesh, n, true)

	for i in range(n):
		var s: Dictionary = spots[i]
		_trees.append({
			"pos": Vector3(s["x"], s["y"], s["z"]),
			"s": s["s"],
			"yaw": s["yaw"],
			"angle": 0.0,
			"state": 0,
			"timer": 0.0,
			"grow": 1.0,
		})
		var leaf := Color(0.24, 0.42, 0.20).lerp(Color(0.36, 0.52, 0.24), rng.randf())
		if s["y"] > 22.0:
			leaf = leaf.lerp(Color(0.30, 0.45, 0.30), 0.5)
		_crown_a.set_instance_color(i, leaf)
		_crown_b.set_instance_color(i, leaf.lightened(0.08))
		_apply_tree(i)


func _tree_spots() -> Array:
	var spots: Array = []
	var centers: Array = terrain.CENTERS.values()
	var clusters := 0
	var tries := 0
	while clusters < 88 and tries < 9000:
		tries += 1
		var cx := rng.randf_range(-1600.0, 1400.0)
		var cz := rng.randf_range(-740.0, 770.0)
		if not terrain.point_in_poly(cx, cz, terrain.CONTINENT):
			continue
		var ch: float = terrain.terrain_height(cx, cz)
		if ch < 2.0:
			continue
		var blocked := false
		for c in centers:
			if Vector2(cx - c.x, cz - c.y).length() < 95.0:
				blocked = true
				break
		if blocked:
			continue
		clusters += 1
		var count := rng.randi_range(6, 13)
		for i in range(count):
			var a := rng.randf_range(0.0, TAU)
			var r := sqrt(rng.randf()) * 40.0
			var x := cx + cos(a) * r
			var z := cz + sin(a) * r
			if not terrain.point_in_poly(x, z, terrain.CONTINENT):
				continue
			var h: float = terrain.terrain_height(x, z)
			if h < 1.6:
				continue
			spots.append({
				"x": x,
				"y": h - 0.2,
				"z": z,
				"s": rng.randf_range(0.75, 1.5),
				"yaw": rng.randf_range(0.0, TAU),
			})

	# Bosques perto de cada reino: o jogador sempre vê árvores ao começar.
	for c in centers:
		for k in range(7):
			var a2 := rng.randf_range(0.0, TAU)
			var r2 := rng.randf_range(35.0, 240.0)
			var bx: float = c.x + cos(a2) * r2
			var bz: float = c.y + sin(a2) * r2
			if not terrain.point_in_poly(bx, bz, terrain.CONTINENT):
				continue
			for j in range(rng.randi_range(5, 10)):
				var a3 := rng.randf_range(0.0, TAU)
				var r3 := sqrt(rng.randf()) * 26.0
				var tx := bx + cos(a3) * r3
				var tz := bz + sin(a3) * r3
				if not terrain.point_in_poly(tx, tz, terrain.CONTINENT):
					continue
				var th: float = terrain.terrain_height(tx, tz)
				if th < 1.6:
					continue
				spots.append({
					"x": tx,
					"y": th - 0.2,
					"z": tz,
					"s": rng.randf_range(0.8, 1.5),
					"yaw": rng.randf_range(0.0, TAU),
				})
	return spots


func _apply_tree(i: int) -> void:
	var t: Dictionary = _trees[i]
	var b := Basis(Vector3.UP, t["yaw"]) * Basis(Vector3.RIGHT, t["angle"])
	var s: float = float(t["s"]) * float(t["grow"])
	if s < 0.02:
		s = 0.02
	var basis := b.scaled(Vector3(s, s, s))
	var origin: Vector3 = t["pos"]
	var root := Transform3D(basis, origin)
	_trunk_mm.set_instance_transform(i, root * Transform3D(Basis(), Vector3(0.0, 2.5, 0.0)))
	_crown_a.set_instance_transform(i, root * Transform3D(Basis(), Vector3(0.0, 4.5, 0.0)))
	_crown_b.set_instance_transform(i, root * Transform3D(Basis(), Vector3(0.1, 6.0, 0.0)))


func _animate_trees(delta: float) -> void:
	for i in range(_trees.size()):
		var t: Dictionary = _trees[i]
		var state: int = t["state"]
		if state == 0:
			continue
		if state == 1:
			# Tombando: acelera como uma árvore de verdade.
			var angle: float = t["angle"] + delta * (1.1 + float(t["angle"]) * 2.2)
			if angle >= 1.52:
				angle = 1.52
				t["state"] = 2
				t["timer"] = REGROW_TIME
			t["angle"] = angle
			_apply_tree(i)
		elif state == 2:
			t["timer"] = float(t["timer"]) - delta
			if float(t["timer"]) <= 0.0:
				t["state"] = 3
				t["angle"] = 0.0
				t["grow"] = 0.05
				_apply_tree(i)
		elif state == 3:
			var g: float = float(t["grow"]) + delta * 0.55
			if g >= 1.0:
				g = 1.0
				t["state"] = 0
			t["grow"] = g
			_apply_tree(i)


# Corta até duas árvores em pé perto do ponto. Devolve quantas caíram.
func chop_near(p: Vector3) -> int:
	var chopped := 0
	for i in range(_trees.size()):
		if chopped >= 2:
			break
		var t: Dictionary = _trees[i]
		if int(t["state"]) != 0:
			continue
		var pos: Vector3 = t["pos"]
		var d := Vector2(pos.x - p.x, pos.z - p.z)
		if d.length() > CHOP_DIST:
			continue
		var dir := d.normalized()
		if dir == Vector2.ZERO:
			dir = Vector2(0.0, 1.0)
		# A árvore cai para o lado oposto ao jogador.
		t["yaw"] = atan2(dir.x, dir.y)
		t["state"] = 1
		t["angle"] = 0.02
		chopped += 1
	return chopped


# ---------- Mato ----------
func _build_grass() -> void:
	var blade := CylinderMesh.new()
	blade.top_radius = 0.02
	blade.bottom_radius = 0.2
	blade.height = 1.1
	blade.radial_segments = 4
	blade.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	blade.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade
	mm.instance_count = GRASS_COUNT
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Grass"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_grass_mm = mm


func _keep_grass_near_player() -> void:
	if _grass_mm == null:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	var p: Vector3 = _player.global_position
	if Vector2(p.x - _grass_center.x, p.z - _grass_center.z).length() < 24.0:
		return
	_grass_center = Vector3(p.x, 0.0, p.z)
	_scatter_grass(p.x, p.z)


func _scatter_grass(cx: float, cz: float) -> void:
	for i in range(GRASS_COUNT):
		var a := rng.randf_range(0.0, TAU)
		var r := sqrt(rng.randf()) * GRASS_RADIUS
		var x := cx + cos(a) * r
		var z := cz + sin(a) * r
		var y: float = terrain.height_fast(x, z)
		var s := 0.7 + rng.randf() * 0.9
		var xf := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s)), Vector3(x, y - 0.1, z))
		if y < 1.3 or y > 160.0:
			xf = Transform3D(Basis().scaled(Vector3(0.01, 0.01, 0.01)), Vector3(0.0, -50.0, 0.0))
		_grass_mm.set_instance_transform(i, xf)
		var col := Color(0.30, 0.50, 0.24).lerp(Color(0.56, 0.58, 0.28), rng.randf() * 0.8)
		if y < 2.6:
			col = col.lerp(Color(0.66, 0.62, 0.42), 0.55)
		# Nas alturas o mato fica mais seco e escuro.
		if y > 40.0:
			col = col.lerp(Color(0.40, 0.38, 0.30), clampf((y - 40.0) / 50.0, 0.0, 0.65))
		_grass_mm.set_instance_color(i, col)
