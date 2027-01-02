extends Control

# Modo de diagnóstico: FPS, tempo de quadro, carga de desenho da GPU e
# temperatura. Abre e fecha pelo botão DIAGNÓSTICO no MENU do HUD.
#
# O Android não mostra ao Godot o "uso da GPU em %". Aqui mostramos o que a
# GPU recebe por quadro (draw calls, primitivas, objetos e VRAM) e o nome da
# GPU. A temperatura vem da pasta /sys/class/thermal e da bateria; se o
# Android bloquear a leitura, aparece "n/d".

const BG := Color(0.03, 0.04, 0.07, 0.84)
const GOLD := Color(1.0, 0.90, 0.62)
const TXT := Color(0.95, 0.96, 0.98)
const OK := Color(0.62, 0.92, 0.64)
const MID := Color(1.0, 0.86, 0.45)
const BAD := Color(1.0, 0.55, 0.35)

const PANEL_W := 420.0
const LINE_H := 23.0
const FONT_SIZE := 15

var _active := false
var _frames := 0
var _t := 0.0
var _fps := 0.0
var _frame_ms := 0.0
var _min_fps := 0.0
var _win_t := 0.0
var _upd_t := 0.0
var _th_t := 0.0
var _temp_soc := -1.0
var _temp_gpu := -1.0
var _temp_bat := -1.0
var _has_thermal := false
var _adapter := ""
var _method := ""
var _lines: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)
	_adapter = String(RenderingServer.get_video_adapter_name())
	_method = String(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	if _adapter == "":
		_adapter = "n/d"


func is_active() -> bool:
	return _active


func set_active(on: bool) -> void:
	_active = on
	visible = on
	set_process(on)
	if on:
		_frames = 0
		_t = 0.0
		_fps = 0.0
		_frame_ms = 0.0
		_min_fps = 0.0
		_win_t = 0.0
		_upd_t = 0.0
		_th_t = 0.0
		_scan_thermal()
		_build_lines()
	queue_redraw()


func _process(delta: float) -> void:
	if not _active:
		return
	_frames += 1
	_t += delta
	if _t >= 0.5:
		_fps = float(_frames) / _t
		_frame_ms = 1000.0 * _t / float(_frames)
		if _min_fps <= 0.0 or _fps < _min_fps:
			_min_fps = _fps
		_win_t += _t
		_frames = 0
		_t = 0.0
		if _win_t >= 10.0:
			_win_t = 0.0
			_min_fps = _fps
	_th_t -= delta
	if _th_t <= 0.0:
		_th_t = 2.0
		_scan_thermal()
	_upd_t -= delta
	if _upd_t <= 0.0:
		_upd_t = 0.25
		_build_lines()
		queue_redraw()


# ---------- Leitura de temperatura (/sys) ----------
func _read_text(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text().strip_edges()


func _read_temp(path: String) -> float:
	var txt := _read_text(path)
	if txt == "" or not txt.is_valid_int():
		return -1.0
	var raw := float(txt.to_int())
	# Alguns aparelhos usam milésimos de grau; outros, décimos.
	if absf(raw) > 1000.0:
		raw /= 1000.0
	elif absf(raw) > 100.0:
		raw /= 10.0
	return raw


func _scan_thermal() -> void:
	_temp_soc = -1.0
	_temp_gpu = -1.0
	var best := -1.0
	_has_thermal = false
	var dir := DirAccess.open("/sys/class/thermal")
	if dir != null:
		for entry in dir.get_directories():
			var dn := String(entry)
			if not dn.begins_with("thermal_zone"):
				continue
			var base := "/sys/class/thermal/" + dn
			var t := _read_temp(base + "/temp")
			if t < 5.0 or t > 130.0:
				continue
			_has_thermal = true
			best = maxf(best, t)
			var typ := _read_text(base + "/type").to_lower()
			if typ.find("gpu") >= 0 or typ.find("mali") >= 0:
				_temp_gpu = maxf(_temp_gpu, t)
			elif typ.find("cpu") >= 0 or typ.find("soc") >= 0 or typ.find("mtk") >= 0 or typ.find("tsens") >= 0 or typ.find("ap") >= 0:
				_temp_soc = maxf(_temp_soc, t)
	if _temp_soc < 0.0 and _has_thermal:
		_temp_soc = best
	_temp_bat = _read_temp("/sys/class/power_supply/battery/temp")
	if _temp_bat < -10.0 or _temp_bat > 90.0:
		_temp_bat = -1.0


# ---------- Texto ----------
func _fps_color(v: float) -> Color:
	if v >= 50.0:
		return OK
	if v >= 30.0:
		return MID
	return BAD


func _temp_color(v: float) -> Color:
	if v < 0.0:
		return TXT
	if v >= 48.0:
		return BAD
	if v >= 40.0:
		return MID
	return OK


func _build_lines() -> void:
	_lines.clear()
	var quality_text := ""
	if get_parent() != null and get_parent().get_parent() != null:
		var game := get_parent().get_parent().get_parent()
		if game != null and game.has_method("get_quality_label"):
			quality_text = String(game.call("get_quality_label"))
	var head := "DIAGNÓSTICO"
	if quality_text != "":
		head += "  ·  " + quality_text
	_lines.append({"text": head, "color": GOLD})

	var fps_line := "FPS: %.1f" % _fps
	if _min_fps > 0.0:
		fps_line += "   (mín 10s: %.1f)" % _min_fps
	_lines.append({"text": fps_line, "color": _fps_color(_fps)})

	_lines.append({"text": "Quadro: %.1f ms" % _frame_ms, "color": TXT})

	var gpu := "GPU: %s" % _adapter
	if _method != "":
		gpu += "  ·  " + _method
	_lines.append({"text": gpu, "color": TXT})

	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var prims := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var objs := int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var vram := float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576.0
	_lines.append({"text": "Draw calls: %d   Primitivas: %dk" % [draws, prims / 1000], "color": TXT})
	_lines.append({"text": "Objetos: %d   VRAM: %d MB" % [objs, int(vram)], "color": TXT})

	var temps: Array = []
	var worst := -1.0
	if _temp_soc >= 0.0:
		temps.append("SoC %.0f°C" % _temp_soc)
		worst = maxf(worst, _temp_soc)
	if _temp_gpu >= 0.0:
		temps.append("GPU %.0f°C" % _temp_gpu)
		worst = maxf(worst, _temp_gpu)
	if temps.size() > 0:
		_lines.append({"text": "Temp: " + "   ".join(temps), "color": _temp_color(worst)})
	elif _temp_bat >= 0.0:
		_lines.append({"text": "Temp: n/d   (bateria %.0f°C)" % _temp_bat, "color": TXT})
	else:
		_lines.append({"text": "Temp: n/d (sensor bloqueado pelo Android)", "color": TXT})
	if _has_thermal and _temp_bat >= 0.0:
		_lines.append({"text": "Bateria: %.0f°C" % _temp_bat, "color": _temp_color(_temp_bat + 6.0)})

	var vs := get_viewport()
	if vs != null:
		var r := vs.get_visible_rect().size
		_lines.append({"text": "Tela: %dx%d" % [int(r.x), int(r.y)], "color": TXT})


# ---------- Desenho ----------
func _draw() -> void:
	if not _active:
		return
	var font := ThemeDB.fallback_font
	var h := float(_lines.size()) * LINE_H + 18.0
	var x := size.x - PANEL_W - 20.0
	var y := 172.0
	draw_rect(Rect2(x, y, PANEL_W, h), BG, true)
	draw_rect(Rect2(x, y, PANEL_W, h), Color(1.0, 1.0, 1.0, 0.28), false, 1.5)
	var ty := y + 25.0
	for item in _lines:
		var d: Dictionary = item
		var text := String(d["text"])
		var col: Color = d["color"]
		draw_string_outline(font, Vector2(x + 12.0, ty), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, 4, Color(0.02, 0.03, 0.05, 0.85))
		draw_string(font, Vector2(x + 12.0, ty), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, col)
		ty += LINE_H
