extends Node3D

# Moradores das vilas. Cada um tem um nome, falas do seu reino, corpo animado
# e anda perto da sua casa. O jogador não atravessa os moradores.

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

const TALK := {
	"Guilherme": [
		{"q0": "Como são estas montanhas?", "a0": "São as mais altas dos Sete Reinos. O gelo do topo não derrete nem no verão.", "q1": "Qual pico devo subir?", "a1": "O Pico do Guilherme. Siga a trilha de pedra e leve botas firmes. O guardião espera perto do cristal, acima da linha das nuvens."},
		{"q0": "O que você faz por aqui?", "a0": "Guio viajantes e recolho lenha antes que a noite esfrie.", "q1": "O que devo levar comigo?", "a1": "Tocha, comida e roupa pesada. O vento da serra corta como faca. Madeira boa tem nos bosques baixos, perto do vale."},
	],
	"Lincoln": [
		{"q0": "Por que o céu daqui é dourado?", "a0": "O sol se põe devagar sobre o planalto. A luz fica presa nas nuvens até a manhã.", "q1": "Posso tocar as nuvens?", "a1": "Elas descem baixo nas manhãs frias. Parecem algodão, mas molham tudo. Por isso a névoa aqui é tão fechada."},
		{"q0": "Como vive o povo de Lincoln?", "a0": "Colhemos trigo, criamos ovelhas e acendemos velas quando o poente chega.", "q1": "Onde acho fibra?", "a1": "Nos capinzais altos, atrás das casas. As ovelhas também dão lã, se você chegar devagar e tosquiar."},
	],
	"Taracha": [
		{"q0": "A água do oásis é segura?", "a0": "É doce e limpa. As runas antigas mantêm a fonte viva.", "q1": "Há tesouros no oásis?", "a1": "Há fragmentos entre as pedras. Siga o brilho dourado e não pise nas bordas, elas cedem."},
		{"q0": "O que planta aqui?", "a0": "Tâmaras, trigo e ervas de cura. A sombra das palmeiras é o nosso mercado.", "q1": "Onde fica o guardião?", "a1": "Perto da fonte grande, do outro lado das pedras com runas. Ele conhece todos os caminhos da selva."},
	],
	"Tadeu": [
		{"q0": "Por que a planície é tão lisa?", "a0": "O vento do mar passou séculos aplainando tudo. Dá para ver um reino inteiro daqui.", "q1": "O que move o moinho?", "a1": "O vento constante. Bom para moinho, ruim para chapéu. O moinho fica perto do centro da vila."},
		{"q0": "Quem cuida dos animais?", "a0": "Nós mesmos. Cada família tem as suas galinhas e as suas ovelhas.", "q1": "Posso usar os animais?", "a1": "Pode. Tosquie as ovelhas para ter fibra, pegue ovos das galinhas e monte um cavalo para andar mais rápido."},
	],
	"Matheus": [
		{"q0": "O que há na torre da biblioteca?", "a0": "Mapas antigos, alguns mentem de propósito. O povo de Matheus guarda as histórias dos sete reinos.", "q1": "Onde ficam os fragmentos?", "a1": "Espalhados pelos sete reinos, três em cada um. Eles brilham dourado e giram sozinhos."},
		{"q0": "Por que o chão é roxo?", "a0": "É a pedra lavanda daqui. As casas usam a mesma cor no telhado.", "q1": "Quem escreve as histórias?", "a1": "Todo morador que fala com você. Pergunte sobre o reino e ouça com atenção."},
	],
	"Isaac": [
		{"q0": "Este mar é calmo?", "a0": "Hoje está manso. Amanhã, quem sabe. A maresia come o ferro das casas.", "q1": "Onde tem barco?", "a1": "Na praia, a oeste da vila. Entre no barco e use o botão de ação para pescar. Para sair, volte perto da areia."},
		{"q0": "De que é feito o arco de pedra?", "a0": "Pedra boa não racha com o frio. As casas de Isaac duram mais que as pessoas.", "q1": "Posso pescar da praia?", "a1": "Pode, sim. Perto da areia aparece a opção PESCAR. Cada peixe vale moedas na loja."},
	],
	"Silas": [
		{"q0": "O farol sempre funcionou?", "a0": "O farol de Silas nunca apagou. Nem na tempestade. O feixe gira a noite inteira.", "q1": "Posso acender o farol?", "a1": "Ele acende sozinho quando o sol se põe. Só não fique olhando fixo para o feixe, dá sono."},
		{"q0": "Como leio o vento?", "a0": "Comece pelo cheiro. Vento do mar traz sal; vento da terra traz mato molhado.", "q1": "O que é a névoa daqui?", "a1": "É a nuvem de chuva passando. Quando ela sobe, a vista fecha e tudo fica borrado."},
	],
}

const HAIR_COLORS := [
	Color(0.16, 0.11, 0.08), Color(0.32, 0.21, 0.12), Color(0.48, 0.36, 0.20),
	Color(0.10, 0.09, 0.09), Color(0.55, 0.42, 0.28), Color(0.38, 0.16, 0.10),
]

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
				y = terrain.height_fast(x, z)
			var npc := _make_npc(data, region["ground"], Vector3(x, y, z))
			npc.set_meta("region", region_name)


func _make_npc(data: Dictionary, ground: Color, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = String(data["name"])
	root.position = pos
	root.add_to_group("npc")

	var body = load("res://humanoid.gd").new()
	body.tunic = ground.lightened(0.18)
	body.pants = Color(0.21, 0.22, 0.27).lerp(ground.darkened(0.3), 0.35)
	body.hair = HAIR_COLORS[rng.randi_range(0, HAIR_COLORS.size() - 1)]
	body.skin = Color(0.86, 0.70, 0.58).lerp(Color(0.62, 0.45, 0.33), rng.randf_range(0.0, 0.7))
	body.build()
	var sc := rng.randf_range(0.92, 1.06)
	body.scale = Vector3(sc, sc, sc)
	root.add_child(body)

	var label := Label3D.new()
	label.text = "%s\no %s" % [data["name"], data["role"]]
	label.font_size = 46
	label.pixel_size = 0.0075
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = Color(1.0, 0.97, 0.88)
	label.outline_size = 14
	label.position = Vector3(0.0, 2.55, 0.0)
	# Perto demais o texto fica gigante: some até a câmera afastar.
	label.visibility_range_begin = 4.2
	label.visibility_range_begin_margin = 0.8
	label.visibility_range_end = 85.0
	label.visibility_range_end_margin = 6.0
	label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	root.add_child(label)

	root.set_meta("lines", data["lines"])
	root.set_meta("role", data["role"])
	root.set_meta("line_index", rng.randi_range(0, data["lines"].size() - 1))
	add_child(root)
	_npcs.append({
		"node": root,
		"body": body,
		"home": pos,
		"target": pos,
		"wait": rng.randf_range(0.5, 5.0),
		"phase": rng.randf_range(0.0, TAU),
		"moving": 0.0,
		"speed": rng.randf_range(1.2, 1.7),
	})
	return root


func _wander_point(home: Vector3) -> Vector3:
	var a := rng.randf_range(0.0, TAU)
	var r := rng.randf_range(4.0, 13.0)
	var x := home.x + cos(a) * r
	var z := home.z + sin(a) * r
	var y: float = terrain.height_fast(x, z)
	if y < 1.2:
		y = home.y
	return Vector3(x, y, z)


func _process(delta: float) -> void:
	for n in _npcs:
		var node: Node3D = n["node"]
		if not is_instance_valid(node):
			continue
		var body = n["body"]
		var wait: float = n["wait"]
		if wait > 0.0:
			n["wait"] = wait - delta
			n["moving"] = move_toward(float(n["moving"]), 0.0, delta * 4.0)
			body.animate(float(n["phase"]), float(n["moving"]), delta)
			continue
		var target: Vector3 = n["target"]
		var to := Vector3(target.x - node.position.x, 0.0, target.z - node.position.z)
		if to.length() < 0.6:
			n["target"] = _wander_point(n["home"])
			n["wait"] = rng.randf_range(2.0, 6.0)
			continue
		var dir := to.normalized()
		var speed: float = n["speed"]
		node.position.x += dir.x * speed * delta
		node.position.z += dir.z * speed * delta
		node.position.y = terrain.height_fast(node.position.x, node.position.z)
		node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.z), clampf(delta * 6.0, 0.0, 1.0))
		n["moving"] = move_toward(float(n["moving"]), 1.0, delta * 4.0)
		n["phase"] = float(n["phase"]) + delta * speed * 4.2
		body.animate(float(n["phase"]), float(n["moving"]), delta)


func talk_branches(region: String) -> Array:
	return TALK.get(region, [])


func nearest(p: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d := 4.6
	for n in _npcs:
		var node: Node3D = n["node"]
		if not is_instance_valid(node):
			continue
		var d: float = Vector2(node.position.x - p.x, node.position.z - p.z).length()
		if d < best_d:
			best_d = d
			best = node
	return best


func line_for(npc: Node3D) -> String:
	var lines: Array = npc.get_meta("lines")
	var idx: int = int(npc.get_meta("line_index"))
	npc.set_meta("line_index", (idx + 1) % lines.size())
	return String(lines[idx])


# O jogador não atravessa os moradores.
func resolve_collision(p: Vector3, radius: float) -> Vector3:
	var out := p
	for n in _npcs:
		var node: Node3D = n["node"]
		if not is_instance_valid(node):
			continue
		var pos: Vector3 = node.position
		if absf(pos.y - p.y) > 3.0:
			continue
		var dx := p.x - pos.x
		var dz := p.z - pos.z
		var rr := 0.42 + radius
		var d2 := dx * dx + dz * dz
		if d2 < rr * rr:
			var d := sqrt(d2)
			if d < 0.001:
				dx = 1.0
				dz = 0.0
				d = 1.0
			out.x = pos.x + dx / d * rr
			out.z = pos.z + dz / d * rr
	return out
