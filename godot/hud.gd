extends Control

# HUD: nome do reino, relógio, itens, minimapa e janela de conversa.

const MAP_W := 210.0
const MAP_H := 120.0

var player: Node3D
var terrain: Node3D
var day: Node
var touch: Node

var _panel: PanelContainer
var _title: Label
var _text: Label
var _map_min := Vector2.ZERO
var _map_size := Vector2.ONE
var _map_pos := Vector2.ZERO
var _redraw := 0.0
var _connected := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	terrain = get_parent().get_parent().get_node_or_null("Terrain")
	day = get_parent().get_parent().get_node_or_null("DayCycle")
	_build_panel()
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


func _build_panel() -> void:
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.08, 0.88)
	style.set_corner_radius_all(14)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 16.0
	style.content_margin_bottom = 16.0
	_panel.add_theme_stylebox_override("panel", style)
	_panel.anchor_left = 0.12
	_panel.anchor_right = 0.88
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_top = -252.0
	_panel.offset_bottom = -150.0
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_panel.add_child(col)

	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.62))
	col.add_child(_title)

	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 17)
	_text.add_theme_color_override("font_color", Color(0.93, 0.94, 0.96))
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_text)

	var close := Button.new()
	close.text = "FECHAR"
	close.custom_minimum_size = Vector2(0.0, 42.0)
	close.add_theme_font_size_override("font_size", 17)
	close.pressed.connect(_close_panel)
	col.add_child(close)

	_panel.hide()


func _close_panel() -> void:
	_panel.hide()
	if player != null:
		player.set("dialogue_open", false)


func show_dialogue(title: String, text: String) -> void:
	_title.text = title
	_text.text = text
	_panel.show()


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
		var npc: Node3D = player.get("near_npc")
		var label := ""
		if npc != null and is_instance_valid(npc):
			label = "FALAR"
		touch.set("action_label", label)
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

	draw_string(font, Vector2(24.0, 44.0), realm, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0, 0.96, 0.88, 0.95))
	if time_text != "":
		draw_string(font, Vector2(24.0, 72.0), time_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.92, 0.93, 0.96, 0.80))

	if player != null:
		var inv: Dictionary = player.get("inv")
		var line := "Madeira %d    Pedra %d    Fibra %d    Moedas %d" % [
			int(inv.get("madeira", 0)), int(inv.get("pedra", 0)), int(inv.get("fibra", 0)), int(player.get("coins"))
		]
		draw_string(font, Vector2(24.0, 100.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.92, 0.93, 0.96, 0.86))

	_draw_minimap(pos)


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
	draw_rect(bg, Color(1, 1, 1, 0.35), false, 2.0)

	var me := _to_map(Vector2(p.x, p.z), p)
	draw_circle(me, 4.5, Color(1.0, 0.35, 0.25))
	draw_circle(me, 2.0, Color(1.0, 0.95, 0.9))
	var font := ThemeDB.fallback_font
	draw_string(font, _map_pos + Vector2(8.0, MAP_H + 20.0), "Mapa dos Sete Reinos", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.9, 0.92, 0.96, 0.7))


func _to_map(v: Vector2, player_pos: Vector3) -> Vector2:
	var n := (v - _map_min) / _map_size
	return _map_pos + Vector2(n.x * MAP_W, n.y * MAP_H)
