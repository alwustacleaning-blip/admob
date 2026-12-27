class_name Bot extends RefCounted
## A simple player. Used to balance levels, to run soak tests and to record trailers.

var gap: float        # seconds between actions; ~1.0 is a casual player
var next := 1.0
var skill: float      # chance to notice the best action

func _init(gap_ := 1.0, skill_ := 0.9) -> void:
	gap = gap_
	skill = skill_

func tick(s: Sim) -> Array:
	if s.time < next or s.over:
		return []
	next = s.time + gap
	if s.rng != null and hash(s.steps * 7919 + int(s.cfg.get("seed", 0))) % 1000 > skill * 1000.0:
		return []
	for a in _ideas(s):
		if s.act(a[0], a[1], a[2] if a.size() > 2 else -1):
			return a
	return []

func _safe(s: Sim, exclude := {}) -> int:
	var best := -1
	var bv := -1e9
	for i in s.cells.size():
		if not s.can_stand(i) or exclude.has(i):
			continue
		var v := s.height[i] * (2.0 if s.has_hazard("flood") else 0.1) - s.water[i] * 5.0 - s.sand[i] * 2.0
		for j in s.nb[i]:
			if j >= 0 and s.fire[j] > 0.0:
				v -= 2.0
		if v > bv:
			bv = v
			best = i
	return best

func _ideas(s: Sim) -> Array:
	var out := []
	if not s.orb.is_empty():
		out.append(["orb", s.orb.cell])
	var danger := {}
	for m in s.marks:
		danger[m.cell] = true
	for h in s.haz:
		if s.time < h.start:
			continue
		match h.k:
			"fire":
				var best := -1
				var bn := 0.0
				for i in s.cells.size():
					var c := 0.0
					for j in s._area(i):
						if s.fire[j] > 0.0:
							c += 1.0 + (1.0 if s.occ[j] >= 0 else 0.0)
					if c > bn:
						bn = c
						best = i
				if best >= 0:
					out.append(["special", best])
			"flood":
				for b in s.buildings:
					if b.alive and s.water[b.cell] > 0.02:
						var t := _safe(s)
						if t >= 0 and s.height[t] > s.height[b.cell]:
							out.append(["move", b.id, t])
						out.append(["special", b.cell])
			"sand":
				var w := -1
				var wv := 0.3
				for b in s.buildings:
					if b.alive and s.sand[b.cell] > wv:
						wv = s.sand[b.cell]
						w = b.cell
				if w >= 0:
					out.append(["special", w])
			"meteor":
				for m in s.marks:
					if m.kind == "meteor" and s.occ[m.cell] >= 0:
						out.append(["special", m.cell])
			"quake":
				for m in s.marks:
					if m.kind == "quake" and s.occ[m.cell] >= 0 and not s.bat(m.cell).braced:
						out.append(["special", m.cell])
			"storm":
				for m in s.marks:
					if s.occ[m.cell] < 0:
						continue
					if m.kind == "gust" or m.kind == "bolt":
						var t := _safe(s, danger)
						if t >= 0:
							out.append(["move", s.occ[m.cell], t])
			"blackout":
				var a := _cable_idea(s)
				if a >= 0:
					out.append(["special", a])
			"shortage":
				var b0: Sim.Building = null
				for b in s.buildings:
					if b.alive and b.need >= 0 and s.stock[b.need] >= 1.0 and (b0 == null or b.need_t < b0.need_t):
						b0 = b
				if b0 != null:
					out.append(["special", b0.cell, b0.need])
			"cat":
				if s.yarns.is_empty() and s.cats.size() > 0:
					var far := -1
					var fv := -1.0
					for i in s.cells.size():
						if s.occ[i] >= 0 or s.wall[i] > 0.0:
							continue
						var v := 9.0
						for b in s.buildings:
							if b.alive:
								v = minf(v, s.cdist(i, b.cell))
						v -= s.cdist(i, s.cats[0].cell) * 0.2
						if v > fv:
							fv = v
							far = i
					if far >= 0:
						out.append(["special", far])
			"gravity":
				var g: Sim.Building = null
				for b in s.buildings:
					if b.alive and b.floating and (g == null or b.lift > g.lift):
						g = b
				if g != null:
					out.append(["special", g.cell])
	if s.energy >= 4.0:
		var low: Sim.Building = null
		for b in s.buildings:
			if b.alive and b.hp < b.max_hp * 0.7 and (low == null or b.hp < low.hp):
				low = b
		if low != null:
			out.append(["fix", low.cell])
	return out

func _cable_idea(s: Sim) -> int:
	## Turn the cable whose rotation gives power to the most cells.
	var best := -1
	var bv := _lit(s)
	for i in s.cells.size():
		if s.cable[i] == 0 or s.cable[i] == 63:
			continue
		var keep := s.cable[i]
		var m := keep
		for r in 5:
			m = Sim._rot(m)
			s.cable[i] = m
			s._flow()
			var v := _lit(s)
			if v > bv:
				bv = v
				best = i
		s.cable[i] = keep
	s._flow()
	return best

func _lit(s: Sim) -> float:
	var v := 0.0
	for b in s.buildings:
		if b.powered:
			v += 3.0
	for l in s.live:
		v += l
	return v
