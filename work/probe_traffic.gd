extends SceneTree
# Watches traffic for a while: counts, red-light running, cars overlapping, heights.
var town
func _initialize():
	run()
func run():
	town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-traffic.bin"
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	town.close()
	town.trip("100 York")
	for i in 600: await process_frame
	town.close()
	var c=town.chunks[town.origin_id][0]
	var kinds={}
	for cell in c.stuff:
		for row in c.stuff[cell]: kinds[row[0]]=kinds.get(row[0],0)+1
	print("STUFF ",kinds)
	for v in c.verts.size():
		var j=c.control[v]
		if j and j.type==1: print("J ",(c.verts[v]-c.local_york).round()," r ",j.r," arms ",j.arms.map(func(a): return [a[1],a[2],snappedf(c.verts[v].distance_to(c.verts[a[0]]),1)]))
	var hits=0
	var moving=0
	var ran=0
	var samples=0
	var last={}
	for f in 1500:
		await process_frame
		if f%10: continue
		var on=town.traffic1.drivers.filter(func(d): return d.on)
		samples+=on.size()
		for d in on:
			if d.v>1: moving+=1
			for o in on:
				if o!=d and o.n.position.distance_to(d.n.position)<2.6: hits+=1
	var on=town.traffic1.drivers.filter(func(d): return d.on)
	print("CARS on ",on.size()," walkers ",town.traffic1.walkers.filter(func(d): return d.on).size()," moving share ",moving/float(maxi(1,samples))," overlaps per sample ",hits/float(maxi(1,samples)))
	print("page ",town.page," elapsed ",town.elapsed," speeds ",on.map(func(d): return snappedf(d.v,.1)))
	quit()
