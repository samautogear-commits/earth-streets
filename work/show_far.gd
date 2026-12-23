extends SceneTree
# All 36 looks at 20 m and 45 m through a long lens, where the cloth detail is skipped. Black specks would show here.
func _initialize(): run()
func run():
	await process_frame
	var P=load("res://people.gd")
	var w=Node3D.new()
	root.add_child(w)
	var sun=DirectionalLight3D.new()
	w.add_child(sun)
	sun.rotation=Vector3(-.8,2.6,0)
	sun.shadow_enabled=true
	var cam=Camera3D.new()
	w.add_child(cam)
	cam.environment=Environment.new()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color("8fa6b8")
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("c4d4e6")
	DisplayServer.window_set_size(Vector2i(1600,900))
	for i in 36:
		var n=Node3D.new()
		w.add_child(n)
		P.dress(n,i)
		n.position=Vector3((i%12-5.5)*.9,-2.*(i/12),0)
		n.rotation.y=i*.9
		P.gait(n,i*.8,.42)
	for d in [20.,45.]:
		cam.position=Vector3(0,-1.,-d)
		cam.look_at(Vector3(0,-1.1,0))
		cam.fov=rad_to_deg(2.*atan(3.2/d))
		for i in 8: await process_frame
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../far_%d.png"%d))
	quit()
