extends SceneTree
# fleet_view.gd -- <out.png> <first> <count> <colour or -> [back] [slugs] : how the baked vehicles look, wheels turned, lamps lit
func _init(): run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	var Kit=load("res://fleet_kit.gd")
	var list=Kit.Plan.MODELS.keys()
	list.sort()
	if a.size()>5: list=a[5].split(",")
	list=Array(list).slice(int(a[1]),int(a[1])+int(a[2]))
	var back=a.size()>4 and a[4]=="back"
	var side=a.size()>4 and a[4]=="side"
	var w=Node3D.new()
	root.add_child(w)
	var env=WorldEnvironment.new()
	env.environment=Environment.new()
	var sky=Sky.new()
	sky.sky_material=ProceduralSkyMaterial.new()
	env.environment.sky=sky
	env.environment.background_mode=Environment.BG_SKY
	env.environment.tonemap_mode=Environment.TONE_MAPPER_ACES
	w.add_child(env)
	var sun=DirectionalLight3D.new()
	sun.rotation=Vector3(-.8,.6+(PI if back else 0.)+PI,0)
	sun.shadow_enabled=true
	w.add_child(sun)
	var floor1=MeshInstance3D.new()
	floor1.mesh=PlaneMesh.new()
	floor1.mesh.size=Vector2(60,60)
	var fm=StandardMaterial3D.new()
	fm.albedo_color=Color(.25,.25,.26)
	floor1.material_override=fm
	w.add_child(floor1)
	var cam=Camera3D.new()
	cam.fov=26
	w.add_child(cam)
	cam.current=true
	root.size=Vector2i(480,320)
	root.msaa_3d=Viewport.MSAA_4X
	var cols=5
	var sheet=Image.create(480*cols,320*ceili(list.size()/float(cols)),false,Image.FORMAT_RGB8)
	var i=0
	for slug in list:
		var m=Kit.model(slug)
		var n=Node3D.new()
		w.add_child(n)
		n.scale=Vector3.ONE*4.
		var c=Kit.coat(slug,"" if a[3]=="-" else a[3],4.)
		if m.body!=null: Kit.put(n,m.body,c,500.)
		for k in m.wheels.size():
			if m.wheels[k]==null: continue
			var q=Kit.put(n,m.wheels[k],c,500.)
			q.position=m.hubs[k]
			q.rotation=Vector3(.7,.45 if m.hubs[k].z<0 and m.wheels.size()>2 else 0.,0)
		for k in m.spinners.size():
			if m.spinners[k]==null: continue
			var q=Kit.put(n,m.spinners[k],c,500.)
			q.position=m.spin_at[k]+Vector3.UP*.15
		for q in n.get_children():
			q.set_instance_shader_parameter("beams",1.)
			q.set_instance_shader_parameter("brake",1.)
		var size=m.size*4.
		var mid=Vector3(0,size.y*.45,0)
		var dir=Vector3(-.75,.35,-1.2) if not back else Vector3(.75,.35,1.2)
		if side: dir=Vector3(-1,.02,0)
		cam.look_at_from_position(mid+dir.normalized()*size.length()*(1.85 if not side else 2.2),mid)
		for k in 3: await process_frame
		await RenderingServer.frame_post_draw
		var im=root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(480,320)
		sheet.blit_rect(im,Rect2i(0,0,480,320),Vector2i(i%cols*480,int(i/cols)*320))
		print(i," ",slug)
		n.free()
		i+=1
	sheet.save_png(a[0])
	quit()
