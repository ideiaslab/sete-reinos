extends Node3D

# Castelos e fortalezas dos reinos: muralha com ameias, torres com telhado
# cônico azul, portão em arco com porta de madeira, torre de menagem, bandeira,
# janelas acesas e pátio. Tudo em MultiMesh: poucas chamadas de desenho.

var terrain: Node3D
var _boxes: Array = []
var _roofs: Array = []

const CASTLES := [
	{"realm": "Guilherme", "ang": 0.6, "wall": Color(0.86, 0.84, 0.78), "roof": Color(0.15, 0.30, 0.56), "floor": Color(0.56, 0.58, 0.62), "flag": Color(0.74, 0.14, 0.12)},
	{"realm": "Lincoln", "ang": 1.7, "wall": Color(0.90, 0.82, 0.66), "roof": Color(0.44, 0.22, 0.16), "floor": Color(0.66, 0.58, 0.46), "flag": Color(0.95, 0.76, 0.24)},
	{"realm": "Isaac", "ang": 2.4, "wall": Color(0.90, 0.92, 0.96), "roof": Color(0.16, 0.32, 0.58), "floor": Color(0.72, 0.78, 0.86), "flag": Color(0.18, 0.44, 0.80)},
]


func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain")
	if terrain == null:
		return
	for c in CASTLES:
		_place(c)
	_finish()


func _place(c: Dictionary) -> void:
	var realm: String = c["realm"]
	var center: Vector2 = terrain.CENTERS[realm]
	var poly: PackedVector2Array = PackedVector2Array()
	for r in terrain.REGIONS:
		if String(r["name"]) == realm:
			poly = r["poly"]
			break
	var pos := Vector2.ZERO
	var found := false
	for i in range(24):
		var a := float(i) * TAU / 24.0 + float(c["ang"])
		for j in range(8):
			var r := lerpf(48.0, 86.0, float(j) / 7.0)
			var x := center.x + cos(a) * r
			var z := center.y + sin(a) * r
			if not terrain.point_in_poly(x, z, poly):
				continue
			if terrain.terrain_height(x, z) < 2.6:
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
	var y: float = terrain.terrain_height(pos.x, pos.y)
	_build_castle(Vector3(pos.x, y, pos.y), c)
	var sc := get_parent().get_node_or_null("Scenery")
	if sc != null and sc.has_method("clear_trees_near"):
		sc.call("clear_trees_near", Vector3(pos.x, y, pos.y), 16.0)


func _free(p: Vector2) -> bool:
	var v := get_parent().get_node_or_null("Villages")
	if v != null:
		var houses = v.get("_houses")
		if houses != null:
			for h in houses:
				if Vector2(float(h["x"]) - p.x, float(h["z"]) - p.y).length() < 22.0:
					return false
		var lamps = v.get("_lamp_spots")
		if lamps != null:
			for l in lamps:
				if Vector2(float(l["x"]) - p.x, float(l["z"]) - p.y).length() < 14.0:
					return false
	var lm := get_parent().get_node_or_null("Landmarks")
	if lm != null:
		for ch in lm.get_children():
			if ch is Node3D:
				var cp: Vector3 = (ch as Node3D).position
				if Vector2(cp.x - p.x, cp.z - p.y).length() < 24.0:
					return false
	for ch in get_children():
		if ch is Node3D:
			var cp2: Vector3 = (ch as Node3D).position
			if Vector2(cp2.x - p.x, cp2.z - p.y).length() < 38.0:
				return false
	return true


# Caixa: posição local em relação ao centro do castelo.
func _box(origin: Vector3, local: Vector3, size: Vector3, color: Color, kind: String = "stone") -> void:
	_boxes.append({"pos": origin + local, "size": size, "color": color, "kind": kind})


func _roof(origin: Vector3, local: Vector3, radius: float, height: float, color: Color) -> void:
	_roofs.append({"pos": origin + local, "sc": Vector3(radius, height, radius), "color": color})


func _build_castle(o: Vector3, c: Dictionary) -> void:
	var stone: Color = c["wall"]
	var stone_d: Color = stone.darkened(0.14)
	var floor_c: Color = c["floor"]
	var roof_c: Color = c["roof"]
	var flag_c: Color = c["flag"]
	var wood_c := Color(0.34, 0.23, 0.14)

	# Plataforma de pedra que cobre a encosta.
	_box(o, Vector3(0.0, -1.3, 0.0), Vector3(20.0, 4.2, 20.0), floor_c)
	# Muralhas (4 lados).
	_box(o, Vector3(0.0, 2.3, 9.0), Vector3(18.0, 3.4, 0.9), stone)
	_box(o, Vector3(0.0, 2.3, -9.0), Vector3(18.0, 3.4, 0.9), stone)
	_box(o, Vector3(9.0, 2.3, 0.0), Vector3(0.9, 3.4, 18.0), stone)
	_box(o, Vector3(-9.0, 2.3, 0.0), Vector3(0.9, 3.4, 18.0), stone)
	# Ameias no topo das muralhas.
	for k in range(-8, 9, 2):
		var x := float(k) * 1.0
		_box(o, Vector3(x, 4.35, 9.0), Vector3(0.85, 0.75, 1.0), stone_d)
		_box(o, Vector3(x, 4.35, -9.0), Vector3(0.85, 0.75, 1.0), stone_d)
	for k in range(-8, 9, 2):
		var z := float(k) * 1.0
		_box(o, Vector3(9.0, 4.35, z), Vector3(1.0, 0.75, 0.85), stone_d)
		_box(o, Vector3(-9.0, 4.35, z), Vector3(1.0, 0.75, 0.85), stone_d)
	# Torres nos cantos, com telhado cônico azul.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var tp := Vector3(9.0 * sx, 3.6, 9.0 * sz)
			_box(o, tp, Vector3(3.2, 7.4, 3.2), stone)
			_box(o, Vector3(tp.x, tp.y + 3.9, tp.z), Vector3(3.8, 0.5, 3.8), stone_d)
			_roof(o, Vector3(tp.x, tp.y + 4.15, tp.z), 2.7, 3.2, roof_c)
	# Portão em arco na frente (+Z).
	_box(o, Vector3(-2.2, 2.7, 9.2), Vector3(1.5, 4.4, 1.8), stone_d)
	_box(o, Vector3(2.2, 2.7, 9.2), Vector3(1.5, 4.4, 1.8), stone_d)
	_box(o, Vector3(0.0, 5.2, 9.2), Vector3(5.9, 1.1, 1.8), stone_d)
	_box(o, Vector3(0.0, 2.1, 9.35), Vector3(2.9, 3.4, 0.35), wood_c, "wood")
	_box(o, Vector3(0.0, 5.95, 9.2), Vector3(1.4, 0.5, 1.0), stone)
	# Torre de menagem (keep) ao fundo do pátio.
	var kp := Vector3(0.0, 4.8, -4.0)
	_box(o, kp, Vector3(5.4, 8.6, 5.4), stone)
	_box(o, Vector3(kp.x, kp.y + 4.6, kp.z), Vector3(6.2, 0.55, 6.2), stone_d)
	_roof(o, Vector3(kp.x, kp.y + 4.9, kp.z), 4.4, 4.0, roof_c)
	# Janelas acesas na torre e nas paredes.
	var glow := Color(1.0, 0.82, 0.48)
	_box(o, Vector3(0.0, 6.6, -1.25), Vector3(0.9, 1.4, 0.12), glow, "glow")
	_box(o, Vector3(0.0, 3.4, -1.25), Vector3(0.8, 1.2, 0.12), glow, "glow")
	_box(o, Vector3(2.76, 6.2, -4.0), Vector3(0.12, 1.3, 0.8), glow, "glow")
	_box(o, Vector3(-2.76, 6.2, -4.0), Vector3(0.12, 1.3, 0.8), glow, "glow")
	_box(o, Vector3(0.0, 1.8, 9.56), Vector3(0.5, 0.7, 0.08), glow, "glow")
	# Bandeira no alto da torre e no portão.
	_box(o, Vector3(0.0, kp.y + 6.5, kp.z), Vector3(0.12, 2.6, 0.12), wood_c, "wood")
	_box(o, Vector3(0.75, kp.y + 7.4, kp.z), Vector3(1.4, 0.8, 0.06), flag_c, "flag")
	_box(o, Vector3(0.0, 6.65, 9.2), Vector3(0.10, 1.5, 0.10), wood_c, "wood")
	_box(o, Vector3(0.55, 7.15, 9.2), Vector3(1.0, 0.55, 0.06), flag_c, "flag")
	# Poço no pátio.
	_box(o, Vector3(0.0, 0.85, 3.6), Vector3(1.8, 0.9, 1.8), stone_d)
	_box(o, Vector3(0.0, 1.32, 3.6), Vector3(1.3, 0.12, 1.3), Color(0.14, 0.36, 0.52))
	# Colisão: muralhas, torres, torre de menagem e portão.
	var body := StaticBody3D.new()
	body.position = o
	for sx in [-1.0, 1.0]:
		_col(body, Vector3(18.0, 4.2, 1.4), Vector3(0.0, 2.3, 9.0 * sx))
		_col(body, Vector3(1.4, 4.2, 18.0), Vector3(9.0 * sx, 2.3, 0.0))
		for sz in [-1.0, 1.0]:
			_col(body, Vector3(3.4, 8.0, 3.4), Vector3(9.0 * sx, 3.8, 9.0 * sz))
	_col(body, Vector3(5.6, 9.0, 5.6), Vector3(0.0, 5.0, -4.0))
	add_child(body)


func _col(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	shape.position = pos
	body.add_child(shape)


func _finish() -> void:
	var pbr = load("res://pbr.gd")
	var unit := BoxMesh.new()
	unit.size = Vector3(1.0, 1.0, 1.0)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 12
	cone.rings = 1
	var roof_mat := StandardMaterial3D.new()
	roof_mat.vertex_color_use_as_albedo = true
	roof_mat.vertex_color_is_srgb = true
	roof_mat.roughness = 0.55
	roof_mat.metallic = 0.1
	cone.material = roof_mat

	var mats := {
		"stone": pbr.stone_material(),
		"wood": pbr.planks_material(),
		"flag": _flat_mat(),
		"glow": _glow_mat(),
	}
	for kind in mats.keys():
		var arr: Array = []
		for b in _boxes:
			if String(b["kind"]) == kind:
				arr.append(b)
		if arr.size() == 0:
			continue
		var mesh := unit.duplicate() as BoxMesh
		mesh.material = mats[kind]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = arr.size()
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "CastleBoxes_" + kind
		mmi.multimesh = mm
		add_child(mmi)
		for i in range(arr.size()):
			var b: Dictionary = arr[i]
			mm.set_instance_transform(i, Transform3D(Basis().scaled(b["size"]), b["pos"]))
			mm.set_instance_color(i, b["color"])
	if _roofs.size() > 0:
		var mm2 := MultiMesh.new()
		mm2.transform_format = MultiMesh.TRANSFORM_3D
		mm2.use_colors = true
		mm2.mesh = cone
		mm2.instance_count = _roofs.size()
		var mmi2 := MultiMeshInstance3D.new()
		mmi2.name = "CastleRoofs"
		mmi2.multimesh = mm2
		add_child(mmi2)
		for i in range(_roofs.size()):
			var r: Dictionary = _roofs[i]
			mm2.set_instance_transform(i, Transform3D(Basis().scaled(r["sc"]), r["pos"]))
			mm2.set_instance_color(i, r["color"])


func _flat_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.8
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _glow_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.35
	m.emission_enabled = true
	m.emission = Color(1.0, 0.78, 0.42)
	m.emission_energy_multiplier = 1.2
	return m
