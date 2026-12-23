extends RefCounted
# Cars follow the real road network, keep right, queue, and obey signals and stop signs.
# Walkers use the pavements beside the same roads.
const Streets=preload("res://streets.gd")
var town
var drivers=[]
var walkers=[]
var rng=RandomNumberGenerator.new()
var waited=0
func setup(owner,cars,people):
	town=owner
	rng.seed=5512
	for n in cars: drivers.append({"n":n,"on":false,"v":0.,"yaw":0.,"aside":0.,"land":"us","number":drivers.size(),"half":5.7 if n.get_meta("kind","")=="bus" else 2.3})
	for n in people: walkers.append({"n":n,"on":false,"step":rng.randf()*TAU,"cross":null,"moving":false,"down":null,"fear":0.,"limp":false,"dirty":false,"shock":0.,"moving_at":Vector3.ZERO,"res":null})
func reset():
	town.residents.reset()
	for d in drivers:
		d.wreck=false
		d.scared=0.
	for d in drivers+walkers:
		d.on=false
		d.n.visible=false
	for w in walkers: w.fear=0.
func pick(low,high,narrow=false)->Variant:
	# A random stretch of road at a sensible distance from the player.
	if town.chunks.is_empty(): return null
	for tries in 14:
		var a=rng.randf()*TAU
		var p=town.pos+Vector3(cos(a),0,sin(a))*rng.randf_range(low,high)
		var id=town.tile_coord(p)
		if not town.chunks.has(id): continue
		var c=town.chunks[id][0]
		if c.links.is_empty(): continue
		var q=p-town.relative(id)
		q=Vector2(q.x,q.z)
		var best=-1
		var gap=65.
		for i in 60:
			var v=rng.randi()%c.verts.size()
			if c.links[v].size() and c.verts[v].distance_to(q)<gap:
				best=v
				gap=c.verts[v].distance_to(q)
		if best<0:
			for v in c.verts.size():
				if c.links[v].size() and c.verts[v].distance_to(q)<gap:
					best=v
					gap=c.verts[v].distance_to(q)
		if best<0: continue
		var l=c.links[best][rng.randi()%c.links[best].size()]
		if l[3] or not narrow and l[2]<0: continue
		if c.verts[best].distance_to(c.verts[l[0]])<4: continue
		return [id,best,l]
	return null
func link_to(c,a,b)->Variant:
	for l in c.links[a]:
		if l[0]==b: return l
	return null
func extend(c,d):
	# Plan far enough ahead to brake in time.
	var total=0.
	for i in range(1,d.path.size()): total+=c.verts[d.path[i-1]].distance_to(c.verts[d.path[i]])
	while total-d.s<70 and d.path.size()<40:
		var here=d.path[-1]
		var back=d.path[-2]
		var came=c.verts[back].direction_to(c.verts[here])
		var options=[]
		for l in c.links[here]:
			if l[0]==back or l[2]<0: continue
			var straight=came.dot(c.verts[here].direction_to(c.verts[l[0]]))
			if straight<-.8: continue
			options.append(l[0])
			if straight>.8: options.append_array([l[0],l[0]])
		if options.is_empty(): return
		var next=options[rng.randi()%options.size()]
		d.path.append(next)
		total+=c.verts[here].distance_to(c.verts[next])
func localise(d):
	# A car that comes back into the traffic is swapped for one that belongs in this part of the world.
	var land=town.land[0]
	if d.land==land: return
	d.land=land
	var i=d.number
	var mix=town.Country.MIX[land]
	var kind=mix[i*5%mix.size()]
	var c=town.street_paints[i*5%12]
	if i%13==5:
		kind="bus"
		c=town.Country.BUS[land]
	elif i in [3,17,29] or kind=="cab":
		kind=town.Country.TAXI_KIND[land]
		c=town.Country.TAXI[land]
	for n in d.n.get_children():
		if n is MeshInstance3D: n.free()
	town.sedan(d.n,c,true,kind)
	d.half=5.7 if kind=="bus" else 2.3
func start(d):
	localise(d)
	var spot=pick(50,300)
	if spot==null: return
	var c=town.chunks[spot[0]][0]
	d.id=spot[0]
	d.path=[spot[1],spot[2][0]]
	d.s=rng.randf()*c.verts[spot[1]].distance_to(c.verts[spot[2][0]])
	d.v=7.
	d.on=true
	d.clear=-1
	d.wait=0.
	d.stuck=0.
	extend(c,d)
	var p=lane_point(c,d)
	d.p=p[0]
	var at=town.relative(d.id)+Vector3(p[0].x,0,p[0].y)
	for o in drivers:
		if o!=d and o.on and o.n.position.distance_to(Vector3(at.x,o.n.position.y,at.z))<4.4+d.half+o.half:
			d.on=false
			return
	d.dir=p[1]
	d.n.position.y=town.land_y(at)
	at=carried(c,d,at)
	seat(d.n,at,atan2(-p[1].x,-p[1].y),at.y!=0.)
	d.n.visible=true
func lane_point(c,d):
	var a=c.verts[d.path[0]]
	var b=c.verts[d.path[1]]
	var dir=a.direction_to(b)
	var l=link_to(c,d.path[0],d.path[1])
	var w=l[1] if l else 8.
	var shift=0. if l and l[2]!=0 else (1.3 if w<9.5 else w*.25 if w<12 else w*(.15 if d.n.get_instance_id()%2 else .36))
	# Pulled over: right up to the edge. A car in the inner lane only makes room beside the outer one.
	var inner=w>=12. and shift>0. and d.n.get_instance_id()%2
	var over=1.2 if inner else clampf(w*.5-1.05-shift,.6,3.6)
	return [a+dir*d.s+Vector2(-dir.y,dir.x)*((shift+smoothstep(0.,1.,d.aside)*over)*(-1. if town.land[1] else 1.)+d.get("dodge",0.)),dir,w]
func gives_way(d,me):
	# Does this driver see the undercover car coming?
	var cop=town.my_vic()
	if cop==null or not (cop.lights_on or cop.siren_on): return false
	var q=me-town.pos
	if absf(q.y)>8.: return false
	q.y=0.
	if cop.siren_on and q.length()<75.: return true
	if not cop.lights_on: return false
	var way=town.forward()
	var ahead=q.dot(way)
	var aside1=absf(q.x*way.z-q.z*way.x)
	# Passed already: carry on driving.
	if ahead<-9. or aside1>7.+maxf(0.,ahead)*.16: return false
	# Standing still with the lights on is a traffic stop: only the car right in front stays.
	if absf(town.speed)<1.5: return ahead>0. and ahead<20. and aside1<6. and Vector2(way.x,way.z).dot(d.dir)>.6
	return ahead<clampf(45.+absf(town.speed)*2.4,45.,130.)
func in_junction(c,d):
	var a=c.control[d.path[0]]
	var b=c.control[d.path[1]]
	if a!=null and d.s<a.r+2.5: return true
	return b!=null and c.verts[d.path[0]].distance_to(c.verts[d.path[1]])-d.s<b.r+1.
func drive(d,dt):
	var c=town.chunks[d.id][0]
	var here=lane_point(c,d)
	var want=6.5+here[2]*.55
	# Look along the planned route for something to stop at.
	var ahead=-d.s
	for i in range(1,d.path.size()):
		var v=d.path[i]
		var prev=d.path[i-1]
		ahead+=c.verts[prev].distance_to(c.verts[v])
		if ahead>60: break
		if i==d.path.size()-1 and c.links[v].size()<2: want=minf(want,maxf(1.5,ahead*.5))
		var j=c.control[v]
		if j==null: continue
		if j.type==1:
			var gap=ahead-j.r-6.6
			var ref=c.verts[prev].direction_to(c.verts[v])
			for arm in j.arms:
				if arm[0]==prev: ref=arm[3]
			var state=Streets.signal_state(town.elapsed,j.phase,0 if absf(ref.dot(j.ref))>.7 else 1)
			if (state==0 and gap>-4.5) or (state==1 and gap>minf(d.v*.9,3.)*(1. if d.v>2. else -1.5)): want=minf(want,sqrt(maxf(0.,gap-.4)*6.))
		elif prev in j.small and d.clear!=v:
			var gap=ahead-j.r-3.
			if gap>-1.5:
				want=minf(want,sqrt(maxf(0.,gap)*5.)+.12)
				if gap<.9 and d.v<.7:
					d.wait+=dt
					want=0.
					if d.wait>1.4:
						d.clear=v
						d.wait=0.
	# Keep a gap to whoever is in front, including the player.
	var me=d.n.position
	var dir=Vector3(d.dir.x,0,d.dir.y)
	if d.stuck<14.:
		for row in in_way:
			var q=row[0]-me
			if absf(q.x)+absf(q.z)>45 or absf(q.y)>4: continue
			var f=q.dot(dir)
			if f<.5 or absf(q.x*dir.z-q.z*dir.x)>1.75: continue
			if row[2]!=null and (is_same(row[2],d) or Vector2(row[2].dir).dot(d.dir)<=-.35): continue
			want=minf(want,maxf(0.,(f-2.-d.half-row[1])*.9))
		want=minf(want,around(d,me,dir,dt))
		for l in town.action1.loose:
			var q=l.n.position-me
			if absf(q.x)+absf(q.z)>45 or absf(q.y)>4: continue
			var f=q.dot(dir)
			if f>.5 and absf(q.x*dir.z-q.z*dir.x)<2.1: want=minf(want,maxf(0.,(f-3.4-d.half)*.9))
	# Everyone pulls over for police lights and sirens.
	if gives_way(d,me):
		d.stuck=0.
		var room=true
		if d.aside<.35:
			# Roll on slowly past a junction or a parked car, then pull in.
			var edge=me+dir*4.+Vector3(-d.dir.y,0,d.dir.x)*clampf(here[2]*.5-2.,1.,3.6)*(-1. if town.land[1] else 1.)
			room=not in_junction(c,d) and town.parked_at(edge,2.6)==null
		d.hold=d.get("hold",0.)+dt if not room else 0.
		if room or d.hold>5.:
			d.aside=move_toward(d.aside,1.,dt*.9)
			want=minf(want,7.*(1.-d.aside))
		else: want=minf(want,6.)
	else:
		# Wait a moment, then pull out again.
		d.hold=0.
		d.aside=move_toward(d.aside,0.,dt*.55)
		if d.aside>.8: want=minf(want,1.5)
	if d.get("scared",0.)>0.:
		# Shot at: foot down.
		d.scared-=dt
		want=maxf(want*1.5,9.) if want>2. else want
	d.stuck=d.stuck+dt if d.v<.3 else (d.stuck-dt*4 if d.stuck>14 else 0.)
	if d.stuck>14 and d.stuck<14.2: d.stuck=26.
	d.v=move_toward(d.v,want,dt*(2.6 if want>d.v else 6.5))
	d.s+=d.v*dt
	while true:
		var size=c.verts[d.path[0]].distance_to(c.verts[d.path[1]])
		if d.s<size: break
		if d.path.size()<3:
			extend(c,d)
			if d.path.size()<3:
				d.on=false
				return
		d.s-=size
		d.path.pop_front()
	extend(c,d)
	here=lane_point(c,d)
	# Chasing the lane point rounds off corners.
	var old=d.p
	d.p=d.p.lerp(here[0],1.-exp(-dt*maxf(2.2,d.v*.62)))
	var move=d.p-old
	if move.length()>.004: d.dir=d.dir.lerp(move.normalized(),1.-exp(-dt*7.)).normalized()
	# Sliding to the edge must not leave the nose pointing at the kerb.
	if d.aside>.01 and d.dir.dot(here[1])>.6: d.dir=d.dir.lerp(here[1],1.-exp(-dt*(6.+16.*d.aside))).normalized()
	var at=carried(c,d,town.relative(d.id)+Vector3(d.p.x,0,d.p.y))
	seat(d.n,at,atan2(-d.dir.x,-d.dir.y),at.y!=0.)
func around(d,me,dir,dt):
	# Somebody lies on the road: stop, wait a moment, then steer slowly past.
	var want=99.
	var goal=0.
	var right=Vector3(-dir.z,0,dir.x)
	var near=false
	for b in town.gore.bodies:
		var q=b.n.position-me
		if absf(q.x)+absf(q.z)>34. or absf(q.y)>4.: continue
		var f=q.dot(dir)
		var s=q.dot(right)
		if f<-d.half-2. or f>30. or absf(s)>4.6: continue
		# s: how far to the right of the car it lies, wherever the car has moved to.
		near=true
		d.pause=d.get("pause",0.)+(dt if d.v<1.2 else 0.)
		if absf(s)<1.95 and f>d.half: want=minf(want,maxf(0.,(f-d.half-2.6)*.9))
		if d.pause>2.2:
			var lane=s+d.get("dodge",0.)
			goal=lane-2.5 if lane>=0. else lane+2.5
			if absf(goal)>4.2: goal=0.
			# Creep while pulling out; the wheels need room to turn.
			if f>d.half: want=maxf(want,2.2) if absf(s)>.9 or f-d.half>1.6 else want
	if not near: d.pause=0.
	d.dodge=move_toward(d.get("dodge",0.),goal,dt*(1.3 if near else .8)*clampf(d.v*.6,.25,1.))
	return want
func carried(c,d,at):
	# On a stretch of road that is a bridge, the deck of that very bridge.
	var l=link_to(c,d.path[0],d.path[1])
	if l==null or not l[3]: return at
	var q=at-town.relative(d.id)
	var a=c.verts[d.path[0]]
	var b=c.verts[d.path[1]]
	var on=c.along_deck(Vector2(q.x,q.z),a.direction_to(b),Geometry2D.get_closest_point_to_segment(Vector2(q.x,q.z),a,b))
	if on!=null: at.y=maxf(on[0],town.land_y(at))
	return at
func seat(n,at,yaw,deck=false):
	# Rest all four wheels on the slope.
	var f=Vector3(-sin(yaw),0,-cos(yaw))*1.4
	var r=Vector3(f.z,0,-f.x)*.55
	# On a bridge the deck carries it; underneath, the ground does.
	var h=(at.y if at.y!=0. else n.position.y)+1.3
	var a=town.road_y(at+f,h)
	var b=town.road_y(at-f,h)
	var left=town.road_y(at-r,h)
	var right=town.road_y(at+r,h)
	if deck:
		# A wheel just past the edge of a curved ramp still rests on the ramp.
		if absf(a-at.y)>.9: a=at.y
		if absf(b-at.y)>.9: b=at.y
		if absf(left-at.y)>.5: left=at.y
		if absf(right-at.y)>.5: right=at.y
	n.position=Vector3(at.x,(a+b)*.5,at.z)
	n.rotation=Vector3(atan2(a-b,2.8),yaw,atan2(left-right,1.54))
func over(c,w):
	var l=link_to(c,w.a,w.b)
	return l!=null and l[3]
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
	place(w,a+d*w.s+Vector2(-d.y,d.x)*w.side,d*w.way,dt,over(c,w))
	w.step+=dt*w.pace*4.1
	stride(w,.42)
func place(w,p,d,dt,bridge=false):
	var on=town.chunks[w.id][0].along_deck(p,d,Geometry2D.get_closest_point_to_segment(p,town.chunks[w.id][0].verts[w.a],town.chunks[w.id][0].verts[w.b])) if bridge else null
	if on!=null: p=on[1]
	w.p=p
	var at=town.relative(w.id)+Vector3(p.x,0,p.y)
	at.y=maxf(on[0],town.land_y(at)) if on!=null else town.road_y(at,w.n.position.y+1.)
	w.moving_at=(at-w.n.position)/maxf(dt,.001)
	if w.moving_at.length_squared()>64.: w.moving_at=Vector3.ZERO
	w.n.position=at
	w.n.rotation.y=lerp_angle(w.n.rotation.y,atan2(-d.x,-d.y),1.-exp(-dt*6.))
func trims(c,w):
	# Bends are walked straight through; junctions leave room for the crossing.
	w.trim0=0. if c.links[w.a].size()==2 else 7.
	w.trim1=0. if c.links[w.b].size()==2 else 7.
func stride(w,swing):
	town.People.gait(w.n,w.step,swing)
	if not w.limp: return
	# One stiff leg, and the body leans over it.
	var s=w.n.get_meta("rig")
	var k=.5+.5*sin(w.step)
	for b in [[14,.35],[15,.25]]: s.set_bone_pose_rotation(b[0],Quaternion.IDENTITY.slerp(s.get_bone_pose_rotation(b[0]),b[1]))
	s.set_bone_pose_rotation(1,Quaternion.from_euler(Vector3(-.16,.05,-.05-.10*k)))
	s.set_bone_pose_rotation(11,Quaternion.from_euler(Vector3(.30,0,-.22)))
	s.set_bone_pose_rotation(12,Quaternion.from_euler(Vector3(1.15,-.5,0)))
# ---- Fear ----
func panic(w,at,strong=1.):
	# Something terrible happened there: scream, freeze or run away from it.
	w.threat=at
	if w.fear>0.:
		w.fear=maxf(w.fear,5.)
		return
	w.fear=rng.randf_range(6.5,12.)*strong+1.5
	w.freeze=rng.randf_range(1.,2.8) if rng.randf()<.2 else rng.randf_range(.05,.45)
	w.leap=0.
	w.hurry=rng.randf_range(.88,1.16)
	w.cry=rng.randf_range(.1,.9) if rng.randf()<.55*strong else -1.
	town.People.expression(w.n,1)
func dodge(w,at,side):
	# A car heads straight for this person. Most jump, some only stare.
	panic(w,at,.8)
	w.freeze=0.
	if rng.randf()<.28: w.freeze=2.2
	else:
		w.leap=.75
		w.leap_to=side
	w.cry=.05 if rng.randf()<.6 else -1.
func cower(w):
	# Frozen with fear: knees bent, shoulders up, hands before the face.
	var s=w.n.get_meta("rig")
	var shake=.03*sin(town.elapsed*37.+w.step)
	for j in 2:
		var f=j*2-1.
		town.People.turn(s,5+j*6,Vector3(.95+shake,0,f*.10))
		town.People.turn(s,6+j*6,Vector3(1.75,f*.45,0))
		town.People.turn(s,8+j*6,Vector3(.34,0,f*.05))
		town.People.turn(s,9+j*6,Vector3(-.62,0,0))
		town.People.turn(s,10+j*6,Vector3(.28,0,0))
	town.People.turn(s,1,Vector3(-.10,0,0))
	town.People.turn(s,4,Vector3(-.12+shake,.10,0))
	town.People.settle(w.n,s)
func limp_off(w,hurt):
	# Back on the feet after a fall: away from here.
	w.p=Vector2(w.n.position.x,w.n.position.z)-Vector2(town.relative(w.id).x,town.relative(w.id).z)
	w.limp=hurt
	w.dirty=true
	w.fear=0.
	w.cross=null
	panic(w,town.pos)
	w.freeze=0.
	w.cry=-1.
func open(c,w,q):
	if c.built(q) or q.x<1. or q.y<1. or q.x>c.side-1. or q.y>c.side-1.: return false
	var at=town.relative(w.id)+Vector3(q.x,0,q.y)
	at.y=w.n.position.y
	# On a bridge: never over the railing.
	if at.y>town.land_y(at)+1.5 and c.deck(q,at.y+1.)<at.y-1.: return false
	return not town.thin_hit(at,.25) and town.parked_at(at,.25)==null
func flee(w,dt):
	var c=town.chunks[w.id][0]
	w.fear-=dt
	if w.cry>=0.:
		w.cry-=dt
		if w.cry<0.: town.gore.scream(w.n)
	var here=Vector2(town.relative(w.id).x,town.relative(w.id).z)
	var away=w.p+here-Vector2(w.threat.x,w.threat.z)
	var gap=away.length()
	away=away/gap if gap>.05 else Vector2.RIGHT
	if w.freeze>0.:
		w.freeze-=dt
		place(w,w.p,-away,dt)
		town.People.gait(w.n,w.step,.06+.04*sin(town.elapsed*21.))
		cower(w)
		return
	var fast=(1.9 if w.limp else 4.7)*w.hurry*clampf(w.fear*.7,.35,1.)
	var want=away
	if w.leap>0.:
		w.leap-=dt
		want=w.leap_to
		fast=5.4
	else:
		# Along the pavement if that leads away, not across the traffic.
		var way=c.verts[w.a].direction_to(c.verts[w.b])
		if way.dot(away)<0.: way=-way
		want=(away*clampf(9./maxf(gap,1.),.15,1.)+way*1.1).normalized()
		if c.road(w.p+want*2.2) and not c.road(w.p): want=(way+want*.2).normalized()
	var d=Vector2.ZERO
	for k in [0.,.45,-.45,.95,-.95,1.6,-1.6,2.4,-2.4]:
		var q=want.rotated(k)
		if open(c,w,w.p+q*1.1):
			d=q
			break
	if d==Vector2.ZERO:
		w.fear=minf(w.fear,.5)
		place(w,w.p,away,dt)
		town.People.gait(w.n,w.step,.1)
	else:
		place(w,w.p+d*fast*dt,d,dt*1.6)
		w.moving_at=Vector3(d.x,0,d.y)*fast
		w.step+=dt*fast*2.25
		stride(w,.5 if w.limp else clampf(fast/4.4,.45,1.))
	if w.fear<=0.: calm(c,w)
func calm(c,w):
	# Back to the pavement on foot.
	w.fear=0.
	town.People.expression(w.n,0)
	var a=c.verts[w.a]
	var b=c.verts[w.b]
	var d=a.direction_to(b)
	w.s=clampf((w.p-a).dot(d),minf(w.trim0,a.distance_to(b)*.5),maxf(a.distance_to(b)-w.trim1,a.distance_to(b)*.5))
	w.cross=[w.p,a+d*w.s+Vector2(-d.y,d.x)*w.side]
	w.moving=true
	w.held=0.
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
	stride(w,.46)
	if w.p.distance_to(w.cross[1])<.05:
		w.cross=null
		w.moving=false

func begin(w):
	var spot=pick(6,110,true)
	if spot==null: return
	var c=town.chunks[spot[0]][0]
	w.id=spot[0]
	w.a=spot[1]
	w.b=spot[2][0]
	var size=c.verts[w.a].distance_to(c.verts[w.b])
	if size<22: return
	trims(c,w)
	w.cross=null
	w.moving=false
	w.s=rng.randf_range(8.,size-8.)
	w.way=1. if rng.randf()<.5 else -1.
	w.side=(spot[2][1]*.5+rng.randf_range(1.1,1.7))*(1. if rng.randf()<.5 else -1.)
	w.pace=rng.randf_range(1.15,1.6)
	var d=c.verts[w.a].direction_to(c.verts[w.b])
	var p=c.verts[w.a]+d*w.s+Vector2(-d.y,d.x)*w.side
	if c.road(p) or c.built(p): return
	w.on=true
	w.n.visible=true
	w.p=p
	w.fear=0.
	w.limp=false
	if w.dirty:
		w.dirty=false
		town.People.clean(w.n)
	town.People.expression(w.n,0)
	stroll(w,.001)
# Everything a car may have to stop for, gathered once a frame: [place, half length, driver].
var in_way=[]
var beat=0
func gather_way():
	in_way=[[town.pos,2.3,null]]
	for o in drivers:
		if o.on: in_way.append([o.n.position,o.half,o])
	# Cars wait for people crossing and for trains.
	for w in walkers:
		if w.on and w.down==null and ((w.cross!=null and w.moving) or w.fear>0.): in_way.append([w.n.position,.6,null])
	for t in town.life.trains:
		if t.path.size():
			for n in t.cars: in_way.append([n.position,9.4,null])
func due(o,i,dt,near,far):
	# Far away, moving every second or third frame looks the same. Returns the time to move by, or 0.
	o.owed=o.get("owed",0.)+dt
	var gap=o.n.position.distance_squared_to(town.pos)
	var every=1 if gap<near*near else (2 if gap<far*far else 3)
	if (beat+i)%every: return 0.
	var t=minf(o.owed,.15)
	o.owed=0.
	return t
func update(dt):
	beat+=1
	gather_way()
	var i=0
	var show=town.room==null and town.pos.y<town.land_y(town.pos)+320
	var starts=2
	for d in drivers:
		# Knocked out of its lane: action.gd has it until it is cleared away.
		if d.get("wreck",false): continue
		if d.on and (not show or not town.chunks.has(d.id) or d.n.position.distance_to(town.pos)>430):
			d.on=false
		i+=1
		if d.on:
			var t=due(d,i,dt,70.,150.)
			if t>0.: drive(d,t)
		elif show and starts>0:
			starts-=1
			start(d)
		d.n.visible=d.on
	town.residents.update(dt)
	for w in walkers:
		# Whoever lies on the ground belongs to gore.gd, whoever lives here to residents.gd.
		if w.down!=null or w.res!=null: continue
		if w.on and (not show or not town.chunks.has(w.id) or w.n.position.distance_to(town.pos)>170): w.on=false
		if w.on:
			i+=1
			var t=due(w,i,dt,45.,90.)
			if t<=0.: continue
			if w.fear>0.: flee(w,t)
			else: stroll(w,t)
		elif show and starts>0:
			starts-=1
			begin(w)
		w.n.visible=w.on
