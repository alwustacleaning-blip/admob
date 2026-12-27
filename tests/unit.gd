extends SceneTree
## Logic tests. godot --headless -s tests/unit.gd -- --fresh
var fails := 0
var count := 0
func ok(c: bool, what: String) -> void:
	count += 1
	if not c:
		fails += 1
		print("  FAIL ", what)
func _init() -> void: _go()

func bot_round(cfg: Dictionary, gap := 0.9) -> Sim:
	var s := Sim.new(cfg)
	var b := Bot.new(gap, 0.9)
	while not s.over:
		s.step()
		b.tick(s)
		s.events.clear()
	return s

func replay(cfg: Dictionary, log_: Array) -> Sim:
	var s := Sim.new(cfg)
	var k := 0
	while true:
		if s.over:
			if k < log_.size() and log_[k][1] == "revive":
				s.act("revive", 0); k += 1
			else: break
		s.step()
		while k < log_.size() and log_[k][0] <= s.steps and log_[k][1] != "revive":
			s.act(log_[k][1], log_[k][2], log_[k][3]); k += 1
	return s

func _go() -> void:
	await process_frame
	# --- same input gives the same round, for every hazard
	for h in Sim.HAZARDS:
		var cfg := {"seed": 321, "radius": 4, "buildings": 9, "hazards": [[h, 2.0, 1.0]], "city": 0}
		var a := bot_round(cfg)
		var b := replay(cfg, a.log_actions)
		ok(a.score() == b.score() and a.steps == b.steps, "replay is identical: " + h)
		ok(a.integrity() <= 1.0 and a.integrity() >= 0.0, "integrity in range: " + h)
	# --- random mashing never breaks the board (all hazards at once)
	var rng := RandomNumberGenerator.new()
	for sd in 25:
		rng.seed = sd
		var hs := []
		for h in Sim.HAZARDS: hs.append([h, 1.0, 0.5])
		var s := Sim.new({"seed": sd, "radius": 3 + sd % 2, "buildings": 11, "hazards": hs})
		while not s.over:
			s.step()
			if s.steps % 3 == 0:
				s.act(["move", "wall", "fix", "special", "orb", "boost"][rng.randi() % 6], rng.randi_range(-1, 62) % s.cells.size(), rng.randi_range(-1, s.cells.size() - 1))
			var used := {}
			for b in s.buildings:
				if b.alive:
					if used.has(b.cell) or s.occ[b.cell] != b.id or s.wall[b.cell] > 0.0 or b.hp <= 0.0 or b.hp > b.max_hp + 0.01:
						ok(false, "board consistent seed %d step %d" % [sd, s.steps]); s.over = true; break
					used[b.cell] = true
			if s.energy < -0.01 or s.energy > 10.01: ok(false, "energy range"); break
			if s.over and not s.won and not s.revived:
				ok(s.act("revive", 0), "revive works")
				ok(s.integrity() > Sim.FAIL_AT, "revive gives a real chance")
				ok(not s.act("revive", 0), "no second revive")
		s.events.clear()
	ok(true, "mash")
	# --- blackout boards can always be solved
	for sd in 300:
		var s := Sim.new({"seed": sd * 13, "radius": 3 + sd % 2, "buildings": 9, "hazards": [["blackout", 2.0, 1.0]]})
		s.cable = s.solution.duplicate()
		s._flow()
		var lit := 0
		for b in s.buildings: lit += int(b.powered)
		ok(lit == s.buildings.size(), "blackout solvable seed %d lit %d" % [sd, lit])
	# --- friend codes
	for i in 300:
		var sd := rng.randi() & 0xFFFFF
		var sc := rng.randi_range(0, 30000)
		var c := Levels.decode(Levels.encode(sd, 7, sc))
		ok(not c.is_empty() and c.seed == sd and c.target == sc, "code round trip")
	var good := Levels.encode(12345, 7, 9000)
	var bad := 0
	for i in good.length():
		if good[i] == "-": continue
		var t := good.substr(0, i) + ("Z" if good[i] != "Z" else "Y") + good.substr(i + 1)
		if Levels.decode(t).is_empty(): bad += 1
	ok(bad == 10, "typos are rejected (%d/10)" % bad)
	ok(Levels.decode("").is_empty() and Levels.decode("hello").is_empty() and Levels.decode("مرحبا-hello").is_empty(), "garbage codes")
	ok(not Levels.decode(" " + good.to_lower() + " ").is_empty(), "codes ignore case and spaces")
	# --- every campaign, daily and event definition builds
	for n in Levels.total(): ok(Sim.new(Levels.campaign(n)).buildings.size() >= 6, "level %d" % n)
	for d in 400:
		var c := Levels.daily(20000 + d)
		ok(c.hazards[0][0] != c.hazards[1][0] and Sim.new(c).cells.size() == 61, "daily %d" % d)
	ok(str(Levels.daily(5)) == str(Levels.daily(5)), "daily is stable")
	for mo in range(1, 13):
		for st in 7: ok(Levels.event(2027, mo, st).hazards.size() == 2, "event")
	# --- save file
	var S = root.get_node("Save")
	S.path = "user://unit_save.json"
	for f in [S.path, S.path + ".bak"]: DirAccess.remove_absolute(f)
	S.load_all()
	ok(S.coins() == 150, "new player")
	S.d.stars["0"] = 3
	S.add_coins(1000)
	S.store()
	S.load_all()
	ok(S.coins() == 1150 and S.stars_of(0) == 3, "save and load")
	var f := FileAccess.open(S.path, FileAccess.WRITE)
	f.store_string("{\"v\":1,\"coi"); f.close()
	S.load_all()
	ok(S.coins() == 1150, "broken save falls back to backup")
	ok(S.level_open(1) and not S.level_open(2) and not S.city_open(1), "unlock rules")
	ok(S.start_upgrade("home") and S.coins() == 1070 and not S.start_upgrade("plant"), "one builder")
	ok(not S.finish_job() and S.finish_job(true) and int(S.d.up.home) == 2, "upgrade finishes")
	ok(not S.spend(999999) and S.coins() == 1070, "cannot overspend")
	for k in 5: S.use_cap("coins")
	ok(S.cap_left("coins", 5) == 0, "daily ad limit")
	for n in 50: S.d.stars[str(n)] = 3
	ok(S.total_stars() == 150 and S.city_open(4), "all stars reachable")
	# --- translations: every key in every language
	for lang in ["ar", "es", "hi", "pt", "fr"]:
		var tr_: Translation = load("res://assets/i18n/text.%s.translation" % lang)
		var en: Translation = load("res://assets/i18n/text.en.translation")
		for k in ["APP", "HOW_cat", "SHARE_TEXT", "A_city5", "SEASON_3"]:
			ok(tr_.get_message(k) != "" and tr_.get_message(k) != k, "%s has %s" % [lang, k])
	print("%d checks, %d failed" % [count, fails])
	quit(1 if fails else 0)
