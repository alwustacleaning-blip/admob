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
	p.add_theme_stylebox_override("panel", box(col_, r, 10, col_.darkened(0.12), pad))
	p.add_child(content)
	return p

## Chunky toy button. `ic` is an icon name, `text` may be empty.
static func button(text: String, ic: String, col_: Color, on: Callable, size := 48, min_h := 128.0) -> Button:
	var b := Button.new()
	var fg := INK if col_.get_luminance() > 0.62 else Color.WHITE
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var c := col_
		if st == "disabled": c = Color("c9c6dc")
		var s := box(c, int(minf(44.0, min_h * 0.36)), 12 if st != "pressed" else 4, Color.TRANSPARENT, 18)
		if st == "pressed":
			s.expand_margin_top = -8
		if st == "focus":
			s = StyleBoxFlat.new()
			s.draw_center = false
		b.add_theme_stylebox_override(st, s)
	b.custom_minimum_size = Vector2(min_h if text == "" else 0.0, min_h)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	if text == "" and ic != "":
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := row(16)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_bottom = -10
	if ic != "":
		var white := ["play", "home", "gear", "lock", "up", "clock", "close", "back", "music", "sound", "globe", "share", "video", "pause", "friends"].has(ic)
		h.add_child(icon(ic, min_h * (0.50 if text != "" else 0.56), fg if white else Color.WHITE))
	if text != "":
		var l := label(text, size, fg)
		l.name = "text"
		h.add_child(l)
		h.minimum_size_changed.connect(func(): b.custom_minimum_size.x = h.get_combined_minimum_size().x + 64)
		b.custom_minimum_size.x = h.get_combined_minimum_size().x + 64
	b.add_child(h)
	b.pivot_offset_ratio = Vector2(0.5, 0.5)
	b.button_down.connect(func(): b.create_tween().tween_property(b, "scale", Vector2(0.95, 0.95), 0.05))
	b.button_up.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
	b.pressed.connect(func():
		Snd.play("tap")
		Snd.buzz(12)
		on.call())
	return b

## Marks a button as an optional ad: a film badge says so before the tap.
static func ad_button(text: String, col_: Color, placement: String, on: Callable, size := 44, min_h := 124.0) -> Button:
	var b := button(text, "video", col_, func(): Native.rewarded(placement, on), size, min_h)
	Native.track("ad_offer_shown", {"placement": placement})
	return b

static func coin_chip(n: int) -> PanelContainer:
	var h := row(10)
	h.add_child(icon("coin", 56))
	var l := label(comma(n), 44, Color.WHITE)
	l.name = "n"
	h.add_child(l)
	var p := PanelContainer.new()
	var s := box(Color(INK, 0.72), 40, 0, Color.TRANSPARENT, 12)
	s.content_margin_right = 28
	s.content_margin_left = 16
	p.add_theme_stylebox_override("panel", s)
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
