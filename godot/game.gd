extends Node3D

# Cérebro do jogo: salva o progresso, cuida das missões e conquistas, da
# criação de itens, da loja, das conversas, da qualidade gráfica, de dormir,
# de construir fogueira e de viajar entre reinos.

const SAVE_PATH := "user://save.json"
const SAVE_EVERY := 12.0
const REALM_ORDER := ["Guilherme", "Lincoln", "Taracha", "Tadeu", "Matheus", "Isaac", "Silas"]
const QUALITY_NAMES := ["BAIXO", "MÉDIO", "ALTO"]

const RECIPES := [
	{"id": "botas", "name": "Botas de corredor", "need": {"fibra": 3, "madeira": 2}, "effect": "Anda 30% mais rápido.", "price": 22},
	{"id": "cajado", "name": "Cajado de pedra", "need": {"madeira": 2, "pedra": 3}, "effect": "Alcança itens e cristais de mais longe.", "price": 24},
	{"id": "tocha", "name": "Tocha", "need": {"madeira": 1, "fibra": 2}, "effect": "Luz que anda com você.", "price": 16},
	{"id": "machado", "name": "Machado de lenhador", "need": {"madeira": 3, "pedra": 2}, "effect": "Corta árvores. Sem ele, a árvore não cai. Cada árvore dá 3 madeiras.", "price": 20},
	{"id": "picareta", "name": "Picareta de pedra", "need": {"madeira": 2, "fibra": 2}, "effect": "Minera pedra. Sem ela, as pedras do chão não são recolhidas.", "price": 18},
]

const ACH := {
	"firstCrystal": "Primeiro cristal",
	"allCrystals": "Todos os 7 cristais",
	"firstFrag": "Primeiro fragmento",
	"allFrags": "Todos os 21 fragmentos",
	"firstGuardian": "Primeiro guardião",
	"allGuardians": "Todos os 7 guardiões",
	"firstCraft": "Primeiro item criado",
	"allCrafts": "Todos os itens criados",
	"allRealms": "Visitou os 7 reinos",
	"builder": "Primeira construção",
}

const QUESTS := [
	{"id": "q1", "text": "Recolha 5 madeiras", "reward": 8},
	{"id": "q2", "text": "Fale com o guardião de Guilherme", "reward": 12},
	{"id": "q3", "text": "Ache 3 fragmentos", "reward": 10},
	{"id": "q4", "text": "Crie uma tocha", "reward": 10},
	{"id": "q5", "text": "Visite todos os 7 reinos", "reward": 25},
	{"id": "q6", "text": "Corte 3 árvores", "reward": 10},
	{"id": "q7", "text": "Compre algo numa loja", "reward": 8},
]

const RES_LABELS := {"madeira": "Madeira", "pedra": "Pedra", "fibra": "Fibra", "peixe": "Peixe", "ovo": "Ovo"}

var player: CharacterBody3D
var terrain: Node3D
var day: Node
var hud: Control
var touch: Control
var npcs: Node3D
var animals: Node3D
var scenery: Node3D
var pickups: Node3D
var sun: DirectionalLight3D
var low_vision: Control
var guardians: Node3D
var landmarks: Node3D
var castles: Node3D
var port: Node3D
var roads: Node3D
var props: Node3D
var weather: Node3D
var boat: Node3D
var sfx: Node

var crafted := {"botas": false, "cajado": false, "tocha": false, "machado": false, "picareta": false}
var achievements := {}
var quest_done := {}
var visited := {}
var trees_chopped := 0
var shop_bought := 0
var quality := 1
var fires_built := 0
var dev := false

var _save_t := SAVE_EVERY
var _check_t := 0.0
var _fish_cd := 0.0
var _fires: Array = []
var _horse: Node3D = null
var _dlg_actions: Array = []
var _dlg_title := ""
var _dlg_line := ""
var _dlg_npc: Node3D = null
var _dlg_realm := ""


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	terrain = get_node_or_null("Terrain")
	day = get_node_or_null("DayCycle")
	hud = get_node_or_null("HUD/Info")
	touch = get_tree().get_first_node_in_group("touch_controls")
	npcs = get_node_or_null("Npcs")
	animals = get_node_or_null("Animals")
	scenery = get_node_or_null("Scenery")
	pickups = get_node_or_null("Pickups")
	sun = get_node_or_null("Sun") as DirectionalLight3D
	low_vision = get_node_or_null("LowVisionLayer/LowVision")

	guardians = load("res://guardians.gd").new()
	guardians.name = "Guardians"
	add_child(guardians)
	landmarks = load("res://landmarks.gd").new()
	landmarks.name = "Landmarks"
	add_child(landmarks)
	castles = load("res://castles.gd").new()
	castles.name = "Castles"
	add_child(castles)
	port = load("res://port.gd").new()
	port.name = "Port"
	add_child(port)
	weather = load("res://weather.gd").new()
	weather.name = "Weather"
	add_child(weather)
	boat = load("res://boat.gd").new()
	boat.name = "Boat"
	add_child(boat)
	roads = load("res://roads.gd").new()
	roads.name = "Roads"
	add_child(roads)
	props = load("res://props.gd").new()
	props.name = "Props"
	add_child(props)
	sfx = load("res://sfx.gd").new()
	sfx.name = "Sfx"
	add_child(sfx)

	if guardians.has_signal("collected"):
		guardians.collected.connect(_on_gem_collected)
	if player != null:
		player.tree_felled.connect(_on_tree_felled)
		player.stepped.connect(_on_step)
		player.splashed.connect(_on_splash)

	_load()
	_apply_quality()
	if player != null:
		_check_achievements()
	_refresh_quests()
	_save()


func _on_step() -> void:
	if sfx != null:
		sfx.play("step", randf_range(0.88, 1.12))


func _on_splash() -> void:
	if sfx != null:
		sfx.play("splash")


func _on_tree_felled(n: int) -> void:
	trees_chopped += n
	if sfx != null:
		sfx.play("chop", randf_range(0.9, 1.1))


func _process(delta: float) -> void:
	if player == null:
		return
	_fish_cd = maxf(0.0, _fish_cd - delta)
	if day != null and sfx != null:
		sfx.set_rain(float(day.get("rain")))
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = 0.4
		_track_realm()
	_save_t -= delta
	if _save_t <= 0.0:
		_save_t = SAVE_EVERY
		_save()


func _track_realm() -> void:
	if terrain == null:
		return
	var name: String = terrain.region_at(player.global_position.x, player.global_position.z)
	if name == "":
		return
	if not visited.has(name):
		visited[name] = true
		toast("Reino de %s" % name)
		_check_achievements()
		_save()


func toast(text: String) -> void:
	if hud != null and hud.has_method("toast"):
		hud.toast(text)


# ---------- Missões e conquistas ----------
func _quest_met(id: String) -> bool:
	var inv: Dictionary = player.get("inv")
	match id:
		"q1":
			return int(inv.get("madeira", 0)) >= 5
		"q2":
			return guardians != null and guardians.call("is_spoken", "Guilherme")
		"q3":
			return guardians != null and int(guardians.call("count_taken", "fragmento")) >= 3
		"q4":
			return bool(crafted.get("tocha", false))
		"q5":
			return visited.size() >= 7
		"q6":
			return trees_chopped >= 3
		"q7":
			return shop_bought >= 1
	return false


func _refresh_quests() -> void:
	for q in QUESTS:
		var id: String = q["id"]
		if quest_done.has(id):
			continue
		if _quest_met(id):
			quest_done[id] = true
			player.add_coins(int(q["reward"]))
			toast("Missão concluída: %s (+%d moedas)" % [q["text"], int(q["reward"])])
			if sfx != null:
				sfx.play("quest")
			_save()


func _check_achievements() -> void:
	if guardians == null:
		return
	var cr: int = int(guardians.call("count_taken", "cristal"))
	var fr: int = int(guardians.call("count_taken", "fragmento"))
	var spoken := 0
	for r in REALM_ORDER:
		if bool(guardians.call("is_spoken", r)):
			spoken += 1
	if cr >= 1:
		_unlock("firstCrystal")
	if cr >= 7:
		_unlock("allCrystals")
	if fr >= 1:
		_unlock("firstFrag")
	if fr >= 21:
		_unlock("allFrags")
	if spoken >= 1:
		_unlock("firstGuardian")
	if spoken >= 7:
		_unlock("allGuardians")
	var craft_n := 0
	for r in RECIPES:
		if bool(crafted.get(String(r["id"]), false)):
			craft_n += 1
	if craft_n >= 1:
		_unlock("firstCraft")
	if craft_n >= RECIPES.size():
		_unlock("allCrafts")
	if visited.size() >= 7:
		_unlock("allRealms")
	if fires_built >= 1:
		_unlock("builder")


func _unlock(id: String) -> void:
	if bool(achievements.get(id, false)):
		return
	achievements[id] = true
	toast("Conquista: %s" % String(ACH.get(id, id)))
	if sfx != null:
		sfx.play("quest")
	_save()


func _on_gem_collected(kind: String, realm: String) -> void:
	if kind == "cristal":
		player.add_coins(5)
		toast("Cristal de %s recolhido! +5 moedas" % realm)
		if sfx != null:
			sfx.play("quest")
	else:
		player.add_coins(2)
		toast("Fragmento de %s! +2 moedas" % realm)
		if sfx != null:
			sfx.play("coin")
	_check_achievements()
	_save()


func get_quest_lines() -> Array:
	var out: Array = []
	for q in QUESTS:
		out.append({"text": String(q["text"]), "reward": int(q["reward"]), "done": quest_done.has(String(q["id"]))})
	return out


func get_ach_lines() -> Array:
	var out: Array = []
	for k in ACH.keys():
		out.append({"text": String(ACH[k]), "done": bool(achievements.get(k, false))})
	return out


func get_next_quest_text() -> String:
	for q in QUESTS:
		if not quest_done.has(String(q["id"])):
			return "Missão: %s (+%d moedas)" % [String(q["text"]), int(q["reward"])]
	return "Todas as missões concluídas"


func get_recipe_lines() -> Array:
	var out: Array = []
	var inv: Dictionary = player.get("inv")
	for r in RECIPES:
		var need: Dictionary = r["need"]
		var parts: Array = []
		var can := true
		for k in need.keys():
			var n := int(need[k])
			parts.append("%d %s" % [n, String(RES_LABELS.get(k, k)).to_lower()])
			if int(inv.get(k, 0)) < n:
				can = false
		out.append({
			"id": String(r["id"]),
			"name": String(r["name"]),
			"need_text": " + ".join(parts),
			"effect": String(r["effect"]),
			"price": int(r["price"]),
			"done": bool(crafted.get(String(r["id"]), false)),
			"can": can,
		})
	return out


func get_inv_lines() -> Array:
	var inv: Dictionary = player.get("inv")
	var out: Array = []
	for k in RES_LABELS.keys():
		out.append("%s: %d" % [String(RES_LABELS[k]), int(inv.get(k, 0))])
	return out


# ---------- Criar itens e loja ----------
func on_craft(id: String) -> void:
	if bool(crafted.get(id, false)):
		return
	var recipe := {}
	for r in RECIPES:
		if String(r["id"]) == id:
			recipe = r
			break
	if recipe.is_empty():
		return
	var inv: Dictionary = player.get("inv")
	for k in recipe["need"].keys():
		if int(inv.get(k, 0)) < int(recipe["need"][k]):
			toast("Faltam recursos para %s." % String(recipe["name"]))
			if sfx != null:
				sfx.play("error")
			return
	for k in recipe["need"].keys():
		player.add_item(String(k), -int(recipe["need"][k]))
	crafted[id] = true
	toast("Você criou: %s" % String(recipe["name"]))
	if sfx != null:
		sfx.play("craft")
	if id == "tocha":
		player.set("torch_on", true)
	_check_achievements()
	_refresh_quests()
	if hud != null and hud.has_method("refresh_bag"):
		hud.refresh_bag()
	_save()


func on_button(action: String) -> void:
	match action:
		"quality":
			quality = (quality + 1) % 3
			_apply_quality()
			toast("Qualidade gráfica: %s" % QUALITY_NAMES[quality])
			if hud != null and hud.has_method("refresh_buttons"):
				hud.refresh_buttons()
			_save()
		"sleep":
			_do_sleep()
		"build":
			_build_fire()
		"torch":
			if bool(crafted.get("tocha", false)):
				player.set("torch_on", not bool(player.get("torch_on")))
				toast("Tocha %s" % ("acesa" if bool(player.get("torch_on")) else "apagada"))
			else:
				toast("Para a tocha: 1 madeira + 2 fibras (MOCHILA).")
				if sfx != null:
					sfx.play("error")
		"music":
			if sfx != null and sfx.has_method("set_music"):
				sfx.set_music(not sfx.is_music_on())
				if hud != null and hud.has_method("refresh_buttons"):
					hud.refresh_buttons()
		"close_bag":
			if hud != null and hud.has_method("close_bag"):
				hud.close_bag()


func _do_sleep() -> void:
	if day == null or not bool(day.call("is_night")):
		toast("Só dá para dormir à noite.")
		if sfx != null:
			sfx.play("error")
		return
	if bool(player.get("in_boat")) or bool(player.get("riding")):
		toast("Saia do barco ou do cavalo para dormir.")
		return
	day.call("sleep_until_morning")
	if sfx != null:
		sfx.play("sleep")
	toast("Você dormiu até o amanhecer.")
	_save()


func _build_fire() -> void:
	var inv: Dictionary = player.get("inv")
	if int(inv.get("madeira", 0)) < 2:
		toast("Precisa de 2 madeiras para a fogueira.")
		if sfx != null:
			sfx.play("error")
		return
	player.add_item("madeira", -2)
	var fwd: Vector3 = -player.global_transform.basis.z
	var pos: Vector3 = player.global_position + Vector3(fwd.x, 0.0, fwd.z).normalized() * 2.2
	if terrain != null:
		pos.y = terrain.height_fast(pos.x, pos.z)
	var fire := _make_fire(pos)
	add_child(fire)
	_fires.append(fire)
	if _fires.size() > 6:
		var old = _fires.pop_front()
		if old != null and is_instance_valid(old):
			old.queue_free()
	fires_built += 1
	toast("Fogueira acesa!")
	if sfx != null:
		sfx.play("craft")
	_check_achievements()
	_save()


func _make_fire(pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.32, 0.22, 0.14)
	wood.roughness = 0.9
	for i in range(4):
		var log_mesh := BoxMesh.new()
		log_mesh.size = Vector3(0.16, 0.16, 0.9)
		log_mesh.material = wood
		var mi := MeshInstance3D.new()
		mi.mesh = log_mesh
		mi.position = Vector3(0.0, 0.12 + 0.05 * float(i % 2), 0.0)
		mi.rotation = Vector3(0.15, float(i) * PI / 4.0, 0.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	var flame := CylinderMesh.new()
	flame.top_radius = 0.02
	flame.bottom_radius = 0.26
	flame.height = 0.75
	flame.radial_segments = 6
	flame.rings = 1
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1.0, 0.62, 0.22)
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.55, 0.18)
	fm.emission_energy_multiplier = 2.6
	fm.roughness = 0.4
	flame.material = fm
	var fi := MeshInstance3D.new()
	fi.mesh = flame
	fi.position = Vector3(0.0, 0.55, 0.0)
	fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(fi)
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 0.9, 0.0)
	light.light_color = Color(1.0, 0.68, 0.36)
	light.omni_range = 11.0
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	light.light_energy = 2.2
	root.add_child(light)
	return root


# ---------- Qualidade gráfica ----------
func _apply_quality() -> void:
	if sun != null:
		sun.shadow_enabled = quality > 0
		sun.directional_shadow_max_distance = 140.0 if quality == 1 else 230.0
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	# Brilho (bloom) mínimo e fixo em MÉDIO e ALTO, igual de manhã e de noite.
	# Antes o brilho crescia à noite e embaçava lampiões, janelas e a lua.
	var world_env := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_env != null and world_env.environment != null:
		var e := world_env.environment
		e.glow_enabled = quality >= 1
		e.glow_intensity = 0.12
		e.glow_strength = 0.18
		e.glow_bloom = 0.0
		e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		e.glow_hdr_threshold = 1.35
	# O desfoque de tela cheia (low vision) deixava o jogo borrado nas qualidades
	# MÉDIO e ALTO. Fica sempre desligado: a qualidade só muda sombra, brilho e mato.
	if low_vision != null and low_vision.has_method("set_enabled"):
		low_vision.set_enabled(false)
	if scenery != null and scenery.has_method("set_quality"):
		scenery.set_quality(quality)
	if hud != null and hud.has_method("refresh_buttons"):
		hud.refresh_buttons()


func get_quality_label() -> String:
	return "QUALIDADE: %s" % QUALITY_NAMES[quality]


# ---------- Conversas ----------
func _set_dialogue(title: String, text: String, options: Array) -> void:
	_dlg_title = title
	_dlg_actions = []
	var labels: Array = []
	for o in options:
		_dlg_actions.append(o["act"])
		labels.append(String(o["label"]))
	if player != null:
		player.set("dialogue_open", true)
	if hud != null and hud.has_method("show_choices"):
		hud.show_choices(title, text, labels)


func close_dialogue() -> void:
	_dlg_actions = []
	_dlg_npc = null
	if player != null:
		player.set("dialogue_open", false)
	if hud != null and hud.has_method("close_dialogue"):
		hud.close_dialogue()


func on_choice(i: int) -> void:
	if i < 0 or i >= _dlg_actions.size():
		close_dialogue()
		return
	var act: Dictionary = _dlg_actions[i]
	var kind: String = act.get("a", "close")
	match kind:
		"close":
			close_dialogue()
		"npc_branches":
			_show_npc_branches()
		"branch":
			_show_branch(int(act.get("b", 0)))
		"say":
			_set_dialogue(_dlg_title, String(act.get("text", "")), [
				{"label": "Perguntar outra coisa", "act": {"a": "npc_branches"}},
				{"label": "Adeus", "act": {"a": "close"}},
			])
		"npc_again":
			_show_npc_root()
		"shop":
			_show_shop()
		"buy":
			_buy(String(act.get("id", "")))
		"guardian_crystal":
			_show_guardian_crystal()
		"travel_list":
			_show_travel_list()
		"travel":
			var realm: String = act.get("realm", "")
			close_dialogue()
			_teleport(realm)


func _open_npc(npc: Node3D) -> void:
	_dlg_npc = npc
	_dlg_title = "%s, %s" % [String(npc.name), String(npc.get_meta("role", "morador"))]
	_dlg_line = String(npcs.call("line_for", npc))
	_show_npc_root()


func _show_npc_root() -> void:
	if _dlg_npc == null or not is_instance_valid(_dlg_npc):
		close_dialogue()
		return
	_set_dialogue(_dlg_title, _dlg_line, [
		{"label": "Perguntar sobre o reino", "act": {"a": "npc_branches"}},
		{"label": "Comprar", "act": {"a": "shop"}},
		{"label": "Adeus", "act": {"a": "close"}},
	])


func _show_npc_branches() -> void:
	if _dlg_npc == null or not is_instance_valid(_dlg_npc):
		close_dialogue()
		return
	var region: String = String(_dlg_npc.get_meta("region", ""))
	var branches: Array = npcs.call("talk_branches", region)
	var opts: Array = []
	for j in range(branches.size()):
		opts.append({"label": String(branches[j].get("q0", "Perguntar")), "act": {"a": "branch", "b": j}})
	opts.append({"label": "Outra coisa", "act": {"a": "npc_again"}})
	opts.append({"label": "Adeus", "act": {"a": "close"}})
	_set_dialogue(_dlg_title, "O que você quer saber?", opts)


func _show_branch(j: int) -> void:
	if _dlg_npc == null or not is_instance_valid(_dlg_npc):
		close_dialogue()
		return
	var region: String = String(_dlg_npc.get_meta("region", ""))
	var branches: Array = npcs.call("talk_branches", region)
	if j < 0 or j >= branches.size():
		_show_npc_branches()
		return
	var b: Dictionary = branches[j]
	var opts: Array = []
	if String(b.get("q1", "")) != "":
		opts.append({"label": String(b["q1"]), "act": {"a": "say", "text": String(b.get("a1", ""))}})
	opts.append({"label": "Perguntar outra coisa", "act": {"a": "npc_branches"}})
	opts.append({"label": "Adeus", "act": {"a": "close"}})
	_set_dialogue(_dlg_title, String(b.get("a0", "")), opts)


func _show_shop() -> void:
	var opts: Array = []
	for r in RECIPES:
		var id: String = r["id"]
		if bool(crafted.get(id, false)):
			continue
		opts.append({"label": "%s — %d moedas" % [String(r["name"]), int(r["price"])], "act": {"a": "buy", "id": id}})
	opts.append({"label": "Voltar", "act": {"a": "npc_again"}})
	opts.append({"label": "Adeus", "act": {"a": "close"}})
	var title := "Loja"
	if _dlg_npc != null and is_instance_valid(_dlg_npc):
		title = "Loja de %s" % String(_dlg_npc.name)
	if opts.size() == 2:
		_set_dialogue(title, "Tudo em falta? Você já tem todos os itens. Moedas: %d" % int(player.get("coins")), opts)
	else:
		_set_dialogue(title, "Compre com as suas moedas. Moedas: %d" % int(player.get("coins")), opts)


func _buy(id: String) -> void:
	var recipe := {}
	for r in RECIPES:
		if String(r["id"]) == id:
			recipe = r
			break
	if recipe.is_empty() or bool(crafted.get(id, false)):
		_show_shop()
		return
	var price: int = int(recipe["price"])
	if int(player.get("coins")) < price:
		toast("Moedas insuficientes.")
		if sfx != null:
			sfx.play("error")
		_show_shop()
		return
	player.add_coins(-price)
	crafted[id] = true
	shop_bought += 1
	toast("Comprou: %s" % String(recipe["name"]))
	if sfx != null:
		sfx.play("coin")
	if id == "tocha":
		player.set("torch_on", true)
	_check_achievements()
	_refresh_quests()
	_show_shop()


func _open_guardian(node: Node3D) -> void:
	_dlg_realm = String(node.get_meta("realm", ""))
	guardians.call("mark_spoken", _dlg_realm)
	var title := "Guardião de %s" % _dlg_realm
	var taken: bool = bool(guardians.call("crystal_taken", _dlg_realm))
	var text := ""
	if taken:
		text = "Você já tem o cristal de %s. Que ele ilumine a sua estrada." % _dlg_realm
	else:
		text = "Bem-vindo ao reino de %s, viajante. Eu guardo o cristal deste povo." % _dlg_realm
	if sfx != null:
		sfx.play("guardian")
	_set_dialogue(title, text, [
		{"label": "Sobre o cristal", "act": {"a": "guardian_crystal"}},
		{"label": "Viajar para outro reino", "act": {"a": "travel_list"}},
		{"label": "Adeus", "act": {"a": "close"}},
	])
	_check_achievements()
	_save()


func _show_guardian_crystal() -> void:
	var title := "Guardião de %s" % _dlg_realm
	var taken: bool = bool(guardians.call("crystal_taken", _dlg_realm))
	var text := ""
	if taken:
		text = "O cristal de %s já é seu. Ainda faltam os outros seis." % _dlg_realm
	else:
		text = "O cristal de %s brilha azul no pedestal, dentro deste reino. Siga o ponto azul no mapa." % _dlg_realm
		text += " Os fragmentos são dourados e girar sozinhos: três em cada reino."
	_set_dialogue(title, text, [
		{"label": "Viajar para outro reino", "act": {"a": "travel_list"}},
		{"label": "Adeus", "act": {"a": "close"}},
	])


func _show_travel_list() -> void:
	var opts: Array = []
	for r in REALM_ORDER:
		if r == _dlg_realm:
			continue
		opts.append({"label": r, "act": {"a": "travel", "realm": r}})
	opts.append({"label": "Adeus", "act": {"a": "close"}})
	_set_dialogue("Viajar", "Escolha o reino. Você chega ao lado do guardião de lá.", opts)


func _teleport(realm: String) -> void:
	if realm == "" or terrain == null:
		return
	if bool(player.get("in_boat")):
		_exit_boat_silent()
	if bool(player.get("riding")):
		_dismount_horse()
	var tp: Vector3 = guardians.call("teleport_point", realm)
	if tp == Vector3.ZERO:
		return
	player.global_position = tp
	player.velocity = Vector3.ZERO
	_dlg_realm = realm
	if sfx != null:
		sfx.play("teleport")
	toast("Você chegou ao reino de %s" % realm)
	_track_realm()
	_save()


# ---------- Ações do botão ----------
func do_action(kind: String, target: Node3D) -> void:
	match kind:
		"npc":
			if target != null and is_instance_valid(target):
				_open_npc(target)
		"guardian":
			if target != null and is_instance_valid(target):
				_open_guardian(target)
		"sheep":
			if animals != null and bool(animals.call("shear", player.global_position, 3.8)):
				player.add_item("fibra", 1)
				toast("Você tosquiou a ovelha: +1 fibra")
				if sfx != null:
					sfx.play("pickup")
			else:
				toast("A ovelha já está tosquiada. Espere um pouco.")
		"chicken":
			if animals != null and bool(animals.call("take_egg", player.global_position, 3.4)):
				player.add_item("ovo", 1)
				toast("Você achou um ovo: +1 ovo")
				if sfx != null:
					sfx.play("pickup")
			else:
				toast("A galinha ainda não botou outro ovo.")
		"horse":
			var horse: Node3D = null
			if animals != null:
				horse = animals.call("mount_near", player.global_position, 3.8)
			if horse != null:
				_mount_horse(horse)
		"dismount":
			_dismount_horse()
		"enter_boat":
			if boat != null and not bool(player.get("in_boat")):
				if bool(player.get("riding")):
					_dismount_horse()
				player.call("set_in_boat", true)
				boat.call("enter", player)
				if sfx != null:
					sfx.play("splash")
				toast("No barco: o botão PESCAR pega peixe. Volte à areia para sair.")
		"fish":
			_fish()
		"boat_action":
			if bool(player.get("in_boat")):
				if String(player.get("action_label")) == "SAIR":
					_exit_boat()
				else:
					_fish()
		"need_machado":
			toast("Precisa de um machado para cortar árvores. Crie na MOCHILA (3 madeira + 2 pedra) ou compre na loja.")
			if sfx != null:
				sfx.play("error")
		"need_picareta":
			toast("Precisa de uma picareta para minerar pedra. Crie na MOCHILA (2 madeira + 2 fibra) ou compre na loja.")
			if sfx != null:
				sfx.play("error")


func _fish() -> void:
	if _fish_cd > 0.0:
		return
	_fish_cd = 2.5
	player.add_item("peixe", 1)
	toast("Pescou um peixe: +1 peixe")
	if sfx != null:
		sfx.play("fish")


func _exit_boat() -> void:
	if not bool(player.get("in_boat")) or terrain == null:
		return
	if _exit_boat_silent():
		toast("Você saiu do barco.")
		if sfx != null:
			sfx.play("splash")


func _exit_boat_silent() -> bool:
	var p: Vector3 = player.global_position
	for r: float in [1.6, 2.6, 3.8, 5.2]:
		for i in range(16):
			var a := float(i) * TAU / 16.0
			var x := p.x + cos(a) * r
			var z := p.z + sin(a) * r
			if terrain.height_fast(x, z) >= 0.78:
				player.call("set_in_boat", false)
				player.global_position = Vector3(x, terrain.height_fast(x, z) + 0.9, z)
				player.velocity = Vector3.ZERO
				if boat != null:
					boat.call("leave")
				return true
	if not bool(player.get("in_boat")):
		return true
	toast("Vá para perto da areia para sair do barco.")
	return false


func _mount_horse(horse: Node3D) -> void:
	_horse = horse
	if animals != null:
		animals.call("set_mounted", horse, true)
	if horse.get_parent() != null:
		horse.get_parent().remove_child(horse)
	player.add_child(horse)
	horse.position = Vector3(0.0, 0.0, 0.02)
	horse.rotation = Vector3.ZERO
	player.call("set_riding", horse)
	_force_horse_visible(horse)
	if sfx != null:
		sfx.play("pickup")
	toast("Montou no cavalo. O botão DESCER desce.")


func _force_horse_visible(horse: Node3D) -> void:
	horse.visible = true
	for c in horse.get_children():
		if c is MeshInstance3D or c is Node3D:
			c.visible = true


func _dismount_horse() -> void:
	if _horse == null or not is_instance_valid(_horse):
		player.call("set_riding", null)
		_horse = null
		return
	var horse := _horse
	_horse = null
	if animals != null:
		animals.call("set_mounted", horse, false)
	if horse.get_parent() != null:
		horse.get_parent().remove_child(horse)
	animals.add_child(horse)
	var right: Vector3 = player.global_transform.basis.x
	horse.global_position = player.global_position + right * 2.4 + Vector3(0.0, 0.2, 0.0)
	horse.rotation = Vector3.ZERO
	player.call("set_riding", null)


# ---------- Salvar e carregar ----------
func _save() -> void:
	if dev:
		return
	var data := {
		"version": 8,
		"phase": day.phase if day != null else 0.3,
		"crafted": crafted,
		"achievements": achievements,
		"quest_done": quest_done,
		"visited": visited,
		"trees_chopped": trees_chopped,
		"shop_bought": shop_bought,
		"quality": quality,
		"fires_built": fires_built,
		"guardians": guardians.call("get_state") if guardians != null else {},
		"player": player.call("gather_state") if player != null else {},
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
		f.close()


func _load() -> void:
	if dev or not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	if day != null:
		day.phase = clampf(float(data.get("phase", 0.30)), 0.0, 0.999)
	var cr: Dictionary = data.get("crafted", {})
	for k in crafted.keys():
		crafted[k] = bool(cr.get(k, false))
	var ach: Dictionary = data.get("achievements", {})
	for k in ach.keys():
		achievements[String(k)] = bool(ach[k])
	var qd: Dictionary = data.get("quest_done", {})
	for k in qd.keys():
		quest_done[String(k)] = bool(qd[k])
	var vis: Dictionary = data.get("visited", {})
	for k in vis.keys():
		visited[String(k)] = bool(vis[k])
	trees_chopped = int(data.get("trees_chopped", 0))
	shop_bought = int(data.get("shop_bought", 0))
	fires_built = int(data.get("fires_built", 0))
	quality = clampi(int(data.get("quality", 1)), 0, 2)
	if guardians != null and data.has("guardians"):
		guardians.call("set_state", data["guardians"])
	if player != null and data.has("player"):
		player.call("apply_state", data["player"])
