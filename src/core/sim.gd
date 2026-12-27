class_name Sim extends RefCounted
## Deterministic simulation of one 60 second round. Has no rendering code, so
## bots and tests can run it headless. The view reads its state and drains `events`.

const DT := 0.05
const ROUND := 60.0
const FAIL_AT := 0.35
const STAR3 := 0.85
const STAR2 := 0.65
const MAX_ENERGY := 10.0
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]
const TYPES := ["home", "tower", "hospital", "plant", "market", "school", "station"]
const BASE_HP := {"home": 80.0, "tower": 110.0, "hospital": 110.0, "plant": 120.0, "market": 90.0, "school": 100.0, "station": 110.0}
const HAZARDS := ["fire", "flood", "meteor", "sand", "shortage", "quake", "storm", "blackout", "cat", "gravity"]
const COST_MOVE := 2.0
const COST_WALL := 2.0
const COST_FIX := 2.0
const SPECIAL_COST := {"fire": 1.0, "flood": 2.0, "meteor": 2.0, "sand": 1.0, "shortage": 1.0, "quake": 1.0, "storm": 2.0, "blackout": 0.0, "cat": 2.0, "gravity": 1.0}

class Building:
	var id: int
	var type: String
	var cell: int
	var hp: float
	var max_hp: float
	var alive := true
	var powered := true
	var lift := 0.0       # anti-gravity: 0 on the ground, 1 about to drop
	var floating := false
	var braced := false
	var need := -1        # shortage: 0 food, 1 water, 2 medicine
	var need_t := 0.0

var cfg: Dictionary
var rng := RandomNumberGenerator.new()
var cells: Array[Vector2i] = []
var index := {}
var nb: Array[PackedInt32Array] = []
var height := PackedInt32Array()
var tree := PackedByteArray()
var occ := PackedInt32Array()
var wall := PackedFloat32Array()
var water := PackedFloat32Array()
var dry := PackedFloat32Array()
var fire := PackedFloat32Array()
var burnt := PackedFloat32Array()
var sand := PackedFloat32Array()
var rod := PackedInt32Array()
var cable := PackedInt32Array()
var solution := PackedInt32Array()
var live := PackedByteArray()
var buildings: Array[Building] = []
var marks: Array[Dictionary] = []   # telegraphed strikes: kind, cell, t, max, group
var cats: Array[Dictionary] = []
var yarns: Array[Dictionary] = []
var orb := {}
var stock := PackedFloat32Array([3, 3, 3])

var time := 0.0
var steps := 0
var energy := 5.0
var regen := 0.75
var sea := -0.5
var wind := 0
var freeze := 0.0
var dome := 0.0
var over := false
var won := false
var revived := false
var orbs := 0
var saves := 0
var lost := 0
var fix_power := 45.0
var events: Array = []
var log_actions: Array = []   # [step, name, args] - enough to replay the round exactly
var haz: Array[Dictionary] = []

func _init(config: Dictionary) -> void:
	cfg = config
	rng.seed = int(cfg.get("seed", 1))
	var perks: Dictionary = cfg.get("perks", {})
	energy = 5.0 + float(perks.get("start", 0.0))
	regen = 0.75 * (1.0 + float(perks.get("regen", 0.0)))
	fix_power = 45.0 * (1.0 + float(perks.get("fix", 0.0)))
	wind = rng.randi() % 6
	_make_board()
	for h in cfg.get("hazards", []):
		haz.append({"k": h[0], "start": float(h[1]), "d": float(h[2]), "next": float(h[1]) + 0.6, "n": 0})
	if has_hazard("blackout"):
		_make_cables()
	for i in cells.size():
		if occ[i] < 0 and cable[i] == 0 and rng.randf() < 0.16:
			tree[i] = 1

func has_hazard(k: String) -> bool:
	for h in cfg.get("hazards", []):
		if h[0] == k:
			return true
	return false

func main_hazard() -> String:
	## The hazard whose special tool is offered: the latest one that has started.
	var k: String = haz[0].k if haz.size() > 0 else ""
	for h in haz:
		if time >= h.start - 0.01:
			k = h.k
	return k

# ---------------------------------------------------------------- board
func _make_board() -> void:
	var r: int = cfg.get("radius", 3)
	for q in range(-r, r + 1):
		for s in range(maxi(-r, -q - r), mini(r, -q + r) + 1):
			index[Vector2i(q, s)] = cells.size()
			cells.append(Vector2i(q, s))
	var n := cells.size()
	for c in cells:
		var a := PackedInt32Array()
		for d in DIRS:
			a.append(index.get(c + d, -1))
		nb.append(a)
	for arr in [height, occ, rod, cable]:
		arr.resize(n)
	for arr in [wall, water, dry, fire, burnt, sand]:
		arr.resize(n)
	tree.resize(n)
	live.resize(n)
	occ.fill(-1)
	var peak := Vector2i(rng.randi_range(-1, 1), rng.randi_range(-1, 1))
	for i in n:
		var h := 2.6 - dist(cells[i], peak) * 0.75 + rng.randf_range(-0.6, 0.6)
		height[i] = clampi(roundi(h), 0, 3)
	var count: int = cfg.get("buildings", 7)
	var order := ["plant", "home", "hospital", "home", "market", "tower", "station", "home", "school", "tower", "home", "home", "tower", "home"]
	var perks: Dictionary = cfg.get("perks", {})
	var hpk: Dictionary = perks.get("hp", {})
	for k in count:
		var spot := _free_spot()
		if spot < 0:
			break
		var b := Building.new()
		b.id = k
		b.type = order[k % order.size()]
		b.cell = spot
		b.max_hp = BASE_HP[b.type] * (1.0 + float(hpk.get(b.type, 0.0)))
		b.hp = b.max_hp
		occ[spot] = k
		buildings.append(b)

func _free_spot() -> int:
	var best := -1
	var best_v := -1e9
	for tries in 7:
		var i := rng.randi() % cells.size()
		if occ[i] >= 0:
			continue
		var near := 0
		for j in nb[i]:
			if j >= 0 and occ[j] >= 0:
				near += 1
		var v := -near * 1.5 + rng.randf()
		if v > best_v:
			best_v = v
			best = i
	if best < 0:
		for i in cells.size():
			if occ[i] < 0:
				return i
	return best

static func dist(a: Vector2i, b: Vector2i) -> int:
	var d := a - b
	return (absi(d.x) + absi(d.y) + absi(d.x + d.y)) / 2

func cdist(a: int, b: int) -> int:
	return dist(cells[a], cells[b])

func bat(i: int) -> Building:
	return buildings[occ[i]] if i >= 0 and occ[i] >= 0 else null

func integrity() -> float:
	var a := 0.0
	var m := 0.0
	for b in buildings:
		a += maxf(b.hp, 0.0)
		m += b.max_hp
	return a / maxf(m, 1.0)

func stars() -> int:
	if not won:
		return 0
	var v := integrity()
	return 3 if v >= STAR3 else (2 if v >= STAR2 else 1)

func score() -> int:
	var s := integrity() * 10000.0 + orbs * 150.0 + saves * 40.0
	if won:
		s += energy * 30.0 + (1500.0 if lost == 0 else 0.0)
	return int(s * float(cfg.get("mult", 1.0)) * (0.8 if revived else 1.0))

# ---------------------------------------------------------------- player actions
func _pay(c: float) -> bool:
	if energy + 0.0001 < c:
		events.append(["no_energy"])
		return false
	energy -= c
	return true

func can_stand(i: int) -> bool:
	return i >= 0 and occ[i] < 0 and wall[i] <= 0.0 and cable[i] == 0 and fire[i] <= 0.0 and rod[i] == 0

func act(name: String, a: int, b := -1) -> bool:
	## Single entry point for every player input, so a round can be replayed.
	if over and name != "revive":
		return false
	var ok := false
	match name:
		"move": ok = _move(a, b)
		"wall": ok = _wall(a)
		"fix": ok = _fix(a)
		"special": ok = _special(a, b)
		"orb": ok = _take_orb(a)
		"boost": ok = _boost(a)
		"revive": ok = _revive()
	if ok:
		log_actions.append([steps, name, a, b])
	return ok

func _move(id: int, to: int) -> bool:
	if id < 0 or id >= buildings.size() or not buildings[id].alive or not can_stand(to):
		return false
	if not _pay(COST_MOVE):
		return false
	var b := buildings[id]
	for m in marks:
		if m.cell == b.cell and m.t < 1.6:
			saves += 1
			events.append(["save", b.id])
			break
	occ[b.cell] = -1
	b.cell = to
	occ[to] = id
	tree[to] = 0
	b.floating = false
	b.lift = 0.0
	events.append(["move", id, to])
	if has_hazard("blackout"):
		_flow()
	return true

func _wall(i: int) -> bool:
	if not can_stand(i):
		return false
	if not _pay(COST_WALL):
		return false
	wall[i] = 100.0
	tree[i] = 0
	water[i] = 0.0
	sand[i] = 0.0
	events.append(["wall", i])
	return true

func _fix(i: int) -> bool:
	var b := bat(i)
	if b == null or b.hp >= b.max_hp - 0.5:
		return false
	if not _pay(COST_FIX):
		return false
	b.hp = minf(b.max_hp, b.hp + fix_power)
	events.append(["fix", b.id])
	return true

func _special(i: int, arg: int) -> bool:
	if i < 0:
		return false
	# With mixed hazards the tap answers whatever is actually on that cell.
	var kinds: Array[String] = []
	var mh := main_hazard()
	if mh != "":
		kinds.append(mh)
	for h in haz:
		if not kinds.has(h.k) and time >= h.start - 0.01:
			kinds.append(h.k)
	for k in kinds:
		if _special_ready(k, i):
			if not _pay(SPECIAL_COST[k]):
				return false
			_do_special(k, i, arg)
			return true
	return false

func _special_ready(k: String, i: int) -> bool:
	var b := bat(i)
	match k:
		"fire": return _any_near(fire, i)
		"flood": return _any_near(water, i)
		"sand": return _any_near(sand, i)
		"meteor":
			for m in marks:
				if m.kind == "meteor" and m.cell == i:
					return true
			return false
		"quake": return b != null and not b.braced
		"storm": return can_stand(i)
		"blackout": return cable[i] != 0
		"shortage": return b != null and b.need >= 0
		"cat": return occ[i] < 0 and wall[i] <= 0.0 and yarns.size() < 3
		"gravity": return b != null and b.floating
	return false

func _any_near(arr: PackedFloat32Array, i: int) -> bool:
	if arr[i] > 0.05:
		return true
	for j in nb[i]:
		if j >= 0 and arr[j] > 0.05:
			return true
	return false

func _do_special(k: String, i: int, arg: int) -> void:
	match k:
		"fire":
			for j in _area(i):
				if fire[j] > 0.0:
					saves += 1
				fire[j] = 0.0
				burnt[j] = 5.0
		"flood":
			for j in _area(i):
				water[j] = 0.0
				dry[j] = 5.0
		"sand":
			for j in _area(i):
				sand[j] = maxf(0.0, sand[j] - (1.2 if j == i else 0.7))
		"meteor":
			for m in marks.duplicate():
				if m.kind == "meteor" and m.cell == i:
					marks.erase(m)
			saves += 1
		"quake":
			bat(i).braced = true
		"storm":
			rod[i] = 2
			tree[i] = 0
		"blackout":
			cable[i] = _rot(cable[i])
			_flow()
		"shortage":
			var b := bat(i)
			if arg == b.need and stock[arg] >= 1.0:
				stock[arg] -= 1.0
				b.need = -1
				b.hp = minf(b.max_hp, b.hp + 8.0)
				saves += 1
			else:
				events.append(["wrong", i])
				return
		"cat":
			yarns.append({"cell": i, "t": 7.0})
			tree[i] = 0
		"gravity":
			var b := bat(i)
			b.floating = false
			b.lift = 0.0
			saves += 1
	events.append(["special", k, i, arg])

func _area(i: int) -> Array[int]:
	var a: Array[int] = [i]
	for j in nb[i]:
		if j >= 0:
			a.append(j)
	return a

func _take_orb(i: int) -> bool:
	if orb.is_empty() or orb.cell != i:
		return false
	orb = {}
	orbs += 1
	energy = minf(MAX_ENERGY, energy + 2.0)
	events.append(["orb", i])
	return true

func _boost(k: int) -> bool:
	match k:
		0: freeze = 6.0
		1: dome = 6.0
		2:
			for b in buildings:
				if b.alive:
					b.hp = minf(b.max_hp, b.hp + b.max_hp * 0.4)
	events.append(["boost", k])
	return true

func _revive() -> bool:
	if revived or won or not over:
		return false
	revived = true
	over = false
	dome = 4.0
	energy = MAX_ENERGY
	for b in buildings:
		b.hp = maxf(b.hp, b.max_hp * 0.65)
		if not b.alive:
			b.alive = true
			if occ[b.cell] >= 0 and occ[b.cell] != b.id or wall[b.cell] > 0.0:
				b.cell = _free_spot()
				wall[b.cell] = 0.0
			occ[b.cell] = b.id
		b.need = -1
	marks.clear()
	fire.fill(0.0)
	water.fill(0.0)
	sand.fill(0.0)
	events.append(["revive"])
	return true

# ---------------------------------------------------------------- stepping
func step() -> void:
	if over:
		return
	steps += 1
	time = steps * DT
	energy = minf(MAX_ENERGY, energy + regen * DT)
	dome = maxf(0.0, dome - DT)
	if freeze > 0.0:
		freeze -= DT
	else:
		for h in haz:
			if time >= h.start:
				_hazard(h)
		_step_marks()
		_step_fields()
	_step_orb()
	if integrity() < FAIL_AT:
		over = true
		events.append(["fail"])
	elif time >= ROUND - 0.001:
		over = true
		won = true
		events.append(["win"])

func hurt(b: Building, amt: float, cause: String) -> void:
	if not b.alive or dome > 0.0 or amt <= 0.0:
		return
	b.hp -= amt
	if amt > 4.0:
		events.append(["hit", b.id, cause])
	if b.hp <= 0.0:
		b.hp = 0.0
		b.alive = false
		occ[b.cell] = -1
		lost += 1
		events.append(["collapse", b.id, b.cell])

func _step_orb() -> void:
	if orb.is_empty():
		if steps % 170 == 90:
			var i := rng.randi() % cells.size()
			if occ[i] < 0 and wall[i] <= 0.0:
				orb = {"cell": i, "t": 5.0}
				events.append(["orb_spawn", i])
	else:
		orb.t -= DT
		if orb.t <= 0.0:
			orb = {}

func ramp() -> float:
	return time / ROUND

func _hazard(h: Dictionary) -> void:
	var d: float = h.d
	match h.k:
		"fire":
			if time >= h.next:
				h.next = time + maxf(3.2, 8.5 - d * 3.0 - ramp() * 2.0)
				_ignite_random()
		"flood":
			# The sea climbs in waves; walls make dikes.
			var t: float = (time - h.start) / maxf(10.0, ROUND - h.start)
			sea = lerpf(-0.2, 1.25 + d * 1.0, t) + sin(time * 0.9) * 0.22
		"sand":
			_sand_flow(d)
			if time >= h.next:
				h.next = time + 15.0
				wind = (wind + rng.randi_range(1, 2)) % 6
				events.append(["wind", wind])
		"meteor":
			if time >= h.next:
				h.next = time + maxf(1.7, 4.6 - d * 1.5 - ramp() * 1.6)
				_mark("meteor", _target_cell(0.75), maxf(2.6, 4.0 - d * 0.5))
		"quake":
			if time >= h.next:
				h.next = time + maxf(3.6, 7.6 - d * 2.6 - ramp())
				var c := _target_cell(0.9)
				var dir := rng.randi() % 3
				h.n += 1
				var warn := maxf(3.0, 4.6 - d * 0.6)
				_mark("quake", c, warn, h.n)
				for s in [dir, dir + 3]:
					var j: int = nb[c][s]
					while j >= 0:
						_mark("quake", j, warn, h.n)
						j = nb[j][s]
				events.append(["warn", "quake"])
		"storm":
			if time >= h.next:
				h.next = time + maxf(2.2, 4.3 - d * 1.0 - ramp() * 0.8)
				h.n += 1
				if h.n % 3 == 0:
					_gust(maxf(2.4, 3.4 - d * 0.4), h.n)
				else:
					_mark("bolt", _target_cell(0.8), maxf(2.0, 3.0 - d * 0.4))
		"blackout":
			if time >= h.next:
				h.next = time + maxf(5.0, 11.0 - d * 3.5)
				if h.n > 0:
					_scramble(1 + int(d))
				h.n += 1
			for b in buildings:
				if b.alive:
					if b.powered:
						b.hp = minf(b.max_hp, b.hp + 0.8 * DT)
					else:
						hurt(b, (1.5 + d * 0.9) * DT, "blackout")
		"shortage":
			for s in 3:
				stock[s] = minf(5.0, stock[s] + 0.22 * DT)
			if time >= h.next:
				h.next = time + maxf(1.3, 3.3 - d * 0.9 - ramp() * 1.0)
				var free := buildings.filter(func(x): return x.alive and x.need < 0)
				if free.size() > 0:
					var b: Building = free[rng.randi() % free.size()]
					b.need = rng.randi() % 3
					b.need_t = maxf(5.0, 9.0 - d * 1.5)
					events.append(["need", b.id])
			for b in buildings:
				if b.alive and b.need >= 0:
					b.need_t -= DT
					if b.need_t <= 0.0:
						b.need = -1
						hurt(b, 42.0, "shortage")
		"cat":
			_step_cats(h, d)
		"gravity":
			if time >= h.next:
				h.next = time + maxf(1.2, 3.2 - d * 0.9 - ramp() * 1.0)
				var still := buildings.filter(func(x): return x.alive and not x.floating)
				if still.size() > 0:
					var b: Building = still[rng.randi() % still.size()]
					b.floating = true
					events.append(["float", b.id])
			for b in buildings:
				if b.alive and b.floating:
					b.lift += DT / maxf(3.6, 6.0 - d * 1.0)
					if b.lift >= 1.0:
						b.floating = false
						b.lift = 0.0
						hurt(b, 48.0, "gravity")

func _target_cell(p_building: float) -> int:
	var al := buildings.filter(func(x): return x.alive)
	if al.size() > 0 and rng.randf() < p_building:
		return al[rng.randi() % al.size()].cell
	return rng.randi() % cells.size()

func _mark(kind: String, cell: int, t: float, group := 0) -> void:
	marks.append({"kind": kind, "cell": cell, "t": t, "max": t, "group": group})

func _step_marks() -> void:
	var due: Array[Dictionary] = []
	for m in marks:
		m.t -= DT
		if m.t <= 0.0:
			due.append(m)
	if due.is_empty():
		return
	var shaken := false
	for m in due:
		marks.erase(m)
		var b := bat(m.cell)
		match m.kind:
			"meteor":
				events.append(["boom", m.cell])
				if wall[m.cell] > 0.0:
					wall[m.cell] = 0.0
					events.append(["wall_break", m.cell])
				else:
					if b != null:
						hurt(b, 62.0, "meteor")
					for j in nb[m.cell]:
						if j >= 0:
							if bat(j) != null:
								hurt(bat(j), 14.0, "meteor")
							wall[j] = maxf(0.0, wall[j] - 50.0)
			"bolt":
				var c: int = m.cell
				for r in cells.size():
					if rod[r] > 0 and cdist(r, c) <= 2:
						rod[r] -= 1
						c = r
						b = null
						saves += 1
						break
				events.append(["bolt", c])
				if b != null:
					hurt(b, 40.0, "storm")
			"gust":
				if b != null:
					hurt(b, 20.0, "storm")
				wall[m.cell] = maxf(0.0, wall[m.cell] - 40.0)
				events.append(["gust", m.cell])
			"quake":
				if not shaken:
					shaken = true
					events.append(["quake"])
				if b != null:
					if b.braced:
						b.braced = false
						saves += 1
						events.append(["save", b.id])
					else:
						hurt(b, 50.0, "quake")
				wall[m.cell] = 0.0

func _gust(warn: float, group: int) -> void:
	## Wind runs down three lanes and stops behind the first wall.
	wind = rng.randi() % 6
	events.append(["warn", "gust"])
	var up := (wind + 3) % 6
	var starts: Array[int] = []
	for i in cells.size():
		if nb[i][up] < 0:
			starts.append(i)
	for k in 3:
		var i: int = starts[rng.randi() % starts.size()]
		starts.erase(i)
		while i >= 0:
			_mark("gust", i, warn, group)
			if wall[i] > 0.0:
				break
			i = nb[i][wind]

func _ignite_random() -> void:
	var cand: Array[int] = []
	for i in cells.size():
		if fire[i] <= 0.0 and burnt[i] <= 0.0 and water[i] <= 0.05 and (tree[i] == 1 or occ[i] >= 0):
			cand.append(i)
	if cand.is_empty():
		return
	var c: int = cand[rng.randi() % cand.size()]
	fire[c] = 0.15
	events.append(["ignite", c])

func _step_fields() -> void:
	var n := cells.size()
	var has_flood := has_hazard("flood")
	var reach := PackedByteArray()
	if has_flood:
		reach.resize(n)
		var stack: Array[int] = []
		for i in n:
			if nb[i].has(-1) and height[i] < sea and wall[i] <= 0.0:
				reach[i] = 1
				stack.append(i)
		while stack.size() > 0:
			var i: int = stack.pop_back()
			for j in nb[i]:
				if j >= 0 and reach[j] == 0 and height[j] < sea and wall[j] <= 0.0:
					reach[j] = 1
					stack.append(j)
	for i in n:
		burnt[i] = maxf(0.0, burnt[i] - DT)
		dry[i] = maxf(0.0, dry[i] - DT)
		if has_flood:
			var want := (sea - height[i]) if reach[i] == 1 and dry[i] <= 0.0 else 0.0
			water[i] = move_toward(water[i], clampf(want, 0.0, 1.4), 0.55 * DT)
			if water[i] > 0.05:
				fire[i] = 0.0
				var b := bat(i)
				if b != null:
					hurt(b, (3.0 + water[i] * 5.0) * DT, "flood")
			if wall[i] > 0.0 and sea > height[i]:
				wall[i] -= 3.2 * DT
				if wall[i] <= 0.0:
					events.append(["wall_break", i])
		if fire[i] > 0.0:
			fire[i] += DT * 0.2
			var b := bat(i)
			if b != null:
				hurt(b, 7.0 * minf(1.0, fire[i]) * DT, "fire")
			if fire[i] > 0.7 and rng.randf() < DT * 0.42:
				var j: int = nb[i][rng.randi() % 6]
				if j >= 0 and fire[j] <= 0.0 and burnt[j] <= 0.0 and wall[j] <= 0.0 and water[j] <= 0.05:
					var fuel := 1.0 if tree[j] == 1 or occ[j] >= 0 else 0.22
					if cable[j] == 0 and rng.randf() < fuel:
						fire[j] = 0.12
						events.append(["ignite", j])
			if fire[i] > 3.2:
				fire[i] = 0.0
				burnt[i] = 14.0
				tree[i] = 0

func _sand_flow(d: float) -> void:
	var up := (wind + 3) % 6
	for s in cells.size():
		if nb[s][up] >= 0:
			continue
		var i := s
		var force := 1.0
		while i >= 0 and force > 0.1:
			if wall[i] > 0.0:
				wall[i] -= (2.2 + d) * DT
				if wall[i] <= 0.0:
					events.append(["wall_break", i])
				break
			sand[i] = minf(1.4, sand[i] + (0.011 + 0.010 * d) * force * DT * (1.8 if occ[i] >= 0 else 1.0))
			force *= 0.86
			i = nb[i][wind]
	for b in buildings:
		if b.alive and sand[b.cell] > 0.25:
			hurt(b, sand[b.cell] * 5.5 * DT, "sand")

func _step_cats(h: Dictionary, d: float) -> void:
	var want := 2 if d >= 1.3 and time > 25.0 else 1
	if cats.size() < want:
		var edge: Array[int] = []
		for i in cells.size():
			if nb[i].has(-1):
				edge.append(i)
		cats.append({"cell": edge[rng.randi() % edge.size()], "prev": -1, "next": time + 1.6, "play": 0.0})
		events.append(["cat", cats.size() - 1])
	for y in yarns.duplicate():
		y.t -= DT
		if y.t <= 0.0:
			yarns.erase(y)
	for c in cats:
		if time < c.next:
			continue
		c.next = time + maxf(0.8, 1.45 - d * 0.28)
		var goal := -1
		var best := 1e9
		for y in yarns:
			var v := cdist(c.cell, y.cell) - 20.0
			if v < best:
				best = v
				goal = y.cell
		if goal < 0:
			for b in buildings:
				if b.alive:
					var v := cdist(c.cell, b.cell) * 1.0 + b.id * 0.01 - (1.5 if b.type == "tower" else 0.0)
					if v < best:
						best = v
						goal = b.cell
		if goal < 0:
			continue
		if goal != c.cell:
			var nxt := -1
			var bd := 1e9
			for j in nb[c.cell]:
				if j >= 0:
					var v := cdist(j, goal) + (0.0 if wall[j] <= 0.0 else 0.6) + (0.3 if occ[j] >= 0 and best < 0.0 else 0.0)
					if v < bd:
						bd = v
						nxt = j
			if wall[nxt] > 0.0:
				wall[nxt] -= 50.0
				events.append(["cat_swat", nxt])
				if wall[nxt] <= 0.0:
					events.append(["wall_break", nxt])
				continue
			c.prev = c.cell
			c.cell = nxt
			events.append(["cat_step", cats.find(c), nxt])
		var b := bat(c.cell)
		if b != null:
			hurt(b, 30.0, "cat")

# ---------------------------------------------------------------- power grid
static func _rot(m: int) -> int:
	return ((m << 1) | (m >> 5)) & 63

func _make_cables() -> void:
	## Grow a tree of cables from the plant to every building, so a full solution
	## always exists, then rotate the pieces.
	var src := -1
	for b in buildings:
		if b.type == "plant":
			src = b.cell
	if src < 0:
		return
	var in_tree := {src: true}
	for b in buildings:
		if b.cell == src:
			continue
		var prev := {b.cell: -1}
		var queue: Array[int] = [b.cell]
		var hit := -1
		while queue.size() > 0 and hit < 0:
			var i: int = queue.pop_front()
			for d in 6:
				var j := nb[i][d]
				if j < 0 or prev.has(j):
					continue
				if in_tree.has(j) and (occ[j] < 0 or j == src):
					if j == src and i == b.cell:
						continue
					prev[j] = i
					hit = j
					break
				if occ[j] >= 0:
					continue
				prev[j] = i
				queue.append(j)
		if hit < 0:
			continue
		var c := hit
		while prev[c] != -1:
			var p: int = prev[c]
			var d := DIRS.find(cells[p] - cells[c])
			cable[c] |= 1 << d
			cable[p] |= 1 << ((d + 3) % 6)
			in_tree[p] = true
			c = p
	for b in buildings:
		cable[b.cell] = 0
	solution = cable.duplicate()
	_flow()
	_scramble(99)

func _scramble(count: int) -> void:
	var c: Array[int] = []
	for i in cells.size():
		if cable[i] != 0 and cable[i] != 63:
			c.append(i)
	for k in mini(count, c.size()):
		var i: int = c[rng.randi() % c.size()]
		c.erase(i)
		if count > 50 and rng.randf() > 0.35 + 0.3 * float(haz[0].d if haz.size() > 0 else 1.0):
			continue
		for r in rng.randi_range(1, 5):
			cable[i] = _rot(cable[i])
		events.append(["scramble", i])
	_flow()

func _flow() -> void:
	live.fill(0)
	var src := -1
	for b in buildings:
		b.powered = false
		if b.type == "plant" and b.alive:
			src = b.cell
			b.powered = true
	if src < 0:
		return
	var stack: Array[int] = []
	for d in 6:
		var j := nb[src][d]
		if j >= 0 and cable[j] & (1 << ((d + 3) % 6)):
			live[j] = 1
			stack.append(j)
	while stack.size() > 0:
		var i: int = stack.pop_back()
		for d in 6:
			if cable[i] & (1 << d) == 0:
				continue
			var j := nb[i][d]
			if j < 0:
				continue
			if occ[j] >= 0:
				buildings[occ[j]].powered = true
			elif live[j] == 0 and cable[j] & (1 << ((d + 3) % 6)):
				live[j] = 1
				stack.append(j)
