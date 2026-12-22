extends SceneTree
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
	sun.light_energy=1.5
	var cam=Camera3D.new()
	w.add_child(cam)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("8fa6b8")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c4d4e6")
	env.ambient_light_energy=.5
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	cam.environment=env
	cam.fov=38
	for i in 8:
		var n=Node3D.new()
		w.add_child(n)
		P.dress(n,i)
		n.position=Vector3(-2.6+i*.75,0,0)
		n.rotation.y=.45*sin(i*2.)
		P.gait(n,i*.8,.44 if i%2 else 0.)
	cam.position=Vector3(0,1.2,-5.2)
	cam.look_at(Vector3(0,.95,0))
	for i in 5: await process_frame
	root.get_texture().get_image().save_png("res://../pp_all.png")
	cam.position=Vector3(-1.45,1.6,-1.35)
	cam.look_at(Vector3(-1.45,1.45,0))
	for i in 3: await process_frame
	root.get_texture().get_image().save_png("res://../pp_close.png")
	print("done tris ",P.look(1).torso.surface_get_array_len(0)/3)
	quit()
