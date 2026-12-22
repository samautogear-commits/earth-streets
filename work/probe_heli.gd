extends "res://../show_vic.gd"
# What stops the helicopter: prints its path while W is held.
func heli():
	var h=town.types.find(2)
	town.ride=h
	town.pos=town.cars[h].position
	town.third=true
	town.close()
	print("LOG start ",town.pos," ground ",town.land_y(town.pos)," hits ",town.rotor_hits(town.pos)," page ",town.page)
	town.test_key(KEY_E,true)
	for i in 6:
		await until(.5,func(): return false)
		print("LOG up ",town.pos," v ",town.rotor_velocity," hits ",town.rotor_hits(town.pos))
	town.test_key(KEY_E,false)
	town.test_key(KEY_W,true)
	for i in 8:
		await until(.6,func(): return false)
		print("LOG ahead ",town.pos," v ",town.rotor_velocity," tilt ",town.tilt," key ",Input.is_key_pressed(KEY_W)," page '",town.page,"' ride ",town.ride," wait ",town.pending_landing," msg ",town.message)
	town.test_key(KEY_W,false)
func afterplane():
	town.runway_reset()
	await until(4,func(): return false)
	town.close()
	town.test_key(KEY_W,true)
	await until(20,func(): return town.pos.y-town.land_y(town.pos)>60.)
	town.test_key(KEY_W,false)
	town.trip("100 York")
	await frames(30)
	var h=town.types.find(2)
	town.ride=h
	town.pos=town.cars[h].position
	town.third=true
	town.close()
	var say=func(t): print("LOG ",t," ",town.pos," v ",town.rotor_velocity," hits ",town.rotor_hits(town.pos)," page '",town.page,"' ride ",town.ride,"=",h," wait ",town.pending_landing," fps ",Engine.get_frames_per_second()," msg ",town.message)
	say.call("start")
	var start=town.pos.y
	town.test_key(KEY_E,true)
	for i in 6:
		await until(1.5,func(): return town.pos.y>start+30.)
		say.call("up")
		if town.pos.y>start+30.: break
	town.test_key(KEY_E,false)
	town.test_key(KEY_W,true)
	for i in 5:
		await until(1.,func(): return false)
		say.call("ahead")
	town.test_key(KEY_W,false)
func blockers():
	town.runway_reset()
	await until(4,func(): return false)
	town.close()
	town.trip("100 York")
	await frames(30)
	for round1 in 3:
		var h=town.types.find(2)
		town.ride=h
		var p=town.cars[h].position
		print("LOG round ",round1," heli ",p," york ",town.york," origin ",town.origin_id," tiles ",town.chunks.keys()," land ",town.land_y(p))
		for y in [0.,20.,40.,54.,56.,60.,80.]:
			var q=p+Vector3.UP*y
			var row=[]
			for off in [Vector3.ZERO,Vector3(5,2,0),Vector3(-5,2,0),Vector3(0,2,5),Vector3(0,2,-5)]:
				var s=q+off
				if town.parked_at(s,.82)!=null: row.append("parked")
				if absf(s.x-town.york.x)<410 and absf(s.z-town.york.z)<410 and town.york_hit(s,1.03): row.append("york")
				if s.y+.65<town.land_y(s): row.append("land")
				for w in town.nearby_shapes(s):
					if s.y<w[2] and s.y+1.7>w[1] and w[0].grow(1.03).has_point(Vector2(s.x,s.z)) and town.york_distance(Vector2(s.x,s.z),w)<1.03: row.append([w[0],w[1],w[2],w[4]])
			print("LOG  +",y," ",row)
		await until(6,func(): return false)
	for id in town.chunks:
		var c=town.chunks[id][0]
		if c.at!=town.relative(c.base): print("LOG stale ",id," at ",c.at," should ",town.relative(c.base))
func trace():
	var h=town.types.find(2)
	var say=func(t): print("LOG ",t," heli ",town.cars[h].position," land ",town.land_y(town.cars[h].position)," me ",town.pos," ride ",town.ride," chunks ",town.chunks.size()," gps ",town.cars[h].get_meta("gps",0)," anchor ",town.anchor)
	say.call("begin")
	town.runway_reset()
	say.call("runway")
	await until(4,func(): return false)
	say.call("waited")
	town.close()
	town.test_key(KEY_W,true)
	await until(20,func(): return town.pos.y-town.land_y(town.pos)>60.)
	town.test_key(KEY_W,false)
	say.call("flown")
	town.trip("100 York")
	say.call("trip")
	for i in 30:
		await frames(1)
		if i%6==0: say.call("frame %d"%i)
	town.ride=h
	town.pos=town.cars[h].position
	town.third=true
	for i in 5:
		await frames(1)
		say.call("aboard %d"%i)
