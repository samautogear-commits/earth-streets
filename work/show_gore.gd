extends "res://../probe_gore.gd"
# Pictures of hits, bodies and blood, for judging by eye.
# Godot_console.exe --path york --script ../show_gore.gd -- <prefix> [scene,scene...]
# Scenes: impact air bonnet rest gun limb stain tracks crowd night rain roof back
var only=[]
var passed=false
func want(n): return only.is_empty() or n in only
func snapshot1(label,at,look,fov=52.):
	town.cam.global_position=at
	town.cam.look_at(look)
	town.cam.fov=fov
	town.hand.visible=false
	town.rider.visible=false
	town.ui.visible=false
	RenderingServer.global_shader_parameter_set("eye",at)
	await frames(14)
	var id=root.get_viewport_rid()
	var ms=0.
	for i in 12:
		await process_frame
		ms+=RenderingServer.viewport_get_measured_render_time_gpu(id)/12.
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../%s_%s.png"%[prefix,label]))
	print("SHOT %-10s GPU %.2f ms   bodies %d parts %d pools %d"%[label,ms,g.bodies.size(),g.parts.size(),g.pools.size()])
func side(): return Vector3(-way.z,0,way.x)
func run():
	var a=OS.get_cmdline_user_args()
	prefix=a[0] if a.size() else "g1"
	if a.size()>1: only=Array(a[1].split(","))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
	DisplayServer.window_set_size(Vector2i(1600,900))
	DisplayServer.window_set_position(Vector2i.ZERO)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-gore.bin"
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	town.close()
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	for n in [town,town.play,town.mixer]:
		n.set_process_input(false)
		n.set_process_unhandled_input(false)
		n.set_process_unhandled_key_input(false)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	town.life.choose("Fair")
	town.trip("100 York")
	town.hour=10.
	await settle(45000)
	await ready_near(15000)
	begin_test()
	town.travel(home,atan2(-way.x,-way.z))
	town.set_process(true)
	town.close()
	await ready_near(30000)
	town.set_process(false)
	town.traffic1.reset()
	for d in town.traffic1.drivers: d.n.visible=false
	if has_method("paint"):
		await call("paint")
		return
	var i=town.york_car+1
	var kind=1
	for v in [["impact",15.,.10,12],["bonnet",15.,.30,12],["air",19.,.62,4],["roof",31.,.38,6]]:
		if not want(v[0]): continue
		await hit_scene(i,v[1],v[2],v[3])
		var b=g.bodies[0] if g.bodies.size() else null
		var c=b.o+b.x[2] if b else home
		await snapshot1(v[0],c+side()*4.4-way*1.2+Vector3.UP*.9,c-way*.7,50.)
		g.reset()
	if want("rest"):
		await hit_scene(i,15.,1.2,3)
		await roll(0.,34.)
		var b=g.bodies[0]
		var c=b.o+b.x[2]
		town.ride=-1
		await snapshot1("rest",c+side()*2.1+way*1.3+Vector3.UP*1.7,c,50.)
		await snapshot1("rest_low",c+side()*1.7-way*1.7+Vector3.UP*.5,c+Vector3.UP*.1,45.)
		await snapshot1("rest_far",c+side()*4.-way*9.+Vector3.UP*2.2,c,50.)
		g.reset()
	if want("gun"):
		town.ride=-1
		town.pos=home
		var w=person(9,home+way*6.,atan2(way.x,way.z))
		await roll(0.,.05)
		var eye=home+Vector3.UP*1.6
		for k in 3: g.shot_at(eye,(w.n.position+Vector3(0,[1.25,1.32,1.60][k],0)+side()*[.05,-.06,0.][k]-eye).normalized(),190.,60)
		await roll(0.,.10)
		var c=w.n.position+Vector3.UP
		await snapshot1("gun_hit",c-way*1.6+side()*2.6+Vector3.UP*.5,c+way*.3)
		await roll(0.,22.)
		c=w.down.o+w.down.x[2]
		await snapshot1("gun_rest",c-way*1.2+side()*1.7+Vector3.UP*1.5,c)
		g.reset()
	if want("limb"):
		await hit_scene(i,34.,.45,7)
		var b=g.bodies[0]
		if g.parts.is_empty(): g.tear(b,"LegL",way*12.+Vector3.UP*3.)
		await roll(20.,.25)
		var c=g.parts[0].o+g.parts[0].x[2]
		await snapshot1("limb_air",c+side()*3.4+Vector3.UP*.4,c)
		await roll(0.,25.)
		c=g.parts[0].o+g.parts[0].x[2]
		await snapshot1("limb_rest",c+side()*1.2+way*.8+Vector3.UP*1.1,c,48.)
		c=b.o+b.x[2]
		await snapshot1("limb_body",c+side()*1.9+way*.8+Vector3.UP*1.6,c,50.)
		g.reset()
	if want("stain") or want("tracks"):
		for k in 3:
			await hit_scene(i,16.,.9,20+k*3,(k-1)*.45)
			if k<2: for b in g.bodies.duplicate(): g.free_body(b)
		var n=town.cars[town.ride]
		await snapshot1("stain",n.position-n.basis.z*4.2+n.basis.x*1.7+Vector3.UP*1.35,n.position-n.basis.z*1.4+Vector3.UP*.6,48.)
		# Drive on through a pool.
		town.speed=0.
		await roll(0.,20.)
		var b=g.bodies[0]
		car(i,b.n.position-way*9.+side()*.72,way)
		await roll(9.,3.3)
		var c=b.n.position+way*5.
		await snapshot1("tracks",c+way*7.+side()*2.2+Vector3.UP*2.1,c,52.)
		await snapshot1("tracks_near",b.n.position+way*3.2+side()*1.5+Vector3.UP*1.5,b.n.position+way*1.2,52.)
		g.reset()
	if want("crowd"):
		town.ride=-1
		town.pos=home
		var list=[]
		for k in 12:
			var w=person(k,home+way*(5.+k%6*1.7)+side()*(k%4-1.5)*1.6)
			w.a=0
			w.b=town.chunks[town.origin_id][0].links[0][0][0]
			w.trim0=0.
			w.trim1=0.
			w.side=3.
			w.p=Vector2(w.n.position.x,w.n.position.z)-Vector2(town.relative(w.id).x,town.relative(w.id).z)
			list.append(w)
		car(i,home-way*13.,way)
		for f in 75:
			town.speed=15.
			town.pos+=way*15.*DT
			town.pos.y=town.land_y(town.pos)
			town.traffic1.seat(town.cars[i],town.pos,town.yaw)
			town.elapsed+=DT
			for w in list: if w.down==null and w.fear>0.: town.traffic1.flee(w,DT)
			g.update(DT)
		await snapshot1("crowd",home+way*18.+side()*3.+Vector3.UP*2.2,home+way*7.+Vector3.UP*.7,58.)
		g.reset()
	if want("up"):
		town.ride=-1
		for face in 2:
			var b=drop_body(4+face*3,home+way*4.,way*(3. if face else -3.))
			b.fate="rise"
			b.hp=.8
			b.soaked=.05
			while not b.asleep: await roll(0.,.05)
			while b.state!="up": await roll(0.,.05)
			for k in 4:
				await roll(0.,[.55,.95,.8,.7][k])
				var c=b.n.position+Vector3.UP*.6
				await snapshot1("up%d%d"%[face,k],c+side()*3.,c,42.)
			g.reset()
	if want("wall"):
		town.ride=-1
		var q=near_wall()
		var flat=Vector3(q[0].x,0,q[0].z)
		var w=person(9,flat)
		g.shot_at(q[0]-q[1]*6.+Vector3.UP*.1,q[1],60.,0)
		for k in 2: g.burst(q[0],q[1]*8.,1.)
		await roll(0.,7.)
		await snapshot1("wall",q[0]-q[1]*2.6+q[1].cross(Vector3.UP)*2.4+Vector3.UP*.4,q[0]+q[1]*1.2-Vector3.UP*.4,55.)
		g.reset()
	if want("gpu"):
		town.ride=-1
		for k in 6: drop_body(k,home+way*(k*1.3)+side()*(k%2*1.4),Vector3(2,2,1))
		for b in g.bodies:
			b.fate="dead"
			b.hp=0.
			for j in 3: g.burst(b.n.position+Vector3.UP,way*6.,1.)
		await roll(0.,30.)
		var c=home+way*3.
		await snapshot1("gpu",c-way*6.+Vector3.UP*2.2,c,60.)
		var t=[[],[]]
		for r in 24:
			for n in [g.splat_mm,g.pool_mm]: n.visible=r%2==0
			for f in 12:
				await process_frame
				if f>5: t[r%2].append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		for q in t: q.sort()
		print("SHOT blood costs %.2f ms on the GPU (%.2f with, %.2f without)"%[t[0][36]-t[1][36],t[0][36],t[1][36]])
		g.reset()
	for v in [["night",22.,0.],["rain",15.,1.]]:
		if not want(v[0]): continue
		await hit_scene(i,15.,1.1,15)
		await roll(0.,26.)
		town.hour=v[1]
		var c=g.bodies[0].o+g.bodies[0].x[2]
		if v[2]>0.: sky_now("Rain")
		town.gfx.level=2
		car(i,c-way*9.-side()*.8,way)
		town.speed=0.
		town.set_process(true)
		town.third=true
		await frames(20)
		town.set_process(false)
		await snapshot1(v[0],c+side()*2.6-way*2.6+Vector3.UP*1.4,c,50.)
		sky_now("Fair")
		town.hour=10.
		town.set_process(true)
		await frames(5)
		town.set_process(false)
		g.reset()
	town.finish()
func hit_scene(i,v,after,who,off=0.):
	g.rng.seed=who*7+1
	var w=person(who,home+way*14.+side()*off,atan2(-way.z,way.x))
	car(i,home,way)
	await roll(v,40./60.,INF)
	while w.down==null: await roll(v,DT*1.5)
	await roll(v,after,.25)
	town.traffic1.walkers.map(func(q): q.n.visible=q.on)
