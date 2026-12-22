extends SceneTree
# Builds map tiles without a window: checks that the planners run, what they place, and how long they take.
# Tiles go to separate threads, so all of them finish in the time of the slowest.
func _initialize():
	load("res://kit.gd").prepare()
	var ids=[]
	for a in OS.get_cmdline_user_args():
		var p=a.split("_")
		ids.append(Vector2i(int(p[0]),int(p[1])))
	var jobs=[]
	for id in ids:
		var t=Thread.new()
		t.start(build.bind(id))
		jobs.append(t)
	for t in jobs: print(t.wait_to_finish())
	quit()
func build(id):
	var root="res://seed/"
	if not FileAccess.file_exists(root+"v%d_%d.bin"%[id.x,id.y]): root="user://earth/"
	var h=root+"e%d_%d.bin"%[id.x,id.y]
	if not FileAccess.file_exists(h): return "no height for "+str(id)
	var img=Image.new()
	img.load_png_from_buffer(FileAccess.get_file_as_bytes(h))
	var side=40075016.686/16384/cosh(PI*(1-2*(id.y+.5)/16384.))
	var c=load("res://chunk.gd").new().make(id,side,FileAccess.get_file_as_bytes(root+"v%d_%d.bin"%[id.x,id.y]),img,Vector3.ZERO,true)
	var kinds={}
	for cell in c.stuff:
		for row in c.stuff[cell]: kinds[row[0]]=kinds.get(row[0],0)+1
	var bad=0
	for q in c.marks_v: if not q.is_finite(): bad+=1
	for q in c.vertex: if not q.is_finite(): bad+=1
	var made=0
	var slow=0
	for cell in c.stuff.keys().slice(0,24):
		var t=Time.get_ticks_msec()
		var d=load("res://detail.gd").new().make(c,cell)
		slow=maxi(slow,Time.get_ticks_msec()-t)
		made+=d.labels.size()
	return "TILE %s  %d ms  walls %dk  paint %dk  tracks %d  stars %d  sea %d  beacons %d  posts %d  numbers %d  bad %d  labels %d  slowest cell %d ms\n   %s"%[id,c.took,c.vertex.size()/1000,c.marks_v.size()/1000,c.tracks.size(),c.stars.size(),c.sea.size(),c.beacons.size(),c.posts.size(),c.homes.filter(func(i): return i.has("number")).size(),bad,made,slow,kinds]
