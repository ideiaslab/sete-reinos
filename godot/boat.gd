extends Node3D

# Barco na costa de Isaac. O jogador entra perto da praia e sai perto da terra.
# Na água o barco balança de leve e segue o jogador; parado, fica na praia.

var terrain: Node3D
var player: Node3D
var occupied := false
var home := Vector3.ZERO
var _t := 0.0
var _water_y := -1.30


func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain")
	_home_on_coast()
	_build()
	global_position = Vector3(home.x, _water_y, home.z)


func _home_on_coast() -> void:
	if terrain == null:
		return
	var center: Vector2 = terrain.CENTERS["Isaac"]
	var centroid := Vector2.ZERO
	for p in terrain.CONTINENT:
		centroid += p
	centroid /= float(terrain.CONTINENT.size())
	var dir := (center - centroid).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2(-1.0, 0.0)
	var last := center
	var t := 0.0
	while t < 520.0:
		var p := center + dir * t
		if not terrain.point_in_poly(p.x, p.y, terrain.CONTINENT):
			break
		last = p
		t += 4.0
	var sea := last + dir * 8.0
	home = Vector3(sea.x, _water_y, sea.y)


func _build() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.46, 0.32, 0.19)
	wood.roughness = 0.85
	var wood2 := StandardMaterial3D.new()
	wood2.albedo_color = Color(0.34, 0.23, 0.14)
	wood2.roughness = 0.85
	var hull := BoxMesh.new()
	hull.size = Vector3(1.5, 0.45, 3.3)
	hull.material = wood
	_add(hull, Vector3(0.0, 0.05, 0.0))
	for sx in [-1.0, 1.0]:
		var side := BoxMesh.new()
		side.size = Vector3(0.12, 0.4, 3.3)
		side.material = wood2
		_add(side, Vector3(0.78 * sx, 0.35, 0.0))
	var bow := PrismMesh.new()
	bow.size = Vector3(1.5, 0.45, 1.1)
	bow.material = wood
	_add(bow, Vector3(0.0, 0.28, 2.0), Vector3(0.0, PI * 0.5, 0.0))
	var bench := BoxMesh.new()
	bench.size = Vector3(1.45, 0.1, 0.4)
	bench.material = wood2
	_add(bench, Vector3(0.0, 0.32, -0.6))
	_add(bench, Vector3(0.0, 0.32, 0.7))
	var mast := CylinderMesh.new()
	mast.top_radius = 0.04
	mast.bottom_radius = 0.07
	mast.height = 1.8
	mast.radial_segments = 6
	mast.rings = 1
	mast.material = wood2
	_add(mast, Vector3(0.0, 1.25, 0.3))


func _add(mesh: Mesh, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	add_child(mi)


func enter(p: Node3D) -> void:
	occupied = true
	player = p


func leave() -> void:
	occupied = false
	home = global_position


func _process(delta: float) -> void:
	_t += delta
	if occupied and player != null and is_instance_valid(player):
		var p: Vector3 = player.global_position
		global_position = Vector3(p.x, _water_y + sin(_t * 2.1) * 0.05, p.z)
		rotation.y = player.rotation.y
		rotation.z = sin(_t * 1.7) * 0.035
		rotation.x = sin(_t * 1.3 + 0.7) * 0.025
	else:
		global_position = Vector3(home.x, _water_y + sin(_t * 1.5) * 0.05, home.z)
		rotation = Vector3(sin(_t * 1.2) * 0.03, 0.0, sin(_t * 1.6) * 0.04)


func near_boat(p: Vector3, radius: float) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() < radius
