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
const WALLS := {
	"home": [Color("ffe3c2"), Color("ffd0c4"), Color("d6ecff"), Color("e8dcff"), Color("d9f3cf")],
	"tower": [Color("7ec8ff"), Color("b59bff"), Color("6fe0cf")]}
const ROOFS := [Color("ff6f61"), Color("ff9d3d"), Color("4f8dff"), Color("9a68ff"), Color("37b98a")]

static var _cache := {}

## Returns {mesh, face: Vector3 (face centre), size: face width, top: height}
static func building(type: String, variant: int, level: int) -> Dictionary:
	var key := "%s/%d/%d" % [type, variant, level]
	if _cache.has(key):
		return _cache[key]
	var k := MeshKit.new()
	var out := {}
	var tier := clampi((level - 1) / 3, 0, 3)     # looks change at levels 4, 7 and 10
	var up := tier * 0.12
	var gold := Color("ffc93c")
	match type:
		"home":
			var wc: Color = WALLS.home[variant % 5]
			var rc: Color = ROOFS[variant % 5]
			k.block(0.98, 0.86, 0, 0.72 + up, wc)
			k.origin.y = 0.70 + up
			k.roof(0.98, 0.86, 0, 0.46, rc)
			k.origin.y = 0
			k.block(0.17, 0.17, 0.85 + up, 0.42, rc.darkened(0.25), Vector2(0.28, -0.12), 0.03)
			k.side_window(0.492, 0.25, 0.0, 0.26, 0.26)
			k.side_window(-0.492, 0.25, 0.0, 0.26, 0.26)
			if tier >= 1: k.block(0.3, 0.2, 0, 0.2, Color("6fcf78"), Vector2(-0.55, 0.36), 0.05)
			out = {"face": Vector3(0, 0.40 + up * 0.5, 0.435), "size": 0.74, "top": 1.25 + up, "smoke": [Vector3(0.28, 1.30 + up, -0.12)]}
		"tower":
			var tc: Color = WALLS.tower[variant % 3]
			var h := 1.75 + up * 2.2
			k.block(0.92, 0.86, 0, 0.24, tc.darkened(0.3))
			k.block(0.80, 0.74, 0.24, h, tc)
			for i in int(h / 0.3) - 1:
				for s in [-1, 1]:
					k.side_window(s * 0.402, 0.45 + i * 0.3, 0.0, 0.46, 0.15)
				if i >= 3 or i == 0 and false:
					k.window(0, 0.45 + i * 0.3, 0.372, 0.5, 0.15)
			k.block(0.5, 0.46, 0.24 + h, 0.2, tc.lightened(0.25))
			k.cyl(6, 0.03, 0.02, 0.4 + h, 0.42, Color("56527a"))
			k.ball(Vector3(0, 0.86 + h, 0), Vector3.ONE * 0.07, lamp(Color("ff5566")), 6, 4)
			out = {"face": Vector3(0, 0.88, 0.378), "size": 0.72, "top": 2.6 + up * 2.2}
		"hospital":
			k.block(1.12, 0.84, 0, 0.92 + up, Color("fff7f2"))
			k.block(1.18, 0.90, 0.88 + up, 0.12, Color("ff6b7e"))
			k.block(0.52, 0.42, 1.0 + up, 0.34, Color("fff7f2"), Vector2(0, 0.05))
			var red := lamp(Color("ff4a60"))
			k.block(0.10, 0.03, 1.04 + up, 0.26, red, Vector2(0, 0.27), 0.01)
			k.block(0.26, 0.03, 1.12 + up, 0.10, red, Vector2(0, 0.27), 0.01)
			for s in [-1, 1]: k.side_window(s * 0.562, 0.36, 0, 0.42, 0.26, Color("a7e6ff"))
			if tier >= 1: k.cyl(12, 0.2, 0.2, 1.34 + up, 0.04, Color("6fb7ff"))
			out = {"face": Vector3(0, 0.46 + up * 0.5, 0.425), "size": 0.80, "top": 1.45 + up}
		"plant":
			k.block(1.1, 0.80, 0, 0.62, Color("ffd166"))
			k.block(1.14, 0.84, 0.58, 0.10, Color("e8952f"))
			for s in [-1, 1]:
				var at := Vector2(s * 0.29, -0.06)
				k.cyl(10, 0.25, 0.17, 0.66, 0.42 + up, Color("f7f1e6"), at)
				k.cyl(10, 0.17, 0.21, 1.08 + up, 0.24, Color("f7f1e6"), at)
				k.cyl(10, 0.215, 0.215, 1.30 + up, 0.05, Color("ff6f61"), at)
			for s in [-1, 1]: k.side_window(s * 0.552, 0.2, 0, 0.3, 0.2, Color("7af0ff"))
			out = {"face": Vector3(0, 0.35, 0.405), "size": 0.72, "top": 1.45 + up, "steam": [Vector3(-0.29, 1.38 + up, -0.06), Vector3(0.29, 1.38 + up, -0.06)]}
		"market":
			k.block(1.1, 0.78, 0, 0.78 + up, Color("c9f0d8"))
			for i in 6:
				var col := Color("ff7b6b") if i % 2 == 0 else Color("fffaf0")
				var x := -0.5 + i * 0.2
				k.quad(Vector3(x + 0.2, 0.74 + up, 0.60), Vector3(x, 0.74 + up, 0.60), Vector3(x + 0.2, 0.98 + up, 0.30), Vector3(x, 0.98 + up, 0.30), col, col)
			k.block(1.16, 0.5, 0.78 + up, 0.2, Color("37b98a"), Vector2(0, -0.12))
			k.ball(Vector3(-0.25, 1.1 + up, -0.1), Vector3.ONE * 0.17, Color("ff9d3d"), 8, 6)
			k.ball(Vector3(0.08, 1.1 + up, -0.12), Vector3.ONE * 0.17, Color("ff5d6c"), 8, 6)
			k.ball(Vector3(0.36, 1.08 + up, -0.08), Vector3.ONE * 0.14, Color("8fd45e"), 8, 6)
			out = {"face": Vector3(0, 0.36 + up * 0.5, 0.395), "size": 0.74, "top": 1.3 + up}
		"school":
			k.block(1.14, 0.78, 0, 0.80 + up, Color("ffb199"))
			k.origin.y = 0.78 + up
			k.roof(1.14, 0.78, 0, 0.30, Color("5a6bd8"))
			k.origin.y = 0
			k.block(0.34, 0.34, 0.86 + up, 0.46, Color("fff3e0"), Vector2(0, 0.08), 0.05)
			k.cyl(4, 0.30, 0.02, 1.32 + up, 0.30, Color("5a6bd8"), Vector2(0, 0.08), PI / 4)
			k.ball(Vector3(0, 1.13 + up, 0.25), Vector3(0.11, 0.11, 0.03), lamp(Color("fff2b0")), 10, 6)
			for s in [-1, 1]: k.side_window(s * 0.572, 0.3, 0, 0.40, 0.28)
			out = {"face": Vector3(0, 0.40 + up * 0.5, 0.395), "size": 0.76, "top": 1.65 + up}
		_:
			k.block(1.12, 0.82, 0, 0.80 + up, Color("ff7f6e"))
			k.block(1.18, 0.88, 0.76 + up, 0.12, Color("fff3e0"))
			k.block(0.34, 0.34, 0.86 + up, 0.66, Color("ff7f6e"), Vector2(0.30, -0.14), 0.05)
			k.block(0.42, 0.42, 1.50 + up, 0.10, Color("fff3e0"), Vector2(0.30, -0.14), 0.05)
			k.dome(8, 0.15, 1.60 + up, 0.17, lamp(Color("5fb8ff")), Vector2(0.30, -0.14), 3)
			for s in [-1, 1]: k.side_window(s * 0.562, 0.26, 0, 0.40, 0.28)
			out = {"face": Vector3(0, 0.40 + up * 0.5, 0.415), "size": 0.78, "top": 1.75 + up}
	if tier >= 2:
		k.block(1.24, 0.98, 0, 0.09, gold, Vector2.ZERO, 0.12)
	if tier >= 3:
		k.cyl(6, 0.02, 0.02, out.top - 0.1, 0.5, Color("56527a"), Vector2(-0.3, 0))
		k.tri(Vector3(-0.3, out.top + 0.40, 0), Vector3(-0.3, out.top + 0.18, 0), Vector3(-0.66, out.top + 0.29, 0), gold, gold, gold)
		k.tri(Vector3(-0.3, out.top + 0.40, 0), Vector3(-0.66, out.top + 0.29, 0), Vector3(-0.3, out.top + 0.18, 0), gold, gold, gold)
	out["mesh"] = k.build()
	_cache[key] = out
	return out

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
			k.cyl(6, 0.12, 0.10, 0, 0.62, Color("4faf74"), Vector2(-0.1, 0))
			k.dome(6, 0.10, 0.62, 0.1, Color("4faf74"), Vector2(-0.1, 0), 2)
			k.cyl(6, 0.07, 0.07, 0.28, 0.3, Color("5cc184"), Vector2(0.14, 0))
			k.ball(Vector3(-0.1, 0.76, 0), Vector3.ONE * 0.08, Color("ff7fa8"), 6, 4)
			k.ball(Vector3(0.36, 0.1, 0.3), Vector3(0.17, 0.12, 0.14), Color("d8925a"), 6, 4)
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
