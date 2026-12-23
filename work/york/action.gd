extends Node3D
# Things that hit, break and blow up: every action sound, smoke, fire, sparks, rubble, marks, dents, crashes and wrecks.
# A vehicle that is knocked out of its lane becomes a loose body: a box with weight that slides, spins, rolls and settles.
const CARDS=420
const BITS=200
const MARKS=260
const STEP=1./120.
class Loose extends RefCounted:
	var n:Node3D
	var h
	var c=Vector3.ZERO
	var b=Basis.IDENTITY
	var v=Vector3.ZERO
	var w=Vector3.ZERO
	var m=1.
	var up=.5
	var inv=Vector3.ONE
	var size=Vector3.ONE
	var points=PackedVector3Array()
	var driver=null
	var kind=""
	var life=0.
	var still=0.
	var asleep=false
	var scrape=0.
var town
var rng=RandomNumberGenerator.new()
var clips={}
var near_players=[]
var flat_players=[]
var cards
var bits
var marks
var card=[]
var bit=[]
var mark_i=0
var mark_life=PackedFloat32Array()
var lights=[]
var fires=[]
var loose=[]
var close=[]
var shake=0.
var shake_t=0.
var last={}
var loops={}
func setup(owner):
	town=owner
	rng.seed=771
	for f in ResourceLoader.list_directory("res://"):
		if not f.begins_with("snd_") or not f.ends_with(".wav"): continue
		var key=f.trim_prefix("snd_").trim_suffix(".wav")
		var stem=key.rstrip("0123456789")
		if key.begins_with("gun"): stem=key
		if not clips.has(stem): clips[stem]=[]
		clips[stem].append(load("res://"+f))
	for i in 26:
		var a=AudioStreamPlayer3D.new()
		add_child(a)
		a.bus="Effects"
		a.unit_size=9.
		a.max_distance=700.
		a.attenuation_filter_cutoff_hz=6500.
		near_players.append(a)
	for i in 14:
		var a=AudioStreamPlayer.new()
		add_child(a)
		a.bus="Effects"
		flat_players.append(a)
	var quad=QuadMesh.new()
	quad.size=Vector2.ONE*2.
	cards=pile(CARDS,quad,preload("res://fx.gdshader"),3)
	var lump=BoxMesh.new()
	bits=pile(BITS,lump,preload("res://chip.gdshader"),0)
	var flat=PlaneMesh.new()
	flat.size=Vector2.ONE*2.
	marks=pile(MARKS,flat,preload("res://hole.gdshader"),-2)
	mark_life.resize(MARKS)
	for i in 4:
		var l=OmniLight3D.new()
		add_child(l)
		l.visible=false
		l.light_color=Color(1.,.62,.28)
		l.light_specular=.4
		lights.append([l,0.,1.])
func pile(count,mesh,shader,order):
	var n=MultiMeshInstance3D.new()
	add_child(n)
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_colors=true
	m.use_custom_data=true
	m.mesh=mesh
	mesh.material=ShaderMaterial.new()
	mesh.material.shader=shader
	mesh.material.render_priority=order
	m.instance_count=count
	for i in count: m.set_instance_transform(i,nowhere())
	n.multimesh=m
	n.custom_aabb=AABB(Vector3.ONE*-90000,Vector3.ONE*180000)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	return n
func nowhere(): return Transform3D(Basis.from_scale(Vector3.ONE*.00001),Vector3(0,-900,0))
# ---- Sound ----
func clip(name1):
	var list=clips.get(name1,[])
	if list.is_empty(): return null
	var i=rng.randi()%list.size()
	if list.size()>1 and last.get(name1,-1)==i: i=(i+1)%list.size()
	last[name1]=i
	return list[i]
func play(name1,at=null,db=0.,pitch=1.):
	if town.muted or town.shutting_down: return
	var s=clip(name1)
	if s==null: return
	var list=near_players if at!=null else flat_players
	var pick=list[rng.randi()%list.size()]
	for a in list:
		if not a.playing:
			pick=a
			break
	pick.stop()
	pick.stream=s
	pick.volume_db=db
	pick.pitch_scale=pitch
	if at!=null: pick.position=at
	pick.play()
func hold(name1,want,pitch=1.,bus="Effects"):
	# A steady sound that fades in and out: skidding, rolling, flying, burning.
	if not loops.has(name1):
		var s=clip(name1)
		if s==null: return
		s.loop_mode=AudioStreamWAV.LOOP_FORWARD
		s.loop_end=roundi(s.get_length()*s.mix_rate)
		var a=AudioStreamPlayer.new()
		add_child(a)
		a.stream=s
		a.bus=bus
		a.volume_db=-60.
		loops[name1]=[a,0.,1.]
	loops[name1][1]=want
	loops[name1][2]=pitch
func hush():
	for a in near_players+flat_players:
		a.stop()
		a.stream=null
	for k in loops:
		loops[k][0].stop()
		loops[k][0].stream=null
	loops.clear()
func run_loops(dt):
	for k in loops:
		var q=loops[k]
		var a=q[0]
		var want=0. if town.muted or town.page!="" else q[1]
		if want<.01 and a.volume_db<-52.:
			if a.playing: a.stop()
			continue
		if not a.playing: a.play()
		a.volume_db=move_toward(a.volume_db,linear_to_db(maxf(want,.001)),dt*95.)
		a.pitch_scale=lerpf(a.pitch_scale,maxf(.05,q[2]),1.-exp(-dt*16.))
# ---- Cards: smoke, fire, flashes, sparks ----
func puff(kind,at,v,size,grow,life,tint=Color(.3,.3,.3),heat=0.,lift=0.):
	if card.size()>=CARDS: card.pop_front()
	card.append([kind,at,v,size,grow,life,0.,tint,rng.randf(),heat,lift])
func spark(at,v,life=.45,size=.02):
	puff(3,at,v,size,0.,life*rng.randf_range(.6,1.3))
func draw_cards(dt):
	var m=cards.multimesh
	var eye=town.cam.global_position
	var j=0
	while j<card.size():
		if card[j][6]>=card[j][5]: card.remove_at(j)
		else: j+=1
	for i in card.size():
		var q=card[i]
		q[6]+=dt
		if q[0]==3:
			q[2].y-=9.8*dt
			q[2]*=1.-dt*.8
		else:
			q[2]*=maxf(0.,1.-dt*2.1)
			q[2].y+=q[10]*dt
		q[1]+=q[2]*dt
		var age=clampf(q[6]/q[5],0.,1.)
		var size=q[3]+q[4]*(1.-pow(1.-age,2.4))
		var t
		if q[0]==3:
			var y=q[2].normalized()
			var z=(eye-q[1]).normalized()
			var x=y.cross(z)
			if x.length()<.01: x=Vector3.RIGHT
			t=Transform3D(Basis(x.normalized()*size,y*maxf(size,q[2].length()*.018),z*size),q[1])
		else: t=Transform3D(Basis.from_scale(Vector3.ONE*size),q[1])
		m.set_instance_transform(i,t)
		m.set_instance_color(i,q[7])
		m.set_instance_custom_data(i,Color(q[0],age,q[8],q[9]))
	m.visible_instance_count=card.size()
	cards.visible=card.size()>0
# ---- Bits: rubble, metal, cartridges ----
func throw(at,v,size,tint,metal=0.,rough=.9,life=4.,glow=0.,ring=""):
	if bit.size()>=BITS: bit.pop_front()
	bit.append([at,v,size,tint,metal,rough,life,glow,Basis.from_euler(Vector3(rng.randf(),rng.randf(),rng.randf())*TAU),Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(-1,1))*14.,false,ring])
func draw_bits(dt):
	var m=bits.multimesh
	var j=0
	while j<bit.size():
		if bit[j][6]<=0.: bit.remove_at(j)
		else: j+=1
	for i in bit.size():
		var q=bit[i]
		q[6]-=dt
		if not q[10]:
			q[1].y-=9.8*dt
			q[0]+=q[1]*dt
			q[8]=Basis.from_euler(q[9]*dt)*q[8]
			var floor_y=town.ground(q[0])+q[2].y*.4
			if q[0].y<floor_y and q[0].y>floor_y-3.:
				q[0].y=floor_y
				if q[11]!="" and q[1].y<-1.5: play(q[11],q[0],-26.,2.4+rng.randf()*.6)
				q[1]=Vector3(q[1].x*.55,-q[1].y*.32,q[1].z*.55)
				q[9]*=.5
				if q[1].length()<.5:
					q[10]=true
					q[8]=q[8].orthonormalized()
		q[7]=maxf(0.,q[7]-dt*.7)
		var s=q[2]*minf(1.,q[6]*3.)
		m.set_instance_transform(i,Transform3D(q[8].orthonormalized()*Basis.from_scale(s.max(Vector3.ONE*.0001)),q[0]))
		m.set_instance_color(i,q[3])
		m.set_instance_custom_data(i,Color(q[4],q[5],q[7],0))
	m.visible_instance_count=bit.size()
	bits.visible=bit.size()>0
# ---- Marks on surfaces ----
func mark(at,normal,size,kind,along=Vector3.ZERO,long=0.,power=1.):
	var y=normal.normalized()
	var z=along
	if z.length()<.001: z=y.cross(Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(-1,1)))
	z=(z-y*z.dot(y))
	if z.length()<.001: z=y.cross(Vector3.RIGHT) if absf(y.x)<.9 else y.cross(Vector3.BACK)
	z=z.normalized()
	var x=y.cross(z)
	var t=Transform3D(Basis(x*size,y,z*(long if long>0. else size)),at+y*(.012+.004*(mark_i%5)))
	marks.multimesh.set_instance_transform(mark_i,t)
	marks.multimesh.set_instance_color(mark_i,Color.WHITE)
	marks.multimesh.set_instance_custom_data(mark_i,Color(kind,rng.randf(),power,0))
	mark_i=(mark_i+1)%MARKS
func light(at,power,reach,t):
	var pick=lights[0]
	for l in lights: if l[1]<pick[1]: pick=l
	pick[0].position=at
	pick[0].omni_range=reach
	pick[0].visible=true
	pick[1]=t
	pick[2]=power/t
	pick[0].light_energy=power
func impact(at,normal,what,power=1.):
	# A bullet, pick or bumper meets a surface.
	var tone={"stone":Color(.52,.49,.45),"brick":Color(.42,.24,.18),"dirt":Color(.25,.18,.12),"grass":Color(.22,.20,.11),"wood":Color(.42,.29,.17),"metal":Color(.4,.4,.42),"glass":Color(.6,.68,.7),"leaf":Color(.12,.24,.07),"road":Color(.17,.17,.18)}.get(what,Color(.5,.48,.45))
	var out=normal.normalized()
	if what=="metal":
		for i in int(9*power)+3: spark(at,out*rng.randf_range(2.,7.)+Vector3(rng.randf_range(-3,3),rng.randf_range(-1,4),rng.randf_range(-3,3)))
		puff(2,at+out*.05,Vector3.ZERO,.35*power,.1,.06,Color(1.,.7,.35))
	else:
		for i in int(3*power)+1: puff(4,at+out*.06,out*rng.randf_range(.8,2.6)+Vector3(rng.randf_range(-.6,.6),rng.randf_range(0,.8),rng.randf_range(-.6,.6)),.05*power,.38*power,rng.randf_range(.5,1.1),tone)
	for i in int(4*power)+2:
		throw(at+out*.05,out*rng.randf_range(1.,4.5)+Vector3(rng.randf_range(-1.6,1.6),rng.randf_range(0,2.6),rng.randf_range(-1.6,1.6)),Vector3(rng.randf_range(.01,.035),rng.randf_range(.008,.025),rng.randf_range(.01,.035))*sqrt(power),tone*rng.randf_range(.7,1.15),1. if what=="metal" else 0.,.9,rng.randf_range(.8,2.2))
# ---- Blasts ----
func explode(at,power=1.,skip=null,cause=""):
	# power 1 is a car. Everything close is thrown, broken or set alight.
	var reach=7.*sqrt(power)
	town.net.boom(at,power,cause)
	var before=town.net.booming
	town.net.booming=true
	play("blast",at,9.,rng.randf_range(.88,1.08)/pow(power,.12))
	var far=town.cam.global_position.distance_to(at)
	shake=minf(1.6,shake+power*1.5*clampf(1.-far/(60.*sqrt(power)),0.,1.))
	light(at+Vector3.UP*1.6,34.*power,34.*sqrt(power),.55)
	var s=sqrt(power)
	puff(2,at+Vector3.UP*.8,Vector3.ZERO,6.5*s,2.,.12,Color(1.,.75,.45))
	for i in 16:
		var d=Vector3(rng.randf_range(-1,1),rng.randf_range(-.1,1.2),rng.randf_range(-1,1)).normalized()
		puff(1,at+d*.7*s,d*rng.randf_range(3.,10.)*s,.7*s,rng.randf_range(1.6,3.1)*s,rng.randf_range(.45,1.0),Color.WHITE,0.,2.4)
	for i in 20:
		var d=Vector3(rng.randf_range(-1,1),rng.randf_range(0,1.4),rng.randf_range(-1,1)).normalized()
		puff(0,at+d*1.0*s,d*rng.randf_range(2.,8.)*s+Vector3.UP*2.,.9*s,rng.randf_range(2.4,5.)*s,rng.randf_range(2.6,6.),Color(.075,.07,.068)*rng.randf_range(.7,1.6),1.,1.3)
	for i in 14:
		var a=TAU*i/14.
		puff(4,at+Vector3(cos(a),.1,sin(a))*1.2*s,Vector3(cos(a),.06,sin(a))*15.*s,.5*s,2.2*s,rng.randf_range(.8,1.5),Color(.34,.31,.27))
	for i in 34: spark(at,Vector3(rng.randf_range(-1,1),rng.randf_range(.1,1.4),rng.randf_range(-1,1)).normalized()*rng.randf_range(8.,24.)*s,.9,.03)
	for i in 26:
		var d=Vector3(rng.randf_range(-1,1),rng.randf_range(.3,1.6),rng.randf_range(-1,1)).normalized()
		throw(at+d*.5,d*rng.randf_range(5.,17.)*s,Vector3(rng.randf_range(.03,.34),rng.randf_range(.01,.06),rng.randf_range(.03,.24)),Color(.05,.05,.052)*rng.randf_range(.6,2.),.6,.6,rng.randf_range(4.,9.),rng.randf()*.9,"dig_metal" if i<5 else "")
	var floor_y=town.ground(at)
	if at.y-floor_y<4.: mark(Vector3(at.x,floor_y,at.z),town.gore.slope_at(at),3.1*s,1)
	town.gore.scare(at,70.)
	for e in town.gore.crowd():
		var q=e[0].position+Vector3.UP-at
		var d=q.length()
		if d>reach*1.25 or e[0].has_meta("down"): continue
		var force=lerpf(17.,5.,clampf(d/(reach*1.25),0.,1.))
		var way=(q.normalized()+Vector3.UP*.55).normalized()
		var body=town.gore.fall(e[0],e[1],func(_i,_p): return way*force)
		if body!=null: town.gore.hurt_by_car(body,force,way,null,false)
	for e in around(at,reach+3.):
		if e.n==skip: continue
		var q=e.n.position+Vector3.UP*.6-at
		var d=q.length()
		var k=clampf(1.-d/(reach+2.),0.,1.)
		if k<=0.: continue
		var mine=e.kind=="mine"
		if not mine:
			var l=loosen(e)
			if l!=null: push(l,(q.normalized()+Vector3.UP*.7)*k*9.*power/maxf(.4,l.m),e.n.position+Vector3(rng.randf_range(-1,1),.2,rng.randf_range(-1,1)))
		hurt(e,minf(k*110.*power,38. if mine and cause=="crash" else 900.),at)
	if town.mine!=null and power>=.9 and cause!="crash": town.mine.blast(at,1.6+power*.9)
	town.net.booming=before
# ---- Which vehicles are here ----
func around(at,reach):
	# Every vehicle whose middle lies within reach: traffic, parked cars, yours, aircraft and wrecks.
	var out=[]
	var far=reach*reach
	for d in town.traffic1.drivers:
		if (d.on or d.get("wreck",false)) and d.n.position.distance_squared_to(at)<far: out.append({"n":d.n,"kind":"driver","d":d})
	for i in town.cars.size():
		var n=town.cars[i]
		if n.position.distance_squared_to(at)<far: out.append({"n":n,"kind":"mine" if i==town.ride else "car","i":i})
	var r=ceili(reach/6.)
	var c=Vector2i(floori(at.x/6),floori(at.z/6))
	if town.kerbside.size():
		for x in range(-r,r+1):
			for z in range(-r,r+1):
				var spot=c+Vector2i(x,z)
				if town.kerbside.has(spot) and town.kerbside[spot][0].distance_squared_to(at)<far: out.append({"n":town.kerbside[spot][2],"kind":"parked","spot":spot})
	for l in loose:
		if l.kind=="parked" and l.n.position.distance_squared_to(at)<far: out.append({"n":l.n,"kind":"loose"})
	out.append_array(town.net.vehicles(at,far))
	return out
func place_of(e):
	if e.kind=="parked":
		var q=town.kerbside[e.spot]
		return q[0]
	return e.n.position
func speed_of(e):
	if e.kind=="remote": return town.net.speed_of(e.n)
	if e.n.has_meta("L"): return e.n.get_meta("L").v
	if e.kind=="driver": return Vector3(e.d.dir.x,0,e.d.dir.y)*e.d.v
	if e.kind=="mine": return town.drv.v
	return Vector3.ZERO
func outline(n):
	if n.has_meta("hull"): return n.get_meta("hull")
	return town.gore.hull(n)
func weight(h): return clampf(h.long*h.wide*h.tall/7.2,.14,9.)*(6. if h.heavy>=4. else 1.)
# ---- Loose bodies ----
func loosen(e):
	# Takes a vehicle out of its lane or parking space.
	var n=e.n
	if n.has_meta("L"):
		var l=n.get_meta("L")
		l.asleep=false
		l.still=0.
		return l
	if e.kind in ["mine","remote"]: return null
	var l=Loose.new()
	var v=speed_of(e)
	if e.kind=="parked":
		var car=town.kerbside[e.spot]
		town.kerbside.erase(e.spot)
		var g=n.global_transform
		n.reparent(self,false)
		n.global_transform=g
		if not n.has_meta("kind"): n.set_meta("kind",car[3])
		l.kind="parked"
	elif e.kind=="driver":
		l.driver=e.d
		e.d.wreck=true
		l.kind="driver"
	else: l.kind="car"
	l.n=n
	l.h=outline(n)
	var h=l.h
	l.m=weight(h)
	l.b=n.basis.orthonormalized()
	l.up=clampf(h.tall*.36,.3,1.3)
	l.c=n.position+l.b*Vector3(0,l.up,0)
	l.v=v
	l.size=n.scale
	var X=h.wide*2.
	var Y=h.tall
	var Z=h.long
	l.inv=Vector3(12./(Y*Y+Z*Z),12./(X*X+Z*Z),12./(X*X+Y*Y))
	for x in [-1.,1.]:
		var side=x*(h.track if h.track>.2 else h.wide)
		l.points.append(Vector3(side,-l.up,h.axle[0] if h.axle.size() else h.z0*.6))
		l.points.append(Vector3(side,-l.up,h.axle[-1] if h.axle.size() else h.z1*.6))
		l.points.append(Vector3(x*h.wide,h.low-l.up+.1,h.z0))
		l.points.append(Vector3(x*h.wide,h.low-l.up+.1,h.z1))
		l.points.append(Vector3(x*h.wide*.78,h.tall-l.up,h.z0*.35))
		l.points.append(Vector3(x*h.wide*.78,h.tall-l.up,h.z1*.55))
	n.set_meta("L",l)
	loose.append(l)
	if loose.size()>16:
		for q in loose:
			if q.life>12. and q.n.position.distance_to(town.pos)>35.:
				tidy(q)
				break
	return l
func push(l,dv,at):
	# dv: change of speed the blow would give the whole vehicle.
	l.asleep=false
	l.still=0.
	l.v+=dv
	var r=at-l.c
	l.w+=l.b*((l.b.transposed()*r.cross(dv))*l.inv)*.55
	l.w=l.w.limit_length(7.)
func tidy(l):
	loose.erase(l)
	l.n.remove_meta("L")
	match l.kind:
		"parked": l.n.queue_free()
		"driver":
			# The driver comes back later in another car.
			l.driver.wreck=false
			l.driver.on=false
			l.driver.land=""
			l.n.visible=false
			l.n.basis=Basis.IDENTITY
			for k in ["hp","dents","burnt","hull"]: if l.n.has_meta(k): l.n.remove_meta(k)
		"car": mend(l.n)
	fires=fires.filter(func(f): return f[0]!=l.n)
func mend(n):
	# As good as new, back on its wheels.
	for k in ["hp","dents","burnt"]: if n.has_meta(k): n.remove_meta(k)
	paint(n)
	n.basis=Basis(Vector3.UP,n.rotation.y).scaled_local(n.scale)
	n.position.y=town.land_y(n.position)
	fires=fires.filter(func(f): return f[0]!=n)
func corner(l,p,floor_y,normal,grip):
	var r=p-l.c
	var vel=l.v+l.w.cross(r)
	var vn=vel.dot(normal)
	if vn>=0.: return 0.
	var rn=r.cross(normal)
	var j=-(1.+(.22 if vn<-3. else 0.))*vn/(1.+rn.dot(l.b*((l.b.transposed()*rn)*l.inv)))
	l.v+=normal*j
	l.w+=l.b*((l.b.transposed()*rn)*l.inv)*j
	vel=l.v+l.w.cross(r)
	var side=vel-normal*vel.dot(normal)
	var s=side.length()
	if s>.001:
		var t=side/s
		var rt=r.cross(t)
		var f=minf(s/(1.+rt.dot(l.b*((l.b.transposed()*rt)*l.inv))),grip*j)
		l.v-=t*f
		l.w-=l.b*((l.b.transposed()*rt)*l.inv)*f
	return -vn
func simulate(l,dt):
	l.life+=dt
	if l.asleep: return
	var n=l.n
	var steps=maxi(1,ceili(dt/STEP))
	var h=dt/steps
	var before=l.v
	for s in steps:
		l.v.y-=9.8*h
		l.c+=l.v*h
		if l.w.length_squared()>.000001: l.b=(Basis(l.w.normalized(),l.w.length()*h)*l.b).orthonormalized()
		var lift=0.
		var hard=0.
		for i in l.points.size():
			var p=l.c+l.b*l.points[i]
			var y=town.support_soft(p)
			if p.y<y:
				lift=maxf(lift,y-p.y)
				# Tyres roll; bodywork scrapes.
				var g=.62 if i%6<2 else .5
				hard=maxf(hard,corner(l,p,y,Vector3.UP,g))
				if i%6>=2 and l.v.length()>3. and l.scrape<=0. and town.cam.global_position.distance_to(p)<90.:
					l.scrape=.03
					for k in 2: spark(p+Vector3.UP*.04,-l.v*.3+Vector3(rng.randf_range(-2,2),rng.randf_range(1,4),rng.randf_range(-2,2)))
		l.c.y+=lift*.45
		l.w*=1.-h*.5
		if hard>4.5:
			play("crash",l.c,-6.+minf(8.,hard*.6),rng.randf_range(.8,1.1))
			hurt({"n":n,"kind":"loose"},(hard-4.)*4.,l.c-Vector3.UP)
	l.scrape-=dt
	# Walls stop a sliding wreck.
	var flat=Vector3(l.v.x,0,l.v.z)
	if flat.length()>1.:
		var from=l.c
		var hit=town.gore.ray_walls(from,from+flat.normalized()*(l.h.wide+.4)+flat*dt)
		if hit!=null and absf(hit[1].y)<.5:
			var into=l.v.dot(hit[1])
			if into<0.:
				l.v-=hit[1]*into*1.2
				l.w+=Vector3.UP*rng.randf_range(-1,1)*minf(2.,-into*.2)
				if into<-4.:
					play("crash",l.c,2.,.9)
					hurt({"n":n,"kind":"loose"},(-into-3.)*6.,l.c+hit[1]*-l.h.wide)
	n.transform=Transform3D(l.b*Basis.from_scale(l.size),l.c-l.b*Vector3(0,l.up,0))
	# Nobody parks a car on its nose: it tips over the way it leans.
	var stood=l.b.z.y
	if absf(stood)>.45 and l.life<14. and l.v.length()<2.5 and l.points.size()>8:
		l.w+=l.b.x*signf(stood)*dt*4.
		l.still=0.
	if l.v.length()<.35 and l.w.length()<.35:
		l.still+=dt
		if l.still>.7:
			l.asleep=true
			l.v=Vector3.ZERO
			l.w=Vector3.ZERO
	else: l.still=0.
# ---- Damage ----
func strength_of(n):
	var h=outline(n)
	return 2400. if h.heavy>=4. else (45. if h.bike else 100.*maxf(1.,sqrt(weight(h))))
func hurt(e,amount,at,cause=""):
	var n=e.n
	if amount<=0. or n.get_meta("burnt",false): return
	if e.kind=="remote":
		town.net.hurt_car(n,amount,at,cause)
		if amount>6.: dent(n,at,clampf(amount*.0042,.05,.36))
		return
	var hp=n.get_meta("hp",strength_of(n))-amount
	n.set_meta("hp",hp)
	if amount>6.: dent(n,at,clampf(amount*.0042,.05,.36))
	if hp<=0.: destroy(e,cause)
	elif hp<strength_of(n)*.28 and not fires.any(func(f): return f[0]==n):
		# Burning: a few seconds to get out.
		fires.append([n,rng.randf_range(4.5,8.),.7,true])
		if e.kind=="mine": town.note("Your ride is on fire!   F  Get out")
func dent(n,at,deep):
	var local=(n.global_transform.affine_inverse()*at)
	var h=outline(n)
	local.x=clampf(local.x,-h.wide/n.scale.x,h.wide/n.scale.x)
	local.z=clampf(local.z,h.z0/n.scale.z,h.z1/n.scale.z)
	local.y=clampf(local.y,.35,h.tall/n.scale.y*.9)
	var list=n.get_meta("dents",[])
	for d in list:
		if Vector3(d.x,d.y,d.z).distance_to(local)<.7:
			d.w=minf(.5,d.w+deep*.6)
			list[list.find(d)]=d
			n.set_meta("dents",list)
			paint(n)
			return
	list=list.duplicate()
	list.append(Vector4(local.x,local.y,local.z,deep))
	if list.size()>4: list.pop_front()
	n.set_meta("dents",list)
	paint(n)
func paint(n):
	# Hands the damage to the paint and glass of this one vehicle.
	var list=n.get_meta("dents",[])
	var burnt=1. if n.get_meta("burnt",false) else 0.
	for c in n.find_children("*","MeshInstance3D",true,false):
		var wheel=c.get_parent()!=n and not n.has_meta("plane")
		for i in 4: c.set_instance_shader_parameter("dent%d"%i,list[i] if i<list.size() and not wheel else Vector4.ZERO)
		c.set_instance_shader_parameter("burnt",burnt)
func destroy(e,cause=""):
	var n=e.n
	if n.get_meta("burnt",false): return
	n.set_meta("burnt",true)
	n.set_meta("hp",0.)
	var h=outline(n)
	var at=n.position+Vector3.UP*h.tall*.45
	var big=clampf(weight(h),.4,2.6)
	if e.kind=="mine":
		town.thrown_out()
		e={"n":n,"kind":"car","i":town.cars.find(n)}
	var l=loosen(e)
	for i in 3: dent(n,at+Vector3(rng.randf_range(-1,1)*h.wide,rng.randf_range(-.2,.6),rng.randf_range(h.z0,h.z1)*.8),.3)
	paint(n)
	if l!=null:
		push(l,Vector3(rng.randf_range(-1.5,1.5),rng.randf_range(4.,7.)/maxf(.7,sqrt(big)),rng.randf_range(-1.5,1.5)),n.position+n.basis.orthonormalized()*Vector3(rng.randf_range(-.8,.8),0,rng.randf_range(-1.6,1.6)))
	fires=fires.filter(func(f): return f[0]!=n)
	fires.append([n,26.,1.,false])
	explode(at,big,n,cause)
	if town.play.has_method("wrecked"): town.play.wrecked(e)
# ---- Vehicle against vehicle ----
static func contact(pa,ba,ha,pb,bb,hb):
	# Two boxes seen from above. Returns [direction from b to a, depth, where], or null.
	var za=Vector2(ba.z.x,ba.z.z).normalized()
	var zb=Vector2(bb.z.x,bb.z.z).normalized()
	var xa=Vector2(za.y,-za.x)
	var xb=Vector2(zb.y,-zb.x)
	var ca=Vector2(pa.x,pa.z)+za*(ha.z0+ha.z1)*.5
	var cb=Vector2(pb.x,pb.z)+zb*(hb.z0+hb.z1)*.5
	var ea=Vector2(ha.wide,(ha.z1-ha.z0)*.5)
	var eb=Vector2(hb.wide,(hb.z1-hb.z0)*.5)
	var d=ca-cb
	if d.length()>ea.length()+eb.length(): return null
	var best=INF
	var way=Vector2.ZERO
	for axis in [xa,za,xb,zb]:
		var gap=absf(d.dot(axis))
		var room=absf(xa.dot(axis))*ea.x+absf(za.dot(axis))*ea.y+absf(xb.dot(axis))*eb.x+absf(zb.dot(axis))*eb.y-gap
		if room<=0.: return null
		if room<best:
			best=room
			way=axis if d.dot(axis)>=0. else -axis
	var sum=Vector2.ZERO
	var count=0
	for s in [[ca,xa,za,ea,cb,xb,zb,eb],[cb,xb,zb,eb,ca,xa,za,ea]]:
		for i in 4:
			var p=s[0]+s[1]*s[3].x*(1 if i%2 else -1)+s[2]*s[3].y*(1 if i>1 else -1)
			var q=p-s[4]
			if absf(q.dot(s[5]))<=s[7].x+.02 and absf(q.dot(s[6]))<=s[7].y+.02:
				sum+=p
				count+=1
	var at=sum/count if count>0 else (ca+cb)*.5
	return [way,best,at]
func collide(dt):
	# The player's vehicle against everything, then loose bodies against everything.
	if town.ride>=0:
		var n=town.cars[town.ride]
		var h=outline(n)
		var flying=town.types[town.ride]!=0
		var v=town.drv.v if not flying else (town.air_velocity if town.types[town.ride]==1 else town.rotor_velocity)
		for e in around(n.position,h.size+9.):
			if e.kind=="mine": continue
			if e.kind=="parked" and not town.kerbside.has(e.spot): continue
			var hb=outline(e.n)
			var at=place_of(e)
			if n.position.y>at.y+hb.tall*.85 or at.y>n.position.y+h.tall*.85: continue
			var c=contact(n.position,n.basis,h,at,e.n.basis if e.kind!="parked" else Basis(Vector3.UP,town.kerbside[e.spot][1]),hb)
			if c==null: continue
			strike(e,c,n,h,hb,v,flying)
			if town.ride<0: return
	for l in loose.duplicate():
		if l.asleep or l.v.length()<1.2 or not is_instance_valid(l.n): continue
		for e in around(l.n.position,l.h.size+7.):
			if e.n==l.n or e.kind=="mine" or e.kind=="parked" and not town.kerbside.has(e.spot): continue
			var hb=outline(e.n)
			var at=place_of(e)
			if absf(at.y-l.n.position.y)>1.6: continue
			var c=contact(l.n.position,l.b,l.h,at,e.n.basis if e.kind!="parked" else Basis(Vector3.UP,town.kerbside[e.spot][1]),hb)
			if c==null: continue
			var way=Vector3(c[0].x,0,c[0].y)
			var vb=speed_of(e)
			var vn=(l.v-vb).dot(way)
			l.c+=way*c[1]*.5
			if vn>=0.: continue
			var mb=weight(hb)
			var j=-1.12*vn/(1./l.m+1./mb)
			var spot=Vector3(c[2].x,l.c.y,c[2].y)
			push(l,way*j/l.m,spot)
			if j/mb>1.2:
				var o=loosen(e)
				if o!=null: push(o,-way*j/mb,spot)
				crunch(spot,-vn)
				hurt(e,(j/mb-2.)*7.,spot)
				hurt({"n":l.n,"kind":"loose"},(j/l.m-2.)*7.,spot)
func crunch(at,fast):
	play("crash",at,clampf(fast*.75-7.,-10.,8.),rng.randf_range(.86,1.12))
	if fast>9.: play("glass",at,-4.+minf(6.,fast*.2),rng.randf_range(.9,1.1))
	for i in clampi(int(fast*1.6),3,30): spark(at,Vector3(rng.randf_range(-1,1),rng.randf_range(.1,1.),rng.randf_range(-1,1))*rng.randf_range(2.,3.+fast*.35))
	for i in clampi(int(fast*.9),2,18): throw(at,Vector3(rng.randf_range(-1,1),rng.randf_range(.3,1.3),rng.randf_range(-1,1))*rng.randf_range(1.5,2.+fast*.28),Vector3(rng.randf_range(.02,.16),rng.randf_range(.006,.03),rng.randf_range(.02,.12)),[Color(.03,.03,.03),Color(.55,.6,.62),Color(.4,.02,.02)][i%3],.2,.4,rng.randf_range(3.,7.))
	for i in 3: puff(4,at,Vector3(rng.randf_range(-2,2),1.,rng.randf_range(-2,2)),.25,1.1,1.2,Color(.4,.39,.37))
func strike(e,c,n,h,hb,v,flying):
	var way=Vector3(c[0].x,0,c[0].y)
	var vb=speed_of(e)
	var vn=(v-vb).dot(way)
	var ma=weight(h)
	var mb=weight(hb)
	var tank=h.heavy>=4.
	# Nobody stays inside anybody.
	var share=mb/(ma+mb)
	if e.n.get_meta("burnt",false) and tank: share=0.
	town.pos+=way*c[1]*share
	if vn>=-.4:
		if e.n.has_meta("L"): e.n.get_meta("L").c-=way*c[1]*(1.-share)
		return
	var j=-1.14*vn/(1./ma+1./mb)
	var spot=Vector3(c[2].x,n.position.y+.55,c[2].y)
	var da=j/ma
	var db=j/mb
	if flying:
		if -vn>6.:
			crunch(spot,-vn)
			hurt(e,db*9.,spot)
			hurt({"n":n,"kind":"mine"},-vn*12.,spot,"crash")
		return
	town.drv.hit(way*da,spot)
	var fast=-vn
	if db>.7 or tank:
		var o=loosen(e)
		if o!=null: push(o,-way*db+Vector3.UP*minf(2.4,db*.10),spot)
	elif e.kind=="driver": e.d.v*=.4
	if fast>1.6:
		crunch(spot,fast)
		town.gore.kick(clampf(fast*.003,.004,.05))
		shake=minf(.9,shake+fast*.022)
	if tank and fast>.8: hurt(e,60.+fast*30.,spot,"crash")
	else: hurt(e,(db-2.4)*11.5,spot,"crash")
	# Your own car takes less, so one crash is not always the end.
	hurt({"n":n,"kind":"mine"},(da-3.2)*4.6,spot,"crash")
func touching(p,radius=.3):
	# Is somebody on foot inside a vehicle here?
	for q in close:
		if not is_instance_valid(q[0]): continue
		var n=q[0]
		var h=q[1]
		var d=p-n.position
		if d.y>h.tall*.92 or d.y<-1.7: continue
		var z=Vector2(n.basis.z.x,n.basis.z.z).normalized()
		var f=Vector2(d.x,d.z)
		var a=f.dot(z)
		if a>h.z0-radius and a<h.z1+radius and absf(f.dot(Vector2(z.y,-z.x)))<h.wide*.96+radius: return true
	return false
func shot_vehicle(from,dir,far):
	# First vehicle on the line of fire: [distance, entry, where, normal], or null.
	var best=null
	var reach=far
	for e in around(from+dir*minf(far,45.),minf(far,45.)+9.):
		if e.kind=="mine": continue
		var h=outline(e.n)
		var g=e.n.global_transform.orthonormalized()
		var o=g.affine_inverse()*from
		var r=g.basis.transposed()*dir
		for part in [AABB(Vector3(-h.wide,h.low*.6,h.z0),Vector3(h.wide*2.,maxf(.3,minf(h.nose*1.05,h.tall)-h.low*.6),h.long)),AABB(Vector3(-h.wide*.82,h.nose*.8,h.z0*.38),Vector3(h.wide*1.64,maxf(.1,h.tall-h.nose*.8),h.z1*.72-h.z0*.38))]:
			var hit=part.intersects_ray(o,r)
			if hit==null: continue
			var d=o.distance_to(hit)
			if d>=reach: continue
			reach=d
			var q=(hit-part.get_center())/(part.size*.5)
			var nn=Vector3.ZERO
			var axis=q.abs().max_axis_index()
			nn[axis]=signf(q[axis])
			best=[d,e,g*hit,g.basis*nn]
	return best
# ---- Every frame ----
func burn(dt):
	for f in fires.duplicate():
		if not is_instance_valid(f[0]):
			fires.erase(f)
			continue
		f[1]-=dt
		var n=f[0]
		var far=n.position.distance_to(town.cam.global_position)
		if far<260. and rng.randf()<dt*(34. if far<90. else 14.)*f[2]:
			var h=outline(n)
			var at=n.global_transform*Vector3(rng.randf_range(-.5,.5)*h.wide/n.scale.x,h.nose*.8/n.scale.y,(h.z0*.55 if f[3] else rng.randf_range(h.z0,h.z1)*.7)/n.scale.z)
			puff(1,at,Vector3(rng.randf_range(-.4,.4),rng.randf_range(1.,2.4),rng.randf_range(-.4,.4)),.22,rng.randf_range(.4,.9)*f[2],rng.randf_range(.4,.8),Color.WHITE,0.,1.8)
			if rng.randf()<.55: puff(0,at+Vector3.UP*.7,Vector3(rng.randf_range(-.4,.4),2.4,rng.randf_range(-.4,.4)),.35,rng.randf_range(1.6,3.),rng.randf_range(2.4,4.5),Color(.05,.05,.052),.25,1.5)
		if f[1]<=0.:
			fires.erase(f)
			if f[3]:
				var e={"n":n,"kind":"loose"}
				for q in around(n.position,2.): if q.n==n: e=q
				hurt(e,9999.,n.position)
	var warm=0.
	for f in fires: warm=maxf(warm,clampf(1.-f[0].position.distance_to(town.cam.global_position)/45.,0.,1.))
	hold("fire",warm*.5)
func update(dt):
	close=[]
	if town.room==null and town.ride<0:
		for e in around(town.pos,11.): close.append([e.n if e.kind!="parked" else e.n,outline(e.n)])
	if town.room==null: collide(dt)
	for l in loose.duplicate():
		if not is_instance_valid(l.n):
			loose.erase(l)
			continue
		simulate(l,dt)
		var far=l.n.position.distance_to(town.pos)
		if l.life>45. and far>95. or far>420.: tidy(l)
	burn(dt)
	for q in lights:
		if q[1]<=0.: continue
		q[1]-=dt
		q[0].light_energy=maxf(0.,q[1]*q[2])
		if q[1]<=0.: q[0].visible=false
	draw_cards(dt)
	draw_bits(dt)
	run_loops(dt)
	shake=maxf(0.,shake-dt*(1.1+shake*1.6))
	shake_t+=dt
func rattle(cam):
	# Camera shake from blasts and crashes.
	if shake<.004: return
	var k=shake*shake*.055+shake*.012
	cam.rotation+=Vector3(sin(shake_t*47.)+sin(shake_t*31.+1.),sin(shake_t*39.+2.)+sin(shake_t*53.),sin(shake_t*43.+4.))*k
func reset():
	for l in loose.duplicate(): tidy(l)
	fires.clear()
	card.clear()
	bit.clear()
	for i in MARKS: marks.multimesh.set_instance_transform(i,nowhere())
