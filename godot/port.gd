extends Node3D

# Portos de Silas e de Isaac: cais de pedra, píer de madeira com postes e
# corrimão, barcos pequenos, um navio com mastro, caixotes, barris e placa.
# O píer tem colisão: dá para andar até a ponta.

var terrain: Node3D
var _boxes: Array = []
var _labels: Array = []

const PORTS := [
	{"realm": "Silas", "ang": 0.4},
	{"realm": "Isaac", "ang": 2.6},
]


func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain")
	if terrain == null:
		return
	for p in PORTS:
		_coast_and_build(p["realm"], p["ang"])
	_finish()


func _coast_and_build(realm: String, ang_off: float) -> void:
	var center: Vector2 = terrain.CENTERS[realm]
	var centroid := Vector2.ZERO
	for p in terrain.CONTINENT:
		centroid += p
	centroid /= float(terrain.CONTINENT.size())
	var dir := (center - centroid).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2(-1.0, 0.0)
	# Gira um pouco para o porto não cair em cima do barco ou de outra praia.
	dir = dir.rotated(ang_off)
	var last := center
	var t := 0.0
	while t < 520.0:
		var p := center + dir * t
		if not terrain.point_in_poly(p.x, p.y, terrain.CONTINENT):
			break
		last = p
		t += 4.0
	var shore_y: float = maxf(terrain.terrain_height(last.x, last.y), 0.95)
	var root := Node3D.new()
	root.name = "Port_" + realm
	root.position = Vector3(last.x, shore_y, last.y)
	root.rotation.y = atan2(dir.x, dir.y)
	add_child(root)
	var sc := get_parent().get_node_or_null("Scenery")
	if sc != null and sc.has_method("clear_trees_near"):
		sc.call("clear_trees_near", Vector3(last.x, shore_y, last.y), 11.0)
	_build_port(root, shore_y, realm)


func _box(root: Node3D, local: Vector3, size: Vector3, color: Color, kind: String = "wood", ry: float = 0.0) -> void:
	var world: Vector3 = root.position + root.basis * local
	_boxes.append({"pos": world, "size": size, "color": color, "kind": kind, "ry": root.rotation.y + ry})


func _build_port(root: Node3D, shore_y: float, realm: String) -> void:
	var wood_c := Color(0.62, 0.45, 0.27)
	var wood_d := Color(0.36, 0.25, 0.15)
	var stone_c := Color(0.72, 0.68, 0.58)
	var sail_c := Color(0.94, 0.90, 0.78)
	var sea_local := -1.30 - shore_y

	# Cais de pedra em terra, plano para andar.
	_box(root, Vector3(0.0, -0.55, -2.2), Vector3(11.0, 1.3, 5.0), stone_c, "stone")
	# Píer de madeira entrando no mar.
	_box(root, Vector3(0.0, 0.12, 5.5), Vector3(2.7, 0.22, 13.0), wood_c, "wood")
	_box(root, Vector3(0.0, 0.26, 0.2), Vector3(3.2, 0.10, 1.2), wood_d, "wood")
	# Postes e corrimão.
	for z in [1.2, 4.4, 7.6, 10.8, 12.4]:
		for sx in [-1.0, 1.0]:
			_box(root, Vector3(1.28 * sx, sea_local + 1.35, z), Vector3(0.22, 3.4, 0.22), wood_d, "wood")
	_box(root, Vector3(1.28, 0.92, 6.6), Vector3(0.10, 0.10, 11.2), wood_d, "wood")
	_box(root, Vector3(-1.28, 0.92, 6.6), Vector3(0.10, 0.10, 11.2), wood_d, "wood")
	for z in [2.4, 5.6, 8.8, 11.6]:
		_box(root, Vector3(1.28, 0.55, z), Vector3(0.10, 0.75, 0.10), wood_d, "wood")
		_box(root, Vector3(-1.28, 0.55, z), Vector3(0.10, 0.75, 0.10), wood_d, "wood")

	# Dois barcos pequenos amarrados ao píer.
	_rowboat(root, Vector3(-4.6, sea_local, 7.2), 0.35, wood_c, wood_d, sail_c)
	_rowboat(root, Vector3(4.4, sea_local, 10.0), -0.25, wood_c, wood_d, sail_c)
	# Navio maior ancorado ao lado.
	_ship(root, Vector3(7.2, sea_local, 4.6), -0.35, wood_c, wood_d, sail_c)

	# Caixotes e barris no cais.
	_box(root, Vector3(-3.6, 0.35, -2.4), Vector3(0.9, 0.9, 0.9), wood_c, "wood", 0.2)
	_box(root, Vector3(-2.5, 0.3, -2.9), Vector3(0.7, 0.7, 0.7), wood_d, "wood", -0.3)
	_box(root, Vector3(-3.4, 1.05, -2.5), Vector3(0.6, 0.6, 0.6), wood_c, "wood", 0.6)
	_box(root, Vector3(3.8, 0.45, -2.2), Vector3(0.8, 0.8, 0.8), wood_c, "wood", 0.1)
	_box(root, Vector3(0.9, 0.5, 0.4), Vector3(0.28, 0.8, 0.28), wood_d, "wood")
	_box(root, Vector3(0.0, 1.5, 0.4), Vector3(1.9, 0.14, 0.70), wood_c, "wood")

	# Placa do porto.
	var sign_pos: Vector3 = root.position + root.basis * Vector3(-4.8, 0.0, -0.6)
	_sign(sign_pos, "Porto de %s" % realm, root.rotation.y + 0.6, wood_d, wood_c)

	# Colisão: cais, píer e navio (para não atravessar).
	var body := StaticBody3D.new()
	body.position = root.position
	body.rotation.y = root.rotation.y
	for col in [
		[Vector3(0.0, -0.1, -2.2), Vector3(11.0, 1.2, 5.0)],
		[Vector3(0.0, 0.16, 5.5), Vector3(2.7, 0.2, 13.0)],
	]:
		var shape := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = col[1]
		shape.shape = b
		shape.position = col[0]
		body.add_child(shape)
	add_child(body)


func _rowboat(root: Node3D, p: Vector3, ry: float, wood_c: Color, wood_d: Color, sail_c: Color) -> void:
	var b := Basis(Vector3.UP, ry)
	var base: Vector3 = root.position + root.basis * p
	var rot: float = root.rotation.y + ry
	for part in [
		[Vector3(0.0, 0.10, 0.0), Vector3(1.5, 0.42, 3.2), wood_c],
		[Vector3(0.0, 0.40, 0.0), Vector3(1.3, 0.12, 2.9), wood_d],
		[Vector3(0.0, 0.36, 1.55), Vector3(1.0, 0.40, 0.7), wood_c],
		[Vector3(0.0, 0.42, -0.5), Vector3(1.25, 0.10, 0.32), wood_d],
		[Vector3(0.0, 0.42, 0.55), Vector3(1.25, 0.10, 0.32), wood_d],
	]:
		var loc: Vector3 = part[0]
		_boxes.append({"pos": base + b * loc, "size": part[1], "color": part[2], "kind": "wood", "ry": rot})


func _ship(root: Node3D, p: Vector3, ry: float, wood_c: Color, wood_d: Color, sail_c: Color) -> void:
	var b := Basis(Vector3.UP, ry)
	var base: Vector3 = root.position + root.basis * p
	var rot: float = root.rotation.y + ry
	var parts := [
		[Vector3(0.0, 0.35, 0.0), Vector3(2.6, 1.1, 7.0), wood_c],
		[Vector3(0.0, 1.0, 0.0), Vector3(2.2, 0.18, 6.4), wood_d],
		[Vector3(0.0, 0.75, 3.7), Vector3(1.6, 0.9, 1.6), wood_c],
		[Vector3(0.0, 0.75, -3.7), Vector3(2.0, 1.0, 1.2), wood_c],
		[Vector3(0.0, 2.0, 0.4), Vector3(0.55, 2.6, 1.6), wood_d],
		[Vector3(0.0, 4.4, 0.4), Vector3(0.22, 4.6, 0.22), wood_d],
		[Vector3(0.0, 5.6, 0.4), Vector3(0.16, 0.5, 3.4), wood_d],
		[Vector3(0.0, 4.6, 0.4), Vector3(0.14, 0.5, 2.9), wood_d],
		[Vector3(0.0, 5.05, 0.4), Vector3(0.10, 0.75, 2.6), sail_c],
		[Vector3(0.0, 6.6, 0.4), Vector3(0.08, 0.5, 1.3), sail_c],
	]
	for part in parts:
		var loc: Vector3 = part[0]
		_boxes.append({"pos": base + b * loc, "size": part[1], "color": part[2], "kind": "wood", "ry": rot})


func _sign(pos: Vector3, text: String, ry: float, wood_d: Color, wood_c: Color) -> void:
	_boxes.append({"pos": pos + Vector3(0.0, 1.15, 0.0), "size": Vector3(0.18, 2.3, 0.18), "color": wood_d, "kind": "wood", "ry": ry})
	_boxes.append({"pos": pos + Vector3(0.0, 2.0, 0.0), "size": Vector3(2.0, 0.75, 0.12), "color": wood_c, "kind": "wood", "ry": ry})
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = 0.006
	label.outline_size = 16
	label.modulate = Color(1.0, 0.95, 0.82)
	label.position = pos + Vector3(0.0, 2.0, 0.0) + Vector3(sin(ry), 0.0, cos(ry)) * 0.09
	label.rotation.y = ry
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(label)


func _finish() -> void:
	if _boxes.size() == 0:
		return
	var pbr = load("res://pbr.gd")
	var unit := BoxMesh.new()
	unit.size = Vector3(1.0, 1.0, 1.0)
	var mats := {
		"wood": pbr.planks_material(),
		"stone": pbr.stone_material(),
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
		mmi.name = "Port_" + kind
		mmi.multimesh = mm
		add_child(mmi)
		for i in range(arr.size()):
			var b: Dictionary = arr[i]
			var basis := Basis(Vector3.UP, float(b["ry"])) * Basis.from_scale(b["size"])
			mm.set_instance_transform(i, Transform3D(basis, b["pos"]))
			mm.set_instance_color(i, b["color"])
