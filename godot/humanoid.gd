extends Node3D

# Corpo humano low-poly com membros animáveis (usado pelo jogador e pelos moradores).
# Altura total: cerca de 1,95 m.

var skin := Color(0.86, 0.70, 0.58)
var tunic := Color(0.30, 0.45, 0.55)
var pants := Color(0.22, 0.24, 0.30)
var hair := Color(0.20, 0.14, 0.10)
var boots := Color(0.16, 0.12, 0.10)

var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _head: Node3D
var _torso: Node3D
var _idle_t := 0.0


func _mat(c: Color, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func build() -> void:
	_torso = Node3D.new()
	_torso.name = "Torso"
	add_child(_torso)

	# Peito e cintura.
	var chest := CapsuleMesh.new()
	chest.radius = 0.27
	chest.height = 0.84
	chest.radial_segments = 10
	chest.rings = 4
	chest.material = _mat(tunic)
	var chest_mi := _part(_torso, chest, Vector3(0.0, 1.24, 0.0))
	chest_mi.scale = Vector3(1.0, 1.0, 0.74)

	var hip := BoxMesh.new()
	hip.size = Vector3(0.46, 0.20, 0.28)
	hip.material = _mat(pants)
	_part(_torso, hip, Vector3(0.0, 0.88, 0.0))

	var belt := CylinderMesh.new()
	belt.top_radius = 0.255
	belt.bottom_radius = 0.255
	belt.height = 0.09
	belt.radial_segments = 10
	belt.rings = 1
	belt.material = _mat(boots, 0.6)
	var belt_mi := _part(_torso, belt, Vector3(0.0, 0.99, 0.0))
	belt_mi.scale = Vector3(1.0, 1.0, 0.78)

	# Pescoço e cabeça.
	var neck := CylinderMesh.new()
	neck.top_radius = 0.08
	neck.bottom_radius = 0.10
	neck.height = 0.14
	neck.radial_segments = 8
	neck.rings = 1
	neck.material = _mat(skin)
	_part(_torso, neck, Vector3(0.0, 1.66, 0.0))

	_head = Node3D.new()
	_head.position = Vector3(0.0, 1.82, 0.0)
	_torso.add_child(_head)
	var skull := SphereMesh.new()
	skull.radius = 0.225
	skull.height = 0.45
	skull.radial_segments = 12
	skull.rings = 6
	skull.material = _mat(skin)
	_part(_head, skull, Vector3.ZERO)

	# Cabelo: calota em cima e atrás da cabeça.
	var cap := SphereMesh.new()
	cap.radius = 0.238
	cap.height = 0.30
	cap.is_hemisphere = true
	cap.radial_segments = 12
	cap.rings = 4
	cap.material = _mat(hair, 0.95)
	_part(_head, cap, Vector3(0.0, 0.04, 0.0))

	var back_hair := SphereMesh.new()
	back_hair.radius = 0.22
	back_hair.height = 0.30
	back_hair.radial_segments = 10
	back_hair.rings = 4
	back_hair.material = _mat(hair, 0.95)
	_part(_head, back_hair, Vector3(0.0, -0.03, -0.05))

	# Nariz e olhos dão direção ao rosto.
	var nose := BoxMesh.new()
	nose.size = Vector3(0.055, 0.075, 0.07)
	nose.material = _mat(skin.darkened(0.06))
	_part(_head, nose, Vector3(0.0, -0.02, 0.225))
	var eye_mat := _mat(Color(0.10, 0.09, 0.09), 0.3)
	var eye := SphereMesh.new()
	eye.radius = 0.026
	eye.height = 0.052
	eye.radial_segments = 6
	eye.rings = 3
	eye.material = eye_mat
	_part(_head, eye, Vector3(0.083, 0.035, 0.20))
	_part(_head, eye, Vector3(-0.083, 0.035, 0.20))

	# Braços.
	_arm_l = _make_arm(-1.0)
	_arm_r = _make_arm(1.0)
	# Pernas.
	_leg_l = _make_leg(-1.0)
	_leg_r = _make_leg(1.0)


# Sentado (montado no cavalo): sobe o corpo e esconde as pernas.
func set_sitting(on: bool) -> void:
	if _leg_l != null:
		_leg_l.visible = not on
	if _leg_r != null:
		_leg_r.visible = not on
	position.y = 0.68 if on else 0.0


func _make_arm(side: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(0.36 * side, 1.52, 0.0)
	pivot.rotation.z = 0.10 * side
	_torso.add_child(pivot)

	var sleeve := CapsuleMesh.new()
	sleeve.radius = 0.095
	sleeve.height = 0.40
	sleeve.radial_segments = 8
	sleeve.rings = 3
	sleeve.material = _mat(tunic)
	_part(pivot, sleeve, Vector3(0.0, -0.19, 0.0))

	var forearm := CapsuleMesh.new()
	forearm.radius = 0.075
	forearm.height = 0.40
	forearm.radial_segments = 8
	forearm.rings = 3
	forearm.material = _mat(skin)
	_part(pivot, forearm, Vector3(0.0, -0.50, 0.0))

	var hand := SphereMesh.new()
	hand.radius = 0.075
	hand.height = 0.15
	hand.radial_segments = 8
	hand.rings = 4
	hand.material = _mat(skin)
	_part(pivot, hand, Vector3(0.0, -0.72, 0.0))
	return pivot


func _make_leg(side: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(0.145 * side, 0.88, 0.0)
	add_child(pivot)

	var thigh := CapsuleMesh.new()
	thigh.radius = 0.118
	thigh.height = 0.50
	thigh.radial_segments = 8
	thigh.rings = 3
	thigh.material = _mat(pants)
	_part(pivot, thigh, Vector3(0.0, -0.22, 0.0))

	var shin := CapsuleMesh.new()
	shin.radius = 0.098
	shin.height = 0.44
	shin.radial_segments = 8
	shin.rings = 3
	shin.material = _mat(pants.darkened(0.12))
	_part(pivot, shin, Vector3(0.0, -0.60, 0.0))

	var boot := BoxMesh.new()
	boot.size = Vector3(0.20, 0.16, 0.34)
	boot.material = _mat(boots, 0.6)
	_part(pivot, boot, Vector3(0.0, -0.82, 0.06))
	return pivot


# phase: avanço da passada. moving: 0 parado .. 1 correndo.
func animate(phase: float, moving: float, delta: float, jump: float = 0.0) -> void:
	_idle_t += delta
	if _arm_l == null:
		return
	if moving > 0.05 and jump <= 0.0:
		var swing := sin(phase) * 0.72 * moving
		_leg_l.rotation.x = lerp_angle(_leg_l.rotation.x, swing, 0.5)
		_leg_r.rotation.x = lerp_angle(_leg_r.rotation.x, -swing, 0.5)
		_arm_l.rotation.x = lerp_angle(_arm_l.rotation.x, -swing * 0.85, 0.5)
		_arm_r.rotation.x = lerp_angle(_arm_r.rotation.x, swing * 0.85, 0.5)
		_torso.position.y = absf(sin(phase)) * 0.045 * moving
		_torso.rotation.x = 0.07 * moving
	elif jump > 0.0:
		# No pulo: braços sobem e pernas ficam um pouco dobradas.
		_arm_l.rotation.x = lerp_angle(_arm_l.rotation.x, -2.2, 0.25)
		_arm_r.rotation.x = lerp_angle(_arm_r.rotation.x, -2.2, 0.25)
		_leg_l.rotation.x = lerp_angle(_leg_l.rotation.x, -0.35, 0.25)
		_leg_r.rotation.x = lerp_angle(_leg_r.rotation.x, 0.30, 0.25)
		_torso.position.y = 0.0
		_torso.rotation.x = 0.0
	else:
		var breathe := sin(_idle_t * 1.6) * 0.035
		_leg_l.rotation.x = lerp_angle(_leg_l.rotation.x, 0.0, 0.2)
		_leg_r.rotation.x = lerp_angle(_leg_r.rotation.x, 0.0, 0.2)
		_arm_l.rotation.x = lerp_angle(_arm_l.rotation.x, breathe, 0.2)
		_arm_r.rotation.x = lerp_angle(_arm_r.rotation.x, -breathe, 0.2)
		_torso.position.y = breathe * 0.4
		_torso.rotation.x = lerp_angle(_torso.rotation.x, 0.0, 0.2)
