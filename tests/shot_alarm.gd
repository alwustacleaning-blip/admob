extends SceneTree
## Checks the danger look: puts fire next to two buildings and renders the alarm.
## tests/gd.sh tests/shot_alarm.gd out.png
func _init() -> void: _go()

func _go() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(540, 1170)
	RenderingServer.render_loop_enabled = false
	var v := CityView.new()
	root.add_child(v)
	var c := Levels.campaign(3)
	var s := Sim.new(c)
	v.setup(s, c.city)
	for i in 30:
		s.step(); s.events.clear(); v.frame(Sim.DT)
	for b in [s.buildings[0], s.buildings[2]]:
		s.fire[b.cell] = 0.6
	v.t = 0.14          # near the top of the alarm pulse
	for i in 3: v.frame(0.0)
	RenderingServer.render_loop_enabled = true
	for i in 4: await process_frame
	root.get_texture().get_image().save_png(a[0])
	quit()
