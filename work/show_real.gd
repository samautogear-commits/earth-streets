extends SceneTree
# Fixed scenes at 1080p for before/after pictures and frame times.
# Godot_console.exe --path york --script ../show_real.gd -- <prefix> [scene,scene...]
var town
var prefix="r"
var only=[]
func _initialize():
	var a=OS.get_cmdline_user_args()
	if a.size(): prefix=a[0]
	if a.size()>1: only=Array(a[1].split(","))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	run()
var began=Time.get_ticks_msec()
func mark(t): print("AT %-10s %.1f s"%[t,(Time.get_ticks_msec()-began)/1000.])
func want(n): return only.is_empty() or n in only
func frames(n):
	for i in n: await process_frame
func until(s,test=func(): return false):
	# Loading needs the processor, not the picture.
	root.disable_3d=true
	Engine.max_fps=60
	var end=Time.get_ticks_msec()+int(s*1000)
	while Time.get_ticks_msec()<end and not test.call(): await process_frame
	root.disable_3d=false
	Engine.max_fps=0
func ready_near(s=30):
	await frames(20)
	await until(s,func():
		var done=not town.detail_worker.is_started() and not town.grass_worker.is_started() and not town.tile_worker.is_started()
		for key in town.details: done=done and town.details[key][3]
		return done)
	await frames(10)
func weather(kind):
	for i in 12:
		if town.life.has_method("force"): break
	var n=town.life.get("kinds")
	town.life.set("mode",kind)
func shot(label,n=(100 if OS.get_environment("TIMES")!="" else 6)):
	town.close()
	town.edit.visible=false
	town.ui.visible=false
	await frames(40)
	var times=[]
	for i in n:
		var t=Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec()-t)/1000.)
	times.sort()
	var id=root.get_viewport_rid()
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../%s_%s.png"%[prefix,label]))
	print("SHOT %-12s median %.1f  slow1in20 %.1f  GPU %.1f CPU %.1f draws %d prims %d"%[label,times[n/2],times[int(n*.95)],RenderingServer.viewport_get_measured_render_time_gpu(id),RenderingServer.viewport_get_measured_render_time_cpu(id),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]+" scale %.2f"%root.scaling_3d_scale)
func air(up,pitch):
	town.pos+=Vector3.UP*up
	town.vy=0
	town.pitch=pitch
	town.menu("photo")
	town.update_cam()
func airshot(label):
	town.edit.visible=false
	town.ui.visible=false
	await frames(50)
	var id=root.get_viewport_rid()
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../%s_%s.png"%[prefix,label]))
	print("SHOT %-12s GPU %.1f CPU %.1f draws %d"%[label,RenderingServer.viewport_get_measured_render_time_gpu(id),RenderingServer.viewport_get_measured_render_time_cpu(id),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	town.menu("")
func run():
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
	DisplayServer.window_set_size(Vector2i(1920,1080))
	DisplayServer.window_set_position(Vector2i.ZERO if OS.get_environment("ONSCREEN")!="" else Vector2i(-4200,0))
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-real.bin"
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	town.close()
	# Somebody may be typing on this computer: this window takes no keys and no focus.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	for n in [town,town.play,town.mixer]:
		n.set_process_input(false)
		n.set_process_unhandled_input(false)
		n.set_process_unhandled_key_input(false)
	town.third=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	town.trip("100 York")
	town.hour=10.
	mark("loaded")
	town.life.cloud=.3
	if only.is_empty() or only.any(func(n): return not n.begins_with("nyc")):
		await until(40,func(): return town.chunks.size()>=9)
		await ready_near()
	mark("home ready")
	if want("york"): await shot("york")
	if want("street"):
		town.travel(town.york_ground(24,14),2.4)
		town.pitch=.02
		await ready_near()
		await shot("street")
	if want("golden"):
		town.travel(town.york_ground(24,14),2.4)
		town.pitch=.04
		town.hour=17.1
		await ready_near()
		await shot("golden")
		if want("costs"): await costs()
	if want("dusk"):
		town.travel(town.york_ground(24,14),2.4)
		town.hour=19.3
		await ready_near()
		await shot("dusk")
	town.hour=10.
	if want("car") or want("carnight"):
		var i=town.york_car+1
		var c=town.cars[i].position
		town.pos=c+Vector3(4.2,0,5.2)
		town.pos.y=town.land_y(town.pos)
		town.yaw=.68
		town.pitch=-.14
		await ready_near()
		if want("car"): await shot("car")
	if want("vic") or want("vicnight"):
		var n=town.vic_car()
		town.pos=n.position+Vector3(4,0,4)
		await ready_near()
		if want("vicnight"):
			town.hour=21.6
			n.get_meta("vic").lights()
		town.menu("photo")
		town.cam.global_position=n.global_transform*Vector3(-3.3,1.25,-4.6)
		town.cam.look_at(n.global_transform*Vector3(0,.6,-.2))
		await airshot("vicnight" if want("vicnight") else "vic")
		town.hour=10.
	if want("levels"):
		town.travel(town.york_ground(24,14),2.4)
		town.pitch=.04
		await ready_near()
		for i in 4:
			town.gfx.level=i
			town.gfx.apply()
			await frames(40)
			await shot(town.gfx.LEVELS[i])
		town.gfx.level=2
		town.gfx.apply()
	if want("settings"):
		town.open_grid(5)
		town.ui.visible=true
		await frames(12)
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../%s_settings.png"%prefix))
		town.close()
	if want("room"):
		var c=town.chunks[town.origin_id][0]
		for h in c.homes:
			if not h.has("door"): continue
			var q=h.door+h.out*1.8
			town.pos=town.relative(town.origin_id)+Vector3(q.x,0,q.y)
			town.pos.y=town.land_y(town.pos)
			await frames(2)
			if town.action()!="enter building": continue
			town.interact()
			await shot("room")
			town.pos=town.inside+Vector3(0,0,3.55)
			town.interact()
			break
	if want("houses"):
		var c=town.chunks[town.origin_id][0]
		var h=c.homes.filter(func(x): return x.has("door"))[14]
		var q=h.door+(h.road-h.door)*1.1+h.out.orthogonal()*6
		var o=town.relative(town.origin_id)
		town.pos=o+Vector3(q.x,0,q.y)
		town.pos.y=town.land_y(town.pos)
		var d=o+Vector3(h.door.x,town.pos.y,h.door.y)-town.pos
		town.yaw=atan2(-d.x,-d.z)
		town.pitch=.05
		await ready_near()
		await shot("houses")
		if want("weigh"): await weigh()
	if want("air"):
		town.travel(town.york_ground(24,14),2.4)
		air(110,-.35)
		await ready_near()
		await airshot("air")
	if want("nyc") or want("nycnight") or want("nycair") or want("nycrain"):
		town.trip("Times Square")
		await until(40,func(): return town.chunks.size()>=9)
		await ready_near()
		town.pitch=.10
		mark("city ready")
		var at=town.pos
		var y=town.yaw
		if want("nyc"): await shot("nyc")
		if want("nycnight"):
			town.hour=21.5
			await shot("nycnight")
		if want("nycrain"):
			town.hour=17.
			town.life.set("wet",1.)
			await shot("nycrain")
			town.life.set("wet",0.)
		town.hour=10.
		if want("nycair"):
			town.pos=at
			air(170,-.3)
			await ready_near()
			await airshot("nycair")
	mark("done")
	town.finish()
	await frames(3)
	quit()
func costs():
	# What each effect costs in the heaviest view. Alone on the machine, or the numbers mean nothing.
	town.ui.visible=false
	var id=root.get_viewport_rid()
	var g=town.gfx
	var tests=[["all",func(): pass,func(): pass],
		["no trees",func(): trees(false),func(): trees(true)],
		["bare ground",func(): bare(true),func(): bare(false)],
		["msaa off",func(): root.msaa_3d=Viewport.MSAA_DISABLED,func(): root.msaa_3d=Viewport.MSAA_4X],
		["no ssao",func(): town.env.ssao_enabled=false,func(): town.env.ssao_enabled=true],
		["msaa 2x",func(): root.msaa_3d=Viewport.MSAA_2X,func(): root.msaa_3d=Viewport.MSAA_4X],
		["no sun shadow",func(): town.sun.shadow_enabled=false,func(): town.sun.shadow_enabled=true],
		["plain sky",func(): town.env.background_mode=Environment.BG_COLOR,func(): town.env.background_mode=Environment.BG_SKY],
		["no grass",func(): town.grass_node.visible=false,func(): town.grass_node.visible=true]]
	for t in tests:
		t[1].call()
		await frames(25)
		var s=0.
		for i in 40:
			await process_frame
			s+=RenderingServer.viewport_get_measured_render_time_gpu(id)
		print("SHOT cost %-18s GPU %.2f"%[t[0],s/40.])
		t[2].call()
func every(n,f):
	f.call(n)
	for c in n.get_children(): every(c,f)
func leafy(n):
	if not n is MultiMeshInstance3D or n.multimesh==null or n.multimesh.mesh==null or n.multimesh.mesh.get_surface_count()==0: return false
	var m=n.multimesh.mesh.surface_get_material(0)
	return m is ShaderMaterial and m.shader.resource_path.ends_with("leaf.gdshader")
func trees(on):
	every(town,func(n): if leafy(n): n.visible=on)
var kept={}
func bare(on):
	for c in town.chunks.values():
		if on:
			kept[c[2]]=c[2].material_override
			c[2].material_override=StandardMaterial3D.new()
		else: c[2].material_override=kept[c[2]]
func weigh():
	# Which kind of thing the triangles belong to.
	var sets={"leaves":[],"grass":[],"cars":[],"people":[],"details":[],"ground":[],"chunks":[]}
	every(town,func(n): if leafy(n): sets.leaves.append(n))
	if town.grass_node: sets.grass.append(town.grass_node)
	sets.cars=town.cars+town.traffic1.drivers.map(func(d): return d.n)+town.kerbside.values().map(func(c): return c[2])
	sets.people=town.traffic1.walkers.map(func(d): return d.n)
	sets.details=town.details.values().map(func(r): return r[0])
	sets.ground=town.chunks.values().map(func(c): return c[2])
	sets.chunks=town.chunks.values().map(func(c): return c[1])
	var id=root.get_viewport_rid()
	town.set_process(false)
	for k in ["nothing hidden"]+sets.keys():
		var was=[]
		for n in sets.get(k,[]):
			was.append(n.visible)
			n.visible=false
		await frames(18)
		var s=0.
		for i in 20:
			await process_frame
			s+=RenderingServer.viewport_get_measured_render_time_gpu(id)
		print("SHOT without %-15s GPU %.1f  million triangles %.2f"%[k,s/20.,Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1e6])
		for i in was.size(): sets[k][i].visible=was[i]
	town.set_process(true)
