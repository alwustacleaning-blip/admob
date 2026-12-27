class_name Gloss extends StyleBox
## Glossy toy look for buttons, cards, chips and bars: a soft drop shadow, a dark rim,
## a darker lip underneath, a three-tone body (light top, base, darker foot) and a
## white shine streak. Every layer is an antialiased StyleBoxFlat, so the shape stays
## crisp at any size and needs no textures.

enum Kind { BUTTON, PANEL, CHIP, SLOT, FRAME }

var kind := Kind.BUTTON
var base := Color.WHITE
var radius := 40.0
var rim := 6.0
var lip := 14.0
var down := false                      ## pressed: the body sinks onto the lip
var shine := 1.0                       ## strength of the white streak
var shadow := 12.0                     ## blur of the drop shadow, 0 for none
var rim_color := Color.TRANSPARENT     ## dark outline; derived from the base when unset
var frame := Color.TRANSPARENT         ## FRAME: coloured border between rim and body
var ring := Color.TRANSPARENT          ## bright outline around the whole shape (selected)
var _c := {}
var _f: Array[StyleBoxFlat] = []

static func make(c: Color, k := Kind.BUTTON, r := 40.0, lip_ := 14.0, pressed := false) -> Gloss:
	var g := Gloss.new()
	g.kind = k
	g.radius = r
	g.lip = lip_
	g.down = pressed
	match k:
		Kind.CHIP: g.rim = 4.0; g.shine = 0.4; g.shadow = 0.0
		Kind.SLOT: g.rim = 4.0; g.shine = 0.0; g.shadow = 0.0
		Kind.PANEL: g.rim = 5.0; g.shadow = 18.0
		Kind.FRAME: g.rim = 6.0; g.shadow = 26.0
	g.tint(c)
	return g

## Same shape in a new colour, e.g. a bar that turns red.
func tint(c: Color) -> void:
	base = c
	var rc := rim_color if rim_color.a > 0.0 else shade(c, 0.34, 1.1)
	_c = {"rim": rc, "lip": shade(c, 0.68, 1.06), "top": shade(c, 1.24), "foot": shade(c, 0.9),
		"frame": frame, "frame_lip": shade(frame, 0.7, 1.05), "frame_top": shade(frame, 1.2)}
	emit_changed()

## Darker (l < 1) or lighter toward white (l > 1) in OkHSL, so colours stay rich.
static func shade(c: Color, l: float, s := 1.0) -> Color:
	var li := c.ok_hsl_l
	li = li * l if l <= 1.0 else li + (1.0 - li) * (l - 1.0)
	return Color.from_ok_hsl(c.ok_hsl_h, clampf(c.ok_hsl_s * s, 0.0, 1.0), clampf(li, 0.0, 1.0), c.a)

func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow_individual(shadow, shadow, shadow, shadow * 1.6)

func _flat(i: int) -> StyleBoxFlat:
	while _f.size() <= i:
		var s := StyleBoxFlat.new()
		s.anti_aliasing = true
		s.corner_detail = 12
		_f.append(s)
	return _f[i]

func _box(ci: RID, i: int, r: Rect2, col: Color, rad: float, top := true, bottom := true, blur := 0.0) -> void:
	if r.size.x <= 1.0 or r.size.y <= 1.0 or col.a <= 0.0: return
	var s := _flat(i)
	s.bg_color = col
	var rt := int(rad) if top else 0
	var rb := int(rad) if bottom else 0
	s.corner_radius_top_left = rt
	s.corner_radius_top_right = rt
	s.corner_radius_bottom_left = rb
	s.corner_radius_bottom_right = rb
	s.shadow_size = int(blur)
	if blur > 0.0:
		s.shadow_color = Color(0.08, 0.04, 0.22, 0.36)
		s.shadow_offset = Vector2(0, blur * 0.55)
	s.draw(ci, r)

func _streak(ci: RID, i: int, body: Rect2, rin: float, a: float) -> void:
	var h := clampf(body.size.y * 0.15, 5.0, 18.0)
	var inset := maxf(rin * 0.55, 10.0)
	var r := Rect2(body.position.x + inset, body.position.y + maxf(3.0, rim * 0.6), body.size.x - inset * 2.0, h)
	_box(ci, i, r, Color(1, 1, 1, a), h * 0.5)
	if rin > h * 2.2 and a > 0.2:     # the little bright dot that sells the gloss
		_box(ci, i + 1, Rect2(r.position.x - h * 1.35, r.position.y, h, h), Color(1, 1, 1, minf(1.0, a * 1.9)), h * 0.5)

func _draw(ci: RID, rect: Rect2) -> void:
	if ring.a > 0.0:
		var s := _flat(15)
		s.bg_color = ring
		s.set_corner_radius_all(int(radius + 6.0))
		s.draw(ci, rect.grow(7.0))
	match kind:
		Kind.PANEL: _panel(ci, rect)
		Kind.FRAME: _frame(ci, rect)
		Kind.SLOT: _slot(ci, rect)
		_: _button(ci, rect)

func _button(ci: RID, rect: Rect2) -> void:
	var d := lip * (0.25 if down else 1.0)
	var r := rect
	r.position.y += lip - d
	r.size.y -= lip - d
	var rin := maxf(0.0, radius - rim)
	_box(ci, 0, r, _c.rim, radius, true, true, 0.0 if down else shadow)
	var inner := r.grow(-rim)
	_box(ci, 1, inner, _c.lip, rin)
	var body := Rect2(inner.position, Vector2(inner.size.x, inner.size.y - d))
	_box(ci, 2, body, base, rin)
	var bh := body.size.y
	var th := maxf(rin + 1.0, bh * 0.5)
	var fh := maxf(rin + 1.0, bh * 0.22)
	if th + fh <= bh:
		_box(ci, 3, Rect2(body.position.x, body.end.y - fh, body.size.x, fh), _c.foot, rin, false, true)
		_box(ci, 4, Rect2(body.position, Vector2(body.size.x, th)), _c.top, rin, true, false)
	elif bh > rin * 2.0 + 2.0:
		_box(ci, 4, Rect2(body.position, Vector2(body.size.x, bh - rin - 1.0)), _c.top, rin, true, false)
	_streak(ci, 5, body, rin, 0.42 * shine)

func _panel(ci: RID, rect: Rect2) -> void:
	var rin := maxf(0.0, radius - rim)
	_box(ci, 0, rect, rim_color if rim_color.a > 0.0 else Color("3b3270"), radius, true, true, shadow)
	var inner := rect.grow(-rim)
	_box(ci, 1, inner, _c.lip, rin)
	var body := Rect2(inner.position, Vector2(inner.size.x, inner.size.y - lip))
	_box(ci, 2, body, base, rin)
	var inset := rin * 0.6 + 8.0
	_box(ci, 3, Rect2(body.position.x + inset, body.position.y + 5.0, body.size.x - inset * 2.0, 7.0), Color(1, 1, 1, 0.8 * shine), 3.5)

func _frame(ci: RID, rect: Rect2) -> void:
	## A coloured, glossy border around a cream card: dialogs and result cards.
	var rin := maxf(0.0, radius - rim)
	_box(ci, 0, rect, rim_color if rim_color.a > 0.0 else Color("241d55"), radius, true, true, shadow)
	var inner := rect.grow(-rim)
	_box(ci, 1, inner, _c.frame_lip, rin)
	var fb := Rect2(inner.position, Vector2(inner.size.x, inner.size.y - lip * 0.7))
	_box(ci, 2, fb, frame, rin)
	_box(ci, 3, Rect2(fb.position, Vector2(fb.size.x, maxf(rin + 1.0, 60.0))), _c.frame_top, rin, true, false)
	_streak(ci, 4, fb, rin, 0.38)
	var fw := 16.0
	var card := Rect2(fb.position + Vector2(fw, fw), fb.size - Vector2(fw * 2.0, fw * 2.0))
	var rc := maxf(6.0, rin - fw)
	_box(ci, 6, card.grow(3.0), shade(frame, 0.45, 1.1), rc + 3.0)
	_box(ci, 7, card, shade(base, 0.86), rc)
	_box(ci, 8, Rect2(card.position + Vector2(0, 7), card.size - Vector2(0, 7)), base, rc)

func _slot(ci: RID, rect: Rect2) -> void:
	## A sunken well: progress bar tracks and empty slots.
	var rin := maxf(0.0, radius - rim)
	_box(ci, 0, rect, _c.rim, radius)
	var inner := rect.grow(-rim)
	_box(ci, 1, inner, shade(base, 0.55), rin)
	_box(ci, 2, Rect2(inner.position + Vector2(0, 5), inner.size - Vector2(0, 5)), base, rin)
