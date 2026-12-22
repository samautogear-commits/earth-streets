extends "res://../show_rest.gd"
# Which buildings stand on the railway? Part: overlap
func overlap():
	town.places["Jenkintown station"]=[40.0926,-75.1375]
	town.trip("Jenkintown station")
	await settle(40000)
	for id in town.chunks:
		var c=town.chunks[id][0]
		print(id," rail cells ",c.rail_cells.size()," tracks ",c.tracks.size()," kinds ",c.rails.map(func(r): return r[1]+"/"+r[2]).slice(0,12))
		var bad={}
		for row in c.tracks:
			for p in row[0]:
				for i in c.objects.size():
					var w=c.objects[i]
					if w[0].has_point(Vector2(p.x,p.z)) and Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),w[3]): bad[i]=[bad.get(i,[0])[0]+1,w[2]-w[1],row[2],w[0]]
		for i in bad: print("   building ",bad[i])
