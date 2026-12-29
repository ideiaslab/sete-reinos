extends Node3D

# Animais que andam perto das vilas e das planícies.

const KINDS := {
	"vaca": {"body": Color(0.94, 0.92, 0.87), "head": Color(0.30, 0.26, 0.24), "size": Vector3(1.3, 1.15, 2.0), "speed": 1.3, "head_size": 0.55},
	"ovelha": {"body": Color(0.96, 0.95, 0.92), "head": Color(0.32, 0.30, 0.30), "size": Vector3(1.1, 0.9, 1.5), "speed": 1.4, "head_size": 0.42},
	"galinha": {"body": Color(0.93, 0.88, 0.76), "head": Color(0.86, 0.42, 0.32), "size": Vector3(0.42, 0.5, 0.6), "speed": 2.0, "head_size": 0.24},
	"cervo": {"body": Color(0.62, 0.44, 0.28), "head": Color(0.55, 0.39, 0.25), "size": Vector3(0.9, 1.2, 1.9), "speed": 1.9, "head_size": 0.4},
	"javali": {"body": Color(0.34, 0.29, 0.26), "head": Color(0.28, 0.24, 0.22), "size": Vector3(0.85, 0.95, 1.6), "speed": 1.6, "head_size": 0.42},
	"coelho": {"body": Color(0.78, 0.72, 0.64), "head": Color(0.74, 0.68, 0.60), "size": Vector3(0.35, 0.4, 0.55), "speed": 2.2, "head_size": 0.2},
}

var terrain: Node3D
var rng := RandomNumberGenerator.new()
var _animals: Array = []


func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain")
	if terrain == null:
		return
	rng.seed = 31337
	_spawn_animals()


func _spawn_animals() -> void:
	var kinds := KINDS.keys()
	var centers: Array = terrain.CENTERS.values()
	for c in centers:
		var count := rng.randi_range(2, 4)
		for i in range(count):
			var a := rng.randf_range(0.0, TAU)
			var r := rng.randf_range(18.0, 70.0)
			var x: float = c.x + cos(a) * r
			var z: float = c.y + sin(a) * r
			var y: float = terrain.terrain_height(x, z)
			if y < 1.5:
				continue
			var kind := String(kinds[rng.randi_range(0, kinds.size() - 1)])
			_make_animal(kind, Vector3(x, y, z))


func _make_animal(kind: String, pos: Vector3) -> void:
	var info: Dictionary = KINDS[kind]
	var root := Node3D.new()
	root.position = pos

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = info["body"]
	body_mat.roughness = 0.9
	var size: Vector3 = info["size"]
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.material = body_mat
	body.mesh = box
	body.scale = size
	body.position = Vector3(0.0, size.y * 0.5 + 0.25, 0.0)
	root.add_child(body)

	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = info["head"]
	head_mat.roughness = 0.9
	var hs: float = info["head_size"]
	var head := MeshInstance3D.new()
	var hbox := BoxMesh.new()
	hbox.size = Vector3.ONE
	hbox.material = head_mat
	head.mesh = hbox
	head.scale = Vector3(hs, hs, hs * 1.2)
	head.position = Vector3(0.0, size.y + 0.15, size.z * 0.5 + hs * 0.4)
	root.add_child(head)

	add_child(root)
	_animals.append({
		"node": root,
		"kind": kind,
		"home": pos,
		"target": _wander_point(pos),
		"wait": rng.randf_range(0.0, 2.0),
		"phase": rng.randf_range(0.0, TAU),
		"base_y": pos.y,
		"speed": float(info["speed"]),
	})


func _wander_point(home: Vector3) -> Vector3:
	var a := rng.randf_range(0.0, TAU)
	var r := rng.randf_range(6.0, 32.0)
	var x := home.x + cos(a) * r
	var z := home.z + sin(a) * r
	var y: float = terrain.terrain_height(x, z)
	return Vector3(x, maxf(y, 1.2), z)


func _process(delta: float) -> void:
	for a in _animals:
		var node: Node3D = a["node"]
		if not is_instance_valid(node):
			continue
		var wait: float = a["wait"]
		if wait > 0.0:
			a["wait"] = wait - delta
			node.position.y = float(a["base_y"])
			continue
		var target: Vector3 = a["target"]
		var to := Vector3(target.x - node.position.x, 0.0, target.z - node.position.z)
		if to.length() < 1.2:
			a["target"] = _wander_point(a["home"])
			a["wait"] = rng.randf_range(1.5, 4.5)
			continue
		var dir := to.normalized()
		var speed: float = a["speed"]
		node.position += dir * speed * delta
		var y: float = terrain.terrain_height(node.position.x, node.position.z)
		node.position.y = maxf(y, 1.2)
		a["base_y"] = node.position.y
		node.rotation.y = atan2(dir.x, dir.z)
		var phase: float = float(a["phase"]) + delta * 7.0
		a["phase"] = phase
		# Passada curta: o corpo sobe e desce enquanto anda.
		node.position.y = float(a["base_y"]) + absf(sin(phase)) * 0.07
