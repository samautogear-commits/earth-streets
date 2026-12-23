extends "res://../show28.gd"
# Checks of hits, falling bodies, blood and fear. Parts: hits rest guns world cost
# bash checks.sh probe_gore:hits probe_gore:rest probe_gore:guns probe_gore:world probe_gore:more probe_gore:cost
const DT=1./60.
var g
var home
var way
func begin_test():
	g=town.gore
	town.set_process(false)
	town.life.choose("Fair")
	g.blood=0
	g.rng.seed=5
	town.gfx.level=2
	var s=street()
	home=s[0]
	way=s[1]
	town.pos=home
	for d in town.traffic1.drivers:
		d.on=false
		d.n.visible=false
	town.traffic1.reset()
func street():
	# The longest straight, fairly level piece of road.
	var c=town.chunks[town.origin_id][0]
	var best=[null,null,0.]
	for a in c.verts.size():
		for l in c.links[a]:
			if l[2]<0: continue
			var d=c.verts[a].distance_to(c.verts[l[0]])-absf(c.height(c.verts[a])-c.height(c.verts[l[0]]))*8.
			if d>best[2]: best=[c.verts[a].lerp(c.verts[l[0]],.35),c.verts[a].direction_to(c.verts[l[0]]),d]
	var o=town.relative(town.origin_id)
	var p=o+Vector3(best[0].x,0,best[0].y)
	p.y=town.land_y(p)
	return [p,Vector3(best[1].x,0,best[1].y)]
func person(i,at,yaw=0.):
	var w=town.traffic1.walkers[i]
	if w.down!=null: g.free_body(w.down)
	w.on=true
	w.fear=0.
	w.id=town.origin_id
	w.n.visible=true
	at.y=town.land_y(at)
	w.n.position=at
	w.n.rotation=Vector3(0,yaw,0)
	w.moving_at=Vector3.ZERO
	town.People.gait(w.n,i*1.3,.42)
	return w
func car(i,at,d):
	town.ride=i
	town.pos=at
	town.pos.y=town.land_y(at)
	town.yaw=atan2(-d.x,-d.z)
	town.traffic1.seat(town.cars[i],town.pos,town.yaw)
	g.car_ride=-1
	g.update(DT)
func roll(v,seconds,stop=INF,each=Callable()):
	# Drives the car along the road at a steady speed and lets the bodies fall.
	var worst=0.
	for f in int(seconds/DT):
		town.speed=v if f*DT<stop else maxf(0.,town.speed-9.*DT)
		if town.ride>=0:
			town.pos+=way*town.speed*DT
			town.pos.y=town.land_y(town.pos)
			town.traffic1.seat(town.cars[town.ride],town.pos,town.yaw)
		else: town.speed=0.
		town.elapsed+=DT
		g.update(DT)
		for b in g.bodies:
			if b.state!="up": worst=maxf(worst,g.stretch(b))
		if each.is_valid(): each.call(f)
		if f%30==0: await process_frame
	return worst
func fine(b):
	for q in b.x: if not q.is_finite(): return false
	return true
func lowest(b):
	# How deep the deepest point is in the ground, and how high the lowest one hangs.
	var deep=0.
	var high=9.
	for i in b.x.size():
		var at=b.o+b.x[i]
		var y=at.y-b.r[i]-g.floor_y(at)
		deep=minf(deep,y)
		high=minf(high,y)
	return [deep,high]
func hits():
	begin_test()
	var i=town.york_car+1
	for v in [3.,8.,15.,30.,60.]:
		var w=person(0,home+way*14.,atan2(-way.z,way.x))
		car(i,home,way)
		var b=[null]
		var top=[0.]
		var worst=await roll(v,9.,(14.-2.)/v+.25,func(_f):
			if b[0]==null: b[0]=w.down
			if b[0]!=null: top[0]=maxf(top[0],b[0].o.y+b[0].x[2].y-town.land_y(b[0].o+b[0].x[2])))
		b=b[0]
		ok("hit at %d m/s"%v,b!=null)
		if b==null: continue
		var far=(b.n.position-w.n.position).length()
		var thrown=(b.o+b.x[2]-(home+way*14.)).dot(way)
		var want="rise" if v<4. else ("hurt" if v<9. else "dead")
		ok("  outcome at %d"%v,b.fate==want,"%s, thrown %.1f m, up to %.1f m, state %s"%[b.fate,thrown,top[0],b.state])
		ok("  no stretch at %d"%v,worst<.05 and fine(b),"%.1f %%"%(worst*100.))
		ok("  came to rest at %d"%v,b.asleep or b.state=="up" or w.down==null,"after %.1f s, speed %.2f"%[b.run,b.speed])
		var l=lowest(b)
		if b.state=="lie": ok("  lies on the ground at %d"%v,l[0]>-.03 and l[1]<.05,"deep %.3f gap %.3f"%l)
		g.reset()
	# Tunnelling: different starts within one step, three vehicles.
	var missed=0
	var tried=0
	for k in 40:
		var w=person(1,home+way*(9.+k*.05),0.)
		car(i if k%2 else town.york_car,home,way)
		for f in 14:
			town.speed=60.
			town.pos+=way*town.speed*(DT*(1.+k%3))
			town.pos.y=town.land_y(town.pos)
			town.traffic1.seat(town.cars[town.ride],town.pos,town.yaw)
			g.update(DT*(1.+k%3))
		tried+=1
		if w.down==null: missed+=1
		g.reset()
	ok("nobody slips through at 60 m/s",missed==0,"%d of %d missed"%[missed,tried])
	# Someone beside the road is left alone.
	var w=person(2,home+way*10.+Vector3(-way.z,0,way.x)*2.2)
	car(i,home,way)
	await roll(30.,1.)
	ok("a person at the side is not touched",w.down==null)
	g.reset()
	# Vehicle kinds
	for f in ["bus","tank","bike","tanker"]:
		var k=town.fleet.find_custom(func(row): return row[1]==f)
		if k<0: continue
		var n=town.customize(k,home,town.yaw)
		w=person(3,home+way*16.)
		car(town.cars.find(n),home,way)
		var seen1=[null]
		var worst=await roll(12.,6.,1.3,func(_f): if seen1[0]==null: seen1[0]=w.down)
		var b=seen1[0]
		ok("hit by a %s"%f,b!=null and fine(b) and worst<.05,"stretch %.1f %%"%(worst*100.)+(" state %s, %.1f m"%[b.state,(b.o+b.x[2]-home).dot(way)-16.] if b else ""))
		g.reset()
func drop_body(i,at,v):
	var w=person(i,at)
	var b=g.fall(w.n,w,func(_i,_p): return v)
	b.fate="dead"
	b.soaked=.4
	return b
func rest():
	begin_test()
	town.ride=-1
	# Steepest spot nearby
	var best=[home,1.]
	for k in 900:
		var p=home+Vector3(randf_range(-600,600),0,randf_range(-600,600))
		if not town.chunks.has(town.tile_coord(p)): continue
		if g.walls_near(Vector3(p.x,town.land_y(p),p.z),6.).size(): continue
		var up=g.slope_at(p)
		if up.y<best[1] and up.y>.80: best=[p,up.y]
	print("slope %.0f degrees"%rad_to_deg(acos(best[1])))
	town.pos=best[0]
	var b=drop_body(0,best[0],Vector3(3,2,1))
	var worst=await roll(0,10.)
	var l=lowest(b)
	ok("rests on a slope",b.asleep and l[0]>-.06 and l[1]<.06,"%.1f s deep %.3f gap %.3f stretch %.1f %%"%[b.run]+"" if false else "deep %.3f gap %.3f"%l)
	var at=b.n.position
	await roll(0,3.)
	ok("does not creep",at.distance_to(b.n.position)<.01)
	g.reset()
	# Against walls
	var c=town.chunks[town.origin_id][0]
	var o=town.relative(town.origin_id)
	var bad=0
	var through=0
	var loose=0
	var top=0.
	var n=0
	for h in c.homes:
		if not h.has("door") or n>=12: continue
		n+=1
		var q=h.door+h.out*3.
		var p=o+Vector3(q.x,0,q.y)
		town.pos=p
		b=drop_body(1,p,-Vector3(h.out.x,0,h.out.y)*[8.,16.,30.][n%3]+Vector3.UP*1.5)
		top=maxf(top,await roll(0,6.))
		for i in 15:
			var m=Vector2(b.o.x+b.x[i].x,b.o.z+b.x[i].z)
			for w in town.nearby_shapes(b.o):
				if b.o.y+b.x[i].y<w[2]-.2 and w[0].has_point(m) and Geometry2D.is_point_in_polygon(m,w[3]):
					var e=INF
					for k in w[3].size(): e=minf(e,m.distance_to(Geometry2D.get_closest_point_to_segment(m,w[3][k-1],w[3][k])))
					if e>.05: through+=1
		if not b.asleep: loose+=1
		if not fine(b): bad+=1
		g.reset()
	ok("walls hold",through==0 and bad==0,"%d walls, %d points inside"%[n,through])
	ok("settles by the wall",loose==0,"%d still moving"%loose)
	ok("no stretch at the wall",top<.05,"%.1f %%"%(top*100.))
	# Many random throws: no jitter, no endless flight
	loose=0
	bad=0
	top=0.
	var late=0.
	town.pos=home
	for k in 24:
		b=drop_body(2,home,Vector3(g.rng.randfn()*9.,g.rng.randf()*9.,g.rng.randfn()*9.))
		top=maxf(top,await roll(0,9.))
		if not b.asleep: loose+=1
		if not fine(b) or b.o.distance_to(home)>80.: bad+=1
		late=maxf(late,b.run if not b.asleep else 0.)
		l=lowest(b)
		if l[0]<-.05 or l[1]>.06:
			bad+=1
			print("odd rest ",l)
		g.reset()
	ok("24 throws all come to rest",loose==0 and bad==0,"%d loose %d bad stretch %.1f %%"%[loose,bad,top*100.])
	# Getting up
	b=drop_body(3,home,Vector3(2.5,.5,0))
	b.fate="rise"
	b.hp=.8
	var w=b.walker
	var jump=[0.,w.n.position]
	await roll(0,9.,INF,func(_f):
		var head=w.n.transform*w.n.get_meta("rig").get_bone_global_pose(4).origin
		if _f: jump[0]=maxf(jump[0],head.distance_to(jump[1]))
		jump[1]=head)
	ok("gets up and walks",w.down==null and w.on and w.fear>0.,"fear %.1f"%w.fear)
	ok("no jump on the way up",jump[0]<.16,"largest step of the head %.2f m"%jump[0])
	for f in 900:
		town.traffic1.stroll(w,DT) if w.fear<=0. else town.traffic1.flee(w,DT)
	ok("calms down later",w.fear<=0.)
func guns():
	begin_test()
	town.ride=-1
	town.gun=0
	var w=person(0,home+way*12.,0.)
	town.People.gait(w.n,0.,0.)
	await process_frame
	var eye=home+Vector3.UP*1.68
	for row in [["Head",[6,0,1.]],["Chest",[5,2,.5]],["Hips",[0,1,.5]],["LegL",[0,11,.6]],["ShinR",[13,14,.5]],["ForeL",[7,8,.5]],["ArmR",[4,9,.6]]]:
		w=person(0,home+way*12.,atan2(way.x,way.z))
		town.People.gait(w.n,0.,0.)
		var at=g.world_points(w.n)
		var goal=at[row[1][0]] if row[0]=="Head" else at[row[1][0]].lerp(at[row[1][1]],row[1][2])
		var d=(goal-eye).normalized()
		var far=g.shot_at(eye,d,190.,0)
		ok("bullet finds "+row[0],far>0. and w.n.get_meta("last_bone","")==row[0],"%s at %.1f m"%[w.n.get_meta("last_bone","-"),far])
		if row[0]=="Head": ok("  a headshot kills",w.down!=null and w.down.fate=="dead")
		if row[0]=="ShinR": ok("  a leg shot does not",w.down!=null and w.down.fate!="dead")
		await roll(0,2.5)
		ok("  falls down",w.down!=null and w.down.b_low() if false else w.down!=null and w.down.x[6].y<.9,"head at %.2f"%(w.down.x[6].y+w.down.o.y-g.floor_y(w.down.o) if w.down else -1.))
		g.reset()
	ok("a miss is a miss",g.shot_at(eye,Vector3.UP,190.,0)<0.)
	# Behind a house
	var c=town.chunks[town.origin_id][0]
	var o=town.relative(town.origin_id)
	var leaks=0
	var n=0
	for h in c.homes:
		if not h.has("door") or n>=15: continue
		var front=o+Vector3(h.door.x+h.out.x*4.,0,h.door.y+h.out.y*4.)
		front.y=town.land_y(front)
		var back=o+Vector3(h.mid.x-h.out.x*14.,0,h.mid.y-h.out.y*14.)
		back.y=town.land_y(back)
		if absf(back.y-front.y)>3.: continue
		n+=1
		w=person(1,back)
		var goal=w.n.position+Vector3.UP*1.2
		var e=front+Vector3.UP*1.6
		if g.shot_at(e,(goal-e).normalized(),190.,0)>=0.: leaks+=1
		g.reset()
	ok("walls stop bullets",leaks==0,"%d of %d went through"%[leaks,n])
	# The whole way through the game's own trigger: no paint on people.
	w=person(0,home+way*8.)
	var marks=town.marks.size()
	town.pos=home
	town.cam.global_position=eye
	town.shoot((w.n.position+Vector3.UP*1.2-eye).normalized())
	ok("no paint on people",w.down!=null and town.marks.back().get_child_count()==0)
func world():
	begin_test()
	var i=town.york_car+1
	town.ride=-1
	for k in 16:
		var b=drop_body(k,home+way*(k*1.5-10.),Vector3(1,1,0))
		b.pool=-1
		await roll(0,.4)
	await roll(0,6.)
	ok("at most ten bodies",g.bodies.size()<=10,str(g.bodies.size()))
	ok("pools are capped",g.pools.size()<=g.POOLS and g.pools.size()>0,"%d pools"%g.pools.size())
	town.gfx.level=0
	g.limit_bodies()
	ok("four on Low",g.bodies.size()==4)
	town.gfx.level=2
	for k in 300: g.drop(home+Vector3.UP,Vector3(1,2,1),.005)
	ok("splats stay in their pool",g.splat_i<g.SPLATS and g.splat_mm.multimesh.instance_count==g.SPLATS)
	# Panic
	town.pos=home
	var list=[]
	for k in 8: list.append(person(20+k,home+way*(4.+k*3.)))
	for w in list:
		w.a=0
		w.b=town.chunks[town.origin_id][0].links[0][0][0]
		w.trim0=0.
		w.trim1=0.
		w.side=3.
		w.p=Vector2(w.n.position.x,w.n.position.z)-Vector2(town.relative(w.id).x,town.relative(w.id).z)
	g.scare(home,40.)
	var before=list.map(func(w): return w.n.position.distance_to(home))
	for f in 240: for w in list: if w.fear>0.: town.traffic1.flee(w,DT)
	var away=0
	for k in list.size(): if list[k].n.position.distance_to(home)>before[k]+4.: away+=1
	ok("people run away",away>=6,"%d of 8"%away)
	# Rebase with bodies on the ground
	var at=town.pos
	town.trip("Times Square")
	ok("travel clears everything",g.bodies.is_empty() and g.parts.is_empty() and g.pools.is_empty())
	g.update(DT)
	ok("walkers come back clean",town.traffic1.walkers.all(func(w): return w.down==null and not w.n.has_meta("down")))
	town.trip("100 York")
	await settle(20000)
	begin_test()
	# The setting
	var car_i=town.york_car+1
	for level in 3:
		g.set_blood(level)
		g.rng.seed=8
		var pieces=0
		var bodies1=0
		for k in 5:
			var w=person(0,home+way*14.)
			car(car_i,home,way)
			await roll(48.,9.,.4)
			pieces+=g.parts.size()
			if w.down!=null: bodies1+=1
			if k<4: g.reset()
		var on=[g.splat_mm.visible,g.pool_mm.visible,pieces>0]
		ok("Blood %s"%g.LEVELS[level],bodies1==5 and on==[[true,true,true],[true,false,false],[false,false,false]][level],"splats, pools, loose limbs: %s"%str(on))
		g.reset()
	g.set_blood(1)
	var saved=town.gfx.pack()
	g.set_blood(0)
	town.gfx.unpack(saved)
	ok("setting is saved",g.blood==1)
	town.gfx.unpack({"level":2})
	ok("a save without it still loads, on Full",g.blood==0 and town.gfx.level==2)
	town.tab=5
	town.choose([0,32])
	ok("the menu button changes it",g.blood==1)
	g.set_blood(0)
	# Traffic past a body
	town.set_process(true)
	town.menu("")
	town.ride=-1
	town.travel(home,atan2(-way.x,-way.z))
	await until(20,func(): return town.traffic1.drivers.filter(func(d): return d.on and d.v>4. and d.n.position.distance_to(home)<150.).size()>2)
	var stuck=[]
	for k in 3:
		var list1=town.traffic1.drivers.filter(func(d): return d.on and d.v>4. and d not in stuck.map(func(q): return q[0]))
		if list1.is_empty(): break
		var d=list1[0]
		var p=d.n.position+Vector3(d.dir.x,0,d.dir.y)*22.
		var b=drop_body(30+k,p,Vector3.ZERO)
		stuck.append([d,b,p])
	await until(34,func(): return stuck.all(func(q): return not q[0].on or (q[0].n.position-q[2]).dot(Vector3(q[0].dir.x,0,q[0].dir.y))>3. or q[0].n.position.distance_to(q[2])>30.))
	var held=0
	for q in stuck: if q[0].on and q[0].n.position.distance_to(q[2])<28. and (q[0].n.position-q[2]).dot(Vector3(q[0].dir.x,0,q[0].dir.y))<3.: held+=1
	ok("traffic gets past a body",held==0,"%d of %d held"%[held,stuck.size()])
func cost():
	begin_test()
	town.ride=-1
	for k in 6: drop_body(k,home+way*(k*2.-6.),Vector3(3,3,1))
	var t=[]
	for f in 80:
		for b in g.bodies: 
			b.run=0.
			if f%20==0: for i in 15: b.p[i]-=Vector3(2,2.5,1)*b.h
		g.update(DT)
		t.append(g.spent)
		await process_frame
	t.sort()
	ok("6 moving bodies under 1.5 ms",t[40]<1.5,"median %.2f ms, slowest %.2f ms"%[t[40],t[-1]])
	await roll(0,12.)
	t=[]
	for f in 60:
		g.update(DT)
		t.append(g.spent)
		await process_frame
	t.sort()
	ok("asleep they cost almost nothing",t[30]<.25,"median %.3f ms with %d bodies"%[t[30],g.bodies.size()])
	var began=Time.get_ticks_usec()
	for k in 20: g.burst(home+Vector3.UP,way*12.+Vector3.UP*2.,1.)
	print("one large burst %.2f ms"%((Time.get_ticks_usec()-began)/20000.))
func more():
	begin_test()
	# Someone who belongs to the town, not to the pavement crowd
	var n=null
	for q in town.locals: if q.visible: n=q
	ok("there are locals to hit",n!=null)
	if n!=null:
		var kept=n.position
		n.position=home+way*10.
		n.position.y=town.land_y(n.position)
		car(town.york_car,home,way)
		await roll(12.,3.,.9)
		ok("a local can be hit",n.has_meta("down"),"lies %.1f m further"%n.position.distance_to(home+way*10.))
		g.reset()
		ok("a local gets back whole",not n.has_meta("down") and n.get_meta("gone")==0,"%.1f m from home"%n.position.distance_to(kept))
		n.position=kept
	# A helicopter that hovers low
	var heli=-1
	for i in town.cars.size(): if g.hull(town.cars[i]).rotor: heli=i
	ok("a helicopter was found",heli>=0)
	if heli>=0:
		var w=person(3,home+way*3.2)
		town.ride=heli
		town.speed=0.
		var tip=town.cars[heli]
		var done=false
		for step in 12:
			town.pos=home
			town.pos.y=town.land_y(home)-1.4+step*.15
			tip.transform=Transform3D(Basis().scaled(tip.scale),town.pos)
			g.car_ride=-1
			for f in 3: g.update(DT)
			if w.down!=null:
				done=true
				break
		ok("the rotor hits",done,"fate %s, lost %s"%[w.down.fate if w.down else "-",w.down.gone if w.down else "-"])
		g.reset()
		w=person(3,home+way*3.2)
		town.pos.y=town.land_y(home)+12.
		tip.position=town.pos
		g.car_ride=-1
		for f in 5: g.update(DT)
		ok("a high one does not",w.down==null)
	g.reset()
	town.ride=-1
	# Blood on a wall
	var got=near_wall()
	g.reset()
	g.burst(got[0],got[1]*8.,1.)
	# The headless renderer keeps no pictures, so ask the same ray that every drop asks.
	var hit=g.ray_walls(got[0],got[0]+got[1]*7.)
	var up=0
	for q in g.splat_c: if q.a>0.: up+=1
	ok("blood lands on walls",hit!=null and absf(hit[1].y)<.2 and up>3,"wall at %.1f m, %d marks"%[hit[0]*7. if hit else -1.,up])
	g.reset()
	# How many only stare when a car comes straight at them
	var still=0
	var aware=0
	for k in 60:
		var w=person(k%12,home+way*14.+Vector3(-way.z,0,way.x)*(k%7-3.)*.5)
		car(town.york_car,home,way)
		town.speed=15.
		g.warn_t=0.
		g.warn(DT)
		if w.fear>0.: aware+=1
		if w.freeze>1.: still+=1
		w.fear=0.
		w.freeze=0.
		w.on=false
	ok("everyone in its path notices the car",aware==60,"%d of 60"%aware)
	ok("about a quarter freeze",still>6 and still<26,"%d of 60"%still)
func near_wall():
	# A spot two metres in front of a house wall, looking at it.
	var c=town.chunks[town.origin_id][0]
	var o=town.relative(town.origin_id)
	for h in c.homes:
		if not h.has("door"): continue
		var r=Vector2(-h.out.y,h.out.x)
		for s in [-2.4,2.4,3.4,-3.4]:
			var p=o+Vector3(h.door.x+h.out.x*2.4+r.x*s,0,h.door.y+h.out.y*2.4+r.y*s)
			p.y=town.land_y(p)+1.2
			var d=-Vector3(h.out.x,0,h.out.y)
			var hit=g.ray_walls(p,p+d*5.)
			if hit!=null and hit[0]*5.>1. and hit[0]*5.<3.5 and absf(hit[1].y)<.2: return [p,d]
	return [home,way]
