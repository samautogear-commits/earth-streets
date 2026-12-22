extends SceneTree
# Drives the real game scene, saves screenshots and measures frame times.
# Godot_console.exe --path york --script ../claude_snap.gd -- <output prefix>
var town
var prefix="snap"
var part="home"
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size(): prefix=args[0]
	if args.size()>1: part=args[1]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	run()
func frames(n):
	for i in n: await process_frame
func settle(limit=30000):
	var end=Time.get_ticks_msec()+limit
	while Time.get_ticks_msec()<end:
		await process_frame
		var done=not town.tile_worker.is_started()
		for id in town.demands:
			if not town.chunks.has(id): done=false
		if done: break
	await frames(20)
func shot(label):
	if town.page!="photo": town.close()
	town.edit.visible=false
	town.ui.visible=OS.get_environment("SNAP_UI")!=""
	await frames(12)
	var times=[]
	for i in 90:
		var t=Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec()-t)/1000.)
	times.sort()
	var im=root.get_texture().get_image()
	im.save_png(ProjectSettings.globalize_path("res://../%s_%s.png"%[prefix,label]))
	print("GPU %.1f ms CPU %.1f ms size %s"%[RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()),RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()),im.get_size()])
	print("SHOT %s median %.1f ms worst %.1f ms draws %d prims %d tiles %d"%[label,times[45],times[89],Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),town.chunks.size()])
func run():
	if OS.get_environment("SNAP_HD")!="":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
		DisplayServer.window_set_size(Vector2i(1920,1080))
		DisplayServer.window_set_position(Vector2i.ZERO)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-"+part+".bin"
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	town.close()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if part!="home" and part!="cars" and part!="tour" and part!="people":
		await city()
		town.finish()
		return
	if part=="people":
		await people_view()
		town.finish()
		return
	if part=="tour":
		await tour()
		town.finish()
		return
	if part=="cars":
		await cars_view()
		town.finish()
		return
	town.trip("100 York")
	town.hour=10.
	# stutter while the surrounding tiles arrive
	var worst=[]
	var end=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<end and (town.chunks.size()<9 or town.tile_worker.is_started()):
		var t=Time.get_ticks_usec()
		await process_frame
		worst.append((Time.get_ticks_usec()-t)/1000.)
	worst.sort()
	worst.reverse()
	print("STREAM tiles ",town.chunks.size()," worst frames ms ",worst.slice(0,8))
	await settle()
	await shot("york")
	town.travel(town.york_ground(24,14),.78)
	town.pitch=.08
	await shot("trees")
	town.yaw=2.4
	await shot("street")
	town.pos+=Vector3.UP*110
	town.vy=0
	town.pitch=-.45
	town.menu("photo")
	town.update_cam()
	await shot("air")
	town.menu("")
	town.finish()
func city():
	town.hour=10.
	town.trip({"nyc":"Times Square","london":"London","forest":"Reykjavík"}.get(part,part))
	var end=Time.get_ticks_msec()+22000
	while Time.get_ticks_msec()<end and town.chunks.size()<4: await process_frame
	await frames(30)
	town.pitch=.06
	await shot(part)
	town.pos+=Vector3.UP*(170 if part=="nyc" else 70)
	town.pitch=-.4
	town.menu("photo")
	town.update_cam()
	await shot(part+"air")
	town.menu("")
func cars_view():
	town.trip("100 York")
	town.hour=10.
	await frames(30)
	var c=town.cars[town.york_car+1].position
	town.pos=c+Vector3(5.5,0,6.5)
	town.pos.y=town.land_y(town.pos)
	town.yaw=.70
	town.pitch=-.12
	await shot("parked")
	town.ride=town.york_car+3
	town.pos=town.cars[town.ride].position
	town.yaw=town.cars[town.ride].rotation.y
	town.third=false
	await shot("cockpit")
	town.third=true
	town.look=2.5
	await shot("chase")
	town.ride=-1

func ready_near(limit=40000):
	var end=Time.get_ticks_msec()+limit
	await frames(20)
	while Time.get_ticks_msec()<end:
		await process_frame
		var done=not town.detail_worker.is_started() and not town.grass_worker.is_started()
		for key in town.details: done=done and town.details[key][3]
		if done: break
	await frames(10)
func look_from(p,at,up=1.7):
	town.pos=p
	town.pos.y=town.land_y(p)+up-1.68
	var d=at-(town.pos+Vector3.UP*1.68)
	town.yaw=atan2(-d.x,-d.z)
	town.pitch=atan2(d.y,Vector2(d.x,d.z).length())
	town.vy=0
	town.look=0
	await ready_near()
	town.pos.y=town.land_y(p)+up-1.68
	if up>3:
		town.menu("photo")
		town.update_cam()
	else: town.close()
func tour():
	town.trip("100 York")
	town.hour=float(OS.get_environment("SNAP_HOUR")) if OS.get_environment("SNAP_HOUR")!="" else 10.
	await settle(60000)
	await ready_near()
	await shot("start")
	var c=town.chunks[town.origin_id][0]
	var o=town.relative(town.origin_id)
	var best=null
	for v in c.verts.size():
		var j=c.control[v]
		if j and j.type==1 and (best==null or c.verts[v].distance_to(c.local_york)<c.verts[best].distance_to(c.local_york)): best=v
	var a=c.verts[best]
	var arm=c.control[best].arms[0][3]
	var q=a+arm*30+Vector2(arm.y,-arm.x)*-c.control[best].arms[0][1]*.25
	await look_from(o+Vector3(q.x,0,q.y),o+c.on3(a)+Vector3.UP*3.5)
	await shot("signal")
	q=a+arm*46+arm.orthogonal()*20
	await look_from(o+Vector3(q.x,0,q.y),o+c.on3(a),16.)
	await shot("junction")
	town.menu("")
	var homes=c.homes.filter(func(h): return h.has("door") and h.has("drive") and h.door.distance_to(h.road)<22)
	homes.sort_custom(func(x,z): return x.mid.distance_to(c.local_york)<z.mid.distance_to(c.local_york))
	for i in 2:
		var h=homes[mini(i*9+2,homes.size()-1)]
		q=h.door+(h.road-h.door)*1.15+h.out.orthogonal()*7
		await look_from(o+Vector3(q.x,0,q.y),o+c.on3(h.door)+Vector3.UP*2.4)
		await shot("home%d"%i)
	q=homes[11].mid+Vector2(60,60)
	await look_from(o+Vector3(q.x,0,q.y),o+c.on3(homes[11].mid),42.)
	await shot("over")
	town.menu("")

func people_view():
	town.trip("100 York")
	town.hour=10.
	await settle(9000)
	town.set_process(false)
	for j in 6:
		var n=town.active_pop[j]
		n.visible=true
		n.position=town.york_ground(24+j*.85,24-j*.55)
		n.rotation.y=2.6+j*.25
		town.People.gait(n,j*1.1,.42)
	var q=town.york_ground(29.5,28.5)
	town.cam.position=q+Vector3(0,1.55,0)
	town.cam.look_at(town.york_ground(26,22.5)+Vector3.UP*1.05)
	town.cam.fov=52
	print("P ",town.active_pop[0].position," ",town.active_pop[0].is_visible_in_tree()," cam ",town.cam.position)
	await shot("people")
func keep(path):
	# Pictures only exist when there is a window.
	if DisplayServer.get_name()!="headless": root.get_texture().get_image().save_png(path)
