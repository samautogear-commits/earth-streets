extends RefCounted
# Who lives where. Every house has at least one person with a day of their own: ten minutes at home,
# a walk to a shop, a school or work, ten minutes there, and the walk back. It all follows from the
# real clock, so everyone playing sees the same people in the same places, and nothing runs for
# streets nobody can see.
const STAY=600.
const PACE=1.38
const NEAR=620.
const SEE=165.
const PLACES=["shop","dining","school","office","bank","clinic","library","church"]
const SEATS=["sofa","armchair"]
class Person:
	var id
	var home
	var goal
	var way
	var walk
	var phase
	var who
	var away=0.
	var w=null
var town
var homes={}
var stars={}
var goals={}
var queue=[]
var list=[]
var turn=0
var wait=0.
var bodies={}
func setup(owner): town=owner
func reset():
	homes.clear()
	stars.clear()
	goals.clear()
	queue.clear()
	list.clear()
	for w in bodies.values(): w.res=null
	bodies.clear()
func now(): return Time.get_unix_time_from_system()
# --- finding out who lives near here
func gather():
	var p=town.pos
	queue.clear()
	for id in town.chunks:
		var c=town.chunks[id][0]
		var q=p-town.relative(id)
		if q.x<-NEAR or q.z<-NEAR or q.x>c.side+NEAR or q.z>c.side+NEAR: continue
		for info in c.homes:
			if not info.has("entry") or homes.has(info.seed): continue
			var d=info.mid.distance_to(Vector2(q.x,q.z))
			if d<NEAR: queue.append([d,id,info])
	queue.sort_custom(func(a,b): return a[0]>b[0])
	for r in list.duplicate():
		if not town.chunks.has(r.id) or r.home.mid.distance_to(flat(r.id,p))>NEAR*1.5: forget(r)
func flat(id,p):
	var b=town.relative(id)
	return Vector2(p.x-b.x,p.z-b.z)
func forget(r):
	leave(r)
	list.erase(r)
	homes.erase(r.home.seed)
func star(id):
	# The streets of one map tile as a walking network, with the places worth walking to.
	if stars.has(id): return stars[id]
	var c=town.chunks[id][0]
	var s=AStar2D.new()
	for v in c.verts.size(): s.add_point(v,c.verts[v])
	for v in c.verts.size():
		for l in c.links[v]: if l[0]>v and not (l.size()>3 and l[3]): s.connect_points(v,l[0])
	stars[id]=s
	var out=[]
	for info in c.blocks+c.homes:
		if not info.has("entry"): continue
		var u=town.indoors.Interior.use_of(c,info)
		if u[0] in PLACES: out.append(info)
	goals[id]=out
	return s
func street(c,s,p):
	# The nearest point of a street that people can walk along.
	var best=-1
	var gap=INF
	for v in c.verts.size():
		if c.links[v].is_empty(): continue
		var d=c.verts[v].distance_squared_to(p)
		if d<gap:
			gap=d
			best=v
	return best
func move_in(row):
	var id=row[1]
	var info=row[2]
	if not town.chunks.has(id): return
	homes[info.seed]=true
	var c=town.chunks[id][0]
	var s=star(id)
	if town.indoors.Interior.use_of(c,info)[0]!="home": return
	var r=RandomNumberGenerator.new()
	r.seed=info.seed
	var here=street(c,s,info.entry[0])
	if here<0: return
	var around=goals[id].filter(func(g): return g.mid.distance_to(info.mid)<520.)
	for person1 in (2 if info.seed%3==0 else 1):
		var way=null
		var goal=null
		if around.size():
			goal=around[r.randi()%around.size()]
			var there=street(c,s,goal.entry[0])
			var path=s.get_id_path(here,there)
			if path.size()>1: way=route(c,info,path,goal,1. if r.randf()<.5 else -1.)
		if way==null: goal=null
		var long=way[1][-1] if way!=null else 0.
		var one=Person.new()
		one.id=id
		one.home=info
		one.goal=goal
		one.way=way
		one.walk=long/PACE
		one.phase=r.randf()*(STAY*2.+2.*one.walk)
		one.who=r.randi()
		list.append(one)
func route(c,home,path,goal,side):
	# Door to door along the pavement: points, and how far along each one lies.
	var e=home.entry
	var g=goal.entry
	var p=PackedVector2Array([e[0]-e[1]*1.5,e[0]+e[1]*.6,e[0]+e[1]*3.2])
	for i in range(1,path.size()):
		var a=c.verts[path[i-1]]
		var b=c.verts[path[i]]
		var size=a.distance_to(b)
		if size<1.: continue
		var width=6.
		for l in c.links[path[i-1]]: if l[0]==path[i]: width=l[1]
		var d=a.direction_to(b)
		var off=Vector2(-d.y,d.x)*side*(width*.5+1.4)
		var trim=minf(width*.5+1.5,size*.3) if c.links[path[i-1]].size()!=2 else 0.
		var trim1=minf(width*.5+1.5,size*.3) if c.links[path[i]].size()!=2 else 0.
		p.append(a+off+d*trim)
		p.append(b+off-d*trim1)
	# Do not walk back on oneself at either end.
	while p.size()>5 and p[2].distance_to(p[4])<p[2].distance_to(p[3]): p.remove_at(3)
	var last=g[0]+g[1]*3.2
	while p.size()>5 and last.distance_to(p[-2])<last.distance_to(p[-1]): p.remove_at(p.size()-1)
	p.append(last)
	p.append(g[0]+g[1]*.6)
	p.append(g[0]-g[1]*1.5)
	var far=PackedFloat32Array([0.])
	for i in range(1,p.size()): far.append(far[-1]+p[i].distance_to(p[i-1]))
	return [p,far]
# --- where somebody is right now
func whereabouts(r):
	# [what, place, direction]: at "home", at the "goal", or on the "way".
	if r.way==null: return ["home",r.home.entry[0],Vector2.UP]
	var t=fmod(now()+r.phase,STAY*2.+r.walk*2.)
	if t<STAY: return ["home",r.home.entry[0],Vector2.UP]
	t-=STAY
	if t<r.walk: return along(r,t*PACE,1.)
	t-=r.walk
	if t<STAY: return ["goal",r.goal.entry[0],Vector2.UP]
	t-=STAY
	return along(r,(r.walk-t)*PACE,-1.)
func along(r,s,dir):
	var far=r.way[1]
	var i=clampi(far.bsearch(s),1,far.size()-1)
	var a=r.way[0][i-1]
	var b=r.way[0][i]
	return ["way",a.lerp(b,clampf((s-far[i-1])/maxf(.01,far[i]-far[i-1]),0.,1.)),a.direction_to(b)*dir]
var beat=0
func update(dt):
	if town.room!=null or town.chunks.is_empty(): return
	wait-=dt
	if wait<=0.:
		wait=2.5
		gather()
	if queue.size(): move_in(queue.pop_back())
	# Those who are being seen move every frame; the others are only looked up now and then.
	beat+=1
	var i=0
	for w in bodies.values():
		i+=1
		var t=town.traffic1.due(w,i+beat-town.traffic1.beat,dt,45.,90.)
		if t>0.: act(w,t)
	for n in mini(50,list.size()):
		turn=(turn+1)%list.size()
		var r=list[turn]
		if r.w!=null or r.away>now(): continue
		var at=whereabouts(r)
		var p=town.relative(r.id)+Vector3(at[1].x,0,at[1].y)
		p.y=town.pos.y
		if at[0]=="way":
			if p.distance_to(town.pos)<SEE and (p.distance_to(town.pos)>30. or at_door(r,at[1])): appear(r)
		elif indoors_of(r,at[0])!=null: appear(r)
func at_door(r,p): return p.distance_to(r.home.entry[0])<3. or p.distance_to(r.goal.entry[0])<3.
func indoors_of(r,what):
	var info=r.home if what=="home" else r.goal
	for a in town.indoors.on: if is_same(a.info,info): return a
	return null
func appear(r):
	# Takes over one of the street's people, one that is not on show if possible.
	var best=null
	var far=60.
	for w in town.traffic1.walkers:
		if w.get("res",null)!=null or w.down!=null or w.fear>0.: continue
		if not w.on:
			best=w
			break
		var d=w.n.position.distance_to(town.pos)
		if d>far:
			far=d
			best=w
	if best==null: return
	var w=best
	w.res=r
	r.w=w
	w.on=true
	w.id=r.id
	w.fear=0.
	w.limp=false
	w.cross=null
	w.moving=false
	w.pace=PACE
	w.spot=null
	w.path=null
	w.n.visible=true
	if w.dirty:
		w.dirty=false
		town.People.clean(w.n)
	town.People.expression(w.n,0)
	bodies[r]=w
	var at=whereabouts(r)
	w.p=at[1]
	w.n.position=ground(r,at[1],town.pos.y)
func ground(r,p,y):
	var v=town.relative(r.id)+Vector3(p.x,0,p.y)
	v.y=y+.4
	var f=town.indoors.floor_at(v)
	if f!=null and f>-9000.:
		v.y=f
		return v
	v.y=town.road_y(v,town.land_y(v)+1.)
	v.y=maxf(v.y,town.indoors.step_at(Vector3(v.x,v.y+1.2,v.z)))
	return v
func leave(r):
	if r.w==null: return
	r.w.res=null
	r.w.on=false
	r.w.n.visible=false
	r.w=null
	bodies.erase(r)
func act(w,dt):
	var r=w.res
	if w.down!=null:
		# Hurt or killed: somebody else will have to do the shopping.
		r.away=now()+STAY
		r.w=null
		w.res=null
		bodies.erase(r)
		return
	if not town.chunks.has(r.id):
		leave(r)
		return
	var at=whereabouts(r)
	var gap=w.n.position.distance_to(town.pos)
	if at[0]=="way":
		w.spot=null
		w.path=null
		if gap>SEE+15.:
			leave(r)
			return
		if w.fear>0.:
			# Runs for it, and is an ordinary passer-by from then on.
			var c=town.chunks[r.id][0]
			var v=street(c,stars[r.id],w.p)
			if c.links[v].size():
				w.a=v
				w.b=c.links[v][0][0]
				w.side=c.links[v][0][1]*.5+1.4
				w.way=1.
				w.s=1.
				town.traffic1.trims(c,w)
				r.away=now()+240.
				r.w=null
				w.res=null
				bodies.erase(r)
			else: w.fear=0.
			return
		walk(w,r,at[1],at[2],dt,PACE)
		for info in [r.home,r.goal]:
			if at[1].distance_to(info.entry[0])<3.:
				for a in town.indoors.on: if is_same(a.info,info): a.guest=.5
		return
	var a=indoors_of(r,at[0])
	if a==null:
		leave(r)
		return
	if w.fear>0.:
		w.fear-=dt
		town.People.gait(w.n,w.step,.06)
		town.traffic1.cower(w)
		if w.fear<=0.: town.People.expression(w.n,0)
		return
	inside(w,r,a,dt)
func beside(v,d,now1):
	# How far to step sideways so as not to walk through a car standing here.
	var near=[]
	for i in town.cars.size():
		var n=town.cars[i]
		if i!=town.ride and is_instance_valid(n) and town.types[i]==0 and n.position.distance_squared_to(v)<100.: near.append([n.position,n.rotation.y,1.25 if n.get_meta("long",false) else .95,6. if n.get_meta("long",false) else 2.4])
	var cell=town.parked_at(v,1.6)
	if cell!=null: near.append([town.kerbside[cell][0],town.kerbside[cell][1],.95,2.4])
	for c in near:
		var q=(v-c[0]).rotated(Vector3.UP,-c[1])
		if absf(q.y)>2.2: continue
		var x=c[2]+.4-absf(q.x)
		var z=c[3]+.4-absf(q.z)
		var go=Vector3(d.x,0,d.y).rotated(Vector3.UP,-c[1])
		var along=absf(go.z)>.6
		# Begin stepping aside a little before reaching it.
		if x<=(0. if along else -2.4) or z<=(-1.5 if along else 0.): continue
		# Walking along the car: round its side. Walking across: round its nose or tail.
		# Stay with the side already chosen.
		var had=now1.rotated(Vector3.UP,-c[1])
		var sx=signf(had.x) if absf(had.x)>.02 else signf(q.x+.001)
		var sz=signf(had.z) if absf(had.z)>.02 else signf(q.z+.001)
		var out=Vector3(sx*(c[2]+.4)-q.x,0,0) if along else Vector3(0,0,sz*(c[3]+.4)-q.z)
		return out.rotated(Vector3.UP,c[1])
	return Vector3.ZERO
func walk(w,r,p,d,dt,pace):
	var v=ground(r,p,w.n.position.y)
	var on=town.chunks[r.id][0].along_deck(p,d) if town.chunks.has(r.id) else null
	if on!=null and on[0]>v.y+.3 and town.indoors.at(v)==null:
		p=on[1]
		v=town.relative(r.id)+Vector3(p.x,0,p.y)
		v.y=on[0]
		w.aside=Vector3.ZERO
		set_down(w,p,v,d,dt,pace)
		return
	w.aside=w.get("aside",Vector3.ZERO).move_toward(beside(v,d,w.get("aside",Vector3.ZERO)),dt*2.4)
	if w.aside.length_squared()>.0004:
		p+=Vector2(w.aside.x,w.aside.z)
		v=ground(r,p,w.n.position.y)
	set_down(w,p,v,d,dt,pace)
func set_down(w,p,v,d,dt,pace):
	w.moving_at=(v-w.n.position)/maxf(dt,.001)
	if w.moving_at.length_squared()>64.: w.moving_at=Vector3.ZERO
	w.p=p
	w.n.position=v
	w.n.rotation=Vector3(0,lerp_angle(w.n.rotation.y,atan2(-d.x,-d.y),1.-exp(-dt*6.)),0)
	w.step+=dt*pace*4.1
	town.traffic1.stride(w,.42)
func inside(w,r,a,dt):
	# At home or in the shop: goes from one place to another, and sits or stands there a while.
	if not a.has("grid"): survey(a)
	if a.free.is_empty(): return
	if w.get("spot",null)==null:
		var n=int(now()/40.)+r.who
		w.rest=20.+n%25
		w.spot=choose(a,n)
		if w.get("path",null)==null and not Geometry2D.is_point_in_polygon(w.p,a.it.inner) or w.p.distance_to(a.info.entry[0])<.4:
			# The player has only just come near: they are already somewhere in the house.
			w.p=w.spot[0]
			w.path=[]
		else: w.path=find_way(a,w.p,w.spot[0])
		if w.path==null:
			w.p=w.spot[0]
			w.path=[]
	if w.path.size():
		var to=w.path[0]
		var d=w.p.direction_to(to)
		var step=dt*1.05
		if w.p.distance_to(to)<=step: w.path.pop_front()
		else: walk(w,r,w.p+d*step,d,dt,1.05)
		return
	w.rest-=dt
	var v=ground(r,w.spot[0],w.n.position.y)
	w.p=w.spot[0]
	if w.spot[2]:
		var m=w.spot[3]
		var b=town.relative(r.id)
		w.n.position=Vector3(m.x+b.x,v.y,m.y+b.z)
		town.People.seat(w.n)
		w.n.position.y=v.y+w.spot[4]
		var rig=w.n.get_meta("rig")
		for j in 2:
			# Hands resting in the lap.
			town.People.turn(rig,5+j*6,Vector3(.42,0,(j*2-1)*-.04))
			town.People.turn(rig,6+j*6,Vector3(.95,(j*2-1)*.35,0))
	else:
		w.n.position=v
		w.step+=dt*.6
		town.People.gait(w.n,sin(w.step)*.4,.05)
	w.n.rotation.y=lerp_angle(w.n.rotation.y,w.spot[1],1.-exp(-dt*5.))
	w.moving_at=Vector3.ZERO
	if w.rest<=0.: w.spot=null
func survey(a):
	# Which parts of the ground floor can be walked on, in half steps.
	a.grid=AStarGrid2D.new()
	var e=a.info.entry
	var c=e[0]-e[1]*6.
	a.grid_at=c-Vector2.ONE*9.
	a.grid.region=Rect2i(0,0,41,41)
	a.grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.grid.update()
	a.free=[]
	var y=e[2]+.02
	for i in 41:
		for j in 41:
			var q=a.grid_at+Vector2(i,j)*.45
			var bad=not Geometry2D.is_point_in_polygon(q,a.it.inner) or town.indoors.inside_hit(a,q,y,.22)
			a.grid.set_point_solid(Vector2i(i,j),bad)
			if not bad and i%3==0 and j%3==0: a.free.append(q)
	# Only places that can be reached from the front door.
	var door=near(a,e[0]-e[1]*.9)
	a.free=a.free.filter(func(q): return door!=null and a.grid.get_id_path(door,cell(a,q)).size()>0)
func cell(a,q): return Vector2i(((q-a.grid_at)/.45).round())
func near(a,q):
	var c=cell(a,q)
	for r in 5:
		for i in range(-r,r+1):
			for j in range(-r,r+1):
				var k=c+Vector2i(i,j)
				if a.grid.region.has_point(k) and not a.grid.is_point_solid(k): return k
	return null
func find_way(a,from,to):
	var u=near(a,from)
	var v=near(a,to)
	if u==null or v==null: return null
	var ids=a.grid.get_id_path(u,v)
	if ids.is_empty(): return null
	var out=[]
	for k in ids: out.append(a.grid_at+Vector2(k)*.45)
	return out
func choose(a,n):
	# [where to stand, which way to look, sitting, the seat, how high]
	var seats=[]
	for s in a.it.spots:
		if s[2] in SEATS and absf(s[0].y-a.info.entry[2])<.3 and near(a,Vector2(s[0].x,s[0].z))!=null: seats.append(s)
	if seats.size() and n%2==0:
		var s=seats[int(n/2)%seats.size()]
		var q=Vector2(s[0].x,s[0].z)
		var k=near(a,q)
		var stand=a.grid_at+Vector2(k)*.45
		if stand.distance_to(q)<.9:
			# s[1] looks out into the room, away from the backrest.
			var back=Vector2(sin(s[1]),cos(s[1]))
			return [stand,s[1],true,q+back*(.75 if s[2]=="sofa" else .72),-.34]
	return [a.free[(n*7919)%a.free.size()],(n%8)*PI/4.,false]
