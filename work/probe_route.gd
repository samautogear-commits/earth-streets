extends SceneTree
# Checks street routes and railway lines without drawing anything.
func _initialize(): run()
func run():
	var town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-route.bin"
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	town.trip("100 York")
	var end=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<end and (town.chunks.size()<9 or town.tile_worker.is_started()): await process_frame
	print("tiles ",town.chunks.size()," page [",town.page,"]")
	var p=town.play
	var links=0
	var c=town.chunks[town.origin_id][0]
	for l in c.links.slice(0,3): print("link ",l)
	for i in 6:
		var goal=p.spot(130,1200)
		if goal==null:
			print("no spot")
			continue
		var tiles=[]
		for id in town.chunks:
			var o=town.relative(id)
			tiles.append([town.chunks[id][0],Vector2(o.x,o.z)])
		var t=Time.get_ticks_msec()
		var r=p.plan_route(Vector2(town.pos.x,town.pos.z),Vector2(goal.x,goal.z),tiles)
		print("ROUTE straight ",int(goal.distance_to(town.pos))," points ",r[1].size()," ms ",Time.get_ticks_msec()-t)
	var near=INF
	var kinds={}
	for id in town.chunks:
		for row in town.chunks[id][0].tracks:
			kinds[str(row[1])+" "+str(row[2])]=kinds.get(str(row[1])+" "+str(row[2]),0)+1
			for q in row[0]: near=minf(near,(q+town.relative(id)).distance_to(town.pos))
	print("TRACK kinds ",kinds," nearest ",near)
	var line1=p.town.life.line_near(town.pos)
	print("LINE ",null if line1==null else line1.size())
	p.cash=77
	town.save_game()
	print("SAVE exists ",FileAccess.file_exists(town.savefile))
	p.cash=0
	town.resume_game()
	print("RESUME cash ",p.cash)
	town.finish()
