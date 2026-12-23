extends "res://../show_vic.gd"
# Pictures and checks for 2028.4. Parts: gallery menu spawn world
var view
func run():
	town=load("res://town.tscn").instantiate()
	town.savefile=own
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	town.close()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	town.life.choose("Fair")
	town.hour=10.
	await call(part)
	town.finish()
func studio(size):
	view=SubViewport.new()
	view.size=size
	view.own_world_3d=true
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var cam=Camera3D.new()
	view.add_child(cam)
	cam.environment=Environment.new()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color(.62,.70,.78)
	cam.environment.sky=Sky.new()
	cam.environment.sky.sky_material=ProceduralSkyMaterial.new()
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	cam.environment.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	cam.environment.tonemap_mode=Environment.TONE_MAPPER_ACES
	cam.environment.ssao_enabled=true
	var sun=DirectionalLight3D.new()
	sun.rotation=Vector3(-.9,.5,0)
	sun.light_energy=1.3
	sun.shadow_enabled=true
	view.add_child(sun)
	var ground=MeshInstance3D.new()
	ground.mesh=PlaneMesh.new()
	ground.mesh.size=Vector2(400,400)
	ground.material_override=StandardMaterial3D.new()
	ground.material_override.albedo_color=Color(.36,.37,.38)
	view.add_child(ground)
	return cam
func shoot(label):
	await frames(6)
	view.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../%s_%s.png"%[prefix,label]))
	print("SNAP ",label)
func gallery():
	var cam=studio(Vector2i(1500,900))
	var stage=Node3D.new()
	view.add_child(stage)
	# Aircraft, one of each family
	var list=[]
	var seen={}
	for i in town.fleet.size():
		if town.mode(i)==1 and not seen.has(town.fleet[i][1]):
			seen[town.fleet[i][1]]=true
			list.append(i+list.size()%7 if town.fleet[mini(i+list.size()%7,town.fleet.size()-1)][1]==town.fleet[i][1] and i+7<town.fleet.size() else i)
	var t0=Time.get_ticks_msec()
	for page in 3:
		for c in stage.get_children(): c.free()
		var j=0
		for i in list.slice(page*7,page*7+7):
			var n=town.customize(i,Vector3.ZERO,0.)
			n.reparent(stage,false)
			town.cars.pop_back()
			town.types.pop_back()
			town.rotors.pop_back()
			var big=n.scale.x*(1.6 if n.get_meta("cam")>1. else 1.)
			n.scale/=big
			n.position=Vector3((j%4-1.5)*13.5+(6.7 if j>3 else 0.),0,int(j/4)*15.)
			n.rotation.y=.62
			for p in n.get_meta("discs"): p.visible=false
			j+=1
		cam.fov=32
		cam.look_at_from_position(Vector3(0,19,-52),Vector3(0,0,4))
		await shoot("planes%d"%page)
	print("planes made in ",Time.get_ticks_msec()-t0)
	for c in stage.get_children(): c.free()
	var j=0
	for kind in ["supermini","estate","city","kei","cab","family"]:
		t0=Time.get_ticks_msec()
		for back in 2:
			var n=Node3D.new()
			stage.add_child(n)
			town.sedan(n,["b8342c","2c4f78","e8c33a","dfe6e4","15161a","8b9097"][j],back==0,kind)
			n.position=Vector3((j-2.5)*3.9,0,back*7.)
			n.rotation.y=.6 if back==0 else PI-.6
		print(kind," built in ",Time.get_ticks_msec()-t0," ms")
		j+=1
	cam.fov=30
	cam.look_at_from_position(Vector3(0,8,-26),Vector3(0,.4,2.6))
	await shoot("cars")
	for c in stage.get_children(): c.free()
	for i in 6:
		var n=Node3D.new()
		stage.add_child(n)
		town.avatar.look=town.avatar.LOOKS[i]
		town.avatar.fill(n)
		n.position=Vector3((i-2.5)*.95,0,0)
		n.rotation.y=.25
	cam.fov=26
	cam.look_at_from_position(Vector3(0,1.5,-6.8),Vector3(0,.92,0))
	await shoot("people")
func menu():
	await frames(20)
	for i in [0,6,7]:
		town.open_grid(i)
		await frames(8)
		keep(ProjectSettings.globalize_path("res://../%s_menu%d.png"%[prefix,i]))
	# Clicks land on what is drawn.
	var tap=func(p):
		var e=InputEventMouseButton.new()
		e.button_index=1
		e.pressed=true
		e.position=p
		town._input(e)
	var before=town.avatar.look.duplicate()
	tap.call(Vector2(560+640,146+15))
	await frames(3)
	ok("avatar arrow",town.avatar.look!=before)
	tap.call(Vector2(560+300,628))
	await frames(5)
	ok("avatar used",town.page=="" and town.third and town.rider.visible and town.rider.has_meta("rig"))
	var kept=town.avatar.look.duplicate()
	town.save_game()
	town.avatar.look=town.avatar.LOOKS[2].duplicate()
	town.resume_game()
	ok("avatar saved",town.avatar.look==kept)
	var m=town.menus
	for j in m.PAUSE.size():
		# Saving stays on the page, and quitting would end the check.
		if m.PAUSE[j][0].begins_with("Save"): continue
		town.open_grid(5)
		await frames(3)
		tap.call(m.pause_row(j).get_center())
		await frames(2)
		ok("pause menu "+m.PAUSE[j][0],town.page!="pause","opened '%s' tab %s"%[town.page,town.tab])
	town.open_grid(5)
	await frames(3)
	var was=town.updater.state
	tap.call(m.update_row().get_center())
	ok("update button",town.updater.state!=was,town.updater.status())
	await until(12,func(): return town.updater.state!="checking")
	print("update says: ",town.updater.status())
	town.updater.state="ready"
	town.updater.latest="v2028.9"
	await frames(4)
	keep(ProjectSettings.globalize_path("res://../%s_menuup.png"%prefix))
func spawn():
	town.trip("100 York")
	await settle(40000)
	for k in 3:
		if k==1: town.trip("Philadelphia")
		if k==2: town.trip("London")
		await settle(25000)
		await ready_near(10000)
		await until(2.,func(): return false)
		town.open_grid(6)
		town.menus.picked=-7
		town.menus.press("go")
		await frames(12)
		var n=town.vic_car()
		var flat=true
		for q in [Vector3(1.2,.2,0),Vector3(-1.2,.2,0),Vector3(0,.2,3.2),Vector3(0,.2,-3.2)]:
			if town.blocked(n.global_transform*q): flat=false
		var id=town.tile_coord(n.position)
		var c=n.position-town.relative(id)
		ok("Crown Vic spawn %d"%k,town.my_vic()!=null and flat and town.chunks[id][0].road(Vector2(c.x,c.z)),"on the road, moved %.1f m"%n.position.distance_to(town.pos))
		town.close()
		town.third=true
		await snap("spawn%d"%k)
func world():
	for row in [["Paris",48.8583,2.2945,"europe",false],["London",51.5,-.1246,"uk",true],["Tokyo",35.6585,139.7,"japan",true],["Sydney",-33.857,151.2,"oz",true],["NYC",40.75,-73.98,"us",false],["Rome",41.89,12.49,"europe",false],["Cape Town",-33.9,18.4,"africa",true],["Rio",-22.9,-43.17,"latin",false],["Honolulu",21.3,-157.86,"us",false],["Singapore",1.28,103.85,"seasia",true],["Reykjavik",64.1,-21.9,"europe",false],["Cairo",30.04,31.23,"africa",false],["Mumbai",18.9,72.83,"india",true],["Mexico City",19.4,-99.1,"latin",false],["Berlin",52.5,13.4,"europe",false],["Madrid",40.4,-3.7,"europe",false],["Dublin",53.3,-6.26,"uk",true],["Calais",50.95,1.85,"europe",false],["Dover",51.12,1.31,"uk",true],["Seoul",37.56,126.98,"asia",false],["Beijing",39.9,116.4,"asia",false],["Toronto",43.65,-79.38,"us",false],["Miami",25.76,-80.19,"us",false],["Moscow",55.75,37.6,"europe",false],["Istanbul",41,28.97,"europe",false],["Athens",37.98,23.7,"europe",false],["Dubai",25.2,55.27,"gulf",false],["Auckland",-36.85,174.76,"oz",true],["Bangkok",13.75,100.5,"seasia",true],["Algiers",36.75,3.06,"africa",false],["Nairobi",-1.29,36.8,"africa",true],["Lisbon",38.7,-9.14,"europe",false],["Oslo",59.9,10.75,"europe",false],["Barcelona",41.38,2.17,"europe",false],["Los Angeles",34.05,-118.24,"us",false],["San Diego",32.72,-117.16,"us",false],["Houston",29.76,-95.37,"us",false],["Manila",14.6,120.98,"seasia",false],["Hanoi",21.03,105.85,"seasia",false]]:
		var got=town.Country.find(row[1],row[2])
		if got[0]!=row[3] or got[1]!=row[4]: ok(row[0],false,str(got))
	print("PASS countries checked")
	for name in ["Paris","London"]:
		town.trip(name)
		await settle(25000)
		await ready_near(8000)
		await until(9,func(): return town.traffic1.drivers.filter(func(d): return d.on).size()>18)
		var on=town.traffic1.drivers.filter(func(d): return d.on)
		var kinds={}
		for d in on: kinds[d.n.get_meta("kind")]=kinds.get(d.n.get_meta("kind"),0)+1
		ok("cars in "+name,on.size()>5 and on.all(func(d): return d.n.get_meta("kind")=="bus" or d.n.get_meta("kind") in town.Country.MIX[town.land[0]]),str(kinds)+" parked %d"%town.kerbside.size())
		var good=0
		var all=0
		for d in on:
			var l=town.traffic1.link_to(town.chunks[d.id][0],d.path[0],d.path[1])
			if l==null or l[2]!=0: continue
			all+=1
			var a=town.chunks[d.id][0].verts[d.path[0]]
			var b=town.chunks[d.id][0].verts[d.path[1]]
			var dir=a.direction_to(b)
			var off=(d.p-a).dot(Vector2(-dir.y,dir.x))
			if (off<0.)==town.land[1]: good+=1
		ok("side of the road in "+name,all==0 or good>=all*.8,"%d of %d on the %s"%[good,all,"left" if town.land[1] else "right"])
		on.sort_custom(func(a,b): return a.n.position.distance_to(town.pos)<b.n.position.distance_to(town.pos))
		town.menu("photo")
		town.ui.visible=false
		var n=on[0].n
		town.cam.global_position=n.position+n.basis*Vector3(-5.,2.6,-10.)
		town.cam.look_at(n.position+n.basis*Vector3(0,.8,3))
		await frames(3)
		keep(ProjectSettings.globalize_path("res://../%s_%s.png"%[prefix,name.to_lower()]))
		town.close()
func views():
	# What the player sees: pilot's seat, chase view, avatar on foot, in a car and on a bike.
	town.trip("100 York")
	await settle(30000)
	town.avatar.walk_third=true
	town.third=true
	await until(1.,func(): return false)
	town.look=2.6
	await snap("walk")
	town.look=0.
	var go=func(tab,test,right=false):
		for row in town.entries[tab]:
			if test.call(row):
				town.open_grid(tab)
				town.choose(row,right)
				return
	go.call(0,func(r): return r[0]=="City hatchback")
	town.look=2.5
	await until(1.,func(): return false)
	await snap("driver")
	go.call(0,func(r): return r[2]=="Bikes")
	town.look=2.3
	await until(1.,func(): return false)
	await snap("biker")
	for row in [["plane trainer","trainer"],["plane jumbo","jumbo"],["jet","jet"]]:
		go.call(1,func(r): return town.fleet[r[1]][1]==row[0])
		town.look=.5
		await until(1.5,func(): return false)
		await snap("out_"+row[1])
		town.air_start()
		town.third=false
		town.look=0.
		await until(1.2,func(): return false)
		await snap("in_"+row[1])
		if row[1]=="trainer":
			town.third=true
			await snap("air_"+row[1])
func apron():
	# Ten aircraft in a row from the menu never end up inside each other.
	var count=0
	for row in town.entries[1]:
		if town.mode(row[1])!=1 or count>=10: continue
		if count>0 and row[1]%9!=0 and not "Jumbo" in row[0]: continue
		town.open_grid(1)
		town.choose(row)
		await frames(3)
		count+=1
	var worst=INF
	for i in town.cars.size():
		for j in i:
			if town.types[i]>0 and town.types[j]>0: worst=minf(worst,town.cars[i].position.distance_to(town.cars[j].position))
	ok("aircraft keep apart",worst>9. and town.on_ground,"closest %.1f m, %d aircraft"%[worst,count])
	town.look=-.9
	await until(6.,func(): return false)
	await snap("apron")
	town.look=0.
	town.third=false
	await until(.5,func(): return false)
	await snap("cockpit")
