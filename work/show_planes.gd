extends "res://../show_vic.gd"
# Every aircraft family from the menu: take off, climb, turn, land, get out. Parts: planes0 planes1 planes2 abroad
# Run with --headless --fixed-fps 60: game time then passes faster than real time.
func run():
	town=load("res://town.tscn").instantiate()
	town.savefile=own
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	town.close()
	await call(part)
	town.finish()
func wait(seconds,test=func(): return false):
	var end=town.elapsed+seconds
	while town.elapsed<end and not test.call(): await process_frame
	return test.call()
func crashed(): return town.message.begins_with("Back at")
func planes(third):
	var seen={}
	for row in town.entries[1]:
		var f=town.fleet[row[1]][1]
		if town.mode(row[1])==1 and not seen.has(f): seen[f]=row
	var names=seen.keys()
	for k in names.size():
		if OS.get_environment("ONLY")!="" and not names[k] in OS.get_environment("ONLY").split(","): continue
		if (names[k]!="plane jumbo" if third<0 else k%3!=third): continue
		for c in town.cars:
			if c.has_meta("plane"): c.position=Vector3(2600+60*town.cars.find(c),34,2600)
		town.trip("100 York")
		town.open_grid(1)
		town.choose(seen[names[k]])
		await frames(4)
		var t0=town.elapsed
		town.test_key(KEY_W,true)
		var up=await wait(14.,func(): return not town.on_ground)
		var off=town.elapsed-t0
		await wait(9.)
		var high=town.pos.y-town.land_y(town.pos)
		town.test_key(KEY_A,true)
		var y0=town.yaw
		await wait(3.)
		town.test_key(KEY_A,false)
		town.test_key(KEY_W,false)
		var turn=rad_to_deg(angle_difference(y0,town.yaw))
		var flown=not crashed()
		# Landing: over the start of the runway, engine idle, wheel up for a gentle descent.
		town.message=""
		town.pos=town.nearest_strip(town.pos)+Vector3.UP*14.
		town.yaw=-.843
		town.speed=town.trim_speed*1.35
		town.reset_flight()
		town.on_ground=false
		town.auto_launch=false
		town.set_wheel_pitch(-1.)
		var down=await wait(25.,func(): return town.on_ground or crashed())
		var sink=town.landing_speed
		town.test_key(KEY_SPACE,true)
		await wait(12.,func(): return town.speed<.5)
		town.test_key(KEY_SPACE,false)
		var stopped=town.speed<2. and not crashed()
		print("INFO before ",names[k]," up ",up," flown ",flown," down ",down," stopped ",stopped," msg ",town.message," y ",town.pos.y," support ",town.support(town.pos)," speed ",town.speed," action ",town.action()," ground ",town.ground(town.pos)," ride ",town.ride)
		town.interact()
		print("INFO after ",town.ride," pos ",town.pos," blocked ",town.blocked(town.pos)," touching ",town.action1.touching(town.pos,.26)," land ",town.land_y(town.pos)," chunk ",town.chunks.has(town.tile_coord(town.pos))," note ",town.notice if "notice" in town else "")

		await frames(3)
		ok(names[k],up and flown and high>25. and turn>15. and down and stopped and town.ride<0 and not town.blocked(town.pos),"up in %.1f s, %d m high, turned %d deg in 3 s, touched down at %.1f m/s, stopped %s, got out %s"%[off,high,turn,sink,stopped,town.ride<0])
func planes0(): await planes(0)
func planes1(): await planes(1)
func planes2(): await planes(2)
func abroad():
	# In Paris a plane starts in the air, right where you are.
	town.trip("Paris")
	await wait(4.)
	for name in ["plane trainer","plane jumbo","jet"]:
		for row in town.entries[1]:
			if town.fleet[row[1]][1]!=name: continue
			town.open_grid(1)
			town.choose(row)
			break
		await wait(8.)
		var g=town.coordinates(town.pos)
		ok("in the air over Paris: "+name,not town.on_ground and not crashed() and not town.stalled and town.pos.y>250. and absf(g[0]-48.86)<.1,"%d m, %d m/s"%[town.pos.y-town.land_y(town.pos),town.speed])
	var kept=town.pos
	town.save_game()
	town.resume_game()
	ok("saved in flight",town.types[town.ride]==1 and town.pos.distance_to(kept)<30. and not town.on_ground)
	town.test_key(KEY_P,true)
	town.test_key(KEY_P,false)
	await wait(2.)
	ok("P goes to the runway",town.on_ground and town.types[town.ride]==1)
func jumbo():
	await planes(-1)
