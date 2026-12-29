extends Node

# Sons e música gerados no aparelho, sem arquivo externo e sem gastar memória.
# Os sons são tons curtos e a música é uma melodia lenta em laço.

const RATE := 22050
const MUSIC_RATE := 11025
const MUSIC_LEN := 12.0

var _players: Array = []
var _idx := 0
var _cache := {}
var _rain_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _rain_target := 0.0
var _rain_vol := 0.0
var _music_on := true


func _ready() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_rain_player = AudioStreamPlayer.new()
	_rain_player.stream = _make_rain()
	_rain_player.volume_db = -80.0
	add_child(_rain_player)
	_rain_player.play()
	_music_player = AudioStreamPlayer.new()
	_music_player.stream = _make_music()
	_music_player.volume_db = -17.0
	add_child(_music_player)
	_music_player.play()


func play(sound: String, pitch: float = 1.0) -> void:
	if not _cache.has(sound):
		_cache[sound] = _make(sound)
	var s = _cache[sound]
	if s == null:
		return
	var p: AudioStreamPlayer = _players[_idx]
	_idx = (_idx + 1) % _players.size()
	p.stream = s
	p.pitch_scale = clampf(pitch, 0.6, 1.6)
	p.play()


func set_rain(level: float) -> void:
	_rain_target = clampf(level, 0.0, 1.0)


func set_music(on: bool) -> void:
	_music_on = on
	_music_player.volume_db = -17.0 if on else -80.0


func is_music_on() -> bool:
	return _music_on


func _process(delta: float) -> void:
	_rain_vol = move_toward(_rain_vol, _rain_target, delta * 0.7)
	_rain_player.volume_db = linear_to_db(maxf(_rain_vol * 0.30, 0.0001))


func _wav(data: PackedByteArray, rate: int, loop: bool = false) -> AudioStreamWAV:
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = rate
	st.stereo = false
	st.data = data
	if loop:
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(data.size() / 2)
	return st


func _tone(freq: float, dur: float, vol: float, decay: float, freq2: float = 0.0, harm: float = 0.0) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t := float(i) / float(RATE)
		var f := freq if freq2 <= 0.0 else lerpf(freq, freq2, minf(t / dur, 1.0))
		var env := exp(-t * decay) * minf(t * 500.0, 1.0)
		var s := sin(TAU * f * t)
		if harm > 0.0:
			s += sin(TAU * f * 2.0 * t) * harm
		data.encode_s16(i * 2, int(clampf(s * env * vol, -1.0, 1.0) * 32000.0))
	return _wav(data, RATE)


func _noise(dur: float, vol: float, decay: float, smooth: float = 1.0) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var last := 0.0
	for i in range(n):
		var t := float(i) / float(RATE)
		var w := rng.randf_range(-1.0, 1.0)
		last = lerpf(last, w, smooth)
		var env := exp(-t * decay)
		data.encode_s16(i * 2, int(clampf(last * env * vol, -1.0, 1.0) * 32000.0))
	return _wav(data, RATE)


func _arp(notes: Array, step: float, vol: float, decay: float = 6.0) -> AudioStreamWAV:
	var total := step * float(notes.size()) + 0.30
	var n := int(total * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t := float(i) / float(RATE)
		var s := 0.0
		for k in range(notes.size()):
			var t0 := step * float(k)
			if t >= t0:
				var lt := t - t0
				s += sin(TAU * float(notes[k]) * lt) * exp(-lt * decay) * 0.6
		data.encode_s16(i * 2, int(clampf(s * vol, -1.0, 1.0) * 32000.0))
	return _wav(data, RATE)


func _make(sound: String):
	match sound:
		"step":
			return _noise(0.06, 0.35, 38.0, 0.35)
		"chop":
			return _noise(0.14, 0.65, 22.0, 0.45)
		"pickup":
			return _tone(660.0, 0.13, 0.42, 11.0, 880.0)
		"coin":
			return _tone(988.0, 0.16, 0.34, 9.0, 1318.0, 0.25)
		"craft":
			return _arp([523.25, 659.25, 783.99], 0.09, 0.5, 8.0)
		"quest":
			return _arp([523.25, 659.25, 783.99, 1046.5], 0.11, 0.5, 7.0)
		"guardian":
			return _arp([220.0, 329.63, 440.0], 0.28, 0.45, 1.6)
		"teleport":
			return _tone(300.0, 0.55, 0.42, 3.2, 1200.0, 0.2)
		"fish":
			return _tone(500.0, 0.25, 0.36, 6.0, 900.0)
		"splash":
			return _noise(0.32, 0.5, 9.0, 0.2)
		"sleep":
			return _arp([392.0, 329.63, 261.63], 0.22, 0.4, 2.5)
		"error":
			return _tone(190.0, 0.2, 0.32, 9.0, 150.0)
	return null


func _make_rain() -> AudioStreamWAV:
	var dur := 2.0
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var last := 0.0
	for i in range(n):
		var w := rng.randf_range(-1.0, 1.0)
		last = lerpf(last, w, 0.10)
		# Funde o fim com o começo para o laço não estalar.
		var edge := minf(1.0, minf(float(i), float(n - i)) / 2500.0)
		data.encode_s16(i * 2, int(clampf(last * 0.9 * edge, -1.0, 1.0) * 32000.0))
	return _wav(data, RATE, true)


func _make_music() -> AudioStreamWAV:
	var notes := [261.63, 293.66, 329.63, 392.0, 440.0, 523.25]
	var pattern := [0, 2, 4, 2, 3, 1, 4, 0, 2, 4, 5, 4, 2, 1, 3, 0]
	var step := MUSIC_LEN / float(pattern.size())
	var n := int(MUSIC_LEN * MUSIC_RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var note_len := step * 2.4
	for i in range(n):
		var t := float(i) / float(MUSIC_RATE)
		var s := 0.0
		# Base longa e suave.
		s += sin(TAU * 130.81 * t) * 0.14 + sin(TAU * 196.0 * t) * 0.07
		# Melodia: duas notas sobrepostas em cada passo.
		var k := int(t / step) % pattern.size()
		var k2 := (k - 1 + pattern.size()) % pattern.size()
		var lt: float = t - floor(t / step) * step
		var f1: float = notes[int(pattern[k])]
		s += sin(TAU * f1 * lt) * exp(-lt * 1.8) * 0.16 * minf(lt * 200.0, 1.0)
		var lt2: float = lt + step
		var f2: float = notes[int(pattern[k2])]
		s += sin(TAU * f2 * lt2) * exp(-lt2 * 2.6) * 0.10
		# Oitava alta bem baixa.
		s += sin(TAU * f1 * 2.0 * lt) * exp(-lt * 4.0) * 0.035
		if lt2 > note_len:
			pass
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000.0))
	return _wav(data, MUSIC_RATE, true)
