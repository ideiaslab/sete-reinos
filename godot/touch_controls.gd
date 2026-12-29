extends Control

# Controles de toque: joystick, arrastar para olhar, pular e o botão de conversa.

const JOY_R := 110.0
const JOY_DEAD := 0.12
const JUMP_R := 64.0
const ACTION_R := 56.0
const VIEW_R := 44.0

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
	return Vector2(JOY_R + 46.0, size.y - JOY_R - 46.0)


func _jump_center_now() -> Vector2:
	return Vector2(size.x - JUMP_R - 52.0, size.y - JUMP_R - 46.0)


func _action_center_now() -> Vector2:
	return Vector2(size.x - JUMP_R - 52.0, size.y - JUMP_R * 2.0 - 88.0)


func _view_center_now() -> Vector2:
	return Vector2(size.x - JUMP_R - 52.0, size.y - JUMP_R * 2.0 - 88.0 - 112.0)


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
	if action_label != "" and pos.distance_to(_action_center_now()) < ACTION_R * 1.2:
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


func _draw() -> void:
	var base := Color(1, 1, 1, 0.20)
	var ring := Color(1, 1, 1, 0.45)
	var font := ThemeDB.fallback_font
	var jc := _joy_center_now()
	var kc := jc if _joy_index == -1 else _knob
	draw_circle(jc, JOY_R, base)
	draw_arc(jc, JOY_R, 0.0, TAU, 48, ring, 3.0, true)
	draw_circle(kc, JOY_R * 0.42, Color(1, 1, 1, 0.55))
	var jb := _jump_center_now()
	draw_circle(jb, JUMP_R, Color(1, 1, 1, 0.22))
	draw_arc(jb, JUMP_R, 0.0, TAU, 40, ring, 3.0, true)
	draw_string(font, jb + Vector2(-30.0, 7.0), "PULAR", HORIZONTAL_ALIGNMENT_CENTER, 60, 18, Color(1, 1, 1, 0.85))
	if action_label != "":
		var ab := _action_center_now()
		draw_circle(ab, ACTION_R, Color(1.0, 0.86, 0.55, 0.28))
		draw_arc(ab, ACTION_R, 0.0, TAU, 40, Color(1.0, 0.9, 0.65, 0.6), 3.0, true)
		draw_string(font, ab + Vector2(-40.0, 7.0), action_label, HORIZONTAL_ALIGNMENT_CENTER, 80, 17, Color(1, 1, 1, 0.9))
	var vb := _view_center_now()
	draw_circle(vb, VIEW_R, Color(1, 1, 1, 0.20))
	draw_arc(vb, VIEW_R, 0.0, TAU, 36, ring, 3.0, true)
	draw_string(font, vb + Vector2(-40.0, -2.0), "CÂMERA", HORIZONTAL_ALIGNMENT_CENTER, 80, 13, Color(1, 1, 1, 0.80))
	draw_string(font, vb + Vector2(-40.0, 19.0), view_label, HORIZONTAL_ALIGNMENT_CENTER, 80, 18, Color(1.0, 0.92, 0.70, 0.95))
