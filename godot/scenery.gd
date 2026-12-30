extends Node3D

# Árvores e mato do continente. Tudo em MultiMesh: poucas chamadas de desenho,
# o que ajuda no celular. Há dois tipos de árvore (pinheiro e folhosa), com
# tamanhos variados. A árvore cortada tomba com animação e volta a crescer.

const GRASS_COUNT := 9000
const GRASS_MAX := 14000
const GRASS_RADIUS := 70.0
const CHOP_DIST := 4.6
const REGROW_TIME := 45.0

var terrain: Node3D
var _grass_count := 7000
var _grass_radius := 70.0
var _grass_mmi: MultiMeshInstance3D
var rng := RandomNumberGenerator.new()
var _trees: Array = []
var _pine_parts: Array = []
var _oak_parts: Array = []
var _grass_mm: MultiMesh
var _flower_mm: MultiMesh
var _flower_count := 0
var _grass_center := Vector3(999999.0, 0.0, 0.0)
var _player: Node3D
var _path_blobs: Array = []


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


func _new_multi(mesh: Mesh, count: int, colors: bool, shadows: bool = true) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = mesh
	mm.instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mm


# ---------- Árvores ----------
func _build_trees() -> void:
	var pbr = load("res://pbr.gd")
	var spots := _tree_spots()
	if spots.size() == 0:
		return

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.14
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 5.0
	trunk_mesh.radial_segments = 8
	trunk_mesh.rings = 1
	trunk_mesh.material = pbr.bark_material()

	# Base alargada do tronco: dá a raiz que a árvore de referência tem.
	var root_mesh := CylinderMesh.new()
	root_mesh.top_radius = 0.30
	root_mesh.bottom_radius = 0.78
	root_mesh.height = 1.15
	root_mesh.radial_segments = 8
	root_mesh.rings = 1
	root_mesh.material = pbr.bark_material()

	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(1, 1, 1)
	leaf_mat.vertex_color_use_as_albedo = true
	leaf_mat.vertex_color_is_srgb = true
	leaf_mat.roughness = 0.9

	var cone_mesh := CylinderMesh.new()
	cone_mesh.top_radius = 0.03
	cone_mesh.bottom_radius = 1.0
	cone_mesh.height = 1.0
	cone_mesh.radial_segments = 8
	cone_mesh.rings = 1
	cone_mesh.material = leaf_mat

	var blob_mesh := SphereMesh.new()
	blob_mesh.radius = 1.0
	blob_mesh.height = 1.6
	blob_mesh.radial_segments = 8
	blob_mesh.rings = 5
	blob_mesh.material = leaf_mat

	# Separa os dois tipos de árvore e guarda o índice de cada uma.
	var pines: Array = []
	var oaks: Array = []
	for s in spots:
		if rng.randf() < 0.58:
			s["kind"] = 0
			s["slot"] = pines.size()
			pines.append(s)
		else:
			s["kind"] = 1
			s["slot"] = oaks.size()
			oaks.append(s)

	var pn := pines.size()
	if pn > 0:
		_pine_parts = [
			_new_multi(trunk_mesh, pn, false),
			_new_multi(root_mesh, pn, false),
			_new_multi(cone_mesh, pn, true),
			_new_multi(cone_mesh, pn, true),
			_new_multi(cone_mesh, pn, true),
		]
		for i in range(pn):
			var s: Dictionary = pines[i]
			var leaf := Color(0.09, 0.32, 0.15).lerp(Color(0.28, 0.56, 0.24), rng.randf())
			if float(s["y"]) > 30.0:
				leaf = leaf.lerp(Color(0.22, 0.38, 0.30), 0.5)
			_pine_parts[2].set_instance_color(i, leaf)
			_pine_parts[3].set_instance_color(i, leaf.lightened(0.08))
			_pine_parts[4].set_instance_color(i, leaf.lightened(0.16))

	var on := oaks.size()
	if on > 0:
		_oak_parts = [
			_new_multi(trunk_mesh, on, false),
			_new_multi(root_mesh, on, false),
			_new_multi(blob_mesh, on, true),
			_new_multi(blob_mesh, on, true),
			_new_multi(blob_mesh, on, true),
		]
		for i in range(on):
			var s: Dictionary = oaks[i]
			var leaf := Color(0.20, 0.46, 0.16).lerp(Color(0.46, 0.68, 0.26), rng.randf())
			if float(s["y"]) > 30.0:
				leaf = leaf.lerp(Color(0.34, 0.45, 0.28), 0.5)
			var roll := rng.randf()
			if roll < 0.06:
				# Árvore de outono: destaque laranja, como na montanha de gelo.
				leaf = Color(0.88, 0.42, 0.12).lerp(Color(0.96, 0.60, 0.18), rng.randf())
			elif roll < 0.095:
				# Árvore velha: copa rala e escura.
				s["canopy"] = 0.38
				leaf = Color(0.32, 0.30, 0.20)
			_oak_parts[2].set_instance_color(i, leaf.lightened(0.06))
			_oak_parts[3].set_instance_color(i, leaf)
			_oak_parts[4].set_instance_color(i, leaf.darkened(0.08))

	for s in spots:
		_trees.append({
			"pos": Vector3(s["x"], s["y"], s["z"]),
			"s": s["s"],
			"yaw": s["yaw"],
			"angle": 0.0,
			"state": 0,
			"timer": 0.0,
			"grow": 1.0,
			"kind": int(s["kind"]),
			"slot": int(s["slot"]),
			"canopy": float(s.get("canopy", 1.0)),
		})
		_apply_tree(_trees.size() - 1)


func _tree_spots() -> Array:
	var spots: Array = []
	var centers: Array = terrain.CENTERS.values()
	var clusters := 0
	var tries := 0
	while clusters < 92 and tries < 9000:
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
		var count := rng.randi_range(6, 14)
		for i in range(count):
			var a := rng.randf_range(0.0, TAU)
			var r := sqrt(rng.randf()) * 42.0
			var x := cx + cos(a) * r
			var z := cz + sin(a) * r
			_add_spot(spots, x, z, false)

	# Bosques perto de cada reino: o jogador sempre vê árvores ao começar.
	for c in centers:
		for k in range(8):
			var a2 := rng.randf_range(0.0, TAU)
			var r2 := rng.randf_range(34.0, 250.0)
			var bx: float = c.x + cos(a2) * r2
			var bz: float = c.y + sin(a2) * r2
			if not terrain.point_in_poly(bx, bz, terrain.CONTINENT):
				continue
			for j in range(rng.randi_range(6, 11)):
				var a3 := rng.randf_range(0.0, TAU)
				var r3 := sqrt(rng.randf()) * 28.0
				_add_spot(spots, bx + cos(a3) * r3, bz + sin(a3) * r3, true)

	# Árvores garantidas perto do centro de cada reino: sempre há madeira por perto.
	for c in centers:
		for k in range(16):
			var a4 := rng.randf_range(0.0, TAU)
			var r4 := rng.randf_range(13.0, 32.0)
			_add_spot(spots, c.x + cos(a4) * r4, c.y + sin(a4) * r4, true)
	return spots


func _add_spot(spots: Array, x: float, z: float, near_village: bool) -> void:
	if not terrain.point_in_poly(x, z, terrain.CONTINENT):
		return
	var h: float = terrain.terrain_height(x, z)
	if h < 1.6:
		return
	var s := rng.randf_range(0.85, 2.3)
	if rng.randf() < 0.14:
		s = rng.randf_range(2.2, 2.8)
	elif near_village:
		s = maxf(s, rng.randf_range(1.1, 1.9))
	spots.append({
		"x": x,
		"y": h - 0.25,
		"z": z,
		"s": s,
		"yaw": rng.randf_range(0.0, TAU),
	})


func _apply_tree(i: int) -> void:
	var t: Dictionary = _trees[i]
	var s: float = maxf(0.02, float(t["s"]) * float(t["grow"]))
	var b := Basis(Vector3.UP, t["yaw"]) * Basis(Vector3.RIGHT, t["angle"])
	var root := Transform3D(b.scaled(Vector3(s, s, s)), t["pos"])
	var slot: int = int(t["slot"])
	if int(t["kind"]) == 0:
		_pine_parts[0].set_instance_transform(slot, root * Transform3D(Basis(), Vector3(0.0, 2.5, 0.0)))
		_pine_parts[1].set_instance_transform(slot, root * Transform3D(Basis(), Vector3(0.0, 0.42, 0.0)))
		_pine_parts[2].set_instance_transform(slot, root * _part_xf(Vector3(2.55, 2.9, 2.55), Vector3(0.0, 3.6, 0.0)))
		_pine_parts[3].set_instance_transform(slot, root * _part_xf(Vector3(1.95, 2.4, 1.95), Vector3(0.0, 5.45, 0.0)))
		_pine_parts[4].set_instance_transform(slot, root * _part_xf(Vector3(1.30, 2.0, 1.30), Vector3(0.0, 7.15, 0.0)))
	else:
		var cp: float = float(t.get("canopy", 1.0))
		_oak_parts[0].set_instance_transform(slot, root * Transform3D(Basis(), Vector3(0.0, 2.5, 0.0)))
		_oak_parts[1].set_instance_transform(slot, root * Transform3D(Basis(), Vector3(0.0, 0.42, 0.0)))
		_oak_parts[2].set_instance_transform(slot, root * _part_xf(Vector3(2.55 * cp, 2.2 * cp, 2.55 * cp), Vector3(0.0, 5.7, 0.0)))
		_oak_parts[3].set_instance_transform(slot, root * _part_xf(Vector3(1.85 * cp, 1.6 * cp, 1.85 * cp), Vector3(1.55 * cp, 4.9, 0.55 * cp)))
		_oak_parts[4].set_instance_transform(slot, root * _part_xf(Vector3(1.75 * cp, 1.5 * cp, 1.75 * cp), Vector3(-1.45 * cp, 5.2, -0.85 * cp)))


func _part_xf(sc: Vector3, pos: Vector3) -> Transform3D:
	return Transform3D(Basis().scaled(sc), pos)


func _animate_trees(delta: float) -> void:
	for i in range(_trees.size()):
		var t: Dictionary = _trees[i]
		var state: int = t["state"]
		if state == 0 or state == 4:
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


# Diz se existe uma árvore em pé ao alcance (para mostrar o botão de cortar).
func nearest_tree(p: Vector3, dist: float) -> bool:
	for t in _trees:
		if int(t["state"]) != 0:
			continue
		var pos: Vector3 = t["pos"]
		if absf(pos.y - p.y) > 6.0:
			continue
		if Vector2(pos.x - p.x, pos.z - p.z).length() <= dist:
			return true
	return false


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


# Colisão do jogador com os troncos. Devolve a posição corrigida.
func resolve_collision(p: Vector3, radius: float) -> Vector3:
	var out := p
	for t in _trees:
		var state: int = int(t["state"])
		if state == 2 or state == 3 or state == 4:
			continue
		var pos: Vector3 = t["pos"]
		if absf(pos.y - p.y) > 12.0:
			continue
		var dx := p.x - pos.x
		var dz := p.z - pos.z
		var rr := 0.32 * float(t["s"]) + radius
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


# ---------- Mato ----------
func _build_grass() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _tuft_mesh(mat, 0.44, 0.055)
	# O buffer guarda o máximo (ALTO = 14000); a qualidade só esconde instâncias.
	mm.instance_count = GRASS_MAX
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Grass"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_grass_mm = mm
	_grass_mmi = mmi
	mm.visible_instance_count = _grass_count

	# Flores pequenas espalhadas no mato: rosa, branco, amarelo e lilás.
	# Antes eram 900 e pareciam papéis soltos no chão; agora são poucas e miúdas.
	var fm := MultiMesh.new()
	fm.transform_format = MultiMesh.TRANSFORM_3D
	fm.use_colors = true
	fm.mesh = _tuft_mesh(mat, 0.13, 0.032)
	_flower_count = GRASS_COUNT / 24
	fm.instance_count = _flower_count
	var fmmi := MultiMeshInstance3D.new()
	fmmi.name = "Flowers"
	fmmi.multimesh = fm
	fmmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fmmi)
	_flower_mm = fm


# Qualidade gráfica: 0 baixo, 1 médio, 2 alto. Muda a quantidade de mato.
func set_quality(q: int) -> void:
	var counts := [4000, 9000, GRASS_MAX]
	var radii := [50.0, 75.0, 95.0]
	q = clampi(q, 0, 2)
	var new_count: int = mini(int(counts[q]), _grass_mm.instance_count) if _grass_mm != null else int(counts[q])
	var new_radius: float = radii[q]
	if new_count == _grass_count and is_equal_approx(new_radius, _grass_radius):
		return
	_grass_count = new_count
	_grass_radius = new_radius
	if _grass_mm != null:
		_grass_mm.visible_instance_count = _grass_count
	_grass_center = Vector3(999999.0, 0.0, 0.0)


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


# Tufo de três folhas finas em cruz. Fica leve (poucos triângulos) e parece mato
# de verdade, não espinhos.
func _tuft_mesh(mat: Material, h: float = 0.44, w: float = 0.055) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(3):
		var a := float(i) * 1.05
		var dir := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-sin(a), 0.0, cos(a)) * w
		var lean := dir * (h * 0.3)
		var b := verts.size()
		verts.append(side)
		verts.append(-side)
		verts.append(lean + side * 0.25 + Vector3(0.0, h, 0.0))
		verts.append(lean - side * 0.25 + Vector3(0.0, h, 0.0))
		for k in range(4):
			normals.append(Vector3(0.0, 1.0, 0.0))
		indices.append(b)
		indices.append(b + 1)
		indices.append(b + 2)
		indices.append(b + 1)
		indices.append(b + 3)
		indices.append(b + 2)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)
	return mesh


var _houses_cache: Array = []
var _houses_loaded := false


func _load_blockers() -> void:
	if _houses_loaded:
		return
	_houses_loaded = true
	var v := get_parent().get_node_or_null("Villages")
	if v == null:
		return
	var houses = v.get("_houses")
	if houses != null:
		_houses_cache = houses


# Estradas e praças registram aqui o espaço que ocupam: o mato não nasce ali.
func add_path_blob(x: float, z: float, r: float) -> void:
	_path_blobs.append(Vector3(x, z, r))
	_grass_center = Vector3(999999.0, 0.0, 0.0)


# Derruba árvores em cima da trilha, para o caminho ficar limpo.
func clear_path_trees(center: Vector3, radius: float) -> void:
	for i in range(_trees.size()):
		var t: Dictionary = _trees[i]
		if int(t["state"]) == 4:
			continue
		var pos: Vector3 = t["pos"]
		if Vector2(pos.x - center.x, pos.z - center.z).length() <= radius:
			t["state"] = 4
			t["angle"] = 0.0
			t["grow"] = 0.02
			_apply_tree(i)


# Diz se o ponto cai dentro de uma casa (com margem): o mato não nasce ali.
func _blocked_spot(x: float, z: float) -> bool:
	for pb in _path_blobs:
		var dxp := x - float(pb.x)
		var dzp := z - float(pb.y)
		if dxp * dxp + dzp * dzp < float(pb.z) * float(pb.z):
			return true
	_load_blockers()
	for h in _houses_cache:
		var dx: float = x - float(h["x"])
		var dz: float = z - float(h["z"])
		var ry: float = float(h["ry"])
		var cs := cos(ry)
		var sn := sin(ry)
		var lx := dx * cs - dz * sn
		var lz := dx * sn + dz * cs
		if absf(lx) < float(h["w"]) * 0.5 + 1.2 and absf(lz) < float(h["d"]) * 0.5 + 1.2:
			return true
	return false


func _scatter_grass(cx: float, cz: float) -> void:
	var hidden := Transform3D(Basis().scaled(Vector3(0.01, 0.01, 0.01)), Vector3(0.0, -50.0, 0.0))
	for i in range(_grass_count):
		var a := rng.randf_range(0.0, TAU)
		var r := sqrt(rng.randf()) * _grass_radius
		var x := cx + cos(a) * r
		var z := cz + sin(a) * r
		var y: float = terrain.height_fast(x, z)
		var s := 0.62 + rng.randf() * 0.62
		var xf := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s)), Vector3(x, y - 0.06, z))
		if y < 1.3 or y > 160.0 or _blocked_spot(x, z):
			xf = hidden
		_grass_mm.set_instance_transform(i, xf)
		var col := Color(0.22, 0.50, 0.15).lerp(Color(0.48, 0.68, 0.24), rng.randf())
		if y < 2.6:
			col = col.lerp(Color(0.64, 0.60, 0.38), 0.35)
		# Só a montanha de gelo (Isaac) seca e perde o mato nas alturas.
		if y > 40.0:
			var reg: String = terrain.region_at(x, z)
			if reg == "Isaac":
				col = col.lerp(Color(0.40, 0.44, 0.30), clampf((y - 40.0) / 50.0, 0.0, 0.55))
				if y > 50.0:
					xf = hidden
					_grass_mm.set_instance_transform(i, xf)
		_grass_mm.set_instance_color(i, col)
	if _flower_mm == null:
		return
	var flower_cols := [Color(0.95, 0.48, 0.62), Color(0.96, 0.95, 0.88), Color(0.98, 0.82, 0.30), Color(0.72, 0.56, 0.95)]
	for i in range(_flower_count):
		var a2 := rng.randf_range(0.0, TAU)
		var r2 := sqrt(rng.randf()) * minf(_grass_radius, 44.0)
		var x2 := cx + cos(a2) * r2
		var z2 := cz + sin(a2) * r2
		var y2: float = terrain.height_fast(x2, z2)
		var s2 := 0.7 + rng.randf() * 0.4
		var xf2 := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s2, s2, s2)), Vector3(x2, y2 - 0.02, z2))
		if y2 < 1.4 or _blocked_spot(x2, z2) or (y2 > 50.0 and terrain.region_at(x2, z2) == "Isaac"):
			xf2 = hidden
		_flower_mm.set_instance_transform(i, xf2)
		_flower_mm.set_instance_color(i, flower_cols[rng.randi_range(0, flower_cols.size() - 1)])


# Derruba de vez as árvores dentro de um raio (para castelo, porto, praça).
func clear_trees_near(center: Vector3, radius: float) -> int:
	var n := 0
	for i in range(_trees.size()):
		var t: Dictionary = _trees[i]
		if int(t["state"]) == 4:
			continue
		var pos: Vector3 = t["pos"]
		if Vector2(pos.x - center.x, pos.z - center.z).length() <= radius:
			t["state"] = 4
			t["angle"] = 0.0
			t["grow"] = 0.02
			_apply_tree(i)
			n += 1
	return n
