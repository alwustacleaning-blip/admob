extends SceneTree
## godot --headless -s tests/balance.gd -- [from] [to]   -> idle vs bot per level
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var from := int(a[0]) if a.size() > 0 else 0
	var to := int(a[1]) if a.size() > 1 else Levels.total()
	for n in range(from, to):
		var row := []
		for mode in 3:
			var acc := 0.0
			var st := 0
			for v in 4:
				var c := Levels.campaign(n)
				c.seed += v * 1000
				var s := Sim.new(c)
				var bot: Bot = null if mode == 0 else (Bot.new(1.7, 0.7) if mode == 1 else Bot.new(0.8, 0.97))
				while not s.over:
					s.step()
					s.events.clear()
					if bot: bot.tick(s)
				acc += s.integrity()
				st += s.stars()
			row.append("%.2f/%.1f*" % [acc / 4, st / 4.0])
		var c2 := Levels.campaign(n)
		print("%2d %-28s idle %s casual %s good %s" % [n + 1, str(c2.hazards.map(func(h): return h[0] + ":%.2f" % h[2])), row[0], row[1], row[2]])
	quit()
