extends "res://../show28.gd"
# The undercover car in the real game. Parts: vicday vicnight vicdrive
func board():
	var n=town.vic_car()
	ok("car exists",n!=null)
	town.ride=town.cars.find(n)
	town.pos=n.position
	town.yaw=n.rotation.y
	return n.get_meta("vic")
func around(n,off,aim,label):
	town.menu("photo")
	town.cam.global_position=n.global_transform*off
	town.cam.look_at(n.global_transform*aim)
	town.ui.visible=false
	await frames(12)
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../%s_%s.png"%[prefix,label]))
	print("SNAP ",label)
func vicday():
	town.hour=10.
	var n=town.vic_car()
	print("at ",n.position," from spawn ",n.position.distance_to(town.spawn))
	town.pos=n.position+Vector3(4,0,4)
	await until(4,func(): return false)
	await around(n,Vector3(-3.6,1.35,-4.8),Vector3(0,.65,-.3),"vf")
	await around(n,Vector3(-3.4,1.5,5.),Vector3(0,.7,.3),"vr")
	await around(n,Vector3(-5.6,1.1,0),Vector3(0,.7,0),"vs")
	board()
	town.third=false
	town.close()
	await until(1.5,func(): return false)
	await snap("vi")
func vicnight():
	town.hour=21.6
	var v=board()
	town.third=true
	v.lights()
	await until(4,func(): return false)
	v.beat=.49
	await snap("vn1")
	await until(.3,func(): return false)
	v.beat=.01
	await snap("vn2")
	await around(town.vic_car(),Vector3(-3.4,1.0,-5.2),Vector3(0,.65,-.3),"vn3")
	town.close()
	town.third=false
	await until(1,func(): return false)
	await snap("vn4")
func vicdrive():
	# Keys do what the tip says.
	var v=board()
	town.muted=false
	town.db=-30
	town.close()
	await frames(3)
	for row in [[KEY_L,"lights_on","police lights key"],[KEY_Z,"siren_on","siren key"]]:
		for want in [true,false]:
			var e=InputEventKey.new()
			e.keycode=row[0]
			e.pressed=true
			town._input(e) if town.has_method("_input") else town._unhandled_input(e)
			await frames(4)
			ok(row[2]+(" on" if want else " off"),v.get(row[1])==want)
	v.wail()
	await frames(20)
	ok("siren sounds",v.siren.playing and v.siren.get_playback_position()>0.)
	# Drivers make way.
	await until(20,func(): return town.traffic1.drivers.any(func(d): return d.on and d.n.position.distance_to(town.pos)<70.))
	var some=town.traffic1.drivers.filter(func(d): return d.on and d.n.position.distance_to(town.pos)<60.)
	await until(4,func(): return false)
	some=some.filter(func(d): return d.on and d.n.position.distance_to(town.pos)<60.)
	ok("traffic pulls over",some.size()>0 and some.all(func(d): return d.aside>.9 and d.v<1.),"%d cars"%some.size())
	v.wail()
	await until(2.5,func(): return false)
	ok("traffic moves again",some.is_empty() or some.all(func(d): return d.aside<.1))
	# Out and in again, and through a save.
	town.interact()
	await frames(4)
	ok("got out",town.ride<0 and not town.blocked(town.pos))
	town.interact()
	await frames(4)
	ok("back in",town.my_vic()!=null)
	var count=town.cars.size()
	town.save_game()
	town.resume_game()
	ok("saved once",town.cars.size()==count and town.my_vic()!=null)
	town.interact()
	await frames(3)
	town.pos=town.spawn
	town.bring_vic()
	ok("delivered",town.vic_car().position.distance_to(town.pos)<9.,town.message)

func vicprobe():
	# Same view with and without the street reflections.
	var n=town.vic_car()
	var v=n.get_meta("vic")
	town.pos=n.position+Vector3(4,0,4)
	town.cam.fov=38
	for h in [10.,21.6]:
		town.hour=h
		await until(3,func(): return false)
		for mask in [2,0]:
			v.probe.reflection_mask=mask
			await until(1,func(): return false)
			await around(n,Vector3(-4.6,1.3,-5.2),Vector3(0,.65,-.1),"p%d_%d"%[int(h),mask])
	v.probe.reflection_mask=2
	town.hour=10.
	await until(3,func(): return false)
	town.cam.fov=38
	await around(n,Vector3(-4.4,1.4,5.4),Vector3(0,.65,.1),"pr")
func poster():
	town.hour=21.6
	var v=board()
	town.third=true
	town.yaw=town.vic_car().rotation.y
	v.lights()
	await until(4,func(): return false)
	for i in 6:
		v.beat=[.01,.03,.06,.49,.52,.55][i]
		await snap("poster%d"%i,false)
