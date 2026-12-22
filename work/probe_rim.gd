extends SceneTree
# How far map tiles reach past their own edge, and how many buildings arrive twice.
func _initialize():
	var d=preload("res://vector_tile.gd").new()
	for f in DirAccess.get_files_at("user://earth"):
		pass
	var town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-rim.bin"
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	town.close()
	town.trip("100 York")
	var end=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<end and town.chunks.size()<9: await process_frame
	var lo=9.
	var hi=-9.
	var seen=[]
	var twice=0
	for id in town.chunks:
		var o=town.relative(id)
		for b in town.chunks[id][0].objects:
			var r=b[0]
			lo=minf(lo,minf(r.position.x,r.position.y)/town.side)
			hi=maxf(hi,maxf(r.end.x,r.end.y)/town.side)
			if r.size.length()<60 and (r.position.x<9 or r.position.y<9 or r.end.x>town.side-9 or r.end.y>town.side-9): seen.append([Vector2(o.x,o.z)+r.get_center(),r.size,id])
	for i in seen.size():
		for j in i:
			if seen[i][2]!=seen[j][2] and seen[i][0].distance_to(seen[j][0])<1.: twice+=1
	print("LOG reach ",lo," ",hi," border buildings ",seen.size()," drawn twice ",twice," side ",town.side)
	quit()
