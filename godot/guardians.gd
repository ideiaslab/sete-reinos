extends Node3D

# Os 7 guardiões, os 7 cristais e os 21 fragmentos do Sete Reinos antigo.
# Cada reino tem o seu guardião (pedra e manto com a cor do reino), o seu
# cristal no pedestal e 3 fragmentos espalhados. O toque recolhe cristais e
# fragmentos; o guardião fala e leva a outros reinos.

signal collected(kind: String, realm: String)

var terrain: Node3D
var rng := RandomNumberGenerator.new()
var _crystals: Array = []
var _fragments: Array = []
var _guardians: Array = []
var _t := 0.0


func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain")
	if terrain == null:
		return
	rng.seed = 515073
	_place_all()
	_build_guardians()
	_build_crystals()
	_build_fragments()


func _house_spots() -> Array:
	var out: Array = []
	var v := get_parent().get_node_or_null("Villages")
	if v != null:
		var houses = v.get("_houses")
		if houses != null:
			for h in houses:
				out.append(Vector2(float(h["x"]), float(h["z"])))
	var lamps = v.get("_lamp_spots") if v != null else null
	if lamps != null:
		for l in lamps:
			out.append(Vector2(float(l["x"]), float(l["z"])))
	return out


# Procura um ponto livre dentro do reino, longe das casas e dos lampiões.
func _find_spot(center: Vector2, poly: PackedVector2Array, ang: float, r0: float, r1: float, avoid: Array, gap: float, taken: Array, taken_gap: float) -> Vector2:
	var best := Vector2.ZERO
	var found := false
	var best_score := -1.0
	for i in range(18):
		var a := ang + (float(i) / 18.0) * TAU
		for j in range(6):
			var r := lerpf(r0, r1, float(j) / 5.0)
			var x := center.x + cos(a) * r
			var z := center.y + sin(a) * r
			if not terrain.point_in_poly(x, z, poly):
				continue
			if terrain.terrain_height(x, z) < 2.0:
				continue
			var p := Vector2(x, z)
			var ok := true
			for q in avoid:
				if p.distance_to(q) < gap:
					ok = false
					break
			if ok:
				for q in taken:
					if p.distance_to(q) < taken_gap:
						ok = false
						break
			if ok:
				return p
		# Sem ponto ideal: guarda o primeiro válido sem taken.
	if not found:
		return center
	return best


func _place_all() -> void:
	var avoid := _house_spots()
	var taken: Array = []
	var idx := 0
	for region in terrain.REGIONS:
		var name: String = region["name"]
		var poly: PackedVector2Array = region["poly"]
		var center: Vector2 = terrain.CENTERS[name]
		var base_ang := float(idx) * TAU / 7.0 + 0.6
		idx += 1
		# Guardião perto do centro, em direção própria do reino.
		var gp := _find_spot(center, poly, base_ang, 34.0, 48.0, avoid, 9.0, taken, 16.0)
		taken.append(gp)
		# Cristal mais afastado, do outro lado.
		var cp := _find_spot(center, poly, base_ang + PI, 40.0, 72.0, avoid, 8.0, taken, 14.0)
		taken.append(cp)
		_guardians.append({"realm": name, "pos": Vector3(gp.x, terrain.terrain_height(gp.x, gp.y), gp.y), "spoken": false, "node": null})
		_crystals.append({"realm": name, "pos": Vector3(cp.x, terrain.terrain_height(cp.x, cp.y), cp.y), "taken": false, "node": null, "gem": null})
		# 3 fragmentos por reino.
		for k in range(3):
			var fa := base_ang + float(k) * 2.1 + 0.7
			var fp := _find_spot(center, poly, fa, 16.0, 78.0, avoid, 6.0, taken, 10.0)
			taken.append(fp)
			_fragments.append({
				"id": "%s_%d" % [name, k],
				"realm": name,
				"pos": Vector3(fp.x, terrain.terrain_height(fp.x, fp.y) + 1.0, fp.y),
				"taken": false,
				"node": null,
				"t": rng.randf_range(0.0, TAU),
			})


func _realm_color(realm: String) -> Color:
	for r in terrain.REGIONS:
		if String(r["name"]) == realm:
			return r["ground"]
	return Color(0.6, 0.6, 0.6)


func _mat(c: Color, rough: float = 0.85, emission: float = 0.0, em_col: Color = Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = em_col if em_col != Color.WHITE else c
		m.emission_energy_multiplier = emission
	return m


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, rot: Vector3 = Vector3.ZERO, sc: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.scale = sc
	parent.add_child(mi)
	return mi


func _build_guardians() -> void:
	var stone := Color(0.74, 0.73, 0.69)
	for g in _guardians:
		var realm: String = g["realm"]
		var col := _realm_color(realm)
		var root := Node3D.new()
		root.name = "Guardian_" + realm
		root.position = g["pos"]
		root.set_meta("realm", realm)
		root.add_to_group("guardian")
		add_child(root)

		# Manto: cone comprido com a cor do reino.
		var robe := CylinderMesh.new()
		robe.top_radius = 0.36
		robe.bottom_radius = 0.78
		robe.height = 2.3
		robe.radial_segments = 10
		robe.rings = 2
		robe.material = _mat(col.darkened(0.18), 0.9)
		_part(root, robe, Vector3(0.0, 1.15, 0.0))

		# Faixa dourada na cintura.
		var sash := CylinderMesh.new()
		sash.top_radius = 0.5
		sash.bottom_radius = 0.54
		sash.height = 0.22
		sash.radial_segments = 10
		sash.rings = 1
		var gold := _mat(Color(0.90, 0.72, 0.32), 0.35, 0.25)
		_part(root, sash, Vector3(0.0, 1.42, 0.0))

		# Ombros e capuz.
		var shoulders := SphereMesh.new()
		shoulders.radius = 0.5
		shoulders.height = 0.8
		shoulders.radial_segments = 10
		shoulders.rings = 4
		shoulders.material = _mat(col.darkened(0.08), 0.85)
		_part(root, shoulders, Vector3(0.0, 2.28, 0.0), Vector3.ZERO, Vector3(1.25, 0.8, 0.95))

		var hood := SphereMesh.new()
		hood.radius = 0.26
		hood.height = 0.54
		hood.radial_segments = 10
		hood.rings = 5
		hood.material = _mat(stone.darkened(0.25), 0.8)
		_part(root, hood, Vector3(0.0, 2.72, 0.06))

		# Rosto de pedra iluminado por dois olhos da cor do cristal.
		var face := BoxMesh.new()
		face.size = Vector3(0.34, 0.36, 0.30)
		face.material = _mat(stone, 0.75)
		_part(root, face, Vector3(0.0, 2.66, 0.16))
		var eye := BoxMesh.new()
		eye.size = Vector3(0.07, 0.05, 0.03)
		eye.material = _mat(col.lightened(0.35), 0.3, 2.2)
		_part(root, eye, Vector3(0.085, 2.68, 0.315))
		_part(root, eye, Vector3(-0.085, 2.68, 0.315))

		# Cajado com cristal no alto.
		var staff := CylinderMesh.new()
		staff.top_radius = 0.05
		staff.bottom_radius = 0.075
		staff.height = 2.9
		staff.radial_segments = 6
		staff.rings = 1
		staff.material = _mat(Color(0.30, 0.22, 0.15), 0.8)
		_part(root, staff, Vector3(0.72, 1.45, 0.12), Vector3(0.0, 0.0, 0.06))

		var gem_mat := _mat(col.lightened(0.28), 0.15, 2.4)
		var gem_top := CylinderMesh.new()
		gem_top.top_radius = 0.02
		gem_top.bottom_radius = 0.20
		gem_top.height = 0.38
		gem_top.radial_segments = 6
		gem_top.rings = 1
		gem_top.material = gem_mat
		_part(root, gem_top, Vector3(0.78, 3.12, 0.08))
		var gem_bot := CylinderMesh.new()
		gem_bot.top_radius = 0.20
		gem_bot.bottom_radius = 0.02
		gem_bot.height = 0.30
		gem_bot.radial_segments = 6
		gem_bot.rings = 1
		gem_bot.material = gem_mat
		_part(root, gem_bot, Vector3(0.78, 2.78, 0.08))

		var label := Label3D.new()
		label.text = "Guardião de %s" % realm
		label.font_size = 50
		label.pixel_size = 0.011
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.modulate = Color(1.0, 0.96, 0.82)
		label.outline_size = 14
		label.position = Vector3(0.0, 3.7, 0.0)
		label.visibility_range_begin = 5.5
		label.visibility_range_begin_margin = 1.0
		label.visibility_range_end = 95.0
		label.visibility_range_end_margin = 6.0
		label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		root.add_child(label)

		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.62
		cap.height = 3.0
		shape.shape = cap
		shape.position = Vector3(0.0, 1.5, 0.0)
		body.add_child(shape)
		root.add_child(body)

		g["node"] = root


func _build_crystals() -> void:
	for c in _crystals:
		var realm: String = c["realm"]
		var col := _realm_color(realm)
		var root := Node3D.new()
		root.name = "Crystal_" + realm
		root.position = c["pos"]
		add_child(root)

		var base := CylinderMesh.new()
		base.top_radius = 0.85
		base.bottom_radius = 1.05
		base.height = 0.55
		base.radial_segments = 10
		base.rings = 1
		base.material = _mat(Color(0.56, 0.55, 0.54), 0.9)
		_part(root, base, Vector3(0.0, 0.27, 0.0))

		var ring := CylinderMesh.new()
		ring.top_radius = 0.62
		ring.bottom_radius = 0.72
		ring.height = 0.22
		ring.radial_segments = 10
		ring.rings = 1
		ring.material = _mat(Color(0.82, 0.72, 0.44), 0.4, 0.15)
		_part(root, ring, Vector3(0.0, 0.62, 0.0))

		var gem := Node3D.new()
		gem.position = Vector3(0.0, 1.85, 0.0)
		root.add_child(gem)
		var gm := _mat(col.lightened(0.30), 0.12, 2.6)
		var up := CylinderMesh.new()
		up.top_radius = 0.03
		up.bottom_radius = 0.48
		up.height = 1.15
		up.radial_segments = 6
		up.rings = 1
		up.material = gm
		_part(gem, up, Vector3(0.0, 0.55, 0.0))
		var down := CylinderMesh.new()
		down.top_radius = 0.48
		down.bottom_radius = 0.03
		down.height = 0.70
		down.radial_segments = 6
		down.rings = 1
		down.material = gm
		_part(gem, down, Vector3(0.0, -0.35, 0.0))

		var label := Label3D.new()
		label.text = "Cristal de %s" % realm
		label.font_size = 44
		label.pixel_size = 0.009
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.modulate = Color(0.90, 0.97, 1.0)
		label.outline_size = 14
		label.position = Vector3(0.0, 3.2, 0.0)
		label.visibility_range_begin = 3.2
		label.visibility_range_begin_margin = 0.8
		label.visibility_range_end = 70.0
		label.visibility_range_end_margin = 6.0
		label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		root.add_child(label)

		c["node"] = root
		c["gem"] = gem


func _build_fragments() -> void:
	var gold := Color(1.0, 0.84, 0.36)
	var mat := _mat(gold, 0.2, 2.2)
	var mesh := PrismMesh.new()
	mesh.size = Vector3(0.55, 0.8, 0.55)
	mesh.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = _fragments.size()
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Fragments"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	for i in range(_fragments.size()):
		_fragments[i]["mm"] = mm
		_fragments[i]["idx"] = i
		_apply_fragment(i)
		# Luz fraca? Não: brilho vem da emissão, sem custo de luz.


func _apply_fragment(i: int) -> void:
	var f: Dictionary = _fragments[i]
	var mm: MultiMesh = f["mm"]
	if bool(f["taken"]):
		mm.set_instance_transform(int(f["idx"]), Transform3D(Basis().scaled(Vector3(0.001, 0.001, 0.001)), Vector3(0.0, -90.0, 0.0)))
		return
	var pos: Vector3 = f["pos"]
	var y: float = pos.y + sin(_t * 2.2 + float(f["t"])) * 0.16
	var b := Basis(Vector3.UP, _t * 1.6 + float(f["t"])) * Basis(Vector3.RIGHT, 0.35)
	mm.set_instance_transform(int(f["idx"]), Transform3D(b, Vector3(pos.x, y, pos.z)))


func _process(delta: float) -> void:
	_t += delta
	for c in _crystals:
		if bool(c["taken"]):
			continue
		var gem: Node3D = c["gem"]
		if gem != null:
			gem.rotation.y = _t * 0.9
			gem.position.y = 1.85 + sin(_t * 1.7 + float(c["pos"].x)) * 0.12
	for i in range(_fragments.size()):
		_apply_fragment(i)


func nearest_guardian(p: Vector3, radius: float) -> Node3D:
	var best: Node3D = null
	var best_d := radius
	for g in _guardians:
		var node: Node3D = g["node"]
		if not is_instance_valid(node):
			continue
		var pos: Vector3 = g["pos"]
		var d := Vector2(pos.x - p.x, pos.z - p.z).length()
		if d < best_d and absf(pos.y - p.y) < 8.0:
			best_d = d
			best = node
	return best


func mark_spoken(realm: String) -> void:
	for g in _guardians:
		if String(g["realm"]) == realm:
			g["spoken"] = true


func is_spoken(realm: String) -> bool:
	for g in _guardians:
		if String(g["realm"]) == realm:
			return bool(g["spoken"])
	return false


func crystal_taken(realm: String) -> bool:
	for c in _crystals:
		if String(c["realm"]) == realm:
			return bool(c["taken"])
	return false


func collect_near(p: Vector3, radius: float) -> Array:
	var got: Array = []
	for c in _crystals:
		if bool(c["taken"]):
			continue
		var pos: Vector3 = c["pos"]
		if Vector2(pos.x - p.x, pos.z - p.z).length() > radius + 1.2:
			continue
		if absf(pos.y - p.y) > 6.0:
			continue
		c["taken"] = true
		if c["node"] != null and is_instance_valid(c["node"]):
			c["node"].visible = false
		collected.emit("cristal", String(c["realm"]))
		got.append({"kind": "cristal", "realm": String(c["realm"])})
	for f in _fragments:
		if bool(f["taken"]):
			continue
		var pos2: Vector3 = f["pos"]
		if Vector2(pos2.x - p.x, pos2.z - p.z).length() > radius:
			continue
		if absf(pos2.y - p.y) > 6.0:
			continue
		f["taken"] = true
		_apply_fragment(int(f["idx"]))
		collected.emit("fragmento", String(f["realm"]))
		got.append({"kind": "fragmento", "realm": String(f["realm"])})
	return got


func count_taken(kind: String) -> int:
	var n := 0
	if kind == "cristal":
		for c in _crystals:
			if bool(c["taken"]):
				n += 1
	else:
		for f in _fragments:
			if bool(f["taken"]):
				n += 1
	return n


func teleport_point(realm: String) -> Vector3:
	for g in _guardians:
		if String(g["realm"]) == realm:
			var pos: Vector3 = g["pos"]
			var center: Vector2 = terrain.CENTERS[realm]
			var dir := Vector2(center.x - pos.x, center.y - pos.z).normalized()
			var tx := pos.x + dir.x * 4.5
			var tz := pos.z + dir.y * 4.5
			return Vector3(tx, terrain.height_fast(tx, tz) + 1.0, tz)
	return Vector3.ZERO


func get_state() -> Dictionary:
	var crystals: Array = []
	var frags: Array = []
	var spoken: Array = []
	for c in _crystals:
		if bool(c["taken"]):
			crystals.append(String(c["realm"]))
	for f in _fragments:
		if bool(f["taken"]):
			frags.append(String(f["id"]))
	for g in _guardians:
		if bool(g["spoken"]):
			spoken.append(String(g["realm"]))
	return {"crystals": crystals, "fragments": frags, "spoken": spoken}


func set_state(st: Dictionary) -> void:
	var crystals: Array = st.get("crystals", [])
	for c in _crystals:
		if crystals.has(String(c["realm"])) and not bool(c["taken"]):
			c["taken"] = true
			if c["node"] != null and is_instance_valid(c["node"]):
				c["node"].visible = false
	var frags: Array = st.get("fragments", [])
	for f in _fragments:
		if frags.has(String(f["id"])) and not bool(f["taken"]):
			f["taken"] = true
			_apply_fragment(int(f["idx"]))
	var spoken: Array = st.get("spoken", [])
	for g in _guardians:
		if spoken.has(String(g["realm"])):
			g["spoken"] = true


# O jogador não atravessa os guardiões.
func resolve_guardians(p: Vector3, radius: float) -> Vector3:
	var out := p
	for g in _guardians:
		var pos: Vector3 = g["pos"]
		if absf(pos.y - p.y) > 5.0:
			continue
		var dx := p.x - pos.x
		var dz := p.z - pos.z
		var rr := 0.62 + radius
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


func markers() -> Array:
	var out: Array = []
	for g in _guardians:
		out.append({"pos": g["pos"], "color": Color(1.0, 0.82, 0.35), "size": 3.2})
	for c in _crystals:
		if not bool(c["taken"]):
			out.append({"pos": c["pos"], "color": Color(0.45, 0.9, 1.0), "size": 3.6, "kind": "cristal"})
	for f in _fragments:
		if not bool(f["taken"]):
			out.append({"pos": f["pos"], "color": Color(1.0, 0.92, 0.5), "size": 2.0})
	return out
