extends SceneTree
# glb_view.gd -- <folder> <out.png> [first] [count] : a contact sheet of glTF models, three-quarter view
func _init(): run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	var list=Array(DirAccess.get_files_at(a[0])).filter(func(f): return f.ends_with(".glb"))
	list.sort()
	list=list.slice(int(a[2]) if a.size()>2 else 0,(int(a[2])+int(a[3])) if a.size()>3 else 99999)
	var w=Node3D.new()
	root.add_child(w)
	var env=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color(.55,.58,.62)
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color.WHITE
	env.environment.ambient_light_energy=.6
	w.add_child(env)
	var sun=DirectionalLight3D.new()
	sun.rotation=Vector3(-.9,.7,0)
	sun.light_energy=1.6
	w.add_child(sun)
	var cam=Camera3D.new()
	cam.fov=28
	w.add_child(cam)
	cam.current=true
	root.size=Vector2i(320,220)
	var cols=8
	var sheet=Image.create(320*cols,220*ceili(list.size()/float(cols)),false,Image.FORMAT_RGB8)
	var i=0
	for f in list:
		var d=GLTFDocument.new()
		var s=GLTFState.new()
		if d.append_from_file(a[0].path_join(f),s)!=OK:
			print("BAD ",f)
			continue
		var n=d.generate_scene(s)
		w.add_child(n)
		var box=null
		for m in n.find_children("*","MeshInstance3D",true,false):
			var b=m.global_transform*m.get_aabb()
			box=b if box==null else box.merge(b)
		var c=box.get_center()
		cam.look_at_from_position(c+Vector3(1.,.55,1.5).normalized()*box.size.length()*2.05,c)
		for k in 3: await process_frame
		await RenderingServer.frame_post_draw
		var im=root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(320,220)
		sheet.blit_rect(im,Rect2i(0,0,320,220),Vector2i(i%cols*320,int(i/cols)*220))
		print(i," ",f," ",box.size)
		n.free()
		i+=1
	sheet.save_png(a[1])
	quit()
