extends SceneTree
# fleet_axes.gd -- <out.png> <slug,slug,...> : side view and front view with a grid of tenths of the length, to find propellers and rotors
func _init(): run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	var Kit=load("res://fleet_kit.gd")
	var list=a[1].split(",")
	var w=Node3D.new()
	root.add_child(w)
	var env=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color(.75,.78,.82)
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color.WHITE
	env.environment.ambient_light_energy=1.
	w.add_child(env)
	var cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	w.add_child(cam)
	cam.current=true
	root.size=Vector2i(620,400)
	var sheet=Image.create(1240,400*list.size(),false,Image.FORMAT_RGB8)
	var grid=MeshInstance3D.new()
	w.add_child(grid)
	var row=0
	for slug in list:
		var m=Kit.model(slug)
		var n=Node3D.new()
		w.add_child(n)
		Kit.put(n,m.body,Kit.coat(slug,"",1.),900.)
		for k in m.spinners.size(): if m.spinners[k]!=null: Kit.put(n,m.spinners[k],Kit.coat(slug,"",1.),900.).position=m.spin_at[k]+Vector3(0,.0,0)
		for v in 2:
			var wide=1.04 if v==0 else maxf(1.04,m.size.x*1.03)
			cam.size=wide*400./620.
			var c=Vector3(0,wide*400./620.*.5-.02,0)
			cam.position=c+(Vector3(-5,0,0) if v==0 else Vector3(0,0,-5))
			cam.look_at(c)
			var im1=ImmediateMesh.new()
			im1.surface_begin(Mesh.PRIMITIVE_LINES)
			for i in range(-20,21):
				var t=i*.05
				im1.surface_set_color(Color.RED if i==0 else (Color(.1,.1,1.) if i%2==0 else Color(.6,.6,.7)))
				if v==0:
					im1.surface_add_vertex(Vector3(-2,0,t))
					im1.surface_add_vertex(Vector3(-2,2,t))
				else:
					im1.surface_add_vertex(Vector3(t,0,-2))
					im1.surface_add_vertex(Vector3(t,2,-2))
				if i>=0:
					im1.surface_set_color(Color.RED if i==0 else (Color(.1,.1,1.) if i%2==0 else Color(.6,.6,.7)))
					im1.surface_add_vertex(Vector3(-2 if v==0 else -2,t,-2))
					im1.surface_add_vertex(Vector3(-2 if v==0 else 2,t,2 if v==0 else -2))
			im1.surface_end()
			grid.mesh=im1
			var gm=StandardMaterial3D.new()
			gm.vertex_color_use_as_albedo=true
			gm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			grid.material_override=gm
			for k in 3: await process_frame
			await RenderingServer.frame_post_draw
			var im=root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(620,400)
			sheet.blit_rect(im,Rect2i(0,0,620,400),Vector2i(v*620,row*400))
		n.free()
		row+=1
	sheet.save_png(a[0])
	quit()
