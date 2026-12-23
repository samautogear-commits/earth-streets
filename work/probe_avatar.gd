extends SceneTree
# The avatar page, the parachute, driving and walking views in the real game, and what 44 people near the camera cost.
var town
func _initialize(): run()
func frames(n):
	for i in n: await process_frame
func snap(name): root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../p9_%s.png"%name))
func rides():
	# Every way the player's own body is seen: board, bike, car, falling, parachute
	var P=town.People
	for n in [town,town.play,town.mixer]:
		n.set_process_input(false)
		n.set_process_unhandled_input(false)
		n.set_process_unhandled_key_input(false)
	town.skateboard=true
	await frames(30)
	await close_up("board",1.0)
	town.skateboard=false
	for want in ["bike","scooter","touring","quad","sedan"]:
		for i in town.fleet.size():
			if town.fleet[i][1]!=want: continue
			var n=town.customize(i,town.pos,town.yaw)
			town.ride=town.cars.find(n)
			print("RIDE ",want," ",town.ride)
			town.third=true
			await frames(30)
			await close_up(want,.8)
			break
	town.ride=-1
	town.pos+=Vector3.UP*500.
	town.play.chute=1
	town.play.fall_v=Vector3.DOWN*40.
	town.third=true
	await frames(40)
	snap("dive")
	await close_up("dive_near",.6)
	town.play.chute=2
	await frames(40)
	snap("chute")
	await close_up("chute_near",.6)
func close_up(name,high):
	snap(name)
	var r=town.rider
	print(name," rider ",r.visible," ",r.global_position," cam ",town.cam.global_position)
	var c=Camera3D.new()
	town.add_child(c)
	c.fov=42
	c.current=true
	var at=r.global_position+Vector3.UP*high
	c.look_at_from_position(at+r.global_basis.orthonormalized()*Vector3(1.9,.7,-2.2),at)
	for i in 3:
		await process_frame
		at=r.global_position+Vector3.UP*high
		c.look_at_from_position(at+r.global_basis.orthonormalized()*Vector3(1.9,.7,-2.2),at)
	snap(name+"_n")
	c.queue_free()
	town.cam.current=true
	await frames(2)
func run():
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(Vector2i(1920,1080))
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-avatar.bin"
	var t=Time.get_ticks_msec()
	root.add_child(town)
	print("start ms ",Time.get_ticks_msec()-t)
	await process_frame
	town.checking=true
	town.muted=true
	town.menu("items")
	town.open_grid(7)
	town.avatar.open()
	await frames(20)
	snap("page")
	for j in 6:
		t=Time.get_ticks_usec()
		town.avatar.look=town.avatar.LOOKS[j].duplicate()
		town.avatar.changed=true
		town.avatar.update(0.)
		print("change ms ",(Time.get_ticks_usec()-t)/1000.)
	await frames(5)
	snap("page2")
	town.avatar.leave()
	town.close()
	town.hour=11.
	town.trip("100 York")
	var end=Time.get_ticks_msec()+9000
	while Time.get_ticks_msec()<end: await process_frame
	town.third=true
	await frames(10)
	snap("walk")
	if OS.get_cmdline_user_args().has("ride"):
		await rides()
		town.finish()
		quit()
		return
	# The crowd in front of the camera, measured with and without
	var pos=town.cam.global_position
	var out=-town.cam.global_basis.z
	out.y=0
	out=out.normalized()
	var side=out.cross(Vector3.UP)
	var crowd=[]
	for i in 44:
		var n=Node3D.new()
		town.add_child(n)
		town.People.dress(n,i)
		var q=pos+out*(3.5+(i/11)*3.5)+side*((i%11-5)*1.1)
		q.y=town.land_y(q)
		n.position=q
		n.rotation.y=i*.7
		crowd.append(n)
	for on in [true,false,true,false]:
		for n in crowd: n.visible=on
		await frames(20)
		var g=0.
		var c=0.
		for i in 60:
			var u=Time.get_ticks_usec()
			if on:
				for n in crowd: town.People.gait(n,town.elapsed*4.+n.rotation.y,.42)
			c+=(Time.get_ticks_usec()-u)/60000.
			await process_frame
			g+=RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())/60.
		print("crowd ",on," GPU ms %.2f gait CPU ms %.2f prims %d draws %d"%[g,c,Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		if on: snap("crowd")
	town.finish()
	quit()
