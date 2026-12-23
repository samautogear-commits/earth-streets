extends "res://../show_action.gd"
func balloon():
	var b=town.life.balloons[0]
	b.n.position=town.pos-Vector3.UP*12.5+Vector3.FORWARD*6.
	town.ride=-1
	town.flying.on=true
	town.flying.v=Vector3.FORWARD*25.
	town.life.bump_balloon(b)
	ok("balloon deflects player and drifts",town.flying.v.z>0 and b.drift.z<0.)
	town.flying.on=false
func benchmark():
	DisplayServer.window_set_size(Vector2i(1920,1080))
	pose_at(24,14,2.4)
	await frames(45)
	var start=Time.get_ticks_usec()
	await frames(120)
	print("1080p FPS ",120000000./(Time.get_ticks_usec()-start))
func quarry():
	var l=lane()
	town.travel(l[0],l[1])
	town.close()
	town.ride=-1
	town.pos=l[0]
	town.pitch=-1.3
	var m=town.mine
	var a=town.pos
	var k=m.cell(a)
	ok("new vehicle models",find("Nissan Rogue")>=0 and find("Honda Fit LX")>=0 and find("Yamaha YZ250F")>=0)
	ok("digging and placement audio",town.action1.clip("dig_stone")!=null and town.action1.clip("place")!=null)
	for i in 6:
		m.dig(town.pos+Vector3.UP*1.56,Vector3.DOWN)
		town.pos.y=town.support(town.pos)
		print("DEPTH ",a.y-town.pos.y," ",m.stock)
		if m.cuts.size()>5: break
	ok("shaft to cavern",m.cuts.size()>5 and town.pos.y<a.y-4)
	ok("clear space",not town.blocked(town.pos))
	await frames(6)
	town.pitch=0
	await frames(3)
	await grab()
	for i in 3:
		m.stock=[0,0,0]
		m.stock[i]=3
		m.craft()
		ok("recipe "+str(i),m.stock[i]<2)
	town.savefile="user://codex-city-qa.bin"
	town.save_game()
	var file=FileAccess.open(town.savefile,FileAccess.READ)
	if file:
		var data=file.get_var()
		ok("saved excavation and materials",data[24][town.anchor].has(k) and data[25]==m.stock)
	town.pos=a+Vector3.UP*3
	town.pitch=-1.3
	await frames(6)
	await grab()
	town.open_grid(7)
	await frames(12)
	await grab()
	town.close()
	sheet("quarry")
