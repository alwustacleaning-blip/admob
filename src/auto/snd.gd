extends Node
## Sound effects and layered music. The tense layer fades in over the same bars.

const SFX := ["tap", "pick", "drop", "wall", "fix", "splash", "blow", "laser", "click", "boom", "quake", "thunder", "collapse", "hit", "warn", "orb", "no", "tick", "coin", "meow", "step", "float", "power", "win", "lose", "star", "level"]
const VOL := {"tap": -8.0, "hit": -9.0, "step": -5.0, "warn": -9.0, "click": -4.0, "boom": -3.0, "tick": -8.0, "blow": -7.0, "float": -13.0, "splash": -7.0}

var _bank := {}
var _pool: Array[AudioStreamPlayer] = []
var _i := 0
var _last := {}
var _menu: AudioStreamPlayer
var _round: AudioStreamPlayer
var _tense: AudioStreamPlayer
var _mode := ""
var tension := 0.0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for s in SFX:
		_bank[s] = load("res://assets/audio/%s.ogg" % s)
	for k in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_menu = _loop("music_menu")
	_round = _loop("music_round")
	_tense = _loop("music_tense")

func _loop(n: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var st: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % n)
	st.loop = true
	p.stream = st
	p.volume_db = -60.0
	add_child(p)
	return p

func play(n: String, pitch := 1.0) -> void:
	if n == "" or not Save.d.set.sound or not _bank.has(n):
		return
	var t := Time.get_ticks_msec()
	if t - int(_last.get(n, -999)) < 45:     # never stack the same hit
		return
	_last[n] = t
	var p := _pool[_i]
	_i = (_i + 1) % _pool.size()
	p.stream = _bank[n]
	p.pitch_scale = pitch * randf_range(0.96, 1.05)
	p.volume_db = VOL.get(n, -6.0)
	p.play()

func music(mode: String) -> void:
	if mode == _mode:
		return
	_mode = mode
	tension = 0.0
	if mode == "round":
		_round.play()
		_tense.play()
	elif mode == "menu" and not _menu.playing:
		_menu.play()

func _process(dt: float) -> void:
	var on: bool = Save.d.set.music
	_fade(_menu, -9.0 if on and _mode == "menu" else -60.0, dt)
	_fade(_round, -11.0 if on and _mode == "round" else -60.0, dt)
	_fade(_tense, lerpf(-38.0, -11.0, tension) if on and _mode == "round" and tension > 0.01 else -60.0, dt)

func _fade(p: AudioStreamPlayer, to: float, dt: float) -> void:
	p.volume_db = move_toward(p.volume_db, to, dt * 45.0)
	if p.volume_db <= -59.0 and p.playing and p == _menu and _mode != "menu":
		p.stop()

func buzz(ms: int) -> void:
	if Save.d.set.haptics:
		Input.vibrate_handheld(ms)
