extends SceneTree
## Opens every screen in one language and saves pictures.
## tests/gd.sh tests/tour.gd --fresh <lang> <outdir> [name,name...]
var main: Node
var out := ""
var S: Node

func _init() -> void: _go()

func shot(n: String) -> void:
	for i in 26: await process_frame            # let tweens finish undrawn (--fixed-fps)
	RenderingServer.render_loop_enabled = true
	for i in 4: await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
	RenderingServer.render_loop_enabled = false

func _go() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	out = a[2]
	var only := a[3].split(",") if a.size() > 3 else PackedStringArray()
	root.size = Vector2i(540, 1140)
	S = root.get_node("Save")
	S.d.set.lang = a[1]
	S.apply_language()
	S.d.coins = 1240
	S.d.seen = {"intro": 1}
	for n in 13: S.d.stars[str(n)] = 2 + n % 2
	for n in 13: S.d.best[str(n)] = 9000 + n * 311
	S.d.up = {"home": 4, "tower": 7, "plant": 3, "hospital": 2, "market": 1, "school": 1, "station": 5}
	S.d.stats = {"wins": 9, "orbs": 22, "moves": 80}
	S.d.ach = {"first": 1, "stars10": 1}
	main = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	for s in ["home", "map", "events", "build", "friends", "awards", "ranks", "settings", "gift"]:
		if only.size() > 0 and not only.has(s): continue
		if s == "home": main.home()
		else: main.open(s)
		await shot(s)
	var L = load("res://src/core/levels.gd")
	for r in [["card", 5, 0.0], ["round", 5, 22.0], ["short", 12, 20.0], ["pause", 2, 12.0], ["revive", 11, 60.0], ["result", 1, 60.0]]:
		if only.size() > 0 and not only.has(r[0]): continue
		S.d.seen = {"intro": 1} if r[0] == "card" else {"intro": 1, "fire": 1, "flood": 1, "meteor": 1, "sand": 1, "shortage": 1}
		main.play(L.campaign(r[1]))
		var g = main.game
		if r[0] != "card":
			for i in 60: await process_frame
			var bot = load("res://src/core/bot.gd").new(1.3, 0.8)
			while g.sim.time < r[2] and not g.sim.over:
				g.sim.step()
				if r[0] != "revive": bot.tick(g.sim)
				if g.sim.time < r[2] - 1.0 and not g.sim.over: g.sim.events.clear()
				if g.sim.time > r[2] - 1.2: g.view.frame(0.05)
			if r[0] == "pause": g.back()
			if g.sim.over: for i in 110: await process_frame
		await shot(r[0])
	quit()
