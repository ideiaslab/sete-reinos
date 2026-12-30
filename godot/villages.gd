extends Node3D

# Vilas: casas com telhado, parede e porta em cada reino, mais lampiões.
# Cada reino tem a sua paleta, como no jogo Web. Os lampiões têm luz de verdade
# (OmniLight3D), sem halo e sem disco fingindo luz.

const HOUSES_PER_REALM := 6
const LAMPS_PER_REALM := 4

const STYLES := {
	"Guilherme": {"wall": Color(0.88, 0.82, 0.68), "roof": Color(0.48, 0.20, 0.16), "door": Color(0.30, 0.20, 0.12)},
	"Lincoln": {"wall": Color(0.92, 0.84, 0.66), "roof": Color(0.58, 0.24, 0.18), "door": Color(0.30, 0.20, 0.12)},
	"Taracha": {"wall": Color(0.90, 0.80, 0.60), "roof": Color(0.66, 0.36, 0.20), "door": Color(0.28, 0.20, 0.10)},
	"Tadeu": {"wall": Color(0.90, 0.85, 0.72), "roof": Color(0.44, 0.26, 0.18), "door": Color(0.30, 0.20, 0.12)},
	"Matheus": {"wall": Color(0.84, 0.80, 0.90), "roof": Color(0.32, 0.22, 0.46), "door": Color(0.24, 0.18, 0.22)},
	"Isaac": {"wall": Color(0.90, 0.88, 0.82), "roof": Color(0.20, 0.32, 0.52), "door": Color(0.28, 0.20, 0.14)},
	"Silas": {"wall": Color(0.86, 0.86, 0.82), "roof": Color(0.18, 0.34, 0.42), "door": Color(0.22, 0.18, 0.16)},
}

var terrain: Node3D
var rng := RandomNumberGenerator.new()
var _walls: MultiMesh
var _roofs: MultiMesh
var _doors: MultiMesh
var _bases: MultiMesh
var _beams: MultiMesh
var _windows: MultiMesh
var _chimneys: MultiMesh
var _lamps: MultiMesh
var _lamps_glow: MultiMesh
var _houses: Array = []
var _lamp_spots: Array = []


func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain")
	if terrain == null:
		return
	rng.seed = 20260701
	_place_houses()
	_place_lamps()
	_build_meshes()


func _tree_near(x: float, z: float, gap: float) -> bool:
	var sc := get_parent().get_node_or_null("Scenery")
	if sc == null:
		return false
	var trees = sc.get("_trees")
	if trees == null:
		return false
	for t in trees:
		var pos: Vector3 = t["pos"]
		if Vector2(pos.x - x, pos.z - z).length() < gap:
			return true
	return false


# Quanto o terreno varia nos cantos da casa: quanto menor, mais plana é a obra.
func _slope_at(x: float, z: float, w: float, d: float) -> float:
	var h0: float = terrain.terrain_height(x, z)
	var worst := 0.0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var hh: float = terrain.terrain_height(x + sx * w * 0.5, z + sz * d * 0.5)
			worst = maxf(worst, absf(hh - h0))
	return worst


# Escolhe o ponto mais plano possível para cada casa e evita árvores.
func _place_houses() -> void:
	for region in terrain.REGIONS:
		var name: String = region["name"]
		var center: Vector2 = terrain.CENTERS[name]
		var style: Dictionary = STYLES.get(name, STYLES["Tadeu"])
		var used: Array = []
		for i in range(HOUSES_PER_REALM):
			var best := {}
			var best_slope := 9999.0
			for attempt in range(36):
				var a := (float(i) / float(HOUSES_PER_REALM)) * TAU + rng.randf_range(-0.32, 0.32)
				var r := rng.randf_range(30.0, 64.0)
				var x := center.x + cos(a) * r
				var z := center.y + sin(a) * r
				var y: float = terrain.terrain_height(x, z)
				if y < 1.6:
					continue
				if not terrain.point_in_poly(x, z, region["poly"]):
					continue
				var clash := false
				for p in used:
					if Vector2(x - p.x, z - p.y).length() < 14.0:
						clash = true
						break
				if clash:
					continue
				if _tree_near(x, z, 5.5):
					continue
				var w := rng.randf_range(6.0, 8.2)
				var d := rng.randf_range(4.6, 6.0)
				var h := rng.randf_range(3.2, 4.2)
				var slope := _slope_at(x, z, w + 0.7, d + 0.7)
				if slope < best_slope:
					best_slope = slope
					best = {
						"x": x, "y": y, "z": z, "w": w, "d": d, "h": h,
						"ry": rng.randf_range(0.0, TAU),
						"wall": style["wall"], "roof": style["roof"], "door": style["door"],
					}
				if slope < 0.9:
					break
			if best.is_empty():
				continue
			used.append(Vector2(float(best["x"]), float(best["z"])))
			_houses.append(best)


func _place_lamps() -> void:
	for region in terrain.REGIONS:
		var name: String = region["name"]
		var center: Vector2 = terrain.CENTERS[name]
		var placed: Array = []
		for i in range(LAMPS_PER_REALM):
			for attempt in range(20):
				var a := (float(i) / float(LAMPS_PER_REALM)) * TAU + rng.randf_range(-0.4, 0.4)
				var r := rng.randf_range(16.0, 38.0)
				var x := center.x + cos(a) * r
				var z := center.y + sin(a) * r
				if not terrain.point_in_poly(x, z, region["poly"]):
					continue
				var y: float = terrain.terrain_height(x, z)
				if y < 1.6:
					continue
				var clash := false
				for p in placed:
					if Vector2(x - p.x, z - p.y).length() < 12.0:
						clash = true
						break
				for h in _houses:
					if Vector2(x - h["x"], z - h["z"]).length() < 6.5:
						clash = true
						break
				if clash:
					continue
				placed.append(Vector2(x, z))
				_lamp_spots.append({"x": x, "y": y, "z": z, "ry": rng.randf_range(0.0, TAU)})
				break


func _build_meshes() -> void:
	var pbr = load("res://pbr.gd")
	var count := _houses.size()
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 1.0, 1.0)
	box.material = pbr.plaster_material()
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(1.0, 1.0, 1.0)
	roof_mesh.material = pbr.roof_material()
	var door_mat := StandardMaterial3D.new()
	door_mat.vertex_color_use_as_albedo = true
	door_mat.vertex_color_is_srgb = true
	door_mat.roughness = 0.8
	var door_mesh := BoxMesh.new()
	door_mesh.size = Vector3(1.0, 1.0, 1.0)
	door_mesh.material = door_mat
	# Madeira das vigas (enxaimel), pedra da chaminé e janela que brilha à noite.
	var wood_mesh := BoxMesh.new()
	wood_mesh.size = Vector3(1.0, 1.0, 1.0)
	wood_mesh.material = pbr.planks_material()
	var stone_mesh := BoxMesh.new()
	stone_mesh.size = Vector3(1.0, 1.0, 1.0)
	stone_mesh.material = pbr.stone_material()
	var win_mat := StandardMaterial3D.new()
	win_mat.vertex_color_use_as_albedo = true
	win_mat.vertex_color_is_srgb = true
	win_mat.roughness = 0.35
	win_mat.emission_enabled = true
	win_mat.emission = Color(1.0, 0.78, 0.42)
	win_mat.emission_energy_multiplier = 0.9
	var win_mesh := BoxMesh.new()
	win_mesh.size = Vector3(1.0, 1.0, 1.0)
	win_mesh.material = win_mat

	if count > 0:
		_walls = _new_multi(box, count, true)
		_roofs = _new_multi(roof_mesh, count, true)
		_doors = _new_multi(door_mesh, count * 2, true)
		_bases = _new_multi(stone_mesh, count, true)
		_beams = _new_multi(wood_mesh, count * 16, true)
		_windows = _new_multi(win_mesh, count * 4, true)
		_chimneys = _new_multi(stone_mesh, count, true)

	var beam_col := Color(0.27, 0.17, 0.11)
	for i in range(count):
		var h: Dictionary = _houses[i]
		var rot := Basis(Vector3.UP, h["ry"])
		var pos := Vector3(h["x"], h["y"], h["z"])
		var w: float = h["w"]
		var d: float = h["d"]
		var hh: float = h["h"]

		_walls.set_instance_transform(i, Transform3D(rot.scaled(Vector3(w, hh, d)), pos + Vector3(0.0, hh * 0.5, 0.0)))
		_walls.set_instance_color(i, h["wall"])
		_roofs.set_instance_transform(i, Transform3D(rot.scaled(Vector3(w * 1.16, hh * 0.55, d * 1.18)), pos + Vector3(0.0, hh + hh * 0.27, 0.0)))
		_roofs.set_instance_color(i, h["roof"])
		# Fundação de pedra: cobre a encosta e a casa não afunda nem flutua.
		_bases.set_instance_transform(i, Transform3D(rot.scaled(Vector3(w + 0.7, 3.0, d + 0.7)), pos + Vector3(0.0, -1.42, 0.0)))
		_bases.set_instance_color(i, Color(0.60, 0.56, 0.50))
		# Vigas de madeira: cantos, faixas e escoras diagonais (enxaimel).
		var bi := i * 16
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_put(_beams, bi, rot, pos, Vector3(sx * w * 0.5, hh * 0.5, sz * d * 0.5), Vector3(0.18, hh, 0.18), beam_col)
				bi += 1
		for sy in [hh - 0.09, hh * 0.40]:
			for sz in [-1.0, 1.0]:
				_put(_beams, bi, rot, pos, Vector3(0.0, sy, sz * (d * 0.5 + 0.02)), Vector3(w + 0.12, 0.15, 0.10), beam_col)
				bi += 1
			for sx in [-1.0, 1.0]:
				_put(_beams, bi, rot, pos, Vector3(sx * (w * 0.5 + 0.02), sy, 0.0), Vector3(0.10, 0.15, d + 0.12), beam_col)
				bi += 1
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_put(_beams, bi, rot, pos, Vector3(sx * w * 0.27, hh * 0.68, sz * (d * 0.5 + 0.035)), Vector3(0.12, hh * 0.50, 0.09), beam_col, sx * 0.52)
				bi += 1
		# Janelas nas quatro faces.
		var wi := i * 4
		for sz in [-1.0, 1.0]:
			_put(_windows, wi, rot, pos, Vector3(0.0, hh * 0.68, sz * (d * 0.5 + 0.07)), Vector3(0.62, 0.76, 0.08), Color(1.0, 0.86, 0.55))
			wi += 1
		for sx in [-1.0, 1.0]:
			_put(_windows, wi, rot, pos, Vector3(sx * (w * 0.5 + 0.07), hh * 0.60, 0.0), Vector3(0.08, 0.76, 0.62), Color(1.0, 0.86, 0.55))
			wi += 1
		# Chaminé.
		_put(_chimneys, i, rot, pos, Vector3(w * 0.27, hh + hh * 0.40, -d * 0.17), Vector3(0.50, 1.35, 0.50), Color(0.56, 0.52, 0.48))
		# Porta nas duas faces maiores (frente e fundos).
		var door_size := Vector3(1.25, hh * 0.48, 0.16)
		for side in [1.0, -1.0]:
			var door_local := Vector3(0.0, hh * 0.24, (d * 0.5 + 0.06) * side)
			var di := i * 2 + (0 if side > 0.0 else 1)
			_doors.set_instance_transform(di, Transform3D(rot.scaled(door_size), pos + rot * door_local))
			_doors.set_instance_color(di, h["door"])

		# Colisão da casa inteira (parede + telhado): não dá para atravessar.
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = Vector3(w, hh + hh * 0.5, d)
		shape.shape = box_shape
		shape.position = pos + Vector3(0.0, (hh + hh * 0.5) * 0.5, 0.0)
		shape.rotation = Vector3(0.0, h["ry"], 0.0)
		body.add_child(shape)
		add_child(body)

	# Lampiões: poste, lanterna e luz real.
	var post := CylinderMesh.new()
	post.top_radius = 0.08
	post.bottom_radius = 0.14
	post.height = 3.4
	post.radial_segments = 6
	post.rings = 1
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.16, 0.15, 0.15)
	post_mat.roughness = 0.55
	post_mat.metallic = 0.5
	post.material = post_mat

	var lantern := SphereMesh.new()
	lantern.radius = 0.17
	lantern.height = 0.40
	lantern.radial_segments = 8
	lantern.rings = 4
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = Color(1.0, 0.84, 0.56)
	glow_mat.emission_enabled = true
	glow_mat.emission = Color(1.0, 0.70, 0.36)
	glow_mat.emission_energy_multiplier = 2.1
	glow_mat.roughness = 0.35
	lantern.material = glow_mat

	var lc := _lamp_spots.size()
	var day = get_parent().get_node_or_null("DayCycle")
	if lc > 0:
		_lamps = _new_multi(post, lc, false)
		_lamps_glow = _new_multi(lantern, lc, false)
	for i in range(lc):
		var l: Dictionary = _lamp_spots[i]
		var lp := Vector3(l["x"], l["y"], l["z"])
		_lamps.set_instance_transform(i, Transform3D(Basis(), lp + Vector3(0.0, 1.7, 0.0)))
		_lamps_glow.set_instance_transform(i, Transform3D(Basis(), lp + Vector3(0.0, 3.62, 0.0)))

		var light := OmniLight3D.new()
		light.position = lp + Vector3(0.0, 3.5, 0.0)
		light.light_color = Color(1.0, 0.74, 0.44)
		light.omni_range = 20.0
		light.omni_attenuation = 1.2
		light.shadow_enabled = false
		light.light_specular = 0.4
		add_child(light)
		if day != null and day.has_method("register_lamp"):
			day.register_lamp(light, 3.6)

		var post_body := StaticBody3D.new()
		var post_shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.22
		cyl.height = 3.4
		post_shape.shape = cyl
		post_body.position = lp + Vector3(0.0, 1.7, 0.0)
		post_body.add_child(post_shape)
		add_child(post_body)


# Põe uma caixa no MultiMesh com posição local, tamanho e inclinação em Z.
func _put(mm: MultiMesh, idx: int, rot: Basis, base: Vector3, local: Vector3, size: Vector3, color: Color, tilt_z: float = 0.0) -> void:
	var b := rot * Basis(Vector3.BACK, tilt_z)
	mm.set_instance_transform(idx, Transform3D(b.scaled(size), base + rot * local))
	mm.set_instance_color(idx, color)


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
