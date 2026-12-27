extends Node
## Player progress. JSON on disk, written to a temp file first and kept with a backup,
## so a crash in the middle of a write never loses the city.

signal changed

const PATH := "user://save.json"
const VERSION := 1
const LANGS := {"en": "English", "ar": "العربية", "es": "Español", "hi": "हिन्दी", "pt": "Português", "fr": "Français"}
const BUILD_MIN := [1, 3, 8, 15, 30, 45, 60, 90, 120]
const MAX_LV := 10
const ACH := {"first": ["wins", 1], "stars10": ["", 10], "stars50": ["", 50], "stars150": ["", 150], "perfect": ["perfect", 1], "noloss10": ["noloss", 10],
	"close": ["close", 1], "cat5": ["cats", 5], "orbs50": ["orbs", 50], "moves200": ["moves", 200], "all10": ["", 10], "daily7": ["dailies", 7],
	"weekly": ["weeklies", 1], "duel": ["duels", 1], "up10": ["upgrades", 10], "city5": ["", 1]}

var d := {}
var path := PATH

func _ready() -> void:
	if OS.get_cmdline_user_args().has("--fresh"):
		path = "user://test_save.json"
		DirAccess.remove_absolute(path)
		DirAccess.remove_absolute(path + ".bak")
	load_all()
	apply_language()

static func fresh() -> Dictionary:
	return {"v": VERSION, "coins": 150, "stars": {}, "best": {}, "up": {}, "job": {}, "boosts": [1, 1, 1], "ach": {}, "stats": {}, "beaten": {},
		"daily": {}, "weekly": {"week": 0, "stage": 0, "score": 0}, "event": {}, "gift": 0, "gift_n": 0, "caps": {}, "seen": {}, "last_day": 0,
		"bucket": randi() % 2, "set": {"lang": "", "music": true, "sound": true, "haptics": true, "calm": false, "quality": 0, "analytics": true}}

func load_all() -> void:
	d = fresh()
	for p in [path, path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var j = JSON.parse_string(FileAccess.get_file_as_string(p))
		if j is Dictionary and j.has("v"):
			for k in j:
				if d.get(k) is Dictionary and j[k] is Dictionary:
					(d[k] as Dictionary).merge(j[k], true)
				elif d.has(k) and (d[k] is Array) != (j[k] is Array):
					continue
				else:
					d[k] = j[k]
			return

func store() -> void:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(d))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	DirAccess.rename_absolute(path + ".tmp", path)
	changed.emit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		store()

# ---- language
func apply_language() -> void:
	var l: String = d.set.lang
	if l == "":
		l = OS.get_locale_language()
	TranslationServer.set_locale(l if LANGS.has(l) else "en")

# ---- progress
func coins() -> int: return int(d.coins)

func add_coins(n: int) -> void:
	d.coins = maxi(0, coins() + n)
	store()

func spend(n: int) -> bool:
	if coins() < n:
		return false
	d.coins = coins() - n
	store()
	return true

func stars_of(level: int) -> int: return int(d.stars.get(str(level), 0))

func total_stars() -> int:
	var s := 0
	for k in d.stars: s += int(d.stars[k])
	return s

func city_open(c: int) -> bool:
	return total_stars() >= Levels.CITIES[c].need and (c == 0 or stars_of((c - 1) * Levels.PER_CITY + 4) > 0)

func level_open(n: int) -> bool:
	if n >= Levels.total() or not city_open(n / Levels.PER_CITY):
		return false
	return n % Levels.PER_CITY == 0 or stars_of(n - 1) > 0

func next_level() -> int:
	var last := 0
	for n in Levels.total():
		if level_open(n):
			last = n
			if stars_of(n) == 0:
				return n
	return last

func current_city() -> int:
	return next_level() / Levels.PER_CITY

func upgrades() -> Dictionary:
	var u := {}
	for t in Sim.TYPES: u[t] = int(d.up.get(t, 1))
	return u

func perks() -> Dictionary: return Levels.perks_from(upgrades())

func up_cost(t: String) -> int:
	return int(round(80.0 * pow(1.45, int(d.up.get(t, 1)) - 1) / 5.0)) * 5

func start_upgrade(t: String) -> bool:
	finish_job()
	if not d.job.is_empty() or int(d.up.get(t, 1)) >= MAX_LV or not spend(up_cost(t)):
		return false
	d.job = {"t": t, "end": now() + BUILD_MIN[int(d.up.get(t, 1)) - 1] * 60}
	bump("upgrades")
	store()
	return true

func finish_job(force := false) -> bool:
	if d.job.is_empty() or (not force and now() < int(d.job.end)):
		return false
	var t: String = d.job.t
	d.up[t] = int(d.up.get(t, 1)) + 1
	d.job = {}
	store()
	return true

static func now() -> int: return int(Time.get_unix_time_from_system())
static func today() -> int: return Levels.day_number()
static func week() -> int: return (today() + 3) / 7      # weeks turn on Monday

# ---- limits on optional ads, so the economy and the player both stay healthy
func cap_left(key: String, per_day: int) -> int:
	var c: Dictionary = d.caps.get(key, {})
	return per_day - (int(c.get("n", 0)) if int(c.get("day", 0)) == today() else 0)

func use_cap(key: String) -> void:
	var c: Dictionary = d.caps.get(key, {})
	d.caps[key] = {"day": today(), "n": (int(c.get("n", 0)) if int(c.get("day", 0)) == today() else 0) + 1}
	store()

# ---- statistics and achievements
func bump(k: String, n := 1) -> void:
	d.stats[k] = int(d.stats.get(k, 0)) + n

func ach_progress(id: String) -> Array:
	var goal: int = ACH[id][1]
	var have := 0
	match id:
		"stars10", "stars50", "stars150": have = total_stars()
		"all10": have = d.beaten.size()
		"city5": have = 1 if city_open(4) else 0
		_: have = int(d.stats.get(ACH[id][0], 0))
	return [mini(have, goal), goal]

func check_achievements() -> Array[String]:
	var out: Array[String] = []
	for id in ACH:
		if not d.ach.has(id):
			var p := ach_progress(id)
			if p[0] >= p[1]:
				d.ach[id] = now()
				d.coins = coins() + 100
				out.append(id)
	if out.size() > 0: store()
	return out
