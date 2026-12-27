class_name Clip extends SubViewportContainer
## Rebuilds a finished round from its action log and films the best eight seconds.
## Nothing is recorded while playing, so clips cost the player no frame rate.

signal progress(p: float)
const FPS := 24
const LEN := 8.0
const SIZE := Vector2i(540, 960)

var vp: SubViewport
var view: CityView
var sim: Sim
var _timer: Label
var _log: Array
var _at := 0

func _init() -> void:
	stretch = false
	position = Vector2(-4000, 0)     # drawn, but off screen

static func best_moment(cfg: Dictionary, log_: Array) -> float:
	## The window with the most action.
	var s := Sim.new(cfg)
	var heat := PackedFloat32Array()
	heat.resize(61)
	var k := 0
	while true:
		if s.over:
			if k < log_.size() and log_[k][1] == "revive":
				s.act("revive", 0); k += 1
			else: break
		s.step()
		while k < log_.size() and log_[k][0] <= s.steps and log_[k][1] != "revive":
			s.act(log_[k][1], log_[k][2], log_[k][3]); k += 1
		for e in s.events:
			heat[mini(60, int(s.time))] += float({"collapse": 5, "boom": 3, "bolt": 3, "quake": 5, "save": 2, "special": 1, "move": 1.5, "cat_step": 1}.get(e[0], 0.0))
		s.events.clear()
	var best := 0.0
	var at := maxf(0.0, s.time - LEN)
	for i in range(3, int(s.time - LEN) + 1):
		var h := 0.0
		for j in int(LEN): h += heat[i + j]
		if h > best:
			best = h
			at = i
	return at

func start(cfg: Dictionary, log_: Array, levels := {}, size_ := SIZE) -> void:
	vp = SubViewport.new()
	vp.size = size_
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	sim = Sim.new(cfg)
	view = CityView.new()
	view.levels = levels
	vp.add_child(view)
	view.setup(sim, int(cfg.city))
	_log = log_
	_at = 0
	var ui := Control.new()
	ui.theme = Kit.theme()
	ui.layout_direction = Control.LAYOUT_DIRECTION_LTR   # absolute positions
	vp.add_child(ui)                     # in the tree first: positions depend on the direction
	ui.size = Vector2(1080, 1080.0 * size_.y / size_.x)
	ui.scale = Vector2.ONE * size_.x / 1080.0
	_timer = Kit.label("60", 210, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 44)
	ui.add_child(_timer)
	_timer.position = Vector2(0, 90)
	_timer.size = Vector2(1080, 230)
	var n := Kit.label(TranslationServer.translate("APP"), 78, Kit.SUN, HORIZONTAL_ALIGNMENT_CENTER, 28)
	ui.add_child(n)
	n.position = Vector2(0, ui.size.y - 230)
	n.size = Vector2(1080, 120)

func advance(dt: float, draw := true) -> void:
	var to := sim.time + dt
	while sim.time < to - 0.001:
		if sim.over:
			if _at < _log.size() and _log[_at][1] == "revive":
				sim.act("revive", 0); _at += 1
			else: break
		sim.step()
		while _at < _log.size() and _log[_at][0] <= sim.steps and _log[_at][1] != "revive":
			sim.act(_log[_at][1], _log[_at][2], _log[_at][3]); _at += 1
	for e in sim.events:
		if draw: view.on_event(e)
	sim.events.clear()
	if draw:
		view.frame(dt)
		var left := ceili(Sim.ROUND - sim.time)
		_timer.text = str(left)
		_timer.add_theme_color_override("font_color", Color("ff6b6b") if left <= 10 else Color.WHITE)

func record_to_phone(cfg: Dictionary, log_: Array, levels: Dictionary) -> String:
	var out := "user://clip.mp4"
	if not Native.clip_begin(out, SIZE.x, SIZE.y, FPS): return ""
	var from := best_moment(cfg, log_)
	start(cfg, log_, levels)
	advance(from, false)
	var n := int(LEN * FPS)
	for i in n:
		advance(1.0 / FPS)
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		Native.clip_frame(im.get_data())
		progress.emit(float(i) / n)
	Native.clip_end()
	return await Native.clip_ready
