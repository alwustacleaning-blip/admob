class_name CityView extends Node3D
## Draws a Sim. Reads state every frame, turns sim events into effects.

const S3 := 1.7320508
const STEP_H := 0.34
const MARK_COL := {"meteor": Color("ff4d5e"), "quake": Color("ff7a3d"), "bolt": Color("ffe14d"), "gust": Color("e6f4ff")}

var sim: Sim
var theme_id := 0
var th: Dictionary
var cam: Camera3D
var sun: DirectionalLight3D
var cam_dist := 40.0
var cam_yaw := 0.0
var cam_pitch := 0.98
var cam_look := Vector3.ZERO
var shake := 0.0
var calm := false
var idle := false              # home screen: no clock, slow orbit
var levels := {}               # building type -> upgrade level, only changes looks
var bviews: Array[Dictionary] = []
var drag_id := -1
var drag_point := Vector3.ZERO
var hover := -1
var hover_ok := true
var t := 0.0
var low_fx := false

var _tiles: MultiMeshInstance3D
var _trees: MultiMeshInstance3D
var _flames: MultiMeshInstance3D
var _sand: MultiMeshInstance3D
var _water: MultiMeshInstance3D
var _marks: MultiMeshInstance3D
var _ticks: MultiMeshInstance3D
var _sea: MeshInstance3D
var _hand: Node3D
var _sky: ShaderMaterial
var _walls := {}
var _rods := {}
var _yarns := {}
var _cables := {}
var _cats: Array[Dictionary] = []
var _orb: MeshInstance3D
var _rocks: Array[Node3D] = []
var _gears: Array[Node3D] = []
var _bursts: Array[CPUParticles3D] = []
var _burst_i := 0
var _toy: ShaderMaterial
var _tree_scale := PackedFloat32Array()
var _dim := 0.0
var _flash_light := 0.0
var _env: Environment
var _dome: MeshInstance3D
var _base: Node3D
var _decor: Array[MultiMeshInstance3D] = []
var _spots: Array[Dictionary] = []    # ground decorations: cell, kind, slot, offset, turn, size, shown
var _birds: Array[Dictionary] = []
static var _puff_mesh: Mesh
static var _puff_mat: StandardMaterial3D

static var _glow_tex: Texture2D
const BSCALE := 1.4      # buildings are modelled about one unit wide
static var _icons := {}

static func toy(glow := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/toy.gdshader")
	m.set_shader_parameter("glow", glow)
	return m

func setup(s: Sim, city: int) -> void:
	for c in get_children():
		c.queue_free()
	for d in [_walls, _rods, _yarns, _cables]: d.clear()
	bviews.clear(); _cats.clear(); _rocks.clear(); _gears.clear(); _bursts.clear()
	_decor.clear(); _spots.clear(); _birds.clear()
	sim = s
	theme_id = city
	th = Themes.T[city]
	_toy = toy()
	_make_world()
	_make_tiles()
	_make_buildings()
	_make_fx()
	_make_birds()
	_sync(1.0)

func _mi(mesh: Mesh, mat: Material, parent: Node = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	parent.add_child(m)
	return m

func _mm(mesh: Mesh, mat: Material, n: int, custom := false, shadow := false) -> MultiMeshInstance3D:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = custom
	m.mesh = mesh
	m.instance_count = n
	for i in n:
		m.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
		m.set_instance_color(i, Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-15, -10, -15), Vector3(30, 25, 30))
	add_child(mi)
	return mi

static func flat(c: Vector2i) -> Vector3:
	return Vector3(S3 * (c.x + c.y * 0.5), 0, 1.5 * c.y)

func cell_pos(i: int) -> Vector3:
	var p := flat(sim.cells[i])
	p.y = sim.height[i] * STEP_H
	return p

func radius() -> float:
	return float(sim.cfg.get("radius", 3)) * S3 + 1.0

func _make_world() -> void:
	var R := radius()
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(th.sky[0])
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(th.amb)
	_env.ambient_light_energy = 0.62
	we.environment = _env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.95, 0.65, 0)
	sun.light_color = Color(th.sun)
	sun.light_energy = 1.05 if theme_id != 3 else 0.8
	sun.shadow_enabled = not low_fx
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_opacity = 0.62
	sun.shadow_blur = 1.4
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 26.0
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.near = 1.0
	cam.far = 200.0
	add_child(cam)
	cam_dist = (R + 1.25) / tan(deg_to_rad(13.0)) * 1.0
	var q := QuadMesh.new()
	q.size = Vector2(140, 260)
	_sky = ShaderMaterial.new()
	_sky.shader = preload("res://assets/shaders/sky.gdshader")
	_sky.set_shader_parameter("top", Color(th.sky[0]))
	_sky.set_shader_parameter("bottom", Color(th.sky[1]))
	_sky.set_shader_parameter("clouds", th.clouds)
	_sky.set_shader_parameter("stars", th.stars)
	_sky.render_priority = -100
	var sky := _mi(q, _sky, cam)
	sky.position = Vector3(0, 0, -120)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_base = Node3D.new()
	add_child(_base)
	_mi(MeshKit.clock_base(R, Color(th.accent)), _toy, _base)
	for g in [[14, 1.7, Vector3(-R * 0.62, -2.9, R * 0.52), Color("e9b44c")], [10, 1.15, Vector3(R * 0.66, -2.7, R * 0.50), Color("d98c5f")], [8, 0.8, Vector3(R * 0.30, -3.4, R * 0.62), Color("ffd980")]]:
		var m := _mi(MeshKit.gear(g[0], g[1], g[3]), _toy, _base)
		m.position = g[2]
		m.rotation.x = 1.1
		_gears.append(m)
	# the sixty lamps of the rim: one goes out every second
	var bm := MeshKit.new()
	bm.block(0.20, 0.42, 0, 0.20, Color.WHITE, Vector2.ZERO, 0.05)
	var tick_mat := StandardMaterial3D.new()
	tick_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tick_mat.vertex_color_use_as_albedo = true
	_ticks = _mm(bm.build(), tick_mat, 60)
	for i in 60:
		var a := TAU * i / 60.0
		var big := 1.45 if i % 5 == 0 else 1.0
		var b := Basis(Vector3.UP, -a).scaled(Vector3(big, big, big))
		_ticks.multimesh.set_instance_transform(i, Transform3D(b, Vector3(sin(a), 0, -cos(a)) * (R + 0.58) + Vector3(0, -0.13, 0)))
	_hand = Node3D.new()
	add_child(_hand)
	var hk := MeshKit.new()
	hk.ball(Vector3(0, 0.22, -(R + 0.58)), Vector3(0.30, 0.24, 0.36), MeshKit.lamp(Color("ff5a6e")), 10, 7)
	hk.ball(Vector3(0, 0.40, -(R + 0.68)), Vector3(0.10, 0.06, 0.10), MeshKit.lamp(Color("ffd0d6")), 6, 4)
	_mi(hk.build(), toy(1.4), _hand)
	var sea_mesh := CylinderMesh.new()
	sea_mesh.top_radius = R + 0.20
	sea_mesh.bottom_radius = R + 0.20
	sea_mesh.height = 0.02
	sea_mesh.radial_segments = 60
	sea_mesh.rings = 1
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://assets/shaders/water.gdshader")
	var deep := Color(th.sea)
	deep.a = 0.9
	wm.set_shader_parameter("deep", deep)
	_sea = _mi(sea_mesh, wm)
	_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _make_tiles() -> void:
	var n := sim.cells.size()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/tile.gdshader")
	_tiles = _mm(MeshKit.hex_tile(), mat, n, true, true)
	var r := RandomNumberGenerator.new()
	r.seed = int(sim.cfg.get("seed", 1))
	_tree_scale.resize(n)
	for i in n:
		_tiles.multimesh.set_instance_transform(i, Transform3D(Basis(), cell_pos(i)))
		var col := Color(th.ground[r.randi() % 3]).lerp(Color(th.high), sim.height[i] / 3.0 * 0.6)
		_tiles.multimesh.set_instance_color(i, col)
		_tiles.multimesh.set_instance_custom_data(i, Color(0, 0, 0, 0))
		_tree_scale[i] = 1.0 if sim.tree[i] else 0.0
	_trees = _mm(MeshKit.tree(th.tree), _toy, n, false, true)
	_make_decor()
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://assets/shaders/flame.gdshader")
	_flames = _mm(MeshKit.flame(), fm, n)
	var sm := StandardMaterial3D.new()
	sm.vertex_color_use_as_albedo = true
	sm.albedo_color = Color("eda246")
	sm.roughness = 1.0
	_sand = _mm(MeshKit.hex_mound(1.0), sm, n)
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://assets/shaders/water.gdshader")
	var deep := Color(th.sea).lightened(0.12)
	deep.a = 0.78
	wm.set_shader_parameter("deep", deep)
	wm.set_shader_parameter("rough", 1.0)
	_water = _mm(MeshKit.hex_water(), wm, n)
	var mk := ShaderMaterial.new()
	mk.shader = preload("res://assets/shaders/marks.gdshader")
	mk.render_priority = 5
	_marks = _mm(MeshKit.hex_disc(), mk, 90, true)
	for i in n:
		if sim.cable[i] != 0:
			var c := _mi(MeshKit.cable(sim.cable[i], sim.live[i] == 1), _toy)
			c.position = cell_pos(i)
			_cables[i] = {"node": c, "mask": sim.cable[i], "live": sim.live[i], "rot": 0.0}

static func icon(name_: String) -> Texture2D:
	if not _icons.has(name_):
		_icons[name_] = load("res://assets/icons/%s.svg" % name_)
	return _icons[name_]

## Soft round light for alarm beacons, drawn once.
static func glow_tex() -> Texture2D:
	if _glow_tex == null:
		var n := 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := (Vector2(x, y) + Vector2(0.5, 0.5)).distance_to(Vector2(n, n) * 0.5) / (n * 0.5)
				var a := clampf(1.0 - d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * a * (0.6 + 0.4 * a)))
		_glow_tex = ImageTexture.create_from_image(img)
	return _glow_tex

## Material settings that make a building read as real: matte walls, glass that reflects the sky.
func real(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("matte", 1.0)
	mat.set_shader_parameter("sky", Color(th.sky[0]).lerp(Color(th.sky[1]), 0.45))
	mat.set_shader_parameter("night", 1.0 if theme_id == 3 else 0.0)

func _make_buildings() -> void:
	for b in sim.buildings:
		var d := MeshKit.building(b.type, b.id, int(levels.get(b.type, 1)), theme_id)
		var root := Node3D.new()
		add_child(root)
		root.position = cell_pos(b.cell)
		var mat := toy()
		real(mat)
		var body := _mi(d.mesh, mat, root)
		body.scale = Vector3.ONE * BSCALE
		# a red alarm beacon that pulses on the roof when the building is in danger
		var fm := StandardMaterial3D.new()
		fm.albedo_texture = glow_tex()
		fm.albedo_color = Color(1.0, 0.18, 0.12, 0.0)
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		var q := QuadMesh.new()
		q.size = Vector2(0.9, 0.9)
		var face := _mi(q, fm, root)
		face.position = Vector3(0, d.top * BSCALE - 0.05, 0)
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		face.visible = false
		if not low_fx:
			for p in d.get("smoke", []): body.add_child(_smoke(p, false))
			for p in d.get("steam", []): body.add_child(_smoke(p, true))
		var bar := Node3D.new()
		root.add_child(bar)
		bar.position = Vector3(0, d.top * BSCALE + 0.28, 0)
		var parts := []
		for k in 2:
			var bm := StandardMaterial3D.new()
			bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			bm.albedo_color = Color("2b2850") if k == 0 else Color("6fe08a")
			bm.no_depth_test = true
			bm.render_priority = 6 + k
			var bq := QuadMesh.new()
			bq.size = Vector2(1.16, 0.24) if k == 0 else Vector2(1.06, 0.14)
			var m := _mi(bq, bm, bar)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parts.append(m)
		bar.visible = false
		var bub := Sprite3D.new()
		bub.texture = icon("food")
		bub.pixel_size = 0.0115
		bub.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bub.no_depth_test = true
		bub.render_priority = 9
		bub.position = Vector3(0, d.top * BSCALE + 0.85, 0)
		bub.visible = false
		var back := Sprite3D.new()
		back.texture = _bubble_tex()
		back.pixel_size = 0.0115
		back.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		back.no_depth_test = true
		back.render_priority = 8
		bub.add_child(back)
		root.add_child(bub)
		bviews.append({"root": root, "body": body, "mat": mat, "fm": fm, "beacon": face, "bar": bar, "fill": parts[1], "bub": bub, "back": back, "pos": root.position,
			"squash": 0.0, "sv": 0.0, "flash": 0.0, "fc": Color.WHITE, "blink": randf() * 4.0, "dead": 0.0, "hop": 1.0, "from": root.position, "shown": b.hp, "phase": randf() * TAU, "mood": 0})

func _make_decor() -> void:
	## Grass, flowers, stones or lamps on the ground. They step aside for anything that matters to the game.
	var r := RandomNumberGenerator.new()
	r.seed = int(sim.cfg.get("seed", 1)) * 3 + 1
	var per_kind := [[], [], []]
	for i in sim.cells.size():
		var a0 := r.randf() * TAU
		for slot in 2:
			if r.randf() < (0.08 if slot == 0 else 0.30):
				continue
			var a := a0 + (0.0 if slot == 0 else PI + r.randf_range(-0.8, 0.8))
			per_kind[r.randi() % 3].append({"cell": i, "off": Vector3(cos(a), 0.0, sin(a)) * r.randf_range(0.42, 0.62),
				"turn": r.randf() * TAU, "size": r.randf_range(1.05, 1.45), "shown": 0.0})
	for kind in 3:
		var list: Array = per_kind[kind]
		_decor.append(_mm(MeshKit.decor(theme_id, kind), _toy, maxi(1, list.size())))
		for j in list.size():
			list[j]["kind"] = kind
			list[j]["slot"] = j
			_spots.append(list[j])

func _sync_decor(dt: float) -> void:
	var marked := {}
	for m in sim.marks:
		marked[m.cell] = true
	for sp in _spots:
		var i: int = sp.cell
		var free := sim.occ[i] < 0 and sim.tree[i] == 0 and sim.cable[i] == 0 and sim.wall[i] <= 0.0 and sim.fire[i] <= 0.0 \
			and sim.burnt[i] <= 0.0 and sim.sand[i] < 0.06 and sim.water[i] < 0.03 and not marked.has(i)
		sp.shown = move_toward(sp.shown, 1.0 if free else 0.0, dt * 4.0)
		var k: float = sp.shown * sp.size
		_put(_decor[sp.kind], sp.slot, cell_pos(i) + sp.off, Vector3(k, k * (1.0 + sin(t * 1.7 + i * 0.7 + sp.turn) * 0.05), k), sp.turn)

func _smoke(at: Vector3, steam: bool) -> CPUParticles3D:
	## Soft puffs from chimneys and cooling towers.
	if _puff_mesh == null:
		var sm := SphereMesh.new()
		sm.radius = 0.1
		sm.height = 0.2
		sm.radial_segments = 8
		sm.rings = 4
		_puff_mesh = sm
		_puff_mat = StandardMaterial3D.new()
		_puff_mat.vertex_color_use_as_albedo = true
		_puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var p := CPUParticles3D.new()
	p.mesh = _puff_mesh
	p.material_override = _puff_mat
	p.amount = 6 if steam else 4
	p.lifetime = 2.6
	p.preprocess = 2.6
	p.local_coords = false
	p.direction = Vector3(0.15, 1, 0)
	p.spread = 10.0
	p.gravity = Vector3(0.22, 0.12, 0.05)
	p.initial_velocity_min = 0.35
	p.initial_velocity_max = 0.5
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.1
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.45))
	sc.add_point(Vector2(1, 1.9))
	p.scale_amount_curve = sc
	var base := Color(1, 1, 1) if steam else Color(0.93, 0.92, 0.96)
	var g := Gradient.new()
	g.set_color(0, Color(base, 0.0))
	g.set_color(1, Color(base, 0.0))
	g.add_point(0.2, Color(base, 0.75 if steam else 0.6))
	p.color_ramp = g
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

func _make_birds() -> void:
	if low_fx or theme_id == 3:
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := MeshKit.bird()
	for i in 3:
		var node := _mi(mesh, mat)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_birds.append({"node": node, "r": radius() * 0.45 + i * 1.3, "h": 5.5 + i * 0.8, "w": (0.30 + i * 0.06) * (1.0 if i != 1 else -1.0), "ph": i * 2.1})

func _sync_birds() -> void:
	for bd in _birds:
		var node: MeshInstance3D = bd.node
		node.visible = idle                 # only on the home screen, never over a round
		var a: float = bd.ph + t * bd.w
		node.position = Vector3(cos(a) * bd.r, bd.h + sin(t * 0.9 + bd.ph) * 0.3, sin(a) * bd.r)
		node.rotation.y = -a if bd.w > 0.0 else PI - a
		node.scale = Vector3(1.1, 1.1 * sin(t * 7.0 + bd.ph * 3.0), 1.1)

static var _btex: Texture2D
static func _bubble_tex() -> Texture2D:
	if _btex == null:
		var im := Image.create(160, 160, false, Image.FORMAT_RGBA8)
		for y in 160:
			for x in 160:
				var r := Vector2(x - 79.5, y - 79.5).length()
				im.set_pixel(x, y, Color(1, 1, 1, clampf(76.0 - r, 0, 1)))
		_btex = ImageTexture.create_from_image(im)
	return _btex

func _make_fx() -> void:
	_orb = _mi(MeshKit.orb(), toy(1.6))
	_orb.visible = false
	for i in 14:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.95
		p.direction = Vector3.UP
		p.spread = 70
		p.gravity = Vector3(0, -9, 0)
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE * 0.2
		p.mesh = bm
		var pm := StandardMaterial3D.new()
		pm.vertex_color_use_as_albedo = true
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		p.material_override = pm
		var curve := Curve.new()
		curve.add_point(Vector2(0, 1)); curve.add_point(Vector2(0.5, 0.9)); curve.add_point(Vector2(1, 0))
		p.scale_amount_curve = curve
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_bursts.append(p)
	var dm := SphereMesh.new()
	dm.radius = radius() + 0.6
	dm.height = dm.radius * 1.5
	dm.is_hemisphere = true
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.55, 0.8, 1.0, 0.0)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.rim_enabled = true
	_dome = _mi(dm, mat)
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dome.visible = false

func burst(pos: Vector3, col: Color, n := 14, speed := 5.0, size := 1.0, life := 0.7, grav := -9.0) -> void:
	var p := _bursts[_burst_i]
	_burst_i = (_burst_i + 1) % _bursts.size()
	p.position = pos
	p.color = col
	p.amount = maxi(3, n / (2 if low_fx else 1))
	p.lifetime = life
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size * 1.3
	p.gravity = Vector3(0, grav, 0)
	p.restart()

# ---------------------------------------------------------------- frame
func frame(dt: float) -> void:
	t += dt
	_sync(dt)
	_camera(dt)
	for i in _gears.size():
		_gears[i].rotate_object_local(Vector3.UP, dt * [0.4, -0.58, 0.8][i])

func _camera(dt: float) -> void:
	shake = maxf(0.0, shake - dt * 1.6)
	var yaw := cam_yaw + (sin(t * 0.16) * 0.30 if idle else 0.0)
	var dir := Vector3(sin(yaw) * cos(cam_pitch), sin(cam_pitch), cos(yaw) * cos(cam_pitch))
	var vs := get_viewport().get_visible_rect().size
	var dist := cam_dist * maxf(1.0, vs.x / vs.y / 0.60)   # tablets and foldables
	cam.position = cam_look + dir * dist
	var k := shake * shake * (0.12 if calm else 0.5)
	cam.look_at(cam_look + Vector3(sin(t * 61.0), cos(t * 53.0), 0) * k * 0.6)
	cam.position += Vector3(sin(t * 47.0), cos(t * 57.0), sin(t * 71.0)) * k

func _put(mm: MultiMeshInstance3D, i: int, p: Vector3, s: Vector3, rot := 0.0) -> void:
	if s.x < 0.01 or s.y < 0.01:
		mm.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
	else:
		mm.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rot).scaled(s), p))

func _sync(dt: float) -> void:
	var n := sim.cells.size()
	var left := Sim.ROUND - sim.time
	# rim clock
	for i in 60:
		var on := idle or float(i) >= sim.time
		var c := Color("ffcf4d")
		if idle:
			c = c.lerp(Color(th.accent), 0.5 + 0.5 * sin(t * 1.6 - i * TAU / 20.0))
		elif not on:
			c = Color("6d5a4a")
		elif left <= 10.0:
			c = Color("ff5a5a").lerp(Color("ffcf4d"), 0.5 + 0.5 * sin(t * 12.0))
		_ticks.multimesh.set_instance_color(i, c)
	_hand.rotation.y = -(t * 0.1 if idle else sim.time / 60.0 * TAU)
	# sea
	var flood := sim.has_hazard("flood")
	var sea_y := clampf(sim.sea, -0.6, 3.0) * STEP_H - 0.12 if flood else -0.42 + sin(t * 0.8) * 0.03
	_sea.position.y = lerpf(_sea.position.y, minf(sea_y, 0.62), minf(1.0, dt * 3.0))
	# ground cover
	for i in n:
		var p := cell_pos(i)
		var target := 1.0 if sim.tree[i] == 1 and sim.occ[i] < 0 else 0.0
		_tree_scale[i] = move_toward(_tree_scale[i], target, dt * 5.0)
		var sway := sin(t * 1.5 + i) * 0.03
		_put(_trees, i, p, Vector3.ONE * 1.35 * _tree_scale[i] * (1.0 + sway), i * 1.3)
		var f := sim.fire[i]
		_put(_flames, i, p + Vector3(0, 0.05 if sim.occ[i] < 0 else 0.35, 0.0), Vector3.ONE * clampf(0.35 + f * 1.2, 0.0, 1.35) if f > 0.0 else Vector3.ZERO, i * 0.9)
		var sd := sim.sand[i]
		_put(_sand, i, p, Vector3(1, sd * 0.62, 1) if sd > 0.06 else Vector3.ZERO)
		var wd := sim.water[i]
		_put(_water, i, p + Vector3(0, -0.02, 0), Vector3(1, wd * STEP_H * 1.25 + 0.05, 1) if wd > 0.03 else Vector3.ZERO)
		_tiles.multimesh.set_instance_custom_data(i, Color(clampf(sim.burnt[i] / 8.0, 0, 1), 1.0 if sim.dry[i] > 0.0 else 0.0, clampf(sd, 0, 0.8), 0))
	_sync_marks()
	_sync_decor(dt)
	_sync_birds()
	_sync_props(dt)
	for b in sim.buildings:
		_sync_building(b, bviews[b.id], dt)
	_sync_cats(dt)
	# mood of the sky
	var want := 0.0
	if not idle and not sim.over:
		var hz := sim.main_hazard()
		want = {"storm": 0.75, "meteor": 0.45, "blackout": 0.85, "sand": 0.25, "flood": 0.35, "quake": 0.3}.get(hz, 0.1)
		if sim.time < 1.5: want = 0.0
	_dim = move_toward(_dim, want, dt * 0.4)
	_flash_light = move_toward(_flash_light, 0.0, dt * 4.0)
	_sky.set_shader_parameter("dim", _dim - _flash_light * 0.6)
	_env.ambient_light_energy = 0.62 - _dim * 0.16 + _flash_light * 0.8
	sun.light_energy = (1.05 if theme_id != 3 else 0.8) * (1.0 - _dim * 0.42) + _flash_light
	if sim.dome > 0.0 or _dome.visible:
		_dome.visible = sim.dome > 0.0
		(_dome.material_override as StandardMaterial3D).albedo_color.a = 0.20 + 0.06 * sin(t * 8.0)

func _sync_marks() -> void:
	var k := 0
	var mm := _marks.multimesh
	var rocks := 0
	for m in sim.marks:
		if k >= 88:
			break
		var p := cell_pos(m.cell)
		var pr: float = 1.0 - m.t / m.max
		p.y += 0.06 + (0.75 if sim.wall[m.cell] > 0.0 else 0.0)
		mm.set_instance_transform(k, Transform3D(Basis(), p))
		var ang := 0.0
		if m.kind == "gust":
			ang = PI / 3 * sim.wind
		elif m.kind == "quake":
			ang = float(m.group % 3) * PI / 3
		mm.set_instance_custom_data(k, Color({"meteor": 0.0, "quake": 1.0, "bolt": 2.0, "gust": 3.0}[m.kind], pr, ang, 0))
		mm.set_instance_color(k, MARK_COL[m.kind])
		k += 1
		if m.kind == "meteor":
			if rocks >= _rocks.size():
				var r := _mi(MeshKit.meteor(), toy(1.5))
				_rocks.append(r)
			var rk := _rocks[rocks]
			rocks += 1
			var fall := clampf(m.t / 1.5, 0.0, 1.0)
			rk.visible = m.t < 1.5
			rk.position = p + Vector3(5.0, 13.0, -4.0) * fall + Vector3(0, 0.4, 0)
			rk.rotation = Vector3(t * 7.0, t * 5.0, 0)
			if rk.visible and not low_fx and randf() < 0.35:
				burst(rk.position, Color("ffb14d"), 4, 1.5, 0.9, 0.45, 0.0)
	for i in range(rocks, _rocks.size()):
		_rocks[i].visible = false
	if hover >= 0:
		mm.set_instance_transform(k, Transform3D(Basis(), cell_pos(hover) + Vector3(0, 0.08, 0)))
		mm.set_instance_custom_data(k, Color(4, 0, 0, 0))
		mm.set_instance_color(k, Color("8dffb0") if hover_ok else Color("ff6b7e"))
		k += 1
	mm.visible_instance_count = k

func _pool(store: Dictionary, i: int, mesh: Callable) -> Node3D:
	if not store.has(i):
		var m := _mi(mesh.call(), _toy)
		m.position = cell_pos(i)
		m.set_meta("age", 0.0)
		store[i] = m
	return store[i]

func _sync_props(dt: float) -> void:
	for i in sim.cells.size():
		if sim.wall[i] > 0.0:
			var w := _pool(_walls, i, MeshKit.wall)
			var a: float = w.get_meta("age") + dt
			w.set_meta("age", a)
			var pop := _elastic(minf(1.0, a * 2.4))
			w.scale = Vector3(1, maxf(0.05, pop) * (0.55 + 0.45 * sim.wall[i] / 100.0), 1)
		elif _walls.has(i):
			_walls[i].queue_free()
			_walls.erase(i)
		if sim.rod[i] > 0:
			var r := _pool(_rods, i, MeshKit.rod)
			var a: float = r.get_meta("age") + dt
			r.set_meta("age", a)
			r.scale = Vector3.ONE * maxf(0.05, _elastic(minf(1.0, a * 2.4)))
		elif _rods.has(i):
			_rods[i].queue_free()
			_rods.erase(i)
	var seen := {}
	for y in sim.yarns:
		seen[y.cell] = true
		var m := _pool(_yarns, y.cell, MeshKit.yarn)
		var a: float = m.get_meta("age") + dt
		m.set_meta("age", a)
		var busy := false
		for c in sim.cats:
			busy = busy or c.cell == y.cell
		var drop := maxf(0.0, 1.0 - a * 3.0)
		m.position = cell_pos(y.cell) + Vector3(sin(t * 9.0) * 0.2 if busy else 0.0, drop * 5.0 + absf(sin(a * 6.0)) * maxf(0.0, 0.5 - a * 0.5), 0.55 if busy else 0.0)
		m.rotation.z = sin(t * 9.0) * 0.6 if busy else 0.0
	for k in _yarns.keys():
		if not seen.has(k):
			burst(cell_pos(k) + Vector3.UP * 0.5, Color("ff9fc0"), 10, 3.0)
			_yarns[k].queue_free()
			_yarns.erase(k)
	for i in _cables:
		var c: Dictionary = _cables[i]
		if c.mask != sim.cable[i] or c.live != sim.live[i]:
			if c.mask != sim.cable[i]:
				var m: int = c.mask
				var turns := 0
				while m != sim.cable[i] and turns < 6:
					m = Sim._rot(m)
					turns += 1
				c.rot -= PI / 3 * turns
			c.mask = sim.cable[i]
			c.live = sim.live[i]
			c.node.mesh = MeshKit.cable(c.mask, c.live == 1)
		c.rot = lerpf(c.rot, 0.0, minf(1.0, dt * 14.0))
		c.node.rotation.y = c.rot
	_orb.visible = not sim.orb.is_empty()
	if _orb.visible:
		_orb.position = cell_pos(sim.orb.cell) + Vector3(0, 0.45 + sin(t * 4.0) * 0.12, 0)
		_orb.rotation.y = t * 2.5
		_orb.scale = Vector3.ONE * (1.25 if sim.orb.t > 1.2 else 1.0 + 0.3 * sin(t * 18.0))

static func _elastic(x: float) -> float:
	if x >= 1.0: return 1.0
	return 1.0 + pow(2.0, -9.0 * x) * sin((x * 9.0 - 0.75) * 2.094)

func _sync_building(b: Sim.Building, v: Dictionary, dt: float) -> void:
	var root: Node3D = v.root
	if not b.alive:
		v.dead = minf(1.0, v.dead + dt * 1.6)
		root.scale = Vector3(1.0 + v.dead * 0.25, maxf(0.02, 1.0 - v.dead), 1.0 + v.dead * 0.25)
		root.visible = v.dead < 1.0
		return
	if v.dead > 0.0:
		v.dead = 0.0
		root.scale = Vector3.ONE
		root.visible = true
	var home := cell_pos(b.cell)
	var target := home
	var held := drag_id == b.id
	if held:
		target = drag_point + Vector3(0, 0.9, 0)
		v.pos = (v.pos as Vector3).lerp(target, minf(1.0, dt * 22.0))
		v.hop = 1.0
	elif v.hop < 1.0:
		v.hop = minf(1.0, v.hop + dt * 4.2)
		v.pos = (v.from as Vector3).lerp(home, v.hop) + Vector3(0, sin(v.hop * PI) * 1.1, 0)
		if v.hop >= 1.0:
			v.sv = -7.0
			burst(home + Vector3(0, 0.1, 0), Color(th.ground[2]).lightened(0.2), 10, 3.2, 0.8, 0.45)
	else:
		var y := b.lift * 1.9 + (sin(t * 3.0 + v.phase) * 0.09 if b.floating else 0.0)
		v.pos = (v.pos as Vector3).lerp(home + Vector3(0, y, 0), minf(1.0, dt * (9.0 if b.floating else 26.0)))
	root.position = v.pos
	# spring for squash and stretch
	v.sv += (-v.squash * 260.0 - v.sv * 13.0) * dt
	v.squash = clampf(v.squash + v.sv * dt, -0.45, 0.45)
	var scared: bool = v.mood >= 2
	var breathe := sin(t * (3.0 if not scared else 26.0) + v.phase) * (0.015 if not scared else 0.018)
	var s: float = v.squash + breathe
	root.scale = Vector3(1.0 - s * 0.6, 1.0 + s, 1.0 - s * 0.6)
	var body: Node3D = v.body
	body.rotation.z = lerpf(body.rotation.z, (sin(t * 14.0) * 0.13 if held else (sin(t * 2.0 + v.phase) * 0.12 if b.floating else 0.0)), minf(1.0, dt * 10.0))
	# mood
	var mood := 0
	var low := b.hp / b.max_hp
	var danger := b.floating and b.lift > 0.45 or sim.fire[b.cell] > 0.0 or sim.water[b.cell] > 0.1 or sim.sand[b.cell] > 0.6 or (b.need >= 0 and b.need_t < 2.5)
	for m in sim.marks:
		if m.cell == b.cell:
			danger = not b.braced
	for c in sim.cats:
		if not idle and sim.cdist(c.cell, b.cell) <= 1:
			danger = true
	if held or danger: mood = 2
	elif low < 0.3: mood = 3
	elif low < 0.62 or b.floating or not b.powered or b.need >= 0: mood = 1
	if v.flash > 0.45 and v.fc != Color.WHITE: mood = 3
	v.mood = mood
	# danger: alarm lights in the windows and a pulsing beacon on the roof
	var alarm := 0.0
	if mood == 2 and not held and not idle:
		alarm = 0.5 + 0.5 * sin(t * 11.0)       # every alarm in town blinks together
	var beacon: MeshInstance3D = v.beacon
	beacon.visible = alarm > 0.02
	var bfm: StandardMaterial3D = v.fm
	bfm.albedo_color = Color(1.0, 0.16, 0.1, alarm * 0.85)
	(v.mat as ShaderMaterial).set_shader_parameter("alarm", alarm * 0.8)
	# material
	v.flash = maxf(0.0, v.flash - dt * 3.4)
	var mat: ShaderMaterial = v.mat
	mat.set_shader_parameter("flash", v.flash)
	mat.set_shader_parameter("flash_color", v.fc)
	mat.set_shader_parameter("grime", clampf(0.8 - low, 0.0, 0.62))
	mat.set_shader_parameter("glow", (1.15 if b.powered else 0.0))
	# health bar and request bubble
	v.shown = lerpf(v.shown, b.hp, minf(1.0, dt * 9.0))
	var bar: Node3D = v.bar
	bar.visible = not idle and (low < 0.985) and not held
	if bar.visible:
		bar.global_basis = cam.global_basis
		var fr: float = clampf(v.shown / b.max_hp, 0.0, 1.0)
		var fill: MeshInstance3D = v.fill
		fill.scale.x = maxf(0.001, fr)
		fill.position = Vector3(-0.53 * (1.0 - fr), 0, 0.01)
		(fill.material_override as StandardMaterial3D).albedo_color = Color("ff5d6c").lerp(Color("6fe08a"), smoothstep(0.3, 0.75, fr))
	var bub: Sprite3D = v.bub
	var show_icon := ""
	if not idle:
		if b.need >= 0: show_icon = ["food", "water", "med"][b.need]
		elif b.braced: show_icon = "brace"
		elif not b.powered and sim.has_hazard("blackout"): show_icon = "blackout"
	bub.visible = show_icon != ""
	if bub.visible:
		bub.texture = icon(show_icon)
		var urgent := b.need >= 0 and b.need_t < 2.5
		(v.back as Sprite3D).modulate = Color("ff8a94") if urgent else (Color("4b4780") if show_icon != "food" and show_icon != "water" and show_icon != "med" else Color.WHITE)
		bub.scale = Vector3.ONE * (1.0 + (sin(t * 14.0) * 0.12 if urgent else 0.0))

func _sync_cats(dt: float) -> void:
	while _cats.size() < sim.cats.size():
		var coat := [Color("ffa95c"), Color("8c86b8")][_cats.size() % 2] as Color
		var root := Node3D.new()
		add_child(root)
		var body := _mi(MeshKit.cat_part("body", coat), _toy, root)
		var head := _mi(MeshKit.cat_part("head", coat), _toy, root)
		head.position = Vector3(0, 1.55, 0.85)
		var tail := _mi(MeshKit.cat_part("tail", coat), _toy, root)
		tail.position = Vector3(0, 1.1, -0.8)
		var legs := []
		for p in [Vector3(-0.34, 0, 0.5), Vector3(0.34, 0, 0.5), Vector3(-0.34, 0, -0.5), Vector3(0.34, 0, -0.5)]:
			var l := _mi(MeshKit.cat_part("leg", coat), _toy, root)
			l.position = p
			legs.append(l)
		var i := _cats.size()
		var at := cell_pos(sim.cats[i].cell)
		_cats.append({"root": root, "body": body, "head": head, "tail": tail, "legs": legs, "from": at + at.normalized() * 6.0 + Vector3(0, 6, 0), "to": at, "k": 0.0, "yaw": 0.0, "cell": sim.cats[i].cell})
	for i in _cats.size():
		var c := _cats[i]
		var s: Dictionary = sim.cats[i]
		if c.cell != s.cell:
			c.from = (c.root as Node3D).position
			c.to = cell_pos(s.cell)
			c.cell = s.cell
			c.k = 0.0
		var was: float = c.k
		c.k = minf(1.0, c.k + dt * 2.6)
		var up := 0.0 if sim.occ[s.cell] < 0 else 0.6
		var p: Vector3 = (c.from as Vector3).lerp(c.to + Vector3(0, up, 0), smoothstep(0.0, 1.0, c.k))
		p.y += sin(c.k * PI) * 1.3
		var root: Node3D = c.root
		root.position = p
		var dir: Vector3 = c.to - c.from
		if dir.length() > 0.2 and c.k < 1.0:
			c.yaw = lerp_angle(c.yaw, atan2(dir.x, dir.z), minf(1.0, dt * 12.0))
		elif c.k >= 1.0:
			c.yaw = lerp_angle(c.yaw, 0.0, minf(1.0, dt * 2.0))
		root.rotation.y = c.yaw
		if was < 1.0 and c.k >= 1.0:
			shake = maxf(shake, 0.35)
			burst(c.to + Vector3(0, 0.1, 0), Color("fff1d2"), 10, 3.5, 0.9, 0.4)
		var play := false
		for y in sim.yarns:
			play = play or y.cell == s.cell
		(c.head as Node3D).rotation = Vector3(0.25 if play else sin(t * 1.7) * 0.06, 0, sin(t * (7.0 if play else 1.3)) * (0.22 if play else 0.08))
		(c.tail as Node3D).rotation = Vector3(0, 0, sin(t * 3.0) * 0.5)
		var sq := sin(c.k * PI) * 0.12
		root.scale = Vector3(1.05 - sq, 1.05 + sq, 1.05 - sq)
		for l in 4:
			(c.legs[l] as Node3D).rotation.x = sin(c.k * PI) * (0.7 if l < 2 else -0.7) + (sin(t * 12.0 + l) * 0.5 if play and l < 2 else 0.0)

# ---------------------------------------------------------------- events -> effects. Returns sounds to play.
func on_event(e: Array) -> String:
	match e[0]:
		"move":
			var v := bviews[e[1]]
			v.from = v.pos
			v.hop = 0.0
			return "drop"
		"wall": burst(cell_pos(e[1]) + Vector3.UP * 0.3, Color("ffc39a"), 10, 3.5, 0.9, 0.5); return "wall"
		"wall_break": burst(cell_pos(e[1]) + Vector3.UP * 0.4, Color("f2875a"), 18, 5.0, 1.2); return "collapse"
		"fix":
			_flash(e[1], Color("8dffb0"), -6.0)
			burst(bviews[e[1]].pos + Vector3.UP, Color("8dffb0"), 14, 4.0, 0.9, 0.7, -2.0)
			return "fix"
		"special": return _fx_special(e)
		"orb": burst(cell_pos(e[1]) + Vector3.UP * 0.6, Color("9ff4ff"), 18, 5.0, 0.9, 0.6, -3.0); return "orb"
		"boost":
			_flash_light = 0.8
			return ["power", "power", "fix"][e[1]]
		"boom":
			var p := cell_pos(e[1])
			burst(p, Color("ffb14d"), 26, 8.0, 1.7, 0.8)
			burst(p, Color("5a4a55"), 14, 5.0, 2.0, 1.0, -4.0)
			shake = maxf(shake, 0.85)
			_flash_light = 0.35
			return "boom"
		"bolt":
			_flash_light = 1.0
			shake = maxf(shake, 0.5)
			_bolt(cell_pos(e[1]) + Vector3(0, 2.0 if sim.rod[e[1]] > 0 else 0.3, 0))
			return "thunder"
		"gust": burst(cell_pos(e[1]) + Vector3.UP * 0.4, Color("e6f4ff"), 6, 6.0, 0.7, 0.5, 0.0); return "blow"
		"quake": shake = 1.25; return "quake"
		"hit": _flash(e[1], Color("ff4d5e"), -5.0); return "hit"
		"collapse":
			var p: Vector3 = bviews[e[1]].pos
			burst(p + Vector3.UP * 0.4, Color("d8c9c0"), 26, 5.5, 1.8, 1.0, -5.0)
			shake = maxf(shake, 0.6)
			return "collapse"
		"save": _flash(e[1], Color("8dffb0"), 5.0); return ""
		"ignite": burst(cell_pos(e[1]) + Vector3.UP * 0.3, Color("ffb14d"), 8, 3.0, 0.7, 0.5, 2.0); return "warn" if randf() < 0.3 else ""
		"float": bviews[e[1]].sv = 6.0; return "float"
		"need": bviews[e[1]].sv = 4.0; return "tap"
		"cat": return "meow"
		"cat_step": return "step"
		"cat_swat": burst(cell_pos(e[1]) + Vector3.UP * 0.5, Color("f2875a"), 8, 4.0); return "hit"
		"scramble": return "click"
		"warn": return "warn"
		"wind": return "blow"
		"wrong", "no_energy": return "no"
		"revive": _flash_light = 1.0; return "level"
	return ""

func _flash(id: int, col: Color, kick: float) -> void:
	bviews[id].flash = 1.0
	bviews[id].fc = col
	bviews[id].sv = kick

func _fx_special(e: Array) -> String:
	var p := cell_pos(e[2])
	match e[1]:
		"fire":
			burst(p + Vector3.UP * 1.2, Color("7fd8ff"), 26, 5.5, 1.0, 0.7)
			burst(p + Vector3.UP * 0.4, Color("f4fbff"), 12, 2.5, 1.6, 0.9, 2.0)
			return "splash"
		"flood": burst(p + Vector3.UP * 0.4, Color("7fd8ff"), 26, 8.0, 1.0, 0.8); return "splash"
		"sand": burst(p + Vector3.UP * 0.3, Color("ffe0a0"), 26, 7.0, 0.9, 0.6, -3.0); return "blow"
		"meteor":
			var hit := p + Vector3(2.4, 6.4, -1.9)
			_beam(p + Vector3.UP * 0.2, hit)
			burst(hit, Color("ff8a5c"), 26, 7.0, 1.5, 0.8)
			return "laser"
		"quake":
			_flash(sim.occ[e[2]], Color("ffc56b"), -4.0)
			return "wall"
		"storm": burst(p + Vector3.UP * 0.3, Color("ffe14d"), 10, 4.0); return "power"
		"blackout": return "click"
		"shortage":
			if sim.occ[e[2]] >= 0: _flash(sim.occ[e[2]], Color("8dffb0"), 6.0)
			burst(p + Vector3.UP * 1.4, [Color("ffc56b"), Color("7fd8ff"), Color("ff9fae")][clampi(e[3], 0, 2)], 16, 4.5, 0.9)
			return "coin"
		"cat": return "pick"
		"gravity":
			burst(p + Vector3.UP * 0.4, Color("c9a2ff"), 16, 4.0)
			if sim.occ[e[2]] >= 0: bviews[sim.occ[e[2]]].sv = -7.0
			return "drop"
	return ""

func _beam(a: Vector3, b: Vector3) -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.09
	c.bottom_radius = 0.09
	c.height = a.distance_to(b)
	c.radial_segments = 6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("ff8f9c")
	var n := _mi(c, m)
	n.position = (a + b) / 2
	n.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3(0.01, 1, 0.01), 0.22)
	tw.tween_callback(n.queue_free)

func _bolt(at: Vector3) -> void:
	var p := at + Vector3(randf_range(-2, 2), 11, -2)
	for i in 6:
		var q := at.lerp(p, 1.0 - (i + 1) / 6.0) + (Vector3(randf_range(-0.7, 0.7), 0, 0) if i < 5 else Vector3.ZERO)
		var c := CylinderMesh.new()
		c.top_radius = 0.10
		c.bottom_radius = 0.10
		c.height = p.distance_to(q) + 0.1
		c.radial_segments = 5
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("fff7c2")
		var n := _mi(c, m)
		n.position = (p + q) / 2
		n.basis = Basis(Quaternion(Vector3.UP, (p - q).normalized()))
		var tw := create_tween()
		tw.tween_interval(0.08)
		tw.tween_property(n, "scale", Vector3(0.01, 1, 0.01), 0.18)
		tw.tween_callback(n.queue_free)
		p = q
	burst(at, Color("fff7c2"), 16, 6.0, 0.8, 0.4)

# ---------------------------------------------------------------- picking
func pick_cell(at: Vector2, reach := 1.25) -> int:
	var best := -1
	var bd := 1e12
	var unit := cam.unproject_position(Vector3(1, 0, 0)).distance_to(cam.unproject_position(Vector3.ZERO))
	for i in sim.cells.size():
		var d := cam.unproject_position(cell_pos(i)).distance_to(at)
		if d < bd:
			bd = d
			best = i
	return best if bd < unit * reach else -1

func pick_building(at: Vector2) -> int:
	var best := -1
	var bd := 1e12
	var unit := cam.unproject_position(Vector3(1, 0, 0)).distance_to(cam.unproject_position(Vector3.ZERO))
	for b in sim.buildings:
		if b.alive:
			var d := cam.unproject_position((bviews[b.id].pos as Vector3) + Vector3(0, 0.6, 0)).distance_to(at)
			if d < bd:
				bd = d
				best = b.id
	return best if bd < unit * 1.0 else -1

func ground_point(at: Vector2) -> Vector3:
	var o := cam.project_ray_origin(at)
	var d := cam.project_ray_normal(at)
	return o + d * ((0.5 - o.y) / d.y)
