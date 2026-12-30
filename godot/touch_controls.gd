extends Control

# Controles de toque: joystick, arrastar para olhar, pular, ação e câmera.
# Os botões ficam separados, com espaço entre eles, e com fundo escuro para
# aparecer bem contra o céu claro.

const JOY_R := 100.0
const JOY_DEAD := 0.12
const JUMP_R := 56.0
const ACTION_R := 50.0
const VIEW_R := 40.0
const GAP := 14.0

var move := Vector2.ZERO
var look_delta := Vector2.ZERO
var jump_queued := false
var action_queued := false
var view_queued := false
var action_label := ""
var view_label := "3ª"

var _joy_index := -1
var _joy_center := Vector2.ZERO
var _knob := Vector2.ZERO
var _look_index := -1
var _look_last := Vector2.ZERO


func _ready() -> void:
	add_to_group("touch_controls")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	_joy_center = _joy_center_now()


func _joy_center_now() -> Vector2:
	return Vector2(JOY_R + 40.0, size.y - JOY_R - 40.0)


func _jump_center_now() -> Vector2:
	return Vector2(size.x - JUMP_R - 40.0, size.y - JUMP_R - 40.0)


func _action_center_now() -> Vector2:
	var j := _jump_center_now()
	return Vector2(j.x, j.y - JUMP_R - ACTION_R - GAP)


func _view_center_now() -> Vector2:
	var a := _action_center_now()
	return Vector2(a.x, a.y - ACTION_R - VIEW_R - GAP)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_start(event.index, event.position)
		else:
			_end(event.index)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_start(0, event.position)
			else:
				_end(0)
	elif event is InputEventMouseMotion and _joy_index == 0 and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_drag(0, event.position)


func _start(index: int, pos: Vector2) -> void:
	_joy_center = _joy_center_now()
	if pos.distance_to(_view_center_now()) < VIEW_R * 1.25:
		view_queued = true
		queue_redraw()
		return
	if action_label != "" and pos.distance_to(_action_center_now()) < ACTION_R * 1.25:
		action_queued = true
		queue_redraw()
		return
	if pos.distance_to(_jump_center_now()) < JUMP_R * 1.15:
		jump_queued = true
		queue_redraw()
		return
	if pos.x < size.x * 0.45 and pos.y > size.y * 0.35 and _joy_index == -1:
		_joy_index = index
		_joy_center = pos
		_knob = pos
		_update_move(pos)
		queue_redraw()
		return
	if _look_index == -1:
		_look_index = index
		_look_last = pos


func _drag(index: int, pos: Vector2) -> void:
	if index == _joy_index:
		_update_move(pos)
		queue_redraw()
	elif index == _look_index:
		look_delta += pos - _look_last
		_look_last = pos


func _end(index: int) -> void:
	if index == _joy_index:
		_joy_index = -1
		move = Vector2.ZERO
		_knob = _joy_center_now()
		queue_redraw()
	elif index == _look_index:
		_look_index = -1
		queue_redraw()


func _update_move(pos: Vector2) -> void:
	var d := pos - _joy_center
	if d.length() > JOY_R:
		d = d.normalized() * JOY_R
	_knob = _joy_center + d
	var v := d / JOY_R
	if v.length() < JOY_DEAD:
		move = Vector2.ZERO
	else:
		move = v


func _text(font: Font, center: Vector2, text: String, fsize: int, col: Color) -> void:
	var w := 150.0
	var pos := Vector2(center.x - w * 0.5, center.y + float(fsize) * 0.36)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, w, fsize, 4, Color(0.02, 0.03, 0.05, 0.85 * col.a))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, w, fsize, col)


func _draw() -> void:
	var fill := Color(0.05, 0.08, 0.12, 0.50)
	var ring := Color(1, 1, 1, 0.70)
	var font := ThemeDB.fallback_font

	var jc := _joy_center_now()
	var kc := jc if _joy_index == -1 else _knob
	draw_circle(jc, JOY_R, Color(0.05, 0.08, 0.12, 0.34))
	draw_arc(jc, JOY_R, 0.0, TAU, 48, ring, 3.0, true)
	draw_circle(kc, JOY_R * 0.42, Color(1, 1, 1, 0.66))

	var jb := _jump_center_now()
	draw_circle(jb, JUMP_R, fill)
	draw_arc(jb, JUMP_R, 0.0, TAU, 40, ring, 3.0, true)
	_text(font, jb, "PULAR", 16, Color(1, 1, 1, 0.96))

	if action_label != "":
		var ab := _action_center_now()
		draw_circle(ab, ACTION_R, Color(0.42, 0.32, 0.10, 0.66))
		draw_arc(ab, ACTION_R, 0.0, TAU, 40, Color(1.0, 0.88, 0.58, 0.95), 3.0, true)
		_text(font, ab, action_label, 15, Color(1.0, 0.96, 0.84, 1.0))

	var vb := _view_center_now()
	draw_circle(vb, VIEW_R, fill)
	draw_arc(vb, VIEW_R, 0.0, TAU, 36, ring, 3.0, true)
	_text(font, vb + Vector2(0.0, -8.0), "CÂMERA", 12, Color(1, 1, 1, 0.92))
	_text(font, vb + Vector2(0.0, 11.0), view_label, 17, Color(1.0, 0.92, 0.70, 0.99))
