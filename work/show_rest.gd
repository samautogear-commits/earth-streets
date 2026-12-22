extends "res://../show28.gd"
# Checks that were still open. Parts: station places
func station():
	town.places["Jenkintown station"]=[40.0926,-75.1375]
	town.trip("Jenkintown station")
	await settle(40000)
	for id in town.chunks:
		for poi in town.chunks[id][0].pois:
			if poi[1]!="railway": continue
			var q=town.relative(id)+Vector3(poi[0].x,0,poi[0].y)
			var gap=INF
			for o in town.chunks:
				for row in town.chunks[o][0].tracks:
					for p in town.life.world_track(o,row): gap=minf(gap,Vector2(p.x-q.x,p.z-q.z).length())
			print("station ",poi[2]," ",q.distance_to(town.pos)," m away, track ",gap)
	for t in town.life.trains: t.path=PackedVector3Array()
	await train()
func places():
	# One look at each kind of new place, near the start or wherever it is loaded.
	var seen={}
	for id in town.chunks:
		var c=town.chunks[id][0]
		for cell in c.stuff:
			for row in c.stuff[cell]:
				var q=town.relative(id)+Vector3(row[1].x,0,row[1].y)
				if not seen.has(row[0]) or q.distance_to(town.pos)<seen[row[0]].distance_to(town.pos): seen[row[0]]=q
	print("kinds ",seen.keys())
	var want={"hoop":13.,"swing":11.,"statue":8.,"fuel":17.,"busstop":8.,"goal":18.,"net":16.,"grave0":10.,"gazebo":12.,"fountain":12.}
	for name in want:
		if not seen.has(name):
			print("none ",name)
			continue
		var q=seen[name]
		q.y=town.land_y(q)+1.2
		await look_from(q+Vector3(want[name]*.75,0,want[name]*.65),q,2.6)
		await snap("at_"+name,false)
