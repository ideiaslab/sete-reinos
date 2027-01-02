extends Control

# HUD: reino, relógio, itens, minimapa com marcadores, avisos (toasts),
# botões (mochila, dormir, fogueira, tocha, qualidade, som) e o painel de
# conversa com escolhas.

const MAP_W := 210.0
const MAP_H := 120.0

var player: Node3D
var terrain: Node3D
var day: Node
var touch: Node
var game: Node

var _panel: PanelContainer
var _title: Label
var _text: Label
var _opt_box: VBoxContainer
var _bag: PanelContainer
var _bag_content: VBoxContainer
var _bag_open := false
var _btn_quality: Button
var _btn_diag: Button
var _diag: Control
var _btn_torch: Button
var _btn_music: Button
var _btn_menu: Button
var _actions_box: VBoxContainer
var _btn_dormir: Button
var _btn_fire: Button
var _btn_bag: Button
var _toasts: Array = []
var _ui_t := 0.0
var _map_min := Vector2.ZERO
var _map_size := Vector2.ONE
var _map_pos := Vector2.ZERO
var _redraw := 0.0
var _connected := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	game = get_parent().get_parent()
	terrain = game.get_node_or_null("Terrain")
	day = game.get_node_or_null("DayCycle")
	_build_panel()
	_build_buttons()
	_build_bag()
	_diag = load("res://diag.gd").new()
	_diag.name = "Diag"
	add_child(_diag)
	_diag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_diag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	if terrain != null:
		_compute_map_rect()


func _compute_map_rect() -> void:
	var mn: Vector2 = terrain.CONTINENT[0]
	var mx: Vector2 = terrain.CONTINENT[0]
	for p in terrain.CONTINENT:
		mn = Vector2(minf(mn.x, p.x), minf(mn.y, p.y))
		mx = Vector2(maxf(mx.x, p.x), maxf(mx.y, p.y))
	_map_min = mn
	_map_size = mx - mn


# ---------- Estilo ----------
func _style_button(btn: Button, font_size: int = 15) -> void:
	btn.add_theme_font_size_override("font_size", font_size)
	btn.focus_mode = Control.FOCUS_NONE
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.06, 0.08, 0.12, 0.70)
	normal.set_corner_radius_all(12)
	normal.content_margin_left = 12.0
	normal.content_margin_right = 12.0
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color(0.12, 0.16, 0.24, 0.85)
	hover.set_corner_radius_all(12)
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.20, 0.26, 0.36, 0.95)
	pressed.set_corner_radius_all(12)
	var disabled := StyleBoxFlat.new()
	disabled.bg_color = Color(0.10, 0.12, 0.14, 0.60)
	disabled.set_corner_radius_all(12)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", Color(0.95, 0.95, 0.97))
	btn.add_theme_color_override("font_disabled_color", Color(0.6, 0.62, 0.66))


# ---------- Painel de conversa ----------
func _build_panel() -> void:
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.08, 0.90)
	style.set_corner_radius_all(14)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	_panel.add_theme_stylebox_override("panel", style)
	_panel.anchor_left = 0.10
	_panel.anchor_right = 0.90
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_top = -252.0
	_panel.offset_bottom = -150.0
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_panel.add_child(col)

	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 21)
	_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.62))
	col.add_child(_title)

	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 16)
	_text.add_theme_color_override("font_color", Color(0.93, 0.94, 0.96))
	col.add_child(_text)

	_opt_box = VBoxContainer.new()
	_opt_box.add_theme_constant_override("separation", 5)
	col.add_child(_opt_box)

	_panel.hide()


func _layout_dialogue(option_count: int) -> void:
	if option_count <= 0:
		_panel.offset_top = -252.0
		_panel.offset_bottom = -150.0
	else:
		var h := 122.0 + float(option_count) * 46.0
		_panel.offset_top = -150.0 - h
		_panel.offset_bottom = -150.0


func _clear_options() -> void:
	for c in _opt_box.get_children():
		_opt_box.remove_child(c)
		c.queue_free()


func _close_panel() -> void:
	if game != null and game.has_method("close_dialogue"):
		game.call("close_dialogue")
	else:
		_panel.hide()


func close_dialogue() -> void:
	_panel.hide()
	_clear_options()


func show_dialogue(title: String, text: String) -> void:
	show_choices(title, text, [])


func show_choices(title: String, text: String, labels: Array) -> void:
	_title.text = title
	_text.text = text
	_clear_options()
	if labels.size() == 0:
		var close := Button.new()
		close.text = "FECHAR"
		close.custom_minimum_size = Vector2(0.0, 40.0)
		_style_button(close, 16)
		close.pressed.connect(_close_panel)
		_opt_box.add_child(close)
	else:
		for i in range(labels.size()):
			var b := Button.new()
			b.text = String(labels[i])
			b.custom_minimum_size = Vector2(0.0, 40.0)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			_style_button(b, 16)
			b.pressed.connect(_on_option.bind(i))
			_opt_box.add_child(b)
	_layout_dialogue(labels.size())
	_panel.show()


func _on_option(i: int) -> void:
	if game != null and game.has_method("on_choice"):
		game.call("on_choice", i)


# ---------- Botões do HUD ----------
# Botões: só MOCHILA e MENU ficam à vista; o resto abre no MENU para
# o lado esquerdo não ocupar meia tela.
func _build_buttons() -> void:
	var box := VBoxContainer.new()
	box.name = "Buttons"
	box.position = Vector2(20.0, 166.0)
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

	_btn_bag = _add_button(box, "MOCHILA", "bag")
	_btn_menu = _add_button(box, "MENU", "menu")

	_actions_box = VBoxContainer.new()
	_actions_box.name = "Actions"
	_actions_box.position = Vector2(20.0, 252.0)
	_actions_box.add_theme_constant_override("separation", 6)
	_actions_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_actions_box)
	_btn_dormir = _add_button(_actions_box, "DORMIR", "sleep")
	_btn_fire = _add_button(_actions_box, "FOGUEIRA", "build")
	_btn_torch = _add_button(_actions_box, "TOCHA", "torch")
	_btn_quality = _add_button(_actions_box, "QUALIDADE", "quality")
	_btn_diag = _add_button(_actions_box, "DIAGNÓSTICO", "diag")
	_btn_music = _add_button(_actions_box, "SOM", "music")
	_actions_box.hide()
	refresh_buttons()


func _add_button(box: VBoxContainer, text: String, action: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(170.0, 36.0)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_style_button(b, 13)
	b.pressed.connect(_on_hud_button.bind(action))
	box.add_child(b)
	return b


func _on_hud_button(action: String) -> void:
	if action == "bag":
		if _bag_open:
			close_bag()
		else:
			open_bag()
		return
	if action == "menu":
		_actions_box.visible = not _actions_box.visible
		if _btn_menu != null:
			_btn_menu.text = "FECHAR MENU" if _actions_box.visible else "MENU"
		return
	if action == "diag":
		if _diag != null:
			var on := not bool(_diag.call("is_active"))
			_diag.call("set_active", on)
			if _btn_diag != null:
				_btn_diag.text = "DIAGNÓSTICO: LIGADO" if on else "DIAGNÓSTICO"
		return
	if game != null and game.has_method("on_button"):
		game.call("on_button", action)


func refresh_buttons() -> void:
	if game == null:
		return
	if _btn_quality != null and game.has_method("get_quality_label"):
		_btn_quality.text = String(game.call("get_quality_label"))
	if _btn_torch != null:
		var has_torch := bool(game.get("crafted").get("tocha", false))
		if not has_torch:
			_btn_torch.text = "TOCHA: CRIAR"
		elif player != null and bool(player.get("torch_on")):
			_btn_torch.text = "TOCHA: ACESA"
		else:
			_btn_torch.text = "TOCHA: APAGADA"
	if _btn_music != null:
		var sfx = game.get("sfx")
		if sfx != null and sfx.has_method("is_music_on"):
			_btn_music.text = "SOM: %s" % ("LIGADO" if bool(sfx.call("is_music_on")) else "DESLIGADO")
	if _btn_dormir != null:
		_btn_dormir.text = "DORMIR" if not (day != null and bool(day.call("is_night"))) else "DORMIR (NOITE)"


# ---------- Mochila: recursos, criar, missões, conquistas ----------
func _build_bag() -> void:
	_bag = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.10, 0.95)
	style.set_corner_radius_all(16)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	_bag.add_theme_stylebox_override("panel", style)
	_bag.anchor_left = 0.16
	_bag.anchor_right = 0.84
	_bag.anchor_top = 0.04
	_bag.anchor_bottom = 0.96
	_bag.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bag)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	_bag.add_child(outer)

	var head := HBoxContainer.new()
	outer.add_child(head)
	var title := Label.new()
	title.text = "MOCHILA"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.62))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "FECHAR"
	close.custom_minimum_size = Vector2(120.0, 42.0)
	_style_button(close, 16)
	close.pressed.connect(close_bag)
	head.add_child(close)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)

	_bag_content = VBoxContainer.new()
	_bag_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_content.add_theme_constant_override("separation", 5)
	scroll.add_child(_bag_content)
	_bag.hide()


func open_bag() -> void:
	_bag_open = true
	refresh_bag()
	_bag.show()


func close_bag() -> void:
	_bag_open = false
	_bag.hide()


func _bag_label(text: String, size: int = 15, color: Color = Color(0.92, 0.93, 0.96)) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func refresh_bag() -> void:
	if _bag_content == null or game == null:
		return
	for c in _bag_content.get_children():
		_bag_content.remove_child(c)
		c.queue_free()

	var gold := Color(1.0, 0.86, 0.55)

	_bag_content.add_child(_bag_label("RECURSOS", 18, gold))
	_bag_content.add_child(_bag_label("   ".join(game.call("get_inv_lines")), 15))
	_bag_content.add_child(_bag_label("Moedas: %d" % int(player.get("coins")) if player != null else "", 15))

	_bag_content.add_child(_bag_label("CRIAR", 18, gold))
	for r in game.call("get_recipe_lines"):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var info := _bag_label("%s\n%s\n%s" % [String(r["name"]), String(r["need_text"]), String(r["effect"])], 14)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var b := Button.new()
		b.custom_minimum_size = Vector2(110.0, 40.0)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_style_button(b, 15)
		if bool(r["done"]):
			b.text = "FEITO"
			b.disabled = true
		elif bool(r["can"]):
			b.text = "CRIAR"
			b.pressed.connect(_on_craft.bind(String(r["id"])))
		else:
			b.text = "FALTA"
			b.disabled = true
		row.add_child(b)
		_bag_content.add_child(row)

	_bag_content.add_child(_bag_label("MISSÕES", 18, gold))
	for q in game.call("get_quest_lines"):
		var done := bool(q["done"])
		var t := ("✓ " if done else "○ ") + String(q["text"]) + " (+%d moedas)" % int(q["reward"])
		_bag_content.add_child(_bag_label(t, 14, Color(0.62, 0.92, 0.64) if done else Color(0.92, 0.93, 0.96)))

	_bag_content.add_child(_bag_label("CONQUISTAS", 18, gold))
	for a in game.call("get_ach_lines"):
		var done2 := bool(a["done"])
		var t2 := ("✓ " if done2 else "○ ") + String(a["text"])
		_bag_content.add_child(_bag_label(t2, 14, Color(0.62, 0.92, 0.64) if done2 else Color(0.78, 0.80, 0.84)))


func _on_craft(id: String) -> void:
	if game != null and game.has_method("on_craft"):
		game.call("on_craft", id)


# ---------- Avisos ----------
func toast(text: String) -> void:
	# Não repete o mesmo aviso nem empilha mais de dois.
	for t in _toasts:
		if String(t["text"]) == text:
			t["t"] = 4.5
			queue_redraw()
			return
		# Aviso de qualidade novo substitui o anterior (não mostra dois juntos).
		if text.begins_with("Qualidade gráfica") and String(t["text"]).begins_with("Qualidade gráfica"):
			t["text"] = text
			t["t"] = 4.5
			queue_redraw()
			return
	_toasts.append({"text": text, "t": 4.5})
	if _toasts.size() > 2:
		_toasts.pop_front()
	queue_redraw()


# ---------- Ciclo ----------
func _process(delta: float) -> void:
	var root := get_parent().get_parent()
	if player == null:
		player = get_tree().get_first_node_in_group("player")
	if player != null and not _connected:
		_connected = true
		player.dialogue_requested.connect(show_dialogue)
	if touch == null:
		touch = get_tree().get_first_node_in_group("touch_controls")
	if player != null and touch != null:
		var label := String(player.get("action_label"))
		if bool(player.get("dialogue_open")):
			label = ""
		if String(touch.get("action_label")) != label:
			touch.set("action_label", label)
	_ui_t -= delta
	if _ui_t <= 0.0:
		_ui_t = 0.4
		refresh_buttons()
		if _bag_open:
			# Atualiza valores que mudam (moedas, recursos) sem recriar tudo.
			pass
	var changed := false
	for t in _toasts:
		t["t"] = float(t["t"]) - delta
		if float(t["t"]) <= 0.0:
			changed = true
	if changed:
		_toasts = _toasts.filter(func(t): return float(t["t"]) > 0.0)
	_redraw -= delta
	if _redraw <= 0.0:
		_redraw = 0.15
		queue_redraw()
	if terrain == null:
		terrain = root.get_node_or_null("Terrain")
		if terrain != null:
			_compute_map_rect()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var realm := "Mar Aberto"
	var time_text := ""
	var pos := Vector3.ZERO
	if player != null:
		pos = player.global_position
		if terrain != null:
			var name: String = terrain.region_at(pos.x, pos.z)
			if name != "":
				realm = name
	if day != null and day.has_method("time_text"):
		time_text = day.time_text()
		if float(day.get("rain")) > 0.35:
			time_text += "  •  chuva"

	_label(font, Vector2(24.0, 44.0), realm, 30, Color(1.0, 0.96, 0.88, 0.98))
	if time_text != "":
		_label(font, Vector2(24.0, 70.0), time_text, 18, Color(0.94, 0.95, 0.98, 0.95))

	if player != null:
		var inv: Dictionary = player.get("inv")
		var line := "Madeira %d    Pedra %d    Fibra %d    Moedas %d" % [
			int(inv.get("madeira", 0)), int(inv.get("pedra", 0)), int(inv.get("fibra", 0)), int(player.get("coins"))
		]
		_label(font, Vector2(24.0, 96.0), line, 17, Color(0.95, 0.96, 0.98, 0.98))
		var extra := "Peixe %d    Ovo %d    Cristais %d/7    Fragmentos %d/21" % [
			int(inv.get("peixe", 0)), int(inv.get("ovo", 0)),
			int(game.get("guardians").call("count_taken", "cristal")) if game != null and game.get("guardians") != null else 0,
			int(game.get("guardians").call("count_taken", "fragmento")) if game != null and game.get("guardians") != null else 0,
		]
		_label(font, Vector2(24.0, 121.0), extra, 16, Color(0.93, 0.96, 1.0, 0.98))
		if game != null and game.has_method("get_next_quest_text"):
			_label(font, Vector2(24.0, 146.0), String(game.call("get_next_quest_text")), 16, Color(1.0, 0.90, 0.60, 1.0))

	_draw_minimap(pos)
	_draw_toasts(font)


# Texto com contorno escuro: aparece bem sobre céu claro, casa ou chão.
func _label(font: Font, pos: Vector2, text: String, size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	draw_string_outline(font, pos, text, align, width, size, 5, Color(0.02, 0.03, 0.05, 0.80 * color.a))
	draw_string(font, pos, text, align, width, size, color)


func _draw_toasts(font: Font) -> void:
	var y := 34.0
	for t in _toasts:
		var a: float = clampf(float(t["t"]) / 0.6, 0.0, 1.0)
		var text: String = String(t["text"])
		var w := 560.0
		var x := size.x * 0.5 - w * 0.5
		draw_rect(Rect2(x, y - 24.0, w, 34.0), Color(0.04, 0.06, 0.09, 0.86 * a), true)
		_label(font, Vector2(x, y), text, 18, Color(1.0, 0.94, 0.82, a), HORIZONTAL_ALIGNMENT_CENTER, w)
		y += 38.0


func _draw_minimap(p: Vector3) -> void:
	if terrain == null or _map_size == Vector2.ZERO:
		return
	_map_pos = Vector2(size.x - MAP_W - 20.0, 20.0)
	var bg := Rect2(_map_pos, Vector2(MAP_W, MAP_H))
	draw_rect(bg, Color(0.05, 0.09, 0.14, 0.72), true)
	for region in terrain.REGIONS:
		var poly: PackedVector2Array = region["poly"]
		var mapped := PackedVector2Array()
		for v in poly:
			mapped.append(_to_map(v, p))
		if mapped.size() >= 3:
			draw_colored_polygon(mapped, region["ground"].darkened(0.05))
	# Guardiões (dourado), cristais (azul) e fragmentos (amarelo claro).
	if game != null:
		var guards = game.get("guardians")
		if guards != null and guards.has_method("markers"):
			for m in guards.call("markers"):
				var mp: Vector3 = m["pos"]
				var pt := _to_map(Vector2(mp.x, mp.z), p)
				if bg.has_point(pt):
					var col: Color = m["color"]
					draw_circle(pt, float(m["size"]), col)
					if String(m.get("kind", "")) == "cristal":
						draw_arc(pt, float(m["size"]) + 2.0, 0.0, TAU, 12, Color(0.85, 0.97, 1.0, 0.7), 1.2)
	draw_rect(bg, Color(1, 1, 1, 0.35), false, 2.0)

	var me := _to_map(Vector2(p.x, p.z), p)
	draw_circle(me, 4.5, Color(1.0, 0.35, 0.25))
	draw_circle(me, 2.0, Color(1.0, 0.95, 0.9))
	var font := ThemeDB.fallback_font
	_label(font, _map_pos + Vector2(4.0, MAP_H + 24.0), "Mapa dos Sete Reinos", 14, Color(0.95, 0.96, 0.99, 0.95))


func _to_map(v: Vector2, _player_pos: Vector3) -> Vector2:
	var n := (v - _map_min) / _map_size
	return _map_pos + Vector2(n.x * MAP_W, n.y * MAP_H)
