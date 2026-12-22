extends SceneTree
# Drives along real roads: speed, slope fit, parked-car entry, save and restore, stream stutter.
var town
func _initialize(): run()
func run():
	town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-drive.bin"
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	town.close()
	town.trip("100 York")
	var end=Time.get_ticks_msec()+25000
	while Time.get_ticks_msec()<end and (town.chunks.size()<9 or town.kerbside.is_empty()): await process_frame
	for i in 120: await process_frame
	town.close()
	print("KERBSIDE ",town.kerbside.size())
	var spot=town.kerbside.keys()[0]
	var kind=town.kerbside[spot][3]
	town.pos=town.kerbside[spot][0]+Basis(Vector3.UP,town.kerbside[spot][1])*Vector3(2.,0,0)
	town.pos.y=town.land_y(town.pos)
	print("PARKED action ",town.action()," blocks walking ",town.blocked(town.kerbside[spot][0]))
	town.interact()
	print("BORROW riding ",town.ride," kind ",kind," -> ",town.cars[town.ride].get_meta("kind")," blocked ",town.blocked(town.pos))
	town.interact()
	town.ride=town.york_car
	town.pos=town.cars[town.ride].position
	town.yaw=town.cars[town.ride].rotation.y
	var c=town.chunks[town.origin_id][0]
	var best=null
	for r in c.routes:
		if r[2]>=8 and r[0].distance_to(c.local_york)<500 and (best==null or r[0].distance_to(r[1])>best[0].distance_to(best[1])): best=r
	var d=best[0].direction_to(best[1])
	var q=best[0]+d*8+Vector2(-d.y,d.x)*1.3
	town.pos=town.relative(town.origin_id)+Vector3(q.x,0,q.y)
	town.pos.y=town.land_y(town.pos)
	town.yaw=atan2(-d.x,-d.y)
	town.speed=0
	town.third=true
	var from=town.pos
	town.test_key(KEY_W,true)
	var gap=0.
	for i in 240:
		await process_frame
		gap=maxf(gap,absf(town.cars[town.ride].position.y-town.land_y(town.pos)))
	town.test_key(KEY_W,false)
	if town.speed==0: print("STOPPED by kerbside ",town.parked_at(town.pos+town.forward()*1.75,.9)," blocked ",town.blocked(town.pos))
	print("DRIVE metres ",from.distance_to(town.pos)," speed ",town.speed," road ",best[0].distance_to(best[1])," max height gap ",gap," wheel ",town.cars[town.ride].get_meta("wheels")[0][1].rotation.x)
	# Long straight run at 30 m/s to find stutter
	town.third=true
	var times=[]
	var prev=[]
	var start=Time.get_ticks_msec()
	var last=Time.get_ticks_usec()
	while Time.get_ticks_msec()-start<24000:
		await process_frame
		var now=Time.get_ticks_usec()
		var dt=(now-last)/1000000.
		times.append(dt*1000.)
		var sig=[town.arrivals.size(),town.arrivals[0].get_meta("stage",0) if town.arrivals.size() else -1,town.chunks.size(),town.details.size(),town.details.values().filter(func(r): return r[3]).size(),town.leaf_nodes.size()]
		if dt>.024: print("SLOW ",snappedf(dt*1000,.1)," before ",prev," after ",sig," t ",now/1000)
		prev=sig
		last=now
		town.pos.x+=dt*30.
		town.pos.y=town.land_y(town.pos)
	times.sort()
	print("STREAMDRIVE frames ",times.size()," median ",times[times.size()/2]," 99% ",times[int(times.size()*.99)]," worst ",times.slice(-6)," over33 ",times.filter(func(t): return t>33.).size()," tiles ",town.chunks.size()," cells ",town.details.size())
	quit()
