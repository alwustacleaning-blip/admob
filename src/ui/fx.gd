class_name Fx extends RefCounted
## Celebration and polish effects for the menus: sun rays, confetti, sparkles,
## a shine that sweeps over a button, gentle pulses and wiggles.

const CONFETTI := ["ff5d73", "ffc93c", "4cc94a", "3fa0ff", "b06cff", "ff8fb5", "ffffff"]
static var _tex := {}

## Slowly turning sun rays with a soft glow, centred on `follow` (or the middle).
class Rays extends Control:
	var follow: Control
	var count := 16
	var radius := 900.0
	var col := Color(1.0, 0.94, 0.62, 0.30)
	var glow := 0.55
	var speed := 0.10
	var _a := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _process(dt: float) -> void:
		_a += dt * speed
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		if follow and is_instance_valid(follow):
			c = follow.get_global_rect().get_center() - get_global_rect().position
		var clear := Color(col, 0.0)
		var w := PI / count * 0.5
		for i in count:
			var a := _a + TAU * i / count
			draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - w) * radius, c + Vector2.from_angle(a + w) * radius]),
				PackedColorArray([col, clear, clear]))
		if glow > 0.0:
			var mid := Color(1, 1, 0.92, glow)
			var out := Color(1, 1, 0.92, 0.0)
			for i in 32:
				draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(TAU * i / 32.0) * radius * 0.42, c + Vector2.from_angle(TAU * (i + 1) / 32.0) * radius * 0.42]),
					PackedColorArray([mid, out, out]))

## A light band that sweeps across a button now and then (the button clips it).
class Sweep extends Control:
	var t := -1.0
	var top := 8.0
	var bottom := 20.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		if t < 0.0 or t > 1.0 or size.x < 20.0 or size.y < 40.0: return
		var bw := clampf(size.y * 0.55, 40.0, 110.0)
		var sl := size.y * 0.45
		var x := lerpf(-bw - sl, size.x + bw, t)
		var y0 := top
		var y1 := size.y - bottom
		var a := Color(1, 1, 1, 0.0)
		var b := Color(1, 1, 1, 0.55)
		draw_polygon(PackedVector2Array([Vector2(x, y0), Vector2(x + bw * 0.5, y0), Vector2(x + bw * 0.5 - sl, y1), Vector2(x - sl, y1)]),
			PackedColorArray([a, b, b, a]))
		draw_polygon(PackedVector2Array([Vector2(x + bw * 0.5, y0), Vector2(x + bw, y0), Vector2(x + bw - sl, y1), Vector2(x + bw * 0.5 - sl, y1)]),
			PackedColorArray([b, a, a, b]))

static func shine(c: Control, every := 3.2, delay := 0.8, lip := 14.0) -> void:
	c.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var s := Sweep.new()
	s.bottom = lip + 8.0
	c.add_child(s)
	var tw := s.create_tween().set_loops()
	tw.tween_interval(delay)
	tw.tween_method(func(v: float): s.t = v; s.queue_redraw(), 0.0, 1.0, 0.75).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): s.t = -1.0; s.queue_redraw())
	tw.tween_interval(maxf(0.1, every - delay))

## A soft, endless "look at me" pulse for an icon inside a button.
static func pulse(c: Control, amount := 0.08, period := 1.1) -> void:
	c.pivot_offset_ratio = Vector2(0.5, 0.5)
	var tw := c.create_tween().set_loops()
	tw.tween_property(c, "scale", Vector2.ONE * (1.0 + amount), period * 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(c, "scale", Vector2.ONE, period * 0.5).set_trans(Tween.TRANS_SINE)

## A gift-box style wiggle every few seconds.
static func wiggle(c: Control, every := 2.4) -> void:
	c.pivot_offset_ratio = Vector2(0.5, 0.6)
	var tw := c.create_tween().set_loops()
	tw.tween_interval(every)
	for a in [12.0, -10.0, 8.0, -5.0, 0.0]:
		tw.tween_property(c, "rotation_degrees", a, 0.08).set_trans(Tween.TRANS_SINE)

## Vertical gradient behind menu pages.
static func backdrop(top: Color, bottom: Color) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, top)
	g.set_color(1, bottom)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 256
	var t := TextureRect.new()
	t.texture = gt
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

static func _paper() -> Texture2D:
	if not _tex.has("paper"):
		var img := Image.create(16, 9, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_tex.paper = ImageTexture.create_from_image(img)
	return _tex.paper

static func _twinkle() -> Texture2D:
	## A four-pointed sparkle with a soft halo, drawn once.
	if not _tex.has("twinkle"):
		var n := 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / n * 2.0 - Vector2.ONE
				var ax := absf(p.x)
				var ay := absf(p.y)
				var star := clampf(1.0 - (sqrt(ax) + sqrt(ay)) / 0.95, 0.0, 1.0)
				var halo := clampf(1.0 - p.length() / 0.55, 0.0, 1.0)
				var a := clampf(star * 3.0 + halo * halo * 0.5, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_tex.twinkle = ImageTexture.create_from_image(img)
	return _tex.twinkle

static func _ramp(cols: Array) -> Gradient:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var o := PackedFloat32Array()
	var c := PackedColorArray()
	for i in cols.size():
		o.append(float(i) / cols.size())
		c.append(Color(cols[i]))
	g.offsets = o
	g.colors = c
	return g

## Two confetti cannons from the bottom corners.
static func confetti(parent: Control, amount := 70) -> void:
	var sz := parent.get_viewport_rect().size
	for side in [-1.0, 1.0]:
		var p := CPUParticles2D.new()
		p.texture = _paper()
		p.amount = amount
		p.one_shot = true
		p.explosiveness = 0.92
		p.lifetime = 3.2
		p.local_coords = false
		p.position = Vector2(sz.x * (0.5 + side * 0.52), sz.y * 0.92)
		p.direction = Vector2(-side * 0.42, -1.0)
		p.spread = 16.0
		p.initial_velocity_min = 1500.0
		p.initial_velocity_max = 2300.0
		p.gravity = Vector2(0, 1500)
		p.damping_min = 160.0
		p.damping_max = 320.0
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.angular_velocity_min = -720.0
		p.angular_velocity_max = 720.0
		p.scale_amount_min = 1.2
		p.scale_amount_max = 2.3
		p.color_initial_ramp = _ramp(CONFETTI)
		var fade := Gradient.new()
		fade.set_color(0, Color.WHITE)
		fade.set_color(1, Color(1, 1, 1, 0))
		fade.add_point(0.8, Color.WHITE)
		p.color_ramp = fade
		p.z_index = 40
		parent.add_child(p)
		p.emitting = true
		p.finished.connect(p.queue_free)

## A burst of twinkles, e.g. when a star lands.
static func sparkle(parent: Control, at: Vector2, amount := 14, tint := Color("fff2a8"), size := 1.0) -> void:
	var p := CPUParticles2D.new()
	p.texture = _twinkle()
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.8
	p.local_coords = false
	p.position = at
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 260.0 * size
	p.initial_velocity_max = 620.0 * size
	p.damping_min = 500.0 * size
	p.damping_max = 800.0 * size
	p.scale_amount_min = 0.5 * size
	p.scale_amount_max = 1.3 * size
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(0.25, 1.0))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	p.color = tint
	p.z_index = 41
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

## Counts a label up to `to` with a little bounce at the end.
static func count(l: Label, to: int, sec := 0.9, prefix := false) -> void:
	var tw := l.create_tween()
	tw.tween_method(func(v: float): l.text = Kit.plus(int(v)) if prefix else Kit.comma(int(v)), 0.0, float(to), sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): Kit.bump(l))
