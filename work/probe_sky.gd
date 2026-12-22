extends SceneTree
# What does a reflection probe see of the sky? Prints the colour of a mirror pointing at it.
func _initialize():
	var world=Node3D.new()
	root.add_child(world)
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var code=load("res://sky.gdshader").code
	var cam=Camera3D.new()
	cam.environment=env
	world.add_child(cam)
	cam.position=Vector3(0,2,0)
	cam.rotation.x=-PI/2
	var sun=DirectionalLight3D.new()
	sun.rotation=Vector3(-.8,.6,0)
	world.add_child(sun)
	var plate=MeshInstance3D.new()
	plate.mesh=PlaneMesh.new()
	plate.mesh.size=Vector2(6,6)
	plate.layers=2
	plate.rotation.x=.35
	var m=StandardMaterial3D.new()
	m.metallic=1.
	m.roughness=.05
	m.albedo_color=Color.WHITE
	plate.material_override=m
	world.add_child(plate)
	var probe=ReflectionProbe.new()
	probe.size=Vector3(40,40,40)
	probe.cull_mask=1
	probe.reflection_mask=2
	world.add_child(probe)
	for v in [["whole sky",""],["cloud colour","COLOR=cloud.rgb;"],["cloud alpha","COLOR=vec3(cloud.a);"],["plain grey","COLOR=vec3(.3);"],["before cloud","COLOR=zenith;"]]:
		var s=Shader.new()
		s.code=code if v[1]=="" else code.replace("		COLOR=c;","		"+v[1])
		var mat=ShaderMaterial.new()
		mat.shader=s
		env.sky.sky_material=mat
		for on in [true,false]:
			probe.visible=on
			probe.position.y+=.01
			for i in 24: await process_frame
			var im=root.get_texture().get_image()
			print(v[0]," probe " if on else " none  ",im.get_pixel(im.get_width()/2,im.get_height()/2))
	quit()
