extends "res://../claude_snap.gd"
# Pictures and checks of the 2028 features. Same arguments as claude_snap.gd.
# Parts: jobs weather train sky city sites
func snap(label,ui=true):
	if DisplayServer.get_name()=="headless": return
	town.close()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	town.ui.visible=ui
	await frames(4)
	keep(ProjectSettings.globalize_path("res://../%s_%s.png"%[prefix,label]))
	print("SNAP ",label)
func until(limit,test):
	var end=Time.get_ticks_msec()+limit*1000
	while Time.get_ticks_msec()<end and not test.call(): await process_frame
	return test.call()
func sky_now(name):
	town.life.choose(name)
	var s=town.life.SKIES[name]
	town.life.cloud=s[0]
	town.life.rain_now=s[1]
	town.life.wet=s[1]
	town.life.snow_now=s[2]
	town.life.snow=s[2]
	town.life.mist=s[3]
func ok(name,good,more=""): print("PASS " if good else "FAIL ",name,"  ",more)
var own="user://claude-qa-%d-city-qa.bin"%OS.get_process_id()
func _finalize():
	if FileAccess.file_exists(own): DirAccess.remove_absolute(own)
func run():
	town=load("res://town.tscn").instantiate()
	# A fresh save each run: an old one brings back wherever the last run left the vehicles.
	town.savefile=own
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	town.close()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	town.life.choose("Fair")
	if part!="city": town.trip("100 York")
	town.hour=10.
	if part!="city": await settle(45000)
	await ready_near(15000)
	await call(part)
	town.finish()
func jobs():
	town.play.intro=4.
	await snap("intro")
	town.play.intro=0.
	await until(3,func(): return false)
	await snap("walk")
	# Drive the taxi job from start to finish by moving the car to each stop.
	town.ride=town.york_car+3
	town.pos=town.cars[town.ride].position
	town.yaw=town.cars[town.ride].rotation.y
	town.third=true
	town.play.start("taxi")
	ok("taxi starts",town.play.job=="taxi")
	ok("route found",await until(25,func(): return town.play.route.size()>4),"points %d"%town.play.route.size())
	if town.play.route.size()>6:
		var a=town.play.route[2]
		var b=town.play.route[4]
		town.pos=Vector3(a.x,0,a.y)
		town.pos.y=town.land_y(town.pos)
		town.yaw=atan2(-(b-a).x,-(b-a).y)
	await until(3,func(): return false)
	await snap("taxi")
	if town.play.goal!=Vector3.INF: town.pos=town.play.goal
	town.speed=0
	await frames(20)
	var first=town.play.goal
	ok("passenger waits",is_instance_valid(town.play.fare) or town.play.stage==1)
	if town.play.goal!=Vector3.INF: town.pos=town.play.goal
	await frames(20)
	ok("passenger in",town.play.stage==1)
	if town.play.goal!=Vector3.INF: town.pos=town.play.goal
	town.speed=0
	await frames(20)
	ok("fare paid",town.play.cash>0 and town.play.job=="","$%d"%town.play.cash)
	var had=town.play.cash
	town.trip("100 York")
	await settle(20000)
	town.play.start("delivery")
	for i in 4:
		if town.play.goal!=Vector3.INF: town.pos=town.play.goal
		await frames(6)
	ok("delivery paid",town.play.cash>had and town.play.job=="","$%d"%town.play.cash)
	town.trip("100 York")
	await settle(20000)
	town.ride=town.york_car+3
	town.pos=town.cars[town.ride].position
	town.play.start("race")
	ok("race planned",await until(25,func(): return town.play.gates.size()>0),"gates %d"%town.play.gates.size())
	await frames(5)
	await snap("race")
	await until(6,func(): return town.play.countdown<=0.)
	for i in 40:
		if town.play.job=="": break
		if town.play.goal!=Vector3.INF: town.pos=town.play.goal
		await frames(3)
	ok("race finished",town.play.records.size()>0,str(town.play.records))
	# Stars
	town.ride=-1
	town.trip("100 York")
	await settle(20000)
	var c=town.chunks[town.origin_id][0]
	ok("stars placed",c.stars.size()==10,str(c.stars.size()))
	var s=c.stars[0]
	town.pos=town.relative(town.origin_id)+s+Vector3(0,0,7)
	await until(1.2,func(): return false)
	await look_from(town.pos,town.relative(town.origin_id)+s,1.7)
	await snap("star")
	town.pos=town.relative(town.origin_id)+s
	await frames(5)
	ok("star collected",town.play.found.size()>0,str(town.play.found.keys()))
	# Saving
	var cash=town.play.cash
	town.save_game()
	town.play.cash=0
	town.play.found={}
	town.resume_game()
	ok("progress saved",town.play.cash==cash and town.play.found.size()>0,"$%d"%town.play.cash)
	# Browser with the new entries
	town.menu("browse")
	town.choose(5) if town.has_method("choose") and false else null
	await frames(5)
	keep(ProjectSettings.globalize_path("res://../%s_menu.png"%prefix))
func weather():
	for row in [["Rain",14.],["Storm",21.5],["Snow",11.],["Fog",8.],["Cloudy",15.],["Clear",18.9]]:
		town.hour=row[1]
		sky_now(row[0])
		await until(4,func(): return false)
		town.hour=row[1]
		await snap(row[0].to_lower())
func train():
	var n=0
	for id in town.chunks: n+=town.chunks[id][0].tracks.size()
	print("tracks ",n)
	var running=await until(20,func(): return town.life.trains.any(func(t): return t.path.size()>0))
	ok("train runs",running)
	if not running: return
	var t=town.life.trains.filter(func(x): return x.path.size()>0)[0]
	print("line ",t.far[-1]," stops ",t.stops)
	# Watch it pass.
	await until(2,func(): return false)
	var ahead=town.life.along(t,t.s+70)
	var side=(town.life.along(t,t.s+80)-ahead).normalized().cross(Vector3.UP)
	town.pos=ahead+side*11
	town.pos.y=town.land_y(town.pos)
	await until(1.2,func(): return false)
	var at=t.cars[1].position
	town.yaw=atan2(-(at-town.pos).x,-(at-town.pos).z)
	town.pitch=.03
	await snap("train")
	if t.stops.size():
		t.s=t.stops[0]-60.
		t.v=9.
		ok("train stops",await until(25,func(): return t.v==0. and t.wait>0.))
		t.wait=60.
		await frames(3)
		town.pos=t.cars[2].global_transform*Vector3(3.2,-.2,0)
		town.pos.y=town.land_y(town.pos)
		ok("can board",town.action()=="board train",town.action())
		town.interact()
		await frames(5)
		ok("on board",town.aboard!=null)
		t.wait=.1
		await until(7,func(): return false)
		ok("moves with train",town.aboard!=null and t.v>3.,"%.1f m/s"%t.v)
		await snap("inside")
		town.third=true
		await frames(3)
		await snap("ride")
		town.third=false
		t.v=0.
		t.wait=20.
		await frames(3)
		town.interact()
		await frames(3)
		ok("got off",town.aboard==null and not town.blocked(town.pos))
func sky():
	var h=-1
	for i in town.cars.size(): if town.types[i]==2: h=i
	if h<0:
		for i in town.cars.size(): if town.types[i]==1: h=i
	town.ride=h
	town.pos+=Vector3.UP*620
	town.third=true
	await frames(10)
	town.play.start("race")
	ok("sky race",town.play.job=="sky","rings %d"%town.play.gates.size())
	await snap("rings")
	town.play.cancel("test")
	town.pos.y=town.land_y(town.pos)+620
	town.interact()
	ok("jumped",town.play.chute==1 and town.ride<0)
	await until(4,func(): return false)
	await snap("fall")
	town.test_key(KEY_SPACE,true)
	await frames(3)
	town.test_key(KEY_SPACE,false)
	ok("parachute",town.play.chute==2)
	await until(5,func(): return false)
	town.pitch=-.1
	await snap("chute")
	town.pos.y=town.land_y(town.pos)+12
	ok("landed",await until(12,func(): return town.play.chute==0),"$%d"%town.play.cash)
	await frames(30)
	ok("standing",absf(town.pos.y-town.support(town.pos))<.3 and not town.blocked(town.pos))
	town.play.toggle_drone()
	town.play.drone_p=town.pos+Vector3(0,75,60)
	town.play.drone_look=Vector2(0,-.35)
	await until(2,func(): return false)
	await snap("drone")
	town.play.toggle_drone()
	ok("drone back",not town.play.drone)
func city():
	town.trip("Times Square")
	await until(40,func(): return town.chunks.size()>=5)
	await ready_near(20000)
	town.hour=21.5
	sky_now("Rain")
	await until(4,func(): return false)
	await snap("rain")
	sky_now("Fair")
	town.pos+=Vector3.UP*170
	town.pitch=-.25
	town.menu("photo")
	town.hour=19.7
	await frames(20)
	keep(ProjectSettings.globalize_path("res://../%s_dusk.png"%prefix))
func sites():
	# One look at each kind of new place.
	var want={"hoop":15.,"swing":13.,"statue":9.,"fuel":20.,"busstop":9.,"goal":26.,"net":20.,"grave0":13.,"gazebo":15.,"fountain":14.,"subway":10.}
	for name in want:
		var best=null
		for id in town.chunks:
			var c=town.chunks[id][0]
			for row in c.props.get(name,[]) if c.get("props") is Dictionary else []:
				var p=(row if row is Vector3 else row[0])
				var q=town.relative(id)+(p if p is Vector3 else Vector3(p.x,0,p.y))
				if best==null or q.distance_to(town.pos)<best.distance_to(town.pos): best=q
		if best==null:
			print("none ",name)
			continue
		var from=best+Vector3(want[name]*.75,0,want[name]*.65)
		await look_from(from,best+Vector3.UP*1.2,2.6)
		await snap(name,false)
