extends Node3D

# Mapa inteiro do Sete Reinos: mesmo relevo, mesmo contorno e mesmas cores do jogo Web.
# Tudo em GDScript puro, sem Web, sem Three.js e sem biblioteca nativa.

const SCALE := 54.0
const WORLD_GROW := SCALE / 36.0
const STEP := 10.0
const HFX := 2.4 / SCALE
const HFZ := 2.4 / SCALE
const MAT_PIVOT_Z := 9.0 * SCALE

const BASE_CONTINENT := [
	Vector2(-28, -7), Vector2(-23, -11.5), Vector2(-14, -14), Vector2(-4, -15),
	Vector2(5, -14.6), Vector2(13, -13), Vector2(20, -10.5), Vector2(26, -6.5),
	Vector2(29, -1), Vector2(28.5, 5), Vector2(26, 10), Vector2(20, 13),
	Vector2(11, 14.8), Vector2(2, 15.5), Vector2(-7, 15), Vector2(-15, 13.5),
	Vector2(-21, 11), Vector2(-25, 7), Vector2(-28, 7.5), Vector2(-31, 6.5),
	Vector2(-31.5, 4.5), Vector2(-30, 3), Vector2(-28, 2), Vector2(-29, -3),
]

const BASE_REGIONS := [
	{
		"name": "Guilherme",
		"ground": Color(0.330, 0.500, 0.240),
		"poly": [
			Vector2(-28.5, -1.5), Vector2(-22, -4.6), Vector2(-16, -5.6),
			Vector2(-9, -5.2), Vector2(-2.8, -5.5), Vector2(-2, -9.5),
			Vector2(-1.5, -14.8), Vector2(-4, -15), Vector2(-14, -14),
			Vector2(-23, -11.5), Vector2(-28, -7), Vector2(-29, -3),
		],
	},
	{
		"name": "Lincoln",
		"ground": Color(0.690, 0.560, 0.330),
		"poly": [
			Vector2(-1.5, -14.8), Vector2(5, -14.6), Vector2(13, -13),
			Vector2(20, -10.5), Vector2(26, -6.5), Vector2(29, -1),
			Vector2(24, -1), Vector2(18, -3.8), Vector2(7, -3.8),
			Vector2(-4, -3.5), Vector2(-2.8, -5.5), Vector2(-2, -9.5),
		],
	},
	{
		"name": "Taracha",
		"ground": Color(0.260, 0.500, 0.270),
		"poly": [
			Vector2(18, -3.8), Vector2(24, -1), Vector2(29, -1), Vector2(28.5, 5),
			Vector2(26, 10), Vector2(18, 10.2), Vector2(11, 9.3), Vector2(11, 9),
			Vector2(9, 7.5), Vector2(8, 3), Vector2(8.5, -1),
		],
	},
	{
		"name": "Tadeu",
		"ground": Color(0.470, 0.560, 0.290),
		"poly": [
			Vector2(-4, -3.5), Vector2(-5, 0.5), Vector2(-4.5, 4.5),
			Vector2(-4.5, 7.5), Vector2(-1, 9.3), Vector2(5, 9.8), Vector2(11, 9.3),
			Vector2(11, 9), Vector2(9, 7.5), Vector2(8, 3), Vector2(8.5, -1),
			Vector2(18, -3.8), Vector2(7, -3.8),
		],
	},
	{
		"name": "Matheus",
		"ground": Color(0.300, 0.460, 0.320),
		"poly": [
			Vector2(-19, 7), Vector2(-16, 8.5), Vector2(-12, 9.8), Vector2(-1, 9.3),
			Vector2(5, 9.8), Vector2(11, 9.3), Vector2(18, 10.2), Vector2(26, 10),
			Vector2(20, 13), Vector2(11, 14.8), Vector2(2, 15.5), Vector2(-7, 15),
			Vector2(-15, 13.5), Vector2(-21, 11), Vector2(-22, 10),
		],
	},
	{
		"name": "Isaac",
		"ground": Color(0.620, 0.690, 0.680),
		"poly": [
			Vector2(-4, -3.5), Vector2(-2.8, -5.5), Vector2(-9, -5.2),
			Vector2(-16, -5.6), Vector2(-19, -4.4), Vector2(-17.5, -2),
			Vector2(-17, 2), Vector2(-19, 7), Vector2(-16, 8.5), Vector2(-12, 9.8),
			Vector2(-1, 9.3), Vector2(-4.5, 7.5), Vector2(-4.5, 4.5), Vector2(-5, 0.5),
		],
	},
	{
		"name": "Silas",
		"ground": Color(0.290, 0.500, 0.380),
		"poly": [
			Vector2(-28.5, -1.5), Vector2(-22, -4.6), Vector2(-19, -4.4),
			Vector2(-17.5, -2), Vector2(-17, 2), Vector2(-19, 7), Vector2(-22, 10),
			Vector2(-25, 7), Vector2(-28, 7.5), Vector2(-31, 6.5), Vector2(-31.5, 4.5),
			Vector2(-30, 3), Vector2(-28, 2),
		],
	},
]

var CONTINENT: PackedVector2Array = PackedVector2Array()
var REGIONS: Array = []
var PEAKS: Array = []
var PLAINS: Array = []
var CENTERS := {}

# Dados achatados para o cálculo ficar rápido (menos chamadas de função).
var _pk_x := PackedFloat32Array()
var _pk_z := PackedFloat32Array()
var _pk_r := PackedFloat32Array()
var _pk_h := PackedFloat32Array()
var _ed_ax := PackedFloat32Array()
var _ed_az := PackedFloat32Array()
var _ed_dx := PackedFloat32Array()
var _ed_dz := PackedFloat32Array()
var _ed_inv := PackedFloat32Array()
var _nx := 0
var _nz := 0
var _min_x := 0.0
var _min_z := 0.0
var _heights := PackedFloat32Array()
var _edges := PackedFloat32Array()


func _ready() -> void:
	_build_map()
	_build_ground()
	_build_ocean()


func spawn_point() -> Vector3:
	var c: Vector2 = CENTERS["Guilherme"]
	var y := terrain_height(c.x, c.y)
	return Vector3(c.x, y + 4.0, c.y)


# ---------- Mapa: escala, contorno e centros dos reinos ----------
func _build_map() -> void:
	CONTINENT = _extend_south(_scale_poly(BASE_CONTINENT))
	REGIONS.clear()
	for r in BASE_REGIONS:
		var poly: PackedVector2Array = _extend_south(_scale_poly(r["poly"]))
		REGIONS.append({"name": r["name"], "ground": r["ground"], "poly": poly})
		CENTERS[r["name"]] = _centroid(poly)

	var gui: Vector2 = CENTERS["Guilherme"]
	var lin: Vector2 = CENTERS["Lincoln"]
	var isa: Vector2 = CENTERS["Isaac"]
	var tad: Vector2 = CENTERS["Tadeu"]
	var mat_c: Vector2 = CENTERS["Matheus"]
	var sil: Vector2 = CENTERS["Silas"]
	var tar: Vector2 = CENTERS["Taracha"]

	PEAKS = [
		{"x": gui.x, "z": gui.y, "r": 300.0, "h": 52.0},
		{"x": lin.x, "z": lin.y, "r": 260.0, "h": 40.0},
		{"x": isa.x, "z": isa.y, "r": 250.0, "h": 44.0},
		{"x": mat_c.x, "z": mat_c.y, "r": 220.0, "h": 30.0},
		{"x": sil.x, "z": sil.y, "r": 150.0, "h": 16.0},
		{"x": tar.x, "z": tar.y, "r": 130.0, "h": 12.0},
		{"x": tad.x, "z": tad.y, "r": 100.0, "h": 8.0},
		{"x": gui.x + 120.0, "z": gui.y - 100.0, "r": 140.0, "h": 22.0},
		{"x": gui.x - 150.0, "z": gui.y + 120.0, "r": 120.0, "h": 18.0},
		{"x": lin.x + 100.0, "z": lin.y + 80.0, "r": 130.0, "h": 16.0},
		{"x": lin.x - 120.0, "z": lin.y - 90.0, "r": 110.0, "h": 14.0},
		{"x": isa.x + 90.0, "z": isa.y + 100.0, "r": 120.0, "h": 15.0},
		{"x": isa.x - 100.0, "z": isa.y - 80.0, "r": 100.0, "h": 12.0},
		{"x": mat_c.x + 110.0, "z": mat_c.y - 90.0, "r": 110.0, "h": 13.0},
		{"x": mat_c.x - 90.0, "z": mat_c.y + 100.0, "r": 100.0, "h": 11.0},
		{"x": sil.x + 70.0, "z": sil.y + 60.0, "r": 90.0, "h": 9.0},
		{"x": tar.x + 60.0, "z": tar.y - 50.0, "r": 80.0, "h": 8.0},
		{"x": tad.x + 80.0, "z": tad.y + 70.0, "r": 90.0, "h": 7.0},
		{"x": tad.x + 400.0, "z": tad.y - 300.0, "r": 180.0, "h": -16.0},
		{"x": isa.x - 300.0, "z": isa.y + 200.0, "r": 160.0, "h": -12.0},
		{"x": mat_c.x + 200.0, "z": mat_c.y + 300.0, "r": 200.0, "h": -18.0},
		{"x": gui.x - 200.0, "z": gui.y + 250.0, "r": 150.0, "h": -10.0},
		{"x": tad.x - 200.0, "z": tad.y + 150.0, "r": 160.0, "h": -14.0},
		{"x": isa.x + 180.0, "z": isa.y - 160.0, "r": 150.0, "h": -12.0},
		{"x": mat_c.x - 180.0, "z": mat_c.y - 180.0, "r": 170.0, "h": -16.0},
		{"x": gui.x + 160.0, "z": gui.y + 180.0, "r": 140.0, "h": -10.0},
		{"x": lin.x - 140.0, "z": lin.y + 160.0, "r": 130.0, "h": -9.0},
		{"x": sil.x + 120.0, "z": sil.y - 100.0, "r": 120.0, "h": -8.0},
		{"x": tar.x - 100.0, "z": tar.y + 120.0, "r": 110.0, "h": -7.0},
	]
	PLAINS = [{"x": tad.x, "z": tad.y, "r": 240.0, "flat": 1.0}]
	_prepare_fast()


# Copia o relevo e as bordas para arrays simples: bem mais rápido por vértice.
func _prepare_fast() -> void:
	_pk_x.resize(PEAKS.size())
	_pk_z.resize(PEAKS.size())
	_pk_r.resize(PEAKS.size())
	_pk_h.resize(PEAKS.size())
	for i in range(PEAKS.size()):
		var p: Dictionary = PEAKS[i]
		_pk_x[i] = p["x"]
		_pk_z[i] = p["z"]
		_pk_r[i] = p["r"] * WORLD_GROW
		_pk_h[i] = p["h"]
	var n := CONTINENT.size()
	_ed_ax.resize(n)
	_ed_az.resize(n)
	_ed_dx.resize(n)
	_ed_dz.resize(n)
	_ed_inv.resize(n)
	for i in range(n):
		var a := CONTINENT[i]
		var b := CONTINENT[(i + 1) % n]
		var dx := b.x - a.x
		var dz := b.y - a.y
		var len2 := dx * dx + dz * dz
		if len2 == 0.0:
			len2 = 1.0
		_ed_ax[i] = a.x
		_ed_az[i] = a.y
		_ed_dx[i] = dx
		_ed_dz[i] = dz
		_ed_inv[i] = 1.0 / len2


func _scale_poly(poly: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		out.append(Vector2(p.x * SCALE, p.y * SCALE))
	return out


func _extend_south(poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		var z := p.y
		if z > MAT_PIVOT_Z:
			z = MAT_PIVOT_Z + (z - MAT_PIVOT_Z) * 1.3
		out.append(Vector2(p.x, z))
	return out


func _centroid(poly: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for p in poly:
		sum += p
	return sum / float(poly.size())


func _poly_bounds(poly: PackedVector2Array) -> Rect2:
	var mn := poly[0]
	var mx := poly[0]
	for p in poly:
		mn = Vector2(min(mn.x, p.x), min(mn.y, p.y))
		mx = Vector2(max(mx.x, p.x), max(mx.y, p.y))
	return Rect2(mn, mx - mn)


# ---------- Ruído e relevo (igual ao jogo Web) ----------
func _imul(a: int, b: int) -> int:
	var r := (a * b) & 0xFFFFFFFF
	if r >= 0x80000000:
		r -= 0x100000000
	return r


func _hash2(ix: int, iz: int) -> float:
	var h := _imul(ix, 374761393) + _imul(iz, 668265263)
	h = _imul(h ^ (h >> 13), 1274126177)
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFFFF) / 4294967296.0


func _noise2(x: float, z: float) -> float:
	var ix := int(floor(x))
	var iz := int(floor(z))
	var fx := x - float(ix)
	var fz := z - float(iz)
	var ux := fx * fx * (3.0 - 2.0 * fx)
	var uz := fz * fz * (3.0 - 2.0 * fz)
	var h: int = (ix * 374761393 + iz * 668265263) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = (h ^ (h >> 16)) & 0xFFFFFFFF
	var a := float(h) / 4294967296.0
	h = ((ix + 1) * 374761393 + iz * 668265263) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = (h ^ (h >> 16)) & 0xFFFFFFFF
	var b := float(h) / 4294967296.0
	h = (ix * 374761393 + (iz + 1) * 668265263) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = (h ^ (h >> 16)) & 0xFFFFFFFF
	var c := float(h) / 4294967296.0
	h = ((ix + 1) * 374761393 + (iz + 1) * 668265263) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = (h ^ (h >> 16)) & 0xFFFFFFFF
	var d := float(h) / 4294967296.0
	return a + (b - a) * ux + (c - a) * uz + (a - b - c + d) * ux * uz


func _ridged2(x: float, z: float) -> float:
	var n := _noise2(x, z) * 0.65 + _noise2(x * 2.1 + 13.0, z * 2.1 - 7.0) * 0.35
	return 1.0 - absf(n * 2.0 - 1.0)


func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t: float = clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _dist_fast(x: float, z: float) -> float:
	var best := INF
	var n := _ed_ax.size()
	for i in range(n):
		var ax := _ed_ax[i]
		var az := _ed_az[i]
		var dx := _ed_dx[i]
		var dz := _ed_dz[i]
		var t := ((x - ax) * dx + (z - az) * dz) * _ed_inv[i]
		if t < 0.0:
			t = 0.0
		elif t > 1.0:
			t = 1.0
		var px := x - (ax + dx * t)
		var pz := z - (az + dz * t)
		var d := px * px + pz * pz
		if d < best:
			best = d
	return sqrt(best)


func point_in_poly(x: float, z: float, poly: PackedVector2Array) -> bool:
	var inside := false
	var n := poly.size()
	var j := n - 1
	for i in range(n):
		var xi := poly[i].x
		var zi := poly[i].y
		var xj := poly[j].x
		var zj := poly[j].y
		if (zi > z) != (zj > z):
			if x < (xj - xi) * (z - zi) / (zj - zi) + xi:
				inside = not inside
		j = i
	return inside


func terrain_height(x: float, z: float) -> float:
	var X := x * HFX
	var Z := z * HFZ
	var h := (
		sin(X * 0.055 + 1.7) * cos(Z * 0.062 - 0.6) * 3.6
		+ sin(X * 0.128 - 0.9) * cos(Z * 0.108 + 2.1) * 1.7
		+ sin((X + Z) * 0.235) * 0.55
		+ sin(X * 0.61 - Z * 0.37) * 0.18
		+ sin(X * 0.019 + 2.1) * cos(Z * 0.027 - 1.4) * 2.8
	)
	h += (_noise2(x * 0.014 + 3.1, z * 0.014 - 8.2) - 0.5) * 3.4
	var ridge := sin(X * 0.031 + 0.4) * cos(Z * 0.043 - 1.2)
	h += pow(max(0.0, ridge), 2.0) * 9.5
	var ridge2 := sin(X * 0.071 - 0.6) * cos(Z * 0.059 + 1.1)
	h += pow(max(0.0, ridge2), 2.0) * 4.0
	var edge := _dist_fast(x, z)
	var y := 1.2 + h * _smoothstep(1.2, 26.0 * WORLD_GROW, edge)

	var mountain := 0.0
	var jag := (
		0.72 + 0.28 * _ridged2(x * 0.006 + 4.7, z * 0.006 - 2.3)
		+ (_noise2(x * 0.016, z * 0.016) - 0.5) * 0.22
	)
	for i in range(_pk_x.size()):
		var px := x - _pk_x[i]
		var pz := z - _pk_z[i]
		var d := sqrt(px * px + pz * pz)
		if d < _pk_r[i]:
			var t := 1.0 - d / _pk_r[i]
			var ph := _pk_h[i]
			var profile := pow(t, 1.55 if ph > 0.0 else 1.3) * jag
			y += ph * (1.22 if ph > 0.0 else 1.08) * profile
			if ph > 0.0:
				mountain = maxf(mountain, t)
	if mountain > 0.01:
		var crag := (_ridged2(x * 0.012 - 5.1, z * 0.012 + 2.8) - 0.48) * 24.0
		y += crag * mountain * mountain
		y += (_noise2(x * 0.035 + 1.3, z * 0.035 - 4.1) - 0.5) * 5.2 * mountain
	for p in PLAINS:
		var d := sqrt((x - p["x"]) * (x - p["x"]) + (z - p["z"]) * (z - p["z"]))
		if d < p["r"]:
			y = lerp(y, 2.4, pow(1.0 - d / p["r"], 1.5) * p["flat"])
	return max(0.45, y)


# ---------- Malha do chão com colisão ----------
func _build_ground() -> void:
	var b := _poly_bounds(CONTINENT)
	_min_x = b.position.x
	_min_z = b.position.y
	_nx = int(round(b.size.x / STEP))
	_nz = int(round(b.size.y / STEP))
	var vx := _nx + 1
	_heights.resize(vx * (_nz + 1))
	_edges.resize(vx * (_nz + 1))
	for j in range(_nz + 1):
		for i in range(vx):
			var x := _min_x + float(i) * STEP
			var z := _min_z + float(j) * STEP
			_heights[j * vx + i] = terrain_height(x, z)
			_edges[j * vx + i] = _dist_fast(x, z)

	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var total := vx * (_nz + 1)
	positions.resize(total)
	normals.resize(total)
	colors.resize(total)
	uvs.resize(total)

	var sand := Color(0.86, 0.80, 0.64)
	var rock := Color(0.34, 0.37, 0.44)
	var map_w := 64.0 * SCALE
	var map_h := 32.0 * SCALE

	for j in range(_nz + 1):
		for i in range(vx):
			var k := j * vx + i
			var x := _min_x + float(i) * STEP
			var z := _min_z + float(j) * STEP
			var y := _heights[k]
			positions[k] = Vector3(x, y, z)
			uvs[k] = Vector2((x + map_w * 0.5) / map_w, (map_h * 0.5 - z) / map_h)
			var hl := _heights[j * vx + max(i - 1, 0)]
			var hr := _heights[j * vx + min(i + 1, vx - 1)]
			var hu := _heights[max(j - 1, 0) * vx + i]
			var hd := _heights[min(j + 1, _nz) * vx + i]
			var n := Vector3(-(hr - hl), 2.0 * STEP, -(hd - hu))
			normals[k] = n.normalized()

			var col := _ground_color(x, z)
			var edge := _edges[k]
			if edge < 30.0:
				col = col.lerp(sand, 1.0 - _smoothstep(6.0, 30.0, edge))
			var slope := 1.0 - normals[k].y
			col = col.lerp(rock, clampf(slope * 1.8, 0.0, 0.45))
			var shade := 0.86 + clampf(y, 0.0, 8.0) * 0.015 \
				+ (_noise2(x * 0.09, z * 0.09) - 0.5) * 0.14
			col = Color(col.r * shade, col.g * shade, col.b * shade)
			col = Color(minf(1.0, col.r * 1.12 + 0.03), minf(1.0, col.g * 1.12 + 0.03), minf(1.0, col.b * 1.08 + 0.02))
			# Neve nos picos: quanto mais alto, mais branco. Em Isaac a neve começa mais baixo.
			if y > 30.0:
				var reg := region_at(x, z)
				var lo := 30.0 if reg == "Isaac" else 44.0
				var hi := 54.0 if reg == "Isaac" else 68.0
				var snow := _smoothstep(lo, hi, y)
				if snow > 0.0:
					col = col.lerp(Color(0.92, 0.95, 0.99), snow)
			colors[k] = col

	for j in range(_nz):
		for i in range(_nx):
			var cx := _min_x + (float(i) + 0.5) * STEP
			var cz := _min_z + (float(j) + 0.5) * STEP
			if not point_in_poly(cx, cz, CONTINENT):
				continue
			var a := j * vx + i
			var bb := a + 1
			var c := a + vx
			var d := c + 1
			indices.append(a)
			indices.append(c)
			indices.append(bb)
			indices.append(bb)
			indices.append(c)
			indices.append(d)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	# Textura PBR de chão (albedo + rugosidade). A cor do reino vem dos vértices.
	var pbr = load("res://pbr.gd")
	mesh.surface_set_material(0, pbr.ground_material())

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Ground"
	mesh_instance.mesh = mesh
	# O chão não projeta sombra: evita listras de auto-sombra e poupa o celular.
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_instance)

	var body := StaticBody3D.new()
	body.name = "GroundBody"
	var shape := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	var faces := PackedVector3Array()
	faces.resize(indices.size())
	for t in range(indices.size()):
		faces[t] = positions[indices[t]]
	concave.set_faces(faces)
	concave.backface_collision = true
	shape.shape = concave
	body.add_child(shape)
	add_child(body)

	# Rede de segurança: fundo do mar. O jogador nunca cai para sempre.
	var sea_body := StaticBody3D.new()
	sea_body.name = "SeaFloor"
	var sea_shape := CollisionShape3D.new()
	var sea_box := BoxShape3D.new()
	sea_box.size = Vector3(60000.0, 1.0, 60000.0)
	sea_shape.shape = sea_box
	sea_shape.position = Vector3(0.0, -2.0, 0.0)
	sea_body.add_child(sea_shape)
	add_child(sea_body)


# Altura tirada da grade pronta: bem mais rápida que terrain_height (usada no mato).
func height_fast(x: float, z: float) -> float:
	if _heights.size() == 0:
		return terrain_height(x, z)
	var vx := _nx + 1
	var fx := clampf((x - _min_x) / STEP, 0.0, float(_nx) - 0.001)
	var fz := clampf((z - _min_z) / STEP, 0.0, float(_nz) - 0.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - float(i)
	var tz := fz - float(j)
	var a := lerpf(_heights[j * vx + i], _heights[j * vx + i + 1], tx)
	var b := lerpf(_heights[(j + 1) * vx + i], _heights[(j + 1) * vx + i + 1], tx)
	return lerpf(a, b, tz)


func region_at(x: float, z: float) -> String:
	for r in REGIONS:
		if point_in_poly(x, z, r["poly"]):
			return r["name"]
	return ""


func _ground_color(x: float, z: float) -> Color:
	for r in REGIONS:
		if point_in_poly(x, z, r["poly"]):
			return r["ground"]
	return Color(0.32, 0.38, 0.30)


const OCEAN_SHADER := "shader_type spatial;\n\nuniform vec3 deep : source_color = vec3(0.05, 0.30, 0.50);\nuniform vec3 shallow : source_color = vec3(0.14, 0.62, 0.72);\n\nvoid fragment() {\n\tfloat t = TIME * 0.30;\n\tvec2 p = UV * vec2(900.0, 900.0);\n\tfloat w = sin(p.x * 0.055 + p.y * 0.028 + t) * 0.5 + 0.5;\n\tfloat w2 = sin(p.x * 0.105 - p.y * 0.075 - t * 1.25) * 0.5 + 0.5;\n\tfloat w3 = sin(p.x * 0.021 + p.y * 0.017 + t * 0.5) * 0.5 + 0.5;\n\tfloat n = w * 0.42 + w2 * 0.33 + w3 * 0.25;\n\tfloat sparkle = pow(max(0.0, n - 0.56) * 2.4, 5.0);\n\tALBEDO = mix(deep, shallow, 0.30 + n * 0.50);\n\tROUGHNESS = 0.14 + n * 0.12;\n\tMETALLIC = 0.28;\n\tEMISSION = vec3(0.50, 0.82, 0.95) * sparkle * 0.45;\n}\n"


func _build_ocean() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(60000.0, 60000.0)
	var material := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = OCEAN_SHADER
	material.shader = sh
	var water := MeshInstance3D.new()
	water.name = "Ocean"
	water.mesh = plane
	water.material_override = material
	# O mar não projeta sombra: com sol baixo ele escurecia o continente inteiro.
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position = Vector3(0.0, -1.35, 0.0)
	add_child(water)
