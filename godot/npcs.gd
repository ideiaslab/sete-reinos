extends Node3D

# Moradores das vilas. Cada um tem um nome e falas do seu reino.

const PEOPLE := {
	"Guilherme": [
		{"name": "Bruna", "role": "guarda", "lines": [
			"As montanhas de Guilherme são frias. Vista um casaco antes de subir.",
			"Já vi o sol nascer atrás daquele pico. Vale a caminhada.",
			"Se ouvir um urso, não corra. Ande de lado, devagar.",
		]},
		{"name": "Tomé", "role": "ferreiro", "lines": [
			"Meu martelo é velho, mas não falha.",
			"Todo viajante precisa de um machado bom. Ou de braços fortes.",
			"O minério vem do norte. A estrada é longa.",
		]},
	],
	"Lincoln": [
		{"name": "Fênix", "role": "aprendiz de mago", "lines": [
			"Estou aprendendo a acender uma vela sem fósforo. Ainda queimo a mesa.",
			"Lincoln tem muitas cores no céu ao entardecer.",
			"A magia do reino vem das raízes das árvores antigas.",
		]},
		{"name": "Aurora", "role": "padeira", "lines": [
			"O pão sai do forno ao amanhecer. Chegue cedo.",
			"Farinha, água e paciência. É só isso.",
			"Os campos de Lincoln dão o melhor trigo do continente.",
		]},
	],
	"Taracha": [
		{"name": "Iara", "role": "curandeira", "lines": [
			"A selva dá remédio e veneno. A diferença é a dose.",
			"Não pise nas raízes grossas depois da chuva.",
			"Taracha é verde o ano inteiro. Nunca vi neve aqui.",
		]},
		{"name": "Caio", "role": "caçador", "lines": [
			"Rastro fresco, pegada funda. O javali passou por aqui.",
			"Na selva, o barulho é seu maior inimigo.",
			"As árvores daqui são as mais altas dos sete reinos.",
		]},
	],
	"Tadeu": [
		{"name": "Rui", "role": "lavrador", "lines": [
			"Esta planície é lisa como mesa. Dá para ver longe.",
			"Arado hoje, colheita amanhã. Devagar se faz.",
			"O reino de Tadeu alimenta metade do continente.",
		]},
		{"name": "Nina", "role": "pastora", "lines": [
			"As ovelhas somem no mato. Depois voltam sozinhas.",
			"O vento aqui é constante. Bom para moinho, ruim para chapéu.",
			"Se achar um sino perdido, é meu.",
		]},
	],
	"Matheus": [
		{"name": "Davi", "role": "sábio", "lines": [
			"Sete reinos, sete cristais. Um para cada povo.",
			"O tempo aqui passa devagar, como quem lê um livro grosso.",
			"Matheus guarda os mapas antigos. Alguns mentem de propósito.",
		]},
		{"name": "Lia", "role": "mensageira", "lines": [
			"Levo cartas entre reinos. Já cruzei o continente nove vezes.",
			"Notícia boa viaja rápido. Notícia ruim, mais ainda.",
			"Se precisar de um recado, fale comigo antes do meio-dia.",
		]},
	],
	"Isaac": [
		{"name": "Otto", "role": "pedreiro", "lines": [
			"Pedra boa não racha com o frio. Esta é boa.",
			"As casas de Isaac duram mais que as pessoas.",
			"O mar fica logo ali. A maresia come o ferro.",
		]},
		{"name": "Clara", "role": "pescadora", "lines": [
			"Hoje o mar está manso. Amanhã, quem sabe.",
			"Peixe fresco, direto do barco. Quer um?",
			"Isaac tem areia clara e água fria.",
		]},
	],
	"Silas": [
		{"name": "Vera", "role": "guarda-costeira", "lines": [
			"O farol de Silas nunca apagou. Nem na tempestade.",
			"Barco que passa daqui não volta. Sei disso.",
			"A água de Silas é verde como vidro.",
		]},
		{"name": "Ícaro", "role": "navegador", "lines": [
			"Meço o céu pelas estrelas. Nunca errei por muito.",
			"As ilhas ao sul não estão em mapa nenhum.",
			"Quer aprender a ler o vento? Comece pelo cheiro.",
		]},
	],
}

var terrain: Node3D
var rng := RandomNumberGenerator.new()
var _npcs: Array = []


func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain")
	if terrain == null:
		return
	rng.seed = 777
	_spawn_people()


func _spawn_people() -> void:
	for region in terrain.REGIONS:
		var region_name: String = region["name"]
		var people: Array = PEOPLE.get(region_name, [])
		var center: Vector2 = terrain.CENTERS[region_name]
		for i in range(people.size()):
			var data: Dictionary = people[i]
			var a := rng.randf_range(0.0, TAU)
			var r := rng.randf_range(14.0, 30.0)
			var x := center.x + cos(a) * r
			var z := center.y + sin(a) * r
			var y: float = terrain.terrain_height(x, z)
			if y < 1.4:
				x = center.x + 8.0
				z = center.y + 8.0
				y = terrain.terrain_height(x, z)
			var npc := _make_npc(data, region["ground"], Vector3(x, y, z))
			npc.set_meta("region", region_name)
			_npcs.append(npc)


func _make_npc(data: Dictionary, ground: Color, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = String(data["name"])
	root.position = pos
	root.add_to_group("npc")

	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.36
	body_mesh.height = 1.5
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = ground.lightened(0.25)
	body_mat.roughness = 0.9
	body_mesh.material = body_mat
	var body := MeshInstance3D.new()
	body.mesh = body_mesh
	body.position = Vector3(0.0, 0.95, 0.0)
	root.add_child(body)

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.26
	head_mesh.height = 0.52
	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(0.86, 0.70, 0.58)
	head_mesh.material = head_mat
	var head := MeshInstance3D.new()
	head.mesh = head_mesh
	head.position = Vector3(0.0, 1.9, 0.0)
	root.add_child(head)

	var label := Label3D.new()
	label.text = "%s\no %s" % [data["name"], data["role"]]
	label.font_size = 42
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = Color(1.0, 0.97, 0.88)
	label.outline_size = 8
	label.position = Vector3(0.0, 2.5, 0.0)
	root.add_child(label)

	root.set_meta("lines", data["lines"])
	root.set_meta("line_index", rng.randi_range(0, data["lines"].size() - 1))
	add_child(root)
	return root


func nearest(p: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := 5.0
	for n in _npcs:
		if not is_instance_valid(n):
			continue
		var d: float = Vector2(n.position.x - p.x, n.position.z - p.z).length()
		if d < best_d:
			best_d = d
			best = n
	return best


func line_for(npc: Node3D) -> String:
	var lines: Array = npc.get_meta("lines")
	var idx: int = int(npc.get_meta("line_index"))
	npc.set_meta("line_index", (idx + 1) % lines.size())
	return String(lines[idx])
