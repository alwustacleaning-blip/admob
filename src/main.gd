class_name Main extends Node
## Owns the current screen. Everything else is built in code by the screens.

var ui: CanvasLayer
var root: Control
var home_view: CityView
var game: Round
var screen := ""
var sheet: Control
var _toasts := 0
var _news: Array[String] = []
var _news_t := 0.0

func _ready() -> void:
	get_tree().quit_on_go_back = false
	ui = CanvasLayer.new()
	add_child(ui)
	root = Control.new()
	root.theme = Kit.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	apply_quality()
	# A first-time player goes straight into the first rescue.
	if Save.total_stars() == 0 and not Save.d.seen.has("intro"):
		Save.d.seen["intro"] = 1
		play(Levels.campaign(0, Save.perks()))
	else:
		home()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if game: game.back()
		elif sheet: close_sheet()
		elif screen != "home": home()
		else:
			Save.store()
			get_tree().quit()

func clear() -> void:
	sheet = null
	for c in root.get_children():
		c.queue_free()

func drop_game() -> void:
	if game:
		game.queue_free()
		game = null

func ensure_home_view() -> void:
	drop_game()
	if home_view: home_view.queue_free()
	var c := {"seed": 77, "radius": 3, "buildings": 7, "hazards": []}
	var s := Sim.new(c)
	# one of each building, so every upgrade is visible at home
	for i in 7: s.buildings[i].type = Sim.TYPES[i]
	home_view = CityView.new()
	home_view.idle = true
	home_view.levels = Save.upgrades()
	home_view.low_fx = quality() == 1
	add_child(home_view)
	home_view.setup(s, Save.current_city())
	Snd.music("menu")

func _process(dt: float) -> void:
	_news_t -= dt
	if _news_t <= 0.0 and _news.size() > 0:
		_news_t = 2.2
		Snd.play("level")
		toast(tr("UNLOCKED") + "  " + tr("A_" + _news.pop_front()), "medal")
	if home_view and is_instance_valid(home_view) and game == null:
		home_view.frame(minf(dt, 0.05))

# ---------------------------------------------------------------- flow
func home() -> void:
	clear()
	ensure_home_view()
	var vs := root.get_viewport_rect().size
	home_view.cam_look = Vector3(0, 0, 0.6 + maxf(0.0, vs.x / vs.y - 0.47) * 30.0)   # lift the city on short screens
	screen = "home"
	Native.retry_if_offline()
	Screens.home(self)

func open(name_: String, arg = null) -> void:
	clear()
	if game or home_view == null: ensure_home_view()
	screen = name_
	Native.track("screen", {"name": name_})
	Callable(Screens, name_).call(self) if arg == null else Callable(Screens, name_).call(self, arg)

func play(cfg: Dictionary) -> void:
	clear()
	if home_view:
		home_view.queue_free()
		home_view = null
	drop_game()
	screen = "round"
	game = Round.new()
	game.main = self
	game.cfg = cfg
	add_child(game)

func toast(text: String, ic := "") -> void:
	var r := Kit.row(16)
	if ic != "": r.add_child(Kit.icon(ic, 72))
	r.add_child(Kit.label(text, 42, Color.WHITE))
	var p := PanelContainer.new()
	var g := Gloss.make(Color("2a2660", 0.96), Gloss.Kind.CHIP, 44, 6)
	g.set_content_margin_all(26)
	g.content_margin_bottom = 32
	p.add_theme_stylebox_override("panel", g)
	p.add_child(r)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.z_index = 50
	root.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.offset_top = 190 + _toasts * 130
	p.offset_bottom = p.offset_top
	_toasts += 1
	Kit.pop(p)
	var t := p.create_tween()
	t.tween_interval(2.4)
	t.tween_property(p, "modulate:a", 0.0, 0.3)
	t.tween_callback(p.queue_free)
	p.tree_exited.connect(func(): _toasts = maxi(0, _toasts - 1))

## Modal card over the current screen. Returns the column to fill.
func open_sheet(title: String, ic := "", closable := true) -> VBoxContainer:
	close_sheet()
	sheet = Control.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(Kit.INK, 0.62)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(shade)
	root.add_child(sheet)
	var v := Kit.col(28)
	v.add_child(Kit.gap(30))
	var p := Kit.frame(v)
	p.custom_minimum_size.x = 920
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(cc)
	var stack := Kit.col(-58)
	var rib := Kit.ribbon(title, Kit.RIBBON, ic, 56)
	rib.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rib.z_index = 1
	stack.add_child(rib)
	stack.add_child(p)
	cc.add_child(stack)
	if closable:
		shade.mouse_filter = Control.MOUSE_FILTER_STOP
		shade.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: close_sheet())
	Kit.pop(stack)
	return v

func close_sheet() -> void:
	if sheet and is_instance_valid(sheet):
		sheet.queue_free()
	sheet = null

func celebrate() -> void:
	for id in Save.check_achievements():
		Native.achievement(id)
		Native.track("achievement", {"id": id})
		_news.append(id)        # shown one after another by _process

# ---------------------------------------------------------------- quality
func quality() -> int:
	var q: int = int(Save.d.set.quality)
	return q if q > 0 else int(Save.d.set.get("auto_q", 2))

func apply_quality() -> void:
	var q := quality()
	var vp := get_viewport()
	vp.scaling_3d_scale = [1.0, 0.62, 0.85, 1.0][q]
	vp.msaa_3d = Viewport.MSAA_DISABLED if q < 3 else Viewport.MSAA_2X
	if q == 2: vp.msaa_3d = Viewport.MSAA_2X
	Engine.max_fps = 60
	if home_view: home_view.sun.shadow_enabled = q > 1

## Called after each round with its average frame rate.
func learn_fps(fps: float, worst: float) -> void:
	Native.track("perf_round", {"fps": roundi(fps), "low": roundi(worst), "quality": quality()})
	if int(Save.d.set.quality) != 0: return
	var q: int = int(Save.d.set.get("auto_q", 2))
	if fps < 44.0 and q > 1: Save.d.set["auto_q"] = q - 1
	elif fps > 58.0 and worst > 50.0 and q < 3: Save.d.set["auto_q"] = q + 1
	apply_quality()
