extends SceneTree
## Compiles every script. Exits 1 on the first broken one.
func _init() -> void:
	_go()

func _go() -> void:
	await process_frame     # autoloads exist from here on
	var bad := 0
	for d in ["core", "auto", "view", "ui"]:
		for f in DirAccess.get_files_at("res://src/" + d):
			if f.ends_with(".gd"):
				var s: GDScript = load("res://src/%s/%s" % [d, f])
				if s == null or not s.can_instantiate(): bad += 1; print("BROKEN ", f)
	print("parse ok" if bad == 0 else "parse failed")
	quit(bad)
