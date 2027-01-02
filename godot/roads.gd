extends Node3D

# Estradas de terra: ligam o centro de cada reino ao castelo, ao marco e ao
# porto. Também abre uma pracinha de terra batida no centro da vila.
# Tudo em uma malha só (uma chamada de desenho) e seguindo o relevo.

var terrain: Node3D
var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _indices := PackedInt32Array()
var _path_count := 0


func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain")
	if terrain == null:
		return
	var scenery := get_parent().get_node_or_null("Scenery")
	var targets: Array = []
	for holder in ["Castles", "Landmarks", "Port"]:
		var node := get_parent().get_node_or_null(holder)
		if node == null:
			continue
		for ch in node.get_children():
			if holder == "Castles":
				# A estrada termina na escada do castelo, não no centro do pátio.
				if ch.has_meta("road_end"):
					targets.append(ch.get_meta("road_end"))
				continue
			if ch is Node3D:
				var tp0: Vector3 = (ch as Node3D).position
				targets.append(tp0)
				# Marco do reino: tira as árvores e o mato em volta para não cobrir a obra.
				if holder == "Landmarks" and scenery != null:
					if scenery.has_method("clear_trees_near"):
						scenery.call("clear_trees_near", tp0, 12.0)
					if scenery.has_method("add_path_blob"):
						scenery.call("add_path_blob", tp0.x, tp0.z, 5.5)
	var dirt := Color(0.66, 0.56, 0.40)
	var plaza_col := Color(0.70, 0.62, 0.46)
	for region in terrain.REGIONS:
		var name: String = region["name"]
		var center: Vector2 = terrain.CENTERS[name]
		var cpos := Vector3(center.x, 0.0, center.y)
		_plaza(cpos, 9.0, plaza_col)
		# Praça limpa: sem árvores em cima do poço, das tendas, da placa e do marco,
		# e sem mato nascendo na terra batida.
		if scenery != null:
			if scenery.has_method("add_path_blob"):
				scenery.call("add_path_blob", center.x, center.y, 10.6)
			if scenery.has_method("clear_trees_near"):
				scenery.call("clear_trees_near", cpos, 28.5)
		var linked := 0
		for t in targets:
			var tp: Vector3 = t
			if absf(Vector2(tp.x - cpos.x, tp.z - cpos.z).length()) > 150.0:
				continue
			if not terrain.point_in_poly(tp.x, tp.z, terrain.CONTINENT):
				continue
			_road(Vector2(cpos.x, cpos.z), Vector2(tp.x, tp.z), 3.6, dirt, scenery)
			linked += 1
		if linked == 0:
			# Sem alvo perto: uma trilha curta para fora da vila.
			var a := float((name.length() * 37) % 360) * PI / 180.0
			var end := Vector2(cpos.x + cos(a) * 60.0, cpos.z + sin(a) * 60.0)
			_road(Vector2(cpos.x, cpos.z), end, 3.4, dirt, scenery)
	_build_mesh()

	if terrain.has_method("region_at"):
		_path_count = _indices.size() / 6


func _road(a: Vector2, b: Vector2, width: float, color: Color, scenery: Node) -> void:
	var delta := b - a
	var length := delta.length()
	if length < 6.0:
		return
	var dir := delta / length
	var perp := Vector2(-dir.y, dir.x)
	var steps := int(maxf(6.0, length / 4.0))
	var seed_v := float(int(a.x * 0.13 + a.y * 0.29))
	var start := _verts.size()
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		# Curva suave no meio do caminho, como trilha de terra.
		var wig := sin(t * PI * 2.0 + seed_v) * minf(4.0, length * 0.06)
		var p := a + delta * t + perp * wig
		var hw := width * 0.5 * (0.9 + 0.12 * sin(t * 9.0 + seed_v))
		for side in [-1.0, 1.0]:
			var q: Vector2 = p + perp * hw * float(side)
			var y: float = terrain.height_fast(q.x, q.y) + 0.07
			_verts.append(Vector3(q.x, y, q.y))
			_normals.append(Vector3.UP)
			var shade := 0.9 + 0.1 * sin(t * 17.0 + seed_v + side)
			_colors.append(Color(color.r * shade, color.g * shade, color.b * shade))
			_uvs.append(Vector2(0.5 + side * 0.5, t * length / 4.0))
		if i < steps:
			var k := start + i * 2
			_indices.append(k)
			_indices.append(k + 2)
			_indices.append(k + 1)
			_indices.append(k + 1)
			_indices.append(k + 2)
			_indices.append(k + 3)
		if scenery != null and i % 2 == 0:
			if scenery.has_method("add_path_blob"):
				scenery.call("add_path_blob", p.x, p.y, hw + 0.5)
			if scenery.has_method("clear_path_trees"):
				scenery.call("clear_path_trees", Vector3(p.x, 0.0, p.y), hw + 0.3)


func _plaza(center: Vector3, radius: float, color: Color) -> void:
	var rings := [0.0, radius * 0.5, radius]
	var seg := 24
	var start := _verts.size()
	for ri in range(rings.size()):
		var r: float = rings[ri]
		for s in range(seg):
			var a := float(s) / float(seg) * TAU
			var x := center.x + cos(a) * r
			var z := center.z + sin(a) * r
			var y: float = terrain.height_fast(x, z) + 0.09
			_verts.append(Vector3(x, y, z))
			_normals.append(Vector3.UP)
			var shade := 0.94 + 0.06 * sin(a * 5.0 + r)
			_colors.append(Color(color.r * shade, color.g * shade, color.b * shade))
			_uvs.append(Vector2(x / 8.0, z / 8.0))
	for ri in range(rings.size() - 1):
		for s in range(seg):
			var s2 := (s + 1) % seg
			var a0 := start + ri * seg + s
			var a1 := start + ri * seg + s2
			var b0 := start + (ri + 1) * seg + s
			var b1 := start + (ri + 1) * seg + s2
			_indices.append(a0)
			_indices.append(b0)
			_indices.append(a1)
			_indices.append(a1)
			_indices.append(b0)
			_indices.append(b1)


func _build_mesh() -> void:
	if _verts.size() == 0:
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var pbr = load("res://pbr.gd")
	mesh.surface_set_material(0, pbr.dirt_material())
	var mi := MeshInstance3D.new()
	mi.name = "RoadMesh"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
