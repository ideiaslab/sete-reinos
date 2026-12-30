extends Node3D

# Itens do chão: galhos de madeira, pedra e fibra. O jogador recolhe ao chegar perto.
# Madeira (galhos) e fibra: com as mãos. Pedra: só com a picareta.

const TYPES := {
	"madeira": Color(0.69, 0.47, 0.24),
	"pedra": Color(0.70, 0.73, 0.80),
	"fibra": Color(0.45, 0.85, 0.48),
}
const PER_TYPE := 70
const REACH := 3.2
const FLOAT_H := 0.5

var terrain: Node3D
var rng := RandomNumberGenerator.new()
var _items: Array = []
var _by_kind := {"madeira": [], "pedra": [], "fibra": []}
var _mm := {}
var _t := 0.0


func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain")
	if terrain == null:
		return
	rng.seed = 9091
	_build_meshes()
	_place_items()


func _new_mm(kind: String, mesh: Mesh, count: int, color: Color) -> MultiMesh:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.35
	mat.roughness = 0.7
	mesh.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Pickups_" + kind
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mm


func _build_meshes() -> void:
	var wood := BoxMesh.new()
	wood.size = Vector3(0.7, 0.2, 0.2)
	var stone := SphereMesh.new()
	stone.radius = 0.28
	stone.height = 0.46
	var fiber := CylinderMesh.new()
	fiber.top_radius = 0.02
	fiber.bottom_radius = 0.18
	fiber.height = 0.6
	fiber.radial_segments = 5
	for kind in TYPES.keys():
		var mesh: Mesh
		if kind == "madeira":
			mesh = wood
		elif kind == "pedra":
			mesh = stone
		else:
			mesh = fiber
		_mm[kind] = _new_mm(kind, mesh, PER_TYPE, TYPES[kind])


func _add_item(kind: String, idx: int, x: float, z: float) -> bool:
	if not terrain.point_in_poly(x, z, terrain.CONTINENT):
		return false
	var y: float = terrain.terrain_height(x, z)
	# O topo de Guilherme fica bem acima de 40 m: o limite é só para não nascer no mar.
	if y < 1.5 or y > 140.0:
		return false
	var it := {
		"type": kind,
		"idx": idx,
		"pos": Vector3(x, y + FLOAT_H, z),
		"collected": false,
		"phase": rng.randf_range(0.0, TAU),
	}
	_items.append(it)
	_by_kind[kind].append(it)
	_mm[kind].set_instance_transform(idx, _xf(it))
	return true


func _place_items() -> void:
	var used := {"madeira": 0, "pedra": 0, "fibra": 0}
	var centers: Array = terrain.CENTERS.values()
	var cycle := ["madeira", "pedra", "fibra"]
	# Garante itens perto de cada vila: 2 de cada tipo, sempre ao alcance.
	for c in centers:
		for k in range(6):
			var a := rng.randf_range(0.0, TAU)
			var r := rng.randf_range(9.0, 28.0)
			var kind: String = cycle[k % 3]
			if int(used[kind]) >= PER_TYPE:
				continue
			if _add_item(kind, int(used[kind]), float(c.x) + cos(a) * r, float(c.y) + sin(a) * r):
				used[kind] = int(used[kind]) + 1
	# Resto espalhado pelo continente.
	var kinds: Array = TYPES.keys()
	var tries := 0
	while tries < PER_TYPE * 12 and (int(used["madeira"]) < PER_TYPE or int(used["pedra"]) < PER_TYPE or int(used["fibra"]) < PER_TYPE):
		tries += 1
		var kind2 := String(kinds[rng.randi_range(0, kinds.size() - 1)])
		if int(used[kind2]) >= PER_TYPE:
			continue
		var x2 := rng.randf_range(-1600.0, 1400.0)
		var z2 := rng.randf_range(-740.0, 770.0)
		if _add_item(kind2, int(used[kind2]), x2, z2):
			used[kind2] = int(used[kind2]) + 1


func _xf(it: Dictionary) -> Transform3D:
	if bool(it["collected"]):
		return Transform3D(Basis().scaled(Vector3(0.001, 0.001, 0.001)), Vector3(0.0, -80.0, 0.0))
	var y: float = it["pos"].y + sin(_t * 2.0 + float(it["phase"])) * 0.12
	var b := Basis(Vector3.UP, _t * 1.5 + float(it["phase"]))
	return Transform3D(b, Vector3(it["pos"].x, y, it["pos"].z))


func _process(delta: float) -> void:
	_t += delta
	for kind in _mm.keys():
		var mm: MultiMesh = _mm[kind]
		for it in _by_kind[kind]:
			mm.set_instance_transform(int(it["idx"]), _xf(it))


# Recolhe os itens ao alcance. Devolve a lista de tipos recolhidos.
# A pedra só é recolhida quando can_mine é true (picareta criada).
func collect_near(p: Vector3, reach: float = REACH, can_mine: bool = true) -> Array:
	var got: Array = []
	for it in _items:
		if bool(it["collected"]):
			continue
		var kind: String = String(it["type"])
		if kind == "pedra" and not can_mine:
			continue
		var pos: Vector3 = it["pos"]
		if Vector2(pos.x - p.x, pos.z - p.z).length() > reach:
			continue
		if absf(pos.y - (p.y + 0.9)) > 3.0:
			continue
		it["collected"] = true
		got.append(kind)
	return got


# Diz se existe um item desse tipo ao alcance que ainda não foi recolhido.
func near_kind(kind: String, p: Vector3, reach: float = REACH) -> bool:
	for it in _by_kind.get(kind, []):
		if bool(it["collected"]):
			continue
		var pos: Vector3 = it["pos"]
		if Vector2(pos.x - p.x, pos.z - p.z).length() <= reach and absf(pos.y - (p.y + 0.9)) <= 3.0:
			return true
	return false
