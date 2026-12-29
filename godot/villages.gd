extends Node3D

# Vilas: casas com telhado, parede e porta em cada reino.
# Cada reino tem a sua paleta, como no jogo Web.

const HOUSES_PER_REALM := 6

const STYLES := {
	"Guilherme": {"wall": Color(0.72, 0.75, 0.81), "roof": Color(0.27, 0.29, 0.33), "door": Color(0.22, 0.16, 0.12)},
	"Lincoln": {"wall": Color(0.82, 0.72, 0.55), "roof": Color(0.55, 0.33, 0.22), "door": Color(0.25, 0.17, 0.11)},
	"Taracha": {"wall": Color(0.66, 0.60, 0.42), "roof": Color(0.62, 0.52, 0.28), "door": Color(0.24, 0.18, 0.10)},
	"Tadeu": {"wall": Color(0.80, 0.75, 0.62), "roof": Color(0.44, 0.36, 0.28), "door": Color(0.25, 0.18, 0.12)},
	"Matheus": {"wall": Color(0.74, 0.69, 0.82), "roof": Color(0.35, 0.28, 0.45), "door": Color(0.20, 0.15, 0.20)},
	"Isaac": {"wall": Color(0.85, 0.79, 0.63), "roof": Color(0.58, 0.48, 0.30), "door": Color(0.26, 0.19, 0.12)},
	"Silas": {"wall": Color(0.60, 0.72, 0.75), "roof": Color(0.24, 0.32, 0.40), "door": Color(0.18, 0.20, 0.22)},
}

var terrain: Node3D
var rng := RandomNumberGenerator.new()
var _walls: MultiMesh
var _roofs: MultiMesh
var _doors: MultiMesh
var _houses: Array = []


func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain")
	if terrain == null:
		return
	rng.seed = 20260701
	_place_houses()
	_build_meshes()


func _place_houses() -> void:
	for region in terrain.REGIONS:
		var name: String = region["name"]
		var center: Vector2 = terrain.CENTERS[name]
		var style: Dictionary = STYLES.get(name, STYLES["Tadeu"])
		var used: Array = []
		for i in range(HOUSES_PER_REALM):
			var placed := false
			for attempt in range(24):
				var a := (float(i) / float(HOUSES_PER_REALM)) * TAU + rng.randf_range(-0.32, 0.32)
				var r := rng.randf_range(26.0, 58.0)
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
				used.append(Vector2(x, z))
				var w := rng.randf_range(6.0, 8.6)
				var d := rng.randf_range(4.6, 6.4)
				var h := rng.randf_range(3.2, 4.4)
				_houses.append({
					"x": x,
					"y": y,
					"z": z,
					"w": w,
					"d": d,
					"h": h,
					"ry": rng.randf_range(0.0, TAU),
					"wall": style["wall"],
					"roof": style["roof"],
					"door": style["door"],
				})
				placed = true
				break
			if not placed:
				continue


func _build_meshes() -> void:
	var count := _houses.size()
	if count == 0:
		return
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 1.0, 1.0)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.vertex_color_use_as_albedo = true
	wall_mat.vertex_color_is_srgb = false
	wall_mat.roughness = 0.9
	box.material = wall_mat

	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(1.0, 1.0, 1.0)
	var roof_mat := StandardMaterial3D.new()
	roof_mat.vertex_color_use_as_albedo = true
	roof_mat.vertex_color_is_srgb = false
	roof_mat.roughness = 0.85
	roof_mesh.material = roof_mat

	_walls = _new_multi(box, count)
	_roofs = _new_multi(roof_mesh, count)
	_doors = _new_multi(box, count)

	for i in range(count):
		var h: Dictionary = _houses[i]
		var rot := Basis(Vector3.UP, h["ry"])
		var pos := Vector3(h["x"], h["y"], h["z"])
		var w: float = h["w"]
		var d: float = h["d"]
		var hh: float = h["h"]

		_walls.set_instance_transform(i, Transform3D(rot.scaled(Vector3(w, hh, d)), pos + Vector3(0.0, hh * 0.5, 0.0)))
		_walls.set_instance_color(i, h["wall"])
		_roofs.set_instance_transform(i, Transform3D(rot.scaled(Vector3(w * 1.14, hh * 0.55, d * 1.16)), pos + Vector3(0.0, hh + hh * 0.27, 0.0)))
		_roofs.set_instance_color(i, h["roof"])
		var door_local := Vector3(0.0, hh * 0.24, d * 0.5 + 0.06)
		_doors.set_instance_transform(i, Transform3D(rot.scaled(Vector3(1.3, hh * 0.48, 0.16)), pos + rot * door_local))
		_doors.set_instance_color(i, h["door"])

		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = Vector3(w, hh + hh * 0.5, d)
		shape.shape = box_shape
		shape.position = pos + Vector3(0.0, (hh + hh * 0.5) * 0.5, 0.0)
		body.add_child(shape)
		add_child(body)


func _new_multi(mesh: Mesh, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)
	return mm
