extends SceneTree
var town
func _initialize(): run()
func run():
	var S=load("res://streets.gd")
	town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-red.bin"
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	town.close()
	town.trip("100 York")
	for i in 300: await process_frame
	town.close()
	var c=town.chunks[town.origin_id][0]
	var best=null
	for v in c.verts.size():
		var j=c.control[v]
		if j and j.type==1 and (best==null or c.verts[v].distance_to(c.local_york)<best.distance_to(c.local_york)): best=c.verts[v]
	town.pos=town.relative(town.origin_id)+Vector3(best.x+14,0,best.y+14)
	town.pos.y=town.land_y(town.pos)
	var was={}
	var tally={0:0,1:0,2:0,3:0}
	var late=[]
	var waiting=0
	var end=Time.get_ticks_msec()+70000
	while Time.get_ticks_msec()<end:
		await process_frame
		for i in town.traffic1.drivers.size():
			var d=town.traffic1.drivers[i]
			if not d.on or not town.chunks.has(d.id):
				was.erase(i)
				continue
			var k=town.chunks[d.id][0]
			var v=d.path[1]
			var j=k.control[v]
			if j==null or j.type!=1:
				was.erase(i)
				continue
			var prev=d.path[0]
			var gap=k.verts[prev].distance_to(k.verts[v])-d.s-j.r
			var ref=k.verts[prev].direction_to(k.verts[v])
			for arm in j.arms:
				if arm[0]==prev: ref=arm[3]
			var state=S.signal_state(town.elapsed,j.phase,0 if absf(ref.dot(j.ref))>.7 else 1)
			if state==0 and d.v<.3: waiting+=1
			if was.has(i) and was[i][0]==v and was[i][1]>2. and gap<=2.:
				tally[state]=tally.get(state,0)+1
				if state==0: late.append([snappedf(d.v,.1),snappedf(j.r,.1),snappedf(k.verts[prev].distance_to(k.verts[v]),.1)])
			was[i]=[v,gap]
	print("REDTEST crossings by state 0=red 1=yellow 2=green ",tally," waiting frames ",waiting," red details ",late)
	quit()
