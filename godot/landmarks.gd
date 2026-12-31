extends Node3D

# Marcos únicos de cada reino, para cada lugar ter a sua cara:
# Guilherme: torre de pedra; Lincoln: pilares dourados; Taracha: oásis com runas;
# Tadeu: moinho de vento; Matheus: torre da biblioteca; Isaac: arco de pedra;
# Silas: farol que gira o feixe à noite.

var terrain: Node3D
var _spin: Array = []
var _beams: Array = []
var _day: Node
var _t := 0.0


func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain")
	_day = get_parent().get_node_or_null("DayCycle")
	if terrain == null:
		return
	_build("Guilherme", 0.6, _stone_tower)
	_build("Lincoln", 1.7, _gold_pillars)
	_build("Taracha", 2.9, _oasis)
	_build("Tadeu", 0.2, _windmill)
	_build("Matheus", 1.3, _library)
	_build("Isaac", 2.4, _stone_arch)
	_build("Silas", 3.6, _lighthouse)


func _build(realm: String, ang_offset: float, fn: Callable) -> void:
	var center: Vector2 = terrain.CENTERS[realm]
	var poly: PackedVector2Array = PackedVector2Array()
	for r in terrain.REGIONS:
		if String(r["name"]) == realm:
			poly = r["poly"]
			break
	var pos := Vector2.ZERO
	var found := false
	for i in range(24):
		var a := float(i) * TAU / 24.0 + ang_offset
		for j in range(10):
			var r := lerpf(31.0, 44.0, float(j) / 9.0)
			var x := center.x + cos(a) * r
			var z := center.y + sin(a) * r
			if not terrain.point_in_poly(x, z, poly):
				continue
			if not _free(Vector2(x, z)):
				continue
			pos = Vector2(x, z)
			found = true
			break
		if found:
			break
	if not found:
		return
	var root := Node3D.new()
	root.name = "Landmark_" + realm
	root.position = Vector3(pos.x, terrain.terrain_height(pos.x, pos.y), pos.y)
	root.rotation.y = ang_offset
	add_child(root)
	fn.call(root)


func _free(p: Vector2) -> bool:
	if terrain.terrain_height(p.x, p.y) < 1.8:
		return false
	var v := get_parent().get_node_or_null("Villages")
	if v == null:
		return true
	var houses = v.get("_houses")
	if houses != null:
		for h in houses:
			if Vector2(float(h["x"]) - p.x, float(h["z"]) - p.y).length() < 11.0:
				return false
	var lamps = v.get("_lamp_spots")
	if lamps != null:
		for l in lamps:
			if Vector2(float(l["x"]) - p.x, float(l["z"]) - p.y).length() < 6.0:
				return false
	return true


func _mat(c: Color, rough: float = 0.85, metal: float = 0.0, emission: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emission
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	m.material = mat
	return _part(parent, m, pos, rot)


func _cyl(parent: Node3D, rt: float, rb: float, h: float, pos: Vector3, mat: Material, seg: int = 10, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	m.material = mat
	return _part(parent, m, pos, rot)


func _cone(parent: Node3D, rt: float, rb: float, h: float, pos: Vector3, mat: Material, seg: int = 10, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _cyl(parent, rt, rb, h, pos, mat, seg, rot)


func _sphere(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material, seg: int = 8) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = seg
	m.rings = 4
	m.material = mat
	return _part(parent, m, pos)


func _collide(parent: Node3D, size: Vector3, pos: Vector3, rot_y: float = 0.0) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	shape.position = pos
	shape.rotation.y = rot_y
	body.add_child(shape)
	parent.add_child(body)


# ---------- Guilherme: torre de pedra com neve no topo ----------
func _stone_tower(root: Node3D) -> void:
	var stone := _mat(Color(0.52, 0.55, 0.60), 0.92)
	var stone2 := _mat(Color(0.44, 0.47, 0.53), 0.92)
	var snow := _mat(Color(0.93, 0.95, 0.98), 0.7)
	_box(root, Vector3(5.0, 1.0, 5.0), Vector3(0.0, 0.5, 0.0), stone2)
	_box(root, Vector3(4.0, 3.4, 4.0), Vector3(0.0, 2.7, 0.0), stone)
	_box(root, Vector3(3.0, 3.0, 3.0), Vector3(0.0, 5.9, 0.0), stone2, Vector3(0.0, 0.4, 0.0))
	_box(root, Vector3(2.0, 2.4, 2.0), Vector3(0.0, 8.6, 0.0), stone, Vector3(0.0, 0.8, 0.0))
	_box(root, Vector3(2.3, 0.45, 2.3), Vector3(0.0, 9.95, 0.0), snow, Vector3(0.0, 0.8, 0.0))
	var glow := _mat(Color(0.55, 0.85, 1.0), 0.3, 0.0, 1.6)
	_box(root, Vector3(0.55, 0.8, 0.12), Vector3(0.0, 4.0, 2.02), glow)
	_collide(root, Vector3(4.6, 8.0, 4.6), Vector3(0.0, 4.0, 0.0))


# ---------- Lincoln: pilares dourados ----------
func _gold_pillars(root: Node3D) -> void:
	var stone := _mat(Color(0.84, 0.78, 0.64), 0.85)
	var gold := _mat(Color(0.92, 0.74, 0.28), 0.28, 0.85, 0.15)
	for sx in [-1.0, 1.0]:
		_box(root, Vector3(1.7, 0.5, 1.7), Vector3(2.4 * sx, 0.25, 0.0), stone)
		_cyl(root, 0.42, 0.5, 6.2, Vector3(2.4 * sx, 3.6, 0.0), gold, 10)
		_box(root, Vector3(1.2, 0.36, 1.2), Vector3(2.4 * sx, 6.85, 0.0), gold)
	_box(root, Vector3(6.4, 0.55, 1.3), Vector3(0.0, 7.3, 0.0), gold)
	_box(root, Vector3(1.7, 1.1, 0.4), Vector3(0.0, 8.1, 0.0), stone)
	_sphere(root, 0.34, 0.68, Vector3(0.0, 8.95, 0.0), _mat(Color(1.0, 0.86, 0.4), 0.25, 0.2, 2.0))
	_collide(root, Vector3(1.4, 7.0, 1.4), Vector3(2.4, 3.5, 0.0))
	_collide(root, Vector3(1.4, 7.0, 1.4), Vector3(-2.4, 3.5, 0.0))


# ---------- Taracha: oásis com runas e palmeiras ----------
func _oasis(root: Node3D) -> void:
	var water := _mat(Color(0.20, 0.62, 0.78), 0.12, 0.15, 0.10)
	var sand := _mat(Color(0.80, 0.72, 0.52), 0.95)
	var stone := _mat(Color(0.46, 0.47, 0.48), 0.9)
	var rune := _mat(Color(0.45, 0.95, 0.90), 0.3, 0.0, 2.0)
	_cyl(root, 6.2, 6.6, 0.36, Vector3(0.0, 0.16, 0.0), sand, 16)
	_cyl(root, 5.3, 5.3, 0.18, Vector3(0.0, 0.40, 0.0), water, 16)
	for i in range(3):
		var a := float(i) * TAU / 3.0 + 0.5
		var px := cos(a) * 6.4
		var pz := sin(a) * 6.4
		_box(root, Vector3(0.9, 1.8 + float(i) * 0.3, 0.55), Vector3(px, 0.8, pz), stone, Vector3(0.0, -a, 0.06))
		_box(root, Vector3(0.42, 0.9, 0.08), Vector3(px - sin(a) * 0.0, 1.0, pz), rune, Vector3(0.0, -a, 0.06))
	# Duas palmeiras.
	var trunk := _mat(Color(0.46, 0.34, 0.20), 0.9)
	var leaf := _mat(Color(0.22, 0.48, 0.24), 0.9)
	for k in range(2):
		var a2 := 0.9 + float(k) * PI
		var bx := cos(a2) * 7.8
		var bz := sin(a2) * 7.8
		_cyl(root, 0.16, 0.26, 4.4, Vector3(bx, 2.2, bz), trunk, 7, Vector3(0.08 * (1.0 if k == 0 else -1.0), 0.0, 0.10))
		for j in range(5):
			var la := float(j) * TAU / 5.0
			_part(root, _leaf_mesh(leaf), Vector3(bx + cos(la) * 1.0, 4.55, bz + sin(la) * 1.0), Vector3(0.5, -la, 0.0))


func _leaf_mesh(mat: Material) -> Mesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.02
	m.bottom_radius = 0.42
	m.height = 2.3
	m.radial_segments = 5
	m.rings = 1
	m.material = mat
	return m


# ---------- Tadeu: moinho de vento ----------
func _windmill(root: Node3D) -> void:
	var wall := _mat(Color(0.86, 0.80, 0.66), 0.9)
	var roof := _mat(Color(0.42, 0.32, 0.24), 0.85)
	var wood := _mat(Color(0.38, 0.27, 0.17), 0.85)
	var sail := _mat(Color(0.92, 0.88, 0.76), 0.9)
	_cyl(root, 1.7, 2.5, 7.0, Vector3(0.0, 3.5, 0.0), wall, 10)
	_cone(root, 0.05, 2.4, 2.2, Vector3(0.0, 8.1, 0.0), roof, 10)
	_box(root, Vector3(1.3, 2.2, 0.2), Vector3(0.0, 1.1, 2.36), wood)
	var hub := Node3D.new()
	hub.position = Vector3(0.0, 6.0, 2.55)
	root.add_child(hub)
	_sphere(hub, 0.34, 0.68, Vector3.ZERO, wood, 8)
	for i in range(4):
		var arm := Node3D.new()
		arm.rotation.z = float(i) * TAU / 4.0
		hub.add_child(arm)
		_box(arm, Vector3(0.16, 4.6, 0.14), Vector3(0.0, 2.4, 0.1), wood)
		_box(arm, Vector3(1.0, 3.4, 0.06), Vector3(0.55, 2.8, 0.12), sail)
	_spin.append({"node": hub, "axis": Vector3(0, 0, 1), "speed": 0.8, "night_only": false})
	_collide(root, Vector3(3.6, 7.0, 3.6), Vector3(0.0, 3.5, 0.0))


# ---------- Matheus: torre da biblioteca ----------
func _library(root: Node3D) -> void:
	var wall := _mat(Color(0.74, 0.69, 0.84), 0.9)
	var trim := _mat(Color(0.36, 0.29, 0.48), 0.85)
	var roof := _mat(Color(0.28, 0.22, 0.40), 0.8)
	var glow := _mat(Color(1.0, 0.84, 0.52), 0.4, 0.0, 1.8)
	_box(root, Vector3(5.2, 0.6, 5.2), Vector3(0.0, 0.3, 0.0), trim)
	_box(root, Vector3(4.4, 7.2, 4.4), Vector3(0.0, 4.2, 0.0), wall)
	_box(root, Vector3(4.8, 0.4, 4.8), Vector3(0.0, 8.0, 0.0), trim)
	_box(root, Vector3(3.0, 3.4, 3.0), Vector3(0.0, 9.9, 0.0), wall)
	_cone(root, 0.04, 2.5, 2.4, Vector3(0.0, 12.8, 0.0), roof, 4, Vector3(0.0, PI / 4.0, 0.0))
	# Janelas iluminadas nas quatro faces.
	for i in range(4):
		var a := float(i) * PI * 0.5
		var wx := sin(a) * 2.22
		var wz := cos(a) * 2.22
		_box(root, Vector3(0.7, 1.2, 0.1), Vector3(wx, 5.4, wz), glow, Vector3(0.0, a, 0.0))
		_box(root, Vector3(0.7, 1.0, 0.1), Vector3(wx * 0.7, 2.4, wz * 0.7), glow, Vector3(0.0, a, 0.0))
	_collide(root, Vector3(4.6, 9.0, 4.6), Vector3(0.0, 4.5, 0.0))


# ---------- Isaac: arco de pedra ----------
func _stone_arch(root: Node3D) -> void:
	var stone := _mat(Color(0.80, 0.76, 0.64), 0.9)
	var stone2 := _mat(Color(0.68, 0.64, 0.54), 0.9)
	for sx in [-1.0, 1.0]:
		_box(root, Vector3(1.5, 0.6, 1.5), Vector3(2.2 * sx, 0.3, 0.0), stone2)
		_cyl(root, 0.5, 0.62, 5.4, Vector3(2.2 * sx, 3.3, 0.0), stone, 10)
		_box(root, Vector3(1.4, 0.4, 1.4), Vector3(2.2 * sx, 6.2, 0.0), stone2)
	_box(root, Vector3(6.4, 1.0, 1.4), Vector3(0.0, 6.9, 0.0), stone)
	_box(root, Vector3(2.0, 0.5, 1.5), Vector3(0.0, 7.65, 0.0), stone2)
	_collide(root, Vector3(1.4, 6.4, 1.4), Vector3(2.2, 3.2, 0.0))
	_collide(root, Vector3(1.4, 6.4, 1.4), Vector3(-2.2, 3.2, 0.0))


# ---------- Silas: farol ----------
func _lighthouse(root: Node3D) -> void:
	var white := _mat(Color(0.90, 0.92, 0.93), 0.8)
	var red := _mat(Color(0.72, 0.20, 0.18), 0.7)
	var dark := _mat(Color(0.24, 0.27, 0.31), 0.7)
	var lamp := _mat(Color(1.0, 0.92, 0.66), 0.3, 0.0, 2.6)
	_cyl(root, 2.6, 3.2, 1.2, Vector3(0.0, 0.6, 0.0), dark, 12)
	_cyl(root, 1.35, 2.1, 10.5, Vector3(0.0, 6.4, 0.0), white, 12)
	_cyl(root, 1.62, 1.74, 1.8, Vector3(0.0, 5.0, 0.0), red, 12)
	_cyl(root, 1.6, 1.35, 0.4, Vector3(0.0, 11.9, 0.0), dark, 12)
	_cyl(root, 1.0, 1.0, 1.9, Vector3(0.0, 13.0, 0.0), lamp, 10)
	_cone(root, 0.05, 1.5, 1.6, Vector3(0.0, 14.75, 0.0), dark, 12)
	_box(root, Vector3(1.3, 2.3, 0.2), Vector3(0.0, 1.3, 3.02), dark)
	# Feixe de luz: duas faixas opostas que giram à noite.
	var beam_mat := _mat(Color(1.0, 0.92, 0.66), 1.0, 0.0, 1.4, 0.22)
	var beam_root := Node3D.new()
	beam_root.position = Vector3(0.0, 13.0, 0.0)
	root.add_child(beam_root)
	for s in [-1.0, 1.0]:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.5, 0.9, 26.0)
		bm.material = beam_mat
		_part(beam_root, bm, Vector3(0.0, 0.0, 13.0 * s))
	_spin.append({"node": beam_root, "axis": Vector3(0, 1, 0), "speed": 0.55, "night_only": true})
	_collide(root, Vector3(4.4, 12.0, 4.4), Vector3(0.0, 6.0, 0.0))


func _process(delta: float) -> void:
	_t += delta
	var night := true
	if _day != null:
		night = float(_day.get("day_factor")) < 0.45
	for s in _spin:
		if bool(s["night_only"]) and not night:
			continue
		var node: Node3D = s["node"]
		if node != null and is_instance_valid(node):
			node.rotate_object_local(s["axis"], float(s["speed"]) * delta)
