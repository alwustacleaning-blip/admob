extends SceneTree
## Renders every building type for one city style, at a low and a high upgrade level.
## tests/gd.sh tests/bldg_sheet.gd <style> <out.png>
func _init() -> void: _go()

func _go() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var style := int(a[0])
	var vp := SubViewport.new()
	vp.size = Vector2i(1800, 760)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var th: Dictionary = Themes.T[style]
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(th.sky[1])
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(th.amb)
	e.ambient_light_energy = 0.62
	we.environment = e
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.95, 0.5, 0)
	sun.light_energy = 1.05 if style != 3 else 0.8
	sun.light_color = Color(th.sun)
	sun.shadow_enabled = true
	vp.add_child(sun)
	var cv := CityView.new()
	cv.th = th
	cv.theme_id = style
	var types := ["home", "home", "tower", "tower", "hospital", "plant", "market", "school", "station"]
	for row in 2:
		for i in types.size():
			var lvl := 1 if row == 0 else 10
			var d := MeshKit.building(types[i], i % 2 if i < 4 else 0, lvl, style)
			var m := MeshInstance3D.new()
			m.mesh = d.mesh
			var mat := CityView.toy()
			cv.real(mat)
			m.material_override = mat
			m.position = Vector3((i - 4) * 1.55, 0, row * -2.6)
			vp.add_child(m)
			var g := MeshInstance3D.new()
			var gm := CylinderMesh.new()
			gm.top_radius = 0.72
			gm.bottom_radius = 0.72
			gm.height = 0.1
			gm.radial_segments = 6
			g.mesh = gm
			var gmat := StandardMaterial3D.new()
			gmat.albedo_color = Color(th.ground[0])
			g.material_override = gmat
			g.position = m.position + Vector3(0, -0.05, 0)
			vp.add_child(g)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.fov = 30
	cam.position = Vector3(0, 7.2, 9.2)
	cam.look_at(Vector3(0, 0.4, -1.3))
	RenderingServer.render_loop_enabled = true
	for i in 6: await process_frame
	vp.get_texture().get_image().save_png(a[1])
	quit()
