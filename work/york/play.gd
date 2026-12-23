extends Node3D
# Things to do: taxi and delivery jobs, street and sky races, hidden stars, skydiving,
# the drone camera and the radio. Also the live map, speedometer and place name on screen.
const LIME=Color("d2ff37")
const GOLD=Color("ffb440")
const RANKS=[[0,"Newcomer"],[500,"Local"],[2000,"Regular"],[5000,"Navigator"],[12000,"Globetrotter"],[30000,"Legend"]]
const STATIONS=["Porch Light Radio  •  late-night beats","Neon 118  •  synth drive","The Blue Room  •  slow jazz","Night Shift FM  •  fast electronic"]
var town
var rng=RandomNumberGenerator.new()
var cash=0
var found={}
var records={}
var trips=0
var job=""
var stage=0
var goal=Vector3.INF
var gates=[]
var gate=0
var clock=0.
var limit=0.
var pay=0
var countdown=0.
var tries=0
var fare
var route=PackedVector2Array()
var route_from=Vector2.INF
var thinker=Thread.new()
var wanted=null
var marker
var ring
var arrows
var star_mesh
var stars={}
var mini=Control.new()
var lines={}
var rails_near=PackedVector2Array()
var gathered=Vector3.INF
var gathered_count=-1
var look_time=0.
var street=""
var area=""
var chute=0
var fall_v=Vector3.ZERO
var canopy
var drone=false
var drone_p=Vector3.ZERO
var drone_look=Vector2.ZERO
var saved_look=Vector2.ZERO
var station=-1
var radio=AudioStreamPlayer.new()
var fx=AudioStreamPlayer.new()
var horn=AudioStreamPlayer.new()
var intro=6.
var pop=""
var pop_time=0.
func setup(owner):
	town=owner
	rng.randomize()
	radio.bus="Radio"
	fx.bus="Effects"
	horn.bus="Horns"
	add_child(radio)
	add_child(fx)
	add_child(horn)
	fx.stream=load("res://sfx_coin.wav")
	horn.stream=load("res://sfx_horn.wav")
	marker=MeshInstance3D.new()
	add_child(marker)
	marker.mesh=CylinderMesh.new()
	marker.mesh.top_radius=3.2
	marker.mesh.bottom_radius=3.2
	marker.mesh.height=60.
	marker.mesh.cap_top=false
	marker.mesh.cap_bottom=false
	marker.mesh.material=glow("shader_type spatial;render_mode unshaded,blend_add,cull_disabled,shadows_disabled,fog_disabled;uniform vec3 tone:source_color=vec3(.8,1.,.2);void fragment(){float h=1.-UV.y*2.;float up=UV.y;float s=pow(clamp(up,0.,1.),5.);s+=.22*step(.94,fract(up*9.-TIME*-.6))*up*up;ALBEDO=tone*1.5;ALPHA=clamp(s*.75,0.,1.);}")
	marker.visible=false
	ring=MeshInstance3D.new()
	add_child(ring)
	ring.mesh=TorusMesh.new()
	ring.mesh.inner_radius=9.
	ring.mesh.outer_radius=10.2
	ring.mesh.material=glow("shader_type spatial;render_mode unshaded,shadows_disabled,fog_disabled;void fragment(){ALBEDO=mix(vec3(1.,.55,.08),vec3(1.,.9,.35),.5+.5*sin(TIME*5.))*1.7;}")
	ring.visible=false
	arrows=MultiMeshInstance3D.new()
	add_child(arrows)
	arrows.multimesh=MultiMesh.new()
	arrows.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in [-1.,1.]:
		for p in [Vector3(0,0,-.7),Vector3(f*.75,0,.25),Vector3(f*.75,0,.65),Vector3(0,0,-.7),Vector3(f*.75,0,.65),Vector3(0,0,-.25)]: st.add_vertex(p)
	st.set_material(glow("shader_type spatial;render_mode unshaded,blend_add,cull_disabled,shadows_disabled;void fragment(){ALBEDO=vec3(.72,1.,.16);ALPHA=.75;}"))
	arrows.multimesh.mesh=st.commit()
	arrows.multimesh.instance_count=26
	arrows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arrows.visible=false
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var a=star_point(i)
		var b=star_point(i+1)
		for z in [-.13,.13]:
			st.set_normal(Vector3((a.x+b.x)*.6,(a.y+b.y)*.6,signf(z)).normalized())
			for p in ([a,b,Vector3(0,0,z)] if z>0 else [b,a,Vector3(0,0,z)]): st.add_vertex(p)
	star_mesh=st.commit()
	var gold=StandardMaterial3D.new()
	gold.albedo_color=Color(1.,.70,.12)
	gold.metallic=.85
	gold.roughness=.22
	gold.emission_enabled=true
	gold.emission=Color(1.,.55,.05)
	gold.emission_energy_multiplier=.55
	gold.cull_mode=BaseMaterial3D.CULL_DISABLED
	star_mesh.surface_set_material(0,gold)
	canopy=make_canopy()
	add_child(canopy)
	canopy.visible=false
	mini.clip_contents=true
	mini.mouse_filter=Control.MOUSE_FILTER_IGNORE
	mini.draw.connect(draw_mini)
	town.ui.add_child(mini)
	mini.position=Vector2(20,498)
	mini.size=Vector2(196,196)
func glow(code):
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code=code
	return m
func star_point(i):
	var r=.62 if i%2==0 else .27
	return Vector3(sin(i*PI/5)*r,cos(i*PI/5)*r,0)
func make_canopy():
	var k=preload("res://kit.gd").new()
	var tones=[Color(.72,.92,.10),Color(.07,.09,.11)]
	for i in 12:
		var last=null
		for j in 7:
			var row=[]
			for x in [i,i+1]:
				var u=(x/12.-.5)*2.
				var a=u*1.02
				row.append(Vector3(sin(a)*4.6,3.1+cos(a)*3.4,lerpf(-1.25,1.35,j/6.))+Vector3.UP*sin(j/6.*PI)*.32)
			if last!=null: k.quad(last[0],last[1],row[1],row[0],Vector3((last[0].x+last[1].x)*.11,1,0).normalized(),tones[i%2],.75)
			last=row
	for i in range(0,13,2):
		var a=(i/12.-.5)*2.04
		for z in [-1.1,1.1]: k.tube(Vector3(sin(a)*4.6,3.1+cos(a)*3.4,z),Vector3(signf(a)*.22,1.45,0),.008,.008,Color(.8,.8,.78))
	var n=MeshInstance3D.new()
	n.mesh=k.mesh(town.props.mat)
	return n
func stop():
	for p in [radio,fx,horn]:
		p.stop()
		p.stream=null
	if thinker.is_started(): thinker.wait_to_finish()

# ---- Save ----
func pack(): return {"cash":cash,"found":found,"records":records,"trips":trips,"station":station,"weather":town.life.mode,"avatar":town.avatar.pack()}
func unpack(d):
	if not d is Dictionary: return
	town.avatar.unpack(d.get("avatar",null))
	cash=int(d.get("cash",0))
	found=d.get("found",{})
	records=d.get("records",{})
	trips=int(d.get("trips",0))
	station=int(d.get("station",-1))
	if d.get("weather","Auto") in town.life.ORDER: town.life.choose(d.get("weather","Auto"))
	tune(station,false)
func rank():
	var out=RANKS[0][1]
	for r in RANKS: if cash>=r[0]: out=r[1]
	return out
func earn(n,why):
	var before=rank()
	cash+=n
	pop="+$%d   %s"%[n,why]
	pop_time=3.6
	if rank()!=before: town.note("New rank   •   "+rank())
	if not town.muted:
		fx.volume_db=-7.
		fx.play()

# ---- Radio and horn ----
func tune(i,tell=true):
	station=i if i<STATIONS.size() else -1
	if station<0:
		radio.stop()
		if tell: town.note("Radio off")
		return
	radio.stream=load("res://radio%d.wav"%station)
	town.life.loop(radio.stream)
	radio.play()
	if tell: town.note(STATIONS[station])
func honk():
	if town.muted: return
	if town.my_vic()!=null:
		town.my_vic().horn()
		return
	toot()
func toot():
	if town.muted: return
	horn.volume_db=-6.
	horn.pitch_scale=.7 if town.ride>=0 and town.cars[town.ride].get_meta("base","") in ["bus","van","rig"] else 1.
	horn.play()

# ---- Jobs ----
func menu_job():
	if job!="": cancel("Job cancelled")
	else: start(["taxi","delivery","race"][rng.randi()%3])
func spot(low,high):
	# A place beside a real street.
	for i in 12:
		var p=town.traffic1.pick(low,high,true)
		if p==null: continue
		var c=town.chunks[p[0]][0]
		var a=c.verts[p[1]]
		var b=c.verts[p[2][0]]
		var q=a.lerp(b,.5)
		var v=town.relative(p[0])+Vector3(q.x,0,q.y)
		if not town.chunks.has(town.tile_coord(v)): continue
		v.y=town.land_y(v)
		return v
	return null
func start(kind):
	clear()
	if town.room!=null: town.leave_room()
	if kind=="race" and town.ride>=0 and town.types[town.ride]!=0:
		sky_race()
		return
	var p=spot(130,360) if kind!="race" else spot(650,1300)
	if p==null:
		town.note("No streets close enough here   •   T  Travel to a town")
		return
	job=kind
	stage=0
	tries=0
	clock=0.
	goal=p
	match kind:
		"taxi": town.note("Taxi   •   Pick up your passenger at the light")
		"delivery":
			limit=0.
			town.note("Delivery   •   Collect the parcel at the light")
		"race":
			stage=-1
			town.note("Street race   •   Planning the course")
	ask_route()
func clear():
	job=""
	goal=Vector3.INF
	gates=[]
	gate=0
	route=PackedVector2Array()
	marker.visible=false
	ring.visible=false
	arrows.visible=false
	if is_instance_valid(fare): fare.queue_free()
	fare=null
func cancel(why):
	clear()
	town.note(why)
func reset():
	# The world's origin moved.
	if job!="": cancel("Job ended   •   You left the area")
	for n in stars.values(): n.queue_free()
	stars.clear()
	gathered=Vector3.INF
	route=PackedVector2Array()
func sky_race():
	job="sky"
	clock=0.
	stage=0
	var p=town.pos
	p.y=maxf(p.y,town.land_y(p)+130.)
	var a=town.yaw
	for i in 10:
		a+=rng.randf_range(-.42,.42)
		p+=Vector3(-sin(a),0,-cos(a))*(430. if town.types[town.ride]==1 else 230.)
		p.y=clampf(p.y+rng.randf_range(-45,55),town.land_y(p)+110.,town.land_y(p)+520.)
		gates.append([p,a])
	goal=gates[0][0]
	town.note("Sky race   •   Fly through 10 rings")
func finish_race():
	var place=area if area!="" else street
	var key=job+" "+place
	var length=0.
	for i in range(1,gates.size()): length+=gates[i][0].distance_to(gates[i-1][0])
	var pace=length/maxf(1.,clock)
	var medal="Gold" if pace>(46. if job=="sky" else 19.) else ("Silver" if pace>(34. if job=="sky" else 14.) else "Bronze")
	var best=records.get(key,INF)
	if clock<best: records[key]=clock
	var note1="%s medal   •   %s%s"%[medal,mmss(clock),"   •   New best!" if clock<best else "   •   Best "+mmss(best)]
	clear()
	earn({"Gold":400,"Silver":250,"Bronze":120}[medal],"Race finished")
	town.note(note1)
func mmss(t): return "%d:%04.1f"%[int(t/60.),fmod(t,60.)]
func arrived(reach): return Vector2(town.pos.x-goal.x,town.pos.z-goal.z).length()<reach and absf(town.pos.y-goal.y)<9.
func update_job(dt):
	if job=="": return
	if countdown>0.:
		countdown-=dt
		if town.ride>=0: town.speed=0.
		return
	clock+=dt
	match job:
		"taxi":
			if stage==0:
				if fare==null and goal.distance_to(town.pos)<250.:
					fare=town.person(goal,rng.randi()%40)
					var r=find_side(goal)
					fare.position=r
					goal=r
				if arrived(8.) and absf(town.speed)<2.5:
					if town.ride<0 or town.types[town.ride]!=0:
						if clock>1.5:
							clock=0.
							town.note("Your passenger needs a car")
						return
					var p=spot(420,1150)
					if p==null: return
					if is_instance_valid(fare): fare.queue_free()
					fare=null
					pay=60+int(p.distance_to(town.pos)*.16)
					limit=20.+p.distance_to(town.pos)/8.5
					clock=0.
					goal=p
					stage=1
					town.note("Drop off   •   %s"%near_street(p))
					ask_route()
			elif arrived(9.) and absf(town.speed)<2.5:
				trips+=1
				var tip=int(maxf(0.,limit-clock)*2.)
				clear()
				earn(pay+tip,"Fare, with $%d tip"%tip)
		"delivery":
			if arrived(7.):
				if stage>0: earn(70,"Parcel %d of 3"%stage)
				stage+=1
				if stage>3:
					trips+=1
					clear()
					earn(90,"Round finished")
					return
				var p=spot(170,520)
				if p==null:
					cancel("No more addresses nearby")
					return
				limit=30.+p.distance_to(town.pos)/7.
				clock=0.
				goal=p
				town.note("Parcel %d of 3   •   %s"%[stage,near_street(p)])
				ask_route()
			elif stage>0 and clock>limit: cancel("Too late   •   The parcel was returned")
		"race":
			if gates.is_empty(): return
			if arrived(11.): next_gate()
		"sky":
			if town.ride<0: cancel("Race ended")
			elif town.pos.distance_to(gates[gate][0])<13.: next_gate()
			elif gate<gates.size() and (town.pos-gates[gate][0]).dot(Vector3(-sin(gates[gate][1]),0,-cos(gates[gate][1])))>160.: cancel("Missed a ring   •   Y  Try again")
func next_gate():
	gate+=1
	if gate>=gates.size():
		finish_race()
		return
	goal=gates[gate][0]
	if not town.muted: fx.play()
func find_side(p):
	for r in [4.,5.5,7.,9.]:
		for i in 12:
			var q=p+Vector3(cos(i*TAU/12),0,sin(i*TAU/12))*r
			q.y=town.land_y(q)
			var id=town.tile_coord(q)
			if not town.chunks.has(id): continue
			var v=q-town.relative(id)
			if not town.chunks[id][0].road(Vector2(v.x,v.z)) and not town.blocked(q): return q
	return p

# ---- Finding the way along real streets ----
func ask_route():
	wanted=[Vector2(town.pos.x,town.pos.z),Vector2(goal.x,goal.z)]
func plan_route(from,to,tiles):
	# Runs in the background. Joins the streets of all loaded tiles and finds the shortest way.
	var g=AStar2D.new()
	var loose=[]
	for i in tiles.size():
		var c=tiles[i][0]
		var o=tiles[i][1]
		g.reserve_space(maxi(g.get_point_capacity(),g.get_point_count()+c.verts.size()+8))
		for v in c.verts.size():
			if c.links[v].is_empty(): continue
			g.add_point(i*100000+v,c.verts[v]+o)
			var p=c.verts[v]
			if c.links[v].size()==1 and minf(minf(p.x,p.y),minf(c.side-p.x,c.side-p.y))<190.: loose.append(i*100000+v)
		for v in c.verts.size():
			for l in c.links[v]:
				if l[2]>=0: g.connect_points(i*100000+v,i*100000+l[0],l[2]==0)
	for i in loose.size():
		# Streets are cut at tile borders; join each end to its partner on the other side.
		var a=g.get_point_position(loose[i])
		var best=-1
		var gap=210.
		for j in loose.size():
			if loose[j]/100000==loose[i]/100000: continue
			var d=a.distance_to(g.get_point_position(loose[j]))
			if d<gap:
				gap=d
				best=loose[j]
		if best>=0: g.connect_points(loose[i],best)
	if g.get_point_count()==0: return [to,PackedVector2Array()]
	var path=g.get_point_path(g.get_closest_point(from),g.get_closest_point(to))
	# Private lanes may not join up with the rest; then go as near as the streets allow.
	if path.is_empty(): path=g.get_point_path(g.get_closest_point(from),g.get_closest_point(to),true)
	# Even steps are easier to follow and draw.
	var out=PackedVector2Array()
	for i in path.size():
		if i:
			var n=maxi(1,int(path[i].distance_to(path[i-1])/12.))
			for k in n: out.append(path[i-1].lerp(path[i],(k+1)/float(n)))
		else: out.append(path[i])
	if out.size(): out.append(to)
	return [to,out]
func think():
	if thinker.is_started():
		if thinker.is_alive(): return
		var made=thinker.wait_to_finish()
		if goal==Vector3.INF or made[0].distance_to(Vector2(goal.x,goal.z))>14.: return
		route=made[1]
		if job=="race" and stage==-1:
			if route.size()<30:
				tries+=1
				var again=spot(550,1400) if tries<6 else null
				if again!=null:
					goal=again
					ask_route()
					return
				cancel("No clear course from here   •   Y  Try again")
				return
			stage=0
			var step=maxi(8,int(route.size()/11.))
			for i in range(step,route.size(),step):
				var q=Vector3(route[i].x,0,route[i].y)
				q.y=town.land_y(q)
				gates.append([q,0.])
			goal=gates[0][0]
			countdown=3.2
			clock=0.
			town.note("Street race   •   %d checkpoints"%gates.size())
		return
	if wanted==null: return
	var tiles=[]
	for id in town.chunks:
		var o=town.relative(id)
		tiles.append([town.chunks[id][0],Vector2(o.x,o.z)])
	thinker.start(plan_route.bind(wanted[0],wanted[1],tiles),Thread.PRIORITY_LOW)
	wanted=null
func trim_route():
	# Drops the part already driven, and asks again after a wrong turn.
	if route.is_empty(): return
	var p=Vector2(town.pos.x,town.pos.z)
	var best=0
	for i in mini(route.size(),40):
		if route[i].distance_to(p)<route[best].distance_to(p): best=i
	if best>0: route=route.slice(best)
	if route.size() and route[0].distance_to(p)>70. and job!="race" and wanted==null and not thinker.is_started(): ask_route()
func draw_arrows():
	arrows.visible=route.size()>3 and job!="sky" and goal!=Vector3.INF and town.pos.y<town.land_y(town.pos)+40.
	if not arrows.visible: return
	var mm=arrows.multimesh
	for i in mm.instance_count:
		if i+2>=route.size():
			mm.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO))
			continue
		var a=route[i+1]
		var d=(route[i+2]-a).normalized()
		if d==Vector2.ZERO: d=Vector2.UP
		var at=Vector3(a.x,0,a.y)
		at.y=town.land_y(at)+.22
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,atan2(-d.x,-d.y)),at))

# ---- Hidden stars ----
func show_stars():
	var keep={}
	for id in town.chunks:
		var c=town.chunks[id][0]
		var o=town.relative(id)
		for i in c.stars.size():
			var key="%d_%d_%d"%[posmod(id.x,16384),id.y,i]
			if found.has(key) or c.stars[i].distance_to(town.pos-o)>420.: continue
			keep[key]=true
			if stars.has(key): continue
			var n=MeshInstance3D.new()
			add_child(n)
			n.mesh=star_mesh
			n.position=o+c.stars[i]
			stars[key]=n
	for key in stars.keys():
		if keep.has(key): continue
		stars[key].queue_free()
		stars.erase(key)
func check_stars():
	for key in stars.keys():
		var n=stars[key]
		n.rotation.y=town.elapsed*1.9
		var reach=2.3 if town.ride<0 else 4.6
		if n.position.distance_to(town.pos+Vector3.UP*.8)<reach:
			found[key]=true
			n.queue_free()
			stars.erase(key)
			earn(50,"Hidden star   •   %d found"%found.size())

# ---- Skydiving ----
func jump():
	var v=town.cars[town.ride]
	var from=town.air_velocity if town.types[town.ride]==1 else town.rotor_velocity
	v.position=town.nearest_strip(town.pos) if town.types[town.ride]==1 else town.find_pad(town.pos)
	v.rotation=Vector3(0,town.yaw,0)
	town.ride=-1
	town.flight_id=-1
	town.rotor_id=-1
	town.speed=0.
	town.third=true
	town.skateboard=false
	town.equip(-1)
	town.pos-=Vector3.UP*2.5
	fall_v=from*.6
	chute=1
	town.note("Skydiving")
func fall(dt):
	var steer=Vector3.ZERO
	if town.page=="":
		steer=town.forward()*town.Keys.axis("foot","ahead","back")+town.forward().cross(Vector3.UP)*town.Keys.axis("foot","right","left")
	var ground=town.support(town.pos)
	var high=town.pos.y-ground
	if chute==1 and ((town.page=="" and town.Keys.held("foot","jump") and high<town.pos.y+1.) or high<70.):
		chute=2
		town.note("Parachute open")
	var goal_v=steer.limit_length()*(24. if chute==1 else 5.)-Vector3.UP*(54. if chute==1 else 4.6)
	if chute==2: goal_v+=town.forward()*7.5
	fall_v=fall_v.lerp(goal_v,1.-exp(-dt*(.55 if chute==1 else 2.6)))
	for axis in [0,2]:
		var next=town.pos
		next[axis]+=fall_v[axis]*dt
		if not town.blocked(next): town.pos=next
	town.pos.y=maxf(town.pos.y+fall_v.y*dt,ground)
	if town.pos.y<=ground+.02:
		chute=0
		canopy.visible=false
		town.vy=0.
		town.rider.rotation=Vector3(0,town.yaw,0)
		# Never land wedged against a wall or a parked car.
		if town.blocked(town.pos):
			for i in 60:
				var q=town.pos+Vector3(cos(i*2.4),0,sin(i*2.4))*(.6+i*.22)
				q.y=town.support(q+Vector3.UP*.15)
				if not town.blocked(q):
					town.pos=q
					break
		var d=INF
		if goal!=Vector3.INF: d=goal.distance_to(town.pos)
		earn(60,"Safe landing")
func pose():
	canopy.visible=chute==2
	if chute==0: return
	town.People.dive(town.rider,chute==2,town.elapsed)
	if chute==1:
		town.rider.rotation=Vector3(-1.25,town.yaw,sin(town.elapsed*2.)*.08)
		town.rider.position=town.pos+Vector3.UP*.8
	else:
		canopy.position=town.pos+Vector3.UP*.1
		canopy.rotation=Vector3(0,town.yaw,sin(town.elapsed*1.3)*.05)
	town.cam.position=town.pos+town.cam.basis.z*(6.5 if chute==1 else 11.)+Vector3.UP*(2.2 if chute==1 else 4.5)
	town.cam.look_at(town.pos+Vector3.UP*(1. if chute==1 else 3.))

# ---- Drone camera ----
func toggle_drone():
	drone=not drone
	if drone:
		saved_look=Vector2(town.yaw,town.pitch)
		drone_p=town.cam.global_position+Vector3.UP*2.
		drone_look=Vector2(town.yaw+town.look,town.pitch)
		town.note("Drone camera   •   F3  Back")
	else:
		town.yaw=saved_look.x
		town.pitch=saved_look.y
func fly_drone(dt):
	var b=Basis.from_euler(Vector3(drone_look.y,drone_look.x,0))
	var v=Vector3.ZERO
	if town.page=="": v=-b.z*town.Keys.axis("drone","ahead","back")+b.x*town.Keys.axis("drone","right","left")+Vector3.UP*town.Keys.axis("drone","up","down")
	drone_p+=v*dt*(75. if town.Keys.held("drone","run") else 16.)
	var d=drone_p-town.pos
	if d.length()>900.: drone_p=town.pos+d.limit_length(900.)
	drone_p.y=maxf(drone_p.y,town.land_y(drone_p)+.6)
	town.cam.global_transform=Transform3D(b,drone_p)
	town.hand.visible=false
	town.rider.visible=town.ride<0
	if town.ride<0:
		town.rider.position=town.pos
		town.rider.rotation=Vector3(0,saved_look.x,0)

# ---- On-screen map and dials ----
func near_street(p):
	var id=town.tile_coord(p)
	if not town.chunks.has(id): return "Open country"
	var v=p-town.relative(id)
	var q=Vector2(v.x,v.z)
	var best=""
	var gap=85.
	for s in town.chunks[id][0].street_signs:
		var path=s[0]
		for i in range(1,path.size()):
			var d=q.distance_to(Geometry2D.get_closest_point_to_segment(q,path[i-1],path[i]))
			if d<gap:
				gap=d
				best=s[1]
	return best if best!="" else "Off the street"
func gather():
	# Streets close enough to show on the small map, kept in groups by width.
	gathered=town.pos
	gathered_count=town.chunks.size()
	lines={}
	rails_near=PackedVector2Array()
	var here=Vector2(town.pos.x,town.pos.z)
	for id in town.chunks:
		var c=town.chunks[id][0]
		var o3=town.relative(id)
		var o=Vector2(o3.x,o3.z)
		if here.x<o.x-420 or here.y<o.y-420 or here.x>o.x+c.side+420 or here.y>o.y+c.side+420: continue
		for v in c.verts.size():
			if (c.verts[v]+o-here).length_squared()>230000.: continue
			for l in c.links[v]:
				if l[0]<v: continue
				var w=5. if l[1]<9.5 else (8. if l[1]<12.6 else 12.)
				if not lines.has(w): lines[w]=PackedVector2Array()
				lines[w].append(c.verts[v]+o)
				lines[w].append(c.verts[l[0]]+o)
		for t in c.tracks:
			for i in range(1,t[0].size()):
				if Vector2(t[0][i].x,t[0][i].z).distance_squared_to(here-o)>200000.: continue
				rails_near.append(Vector2(t[0][i-1].x,t[0][i-1].z)+o)
				rails_near.append(Vector2(t[0][i].x,t[0][i].z)+o)
func draw_mini():
	var s=mini.size
	var mid=s*.5+Vector2(0,24)
	mini.draw_rect(Rect2(Vector2.ZERO,s),Color(.055,.085,.095,.86))
	var turn=(town.yaw+town.look) if not drone else drone_look.x
	var zoom=.40 if town.ride<0 else lerpf(.34,.19,clampf(absf(town.speed)/60.,0,1))
	var here=Vector2(town.pos.x,town.pos.z)
	mini.draw_set_transform_matrix(Transform2D(turn,Vector2(zoom,zoom),0,mid)*Transform2D(0,-here))
	for w in lines: mini.draw_multiline(lines[w],Color(.42,.49,.50) if w<9. else Color(.66,.70,.66),w)
	if rails_near.size(): mini.draw_multiline(rails_near,Color(.62,.45,.36),3.)
	if route.size()>1 and job!="sky": mini.draw_polyline(route,LIME,7.)
	mini.draw_set_transform_matrix(Transform2D.IDENTITY)
	var spin=Transform2D(turn,Vector2(zoom,zoom),0,mid)*Transform2D(0,-here)
	for n in stars.values():
		if n.position.distance_to(town.pos)<190.: mini.draw_circle(spin*Vector2(n.position.x,n.position.z),3.5,GOLD)
	for t in town.life.trains:
		if t.path.size(): mini.draw_circle(spin*Vector2(t.cars[0].position.x,t.cars[0].position.z),4.,Color(.95,.55,.35))
	for o in town.net.others.values():
		if o.s.size()!=14: continue
		var p=spin*Vector2(o.pos.x,o.pos.z)
		p=p.clamp(Vector2(8,8),s-Vector2(8,8))
		mini.draw_circle(p,6.,Color(.05,.08,.09))
		mini.draw_circle(p,4.5,Color(town.net.COLOURS[o.id%8]))
	if goal!=Vector3.INF:
		var q=spin*Vector2(goal.x,goal.z)
		q=q.clamp(Vector2(9,9),s-Vector2(9,9))
		mini.draw_circle(q,7.,Color(.05,.08,.09))
		mini.draw_circle(q,5.,LIME)
	mini.draw_colored_polygon(PackedVector2Array([mid+Vector2(0,-9),mid+Vector2(7,8),mid+Vector2(0,4),mid+Vector2(-7,8)]),Color.WHITE)
	var north=mid+Vector2(0,-1).rotated(turn)*82.
	north=north.clamp(Vector2(10,14),s-Vector2(10,6))
	mini.draw_string(ThemeDB.fallback_font,north+Vector2(-5,5),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(1,1,1,.75))
	mini.draw_rect(Rect2(Vector2.ZERO,s),Color(1,1,1,.16),false,2.)
func text(x,y,t,size=16,c="ffffff",right=false,bold=false):
	var w=ThemeDB.fallback_font.get_string_size(str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if right: x-=w
	town.label(x+1,y+1,t,size,"00000090",bold)
	town.label(x,y,t,size,c,bold)
	return w
func draw_hud():
	var ui=town.ui
	# Place, time and weather.
	text(22,38,street,21,"ffffff",false,true)
	var hour=int(town.hour)
	var when="%d:%02d %s"%[12 if hour%12==0 else hour%12,int(fmod(town.hour,1.)*60.),"am" if hour<12 else "pm"]
	text(22,60,(area+"   •   " if area!="" else "")+when+"   •   "+(town.life.summary if town.life.live and town.life.summary!="" else town.life.weather),14,"e2e8e4")
	text(1258,38,"$%s"%thousands(cash),22,"d2ff37",true,true)
	text(1258,60,"%s   •   ★ %d"%[rank(),found.size()],14,"e2e8e4",true)
	if town.ride>=0: dial()
	if pop_time>0.:
		var w=ThemeDB.fallback_font.get_string_size(pop,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
		text(640-w*.5,150-(3.6-pop_time)*7.,pop,24,"d2ff37",false,true)
	if countdown>0.:
		var n="GO" if countdown<.5 else str(ceili(countdown-.2))
		var w=ThemeDB.fallback_font.get_string_size(n,HORIZONTAL_ALIGNMENT_LEFT,-1,110).x
		text(640-w*.5,330,n,110,"d2ff37",false,true)
	if job!="":
		var title={"taxi":"TAXI","delivery":"DELIVERY","race":"STREET RACE","sky":"SKY RACE"}[job]
		var line1=""
		match job:
			"taxi": line1="Meet your passenger" if stage==0 else "Drop off   •   tip ends in %s"%mmss(maxf(0.,limit-clock))
			"delivery": line1="Collect the parcel" if stage==0 else "Parcel %d of 3   •   %s left"%[stage,mmss(maxf(0.,limit-clock))]
			_: line1="Planning the course" if gates.is_empty() else "%d / %d   •   %s"%[gate,gates.size(),mmss(clock)]
		var far=goal.distance_to(town.pos)
		var size=maxf(190.,ThemeDB.fallback_font.get_string_size(line1,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+34)
		town.box(1258-size,78,size,68,"0d1417d8",9)
		town.box(1258-size,78,4,68,"d2ff37",2)
		town.label(1274-size,101,title+"   %d m"%int(far),14,"d2ff37",true)
		town.label(1274-size,128,line1,16,"f4f6f2")
	if chute>0:
		text(1258,650,"%d m"%int(town.pos.y-town.land_y(town.pos)),34,"ffffff",true,true)
		text(1258,676,"above ground",14,"e2e8e4",true)
func thousands(n):
	var s=str(int(n))
	var out=""
	while s.length()>3:
		out=","+s.right(3)+out
		s=s.left(-3)
	return s+out
func dial():
	var ui=town.ui
	var mid=Vector2(1180,612)
	var kind=town.types[town.ride]
	var mph=absf(town.speed)*2.237
	var top=[200.,320.,240.][kind]
	ui.draw_circle(mid,70,Color(.05,.075,.085,.80))
	ui.draw_arc(mid,60,PI*.75,PI*2.25,48,Color(1,1,1,.16),7,true)
	var end=PI*.75+PI*1.5*clampf(mph/top,0,1)
	if mph>1.: ui.draw_arc(mid,60,PI*.75,end,48,LIME if mph<top*.7 else Color("ff7a3c"),7,true)
	for i in 11:
		var a=PI*.75+PI*1.5*i/10.
		ui.draw_line(mid+Vector2.from_angle(a)*50,mid+Vector2.from_angle(a)*(44 if i%5 else 39),Color(1,1,1,.55),2 if i%5 else 3)
	var n=str(roundi(mph))
	var w=ThemeDB.fallback_font.get_string_size(n,HORIZONTAL_ALIGNMENT_LEFT,-1,36).x
	town.label(mid.x-w*.5,mid.y+12,n,36,"ffffff",true)
	town.label(mid.x-13,mid.y+32,"mph",13,"c8d0cd")
	if kind>0:
		var h="%s ft"%thousands((town.pos.y-town.land_y(town.pos))*3.281)
		var w2=ThemeDB.fallback_font.get_string_size(h,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
		town.label(mid.x-w2*.5,mid.y+55,h,14,"d2ff37",true)
	elif station>=0: town.label(mid.x-20,mid.y+55,"♫ FM %d"%(station+1),13,"d2ff37")
func draw_intro():
	# Title over the first seconds of play.
	if intro<=0.: return
	var a=clampf(minf(intro*.9,(6.-intro)*2.),0,1)
	var ui=town.ui
	ui.draw_rect(Rect2(0,0,1280,720),Color(.03,.045,.05,.42*a))
	var font=ThemeDB.fallback_font
	for row in [["EARTH STREETS",74,330,Color(1,1,1,a)],["2 0 2 8",26,374,Color(LIME,a)],["Developed by Sam Segal",18,424,Color(1,1,1,a*.85)]]:
		var w=font.get_string_size(row[0],HORIZONTAL_ALIGNMENT_LEFT,-1,row[1]).x
		ui.draw_string(font,Vector2(640-w*.5,row[2]),row[0],HORIZONTAL_ALIGNMENT_LEFT,-1,row[1],row[3])
	ui.draw_rect(Rect2(640-46,388,92,2),Color(LIME,a*.7))

func update(dt):
	intro-=dt
	pop_time-=dt
	update_job(dt)
	check_stars()
	radio.volume_db=-80. if town.muted or station<0 else (-13. if town.ride>=0 else -21.)
	look_time-=dt
	if look_time<0.:
		look_time=.35
		show_stars()
		think()
		trim_route()
		draw_arrows()
		if town.pos.distance_to(gathered)>70. or gathered_count!=town.chunks.size(): gather()
		if town.room==null:
			street=near_street(town.pos)
			area=near_area()
	marker.visible=job in ["taxi","delivery","race"] and goal!=Vector3.INF and (job!="race" or gates.size()>0)
	if marker.visible: marker.position=goal+Vector3.UP*29.5
	ring.visible=job=="sky" and gate<gates.size()
	if ring.visible:
		ring.position=gates[gate][0]
		ring.basis=Basis(Vector3.UP,gates[gate][1])*Basis(Vector3.RIGHT,PI*.5)
func near_area():
	var id=town.tile_coord(town.pos)
	if not town.chunks.has(id): return ""
	var best=""
	var gap=2600.
	for key in town.chunks:
		var o=town.relative(key)
		for d in town.chunks[key][0].names:
			if d[2]!="place": continue
			var far=Vector2(o.x+d[0].x-town.pos.x,o.z+d[0].y-town.pos.z).length()
			if far<gap:
				gap=far
				best=d[1]
	return best
