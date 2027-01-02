extends Node3D

# Vida das vilas: poço, tendas de mercado, bancos, caixotes, barris, cercas e
# placas com o nome do reino. E os cristais roxos da floresta de Matheus.

var terrain: Node3D
var _scenery: Node3D
var _boxes: Array = []
var _cylinders: Array = []
var _crystals: Array = []
var rng := RandomNumberGenerator.new()
var _houses: Array = []
var _lamps: Array = []

const STALL_COLORS := [
	Color(0.78, 0.22, 0.18), Color(0.20, 0.42, 0.72), Color(0.90, 0.70, 0.22),
	Color(0.24, 0.56, 0.32), Color(0.62, 0.32, 0.70),
]


func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain")
	if terrain == null:
		return
	rng.seed = 515073
	_scenery = get_parent().get_node_or_null("Scenery")
	var v := get_parent().get_node_or_null("Villages")
	if v != null:
		var h = v.get("_houses")
		if h != null:
			_houses = h
		var lp = v.get("_lamp_spots")
		if lp != null:
			_lamps = lp
	var idx := 0
	for region in terrain.REGIONS:
		var name: String = region["name"]
		var center: Vector2 = terrain.CENTERS[name]
		_village(center, name, idx)
		idx += 1
	_crystals_matheus()
	_finish()


func _y(x: float, z: float) -> float:
	return terrain.height_fast(x, z)


# O mato não nasce embaixo do poço, das tendas, dos bancos e das placas.
func _blob(x: float, z: float, r: float) -> void:
	if _scenery != null and _scenery.has_method("add_path_blob"):
		_scenery.call("add_path_blob", x, z, r)


func _clear_of_houses(p: Vector2, gap: float) -> bool:
	for h in _houses:
		if Vector2(float(h["x"]) - p.x, float(h["z"]) - p.y).length() < gap:
			return false
	return true


func _spot(center: Vector2, ang: float, dist: float, gap: float = 6.5) -> Vector3:
	for k in range(10):
		var a := ang + float(k) * 0.65
		for j in range(5):
			var r := dist + float(j) * 2.2
			var x := center.x + cos(a) * r
			var z := center.y + sin(a) * r
			if not terrain.point_in_poly(x, z, terrain.CONTINENT):
				continue
			if _y(x, z) < 1.6:
				continue
			if not _clear_of_houses(Vector2(x, z), gap):
				continue
			var near_lamp := false
			for l in _lamps:
				if Vector2(float(l["x"]) - x, float(l["z"]) - z).length() < 2.6:
					near_lamp = true
					break
			if near_lamp:
				continue
			return Vector3(x, _y(x, z), z)
	return Vector3.ZERO


func _village(center: Vector2, realm: String, idx: int) -> void:
	var base := float(idx) * 0.9 + 0.35
	var wood_c := Color(0.58, 0.42, 0.26)
	var wood_d := Color(0.34, 0.24, 0.15)
	var stone_c := Color(0.66, 0.62, 0.54)

	# Placa com o nome do reino na entrada da praça.
	var sp := _spot(center, base + 0.4, 10.5, 2.0)
	if sp != Vector3.ZERO and sp.x != 0.0:
		_sign(Vector3(sp.x, sp.y, sp.z), realm, wood_c, wood_d)

	# Poço no centro da praça (fora do caminho? fica ao lado do centro).
	var wp := _spot(center, base + 2.1, 12.5, 4.0)
	if wp != Vector3.ZERO and wp.x != 0.0:
		_well(Vector3(wp.x, wp.y, wp.z), stone_c, wood_c, wood_d)

	# Duas tendas de mercado com toldo colorido.
	for k in range(2):
		var tp := _spot(center, base + 3.1 + float(k) * 1.35, 13.5, 7.5)
		if tp != Vector3.ZERO and tp.x != 0.0:
			_stall(Vector3(tp.x, tp.y, tp.z), float(idx * 2 + k), wood_c, wood_d, STALL_COLORS[(idx + k) % STALL_COLORS.size()])

	# Bancos, caixotes e barris espalhados pela borda da praça.
	for k in range(3):
		var bp := _spot(center, base + 0.9 + float(k) * 2.0, 11.0 + float(k) * 1.3, 5.5)
		if bp == Vector3.ZERO or bp.x == 0.0:
			continue
		var ry := rng.randf_range(0.0, TAU)
		if k == 0:
			_bench(Vector3(bp.x, bp.y, bp.z), ry, wood_c, wood_d)
		else:
			_crates(Vector3(bp.x, bp.y, bp.z), ry, wood_c, wood_d)


func _sign(pos: Vector3, text: String, wood_c: Color, wood_d: Color) -> void:
	_blob(pos.x, pos.z, 1.4)
	_boxes.append({"pos": pos + Vector3(0.0, 1.3, 0.0), "size": Vector3(0.2, 2.6, 0.2), "color": wood_d, "ry": 0.0, "kind": "wood"})
	_boxes.append({"pos": pos + Vector3(0.0, 2.25, 0.0), "size": Vector3(2.4, 0.9, 0.14), "color": wood_c, "ry": 0.0, "kind": "wood"})
	var label := Label3D.new()
	label.text = text
	label.font_size = 72
	label.pixel_size = 0.0065
	label.outline_size = 18
	label.modulate = Color(1.0, 0.95, 0.82)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = pos + Vector3(0.0, 2.25, 0.12)
	add_child(label)


func _well(pos: Vector3, stone_c: Color, wood_c: Color, wood_d: Color) -> void:
	_blob(pos.x, pos.z, 2.4)
	_cylinders.append({"pos": pos + Vector3(0.0, 0.45, 0.0), "sc": Vector3(1.05, 0.95, 1.05), "color": stone_c})
	_cylinders.append({"pos": pos + Vector3(0.0, 0.88, 0.0), "sc": Vector3(0.82, 0.10, 0.82), "color": Color(0.14, 0.42, 0.58)})
	for sx in [-1.0, 1.0]:
		_boxes.append({"pos": pos + Vector3(0.95 * sx, 1.35, 0.0), "size": Vector3(0.16, 1.9, 0.16), "color": wood_d, "ry": 0.0, "kind": "wood"})
	for side in [-1.0, 1.0]:
		var rpos: Vector3 = pos + Vector3(0.52 * side, 2.45, 0.0)
		_boxes.append({"pos": rpos, "size": Vector3(1.35, 0.12, 2.2), "color": wood_c, "ry": 0.0, "kind": "wood", "basis": Basis(Vector3.UP, 0.0) * Basis(Vector3.BACK, -0.42 * side)})
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.1
	cyl.height = 1.2
	shape.shape = cyl
	body.position = pos + Vector3(0.0, 0.6, 0.0)
	body.add_child(shape)
	add_child(body)


func _stall(pos: Vector3, seed_f: float, wood_c: Color, wood_d: Color, cloth: Color) -> void:
	_blob(pos.x, pos.z, 2.6)
	var ry := seed_f * 0.7
	var b := Basis(Vector3.UP, ry)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var lp: Vector3 = b * Vector3(1.1 * sx, 1.15, 0.8 * sz)
			_boxes.append({"pos": pos + lp, "size": Vector3(0.14, 2.3, 0.14), "color": wood_d, "ry": ry, "kind": "wood"})
	var counter: Vector3 = b * Vector3(0.0, 0.8, 0.0)
	_boxes.append({"pos": pos + counter, "size": Vector3(2.4, 0.75, 1.7), "color": wood_c, "ry": ry, "kind": "wood"})
	# Toldo inclinado em duas águas.
	for side in [-1.0, 1.0]:
		var lp2: Vector3 = b * Vector3(0.72 * side, 2.55, 0.0)
		_boxes.append({
			"pos": pos + lp2,
			"size": Vector3(1.55, 0.10, 2.1),
			"color": cloth,
			"ry": ry,
			"kind": "cloth",
			"basis": b * Basis(Vector3.BACK, -0.38 * side),
		})
	# Caixote na frente da tenda.
	var lp3: Vector3 = b * Vector3(0.6, 0.35, 1.35)
	_boxes.append({"pos": pos + lp3, "size": Vector3(0.6, 0.7, 0.6), "color": wood_c, "ry": ry + 0.3, "kind": "wood"})


func _bench(pos: Vector3, ry: float, wood_c: Color, wood_d: Color) -> void:
	_blob(pos.x, pos.z, 1.8)
	var b := Basis(Vector3.UP, ry)
	_boxes.append({"pos": pos + b * Vector3(0.0, 0.48, 0.0), "size": Vector3(1.8, 0.14, 0.55), "color": wood_c, "ry": ry, "kind": "wood"})
	for sx in [-0.72, 0.72]:
		_boxes.append({"pos": pos + b * Vector3(sx, 0.22, 0.0), "size": Vector3(0.16, 0.45, 0.5), "color": wood_d, "ry": ry, "kind": "wood"})
	_boxes.append({"pos": pos + b * Vector3(0.0, 0.95, -0.28), "size": Vector3(1.8, 0.5, 0.10), "color": wood_c, "ry": ry, "kind": "wood"})


func _crates(pos: Vector3, ry: float, wood_c: Color, wood_d: Color) -> void:
	_blob(pos.x, pos.z, 2.0)
	var b := Basis(Vector3.UP, ry)
	_boxes.append({"pos": pos + b * Vector3(0.0, 0.38, 0.0), "size": Vector3(0.75, 0.75, 0.75), "color": wood_c, "ry": ry, "kind": "wood"})
	_boxes.append({"pos": pos + b * Vector3(0.9, 0.33, 0.25), "size": Vector3(0.65, 0.65, 0.65), "color": wood_d, "ry": ry + 0.4, "kind": "wood"})
	_boxes.append({"pos": pos + b * Vector3(0.15, 1.05, -0.05), "size": Vector3(0.55, 0.55, 0.55), "color": wood_c, "ry": ry + 0.8, "kind": "wood"})
	_cylinders.append({"pos": pos + b * Vector3(-0.9, 0.42, 0.35), "sc": Vector3(0.34, 0.85, 0.34), "color": wood_d})


# ---------- Cristais roxos da floresta de Matheus ----------
func _crystals_matheus() -> void:
	var center: Vector2 = terrain.CENTERS["Matheus"]
	var placed := 0
	var tries := 0
	while placed < 7 and tries < 160:
		tries += 1
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(16.0, 56.0)
		var x := center.x + cos(a) * r
		var z := center.y + sin(a) * r
		if not terrain.point_in_poly(x, z, terrain.CONTINENT):
			continue
		var y: float = terrain.terrain_height(x, z)
		if y < 1.8 or y > 46.0:
			continue
		if not _clear_of_houses(Vector2(x, z), 9.0):
			continue
		placed += 1
		var n := rng.randi_range(4, 7)
		for k in range(n):
			var ca := rng.randf_range(0.0, TAU)
			var cr := rng.randf_range(0.0, 1.0)
			var cx := x + cos(ca) * cr
			var cz := z + sin(ca) * cr
			var cy: float = _y(cx, cz)
			var hgt := rng.randf_range(1.3, 3.0) * (1.0 if k > 0 else 1.35)
			var wid := rng.randf_range(0.28, 0.5)
			var tilt := rng.randf_range(0.08, 0.38)
			var tilt_axis := Vector3(cos(ca), 0.0, sin(ca))
			var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis(tilt_axis, tilt) * Basis().scaled(Vector3(wid, hgt, wid))
			var col := Color(0.46, 0.24, 0.78).lerp(Color(0.66, 0.42, 0.96), rng.randf())
			if k == 0:
				col = col.lightened(0.12)
			_crystals.append({"pos": Vector3(cx, cy + hgt * 0.42, cz), "basis": basis, "color": col})


func _finish() -> void:
	var pbr = load("res://pbr.gd")
	var unit := BoxMesh.new()
	unit.size = Vector3(1.0, 1.0, 1.0)
	var mats := {
		"wood": pbr.planks_material(),
		"cloth": _flat_mat(),
	}
	for kind in mats.keys():
		var arr: Array = []
		for b in _boxes:
			if String(b["kind"]) == kind:
				arr.append(b)
		if arr.size() == 0:
			continue
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.0, 1.0, 1.0)
		mesh.material = mats[kind]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = arr.size()
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Props_" + kind
		mmi.multimesh = mm
		add_child(mmi)
		for i in range(arr.size()):
			var b: Dictionary = arr[i]
			var basis := Basis(Vector3.UP, float(b["ry"]))
			if b.has("basis"):
				basis = b["basis"]
			mm.set_instance_transform(i, Transform3D(basis * Basis.from_scale(b["size"]), b["pos"]))
			mm.set_instance_color(i, b["color"])
	# Cilindros: poço e barris.
	if _cylinders.size() > 0:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.0
		cyl.bottom_radius = 1.0
		cyl.height = 1.0
		cyl.radial_segments = 12
		cyl.rings = 1
		cyl.material = pbr.stone_material()
		var mm2 := MultiMesh.new()
		mm2.transform_format = MultiMesh.TRANSFORM_3D
		mm2.use_colors = true
		mm2.mesh = cyl
		mm2.instance_count = _cylinders.size()
		var mmi2 := MultiMeshInstance3D.new()
		mmi2.name = "Props_Cyl"
		mmi2.multimesh = mm2
		add_child(mmi2)
		for i in range(_cylinders.size()):
			var c: Dictionary = _cylinders[i]
			mm2.set_instance_transform(i, Transform3D(Basis().scaled(c["sc"]), c["pos"]))
			mm2.set_instance_color(i, c["color"])
	# Cristais: prisma de 6 lados com brilho leve.
	if _crystals.size() > 0:
		var prism := CylinderMesh.new()
		prism.top_radius = 0.06
		prism.bottom_radius = 0.42
		prism.height = 1.0
		prism.radial_segments = 6
		prism.rings = 1
		var cm := StandardMaterial3D.new()
		cm.vertex_color_use_as_albedo = true
		cm.vertex_color_is_srgb = true
		cm.roughness = 0.22
		cm.metallic = 0.15
		cm.emission_enabled = true
		cm.emission = Color(0.42, 0.20, 0.78)
		cm.emission_energy_multiplier = 0.75
		prism.material = cm
		var mm3 := MultiMesh.new()
		mm3.transform_format = MultiMesh.TRANSFORM_3D
		mm3.use_colors = true
		mm3.mesh = prism
		mm3.instance_count = _crystals.size()
		var mmi3 := MultiMeshInstance3D.new()
		mmi3.name = "Crystals"
		mmi3.multimesh = mm3
		add_child(mmi3)
		for i in range(_crystals.size()):
			var c2: Dictionary = _crystals[i]
			mm3.set_instance_transform(i, Transform3D(c2["basis"], c2["pos"]))
			mm3.set_instance_color(i, c2["color"])


func _flat_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
