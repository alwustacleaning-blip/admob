extends SceneTree
## Visual check of the city view: tests/gd.sh tests/shot_view.gd level time out.png [level time out ...]
func _init() -> void:
	_go()

func _go() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(540, 1170)
	for k in range(0, a.size(), 3):
		# drawing is off until the last frames: there is no GPU on the test machine
		RenderingServer.render_loop_enabled = false
		var v := CityView.new()
		root.add_child(v)
		var c := Levels.campaign(int(a[k]))
		var s := Sim.new(c)
		v.setup(s, c.city)
		var bot := Bot.new(1.5, 0.75)
		var end := float(a[k + 1])
		while s.time < end and not s.over:
			s.step()
			bot.tick(s)
			var ev := s.events.duplicate()
			s.events.clear()
			for e in ev:
				if s.time > end - 0.6: v.on_event(e)
			v.frame(Sim.DT)
		RenderingServer.render_loop_enabled = true
		for i in 4: await process_frame
		root.get_texture().get_image().save_png(a[k + 2])
		print(a[k + 2], " integrity ", s.integrity())
		v.free()
	quit()
