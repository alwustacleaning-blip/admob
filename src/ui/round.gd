class_name Round extends Node
## Plays one round: input, HUD, hint cards, result and optional ads.

const TOOL_ICON := {"fire": "water", "flood": "flood", "meteor": "laser", "sand": "blow", "shortage": "food", "quake": "brace", "storm": "rod", "blackout": "rotate", "cat": "yarn", "gravity": "anchor"}

var main: Main
var cfg: Dictionary
var sim: Sim
var view: CityView
var tool := "special"
var supply := 0
var paused := true
var ended := false
var auto: Bot                     # set by tests and by the trailer recorder
var speed := 1.0

var _acc := 0.0
var _dragging := false
var _drag_id := -1
var _press := Vector2.ZERO
var _hud: Control
var _timer: Label
var _pips: Array[Panel] = []
var _integ: ProgressBar
var _marks: Array[TextureRect] = []
var _tools: Control
var _tool_btn := {}
var _boost_btn: Array = []
var _chip: Label
var _chip_ic: TextureRect
var _hint: PanelContainer
var _hint_l: Label
var _hint_t := 0.0
var _haz := ""
var _last_sec := 60
var _fps_n := 0
var _fps_t := 0.0
var _worst := 99.0
var _hand: TextureRect
var _lose_shown := false
var _doubled := false

func _ready() -> void:
	sim = Sim.new(cfg)
	view = CityView.new()
	view.levels = Save.upgrades() if not cfg.get("perks", {}).is_empty() else {}
	view.low_fx = main.quality() == 1
	view.calm = Save.d.set.calm
	add_child(view)
	view.setup(sim, int(cfg.city))
	view.sun.shadow_enabled = main.quality() > 1
	view.cam_look = Vector3(0, 0, 0.9)
	Snd.music("round")
	_make_hud()
	Native.track("round_start", _tag())
	_intro()

func _tag() -> Dictionary:
	return {"mode": cfg.mode, "level": int(cfg.get("level", -1)) + 1, "hazard": cfg.hazards[0][0]}

# ---------------------------------------------------------------- HUD
func _make_hud() -> void:
	_hud = Kit.col(14)
	main.root.add_child(_hud)
	Kit.safe(_hud)
	var top := Kit.row(20)
	top.add_child(Kit.button("", "pause", Kit.VIOLET, back, 48, 112))
	top.add_child(Kit.grow())
	_timer = Kit.title("60", 150, Color.WHITE, Color("c4e2ff"), Color("1b1745"))
	_timer.custom_minimum_size.x = 260
	_timer.pivot_offset_ratio = Vector2(0.5, 0.5)
	top.add_child(_timer)
	top.add_child(Kit.grow())
	var chip := Kit.col(0)
	chip.custom_minimum_size.x = 112
	_chip_ic = Kit.icon("fire", 92)
	chip.add_child(_chip_ic)
	top.add_child(chip)
	_hud.add_child(top)
	var wrap := Control.new()
	wrap.custom_minimum_size.y = 62
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_integ = Screens.bar(1.0, Kit.TEAL, 40)
	_integ.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_integ.offset_top = 11
	_integ.offset_bottom = -11
	_integ.add_theme_stylebox_override("background", Gloss.make(Color("2a2660"), Gloss.Kind.SLOT, 20, 0))
	wrap.add_child(_integ)
	for v in [Sim.FAIL_AT, Sim.STAR2, Sim.STAR3]:
		var s := Kit.icon("star", 62)
		s.anchor_left = v
		s.anchor_right = v
		s.offset_left = -31
		s.offset_right = 31
		s.offset_top = 0
		s.offset_bottom = 62
		wrap.add_child(s)
		_marks.append(s)
	_hud.add_child(wrap)
	_chip = Kit.label("", 46, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 16)
	_hud.add_child(_chip)
	_hint_l = Kit.para("", 42, Color.WHITE)
	_hint = PanelContainer.new()
	var hs := Gloss.make(Color("2a2660", 0.95), Gloss.Kind.CHIP, 36, 6)
	hs.set_content_margin_all(26)
	hs.content_margin_bottom = 32
	_hint.add_theme_stylebox_override("panel", hs)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_child(_hint_l)
	_hint.modulate.a = 0.0
	_hud.add_child(_hint)
	_hud.add_child(Kit.grow())
	# rescue tools
	var br := Kit.row(18, BoxContainer.ALIGNMENT_END)
	for k in 3:
		var b := Kit.button("", ["freeze", "dome", "heart"][k], Color("6a63b8"), _boost.bind(k), 40, 112)
		var n := Kit.label("", 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 14)
		n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		n.offset_left = -46
		n.offset_top = -56
		n.offset_right = 0
		n.offset_bottom = 0
		b.add_child(n)
		_boost_btn.append([b, n])
		br.add_child(b)
	_hud.add_child(br)
	# energy
	var er := Kit.row(8)
	er.add_child(Kit.icon("energy", 62))
	for i in 10:
		var p := Panel.new()
		p.custom_minimum_size = Vector2(60, 40)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var g := Gloss.make(Color("66ecff"), Gloss.Kind.BUTTON, 14, 5)
		g.rim = 3.0
		g.shadow = 0.0
		g.tint(Color("66ecff"))
		p.add_theme_stylebox_override("panel", g)
		er.add_child(p)
		_pips.append(p)
	_hud.add_child(er)
	_tools = Kit.row(18)
	_hud.add_child(_tools)
	_build_tools()
	_refresh_boosts()
	_hand = Kit.icon("hand", 130)
	_hand.size = Vector2(130, 130)
	_hand.visible = false
	main.root.add_child(_hand)

func _build_tools() -> void:
	for c in _tools.get_children(): c.queue_free()
	_tool_btn.clear()
	_haz = sim.main_hazard()
	_chip_ic.texture = CityView.icon(_haz)
	_chip.text = tr("HZ_" + _haz)
	if _haz == "shortage":
		for s in 3:
			_add_tool("supply%d" % s, ["food", "water", "med"][s], "", 1.0)
	else:
		_add_tool("special", TOOL_ICON[_haz], tr("SP_" + _haz), Sim.SPECIAL_COST[_haz])
	_add_tool("wall", "wall", tr("WALL"), Sim.COST_WALL)
	_add_tool("fix", "fix", tr("FIX"), Sim.COST_FIX)
	_pick_tool("supply0" if _haz == "shortage" else "special", false)

func _add_tool(id: String, ic: String, text: String, cost: float) -> void:
	var b := Kit.button("", "", Kit.PAPER, _pick_tool.bind(id), 40, 206)
	for k in b.get_children(): k.queue_free()
	b.custom_minimum_size.x = 0
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := Kit.col(-6)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_bottom = -Kit.LIP
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(Kit.icon(ic, 100))
	var l := Kit.label(text, 38)
	l.name = "text"
	v.add_child(l)
	b.add_child(v)
	if cost > 0.0:
		var c := Kit.label(str(int(cost)), 40, Color("66ecff"), HORIZONTAL_ALIGNMENT_CENTER, 14)
		c.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		c.offset_left = -58
		c.offset_right = -8
		c.offset_top = 0
		c.offset_bottom = 54
		b.add_child(c)
	_tools.add_child(b)
	_tool_btn[id] = [b, l]

func _pick_tool(id: String, by_player := true) -> void:
	if id.begins_with("supply"):
		supply = int(id.right(1))
		tool = "special"
	else:
		tool = id
	for k in _tool_btn:
		var on: bool = k == id
		var b: Button = _tool_btn[k][0]
		Kit.restyle(b, Kit.SUN if on else Kit.PAPER, on)
	if by_player and id == "wall": hint(tr("TIP_WALL"), 2.0)

func _refresh_boosts() -> void:
	for k in 3:
		var have: int = int(Save.d.boosts[k])
		_boost_btn[k][1].text = str(have) if have > 0 else "+"
		(_boost_btn[k][0] as Button).modulate.a = 1.0 if have > 0 or Save.cap_left("tool", 5) > 0 else 0.45
		(_boost_btn[k][0] as Button).visible = _boosts_allowed()

func _boosts_allowed() -> bool:
	# Daily, weekly and friend rounds are played on equal terms.
	return cfg.mode in ["campaign", "event"] and int(cfg.get("level", 9)) >= 2

func _boost(k: int) -> void:
	if paused or ended: return
	if int(Save.d.boosts[k]) > 0:
		if sim.act("boost", k):
			Save.d.boosts[k] = int(Save.d.boosts[k]) - 1
			Native.track("boost_used", {"kind": k})
			_refresh_boosts()
	elif Save.cap_left("tool", 5) > 0:
		paused = true
		var v := main.open_sheet(tr("BOOST_%d" % k), ["freeze", "dome", "heart"][k], false)
		v.add_child(Kit.ad_button(tr("AD_TOOL"), Color("ff8fb5"), "rescue_tool", func(ok):
			main.close_sheet()
			if ok:
				Save.use_cap("tool")
				Save.d.boosts[k] = int(Save.d.boosts[k]) + 1
				Save.store()
				_refresh_boosts()
			else: main.toast(tr("AD_NONE"))
			_count_in()))
		v.add_child(Kit.button(tr("NO_THANKS"), "", Color("dedbe9"), func():
			main.close_sheet()
			_count_in()))

func hint(text: String, sec := 3.0) -> void:
	_hint_l.text = text
	_hint_t = sec

# ---------------------------------------------------------------- start
func _intro() -> void:
	var todo: Array[String] = []
	for h in cfg.hazards:
		if not Save.d.seen.has(h[0]): todo.append(h[0])
	if auto or todo.is_empty():
		_count_in(true)
		return
	_card(todo)

func _card(todo: Array[String]) -> void:
	var k: String = todo.pop_front()
	Save.d.seen[k] = 1
	var v := main.open_sheet(tr("HZ_" + k), "", false)
	v.add_child(Kit.icon(k, 260))
	v.add_child(Kit.para(tr("HOW_" + k), 46, Kit.INK))
	v.add_child(Kit.button(tr("GOT_IT"), "", Kit.GO, func():
		main.close_sheet()
		if todo.is_empty(): _count_in(true)
		else: _card(todo), 56, 140))

func _count_in(first := false) -> void:
	paused = true
	var l := Kit.title(tr("READY"), 130)
	main.root.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	Kit.pop(l)
	Snd.play("tick")
	await get_tree().create_timer(0.7).timeout
	if not is_instance_valid(l): return
	l.text = tr("GO")
	(l.material as ShaderMaterial).set_shader_parameter("top", Color("eaffa0"))
	(l.material as ShaderMaterial).set_shader_parameter("bottom", Color("5fd84a"))
	Kit.pop(l)
	Snd.play("level")
	paused = false
	var t := l.create_tween()
	t.tween_interval(0.6)
	t.tween_property(l, "modulate:a", 0.0, 0.25)
	t.tween_callback(l.queue_free)
	if first and cfg.mode == "campaign":
		match int(cfg.level):
			0: hint(tr("HOW_fire"), 6.0)
			1: hint(tr("TIP_ENERGY"), 6.0)
			2: hint(tr("TIP_MOVE"), 6.0)
			3: hint(tr("TIP_WALL"), 5.0)
			5: hint(tr("HOW_meteor"), 6.0)

# ---------------------------------------------------------------- loop
func _process(dt: float) -> void:
	var fdt := minf(dt, 0.05)
	if not paused and not sim.over:
		_fps_n += 1
		_fps_t += dt
		if dt > 0.0 and _fps_n > 30: _worst = minf(_worst, lerpf(_worst, 1.0 / dt, 0.25))
		_acc = minf(_acc + dt * speed, 0.25)
		while _acc >= Sim.DT and not sim.over:
			_acc -= Sim.DT
			sim.step()
			if auto: auto.tick(sim)
	for e in sim.events:
		_event(e)
	sim.events.clear()
	view.frame(fdt)
	_update_hud(fdt)

func _event(e: Array) -> void:
	Snd.play(view.on_event(e))
	match e[0]:
		"warn": hint(tr("WARN_" + e[1]), 2.0)
		"boom", "quake": Snd.buzz(60)
		"collapse": Snd.buzz(90)
		"move": Save.bump("moves")
		"orb": Save.bump("orbs")
		"no_energy":
			hint(tr("TIP_ENERGY"), 1.4)
			for p in _pips:
				p.modulate = Color("ff6b7e")
				p.create_tween().tween_property(p, "modulate", Color.WHITE, 0.4)
		"special":
			if e[1] == "cat": Save.bump("cats")
			_hand.visible = false
			Snd.buzz(15)
		"win": _finish(true)
		"fail": _finish(false)

func _update_hud(dt: float) -> void:
	var left := ceili(Sim.ROUND - sim.time)
	if left != _last_sec:
		_last_sec = left
		_timer.text = str(left)
		if left <= 10 and left > 0 and not paused:
			_timer.add_theme_color_override("font_color", Color("ff6b6b"))
			_timer.scale = Vector2(1.3, 1.3)
			_timer.create_tween().tween_property(_timer, "scale", Vector2.ONE, 0.3)
			Snd.play("tick", 1.0 + (10 - left) * 0.03)
			if left == 10: hint(tr("LAST10"), 1.6)
	var v := sim.integrity()
	_integ.value = lerpf(_integ.value, v, minf(1.0, dt * 8.0))
	var ic := Color("ff5d6c").lerp(Color("3fd9a4"), snappedf(smoothstep(0.36, 0.7, v), 0.05))
	var fill := _integ.get_theme_stylebox("fill") as Gloss
	if not fill.base.is_equal_approx(ic): fill.tint(ic)
	for i in 3:
		_marks[i].texture = CityView.icon("star" if v >= [Sim.FAIL_AT, Sim.STAR2, Sim.STAR3][i] else "star_off")
	for i in 10:
		var f := clampf(sim.energy - i, 0.0, 1.0)
		var pc := Color("3a3577").lerp(Color("66ecff"), 1.0 if f >= 1.0 else snappedf(f * 0.55, 0.05))
		var pg := _pips[i].get_theme_stylebox("panel") as Gloss
		if not pg.base.is_equal_approx(pc): pg.tint(pc)
	Snd.tension = clampf((sim.time - 25.0) / 25.0, 0.0, 1.0) if not sim.over else 0.0
	if sim.main_hazard() != _haz and not sim.over:
		_build_tools()
		hint(tr("HZ_" + _haz) + "!", 2.0)
		Snd.play("warn")
	if _haz == "shortage":
		for s in 3:
			if _tool_btn.has("supply%d" % s): _tool_btn["supply%d" % s][1].text = "×%d" % int(sim.stock[s])
	_hint_t -= dt
	_hint.modulate.a = move_toward(_hint.modulate.a, 1.0 if _hint_t > 0.0 else 0.0, dt * 6.0)
	# the pointing hand in the very first round
	if int(cfg.get("level", 9)) == 0 and Save.stars_of(0) == 0 and not ended and not paused and not auto:
		var cell := -1
		for i in sim.cells.size():
			if sim.fire[i] > 0.0: cell = i
		_hand.visible = cell >= 0 and int(Save.d.stats.get("wins", 0)) == 0 and sim.saves < 3
		if _hand.visible:
			var p := view.cam.unproject_position(view.cell_pos(cell) + Vector3(0, 0.4, 0))
			_hand.position = p + Vector2(-46, 4 + 16.0 * sin(view.t * 7.0))

# ---------------------------------------------------------------- input
func _unhandled_input(e: InputEvent) -> void:
	if paused or ended or sim.over: return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press = e.position
			_dragging = false
			_drag_id = view.pick_building(e.position)
		else:
			_release(e.position)
	elif e is InputEventMouseMotion and _drag_id >= 0 and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		if not _dragging and e.position.distance_to(_press) > 26.0 and sim.buildings[_drag_id].alive:
			_dragging = true
			view.drag_id = _drag_id
			Snd.play("pick")
			Snd.buzz(12)
		if _dragging:
			view.drag_point = view.ground_point(e.position)
			var c := view.pick_cell(e.position)
			view.hover = c
			view.hover_ok = c >= 0 and sim.can_stand(c) and sim.energy >= Sim.COST_MOVE

func _release(at: Vector2) -> void:
	if _dragging:
		view.drag_id = -1
		view.hover = -1
		var c := view.pick_cell(at)
		if c >= 0 and _drag_id >= 0 and c != sim.buildings[_drag_id].cell:
			if not sim.act("move", _drag_id, c): Snd.play("no")
	else:
		_tap(at)
	_dragging = false
	_drag_id = -1

func _tap(at: Vector2) -> void:
	var c := view.pick_cell(at)
	if not sim.orb.is_empty():
		var op := view.cam.unproject_position(view.cell_pos(sim.orb.cell) + Vector3(0, 0.7, 0))
		if op.distance_to(at) < 95.0 and sim.act("orb", sim.orb.cell): return
	# a tap on the body of a building counts for the tile it stands on
	var b := view.pick_building(at)
	if b >= 0 and (tool == "fix" or c < 0 or _wants_building()):
		c = sim.buildings[b].cell
	if c < 0: return
	var ok := sim.act(tool, c, supply if _haz == "shortage" else -1)
	if not ok and sim.events.is_empty():
		view.hover = c
		view.hover_ok = false
		Snd.play("no")
		get_tree().create_timer(0.18).timeout.connect(func(): if not _dragging: view.hover = -1)

func _wants_building() -> bool:
	return tool == "special" and _haz in ["shortage", "quake", "gravity"]

# ---------------------------------------------------------------- pause and end
func back() -> void:
	if ended or (paused and main.sheet): return
	paused = true
	var v := main.open_sheet(tr("PAUSED"), "", false)
	v.add_child(Kit.button(tr("RESUME"), "play", Kit.GO, func():
		main.close_sheet()
		_count_in(), 56, 140))
	v.add_child(Kit.button(tr("RETRY"), "clock", Kit.VIOLET, func():
		_leave("retry")
		main.play(cfg)))
	v.add_child(Kit.button(tr("QUIT"), "home", Color("dedbe9"), func():
		_leave("menu")
		main.home()))

func _leave(how: String) -> void:
	# tells us where and why players walk away
	var t := _tag()
	t.merge({"how": how, "second": int(sim.time), "integrity": int(sim.integrity() * 100)})
	Native.track("round_quit", t)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and sim and not ended and not paused:
		back()

func _finish(won: bool) -> void:
	paused = true
	view.drag_id = -1
	view.hover = -1
	if auto: return
	await get_tree().create_timer(0.9).timeout
	if not is_inside_tree(): return
	if not won and not sim.revived and not _lose_shown and cfg.mode in ["campaign", "event"]:
		_lose_shown = true
		_offer_revive()
	else:
		_result(won)

func _offer_revive() -> void:
	Snd.play("lose")
	var v := main.open_sheet(tr("LOSE"), "", false)
	v.add_child(Kit.para(tr("LOSE_SUB") % int(sim.time), 46, Kit.INK))
	v.add_child(Kit.para(tr("AD_REVIVE_SUB")))
	v.add_child(Kit.ad_button(tr("AD_REVIVE"), Color("ff8fb5"), "revive", func(ok):
		main.close_sheet()
		if ok and sim.act("revive", 0): _count_in()
		else:
			main.toast(tr("AD_NONE"))
			_result(false), 52, 146))
	v.add_child(Kit.button(tr("NO_THANKS"), "", Color("dedbe9"), func():
		main.close_sheet()
		_result(false)))

func _result(won: bool) -> void:
	ended = true
	_hud.visible = false
	_hand.visible = false
	var stars := sim.stars()
	var score := sim.score()
	var pct := roundi(sim.integrity() * 100.0)
	main.learn_fps(_fps_n / maxf(0.1, _fps_t), _worst)
	var t := _tag()
	t.merge({"won": int(won), "stars": stars, "score": score, "integrity": pct, "second": int(sim.time), "revived": int(sim.revived), "actions": sim.log_actions.size()})
	Native.track("round_end", t)
	# --- rewards
	var gain := 10
	var fresh := 0
	var new_best := false
	if won:
		gain = 20 + stars * 15
		Save.bump("wins")
		if sim.lost == 0: Save.bump("noloss")
		if pct >= 100: Save.bump("perfect")
		if pct < 45: Save.bump("close")
		for h in cfg.hazards: Save.d.beaten[h[0]] = 1
	Save.bump("rounds")
	match cfg.mode:
		"campaign":
			var k := str(int(cfg.level))
			fresh = maxi(0, stars - Save.stars_of(cfg.level))
			gain += fresh * 20 + int(cfg.level)
			if won: Save.d.stars[k] = maxi(stars, Save.stars_of(cfg.level))
			new_best = score > int(Save.d.best.get(k, 0)) and won
			if new_best: Save.d.best[k] = score
			var total := 0
			for q in Save.d.best: total += int(Save.d.best[q])
			Native.submit("campaign", total)
		"daily":
			var k := str(int(cfg.day))
			if not Save.d.daily.has(k):
				Save.bump("dailies")
				gain += 60
			new_best = score > int(Save.d.daily.get(k, 0))
			if new_best: Save.d.daily[k] = score
			while Save.d.daily.size() > 40: Save.d.daily.erase(Save.d.daily.keys()[0])
			Native.submit("daily", score)
		"weekly":
			if won and int(Save.d.weekly.stage) == int(cfg.stage):
				Save.d.weekly.stage = int(cfg.stage) + 1
				Save.d.weekly.score = int(Save.d.weekly.score) + score
				gain += 50 * (int(cfg.stage) + 1)
				if int(Save.d.weekly.stage) == 3:
					Save.bump("weeklies")
					Native.submit("weekly", int(Save.d.weekly.score))
		"event":
			var dt := Time.get_datetime_dict_from_system(true)
			var key := "%d_%d" % [dt.year + (1 if dt.month == 12 else 0), int(cfg.season)]
			if won and int(Save.d.event.get(key, 0)) == int(cfg.stage):
				Save.d.event[key] = int(cfg.stage) + 1
				gain += 40
		"friend":
			if int(cfg.get("target", 0)) > 0 and score > int(cfg.target): Save.bump("duels")
	gain = int(gain * (1.0 + 0.06 * (int(Save.d.up.get("market", 1)) - 1)))
	Save.add_coins(gain)
	_show_result(won, stars, score, pct, gain, new_best)
	main.celebrate()

func _show_result(won: bool, stars: int, score: int, pct: int, gain: int, new_best: bool) -> void:
	Snd.play("win" if won else "lose")
	var shade := ColorRect.new()
	shade.color = Color(Kit.INK, 0.42)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.root.add_child(shade)
	var rays: Fx.Rays = null
	if won and stars > 0:
		rays = Fx.Rays.new()
		rays.radius = 820.0
		main.root.add_child(rays)
		rays.modulate.a = 0.0
		rays.create_tween().tween_property(rays, "modulate:a", 1.0, 0.6)
	var v := Kit.col(24)
	main.root.add_child(v)
	Kit.safe(v)
	var tl := Kit.title(tr("WIN"), 112) if won else Kit.title(tr("LOSE"), 104, Color.WHITE, Color("c9d4ff"), Color("1b1745"))
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tl)
	Kit.pop(tl)
	var sr := Kit.row(10)
	sr.custom_minimum_size.y = 230
	if rays: rays.follow = sr
	for i in 3:
		var s := Kit.icon("star" if i < stars else "star_off", 220 if i == 1 else 176)
		sr.add_child(s)
		if i < stars:
			Kit.pop(s, 0.35 + i * 0.28)
			get_tree().create_timer(0.45 + i * 0.28).timeout.connect(func():
				Snd.play("star", 1.0 + i * 0.12)
				if is_instance_valid(s): Fx.sparkle(main.root, s.get_global_rect().get_center(), 16))
	v.add_child(sr)
	v.add_child(Kit.grow())
	var c := Kit.col(18)
	c.add_child(Kit.label(tr("SAVED_PCT") % pct if won else tr("LOSE_SUB") % int(sim.time), 46))
	var r := Kit.row(60)
	var sv := Kit.col(-8)
	sv.add_child(Kit.label(tr("NEW_BEST") if new_best else tr("SCORE"), 40, Kit.CORAL if new_best else Kit.DIM))
	var scl := Kit.label("0", 84)
	sv.add_child(scl)
	Fx.count(scl, score, 1.1)
	r.add_child(sv)
	var cr := Kit.row(12)
	cr.add_child(Kit.icon("coin", 84))
	var gl := Kit.label(Kit.plus(0), 72, Color("e08a00"))
	cr.add_child(gl)
	Fx.count(gl, gain, 1.0, true)
	r.add_child(cr)
	c.add_child(r)
	if cfg.mode == "friend":
		if int(cfg.get("target", 0)) > 0:
			c.add_child(Kit.label(tr("DUEL_WON") if score > int(cfg.target) else tr("DUEL_LOST"), 46, Kit.TEAL if score > int(cfg.target) else Kit.CORAL))
		c.add_child(Kit.label(Levels.encode(int(cfg.seed), int(cfg.get("d10", 7)), score), 66, Kit.VIOLET))
	# Two placements of the same optional offer are compared: beside the score, or below "Next".
	var ad: Button = null
	var held: Array[Button] = []         # lambdas copy locals, so the button travels in an array
	if gain >= 20:
		ad = Kit.ad_button("%s  %s" % [tr("AD_DOUBLE"), Kit.plus(gain)], Color("ff8fb5"), "double_" + "ab"[int(Save.d.bucket)], func(ok):
			if ok and not _doubled:
				_doubled = true
				Save.add_coins(gain)
				gl.text = Kit.plus(gain * 2)
				Kit.pop(gl)
				Snd.play("coin")
				held[0].visible = false
			elif not ok: main.toast(tr("AD_NONE")))
	if ad: held.append(ad)
	if ad and int(Save.d.bucket) == 0: c.add_child(ad)
	v.add_child(Kit.frame(c, Kit.FRAME if won else Color("8a7fd6")))
	var nxt := Kit.row(20)
	if won and cfg.mode == "campaign" and Save.level_open(int(cfg.level) + 1):
		var b := Kit.button(tr("NEXT"), "play", Kit.GO, func(): main.play(Levels.campaign(int(cfg.level) + 1, Save.perks())), 60, 160)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nxt.add_child(b)
		Fx.shine(b, 2.6, 1.4)
	else:
		var b := Kit.button(tr("RETRY"), "clock", Kit.CORAL, func(): main.play(cfg) if cfg.mode != "campaign" else main.play(Levels.campaign(int(cfg.level), Save.perks())), 56, 160)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nxt.add_child(b)
	v.add_child(nxt)
	if ad and int(Save.d.bucket) == 1: v.add_child(ad)
	var low := Kit.row(20)
	low.add_child(Kit.button("", "home", Kit.VIOLET, main.home, 48, 128))
	var sh := Kit.button(tr("SHARE"), "share", Kit.TEAL, _share.bind(pct, score))
	sh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	low.add_child(sh)
	if Native.on_phone():
		var cl := Kit.button(tr("SHARE_CLIP"), "video", Kit.SKY, _share_clip.bind(pct, score))
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		low.add_child(cl)
	v.add_child(low)
	if won:
		get_tree().create_timer(0.3).timeout.connect(func(): if is_inside_tree(): Fx.confetti(main.root))

func _share_text(pct: int, score: int) -> String:
	var s := tr("SHARE_TEXT") % [pct, score]
	if cfg.mode == "friend": s += "\n" + tr("CODE_TEXT") % Levels.encode(int(cfg.seed), int(cfg.get("d10", 7)), score)
	return s + "\n" + tr("APP")

func _share(pct: int, score: int) -> void:
	Native.track("share", {"kind": "image", "mode": cfg.mode})
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_png("user://share.png")
	Native.share(_share_text(pct, score), "user://share.png")
	if not Native.on_phone(): main.toast(tr("COPIED"))

func _share_clip(pct: int, score: int) -> void:
	Native.track("share", {"kind": "clip", "mode": cfg.mode})
	var v := main.open_sheet(tr("SHARE_CLIP"), "", false)
	var l := Kit.label(tr("MAKING_CLIP") % 0, 46)
	v.add_child(l)
	var rec := Clip.new()
	add_child(rec)
	rec.progress.connect(func(p): l.text = tr("MAKING_CLIP") % int(p * 100))
	var path: String = await rec.record_to_phone(cfg, sim.log_actions, view.levels)
	rec.queue_free()
	main.close_sheet()
	if path != "": Native.share(_share_text(pct, score), path)
	else: _share(pct, score)
