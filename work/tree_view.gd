extends SceneTree
# Pictures of every kind of tree: -- season(0-3) far(0/1)
const Plan=preload("res://tree_plan.gd")
func _init():
	var a=OS.get_cmdline_user_args()
	root.size=Vector2i(1920,1080)
	DisplayServer.window_set_position(Vector2i(-4200,0))
	var w=Node3D.new()
	root.add_child(w)
	var e=Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color(.55,.68,.82)
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color(.7,.78,.9)
	e.ambient_light_energy=.6
	e.tonemap_mode=Environment.TONE_MAPPER_AGX
	var cam=Camera3D.new()
	cam.environment=e
	cam.fov=46
	w.add_child(cam)
	var sun=DirectionalLight3D.new()
	sun.rotation=Vector3(-.8,.7,0)
	sun.light_energy=3.
	sun.shadow_enabled=true
	w.add_child(sun)
	var mat=ShaderMaterial.new()
	mat.shader=load("res://leaf.gdshader")
	for r in [["bark","surf_bark.webp"],["bark_relief","surf_bark_r.webp"],["leaves","leaves.png"]]: mat.set_shader_parameter(r[0],load("res://"+r[1]))
	mat.set_shader_parameter("span",Vector2(0,99999))
	var s=Vector4.ZERO
	s[int(a[0])]=1.
	RenderingServer.global_shader_parameter_set("seasons",s)
	root.msaa_3d=Viewport.MSAA_4X
	cam.position=Vector3(0,14,46)
	cam.rotation.x=-.12
	for page in 3:
		var made=[]
		for j in 22:
			var k=page*22+j
			if k>=Plan.KINDS.size(): break
			var h=10.*Plan.KINDS[k][8]
			for i in ([2] if a[1]=="1" else [0,1]):
				var n=MeshInstance3D.new()
				n.mesh=load("res://trees/%d_%d.res"%[k,i])
				n.material_override=mat
				w.add_child(n)
				n.transform=Transform3D(Basis(Vector3.UP,k*1.3).scaled_local(Vector3(h*.95,h,h*.95)),Vector3((j%11)*8.-40.,14. if j<11 else 0.,-12. if j<11 else 0.))
				made.append(n)
		for f in 6: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../trees_%s%s_%d.png"%[a[0],a[1],page])
		for n in made: n.queue_free()
	quit()
