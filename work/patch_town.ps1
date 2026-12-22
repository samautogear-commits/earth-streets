. "$PSScriptRoot\patchlib.ps1"
Read-Source 'town.gd'
Set-Part 'var savefile="user://earth-streets-2027.save"' @'
var savefile="user://earth-streets-2028.save"
var life=preload("res://life.gd").new()
var play=preload("res://play.gd").new()
var updater=preload("res://updater.gd").new()
var aboard=null
var worlds_ready=false
'@.TrimEnd()
Set-Part "	starter_plane=cars.size()`n" @'
	add_child(life)
	life.setup(self)
	add_child(play)
	play.setup(self)
	add_child(updater)
	updater.setup(self)
	worlds_ready=true
	starter_plane=cars.size()

'@
Set-Part "	update_cam()`nfunc sfx():" "	update_cam()`n	if not checking: get_tree().create_timer(9.).timeout.connect(updater.check)`nfunc sfx():"
Set-Part "	breeze.stop()`n	gun_sound.stream=null" "	breeze.stop()`n	life.stop()`n	play.stop()`n	gun_sound.stream=null"
Set-Part '	if ride>=0: return "exit"' "	if aboard!=null: return `"get off`" if aboard.v<1. else `"`"`n	if ride>=0: return `"exit`""
Set-Part '	var door=entrance()' "	if life.train_near(pos)!=null: return `"board train`"`n	var door=entrance()"
Set-Part '		"exit":' @'
		"board train":
			aboard=life.train_near(pos)
			aboard.wait=maxf(aboard.wait,3.)
			look=0
			pitch=0
			third=false
			note("Enjoy the ride   •   K  Outside view     F  Get off at a stop")
		"get off": leave_train()
		"exit":
			if types[ride]>0 and pos.y>support(pos)+26:
				play.jump()
				return
'@.TrimEnd()
Set-Part 'note("Local tip   /   Look for the ramps in West End.")' 'note(["Someone hid gold stars all over town. I found one on a roof.","Press Y if you want some work. Taxis pay best.","Jump out of a helicopter and press Space. Trust me.","The train stops at the station. You can ride it.","Press O if you don''t like the weather.","Try the radio. Press N in the car.","Real weather? Esc, then Live weather."][int(elapsed)%7])'
Set-Part "func drive(dt):`n" @'
func leave_train():
	var t=aboard
	aboard=null
	third=false
	var n=t.cars[2]
	for f in [-1.,1.]:
		for far in [2.9,4.,6.]:
			var p=n.global_transform*Vector3(f*far,0,0)
			p.y=land_y(p)
			if not blocked(p):
				pos=p
				yaw=n.rotation.y
				return
	pos.y=land_y(pos)
func find_pad(p):
	# Open ground for an aircraft left in mid-air.
	var spot=traffic1.pick(20,240,true)
	if spot!=null:
		var c=chunks[spot[0]][0]
		var q=c.verts[spot[1]].lerp(c.verts[spot[2][0]],.5)
		p=relative(spot[0])+Vector3(q.x,0,q.y)
	p.y=land_y(p)
	return p
func thin_hit(p,radius):
	# Tree trunks and posts.
	var id=tile_coord(p)
	if not chunks.has(id): return false
	var c=chunks[id][0]
	var v=p-relative(id)
	var q=Vector2(v.x,v.z)
	var a=Vector2i(((q-Vector2.ONE*(radius+.6))/8.).floor())
	var b=Vector2i(((q+Vector2.ONE*(radius+.6))/8.).floor())
	for x in range(a.x,b.x+1):
		for y in range(a.y,b.y+1):
			for w in c.posts.get(Vector2i(x,y),[]):
				if p.y<w.w and Vector2(w.x,w.y).distance_to(q)<w.z+radius: return true
	return false
func drive(dt):
	if play.chute>0:
		play.fall(dt)
		return
	if aboard!=null:
		var n=aboard.cars[2]
		pos=n.global_transform*Vector3(.55,1.05,0)
		yaw=n.rotation.y
		return

'@
Set-Part "func update_cam():`n	var a=yaw+look`n" @'
func update_cam():
	aim_cam()
	if play.chute>0: play.pose()
	elif play.canopy.visible: play.pose()
	if aboard!=null:
		var b=aboard.cars[2].global_basis
		rider.visible=false
		if third:
			cam.basis=Basis.from_euler(Vector3(clampf(pitch-.12,-1.2,.3),yaw+look+.5,0))
			cam.position=pos+cam.basis.z*27.+Vector3.UP*4.
			cam.position.y=maxf(cam.position.y,land_y(cam.position)+1.5)
		else:
			cam.basis=b*Basis.from_euler(Vector3(pitch,look-1.35,0))
			cam.position=pos+b*Vector3(.72,1.65,.6)
		hand.visible=false
	if play.drone: play.fly_drone(get_process_delta_time())
func aim_cam():
	var a=yaw+look

'@
Set-Part "		motion(dt)`n		drive(dt)`n" "		motion(dt)`n		life.update(dt)`n		if not play.drone: drive(dt)`n		play.update(dt)`n"
Set-Part "	sun.light_energy=smoothstep(.0,.35,light)*1.75" @'
	var grey=smoothstep(.55,1.,life.cloud)
	sun.light_energy=smoothstep(.0,.35,light)*1.75*lerpf(1.,.20,grey)
	sun.shadow_opacity=1.-.7*grey
'@
Set-Part "	env.ambient_light_energy=lerpf(.62,.34,dusk)" "	env.ambient_light_energy=lerpf(.62,.34,dusk)*lerpf(1.,.86,grey)+life.flash*.9*(.4+dusk)"
Set-Part "	env.fog_light_energy=.9" @'
	env.fog_light_energy=.9*lerpf(1.,.78,grey*(1.-dusk))
	env.fog_density=.00016+pow(life.mist,2.6)*.0085+life.rain_now*.0006+life.snow_now*.0016
	# Wet streets mirror the lights and buildings.
	env.ssr_enabled=life.wet>.3 and room==null
'@
Set-Part '	sky1.set_shader_parameter("day",smoothstep(0.,.4,light))' @'
	sky1.set_shader_parameter("day",smoothstep(0.,.4,light))
	sky1.set_shader_parameter("cloudy",snappedf(life.cloud,.02))
	sky1.set_shader_parameter("flash",snappedf(life.flash,.1))
'@
Set-Part "	env.tonemap_exposure=.76" "	env.tonemap_exposure=.76`n	env.ssr_max_steps=40`n	env.ssr_fade_in=.12`n	env.ssr_depth_tolerance=.35"
Set-Part "quick,active_slot,output,db,room_items,anchor])" "quick,active_slot,output,db,room_items,anchor,play.pack()])"
Set-Part 'if not FileAccess.file_exists(path) and path.ends_with("2027.save"): path="user://planet.save"' @'
if not FileAccess.file_exists(path) and path.ends_with("2028.save"): path="user://earth-streets-2027.save"
	if not FileAccess.file_exists(path) and path.ends_with("2027.save"): path="user://planet.save"
'@
Set-Part "	if v.size()>19: room_items=v[19]" "	if v.size()>19: room_items=v[19]`n	if v.size()>21: play.unpack(v[21])"
Set-Part "	if blocked(p): return true`n	if ride<0: return false" @'
	if blocked(p) or life.hits_train(p+Vector3.UP): return true
	# A trunk or post that already touches the player never traps them.
	var solid1=ride<0 or types[ride]==0
	if solid1 and thin_hit(p,.3 if ride<0 else .8) and not thin_hit(pos,.3 if ride<0 else .8): return true
	if ride<0: return false
'@
Set-Part "	return blocked(p+f*1.75) or blocked(p-f*tail)" @'
	if solid1 and thin_hit(p+f*1.75,.7) and not thin_hit(pos+f*1.75,.7): return true
	return blocked(p+f*1.75) or blocked(p-f*tail)
'@
Set-Part "	traffic1.reset()" "	traffic1.reset()`n	if worlds_ready:`n		if aboard!=null:`n			aboard=null`n			third=false`n		life.reset()`n		play.reset()"
Set-Part "	for i in 40: driving_pop.append(vehicle(Vector3.ZERO,0,street_paints[i*5%12],0,true))" "	for i in 40: driving_pop.append(vehicle(Vector3.ZERO,0,`"d9a514`" if i in [3,17,29] else (`"23627a`" if i%13==5 else street_paints[i*5%12]),0,true,`"bus`" if i%13==5 else `"`"))"
Set-Part "		chunk.tree_far.clear()`n" @'
		chunk.tree_far.clear()
		if chunk.beacons.size() and worlds_ready:
			var data=PackedFloat32Array()
			for p in chunk.beacons: data.append_array(PackedFloat32Array([1,0,0,p.x,0,1,0,p.y,0,0,1,p.z]))
			many(root,life.beacon,data,false).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

'@
Set-Part "	if detail_worker.is_started(): detail_worker.wait_to_finish()`n" "	if detail_worker.is_started(): detail_worker.wait_to_finish()`n	if play.thinker.is_started(): play.thinker.wait_to_finish()`n"

# Controls
Set-Part "	if e is InputEventMouseMotion:`n" @'
	if e is InputEventMouseMotion and play.drone:
		play.drone_look.x-=e.relative.x*.0025
		play.drone_look.y=clampf(play.drone_look.y-e.relative.y*.0025,-1.5,1.5)
		return
	if e is InputEventMouseMotion:

'@
Set-Part "	if click and ride<0 and gun<0 and not skateboard:" "	if click and ride<0 and gun<0 and not skateboard and not play.drone and play.chute==0 and aboard==null:"
Set-Part "	if not key: return`n" @'
	if not key: return
	if play.drone and e.keycode not in [KEY_F3,KEY_F2,KEY_F1,KEY_O,KEY_N,KEY_ESCAPE]: return
	if play.chute>0 and e.keycode in [KEY_F,KEY_V,KEY_B,KEY_P,KEY_J,KEY_T,KEY_G,KEY_TAB,KEY_I]: return

'@
Set-Part "		KEY_F1: hidden_ui=not hidden_ui" @'
		KEY_Y: play.menu_job()
		KEY_O: note("Weather   •   "+life.cycle())
		KEY_N: play.tune(play.station+1)
		KEY_Q:
			if ride>=0 and types[ride]==0: play.honk()
		KEY_F3: play.toggle_drone()
		KEY_F5: updater.press()
		KEY_F1: hidden_ui=not hidden_ui
'@
Set-Part '"Test sound  /  U","Change output","Volume down","Volume up"]' '"Test sound  /  U","Change output","Volume down","Volume up","Check for updates","Taxi job","Delivery job","Race","Weather  /  O","Live weather","Radio  /  N","Drone camera  /  F3","Stop job"]'
Set-Part '"⇆","−","+"][i]' '"⇆","−","+","↻","$","▣","⚑","☂","☁","♪","◎","×"][i]'
Set-Part "				18,19:" @'
				20: updater.press()
				21,22,23: play.start(["taxi","delivery","race"][i-21])
				24: note("Weather   •   "+life.cycle())
				25:
					life.live=not life.live
					if life.live:
						life.ask_live()
						note("Getting the real weather here")
					else:
						life.mode="Auto"
						note("Live weather off")
				26: play.tune(play.station+1)
				27: play.toggle_drone()
				28:
					if play.job!="": play.cancel("Job stopped")
				18,19:
'@
Set-Part '		if tab==5 and row[1]==11: txt="Sound off" if muted else "Sound on"' @'
		if tab==5 and row[1]==11: txt="Sound off" if muted else "Sound on"
		if tab==5 and row[1]==20: txt=updater.status()
		if tab==5 and row[1]==25: txt="Live weather  on" if life.live else "Live weather  off"
'@
Set-Part '	label(43,53,"EARTH",32,lime,true)' "	label(43,53,`"EARTH`",32,lime,true)`n	label(43,705,`"Developed by Sam Segal   •   `"+updater.VERSION,12,`"7f8d94`")"
Set-Part 'label(43,686,"TAB   Close      •      Wheel or arrows   Browse",16,"98a7af")' 'label(43,682,"TAB   Close      •      Wheel or arrows   Browse",16,"98a7af")'
# On-screen display
Set-Part '	label(13,712,"OpenFreeMap   © OpenMapTiles   © OpenStreetMap contributors",11,"fffdf4")' @'
	label(13,712,"OpenFreeMap   © OpenMapTiles   © OpenStreetMap contributors",11,"fffdf4")
	if play.drone: return
	play.draw_hud()
'@
Set-Part "func draw_ui():`n" "func draw_ui():`n	play.mini.visible=page==`"`" and not hidden_ui and not play.drone and room==null`n	if play.mini.visible: play.mini.queue_redraw()`n"
Set-Part 'var tip="WASD  Move     F  Interact     K  View     I  Pack     T  Travel     H  Help     Esc  Menu"' 'var tip="WASD  Move     F  Interact     Y  Job     N  Radio     O  Weather     T  Travel     H  Help     Esc  Menu"'
Set-Part '"W/S  Drive     A/D  Steer     Space  Brake     F  Exit     K  View     Tab  Browse"' '"W/S  Drive     A/D  Steer     Space  Brake     Q  Horn     N  Radio     Y  Job     F  Exit     K  View"'
Set-Part "	var width=ThemeDB.fallback_font.get_string_size(tip," "	if play.chute>0: tip=`"WASD  Steer     Space  Open parachute`" if play.chute==1 else `"W  Faster     S  Slower     A/D  Drift     Mouse  Turn`"`n	elif aboard!=null: tip=`"Mouse  Look around     K  Outside view     F  Get off at a stop     N  Radio`"`n	var width=ThemeDB.fallback_font.get_string_size(tip,"
Set-Part "	if ride<0 and gun<0 and not skateboard:`n		draw_bar()" "	if ride<0 and gun<0 and not skateboard and play.chute==0 and aboard==null:`n		draw_bar()"
Set-Part "	label(640-width/2,683,tip,16,`"f3f6fa`")" "	label(640-width/2,683,tip,16,`"f3f6fa`")`n	play.draw_intro()"
Set-Part '"U   Enable & test sound     Backspace   Recover     Esc   Settings & audio"]' '"U   Enable & test sound     Backspace   Recover     Esc   Settings & audio","Y   Start or stop a job     Q   Horn     N   Radio     O   Weather     F3   Drone     F5   Update","In the air   F   Skydive, then Space for the parachute     •     Trains   F   Board at a stop"]'
Set-Part 'for i in lines.size(): label(285,208+i*42,lines[i],18,white)' 'for i in lines.size(): label(285,200+i*35,lines[i],17,white)'
Set-Part '"M   Local map & data credits     T   Find a place on Earth     P   Northeast Philadelphia Airport",15,"bdc6c4")' '"M   Local map & data credits     T   Find a place on Earth     P   Northeast Philadelphia Airport",15,"bdc6c4")
		label(285,612,"Developed by Sam Segal",13,"8b979c")'
Save-Source 'town.gd'

Read-Source 'traffic.gd'
Set-Part "		var others=[town.pos]`n		for o in drivers:`n			if o!=d and o.on and Vector2(o.dir).dot(d.dir)>-.35: others.append(o.n.position)`n		for p in others:`n			var q=p-me" @'
		var others=[[town.pos,2.3]]
		for o in drivers:
			if o!=d and o.on and Vector2(o.dir).dot(d.dir)>-.35: others.append([o.n.position,o.half])
		# Cars wait for people crossing and for trains.
		for w in walkers:
			if w.on and w.cross!=null and w.moving: others.append([w.n.position,.6])
		for t in town.life.trains:
			if t.path.size():
				for n in t.cars: others.append([n.position,9.4])
		for row in others:
			var p=row[0]
			var q=p-me
'@
Set-Part "want=minf(want,maxf(0.,(f-6.6)*.9))" "want=minf(want,maxf(0.,(f-2.-d.half-row[1])*.9))"
Set-Part 'drivers.append({"n":n,"on":false,"v":0.,"yaw":0.})' 'drivers.append({"n":n,"on":false,"v":0.,"yaw":0.,"half":5.7 if n.get_meta("kind","")=="bus" else 2.3})'
Set-Part 'walkers.append({"n":n,"on":false,"step":rng.randf()*TAU})' 'walkers.append({"n":n,"on":false,"step":rng.randf()*TAU,"cross":null,"moving":false})'
Set-Part "o.n.position.distance_to(Vector3(at.x,o.n.position.y,at.z))<9:" "o.n.position.distance_to(Vector3(at.x,o.n.position.y,at.z))<4.4+d.half+o.half:"
Set-Function "stroll" "func begin(" @'
func stroll(w,dt):
	var c=town.chunks[w.id][0]
	if w.cross!=null:
		walk_over(c,w,dt)
		return
	var a=c.verts[w.a]
	var b=c.verts[w.b]
	var size=a.distance_to(b)
	w.s+=dt*w.pace*w.way
	if w.s>size-w.trim1 or w.s<w.trim0:
		w.s=clampf(w.s,minf(w.trim0,size*.5),maxf(size-w.trim1,size*.5))
		if not turn_corner(c,w): w.way=-w.way
		if w.cross!=null: return
		a=c.verts[w.a]
		b=c.verts[w.b]
	var d=a.direction_to(b)
	place(w,a+d*w.s+Vector2(-d.y,d.x)*w.side,d*w.way,dt)
	w.step+=dt*w.pace*4.1
	town.People.gait(w.n,w.step,.42)
func place(w,p,d,dt):
	w.p=p
	var at=town.relative(w.id)+Vector3(p.x,0,p.y)
	at.y=town.land_y(at)
	w.n.position=at
	w.n.rotation.y=lerp_angle(w.n.rotation.y,atan2(-d.x,-d.y),1.-exp(-dt*6.))
func trims(c,w):
	# Bends are walked straight through; junctions leave room for the crossing.
	w.trim0=0. if c.links[w.a].size()==2 else 7.
	w.trim1=0. if c.links[w.b].size()==2 else 7.
func turn_corner(c,w):
	var v=w.b if w.way>0 else w.a
	var from=w.a if w.way>0 else w.b
	var options=c.links[v].filter(func(l): return l[0]!=from and c.verts[v].distance_to(c.verts[l[0]])>(3. if c.links[v].size()==2 else 17.))
	if options.is_empty(): return false
	var l=options[rng.randi()%options.size()]
	var hand=signf(w.side*w.way)
	var old=w.p
	var keep=[w.a,w.b,w.way,w.side]
	w.a=v
	w.b=l[0]
	w.way=1.
	w.side=hand*(l[1]*.5+1.4)
	trims(c,w)
	w.s=w.trim0
	var d=c.verts[w.a].direction_to(c.verts[w.b])
	var goal=c.verts[w.a]+d*w.s+Vector2(-d.y,d.x)*w.side
	if c.built(goal) or old.distance_to(goal)>42.:
		w.a=keep[0]
		w.b=keep[1]
		w.way=keep[2]
		w.side=keep[3]
		trims(c,w)
		return false
	if old.distance_to(goal)>.8:
		w.cross=[old,goal]
		w.moving=false
		w.held=0.
	return true
func walk_over(c,w,dt):
	var d=w.p.direction_to(w.cross[1])
	if not w.moving:
		# Look both ways before stepping off the kerb.
		w.held+=dt
		var mid=(w.cross[0]+w.cross[1])*.5
		var clear=true
		if c.road(mid):
			for o in drivers:
				if o.on and o.id==w.id and o.v>1. and o.p.distance_to(mid)<17. and Vector2(o.dir).dot(mid-o.p)>-2.: clear=false
		if clear or w.held>9.: w.moving=true
		place(w,w.p,d,dt)
		town.People.gait(w.n,w.step,0.)
		return
	var step=minf(w.p.distance_to(w.cross[1]),dt*w.pace*1.2)
	place(w,w.p+d*step,d,dt)
	w.step+=dt*w.pace*4.9
	town.People.gait(w.n,w.step,.46)
	if w.p.distance_to(w.cross[1])<.05:
		w.cross=null
		w.moving=false
'@
Set-Part "	w.trim=8.`n" "	trims(c,w)`n	w.cross=null`n	w.moving=false`n"
Set-Part "	stroll(w,.001)" "	w.p=p`n	stroll(w,.001)"
Save-Source 'traffic.gd'