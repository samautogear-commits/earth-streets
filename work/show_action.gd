extends "res://../show_real.gd"
# Pictures and checks of the action: guns crash blast tank drift fly dig build craft
var tiles=[]
var errors=0
func ok(name1,good,extra=""):
	print(("PASS " if good else "FAIL ")+name1+("  "+str(extra) if str(extra)!="" else ""))
	if not good: errors+=1
func grab(w=640,h=360):
	print("INFO fps %.0f  at %.1f s"%[Engine.get_frames_per_second(),(Time.get_ticks_msec()-began)/1000.])
	if DisplayServer.get_name()=="headless":
		await process_frame
		return
	await RenderingServer.frame_post_draw
	var i=root.get_texture().get_image()
	i.resize(w,h,Image.INTERPOLATE_LANCZOS)
	i.convert(Image.FORMAT_RGB8)
	tiles.append(i)
func sheet(label,across=3):
	if tiles.is_empty(): return
	var a=tiles[0].get_size()
	var out=Image.create(a.x*across,a.y*ceili(tiles.size()/float(across)),false,Image.FORMAT_RGB8)
	for i in tiles.size(): out.blit_rect(tiles[i],Rect2i(Vector2i.ZERO,a),Vector2i(i%across*a.x,int(i/across)*a.y))
	out.save_png(ProjectSettings.globalize_path("res://../%s_%s.png"%[prefix,label]))
	print("SHOT ",label)
	tiles.clear()
func key(k,down):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=down
	Input.parse_input_event(e)
func button(b,down):
	var e=InputEventMouseButton.new()
	e.button_index=b
	e.pressed=down
	Input.parse_input_event(e)
func settle(t):
	var end=town.elapsed+t
	while town.elapsed<end: await process_frame
func pose_at(x,z,yaw):
	town.travel(town.york_ground(x,z),yaw)
	town.close()
	town.input_delay=0.
func ride(i,at,yaw):
	var n=town.customize(i,at,yaw)
	town.ride=town.cars.find(n)
	town.pos=at
	town.yaw=yaw
	town.look=0.
	town.pitch=0.
	town.speed=0.
	town.third=true
	return n
func find(name1):
	for i in town.fleet.size(): if town.fleet[i][0]==name1: return i
	return -1
func lane():
	# A long straight piece of road: [start, yaw]
	var c=town.chunks[town.origin_id][0]
	var best=null
	var long=0.
	for v in c.verts.size():
		for l in c.links[v]:
			if l[1]<7.: continue
			var a=c.verts[v]
			var b=c.verts[l[0]]
			var d=a.direction_to(b)
			var at=l[0]
			var was=v
			var total=a.distance_to(b)
			while total<420.:
				var go=null
				for q in c.links[at]:
					if q[0]!=was and c.verts[at].direction_to(c.verts[q[0]]).dot(d)>.997: go=q[0]
				if go==null: break
				total+=c.verts[at].distance_to(c.verts[go])
				was=at
				at=go
			if total>long:
				long=total
				best=[a,d]
	var o=town.relative(town.origin_id)+Vector3(best[0].x+best[1].x*8.,0,best[0].y+best[1].y*8.)
	o.y=town.land_y(o)
	print("lane ",long)
	return [o,atan2(-best[1].x,-best[1].y),best[1]]
func run():
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
	DisplayServer.window_set_size(Vector2i(960,540))
	DisplayServer.window_set_position(Vector2i(-4200,0))
	town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-action%s.bin"%prefix
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	town.close()
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	town.trip("100 York")
	town.hour=10.
	town.life.choose("Fair")
	await until(30,func(): return town.chunks.size()>=2)
	mark("tiles")
	await ready_near(18)
	mark("ready")
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	for p in only:
		await call(p)
		mark(p)
	print("ERRORS ",errors)
	town.finish()
	await frames(3)
	quit()
func guns():
	pose_at(24,14,2.4)
	await frames(10)
	for k in 10:
		town.equip(k*50+[0,0,10,0,20,0,20,0,10,20][k]+[0,1,0,4,0,6,2,0,0,1][k])
		await frames(8)
		await grab()
	button(MOUSE_BUTTON_LEFT,true)
	town.equip(50)
	town.ammo=30
	await settle(.35)
	await grab()
	button(MOUSE_BUTTON_LEFT,false)
	town.reload_time=0.
	town.arms.reload()
	await settle(.8)
	await grab()
	sheet("guns")
	button(MOUSE_BUTTON_RIGHT,true)
	for i in [0,50,60,155,200,450]:
		town.equip(i)
		await settle(.7)
		await grab()
	button(MOUSE_BUTTON_RIGHT,false)
	sheet("aim")
func outside(off,aim=Vector3(0,.7,0)):
	# A picture of the vehicle from beside it.
	var n=town.cars[town.ride] if town.ride>=0 else null
	var g=Transform3D(Basis(Vector3.UP,town.yaw),town.pos)
	town.menu("photo")
	town.cam.global_position=g*off
	town.cam.global_position.y=maxf(town.cam.global_position.y,town.land_y(town.cam.global_position)+.4)
	town.cam.look_at(g*aim)
	town.ui.visible=false
	await frames(3)
	await grab()
	town.menu("")
	town.ui.visible=true
func drift():
	var l=lane()
	var n=ride(find("Muscle car"),l[0],l[1])
	key(KEY_W,true)
	var t=town.elapsed
	var got=-1.
	while town.elapsed-t<9. and town.speed<26.8: await process_frame
	got=town.elapsed-t
	ok("muscle car 0-60 mph in 4 to 8 s",got>3.5 and got<8.,"%.1f s"%got)
	await grab()
	var x=town.pos
	key(KEY_W,false)
	key(KEY_S,true)
	var was=town.speed
	while town.speed>.5:
		await process_frame
		if was-town.speed>2.: print("INFO knock %.1f to %.1f after %.0f m  "%[was,town.speed,x.distance_to(town.pos)],near_by())
		was=town.speed
	ok("stops from 60 in 30 to 60 m",x.distance_to(town.pos)>28. and x.distance_to(town.pos)<62.,"%.0f m"%x.distance_to(town.pos))
	key(KEY_S,false)
	town.pos=l[0]
	town.speed=0.
	key(KEY_W,true)
	await settle(3.2)
	print("INFO before the slide ",town.speed," ",town.drv.v)
	key(KEY_A,true)
	await settle(.35)
	key(KEY_SPACE,true)
	await settle(.45)
	var side=absf(town.drv.v.dot(town.forward().cross(Vector3.UP)))
	ok("handbrake slides the tail",side>1.2 and town.drv.slip>.1,"%.1f m/s sideways"%side)
	await grab()
	await settle(.35)
	await outside(Vector3(-4.5,1.6,-5.))
	key(KEY_SPACE,false)
	key(KEY_A,false)
	key(KEY_W,false)
	await settle(1.)
	var dirt=find("Yamaha YZ250F")
	n=ride(dirt,l[0],l[1])
	key(KEY_W,true)
	await settle(2.4)
	key(KEY_D,true)
	await settle(.6)
	ok("a motorcycle leans into the bend",absf(town.drv.tilt_bike)>.15,"%.0f deg"%rad_to_deg(town.drv.tilt_bike))
	await grab()
	await outside(Vector3(-2.6,1.2,-3.4))
	key(KEY_D,false)
	key(KEY_W,false)
	sheet("drive")
func crash():
	var l=lane()
	var n=ride(find("Family sedan"),l[0],l[1])
	# A standing car across the lane
	var f=Vector3(l[2].x,0,l[2].y)
	var other=town.customize(find("Crossover"),l[0]+f*42.,l[1]+1.2)
	other.position.y=town.land_y(other.position)
	await settle(.3)
	town.speed=25.
	key(KEY_W,true)
	var t=town.elapsed
	while town.elapsed-t<4. and not other.has_meta("L"): await process_frame
	key(KEY_W,false)
	ok("the other car is thrown",other.has_meta("L"),"%.1f m/s"%(other.get_meta("L").v.length() if other.has_meta("L") else 0.))
	ok("your car slows down",town.speed<19.,"%.1f"%town.speed)
	await settle(.12)
	await grab()
	await settle(.5)
	await grab()
	ok("both are dented",n.has_meta("dents") and other.has_meta("dents"))
	await settle(1.2)
	await outside(Vector3(-4.,1.8,-6.),Vector3(0,.5,-2.))
	ok("nobody inside anybody",town.pos.distance_to(other.position)>3.,"%.1f m"%town.pos.distance_to(other.position))
	var m=town.action1
	m.hurt({"n":other,"kind":"car","i":town.cars.find(other)},9999.,other.position)
	await frames(4)
	await grab()
	await settle(.25)
	await grab()
	await settle(1.)
	await grab()
	await settle(3.)
	ok("the wreck is burnt out",other.get_meta("burnt",false))
	var g=other.global_transform
	town.menu("photo")
	town.cam.global_position=other.position+Vector3(4.,2.2,4.)
	town.cam.look_at(other.position+Vector3.UP*.5)
	await grab()
	town.menu("")
	town.action1.hurt({"n":n,"kind":"mine"},9999.,n.position)
	await frames(3)
	ok("thrown out when your car blows up",town.ride==-1)
	await settle(8.)
	for c in [n,other]: ok("a wreck does not stand on its nose",absf(c.global_basis.z.normalized().y)<.6,"%.2f"%c.global_basis.z.normalized().y)
	await settle(.3)
	await grab()
	sheet("crash")
func near_by()->String:
	# What stands closest, for when a drive goes wrong: distance ahead and the kind of thing.
	var out=[]
	for d in town.traffic1.drivers:
		if is_instance_valid(d.n) and d.n.position.distance_to(town.pos)<9.: out.append("traffic %.1f"%d.n.position.distance_to(town.pos))
	for n in town.cars:
		if is_instance_valid(n) and n.position.distance_to(town.pos)<9. and n.position.distance_to(town.pos)>.5: out.append("parked %.1f"%n.position.distance_to(town.pos))
	return ", ".join(out)
func tank():
	var l=lane()
	var n=ride(find("Tank"),l[0],l[1])
	town.pitch=-.05
	key(KEY_W,true)
	var from=town.pos
	for k in 15:
		await settle(1.)
		print("INFO tank ",k+1," s  %.0f mph  %.0f m  "%[town.speed*2.237,from.distance_to(town.pos)],near_by())
	ok("tank top speed about 35 mph",town.speed>10. and town.speed<17.,"%.0f mph"%(town.speed*2.237))
	key(KEY_W,false)
	await grab()
	var f=Vector3(l[2].x,0,l[2].y)
	var other=town.customize(find("Family sedan"),town.pos+f*48.,l[1]+1.)
	other.position.y=town.land_y(other.position)
	await settle(2.5)
	town.input_delay=0.
	var c=other.position+Vector3.UP*.7-(town.pos+Vector3.UP*1.78)
	town.pitch=asin(c.normalized().y)-.10
	town.look=wrapf(atan2(-c.x,-c.z)-town.yaw,-PI,PI)
	await settle(2.)
	button(MOUSE_BUTTON_LEFT,true)
	await frames(3)
	await grab()
	button(MOUSE_BUTTON_LEFT,false)
	ok("the gun fired",town.drv.load_t>0.)
	await settle(.35)
	await grab()
	await settle(1.)
	await grab()
	ok("the shell wrecked the car",other.get_meta("burnt",false))
	await outside(Vector3(-6.,2.4,-8.),Vector3(0,1.2,0))
	key(KEY_A,true)
	await settle(1.5)
	key(KEY_A,false)
	await grab()
	sheet("tank")
func fly():
	pose_at(24,14,2.4)
	await settle(.3)
	for i in 2:
		key(KEY_SPACE,true)
		await frames(2)
		key(KEY_SPACE,false)
		await frames(2)
	ok("two presses of Space take off",town.flying.on)
	key(KEY_SPACE,true)
	await settle(2.2)
	key(KEY_SPACE,false)
	await settle(2.8)
	ok("hovers in the air",town.pos.y>town.land_y(town.pos)+12. and town.flying.v.length()<1.5,"%.1f m up"%(town.pos.y-town.land_y(town.pos)))
	await grab()
	town.pitch=.12
	key(KEY_W,true)
	await settle(1.8)
	await grab()
	key(KEY_CTRL,true)
	await settle(2.2)
	ok("full speed",town.flying.v.length()>100.,"%.0f mph"%(town.flying.v.length()*2.237))
	await grab()
	key(KEY_CTRL,false)
	key(KEY_W,false)
	await settle(2.5)
	for a in [Vector3(0,.2,-4.),Vector3(-4.,.6,0)]: await outside(a,Vector3(0,1.,0))
	key(KEY_W,true)
	await settle(1.6)
	await outside(Vector3(-4.6,.9,-2.),Vector3(0,1.,0))
	key(KEY_W,false)
	for i in 2:
		key(KEY_SPACE,true)
		await frames(2)
		key(KEY_SPACE,false)
		await frames(2)
	ok("two more presses stop",not town.flying.on)
	sheet("fly")
func mined(t):
	button(MOUSE_BUTTON_LEFT,true)
	await settle(t)
	button(MOUSE_BUTTON_LEFT,false)
	await settle(.15)
func dig():
	var m=town.mine
	pose_at(24,14,2.4)
	town.equip(-1)
	await settle(.6)
	var top=town.pos.y
	town.pos=Vector3(roundf(town.pos.x),town.pos.y,roundf(town.pos.z))
	town.pitch=-1.55
	button(MOUSE_BUTTON_LEFT,true)
	await settle(.25)
	await grab()
	await settle(1.6)
	button(MOUSE_BUTTON_LEFT,false)
	await settle(.6)
	ok("mining the lawn makes a hole you drop into",town.pos.y<top-.7,"%.1f m down"%(top-town.pos.y))
	ok("dirt picked up",m.stock.get(2,0)>0,m.stock)
	for i in 5:
		m.dig()
		await settle(.5)
	ok("a shaft goes down block by block",town.pos.y<top-3.5,"%.1f"%(top-town.pos.y))
	ok("free to stand in it",not town.blocked(town.pos))
	town.yaw=0.
	for i in 5:
		for a in [-.75,-.1]:
			town.pitch=a
			m.dig()
		await frames(2)
	town.pitch=-.1
	key(KEY_W,true)
	await settle(1.)
	key(KEY_W,false)
	ok("a tunnel can be walked",Vector2(town.pos.x-town.york_ground(24,14).x,town.pos.z-town.york_ground(24,14).z).length()>1.4)
	await settle(.4)
	await grab()
	# From above
	pose_at(21,11,2.4+PI)
	town.pos=town.york_ground(24,14)+Vector3(-2.6,0,-2.6)
	town.pos.y=town.support(town.pos)
	town.yaw=atan2(-2.6,-2.6)
	town.pitch=-.75
	await settle(.5)
	await grab()
	sheet("dig")
func inside():
	# Through the wall of the building at 100 York.
	var m=town.mine
	pose_at(24,14,2.4)
	town.equip(-1)
	await settle(.4)
	var hit=null
	town.pitch=0.
	var face1=town.yaw
	key(KEY_W,true)
	var t=town.elapsed
	while town.elapsed-t<14.:
		await process_frame
		town.pitch=0.
		town.yaw=face1
		hit=m.find(m.reach(),m.look(),1.9)
		if hit!=null: break
	key(KEY_W,false)
	ok("walked up to a wall",hit!=null,hit)
	if hit==null: return
	town.yaw=atan2(hit.normal.x,hit.normal.z) if absf(hit.normal.y)<.5 else town.yaw
	if absf(hit.normal.x)>.5: town.pos.z=roundf(town.pos.z)
	else: town.pos.x=roundf(town.pos.x)
	await grab()
	town.pitch=-.12
	await mined(1.)
	for n in 4:
		for y in [.5,1.5]: m.take(m.cell(town.pos+Vector3.UP*y+town.forward()*(.9+n)))
	town.pitch=0.
	await settle(.6)
	await grab()
	for d in [.1,.2,.4,.8]:
		var q=town.pos+town.forward()*d
		print("INFO step ",d," mine ",m.solid(q,.3)," near ",m.open_near(q)," town ",town.solid_at(q,.32)," body ",town.body_hits(q)," car ",town.action1.touching(q,.26)," fwd ",town.forward())
	key(KEY_W,true)
	for i in 5:
		await process_frame
		var q=town.pos+town.forward()*.077
		print("INFO frame ",town.pos," dt ",town.get_process_delta_time()," hits ",town.body_hits(q)," blocked ",town.blocked(q)," mine ",m.solid(q,.3)," train ",town.life.hits_train(q+Vector3.UP)," thin ",town.thin_hit(q,.3),town.thin_hit(town.pos,.3)," delay ",town.input_delay," here ",town.blocked(town.pos)," fling ",town.fling)
	await settle(1.6)
	print("INFO walk ",town.pos," page [",town.page,"] ride ",town.ride," W ",Input.is_key_pressed(KEY_W)," axis ",town.Keys.axis("foot","ahead","back")," mode ",town.mode_now()," edit ",town.edit.visible," chute ",town.play.chute," floor ",town.support(town.pos)," vy ",town.vy," room ",town.room," yaw ",town.yaw)
	key(KEY_W,false)
	await settle(.8)
	ok("walked into the building",m.lot(town.pos+Vector3.UP)!=null,[town.pos,m.air.keys(),m.find(m.reach(),m.look(),3.)])
	await grab()
	town.yaw+=2.4
	await settle(.3)
	await grab()
	sheet("inside",2)
func cave():
	var m=town.mine
	pose_at(24,14,2.4)
	town.equip(-1)
	await settle(.3)
	var best=null
	var at=m.cell(town.pos)
	for r in range(0,60,2):
		for a in 12:
			var x=at.x+roundi(cos(a*.5236)*r)
			var z=at.z+roundi(sin(a*.5236)*r)
			for y in range(at.y-24,at.y-9):
				if best==null and m.info(Vector3i(x,y,z))==-1 and m.info(Vector3i(x,y+1,z))==-1 and m.info(Vector3i(x,y-1,z))>0 and m.info(Vector3i(x+2,y,z))==-1: best=Vector3i(x,y,z)
		if best!=null: break
	ok("there are caves",best!=null,best)
	if best==null: return
	m.take(best)
	town.pos=Vector3(best)
	town.pitch=0.
	await settle(1.5)
	ok("the cave opens up",m.open.size()>40,m.open.size())
	ok("standing on its floor",town.pos.y>best.y-6. and not town.blocked(town.pos),town.pos.y-best.y)
	for i in 4:
		town.yaw=i*PI*.5
		await settle(.2)
		await grab()
	var seen={}
	for c in m.open:
		for d in m.DIR:
			var k=m.info(c+d)
			if k>=10: seen[k]=seen.get(k,0)+1
	print("INFO ores in sight ",seen," sections ",m.sections.size()," open ",m.open.size())
	for x in range(-40,40,2):
		for z in range(-40,40,2):
			for y in range(-50,-6,2):
				var k=m.info(at+Vector3i(x,y,z))
				seen[100+k]=seen.get(100+k,0)+1
	print("INFO in the ground ",seen)
	for k in [10,11,12,13,14]: ok(m.NAMES[k]+" exists",seen.get(100+k,0)>0)
	town.action1.explode(town.pos+m.look()*6.,1.2)
	await settle(.6)
	await grab()
	for k in m.NAMES: m.stock[k]=9
	m.stock[14]=0
	town.menus.open("craft",false)
	await frames(20)
	await grab()
	ok("craft a pickaxe",m.craft(1) and m.pick==2)
	ok("no diamonds, no diamond pickaxe",not m.craft(2))
	ok("craft a torch",m.craft(3))
	town.close()
	# Save and load
	town.savefile="user://city-qa.bin"
	var n1=m.air.size()
	town.save_game()
	m.regions={}
	m.stock={}
	m.pick=0
	town.checking=false
	town.resume_game()
	town.checking=true
	await settle(.5)
	ok("digging is saved",m.air.size()==n1,[m.air.size(),n1])
	ok("materials and pickaxe are saved",m.pick==2 and m.stock.get(12,0)>0)
	town.muted=true
	town.close()
	sheet("cave")
func tree():
	var m=town.mine
	pose_at(24,14,2.4)
	town.equip(-1)
	await settle(.3)
	var id=town.tile_coord(town.pos)
	var c=town.chunks[id][0]
	var best=null
	for p in c.tree_p:
		var q=town.relative(id)+p
		if best==null or q.distance_to(town.pos)<best.distance_to(town.pos): best=q
	town.pos=best+Vector3(0,.2,1.6)
	town.pos.y=town.support(town.pos)
	town.yaw=0.
	town.pitch=-.1
	await settle(.5)
	await grab()
	var posts=c.tree_cells.values().map(func(v): return v.size()).reduce(func(a,b): return a+b,0)
	button(MOUSE_BUTTON_LEFT,true)
	await settle(1.6)
	button(MOUSE_BUTTON_LEFT,false)
	await grab()
	await settle(1.5)
	await grab()
	ok("the tree is cut down",c.tree_cells.values().map(func(v): return v.size()).reduce(func(a,b): return a+b,0)<posts)
	ok("wood picked up",m.stock.get(9,0)>=3,m.stock)
	sheet("tree")
