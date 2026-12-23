extends Node3D
# Everything that moves by itself, apart from cars and walkers: trains, birds, boats, balloons,
# airliners and fireflies. Also the weather, with its sounds.
const Kit=preload("res://kit.gd")
const SKIES={"Clear":[.12,0.,0.,0.],"Fair":[.36,0.,0.,0.],"Cloudy":[.82,0.,0.,.25],"Rain":[.96,1.,0.,.5],"Storm":[1.,1.,0.,.7],"Snow":[.93,0.,1.,.6],"Fog":[.70,.15,0.,1.]}
const ORDER=["Auto","Clear","Fair","Cloudy","Rain","Storm","Snow","Fog"]
var town
var rng=RandomNumberGenerator.new()
var trains=[]
var flocks=[]
var boats=[]
var balloons=[]
var liners=[]
var mode="Auto"
var weather="Fair"
var change_at=200.
var cloud=.36
var wet=0.
var snow=0.
# Spring, summer, autumn, winter: twelve minutes each, the same for everyone in the world. -1 follows the clock.
const SEASONS=["Spring","Summer","Autumn","Winter"]
const SEASON_LONG=720.
var season_pick=-1
var season=-1
var season_mix=Vector4(0,1,0,0)
var mist=0.
var rain_now=0.
var snow_now=0.
var flash=0.
var next_bolt=6.
var rain
var flakes
var flies
var voices={}
var beacon
var looked=0.
var boats_at=Vector3.INF
var live=false
var live_at=-1.
var live_request
var summary=""
func setup(owner):
	town=owner
	rng.seed=20271
	beacon=SphereMesh.new()
	beacon.radius=.55
	beacon.height=1.1
	beacon.radial_segments=8
	beacon.rings=4
	var glow=ShaderMaterial.new()
	glow.shader=Shader.new()
	glow.shader.code="shader_type spatial;render_mode unshaded,fog_disabled;global uniform float night;void vertex(){float far=length((MODELVIEW_MATRIX*vec4(0.,0.,0.,1.)).xyz);VERTEX*=1.+far*.0022;}void fragment(){float on=smoothstep(.55,.95,.5+.5*sin(TIME*2.1));ALBEDO=vec3(1.,.05,.03)*(.25+on*(.6+night*2.6));}"
	beacon.material=glow
	for i in 2: trains.append(make_train(i))
	for i in 3: flocks.append(make_flock(i))
	for i in 9: boats.append(make_boat(i))
	for i in 5: balloons.append(make_balloon(i))
	for i in 2: liners.append(make_liner())
	rain=drops(4200,false)
	flakes=drops(3600,true)
	flies=glowflies()
	for row in [["birds","amb_birds",true],["night","amb_night",true],["rain","amb_rain",true],["wind","amb_wind",true],["thunder","sfx_thunder",false]]:
		var p=AudioStreamPlayer.new()
		p.bus="Nature" if row[0] in ["birds","night"] else "Weather"
		add_child(p)
		p.stream=load("res://%s.wav"%row[1])
		if row[2]: loop(p.stream)
		p.volume_db=-80.
		if row[2]: p.play()
		voices[row[0]]=p
func loop(s):
	s.loop_mode=AudioStreamWAV.LOOP_FORWARD
	s.loop_begin=0
	s.loop_end=int(s.get_length()*s.mix_rate)
func stop():
	for v in voices.values():
		v.stop()
		v.stream=null
	for t in trains:
		for s in [t.sound,t.horn]:
			s.stop()
			s.stream=null
func reset():
	# The world's origin moved, so anything placed by position starts again.
	for t in trains: t.path=PackedVector3Array()
	for b in boats: b.on=false
	for f in flocks: f.home=Vector3.INF
	for b in balloons: b.on=false
	for l in liners: l.on=false
	boats_at=Vector3.INF

# ---- Trains ----
func make_train(i):
	var tone=[Color(.05,.20,.36),Color(.42,.07,.09)][i]
	var body=[Kit.new(),Kit.new()]
	for lead in 2:
		var k=body[lead]
		var steel=Color(.68,.70,.72)
		k.soft(Transform3D(Basis(),Vector3(0,2.35,0)),Vector3(2.95,2.75,18.2),.32,steel,.28,.75)
		k.soft(Transform3D(Basis(),Vector3(0,1.35,0)),Vector3(3.0,.42,18.25),.06,tone,.35,.2)
		k.soft(Transform3D(Basis(),Vector3(0,3.55,0)),Vector3(2.98,.16,18.22),.05,tone,.35,.2)
		k.soft(Transform3D(Basis(),Vector3(0,3.86,0)),Vector3(1.7,.32,14.),.1,Color(.3,.31,.32),.6,.4)
		k.box(Transform3D(Basis(),Vector3(0,.82,0)),Vector3(2.5,.5,15.),Color(.05,.05,.055),.8)
		for f in [-1,1]:
			for j in 9: k.box(Transform3D(Basis(),Vector3(f*1.482,2.62,-7.1+j*1.78)),Vector3(.03,.86,1.36),Color(.04,.06,.075),.06,.4,5.)
			for z in [-5.2,5.2]:
				k.box(Transform3D(Basis(),Vector3(f*1.487,2.3,z)),Vector3(.03,2.1,1.05),tone*.8,.3,.4)
				k.box(Transform3D(Basis(),Vector3(f*1.5,2.7,z)),Vector3(.03,.8,.75),Color(.04,.06,.075),.06,.4,5.)
			for z in [-6.4,6.4]:
				for w in [-1.,1.]: k.tube(Vector3(f*.80,.62,z+w),Vector3(f*.68,.62,z+w),.44,.44,Color(.16,.15,.15),.4,.7)
				k.soft(Transform3D(Basis(),Vector3(f*.95,.62,z)),Vector3(.14,.3,2.9),.04,Color(.07,.07,.075),.7,.3)
		if lead==0:
			for z in [-1.]:
				k.box(Transform3D(Basis(),Vector3(0,2.75,9.115*z)),Vector3(2.3,1.05,.03),Color(.03,.045,.055),.05,.4)
				for f in [-1,1]:
					k.ball(Transform3D(Basis(),Vector3(f*.95,1.45,9.13*z)),Vector3(.34,.34,.1),Color(1,.96,.85),.1,0.,4.)
					k.ball(Transform3D(Basis(),Vector3(f*.95,1.45,9.13)),Vector3(.26,.26,.1),Color(.9,.05,.03),.2,0.,0.)
				k.box(Transform3D(Basis(),Vector3(0,3.42,9.13*z)),Vector3(1.4,.24,.04),Color(.95,.6,.1),.2,0.,4.)
				k.soft(Transform3D(Basis(),Vector3(0,.75,9.2*z)),Vector3(2.4,.55,.3),.08,Color(.05,.05,.055),.7,.3)
		if lead==1 and i==0:
			k.tube(Vector3(0,4.,-1.),Vector3(0,4.9,.4),.04,.04,Color(.2,.2,.2),.4,.6)
			k.tube(Vector3(0,4.9,.4),Vector3(0,5.75,-.8),.03,.03,Color(.2,.2,.2),.4,.6)
			k.box(Transform3D(Basis(),Vector3(0,5.78,-.8)),Vector3(1.7,.05,.16),Color(.2,.2,.2),.4,.6)
	var t={"cars":[],"path":PackedVector3Array(),"s":0.,"v":0.,"stops":[],"wait":0.,"sound":AudioStreamPlayer3D.new(),"horn":AudioStreamPlayer3D.new()}
	for j in 5:
		var n=MeshInstance3D.new()
		add_child(n)
		n.mesh=body[0 if j in [0,4] else 1].mesh(town.props.mat)
		n.visible=false
		n.visibility_range_end=1500.
		t.cars.append(n)
	for row in [["sound","sfx_train",190.],["horn","sfx_trainhorn",420.]]:
		var p=t[row[0]]
		t.cars[0].add_child(p)
		p.stream=load("res://%s.wav"%row[1])
		p.max_distance=row[2]
		p.unit_size=16.
	loop(t.sound.stream)
	t.sound.bus="Engines"
	t.horn.bus="Horns"
	return t
var cabin
func make_cabin():
	# Seats, windows and lights, seen only while riding.
	var k=Kit.new()
	var cream=Color(.62,.61,.57)
	var seat=Color(.05,.13,.26)
	k.box(Transform3D(Basis(),Vector3(0,1.17,0)),Vector3(2.8,.06,17.8),Color(.09,.09,.10),.7)
	k.box(Transform3D(Basis(),Vector3(0,1.202,0)),Vector3(.62,.01,17.8),Color(.16,.16,.17),.6)
	k.box(Transform3D(Basis(),Vector3(0,3.46,0)),Vector3(2.8,.05,17.8),cream*1.15,.8)
	for z in [-8.9,8.9]: k.box(Transform3D(Basis(),Vector3(0,2.3,z)),Vector3(2.8,2.4,.05),cream*.8,.7)
	for f in [-1.,1.]:
		k.box(Transform3D(Basis(),Vector3(f*1.40,1.62,0)),Vector3(.06,.90,17.8),cream*.75,.7)
		k.soft(Transform3D(Basis(),Vector3(f*1.36,2.07,0)),Vector3(.12,.05,17.8),.02,Color(.40,.41,.42),.3,.7)
		k.box(Transform3D(Basis(),Vector3(f*1.40,3.24,0)),Vector3(.06,.44,17.8),cream,.7)
		k.box(Transform3D(Basis(),Vector3(f*.62,3.425,0)),Vector3(.16,.03,17.),Color(1.,.97,.90),.3,0.,4.)
		for j in 11: k.soft(Transform3D(Basis(),Vector3(f*1.39,2.56,-8.9+j*1.78)),Vector3(.10,1.0,.22),.03,cream,.6)
		for j in 3: k.tube(Vector3(f*(1.30-j*.10),3.02-j*.012,-8.7),Vector3(f*(1.30-j*.10),3.02-j*.012,8.7),.010,.010,Color(.7,.7,.72),.2,.9)
		for j in 19:
			var z=-8.0+j*.89
			k.soft(Transform3D(Basis(),Vector3(f*.90,1.60,z)),Vector3(.94,.13,.46),.04,seat,.9)
			k.soft(Transform3D(Basis(Vector3.RIGHT,.12),Vector3(f*.90,1.98,z+.27)),Vector3(.94,.74,.09),.04,seat,.9)
			for g in [-.23,.23]: k.soft(Transform3D(Basis(Vector3.RIGHT,.12),Vector3(f*.90+g,2.28,z+.285)),Vector3(.36,.17,.11),.04,seat*1.7,.8)
			k.box(Transform3D(Basis(),Vector3(f*.90,1.38,z+.05)),Vector3(.10,.36,.30),Color(.12,.12,.13),.5,.5)
			k.tube(Vector3(f*.45,2.32,z+.30),Vector3(f*.45,2.42,z+.31),.012,.012,Color(.85,.65,.12),.4)
	for z in [-4.4,4.4]: k.tube(Vector3(.36,1.2,z),Vector3(.36,3.44,z),.018,.018,Color(.75,.75,.77),.2,.9)
	cabin=MeshInstance3D.new()
	cabin.mesh=k.mesh(town.props.mat)
	cabin.visible=false
	add_child(cabin)
	var lamp=OmniLight3D.new()
	cabin.add_child(lamp)
	lamp.position=Vector3(0,3.0,-.5)
	lamp.omni_range=7.
	lamp.light_energy=.7
	lamp.light_color=Color(1.,.94,.84)
func sit(t):
	# Swap the outside of the carriage for its inside.
	if cabin==null: make_cabin()
	t.cars[2].visible=false
	cabin.visible=true
	cabin.global_transform=t.cars[2].global_transform
	return cabin.global_transform*Vector3(.70,2.44,.86)
func world_track(id,row):
	var out=PackedVector3Array()
	var o=town.relative(id)
	for p in row[0]: out.append(p+o)
	return out
func line_near(p):
	# Joins pieces of railway into one long line that passes near the player.
	var all=[]
	for id in town.chunks:
		for row in town.chunks[id][0].tracks:
			if row[1] in ["yard","spur","crossover"] or row[0].size()<5: continue
			all.append(world_track(id,row))
	var best=null
	var gap=1100.
	for i in all.size():
		for k in range(0,all[i].size(),6):
			var d=all[i][k].distance_to(p)*(rng.randf_range(.8,1.2))
			if d<gap and not trains.any(func(t): return t.path.size() and t.path.has(all[i][k])):
				gap=d
				best=i
	if best==null: return null
	var path=all[best]
	all.remove_at(best)
	for side in 2:
		for step in 40:
			var end=path[-1]
			var dir=(path[-1]-path[-3]).normalized()
			var pick=null
			var room=16.
			for i in all.size():
				for flip in 2:
					var a=all[i][0] if flip==0 else all[i][-1]
					var b=all[i][2] if flip==0 else all[i][-3]
					var d=a.distance_to(end)
					if d<room and dir.dot((b-a).normalized())>.88:
						room=d
						pick=[i,flip]
			if pick==null: break
			var more=all[pick[0]]
			all.remove_at(pick[0])
			if pick[1]==1: more.reverse()
			path.append_array(more.slice(1))
			if path.size()>900: break
		path.reverse()
	return path if path.size()>30 else null
func start_train(t):
	var path=line_near(town.pos)
	if path==null: return
	if rng.randf()<.5: path.reverse()
	t.path=path
	t.far=PackedFloat32Array([0.])
	for i in range(1,path.size()): t.far.append(t.far[-1]+path[i].distance_to(path[i-1]))
	# Appear out of sight where possible: at the start of the line, at least 350 m away.
	t.s=96.
	var nearest=0
	for i in path.size():
		if path[i].distance_to(town.pos)<path[nearest].distance_to(town.pos): nearest=i
	t.s=clampf(t.far[nearest]-rng.randf_range(420.,620.),96.,t.far[-1])
	t.v=17.
	t.wait=0.
	t.stops=[]
	for id in town.chunks:
		for poi in town.chunks[id][0].pois:
			if poi[1]!="railway" or not poi[2] in ["station","halt","tram_stop"]: continue
			var q=town.relative(id)+Vector3(poi[0].x,0,poi[0].y)
			var near=-1
			for i in path.size():
				if Vector2(path[i].x-q.x,path[i].z-q.z).length()<85. and (near<0 or Vector2(path[i].x-q.x,path[i].z-q.z).length()<Vector2(path[near].x-q.x,path[near].z-q.z).length()): near=i
			if near>0:
				var at=t.far[near]+38.
				if at<t.far[-1]-5. and not t.stops.any(func(x): return absf(x-at)<150.): t.stops.append(at)
	t.stops.sort()
	for n in t.cars: n.visible=true
	t.sound.play()
func along(t,s):
	s=clampf(s,0.,t.far[-1]-.01)
	var i=clampi(t.far.bsearch(s),1,t.path.size()-1)
	var f=inverse_lerp(t.far[i-1],t.far[i],s) if t.far[i]>t.far[i-1] else 0.
	return t.path[i-1].lerp(t.path[i],f)
func run_train(t,dt):
	if t.path.is_empty(): return
	var goal=23.
	if t.wait>0.:
		t.wait-=dt
		goal=0.
		if t.wait<=0. and t.stops.size():
			t.stops.pop_front()
			t.horn.play()
	elif t.stops.size():
		var gap=t.stops[0]-t.s
		if gap<-8.: t.stops.pop_front()
		else:
			goal=minf(goal,sqrt(maxf(0.,gap)*1.7)+.15)
			if gap<.6:
				t.v=0.
				t.wait=14.
	t.v=move_toward(t.v,goal,dt*(1.1 if goal>t.v else 2.4))
	t.s+=t.v*dt
	if t.s>t.far[-1]-2. or along(t,t.s-40.).distance_to(town.pos)>1900.:
		if town.aboard==t: town.leave_train()
		t.path=PackedVector3Array()
		t.sound.stop()
		for n in t.cars: n.visible=false
		return
	for j in t.cars.size():
		var mid=t.s-j*18.9
		var a=along(t,mid+6.4)
		var b=along(t,mid-6.4)
		if a.distance_to(b)<.5: continue
		var n=t.cars[j]
		var dir=(a-b).normalized()
		var right=dir.cross(Vector3.UP).normalized()
		n.transform=Transform3D(Basis(right,right.cross(dir),-dir),(a+b)*.5+Vector3.UP*.24)
		if j==4: n.basis=Basis(-right,right.cross(dir),dir)
		n.visible=mid>8.
	t.sound.volume_db=-80. if town.muted else lerpf(-32.,-9.,clampf(t.v/20.,0,1))
	t.horn.volume_db=-80. if town.muted else 0.
	t.sound.pitch_scale=clampf(t.v/19.,.4,1.25)
func train_near(p,reach=4.2):
	# A stopped train close enough to step into.
	for t in trains:
		if t.path.is_empty() or t.v>.6: continue
		for n in t.cars:
			var q=n.global_transform.affine_inverse()*p
			if absf(q.x)<1.5+reach and absf(q.z)<9.3 and absf(q.y)<3.: return t
	return null
func hits_train(p):
	for t in trains:
		if t.path.is_empty() or town.aboard==t: continue
		for n in t.cars:
			if n.position.distance_squared_to(p)>130. or not n.visible: continue
			var q=n.global_transform.affine_inverse()*p
			if absf(q.x)<1.75 and absf(q.z)<9.4 and q.y<4. and q.y>-1.5: return true
	return false

# ---- Birds ----
func make_flock(i):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in [-1.,1.]:
		for row in [[Vector3(0,0,-.16),Vector3(0,0,.12),Vector3(f*.36,0,-.05)],[Vector3(f*.36,0,-.05),Vector3(0,0,.12),Vector3(f*.40,0,.10)],[Vector3(f*.36,0,-.05),Vector3(f*.40,0,.10),Vector3(f*.78,0,.12)]]:
			for p in row: st.add_vertex(p)
	for row in [[Vector3(-.05,.0,.1),Vector3(.05,.0,.1),Vector3(0,.02,-.34)],[Vector3(-.09,0,.34),Vector3(.09,0,.34),Vector3(0,.02,.05)],[Vector3(0,-.05,.1),Vector3(0,.05,.1),Vector3(0,.01,-.34)]]:
		for p in row: st.add_vertex(p)
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="shader_type spatial;render_mode cull_disabled,unshaded;uniform vec3 tone:source_color=vec3(.08);global uniform float night;void vertex(){float id=INSTANCE_CUSTOM.x;float beat=sin(TIME*(9.+id*3.)+id*40.);float glide=smoothstep(-.2,.5,sin(TIME*.7+id*17.));VERTEX.y+=abs(VERTEX.x)*mix(.12,beat*.75,glide);}void fragment(){ALBEDO=tone*mix(1.,.08,night);}"
	m.set_shader_parameter("tone",[Color(.10,.10,.12),Color(.75,.76,.78),Color(.16,.12,.10)][i])
	st.set_material(m)
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=st.commit()
	mm.instance_count=[22,12,9][i]
	for j in mm.instance_count: mm.set_instance_custom_data(j,Color(rng.randf(),0,0))
	mm.custom_aabb=AABB(Vector3.ONE*-90,Vector3.ONE*180)
	var n=MultiMeshInstance3D.new()
	n.multimesh=mm
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	var seeds=[]
	for j in mm.instance_count: seeds.append(Vector4(rng.randf()*TAU,rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(.85,1.15)))
	return {"n":n,"mm":mm,"home":Vector3.INF,"seeds":seeds,"r":[34.,52.,22.][i],"h":[26.,48.,17.][i],"i":i}
func fly_flock(f,t):
	if f.home==Vector3.INF or Vector2(f.home.x-town.pos.x,f.home.z-town.pos.z).length()>330.:
		var a=rng.randf()*TAU
		f.home=town.pos+Vector3(cos(a),0,sin(a))*rng.randf_range(60.,210.)
		f.home.y=town.land_y(f.home)+f.h
	var centre=f.home+Vector3(sin(t*.043+f.i)*70.,sin(t*.11)*6.,cos(t*.037+f.i*2)*70.)
	f.n.position=centre
	var w=.30-.05*f.i
	for j in f.seeds.size():
		var s=f.seeds[j]
		# Loose bunch following a lazy circle.
		var a=t*w+s.x*.17
		var r=f.r*s.w+s.y*4.
		var p=Vector3(cos(a)*r+s.z*4.,s.y*4.+sin(t*.8+s.x)*1.3,sin(a)*r+sin(t*.5+s.x)*3.)
		var dir=Vector3(-sin(a),.05*cos(t*.8+s.x),cos(a)).normalized()
		var b=Basis.looking_at(dir,Vector3.UP).rotated(dir,.42)
		f.mm.set_instance_transform(j,Transform3D(b.scaled(Vector3.ONE*[.62,.95,.75][f.i]),p))

# ---- Water, balloons, airliners ----
func make_boat(i):
	var k=Kit.new()
	var white=Color(.86,.87,.86)
	var tone=[Color(.06,.16,.30),Color(.55,.08,.06),Color(.05,.28,.25)][i%3]
	# Hull from cross-sections, pointed at the bow.
	var last=null
	var long=4.6 if i%2 else 3.6
	for j in 11:
		var u=j/10.
		var w=1.45*pow(sin(clampf(u*.5+.02,0.,.5)*PI),.55)*(1. if u<.75 else 1.-(u-.75)*.35)
		var z=-long+u*long*2
		var row=[Vector3(-w,1.0+(1.-u)*.35,z),Vector3(-w*.72,-.25,z),Vector3(w*.72,-.25,z),Vector3(w,1.0+(1.-u)*.35,z)]
		if last!=null:
			for q in 3: k.quad(last[q],row[q],row[q+1],last[q+1],Vector3([-1,0,1][q],[.3,-1,.3][q],0).normalized(),tone if q!=1 else white,.3)
			k.quad(last[0]-Vector3.UP*.14,row[0]-Vector3.UP*.14,row[3]-Vector3.UP*.14,last[3]-Vector3.UP*.14,Vector3.UP,Color(.50,.36,.22),.7)
		last=row
	k.quad(last[0],last[1],last[2],last[3],Vector3.BACK,tone,.3)
	if i%2:
		k.soft(Transform3D(Basis(),Vector3(0,1.55,.3)),Vector3(1.9,1.2,2.8),.12,white,.35)
		k.box(Transform3D(Basis(),Vector3(0,1.75,.3)),Vector3(1.94,.42,2.5),Color(.04,.07,.09),.06,.4,5.)
		k.soft(Transform3D(Basis(),Vector3(0,2.2,.4)),Vector3(2.1,.1,2.4),.03,white,.35)
	else:
		k.tube(Vector3(0,.8,-.4),Vector3(0,9.2,-.4),.06,.035,Color(.7,.7,.7),.3,.7)
		k.tube(Vector3(0,1.75,-.4),Vector3(0,1.8,3.1),.04,.03,Color(.7,.7,.7),.3,.7)
		for j in 8:
			# Full mainsail and jib.
			var a=j/8.
			var b=(j+1)/8.
			k.quad(Vector3(sin(a*PI)*.35,lerpf(1.9,8.9,a),-.35),Vector3(sin(b*PI)*.35,lerpf(1.9,8.9,b),-.35),Vector3(sin(b*PI)*.6,lerpf(1.9,8.9,b),-.35+3.3*(1.-b)),Vector3(sin(a*PI)*.6,lerpf(1.9,8.9,a),-.35+3.3*(1.-a)),Vector3.RIGHT,Color(.92,.91,.86),.8)
			k.quad(Vector3(.05,lerpf(1.4,7.6,a),lerpf(-3.4,-.5,a)),Vector3(.05,lerpf(1.4,7.6,b),lerpf(-3.4,-.5,b)),Vector3(.25*sin(b*PI),lerpf(1.4,7.6,b),lerpf(-.7,-.5,b)),Vector3(.25*sin(a*PI),lerpf(1.4,7.6,a),lerpf(-.7,-.5,a)),Vector3.RIGHT,Color(.92,.91,.86),.8)
	var n=MeshInstance3D.new()
	add_child(n)
	n.mesh=k.mesh(town.props.mat)
	n.visible=false
	n.visibility_range_end=1300.
	return {"n":n,"on":false,"home":Vector3.ZERO,"a":rng.randf()*TAU,"r":rng.randf_range(9.,20.),"v":rng.randf_range(1.2,3.)}
func place_boats():
	boats_at=town.pos
	var spots=[]
	for id in town.chunks:
		var o=town.relative(id)
		for p in town.chunks[id][0].sea:
			var q=o+Vector3(p.x,0,p.y)
			var d=q.distance_to(town.pos)
			if d>70. and d<900.: spots.append(q)
	for b in boats:
		if b.on and b.home.distance_to(town.pos)<950.: continue
		b.on=spots.size()>0
		b.n.visible=b.on
		if b.on:
			b.home=spots.pop_at(rng.randi()%spots.size())
			b.home.y=maxf(town.land_y(b.home),town.water_y(b.home))
func make_balloon(i):
	var draw=preload("res://balloon.gd").new()
	var n=MeshInstance3D.new()
	add_child(n)
	n.mesh=draw.make(i)
	n.visible=false
	var fire=MeshInstance3D.new()
	fire.mesh=draw.fire()
	fire.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(fire)
	# The pilot, and a guest or two looking out.
	for j in 2+i%2:
		var who=Node3D.new()
		n.add_child(who)
		town.People.dress(who,i*7+j*3+1)
		town.People.gait(who,0.,0.)
		who.position=[Vector3(.05,.12,.12),Vector3(-.42,.12,.38),Vector3(.44,.12,-.38)][j]
		who.rotation.y=[0.,2.2,-.9][j]
	return {"n":n,"fire":fire,"on":false,"p":Vector3.ZERO,"i":i,"drift":Vector3.ZERO,"cool":0.}
func make_liner():
	var k=Kit.new()
	var white=Color(.86,.87,.88)
	k.tube(Vector3(0,0,-17),Vector3(0,0,15),2.,1.9,white,.35,.3)
	k.ball(Transform3D(Basis(),Vector3(0,0,-17)),Vector3(4,4,9),white,.35,.3)
	k.tube(Vector3(0,0,15),Vector3(0,.9,23),1.9,.4,white,.35,.3)
	for f in [-1,1]:
		k.quad(Vector3(f*1.5,-.6,-5),Vector3(f*1.5,-.6,3),Vector3(f*18,1.1,9.4),Vector3(f*18,1.1,7.2),Vector3.UP,white*.9,.4,.3)
		k.quad(Vector3(f*.5,.9,17),Vector3(f*.5,.9,21.5),Vector3(f*6.6,1.5,23),Vector3(f*6.6,1.5,21.4),Vector3.UP,white*.9,.4,.3)
		k.tube(Vector3(f*6,-1.5,-3.2),Vector3(f*6,-1.5,1.6),1.1,.8,Color(.12,.20,.34),.35,.4)
	k.quad(Vector3(0,1.2,15),Vector3(0,1.2,21.5),Vector3(0,8.2,24),Vector3(0,8.2,21.2),Vector3.RIGHT,Color(.12,.20,.34),.4)
	var n=MeshInstance3D.new()
	add_child(n)
	n.mesh=k.mesh(town.props.mat)
	n.visible=false
	n.scale=Vector3.ONE*1.6
	var trail=MeshInstance3D.new()
	trail.mesh=BoxMesh.new()
	trail.mesh.size=Vector3(1,1,1)
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="shader_type spatial;render_mode unshaded,cull_disabled,fog_disabled,depth_draw_never;global uniform float night;varying float t;void vertex(){t=VERTEX.z+.5;VERTEX.xy*=.25+t*2.2;}void fragment(){ALBEDO=vec3(1.)*mix(1.,.12,night);ALPHA=.30*pow(clamp(1.-t,0.,1.),1.4)*smoothstep(0.,.02,t);}"
	trail.mesh.material=m
	trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail)
	trail.visible=false
	return {"n":n,"trail":trail,"on":false,"p":Vector3.ZERO,"d":Vector3.FORWARD,"wait":rng.randf_range(2.,30.)}
func skies(dt,t):
	var high=town.pos.y
	for l in liners:
		if not l.on:
			l.wait-=dt
			if l.wait>0.: continue
			l.on=true
			var a=rng.randf()*TAU
			l.d=Vector3(cos(a),0,sin(a))
			l.p=town.pos-l.d*5200.+l.d.cross(Vector3.UP)*rng.randf_range(-1900.,1900.)
			l.p.y=town.land_y(town.pos)+rng.randf_range(1500.,2300.)
		l.p+=l.d*dt*165.
		l.n.position=l.p
		l.n.basis=Basis.looking_at(l.d).scaled(Vector3.ONE*1.6)
		l.trail.position=l.p-l.d*840.
		l.trail.basis=Basis.looking_at(l.d)*Basis.from_scale(Vector3(7.,7.,1600.))
		l.n.visible=true
		l.trail.visible=cloud<.8 and high<4000.
		if Vector2(l.p.x-town.pos.x,l.p.z-town.pos.z).length()>5900.:
			l.on=false
			l.wait=rng.randf_range(12.,50.)
			l.n.visible=false
			l.trail.visible=false
	var fine=rain_now<.1 and snow_now<.1 and cloud<.9 and town.hour>5.6 and town.hour<20.4
	for b in balloons:
		if b.on and (not fine or Vector2(b.p.x-town.pos.x,b.p.z-town.pos.z).length()>1500.):
			b.on=false
			b.n.visible=false
		if not b.on and fine:
			var a=b.i*TAU/5.+rng.randf()
			var r=rng.randf_range(420.,1100.)
			b.p=town.pos+Vector3(cos(a)*r,0,sin(a)*r)
			b.p.y=town.land_y(b.p)+rng.randf_range(130.,260.)
			b.on=true
			b.n.visible=true
		if b.on:
			b.p+=(Vector3(1.7,0,.8)+b.drift)*dt
			b.drift=b.drift.move_toward(Vector3.ZERO,dt*3.)
			b.cool=maxf(0.,b.cool-dt)
			b.n.position=b.p+Vector3.UP*sin(t*.16+b.i*2.)*7.
			b.n.rotation.y=t*.03+b.i
			var burn=smoothstep(0.,.25,sin(t*.55+b.i*1.7)-.45)
			b.fire.visible=burn>.02
			b.fire.set_instance_shader_parameter("burn",burn)
			b.n.set_instance_shader_parameter("burn",burn)
			bump_balloon(b)
func bump_balloon(b):
	if b.cool>0.: return
	var kind=town.types[town.ride] if town.ride>=0 else -1
	if kind<=0 and not town.flying.on: return
	var relative=town.pos+Vector3.UP-b.n.position
	var pad=3. if kind>0 else .45
	var offset=relative-Vector3.UP*13.5
	if offset.length()>8.4+pad:
		if relative.length()>2.+pad: return
		offset=relative
	var vel=town.air_velocity if kind==1 else (town.rotor_velocity if kind==2 else town.flying.v)
	var normal=offset.normalized() if offset.length()>.001 else Vector3.UP
	var speed=maxf(0.,-vel.dot(normal))
	b.drift=-normal*clampf(speed*.5,6.,24.)
	b.cool=1.2
	var bounce=vel+normal*(speed*1.35+3.)
	if kind==1:
		town.air_velocity=bounce
		if speed>32.: town.crash_wait=2
	elif kind==2: town.rotor_velocity=bounce
	else: town.flying.v=bounce
	town.action1.play("crash",null,-8.)
	town.action1.shake=.45
	town.note("Balloon collision")

# ---- Weather ----
func drops(count,white):
	var p=GPUParticles3D.new()
	add_child(p)
	p.amount=count
	p.lifetime=5. if white else .85
	p.local_coords=false
	p.visibility_aabb=AABB(Vector3(-40,-40,-40),Vector3(80,80,80))
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m=ParticleProcessMaterial.new()
	m.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents=Vector3(22,1.5,22)
	m.direction=Vector3(.08,-1,.04)
	m.spread=2. if not white else 14.
	m.initial_velocity_min=2.2 if white else 23.
	m.initial_velocity_max=3.4 if white else 28.
	m.gravity=Vector3.ZERO if white else Vector3(0,-6,0)
	if white:
		m.turbulence_enabled=true
		m.turbulence_noise_strength=.6
		m.turbulence_noise_scale=5.
	p.process_material=m
	var q=QuadMesh.new()
	q.size=Vector2(.055,.055) if white else Vector2(.013,.62)
	var s=StandardMaterial3D.new()
	s.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	s.albedo_color=Color(.95,.97,1.,.85) if white else Color(.72,.80,.90,.30)
	s.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED if white else BaseMaterial3D.BILLBOARD_FIXED_Y
	s.distance_fade_mode=BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	s.distance_fade_min_distance=1. if white else 2.5
	s.distance_fade_max_distance=3. if white else 7.
	q.material=s
	p.draw_pass_1=q
	p.emitting=false
	p.set_meta("mat",s)
	return p
func glowflies():
	var p=GPUParticles3D.new()
	add_child(p)
	p.amount=70
	p.lifetime=6.
	p.local_coords=false
	p.visibility_aabb=AABB(Vector3(-40,-10,-40),Vector3(80,20,80))
	var m=ParticleProcessMaterial.new()
	m.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents=Vector3(20,1.2,20)
	m.initial_velocity_min=.1
	m.initial_velocity_max=.5
	m.spread=180.
	m.gravity=Vector3.ZERO
	m.turbulence_enabled=true
	m.turbulence_noise_strength=.5
	p.process_material=m
	var q=QuadMesh.new()
	q.size=Vector2(.07,.07)
	var s=ShaderMaterial.new()
	s.shader=Shader.new()
	s.shader.code="shader_type spatial;render_mode unshaded,blend_add,shadows_disabled;varying float id;void vertex(){id=float(INSTANCE_ID);MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);}void fragment(){float r=length(UV-.5)*2.;float on=smoothstep(.3,.9,sin(TIME*1.9+id*2.4));ALBEDO=vec3(.75,1.,.25)*2.2*on;ALPHA=pow(max(0.,1.-r),2.);}"
	q.material=s
	p.draw_pass_1=q
	p.emitting=false
	return p
func choose(name):
	mode=name
	live=false
	if name!="Auto": weather=name
	change_at=rng.randf_range(150.,320.)
func season_now():
	return season_pick if season_pick>=0 else posmod(int(Time.get_unix_time_from_system()/SEASON_LONG),4)
func season_left(): return SEASON_LONG-fmod(Time.get_unix_time_from_system(),SEASON_LONG)
func season_step(dt):
	var want=season_now()
	var goal=Vector4.ZERO
	goal[want]=1.
	if season<0: season_mix=goal
	elif want!=season:
		town.note(SEASONS[want]+[" is here"," is here"," is here   •   Leaves are turning"," is here   •   Snow is on its way"][want])
		if mode=="Auto" and not live:
			if want==3: weather="Snow"
			elif weather=="Snow": weather="Fair"
			change_at=150.
	season=want
	for i in 4: season_mix[i]=move_toward(season_mix[i],goal[i],dt/(3. if season_pick>=0 else 25.))
	RenderingServer.global_shader_parameter_set("seasons",season_mix)
func cycle():
	choose(ORDER[(ORDER.find(mode)+1)%ORDER.size()])
	return mode
func ask_live():
	# Real weather and local time for this place. Off unless the player turns it on.
	if is_instance_valid(live_request): return
	live_at=town.elapsed+900.
	var here=town.coordinates(town.pos)
	live_request=HTTPRequest.new()
	add_child(live_request)
	live_request.timeout=12
	live_request.request_completed.connect(func(result,status,headers,b):
		live_request.queue_free()
		if not live: return
		var d=JSON.parse_string(b.get_string_from_utf8()) if status==200 else null
		if not d is Dictionary or not d.get("current") is Dictionary:
			town.note("Live weather is not available right now")
			live=false
			mode="Auto"
			return
		var code=int(d.current.get("weather_code",1))
		weather="Storm" if code>=95 else ("Snow" if code in [71,73,75,77,85,86] else ("Rain" if code>=51 else ("Fog" if code in [45,48] else (["Clear","Fair","Fair","Cloudy"][clampi(code,0,3)]))))
		var clock=str(d.current.get("time","")).get_slice("T",1).split(":")
		if clock.size()>=2: town.hour=float(clock[0])+float(clock[1])/60.
		summary="%s, %d°C"%[weather,roundi(float(d.current.get("temperature_2m",0)))]
		town.note("Live now   •   "+summary)
	)
	live_request.request("https://api.open-meteo.com/v1/forecast?latitude=%.1f&longitude=%.1f&current=temperature_2m,weather_code&timezone=auto"%here,town.net_headers)
func update_weather(dt):
	season_step(dt)
	if live and town.elapsed>live_at: ask_live()
	if mode=="Auto" and not live:
		change_at-=dt
		if change_at<0.:
			change_at=rng.randf_range(150.,320.)
			weather=[["Fair","Clear","Rain","Cloudy","Fair","Rain"],["Fair","Clear","Fair","Clear","Storm","Cloudy"],["Fair","Cloudy","Fog","Rain","Clear","Fair"],["Snow","Cloudy","Snow","Clear","Fair","Snow"]][season][rng.randi()%6]
	# In winter it snows where it would have rained.
	var falls=weather
	if season==3 and mode=="Auto" and falls in ["Rain","Storm"]: falls="Snow"
	var want=SKIES[falls]
	cloud=move_toward(cloud,want[0],dt*.06)
	# Rain waits for the clouds to arrive.
	rain_now=move_toward(rain_now,want[1] if cloud>.75 or want[1]<rain_now else 0.,dt*.12)
	snow_now=move_toward(snow_now,want[2] if cloud>.75 or want[2]<snow_now else 0.,dt*.12)
	mist=move_toward(mist,want[3],dt*.08)
	wet=move_toward(wet,minf(1.,rain_now*1.3),dt*(.07 if rain_now>wet else .014))
	snow=move_toward(snow,1. if snow_now>.4 else (.62 if season==3 else 0.),dt*(.035 if snow_now>.4 else .02))
	flash=maxf(0.,flash-dt*(5. if flash>.35 else 1.8))
	if weather=="Storm" and rain_now>.5:
		next_bolt-=dt
		if next_bolt<0.:
			next_bolt=rng.randf_range(5.,17.)
			flash=1.
			var far=rng.randf_range(.3,2.6)
			var boom=voices.thunder
			get_tree().create_timer(far).timeout.connect(func():
				if town.shutting_down or town.muted: return
				boom.volume_db=(-14. if town.room else -4.)-far*2.5
				boom.pitch_scale=rng.randf_range(.8,1.1)
				boom.play())
	RenderingServer.global_shader_parameter_set("rain_wet",wet)
	RenderingServer.global_shader_parameter_set("snow_cover",snow)
	var out=town.room==null
	for row in [[rain,rain_now,.30],[flakes,snow_now,.85]]:
		var p=row[0]
		p.visible=out and row[1]>.02
		p.emitting=row[1]>.05
		p.position=town.cam.global_position+Vector3(0,11.,0)-town.cam.global_basis.z*Vector3(9,0,9)
		p.amount_ratio=clampf(row[1],.05,1.)
func voice(name,goal,dt):
	var p=voices[name]
	var db1=-80. if town.muted or goal<.01 else linear_to_db(goal)
	p.volume_db=move_toward(maxf(p.volume_db,-46.) if db1>-80. else p.volume_db,db1,dt*(34. if db1>-80. else 60.))
func sound(dt):
	var near=clampf(1.-(town.pos.y-town.land_y(town.pos))/160.,0.,1.)
	var out=1. if town.room==null else .22
	var dark=smoothstep(19.,21.,town.hour) if town.hour>12. else 1.-smoothstep(5.,6.5,town.hour)
	var quiet=(1.-rain_now)*(1.-snow_now*.7)*out*near*(.45 if town.ride>=0 else 1.)
	voice("birds",.48*quiet*(1.-dark),dt)
	voice("night",.36*quiet*dark,dt)
	voice("rain",.42*rain_now*out,dt)
	# No wind at all on a calm day.
	voice("wind",clampf(mist*.06+snow_now*.2+(1.-near)*.3*(0. if town.ride>=0 else 1.),0.,.4)*out,dt)
func update(dt):
	var t=town.elapsed
	update_weather(dt)
	sound(dt)
	looked-=dt
	if looked<0.:
		looked=2.5
		if town.room==null:
			for tr in trains:
				if tr.path.is_empty():
					start_train(tr)
					break
		if boats_at.distance_to(town.pos)>180.: place_boats()
	for tr in trains: run_train(tr,dt)
	var low=town.pos.y-town.land_y(town.pos)<700.
	var day=town.hour>5.5 and town.hour<20. and rain_now<.4
	for f in flocks:
		f.n.visible=low and day and town.room==null
		if f.n.visible: fly_flock(f,t)
	for b in boats:
		if not b.on: continue
		b.a+=dt*b.v/b.r
		b.n.position=b.home+Vector3(cos(b.a)*b.r,.12+sin(t*1.1+b.r)*.10,sin(b.a)*b.r)
		b.n.rotation=Vector3(sin(t*.9+b.r)*.03,-b.a+PI,.05+sin(t*.7+b.r)*.05)
	skies(dt,t)
	var dark=town.hour>20. or town.hour<4.5
	flies.emitting=dark and town.room==null and rain_now<.1 and snow<.1 and low and town.ride<0
	flies.visible=flies.emitting
	flies.position=Vector3(town.pos.x,town.land_y(town.pos)+1.2,town.pos.z)
