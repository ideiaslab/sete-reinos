extends Node3D

# Itens do chão: madeira, pedra e fibra. O jogador recolhe ao chegar perto.

const TYPES := {
	"madeira": Color(0.69, 0.47, 0.24),
	"pedra": Color(0.70, 0.73, 0.80),
	"fibra": Color(0.45, 0.85, 0.48),
}
const PER_TYPE := 70
const REACH := 2.4

var terrain: Node3D
var rng := RandomNumberGenerator.new()
var _items: Array = []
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


func _place_items() -> void:
	var spots: Array = []
	var centers: Array = terrain.CENTERS.values()
	# Metade perto das vilas, metade espalhada pelo continente.
	for c in centers:
		for i in range(5):
			var a := rng.randf_range(0.0, TAU)
			var r := rng.randf_range(8.0, 45.0)
			spots.append(Vector2(c.x + cos(a) * r, c.y + sin(a) * r))
	while spots.size() < PER_TYPE * 3:
		spots.append(Vector2(rng.randf_range(-1600.0, 1400.0), rng.randf_range(-740.0, 770.0)))

	var kinds: Array = TYPES.keys()
	var used := {"madeira": 0, "pedra": 0, "fibra": 0}
	for p in spots:
		if not terrain.point_in_poly(p.x, p.y, terrain.CONTINENT):
			continue
		var y: float = terrain.terrain_height(p.x, p.y)
		if y < 1.5 or y > 40.0:
			continue
		var kind: String = String(kinds[rng.randi_range(0, kinds.size() - 1)])
		if int(used[kind]) >= PER_TYPE:
			kind = "madeira" if int(used["madeira"]) < PER_TYPE else kind
			if int(used[kind]) >= PER_TYPE:
				continue
		used[kind] = int(used[kind]) + 1
		var idx: int = int(used[kind]) - 1
		_items.append({
			"type": kind,
			"idx": idx,
			"pos": Vector3(p.x, y + 0.5, p.y),
			"collected": false,
			"phase": rng.randf_range(0.0, TAU),
		})
		_mm[kind].set_instance_transform(idx, _xf(kind, idx))


func _xf(kind: String, idx: int) -> Transform3D:
	for it in _items:
		if it["type"] == kind and int(it["idx"]) == idx:
			if bool(it["collected"]):
				return Transform3D(Basis().scaled(Vector3(0.001, 0.001, 0.001)), Vector3(0.0, -80.0, 0.0))
			var y: float = it["pos"].y + sin(_t * 2.0 + float(it["phase"])) * 0.12
			var b := Basis(Vector3.UP, _t * 1.5 + float(it["phase"]))
			return Transform3D(b, Vector3(it["pos"].x, y, it["pos"].z))
	return Transform3D()


func _process(delta: float) -> void:
	_t += delta
	for kind in _mm.keys():
		var mm: MultiMesh = _mm[kind]
		for it in _items:
			if it["type"] != kind:
				continue
			mm.set_instance_transform(int(it["idx"]), _xf(kind, int(it["idx"])))


# Recolhe os itens ao alcance. Devolve a lista de tipos recolhidos.
func collect_near(p: Vector3, reach: float = REACH) -> Array:
	var got: Array = []
	for it in _items:
		if bool(it["collected"]):
			continue
		var pos: Vector3 = it["pos"]
		if Vector2(pos.x - p.x, pos.z - p.z).length() > reach:
			continue
		if absf(pos.y - (p.y + 0.9)) > 3.0:
			continue
		it["collected"] = true
		got.append(String(it["type"]))
	return got
