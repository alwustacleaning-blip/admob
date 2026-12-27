extends SceneTree
## Drives the real app with real touch events: first launch, tutorial, first win,
## next level, drag and drop, wall, pause, loss, revive ad, double ad, upgrade, language, friend code.
## tests/gd.sh tests/play.gd --fresh
var m: Node
var S: Node
var N: Node
var fails := 0
func _init() -> void: _go()
func ok(c: bool, w: String) -> void:
	print("  ok   " if c else "  FAIL ", w)
	if not c: fails += 1
func wait(n: int) -> void:
	for i in n: await process_frame
func ev(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	e.global_position = at
	root.push_input(e, true)
func tap(at: Vector2) -> void:
	ev(at, true); await wait(2); ev(at, false); await wait(2)
func drag(a: Vector2, b: Vector2) -> void:
	ev(a, true); await wait(2)
	for i in 8:
		var e := InputEventMouseMotion.new()
		e.position = a.lerp(b, (i + 1) / 8.0); e.global_position = e.position
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(e, true); await wait(1)
	ev(b, false); await wait(2)
func find(text: String, n: Node = null) -> Button:
	if n == null: n = m.root
	for c in n.get_children():
		if c.is_queued_for_deletion(): continue
		if c is Button and (c as Button).is_visible_in_tree():
			for l in c.find_children("*", "Label", true, false):
				if (l as Label).text.begins_with(text): return c
		var r := find(text, c)
		if r: return r
	return null
func press(key: String) -> bool:
	var b := find(root.tr(key))
	if b == null:
		print("       no button ", key); return false
	await tap(b.get_global_rect().get_center())
	return true
func cell_at(g, i: int) -> Vector2: return g.view.cam.unproject_position(g.view.cell_pos(i))

func _go() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false      # headless of pixels; logic and input still run (--fixed-fps)
	root.size = Vector2i(540, 1140)
	S = root.get_node("Save"); N = root.get_node("Native")
	S.d.set.lang = "en"; S.apply_language()
	m = load("res://src/main.tscn").instantiate()
	root.add_child(m)
	await wait(10)
	ok(m.screen == "round" and m.sheet != null, "first launch opens the tutorial card")
	ok(await press("GOT_IT"), "tap Got it")
	await wait(70)
	var g = m.game
	ok(not g.paused and g.sim.time > 0.1, "round is running")
	# play level 1 by hand: tap every fire
	var taps := 0
	while not g.sim.over:
		var c := -1
		for i in g.sim.cells.size():
			if g.sim.fire[i] > 0.0: c = i
		if c >= 0 and g.sim.energy >= 1.0:
			await tap(cell_at(g, c)); taps += 1
		await wait(12)
	ok(g.sim.won and g.sim.stars() == 3, "won level 1 with %d taps, %d stars" % [taps, g.sim.stars()])
	await wait(80)
	ok(S.stars_of(0) == 3 and S.d.ach.has("first"), "stars and achievement saved")
	var before: int = S.coins()
	ok(await press("AD_DOUBLE"), "tap the optional double ad")
	await wait(50)
	ok(S.coins() > before, "ad reward paid once (%d -> %d)" % [before, S.coins()])
	ok(await press("NEXT"), "tap Next")
	await wait(80)
	g = m.game
	ok(g.cfg.level == 1, "level 2 started")
	# drag a building
	var b = g.sim.buildings[1]
	var to := -1
	for i in g.sim.cells.size():
		if g.sim.can_stand(i) and g.sim.tree[i] == 0: to = i
	await drag(g.view.cam.unproject_position(g.view.bviews[1].pos + Vector3(0, 0.6, 0)), cell_at(g, to))
	ok(b.cell == to, "drag and drop moves the building")
	ok(await press("WALL"), "pick the wall")
	var w := -1
	for i in g.sim.cells.size():
		if g.sim.can_stand(i) and i != to: w = i
	await wait(60)
	await tap(cell_at(g, w))
	ok(g.sim.wall[w] > 0.0, "tap builds a wall")
	g.back(); await wait(20)
	var t0: float = g.sim.time
	await wait(40)
	ok(g.sim.time == t0, "pause stops the clock")
	ok(await press("RESUME"), "resume")
	await wait(60)
	ok(g.sim.time > t0, "clock runs again")
	# lose, revive with an ad, lose again
	for x in g.sim.buildings: x.hp = x.max_hp * 0.2
	await wait(80)
	ok(find(root.tr("AD_REVIVE")) != null, "loss offers a second chance")
	await press("AD_REVIVE")
	await wait(90)
	ok(g.sim.revived and not g.paused and g.sim.integrity() > 0.5, "ad revives the city")
	g.sim.dome = 0.0
	for x in g.sim.buildings: x.hp = x.max_hp * 0.2
	await wait(90)
	ok(g.ended and find(root.tr("AD_REVIVE")) == null, "second loss goes to the result")
	await wait(20)
	m.home(); await wait(20)
	ok(m.screen == "home" and m.game == null, "home")
	# ad that fails to load must not block or pay
	N.sim_ads = false
	S.add_coins(500); var c0: int = S.coins()
	m.open("build"); await wait(20)
	await press("AD_COINS"); await wait(40)
	ok(S.coins() == c0, "no ad, no reward")
	N.sim_ads = true
	m.open("gift"); await wait(20)
	await press("CLAIM"); await wait(20)
	ok(int(S.d.gift) == S.today() and S.coins() > c0, "daily gift")
	m.open("friends"); await wait(10)
	var code: String = load("res://src/core/levels.gd").encode(777, 7, 5000)
	(m.root.find_children("*", "LineEdit", true, false)[0] as LineEdit).text = code
	var btns = m.root.find_children("*", "Button", true, false)
	await tap(btns[btns.size() - 1].get_global_rect().get_center())
	await wait(10)
	ok(m.game != null and m.game.cfg.seed == 777 and m.game.cfg.target == 5000, "friend code starts the same city")
	m.home(); await wait(10)
	m.open("settings"); await wait(10)
	var ar := find("العربية")
	await tap(ar.get_global_rect().get_center()); await wait(10)
	ok(root.tr("PLAY") == "العب" and m.root.is_layout_rtl(), "Arabic switches text and direction")
	# leak check: many rounds
	var n0 := Performance.get_monitor(Performance.OBJECT_COUNT)
	for i in 6:
		m.play(load("res://src/core/levels.gd").campaign(i)); await wait(6)
		m.home(); await wait(6)
	var n1 := Performance.get_monitor(Performance.OBJECT_COUNT)
	ok(n1 - n0 < 250, "no object leak over 6 rounds (%+d)" % (n1 - n0))
	var evs := {}
	for e in N.log_events: evs[e[0]] = int(evs.get(e[0], 0)) + 1
	ok(evs.has("round_start") and evs.has("round_end") and evs.has("ad_result") and evs.has("ad_offer_shown"), "analytics events " + str(evs))
	print("FAILED %d" % fails if fails else "all passed")
	quit(fails)
