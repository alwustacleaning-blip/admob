class_name Kit extends RefCounted
## Small widget library: one look for every screen.
const INK := Color("2b2850")
const PAPER := Color("fff8ea")
const CORAL := Color("ff6b6b")
const SUN := Color("ffc93c")
const TEAL := Color("22b8a6")
const VIOLET := Color("7c5cff")
const SKY := Color("3fa0ff")
const GREY := Color("a9a6c4")
const DIM := Color("6c688f")
const GO := Color("43c443")        # main call to action
const FRAME := Color("4f7cf2")     # dialog frame
const RIBBON := Color("ffae2a")    # dialog title ribbon
const LIP := 14.0

static var _theme: Theme

static func theme() -> Theme:
	if _theme: return _theme
	_theme = Theme.new()
	var bold := FontVariation.new()
	bold.base_font = load("res://assets/fonts/BalooBhaijaan2.ttf")
	var wght := TextServerManager.get_primary_interface().name_to_tag("wght")
	bold.variation_opentype = {wght: 800}
	var hi := FontVariation.new()
	hi.base_font = load("res://assets/fonts/Baloo2.ttf")
	hi.variation_opentype = {wght: 800}
	bold.fallbacks = [hi]
	_theme.default_font = bold
	_theme.default_font_size = 44
	return _theme

static func box(col: Color, r := 36, edge := 0, edge_col := Color.TRANSPARENT, pad := 24) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(r)
	s.corner_detail = 10
	s.set_content_margin_all(pad)
	if edge > 0:
		s.border_width_bottom = edge
		s.border_color = edge_col if edge_col.a > 0 else col.darkened(0.22)
		s.content_margin_bottom = pad + edge
	return s

static func label(text: String, size := 44, col := INK, align := HORIZONTAL_ALIGNMENT_CENTER, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", INK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func para(text: String, size := 38, col := DIM, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := label(text, size, col, align)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 200
	return l

static func icon(n: String, size := 72.0, tint := Color.WHITE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = CityView.icon(n)
	t.custom_minimum_size = Vector2(size, size)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.modulate = tint
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return t

static func row(sep := 20, align := BoxContainer.ALIGNMENT_CENTER) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.alignment = align
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h

static func col(sep := 20) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v

static func gap(h := 0, w := 0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func grow() -> Control:
	var c := gap()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

static func panel(content: Control, col_ := PAPER, r := 48, pad := 40) -> PanelContainer:
	var p := PanelContainer.new()
	var g := Gloss.make(col_, Gloss.Kind.PANEL, r, 12)
	g.set_content_margin_all(pad + g.rim)
	g.content_margin_bottom = pad + g.rim + g.lip
	p.add_theme_stylebox_override("panel", g)
	p.add_child(content)
	return p

## Dialog card: a glossy coloured frame around a cream card.
static func frame(content: Control, edge := FRAME, r := 60, pad := 44) -> PanelContainer:
	var p := PanelContainer.new()
	var g := Gloss.make(PAPER, Gloss.Kind.FRAME, r, 14)
	g.frame = edge
	g.tint(PAPER)
	g.set_content_margin_all(pad + 22.0)
	g.content_margin_bottom = pad + 22.0 + 10.0
	p.add_theme_stylebox_override("panel", g)
	p.add_child(content)
	return p

## Bold white text with a dark outline and a drop shadow, the toy-game way.
static func ink(l: Label, edge: Color, size := 0) -> Label:
	var s := size if size > 0 else l.get_theme_font_size("font_size")
	var o := maxi(6, roundi(s * 0.26))
	l.add_theme_constant_override("outline_size", o)
	l.add_theme_color_override("font_outline_color", edge)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", maxi(3, roundi(s * 0.08)))
	l.add_theme_constant_override("shadow_outline_size", o)
	l.add_theme_color_override("font_shadow_color", Color(edge.darkened(0.35), 0.6))
	return l

static var _grad_shader: Shader
## Big title with a gradient fill (gold by default), thick outline and shadow.
static func title(text: String, size := 104, top := Color("fff6a0"), bottom := Color("ffb21c"), edge := Color("5a2a12")) -> Label:
	var l := label(text, size, Color.WHITE)
	ink(l, edge, size)
	l.add_theme_constant_override("outline_size", roundi(size * 0.3))
	l.add_theme_constant_override("shadow_outline_size", roundi(size * 0.3))
	l.add_theme_constant_override("shadow_offset_y", roundi(size * 0.1))
	if _grad_shader == null:
		_grad_shader = Shader.new()
		_grad_shader.code = """shader_type canvas_item;
// White text times a vertical gradient: the fill turns gold, the dark outline stays dark.
uniform vec4 top : source_color = vec4(1.0);
uniform vec4 bottom : source_color = vec4(1.0);
uniform float y0 = 0.0;
uniform float y1 = 100.0;
varying float y;
void vertex() { y = VERTEX.y; }
void fragment() {
	float t = clamp((y - y0) / max(1.0, y1 - y0), 0.0, 1.0);
	COLOR.rgb *= mix(top.rgb, bottom.rgb, smoothstep(0.15, 0.85, t));
}"""
	var m := ShaderMaterial.new()
	m.shader = _grad_shader
	m.set_shader_parameter("top", top)
	m.set_shader_parameter("bottom", bottom)
	l.material = m
	var fit := func():
		# the gradient spans one line of text, centred like the label centres it
		var f := l.get_theme_font("font")
		var lh := f.get_height(size)
		var lines := maxi(1, l.get_line_count())
		var gap := l.get_theme_constant("line_spacing")
		var total := lh * lines + gap * (lines - 1)
		var y := (l.size.y - total) * 0.5
		m.set_shader_parameter("y0", y + lh * 0.18)
		m.set_shader_parameter("y1", y + total - lh * 0.12)
	l.resized.connect(fit)
	l.ready.connect(fit)
	return l

## Ribbon banner for dialog titles, with folded tails at both ends.
static func ribbon(text: String, col_ := RIBBON, ic := "", size := 58) -> PanelContainer:
	var p := PanelContainer.new()
	var g := Gloss.make(col_, Gloss.Kind.BUTTON, 26, 10)
	g.shadow = 8.0
	g.content_margin_left = 54
	g.content_margin_right = 54
	g.content_margin_top = 10
	g.content_margin_bottom = 22
	p.add_theme_stylebox_override("panel", g)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := row(16)
	if ic != "": h.add_child(icon(ic, size * 1.25))
	var l := ink(label(text, size, Color.WHITE), Gloss.shade(col_, 0.34, 1.1), size)
	l.name = "text"
	h.add_child(l)
	p.add_child(h)
	var tails := Node2D.new()
	tails.show_behind_parent = true
	p.add_child(tails)
	var dark := Gloss.shade(col_, 0.7, 1.05)
	var edge := Gloss.shade(col_, 0.34, 1.1)
	tails.draw.connect(func():
		var w := p.size.x
		var hh := p.size.y - 12.0
		if w < 40.0 or hh < 20.0: return
		var t := hh * 0.9
		for side in [-1.0, 1.0]:
			var x0: float = w * 0.5 + side * (w * 0.5 - t * 0.55)
			var xo: float = w * 0.5 + side * (w * 0.5 + t * 0.75)
			var pts := PackedVector2Array([Vector2(x0, hh * 0.32), Vector2(xo, hh * 0.32), Vector2(xo - side * t * 0.38, hh * 0.32 + hh * 0.45), Vector2(xo, hh * 1.22), Vector2(x0, hh * 1.22)])
			tails.draw_colored_polygon(pts, dark)
			pts.append(pts[0])
			tails.draw_polyline(pts, edge, 5.0, true))
	p.resized.connect(tails.queue_redraw)
	return p

## Swaps a Kit.button to another colour (keeps its shape).
static func restyle(b: Button, c: Color, selected := false) -> void:
	for st in ["normal", "hover", "pressed"]:
		var old := b.get_theme_stylebox(st) as Gloss
		if old == null: continue
		var g := Gloss.make(c, Gloss.Kind.BUTTON, old.radius, old.lip, st == "pressed")
		g.ring = Color.WHITE if selected else Color.TRANSPARENT
		b.add_theme_stylebox_override(st, g)

## Chunky glossy button. `ic` is an icon name, `text` may be empty.
static func button(text: String, ic: String, col_: Color, on: Callable, size := 48, min_h := 128.0) -> Button:
	var b := Button.new()
	var light := col_.get_luminance() > 0.78
	var fg := INK if light else Color.WHITE
	var edge := Gloss.shade(col_, 0.34, 1.1)
	var r := minf(46.0, min_h * 0.34)
	var lip := clampf(min_h * 0.11, 9.0, LIP)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var g := Gloss.make(Color("b9b5d3") if st == "disabled" else col_, Gloss.Kind.BUTTON, r, lip, st == "pressed")
		if st == "disabled": g.shine = 0.4
		b.add_theme_stylebox_override(st, g)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(min_h if text == "" else 0.0, min_h)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	if text == "" and ic != "":
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := row(16)
	h.name = "face"
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_bottom = -lip
	if ic != "":
		var white := ["play", "home", "gear", "lock", "up", "clock", "close", "back", "music", "sound", "globe", "share", "video", "pause", "friends"].has(ic)
		var t := icon(ic, min_h * (0.50 if text != "" else 0.56), fg if white else Color.WHITE)
		t.name = "icon"
		if white and not light:
			h.add_child(shadowed(t, edge))
		else:
			h.add_child(t)
	if text != "":
		var l := label(text, size, fg)
		if not light: ink(l, edge, size)
		l.name = "text"
		h.add_child(l)
		h.minimum_size_changed.connect(func(): b.custom_minimum_size.x = h.get_combined_minimum_size().x + 72)
		b.custom_minimum_size.x = h.get_combined_minimum_size().x + 72
	b.add_child(h)
	b.pivot_offset_ratio = Vector2(0.5, 0.5)
	press_feel(b, lip)
	b.pressed.connect(func():
		Snd.play("tap")
		Snd.buzz(12)
		on.call())
	return b

## Squash on press, the face sinks with the body, elastic release.
static func press_feel(b: Button, lip := LIP) -> void:
	var sink := lip * 0.75
	b.button_down.connect(func():
		for k in b.get_children():
			if k is Control and not k is Fx.Sweep:
				k.position.y += sink
		b.create_tween().tween_property(b, "scale", Vector2(1.04, 0.93), 0.06))
	b.button_up.connect(func():
		for k in b.get_children():
			if k is Control and not k is Fx.Sweep:
				k.position.y -= sink
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))

## An icon with a soft dark copy under it, so white icons read on glossy colour.
static func shadowed(t: TextureRect, edge: Color) -> Control:
	var w := Control.new()
	w.custom_minimum_size = t.custom_minimum_size
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var s := t.duplicate() as TextureRect
	s.name = "icon_shadow"
	s.modulate = Color(edge, 0.75)
	for c in [s, t]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		w.add_child(c)
	s.offset_top = 5
	s.offset_bottom = 5
	return w

## Marks a button as an optional ad: a film badge says so before the tap.
static func ad_button(text: String, col_: Color, placement: String, on: Callable, size := 44, min_h := 124.0) -> Button:
	var b := button(text, "video", col_, func(): Native.rewarded(placement, on), size, min_h)
	Native.track("ad_offer_shown", {"placement": placement})
	return b

## Mirrors a button's icon (and its shadow) for right-to-left layouts.
static func flip_icon(b: Control) -> void:
	for t in b.find_children("*", "TextureRect", true, false):
		(t as TextureRect).flip_h = true

static func coin_chip(n: int) -> PanelContainer:
	var h := row(10)
	h.add_child(icon("coin", 66))
	var l := label(comma(n), 44, Color.WHITE)
	ink(l, Color("120f33"), 34)
	l.name = "n"
	h.add_child(l)
	var p := PanelContainer.new()
	var g := Gloss.make(Color("2f2a72"), Gloss.Kind.CHIP, 40, 6)
	g.content_margin_left = 8
	g.content_margin_right = 28
	g.content_margin_top = 6
	g.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", g)
	p.add_child(h)
	return p

static func plus(n: int) -> String:
	return "\u200e+" + comma(n) + "\u200e"      # keeps the sign on the left in Arabic

static func comma(n: int) -> String:
	var s := str(absi(n))
	var o := ""
	while s.length() > 3:
		o = "," + s.right(3) + o
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + o

static func clock(sec: int) -> String:
	return "%d:%02d:%02d" % [sec / 3600, sec / 60 % 60, sec % 60] if sec >= 3600 else "%d:%02d" % [sec / 60, sec % 60]

## A quick grow-and-settle, e.g. when a number changes.
static func bump(c: Control, k := 1.22) -> void:
	c.pivot_offset_ratio = Vector2(0.5, 0.5)
	var t := c.create_tween()
	t.tween_property(c, "scale", Vector2.ONE * k, 0.08)
	t.tween_property(c, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

static func pop(c: Control, delay := 0.0) -> void:
	c.pivot_offset_ratio = Vector2(0.5, 0.5)
	c.scale = Vector2(0.6, 0.6)
	c.modulate.a = 0.0
	var t := c.create_tween()
	t.tween_interval(delay)
	t.tween_property(c, "modulate:a", 1.0, 0.1)
	t.parallel().tween_property(c, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func safe(c: Control) -> void:
	## Keep clear of notches and gesture bars.
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var win := DisplayServer.window_get_size()
	var sa := DisplayServer.get_display_safe_area() if OS.has_feature("mobile") else Rect2i(Vector2i.ZERO, win)
	var k := c.get_viewport_rect().size.x / maxf(1.0, win.x)
	c.offset_left = 36
	c.offset_right = -36
	c.offset_top = 36 + sa.position.y * k
	c.offset_bottom = -36 - maxf(0.0, win.y - sa.end.y) * k
