extends RefCounted
# How cars, motorcycles, lorries and the tank move: tyre grip, weight on springs, gears, skids, jumps and the tank's gun.
const G=9.8
var town
var v=Vector3.ZERO
var r=0.
var steer=0.
var vy=0.
var ride=-1
var told=0.
var at=Vector3.INF
var air=false
var throttle=0.
var soaked=false
var splashed=false
# Body on its springs: pitch, roll, height and their speeds
var body=Vector3.ZERO
var body_v=Vector3.ZERO
var lean=Vector2.ZERO
var slip=0.
var spin=0.
var gear=0
var revs=.15
var ground_was=0.
var tilt_bike=0.
var marks={}
var smoke=0.
var cam_yaw=0.
var cam_far=0.
var fov=85.
var turret=0.
var barrel=0.
var load_t=0.
var bump_t=0.
var passing=[]
const ENGINES={"four":[1500.,800.,6400.],"six":[1700.,750.,6500.],"eight":[1250.,650.,5800.],"ten":[3200.,1000.,8600.],"bike":[2600.,1200.,10500.],"dirt":[3400.,1500.,9200.],"diesel":[900.,560.,2300.],"tank":[700.,600.,2100.],"electric":[3000.,300.,12000.]}
const GEARS=[.17,.31,.47,.66,.86,1.06]
func setup(owner):
	town=owner
	for i in 4:
		var a=AudioStreamPlayer3D.new()
		town.add_child(a)
		a.bus="Engines"
		a.unit_size=7.
		a.max_distance=120.
		a.volume_db=-6.
		passing.append([a,null])
func info(n):
	# What this vehicle is like to drive.
	if n.has_meta("drive"): return n.get_meta("drive")
	var h=town.gore.hull(n)
	var i=n.get_meta("catalog",-1)
	var fam=town.fleet[i][1] if i>=0 else ""
	var name1=town.fleet[i][0] if i>=0 else ""
	var kind=n.get_meta("base","")
	var quick=n.get_meta("quick","")
	var top=n.get_meta("top",42.)
	var d={"pull":4.6,"grip":.98,"brake":9.2,"top":top,"soft":1.,"engine":"four","bike":false,"tank":fam=="tank","long":h.long,"front":-1.45,"back":1.4,"drift":.92}
	if h.axle.size(): d.merge({"front":h.axle[0],"back":h.axle[-1]},true)
	if d.back-d.front<.9: d.merge({"front":h.z0*.6,"back":h.z1*.6},true)
	if kind in ["suv","wagon"]: d.merge({"engine":"six","soft":1.35,"grip":.90},true)
	if kind in ["pickup","van"]: d.merge({"engine":"eight","soft":1.5,"grip":.84,"pull":4.2},true)
	if kind=="muscle": d.merge({"engine":"eight","pull":7.,"drift":.82},true)
	if kind=="coupe": d.merge({"engine":"six","pull":6.6,"grip":1.08,"soft":.7},true)
	if kind=="mid": d.merge({"engine":"ten","pull":9.,"grip":1.25,"soft":.5},true)
	if quick=="sport": d.pull=maxf(d.pull,7.2)
	if quick=="electric" or town.fleet[i][0].contains("EV") if i>=0 else false: d.merge({"engine":"electric","pull":7.4},true)
	if n.has_meta("vic"): d.merge({"engine":"eight","pull":5.2,"soft":1.35,"grip":.93,"drift":.84},true)
	if kind=="bus" or h.heavy>=3.: d.merge({"engine":"diesel","pull":2.0,"grip":.72,"brake":6.4,"soft":1.7,"top":minf(top,31.)},true)
	if h.bike:
		d.merge({"engine":"bike","pull":8.2,"grip":1.12,"soft":.9,"bike":fam!="quad"},true)
		if n.has_meta("engine"): d.engine=n.get_meta("engine")
		elif fam=="quad" or ["Dirt","Trail","Enduro","Motocross","Trials","Pit"].any(func(w): return name1.contains(w)): d.engine="dirt"
	if n.has_meta("engine"): d.engine=n.get_meta("engine")
	if d.engine=="electric": d.pull=maxf(d.pull,7.)
	if n.has_meta("pull"): d.pull=n.get_meta("pull")
	if d.tank: d.merge({"engine":"tank","pull":2.3,"top":15.5,"brake":6.,"grip":1.05,"soft":1.8},true)
	n.set_meta("drive",d)
	return d
func forward(): return Vector3(-sin(town.yaw),0,-cos(town.yaw))
func start(n):
	ride=town.ride
	var f=forward()
	v=f*town.speed
	r=0.
	steer=0.
	vy=0.
	air=false
	body=Vector3.ZERO
	body_v=Vector3.ZERO
	lean=Vector2(n.rotation.x,n.rotation.z)
	ground_was=town.support(town.pos)
	cam_yaw=town.yaw
	marks={}
	tilt_bike=0.
	turret=0.
	if n.has_meta("wheels"):
		for w in n.get_meta("wheels"):
			if not w[0].has_meta("rest"): w[0].set_meta("rest",w[0].position)
func hit(dv,where):
	v+=Vector3(dv.x,0,dv.z)
	var d=where-town.pos
	r=clampf(r+(d.z*dv.x-d.x*dv.z)*.32,-3.4,3.4)
	var f=forward()
	body_v.x+=dv.dot(f)*.16
	body_v.y+=dv.dot(Vector3(-f.z,0,f.x))*.16
	town.speed=v.dot(f)
	told=town.speed
func tyre(a,mu):
	# Grip rises with slip, peaks near nine degrees, then falls away slowly.
	return mu*sin(1.52*atan(8.5*a))
func on_road():
	var c=town.chunks.get(town.tile_coord(town.pos))
	if c==null: return true
	var q=town.pos-town.relative(c[0].base)
	return c[0].road(Vector2(q.x,q.z))
func wall(p,yaw1,h):
	# Does the outline of the vehicle touch something solid here?
	var f=Vector3(-sin(yaw1),0,-cos(yaw1))
	var side1=Vector3(-f.z,0,f.x)
	var rows=maxi(2,ceili(h.long/2.1))
	for i in rows+1:
		var z=lerpf(h.z0,h.z1,i/float(rows))
		for x in ([-1.,1.] if i>0 and i<rows else [-1.,0.,1.]):
			var q=p-f*z+side1*x*h.wide*.9
			# On a slope the ground under a bumper is higher than under the middle.
			var rise=town.land_y(q)-p.y
			if rise>0. and rise<.9: q.y+=rise
			if town.solid_at(q,.10) or town.thin_hit(q,.08): return q
	return null
var held=0.
var anchor=Vector3.INF
var tried=0
func carried(h):
	# The height the wheels stand at. A hole smaller than the vehicle is bridged by the other wheels.
	var p=town.pos
	var y=town.support(p)
	if air or h.axle.is_empty(): return y
	var f=forward()
	var side1=Vector3(-f.z,0,f.x)*maxf(.05,h.track)
	var ends=[]
	for z in [h.axle[0],h.axle[-1]]:
		var q=p-f*z+Vector3.UP*.35
		ends.append(maxf(town.support(q-side1),town.support(q+side1)))
	var mid=(ends[0]+ends[1])*.5
	return mid if mid>y+.12 and mid<p.y+1.3 else y
func unstick(dt,gas,h):
	# Pushing the pedal and going nowhere: wedged in a wall, a pit or the road. Put it back on open ground.
	if anchor==Vector3.INF or anchor.distance_to(town.pos)>.8:
		anchor=town.pos
		held=0.
		tried=0
	if absf(gas)<.3 or v.length()>1.5: return false
	held+=dt
	tried|=1 if gas>0. else 2
	if held<1.1: return false
	var pit=town.pos.y<town.land_y(town.pos)-.35
	if not pit and tried<3 and wall(town.pos,town.yaw,h)==null: return false
	held=0.
	tried=0
	return rescue(h)
func rescue(h):
	var from=town.pos
	for r1 in [0.,1.,2.,3.,4.5,6.,8.,11.,15.,20.,28.]:
		for k in (1 if r1==0. else 12):
			var q=from+Vector3(cos(k*TAU/12.),0,sin(k*TAU/12.))*r1
			q.y=maxf(town.land_y(q),town.road_y(q,from.y+3.))
			if town.mine!=null and town.mine.open.has(town.mine.cell(q-Vector3.UP*.4)): continue
			if absf(q.y-from.y)>9. or town.swim.depth(q)>.6 or town.support(q+Vector3.UP*.2)<q.y-.4: continue
			for turn1 in [0.,PI*.5]:
				if wall(q+Vector3.UP*.1,town.yaw+turn1,h)!=null: continue
				town.pos=q+Vector3.UP*.05
				town.yaw+=turn1
				v=Vector3.ZERO
				town.speed=0.
				told=0.
				r=0.
				vy=0.
				at=town.pos
				anchor=town.pos
				ground_was=q.y
				town.cars[town.ride].position=town.pos
				town.note("Back on open ground")
				return true
	return false
func step(dt):
	var n=town.cars[town.ride]
	if ride!=town.ride or at==Vector3.INF or at.distance_to(town.pos)>12.: start(n)
	elif absf(told-town.speed)>.001:
		# Something else braked or stopped us.
		var f=forward()
		v+=f*(town.speed-v.dot(f))
		if town.speed==0.: v=Vector3.ZERO
	var h=town.gore.hull(n)
	var d=info(n)
	var key=not town.edit.visible and town.page==""
	var gas=town.Keys.axis("car","ahead","back") if key else 0.
	var turn=town.Keys.axis("car","left","right") if key else 0.
	var hand=key and town.Keys.held("car","jump")
	throttle=lerpf(throttle,maxf(0.,gas) if town.speed>-.5 else absf(gas),1.-exp(-dt*9.))
	var wet=town.life.wet if "wet" in town.life else 0.
	var road1=on_road()
	var mu=d.grip*(1. if road1 else .74)*lerpf(1.,.80,clampf(wet,0.,1.))
	# Water drags at the car, and drowns the engine once it is over the bonnet.
	var deep=town.swim.depth()
	if deep>.15:
		v*=exp(-dt*clampf(deep,0.,2.)*1.5)
		if deep>1.05:
			if not soaked:
				soaked=true
				town.note("Engine flooded   •   Press "+town.Keys.cap("car","use")+" to get out")
			gas=0.
			throttle=0.
		if not splashed and v.length()>2.: town.swim.splash(town.pos,minf(12.,v.length()))
		splashed=true
	else:
		splashed=false
		soaked=false
	var before=v
	var a=absf(d.front)
	var b=absf(d.back)
	var L=a+b
	var count=clampi(ceili(dt*240.),2,14)
	var s=dt/count
	slip=0.
	for i in count:
		var f=forward()
		var left=Vector3(f.z,0,-f.x)
		var u=v.dot(f)
		var q=v.dot(left)
		if air:
			town.yaw+=r*s
			town.pos+=Vector3(v.x,0,v.z)*0.
			continue
		var fast=absf(u)
		if d.tank:
			# Tracks: it turns on the spot, slowly, and never drifts.
			var want=turn*lerpf(.72,.34,clampf(fast/d.top,0.,1.))
			r=move_toward(r,want,s*1.5)
			q*=exp(-s*7.)
			var go=gas*d.pull*(1.-clampf(fast/(d.top if gas>0. else 6.),0.,1.)) if gas!=0. and gas*u>=-.2 else (gas*d.brake if gas!=0. else -signf(u)*minf(fast/s,1.7))
			if hand: go=-signf(u)*minf(fast/s,d.brake)
			u+=go*s
			v=f*u+left*q
			town.yaw+=r*s
			continue
		# The faster you go, the less the wheels need to turn.
		var limit=minf(.60,atan(L*mu*G*1.05/maxf(1.,u*u))+.075)
		var goal=turn*limit
		if fast>5. and not d.bike:
			# The driver catches a slide by letting the wheels point where the car is going.
			goal+=clampf(atan2(q,fast)*signf(u),-.5,.5)*(.75 if turn==0. else .38)
		steer=move_toward(steer,clampf(goal,-.62,.62),s*(3.2 if absf(goal)>absf(steer) else 5.4)*lerpf(1.,.55,clampf(fast/45.,0.,1.)))
		# Engine and brakes
		var drag=d.pull*.28/(d.top*d.top)
		var push=0.
		var braking=0.
		if gas>0.:
			if u<-.4: braking=d.brake
			else: push=d.pull*gas*minf(1.,.28*d.top/maxf(.1,fast))
		elif gas<0.:
			if u>.6: braking=d.brake
			else: push=-d.pull*.62*(1.-clampf(fast/(9. if not d.bike else 3.),0.,1.))
		var hold=.35+drag*u*u*(1. if fast<d.top else 3.)
		if gas==0.: hold+=.75
		if d.bike:
			# Two wheels lean instead of sliding.
			if hand: braking=maxf(braking,d.brake*.6)
			var turn_max=mu*G/maxf(3.,fast)
			var want=clampf(u*tan(steer)/L,-turn_max,turn_max)
			r=lerpf(r,want,1.-exp(-s*9.))
			var skid=5.5 if not (hand and turn!=0.) else 1.6
			q*=exp(-s*skid)
			u+=push*s
			u=move_toward(u,0.,(hold+braking)*s)
			v=f*u+left*q
			slip=maxf(slip,absf(q)*.12+(.35 if hand and fast>4. else 0.))
			town.yaw+=r*s
			continue
		var fz_f=G*b/L
		var fz_r=G*a/L
		var af=atan2(q+a*r,maxf(1.5,fast))-steer*signf(u if fast>.3 else 1.)
		var ar=atan2(q-b*r,maxf(1.5,fast))
		var grip_r=mu*d.drift*1.10
		if hand: grip_r*=.42
		# Hard acceleration uses up some of the rear grip.
		elif push>0.: grip_r*=sqrt(maxf(.25,1.-pow(minf(1.,push/(mu*G)),2.)*.8))
		var ff=-tyre(af,mu*1.02)*fz_f
		var fr=-tyre(ar,grip_r)*fz_r
		var accel=push
		var stop=hold+minf(braking,mu*G)+(mu*3.4 if hand else 0.)
		var side2=(ff*cos(steer)+fr)
		var twist=(a*ff*cos(steer)-b*fr)/(a*b*1.12)
		# Crawling: the wheels simply roll where they point.
		var slow=1.-smoothstep(1.5,5.,fast)
		r+=twist*s*(1.-slow)
		r=lerpf(r,u*tan(steer)/L,1.-exp(-s*26.*slow))
		q+=side2*s*(1.-slow)
		q*=exp(-s*22.*slow)
		u+=accel*s
		u=move_toward(u,0.,stop*s)
		v=f*u+left*q
		slip=maxf(slip,maxf(absf(ar)-.13,0.)*clampf(fast/8.,0.,1.)+(.30 if hand and fast>3. else 0.)+maxf(0.,absf(af)-.17)*.7*clampf(fast/8.,0.,1.)+(maxf(0.,push/(mu*G)-.72)*1.3 if fast<7. else 0.))
		r*=1.-s*.35
		town.yaw+=r*s
	var f=forward()
	# Moving, and stopping at walls
	var was=town.pos
	var move=Vector3(v.x,0,v.z)*dt
	var yaw0=town.yaw-r*dt
	var next=was+move
	var touch=wall(next,town.yaw,h)
	if touch!=null and wall(was,yaw0,h)==null:
		var share=null
		var mid=was+Vector3.UP*.7
		var way=(touch-was)
		way.y=0.
		var got=town.gore.ray_walls(mid,mid+way+way.normalized()*.9+move)
		var normal=got[1] if got!=null and absf(got[1].y)<.5 else -(v.normalized() if v.length()>.1 else way.normalized())
		normal=Vector3(normal.x,0,normal.z).normalized()
		var into=v.dot(normal)
		if into<0.:
			var spot=touch+Vector3.UP*.6
			var hard=-into
			v-=normal*into*(1.14 if hard<16. else 1.22)
			var arm=touch-was
			r=clampf(r+(arm.z*normal.x-arm.x*normal.z)*hard*.10,-3.,3.)
			body_v.x+=normal.dot(f)*hard*.12
			body_v.y+=normal.dot(Vector3(-f.z,0,f.x))*hard*.10
			if hard>1.8:
				town.action1.crunch(spot,hard)
				town.action1.shake=minf(1.,town.action1.shake+hard*.022)
				if town.mine!=null and hard>(5. if not d.tank else 1.): town.mine.ram(touch+Vector3.UP*.8,-normal,hard*(2.4 if d.tank else 1.))
			if hard>4. and not d.tank: town.action1.hurt({"n":n,"kind":"mine"},(hard-4.)*4.4,spot,"crash")
			if town.ride<0: return
		town.yaw=yaw0
		# Slide along it if there is room.
		var along=Vector3(v.x,0,v.z)*dt
		next=was+along if wall(was+along,yaw0,h)==null else was
	town.pos.x=next.x
	town.pos.z=next.z
	# Up and down: over crests the car leaves the ground.
	var y=carried(h)
	if unstick(dt,gas,h): return
	var fall=vy-G*dt
	var free=town.pos.y+fall*dt
	if free>y+(.05 if air else .16) and (air or v.length()>6. or town.pos.y-y>.5):
		air=true
		vy=fall
		town.pos.y=free
	else:
		var down=vy
		if air and down<-2.:
			body_v.z+=down*.55
			body_v.x+=randf_range(-.3,.3)
			town.action1.shake=minf(.8,town.action1.shake-down*.03)
			town.action1.play("crash",town.pos,-16.+minf(16.,-down),.62)
			for i in 4: town.action1.puff(4,town.pos+Vector3(randf_range(-1,1),.1,randf_range(-1.6,1.6)),Vector3(randf_range(-1,1),.6,randf_range(-1,1)),.2,1.2,1.,Color(.4,.37,.33))
			if down<-9.: town.action1.hurt({"n":n,"kind":"mine"},(-down-9.)*7.,town.pos,"crash")
			if town.ride<0: return
		air=false
		# Settle on the ground, and remember how fast it was rising.
		var rise=(y-ground_was)/maxf(dt,.001)
		if town.pos.y>y+.02: town.pos.y=maxf(y,town.pos.y-dt*maxf(6.,v.length()*.9))
		else: town.pos.y=y
		body_v.z-=clampf(rise-vy,-6.,6.)*.10
		# Never thrown up faster than a slope could.
		vy=clampf(rise,-14.,minf(14.,v.length()*.7))
	ground_was=y
	pose(n,d,h,(v-before)/maxf(dt,.001),dt,road1)
	town.speed=v.dot(f)
	told=town.speed
	at=town.pos
	if d.tank: gun(n,dt,key)
	effects(n,d,h,dt,road1)
func pose(n,d,h,acc,dt,road1):
	# The body leans on its springs while the wheels stay down.
	var f=forward()
	var right=Vector3(-f.z,0,f.x)
	town.traffic1.seat(n,town.pos,town.yaw)
	if not air: lean=lean.lerp(Vector2(n.rotation.x,n.rotation.z),1.-exp(-dt*11.))
	acc=acc.limit_length(16.)
	var ax=acc.dot(f)
	var ay=acc.dot(right)
	var soft=d.soft
	bump_t+=v.length()*dt
	var rough=(.0045 if road1 else .030)*clampf(v.length()/9.,0.,1.4)*(.6+.4*soft)
	var shiver=Vector3(sin(bump_t*1.31)+sin(bump_t*2.9),sin(bump_t*1.7+1.)+sin(bump_t*3.7),sin(bump_t*2.3+2.)+sin(bump_t*4.9))*rough
	var goal=Vector3(ax*.0062*soft,-ay*.0098*soft,0.)
	if d.bike:
		var want=atan(v.dot(f)*r/G)*1.02
		tilt_bike=lerpf(tilt_bike,clampf(want,-.95,.95),1.-exp(-dt*7.5))
		goal=Vector3(ax*.010,0,0)
	var stiff=Vector3(74.,64.,120.)/sqrt(soft)
	var damp=Vector3(8.2,7.6,11.)
	for i in 3:
		var hh=dt/3.
		body_v+=(stiff*(goal-body)-damp*body_v)*hh+shiver*stiff*hh*Vector3(.5,.6,1.3)
		body+=body_v*hh
	body=body.clamp(Vector3(-.13,-.14,-.16)*(1.+.3*soft),Vector3(.13,.14,.12)*(1.+.3*soft))
	# A coasting motorcycle at a standstill rests on its stand.
	var roll=lean.y+body.y+(tilt_bike if d.bike else 0.)
	var slope=Basis.from_euler(Vector3(lean.x,town.yaw,lean.y))
	var over=Basis.from_euler(Vector3(body.x,0.,body.y+(tilt_bike if d.bike else 0.)))
	var scale1=n.scale
	n.basis=(slope*over).scaled_local(scale1)
	var lift=body.z*.55
	n.position=town.pos+Vector3.UP*lift
	if d.bike: n.position-=slope.x*sin(tilt_bike)*0.
	var u=v.dot(f)
	if n.has_meta("wheels"):
		var back=over.inverse()
		var hold=town.Keys.held("car","jump") and town.page==""
		for w in n.get_meta("wheels"):
			var rest=w[0].get_meta("rest",w[0].position)
			if not d.bike:
				var j=int(w[3])*2+(0 if rest.x<0. else 1)
				var hop=sin(bump_t*(2.1+j*.37)+j*1.9)*rough*.8-(.06 if air else 0.)
				w[0].position=back*(rest+Vector3(0,hop-lift/scale1.y,0))
			var roll1=u*dt/w[2]
			if w[3]==1 and hold and absf(u)>2.: roll1=0.
			elif w[3]==1 and slip>.05 and throttle>.4 and u>-.1: roll1+=throttle*slip*dt*60.
			w[1].rotation.x=fposmod(w[1].rotation.x-roll1,TAU)
			if w[3]==0: w[0].rotation.y=lerp_angle(w[0].rotation.y,steer,1.-exp(-dt*18.))
	if n.has_meta("steer"): n.get_meta("steer").rotation.y=lerp_angle(n.get_meta("steer").rotation.y,steer*.8,1.-exp(-dt*14.))
	if n.has_meta("steering"): n.get_meta("steering").rotation.z=steer*4.
func effects(n,d,h,dt,road1):
	var act=town.action1
	var fast=v.length()
	var loud=clampf(slip*3.2,0.,1.)*clampf(fast/5.,.25,1.) if not air else 0.
	act.hold("skid",(loud*.75 if road1 else 0.) if not d.tank else 0.,.78+minf(.4,fast*.010))
	act.hold("roll",clampf(fast/36.,0.,1.)*(.30 if road1 else .62) if not air else 0.,.65+fast*.013)
	# Rubber on the road, and smoke from it
	smoke-=dt
	var f=forward()
	var right=Vector3(-f.z,0,f.x)
	var track=h.track if h.track>.2 else 0.
	for i in 2:
		var p=town.pos-f*h.axle[-1]+right*track*(i*2-1)
		if d.bike and i==1: break
		if loud>.22 and not d.tank:
			p.y=town.support(p+Vector3.UP*.3)
			if smoke<=0.: act.puff(4 if not road1 else 0,p+Vector3.UP*.12,v*.12+Vector3(randf_range(-.5,.5),.5,randf_range(-.5,.5)),.16,randf_range(1.,1.9),randf_range(.7,1.5),(Color(.72,.72,.74)*.8 if road1 else Color(.34,.27,.19)),0.,.35)
			if marks.has(i) and marks[i].distance_to(p)>.42:
				if marks[i].distance_to(p)<4.: act.mark((p+marks[i])*.5,town.gore.slope_at(p),.115 if not d.bike else .075,2,p-marks[i],p.distance_to(marks[i])*.54,clampf(loud*1.1,.2,.9) if road1 else .4)
				marks[i]=p
			elif not marks.has(i): marks[i]=p
		else: marks.erase(i)
	if smoke<=0.: smoke=.035
	if not road1 and fast>7. and randf()<dt*fast*.5 and not air: act.puff(4,town.pos-f*h.z1+right*randf_range(-.7,.7)+Vector3.UP*.1,Vector3(randf_range(-.6,.6),.7,randf_range(-.6,.6)),.18,1.5,1.3,Color(.36,.29,.21))
	if d.tank and fast>1. and randf()<dt*16.: act.puff(4,town.pos-f*h.z1*.95+right*randf_range(-1.6,1.6)+Vector3.UP*.15,Vector3(0,.6,0),.25,1.7,1.7,Color(.38,.33,.27))
	# Gears
	var u=absf(v.dot(f))
	var e=ENGINES[d.engine]
	var want=0.
	if d.engine=="electric": want=clampf(u/d.top,0.,1.)
	else:
		var gears=GEARS
		while gear<gears.size()-1 and u/d.top>gears[gear]*.93: gear+=1
		while gear>0 and u/d.top<gears[gear-1]*.70: gear-=1
		want=clampf(u/(d.top*gears[gear]),0.,1.05)
		if u<3.: want=maxf(want,throttle*.42)
		want=maxf(want,minf(1.,slip*throttle*1.3))
	revs=lerpf(revs,want,1.-exp(-dt*(9. if want>revs else 6.)))
func engine_sound():
	# [clip, pitch, loudness in dB] for the vehicle being driven.
	if town.ride<0: return null
	var d=info(town.cars[town.ride])
	var e=ENGINES[d.engine]
	var turns=lerpf(e[1],e[2],revs)
	var loud=-15.+9.*throttle+6.*revs
	if d.engine=="electric": loud=-32.+16.*revs+5.*throttle
	return ["eng_"+d.engine,turns/e[0],loud]
func view(cam,h):
	# The chase camera: it follows where the car goes, not where the nose points.
	var n=town.cars[town.ride]
	var dt=town.get_process_delta_time()
	var u=v.length()
	var goal=town.yaw
	if u>6. and v.dot(forward())>2.:
		var way=atan2(-v.x,-v.z)
		goal=town.yaw+clampf(wrapf(way-town.yaw,-PI,PI),-.6,.6)*.55
	cam_yaw=lerp_angle(cam_yaw,goal,1.-exp(-dt*lerpf(4.,7.5,clampf(u/30.,0.,1.))))
	var length=clampf(3.2+h.long*.80,4.6,20.)
	cam_far=lerpf(cam_far,clampf(u*.035,0.,1.7),1.-exp(-dt*2.5))
	length+=cam_far
	var up=clampf(length*.27,1.55,5.6)
	var eyes=clampf(h.tall*.72,.95,2.3)
	if info(n).tank: up+=.9
	cam.rotation=Vector3(clampf(town.pitch,-1.2,.35),cam_yaw+town.look,0)
	var pivot=town.pos+Vector3.UP*eyes
	cam.position=pivot+cam.basis.z*length+Vector3.UP*(up-eyes)
	cam.position.y=maxf(cam.position.y,town.land_y(cam.position)+.45)
	cam.look_at(pivot+Vector3.UP*.35)
	fov=lerpf(fov,72.+clampf(u*.30,0.,17.),1.-exp(-dt*3.))
func gun(n,dt,key):
	# The turret follows the view; left click fires.
	load_t-=dt
	var look1=town.look if town.third else town.look
	turret=lerp_angle(turret,look1,1.-exp(-dt*3.4)) if absf(wrapf(look1-turret,-PI,PI))<.02 else turret+clampf(wrapf(look1-turret,-PI,PI),-dt*1.25,dt*1.25)
	barrel=move_toward(barrel,clampf(town.pitch+.10,-.09,.35),dt*.5)
	var t=n.get_meta("turret") if n.has_meta("turret") else null
	if t!=null:
		t.rotation.y=turret
		if n.has_meta("barrel"):
			var g=n.get_meta("barrel")
			g.rotation.x=barrel
			g.position.z=g.get_meta("z")+.42*maxf(0.,load_t-2.0)*2.
	if key and load_t<=0. and town.input_delay<=0. and town.Keys.held("car","fire"): shell(n)
func muzzle(n):
	var b=n.global_basis.orthonormalized()*Basis(Vector3.UP,turret)
	var dir=(b*Basis(Vector3.RIGHT,barrel))*Vector3.FORWARD
	return [n.global_position+b*Vector3(0,1.78,0)+dir*5.6,dir]
var shells=[]
func shell(n):
	load_t=2.4
	var m=muzzle(n)
	var act=town.action1
	act.play("cannon",null,2.,randf_range(.95,1.04))
	act.shake=minf(1.4,act.shake+.75)
	act.light(m[0],22.,34.,.16)
	act.puff(2,m[0],Vector3.ZERO,4.6,2.,.09,Color(1.,.72,.4))
	for i in 9: act.puff(1,m[0]+m[1]*i*.22,m[1]*randf_range(4.,16.)+Vector3(randf_range(-2,2),randf_range(-1,2),randf_range(-2,2)),.35,randf_range(.7,1.5),randf_range(.12,.28),Color.WHITE)
	for i in 14: act.puff(0,m[0]+m[1]*randf_range(0,1.5),m[1]*randf_range(2.,13.)+Vector3(randf_range(-2.4,2.4),randf_range(0,1.6),randf_range(-2.4,2.4)),.4,randf_range(1.6,3.2),randf_range(1.2,2.8),Color(.42,.40,.38),.3,.5)
	var under=Vector3(m[0].x,town.land_y(m[0]),m[0].z)
	for i in 10:
		var a=TAU*i/10.
		act.puff(4,under+Vector3(cos(a),.1,sin(a)),Vector3(cos(a),.1,sin(a))*8.,.4,2.4,1.3,Color(.42,.37,.31))
	# The whole tank rocks back.
	v-=Vector3(m[1].x,0,m[1].z)*.9
	var f=forward()
	body_v.x+=.75*m[1].dot(f)
	body_v.y+=.55*m[1].dot(Vector3(-f.z,0,f.x))
	shells.append([m[0],m[1]*310.,0.])
	town.gore.scare(town.pos,60.)
func fly_shells(dt):
	for q in shells.duplicate():
		q[2]+=dt
		var dir=q[1].normalized()
		var far=q[1].length()*dt
		var got=town.arms.first_hit(q[0],dir,far)
		town.action1.puff(3,q[0],q[1],.03,0.,.03)
		if randf()<.7: town.action1.puff(0,q[0],Vector3.UP*.2,.10,.5,.5,Color(.5,.5,.5))
		var struck=-1.
		for e in town.gore.crowd():
			var c=e[0].position+Vector3.UP
			var t=(c-q[0]).dot(dir)
			if t>0. and t<got.far and (q[0]+dir*t).distance_to(c)<.8: struck=t
		if got.what!="" or struck>=0. or q[2]>5.:
			shells.erase(q)
			if got.what=="" and struck<0.: continue
			var at1=got.at if struck<0. else q[0]+dir*struck
			if got.e!=null: town.action1.hurt(got.e,900.,at1)
			town.action1.explode(at1+got.normal*.25,1.9)
			town.arms.marker(got.e!=null)
			continue
		q[0]+=q[1]*dt
		q[1].y-=G*dt
func traffic_sound(dt):
	# The four nearest moving cars can be heard passing.
	var list=[]
	if town.room==null and town.page=="" and not town.muted:
		for d in town.traffic1.drivers:
			if d.on and d.v>.5:
				var far=d.n.position.distance_squared_to(town.cam.global_position)
				if far<6400.: list.append([far,d])
	list.sort_custom(func(x,y): return x[0]<y[0])
	list.resize(mini(4,list.size()))
	var keep=list.map(func(q): return q[1])
	for q in passing:
		if q[1]!=null and q[1] not in keep: q[1]=null
	for d in keep:
		if passing.any(func(q): return is_same(q[1],d)): continue
		for q in passing:
			if q[1]==null:
				q[1]=d
				break
	for q in passing:
		var a=q[0]
		if q[1]==null:
			if a.playing: a.stop()
			continue
		var d=q[1]
		if not a.playing:
			if a.stream==null:
				a.stream=town.action1.clip("roll").duplicate()
				a.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
				a.stream.loop_end=roundi(a.stream.get_length()*a.stream.mix_rate)
			a.play(randf()*a.stream.get_length()*.8)
		a.position=d.n.position+Vector3.UP*.5
		a.volume_db=-14.+minf(12.,d.v*.7)
		a.pitch_scale=.62+d.v*.022
func stop():
	for q in passing:
		q[0].stop()
		q[0].stream=null
