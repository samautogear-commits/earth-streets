extends SceneTree
# Menu pictures of the Crown Victoria: a studio shot with a dark backdrop, saved into the game folder.
func _initialize(): run()
func run():
	var view=SubViewport.new()
	view.size=Vector2i(1520,880)
	view.own_world_3d=true
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(.085,.10,.115)
	env.sky=Sky.new()
	env.sky.sky_material=ProceduralSkyMaterial.new()
	env.sky.sky_material.sky_top_color=Color(.55,.62,.70)
	env.sky.sky_material.sky_horizon_color=Color(.95,.97,1.)
	env.sky.sky_material.ground_bottom_color=Color(.04,.045,.05)
	env.sky.sky_material.ground_horizon_color=Color(.16,.18,.20)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy=1.1
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=1.25
	env.ssao_enabled=true
	env.glow_enabled=true
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_light_color=Color(.085,.10,.115)
	env.fog_depth_begin=9.
	env.fog_depth_end=17.
	env.fog_sky_affect=0.
	var cam=Camera3D.new()
	cam.environment=env
	cam.near=.05
	view.add_child(cam)
	for l in [[Vector3(-.75,.35,0),2.2],[Vector3(-.5,-2.2,0),1.1],[Vector3(-.35,-.9,0),1.3]]:
		var sun=DirectionalLight3D.new()
		sun.rotation=l[0]
		sun.light_energy=l[1]
		sun.shadow_enabled=l[1]>2.
		view.add_child(sun)
	var ground=MeshInstance3D.new()
	ground.mesh=PlaneMesh.new()
	ground.mesh.size=Vector2(60,60)
	ground.material_override=StandardMaterial3D.new()
	ground.material_override.albedo_color=Color(.028,.032,.036)
	ground.material_override.roughness=.35
	view.add_child(ground)
	var car=MeshInstance3D.new()
	car.mesh=load("res://vic_near.res")
	view.add_child(car)
	for w in [[-.836,-1.64],[.836,-1.64],[-.836,1.273],[.836,1.273]]:
		var n=MeshInstance3D.new()
		n.mesh=load("res://vic_wheel.res")
		n.position=Vector3(w[0],.352,w[1])
		if w[0]<0: n.rotation.y=PI
		view.add_child(n)
	var m=car.mesh.surface_get_material(1)
	m.set_shader_parameter("strobe",Vector4(1,1,1,0))
	for v in [["vic_card",Vector3(-4.6,1.35,-5.4),Vector3(.0,.62,-.1),31.]]:
		cam.fov=v[3]
		cam.look_at_from_position(v[1],v[2])
		for i in 14: await process_frame
		view.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://%s.png"%v[0]))
	print("CARD done")
	quit()
