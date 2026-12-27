extends SceneTree
## Store screenshots from real rounds, captioned in one language.
## tests/gd.sh tools/make_store.gd --fresh <lang>
const CAP := {
	"en": ["Save the city in 60 seconds!", "Drag buildings to high ground", "Yes, a giant cat", "Rewire the whole city", "Upgrade your modern city", "Beat your friends’ score"],
	"ar": ["أنقذ المدينة في 60 ثانية!", "اسحب المباني إلى الأرض المرتفعة", "نعم، قط عملاق", "أعد توصيل كهرباء المدينة", "طوّر مدينتك العصرية", "تجاوز نتيجة أصدقائك"],
	"es": ["¡Salva la ciudad en 60 segundos!", "Lleva los edificios a lo alto", "Sí, un gato gigante", "Devuelve la luz a la ciudad", "Mejora tu ciudad moderna", "Supera a tus amigos"],
	"hi": ["60 सेकंड में शहर बचाओ!", "इमारतों को ऊँचाई पर खींचें", "जी हाँ, एक विशाल बिल्ली", "पूरे शहर की बिजली जोड़ें", "अपना आधुनिक शहर अपग्रेड करें", "दोस्तों का स्कोर तोड़ें"],
	"pt": ["Salve a cidade em 60 segundos!", "Arraste os prédios para o alto", "Sim, um gato gigante", "Religue a cidade inteira", "Melhore sua cidade moderna", "Supere seus amigos"],
	"fr": ["Sauve la ville en 60 secondes !", "Mets les bâtiments à l’abri", "Oui, un chat géant", "Rebranche toute la ville", "Améliore ta ville moderne", "Bats le score de tes amis"]}
const BG := ["ff6b6b", "3fa0ff", "7c5cff", "2b2850", "22b8a6", "ff9d3d"]
var main: Node
var S: Node
var K
var lang := "en"

func _init() -> void: _go()

func draw() -> Image:
	RenderingServer.render_loop_enabled = true
	for i in 4: await process_frame
	RenderingServer.render_loop_enabled = false
	return root.get_texture().get_image()

func play_until(cfg: Dictionary, from: float, good: Callable) -> void:
	main.play(cfg)
	var g = main.game
	for i in 110: await process_frame
	var bot = load("res://src/core/bot.gd").new(1.3, 0.75)
	while not g.sim.over:
		g.sim.step()
		bot.tick(g.sim)
		var ev = g.sim.events.duplicate()
		g.sim.events.clear()
		if g.sim.time > from - 2.0:
			for e in ev: g.view.on_event(e)
			g.view.frame(0.05)
		if g.sim.time > from and good.call(g.sim): break
	g.paused = true
	g._hint_t = 0.0
	for i in 20: await process_frame

func _go() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	K = load("res://src/ui/kit.gd")
	lang = OS.get_cmdline_user_args()[1]
	root.size = Vector2i(1080, 1920)
	S = root.get_node("Save")
	S.d.set.lang = lang
	S.apply_language()
	S.d.coins = 2480
	S.d.gift = S.today()
	S.d.seen = {"intro": 1}
	for h in Sim.HAZARDS: S.d.seen[h] = 1
	for n in 24: S.d.stars[str(n)] = 3
	for a in S.ACH: S.d.ach[a] = 1
	S.d.up = {"home": 7, "tower": 10, "plant": 7, "hospital": 4, "market": 7, "school": 4, "station": 10}
	main = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	var L = load("res://src/core/levels.gd")
	var P = S.perks()
	var shots: Array[Image] = []
	await play_until(L.campaign(7, P), 18.0, func(s): return s.marks.filter(func(m): return m.t < 0.9 and m.t > 0.4).size() >= 1 and s.marks.size() >= 2 and s.integrity() < 0.97)
	shots.append(await draw())
	await play_until(L.campaign(6, P), 34.0, func(_s): return true)
	shots.append(await draw())
	await play_until(L.campaign(30, P), 14.0, func(s): return s.cats.size() > 0 and Sim.dist(s.cells[s.cats[0].cell], Vector2i(0, 1)) <= 2)
	shots.append(await draw())
	await play_until(L.campaign(24, P), 16.0, func(s): return s.buildings.filter(func(b): return b.powered).size() in [5, 6, 7])
	shots.append(await draw())
	main.home()
	for i in 40: await process_frame
	shots.append(await draw())
	var cfg = L.from_seed(4242, 0.7, "friend")
	cfg["d10"] = 7
	cfg["target"] = 9120
	main.play(cfg)
	var g = main.game
	var bot = load("res://src/core/bot.gd").new(0.8, 0.97)
	for i in 110: await process_frame
	while not g.sim.over:
		g.sim.step(); bot.tick(g.sim)
		if not g.sim.over: g.sim.events.clear()
	for i in 140: await process_frame
	shots.append(await draw())
	main.queue_free()
	await process_frame
	# --- caption cards
	DirAccess.make_dir_recursive_absolute("res://store/screenshots/" + lang)
	for i in shots.size():
		var c := Control.new()
		c.theme = K.theme()
		c.layout_direction = Control.LAYOUT_DIRECTION_LTR   # absolute positions
		c.size = Vector2(1080, 1920)
		root.add_child(c)
		var bg := ColorRect.new()
		c.add_child(bg)      # inside the tree first: positions depend on the direction
		bg.color = Color(BG[i])
		bg.size = c.size
		var disc := Panel.new()
		c.add_child(disc)
		disc.size = Vector2(1500, 1500)
		disc.position = Vector2(-210, 560)
		var ds: StyleBoxFlat = K.box(Color(1, 1, 1, 0.13), 750)
		ds.corner_detail = 20
		disc.add_theme_stylebox_override("panel", ds)
		var l: Label = K.label(CAP[lang][i], 104, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 30)
		c.add_child(l)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", -26)
		l.position = Vector2(50, 40)
		l.size = Vector2(980, 330)
		var frame := Panel.new()
		c.add_child(frame)
		frame.position = Vector2(108, 392)
		frame.size = Vector2(864, 1600)
		frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		var sb: StyleBoxFlat = K.box(Color("2b2850"), 70, 0, Color.TRANSPARENT, 0)
		frame.add_theme_stylebox_override("panel", sb)
		var t := TextureRect.new()
		frame.add_child(t)
		t.texture = ImageTexture.create_from_image(shots[i])
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.position = Vector2(14, 14)
		t.size = Vector2(836, 836.0 * 1920 / 1080)
		var im: Image = await draw()
		im.convert(Image.FORMAT_RGB8)
		im.save_jpg("res://store/screenshots/%s/%d.jpg" % [lang, i + 1], 0.92)
		c.free()
	print(lang, " done")
	quit()
