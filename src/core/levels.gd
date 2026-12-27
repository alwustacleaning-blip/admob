class_name Levels extends RefCounted
## Campaign, daily, weekly, seasonal and friend-code round definitions.

const PER_CITY := 10
const CITIES := [
	{"id": "verdia", "need": 0, "haz": ["fire", "flood", "meteor"]},
	{"id": "ambara", "need": 12, "haz": ["sand", "shortage", "quake"]},
	{"id": "nordhaven", "need": 28, "haz": ["storm", "blackout", "flood"]},
	{"id": "neonix", "need": 48, "haz": ["cat", "meteor", "blackout"]},
	{"id": "aeropolis", "need": 70, "haz": ["gravity", "cat", "storm"]},
]
# Hazard order inside a city: each is taught alone, then they mix.
const PLAN := [[0], [0], [1], [0], [1], [2], [1], [2], [0, 1], [2, 0]]
const SEASONS := ["winter", "spring", "summer", "autumn"]

static func total() -> int:
	return CITIES.size() * PER_CITY

static func campaign(n: int, perks := {}) -> Dictionary:
	var city := n / PER_CITY
	var k := n % PER_CITY
	var c: Dictionary = CITIES[city]
	var d := clampf(0.22 + city * 0.13 + k * 0.075, 0.2, 1.6)
	var hs := []
	var plan: Array = PLAN[k]
	# Two-disaster levels: both are milder, and the second joins only for the last 20 seconds.
	for j in plan.size():
		var dd := d if plan.size() == 1 else d * 0.42
		hs.append([c.haz[plan[j]], 2.0 if j == 0 else 40.0, dd])
	return {"mode": "campaign", "level": n, "city": city, "seed": 1000 + n * 37, "radius": 3 if city == 0 or k < 4 else 4,
		"buildings": clampi(6 + city / 2 + k / 3, 6, 11), "hazards": hs, "mult": 1.0 + n * 0.02, "perks": perks}

static func day_number(unix := -1.0) -> int:
	return int((Time.get_unix_time_from_system() if unix < 0.0 else unix) / 86400.0)

static func season(month: int) -> int:
	return (month % 12) / 3

static func from_seed(sd: int, d: float, mode: String, city := -1) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var a := r.randi() % Sim.HAZARDS.size()
	var b := (a + r.randi_range(1, Sim.HAZARDS.size() - 1)) % Sim.HAZARDS.size()
	var c := city if city >= 0 else r.randi() % CITIES.size()
	return {"mode": mode, "city": c, "seed": sd, "radius": 4, "buildings": 9,
		"hazards": [[Sim.HAZARDS[a], 2.0, d], [Sim.HAZARDS[b], 27.0, d * 0.8]], "mult": 1.0, "perks": {}}

static func daily(day: int) -> Dictionary:
	# No perks: everyone in the world plays the same round on equal terms.
	var c := from_seed(day * 7717 + 11, 0.75, "daily")
	c["day"] = day
	return c

static func weekly(week: int, stage: int) -> Dictionary:
	var c := from_seed(week * 90001 + stage * 13, 0.7 + stage * 0.25, "weekly")
	c["week"] = week
	c["stage"] = stage
	return c

static func event(year: int, month: int, stage: int, perks := {}) -> Dictionary:
	var s := season(month)
	var signature: String = ["storm", "flood", "sand", "fire"][s]
	var c := from_seed(year * 100 + s * 10 + stage, 0.45 + stage * 0.13, "event", [2, 0, 1, 0][s])
	c.hazards[0][0] = signature
	if c.hazards[1][0] == signature:
		c.hazards[1][0] = "cat"
	c["stage"] = stage
	c["season"] = s
	c.perks = perks
	return c

# ---- friend codes: seed + difficulty + score to beat, so no server is needed
const ALPHA := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"

static func _check(v: int) -> int:
	var c := 9
	for i in 9:
		c = (c * 5 + ((v >> (i * 5)) & 31) + 3) & 31      # odd factor: any single typo changes it
	return c

static func encode(sd: int, d10: int, score: int) -> String:
	var v := (sd & 0xFFFFF) | ((d10 & 31) << 20) | ((mini(score, 0xFFFFF)) << 25)
	var out := ALPHA[_check(v)]
	for i in 9:
		out += ALPHA[(v >> (i * 5)) & 31]
	return out.substr(0, 5) + "-" + out.substr(5)

static func decode(code: String) -> Dictionary:
	var t := code.to_upper().replace("-", "").replace(" ", "")
	if t.length() != 10:
		return {}
	var v := 0
	for i in 9:
		var k := ALPHA.find(t[i + 1])
		if k < 0:
			return {}
		v |= k << (i * 5)
	if ALPHA[_check(v)] != t[0]:
		return {}
	var d10 := (v >> 20) & 31
	if d10 < 2 or d10 > 16:
		return {}
	var c := from_seed(v & 0xFFFFF, d10 / 10.0, "friend")
	c["target"] = v >> 25
	c["d10"] = d10
	return c

static func perks_from(up: Dictionary) -> Dictionary:
	## Upgrades of the player's own city -> bonuses inside campaign rounds.
	var hp := {}
	for t in Sim.TYPES:
		hp[t] = 0.06 * int(up.get(t, 1) - 1)
	return {"hp": hp, "regen": 0.03 * (int(up.get("plant", 1)) - 1), "fix": 0.06 * (int(up.get("hospital", 1)) - 1),
		"start": 0.4 * (int(up.get("station", 1)) - 1)}
