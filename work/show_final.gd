extends "res://../show_vic.gd"
# Last checks before a release. Parts: doors fly older sounds
func run():
	if part!="older":
		await super.run()
		return
	# First start on a PC that only has the 2027 save: it must be read and never written.
	var before=FileAccess.get_md5("user://earth-streets-2027.save")
	town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-first-2028.save"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(town.savefile))
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	await until(8,func(): return false)
	var f=FileAccess.open("user://earth-streets-2027.save",FileAccess.READ)
	var v=f.get_var()
	f.close()
	ok("cars carried over",town.cars.size()>=v[4].size(),"%d saved, %d now"%[v[4].size(),town.cars.size()])
	ok("places and builds",town.places.size()>=v[12].size() and town.builds.size()==v[5].size(),"%d %d"%[town.places.size(),town.builds.size()])
	ok("not stuck",town.ride>=0 or not town.blocked(town.pos),"height above support %.2f"%(town.pos.y-town.support(town.pos)))
	ok("undercover car there too",town.vic_car()!=null)
	# Save as the new game would, start from it, compare.
	town.savefile="user://claude-qa-second-city-qa.bin"
	town.save_game()
	var had=[town.cars.size(),town.places.size(),town.play.cash]
	town.resume_game()
	ok("new save opens",[town.cars.size(),town.places.size(),town.play.cash]==had,str(had))
	ok("2027 save untouched",before==FileAccess.get_md5("user://earth-streets-2027.save"))
	town.finish()
func doors():
	var c=town.chunks[town.origin_id][0]
	var o=town.relative(town.origin_id)
	var good=0
	var tried=0
	var bad=[]
	var homes=c.homes.filter(func(h): return h.has("door"))
	homes.sort_custom(func(x,z): return x.mid.distance_to(c.local_york)<z.mid.distance_to(c.local_york))
	for h in homes.slice(0,24):
		var q=h.door+h.out*1.8
		town.pos=o+Vector3(q.x,0,q.y)
		town.pos.y=town.land_y(town.pos)
		await frames(2)
		tried+=1
		if town.action()!="enter building":
			bad.append(town.action())
			continue
		town.interact()
		await frames(3)
		var went_in=town.room!=null
		if good==0: await snap("room")
		town.pos=town.inside+Vector3(0,0,3.55)
		town.interact()
		await frames(2)
		if went_in and town.room==null: good+=1
	ok("houses entered and left",good>=tried-2 and tried>0,"%d of %d %s"%[good,tried,bad])
	town.trip("100 York")
	await frames(20)
	var york=town.york
	var inside=false
	for a in 48:
		for r in range(8,70,2):
			var p=york+Vector3(cos(a*TAU/48.),0,sin(a*TAU/48.))*r
			p.y=town.land_y(p)
			town.pos=p
			if not town.blocked(p) and town.entrance()!=null:
				town.interact()
				await frames(3)
				inside=town.room!=null
				break
		if inside: break
	ok("100 York entered",inside)
	if inside:
		await snap("york_room")
		town.pos=town.inside+Vector3(0,0,3.55)
		town.interact()
		await frames(3)
	ok("back outside",town.room==null and not town.blocked(town.pos))
func fly():
	town.runway_reset()
	await until(4,func(): return false)
	town.close()
	town.test_key(KEY_W,true)
	await until(20,func(): return town.pos.y-town.land_y(town.pos)>60.)
	ok("plane takes off",town.pos.y-town.land_y(town.pos)>40. and town.speed>25.,"%.0f m up, %.0f m/s"%[town.pos.y-town.land_y(town.pos),town.speed])
	await snap("plane")
	town.test_key(KEY_W,false)
	town.trip("100 York")
	await frames(30)
	var h=town.types.find(2)
	# The vehicles sit at the airport height until the ground here has loaded. Nobody can board before that.
	await until(20,func(): return town.chunks.has(town.origin_id) and not town.pending_landing and absf(town.cars[h].position.y-town.land_y(town.cars[h].position))<1.)
	ok("helicopter exists",h>=0)
	town.ride=h
	town.pos=town.cars[h].position
	town.third=true
	town.close()
	var start=town.pos.y
	# Well above the roof of 100 York, which stands right in the way.
	town.test_key(KEY_E,true)
	await until(9,func(): return town.pos.y>start+70.)
	town.test_key(KEY_E,false)
	ok("helicopter lifts",town.pos.y>start+10.,"%.0f m"%(town.pos.y-start))
	town.test_key(KEY_W,true)
	var from=town.pos
	await until(5,func(): return false)
	town.test_key(KEY_W,false)
	ok("helicopter flies",from.distance_to(town.pos)>20.,"%.0f m"%from.distance_to(town.pos))
func sounds():
	print("driver ",AudioServer.get_driver_name()," device ",AudioServer.output_device)
	town.muted=false
	town.db=-24
	town.ping()
	var v=board()
	town.close()
	var level=func():
		var top=-200.
		for i in 40:
			await process_frame
			top=maxf(top,AudioServer.get_bus_peak_volume_left_db(0,0))
		return top
	await until(1.2,func(): return false)
	var idle=await level.call()
	ok("engine heard",idle>-70.,"%.0f dB"%idle)
	v.wail()
	await until(1,func(): return false)
	var loud=await level.call()
	ok("siren heard over it",loud>idle+3.,"%.0f dB"%loud)
	v.wail()
	town.ride=-1
	sky_now("Rain")
	await until(2,func(): return false)
	var rain=await level.call()
	ok("rain heard",rain>-70.,"%.0f dB"%rain)
	town.muted=true
	town.ping()
	await until(.6,func(): return false)
	var none=await level.call()
	ok("mute works",none<-90.,"%.0f dB"%none)
