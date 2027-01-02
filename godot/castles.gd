extends Node3D

# Castelos e fortalezas dos reinos: pátio de pedra plano com piso sólido,
# fortaleza externa (muralha com ameias e torres redondas nos cantos),
# torres do portão, torre de menagem grande ao fundo, escada de pedra do
# chão até o portão (com rampa de colisão para o jogador subir andando),
# poço, bandeiras e janelas acesas. Tudo em MultiMesh: poucas chamadas.

var terrain: Node3D
var _boxes: Array = []
var _cyls: Array = []
var _roofs: Array = []

const OUTER := 17.0
const PLATFORM_HALF := 17.75
const WALL_H := 7.0
const WALL_T := 1.4
const GATE_TOWER_X := 4.4
const STAIR_RUN := 6.0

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
	var best_pos := Vector2.ZERO
	var best_range := 999.0
	var found := false
	for i in range(32):
		var a := float(i) * TAU / 32.0 + float(c["ang"])
		for j in range(10):
			var r := lerpf(56.0, 124.0, float(j) / 9.0)
			var x := center.x + cos(a) * r
			var z := center.y + sin(a) * r
			if not _site_ok(x, z, poly):
				continue
			var hr := _height_range(x, z)
			if hr < best_range:
				best_range = hr
				best_pos = Vector2(x, z)
				found = true
	if not found or best_range > 8.0:
		return
	var x2 := best_pos.x
	var z2 := best_pos.y
	var hs := _sample_heights(x2, z2)
	var min_h: float = hs[0]
	var max_h: float = hs[0]
	for h in hs:
		min_h = minf(min_h, h)
		max_h = maxf(max_h, h)
	# A frente do portão (onde fica a escada) também entra no cálculo: o pátio
	# fica sempre acima do terreno na entrada, e a escada desce até o chão.
	for gz in range(0, 4):
		var zq: float = z2 + PLATFORM_HALF + float(gz) * 2.2
		for gx in [-3.0, 0.0, 3.0]:
			max_h = maxf(max_h, terrain.terrain_height(x2 + gx, zq))
	# Pátio plano acima do ponto mais alto da obra: o chão do castelo fica
	# firme e cobre a encosta, sem buraco embaixo.
	var floor_top := max_h + 0.30
	var base := Vector3(x2, floor_top, z2)
	var g_bottom: float = terrain.terrain_height(x2, z2 + PLATFORM_HALF + STAIR_RUN + 0.4)
	var rise := clampf(floor_top - g_bottom, 0.0, 6.0)
	_build_castle(base, c, min_h, rise)
	var sc := get_parent().get_node_or_null("Scenery")
	if sc != null:
		if sc.has_method("clear_trees_near"):
			sc.call("clear_trees_near", Vector3(x2, base.y, z2), 37.0)
		if sc.has_method("add_path_blob"):
			sc.call("add_path_blob", x2, z2, 25.5)


# A obra inteira (pátio, muralha, torres e escada) cabe dentro do reino.
func _site_ok(x: float, z: float, poly: PackedVector2Array) -> bool:
	if not terrain.point_in_poly(x, z, poly):
		return false
	if terrain.terrain_height(x, z) < 2.8:
		return false
	for i in range(8):
		var a := float(i) * TAU / 8.0
		if not terrain.point_in_poly(x + cos(a) * 25.0, z + sin(a) * 25.0, poly):
			return false
	return _free(Vector2(x, z))


func _sample_heights(x: float, z: float) -> Array:
	var out: Array = []
	for ix in range(-4, 5):
		for iz in range(-4, 5):
			out.append(terrain.terrain_height(x + float(ix) * 4.4, z + float(iz) * 4.4))
	return out


func _height_range(x: float, z: float) -> float:
	var lo := 99999.0
	var hi := -99999.0
	for h in _sample_heights(x, z):
		lo = minf(lo, h)
		hi = maxf(hi, h)
	return hi - lo


func _free(p: Vector2) -> bool:
	var v := get_parent().get_node_or_null("Villages")
	if v != null:
		var houses = v.get("_houses")
		if houses != null:
			for h in houses:
				if Vector2(float(h["x"]) - p.x, float(h["z"]) - p.y).length() < 34.0:
					return false
		var lamps = v.get("_lamp_spots")
		if lamps != null:
			for l in lamps:
				if Vector2(float(l["x"]) - p.x, float(l["z"]) - p.y).length() < 30.0:
					return false
	var lm := get_parent().get_node_or_null("Landmarks")
	if lm != null:
		for ch in lm.get_children():
			if ch is Node3D:
				var cp: Vector3 = (ch as Node3D).position
				if Vector2(cp.x - p.x, cp.z - p.y).length() < 36.0:
					return false
	var port := get_parent().get_node_or_null("Port")
	if port != null:
		for ch in port.get_children():
			if ch is Node3D:
				var cp3: Vector3 = (ch as Node3D).position
				if Vector2(cp3.x - p.x, cp3.z - p.y).length() < 30.0:
					return false
	for ch in get_children():
		if ch is Node3D:
			var cp2: Vector3 = (ch as Node3D).position
			if Vector2(cp2.x - p.x, cp2.z - p.y).length() < 62.0:
				return false
	return true


# Caixa: posição local em relação à base do castelo (y = 0 é o piso do pátio).
func _box(b: Vector3, local: Vector3, size: Vector3, color: Color, kind: String = "stone") -> void:
	_boxes.append({"pos": b + local, "size": size, "color": color, "kind": kind})


func _cyl(b: Vector3, local: Vector3, radius: float, height: float, color: Color) -> void:
	_cyls.append({"pos": b + local, "sc": Vector3(radius, height, radius), "color": color})


func _roof(b: Vector3, local: Vector3, radius: float, height: float, color: Color) -> void:
	_roofs.append({"pos": b + local, "sc": Vector3(radius, height, radius), "color": color})


func _build_castle(b: Vector3, c: Dictionary, min_h: float, rise: float) -> void:
	var stone: Color = c["wall"]
	var stone_d: Color = stone.darkened(0.16)
	var floor_c: Color = c["floor"]
	var floor_d: Color = floor_c.darkened(0.10)
	var roof_c: Color = c["roof"]
	var flag_c: Color = c["flag"]
	var wood_c := Color(0.34, 0.23, 0.14)
	var glow := Color(1.0, 0.82, 0.48)
	var pf := PLATFORM_HALF
	var depth_down: float = (b.y - min_h) + 3.0
	var top_trim := Color(0.62, 0.58, 0.52)

	# Pátio de pedra: topo em y = 0, base enterrada abaixo do ponto mais baixo.
	_box(b, Vector3(0.0, -depth_down * 0.5, 0.0), Vector3(pf * 2.0, depth_down, pf * 2.0), floor_c)
	# Moldura de pedra mais escura na borda do pátio.
	for sx in [-1.0, 1.0]:
		_box(b, Vector3(sx * (pf - 0.35), 0.02, 0.0), Vector3(0.7, 0.32, pf * 2.0), floor_d)
		_box(b, Vector3(0.0, 0.02, sx * (pf - 0.35)), Vector3(pf * 2.0, 0.32, 0.7), floor_d)

	# Muralha externa (a fortaleza em volta do castelo). Topo em y = WALL_H.
	_box(b, Vector3(0.0, WALL_H * 0.5 - 0.25, -OUTER), Vector3(OUTER * 2.0 + WALL_T, WALL_H + 0.5, WALL_T), stone)
	for sx in [-1.0, 1.0]:
		_box(b, Vector3(sx * OUTER, WALL_H * 0.5 - 0.25, 0.0), Vector3(WALL_T, WALL_H + 0.5, OUTER * 2.0 + WALL_T), stone)
		var seg_len: float = OUTER + WALL_T * 0.5 - GATE_TOWER_X
		_box(b, Vector3(sx * (GATE_TOWER_X + seg_len * 0.5), WALL_H * 0.5 - 0.25, OUTER), Vector3(seg_len, WALL_H + 0.5, WALL_T), stone)
	# Ameias: blocos alinhados no topo de cada lado.
	var mstep := 2.4
	var n := int(OUTER * 2.0 / mstep)
	var x0 := -OUTER + mstep * 0.5
	for k in range(n):
		var m := x0 + float(k) * mstep
		_box(b, Vector3(m, WALL_H + 0.5, -OUTER), Vector3(1.1, 1.0, WALL_T + 0.12), stone_d)
		_box(b, Vector3(-OUTER, WALL_H + 0.5, m), Vector3(WALL_T + 0.12, 1.0, 1.1), stone_d)
		_box(b, Vector3(OUTER, WALL_H + 0.5, m), Vector3(WALL_T + 0.12, 1.0, 1.1), stone_d)
		if absf(m) > GATE_TOWER_X + 2.8:
			_box(b, Vector3(m, WALL_H + 0.5, OUTER), Vector3(1.1, 1.0, WALL_T + 0.12), stone_d)

	# Torres redondas nos quatro cantos da fortaleza, com telhado cônico.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var tp := Vector3(OUTER * sx, 0.0, OUTER * sz)
			_cyl(b, tp + Vector3(0.0, 0.35, 0.0), 3.5, 1.5, stone_d)
			_cyl(b, tp + Vector3(0.0, 5.5, 0.0), 3.0, 14.0, stone)
			_cyl(b, tp + Vector3(0.0, 12.75, 0.0), 3.25, 0.5, stone_d)
			_roof(b, tp + Vector3(0.0, 15.2, 0.0), 3.9, 4.4, roof_c)

	# Torres do portão, de cada lado da entrada, com bandeira.
	for sx in [-1.0, 1.0]:
		var gp := Vector3(GATE_TOWER_X * sx, 0.0, OUTER)
		_cyl(b, gp + Vector3(0.0, 0.3, 0.0), 2.8, 1.4, stone_d)
		_cyl(b, gp + Vector3(0.0, 4.75, 0.0), 2.4, 12.0, stone)
		_cyl(b, gp + Vector3(0.0, 10.95, 0.0), 2.6, 0.45, stone_d)
		_roof(b, gp + Vector3(0.0, 13.0, 0.0), 3.1, 3.6, roof_c)
		_box(b, gp + Vector3(0.0, 16.0, 0.0), Vector3(0.10, 2.4, 0.10), wood_c, "wood")
		_box(b, gp + Vector3(0.72 * sx, 16.5, 0.0), Vector3(1.3, 0.7, 0.06), flag_c, "flag")

	# Portão em arco: pilares, lintel e porta de madeira aberta para dentro.
	for sx in [-1.0, 1.0]:
		_box(b, Vector3(2.55 * sx, 2.9, OUTER), Vector3(1.3, 6.3, 1.9), stone_d)
		_box(b, Vector3(2.95 * sx, 2.35, OUTER - 1.15), Vector3(0.22, 4.7, 1.8), wood_c, "wood")
	_box(b, Vector3(0.0, 6.35, OUTER), Vector3(6.4, 1.5, 2.1), stone_d)
	_box(b, Vector3(0.0, 7.27, OUTER), Vector3(2.2, 0.45, 1.2), stone)

	# Torre de menagem (keep) grande ao fundo do pátio.
	var kz := -5.0
	_box(b, Vector3(0.0, 6.75, kz), Vector3(12.0, 13.5, 11.0), stone)
	_box(b, Vector3(0.0, 13.35, kz), Vector3(12.8, 0.6, 11.8), stone_d)
	# Ameias no topo do keep.
	for k in range(-5, 6):
		var kx := float(k) * 1.15
		_box(b, Vector3(kx, 14.1, kz + 5.6), Vector3(0.7, 0.9, 1.3), stone_d)
		_box(b, Vector3(kx, 14.1, kz - 5.6), Vector3(0.7, 0.9, 1.3), stone_d)
	for k in range(-4, 5):
		var kzz := kz + float(k) * 1.2
		_box(b, Vector3(-6.1, 14.1, kzz), Vector3(1.3, 0.9, 0.7), stone_d)
		_box(b, Vector3(6.1, 14.1, kzz), Vector3(1.3, 0.9, 0.7), stone_d)
	# Torre alta no centro do keep, com telhado cônico e bandeira.
	_box(b, Vector3(0.0, 15.3, kz), Vector3(6.4, 4.4, 6.4), stone)
	_box(b, Vector3(0.0, 17.45, kz), Vector3(7.0, 0.5, 7.0), stone_d)
	_roof(b, Vector3(0.0, 20.3, kz), 5.4, 5.2, roof_c)
	_box(b, Vector3(0.0, 23.9, kz), Vector3(0.12, 2.8, 0.12), wood_c, "wood")
	_box(b, Vector3(0.85, 25.1, kz), Vector3(1.6, 0.9, 0.08), flag_c, "flag")
	# Toretes nos cantos do keep.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var ktp := Vector3(5.6 * sx, 0.0, kz + 5.1 * sz)
			_cyl(b, ktp + Vector3(0.0, 8.5, 0.0), 1.4, 18.0, stone)
			_roof(b, ktp + Vector3(0.0, 19.0, 0.0), 1.9, 2.7, roof_c)
	# Janelas acesas na frente e nas laterais do keep e na torre alta.
	for row in [4.6, 8.2, 11.4]:
		for kx2 in [-3.6, 0.0, 3.6]:
			_box(b, Vector3(kx2, row, kz + 5.58), Vector3(0.66, 1.7, 0.16), glow, "glow")
	for row in [6.0, 10.0]:
		for kz2 in [-8.0, kz, -2.0]:
			_box(b, Vector3(-6.08, row, kz2), Vector3(0.16, 1.7, 0.66), glow, "glow")
			_box(b, Vector3(6.08, row, kz2), Vector3(0.16, 1.7, 0.66), glow, "glow")
	for sx in [-1.0, 1.0]:
		_box(b, Vector3(3.28 * sx, 15.6, kz), Vector3(0.16, 1.4, 0.6), glow, "glow")
	_box(b, Vector3(0.0, 15.6, kz + 3.28), Vector3(0.6, 1.4, 0.16), glow, "glow")
	# Estandartes na fachada do keep.
	for sx in [-1.0, 1.0]:
		_box(b, Vector3(4.2 * sx, 8.6, kz + 5.62), Vector3(1.3, 3.0, 0.10), flag_c, "flag")

	# Poço no pátio.
	_box(b, Vector3(0.0, 0.5, 8.0), Vector3(2.4, 1.0, 2.4), stone_d)
	_box(b, Vector3(0.0, 1.02, 8.0), Vector3(1.8, 0.12, 1.8), Color(0.14, 0.36, 0.52))

	# Escada de pedra do chão até o portão (degraus visuais e rampa de colisão).
	var steps := 0
	var tread := 0.0
	if rise > 0.12:
		steps = clampi(int(ceil(rise / 0.28)), 1, 18)
		tread = STAIR_RUN / float(steps)
		for k in range(steps):
			var zc: float = pf + (float(k) + 0.5) * tread
			var top_y: float = -rise * (float(k) + 1.0) / float(steps)
			_box(b, Vector3(0.0, top_y - 1.5, zc), Vector3(4.8, 3.0, tread + 0.06), top_trim)
	else:
		# Sem desnível: um patamar raso na frente do portão.
		_box(b, Vector3(0.0, -0.6, pf + 1.0), Vector3(4.8, 1.2, 2.0), top_trim)

	# ---------- Colisão (piso sólido, muralhas, torres, keep, escada, poço) ----------
	var body := StaticBody3D.new()
	body.position = b
	# Piso do pátio: topo exatamente em y = 0.
	_col(body, Vector3(pf * 2.0, depth_down, pf * 2.0), Vector3(0.0, -depth_down * 0.5, 0.0))
	# Muralha externa.
	_col(body, Vector3(OUTER * 2.0 + WALL_T, WALL_H + 0.5, WALL_T + 0.2), Vector3(0.0, WALL_H * 0.5 - 0.25, -OUTER))
	for sx in [-1.0, 1.0]:
		_col(body, Vector3(WALL_T + 0.2, WALL_H + 0.5, OUTER * 2.0 + WALL_T), Vector3(sx * OUTER, WALL_H * 0.5 - 0.25, 0.0))
		var seg_len2: float = OUTER + WALL_T * 0.5 - GATE_TOWER_X
		_col(body, Vector3(seg_len2, WALL_H + 0.5, WALL_T + 0.2), Vector3(sx * (GATE_TOWER_X + seg_len2 * 0.5), WALL_H * 0.5 - 0.25, OUTER))
		# Torres de canto e do portão.
		for sz in [-1.0, 1.0]:
			_col_cyl(body, 3.0, 14.0, Vector3(OUTER * sx, 5.5, OUTER * sz))
		_col_cyl(body, 2.4, 12.0, Vector3(GATE_TOWER_X * sx, 4.75, OUTER))
		# Pilares do portão (abertura livre entre eles).
		_col(body, Vector3(1.3, 6.3, 2.0), Vector3(2.55 * sx, 2.9, OUTER))
	# Lintel do portão (alta o bastante para passar andando).
	_col(body, Vector3(6.5, 1.5, 2.2), Vector3(0.0, 6.35, OUTER))
	# Keep e torre alta.
	_col(body, Vector3(12.2, 16.0, 11.2), Vector3(0.0, 7.5, kz))
	_col(body, Vector3(6.6, 9.8, 6.6), Vector3(0.0, 17.7, kz))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_col_cyl(body, 1.5, 18.0, Vector3(5.6 * sx, 8.5, kz + 5.1 * sz))
	# Poço.
	_col(body, Vector3(2.6, 1.4, 2.6), Vector3(0.0, 0.7, 8.0))
	if rise > 0.12:
		# Rampa invisível sobre os degraus: o jogador sobe andando.
		var ang := atan2(rise, STAIR_RUN)
		var ramp_len := sqrt(STAIR_RUN * STAIR_RUN + rise * rise) + 0.3
		var shape := CollisionShape3D.new()
		var rb := BoxShape3D.new()
		rb.size = Vector3(4.8, 0.4, ramp_len)
		shape.shape = rb
		var basis := Basis(Vector3.RIGHT, ang)
		var center := Vector3(0.0, -rise * 0.5, pf + STAIR_RUN * 0.5) + basis * Vector3(0.0, -0.2, 0.0)
		shape.transform = Transform3D(basis, center)
		body.add_child(shape)
	else:
		_col(body, Vector3(4.8, 1.2, 2.0), Vector3(0.0, -0.6, pf + 1.0))
	add_child(body)
	# A estrada do reino termina na base da escada, não no meio do pátio.
	body.set_meta("road_end", Vector3(b.x, b.y, b.z + pf + STAIR_RUN + 1.0))

	# Duas luzes quentes junto ao portão, para a noite.
	var day = get_parent().get_node_or_null("DayCycle")
	for sx in [-1.0, 1.0]:
		var light := OmniLight3D.new()
		light.position = b + Vector3(2.9 * sx, 4.2, OUTER - 1.4)
		light.light_color = Color(1.0, 0.74, 0.44)
		light.omni_range = 20.0
		light.omni_attenuation = 1.3
		light.shadow_enabled = false
		light.light_specular = 0.3
		add_child(light)
		if day != null and day.has_method("register_lamp"):
			day.register_lamp(light, 2.4)


func _col(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	shape.position = pos
	body.add_child(shape)


func _col_cyl(body: StaticBody3D, radius: float, height: float, pos: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = radius
	c.height = height
	shape.shape = c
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

	var mat_stone: StandardMaterial3D = pbr.stone_material()
	var mats := {
		"stone": mat_stone,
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
	# Torres e colares redondos.
	if _cyls.size() > 0:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.0
		cyl.bottom_radius = 1.0
		cyl.height = 1.0
		cyl.radial_segments = 12
		cyl.rings = 1
		cyl.material = mat_stone
		var mm3 := MultiMesh.new()
		mm3.transform_format = MultiMesh.TRANSFORM_3D
		mm3.use_colors = true
		mm3.mesh = cyl
		mm3.instance_count = _cyls.size()
		var mmi3 := MultiMeshInstance3D.new()
		mmi3.name = "CastleTowers"
		mmi3.multimesh = mm3
		add_child(mmi3)
		for i in range(_cyls.size()):
			var cy: Dictionary = _cyls[i]
			mm3.set_instance_transform(i, Transform3D(Basis().scaled(cy["sc"]), cy["pos"]))
			mm3.set_instance_color(i, cy["color"])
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
