extends SceneTree
# Studio pictures of the Crown Victoria from every important angle. "lights" as argument turns the strobes on.
func _initialize(): run()
func run():
	var on="lights" in OS.get_cmdline_user_args()
	var world=Node3D.new()
	root.add_child(world)
	DisplayServer.window_set_size(Vector2i(1600,900))
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=ProceduralSkyMaterial.new()
	env.sky.sky_material.ground_bottom_color=Color(.22,.22,.22)
	env.sky.sky_material.ground_horizon_color=Color(.45,.47,.48)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy=.8
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.ssao_enabled=true
	env.glow_enabled=true
	var cam=Camera3D.new()
	cam.environment=env
	cam.fov=34
	cam.near=.05
	world.add_child(cam)
	var sun=DirectionalLight3D.new()
	sun.rotation=Vector3(-.8,.65,0)
	sun.shadow_enabled=true
	sun.light_energy=1.5
	world.add_child(sun)
	var ground=MeshInstance3D.new()
	ground.mesh=PlaneMesh.new()
	ground.mesh.size=Vector2(60,60)
	ground.material_override=StandardMaterial3D.new()
	ground.material_override.albedo_color=Color(.23,.235,.24)
	ground.material_override.roughness=.9
	world.add_child(ground)
	var car=MeshInstance3D.new()
	car.mesh=load("res://vic_near.res")
	world.add_child(car)
	for w in [[-.836,-1.64],[.836,-1.64],[-.836,1.273],[.836,1.273]]:
		var n=MeshInstance3D.new()
		n.mesh=load("res://vic_wheel.res")
		n.position=Vector3(w[0],.352,w[1])
		if w[0]<0: n.rotation.y=PI
		world.add_child(n)
	if on:
		var m=car.mesh.surface_get_material(1)
		m.set_shader_parameter("strobe",Vector4(1,1,1,0))
		m.set_shader_parameter("brake",1.)
	var far=MeshInstance3D.new()
	far.mesh=load("res://vic_far.res")
	far.position=Vector3(9,0,2)
	world.add_child(far)
	for v in [["front",Vector3(-4.3,1.25,-5.6),Vector3(-.1,.66,-.5),34],["nose",Vector3(-.5,.95,-4.9),Vector3(0,.68,-2.4),30],["side",Vector3(-8.6,1.1,-.1),Vector3(0,.72,0),36],["rear",Vector3(-3.9,1.45,5.7),Vector3(0,.68,.7),36],["tail",Vector3(.7,1.05,4.9),Vector3(0,.72,2.4),30],["lamp",Vector3(-1.7,.92,-3.5),Vector3(-.68,.64,-2.4),24],["wheel",Vector3(-2.3,.6,-1.95),Vector3(-.9,.40,-1.62),30],["inside",Vector3(-.40,1.17,.13),Vector3(-.22,1.00,-1.),74],["cabin",Vector3(.45,1.28,.42),Vector3(-.35,.80,-.6),76],["top",Vector3(-3.4,4.2,-4.6),Vector3(0,.7,0),36],["glass",Vector3(-2.7,1.5,-2.2),Vector3(-.2,1.12,-.5),32],["far",Vector3(4.6,1.5,-4.2),Vector3(9,.7,2),34]]:
		cam.fov=v[3]
		cam.look_at_from_position(v[1],v[2])
		for i in 8: await process_frame
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../vic_%s.png"%v[0]))
	print("VIC shown")
	quit()
