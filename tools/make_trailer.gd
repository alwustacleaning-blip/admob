extends SceneTree
## Films one trailer segment by replaying a bot round through the same Clip class players use.
## tests/gd.sh tools/make_trailer.gd --fresh <outdir> <segment>
const SEG := [
	{"n": "0", "cfg": ["meteor", 1.25, 0, 7], "from": 31.0, "len": 4.6, "text": "60 seconds.\nOne tiny city."},
	{"n": "1", "cfg": ["flood", 1.15, 0, 6], "from": 27.0, "len": 4.4, "text": "Drag it\nto safety!"},
	{"n": "2", "cfg": ["cat", 1.2, 3, 30], "from": 9.0, "len": 5.0, "text": "Oh no.\nGiant cat."},
	{"n": "3", "cfg": ["quake", 1.2, 1, 17], "from": 26.0, "len": 4.4, "text": "Can you save\nthem all?"}]
func _init() -> void: _go()
func _go() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	var g: Dictionary = SEG[int(a[2])]
	var K = load("res://src/ui/kit.gd")
	root.get_node("Save").d.set.lang = a[3] if a.size() > 3 else "en"
	root.get_node("Save").apply_language()
	var cfg := {"mode": "trailer", "seed": 500 + int(g.cfg[3]), "radius": 3, "buildings": 9, "hazards": [[g.cfg[0], 2.0, g.cfg[1]]], "city": g.cfg[2]}
	# play it first, slightly clumsy so there is drama
	var s := Sim.new(cfg)
	var bot := Bot.new(1.0, 0.8)
	while not s.over:
		s.step(); bot.tick(s); s.events.clear()
	var clip = load("res://src/ui/clip.gd").new()
	root.add_child(clip)
	clip.start(cfg, s.log_actions, {"home": 4, "tower": 4}, Vector2i(720, 1280))
	clip.advance(g.from - 0.5, false)
	for i in 15: clip.advance(1.0 / 30.0)
	var ui: Control = clip._timer.get_parent()
	var l: Label = K.label(g.text, 128, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 40)
	l.add_theme_constant_override("line_spacing", -30)
	l.position = Vector2(0, 1345)
	l.size = Vector2(1080, 330)
	ui.add_child(l)
	var ev := []
	var n := int(g.len * 30)
	RenderingServer.render_loop_enabled = true
	for i in n:
		clip.advance(1.0 / 30.0)
		l.pivot_offset = l.size / 2
		l.scale = Vector2.ONE * (1.0 + 0.35 * maxf(0.0, 1.0 - i / 6.0))
		await process_frame
		await process_frame
		clip.vp.get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [a[1], g.n, i], 0.94)
	# sound cue list: rerun the logic and note what happens when
	var q := Sim.new(cfg)
	var k := 0
	while q.time < g.from + g.len and not q.over:
		q.step()
		while k < s.log_actions.size() and s.log_actions[k][0] <= q.steps:
			q.act(s.log_actions[k][1], s.log_actions[k][2], s.log_actions[k][3]); k += 1
		for e in q.events:
			if q.time >= g.from: ev.append([q.time - g.from, e[0], str(e[1]) if e.size() > 1 else ""])
		q.events.clear()
	var f := FileAccess.open("%s/%s.json" % [a[1], g.n], FileAccess.WRITE)
	f.store_string(JSON.stringify({"len": n / 30.0, "ev": ev}))
	f.close()
	print("segment ", g.n, " ", n, " frames ", ev.size(), " cues, integrity ", s.integrity())
	quit()
