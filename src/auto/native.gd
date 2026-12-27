extends Node
## The only door to Google services. On a phone it talks to the Kotlin plugin
## (android_plugin/). Anywhere else ads are simulated and the rest is a no-op,
## so the whole game can be played and tested without accounts or network.

signal ad_finished(earned: bool)
signal clip_ready(path: String)

const NAME := "SixtyBridge"
var _p: Object = null
var _wait: Callable
var _shown_at := 0
var log_events: Array = []       # last events, read by the tests
var sim_ads := true

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if Engine.has_singleton(NAME):
		_p = Engine.get_singleton(NAME)
		_p.connect("rewarded_result", _on_reward)
		_p.connect("clip_encoded", func(path: String): clip_ready.emit(path))
		_p.initialize(bool(Save.d.set.analytics))
	var today: int = Save.today()
	if int(Save.d.last_day) != today:
		Save.d.last_day = today
		Save.bump("days")
	set_prop("ad_bucket", "AB"[int(Save.d.bucket)])
	track("app_open", {"days_played": int(Save.d.stats.get("days", 1)), "stars": Save.total_stars()})

func on_phone() -> bool: return _p != null

# ---- analytics (never sends names, codes or anything the player typed)
func track(ev: String, params := {}) -> void:
	if not Save.d.set.analytics:
		return
	log_events.append([ev, params])
	if log_events.size() > 200: log_events.pop_front()
	if _p: _p.logEvent(ev, JSON.stringify(params))

func set_prop(k: String, v: String) -> void:
	if _p and Save.d.set.analytics: _p.setUserProperty(k, v)

func set_analytics(on: bool) -> void:
	if _p: _p.setAnalyticsEnabled(on)

# ---- rewarded ads: always started by the player, reward only when earned
func retry_if_offline() -> void:
	if _p: _p.retryIfOffline()

func ad_ready() -> bool:
	return bool(_p.isRewardedReady()) if _p else sim_ads

func rewarded(placement: String, done: Callable) -> void:
	track("ad_offer_accept", {"placement": placement})
	if not ad_ready():
		track("ad_unavailable", {"placement": placement})
		done.call(false)
		return
	_wait = done
	_shown_at = Time.get_ticks_msec()
	if _p:
		AudioServer.set_bus_mute(0, true)
		_p.showRewarded(placement)
	else:
		get_tree().create_timer(0.4, true).timeout.connect(_on_reward.bind(true, placement))

func _on_reward(earned: bool, placement: String) -> void:
	AudioServer.set_bus_mute(0, false)
	track("ad_result", {"placement": placement, "earned": int(earned), "seconds": (Time.get_ticks_msec() - _shown_at) / 1000})
	var cb := _wait
	_wait = Callable()
	if cb.is_valid(): cb.call(earned)
	ad_finished.emit(earned)

func privacy_options_needed() -> bool: return bool(_p.privacyOptionsRequired()) if _p else false
func show_privacy_options() -> void:
	if _p: _p.showPrivacyOptions()

# ---- Play Games
func games_ready() -> bool: return bool(_p.gamesSignedIn()) if _p else false
func games_sign_in() -> void:
	if _p: _p.gamesSignIn()
func submit(board: String, score: int) -> void:
	if _p: _p.submitScore(board, score)
func show_boards() -> void:
	if _p: _p.showLeaderboards()
func achievement(id: String) -> void:
	if _p: _p.unlockAchievement(id)

# ---- sharing
func share(text: String, file := "") -> void:
	if _p: _p.share(text, ProjectSettings.globalize_path(file) if file != "" else "")
	else: DisplayServer.clipboard_set(text)

func clip_begin(path: String, w: int, h: int, fps: int) -> bool:
	return bool(_p.clipBegin(ProjectSettings.globalize_path(path), w, h, fps)) if _p else false
func clip_frame(rgba: PackedByteArray) -> void: _p.clipFrame(rgba)
func clip_end() -> void: _p.clipEnd()
