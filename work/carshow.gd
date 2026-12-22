extends SceneTree
# Renders every car design on a plain floor so shapes can be judged quickly.
func _initialize(): run()
func run():
	var Autos=load("res://autos.gd")
	var world=Node3D.new()
	root.add_child(world)
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=ProceduralSkyMaterial.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy=.8
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	var cam=Camera3D.new()
	cam.environment=env
	cam.fov=38
	world.add_child(cam)
	var sun=DirectionalLight3D.new()
	sun.rotation=Vector3(-.9,.7,0)
	sun.shadow_enabled=true
	world.add_child(sun)
	var ground=MeshInstance3D.new()
	ground.mesh=PlaneMesh.new()
	ground.mesh.size=Vector2(90,90)
	ground.material_override=StandardMaterial3D.new()
	ground.material_override.albedo_color=Color(.33,.34,.35)
	world.add_child(ground)
	var names=["sport","hybrid","electric","family","suv","pickup","van","bus"]
	var paints=["f2a516","9fb8c4","d9dde0","7e1c24","23415c","35393d","eceae2","2f6fae"]
	var low="low" in OS.get_cmdline_user_args()
	var x=0.
	for i in 8:
		var t=Time.get_ticks_usec()
		var m=Autos.new().make(names[i],not low)
		var ms=(Time.get_ticks_usec()-t)/1000
		var tris=0
		for k in m.get_surface_count(): tris+=m.surface_get_array_index_len(k)/3
		print(names[i]," ",ms," ms  ",tris," triangles")
		var n=MeshInstance3D.new()
		n.mesh=m
		var mat=ShaderMaterial.new()
		mat.shader=load("res://auto.gdshader")
		mat.set_shader_parameter("paint",Color(paints[i]))
		n.set_surface_override_material(0,mat)
		if m.get_surface_count()>1:
			var g=StandardMaterial3D.new()
			g.vertex_color_use_as_albedo=true
			g.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			g.metallic=.3
			g.roughness=.04
			n.set_surface_override_material(1,g)
		n.position=Vector3((i%4)*3.1,0,int(i/4)*8.5)
		if i==7: n.position=Vector3(12.5,0,5)
		world.add_child(n)
	for v in [["front",Vector3(-4.5,3.2,-11.5),Vector3(5.2,.3,2.2)],["rear",Vector3(-5,3.4,20),Vector3(5,.2,4.6)],["side",Vector3(-9,1.3,0),Vector3(0,.6,0)],["close",Vector3(6.6,1.35,-5),Vector3(8.9,.6,-.6)]]:
		cam.look_at_from_position(v[1],v[2])
		for k in 6: await process_frame
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../car_%s.png"%v[0]))
	quit()
