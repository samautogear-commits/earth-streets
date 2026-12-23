extends Node3D
# People as bodies: hit by vehicles and bullets, falling as ragdolls, bleeding, getting up again, and the fear of everyone nearby.
# A body is 15 points held together by fixed lengths. Points move by themselves (Verlet), in small steps.
const Autos=preload("res://autos.gd")
const LEVELS=["Full","Less","Off"]
# Points of a body
const HL=0
const HR=1
const WAIST=2
const SL=3
const SR=4
const NECK=5
const HEAD=6
const EL=7
const WL=8
const ER=9
const WR=10
const KL=11
const AL=12
const KR=13
const AR=14
const MASS=[11.,11.,10.,8.,8.,5.,5.,2.4,1.3,2.4,1.3,6.,3.2,6.,3.2]
const THICK=[.105,.105,.115,.085,.085,.075,.098,.046,.040,.046,.040,.062,.052,.062,.052]
const LINKS=[[0,1],[0,2],[1,2],[3,4],[3,5],[4,5],[2,3],[2,4],[2,5],[5,6],[3,7],[7,8],[4,9],[9,10],[0,11],[11,12],[1,13],[13,14]]
# Pairs that may not come closer than a share of their standing distance (or metres, when negative)
const APART=[[0,3,.70],[1,4,.70],[0,4,.80],[1,3,.80],[6,3,.80],[6,4,.80],[6,2,.80],[11,13,-.13],[12,14,-.10],[8,2,-.18],[10,2,-.18],[3,8,.36],[4,10,.36],[0,12,.36],[1,14,.36],[7,2,-.17],[9,2,-.17]]
# Which bone a point belongs to, for wounds
const BONE_OF=["LegL","LegR","Hips","Chest","Chest","Neck","Head","ForeL","HandL","ForeR","HandR","ShinL","FootL","ShinR","FootR"]
const NEAR_POINT={"Head":HEAD,"Neck":NECK,"Chest":NECK,"Hips":WAIST,"ArmL":EL,"ForeL":WL,"ArmR":ER,"ForeR":WR,"LegL":KL,"ShinL":AL,"LegR":KR,"ShinR":AR}
const GRAVITY=9.8
const SPLATS=420
const DROPS=300
const PUFFS=48
const POOLS=12
const ROW=33
class Body extends RefCounted:
	var n:Node3D
	var rig:Skeleton3D
	var walker=null
	var slim=false
	var size=1.
	var o=Vector3.ZERO
	var x=PackedVector3Array()
	var p=PackedVector3Array()
	var r=PackedFloat32Array()
	var im=PackedFloat32Array()
	var la=PackedInt32Array()
	var lb=PackedInt32Array()
	var ll=PackedFloat32Array()
	var na=PackedInt32Array()
	var nb=PackedInt32Array()
	var nl=PackedFloat32Array()
	var h=1./240.
	var person=true
	var bone=""
	var grip=Transform3D()
	var form
	var asleep=false
	var still=0.
	var speed=0.
	var age=0.
	var run=0.
	var state="fall"
	var hp=1.
	var fate="rise"
	# Grows while the body lies about without getting anywhere; then the joints give in and it comes to rest.
	var tired=0.
	var wait=0.
	var things=[]
	var parked=[]
	var look_t=0.
	var look_at=Vector3.INF
	var q=[]
	var foot=[-.4,-.4]
	var flop=[.25,.25]
	var keys=[]
	var key=0
	var key_t=0.
	var smear=[Vector3.INF,Vector3.INF]
	var slid=[0.,0.]
	var worst=2
	var sound_t=0.
	var squish_t=0.
	var squished=0
	var bang=0.
	var bang_way=Vector3.ZERO
	var bang_mine=false
	var moan_t=4.
	var hard=0.
	var hard_at=0
	var gone=[]
	var soaked=0.
	var drink=0.
	var trail=0.
	var pool=-1
	var weak=[]
	var phase=0.
var town
var People
var clock=0.
var blood=0
var told=false
var bodies=[]
var parts=[]
var rng=RandomNumberGenerator.new()
var splat_mm
var drop_mm
var puff_mm
var pool_mm
var splat_i=0
var splat_c=PackedColorArray()
var drop_i=0
var puff_i=0
var pool_i=0
var pools=[]
var tyres=[[Vector3.INF,0.],[Vector3.INF,0.]]
var stains=[]
var stain_i=0
var voices=[]
var clips={}
var last_clip={}
var car_was=Transform3D()
var car_ride=-1
var jolt=0.
var jolt_v=0.
var warn_t=0.
var spent=0.
var forms={}
var last_dead=false
func setup(owner):
	town=owner
	People=town.People
	rng.seed=90125
	splat_mm=pile(SPLATS,plane(),"res://gore_splat.gdshader",-4)
	splat_mm.multimesh.mesh.material.set_shader_parameter("shapes",preload("res://gore_splats.png"))
	var film=ShaderMaterial.new()
	film.shader=preload("res://gore_tint.gdshader")
	film.set_shader_parameter("shapes",preload("res://gore_splats.png"))
	film.render_priority=-5
	splat_mm.multimesh.mesh.material.next_pass=film
	splat_c.resize(SPLATS)
	pool_mm=pile(POOLS,plane(),"res://gore_pool.gdshader",-3)
	var ball=SphereMesh.new()
	ball.radius=1.
	ball.height=2.
	ball.radial_segments=6
	ball.rings=3
	drop_mm=pile(DROPS,ball,"res://gore_drop.gdshader",0)
	var card=QuadMesh.new()
	card.size=Vector2(2,2)
	puff_mm=pile(PUFFS,card,"res://gore_mist.gdshader",2)
	for i in 6:
		# Blood on the paintwork of the player's car.
		var d=Decal.new()
		add_child(d)
		d.texture_albedo=load("res://gore_stain%d.png"%(i%3))
		d.texture_orm=preload("res://gore_gloss.png")
		d.visible=false
		d.upper_fade=.3
		d.lower_fade=.3
		d.normal_fade=.2
		stains.append([d,0.,null])
	for i in 14:
		var a=AudioStreamPlayer3D.new()
		add_child(a)
		a.bus="Effects"
		a.unit_size=7.
		a.max_distance=140.
		a.attenuation_filter_cutoff_hz=9000.
		voices.append([a,false])
	for name1 in ["hit","crunch","splat","fall","scream_m","scream_f","pain_m","pain_f","bullet","squish","drip","tear"]:
		var list=[]
		for i in 8:
			var path="res://sfx_ped_%s%d.wav"%[name1,i]
			if ResourceLoader.exists(path): list.append(load(path))
		clips[name1]=list
func plane():
	var m=PlaneMesh.new()
	m.size=Vector2.ONE
	return m
func nowhere(): return Transform3D(Basis.from_scale(Vector3.ONE*.00001),Vector3(0,-900,0))
func pile(count,mesh,shader,order):
	var n=MultiMeshInstance3D.new()
	add_child(n)
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	m.mesh=mesh
	mesh.material=ShaderMaterial.new()
	mesh.material.shader=load(shader)
	mesh.material.render_priority=order
	m.instance_count=count
	n.multimesh=m
	empty(n)
	n.custom_aabb=AABB(Vector3.ONE*-90000,Vector3.ONE*180000)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	n.visible=false
	return n
func empty(n):
	for i in n.multimesh.instance_count: n.multimesh.set_instance_transform(i,nowhere())
	n.visible=false
func level_name(): return LEVELS[blood]
func cycle():
	set_blood((blood+1)%3)
	return LEVELS[blood]
func set_blood(k):
	blood=k
	if splat_mm==null: return
	if blood>0:
		clear_pools()
		for b in parts.duplicate(): drop_part(b)
	if blood==2: clear_blood()
func clear_pools():
	empty(pool_mm)
	pools.clear()
	for b in bodies: b.pool=-1
func clear_blood():
	clear_pools()
	for n in [splat_mm,drop_mm,puff_mm]: empty(n)
	splat_c.fill(Color(0,0,0,0))
	for s in stains: unstain(s)
	for t in tyres: t[1]=0.
	for b in bodies:
		if is_instance_valid(b.n):
			People.clean(b.n)
			b.gone=[]
			b.soaked=0.
			People.expression(b.n,2 if b.fate=="dead" else 1)
func reset():
	# The map moved or the player travelled: everything here belongs to the old place.
	for b in bodies.duplicate(): free_body(b)
	for b in parts.duplicate(): drop_part(b)
	clear_blood()
	car_ride=-1
	for t in tyres: t[0]=Vector3.INF
	for a in voices: a[0].stop()
func stop():
	for a in voices:
		a[0].stop()
		a[0].stream=null
# ---- Sound ----
func say(what,at,loud=0.,pick_i=-1,pitch=1.,cry=false):
	if town.muted or town.shutting_down: return
	var list=clips.get(what,[])
	if list.is_empty() or town.cam.global_position.distance_squared_to(at)>19600.: return
	var i=pick_i%list.size() if pick_i>=0 else rng.randi()%list.size()
	if pick_i<0 and list.size()>1 and last_clip.get(what,-1)==i: i=(i+1)%list.size()
	last_clip[what]=i
	var pick=voices[rng.randi()%voices.size()]
	for a in voices:
		if not a[0].playing:
			pick=a
			break
	var a=pick[0]
	pick[1]=cry
	a.stop()
	a.stream=list[i]
	a.volume_db=loud
	a.pitch_scale=pitch*rng.randf_range(.95,1.05)
	a.position=at
	a.play()
func voice(n,kind,loud=0.):
	# Everyone keeps one voice and one pitch.
	var i=int(n.get_meta("look",1))
	var f=i%2==0
	var number=int(i/2)
	if kind=="scream": number=([3,2,3,2,3,2,3,0,2,3,2,1] if f else [0,3,0,3,0,3,1,0,3,2])[number%(12 if f else 10)]
	say(kind+("_f" if f else "_m"),n.position+Vector3.UP*1.5,loud,number,.95+.1*fposmod(i*.37,1.),kind=="scream")
func scream(n):
	# Never a whole choir at once.
	var loud=0
	for a in voices: if a[1] and a[0].playing: loud+=1
	if loud<3: voice(n,"scream",-7.)
# ---- Ground and walls ----
func floor_y(at):
	# People stand 4 cm above the drawn ground on their soles; a body lies on the ground itself.
	var f=town.indoors.floor_at(at)
	return (f if f!=null and f>-9000. else town.ground(at))-.04
func slope_at(at):
	var e=.7
	var a=town.land_y(at+Vector3(e,0,0))-town.land_y(at-Vector3(e,0,0))
	var b=town.land_y(at+Vector3(0,0,e))-town.land_y(at-Vector3(0,0,e))
	return Vector3(-a,2.*e,-b).normalized()
func walls_near(at,reach):
	# Walls and posts that a body could touch in the next moment.
	var out=[]
	var q=Vector2(at.x,at.z)
	var lists=[town.nearby_shapes(at)]
	if absf(at.x-town.york.x)<410 and absf(at.z-town.york.z)<410: lists.append(town.york_lots)
	for list in lists:
		for w in list:
			if at.y-2.<w[2] and at.y+3.>w[1] and w[0].grow(reach).has_point(q): out.append(w)
	for b in town.builds:
		var c=b[0].position
		if c.distance_squared_to(at)<reach*reach+4.: out.append([Rect2(c.x-.5,c.z-.5,1,1),c.y,c.y+1.,PackedVector2Array([Vector2(c.x-.5,c.z-.5),Vector2(c.x+.5,c.z-.5),Vector2(c.x+.5,c.z+.5),Vector2(c.x-.5,c.z+.5)])])
	var id=town.tile_coord(at)
	if town.chunks.has(id):
		var c=town.chunks[id][0]
		var off=town.relative(id)
		var v=q-Vector2(off.x,off.z)
		for i in range(floori((v.x-reach)/8.),floori((v.x+reach)/8.)+1):
			for j in range(floori((v.y-reach)/8.),floori((v.y+reach)/8.)+1):
				for w in c.posts.get(Vector2i(i,j),[]): out.append(Vector4(w.x+off.x,w.y+off.z,w.z,w.w))
	return out
func ray_walls(from,to):
	# Where the line from one point to another first meets a building or the ground: [share, normal], or null.
	var d=to-from
	var best=1.
	var normal=null
	var a=Vector2(from.x,from.z)
	var b=Vector2(to.x,to.z)
	var long=maxf(.0001,a.distance_to(b))
	var seen1={}
	var steps=maxi(1,ceili(long/28.))
	var lists=[]
	for i in steps+1:
		var m=from.lerp(to,i/float(steps))
		var cell=Vector2i(floori(m.x/56.),floori(m.z/56.))
		if seen1.has(cell): continue
		seen1[cell]=true
		lists.append(town.nearby_shapes(m))
	if absf(from.x-town.york.x)<500 and absf(from.z-town.york.z)<500: lists.append(town.york_lots)
	for list in lists:
		for w in list:
			var rect:Rect2=w[0]
			if maxf(a.x,b.x)<rect.position.x or minf(a.x,b.x)>rect.end.x or maxf(a.y,b.y)<rect.position.y or minf(a.y,b.y)>rect.end.y: continue
			var poly=w[3]
			for k in poly.size():
				var u=poly[k-1]
				var v=poly[k]
				var hit=Geometry2D.segment_intersects_segment(a,b,u,v)
				if hit==null: continue
				var t=a.distance_to(hit)/long
				var y=from.y+d.y*t
				if t<best and y>w[1]-.3 and y<w[2]:
					best=t
					var e=(v-u).orthogonal().normalized()
					if e.dot(b-a)>0.: e=-e
					normal=Vector3(e.x,0,e.y)
	var in1=town.indoors.ray(from,to)
	if in1!=null and in1[0]<best:
		best=in1[0]
		normal=in1[1]
	for i in range(1,9):
		var t=i/8.
		if t>best: break
		var m=from+d*t
		if m.y<town.land_y(m)-.06:
			best=t
			normal=slope_at(m)
			break
	return null if normal==null else [best,normal]
# ---- Shapes of vehicles ----
static func along(keys,z):
	var i=0
	while i<keys.size()-2 and z>keys[i+1][0]: i+=1
	return lerpf(keys[i][1],keys[i+1][1],clampf((z-keys[i][0])/(keys[i+1][0]-keys[i][0]),0.,1.))
var profiles={}
func profile(skins,tank=false):
	# [front, back, half width, heights from nose to tail] of a shape, worked out once.
	var key=skins[0]
	if profiles.has(key): return profiles[key]
	var pts=PackedVector3Array()
	for m in skins:
		for k in m.get_surface_count(): pts.append_array(m.surface_get_arrays(k)[Mesh.ARRAY_VERTEX])
	var lo=INF
	var hi=-INF
	for p in pts:
		# A gun barrel or a tail boom above head height does not count as the front or back.
		if p.y>1.6 or (tank and p.y>1.35): continue
		lo=minf(lo,p.z)
		hi=maxf(hi,p.z)
	var wide=[]
	var top=[]
	for k in ROW: top.append(0.)
	for p in pts:
		if p.z<lo or p.z>hi: continue
		var j=int((p.z-lo)/maxf(.01,hi-lo)*(ROW-1)+.5)
		top[j]=maxf(top[j],p.y)
		if p.y<1.5: wide.append(absf(p.x))
	for k in range(1,ROW): if top[k]<=0.: top[k]=top[k-1]
	for k in range(ROW-2,-1,-1): if top[k]<=.0: top[k]=top[k+1]
	wide.sort()
	profiles[key]=[lo,hi,wide[int(wide.size()*.97)] if wide.size() else .5,top]
	return profiles[key]
func hull(n):
	# The outline of a vehicle from the side, as a row of heights from nose to tail, and its half width.
	if n.has_meta("hull"): return n.get_meta("hull")
	var kind=n.get_meta("model",n.get_meta("kind",""))
	var i=n.get_meta("catalog",-1)
	var fam=town.fleet[i][1] if i is int and i>=0 else ""
	var s=n.scale
	var h={"z0":-2.4,"z1":2.4,"low":.2,"wide":.9,"track":.78,"axle":[-1.45,1.4],"r":.34,"heavy":1.,"bike":false,"rotor":false}
	var top=[]
	var last=ROW-1.
	var spec=Autos.spec("family" if kind=="interceptor" or kind=="" else kind)
	if n.has_meta("real") and not n.has_meta("plane") and not n.has_meta("shell"):
		# Measured on the finished model.
		var o=n.get_meta("real")
		var L=o.L
		var fam1=fam if fam!="" else ("bike" if o.bike else "")
		var two=fam1 in ["bike","scooter","touring","quad"]
		h.merge({"z0":-L*.5,"z1":L*.5,"wide":o.size.x*.47,"low":.12 if two else .2,"bike":two},true)
		if two: h.wide=minf(h.wide,.62 if fam1=="quad" else .38)
		h.heavy=.3 if two else (4. if fam1=="tank" else (3. if L>6.4 else (1.5 if L>5.35 else 1.)))
		h.track=0.
		h.axle=[]
		var hubs=Array(o.model.hubs)
		hubs.sort_custom(func(a,b): return a.z<b.z)
		for p in hubs:
			if not h.axle.any(func(a): return absf(a-p.z*L)<.25): h.axle.append(p.z*L)
			h.track=maxf(h.track,absf(p.x)*L)
		if hubs.size(): h.r=o.model.radii[0]*L
		else: h.merge({"track":o.size.x*.38,"axle":[-L*.3,-L*.15,0.,L*.15,L*.3],"r":.5},true)
		if two and fam1!="quad": h.track=0.
		for k in ROW: top.append(o.model.top[clampi(int((k+.5)/ROW*24.),0,23)]*L)
	elif n.has_meta("plane"):
		var box=n.get_meta("plane").skin.get_aabb()
		h.z0=maxf(box.position.z,-9.)
		h.z1=minf(box.end.z,9.)
		h.wide=minf(1.,box.size.x*.5)
		h.low=.7
		h.heavy=2.
		for k in ROW: top.append(2.3)
	elif n.has_meta("rig") or n.has_meta("shell"):
		# Measured from the real shape: motorcycles, buggies, lorries, the tank and helicopters.
		var o=n.get_meta("rig") if n.has_meta("rig") else {}
		var skins=[o.body] if o.has("body") else [n.get_meta("shell")]
		if o.has("load"): skins.append(o.load)
		if o.has("turret"): skins.append(o.turret)
		var got=profile(skins,fam=="tank")
		var two=fam in ["bike","scooter","touring","quad"]
		h.merge({"z0":got[0],"z1":got[1],"wide":got[2],"low":.12 if two else .35,"r":.4,"bike":two,"rotor":n.has_meta("shell"),
			"heavy":.3 if two else (4. if fam=="tank" else (3. if o.has("spec") else 1.))},true)
		top=got[3]
		if o.get("wheels",[]).size():
			h.axle=[]
			h.track=0.
			for w in o.wheels:
				if not h.axle.any(func(a): return absf(a-w[0])<.1): h.axle.append(w[0])
				h.track=maxf(h.track,absf(w[1]))
				h.r=w[2]
				h.z0=minf(h.z0,w[0]-w[2])
				h.z1=maxf(h.z1,w[0]+w[2])
		elif fam=="tank": h.merge({"track":1.19,"axle":[-2.,-1.,0.,1.,2.],"r":.5},true)
		if two: h.wide=minf(h.wide,.62 if fam=="quad" else .38)
	elif spec!=null:
		var k0=1. if kind!="interceptor" else 1.09
		h.z0=spec.z[0]*k0
		h.z1=spec.z[1]*k0
		h.low=spec.low
		h.wide=0.
		for w in spec.w: h.wide=maxf(h.wide,w[1])
		h.track=h.wide-.13
		h.axle=[spec.wheel[0]*k0,spec.wheel[1]*k0]
		h.r=spec.r[0]
		var base=n.get_meta("base",kind)
		h.heavy=3. if base=="bus" else (1.5 if base in ["van","pickup"] else 1.)
		var roof=spec.roof
		for k in ROW:
			var z=lerpf(spec.z[0],spec.z[1],k/last)
			var y=along(spec.top,z)
			if z>=roof[0][0] and z<=roof[-1][0]: y=maxf(y,along(roof,z))
			top.append(y)
	else:
		# Helicopters and anything unknown.
		var j=town.cars.find(n)
		h.merge({"z0":-1.9,"z1":2.,"wide":.92,"low":.35,"rotor":j>=0 and town.types[j]==2},true)
		for k in ROW: top.append(2.1)
	# From here on in real metres.
	for k in ["z0","z1"]: h[k]*=s.z
	h.wide*=s.x
	h.track*=s.x
	h.low*=s.y
	h.r*=s.y
	for k in h.axle.size(): h.axle[k]*=s.z
	h.top=PackedFloat32Array()
	h.tall=0.
	for y in top:
		h.top.append(y*s.y)
		h.tall=maxf(h.tall,y*s.y)
	h.nose=h.top[1]
	h.long=h.z1-h.z0
	# How upright the front is: the height half a metre behind the bumper.
	h.front=h.top[clampi(int(.55/h.long*last),1,ROW-1)]
	h.size=Vector2(h.wide,maxf(-h.z0,h.z1)).length()
	n.set_meta("hull",h)
	return h
func sweep(h,b,was,now,at,wide=.27):
	# Does the vehicle touch an upright person at this spot on its way? Returns [share of the way, side]; side 0 front, 1 flank, 2 back.
	var a:Vector3=(at-was)*b
	var c:Vector3=(at-now)*b
	if minf(a.y,c.y)>h.tall or maxf(a.y,c.y)<-1.75: return null
	var d=c-a
	var t0=0.
	var t1=1.
	var side=0
	for k in 2:
		var lo=-h.wide-wide if k==0 else h.z0-wide
		var hi=h.wide+wide if k==0 else h.z1+wide
		var s=a.x if k==0 else a.z
		var v=d.x if k==0 else d.z
		if absf(v)<.0001:
			if s<lo or s>hi: return null
			continue
		var u0=(lo-s)/v
		var u1=(hi-s)/v
		var swap=u0>u1
		if swap:
			var tmp=u0
			u0=u1
			u1=tmp
		if u0>t0:
			t0=u0
			side=1 if k==0 else (2 if swap else 0)
		t1=minf(t1,u1)
		if t0>t1: return null
	if t0==0.:
		# Someone who was already touching it: judge by where they stand.
		var g=[a.z-(h.z0-wide),h.wide+wide-absf(a.x),h.z1+wide-a.z]
		side=1 if g[1]<g[0] and g[1]<g[2] else (0 if g[0]<g[2] else 2)
	return [t0,side]
# ---- A person becomes a body ----
func world_points(n):
	# The points of the body as the person stands or walks right now.
	var rig=n.get_meta("rig")
	var t=n.transform*rig.transform
	var g=[]
	for b in 17: g.append(t*rig.get_bone_global_pose(b))
	var s=n.scale.x
	var out=PackedVector3Array()
	out.resize(15)
	out[HL]=g[8].origin
	out[HR]=g[14].origin
	out[WAIST]=(g[1].origin+g[2].origin)*.5
	out[SL]=g[5].origin
	out[SR]=g[11].origin
	out[NECK]=g[3].origin
	out[HEAD]=g[4]*Vector3(0,.105,-.012)
	out[EL]=g[6].origin
	out[WL]=g[7].origin+(g[7].origin-g[6].origin).normalized()*.05*s
	out[ER]=g[12].origin
	out[WR]=g[13].origin+(g[13].origin-g[12].origin).normalized()*.05*s
	out[KL]=g[9].origin
	out[AL]=g[10].origin
	out[KR]=g[15].origin
	out[AR]=g[16].origin
	return out
static func frame(x,y):
	# A turned set of axes from a sideways and an upward direction.
	x=x.normalized()
	var z=x.cross(y).normalized()
	return Basis(x,z.cross(x),z)
func standing(n):
	# The same points of someone standing straight: bone lengths, and how each bone lies at rest.
	var slim=n.get_meta("slim")
	var s=snappedf(n.scale.x,.0001)
	var id=[slim,s]
	if forms.has(id): return forms[id]
	var j=func(b): return People.joint(b,slim)*s
	var a=[j.call(8),j.call(14),(j.call(1)+j.call(2))*.5,j.call(5),j.call(11),j.call(3),j.call(4)+Vector3(0,.105,-.012)*s,j.call(6),Vector3.ZERO,j.call(12),Vector3.ZERO,j.call(9),j.call(10),j.call(15),j.call(16)]
	a[WL]=j.call(7)+(j.call(7)-a[EL]).normalized()*.05*s
	a[WR]=j.call(13)+(j.call(13)-a[ER]).normalized()*.05*s
	var turn=func(i,k): return Quaternion((a[k]-a[i]).normalized(),Vector3.DOWN)
	var mid=(a[HL]+a[HR])*.5
	var out={"at":a,"mid":j.call(0)-mid,
		"hips":Quaternion(frame(a[HR]-a[HL],a[WAIST]-mid)).inverse(),
		"chest":Quaternion(frame(a[SR]-a[SL],a[NECK]-a[WAIST])).inverse(),
		"head":Quaternion(frame(a[SR]-a[SL],a[HEAD]-a[NECK])).inverse(),
		"limb":[turn.call(HL,KL),turn.call(KL,AL),turn.call(HR,KR),turn.call(KR,AR),turn.call(SL,EL),turn.call(EL,WL),turn.call(SR,ER),turn.call(ER,WR)]}
	forms[id]=out
	return out
func body_of(n): return n.get_meta("down") if n.has_meta("down") else null
func fall(n,w,push:Callable):
	# Turns a walking person into a body, in the pose of this very moment. push(i,point) gives each point its speed.
	var b=Body.new()
	b.n=n
	b.rig=n.get_meta("rig")
	b.walker=w
	b.slim=n.get_meta("slim")
	b.size=n.scale.x
	b.o=n.position
	b.form=standing(n)
	var form=b.form.at
	var at=world_points(n)
	b.x.resize(15)
	b.p.resize(15)
	for i in 15:
		b.x[i]=at[i]-b.o
		b.p[i]=b.x[i]-push.call(i,at[i])*b.h
		b.r.append(THICK[i]*b.size)
		b.im.append(1./MASS[i])
	b.speed=5.
	for l in LINKS:
		b.la.append(l[0])
		b.lb.append(l[1])
		b.ll.append(form[l[0]].distance_to(form[l[1]]))
	for l in APART:
		b.na.append(l[0])
		b.nb.append(l[1])
		b.nl.append(-l[2]*b.size if l[2]<0. else form[l[0]].distance_to(form[l[1]])*l[2])
	for i in 17: b.q.append(b.rig.get_bone_pose_rotation(i))
	b.weak=b.q.duplicate()
	b.flop=[rng.randf_range(.1,.7),rng.randf_range(.1,.7)]
	b.moan_t=rng.randf_range(1.,3.)
	n.set_meta("down",b)
	if w!=null: w.down=b
	bodies.append(b)
	limit_bodies()
	if not told and blood<2 and not town.checking:
		told=true
		town.note("Blood and gore   •   Esc, Graphics changes or removes it")
	return b
func most(): return 4 if town.gfx.level==0 else 10
func limit_bodies():
	# Too many: the oldest one out of sight goes first.
	while bodies.size()>most():
		var out=bodies[0]
		for b in bodies:
			if b!=bodies[-1] and not seen(b.n.position):
				out=b
				break
		free_body(out)
func seen(at):
	return town.cam.global_position.distance_squared_to(at)<14400. and town.cam.is_position_in_frustum(at+Vector3.UP*.3)
func let_go(b):
	# The person belongs to the pavement again.
	bodies.erase(b)
	b.n.remove_meta("down")
	if b.walker!=null: b.walker.down=null
func free_body(b):
	bodies.erase(b)
	if b.walker!=null:
		b.walker.down=null
		b.walker.on=false
		b.walker.fear=0.
		b.walker.limp=false
	if not is_instance_valid(b.n): return
	b.n.remove_meta("down")
	b.n.visible=false
	People.clean(b.n)
	b.rig.reset_bone_poses()
	People.gait(b.n,0.,0.)
func crowd():
	# Everyone who can be hit: [node, walker or null]. The taxi passenger is safe.
	var out=[]
	for w in town.traffic1.walkers:
		if w.on and w.down==null: out.append([w.n,w])
	for n in town.locals:
		if n.visible and not n.has_meta("down"): out.append([n,null])
	return out
# ---- Vehicles hitting people ----
func knock(n,w,h,basis1,centre,way,strength,side,share,dt,mine):
	# strength: speed of the blow in m/s.
	var before=w.moving_at if w!=null else Vector3.ZERO
	var tall=h.front>1.15*n.scale.x
	# Real throw distances grow slower than speed.
	var carry=strength if strength<14. else 14.+(strength-14.)*.42
	var dir=way.normalized()
	var ground1=n.position.y
	var local=(n.position-centre)*basis1
	var out=basis1.x*(1. if local.x>=0. else -1.)
	var spin=rng.randf_range(-1.,1.)
	var up=0. if tall else clampf(strength*.13,.2,3.6)*(1. if side==0 else .3)
	var right=dir.cross(Vector3.UP)
	var b=fall(n,w,func(i,at):
		var y=at.y-ground1
		var k=1.
		if side==1: k=.38
		elif not tall: k=lerpf(1.,.42,clampf((y-h.nose*.85)/.75,0.,1.))
		var v=before*(1.-k*.6)+dir*carry*k*.92
		if side==1: v+=out*(1.2+strength*.16)
		v.y+=up*clampf(1.3-y*.35,.4,1.2)
		return v+dir*spin*clampf((at-n.position).dot(right),-.3,.3)*carry*.35)
	# During the rest of this frame the body already moved along with the bumper.
	var shift=way*dt*(1.-share)*(.4 if side==1 else .95)
	b.o+=shift
	hurt_by_car(b,strength,dir,h,mine)
	return b
func hurt_by_car(b,strength,dir,h,mine):
	var n=b.n
	var at=b.o+(b.x[HL]+b.x[HR])*.5
	b.fate="dead" if strength>9. else ("hurt" if strength>4. else "rise")
	b.hp={"dead":0.,"hurt":.4,"rise":.8}[b.fate]
	People.expression(n,2 if b.fate=="dead" else 1)
	say("hit",at,lerpf(-9.,4.,clampf(strength/22.,0.,1.)))
	# Something brighter on top, for small speakers.
	if strength>8.: say("crunch",at,-4.)
	else: say("fall",at,-10.)
	if b.fate!="dead" or rng.randf()<.35: voice(n,"pain",-2.)
	if blood==2: return
	if strength>5.:
		var near=[KL,HL,WL] if b.x[KL].dot(dir)<b.x[KR].dot(dir) else [KR,HR,WR]
		cut(b,near[0],-dir,.05+minf(.05,strength*.002))
		if strength>8.:
			cut(b,near[1],-dir,.07)
			cut(b,HEAD,-dir+Vector3.UP*.3,.055+minf(.045,strength*.0015))
			b.worst=HEAD
			say("splat",at,-7.+minf(6.,strength*.2))
		if strength>14.:
			cut(b,SL if rng.randf()<.5 else SR,-dir,.10)
			cut(b,near[2],-dir,.045)
		wet(b,clampf((strength-5.)*.016,0.,.3))
		var power=clampf((strength-5.)/20.,.12,1.)
		burst(at+Vector3.UP*.25-dir*.1,dir*strength*.75+Vector3.UP*(1.+strength*.06),power)
		if mine and strength>7.: stain(at,h,power)
	elif strength>2.: cut(b,EL if rng.randf()<.5 else ER,-dir,.03)
	if strength>22. and rng.randf()<clampf((strength-20.)/42.,.05,.65):
		for i in (2 if strength>42. and rng.randf()<.5 else 1):
			tear(b,["ShinL","ShinR","LegL","LegR","ForeL","ForeR","ArmL","ArmR"][rng.randi()%8],dir*strength*.5)
func vehicles(dt):
	# What the player drives: [node, hull, basis, was, now, speed vector, is it the player's]
	var out=[]
	if town.ride>=0:
		var n=town.cars[town.ride]
		var now=n.position
		var was=car_was.origin if car_ride==town.ride else now
		# A jump that no engine could make was travel, not driving.
		if now.distance_to(was)>absf(town.speed)*dt*1.8+1.5: was=now
		out.append([n,hull(n),n.basis.orthonormalized(),was,now,(now-was)/maxf(dt,.0001),true])
		car_was=n.transform
	car_ride=town.ride
	return out
var close_cars=[]
func find_traffic():
	# Only the cars near somebody on the ground, found again a few times a second.
	if Engine.get_process_frames()%8 and not bodies.is_empty(): return
	close_cars=[]
	if bodies.is_empty(): return
	for d in town.traffic1.drivers:
		if not d.on: continue
		for b in bodies:
			if d.n.position.distance_squared_to(b.n.position)<900.:
				close_cars.append(d)
				break
func traffic_near(at,reach,dt,list=close_cars):
	var out=[]
	for d in list:
		if d.on and d.n.position.distance_squared_to(at)<reach*reach:
			var way=Vector3(d.dir.x,0,d.dir.y)*d.v
			out.append([d.n,hull(d.n),d.n.basis.orthonormalized(),d.n.position-way*dt,d.n.position,way,false])
	return out
func strike(dt):
	var list=crowd()
	var mine=vehicles(dt)
	for c in mine:
		var h=c[1]
		var way=c[5]
		var fast=way.length()
		if fast<.6 and not h.rotor: continue
		if town.types[town.ride]!=0 and c[4].y>town.land_y(c[4])+9.: continue
		var reach=h.size+fast*dt+7.
		for e in list:
			var n=e[0]
			var w=e[1]
			if n.has_meta("down"): continue
			var gap=n.position-c[4]
			if gap.x*gap.x+gap.z*gap.z>reach*reach: continue
			if h.rotor and blades(c,n,w): continue
			var hit=sweep(h,c[2],c[3],c[4],n.position)
			if hit==null: continue
			# Walking into a car that hardly moves is not a crash.
			if fast<1.2:
				if w!=null: town.traffic1.panic(w,c[4],.3)
				continue
			var power=(way-(w.moving_at if w!=null else Vector3.ZERO)).length()*(1. if hit[1]!=1 else .45)
			if power<1.: continue
			knock(n,w,h,c[2],c[3],way,power,hit[1],hit[0],dt,true)
			brake(h,power)
			scare(n.position,25.)
	# Other traffic, only where somebody left the pavement.
	for e in list:
		var w=e[1]
		if w==null or w.down!=null or (w.cross==null and w.fear<=0.): continue
		for c in traffic_near(w.n.position,9.,dt,town.traffic1.drivers):
			var fast=c[5].length()
			if fast<1.5: continue
			var hit=sweep(c[1],c[2],c[3],c[4],w.n.position,.2)
			if hit==null: continue
			knock(w.n,w,c[1],c[2],c[3],c[5],fast*(1. if hit[1]!=1 else .45),hit[1],hit[0],dt,false)
			scare(w.n.position,20.)
			break
	return mine
func brake(h,power):
	town.speed*=1.-(.22 if h.heavy<.5 else (.055 if h.heavy<1.2 else (.035 if h.heavy<2. else .015)))
	kick(clampf(power*.0022,.004,.035)/maxf(.6,h.heavy))
func kick(k):
	# The car dips and the view shakes a little.
	town.lean.x-=k
	jolt_v+=k*9.
func blades(c,n,w):
	# The rotor of a low helicopter.
	var s=c[0].scale
	var up=c[2].y
	var hub=c[4]+up*2.6*s.y
	var d=n.position-hub
	var flat=Vector2(d.x,d.z).length()
	if flat>5.*s.x or flat<.5: return false
	var y=hub.y-(up.x*d.x+up.z*d.z)/maxf(.3,up.y)-n.position.y
	if y<.35 or y>1.78*n.scale.x: return false
	var way=Vector3(-d.z,0,d.x).normalized()
	var b=fall(n,w,func(i,at): return way*(7. if at.y-n.position.y>y-.3 else 2.5)+Vector3.UP*1.5)
	b.fate="dead"
	b.hp=0.
	People.expression(n,2)
	var part=HEAD if y>1.42 else (SL if y>.95 else HL)
	b.worst=part
	say("splat",n.position+Vector3.UP,3.)
	if blood<2:
		cut(b,part,way,.10)
		cut(b,NECK if part==HEAD else WAIST,way,.10)
		wet(b,.4)
		burst(n.position+Vector3.UP*y,way*11.+Vector3.UP,1.)
	if part==HEAD: tear(b,"Head",way*9.+Vector3.UP*3.)
	elif part==SL: tear(b,"ArmL" if rng.randf()<.5 else "ArmR",way*9.+Vector3.UP*2.)
	else: tear(b,"LegL" if rng.randf()<.5 else "LegR",way*8.)
	scare(n.position,30.)
	return true
func warn(dt):
	# People see a car coming straight at them, and notice the dead.
	warn_t-=dt
	if warn_t>0.: return
	warn_t=.12
	var walkers=town.traffic1.walkers
	if town.ride>=0 and town.types[town.ride]==0 and absf(town.speed)>7.:
		var way=town.forward()*signf(town.speed)
		var fast=absf(town.speed)
		var side=Vector3(-way.z,0,way.x)
		for w in walkers:
			if not w.on or w.down!=null or w.fear>0.: continue
			var d=w.n.position-town.pos
			var f=d.dot(way)
			if f<2. or f>fast*1.25+4. or absf(d.y)>4.: continue
			var s=d.dot(side)
			if absf(s)>1.75:
				# Right beside its path: they back off too.
				if absf(s)<3.8 and fast>10.: town.traffic1.panic(w,town.pos,.6)
				continue
			town.traffic1.dodge(w,town.pos,Vector2(side.x,side.z)*(signf(s) if absf(s)>.15 else (1. if rng.randf()<.5 else -1.)))
	for b in bodies:
		if b.state=="up": continue
		var at=b.n.position
		for w in walkers:
			if w.on and w.down==null and w.fear<=0. and w.shock<clock and w.n.position.distance_squared_to(at)<64.:
				w.shock=clock+45.
				town.traffic1.panic(w,at,.55)
func scare(at,reach=25.):
	for w in town.traffic1.walkers:
		if w.on and w.down==null and w.n.position.distance_squared_to(at)<reach*reach: town.traffic1.panic(w,at)
# ---- Bullets ----
const HARM=[.5,.45,.24,.34,1.2,.8,.42,.6,.4,1.6]
const FORCE=[2.2,2.4,1.5,1.9,3.6,3.2,2.2,3.4,2.,5.]
const TARGETS=[[HEAD,HEAD,.112,"Head"],[NECK,HEAD,.07,"Neck"],[SL,SR,.115,"Chest"],[NECK,WAIST,.155,"Chest"],[WAIST,-1,.150,"Hips"],[SL,EL,.055,"ArmL"],[EL,WL,.048,"ForeL"],[SR,ER,.055,"ArmR"],[ER,WR,.048,"ForeR"],[HL,KL,.088,"LegL"],[KL,AL,.066,"ShinL"],[HR,KR,.088,"LegR"],[KR,AR,.066,"ShinR"]]
func shot_at(from,dir,far,gun):
	# The first person on the line of fire, unless a wall is nearer. Returns the distance, or -1.
	var best=far
	var hit=null
	var list=[]
	for e in crowd(): list.append([e[0],e[1],null])
	for b in bodies: list.append([b.n,b.walker,b])
	for e in list:
		var n=e[0]
		var b=e[2]
		var c=n.position+Vector3.UP*.85
		var t=(c-from).dot(dir)
		if t<-1.2 or t>best+1.2 or (from+dir*t).distance_squared_to(c)>1.7: continue
		var at=PackedVector3Array()
		if b==null or b.state=="up": at=world_points(n)
		else: for q in b.x: at.append(q+b.o)
		for row in TARGETS:
			if b!=null and b.gone.has(row[3]): continue
			var a=at[row[0]]
			var z=at[row[1]] if row[1]>=0 else (at[HL]+at[HR])*.5
			var d=ray_capsule(from,dir,a,z,row[2]*n.scale.x)
			if d>=0. and d<best:
				best=d
				hit=[n,e[1],b,row,from+dir*d]
	if hit==null: return -1.
	var wall=ray_walls(from,from+dir*best)
	if wall!=null and wall[0]<.995: return -1.
	wounded(hit,dir,best,gun)
	return best
static func ray_capsule(from,dir,a,b,r):
	# Distance to a round-ended tube, or -1.
	var ab=b-a
	var len2=ab.length_squared()
	var k=0.
	var t=(a-from).dot(dir)
	if len2>.0001:
		var w=from-a
		var u=dir.dot(ab)
		var q=len2-u*u
		k=clampf((w.dot(ab)-w.dot(dir)*u)/q,0.,1.) if q>.00001 else 0.
		t=(a+ab*k-from).dot(dir)
		k=clampf((from+dir*t-a).dot(ab)/len2,0.,1.)
		t=(a+ab*k-from).dot(dir)
	var gap2=(from+dir*t).distance_squared_to(a+ab*k)
	if t<0. or gap2>r*r: return -1.
	return maxf(0.,t-sqrt(r*r-gap2))
func wounded(hit,dir,far,gun):
	var n=hit[0]
	var w=hit[1]
	var b=hit[2]
	var bone=hit[3][3]
	var at=hit[4]
	var kind=int(maxi(gun,0)/50)
	var big=kind in [2,7,9]
	var harm=HARM[kind]*(9. if bone in ["Head","Neck"] else (1. if bone=="Chest" else (.8 if bone=="Hips" else .38)))
	if kind==2: harm*=clampf(1.6-far*.05,.3,1.5)
	var force=FORCE[kind]
	say("bullet",at,-1.)
	if b!=null and b.state=="up": lie_down(b)
	if b==null:
		var before=w.moving_at if w!=null else Vector3.ZERO
		b=fall(n,w,func(_i,_p): return before*.8+dir*force*.10)
	n.set_meta("last_bone",bone)
	b.hp-=harm
	var was=b.fate
	last_dead=b.hp<=0. and was!="dead"
	b.fate="dead" if b.hp<=0. or was=="dead" else ("hurt" if b.hp<.62 else "rise")
	People.expression(n,2 if b.fate=="dead" else 1)
	if b.fate!="dead": voice(n,"pain",-2.)
	# The blow goes to the bone that was hit, and a little to the whole body.
	wake(b)
	for i in [hit[3][0],hit[3][1] if hit[3][1]>=0 else HL]: b.p[i]-=dir*force*(1.4 if b.im[i]>.15 else .9)*b.h
	for i in 15: b.p[i]-=dir*force*.10*b.h
	if blood<2:
		People.wound(n,bone,bone_transform(b,bone).affine_inverse()*at,.042 if big else .030)
		b.worst=NEAR_POINT[bone]
		wet(b,.03 if kind==2 else .05)
		var power=(.10 if kind==2 else .20)+(.18 if big else 0.)+(.22 if bone=="Head" else 0.)
		# Most of it leaves on the far side.
		burst(at+dir*.16,dir*(4.+force)+Vector3.UP*.8,power,.32)
		burst(at,-dir*2.+Vector3.UP*.6,power*.25,.4)
		if bone=="Head": say("splat",at,-6.)
	if big and far<(4.5 if kind==2 else 14.) and bone not in ["Chest","Hips","Neck"] and rng.randf()<(.10 if kind==2 else .30):
		tear(b,bone,dir*force*1.5+Vector3.UP*1.5)
	scare(at,30.)
func bone_transform(b,bone): return b.n.transform*b.rig.transform*b.rig.get_bone_global_pose(People.BONES.find(bone))
func cut(b,i,side,size):
	# A wound at one point of the body, on the side of the blow.
	var bone=BONE_OF[i]
	if b.gone.has(bone): return
	var local=(side*bone_transform(b,bone).basis.orthonormalized()).normalized()*b.r[i]*.95/b.size
	if i==HEAD: local+=Vector3(0,.105,-.012)
	elif i==WAIST: local+=Vector3(0,.05,0)
	elif i in [SL,SR]: local=Vector3((-.09 if i==SL else .09)+local.x*.3,.10,local.z*1.25)
	elif i in [KL,KR,EL,ER]: local+=Vector3(0,rng.randf_range(-.12,-.02),0)
	elif i in [HL,HR]: local+=Vector3(0,rng.randf_range(-.15,-.03),0)
	People.wound(b.n,bone,local,size)
func wet(b,k):
	if blood==2: return
	b.soaked=minf(.5,b.soaked+k)
	People.soak(b.n,b.soaked)
const TIPS={"Head":Vector3(0,.17,0),"ForeL":Vector3(-.04,-.33,0),"ForeR":Vector3(.04,-.33,0),"ArmL":Vector3(-.075,-.58,0),"ArmR":Vector3(.075,-.58,0),"ShinL":Vector3(0,-.42,0),"ShinR":Vector3(0,-.42,0),"LegL":Vector3(0,-.84,0),"LegR":Vector3(0,-.84,0)}
const LOST={"Head":[HEAD],"ForeL":[WL],"ForeR":[WR],"ArmL":[EL,WL],"ArmR":[ER,WR],"ShinL":[AL],"ShinR":[AR],"LegL":[KL,AL],"LegR":[KR,AR]}
func tear(b,bone,push):
	if blood>0 or b.gone.has(bone): return
	var k=People.BONES.find(bone)
	for q in People.under(k): if b.gone.has(People.BONES[q]): return
	var root=bone_transform(b,bone)
	var piece=People.piece(b.n,bone)
	town.add_child(piece)
	People.sever(b.n,bone)
	for q in People.under(k): b.gone.append(People.BONES[q])
	# The missing part must not hold the body up any more.
	for i in LOST[bone]: b.r[i]=.015
	b.fate="dead"
	b.hp=0.
	People.expression(b.n,2)
	var c=Body.new()
	c.person=false
	c.n=piece
	c.rig=piece.get_meta("rig")
	c.bone=bone
	c.o=root.origin
	c.size=b.size
	c.speed=9.
	# A few points around the limb make a solid that can tumble.
	var tip:Vector3=TIPS[bone]*b.size
	var thick=.075 if bone=="Head" else (.040 if bone[0]=="F" or bone[0]=="A" else .055)
	var wide=.055 if bone=="Head" else .035
	c.keys=[Vector3(0,.02,0),tip,tip*.45+Vector3(wide,0,wide),tip*.45+Vector3(-wide,0,wide),tip*.45+Vector3(0,0,-wide*1.3)]
	var straight=root.basis.orthonormalized()
	var spin=Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(-1,1))*6.
	var v=push+Vector3(rng.randf_range(-1.5,1.5),rng.randf_range(1.5,4.),rng.randf_range(-1.5,1.5))
	for q in c.keys:
		var at=straight*q
		c.x.append(at)
		c.p.append(at-(v+spin.cross(at-straight*tip*.5))*c.h)
		c.r.append(thick*b.size)
		c.im.append(1.)
	for i in 5:
		for j in i:
			c.la.append(j)
			c.lb.append(i)
			c.ll.append(c.x[i].distance_to(c.x[j]))
	# Where the bone sits inside the piece.
	c.grip=(c.rig.transform*c.rig.get_bone_global_pose(k)).affine_inverse()
	parts.append(c)
	if parts.size()>6: drop_part(parts[0])
	say("tear",root.origin,0.)
	burst(root.origin,push*.6+Vector3.UP*2.,.55)
	pose_part(c)
func drop_part(b):
	parts.erase(b)
	if is_instance_valid(b.n): b.n.queue_free()
# ---- Blood ----
func burst(at,way,power,spread=.5):
	# Drops, spray and haze. The landing place of each drop is worked out at once, so nothing costs time in flight.
	if blood==2: return
	var fast=way.length()
	var count=int(lerpf(8.,46.,power))
	var flat=Vector3(way.x,0,way.z).normalized()
	var ahead=ray_walls(at,at+flat*7.)
	var gap=[ahead[0]*7.,ahead[1],flat] if ahead!=null else null
	for i in count:
		var v=way*pow(rng.randf(),.7)*1.15+Vector3(rng.randfn(),rng.randfn()*.8,rng.randfn())*fast*spread*.42
		drop(at+Vector3(rng.randf_range(-.06,.06),rng.randf_range(-.06,.06),rng.randf_range(-.06,.06)),v,rng.randf_range(.0035,.0085)*(1.9 if rng.randf()<.14*power+.03 else 1.),gap,i<14+20.*power)
	for i in int(2+power*5):
		puff(at,way*rng.randf_range(.3,1.)+Vector3(rng.randfn(),rng.randfn(),rng.randfn())*fast*.10,lerpf(.12,.42,power)*rng.randf_range(.7,1.3),rng.randf_range(.28,.55))
static func flight(y,vy): return (vy+sqrt(maxf(0.,vy*vy+2.*GRAVITY*maxf(y,.01))))/GRAVITY
func drop(at,v,size,gap=null,leaves=true):
	# Height over the ground where it lands, refined once.
	var t=flight(at.y-floor_y(at),v.y)
	t=minf(3.,flight(at.y-floor_y(at+Vector3(v.x,0,v.z)*t),v.y))
	var wall=false
	if gap!=null:
		var toward=v.dot(gap[2])
		if toward>.2 and gap[0]/toward<t:
			t=gap[0]/toward
			wall=true
	var end=at+v*t-Vector3(0,.5*GRAVITY*t*t,0)
	var m=drop_mm.multimesh
	m.set_instance_transform(drop_i,Transform3D(Basis(Vector3(size,clock,t),Vector3.UP,Vector3.BACK),at))
	m.set_instance_custom_data(drop_i,Color(v.x,v.y,v.z,0.))
	drop_i=(drop_i+1)%DROPS
	drop_mm.visible=true
	if not leaves: return
	var hit=v-Vector3(0,GRAVITY*t,0)
	var up=gap[1] if wall else slope_at(end)
	if not wall: end.y=floor_y(end)
	var steep=absf(hit.dot(up))/maxf(.01,hit.length())
	var wide=size*rng.randf_range(9.,17.)
	if steep<.62: splat(end,up,hit,wide*1.35*clampf(1./maxf(steep,.3),1.,2.6),wide*1.2,4+rng.randi()%4,.95,t)
	else: splat(end,up,Vector3(rng.randfn(),rng.randfn(),rng.randfn()),wide*1.5,wide*1.5,rng.randi()%4,.95,t)
func splat(at,up,along1,long,wide,kind,strength=1.,later=0.):
	if blood==2: return
	var x=along1-up*along1.dot(up)
	x=x.normalized() if x.length_squared()>.0001 else up.cross(Vector3(.3,.1,.9)).normalized()
	var z=x.cross(up)
	var birth=clock+later
	var m=splat_mm.multimesh
	m.set_instance_transform(splat_i,Transform3D(Basis(x*long,up,z*wide),at+up*(.014 if up.y>.5 else .012)))
	splat_c[splat_i]=Color(floorf(birth/8.),fmod(birth,8.),kind,strength)
	m.set_instance_custom_data(splat_i,splat_c[splat_i])
	splat_mm.visible=true
	# The oldest ones fade before their place is needed.
	for k in range(1,25,4):
		var j=(splat_i+k)%SPLATS
		if splat_c[j].a>k/25.:
			splat_c[j].a=k/25.
			m.set_instance_custom_data(j,splat_c[j])
	splat_i=(splat_i+1)%SPLATS
func puff(at,v,size,life):
	var m=puff_mm.multimesh
	m.set_instance_transform(puff_i,Transform3D(Basis(Vector3(size,clock,life),Vector3.UP,Vector3.BACK),at))
	m.set_instance_custom_data(puff_i,Color(v.x,v.y,v.z,rng.randf()))
	puff_i=(puff_i+1)%PUFFS
	puff_mm.visible=true
func pool_under(b):
	if blood>0 or b.pool>=0 or b.soaked<.08: return
	var i=b.worst
	if i==HEAD and b.gone.has("Head"): i=NECK
	var at=b.o+b.x[i]
	var y=floor_y(at)
	if at.y-y>.5: return
	at.y=y
	var up=slope_at(at)
	var tilt=Vector3(up.x,0,up.z)
	var steep=tilt.length()
	var size=(rng.randf_range(1.25,1.75) if b.fate=="dead" else rng.randf_range(.55,.8))*(1.25 if b.gone.size() else 1.)
	var x=tilt.normalized() if steep>.02 else Vector3(1,0,0).rotated(Vector3.UP,rng.randf()*TAU)
	x=(x-up*x.dot(up)).normalized()
	# Blood runs downhill.
	var long=size*(1.+minf(1.4,steep*7.))
	var m=pool_mm.multimesh
	m.set_instance_transform(pool_i,Transform3D(Basis(x*long,up,x.cross(up)*size),at+x*(long-size)*.33+up*.012))
	m.set_instance_custom_data(pool_i,Color(floorf(clock/8.),fmod(clock,8.),rng.randf_range(22.,34.),rng.randf()*3.))
	pool_mm.visible=true
	for q in pools.duplicate(): if q[0]==pool_i: pools.erase(q)
	pools.append([pool_i,at,size*.33,clock])
	b.pool=pool_i
	pool_i=(pool_i+1)%POOLS
func stain(at,h,power):
	# Blood on the front of the player's car, where the person was hit.
	if h.bike or blood==2: return
	var n=town.cars[town.ride]
	var s=stains[stain_i]
	stain_i=(stain_i+1)%stains.size()
	var d=s[0]
	d.reparent(n,false)
	var k=n.scale
	var local=(at-n.position)*n.basis.orthonormalized()
	var x=clampf(local.x,-h.wide+.3,h.wide-.3)
	var low=h.front<1.15
	d.size=Vector3(rng.randf_range(1.,1.35)*(.8+power*.45),1.1,rng.randf_range(1.1,1.4)*(.8+power*.45))/k
	d.position=Vector3(x,h.nose-.02 if low else 1.05,h.z0+.30)/k
	d.basis=Basis(Vector3.UP,rng.randf_range(-.2,.2))*Basis(Vector3.RIGHT,-.80 if low else -1.45)
	s[1]=minf(1.,.55+power*.5)
	s[2]=n
	d.modulate=Color.WHITE
	d.visible=true
func unstain(s):
	s[1]=0.
	s[2]=null
	if not is_instance_valid(s[0]): return
	s[0].visible=false
	if s[0].get_parent()!=self: s[0].reparent(self,false)
func fade_stains(dt):
	for s in stains:
		if s[1]<=0.: continue
		s[1]-=dt*(.0045+town.life.wet*.045)
		if s[1]<=0. or not is_instance_valid(s[2]): unstain(s)
		else: s[0].modulate=Color(1,1,1,smoothstep(0.,.45,s[1]))
func tyre_tracks(mine):
	# Wheels that ran through blood print it on the road for a while.
	if blood==2 or mine.is_empty() or town.types[town.ride]!=0: return
	var h=mine[0][1]
	var b=mine[0][2]
	var n=mine[0][0]
	for i in 2:
		var side=-1. if i==0 else 1.
		var t=tyres[i]
		if t[1]<.95:
			for z in [h.axle[0],h.axle[-1]]:
				var at=n.position+b*Vector3(h.track*side,0,z)
				for q in pools:
					var grown=q[2]*2.*(1.-exp(-(clock-q[3])/9.))
					if Vector2(at.x-q[1].x,at.z-q[1].z).length()<grown+.1 and absf(at.y-q[1].y)<.6: t[1]=1.
		if t[1]<=.02 or (h.bike and i==1): continue
		var here=n.position+b*Vector3(h.track*side,0,h.axle[-1])
		here.y=floor_y(here)
		if t[0]==Vector3.INF or t[0].distance_to(here)>4.:
			t[0]=here
			continue
		var d=here-t[0]
		var far=d.length()
		if far<.42: continue
		splat((here+t[0])*.5,slope_at(here),d,far*1.02,.13 if h.bike else .22,12+rng.randi()%2,t[1]*rng.randf_range(.45,.8))
		t[1]*=exp(-far*.24)
		t[0]=here
# ---- The physics ----
func gather(b,dt,mine):
	# What this body could touch: walls now and then, cars every frame.
	b.look_t-=dt
	var c=b.o+b.x[WAIST]
	if b.look_t<=0. or c.distance_squared_to(b.look_at)>2.2:
		b.look_t=.35
		b.look_at=c
		b.things=walls_near(c,2.6+b.speed*.08)
		b.parked=[]
		for n in town.cars:
			if n.position.distance_squared_to(c)<81. and n.visible and not (town.ride>=0 and n==town.cars[town.ride]): b.parked.append([n,hull(n),n.basis.orthonormalized(),n.position,n.position,Vector3.ZERO,false])
		var cell=Vector2i(floori(c.x/6),floori(c.z/6))
		for i in range(-1,2):
			for j in range(-1,2):
				var k=town.kerbside.get(cell+Vector2i(i,j))
				if k!=null and is_instance_valid(k[2]):
					if not k[2].has_meta("hull"): k[2].set_meta("kind",k[3])
					b.parked.append([k[2],hull(k[2]),Basis(Vector3.UP,k[1]),k[0],k[0],Vector3.ZERO,false])
	var out=[]
	var reach=1.3+b.speed*dt
	for e in b.parked+mine+traffic_near(c,9.,dt):
		if not is_instance_valid(e[0]): continue
		var far=e[1].size+reach+e[3].distance_to(e[4])
		if e[4].distance_squared_to(c)<far*far: out.append(e)
	return out
func solve(b:Body,dt:float,cars:Array):
	var o:Vector3=b.o
	var x:PackedVector3Array=b.x
	var p:PackedVector3Array=b.p
	var r:PackedFloat32Array=b.r
	var im:PackedFloat32Array=b.im
	var la:PackedInt32Array=b.la
	var lb:PackedInt32Array=b.lb
	var ll:PackedFloat32Array=b.ll
	var na:PackedInt32Array=b.na
	var nb:PackedInt32Array=b.nb
	var nl:PackedFloat32Array=b.nl
	var count:int=x.size()
	var links:int=la.size()
	var pairs:int=na.size()
	var subs:int=clampi(ceili(dt*60.*(5. if b.speed>7. or not cars.is_empty() else (3. if b.speed>1. else 2.))-.01),2,12)
	var h:float=dt/subs
	var ratio:float=h/b.h
	b.h=h
	for i in count: p[i]=x[i]-(x[i]-p[i])*ratio
	var start:PackedVector3Array=x.duplicate()
	# The ground under the body: one slanting plane, or point by point near steps.
	var mid:Vector3=x[2]
	var up:Vector3=slope_at(o+mid)
	var base:float=floor_y(o+mid)-o.y
	var ys:=PackedFloat32Array()
	ys.resize(count)
	var steps:bool=absf(o.x+mid.x-town.york.x)<42. and absf(o.z+mid.z-town.york.z)<45.
	for i in count:
		if steps: ys[i]=floor_y(o+x[i])-o.y
		else: ys[i]=base-((x[i].x-mid.x)*up.x+(x[i].z-mid.z)*up.z)/up.y
	var fall1:float=GRAVITY*h*h
	var keep:float=1.-.10*h
	var top:float=42.*h
	var top2:float=top*top
	var hard:float=0.
	var hard_at:int=0
	var touch:int=0
	for s in subs:
		for i in count:
			var a:Vector3=x[i]
			var v:Vector3=(a-p[i])*keep
			if v.length_squared()>top2: v=v.limit_length(top)
			v.y-=fall1
			p[i]=a
			x[i]=a+v
		for c in cars: push_out(b,x,p,r,c,(s+1.)/subs,h,o)
		for i in links:
			var j:int=la[i]
			var k:int=lb[i]
			var d:Vector3=x[k]-x[j]
			var l:float=d.length()
			if l<.0001: continue
			d*=(l-ll[i])/(l*(im[j]+im[k]))
			x[j]+=d*im[j]
			x[k]-=d*im[k]
		if s&1:
			for i in pairs:
				var j:int=na[i]
				var k:int=nb[i]
				var d:Vector3=x[k]-x[j]
				var l:float=d.length()
				if l>=nl[i] or l<.0001: continue
				d*=(l-nl[i])/(l*(im[j]+im[k]))*.5
				x[j]+=d*im[j]
				x[k]-=d*im[k]
		for i in count:
			var deep:float=(ys[i]+r[i]-x[i].y)*up.y
			if deep<=0.: continue
			var v:Vector3=x[i]-p[i]
			var into:float=-v.dot(up)
			x[i]+=up*deep
			touch|=1<<i
			# Grip: a point that slides slower than the grip allows stops dead.
			var slide:Vector3=v+up*into
			var l:float=slide.length()
			var grip:float=.85*maxf(minf(deep,into),fall1)
			var left:float=0. if l<=grip else 1.-grip/l
			x[i]-=slide*(1.-left)
			if into>hard:
				hard=into
				hard_at=i
			# Flesh hardly bounces.
			p[i]=x[i]-slide*left-(up*into*.16 if into>2.*h else Vector3.ZERO)
	if not b.things.is_empty(): walls(b,x,p,start,h)
	if b.person:
		if b.tired<1.: limits(b,x,p,.8*(1.-b.tired))
	elif touch!=0:
		# Loose parts roll less than balls would.
		for i in count: p[i]=p[i].lerp(x[i],minf(1.,dt*2.2))
	# Settle the lengths once more, without giving the body any speed.
	var off:float=1.
	for pass1 in 9:
		if off<.02: break
		off=0.
		for i in links:
			var j:int=la[i]
			var k:int=lb[i]
			var d:Vector3=x[k]-x[j]
			var l:float=d.length()
			if l<.0001: continue
			off=maxf(off,absf(l/ll[i]-1.))
			d*=(l-ll[i])/(l*(im[j]+im[k]))
			x[j]+=d*im[j]
			p[j]+=d*im[j]
			x[k]-=d*im[k]
			p[k]-=d*im[k]
	var mean:=Vector3.ZERO
	for i in count: mean+=x[i]-p[i]
	mean/=count
	# Joints are stiff: movement of the parts against each other dies away.
	b.tired=clampf(b.tired+dt*1.1,0.,1.) if touch!=0 and mean.length_squared()<(.16 if b.run<5. else .6)*h*h else maxf(0.,b.tired-dt*3.)
	var tame:float=minf(1.,dt*(1.1 if touch==0 else 3.4+18.*b.tired))
	mean*=1.-minf(1.,dt*6.)*b.tired
	var most:float=0.
	for i in count:
		var v:Vector3=(x[i]-p[i]).lerp(mean,tame)
		p[i]=x[i]-v
		most=maxf(most,v.length_squared())
	b.speed=sqrt(most)/h
	b.hard=hard/h
	b.hard_at=hard_at
	if not (b.speed<200.) or not x[0].is_finite():
		# Should never happen. If it does, the body lies down where it was.
		b.x=start
		b.p=start.duplicate()
		b.speed=0.
		b.asleep=true
		return
	b.still=b.still+dt if b.speed<(.18 if b.run<4. else .5) and touch!=0 else 0.
	if b.still>.45 or b.run>(5. if b.speed<1. and touch!=0 else (9. if b.speed<2.5 and touch!=0 else 25.)):
		b.asleep=true
		b.p=b.x.duplicate()
		b.speed=0.
func push_out(b:Body,x:PackedVector3Array,p:PackedVector3Array,r:PackedFloat32Array,c:Array,share:float,h:float,o:Vector3):
	# A vehicle pushes points out of its outline: up over bonnet, windscreen and roof, to the front, the sides or the back.
	var hu:Dictionary=c[1]
	var ax:Basis=c[2]
	var at:Vector3=(c[3] as Vector3).lerp(c[4],share)-o
	var way:Vector3=c[5]
	var fast:float=way.length()
	if fast>14.: way*=(14.+(fast-14.)*.42)/fast
	var wide:float=hu.wide
	var z0:float=hu.z0
	var z1:float=hu.z1
	var tall:float=hu.tall
	var tops:PackedFloat32Array=hu.top
	var step:float=hu.long/(ROW-1.)
	var low:float=hu.low
	# Someone lying flat goes under the bumper; the wheels are another matter.
	var under:float=maxf(low,.27)
	if (x[0]-at).dot(ax.y)<.36: under=.44
	for i in x.size():
		var q:Vector3=(x[i]-at)*ax
		var ri:float=r[i]
		if q.y>tall+ri or absf(q.x)>wide+ri or q.z<z0-ri or q.z>z1+ri: continue
		if q.y<under:
			if absf(absf(q.x)-hu.track)<.15+ri*.5 and q.y>-.3:
				for z in hu.axle:
					if absf(q.z-z)<hu.r*.7:
						b.squished|=1<<i
						# The tyre drags a little on what it rolls over.
						if way.length_squared()>.5: p[i]=x[i]-((x[i]-p[i])/h).lerp(way,.10)*h
			continue
		var f:float=clampf((q.z-z0)/step,0.,ROW-1.001)
		var k:int=int(f)
		var y0:float=tops[k]
		var rise:float=tops[k+1]-y0
		var over:float=y0+rise*(f-k)+ri-q.y
		if over<=0.: continue
		var n:=Vector3(0,step,-rise).normalized()
		var deep:float=over*n.y
		var d:float=q.z-z0+ri
		if d<deep:
			deep=d
			n=Vector3.FORWARD
		d=z1+ri-q.z
		if d<deep:
			deep=d
			n=Vector3.BACK
		d=wide+ri-absf(q.x)
		if d<deep:
			deep=d
			n=Vector3(signf(q.x),0,0)
		if q.y<low+.2 and q.y-low+ri<deep: continue
		n=ax*n
		var v:Vector3=(x[i]-p[i])/h-way
		var into:float=v.dot(n)
		x[i]+=n*minf(deep,.30)
		if into<0.:
			v-=n*into*1.10
			v.y=minf(v.y,6.5)
			var slide:Vector3=v-n*v.dot(n)
			v-=slide.limit_length(minf(slide.length(),-into*.35+.04))
			if -into>b.bang:
				b.bang=-into
				b.bang_way=n
				b.bang_mine=c[6]
		p[i]=x[i]-(v+way)*h
func walls(b:Body,x:PackedVector3Array,p:PackedVector3Array,start:PackedVector3Array,h:float):
	var o:Vector3=b.o
	for i in x.size():
		var q:=Vector2(x[i].x+o.x,x[i].z+o.z)
		var y:float=x[i].y+o.y
		var ri:float=b.r[i]
		for w in b.things:
			var n:Vector2
			var deep:float
			if w is Vector4:
				if y>w.w: continue
				var d:=q-Vector2(w.x,w.y)
				deep=w.z*.8+ri-d.length()
				if deep<=0. or d.length_squared()<.000001: continue
				n=d.normalized()
			else:
				if y>w[2]+ri or y+ri<w[1] or not (w[0] as Rect2).grow(ri).has_point(q): continue
				# Already above it: lie on the roof.
				if start[i].y+o.y>w[2]-.05 or y>w[2]-.12:
					if Geometry2D.is_point_in_polygon(q,w[3]):
						x[i].y=w[2]+ri-o.y
						p[i]=Vector3(lerpf(p[i].x,x[i].x,.3),x[i].y,lerpf(p[i].z,x[i].z,.3))
					continue
				var inside:bool=Geometry2D.is_point_in_polygon(q,w[3])
				var from:=Vector2(start[i].x+o.x,start[i].z+o.z)
				var ref:Vector2=from if inside and not Geometry2D.is_point_in_polygon(from,w[3]) else q
				var best:float=INF
				var near:Vector2
				var poly:PackedVector2Array=w[3]
				for k in poly.size():
					var c:Vector2=Geometry2D.get_closest_point_to_segment(ref,poly[k-1],poly[k])
					var d:float=c.distance_squared_to(ref)
					if d<best:
						best=d
						near=c
						n=(poly[k]-poly[k-1]).orthogonal().normalized()
				var toward:Vector2=ref-near
				if toward.dot(n)<0.: n=-n
				if inside and ref==q: n=-n
				deep=ri-(q-near).dot(n)
				if deep<=0. or (not inside and best>ri*ri): continue
			var n3:=Vector3(n.x,0,n.y)
			x[i]+=n3*deep
			var v:Vector3=x[i]-n3*deep-p[i]
			var into:float=-v.dot(n3)
			if into>0.:
				v+=n3*into*1.12
				v*=.80
				if into/h>b.bang:
					b.bang=into/h
					b.bang_way=n3
					b.bang_mine=false
			p[i]=x[i]-v
			q=Vector2(x[i].x+o.x,x[i].z+o.z)
static func bend(x:PackedVector3Array,p:PackedVector3Array,i:int,d:Vector3):
	x[i]+=d
	p[i]+=d
func limits(b:Body,x:PackedVector3Array,p:PackedVector3Array,firm:float):
	# How far joints turn. Corrections move a point and its past together, so they never add speed.
	var mid:Vector3=(x[HL]+x[HR])*.5
	var hip:Basis=frame(x[HR]-x[HL],x[WAIST]-mid)
	var chest:Basis=frame(x[SR]-x[SL],x[NECK]-x[WAIST])
	# Spine: forward a lot, back a little.
	var a:Vector3=x[NECK]-x[WAIST]
	var l:float=a.length()
	var v:Vector3=a*hip/l
	var w:=Vector3(clampf(v.x,-.5,.5),maxf(v.y,.15),clampf(v.z,-.85,.42))
	if w!=v:
		w=(hip*w.normalized()*l-a)*.4*firm
		for i in [SL,SR,NECK,HEAD,EL,WL,ER,WR]: bend(x,p,i,w)
	# Twist between hips and shoulders
	var turn:float=chest.x.dot(hip.z)
	if absf(turn)>.62 or chest.x.dot(hip.x)<0.:
		var k:float=(absf(turn)-.5)*signf(turn)*.12*firm
		if chest.x.dot(hip.x)<0.: k=signf(turn if turn!=0. else 1.)*.10*firm
		bend(x,p,SR,-hip.z*k)
		bend(x,p,SL,hip.z*k)
		bend(x,p,HR,hip.z*k)
		bend(x,p,HL,-hip.z*k)
	# Head
	a=x[HEAD]-x[NECK]
	l=a.length()
	v=a*chest/l
	w=Vector3(clampf(v.x,-.62,.62),maxf(v.y,.45),clampf(v.z,-.80,.62))
	if w!=v: bend(x,p,HEAD,(chest*w.normalized()*l-a)*.5*firm)
	for side in 2:
		var f:float=side*2.-1.
		# Thigh
		var i:int=HL+side
		var k:int=KL+side*2
		a=x[k]-x[i]
		l=a.length()
		v=a*hip/l
		w=Vector3(clampf(v.x*f,-.32,.72)*f,minf(v.y,.35),clampf(v.z,-1.,.38))
		if w!=v:
			w=(hip*w.normalized()*l-a)*.5*firm
			bend(x,p,k,w)
			bend(x,p,k+1,w)
		hinge(x,p,i,k,k+1,hip,true,firm)
		# Upper arm
		i=SL+side
		k=EL+side*2
		a=x[k]-x[i]
		l=a.length()
		v=a*chest/l
		w=Vector3(maxf(v.x*f,-.55)*f,v.y,minf(v.z,.66))
		if w!=v:
			w=(chest*w.normalized()*l-a)*.5*firm
			bend(x,p,k,w)
			bend(x,p,k+1,w)
		hinge(x,p,i,k,k+1,chest,false,firm)
static func swing(d:Vector3,body:Basis)->Quaternion:
	# The way a limb pointing along d carries the axes of the body with it.
	var v:Vector3=d*body
	if v.y>.93: return Quaternion(body*frame(Vector3.RIGHT+v*-v.x,-v))
	return Quaternion(body)*Quaternion(Vector3.DOWN,v)
func hinge(x:PackedVector3Array,p:PackedVector3Array,i:int,j:int,k:int,body:Basis,knee:bool,firm:float):
	var d1:Vector3=(x[j]-x[i]).normalized()
	var a:Vector3=x[k]-x[j]
	var l:float=a.length()
	var t:Basis=Basis(swing(d1,body))
	var v:Vector3=a*t/l
	var w:Vector3=v
	if knee:
		# A knee only folds backwards.
		w.z=maxf(v.z,-.03)
		w.x=clampf(v.x,-.28,.28)
	else:
		# An elbow folds forwards; turning the arm lets it point almost anywhere else.
		w.z=minf(v.z,.05+absf(v.x)*1.3)
	if w!=v: bend(x,p,k,(t*w.normalized()*l-a)*.6*firm)
# ---- From points to bones ----
func pose(b:Body):
	var x:PackedVector3Array=b.x
	var f=b.form
	var rig:Skeleton3D=b.rig
	var mid:Vector3=(x[HL]+x[HR])*.5
	var hip:Basis=frame(x[HR]-x[HL],x[WAIST]-mid)
	var chest:Basis=frame(x[SR]-x[SL],x[NECK]-x[WAIST])
	var qh:Quaternion=Quaternion(hip)*f.hips
	var qc:Quaternion=Quaternion(chest)*f.chest
	var qs:Quaternion=qh.slerp(qc,.5)
	var qe:Quaternion=Quaternion(frame(x[SR]-x[SL],x[HEAD]-x[NECK]))*f.head
	var at:Vector3=b.o+mid
	at.y=minf(at.y,floor_y(at)+.04)
	b.n.position=at
	var root:Quaternion=Quaternion(b.n.basis.orthonormalized()).inverse()
	rig.set_bone_pose_position(0,b.n.transform.affine_inverse()*(b.o+mid+qh*f.mid))
	var q:Array=b.q
	q[0]=root*qh
	q[1]=qh.inverse()*qs
	q[2]=qs.inverse()*qc
	var qn:Quaternion=qc.slerp(qe,.45)
	q[3]=qc.inverse()*qn
	q[4]=qn.inverse()*qe
	for side in 2:
		var out:float=1.-side*2.
		limb(b,x,HL+side,KL+side*2,8+side*6,side*2,hip,qh,true,out)
		limb(b,x,SL+side,EL+side*2,5+side*6,4+side*2,chest,qc,false,out)
	# The first moments flow out of the walking pose.
	if b.age<.14:
		var k:float=b.age/.14
		for i in range(1,17): rig.set_bone_pose_rotation(i,(b.weak[i] as Quaternion).slerp(q[i],k))
		rig.set_bone_pose_rotation(0,q[0])
	else:
		for i in 17: rig.set_bone_pose_rotation(i,q[i])
func limb(b:Body,x:PackedVector3Array,i:int,j:int,bone:int,rest:int,body:Basis,parent:Quaternion,leg:bool,out:float):
	var d1:Vector3=(x[j]-x[i]).normalized()
	var d2:Vector3=(x[j+1]-x[j]).normalized()
	var t:Quaternion=swing(d1,body)
	# The axis of the fold, once there is a fold; before that the limb hangs the way the body faces.
	var fold:Vector3=d1.cross(d2)*(-1. if leg else 1.)
	var much:float=smoothstep(.10,.40,fold.length())
	var side:Vector3=t*Vector3.RIGHT
	if leg: side=side.rotated(d1,-out*b.flop[0 if out>0. else 1]*(1.-much))
	if much>0. and (fold.dot(side)>0. or not leg): side=side.lerp(fold.normalized(),much)
	var qa:Quaternion=Quaternion(frame(side-d1*side.dot(d1),-d1))*b.form.limb[rest]
	var qb:Quaternion=Quaternion(frame(side-d2*side.dot(d2),-d2))*b.form.limb[rest+1]
	b.q[bone]=parent.inverse()*qa
	b.q[bone+1]=qa.inverse()*qb
	if not leg:
		b.q[bone+2]=Quaternion(Vector3.RIGHT,.35)
		return
	# A loose foot points down until the ground pushes it back.
	var n:int=0 if out>0. else 1
	var goal:float=-.62
	var y:float=x[j+1].y+b.o.y-floor_y(b.o+x[j+1])
	if y<.24:
		for tries in 4:
			if y+(qb*Quaternion(Vector3.RIGHT,goal)*Vector3(0,-.05,-.17)).y>.0: break
			goal+=.33
	b.foot[n]=lerpf(b.foot[n],goal,.25)
	b.q[bone+2]=Quaternion(Vector3.RIGHT,b.foot[n])
func pose_part(c):
	var x=c.x
	var k=c.keys
	var now=frame(x[2]-x[3],x[0]-x[1])
	var rest=frame(k[2]-k[3],k[0]-k[1])
	var turn=(now*rest.transposed()).orthonormalized()
	c.n.transform=Transform3D(turn.scaled_local(Vector3.ONE*c.size),c.o+x[0]-turn*k[0])*Transform3D(c.grip.basis,c.grip.origin)
# ---- Life of a body ----
func wake(b):
	if b.state=="lie": b.state="fall"
	b.asleep=false
	b.still=0.
	b.run=0.
	b.tired=0.
	b.look_t=0.
	b.speed=maxf(b.speed,2.)
	b.smear=[Vector3.INF,Vector3.INF]
func lie_down(b):
	# Knocked over again while getting up.
	var at=world_points(b.n)
	b.o=b.n.position
	for i in 15:
		b.x[i]=at[i]-b.o
		b.p[i]=b.x[i]
	b.state="fall"
	wake(b)
func tick(b,dt,mine):
	b.age+=dt
	b.sound_t-=dt
	b.squish_t-=dt
	b.run+=dt
	if not is_instance_valid(b.n) or b.n.position.distance_squared_to(town.pos)>32000.:
		free_body(b)
		return
	match b.state:
		"fall":
			b.bang=0.
			b.squished=0
			solve(b,dt,gather(b,dt,mine))
			events(b)
			pose(b)
			drag(b)
			if b.asleep:
				b.state="lie"
				b.weak=b.q.duplicate()
				b.wait=rng.randf_range(.7,1.8) if b.fate=="rise" else rng.randf_range(14.,26.)
				if b.fate!="rise": pool_under(b)
				# Clothes drink from the pool.
				b.drink=.14 if b.pool>=0 else 0.
		"lie":
			if b.drink>0.:
				b.drink-=dt*.012
				b.soaked=minf(.55,b.soaked+dt*.012)
				if Engine.get_process_frames()%20==0: People.soak(b.n,b.soaked)
			var c=b.o+b.x[WAIST]
			for e in mine+(traffic_near(c,8.,dt) if Engine.get_process_frames()%3==0 else []):
				if e[5].length_squared()>.4 and touches(e,b):
					wake(b)
					return
			if b.fate!="dead":
				b.wait-=dt
				b.moan_t-=dt
				if b.fate=="hurt": suffer(b,dt)
				if b.wait<0. and (b.fate=="rise" or b.hp>.3): begin_rise(b)
			if b.age>60. and not seen(b.n.position): free_body(b)
		"up": rise(b,dt)
func touches(e,b):
	var far=e[1].size+1.4
	if e[4].distance_squared_to(b.o+b.x[WAIST])>far*far: return false
	for i in 15:
		var q=(b.o+b.x[i]-e[4])*e[2]
		if absf(q.x)<e[1].wide+.1 and q.z>e[1].z0-.25 and q.z<e[1].z1+.15 and q.y<e[1].tall and q.y>-.5: return true
	return false
func events(b):
	# Sounds and marks of what just happened to the body.
	var at=b.o+b.x[b.hard_at]
	if b.hard>2.2 and b.sound_t<=0. and b.age>.1:
		b.sound_t=.24
		say("fall",at,clampf(-13.+b.hard*1.6,-11.,2.))
		if b.hard_at==HEAD and b.hard>6. and not b.gone.has("Head"):
			say("crunch",at,-5.)
			cut(b,HEAD,Vector3.DOWN,.06)
			wet(b,.05)
			b.hp-=.5
			if b.hp<=0. and b.fate!="dead":
				b.fate="dead"
				People.expression(b.n,2)
		if b.hard>4. and b.soaked>.1:
			at.y=floor_y(at)
			splat(at,slope_at(at),b.x[b.hard_at]-b.p[b.hard_at],rng.randf_range(.25,.55),rng.randf_range(.25,.45),rng.randi()%4)
			for i in 5: drop(at+Vector3.UP*.1,Vector3(rng.randfn(),rng.randf_range(.8,2.2),rng.randfn())*1.1,rng.randf_range(.003,.006))
	if b.bang>4. and b.sound_t<=0. and b.age>.12:
		b.sound_t=.24
		say("hit",b.o+b.x[WAIST],clampf(-14.+b.bang,-10.,2.))
		say("fall",b.o+b.x[WAIST],-8.)
		if b.bang>9.:
			b.fate="dead"
			b.hp=0.
			People.expression(b.n,2)
			wet(b,.06)
			if b.soaked<.08: wet(b,.1)
			burst(b.o+b.x[WAIST],b.bang_way*b.bang*.3+Vector3.UP,.18)
	if b.squished!=0 and b.squish_t<=0. and b.age>.1:
		b.squish_t=.3
		var i=0
		while not (b.squished>>i)&1: i+=1
		at=b.o+b.x[i]
		say("squish",at,1.)
		if town.ride>=0 and town.pos.distance_squared_to(at)<49.: kick(.022)
		if i<=HEAD:
			b.fate="dead"
			b.hp=0.
			People.expression(b.n,2)
		wet(b,.14)
		cut(b,i,Vector3.UP,.08)
		at.y=floor_y(at)
		splat(at,slope_at(at),Vector3(rng.randfn(),0,rng.randfn()),.7,.6,rng.randi()%4)
		burst(at+Vector3.UP*.12,Vector3(rng.randfn(),1.2,rng.randfn()),.12)
		if blood<2 and town.ride>=0 and town.pos.distance_squared_to(at)<49.: for t in tyres: t[1]=1.
	if b.gone.size() and b.age<4. and blood==0:
		b.trail-=1.
		if b.trail<0.:
			b.trail=4.
			var i=LOST[b.gone[0]][0] if LOST.has(b.gone[0]) else NECK
			if i==HEAD: i=NECK
			elif i in [KL,KR]: i=HL if i==KL else HR
			elif i in [EL,ER]: i=SL if i==EL else SR
			for k in 2: drop(b.o+b.x[i],(b.x[i]-b.p[i])/b.h*.6+Vector3(rng.randfn()*.5,rng.randf_range(.3,1.8),rng.randfn()*.5),rng.randf_range(.004,.008))
func drag(b):
	# A bleeding body leaves a smear where it slides.
	if b.soaked<.12 or blood==2: return
	for k in 2:
		var i=WAIST if k==0 else HEAD
		if k==1 and b.gone.has("Head"): continue
		var at=b.o+b.x[i]
		var y=floor_y(at)
		if at.y-y>b.r[i]+.07:
			# In the air: the next touch starts heavy again.
			b.smear[k]=Vector3.INF
			b.slid[k]*=.55
			continue
		at.y=y
		if b.smear[k]==Vector3.INF:
			b.smear[k]=at
			continue
		var d=at-b.smear[k]
		var far=d.length()
		if far<.20: continue
		b.slid[k]+=far
		# Heavy where it first touches, then it runs out. Cloth hops, so some steps leave nothing.
		var left=clampf(b.soaked*1.9,.45,1.)*exp(-b.slid[k]*.36)
		if far<1.4 and left>.10 and rng.randf()>.16:
			var aside=Vector3(-d.z,0,d.x)/far*rng.randfn(0.,.025)
			splat(at-d*.5+aside,slope_at(at),d.rotated(Vector3.UP,rng.randfn(0.,.09)),far*rng.randf_range(1.5,2.1),(.36 if k==0 else .18)*rng.randf_range(.65,1.3)*(.6+.4*left),8+rng.randi()%4,left)
		b.smear[k]=at
func add_turn(b,i,e): b.rig.set_bone_pose_rotation(i,b.weak[i]*Quaternion.from_euler(e))
func suffer(b,dt):
	# Badly hurt: small, slow movements and a groan now and then.
	b.phase+=dt
	if not seen(b.n.position): return
	var t=b.phase
	var k=smoothstep(0.,2.,t)
	var a=sin(t*.9+b.flop[0]*9.)
	var c=sin(t*1.37+b.flop[1]*7.)
	add_turn(b,4,Vector3(.06*c,.26*a,.05*a)*k)
	add_turn(b,3,Vector3(.03*a,.10*a,0)*k)
	add_turn(b,2,Vector3(.022*sin(t*2.6),0,0)*k)
	add_turn(b,6,Vector3(maxf(0.,.30*c),0,0)*k)
	add_turn(b,12,Vector3(maxf(0.,.18*a),0,0)*k)
	add_turn(b,7,Vector3(.25*a,0,0)*k)
	add_turn(b,9,Vector3(-maxf(0.,.10*c),0,0)*k)
	if b.moan_t<0.:
		b.moan_t=rng.randf_range(5.,10.)
		voice(b.n,"pain",-8.)
# Poses on the way up. Turns of bones about the sideways axis; "y" and "z" place the hips.
const SIT={"y":.15,"z":.47,0:.30,1:-.15,2:-.15,3:-.1,4:-.1,5:-.45,6:.15,8:2.05,9:-1.93,10:.05,11:-.45,12:.15,14:2.05,15:-1.93,16:.05}
const SQUAT={"y":.45,"z":.22,0:-.55,1:-.25,2:-.2,3:.2,4:.2,5:1.2,6:.4,8:2.05,9:-2.0,10:.45,11:1.3,12:.4,14:2.15,15:-2.0,16:.4}
const FOURS={"y":.50,"z":.20,0:-1.35,1:-.05,2:-.05,3:.3,4:.25,5:1.50,6:.12,7:.6,8:1.35,9:-1.50,10:-.5,11:1.50,12:.12,13:.6,14:1.35,15:-1.50,16:-.5}
const KNEEL={"y":.52,"z":.10,0:-.45,1:-.2,2:-.1,3:.2,4:.1,5:.9,6:.5,8:1.95,9:-1.55,10:.05,11:.5,12:.4,14:.45,15:-1.50,16:-.5}
const STOOP={"y":.84,"z":.06,0:-.40,1:-.2,2:-.12,3:.2,4:.2,5:.6,6:.5,8:.75,9:-.62,10:.27,11:.6,12:.5,14:.62,15:-.55,16:.33}
func begin_rise(b):
	var x=b.x
	var hip=frame(x[HR]-x[HL],x[WAIST]-(x[HL]+x[HR])*.5)
	var front_up=(-hip.z).y+(-frame(x[SR]-x[SL],x[NECK]-x[WAIST]).z).y>0.
	# On the back one sits up and faces the feet; on the belly one pushes up and faces ahead.
	var way=x[HEAD]-(x[HL]+x[HR])*.5
	way.y=0.
	if front_up: way=-way
	if way.length()<.05: way=Vector3.FORWARD
	way=way.normalized()
	var world=b.rig.global_basis.orthonormalized()*Basis(b.rig.get_bone_pose_rotation(0))
	var hips=b.n.transform*b.rig.get_bone_pose_position(0)
	var spot=b.o+(x[HL]+x[HR])*.5+way*((.47 if front_up else .20)*b.size)
	spot.y=town.ground(spot)
	b.n.position=spot
	b.n.rotation=Vector3(0,atan2(-way.x,-way.z),0)
	b.n.scale=Vector3.ONE*b.size
	var first={"at":b.n.transform.affine_inverse()*hips,"q":[]}
	for i in 17: first.q.append(b.rig.get_bone_pose_rotation(i))
	first.q[0]=Quaternion(b.n.basis.orthonormalized().inverse()*world)
	b.keys=[first]
	for k in ([SIT,SQUAT,STOOP] if front_up else [FOURS,KNEEL,STOOP]):
		var row={"at":Vector3(0,k.y,k.z),"q":[]}
		for i in 17: row.q.append(Quaternion(Vector3.RIGHT,k.get(i,0.))*Quaternion(Vector3.BACK,0. if i not in [8,14] else (-.12 if i==8 else .12)))
		b.keys.append(row)
	# The last key is simply how this person stands.
	People.gait(b.n,0.,0.)
	var row={"at":b.rig.get_bone_pose_position(0),"q":[]}
	for i in 17: row.q.append(b.rig.get_bone_pose_rotation(i))
	b.keys.append(row)
	b.key=0
	b.key_t=0.
	b.state="up"
	apply_key(b,0.)
	voice(b.n,"pain",-10.)
const PACE=[1.05,.85,.7,.6]
func apply_key(b,t):
	var a=b.keys[b.key]
	var c=b.keys[b.key+1]
	t=smoothstep(0.,1.,t)
	b.rig.set_bone_pose_position(0,a.at.lerp(c.at,t)+Vector3(0,sin(t*PI)*.03,0))
	for i in 17: b.rig.set_bone_pose_rotation(i,a.q[i].slerp(c.q[i],t))
func rise(b,dt):
	b.key_t+=dt/PACE[b.key]
	if b.key_t>=1.:
		b.key_t=0.
		b.key+=1
		if b.key>=b.keys.size()-1:
			let_go(b)
			b.rig.reset_bone_poses()
			People.gait(b.n,0.,0.)
			if b.walker!=null: town.traffic1.limp_off(b.walker,b.fate=="hurt" or b.hp<.7)
			else: b.n.set_meta("back",true)
			return
	apply_key(b,b.key_t)
	for e in vehicles_now:
		if e[5].length_squared()>2. and sweep(e[1],e[2],e[3],e[4],b.n.position)!=null:
			lie_down(b)
			b.hp-=.2+e[5].length()*.06
			b.fate="dead" if b.hp<=0. else "hurt"
			People.expression(b.n,2 if b.hp<=0. else 1)
			return
var vehicles_now=[]
func tick_part(c,dt,mine):
	c.age+=dt
	c.run+=dt
	if (c.age>60. and not seen(c.n.position)) or c.n.position.distance_squared_to(town.pos)>32000.:
		drop_part(c)
		return
	if c.asleep:
		for e in mine:
			if e[5].length_squared()>.4 and e[4].distance_squared_to(c.o+c.x[2])<e[1].size*e[1].size+1.: c.asleep=false
		c.run=0.
		c.still=0.
		return
	c.bang=0.
	solve(c,dt,gather(c,dt,mine))
	pose_part(c)
	c.trail-=dt
	c.sound_t-=dt
	if c.trail<0. and c.speed>1.2 and c.age<3.:
		c.trail=.035
		drop(c.o+c.x[0],(c.x[0]-c.p[0])/c.h*.55+Vector3(rng.randfn(),rng.randfn(),rng.randfn())*.35,rng.randf_range(.0035,.0075))
	if c.hard>1.8 and c.sound_t<=0.:
		c.sound_t=.2
		var at=c.o+c.x[c.hard_at]
		at.y=floor_y(at)
		splat(at,slope_at(at),c.x[0]-c.p[0],rng.randf_range(.15,.32),rng.randf_range(.14,.26),rng.randi()%4)
		say("splat",at,-9.)
func update(dt):
	var began=Time.get_ticks_usec()
	clock+=dt
	for n in [splat_mm,pool_mm,drop_mm,puff_mm]:
		if n.visible:
			var look=n.multimesh.mesh.material
			look.set_shader_parameter("clock",clock)
			if look.next_pass: look.next_pass.set_shader_parameter("clock",clock)
	visible=town.room==null
	if town.room!=null:
		for b in bodies: b.n.visible=false
		return
	find_traffic()
	vehicles_now=strike(dt)
	warn(dt)
	for b in bodies.duplicate():
		b.n.visible=true
		tick(b,dt,vehicles_now)
	for c in parts.duplicate(): tick_part(c,dt,vehicles_now)
	tyre_tracks(vehicles_now)
	fade_stains(dt)
	# The view shakes on a spring.
	jolt_v-=(jolt*260.+jolt_v*16.)*dt
	jolt+=jolt_v*dt
	spent=(Time.get_ticks_usec()-began)/1000.
func stretch(b):
	# For the tests: the largest change of any bone length, as a share.
	var worst=0.
	for i in b.la.size(): worst=maxf(worst,absf(b.x[b.la[i]].distance_to(b.x[b.lb[i]])/b.ll[i]-1.))
	return worst
