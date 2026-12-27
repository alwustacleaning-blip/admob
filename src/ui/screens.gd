class_name Screens extends RefCounted
## Menu screens. Each function fills Main.root.

static func _page(m: Main, title: String, dark := true) -> VBoxContainer:
	if dark:
		m.root.add_child(Fx.backdrop(Color("4b3fc0", 0.86), Color("1b1645", 0.95)))
	var v := Kit.col(28)
	m.root.add_child(v)
	Kit.safe(v)
	var top := Kit.row(24)
	var bk := Kit.button("", "back", Kit.VIOLET, m.home, 48, 112)
	if bk.is_layout_rtl() or TranslationServer.get_locale().begins_with("ar"):
		Kit.flip_icon(bk)
	top.add_child(bk)
	var l := Kit.title(title, 64, Color.WHITE, Color("dcd5ff"), Color("1b1645"))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(l)
	top.add_child(Kit.coin_chip(Save.coins()))
	v.add_child(top)
	return v

static func _scroll(v: Control) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	v.add_child(s)
	var c := Kit.col(24)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(c)
	return c

static func home(m: Main) -> void:
	var v := Kit.col(20)
	m.root.add_child(v)
	Kit.safe(v)
	var top := Kit.row(18)
	top.add_child(Kit.coin_chip(Save.coins()))
	var sc := Kit.coin_chip(0)
	(sc.get_child(0).get_child(0) as TextureRect).texture = CityView.icon("star")
	(sc.get_child(0).get_child(1) as Label).text = "%d/%d" % [Save.total_stars(), Levels.total() * 3]
	top.add_child(sc)
	top.add_child(Kit.grow())
	top.add_child(Kit.button("", "gear", Kit.VIOLET, m.open.bind("settings"), 48, 108))
	v.add_child(top)
	v.add_child(Kit.gap(8))
	var rays := Fx.Rays.new()
	rays.radius = 620.0
	rays.col = Color(1, 0.97, 0.8, 0.22)
	rays.glow = 0.4
	m.root.add_child(rays)
	m.root.move_child(rays, 0)
	var name_ := Kit.title(TranslationServer.translate("APP"), 124)
	name_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_.add_theme_constant_override("line_spacing", -34)
	rays.follow = name_
	v.add_child(name_)
	Kit.pop(name_, 0.05)
	v.add_child(Kit.grow())
	if int(Save.d.gift) != Save.today():
		var g := Kit.row()
		var gb := Kit.button(m.tr("GIFT"), "gift", Color("ff7fae"), m.open.bind("gift"), 44, 112)
		g.add_child(gb)
		v.add_child(g)
		Kit.pop(gb, 0.3)
		Fx.wiggle(gb.find_child("icon", true, false))
	var n := Save.next_level()
	var play := Kit.button("%s\n%s" % [m.tr("PLAY"), m.tr("LEVEL") % (n + 1)], "play", Kit.GO, func(): m.play(Levels.campaign(n, Save.perks())), 60, 214)
	var pl := play.find_child("text", true, false) as Label
	pl.add_theme_constant_override("line_spacing", -16)
	v.add_child(play)
	Fx.shine(play, 3.0, 1.0)
	Fx.pulse(play.find_child("icon", true, false), 0.1)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	for e in [["MAP", "globe", Kit.SKY, "map"], ["EVENTS", "calendar", Kit.TEAL, "events"], ["BUILD", "up", Kit.SUN, "build"], ["FRIENDS", "friends", Kit.VIOLET, "friends"], ["AWARDS", "medal", Color("f79a4b"), "awards"], ["RANKS", "trophy", Color("5b6bdb"), "ranks"]]:
		grid.add_child(_tile_button(m.tr(e[0]), e[1], e[2], m.open.bind(e[3])))
	v.add_child(grid)

static func _tile_button(text: String, ic: String, c: Color, on: Callable) -> Button:
	var b := Kit.button("", "", c, on, 40, 178)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k in b.get_children(): k.queue_free()
	var v := Kit.col(0)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_bottom = -Kit.LIP
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var edge := Gloss.shade(c, 0.34, 1.1)
	var ico := Kit.icon(ic, 84, Color.WHITE)
	v.add_child(Kit.shadowed(ico, edge) if ["globe", "up", "friends"].has(ic) else ico)
	var l := Kit.ink(Kit.label(text, 38, Color.WHITE), edge, 38)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(l)
	b.add_child(v)
	return b

static func map(m: Main, city := -1) -> void:
	var c := city if city >= 0 else Save.current_city()
	var v := _page(m, m.tr("CITY_%d" % c))
	var open := Save.city_open(c)
	var accent := Color(Themes.T[c].accent)
	var nav := Kit.row(18)
	for i in Levels.CITIES.size():
		var col := Color(Themes.T[i].accent) if Save.city_open(i) else Kit.DIM
		var b := Kit.button("" if not Save.city_open(i) else str(i + 1), "" if Save.city_open(i) else "lock", col, func(): m.clear(); map(m, i), 48, 118)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i == c:
			Kit.restyle(b, col, true)
		nav.add_child(b)
	v.add_child(nav)
	var hz := Kit.row(24)
	for h in Levels.CITIES[c].haz:
		var hv := Kit.col(0)
		hv.add_child(Kit.icon(h, 96))
		hv.add_child(Kit.label(m.tr("HZ_" + h), 36, Color.WHITE))
		hv.custom_minimum_size.x = 270
		hz.add_child(hv)
	v.add_child(hz)
	if not open:
		v.add_child(Kit.grow())
		var lk := Kit.col(20)
		lk.add_child(Kit.icon("lock", 160))
		lk.add_child(Kit.label(m.tr("NEED_STARS") % Levels.CITIES[c].need, 54, Color.WHITE))
		lk.add_child(Kit.label("%d / %d" % [Save.total_stars(), Levels.CITIES[c].need], 64, Kit.SUN))
		v.add_child(lk)
		v.add_child(Kit.grow())
		return
	var body := _scroll(v)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 24)
	body.add_child(grid)
	for k in Levels.PER_CITY:
		var n := c * Levels.PER_CITY + k
		var ok := Save.level_open(n)
		var b := Kit.button("", "", accent if ok else Color("8b88ad"), func(): m.play(Levels.campaign(n, Save.perks())), 48, 216)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not ok
		var face := accent if ok else Color("8b88ad")
		if ok and n == Save.next_level():
			face = Kit.GO
			Kit.restyle(b, face, true)
			Fx.shine(b, 2.8, 0.6)
		var bx := Kit.col(2)
		bx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bx.offset_bottom = -Kit.LIP
		bx.alignment = BoxContainer.ALIGNMENT_CENTER
		var r := Kit.row(12)
		r.add_child(Kit.ink(Kit.label(str(n + 1), 76, Color.WHITE), Gloss.shade(face, 0.34, 1.1), 60))
		if ok:
			for h in Levels.campaign(n).hazards: r.add_child(Kit.icon(h[0], 76))
		else:
			r.add_child(Kit.icon("lock", 60))
		bx.add_child(r)
		var st := Kit.row(4)
		for s in 3: st.add_child(Kit.icon("star" if Save.stars_of(n) > s else "star_off", 62 if s == 1 else 54))
		bx.add_child(st)
		b.add_child(bx)
		grid.add_child(b)

static func _card(ic: String, title: String, sub: String, col := Kit.PAPER) -> Array:
	## Returns [panel, column for extra rows]
	var v := Kit.col(18)
	var h := Kit.row(24)
	h.add_child(Kit.icon(ic, 110))
	var t := Kit.col(2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tl := Kit.label(title, 50, Kit.INK, HORIZONTAL_ALIGNMENT_LEFT)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_child(tl)
	t.add_child(Kit.para(sub, 36, Kit.DIM, HORIZONTAL_ALIGNMENT_LEFT))
	h.add_child(t)
	v.add_child(h)
	return [Kit.panel(v, col, 44, 32), v]

static func events(m: Main) -> void:
	var body := _scroll(_page(m, m.tr("EVENTS")))
	var day := Save.today()
	var dc := Levels.daily(day)
	var c1 := _card("calendar", m.tr("DAILY"), m.tr("DAILY_SUB"))
	body.add_child(c1[0])
	var r := Kit.row(20)
	for h in dc.hazards: r.add_child(Kit.icon(h[0], 84))
	r.add_child(Kit.grow())
	var best: int = int(Save.d.daily.get(str(day), 0))
	if best > 0: r.add_child(Kit.label("%s %s" % [m.tr("BEST"), Kit.comma(best)], 42))
	r.add_child(Kit.button(m.tr("PLAY"), "play", Kit.CORAL, func(): m.play(dc)))
	c1[1].add_child(r)
	# weekly
	var w: Dictionary = Save.d.weekly
	if int(w.week) != Save.week():
		w = {"week": Save.week(), "stage": 0, "score": 0}
		Save.d.weekly = w
	var c2 := _card("trophy", m.tr("WEEKLY"), m.tr("WEEKLY_SUB"))
	body.add_child(c2[0])
	var r2 := Kit.row(20)
	for s in 3: r2.add_child(Kit.icon("star" if int(w.stage) > s else "star_off", 72))
	r2.add_child(Kit.grow())
	if int(w.stage) >= 3:
		r2.add_child(Kit.label("%s  %s" % [m.tr("DONE"), Kit.comma(int(w.score))], 48, Kit.TEAL))
	else:
		r2.add_child(Kit.button(m.tr("STAGE") % [int(w.stage) + 1, 3], "play", Kit.VIOLET, func(): m.play(Levels.weekly(Save.week(), int(w.stage)))))
	c2[1].add_child(r2)
	# season
	var dt := Time.get_datetime_dict_from_system(true)
	var se := Levels.season(dt.month)
	var yr: int = dt.year + (1 if dt.month == 12 else 0)
	var key := "%d_%d" % [yr, se]
	var done: int = int(Save.d.event.get(key, 0))
	var c3 := _card(["freeze", "flood", "sand", "fire"][se], m.tr("SEASON_%d" % se), m.tr("SEASON_SUB"))
	body.add_child(c3[0])
	var r3 := Kit.row(14)
	for s in 7:
		var b := Kit.button(str(s + 1), "", Kit.TEAL if s < done else (Kit.CORAL if s == done else Color("c9c6dc")), func(): m.play(Levels.event(yr, dt.month, s, Save.perks())), 46, 108)
		b.custom_minimum_size.x = 108
		b.disabled = s > done
		r3.add_child(b)
	c3[1].add_child(r3)

static func build(m: Main) -> void:
	Save.finish_job()
	var v := _page(m, m.tr("BUILD"))
	var body := _scroll(v)
	if Save.cap_left("coins", 5) > 0:
		var r := Kit.row()
		r.add_child(Kit.ad_button("%s  %s" % [m.tr("AD_COINS"), Kit.plus(120)], Color("ff8fb5"), "build_coins", func(ok):
			if ok:
				Save.use_cap("coins")
				Save.add_coins(120)
				Snd.play("coin")
				m.open("build")
			else: m.toast(m.tr("AD_NONE"))))
		body.add_child(r)
	for t in Sim.TYPES:
		var lv: int = int(Save.d.up.get(t, 1))
		var c := _card({"home": "home", "tower": "up", "hospital": "heart", "plant": "blackout", "market": "coin", "school": "gift", "station": "fix"}[t], "%s  ·  %s" % [m.tr("B_" + t), m.tr("LV") % lv], m.tr("P_" + t))
		((c[1] as VBoxContainer).get_child(0).get_child(0) as TextureRect).modulate = Kit.VIOLET if ["home", "tower"].has(t) else Color.WHITE
		body.add_child(c[0])
		var r := Kit.row(18)
		c[1].add_child(r)
		var pips := Kit.row(6, BoxContainer.ALIGNMENT_BEGIN)
		for i in Save.MAX_LV:
			var p := Panel.new()
			p.custom_minimum_size = Vector2(26, 26)
			p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			p.add_theme_stylebox_override("panel", Kit.box(Kit.TEAL if i < lv else Color("dedbe9"), 13))
			pips.add_child(p)
		r.add_child(pips)
		r.add_child(Kit.grow())
		if not Save.d.job.is_empty() and Save.d.job.t == t:
			var left := Kit.label("", 42, Kit.VIOLET)
			r.add_child(left)
			var tick := Timer.new()
			tick.wait_time = 0.5
			tick.autostart = true
			var upd := func():
				var s := int(Save.d.job.get("end", 0)) - Save.now()
				if s <= 0:
					Save.finish_job()
					Snd.play("level")
					m.home_view = null if m.home_view == null else m.home_view
					m.ensure_home_view()
					m.open("build")
				else: left.text = m.tr("BUILDING") % Kit.clock(s)
			tick.timeout.connect(upd)
			left.add_child(tick)
			upd.call_deferred()
			var r2 := Kit.row()
			r2.add_child(Kit.ad_button(m.tr("AD_SPEED"), Color("ff8fb5"), "speed_build", func(ok):
				if ok:
					Save.finish_job(true)
					Snd.play("level")
					m.ensure_home_view()
					m.open("build")
				else: m.toast(m.tr("AD_NONE"))))
			c[1].add_child(r2)
		elif lv >= Save.MAX_LV:
			r.add_child(Kit.label(m.tr("MAX"), 48, Kit.TEAL))
		else:
			var cost := Save.up_cost(t)
			r.add_child(Kit.button(Kit.comma(cost), "coin", Kit.SUN if Save.coins() >= cost else Color("dedbe9"), func():
				if not Save.d.job.is_empty(): m.toast(m.tr("BUSY"))
				elif Save.coins() < cost: m.toast(m.tr("NOT_ENOUGH"), "coin"); Snd.play("no")
				elif Save.start_upgrade(t):
					Native.track("upgrade", {"type": t, "to": lv + 1})
					Snd.play("wall")
					m.celebrate()
					m.open("build")))

static func friends(m: Main) -> void:
	var body := _scroll(_page(m, m.tr("FRIENDS")))
	var c := _card("friends", m.tr("DUEL"), m.tr("DUEL_SUB"))
	((c[1] as VBoxContainer).get_child(0).get_child(0) as TextureRect).modulate = Kit.VIOLET
	body.add_child(c[0])
	c[1].add_child(Kit.button(m.tr("DUEL_NEW"), "play", Kit.CORAL, func():
		var d10 := 7
		var cfg := Levels.from_seed(randi() & 0xFFFFF, d10 / 10.0, "friend")
		cfg["d10"] = d10
		cfg["target"] = 0
		m.play(cfg)))
	var c2 := _card("share", m.tr("ENTER_CODE"), "")
	((c2[1] as VBoxContainer).get_child(0).get_child(0) as TextureRect).modulate = Kit.TEAL
	body.add_child(c2[0])
	var e := LineEdit.new()
	e.placeholder_text = "ABCDE-FGHJK"
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.max_length = 13
	e.custom_minimum_size.y = 130
	e.add_theme_font_size_override("font_size", 60)
	e.add_theme_color_override("font_color", Kit.INK)
	e.add_theme_color_override("font_placeholder_color", Kit.GREY)
	e.add_theme_stylebox_override("normal", Kit.box(Color("efeaf8"), 32))
	e.add_theme_stylebox_override("focus", Kit.box(Color("e2daf8"), 32))
	c2[1].add_child(e)
	c2[1].add_child(Kit.button(m.tr("PLAY"), "play", Kit.TEAL, func():
		var cfg := Levels.decode(e.text)
		if cfg.is_empty():
			Snd.play("no")
			m.toast(m.tr("BAD_CODE"))
		else: m.play(cfg)))

static func awards(m: Main) -> void:
	var body := _scroll(_page(m, m.tr("AWARDS")))
	for id in Save.ACH:
		var p := Save.ach_progress(id)
		var got: bool = Save.d.ach.has(id)
		var h := Kit.row(22)
		h.add_child(Kit.icon("medal", 92, Color.WHITE if got else Color(0.55, 0.53, 0.7, 0.55)))
		var t := Kit.col(8)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_child(Kit.para(m.tr("A_" + id), 42, Kit.INK, HORIZONTAL_ALIGNMENT_LEFT))
		if not got:
			t.add_child(bar(float(p[0]) / p[1], Kit.TEAL))
		h.add_child(t)
		h.add_child(Kit.label(m.tr("DONE") if got else "%d/%d" % p, 38, Kit.TEAL if got else Kit.DIM))
		body.add_child(Kit.panel(h, Kit.PAPER, 36, 26))

static func bar(v: float, c: Color, h := 22.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.001
	b.value = v
	b.custom_minimum_size.y = h
	b.add_theme_stylebox_override("background", Gloss.make(Color("dedbe9"), Gloss.Kind.SLOT, h / 2.0, 0))
	var f := Gloss.make(c, Gloss.Kind.BUTTON, h / 2.0, minf(5.0, h * 0.18))
	f.rim = 3.0
	f.shadow = 0.0
	f.tint(c)
	b.add_theme_stylebox_override("fill", f)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

static func ranks(m: Main) -> void:
	var body := _scroll(_page(m, m.tr("RANKS")))
	var c := _card("trophy", m.tr("RANKS"), m.tr("RANKS_OFF") if not Native.games_ready() else "")
	body.add_child(c[0])
	c[1].add_child(Kit.button("Google Play Games", "trophy", Kit.TEAL, func():
		if Native.games_ready(): Native.show_boards()
		elif Native.on_phone(): Native.games_sign_in()
		else: m.toast(m.tr("RANKS_OFF").left(40) + "…")))
	# The player's own records are always here, with or without an account.
	var c2 := _card("star", m.tr("BEST"), "")
	body.add_child(c2[0])
	var rows := []
	for k in Save.d.best: rows.append([int(k), int(Save.d.best[k])])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	var ds := 0
	for k in Save.d.daily: ds = maxi(ds, int(Save.d.daily[k]))
	if ds > 0: rows.push_front([-1, ds])
	for r in rows.slice(0, 11):
		var h := Kit.row(20)
		var l := Kit.label(m.tr("DAILY") if r[0] < 0 else m.tr("LEVEL") % (r[0] + 1), 42, Kit.INK, HORIZONTAL_ALIGNMENT_LEFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(Kit.label(Kit.comma(r[1]), 46, Kit.VIOLET))
		c2[1].add_child(h)

static func gift(m: Main) -> void:
	home(m)
	m.screen = "home"
	var amount := 60 + 20 * int(Save.d.up.get("school", 1))
	var n: int = int(Save.d.gift_n)
	var v := m.open_sheet(m.tr("GIFT"), "gift")
	v.add_child(Kit.para(m.tr("GIFT_SUB")))
	var r := Kit.row(50)
	r.add_child(_loot("coin", Kit.plus(amount)))
	r.add_child(_loot(["freeze", "dome", "heart"][n % 3], Kit.plus(1)))
	v.add_child(r)
	var give := func(mult: int):
		Save.d.gift = Save.today()
		Save.d.gift_n = n + 1
		Save.d.boosts[n % 3] = int(Save.d.boosts[n % 3]) + mult
		Save.add_coins(amount * mult)
		Native.track("daily_gift", {"n": n + 1, "mult": mult})
		Snd.play("level")
		m.home()
	v.add_child(Kit.button(m.tr("CLAIM"), "", Kit.TEAL, give.bind(1), 52, 136))
	v.add_child(Kit.ad_button(m.tr("AD_GIFT") + "  ×2", Color("ff8fb5"), "gift_double", func(ok):
		if ok: give.call(2)
		else: m.toast(m.tr("AD_NONE"))))

static func _loot(ic: String, text: String) -> VBoxContainer:
	var v := Kit.col(4)
	v.add_child(Kit.icon(ic, 150))
	v.add_child(Kit.label(text, 56))
	return v

static func settings(m: Main) -> void:
	var body := _scroll(_page(m, m.tr("SETTINGS")))
	var lang := Kit.col(18)
	lang.add_child(Kit.label(m.tr("LANGUAGE"), 48))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 16)
	var cur := TranslationServer.get_locale().left(2)
	for k in Save.LANGS:
		var b := Kit.button(Save.LANGS[k], "", Kit.VIOLET if k == cur else Color("dedbe9"), func():
			Save.d.set.lang = k
			Save.store()
			Save.apply_language()
			m.open("settings"), 42, 108)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(b)
	lang.add_child(g)
	body.add_child(Kit.panel(lang, Kit.PAPER, 44, 32))
	var sw := Kit.col(22)
	for e in [["music", "MUSIC"], ["sound", "SOUND"], ["haptics", "HAPTICS"], ["calm", "CALM"], ["analytics", "ANALYTICS"]]:
		var h := Kit.row(20)
		var l := Kit.para(m.tr(e[1]), 44, Kit.INK, HORIZONTAL_ALIGNMENT_LEFT)
		h.add_child(l)
		h.add_child(_switch(bool(Save.d.set[e[0]]), func(on):
			Save.d.set[e[0]] = on
			if e[0] == "analytics": Native.set_analytics(on)
			Save.store()))
		sw.add_child(h)
	body.add_child(Kit.panel(sw, Kit.PAPER, 44, 32))
	var q := Kit.col(18)
	q.add_child(Kit.label(m.tr("QUALITY"), 48))
	var qr := Kit.row(14)
	for i in 4:
		var b := Kit.button(m.tr("Q_%d" % i), "", Kit.TEAL if int(Save.d.set.quality) == i else Color("dedbe9"), func():
			Save.d.set.quality = i
			Save.store()
			m.apply_quality()
			m.open("settings"), 40, 104)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qr.add_child(b)
	q.add_child(qr)
	body.add_child(Kit.panel(q, Kit.PAPER, 44, 32))
	if Native.privacy_options_needed():
		body.add_child(Kit.button(m.tr("PRIVACY"), "lock", Kit.VIOLET, Native.show_privacy_options))
	body.add_child(Kit.label("v%s" % ProjectSettings.get_setting("application/config/version"), 32, Color(1, 1, 1, 0.6)))

static func _switch(on: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = on
	b.custom_minimum_size = Vector2(150, 84)
	b.layout_direction = Control.LAYOUT_DIRECTION_LTR
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var knob := Panel.new()
	knob.size = Vector2(68, 68)
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knob.add_theme_stylebox_override("panel", Kit.box(Color.WHITE, 34))
	b.add_child(knob)
	var paint := func(v: bool, anim: bool):
		for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(s, Kit.box(Kit.TEAL if v else Kit.GREY, 42))
		var to := Vector2(74 if v else 8, 8)
		if anim: b.create_tween().tween_property(knob, "position", to, 0.12)
		else: knob.position = to
	paint.call(on, false)
	b.toggled.connect(func(v):
		paint.call(v, true)
		cb.call(v)
		Snd.play("tap"))
	return b
