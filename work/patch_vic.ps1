# One-time: puts the undercover Crown Victoria into the game. Already applied; do not run twice.
. (Join-Path $PSScriptRoot 'patchlib.ps1')
Read-Source 'town.gd'
Set-Part 'func customize(i,p,a):
' 'const Vic=preload("res://vic.gd")
var dusk_now=0.
func undercover(p,a):
	var n=node(p)
	n.rotation.y=a
	n.set_meta("catalog",-7)
	Vic.new().setup(self,n)
	cars.append(n)
	types.append(0)
	rotors.append(node(Vector3.ZERO,n))
	return n
func vic_car():
	for n in cars:
		if n.has_meta("vic"): return n
	return null
func my_vic():
	# The undercover car, if the player is driving it.
	return cars[ride].get_meta("vic") if ride>=0 and cars[ride].has_meta("vic") else null
func park_vic():
	# First start: leave it at the kerb by 100 York.
	if vic_car()!=null: return
	var spot=york_ground(20,19)
	for j in [4,-1,5,6]:
		var q=york_door+york_turn*Vector3(7.35+j*5.95,0,8.8)
		q.y=land_y(q)
		if not york_hit(q,2.4):
			spot=q
			break
	undercover(spot,york_facing+PI*.5)
func bring_vic():
	if ride>=0 or aboard!=null or room!=null or play.chute>0:
		note("Get out first, then ask for the undercover car")
		return
	var n=vic_car()
	if n==null: n=undercover(pos,yaw)
	for i in 16:
		var d=forward().rotated(Vector3.UP,(1 if i%2 else -1)*int((i+1)/2)*.39)
		var q=pos+d*6.5
		q.y=land_y(q)
		var side=d.cross(Vector3.UP)
		if blocked(q) or blocked(q+side*2.) or blocked(q-side*2.) or absf(q.y-pos.y)>2.5: continue
		traffic1.seat(n,q,atan2(-side.x,-side.z))
		note("Undercover car delivered   •   F  Drive")
		return
	note("No room here   •   Try a street")
func customize(i,p,a):
	if i==-7: return undercover(p,a)
'
Set-Part '	york_car=cars.size()
' '	york_car=cars.size()
	york_door=door
	york_turn=b
	york_facing=a
'
Set-Part 'func york_movement():
' 'var york_door=Vector3.ZERO
var york_turn=Basis.IDENTITY
var york_facing=0.
func york_movement():
'
Set-Part '	else: resume_game()
	if photo' '	else: resume_game()
	park_vic()
	if photo'
Set-Part '	light_lamps(dusk)
	sun.rotation' '	dusk_now=dusk
	light_lamps(dusk)
	if not shutting_down:
		for n in cars:
			if n.has_meta("vic"): n.get_meta("vic").update(dt)
	sun.rotation'
Set-Part '(11 if cars[ride].get_meta("kind","")=="electric" else 7)' '(11 if cars[ride].get_meta("kind","")=="electric" else (9.5 if my_vic()!=null else 7))'
Set-Part '	life.stop()
	play.stop()
' '	life.stop()
	play.stop()
	for n in cars:
		if n.has_meta("vic"): n.get_meta("vic").stop()
'
Set-Part '		KEY_L:
' '		KEY_L:
			var v=vic_car()
			if my_vic()!=null or (ride<0 and v!=null and v.position.distance_to(pos)<9.): v.get_meta("vic").lights() if my_vic()==null else my_vic().lights()
'
Set-Part '		KEY_Z:
' '		KEY_Z:
			if my_vic()!=null: my_vic().wail()
'
Set-Part '"Drone camera  /  F3","Stop job"]' '"Drone camera  /  F3","Stop job","Undercover car"]'
Set-Part '				28:
' '				29: bring_vic()
				28:
'
Set-Part '	elif gun>=0: tip="Left click' '		if my_vic()!=null: tip="W/S  Drive     A/D  Steer     Space  Brake     L  Police lights     Z  Siren     Q  Air horn     K  View     F  Exit"
	elif gun>=0: tip="Left click'
Save-Source 'town.gd'
Read-Source 'play.gd'
Set-Part '	if town.muted: return
	horn.volume_db' '	if town.muted: return
	if town.my_vic()!=null:
		town.my_vic().horn()
		return
	horn.volume_db'
Save-Source 'play.gd'
Read-Source 'traffic.gd'
Set-Part '"yaw":0.,"half"' '"yaw":0.,"aside":0.,"half"'
Set-Part '	return [a+dir*d.s+Vector2(-dir.y,dir.x)*shift,dir,w]' '	return [a+dir*d.s+Vector2(-dir.y,dir.x)*(shift+d.aside*1.5),dir,w]'
Set-Part '	d.stuck=d.stuck+dt if d.v<.3' '	# Everyone pulls over for a siren.
	var cop=town.my_vic()
	var yield_now=cop!=null and cop.siren_on and me.distance_to(town.pos)<75.
	d.aside=move_toward(d.aside,1. if yield_now else 0.,dt*.75)
	if yield_now:
		want=minf(want,4.5*(1.-d.aside))
		d.stuck=0.
	d.stuck=d.stuck+dt if d.v<.3'
Save-Source 'traffic.gd'
Read-Source 'vic.gd'
Set-Part '	probe.visible=false
' '	probe.visible=false
	probe.top_level=true
'
Set-Part '		probe_wait=.30 if absf(v)>1. else 1.2
		probe.position.y=.2+.002*(tick%7)' '		probe_wait=.30 if absf(v)>1. else 2.5
		probe.global_position=car.global_position+Vector3(0,.2+.002*(tick%7),0)'
Set-Part '		rear_cam.environment=town.env
' '		for k in ["ambient_light_color","ambient_light_sky_contribution","ambient_light_energy","fog_light_color","fog_light_energy","fog_density"]: rear_env.set(k,town.env.get(k))
'
Set-Part '	rear_cam.cull_mask=1
' '	rear_cam.cull_mask=1
	rear_env=town.env.duplicate()
	for k in ["ssao_enabled","ssil_enabled","ssr_enabled","glow_enabled","sdfgi_enabled","volumetric_fog_enabled"]: rear_env.set(k,false)
	rear_cam.environment=rear_env
'
Set-Part 'var rear_cam=Camera3D.new()
' 'var rear_cam=Camera3D.new()
var rear_env
'
Set-Part '		far.layers=2
' '		far.layers=2
		for i in far.mesh.get_surface_count():
			if far.mesh.surface_get_material(i) is ShaderMaterial and far.mesh.surface_get_material(i).shader==parts.shader: far.set_surface_override_material(i,parts)
'
Set-Part '	var near=car.global_position' '	if siren_on and not mine:
		siren_on=false
		siren.stop()
	var near=car.global_position'
Save-Source 'vic.gd'
'patched'
