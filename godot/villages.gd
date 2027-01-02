extends Node3D

# Vilas como no Sete Reinos da Web e nas imagens de referência:
# casas em anéis em volta da praça, com a fachada virada para o centro.
# Enxaimel, telhados de duas águas (telha, ardósia ou palha), cumeeira,
# empenas de reboco, janelas com caixilho e veneziana vermelha, alpendre
# sobre a porta, chaminé, flores e lampiões com luz de verdade.

const HOUSES_PER_REALM := 12
const LAMPS_PER_REALM := 6
const RING_INNER := 16.5
const RING_OUTER := 25.0

# Cores do jogo Web (mesma paleta dos telhados, paredes e madeira).
const WALL := Color(0.886, 0.824, 0.706)
const WALL_WARM := Color(0.824, 0.667, 0.498)
const WALL_COOL := Color(0.718, 0.765, 0.812)
const ROOF_RED := Color(0.616, 0.275, 0.212)
const ROOF_SLATE := Color(0.275, 0.325, 0.420)
const ROOF_THATCH := Color(0.663, 0.510, 0.298)
const STONE := Color(0.467, 0.478, 0.522)
const TIMBER := Color(0.357, 0.239, 0.145)
const PILLAR := Color(0.84, 0.82, 0.76)
const IRON := Color(0.32, 0.34, 0.38)
const DOOR := Color(0.29, 0.184, 0.106)
const SHUTTER := Color(0.65, 0.25, 0.227)
const FLOWER_COLS := [
	Color(0.92, 0.36, 0.30), Color(0.95, 0.78, 0.30),
	Color(0.72, 0.42, 0.88), Color(0.95, 0.55, 0.68),
]

# Estilos de casa por reino, como no Web. O segundo valor do telhado é
# 0 para telha/ardósia e 1 para palha.
const STYLES := {
	"Guilherme": {"walls": [WALL_COOL, WALL], "roofs": [[ROOF_SLATE, 0], [ROOF_RED, 0]], "trim": STONE, "flowers": true},
	"Lincoln": {"walls": [WALL_WARM, WALL], "roofs": [[ROOF_THATCH, 1], [ROOF_RED, 0]], "trim": TIMBER, "flowers": true},
	"Taracha": {"walls": [WALL_WARM], "roofs": [[ROOF_THATCH, 1]], "trim": STONE, "flowers": true},
	"Tadeu": {"walls": [WALL, WALL_WARM], "roofs": [[ROOF_THATCH, 1], [ROOF_SLATE, 0]], "trim": TIMBER, "flowers": false},
	"Matheus": {"walls": [WALL_COOL, WALL], "roofs": [[ROOF_SLATE, 0]], "trim": STONE, "flowers": true},
	"Isaac": {"walls": [WALL, WALL_WARM], "roofs": [[ROOF_RED, 0], [ROOF_SLATE, 0]], "trim": PILLAR, "flowers": true},
	"Silas": {"walls": [WALL_COOL], "roofs": [[ROOF_SLATE, 0]], "trim": IRON, "flowers": false},
}

var terrain: Node3D
var rng := RandomNumberGenerator.new()
var _houses: Array = []
var _lamp_spots: Array = []

var _wall_inst: Array = []
var _gable_inst: Array = []
var _roof_inst: Array = []
var _thatch_inst: Array = []
var _base_inst: Array = []
var _beam_inst: Array = []
var _door_inst: Array = []
var _win_inst: Array = []
var _chim_inst: Array = []
var _flower_inst: Array = []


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


# Altura do terreno nos cantos e na frente da casa, em relação ao centro.
# Devolve (acima, abaixo): quanto o terreno sobe e quanto desce em volta da obra.
# Devolve (acima, abaixo, frente): o terreno em volta sobe até "acima",
# desce até "abaixo" e na frente da porta varia até "frente".
func _slope_info(x: float, z: float, face: float, w: float, d: float) -> Vector3:
	var h0: float = terrain.terrain_height(x, z)
	var rot := Basis(Vector3.UP, face)
	var pts := [
		Vector3(-w * 0.5 - 0.3, 0.0, -d * 0.5 - 0.6),
		Vector3(w * 0.5 + 0.3, 0.0, -d * 0.5 - 0.6),
		Vector3(-w * 0.5 - 0.3, 0.0, d * 0.5 + 1.65),
		Vector3(w * 0.5 + 0.3, 0.0, d * 0.5 + 1.65),
	]
	var above := 0.0
	var below := 0.0
	for p in pts:
		var wp: Vector3 = rot * p
		var hh: float = terrain.terrain_height(x + wp.x, z + wp.z)
		above = maxf(above, hh - h0)
		below = maxf(below, h0 - hh)
	var front := -99.0
	for p in [Vector3(-w * 0.3, 0.0, d * 0.5 + 0.4), Vector3(w * 0.3, 0.0, d * 0.5 + 0.4), Vector3(0.0, 0.0, d * 0.5 + 1.65)]:
		var wp: Vector3 = rot * p
		front = maxf(front, terrain.terrain_height(x + wp.x, z + wp.z) - h0)
	return Vector3(above, below, front)


# Casas em dois anéis em volta da praça, com a frente para o centro.
func _place_houses() -> void:
	var realm_i := 0
	for region in terrain.REGIONS:
		var name: String = region["name"]
		var center: Vector2 = terrain.CENTERS[name]
		var style: Dictionary = STYLES.get(name, STYLES["Tadeu"])
		var poly: PackedVector2Array = region["poly"]
		var per_ring := HOUSES_PER_REALM / 2
		var base_a := float(realm_i) * 0.41
		for i in range(HOUSES_PER_REALM):
			var ring := 0 if i < per_ring else 1
			var slot := i if ring == 0 else i - per_ring
			var angle := base_a + float(slot) * TAU / float(per_ring)
			if ring == 1:
				angle += PI / float(per_ring)
			var r0 := RING_INNER if ring == 0 else RING_OUTER
			var pick := rng.randf()
			var kind := "small"
			if ring == 0:
				kind = "large" if pick < 0.22 else ("medium" if pick < 0.78 else "small")
			else:
				kind = "medium" if pick < 0.42 else "small"
			var w := 0.0
			var d := 0.0
			if kind == "large":
				w = rng.randf_range(8.2, 9.0)
				d = rng.randf_range(5.8, 6.4)
			elif kind == "medium":
				w = rng.randf_range(6.4, 7.4)
				d = rng.randf_range(4.8, 5.5)
			else:
				w = rng.randf_range(4.8, 5.6)
				d = rng.randf_range(3.8, 4.4)
			var best := {}
			var best_slope := 9999.0
			for attempt in range(36):
				var da := 0.0
				var dr := 0.0
				if attempt > 0:
					da = float((attempt % 9) + 1) * 0.05 * (1.0 if (attempt / 9) % 2 == 0 else -1.0)
					dr = float(attempt / 9) * 1.4 * (1.0 if attempt % 2 == 0 else -1.0)
				var a := angle + da + rng.randf_range(-0.02, 0.02)
				var r := r0 + dr
				if ring == 0 and r < 14.8:
					continue
				if ring == 1 and r < 22.5:
					continue
				var hx := center.x + cos(a) * r
				var hz := center.y + sin(a) * r
				if not terrain.point_in_poly(hx, hz, poly):
					continue
				var hy: float = terrain.terrain_height(hx, hz)
				if hy < 1.6:
					continue
				var clash := false
				for p in _houses:
					if Vector2(hx - float(p["x"]), hz - float(p["z"])).length() < 9.2:
						clash = true
						break
				if clash:
					continue
				if _tree_near(hx, hz, 6.2):
					continue
				var face := atan2(center.x - hx, center.y - hz)
				var info := _slope_info(hx, hz, face, w, d)
				# A base fica na altura do chão da porta: a porta nunca enterra.
				var raise_y := maxf(0.0, minf(info.z, 3.0) - 0.10)
				var slope := maxf(info.y + raise_y, info.x - raise_y)
				if slope < best_slope:
					best_slope = slope
					var floors := 1
					if kind == "large":
						floors = 2
					elif kind == "medium" and rng.randf() < 0.4:
						floors = 2
					var walls: Array = style["walls"]
					var roofs: Array = style["roofs"]
					var roof: Array = roofs[rng.randi_range(0, roofs.size() - 1)]
					best = {
						"x": hx, "y": hy + raise_y, "z": hz, "w": w, "d": d,
						"foot": maxf(0.7, info.y + raise_y + 0.6),
						"floors": floors, "h": (2.3 + rng.randf_range(0.0, 0.4)) * 1.5 * float(floors),
						"ridge": (1.15 + rng.randf_range(0.0, 0.4)) * 1.5,
						"ry": face,
						"wall": walls[rng.randi_range(0, walls.size() - 1)],
						"roof": roof[0], "thatch": int(roof[1]) == 1,
						"trim": style["trim"], "flowers": bool(style["flowers"]),
						"kind": kind,
					}
				if slope < 0.8:
					break
			if best.is_empty() or best_slope > 2.5:
				continue
			_houses.append(best)
			var sc := get_parent().get_node_or_null("Scenery")
			if sc != null and sc.has_method("add_path_blob"):
				sc.call("add_path_blob", float(best["x"]), float(best["z"]), maxf(float(best["w"]), float(best["d"])) * 0.62)
		realm_i += 1


# Lampiões na borda da praça, espaçados e longe das casas.
func _place_lamps() -> void:
	var realm_i := 0
	for region in terrain.REGIONS:
		var name: String = region["name"]
		var center: Vector2 = terrain.CENTERS[name]
		var poly: PackedVector2Array = region["poly"]
		var base_a := float(realm_i) * 0.37 + 0.25
		for i in range(LAMPS_PER_REALM):
			for attempt in range(10):
				var a := base_a + float(i) * TAU / float(LAMPS_PER_REALM) + float(attempt) * 0.11
				var r := 11.4 + float(attempt) * 0.55
				var x := center.x + cos(a) * r
				var z := center.y + sin(a) * r
				if not terrain.point_in_poly(x, z, poly):
					continue
				var y: float = terrain.terrain_height(x, z)
				if y < 1.6:
					continue
				var clash := false
				for h in _houses:
					if Vector2(x - float(h["x"]), z - float(h["z"])).length() < 6.5:
						clash = true
						break
				for p in _lamp_spots:
					if Vector2(x - float(p["x"]), z - float(p["z"])).length() < 7.5:
						clash = true
						break
				if clash:
					continue
				_lamp_spots.append({"x": x, "y": y, "z": z})
				break
		realm_i += 1


func _add(arr: Array, t: Transform3D, c: Color) -> void:
	arr.append({"t": t, "c": c})


func _put(arr: Array, rot: Basis, base: Vector3, local: Vector3, size: Vector3, color: Color, tilt_z: float = 0.0, tilt_x: float = 0.0) -> void:
	# A escala vem DEPOIS da rotação: Basis.scaled() escala antes e torce a peça.
	var b := rot * Basis(Vector3.BACK, tilt_z) * Basis(Vector3.RIGHT, tilt_x) * Basis.from_scale(size)
	_add(arr, Transform3D(b, base + rot * local), color)


func _build_meshes() -> void:
	var pbr = load("res://pbr.gd")
	for i in range(_houses.size()):
		var h: Dictionary = _houses[i]
		var rot := Basis(Vector3.UP, float(h["ry"]))
		var pos := Vector3(float(h["x"]), float(h["y"]), float(h["z"]))
		var w: float = h["w"]
		var d: float = h["d"]
		var hh: float = h["h"]
		var ridge: float = h["ridge"]
		var floors: int = h["floors"]
		var wall_col: Color = h["wall"]
		var roof_col: Color = h["roof"]
		var trim_col: Color = h["trim"]
		var timber := TIMBER
		var roof_arr: Array = _thatch_inst if bool(h["thatch"]) else _roof_inst

		var foot: float = float(h.get("foot", 1.2))
		var plinth := 0.18

		# Parede e plinto de pedra: o plinto desce até o chão mais baixo da encosta.
		_put(_wall_inst, rot, pos, Vector3(0.0, hh * 0.5, 0.0), Vector3(w, hh, d), wall_col)
		_put(_base_inst, rot, pos, Vector3(0.0, (plinth - foot) * 0.5, 0.0), Vector3(w + 0.55, plinth + foot, d + 0.55), Color(0.60, 0.56, 0.50))

		# Duas águas: cumeeira no meio da casa e beiral curto (0.42 m).
		var half_w := w * 0.5
		var half := half_w + 0.42
		var pitch := atan2(ridge, half)
		var slope_len := sqrt(half * half + ridge * ridge) + 0.10
		for sign in [-1.0, 1.0]:
			_put(roof_arr, rot, pos, Vector3(sign * half * 0.5, hh + ridge * 0.5, 0.0), Vector3(slope_len, 0.22, d + 0.8), roof_col, -sign * pitch)
		# Cumeeira.
		_put(_beam_inst, rot, pos, Vector3(0.0, hh + ridge + 0.10, 0.0), Vector3(0.26, 0.20, d + 0.88), timber)

		# Empenas triangulares de reboco, rentes às paredes e encaixadas no telhado.
		var gw := w * 0.99
		var gh := ridge
		var gm := Transform3D(rot * Basis.from_scale(Vector3(gw, gh, 0.14)), pos + rot * Vector3(0.0, hh + gh * 0.5, d * 0.5 - 0.07))
		_gable_inst.append({"t": gm, "c": wall_col})
		var gm2 := Transform3D(rot * Basis.from_scale(Vector3(gw, gh, 0.14)), pos + rot * Vector3(0.0, hh + gh * 0.5, -d * 0.5 + 0.07))
		_gable_inst.append({"t": gm2, "c": wall_col})
		# Viga vertical da empena da frente.
		_put(_beam_inst, rot, pos, Vector3(0.0, hh + gh * 0.40, d * 0.5 + 0.02), Vector3(0.2, gh * 0.72, 0.10), timber)

		# Enxaimel: cantos, faixas e travessas (sem escoras sobre as janelas).
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_put(_beam_inst, rot, pos, Vector3(sx * (w * 0.5 - 0.02), hh * 0.5, sz * (d * 0.5 - 0.02)), Vector3(0.22, hh, 0.22), timber)
		for sz in [-1.0, 1.0]:
			_put(_beam_inst, rot, pos, Vector3(0.0, hh * 0.42, sz * (d * 0.5 + 0.02)), Vector3(w + 0.10, 0.17, 0.10), timber)
		for f in range(1, floors):
			var fy := hh * float(f) / float(floors)
			for sz in [-1.0, 1.0]:
				_put(_beam_inst, rot, pos, Vector3(0.0, fy, sz * (d * 0.5 + 0.03)), Vector3(w + 0.14, 0.20, 0.12), trim_col)
			for sx in [-1.0, 1.0]:
				_put(_beam_inst, rot, pos, Vector3(sx * (w * 0.5 + 0.03), fy, 0.0), Vector3(0.12, 0.20, d + 0.14), trim_col)
		# Topo das paredes com a cor do acabamento do reino.
		for sz in [-1.0, 1.0]:
			_put(_beam_inst, rot, pos, Vector3(0.0, hh - 0.09, sz * (d * 0.5 + 0.03)), Vector3(w + 0.14, 0.18, 0.12), trim_col)

		# Porta na frente, com moldura e batente.
		var per_h := hh / float(floors)
		var door_h := minf(2.55, hh - plinth - 0.7)
		var door_z := d * 0.5 + 0.06
		_put(_door_inst, rot, pos, Vector3(0.0, plinth + door_h * 0.5, door_z), Vector3(1.45, door_h, 0.16), DOOR)
		for sx in [-1.0, 1.0]:
			_put(_beam_inst, rot, pos, Vector3(sx * 0.80, plinth + (door_h + 0.1) * 0.5, d * 0.5 + 0.04), Vector3(0.18, door_h + 0.1, 0.14), timber)
		_put(_beam_inst, rot, pos, Vector3(0.0, plinth + door_h + 0.14, d * 0.5 + 0.05), Vector3(1.86, 0.20, 0.16), timber)

		# Patamar de pedra na frente: base do alpendre, desce até o chão.
		var stoop_top := 0.14
		var stoop_depth := 1.75
		var stoop_bot := -(foot + 0.5)
		_put(_base_inst, rot, pos, Vector3(0.0, (stoop_top + stoop_bot) * 0.5, d * 0.5 + stoop_depth * 0.5 - 0.1), Vector3(2.7, stoop_top - stoop_bot, stoop_depth), Color(0.62, 0.60, 0.56))

		# Alpendre sobre a porta: telhadinho encostado na parede, acima das janelas.
		var win_y := 0.55 + per_h * 0.52
		var win_top := win_y + 0.61
		var porch_tilt := 0.20
		var porch_d := 1.70
		var porch_w := 2.70
		var roof_at_wall := win_top + 0.28
		var porch_z := d * 0.5 + porch_d * 0.5 * cos(porch_tilt) - 0.06
		var porch_y := roof_at_wall - porch_d * 0.5 * sin(porch_tilt)
		_put(roof_arr, rot, pos, Vector3(0.0, porch_y, porch_z), Vector3(porch_w, 0.15, porch_d), roof_col, 0.0, porch_tilt)
		var post_z := d * 0.5 + 1.38
		var post_top := roof_at_wall - 1.38 * tan(porch_tilt) - 0.08
		var post_h := post_top - stoop_top
		for sx in [-1.0, 1.0]:
			_put(_beam_inst, rot, pos, Vector3(sx * 1.15, stoop_top + post_h * 0.5, post_z), Vector3(0.16, post_h, 0.16), timber)

		# Janelas: frente (uma de cada lado da porta) e lateral, por andar.
		for f in range(floors):
			var wy := 0.55 + per_h * (float(f) + 0.52)
			for sx in [-1.0, 1.0]:
				var wx: float = sx * w * 0.29
				_put(_beam_inst, rot, pos, Vector3(wx, wy, d * 0.5 + 0.02), Vector3(1.06, 1.22, 0.10), timber)
				_put(_win_inst, rot, pos, Vector3(wx, wy, d * 0.5 + 0.06), Vector3(0.78, 0.92, 0.08), Color(1.0, 0.86, 0.58))
				_put(_beam_inst, rot, pos, Vector3(wx, wy, d * 0.5 + 0.11), Vector3(0.055, 0.92, 0.05), timber)
				_put(_beam_inst, rot, pos, Vector3(wx, wy, d * 0.5 + 0.11), Vector3(0.78, 0.055, 0.05), timber)
				if f == 0:
					for sh in [-1.0, 1.0]:
						_put(_beam_inst, rot, pos, Vector3(wx + sh * 0.68, wy, d * 0.5 + 0.03), Vector3(0.32, 1.16, 0.07), SHUTTER)
			# Janela da lateral (+X), como no Web.
			_put(_beam_inst, rot, pos, Vector3(w * 0.5 + 0.02, wy, 0.0), Vector3(0.10, 1.22, 1.06), timber)
			_put(_win_inst, rot, pos, Vector3(w * 0.5 + 0.06, wy, 0.0), Vector3(0.08, 0.92, 0.78), Color(1.0, 0.86, 0.58))

		# Chaminé: corpo enterrado no telhado e tampa apoiada.
		var chim_x := w * 0.28
		var chim_z := -d * 0.15
		var roof_y := hh + ridge * (1.0 - absf(chim_x) / half)
		_put(_chim_inst, rot, pos, Vector3(chim_x, roof_y + 0.55, chim_z), Vector3(0.62, 2.2, 0.62), Color(0.55, 0.53, 0.50))
		_put(_base_inst, rot, pos, Vector3(chim_x, roof_y + 1.72, chim_z), Vector3(0.82, 0.18, 0.82), Color(0.66, 0.64, 0.60))

		# Flores na janela da frente (quando o reino tem flores).
		if bool(h["flowers"]) and rng.randf() < 0.7:
			var fx := -w * 0.29
			var sill_y := win_y - 0.68
			_put(_beam_inst, rot, pos, Vector3(fx, sill_y, d * 0.5 + 0.17), Vector3(1.0, 0.22, 0.30), timber)
			for k in range(4):
				var ox := fx - 0.36 + float(k) * 0.24
				var col: Color = FLOWER_COLS[rng.randi_range(0, FLOWER_COLS.size() - 1)]
				_put(_flower_inst, rot, pos, Vector3(ox, sill_y + 0.22, d * 0.5 + 0.17), Vector3(0.20, 0.20, 0.20), col)
				_put(_flower_inst, rot, pos, Vector3(ox + 0.05, sill_y + 0.12, d * 0.5 + 0.17), Vector3(0.18, 0.14, 0.18), Color(0.28, 0.55, 0.26))

		# Colisão da casa inteira (parede + telhado + fundação).
		var body := StaticBody3D.new()
		var shape_node := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		var col_top: float = hh + ridge * 0.7
		var col_bot: float = -(foot + 0.6)
		var col_h: float = col_top - col_bot
		box_shape.size = Vector3(w + 0.5, col_h, d + 0.5)
		shape_node.shape = box_shape
		shape_node.position = pos + Vector3(0.0, (col_top + col_bot) * 0.5, 0.0)
		shape_node.rotation = Vector3(0.0, float(h["ry"]), 0.0)
		body.add_child(shape_node)
		add_child(body)

	_build_multis(pbr)
	_build_lamps()


func _build_multis(pbr) -> void:
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	# Paredes e empenas de reboco.
	var wall_mesh := unit.duplicate() as BoxMesh
	wall_mesh.material = pbr.plaster_material()
	_multi(wall_mesh, _wall_inst, true, "Walls")
	var gable := PrismMesh.new()
	gable.size = Vector3.ONE
	gable.material = pbr.plaster_material()
	_multi(gable, _gable_inst, true, "Gables")
	# Telhado de telha/ardósia e telhado de palha.
	var roof_mesh := unit.duplicate() as BoxMesh
	roof_mesh.material = pbr.roof_material()
	_multi(roof_mesh, _roof_inst, true, "Roofs")
	var thatch_mesh := unit.duplicate() as BoxMesh
	thatch_mesh.material = pbr.thatch_material()
	_multi(thatch_mesh, _thatch_inst, true, "Thatch")
	# Fundação, degrau, chaminé e tampa: pedra.
	var base_mesh := unit.duplicate() as BoxMesh
	base_mesh.material = pbr.stone_material()
	_multi(base_mesh, _base_inst, true, "Bases")
	var chim_mesh := unit.duplicate() as BoxMesh
	chim_mesh.material = pbr.stone_material()
	_multi(chim_mesh, _chim_inst, true, "Chimneys")
	# Vigas, caixilhos, venezianas, cumeeira e floreira: madeira tingida.
	var beam_mesh := unit.duplicate() as BoxMesh
	beam_mesh.material = pbr.planks_material()
	_multi(beam_mesh, _beam_inst, true, "Beams")
	# Portas.
	var door_mat := StandardMaterial3D.new()
	door_mat.vertex_color_use_as_albedo = true
	door_mat.vertex_color_is_srgb = true
	door_mat.roughness = 0.8
	var door_mesh := unit.duplicate() as BoxMesh
	door_mesh.material = door_mat
	_multi(door_mesh, _door_inst, true, "Doors")
	# Janelas que brilham à noite (luz baixa: o brilho da tela é mínimo).
	var win_mat := StandardMaterial3D.new()
	win_mat.vertex_color_use_as_albedo = true
	win_mat.vertex_color_is_srgb = true
	win_mat.roughness = 0.35
	win_mat.emission_enabled = true
	win_mat.emission = Color(1.0, 0.78, 0.42)
	win_mat.emission_energy_multiplier = 0.75
	var win_mesh := unit.duplicate() as BoxMesh
	win_mesh.material = win_mat
	_multi(win_mesh, _win_inst, true, "Windows")
	# Flores (esferas pequenas).
	if _flower_inst.size() > 0:
		var sphere := SphereMesh.new()
		sphere.radius = 0.5
		sphere.height = 1.0
		sphere.radial_segments = 6
		sphere.rings = 3
		var fmat := StandardMaterial3D.new()
		fmat.vertex_color_use_as_albedo = true
		fmat.vertex_color_is_srgb = true
		fmat.roughness = 0.85
		sphere.material = fmat
		_multi(sphere, _flower_inst, true, "Flowers")


func _multi(mesh: Mesh, arr: Array, colors: bool, node_name: String) -> void:
	if arr.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = mesh
	mm.instance_count = arr.size()
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	add_child(mmi)
	for i in range(arr.size()):
		var e: Dictionary = arr[i]
		mm.set_instance_transform(i, e["t"])
		if colors:
			mm.set_instance_color(i, e["c"])


# Lampiões: poste, lanterna e luz real.
func _build_lamps() -> void:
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
	glow_mat.emission_energy_multiplier = 1.6
	glow_mat.roughness = 0.35
	lantern.material = glow_mat

	var lc := _lamp_spots.size()
	var day = get_parent().get_node_or_null("DayCycle")
	var lamps_mm: MultiMesh = null
	var glow_mm: MultiMesh = null
	if lc > 0:
		lamps_mm = _new_multi(post, lc, false)
		glow_mm = _new_multi(lantern, lc, false)
	for i in range(lc):
		var l: Dictionary = _lamp_spots[i]
		var lp := Vector3(float(l["x"]), float(l["y"]), float(l["z"]))
		lamps_mm.set_instance_transform(i, Transform3D(Basis(), lp + Vector3(0.0, 1.7, 0.0)))
		glow_mm.set_instance_transform(i, Transform3D(Basis(), lp + Vector3(0.0, 3.62, 0.0)))

		var light := OmniLight3D.new()
		light.position = lp + Vector3(0.0, 3.5, 0.0)
		light.light_color = Color(1.0, 0.74, 0.44)
		light.omni_range = 18.0
		light.omni_attenuation = 1.3
		light.shadow_enabled = false
		light.light_specular = 0.35
		add_child(light)
		if day != null and day.has_method("register_lamp"):
			day.register_lamp(light, 3.0)

		var post_body := StaticBody3D.new()
		var post_shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.22
		cyl.height = 3.4
		post_shape.shape = cyl
		post_body.position = lp + Vector3(0.0, 1.7, 0.0)
		post_body.add_child(post_shape)
		add_child(post_body)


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
