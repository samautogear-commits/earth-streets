extends "res://../show_vic.gd"
# Police lights without the siren. Parts: lights
func lights():
	var v=board()
	town.third=true
	await until(20,func(): return town.traffic1.drivers.filter(func(d): return d.on).size()>15)
	var good=0
	var runs=0
	var back=0
	var calm=0
	var bent=0.
	for attempt in 14:
		if runs>=5: break
		var best=null
		for d in town.traffic1.drivers:
			if not d.on or d.v<5. or not town.chunks.has(d.id): continue
			var c=town.chunks[d.id][0]
			var left=c.verts[d.path[0]].distance_to(c.verts[d.path[1]])-d.s
			if left>45. and not town.traffic1.in_junction(c,d) and (best==null or left>best[1]): best=[d,left]
		if best==null:
			await until(1.5,func(): return false)
			continue
		var d=best[0]
		var way=Vector3(d.dir.x,0,d.dir.y)
		var right=Vector3(-way.z,0,way.x)
		town.pos=d.n.position-way*30.-right*2.4
		town.pos.y=town.land_y(town.pos)
		town.yaw=atan2(-way.x,-way.z)
		town.look=0
		town.speed=9.
		await frames(12)
		if d.aside<.01: calm+=1
		runs+=1
		var line=(d.n.position-town.pos).dot(right)
		if not v.lights_on: v.lights()
		var most=0.
		var slow=99.
		var shot=false
		var end=Time.get_ticks_msec()+7000
		while Time.get_ticks_msec()<end:
			var on=(d.n.position-town.pos).dot(way)
			# Slow behind until it has moved over, then go past.
			town.speed=13. if d.aside>.9 or on<0. else (9. if on>14. else 2.)
			town.yaw=atan2(-way.x,-way.z)
			await process_frame
			if not d.on: break
			most=maxf(most,(d.n.position-town.pos).dot(right)-line)
			slow=minf(slow,d.v)
			for o in town.traffic1.drivers:
				if o.on and o.aside>.98 and o.v<.3 and town.chunks.has(o.id):
					var lane=town.traffic1.lane_point(town.chunks[o.id][0],o)[1]
					if absf(o.dir.dot(lane))>.5: bent=maxf(bent,rad_to_deg(acos(clampf(o.dir.dot(lane),-1.,1.))))
			if d.aside>.95 and on<16. and on>6. and runs<3 and not shot:
				shot=true
				root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../n28_yield%d.png"%runs))
			if on<-14.: break
		var passed=(d.n.position-town.pos).dot(way)<-9.
		if most>.5 and slow<1.: good+=1
		town.speed=0
		await until(4.5,func(): return d.aside<.02 and d.v>2.)
		if d.aside<.05 and d.v>1.5: back+=1
		print("RUN %d moved over %.1f m, slowest %.1f, passed %s, then %.1f m/s aside %.2f on %s"%[runs,most,slow,passed,d.v,d.aside,d.on])
		v.lights()
	ok("no reaction before the lights",calm==runs and runs>0,"%d of %d"%[calm,runs])
	ok("pulls over for lights only",good>=runs-1 and runs>2 and not v.siren_on,"%d of %d"%[good,runs])
	ok("drives on afterwards",back>=runs-1,"%d of %d"%[back,runs])
	ok("parked straight",bent<8.,"%.0f degrees at most"%bent)
