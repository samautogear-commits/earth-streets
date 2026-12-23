extends "res://../show_action.gd"
# Two games and one server on this PC. One does things (parts: act), the other watches (parts: watch).
# The name above the head is used to say which step has been reached.
func say(t):
	town.net.name1=t
	town.net.send(["name",t])
func them(): return town.net.others.values()[0] if town.net.others.size() else null
func wait_for(t,s=30.):
	var end=Time.get_ticks_msec()+int(s*1000)
	while Time.get_ticks_msec()<end:
		if them()!=null and them().name1==t: return true
		await process_frame
	ok("reached "+t,false,them().name1 if them()!=null else "nobody")
	return false
func pause(s):
	var end=Time.get_ticks_msec()+int(s*1000)
	while Time.get_ticks_msec()<end: await process_frame
func spot(): return lane()
func act():
	town.net.met=true
	var l=lane()
	await together()
	ok("connected",town.net.linked(),town.net.words())
	town.travel(l[0],l[1])
	town.close()
	town.pitch=0.
	key(KEY_W,true)
	await pause(1.2)
	key(KEY_W,false)
	say("walked")
	await wait_for("ok walked")
	var n=ride(find("Sport coupe") if find("Sport coupe")>=0 else find("Family sedan"),l[0],l[1])
	key(KEY_W,true)
	await pause(2.2)
	say("driving")
	await pause(1.)
	key(KEY_W,false)
	key(KEY_SPACE,true)
	await pause(2.5)
	key(KEY_SPACE,false)
	town.interact()
	await pause(1.)
	ok("out of the car",town.ride<0)
	say("parked")
	await wait_for("ok parked")
	# Digging and building, with a block taken down again
	var at=town.pos+town.forward()*3.
	at.y=town.land_y(at)
	town.mine.blast(at,2.)
	var c=town.mine.air.size()
	town.build(at+Vector3(4,0,0),4)
	town.net.built(town.builds.back())
	town.build(at+Vector3(6,0,0),0)
	town.net.built(town.builds.back())
	await pause(.6)
	say("built %d"%c)
	await pause(1.)
	await wait_for("ok built")
	town.net.unbuilt(town.builds.back())
	town.builds.pop_back()[0].queue_free()
	await pause(.5)
	say("removed")
	await wait_for("ok removed")
	town.equip(50)
	await pause(1.)
	say("armed")
	await wait_for("stand")
	# Shoot the other player down
	var o=them()
	for i in 14:
		var from=town.cam.global_position
		var dir=(o.pos+Vector3.UP*1.1-from).normalized()
		town.yaw=atan2(-dir.x,-dir.z)
		town.pitch=asin(dir.y)
		await frames(3)
		from=town.cam.global_position
		town.arms.bullet((o.pos+Vector3.UP*1.1-from).normalized(),1,30.)
		await pause(.12)
	say("shot")
	await wait_for("ok shot")
	town.equip(-1)
	town.flying.take_off()
	town.pitch=.35
	key(KEY_W,true)
	await pause(1.6)
	say("flying")
	await pause(1.4)
	key(KEY_W,false)
	await wait_for("ok flying")
	town.action1.explode(o.pos+Vector3(9,0,0),1.)
	say("boom")
	await wait_for("ok boom")
	say("bye")
	await pause(1.)
func together():
	var end=Time.get_ticks_msec()+45000
	while Time.get_ticks_msec()<end and (not town.net.linked() or them()==null): await process_frame
	ok("both in the same world",them()!=null)
func stand_by(o,d):
	# Beside the other player, looking at them
	town.pos=o.pos+d
	town.pos.y=town.land_y(town.pos)
	var q=o.pos-town.pos
	town.yaw=atan2(-q.x,-q.z)
	town.pitch=-.06
	town.look=0.
	town.vy=0.
	town.close()
func watch():
	await together()
	var o=them()
	if o==null: return
	await pause(1.)
	town.net.visit(o)
	await pause(.5)
	ok("connected",town.net.linked(),town.net.words())
	ok("arrived beside the other player",o.pos.distance_to(town.pos)<25.,"%.1f m"%o.pos.distance_to(town.pos))
	await wait_for("walked")
	stand_by(o,Vector3(2.6,0,2.2))
	await pause(.8)
	ok("sees them",o.body.visible and o.tag.visible)
	await grab()
	say("ok walked")
	var top=0.
	while them()!=null and them().name1!="parked" and errors<9:
		if o.s.size() and int(o.s[5])==1:
			top=maxf(top,o.s[12].length())
			if top>8. and tiles.size()==1:
				ok("drives a car we can see",o.cars.has(o.s[6]) and o.cars[o.s[6]].n.visible)
				ok("followed smoothly",o.cars[o.s[6]].n.position.distance_to(o.pos)<.1)
				stand_by(o,o.s[12].normalized()*16.+o.s[12].normalized().cross(Vector3.UP)*4.)
				await frames(10)
				await grab()
		await process_frame
	ok("car moved",top>8.,"%.1f m/s"%top)
	await pause(1.)
	ok("parked car stays",o.cars.values().any(func(e): return e.n.visible and e.n.position.distance_to(o.pos)<9.),o.cars.size())
	stand_by(o,Vector3(6,0,5))
	await pause(.6)
	await grab()
	var before=town.mine.air.size()
	say("ok parked")
	while them()!=null and not them().name1.begins_with("built"): await process_frame
	await pause(1.)
	ok("same holes",town.mine.air.size()-before>=int(them().name1.get_slice(" ",1))-1,"%d and %s"%[town.mine.air.size()-before,them().name1])
	ok("same blocks",town.builds.size()>=2,town.builds.size())
	var count=town.builds.size()
	await grab()
	say("ok built")
	await wait_for("removed")
	await pause(.4)
	ok("block taken down",town.builds.size()==count-1,"%d"%town.builds.size())
	say("ok removed")
	await wait_for("armed")
	stand_by(o,Vector3(1.5,0,-1.2))
	await pause(1.)
	town.cam.fov=60.
	await grab()
	stand_by(o,Vector3(3.4,0,-2.6))
	say("stand")
	var low=100.
	var fell=false
	while them()!=null and them().name1!="shot":
		low=minf(low,town.net.hp)
		fell=fell or town.net.down>0.
		await process_frame
	ok("bullets hurt",low<100.,"%.0f"%low)
	ok("knocked down",fell)
	say("ok shot")
	await wait_for("flying")
	town.pitch=.25
	stand_by(o,Vector3(0,0,9))
	town.pitch=.7
	await frames(8)
	ok("seen flying",int(o.s[5])==2,o.s[5])
	await grab()
	say("ok flying")
	var bits=town.action1.bit.size()
	await wait_for("boom")
	await frames(6)
	ok("blast seen",town.action1.bit.size()>bits,town.action1.bit.size())
	town.menus.open("online",false)
	town.ui.visible=true
	await frames(6)
	await grab()
	town.close()
	say("ok boom")
	sheet("net")
	await pause(3.)
	ok("leaving is noticed",town.net.others.is_empty())
func poses():
	# Other players up close: holding guns, on a bike, at the wheel. No server needed.
	pose_at(24,14,2.4)
	town.net.auto=false
	var l=lane()
	town.travel(l[0]+l[2].x*Vector3.RIGHT*0.,l[1])
	town.close()
	await frames(20)
	var net=town.net
	var f=Vector3(l[2].x,0,l[2].y)
	var x=f.cross(Vector3.UP)
	var list=[[0,50,-1],[0,0,-1],[0,-1,-1],[1,-1,find("Motocross 250") if find("Motocross 250")>=0 else 0],[1,-1,find("Family sedan")],[3,-1,-1]]
	for i in list.size():
		var q=list[i]
		net.meet(50+i,["Alex","Riley","Sam","Jo","Max","Kit"][i],{"skin":i,"top":i*2,"kind":i%6,"face":i%6,"style":i+1,"cape":2 if i==2 else 0})
		var o=net.others[50+i]
		var at=town.pos+f*(4.6 if i<3 else 9.)+x*(i%3-1)*(1.6 if i<3 else 3.4)
		at.y=town.land_y(at)
		var w=net.wire(at)
		var turn=Basis(Vector3.UP,l[1]+2.4).get_rotation_quaternion()
		if q[2]>=0: net.garage(o,[[3,q[2],w[0],w[1],w[2],turn,0]])
		o.s=[w[0],w[1],w[2],l[1]+(2.4 if i else 1.5),0.,q[0],3 if q[0]==1 else -1,turn,0.,q[1],0,town.anchor,Vector3.ZERO,0.]
	net.quiet=true
	for j in 30:
		for o in net.others.values(): net.move(o,.05)
		await process_frame
	town.gun=-1
	town.cam.fov=60.
	for j in 6:
		for o in net.others.values(): net.move(o,.05)
		await process_frame
	await grab(1280,720)
	sheet("poses",1)
func friend():
	# The way in from outside: the address from GitHub, then the tunnel. Skips the server on this PC.
	town.net.stage=1
	town.net.auto=true
	var end=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<end and not town.net.linked(): await process_frame
	ok("joined from outside",town.net.linked() and town.net.address.begins_with("wss://"),town.net.words())
	await together()
	var o=them()
	if o==null: return
	var gaps=[]
	var last=o.age
	var was=Time.get_ticks_msec()
	end=was+8000
	while Time.get_ticks_msec()<end:
		if o.age<last:
			gaps.append(Time.get_ticks_msec()-was)
			was=Time.get_ticks_msec()
		last=o.age
		await process_frame
	gaps.sort()
	ok("steady news",gaps.size()>60,"%d updates in 8 s, usual gap %d ms, longest %d ms"%[gaps.size(),gaps[gaps.size()/2] if gaps.size() else 0,gaps[-1] if gaps.size() else 0])
	await pause(4.)
