extends SceneTree
# Looks at one sculpted part: -- <out> <part> <slim> <view: x,y,z,tx,ty,tz,fov> [params i=v,...] ; several parts joined by +
func _initialize(): run()
func run():
	await process_frame
	var a=OS.get_cmdline_user_args()
	DisplayServer.window_set_size(Vector2i(1200,900))
	root.msaa_3d=Viewport.MSAA_4X
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var S=load("res://../person_sculpt.gd").new()
	if not S.start():
		quit()
		return
	var w=Node3D.new()
	root.add_child(w)
	var p=[]
	p.resize(64)
	p.fill(0.)
	p[0]=float(a[2])
	p[13]=.55
	if a.size()>4:
		for q in a[4].split(","): p[int(q.split("=")[0])]=float(q.split("=")[1])
	var bake=load("res://../person_parts.gd")
	var tones={0:"c79274",1:"c79274",2:"c79274",20:"3a2618",3:"5f7d96",8:"cfcac0",10:"34445e",11:"8a7a5c",15:"d8d4cc",14:"e2e0da",16:"3a2418",17:"181412",18:"2a2320",21:"6b2a26",22:"2b1c12",12:"6c3b45",13:"17181b"}
	for s in a[1].split("+"):
		var id=int(s)
		var c=bake.SPEC[id]
		var r=S.shape(id,p,c[0],c[1],c[2])
		var m=ArrayMesh.new()
		var ar=[]
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX]=r.v
		ar[Mesh.ARRAY_NORMAL]=r.n
		ar[Mesh.ARRAY_INDEX]=r.levels[int(OS.get_environment("LEVEL")) if OS.get_environment("LEVEL")!="" else 0]
		var cs=PackedColorArray()
		for x in r.ao: cs.append(Color(x,x,x))
		ar[Mesh.ARRAY_COLOR]=cs
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(tones.get(id,"8a8f96"))
		mat.roughness=.6
		mat.vertex_color_use_as_albedo=true
		m.surface_set_material(0,mat)
		var n=MeshInstance3D.new()
		n.mesh=m
		w.add_child(n)
	var sun=DirectionalLight3D.new()
	w.add_child(sun)
	sun.rotation=Vector3(-.7,2.4,0)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=6.
	sun.light_energy=1.5
	var cam=Camera3D.new()
	w.add_child(cam)
	cam.near=.02
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("8fa6b8")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c4d4e6")
	env.ambient_light_energy=.5
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	cam.environment=env
	var k=0
	for v in a[3].split("/"):
		var f=Array(v.split(",")).map(func(x): return float(x))
		cam.fov=f[6]
		cam.position=Vector3(f[0],f[1],f[2])
		cam.look_at(Vector3(f[3],f[4],f[5]))
		for i in 4: await process_frame
		var im=root.get_texture().get_image()
		im.save_png(ProjectSettings.globalize_path("res://../%s%d.png"%[a[0],k]))
		k+=1
	quit()
