extends SceneTree
## Renders the launcher icon, adaptive layers, splash and feature graphic from game models.
## tests/gd.sh tools/make_icon.gd
func _init() -> void: _go()

func scene(size: Vector2i, transparent: bool) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.own_world_3d = true
	vp.transparent_bg = transparent
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR if transparent else Environment.BG_COLOR
	e.background_color = Color("3b2f9e")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c9c4ff")
	e.ambient_light_energy = 0.6
	we.environment = e
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.75, 0.55, 0)
	sun.light_energy = 0.86
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40
	vp.add_child(sun)
	return vp

func put(vp: Node, mesh: Mesh, pos: Vector3, rot := Vector3.ZERO, s := 1.0, glow := 1.2) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = CityView.toy(glow)
	m.position = pos; m.rotation = rot; m.scale = Vector3.ONE * s
	vp.add_child(m)
	return m

func building(vp: Node, type: String, variant: int, pos: Vector3, s := 1.0, rot := Vector3.ZERO, level := 1, alarm := 0.0) -> void:
	## A modern building as the game draws it; with alarm, red windows and a glowing roof beacon.
	var d := MeshKit.building(type, variant, level, 0)
	var b := put(vp, d.mesh, pos, rot, s)
	var mat := b.material_override as ShaderMaterial
	mat.set_shader_parameter("matte", 1.0)
	mat.set_shader_parameter("sky", Color("c4dcff"))
	mat.set_shader_parameter("alarm", alarm)
	if alarm <= 0.0: return
	var g := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	g.mesh = q
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = CityView.glow_tex()
	gm.albedo_color = Color(1.0, 0.16, 0.1, 0.9)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	g.material_override = gm
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.position = Vector3(0, d.top - 0.02, 0)
	b.add_child(g)

func dial(vp: Node, z: float, r := 2.0) -> void:
	# an upright clock face behind the hero; ten seconds are already gone
	var k := MeshKit.new()
	k.cyl(60, r + 0.34, r + 0.34, 0, 0.3, Color("e9b44c"))
	k.cyl(60, r + 0.16, r + 0.10, 0.3, 0.06, Color("bfe0ff"))
	put(vp, k.build(), Vector3(0, 0, z), Vector3(PI / 2, 0, 0))
	for i in 60:
		if i % 5: continue
		var a := TAU * i / 60
		var t := MeshKit.new()
		t.block(0.16, 0.42, 0, 0.1, Color("ff5a5a") if i < 12 else Color("2b2850"), Vector2.ZERO, 0.04)
		put(vp, t.build(), Vector3(sin(a) * (r - 0.16), cos(a) * (r - 0.16), z + 0.36), Vector3(PI / 2, 0, 0)).rotate_z(-a)

func hero(vp: Node) -> void:
	dial(vp, -1.6)
	building(vp, "home", 0, Vector3(0, -1.12, 0), 2.05, Vector3(0, -0.32, 0), 4, 0.6)
	put(vp, MeshKit.meteor(), Vector3(1.55, 1.55, 0.6), Vector3(0.4, 0.5, 0), 1.25, 1.6)
	var fm := ShaderMaterial.new()
	fm.shader = load("res://assets/shaders/flame.gdshader")
	var fl := put(vp, MeshKit.flame(), Vector3(1.78, 1.85, 0.3), Vector3(0, 0, -0.75), 1.25)
	fl.material_override = fm

func cam(vp: Node, pos: Vector3, look: Vector3, fov: float) -> void:
	var c := Camera3D.new()
	vp.add_child(c)
	c.fov = fov
	c.position = pos
	c.look_at(look)

func grab(vp: SubViewport) -> Image:
	RenderingServer.render_loop_enabled = true
	for i in 4: await process_frame
	RenderingServer.render_loop_enabled = false
	return vp.get_texture().get_image()

func gradient(size: Vector2i, a: Color, b: Color) -> Image:
	var im := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var d := Vector2(x - size.x * 0.5, y - size.y * 0.42).length() / size.x
			im.set_pixel(x, y, a.lerp(b, clampf(d * 1.35, 0, 1)))
	return im

## Radial gradient with soft sun rays from the middle, the casual-game backdrop.
func burst(size: Vector2i, a: Color, b: Color, rays := 18, strength := 0.16) -> Image:
	var im := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var c := Vector2(size.x * 0.5, size.y * 0.44)
	for y in size.y:
		for x in size.x:
			var p := Vector2(x, y) - c
			var d := p.length() / size.x
			var col := a.lerp(b, clampf(d * 1.45, 0, 1))
			var stripe := smoothstep(0.42, 0.58, 0.5 + 0.5 * cos(atan2(p.y, p.x) * rays))
			col = col.lerp(Color.WHITE, stripe * strength * (1.0 - clampf(d * 1.3, 0, 1)))
			col = col.lerp(Color("fff4c2"), 0.32 * clampf(1.0 - d * 3.2, 0, 1))   # warm glow behind the hero
			im.set_pixel(x, y, col)
	return im

## Light rays and a glow on a transparent image, for the splash over its dark colour.
func rays_alpha(size: Vector2i, rays := 18) -> Image:
	var im := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var c := Vector2(size.x * 0.5, size.y * 0.5)
	for y in size.y:
		for x in size.x:
			var p := Vector2(x, y) - c
			var d := p.length() / (size.x * 0.5)
			var stripe := smoothstep(0.42, 0.58, 0.5 + 0.5 * cos(atan2(p.y, p.x) * rays))
			var a := stripe * 0.14 * clampf(1.0 - d, 0, 1) + 0.38 * clampf(1.0 - d * 1.6, 0, 1) ** 2
			im.set_pixel(x, y, Color(0.75, 0.7, 1.0, a))
	return im

func _go() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	var A := Color("9a7dff")
	var B := Color("33248f")
	var v := scene(Vector2i(1024, 1024), true)
	hero(v)
	cam(v, Vector3(0, 0.6, 11), Vector3(0, 0.06, 0), 27.5)
	var fg: Image = await grab(v)
	fg.convert(Image.FORMAT_RGBA8)
	var icon := burst(Vector2i(1024, 1024), A, B)
	icon.blend_rect(fg, Rect2i(0, 0, 1024, 1024), Vector2i.ZERO)
	icon.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	icon.save_png("res://store/graphics/icon_512.png")
	icon.save_png("res://assets/tex/icon.png")
	var sm := icon.duplicate()
	sm.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	sm.save_png("res://assets/tex/icon_192.png")
	# adaptive icon: the launcher may crop to the middle 66%
	var f2: Image = fg.duplicate()
	f2.resize(300, 300, Image.INTERPOLATE_LANCZOS)
	var ad := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	ad.blit_rect(f2, Rect2i(0, 0, 300, 300), Vector2i(66, 66))
	ad.save_png("res://assets/tex/icon_fg.png")
	burst(Vector2i(432, 432), A, B).save_png("res://assets/tex/icon_bg.png")
	# monochrome layer for themed icons
	var mono := ad.duplicate()
	for y in 432:
		for x in 432:
			var c: Color = mono.get_pixel(x, y)
			mono.set_pixel(x, y, Color(1, 1, 1, c.a * (0.25 + 0.75 * smoothstep(0.35, 0.8, c.get_luminance()))))
	mono.save_png("res://assets/tex/icon_mono.png")
	var sp := rays_alpha(Vector2i(640, 640))
	var f3: Image = fg.duplicate()
	f3.resize(440, 440, Image.INTERPOLATE_LANCZOS)      # room around it: phones scale the splash to full width
	sp.blend_rect(f3, Rect2i(0, 0, 440, 440), Vector2i(100, 100))
	sp.save_png("res://assets/tex/splash.png")
	# feature graphic 1024x500: no text except the name, nothing near the edges
	var w := SubViewport.new()
	w.size = Vector2i(2048, 1000)
	w.own_world_3d = true
	w.msaa_3d = Viewport.MSAA_4X
	w.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(w)
	var cv := CityView.new()
	w.add_child(cv)
	var s := Sim.new({"seed": 31, "radius": 3, "buildings": 8, "hazards": [["meteor", 2.0, 1.3], ["cat", 2.0, 0.6]]})
	cv.setup(s, 0)
	while s.time < 12.0:
		s.step(); s.events.clear(); cv.frame(Sim.DT)
	for b in s.buildings: b.hp = b.max_hp
	s.marks.clear()
	for q in [[4, 0.45], [9, 0.8], [1, 1.1]]: s._mark("meteor", s.buildings[q[0] % 8].cell if q[0] != 9 else 20, q[1])
	for m in s.marks: m.max = 2.5
	cv.cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cv.cam.fov = 24
	cv.cam_pitch = 0.62
	cv.cam_look = Vector3(-6.4, 0.6, 0)
	cv.cam_dist = 40.0
	for i in 12: cv.frame(0.016)
	cv.cam.position = Vector3(-6.4, 20.5, 28.0)
	cv.cam.look_at(Vector3(-6.4, 0.9, 0))
	var ui := Control.new()
	var K = load("res://src/ui/kit.gd")      # needs the autoloads, so not at compile time
	ui.theme = K.theme()
	w.add_child(ui)
	var t: Label = K.title("Panicopolis", 186)
	t.position = Vector2(20, 330)
	t.size = Vector2(900, 230)
	ui.add_child(t)
	var sub: Label = K.ink(K.label("60 seconds a round", 84, Color.WHITE), Color("1b1745"), 84)
	sub.position = Vector2(20, 590)
	sub.size = Vector2(900, 100)
	ui.add_child(sub)
	var fi: Image = await grab(w)
	fi.convert(Image.FORMAT_RGB8)
	fi.resize(1024, 500, Image.INTERPOLATE_LANCZOS)
	fi.save_png("res://store/graphics/feature_1024x500.png")
	print("done")
	quit()
