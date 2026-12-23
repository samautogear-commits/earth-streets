extends SceneTree
# Renders the people for judging: --script ../peopleshow.gd -- <prefix> <views,comma> [looks,comma]
const P=preload("res://people.gd")
var w
var sun
var cam
var env
var prefix="pp"
var views=["line","walk","face","hands","cloth","dusk","hurt","sever","far"]
func _initialize(): run()
func frames(n):
	for i in n: await process_frame
func shot(label):
	await frames(4)
	var times=0.
	for i in 12:
		await process_frame
		times+=RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())/12.
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../%s_%s.png"%[prefix,label]))
	print("SHOT %s gpu %.2f ms prims %d draws %d"%[label,times,Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
func look_at(p,at,fov=38.):
	cam.fov=fov
	cam.position=p
	cam.look_at(at)
var crowd=[]
func clear():
	for n in crowd: n.free()
	crowd=[]
func one(i,at,yaw=0.,phase=0.,swing=0.):
	var n=Node3D.new()
	w.add_child(n)
	P.dress(n,i)
	n.position=at
	n.rotation.y=yaw
	P.gait(n,phase,swing)
	crowd.append(n)
	return n
func light(dusk):
	sun.rotation=Vector3(-.12,2.3,0) if dusk else Vector3(-.75,2.55,0)
	sun.light_energy=1.1 if dusk else 1.35
	sun.light_color=Color("ffb072") if dusk else Color("fff4e4")
	env.ambient_light_color=Color("6d7da3") if dusk else Color("c4d4e6")
	env.ambient_light_energy=.35 if dusk else .55
	env.background_color=Color("5a6178") if dusk else Color("8fa6b8")
func run():
	var args=OS.get_cmdline_user_args()
	if args.size(): prefix=args[0]
	if args.size()>1: views=args[1].split(",")
	var who=[0,1,2,3,4,5,6,7]
	if args.size()>2: who=Array(args[2].split(",")).map(func(s): return int(s))
	DisplayServer.window_set_size(Vector2i(1600,900))
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	root.msaa_3d=Viewport.MSAA_4X
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	await process_frame
	w=Node3D.new()
	root.add_child(w)
	sun=DirectionalLight3D.new()
	w.add_child(sun)
	sun.shadow_enabled=OS.get_environment("NOSHADOW")==""
	sun.directional_shadow_max_distance=25.
	cam=Camera3D.new()
	w.add_child(cam)
	cam.near=.04
	env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.ssao_enabled=true
	cam.environment=env
	var floor_=MeshInstance3D.new()
	w.add_child(floor_)
	floor_.mesh=PlaneMesh.new()
	floor_.mesh.size=Vector2(60,60)
	floor_.material_override=StandardMaterial3D.new()
	floor_.material_override.albedo_color=Color("6b6a66")
	light(false)
	var t0=Time.get_ticks_usec()
	for i in 36: P.look(i)
	print("BUILD 36 looks %.0f ms"%((Time.get_ticks_usec()-t0)/1000.))
	var m=P.look(who[0])
	var most=0
	for i in 36:
		var sum=0
		for s in P.look(i).get_surface_count(): sum+=P.look(i).surface_get_array_index_len(s)/3
		most=maxi(most,sum)
	print("most triangles of any look ",most)
	print("tris near ",m.surface_get_array_index_len(0)/3," verts ",m.surface_get_array_len(0))
	for v in views:
		clear()
		light(v=="dusk")
		match v:
			"line","dusk":
				for j in who.size(): one(who[j],Vector3((j-who.size()*.5+.5)*.8,0,0),PI+.5*sin(j*2.))
				for n in crowd: n.rotation.y+=PI
				look_at(Vector3(0,1.25,-6.2),Vector3(0,.92,0),36)
			"back":
				for j in who.size(): one(who[j],Vector3((j-who.size()*.5+.5)*.8,0,0),PI+.4*sin(j*2.))
				look_at(Vector3(0,1.25,-6.2),Vector3(0,.92,0),36)
			"walk":
				for j in 8: one(who[0] if j<4 else who[1],Vector3((j-3.5)*.85,0,0),PI*.5+.0,j%4*TAU/4,.42 if j<4 else 1.)
				look_at(Vector3(0,1.2,-6.2),Vector3(0,.92,0),36)
			"face","faces":
				for j in who.size(): one(who[j],Vector3((j-who.size()*.5+.5)*.34,0,0),.35*sin(j*2.3))
				for n in crowd: n.position.y=1.6-1.62*n.scale.y
				look_at(Vector3(0,1.63,-2.0),Vector3(0,1.61,0),5.+who.size()*4.2)
			"hands":
				one(who[0],Vector3(-.35,0,0),.2)
				one(who[1],Vector3(.35,0,0),1.4)
				look_at(Vector3(0,.9,-1.2),Vector3(0,.85,0),40)
			"cloth":
				for j in 3: one(who[j],Vector3((j-1)*.62,0,0),.4*(j-1),j*1.3,.2)
				look_at(Vector3(0,1.25,-1.9),Vector3(0,1.12,0),44)
			"legs":
				for j in 3: one(who[j],Vector3((j-1)*.62,0,0),.4*(j-1),j*1.3,.2)
				look_at(Vector3(0,.6,-1.9),Vector3(0,.42,0),40)
			"hair":
				# Heads close up, turned three ways
				for j in who.size(): one(who[j],Vector3((j-who.size()*.5+.5)*.36,0,0),[.5,-1.35,2.7,-.6][j%4])
				for n in crowd: n.position.y=1.6-1.62*n.scale.y
				look_at(Vector3(0,1.72,-1.5),Vector3(0,1.62,0),4.+who.size()*5.4)
			"mood":
				for j in 3: P.expression(one(who[0],Vector3((j-1)*.27,0,0),.15*(j-1)),j)
				for n in crowd: n.position.y=1.6-1.62*n.scale.y
				look_at(Vector3(0,1.62,-1.5),Vector3(0,1.6,0),19)
			"hurt":
				for j in 3:
					var n=one(who[j],Vector3((j-1)*.62,0,0),.3)
					P.wound(n,"Chest",Vector3(.05,.06,-.12),.09)
					P.wound(n,"Hips",Vector3(-.08,.06,-.12),.05)
					P.wound(n,"LegL",Vector3(0,-.12,-.09),.08)
					P.wound(n,"Head",Vector3(.045,.12,-.08),.05)
					P.wound(n,"ArmR",Vector3(.02,-.12,-.05),.06)
					P.soak(n,j*.4)
				look_at(Vector3(0,1.35,-2.3),Vector3(0,1.1,0),44)
			"gore":
				# One cut end and one wound up close
				var n=one(who[0],Vector3(-.12,0,0),.5)
				P.sever(n,"ForeR")
				P.wound(n,"Chest",Vector3(.03,.03,-.12),.05)
				P.wound(n,"Head",Vector3(.03,.11,-.09),.03)
				n=one(who[1],Vector3(.45,0,0),-.2)
				P.sever(n,"Head")
				P.wound(n,"Chest",Vector3(-.05,.0,-.12),.07)
				look_at(Vector3(.15,1.65,-1.7),Vector3(.15,1.32,0),34)
			"sever":
				var cut=["ForeL","ArmR","Head","ShinL","LegR"]
				for j in 5:
					var n=one(who[j%who.size()],Vector3((j-2)*.8,0,0),.25)
					var q=P.piece(n,cut[j])
					w.add_child(q)
					crowd.append(q)
					q.position=n.position+Vector3(.12,.25,-.5)
					q.rotation.y=.25
					P.sever(n,cut[j])
				look_at(Vector3(0,1.6,-4.6),Vector3(0,.95,0),40)
			"limits":
				# Far poses that a falling body can reach
				var bend=[[[5,Vector3(0,0,-2.9)],[11,Vector3(0,0,2.9)]],[[5,Vector3(1.3,0,.9)],[11,Vector3(1.3,0,-.9)],[6,Vector3(.8,0,.6)],[12,Vector3(.8,0,-.6)]],[[5,Vector3(-.9,0,.5)],[11,Vector3(-.9,0,-.5)],[6,Vector3(.2,0,1.2)],[12,Vector3(.2,0,-1.2)]],[[8,Vector3(2.1,0,0)],[14,Vector3(2.1,0,0)],[9,Vector3(-2.2,0,0)],[15,Vector3(-2.2,0,0)],[5,Vector3(1.2,0,0)],[11,Vector3(1.2,0,0)]],[[5,Vector3(0,0,-1.57)],[11,Vector3(0,0,1.57)],[6,Vector3(2.2,0,0)],[12,Vector3(2.2,0,0)],[1,Vector3(-.5,.3,0)],[8,Vector3(0,0,-.8)]]]
				for j in 5:
					var n=one(who[j%who.size()],Vector3((j-2)*1.0,0,0),.35)
					for q in bend[j]: P.turn(n.get_meta("rig"),q[0],q[1])
				look_at(Vector3(0,1.4,-5.2),Vector3(0,1.05,0),40)
			"soak":
				for j in 5: P.soak(one(who[j%who.size()],Vector3((j-2)*.7,0,0),.25),j*.25)
				look_at(Vector3(0,1.35,-4.2),Vector3(0,1.,0),36)
			"avatar":
				# Every choice of the avatar page is built once
				var A=load("res://avatar.gd").new()
				for row in A.ROWS:
					for k in A.count(row):
						A.look[row[0]]=k
						P.meshes(P.build(1,A.options()))
				for j in 6:
					A.look=A.LOOKS[j].duplicate()
					var n=Node3D.new()
					w.add_child(n)
					P.wear(n,P.meshes(P.build(1,A.options())),A.look.body==0,1.)
					n.position=Vector3((j-2.5)*.7,0,0)
					n.rotation.y=.2
					crowd.append(n)
				look_at(Vector3(0,1.25,-4.6),Vector3(0,.95,0),38)
			"poses":
				for j in 5: one(who[j],Vector3((j-2)*1.1,.4,0),.6)
				P.surf(crowd[0])
				P.seat(crowd[1])
				P.seat(crowd[2],true)
				P.dive(crowd[3],false,1.)
				P.dive(crowd[4],true,1.)
				look_at(Vector3(0,1.4,-6.2),Vector3(0,1.2,0),40)
			"levels":
				# The same person at the three levels, each seen as large as the others
				for k in 3:
					one(who[0],Vector3(-.3,0,[0.,14.,45.][k]))
					one(who[1],Vector3(.3,0,[0.,14.,45.][k]))
				for k in 3:
					var d=[4.,14.,45.][k]
					for q in crowd.size(): crowd[q].visible=q/2==k
					look_at(Vector3(0,1.3,[0.,14.,45.][k]-d),Vector3(0,.95,[0.,14.,45.][k]),rad_to_deg(2.*atan(1.1/d)))
					await shot("level%d"%k)
			"far":
				for j in 44: one(j,Vector3((j%11-5)*1.1,0,j/11*6.),j*.7,j,.42)
				look_at(Vector3(0,1.7,-6),Vector3(0,1.,6),60)
		await shot(v)
	quit()
