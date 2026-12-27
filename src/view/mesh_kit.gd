class_name MeshKit extends RefCounted
## Builds low poly meshes in code: every model in the game comes from here.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var origin := Vector3.ZERO

const LAMP := 0.2   # alpha that marks glowing parts

static func lamp(col: Color) -> Color:
	return Color(col.r, col.g, col.b, LAMP)

func tri(a: Vector3, b: Vector3, d: Vector3, ca: Color, cb: Color, cd: Color) -> void:
	var nm := (b - a).cross(d - a)
	if nm.length_squared() < 1e-12:
		return
	nm = nm.normalized()
	for q in [[a, ca], [d, cd], [b, cb]]:   # clockwise = front face
		v.append(q[0] + origin)
		n.append(nm)
		c.append(q[1])

func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, lo: Color, hi: Color) -> void:
	# a, b on the lower edge; d, e on the upper edge
	tri(a, d, b, lo, hi, lo)
	tri(b, d, e, lo, hi, hi)

func _shade(col: Color, k: float) -> Color:
	return Color(col.r * k, col.g * k, col.b * k, col.a)

func loft(r0: PackedVector2Array, y0: float, r1: PackedVector2Array, y1: float, col: Color, cap := true, ao := 0.80) -> void:
	var m := r0.size()
	var lo := _shade(col, ao)
	for i in m:
		var j := (i + 1) % m
		quad(Vector3(r0[i].x, y0, r0[i].y), Vector3(r0[j].x, y0, r0[j].y), Vector3(r1[i].x, y1, r1[i].y), Vector3(r1[j].x, y1, r1[j].y), lo, col)
	if cap:
		var mid := Vector2.ZERO
		for q in r1:
			mid += q / m
		var hi := _shade(col, 1.08)
		for i in m:
			var j := (i + 1) % m
			tri(Vector3(r1[i].x, y1, r1[i].y), Vector3(mid.x, y1, mid.y), Vector3(r1[j].x, y1, r1[j].y), hi, hi, hi)

static func ring(k: int, r: float, rot := 0.0, at := Vector2.ZERO) -> PackedVector2Array:
	var a := PackedVector2Array()
	for i in k:
		a.append(at + Vector2.from_angle(TAU * i / k + rot) * r)
	return a

static func rect(sx: float, sz: float, ch: float, at := Vector2.ZERO) -> PackedVector2Array:
	var x := sx * 0.5
	var z := sz * 0.5
	var o := PackedVector2Array([Vector2(x, z - ch), Vector2(x - ch, z), Vector2(-x + ch, z), Vector2(-x, z - ch), Vector2(-x, -z + ch), Vector2(-x + ch, -z), Vector2(x - ch, -z), Vector2(x, -z + ch)])
	for i in 8:
		o[i] += at
	return o

func block(sx: float, sz: float, y0: float, h: float, col: Color, at := Vector2.ZERO, ch := 0.09) -> void:
	## Box with chamfered corners and a soft top edge.
	loft(rect(sx, sz, ch, at), y0, rect(sx, sz, ch, at), y0 + h - ch * 0.6, col, false)
	loft(rect(sx, sz, ch, at), y0 + h - ch * 0.6, rect(sx - ch, sz - ch, ch, at), y0 + h, _shade(col, 1.06), true, 1.0)

func cyl(k: int, r0: float, r1: float, y0: float, h: float, col: Color, at := Vector2.ZERO, rot := 0.0) -> void:
	loft(ring(k, r0, rot, at), y0, ring(k, r1, rot, at), y0 + h, col)

func dome(k: int, r: float, y0: float, h: float, col: Color, at := Vector2.ZERO, seg := 4) -> void:
	for i in seg:
		var a := PI * 0.5 * i / seg
		var b := PI * 0.5 * (i + 1) / seg
		loft(ring(k, r * cos(a), 0, at), y0 + h * sin(a), ring(k, maxf(0.001, r * cos(b)), 0, at), y0 + h * sin(b), _shade(col, 0.9 + 0.1 * i / seg), i == seg - 1, 0.95)

func ball(p: Vector3, r: Vector3, col: Color, k := 10, seg := 7) -> void:
	for i in seg:
		var a := -PI * 0.5 + PI * i / seg
		var b := -PI * 0.5 + PI * (i + 1) / seg
		for j in k:
			var t0 := TAU * j / k
			var t1 := TAU * (j + 1) / k
			var f := func(an: float, t: float) -> Vector3: return p + Vector3(cos(an) * cos(t) * r.x, sin(an) * r.y, cos(an) * sin(t) * r.z)
			var lo := _shade(col, 0.78 + 0.22 * i / seg)
			var hi := _shade(col, 0.78 + 0.22 * (i + 1) / seg)
			quad(f.call(a, t0), f.call(a, t1), f.call(b, t0), f.call(b, t1), lo, hi)

func roof(sx: float, sz: float, y0: float, h: float, col: Color, over := 0.08) -> void:
	## Gable with the ridge along x.
	var x := sx * 0.5 + over
	var z := sz * 0.5 + over
	var lo := _shade(col, 0.88)
	var a := Vector3(-x, y0, z); var b := Vector3(x, y0, z)
	var d := Vector3(-x, y0, -z); var e := Vector3(x, y0, -z)
	var p := Vector3(-x * 0.82, y0 + h, 0); var q := Vector3(x * 0.82, y0 + h, 0)
	quad(b, a, q, p, lo, col)
	quad(d, e, p, q, lo, col)
	tri(a, p, d, lo, col, lo); tri(a, d, p, lo, lo, col)
	tri(b, e, q, lo, lo, col); tri(b, q, e, lo, col, lo)
	quad(a, b, d, e, lo, lo); quad(b, a, e, d, lo, lo)

func window(x: float, y: float, z: float, w: float, h: float, col := Color(1.0, 0.86, 0.45)) -> void:
	var g := lamp(col)
	quad(Vector3(x + w / 2, y, z), Vector3(x - w / 2, y, z), Vector3(x + w / 2, y + h, z), Vector3(x - w / 2, y + h, z), g, g)

func side_window(x: float, y: float, z: float, w: float, h: float, col := Color(1.0, 0.86, 0.45)) -> void:
	var g := lamp(col)
	var s := signf(x)
	quad(Vector3(x, y, z - s * w / 2), Vector3(x, y, z + s * w / 2), Vector3(x, y + h, z - s * w / 2), Vector3(x, y + h, z + s * w / 2), g, g)

func build() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

# ------------------------------------------------------------------ models
## Modern, near-real architecture. Each city has its own materials.
const STYLES := [
	{"wall": "f2f0eb", "alt": "b8845a", "slab": "e4e1da", "glass": "6f95bd", "frame": "30343d", "deck": "a3a7ad", "plinth": "d8d4cb"},  # Verdia: white render, warm wood
	{"wall": "e9d6b2", "alt": "c6a171", "slab": "f3e8d2", "glass": "86908f", "frame": "5b4733", "deck": "dcc8a2", "plinth": "cdb68e"},  # Ambara: sand stone, bronze glass
	{"wall": "f3f5f8", "alt": "35373d", "slab": "34373e", "glass": "6c92b8", "frame": "25272d", "deck": "f7f9fc", "plinth": "dde3ea"},  # Nordhaven: white and black timber, snowy roofs
	{"wall": "414760", "alt": "2a2e40", "slab": "30354a", "glass": "5d73b0", "frame": "1c1f2c", "deck": "373c52", "plinth": "2c3043"},  # Neonix: graphite with neon trims
	{"wall": "fbfbff", "alt": "d6c8ff", "slab": "ffffff", "glass": "8db8ea", "frame": "aaa3d4", "deck": "eeeaff", "plinth": "e6e0fa"},  # Aeropolis: white with pastels
]
const GLASS := 0.65   # alpha that marks glass: dark, reflective, lit from inside at night
const FINS := [Color("ffc93c"), Color("ff8a3d"), Color("4f8dff"), Color("5fc46e")]

static var _cache := {}

static func glass(col: Color) -> Color:
	return Color(col.r, col.g, col.b, GLASS)

var neon := Color(0, 0, 0, 0)    # Neonix: glowing strips along roof edges

func face(p: Vector3, u: Vector3, w: Vector3, lo: Color, hi: Color) -> void:
	## Rectangle p, p+u, p+w, p+u+w; u × w points outward. `lo` colours the p..p+u edge.
	tri(p, p + u, p + w, lo, lo, hi)
	tri(p + u, p + u + w, p + w, lo, hi, hi)

func box(a: Vector3, b: Vector3, col: Color, ao := 0.84) -> void:
	## Sharp box from corner a (min) to b (max). Walls darken a little toward the ground.
	var lo := _shade(col, ao)
	var d := b - a
	var tc := _shade(col, 1.04)
	face(Vector3(a.x, a.y, b.z), Vector3(d.x, 0, 0), Vector3(0, d.y, 0), lo, col)
	face(Vector3(b.x, a.y, a.z), Vector3(-d.x, 0, 0), Vector3(0, d.y, 0), lo, col)
	face(Vector3(b.x, a.y, b.z), Vector3(0, 0, -d.z), Vector3(0, d.y, 0), lo, col)
	face(Vector3(a.x, a.y, a.z), Vector3(0, 0, d.z), Vector3(0, d.y, 0), lo, col)
	face(Vector3(a.x, b.y, b.z), Vector3(d.x, 0, 0), Vector3(0, 0, -d.z), tc, tc)

func slab(x0: float, x1: float, z0: float, z1: float, y: float, col: Color, t := 0.035) -> void:
	## Thin roof or floor plate; glows along the front in Neonix.
	box(Vector3(x0, y, z0), Vector3(x1, y + t, z1), col, 0.9)
	if neon.a > 0.0:
		box(Vector3(x0, y + t * 0.25, z1), Vector3(x1, y + t * 0.75, z1 + 0.008), neon, 1.0)

func pane_z(x0: float, x1: float, y0: float, y1: float, z: float, gl: Color, fr: Color, mull := 0) -> void:
	## Framed window on a front (+z) wall, with vertical mullions.
	var t := 0.014
	face(Vector3(x0 - t, y0 - t, z + 0.002), Vector3(x1 - x0 + t * 2.0, 0, 0), Vector3(0, y1 - y0 + t * 2.0, 0), fr, fr)
	face(Vector3(x0, y0, z + 0.004), Vector3(x1 - x0, 0, 0), Vector3(0, y1 - y0, 0), glass(gl.darkened(0.22)), glass(gl.lightened(0.14)))
	for i in mull:
		var x := lerpf(x0, x1, float(i + 1) / (mull + 1))
		face(Vector3(x - 0.006, y0, z + 0.006), Vector3(0.012, 0, 0), Vector3(0, y1 - y0, 0), fr, fr)

func pane_x(xw: float, z0: float, z1: float, y0: float, y1: float, gl: Color, fr: Color, mull := 0) -> void:
	## Framed window on a side wall at x = xw (its sign says which side).
	var t := 0.014
	var s := signf(xw)
	var dz := z1 - z0
	var lo := glass(gl.darkened(0.22))
	var hi := glass(gl.lightened(0.14))
	if s > 0.0:
		face(Vector3(xw + 0.002, y0 - t, z1 + t), Vector3(0, 0, -dz - t * 2.0), Vector3(0, y1 - y0 + t * 2.0, 0), fr, fr)
		face(Vector3(xw + 0.004, y0, z1), Vector3(0, 0, -dz), Vector3(0, y1 - y0, 0), lo, hi)
	else:
		face(Vector3(xw - 0.002, y0 - t, z0 - t), Vector3(0, 0, dz + t * 2.0), Vector3(0, y1 - y0 + t * 2.0, 0), fr, fr)
		face(Vector3(xw - 0.004, y0, z0), Vector3(0, 0, dz), Vector3(0, y1 - y0, 0), lo, hi)
	for i in mull:
		var z := lerpf(z0, z1, float(i + 1) / (mull + 1))
		if s > 0.0: face(Vector3(xw + 0.006, y0, z + 0.006), Vector3(0, 0, -0.012), Vector3(0, y1 - y0, 0), fr, fr)
		else: face(Vector3(xw - 0.006, y0, z - 0.006), Vector3(0, 0, 0.012), Vector3(0, y1 - y0, 0), fr, fr)

func rail_z(x0: float, x1: float, y: float, z: float, h: float, gl: Color, fr: Color) -> void:
	## Glass balustrade with a thin top rail.
	face(Vector3(x0, y, z), Vector3(x1 - x0, 0, 0), Vector3(0, h, 0), glass(gl.lightened(0.1)), glass(gl.lightened(0.3)))
	box(Vector3(x0, y + h, z - 0.008), Vector3(x1, y + h + 0.014, z + 0.008), fr, 1.0)

func solar(x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	## Rows of tilted solar panels facing the camera side.
	var n := maxi(1, int((x1 - x0) / 0.17))
	var w := (x1 - x0) / n
	var rows := maxi(1, int((z1 - z0) / 0.15))
	for r in rows:
		var zb := z1 - r * 0.15 - 0.02
		for i in n:
			var x := x0 + i * w + 0.01
			box(Vector3(x + w * 0.4, y, zb - 0.07), Vector3(x + w * 0.5, y + 0.04, zb - 0.06), Color("8a8f99"), 1.0)
			face(Vector3(x, y + 0.012, zb), Vector3(w - 0.02, 0, 0), Vector3(0, 0.05, -0.11), glass(Color("2c4a7a")), glass(Color("4f74b0")))

func ac_unit(x: float, z: float, y: float) -> void:
	box(Vector3(x - 0.06, y, z - 0.045), Vector3(x + 0.06, y + 0.06, z + 0.045), Color("c3c7ce"), 0.9)
	cyl(8, 0.032, 0.032, y + 0.06, 0.004, Color("9da3ab"), Vector2(x, z))   # low-contrast fan: a vent, not an eye

func planter(x0: float, x1: float, z0: float, z1: float, y: float) -> void:
	box(Vector3(x0, y, z0), Vector3(x1, y + 0.05, z1), Color("8b8f96"), 0.9)
	var n := maxi(1, int((x1 - x0) / 0.09))
	for i in n:
		var x := lerpf(x0, x1, (i + 0.5) / n)
		ball(Vector3(x, y + 0.08, (z0 + z1) * 0.5), Vector3(0.05, 0.045, 0.05), Color("4f9a50").lerp(Color("6cba5c"), float(i % 2)), 6, 4)

func mirror_x(from: int) -> void:
	## Mirrors everything added since `from` across x = 0, keeping faces outward.
	var i := from
	while i + 2 < v.size():
		for j in 3:
			var pv := v[i + j]
			pv.x = -pv.x
			v[i + j] = pv
			var pn := n[i + j]
			pn.x = -pn.x
			n[i + j] = pn
		var tv := v[i + 1]; v[i + 1] = v[i + 2]; v[i + 2] = tv
		var tn := n[i + 1]; n[i + 1] = n[i + 2]; n[i + 2] = tn
		var tc := c[i + 1]; c[i + 1] = c[i + 2]; c[i + 2] = tc
		i += 3

## Returns {mesh, top: height, smoke/steam: emitter points}
static func building(type: String, variant: int, level: int, style := 0) -> Dictionary:
	var key := "%s/%d/%d/%d" % [type, variant, level, style]
	if _cache.has(key):
		return _cache[key]
	var k := MeshKit.new()
	var S: Dictionary = STYLES[clampi(style, 0, STYLES.size() - 1)]
	if style == 3: k.neon = lamp(Color("ff5ad0") if variant % 2 == 0 else Color("4df0ff"))
	var tier := clampi((level - 1) / 3, 0, 3)     # looks change at levels 4, 7 and 10
	var out := {}
	match type:
		"home": out = k._villa(S, variant, tier)
		"tower": out = k._tower(S, variant, tier)
		"hospital": out = k._hospital(S, tier)
		"plant": out = k._plant(S, tier)
		"market": out = k._market(S, tier)
		"school": out = k._school(S, tier)
		_: out = k._station(S, tier)
	out["mesh"] = k.build()
	_cache[key] = out
	return out

func _villa(S: Dictionary, variant: int, tier: int) -> Dictionary:
	var wall := Color(S.wall).darkened([0.0, 0.05, 0.1][variant % 3])
	var alt := Color(S.alt)
	var gl := Color(S.glass)
	var fr := Color(S.frame)
	var sl := Color(S.slab)
	var up := tier * 0.12
	var h1 := 0.44
	var y2 := h1 + 0.035
	var h2 := 0.40 + up
	var yt := y2 + h2
	var start := v.size()
	box(Vector3(-0.53, 0, -0.43), Vector3(0.53, 0.025, 0.45), Color(S.plinth), 0.95)    # paved plot
	box(Vector3(-0.50, 0, -0.40), Vector3(0.40, h1, 0.36), wall)
	pane_z(-0.44, 0.06, 0.06, h1 - 0.07, 0.36, gl, fr, 3)
	face(Vector3(0.15, 0.025, 0.362), Vector3(0.15, 0, 0), Vector3(0, 0.32, 0), alt.darkened(0.3), alt.darkened(0.1))
	pane_x(-0.50, -0.26, 0.12, 0.1, h1 - 0.1, gl, fr, 1)
	pane_x(0.40, -0.32, -0.02, 0.12, h1 - 0.12, gl, fr)
	slab(-0.53, 0.44, -0.42, 0.40, h1, sl)
	# upper floor, cantilevered past the ground floor
	var ux0 := -0.12
	var ux1 := 0.50
	box(Vector3(ux0, y2, -0.38), Vector3(ux1, yt, 0.28), wall)
	face(Vector3(ux0, y2, 0.2815), Vector3(0.22, 0, 0), Vector3(0, h2, 0), alt.darkened(0.12), alt)
	pane_z(ux0 + 0.27, ux1 - 0.05, y2 + 0.08, yt - 0.08, 0.28, gl, fr, 2)
	pane_x(ux1, -0.30, 0.18, y2 + 0.09, yt - 0.09, gl, fr, 1)
	slab(ux0 - 0.03, ux1 + 0.03, -0.41, 0.31, yt, sl)
	# open terrace with a glass balustrade and a hedge
	rail_z(-0.51, ux0, y2, 0.395, 0.11, gl, fr)
	planter(-0.47, -0.25, -0.38, -0.31, y2)
	ac_unit(ux1 - 0.12, -0.25, yt + 0.035)
	if tier >= 1: solar(ux0 + 0.02, ux1 - 0.2, -0.36, 0.26, yt + 0.035)
	if tier >= 2:      # a terrace pool
		box(Vector3(-0.47, y2, -0.24), Vector3(-0.16, y2 + 0.025, 0.30), glass(Color("3fc8e6")), 1.0)
	if tier >= 3:      # rooftop garden
		planter(ux1 - 0.22, ux1 - 0.02, 0.12, 0.26, yt + 0.035)
		ball(Vector3(-0.44, y2 + 0.2, 0.33), Vector3(0.07, 0.11, 0.07), Color("4f9a50"), 7, 5)
	if variant % 2 == 1: mirror_x(start)
	return {"top": yt + 0.12}

func _tower(S: Dictionary, variant: int, tier: int) -> Dictionary:
	var wall := Color(S.wall)
	var gl := Color(S.glass)
	var fr := Color(S.frame)
	var sl := Color(S.slab)
	var h := 1.95 + tier * 0.3
	var base := wall.darkened(0.18)
	box(Vector3(-0.48, 0, -0.42), Vector3(0.48, 0.30, 0.42), base)
	pane_z(-0.40, 0.40, 0.03, 0.26, 0.42, gl, fr, 5)
	slab(-0.22, 0.22, 0.42, 0.56, 0.24, sl)
	slab(-0.50, 0.50, -0.44, 0.44, 0.30, sl)
	var y0 := 0.335
	var floors := int((h - y0) / 0.21)
	if variant % 2 == 0:
		# glass curtain wall with a mullion grid
		box(Vector3(-0.36, y0, -0.34), Vector3(0.36, h, 0.34), glass(gl.darkened(0.05)), 1.0)
		for i in 6:
			var x := -0.36 + 0.72 * (i + 0.5) / 6.0
			face(Vector3(x - 0.006, y0, 0.344), Vector3(0.012, 0, 0), Vector3(0, h - y0, 0), fr, fr)
			var z := -0.34 + 0.68 * (i + 0.5) / 6.0
			face(Vector3(0.364, y0, z + 0.006), Vector3(0, 0, -0.012), Vector3(0, h - y0, 0), fr, fr)
			face(Vector3(-0.364, y0, z - 0.006), Vector3(0, 0, 0.012), Vector3(0, h - y0, 0), fr, fr)
		for f in floors + 1:
			var y := y0 + f * 0.21
			box(Vector3(-0.365, y, -0.345), Vector3(0.365, y + 0.022, 0.345), sl, 1.0)
	else:
		# rendered bands, ribbon windows and balconies
		box(Vector3(-0.36, y0, -0.34), Vector3(0.36, h, 0.34), wall)
		for f in floors:
			var y := y0 + f * 0.21
			pane_z(-0.32, 0.32, y + 0.05, y + 0.17, 0.34, gl, fr, 3)
			pane_x(0.36, -0.29, 0.29, y + 0.05, y + 0.17, gl, fr, 2)
			pane_x(-0.36, -0.29, 0.29, y + 0.05, y + 0.17, gl, fr, 2)
			if f % 2 == 1:
				slab(-0.30, 0.30, 0.34, 0.43, y + 0.02, sl, 0.022)
				rail_z(-0.30, 0.30, y + 0.042, 0.43, 0.06, gl, fr)
	slab(-0.38, 0.38, -0.36, 0.36, h, sl)
	box(Vector3(-0.2, h + 0.035, -0.22), Vector3(0.2, h + 0.18, 0.12), base, 0.9)
	ac_unit(0.24, 0.2, h + 0.035)
	if tier >= 1: solar(-0.34, -0.06, 0.14, 0.34, h + 0.035)
	cyl(6, 0.02, 0.012, h + 0.18, 0.36, Color("8a8f99"), Vector2(0.08, -0.06))
	ball(Vector3(0.08, h + 0.56, -0.06), Vector3.ONE * 0.04, lamp(Color("ff4455")), 6, 4)
	return {"top": h + 0.6}

func _hospital(S: Dictionary, tier: int) -> Dictionary:
	var w := Color("f6f7f9") if S.wall != "414760" else Color("cfd3e2")
	var teal := Color("2fa4c8")
	var gl := Color(S.glass)
	var fr := Color(S.frame)
	var up := tier * 0.12
	box(Vector3(-0.55, 0, -0.40), Vector3(0.55, 0.60, 0.40), w)
	pane_z(-0.50, -0.15, 0.08, 0.24, 0.40, gl, fr, 2)
	pane_z(0.15, 0.50, 0.08, 0.24, 0.40, gl, fr, 2)
	pane_z(-0.11, 0.11, 0.0, 0.25, 0.40, gl, fr, 1)
	pane_z(-0.50, 0.50, 0.34, 0.50, 0.40, gl, fr, 7)
	pane_x(0.55, -0.32, 0.32, 0.34, 0.50, gl, fr, 3)
	pane_x(-0.55, -0.32, 0.32, 0.34, 0.50, gl, fr, 3)
	pane_x(0.55, -0.32, 0.32, 0.08, 0.24, gl, fr, 3)
	pane_x(-0.55, -0.32, 0.32, 0.08, 0.24, gl, fr, 3)
	slab(-0.22, 0.22, 0.40, 0.58, 0.27, teal)
	for s in [-1, 1]: box(Vector3(s * 0.19 - 0.015, 0, 0.53), Vector3(s * 0.19 + 0.015, 0.27, 0.56), Color("d9dde3"), 1.0)
	slab(-0.57, 0.57, -0.42, 0.42, 0.60, teal, 0.04)
	var yt := 0.96 + up
	box(Vector3(-0.38, 0.64, -0.34), Vector3(0.38, yt, 0.26), w)
	face(Vector3(-0.34, 0.68, 0.262), Vector3(0.24, 0, 0), Vector3(0, yt - 0.72, 0), Color.WHITE, Color.WHITE)
	var cy := (0.68 + yt - 0.04) * 0.5
	var red := lamp(Color("ff3d52"))
	box(Vector3(-0.24, cy - 0.1, 0.263), Vector3(-0.18, cy + 0.1, 0.275), red, 1.0)
	box(Vector3(-0.31, cy - 0.03, 0.263), Vector3(-0.11, cy + 0.03, 0.275), red, 1.0)
	pane_z(-0.04, 0.34, 0.72, yt - 0.08, 0.26, gl, fr, 3)
	pane_x(0.38, -0.3, 0.22, 0.72, yt - 0.08, gl, fr, 2)
	pane_x(-0.38, -0.3, 0.22, 0.72, yt - 0.08, gl, fr, 2)
	slab(-0.40, 0.40, -0.36, 0.28, yt, Color(S.deck))
	if tier >= 1:       # helipad
		cyl(16, 0.21, 0.21, yt + 0.035, 0.015, Color("3b3f48"), Vector2(0, -0.04))
		for b in [[-0.07, -0.05], [0.05, 0.07]]:
			box(Vector3(b[0], yt + 0.05, -0.14), Vector3(b[1], yt + 0.056, 0.06), Color.WHITE, 1.0)
		box(Vector3(-0.05, yt + 0.05, -0.055), Vector3(0.05, yt + 0.056, -0.025), Color.WHITE, 1.0)
	else:
		ac_unit(0.12, -0.15, yt + 0.035)     # one bank off-centre: a symmetric pair reads as eyes
		ac_unit(0.25, -0.15, yt + 0.035)
	if tier >= 2: solar(-0.54, -0.40, -0.38, 0.38, 0.64)
	if tier >= 3: planter(0.41, 0.54, -0.36, 0.36, 0.64)
	return {"top": yt + 0.12}

func _plant(S: Dictionary, tier: int) -> Dictionary:
	var metal := Color("aab3bd") if S.wall != "414760" else Color("596079")
	var concrete := Color("dcd9d2") if S.wall != "414760" else Color("8d93a8")
	var gl := Color(S.glass)
	var fr := Color(S.frame)
	var up := tier * 0.12
	var top := 1.05 + up
	for s in [-1.0, 1.0]:       # cooling towers
		var at := Vector2(s * 0.29, -0.18)
		loft(ring(16, 0.25, 0, at), 0, ring(16, 0.165, 0, at), top * 0.62, concrete, false, 0.86)
		loft(ring(16, 0.165, 0, at), top * 0.62, ring(16, 0.195, 0, at), top, concrete.lightened(0.04), false, 0.95)
		loft(ring(16, 0.195, 0, at), top, ring(16, 0.17, 0, at), top - 0.02, Color("6d6a66"), true, 1.0)
	box(Vector3(-0.56, 0, 0.02), Vector3(0.56, 0.36, 0.42), metal)
	for i in 13:
		var x := -0.54 + i * 0.09
		face(Vector3(x, 0.0, 0.423), Vector3(0.012, 0, 0), Vector3(0, 0.36, 0), metal.darkened(0.22), metal.darkened(0.15))
	face(Vector3(-0.24, 0.0, 0.425), Vector3(0.26, 0, 0), Vector3(0, 0.26, 0), Color("6c7480"), Color("8d959f"))
	for i in 6: face(Vector3(-0.24, 0.03 + i * 0.04, 0.427), Vector3(0.26, 0, 0), Vector3(0, 0.006, 0), Color("596170"), Color("596170"))
	pane_z(0.12, 0.48, 0.12, 0.28, 0.425, gl, fr, 2)
	slab(-0.58, 0.58, 0.0, 0.44, 0.36, metal.darkened(0.12))
	if tier >= 1: solar(-0.54, 0.54, 0.03, 0.40, 0.395)
	else:
		ac_unit(0.22, 0.22, 0.395)
		ac_unit(0.35, 0.22, 0.395)
	if tier >= 2:      # battery containers beside the hall
		for s in [-1.0, 1.0]: box(Vector3(s * 0.5 - 0.05, 0, -0.42), Vector3(s * 0.5 + 0.05, 0.16, -0.1), Color("f1f2f4"), 0.9)
	return {"top": top + 0.1, "steam": [Vector3(-0.29, top + 0.06, -0.18), Vector3(0.29, top + 0.06, -0.18)]}

func _market(S: Dictionary, tier: int) -> Dictionary:
	var w := Color(S.wall)
	var brand := Color("e8473b")
	var gl := Color(S.glass)
	var fr := Color(S.frame)
	var up := tier * 0.12
	var yt := 0.64 + up
	box(Vector3(-0.56, 0, -0.40), Vector3(0.56, yt, 0.40), w)
	pane_z(-0.50, 0.50, 0.03, 0.33, 0.40, gl, fr, 5)
	box(Vector3(-0.58, 0.36, 0.40), Vector3(0.58, 0.50, 0.46), brand, 0.9)
	face(Vector3(-0.17, 0.39, 0.462), Vector3(0.34, 0, 0), Vector3(0, 0.08, 0), lamp(Color("fff4d6")), lamp(Color("fff4d6")))
	pane_z(-0.48, 0.48, 0.53, yt - 0.04, 0.40, gl, fr, 6)
	pane_x(0.56, -0.32, 0.32, 0.10, 0.33, gl, fr, 3)
	pane_x(-0.56, -0.32, 0.32, 0.10, 0.33, gl, fr, 3)
	slab(-0.58, 0.58, -0.42, 0.46, yt, Color(S.deck))
	for q in [[-0.44, Color("e8473b")], [-0.32, Color("ff9d3d")], [0.32, Color("8fd45e")], [0.44, Color("ffd34d")]]:
		box(Vector3(q[0] - 0.05, 0, 0.47), Vector3(q[0] + 0.05, 0.07, 0.55), Color("b98b5e"), 0.9)
		box(Vector3(q[0] - 0.04, 0.07, 0.48), Vector3(q[0] + 0.04, 0.095, 0.54), q[1], 1.0)
	box(Vector3(-0.2, yt + 0.035, -0.3), Vector3(0.2, yt + 0.06, 0.0), glass(gl.lightened(0.2)), 1.0)
	ac_unit(0.38, -0.25, yt + 0.035)
	if tier >= 1: solar(-0.54, -0.24, -0.38, 0.38, yt + 0.035)
	if tier >= 3: planter(0.26, 0.54, 0.2, 0.40, yt + 0.035)
	return {"top": yt + 0.12}

func _school(S: Dictionary, tier: int) -> Dictionary:
	var w := Color(S.wall)
	var gl := Color(S.glass)
	var fr := Color(S.frame)
	var up := tier * 0.12
	var ya := 0.70 + up
	box(Vector3(-0.56, 0, -0.40), Vector3(0.20, ya, 0.38), w)
	for i in 5:
		var x := -0.53 + i * 0.146
		pane_z(x, x + 0.1, 0.07, 0.28, 0.38, gl, fr)
		pane_z(x, x + 0.1, 0.38, ya - 0.08, 0.38, gl, fr)
		box(Vector3(x + 0.108, 0.02, 0.38), Vector3(x + 0.138, ya - 0.02, 0.43), FINS[i % 4], 0.9)
	pane_x(-0.56, -0.3, 0.3, 0.38, ya - 0.08, gl, fr, 2)
	slab(-0.58, 0.22, -0.42, 0.40, ya, Color(S.deck))
	box(Vector3(0.20, 0, -0.40), Vector3(0.56, 0.42, 0.38), w.darkened(0.06))
	pane_z(0.26, 0.50, 0.0, 0.3, 0.38, gl, fr, 2)
	slab(0.24, 0.52, 0.38, 0.5, 0.31, Color(S.slab))
	pane_x(0.56, -0.3, 0.3, 0.1, 0.32, gl, fr, 2)
	slab(0.18, 0.58, -0.42, 0.40, 0.42, Color(S.slab))
	if tier >= 1:       # rooftop sports court
		box(Vector3(0.23, 0.455, -0.37), Vector3(0.53, 0.47, 0.35), Color("3f9e63"), 1.0)
		for b in [[0.25, 0.51, 0.33, 0.34], [0.25, 0.51, -0.35, -0.34], [0.25, 0.51, -0.006, 0.006]]:
			box(Vector3(b[0], 0.47, b[2]), Vector3(b[1], 0.474, b[3]), Color.WHITE, 1.0)
	cyl(6, 0.01, 0.01, ya + 0.035, 0.34, Color("c9ccd2"), Vector2(-0.5, 0.3))
	tri(Vector3(-0.5, ya + 0.36, 0.3), Vector3(-0.5, ya + 0.24, 0.3), Vector3(-0.36, ya + 0.3, 0.3), Color("4f8dff"), Color("4f8dff"), Color("4f8dff"))
	tri(Vector3(-0.5, ya + 0.36, 0.3), Vector3(-0.36, ya + 0.3, 0.3), Vector3(-0.5, ya + 0.24, 0.3), Color("4f8dff"), Color("4f8dff"), Color("4f8dff"))
	if tier >= 2: solar(-0.54, -0.05, -0.38, 0.1, ya + 0.035)
	return {"top": ya + 0.4}

func _station(S: Dictionary, tier: int) -> Dictionary:
	var w := Color("f2f0ed") if S.wall != "414760" else Color("cfd3e2")
	var red := Color("d63a2f")
	var gl := Color(S.glass)
	var fr := Color(S.frame)
	var up := tier * 0.12
	box(Vector3(-0.56, 0, -0.40), Vector3(0.24, 0.52, 0.40), w)
	for x0 in [-0.50, -0.14]:
		face(Vector3(x0, 0.0, 0.402), Vector3(0.32, 0, 0), Vector3(0, 0.36, 0), red.darkened(0.12), red)
		for i in 5: face(Vector3(x0, 0.05 + i * 0.065, 0.404), Vector3(0.32, 0, 0), Vector3(0, 0.008, 0), red.darkened(0.35), red.darkened(0.35))
		face(Vector3(x0 + 0.03, 0.27, 0.405), Vector3(0.26, 0, 0), Vector3(0, 0.05, 0), glass(gl.darkened(0.2)), glass(gl))
	box(Vector3(-0.58, 0.40, 0.40), Vector3(0.26, 0.50, 0.44), red, 0.9)
	face(Vector3(-0.30, 0.425, 0.442), Vector3(0.34, 0, 0), Vector3(0, 0.05, 0), lamp(Color("fff4d6")), lamp(Color("fff4d6")))
	pane_x(-0.56, -0.3, 0.3, 0.12, 0.38, gl, fr, 2)
	slab(-0.58, 0.26, -0.42, 0.42, 0.52, Color(S.deck))
	var yt := 1.10 + up
	box(Vector3(0.24, 0, -0.34), Vector3(0.54, yt, 0.20), red)
	pane_z(0.33, 0.45, 0.20, yt - 0.12, 0.20, gl, fr)
	pane_x(0.54, -0.28, 0.14, yt - 0.34, yt - 0.1, gl, fr, 1)
	slab(0.22, 0.56, -0.36, 0.22, yt, Color(S.slab))
	dome(8, 0.08, yt + 0.035, 0.09, lamp(Color("5fb8ff")), Vector2(0.39, -0.07), 3)
	ac_unit(-0.3, -0.2, 0.555)
	if tier >= 1: solar(-0.54, -0.06, -0.38, 0.1, 0.555)
	if tier >= 2: cyl(6, 0.015, 0.01, yt + 0.035, 0.4, Color("8a8f99"), Vector2(0.28, -0.28))
	if tier >= 3: planter(-0.54, -0.1, 0.2, 0.36, 0.555)
	return {"top": yt + 0.2}

static func hex_tile() -> ArrayMesh:
	## Unit hex column, top at y=0, body below. Vertex colours are multiplied per instance.
	var k := MeshKit.new()
	var r := ring(6, 0.985, PI / 6)
	var r2 := ring(6, 0.93, PI / 6)
	k.loft(r, -2.4, r, -0.07, Color(0.72, 0.66, 0.70), false, 0.55)
	k.loft(r, -0.07, r2, 0.0, Color(0.98, 0.98, 0.98), true, 0.92)
	return k.build()

static func hex_disc() -> ArrayMesh:
	var k := MeshKit.new()
	k.loft(ring(6, 1.0, PI / 6), 0, ring(6, 1.0, PI / 6), 0.0, Color.WHITE, true)
	return k.build()

static func hex_mound(h: float, col := Color.WHITE) -> ArrayMesh:
	var k := MeshKit.new()
	k.loft(ring(6, 0.99, PI / 6), 0, ring(6, 0.95, PI / 6), h * 0.55, col, false)
	k.loft(ring(6, 0.95, PI / 6), h * 0.55, ring(6, 0.45, PI / 6), h, col, true)
	return k.build()

static func hex_water() -> ArrayMesh:
	var k := MeshKit.new()
	k.loft(ring(6, 1.0, PI / 6), 0, ring(6, 1.0, PI / 6), 1.0, Color.WHITE, true)
	return k.build()

static func flame() -> ArrayMesh:
	var k := MeshKit.new()
	k.cyl(6, 0.30, 0.01, 0, 1.15, Color.WHITE)
	k.cyl(5, 0.20, 0.01, 0, 0.75, Color.WHITE, Vector2(0.32, 0.16))
	k.cyl(5, 0.20, 0.01, 0, 0.65, Color.WHITE, Vector2(-0.30, 0.20))
	k.cyl(5, 0.17, 0.01, 0, 0.60, Color.WHITE, Vector2(0.02, -0.34))
	return k.build()

static func tree(style: int) -> ArrayMesh:
	var k := MeshKit.new()
	match style:
		0:
			for t in [[Vector2(-0.22, 0.1), 1.0], [Vector2(0.28, -0.18), 0.8]]:
				var s: float = t[1]
				k.cyl(5, 0.06, 0.05, 0, 0.3 * s, Color("9a6a4a"), t[0])
				k.ball(Vector3(t[0].x, 0.52 * s, t[0].y), Vector3(0.30, 0.34, 0.30) * s, Color("4fbf6b"), 7, 5)
		1:
			k.palm(Vector2(-0.18, 0.08), 1.0)
			k.palm(Vector2(0.26, -0.16), 0.75)
		2:
			for t in [[Vector2(-0.2, 0.1), 1.0], [Vector2(0.3, -0.15), 0.75]]:
				var s: float = t[1]
				k.cyl(5, 0.06, 0.06, 0, 0.2, Color("7a5a4a"), t[0])
				for i in 3:
					k.cyl(7, (0.32 - i * 0.08) * s, 0.03, (0.18 + i * 0.22) * s, 0.34 * s, Color("3f9d8a").lerp(Color.WHITE, 0.25 + i * 0.28), t[0])
		3:
			k.cyl(6, 0.05, 0.04, 0, 0.8, Color("56527a"), Vector2(-0.15, 0))
			k.ball(Vector3(-0.15, 0.86, 0), Vector3.ONE * 0.13, lamp(Color("ff5ad0")), 8, 5)
			k.block(0.3, 0.3, 0, 0.3, Color("3e3a78"), Vector2(0.28, 0.14), 0.04)
			k.block(0.2, 0.2, 0.3, 0.05, lamp(Color("4df0ff")), Vector2(0.28, 0.14), 0.02)
		_:
			k.ball(Vector3(-0.2, 0.2, 0.05), Vector3(0.3, 0.2, 0.24), Color("fff6ff"), 8, 5)
			k.ball(Vector3(0.12, 0.28, -0.05), Vector3(0.3, 0.26, 0.26), Color("fff6ff"), 8, 5)
			k.ball(Vector3(0.36, 0.16, 0.08), Vector3(0.2, 0.15, 0.18), Color("fff6ff"), 8, 5)
	return k.build()

func palm(at: Vector2, s: float) -> void:
	## Date palm: a gently leaning ringed trunk and a crown of drooping fronds.
	var trunk := Color("a37b54")
	var lean := Vector2(0.07, 0.02) * s
	for i in 6:
		var t0 := float(i) / 6.0
		var t1 := float(i + 1) / 6.0
		loft(ring(6, 0.05 * s * (1.0 - 0.35 * t0), 0, at + lean * t0 * t0), 0.78 * s * t0,
			ring(6, 0.05 * s * (1.0 - 0.35 * t1), 0, at + lean * t1 * t1), 0.78 * s * t1, trunk if i % 2 == 0 else trunk.darkened(0.14), false, 0.9)
	var top := Vector3(at.x + lean.x, 0.78 * s, at.y + lean.y)
	for j in 9:
		var a := TAU * j / 9.0 + 0.3
		var d := Vector3(cos(a), 0, sin(a))
		var sw := Vector3(-d.z, 0, d.x) * 0.075 * s
		var p1 := top + d * 0.25 * s + Vector3(0, 0.06 * s, 0)
		var p2 := top + d * 0.48 * s - Vector3(0, 0.13 * s, 0)
		var lc := Color("3c9446").lerp(Color("67b955"), float(j % 2) * 0.6)
		var tip := lc.lightened(0.12)
		for q in [[top, p1 + sw, p1 - sw], [p1 - sw, p1 + sw, p2]]:
			tri(q[0], q[1], q[2], lc, lc, tip)
			tri(q[0], q[2], q[1], lc, tip, lc)
	ball(top + Vector3(0, -0.03, 0) * s, Vector3.ONE * 0.055 * s, Color("8a5a32"), 6, 4)

# ---- ground decorations: small and low, only for looks. Three kinds per city.
static func decor(style: int, kind: int) -> ArrayMesh:
	var k := MeshKit.new()
	var r := RandomNumberGenerator.new()
	r.seed = 7 + style * 13 + kind
	match style * 3 + kind:
		0: k.tuft(Color("5fc46e"), r)
		1: k.flowers([Color("ff7fa8"), Color("ffd34d"), Color("fff8e8")], r)
		2: k.bush(Color("4fbf6b"), Color("ff7fa8"))
		3: k.tuft(Color("d9b35b"), r)
		4: k.cactus(Color("5cb27a"))
		5: k.pebbles(Color("d8925a"), r)
		6: k.pebbles(Color("eef6ff"), r)
		7: k.pine(Color("3f9d8a"))
		8: k.tuft(Color("a8d8cf"), r)
		9: k.crystal(Color("4df0ff"))
		10: k.lamp_post(Color("ff5ad0"))
		11: k.crystal(Color("ff5ad0"))
		12: k.puff(Color("ffffff"))
		13: k.flowers([Color("ffb8dc"), Color("b48cff"), Color("fff6ff")], r)
		_: k.bush(Color("c9a8ff"), Color("fff6ff"))
	return k.build()

func tuft(col: Color, r: RandomNumberGenerator, blades := 5) -> void:
	for i in blades:
		var a := TAU * i / blades + r.randf() * 0.6
		var at := Vector2(cos(a), sin(a)) * r.randf_range(0.02, 0.09)
		cyl(4, 0.034, 0.0, 0, r.randf_range(0.15, 0.26), col.lerp(Color.WHITE, r.randf() * 0.18), at, r.randf() * PI)

func flowers(cols: Array, r: RandomNumberGenerator) -> void:
	for i in 3:
		var a := TAU * i / 3.0 + r.randf() * 0.8
		var at := Vector2(cos(a), sin(a)) * r.randf_range(0.05, 0.12)
		var h := r.randf_range(0.12, 0.2)
		cyl(4, 0.015, 0.012, 0, h, Color("4fae5a"), at)
		ball(Vector3(at.x, h + 0.03, at.y), Vector3(0.065, 0.045, 0.065), cols[i % cols.size()], 6, 4)
	tuft(Color("5fc46e"), r, 3)

func pebbles(col: Color, r: RandomNumberGenerator) -> void:
	for i in 3:
		var at := Vector2(r.randf_range(-0.13, 0.13), r.randf_range(-0.1, 0.1))
		var sz := r.randf_range(0.6, 1.0)
		ball(Vector3(at.x, 0.03 * sz, at.y), Vector3(0.11, 0.07, 0.09) * sz, col.darkened(r.randf() * 0.14), 7, 4)

func bush(col: Color, dot: Color) -> void:
	ball(Vector3(0, 0.12, 0), Vector3(0.18, 0.15, 0.17), col, 8, 5)
	ball(Vector3(0.14, 0.08, 0.07), Vector3(0.11, 0.09, 0.1), col.lightened(0.12), 7, 4)
	ball(Vector3(-0.08, 0.24, 0.05), Vector3.ONE * 0.04, dot, 5, 3)
	ball(Vector3(0.06, 0.2, -0.09), Vector3.ONE * 0.035, dot, 5, 3)

func cactus(col: Color) -> void:
	cyl(7, 0.065, 0.06, 0, 0.32, col)
	dome(7, 0.06, 0.32, 0.05, col, Vector2.ZERO, 2)
	cyl(6, 0.035, 0.032, 0.12, 0.13, col.lightened(0.08), Vector2(0.1, 0))
	cyl(6, 0.03, 0.028, 0.16, 0.1, col.lightened(0.08), Vector2(-0.09, 0.02))
	ball(Vector3(0, 0.38, 0), Vector3.ONE * 0.035, Color("ff7fa8"), 5, 3)

func pine(col: Color) -> void:
	cyl(4, 0.03, 0.03, 0, 0.07, Color("7a5a4a"))
	cyl(7, 0.16, 0.02, 0.06, 0.2, col)
	cyl(7, 0.11, 0.01, 0.18, 0.18, col.lerp(Color.WHITE, 0.45))

func crystal(col: Color) -> void:
	cyl(5, 0.055, 0.0, 0, 0.32, lamp(col))
	cyl(5, 0.04, 0.0, 0, 0.2, lamp(col.lightened(0.3)), Vector2(0.08, 0.03), 0.5)
	cyl(5, 0.032, 0.0, 0, 0.16, lamp(col), Vector2(-0.07, 0.05), 1.1)

func lamp_post(col: Color) -> void:
	cyl(5, 0.03, 0.03, 0, 0.04, Color("3e3a78"))
	cyl(5, 0.02, 0.02, 0.04, 0.4, Color("56527a"))
	ball(Vector3(0, 0.47, 0), Vector3.ONE * 0.065, lamp(col), 7, 4)

func puff(col: Color) -> void:
	ball(Vector3(0, 0.08, 0), Vector3(0.16, 0.1, 0.14), col, 8, 5)
	ball(Vector3(0.13, 0.06, 0.05), Vector3(0.1, 0.07, 0.09), col, 7, 4)
	ball(Vector3(-0.1, 0.05, -0.04), Vector3(0.08, 0.06, 0.08), col, 7, 4)

static func bird() -> ArrayMesh:
	## A small gull: a V with the wings up at the tips; scale.y flips them for a flap.
	var k := MeshKit.new()
	var dark := Color("f4f6ff")
	for sd in [-1.0, 1.0]:
		var a := Vector3(0, 0, 0.08)
		var b := Vector3(sd * 0.38, 0.14, -0.04)
		var d := Vector3(0, 0, -0.10)
		k.tri(a, b, d, dark, dark, dark)
		k.tri(a, d, b, dark, dark, dark)
	return k.build()

static func wall() -> ArrayMesh:
	var k := MeshKit.new()
	var r := 0.90
	for lay in 3:
		var col := [Color("f2875a"), Color("ffa573"), Color("f2875a")][lay] as Color
		var rr := r - lay * 0.03
		k.loft(ring(6, rr, PI / 6 + lay * 0.03), lay * 0.24, ring(6, rr, PI / 6 + lay * 0.03), lay * 0.24 + 0.23, col, lay == 2, 0.72)
	for i in 6:
		var p := Vector2.from_angle(TAU * i / 6 + PI / 6) * 0.72
		k.block(0.30, 0.30, 0.70, 0.22, Color("ffd9b8"), p, 0.05)
	return k.build()

static func rod() -> ArrayMesh:
	var k := MeshKit.new()
	k.cyl(8, 0.38, 0.26, 0, 0.18, Color("56527a"))
	k.cyl(6, 0.07, 0.05, 0.18, 1.9, Color("c7d4ee"))
	for i in 3: k.cyl(8, 0.16, 0.16, 0.6 + i * 0.4, 0.07, Color("ff9d3d"))
	k.ball(Vector3(0, 2.15, 0), Vector3.ONE * 0.17, lamp(Color("ffe14d")), 8, 6)
	return k.build()

static func yarn() -> ArrayMesh:
	var k := MeshKit.new()
	k.ball(Vector3(0, 0.5, 0), Vector3.ONE * 0.5, Color("ff7fa8"), 12, 9)
	for i in 3:
		var b := Basis(Vector3(1, i * 0.8, 0.4).normalized(), 0.6 + i)
		for s in 18:
			var a := TAU * s / 18
			var p := b * (Vector3(cos(a), 0, sin(a)) * 0.51)
			k.ball(p + Vector3(0, 0.5, 0), Vector3.ONE * 0.07, Color("ffd0df"), 5, 3)
	return k.build()

static func meteor() -> ArrayMesh:
	var k := MeshKit.new()
	k.ball(Vector3.ZERO, Vector3(0.5, 0.46, 0.5), Color("8a5a4a"), 7, 5)
	for p in [Vector3(0.3, 0.2, 0.25), Vector3(-0.25, -0.2, 0.32), Vector3(0.0, 0.35, -0.2)]:
		k.ball(p, Vector3.ONE * 0.16, lamp(Color("ff8a3d")), 6, 4)
	return k.build()

static func orb() -> ArrayMesh:
	var k := MeshKit.new()
	var g := lamp(Color("66ecff"))
	k.cyl(6, 0.02, 0.32, 0, 0.42, g)
	k.cyl(6, 0.32, 0.02, 0.42, 0.42, g)
	return k.build()

static func cable(mask: int, on: bool) -> ArrayMesh:
	var key := "c%d/%s" % [mask, on]
	if _cache.has(key):
		return _cache[key]
	var k := MeshKit.new()
	var road := Color("5b587d")
	var line := lamp(Color("ffe14d")) if on else Color("8f8cb3")
	k.cyl(10, 0.40, 0.38, 0, 0.09, road)
	k.cyl(10, 0.17, 0.15, 0.09, 0.05, line)
	for d in 6:
		if mask & (1 << d):
			var a := -PI / 3 * d
			var dir := Vector2(cos(a), sin(a))
			var side := dir.orthogonal()
			for pass_ in 2:
				var w := 0.24 if pass_ == 0 else 0.07
				var y := 0.0 if pass_ == 0 else 0.09
				var h := 0.085 if pass_ == 0 else 0.035
				var r0 := PackedVector2Array([dir * 0.87 + side * -w, dir * 0.87 + side * w, dir * 0.1 + side * w, dir * 0.1 + side * -w])
				if Geometry2D.is_polygon_clockwise(r0): r0.reverse()
				k.loft(r0, y, r0, y + h, road if pass_ == 0 else line)
	_cache[key] = k.build()
	return _cache[key]

static func cat_part(part: String, coat: Color) -> ArrayMesh:
	var k := MeshKit.new()
	var ink := Color("3a2a3c")
	match part:
		"body":
			k.ball(Vector3(0, 0.95, 0), Vector3(0.62, 0.56, 0.92), coat, 12, 9)
			k.ball(Vector3(0, 0.80, 0.30), Vector3(0.44, 0.42, 0.62), Color("fff3e0"), 10, 7)
			for i in 3: k.ball(Vector3(0, 1.42 - absf(i - 1) * 0.06, -0.35 + i * 0.35), Vector3(0.36, 0.09, 0.08), coat.darkened(0.28), 8, 4)
		"head":
			k.ball(Vector3.ZERO, Vector3(0.66, 0.56, 0.56), coat, 14, 10)
			for s in [-1, 1]:
				k.cyl(4, 0.25, 0.01, 0.32, 0.50, coat.darkened(0.08), Vector2(s * 0.37, 0.0), PI / 4)
				k.ball(Vector3(s * 0.25, 0.06, 0.50), Vector3(0.13, 0.17, 0.07), ink, 9, 7)
				k.ball(Vector3(s * 0.25 + 0.04, 0.13, 0.565), Vector3(0.045, 0.055, 0.02), Color.WHITE, 6, 5)
				k.ball(Vector3(s * 0.12, -0.18, 0.50), Vector3(0.16, 0.12, 0.11), Color("fff3e0"), 8, 6)
				k.ball(Vector3(s * 0.42, -0.12, 0.44), Vector3(0.09, 0.05, 0.04), Color("ff9aa5"), 6, 4)
			k.ball(Vector3(0, -0.08, 0.59), Vector3(0.07, 0.05, 0.05), Color("ff6f80"), 6, 5)
			for i in 3: k.ball(Vector3((i - 1) * 0.16, 0.44, 0.30), Vector3(0.05, 0.08, 0.13), coat.darkened(0.28), 6, 4)
		"leg":
			k.cyl(8, 0.17, 0.19, 0.1, 0.55, coat)
			k.ball(Vector3(0, 0.12, 0.06), Vector3(0.21, 0.13, 0.26), Color("fff3e0"), 8, 5)
		"tail":
			for i in 7: k.ball(Vector3(sin(i * 0.5) * 0.12, i * 0.20, -i * 0.10), Vector3.ONE * (0.17 - i * 0.008), coat if i % 2 == 0 else coat.darkened(0.28), 7, 5)
	return k.build()

static func clock_base(r: float, accent: Color) -> ArrayMesh:
	## The island: a brass pocket watch case holding the city, with rock and gears below.
	var k := MeshKit.new()
	var brass := Color("e9b44c")
	var m := 60
	var rot := PI / 60
	k.loft(ring(m, r + 0.95, rot), -0.95, ring(m, r + 1.05, rot), -0.30, brass, false, 0.62)
	k.loft(ring(m, r + 1.05, rot), -0.30, ring(m, r + 0.92, rot), -0.12, Color("ffd980"), false, 0.95)
	k.loft(ring(m, r + 0.92, rot), -0.12, ring(m, r + 0.22, rot), -0.12, Color("fff1d2"), false, 1.0)
	k.loft(ring(m, r + 0.22, rot), -0.12, ring(m, r + 0.14, rot), -1.6, Color("b98434"), false, 1.0)
	k.loft(ring(m, r * 0.86, rot), -1.45, ring(m, r + 0.95, rot), -0.95, brass.darkened(0.25), false, 0.7)
	k.loft(ring(24, r * 0.70), -2.1, ring(24, r * 0.86), -1.45, accent.darkened(0.45), false, 0.7)
	k.loft(ring(9, r * 0.60, 0.2), -3.0, ring(9, r * 0.72, 0.0), -2.05, Color("7d6a8c"), false, 0.8)
	k.loft(ring(9, r * 0.30, 0.5), -4.3, ring(9, r * 0.60, 0.2), -3.0, Color("6b5a7c"), false, 0.8)
	k.loft(ring(9, 0.05, 0.6), -5.6, ring(9, r * 0.30, 0.5), -4.3, Color("574a6c"), false, 0.8)
	# winding crown at twelve o'clock
	for i in 2:
		var w := 0.9 - i * 0.2
		k.block(w, 0.5, -0.85, 0.72, brass if i == 0 else Color("ffd980"), Vector2(0, -(r + 1.25 + i * 0.42)), 0.08)
	return k.build()

static func gear(teeth: int, r: float, col: Color) -> ArrayMesh:
	var k := MeshKit.new()
	k.cyl(teeth * 2, r, r, 0, 0.3, col)
	for i in teeth:
		var a := TAU * i / teeth
		var o := PackedVector2Array()
		for q in [[-0.09, r * 0.95], [-0.06, r * 1.2], [0.06, r * 1.2], [0.09, r * 0.95]]:
			o.append(Vector2.from_angle(a + q[0]) * q[1])
		if not Geometry2D.is_polygon_clockwise(o): pass
		k.loft(o, 0, o, 0.3, col)
	k.cyl(12, r * 0.4, r * 0.4, 0.3, 0.1, col.darkened(0.3))
	return k.build()
