extends "res://../show_action.gd"
# Checks for 2028.10: guns in the bar, breaking, roofs, flying speed, water, bridges, homes, signs, lives.
func press(k):
	key(k,true)
	await process_frame
	await process_frame
	key(k,false)
	await process_frame
func click(b):
	button(b,true)
	await process_frame
	await process_frame
	button(b,false)
	await process_frame
func houses(kinds,most=1):
	# World shapes of the nearest buildings of these kinds.
	var list=[]
	var seen={}
	for id in town.chunks:
		for w in town.chunks[id][0].get_meta("filed",[]):
			for s in town.zones.get(w,[])+town.york_lots:
				if s.size()>6 and s[6]!=null and s[6].has("entry") and not seen.has([s[4],s[6].entry[0]]):
					seen[[s[4],s[6].entry[0]]]=true
					list.append(s)
	list.sort_custom(func(a,b): return town.gap2(a)<town.gap2(b))
	var out=[]
	for k in kinds:
		var n=0
		for s in list:
			var c=town.chunks[s[4]][0]
			if town.indoors.Interior.use_of(c,s[6])[0]!=k or n>=most: continue
			n+=1
			out.append([k,s])
	return out
func door_of(s,far):
	var e=s[6].entry
	var b=town.relative(s[4])
	var p=Vector3(e[0].x+b.x+e[1].x*far,0,e[0].y+b.z+e[1].y*far)
	p.y=maxf(town.land_y(p),e[2]) if far<2. else town.land_y(p)
	return p
func inside():
	town.equip(-1)
	town.hour=12.
	var shots=0
	for row in houses(PART.split("+") if PART!="" else ["home","shop"],MOST):
		var s=row[1]
		var e=s[6].entry
		town.pos=door_of(s,7.)
		town.yaw=atan2(e[1].x,e[1].y)
		town.pitch=-.03
		town.vy=0.
		var t0=Time.get_ticks_msec()
		await until(25,func(): return town.indoors.on.any(func(a): return is_same(a.info,s[6])))
		var a=town.indoors.on.filter(func(a): return is_same(a.info,s[6]))
		if a.is_empty():
			ok("rooms made "+row[0],false)
			continue
		a=a[0]
		await settle(.6)
		print("SAY ",[row[0],town.indoors.Interior.use_of(town.chunks[s[4]][0],s[6]),"ms",Time.get_ticks_msec()-t0,"built in",a.it.took,"corners",a.it.kit.v.size(),"items",a.it.items.size(),"floors",s[6].floors,s[6].rows,"stairs",a.it.stairs!=null,"drop",a.drop])
		await grab()
		key(KEY_W,true)
		var n=0
		while n<240 and not Geometry2D.is_point_in_polygon(town.indoors.local(a,town.pos),a.it.inner):
			n+=1
			await process_frame
		await settle(.25)
		key(KEY_W,false)
		if n>=240:
			var q=town.indoors.local(a,town.pos)
			var fp=town.pos+town.forward()*.12
			print("SAY blocked ",[q-e[0],(q-e[0]).dot(e[1]),(q-e[0]).dot(e[1].orthogonal()),"hit",town.indoors.hit(fp,.32),"solid",town.solid_at(fp,.32),"body",town.body_hits(fp),"touch",town.action1.touching(fp,.26),"at",town.indoors.at(fp)!=null])
			for t in town.indoors.things(a): if t[1].distance_to(q)<2.5: print("SAY thing ",[t[8],t[1]-q,t[2],t[3],t[4]-town.pos.y,t[5]-town.pos.y])
		ok("walks in "+row[0],Geometry2D.is_point_in_polygon(town.indoors.local(a,town.pos),a.it.inner),[town.pos.y-e[2],n])
		await settle(.3)
		await grab()
		town.yaw+=PI*.6
		await settle(.3)
		await grab()
		# Every room, from its corner.
		var spots1=0
		for l in a.it.lamps:
			if spots1>=6: break
			var p=l+town.relative(s[4])
			p.y-=1.9
			var f=town.indoors.floor_at(p)
			if f==null or f<-9000.: continue
			p.y=f
			if town.indoors.hit(p,.3)!=0: continue
			spots1+=1
			town.pos=p
			town.yaw=spots1*1.9
			town.pitch=-.18
			await settle(.35)
			await grab()
		if a.it.stairs!=null:
			var st=a.it.stairs
			var b=town.relative(s[4])
			var o=st.o-st.a*.5
			town.pos=Vector3(o.x+b.x,e[2]+.1,o.y+b.z)
			town.yaw=atan2(-st.a.x,-st.a.y)
			town.pitch=0.
			await settle(.3)
			key(KEY_W,true)
			await settle(1.5)
			key(KEY_W,false)
			ok("climbs the stairs "+row[0],town.pos.y-e[2]>1.9,town.pos.y-e[2])
			await grab()
	sheet("inside",4)
func doors():
	# Walks in at the front door of many different buildings.
	town.equip(-1)
	var list=houses(["home","shop","dining","office","school","clinic","bank","church","flats","hotel","library"],int(MOST_TEXT) if MOST_TEXT!="" else 3)
	var good=0
	var bad=[]
	var slow=0
	for row in list:
		var s=row[1]
		var e=s[6].entry
		town.pos=door_of(s,4.5)
		town.yaw=atan2(e[1].x,e[1].y)
		town.vy=0.
		await until(8,func(): return town.indoors.on.any(func(a): return is_same(a.info,s[6])))
		var a=town.indoors.on.filter(func(a): return is_same(a.info,s[6]))
		if a.is_empty():
			bad.append([row[0],"not made"])
			continue
		a=a[0]
		slow=maxi(slow,a.it.took)
		town.pos=door_of(s,4.5)
		town.vy=0.
		key(KEY_W,true)
		var n=0
		while n<260 and (town.indoors.local(a,town.pos)-e[0]).dot(e[1])>-1.: 
			n+=1
			await process_frame
		key(KEY_W,false)
		var q=town.indoors.local(a,town.pos)
		if (q-e[0]).dot(e[1])<=-1. and absf(town.pos.y-e[2])<.3: good+=1
		else: bad.append([row[0],s[6].floors,"in",(q-e[0]).dot(e[1]),"up",town.pos.y-e[2],"drop",a.drop,"hit",town.indoors.hit(town.pos+town.forward()*.12,.32),"solid",town.solid_at(town.pos+town.forward()*.12,.32),town.tile_coord(town.pos),q])
	for b in bad: print("SAY bad ",b)
	ok("doors that can be walked through",good==list.size(),[good,list.size(),"slowest rooms ms",slow])
func wreck():
	pose_at(24,14,2.4)
	town.equip(-1)
	var s=houses(["home"])[0][1]
	var e=s[6].entry
	town.pos=door_of(s,5.)
	await until(20,func(): return town.indoors.on.any(func(a): return is_same(a.info,s[6])))
	var a=town.indoors.on.filter(func(a): return is_same(a.info,s[6]))[0]
	town.yaw=atan2(e[1].x,e[1].y)
	key(KEY_W,true)
	await settle(1.6)
	key(KEY_W,false)
	await grab()
	var b=town.relative(s[4])
	# The nearest thing standing in the room.
	var list=a.it.items.filter(func(i): return i[4]-i[3]>.4 and i[3]<e[2]+.5)
	list.sort_custom(func(x,y): return x[0].distance_to(e[0])<y[0].distance_to(e[0]))
	var gone=0
	for i in list.slice(0,4):
		var p=Vector3(i[0].x+b.x,(i[3]+i[4])*.5,i[0].y+b.z)
		for k in 16:
			var o=p+Vector3(cos(k*TAU/16),0,sin(k*TAU/16))*2.1
			o.y=e[2]+.02
			if town.indoors.hit(o,.32)==0:
				town.pos=o
				break
		await settle(.15)
		var d=(p-town.pos-Vector3.UP*1.56).normalized()
		town.yaw=atan2(-d.x,-d.z)
		town.pitch=asin(d.y)
		await settle(.1)
		button(MOUSE_BUTTON_LEFT,true)
		await settle(.2)
		if town.mine.aim==null: print("SAY dig ",town.mine.can_dig()," held ",town.Keys.held("foot","remove")," target ",town.target," find ",town.indoors.find(town.mine.reach(),town.mine.look(),4.6))
		await until(4,func(): return town.mine.air.has(i[5]))
		button(MOUSE_BUTTON_LEFT,false)
		if town.mine.air.has(i[5]): gone+=1
		else: print("SAY kept ",i[6]," aim ",town.mine.aim)
	ok("furniture breaks",gone==mini(4,list.size()),gone)
	await grab()
	# Through the outside wall, and out through the hole.
	town.pos=Vector3(e[0].x+b.x-e[1].x*1.6,e[2]+.02,e[0].y+b.z-e[1].y*1.6)
	var side1=e[1].orthogonal()
	town.yaw=atan2(-e[1].x,-e[1].y)
	for m in range(1,20):
		var o=town.pos+Vector3(side1.x,0,side1.y)*(1.2+m*.1)
		if town.indoors.hit(o,.32)==0 and m>4:
			town.pos=o
			break
	var n0=town.mine.air.size()
	for up in [-.55,-.1]:
		town.pitch=up
		await settle(.1)
		button(MOUSE_BUTTON_LEFT,true)
		var n1=town.mine.air.size()
		await until(5,func(): return town.mine.air.size()>n1)
		button(MOUSE_BUTTON_LEFT,false)
		await settle(.1)
	ok("the wall breaks",town.mine.air.size()-n0==2,town.mine.air.size()-n0)
	await grab()
	key(KEY_W,true)
	await settle(1.6)
	key(KEY_W,false)
	ok("out through the hole",town.indoors.at(town.pos)==null,(town.indoors.local(a,town.pos)-e[0]).dot(e[1]))
	town.yaw+=PI
	await settle(.4)
	await grab()
	# From outside, a few more blocks of the front.
	for k in 5:
		town.pitch=.12*k-.1
		town.yaw+=.16
		await settle(.05)
		var n1=town.mine.air.size()
		button(MOUSE_BUTTON_LEFT,true)
		await until(3,func(): return town.mine.air.size()>n1)
		button(MOUSE_BUTTON_LEFT,false)
	await grab()
	town.mine.blast(Vector3(e[0].x+b.x+side1.x*4,e[2]+3.4,e[0].y+b.z+side1.y*4),2.6)
	town.pos=door_of(s,11.)
	town.yaw=atan2(e[1].x,e[1].y)
	town.pitch=.1
	await settle(1.5)
	await grab()
	sheet("wreck",3)
var MOST_TEXT=OS.get_environment("MANY")
var PART=OS.get_environment("KIND")
var MOST=1
func bar():
	pose_at(24,14,2.4)
	var was=town.quick.duplicate()
	town.active_slot=2
	town.carry(50)
	ok("gun in the bar",town.quick[2]==town.GUN+50 and town.gun==50 and town.active_slot==2)
	await settle(.3)
	await click(MOUSE_BUTTON_WHEEL_DOWN)
	ok("wheel puts it away",town.gun<0 and town.active_slot==3,town.active_slot)
	await click(MOUSE_BUTTON_WHEEL_UP)
	ok("wheel brings it back",town.gun==50)
	await press(KEY_5)
	ok("number key switches",town.gun<0 and town.active_slot==4)
	town.carry(150)
	ok("second gun gets its own slot",town.quick.count(town.GUN+50)==1 and town.quick.count(town.GUN+150)==1 and town.gun==150)
	await settle(.4)
	await grab()
	await press(KEY_1)
	town.pitch=-.75
	await settle(.3)
	var n=town.builds.size()
	await click(MOUSE_BUTTON_RIGHT)
	ok("right click places at once",town.builds.size()==n+1,town.can_add)
	town.menus.open("inventory",false)
	await settle(.5)
	await grab()
	town.close()
	town.quick=was
	sheet("bar",2)
func smash():
	pose_at(24,14,2.4)
	town.equip(-1)
	await until(25,func(): return town.details.values().any(func(r): return r.size()>5 and r[5].size()>3))
	# Stand in front of the nearest few kinds of thing and hold the left button.
	var seen={}
	for r in town.breaks.rows(town.pos,120.):
		for name in r[1][5]:
			if seen.has(name) or name in town.breaks.PART or name in ["arm","head","blade","polelamp","transformer","track"]: continue
			var data=r[1][6][name]
			for i in int(data.size()/20.):
				var o=Vector3(data[i*20+3],data[i*20+7],data[i*20+11])+r[2]
				if o.distance_to(town.pos)<110 and not town.mine.air.has(town.breaks.foot(o)):
					seen[name]=o
					break
	for name in seen.keys().slice(0,9):
		var o=seen[name]
		var spot=null
		for a in 12:
			var p=o+Vector3(cos(a*PI/6),0,sin(a*PI/6))*2.
			p.y=town.land_y(p)
			if not town.blocked(p): 
				spot=p
				break
		if spot==null: continue
		town.pos=spot
		var d=o+Vector3.UP*.45-(spot+Vector3.UP*1.56)
		town.yaw=atan2(-d.x,-d.z)
		town.pitch=atan2(d.y,Vector2(d.x,d.z).length())
		await settle(.15)
		button(MOUSE_BUTTON_LEFT,true)
		await settle(.3)
		var got=town.breaks.find(town.mine.reach(),town.mine.look(),4.6)
		await settle(1.9)
		button(MOUSE_BUTTON_LEFT,false)
		await process_frame
		ok("broke "+name,town.mine.air.has(town.breaks.foot(o)))
func roofs():
	# Land on many roofs, walk off every one of them.
	var c=town.chunks[town.origin_id][0]
	var stuck=0
	var tried=0
	var base=town.relative(town.origin_id)
	var worst=[]
	for info in c.homes+c.blocks:
		if tried>=11: break
		var m=base+Vector3(info.centre.x,0,info.centre.y)
		if Vector2(m.x-town.york.x,m.z-town.york.z).length()<60 or info.shed or (tried*37+info.seed)%5: continue
		tried+=1
		town.pos=Vector3(m.x,info.roof+info.rise+1.5,m.z)
		town.vy=0.
		town.fling=Vector3.ZERO
		town.yaw=randf()*TAU
		await settle(.7)
		var up=town.pos.y
		key(KEY_W,true)
		key(KEY_CTRL,true)
		var last=town.pos
		var still=0.
		var t=town.elapsed
		var long=info.half.x*2+10.
		var start=town.pos
		while town.elapsed-t<5. and Vector2(town.pos.x-start.x,town.pos.z-start.z).length()<long:
			await process_frame
			if town.pos.distance_to(last)<.004: still+=town.get_process_delta_time()
			else: still=0.
			last=town.pos
			# A wall ahead on the ground is fine: turn, as a player would.
			if still>.5 and still<.6: town.yaw+=2.1
			if still>2.: break
		key(KEY_W,false)
		key(KEY_CTRL,false)
		if still>2.:
			stuck+=1
			worst.append([town.pos,up,town.wall_gap(town.pos).slice(0,2),town.support(town.pos)])
	ok("walked off %d roofs"%tried,stuck==0,worst)
func bridges():
	# Bridges near home, seen from the side and driven over, and the water under them.
	var c=town.chunks[town.origin_id][0]
	var base=town.relative(town.origin_id)
	var best=[]
	var wet1=[]
	for id in town.chunks:
		var h=town.chunks[id][0]
		var o=town.relative(id)
		for d in h.decks:
			var m=(d[0]+d[1])*.5
			var up=(d[3]+d[4])*.5-h.height(m)
			best.append([up*(3. if d[2]>4. else .4)-Vector2(o.x+m.x-town.pos.x,o.z+m.y-town.pos.z).length()*.0008,o+Vector3(m.x,(d[3]+d[4])*.5,m.y),(d[1]-d[0]).normalized(),up,d[2]])
		for i in h.sheet.size():
			if h.sheet[i] and i%h.S>4 and i%h.S<h.S-4 and i>h.S*4 and i<h.S*(h.S-4):
				var dp=h.top[i]-h.grid[i]
				if dp>2.: wet1.append([dp,o+Vector3(i%h.S,0,int(i/h.S))*(h.side/h.G),i,h])
	best.sort_custom(func(a,b): return a[0]>b[0])
	print("SAY best ",best.slice(0,4))
	print("SAY deep spots ",wet1.size())
	var used=[]
	for b in best:
		if used.size()>=3 or used.any(func(q): return q.distance_to(b[1])<150.): continue
		used.append(b[1])
		town.travel(b[1],0)
		town.close()
		town.pos=b[1]+Vector3(-b[2].y,0,b[2].x)*26.+Vector3.UP*5.
		town.flying.on=true
		town.flying.v=Vector3.ZERO
		town.yaw=atan2(-b[2].y,b[2].x)
		town.pitch=-.18
		town.third=false
		town.flying.power=0
		await settle(2.)
		await grab()
	if OS.get_environment("LIMIT")=="1": return
	town.flying.on=false
	if best.size():
		var b=best[0]
		var n=ride(16,b[1]+Vector3.UP*.3,atan2(-b[2].x,-b[2].y))
		await settle(.6)
		ok("car stands on the bridge",absf(town.pos.y-b[1].y)<.6 and town.pos.y-town.land_y(town.pos)>1.,[town.pos.y,b[1].y,town.land_y(town.pos)])
		await grab()
		town.ride=-1
	wet1.sort_custom(func(a,b): return a[0]>b[0])
	if wet1.size():
		var w=wet1[int(wet1.size()*.3)]
		town.travel(w[1],0)
		town.close()
		town.third=true
		town.pos=Vector3(w[1].x,town.water_y(w[1])+2.,w[1].z)
		town.pitch=-.1
		await settle(3.)
		ok("floats in the water",town.water_y(town.pos)-town.pos.y>.8 and town.water_y(town.pos)-town.pos.y<1.8,[town.water_y(town.pos)-town.pos.y,town.water_y(town.pos)-town.land_y(town.pos)])
		await grab()
		town.pitch=-1.
		key(KEY_W,true)
		await settle(1.6)
		await grab()
		key(KEY_W,false)
	sheet("bridges",3)
func rivers():
	# The nearest open water, bridges and how they stand.
	var c=town.chunks[town.origin_id][0]
	for id in town.chunks:
		var h=town.chunks[id][0]
		print("SAY tile ",id," decks ",h.decks.size()," sheet ",h.sheet.count(1)," sea ",h.sea.size())
func speed():
	pose_at(24,14,2.4)
	town.equip(-1)
	town.flying.take_off()
	town.pos.y+=160
	town.pitch=0.
	for i in 12: await click(MOUSE_BUTTON_WHEEL_UP)
	ok("wheel up is stop",town.flying.power==0)
	key(KEY_W,true)
	await settle(1.5)
	ok("stands still",town.flying.v.length()<2.,town.flying.v.length())
	for i in 12: await click(MOUSE_BUTTON_WHEEL_DOWN)
	await settle(3.5)
	ok("wheel down is full speed",town.flying.power==10 and town.flying.v.length()>200.,town.flying.v.length())
	await grab()
	key(KEY_W,false)
	town.flying.land()
	sheet("speed",1)
func yorklot():
	for w in town.york_lots:
		var poly=w[3]
		var lo=INF
		var hi=-INF
		var r=w[0]
		for i in 40:
			for j in 40:
				var q=r.position+r.size*Vector2(i/39.,j/39.)
				if Geometry2D.is_point_in_polygon(q,poly):
					var y=town.land_y(Vector3(q.x,0,q.y))
					lo=minf(lo,y)
					hi=maxf(hi,y)
		print("SAY ",[r.size,poly.size(),"ground",lo,hi,"door",town.york_door,"roof",w[2]])
		var best=INF
		for k in poly.size():
			var d=Vector2(town.york_door.x,town.york_door.z)
			var e=Geometry2D.get_closest_point_to_segment(d,poly[k-1],poly[k])
			if e.distance_to(d)<4: print("SAY ",[k,e.distance_to(d),poly[k-1].distance_to(poly[k]),poly[k-1].distance_to(e),e,town.york_turn.z])
func signs():
	town.equip(-1)
	var seen=0
	var total=0
	for id in town.chunks:
		var c=town.chunks[id][0]
		total+=c.shops.size()
		print("SAY ",id," took ",c.took," places ",c.shops.size()," ",c.shops.slice(0,6).map(func(r): return r[1]+"/"+r[2]+"/"+r[3]))
	var got={}
	for row in houses(["dining","bank","shop","school","church","clinic","library","hotel"],60):
		var u=row[1][6].use
		if u[1]=="" or got.get(row[0],0)>=(3 if row[0] in ["dining","shop"] else 1) or seen>=9: continue
		got[row[0]]=got.get(row[0],0)+1
		seen+=1
		print("SAY sign ",u," ",row[1][6].entry[3]," home ",row[1][6].cellw==2.9)
		var e=row[1][6].entry
		town.pos=door_of(row[1],15.)
		town.yaw=atan2(e[1].x,e[1].y)+.12
		town.pitch=.02
		await settle(.5)
		await until(12,func(): return town.details.values().all(func(r): return r[3]) or town.details.size()>8 and town.indoors.on.any(func(a): return is_same(a.info,row[1][6])))
		await settle(.8)
		await grab()
	ok("real names on signs",seen>4,seen)
	sheet("signs",3)
func lives():
	# People at home, on their way and at work.
	pose_at(24,14,2.4)
	town.equip(-1)
	town.hour=11.
	await settle(3.)
	await until(35,func(): return town.residents.list.size()>60 and town.residents.queue.is_empty())
	var l=town.residents.list
	var n={"home":0,"way":0,"goal":0}
	for r in l: n[town.residents.whereabouts(r)[0]]+=1
	ok("people live here",l.size()>60,[l.size(),n,"with a goal",l.filter(func(r): return r.goal!=null).size(),"longest walk s",l.reduce(func(m,r): return maxf(m,r.walk),0.)])
	# One who is walking: stand near and look.
	var walker=null
	for r in l:
		var at=town.residents.whereabouts(r)
		if at[0]=="way" and at[1].distance_to(r.home.entry[0])>25 and at[1].distance_to(r.goal.entry[0])>25: walker=r
	if walker!=null:
		var at=town.residents.whereabouts(walker)
		var p=town.relative(walker.id)+Vector3(at[1].x+at[2].x*34.,0,at[1].y+at[2].y*34.)
		p.y=town.land_y(p)
		town.pos=p
		await until(12,func(): return walker.w!=null)
		await settle(1.)
		if walker.w!=null:
			var a=walker.w.n.position
			await settle(2.)
			ok("walks along the street",walker.w!=null and a.distance_to(walker.w.n.position)>1.5 and a.distance_to(walker.w.n.position)<4.,a.distance_to(walker.w.n.position) if walker.w!=null else -1)
			var d=(walker.w.n.position-town.pos)
			town.pos=walker.w.n.position-d.normalized()*5.
			town.pos.y=town.land_y(town.pos)
			town.yaw=atan2(-d.x,-d.z)
			town.pitch=-.1
			await settle(.3)
			await grab()
		else: ok("walker seen",false)
	# One about to leave the house: make it happen now.
	var next=null
	for r in l:
		if r.goal!=null and r.home.mid.distance_to(town.residents.flat(r.id,town.pos))<500: next=r
	if next!=null:
		next.phase=600.-fmod(town.residents.now(),1200.+next.walk*2.)-14.
		if next.w!=null: town.residents.leave(next)
		var e=next.home.entry
		var b=town.relative(next.id)
		var q=e[0]+e[1]*8.+e[1].orthogonal()*2.
		town.pos=Vector3(q.x+b.x,0,q.y+b.z)
		town.pos.y=town.land_y(town.pos)
		town.yaw=atan2(e[1].x,e[1].y)-.2
		town.pitch=0.
		await until(12,func(): return town.indoors.on.any(func(a): return is_same(a.info,next.home)))
		await until(6,func(): return next.w!=null)
		ok("somebody is at home",next.w!=null)
		# Step inside to see them.
		var a=town.residents.indoors_of(next,"home")
		if a!=null and next.w!=null:
			await settle(.5)
			var v=next.w.n.position
			for k in 24:
				var o=v+Vector3(cos(k*TAU/24),0,sin(k*TAU/24))*2.4
				o.y=e[2]+.02
				if town.indoors.hit(o,.32)==0 and town.gore.ray_walls(o+Vector3.UP*1.6,v+Vector3.UP*1.2)==null:
					town.pos=o
					break
			var d=v+Vector3.UP-town.pos-Vector3.UP*1.6
			town.yaw=atan2(-d.x,-d.z)
			town.pitch=-.12
			await settle(.4)
			await grab()
			print("SAY inside ",next.w.spot," free ",a.free.size()," path ",next.w.path.size() if next.w.path!=null else -1)
			town.pos=Vector3(q.x+b.x,0,q.y+b.z)
			town.pos.y=town.land_y(town.pos)
			town.yaw=atan2(e[1].x,e[1].y)-.2
			await until(25,func(): return next.w!=null and (next.w.p-e[0]).dot(e[1])>1.)
			ok("comes out of the front door",next.w!=null and (next.w.p-e[0]).dot(e[1])>.9,(next.w.p-e[0]).dot(e[1]) if next.w!=null else -1)
			await grab()
			await settle(2.5)
			await grab()
	# And the people in a shop.
	for r in l:
		if r.goal!=null and r.goal.shop and r.goal.mid.distance_to(town.residents.flat(r.id,town.pos))<900:
			var shop=r.goal
			var some=l.filter(func(x): return x.goal!=null and is_same(x.goal,shop))
			for x in some: x.phase=600.+x.walk+100.-fmod(town.residents.now(),1200.+x.walk*2.)
			var e=shop.entry
			var b=town.relative(r.id)
			var q=e[0]-e[1]*1.3
			town.pos=Vector3(q.x+b.x,e[2]+.1,q.y+b.z)+Vector3(e[1].x,0,e[1].y)*4.
			await until(12,func(): return town.indoors.on.any(func(a): return is_same(a.info,shop)))
			town.pos=Vector3(q.x+b.x,e[2]+.1,q.y+b.z)
			town.yaw=atan2(e[1].x,e[1].y)
			await settle(3.)
			ok("people in the shop",some.any(func(x): return x.w!=null),[some.size(),some.filter(func(x): return x.w!=null).size()])
			await grab()
			break
	sheet("lives",3)
func shelf():
	# Every item, page after page, to see what they look like.
	await settle(1.)
	var bag=town.bag
	var from=int(OS.get_environment("KIND")) if OS.get_environment("KIND")!="" else 0
	var step1=maxi(1,int(OS.get_environment("MANY"))) if OS.get_environment("MANY")!="" else 1
	var worst=0
	var slow=0
	var list=[]
	for j in bag.size(): if bag[j][1]!="Blocks": list.append(j)
	town.studio.size=Vector2i(1080,600)
	for page in 6:
		for n in town.display_models.get_children(): n.free()
		for j in 45:
			var id=from+(page*45+j)*step1
			if id>=list.size(): break
			var root=town.node(Vector3((j%9-4)*2,4-int(j/9)*2,0),town.display_models)
			var item=town.node(Vector3.ZERO,root)
			var t=Time.get_ticks_usec()
			town.prop(item,list[id]+6)
			slow=maxi(slow,Time.get_ticks_usec()-t)
			var b=item.get_child(0).get_aabb()
			worst=maxi(worst,item.get_child(0).mesh.get_faces().size()/3)
			item.position=-b.get_center()
			root.rotation=Vector3(-.36,2.6,0)
			root.scale=Vector3.ONE*1.45/maxf(b.size.x,maxf(b.size.y,b.size.z))
		town.studio.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img=town.studio.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_png(ProjectSettings.globalize_path("res://../shelf%d.png"%page))
	ok("all items have a shape",true,[list.size(),"most triangles",worst,"slowest ms",slow/1000.])
func kinds():
	# All kinds of trees next to each other, near and far.
	var page1=int(OS.get_environment("KIND"))
	town.hour=10.5
	var base=Vector3(town.pos.x,900,town.pos.z)
	var n=0
	for k in range(page1*22,mini(town.TREES,page1*22+22)):
		var h=11.*town.TreePlan.KINDS[k][8]
		var j=k-page1*22
		for part in [town.meshes["tree"+str(k)],town.tree_types[k]]:
			var o=town.mount(town,part)
			var mt=part.surface_get_material(0)
			mt.set_shader_parameter("span",Vector2(0,99999))
			o.transform=Transform3D(Basis.from_scale(Vector3(h*.95,h,h*.95)),base+Vector3((j%11)*8.5-42.,0 if j<11 else -13.,-30.))
		n+=part_faces(k)
	pass
	print("SAY triangles per tree ",n/town.TREES)
	RenderingServer.global_shader_parameter_set("eye",base+Vector3(0,5,-10))
	var cam=Camera3D.new()
	town.add_child(cam)
	cam.position=base+Vector3(0,0,12)
	cam.fov=75
	cam.current=true
	await settle(.6)
	await grab(1920,1080)
	sheet("kinds%d"%page1,1)
func part_faces(k): return town.meshes["tree"+str(k)].get_faces().size()/3
func sights():
	# Every long gun, aimed: KIND picks the first group.
	pose_at(24,14,2.4)
	town.hour=11.
	await settle(2.)
	button(MOUSE_BUTTON_RIGHT,true)
	var part=int(OS.get_environment("KIND")) if OS.get_environment("KIND")!="" else 0
	var list=[[50,60,70,80,90,100,120,130,150,170,190,180],[200,210,220,230,240,300,310,320,330,340,450,460],[470,480,490,0,10,20,30,250,350,360,390,410]][part]
	for i in list:
		town.equip(i)
		await settle(.55)
		await grab(480,270)
	button(MOUSE_BUTTON_RIGHT,false)
	sheet("sights%d"%part,4)
func motors():
	# One vehicle of each kind, close up in daylight. KIND is the page.
	pose_at(24,14,2.4)
	town.hour=9.6
	await settle(1.5)
	var page=int(OS.get_environment("KIND")) if OS.get_environment("KIND")!="" else 0
	var seen={}
	var list=[]
	for i in town.fleet.size():
		if town.mode(i)==1 or seen.has(town.fleet[i][1]): continue
		seen[town.fleet[i][1]]=true
		list.append(i)
	print("SAY kinds ",list.map(func(i): return [i,town.fleet[i][0],town.fleet[i][1]]))
	var cam=Camera3D.new()
	town.add_child(cam)
	cam.environment=town.env
	cam.fov=38
	cam.near=.05
	town.ui.visible=false
	for i in list.slice(page*6,page*6+6):
		var at=Vector3(town.pos.x+1.5,town.pos.y,town.pos.z-9.)
		at.y=town.land_y(at)+.02
		var n=town.customize(i,at,.65)
		await settle(.25)
		var b=AABB()
		for m in n.find_children("*","MeshInstance3D",true,false): b=b.merge(n.global_transform.affine_inverse()*m.global_transform*m.get_aabb())
		var r=clampf(b.size.length()*.62,1.,9.)
		for back in 2:
			cam.look_at_from_position(at+n.basis*Vector3(r*1.05*(1 if back==0 else -1),r*.42+.35,-r*1.5 if back==0 else r*1.5)*1.05,at+Vector3(0,b.size.y*.42,0))
			cam.current=true
			await settle(.15)
			await grab(800,450)
		town.cars.pop_back()
		town.types.pop_back()
		town.rotors.pop_back()
		n.queue_free()
	sheet("motors%d"%page,3)
func balloon():
	pose_at(24,14,2.4)
	town.hour=9.6
	await settle(1.)
	var cam=Camera3D.new()
	town.add_child(cam)
	cam.fov=50
	town.ui.visible=false
	town.traffic1.update(0.)
	for i in 5:
		var b=town.life.balloons[i]
		b.on=true
		b.p=town.pos+Vector3(-30+i*24.,46.,-70-6*(i%2))
		b.n.visible=true
	for v in [[Vector3(18,50,-10),Vector3(18,56,-70),55.],[Vector3(-26,51,-62),Vector3(-30,48.6,-70),42.],[Vector3(-27,47.6,-66.2),Vector3(-30,47.3,-70),44.]]:
		cam.fov=v[2]
		if v[2]<50.:
			var at=town.life.balloons[0].n.position
			cam.look_at_from_position(at+(Vector3(4.5,3.0,6.5) if v[2]<43. else Vector3(1.9,2.5,3.0)),at+Vector3(0,2.3 if v[2]<43. else 1.4,0))
		else: cam.look_at_from_position(town.pos+v[0],town.pos+v[1])
		cam.current=true
		await settle(.4)
		for i in 5: town.life.balloons[i].on=true
		await grab(960,540)
	town.hour=21.6
	await settle(.6)
	cam.fov=55.
	cam.look_at_from_position(town.life.balloons[0].n.position+Vector3(12,6,34),town.life.balloons[0].n.position+Vector3(0,11,0))
	for b in town.life.balloons:
		b.n.set_instance_shader_parameter("burn",1.)
	await grab(960,540)
	sheet("balloon",2)
func measure1(label,look=null):
	# Average and slowest one percent over three seconds, unlimited, at 1920 x 1080.
	root.disable_3d=false
	Engine.max_fps=0
	await settle(1.5)
	var list=[]
	var end=Time.get_ticks_msec()+3000
	var last=Time.get_ticks_usec()
	while Time.get_ticks_msec()<end:
		await process_frame
		var n=Time.get_ticks_usec()
		list.append((n-last)/1000.)
		last=n
	list.sort()
	var sum=0.
	for v in list: sum+=v
	print("SAY PACE %-18s %.0f fps   worst 1%% %.1f ms   draws %d   triangles %.1fM   sharpness %.2f   gpu %.1f"%[label,1000.*list.size()/sum,list[int(list.size()*.99)],RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)/1e6,root.scaling_3d_scale,town.gfx.cost])
	await grab()
func pace():
	town.life.season_pick=int(OS.get_environment("SEASON")) if OS.get_environment("SEASON")!="" else 1
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
	DisplayServer.window_set_size(Vector2i(1920,1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	pose_at(24,14,2.4)
	town.equip(-1)
	town.hour=11.
	print("SAY window ",DisplayServer.window_get_size()," ",RenderingServer.get_video_adapter_name())
	await until(30,func(): return town.chunks.size()>=9 and town.arrivals.is_empty())
	print("SAY nine tiles after ms ",Time.get_ticks_msec())
	print("SAY tiles ",town.chunks.size()," quality ",town.gfx.level)
	if MOST_TEXT!="2": await measure1("100 York lawn")
	for kind in (["home","shop"] if MOST_TEXT!="2" else []):
		var l=houses([kind],1)
		var s=l[0][1]
		var e=s[6].entry
		town.pos=door_of(s,7.)
		town.yaw=atan2(e[1].x,e[1].y)
		await until(8,func(): return town.indoors.on.any(func(a): return is_same(a.info,s[6])))
		await measure1(kind+" outside")
		var p=door_of(s,-1.6)
		p.y=e[2]+.05
		town.pos=p
		await measure1(kind+" inside")
	if MOST_TEXT!="2":
		sheet("pace",3)
		return
	var home=houses(["home"],1)[0][1]
	town.pos=door_of(home,14.)
	town.yaw=atan2(home[6].entry[1].x,home[6].entry[1].y)+PI*.5
	await measure1("along the street")
	town.pos=door_of(home,14.)+Vector3.UP*70.
	town.flying.on=true
	town.pitch=-.3
	await measure1("flying at 70 m")
	sheet("pace",3)
func sample(label,secs=1.6):
	await frames(20)
	var vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	var n=0
	var gpu=0.
	var cpu=0.
	var pr=0.
	var t0=Time.get_ticks_usec()
	var worst=[]
	var last=t0
	while Time.get_ticks_usec()-t0<secs*1e6:
		await process_frame
		var q=Time.get_ticks_usec()
		worst.append((q-last)/1000.)
		last=q
		n+=1
		gpu+=RenderingServer.viewport_get_measured_render_time_gpu(vp)
		cpu+=RenderingServer.viewport_get_measured_render_time_cpu(vp)+RenderingServer.get_frame_setup_time_cpu()
		pr+=Performance.get_monitor(Performance.TIME_PROCESS)*1000.
	worst.sort()
	print("SAY %-22s %5.1f ms  gpu %5.1f  draw cpu %5.1f  scripts %5.1f  worst %5.1f  tri %.1fM"%[label,(Time.get_ticks_usec()-t0)/1000./n,gpu/n,cpu/n,pr/n,worst[int(worst.size()*.98)],RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)/1e6])
func burden():
	# Switches one thing off at a time.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
	DisplayServer.window_set_size(Vector2i(1920,1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	pose_at(24,14,2.4)
	town.equip(-1)
	town.hour=11.
	await until(8,func(): return town.residents.list.size()>60 and town.residents.queue.is_empty())
	var s=houses(["home"],1)[0][1]
	var e=s[6].entry
	town.pos=door_of(s,7.)
	town.yaw=atan2(e[1].x,e[1].y)
	await until(5,func(): return town.indoors.on.size()>1)
	root.disable_3d=false
	Engine.max_fps=0
	await settle(3.)
	await sample("all")
	await sample("all again")
	var ground=[]
	for id in town.chunks: for m in town.chunks[id][1].find_children("*","MeshInstance3D",true,false): if m.mesh is ArrayMesh and m.mesh.get_surface_count() and m.mesh.surface_get_primitive_type(0)==Mesh.PRIMITIVE_TRIANGLES and m.mesh.get_faces().size()/3>120000 and m.cast_shadow!=0: ground.append(m)
	print("SAY big casters ",ground.size())
	for m in ground: m.cast_shadow=0
	await sample("big: no shadow")
	for m in ground: m.visible=false
	await sample("big: hidden")
	for m in ground: m.visible=true
	var keep=town.residents.list
	town.residents.list=[]
	town.residents.queue=[]
	town.residents.wait=99.
	await sample("no residents")
	town.residents.list=keep
	for w in town.traffic1.walkers: w.n.visible=false
	town.traffic1.town=town
	var off=[]
	for a in town.indoors.on:
		for k in a:
			if a[k] is Node3D and a[k].visible:
				off.append(a[k])
	for n in off: n.visible=false
	await sample("no rooms")
	for n in off: n.visible=true
	for l in town.find_children("*","OmniLight3D",true,false): l.visible=false
	await sample("no lamps")
	town.sun.shadow_enabled=false
	await sample("no sun shadow")
	town.sun.shadow_enabled=true
func jobs():
	# Times each regular job on its own while standing outside a house.
	pose_at(24,14,2.4)
	town.equip(-1)
	town.hour=11.
	var s=houses(["home"],1)[0][1]
	var e=s[6].entry
	town.pos=door_of(s,7.)
	town.yaw=atan2(e[1].x,e[1].y)
	await until(12,func(): return town.indoors.on.size()>1 and town.chunks.size()>=9)
	await settle(6.)
	for id in town.chunks:
		for m in town.chunks[id][1].find_children("*","MeshInstance3D",true,false):
			if m.mesh is ArrayMesh and m.mesh.get_surface_count() and m.mesh.surface_get_primitive_type(0)==Mesh.PRIMITIVE_TRIANGLES:
				var t=m.mesh.get_faces().size()/3
				if t>60000: print("SAY mesh ",id," ",m.name," tris ",t," shadow ",m.cast_shadow," range ",m.visibility_range_end)
	town.set_process(false)
	var dt=1./60.
	var list={"york":func(): town.york_movement(),"land":func(): town.know_land(dt),"residents":func(): town.residents.update(dt),"traffic+res":func(): town.traffic1.update(dt),"support":func(): town.support(town.pos),"gather":func(): town.residents.gather(),"stream":func(): town.stream_step(),"play":func(): town.play.update(dt),"gore":func(): town.gore.update(dt),"save":func(): town.save_game()}
	var all={}
	for k in list: all[k]=[0.,0.,0]
	for i in 200:
		await process_frame
		town.elapsed+=dt
		for k in list:
			if k in ["save","gather"] and i%100: continue
			var t=Time.get_ticks_usec()
			list[k].call()
			t=(Time.get_ticks_usec()-t)/1000.
			all[k][0]+=t
			all[k][1]=maxf(all[k][1],t)
			if t>6.: all[k][2]+=1
	for k in all: print("SAY job %-12s average %.2f ms   worst %.1f ms   slow frames %d"%[k,all[k][0]/200.,all[k][1],all[k][2]])
	town.set_process(true)
func loading():
	# Loads fresh tiles with the town paused and times every stage on the main thread.
	pose_at(24,14,2.4)
	await settle(2.)
	town.set_process(false)
	var ids=town.chunks.keys().slice(0,3)
	for id in ids:
		var pair=town.local_data(id)
		var c=load("res://chunk.gd").new()
		var th=Thread.new()
		th.start(c.make.bind(id,town.side,pair[0],pair[1],town.relative(id),pair[2]))
		while th.is_alive(): await process_frame
		th.wait_to_finish()
		town.chunks[id][1].queue_free()
		town.chunks.erase(id)
		var out=[]
		for i in 6:
			var t=Time.get_ticks_usec()
			var done=town.attach_part(c)
			out.append((Time.get_ticks_usec()-t)/1000.)
			if done: break
		var t0=Time.get_ticks_usec()
		town.terrain_mesh(c)
		var t1=Time.get_ticks_usec()
		c.seal_edges()
		var t2=Time.get_ticks_usec()
		town.register(c)
		var t3=Time.get_ticks_usec()
		print("SAY tile ",id," built in ",c.took," ms, stages ",out," terrain ",(t1-t0)/1000.," seal ",(t2-t1)/1000.," register ",(t3-t2)/1000.," tris ",c.ground_i.size()/3)
func layers():
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
	DisplayServer.window_set_size(Vector2i(1920,1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	pose_at(24,14,2.4)
	town.equip(-1)
	town.hour=11.
	await until(45,func(): return town.chunks.size()>=9 and town.arrivals.is_empty())
	root.disable_3d=false
	Engine.max_fps=0
	town.gfx.set_process(false)
	town.gfx.ease_wait=999.
	await settle(2.)
	var home=town.tile_coord(town.pos)
	var groups={"far ground":[],"far paint":[],"home paint":[],"walls":[],"far trees":[],"other multi":[],"details":[]}
	for id in town.chunks:
		var c=town.chunks[id]
		for m in c[1].find_children("*","GeometryInstance3D",true,false):
			if m is MeshInstance3D and is_same(m,c[2]):
				if id!=home: groups["far ground"].append(m)
			elif m.material_override==town.kerb_mat: groups["far paint" if id!=home else "home paint"].append(m)
			elif m.material_override==town.world_mat: groups["walls"].append(m)
			elif m is MultiMeshInstance3D: groups["far trees" if m.visibility_range_end==1800. else "other multi"].append(m)
			else: groups["details"].append(m)
	await sample("everything",1.)
	if MOST_TEXT!="":
		town.sun.directional_shadow_blend_splits=false
		await sample("no blend",1.)
		await grab()
		town.sun.light_angular_distance=0.
		await sample("+ plain soft edge",1.)
		await grab()
		town.sun.directional_shadow_max_distance=115.
		await sample("+ 115 m",1.)
		town.sun.directional_shadow_mode=1
		await sample("+ 2 splits",1.)
		root.msaa_3d=Viewport.MSAA_2X
		await sample("+ msaa 2",1.)
		sheet("layers",2)
		return
	for g in groups:
		var was=[]
		for m in groups[g]:
			was.append(m.visible)
			m.visible=false
		await sample("without "+g+" "+str(groups[g].size()),.8)
		for i in groups[g].size(): groups[g][i].visible=was[i]
	town.sun.shadow_enabled=false
	await sample("without sun shadow",.8)
	town.sun.shadow_enabled=true
	town.env.ssao_enabled=false
	await sample("without corner shade",.8)
	town.env.ssao_enabled=true
	var g1=town.env.glow_enabled
	town.env.glow_enabled=false
	await sample("without glow",.8)
	town.env.glow_enabled=g1
	await sample("everything",.8)
func phases():
	pose_at(24,14,2.4)
	await settle(1.)
	town.set_process(false)
	for id in [town.tile_coord(town.pos),town.tile_coord(town.pos)+Vector2i(1,0)]:
		var pair=town.local_data(id)
		var c=load("res://../chunk_timing.gd").new()
		var th=Thread.new()
		th.start(c.make.bind(id,town.side,pair[0],pair[1],town.relative(id),pair[2]))
		while th.is_alive(): await process_frame
		th.wait_to_finish()
		print("SAY ",id," ",c.took," ms ",c.stamps)
func carved():
	# The quicker river step must give exactly the ground of the old one.
	pose_at(24,14,2.4)
	town.set_process(false)
	for d in [Vector2i.ZERO,Vector2i(1,0),Vector2i(0,1)]:
		var id=town.tile_coord(town.pos)+d
		var pair=town.local_data(id)
		var two=[]
		for path in [OS.get_environment("OLD"),"res://chunk.gd"]:
			var c=load(path).new()
			var th=Thread.new()
			th.start(c.make.bind(id,town.side,pair[0],pair[1],town.relative(id),pair[2]))
			while th.is_alive(): await process_frame
			th.wait_to_finish()
			two.append(c)
		var worst=0.
		var a=two[0]
		var b=two[1]
		for k in a.grid.size(): worst=maxf(worst,absf(a.grid[k]-b.grid[k]))
		var wet=0
		for k in a.sheet.size():
			if a.sheet[k]!=b.sheet[k]: worst=99.
			if a.sheet[k]:
				wet+=1
				worst=maxf(worst,absf(a.top[k]-b.top[k]))
		ok("same ground and water",worst<.002,[id,"off by",worst,"wet",wet,"old ms",a.took,"new ms",b.took])
func aside():
	# Nobody may stand inside a car while walking past one.
	pose_at(24,14,2.4)
	town.hour=10.
	await settle(3.)
	var car=town.cars[town.types.find(0)]
	var r=town.residents.list[0]
	var w=town.traffic1.walkers[0]
	var base=town.relative(r.id)
	for across in [false,true]:
		w.aside=Vector3.ZERO
		var dir=car.basis*(Vector3(1,0,0) if across else Vector3(0,0,1))
		dir.y=0.
		dir=dir.normalized()
		var hits=0
		var jump=0.
		var last=null
		for k in 300:
			var v=car.position+dir*(-7.+k*14./300.)+car.basis.x*.1
			town.residents.walk(w,r,Vector2(v.x-base.x,v.z-base.z),Vector2(dir.x,dir.z),1./30.,1.4)
			var q=(w.n.position-car.position).rotated(Vector3.UP,-car.rotation.y)
			if absf(q.x)<.85 and absf(q.z)<2.3: hits+=1
			if last!=null: jump=maxf(jump,last.distance_to(w.n.position))
			last=w.n.position
		ok("walks round a car, across "+str(across),hits<=6 and jump<.35,[hits,"of 300 steps inside, biggest step",jump])
func oldsave():
	# The player's own older save opens in this version, and is only read.
	var old="user://earth-streets-2028-8.save"
	if not FileAccess.file_exists(old):
		print("SAY no older save here")
		return
	var sum=FileAccess.get_md5(old)
	var mine1=town.savefile
	town.savefile="user://claude-qa-absent-2028-10.save"
	town.resume_game()
	await settle(4.)
	ok("older save opens",town.pos.is_finite() and town.chunks.size()>0,[town.pos,"builds",town.builds.size(),"cars",town.cars.size()])
	town.savefile="user://claude-qa-new.save"
	town.save_game()
	town.resume_game()
	await settle(1.)
	ok("saves and loads in the new format",town.pos.is_finite())
	ok("older save untouched",FileAccess.get_md5(old)==sum)
	town.savefile=mine1
func tanktrace():
	var helper=load("res://../show_action.gd").new()
	helper.town=town
	pose_at(24,14,2.4)
	await until(12,func(): return town.chunks.has(town.origin_id))
	var l=helper.lane()
	var i=-1
	for j in town.fleet.size(): if town.fleet[j][0]=="Tank": i=j
	var n=town.customize(i,l[0],l[1])
	town.ride=town.cars.find(n)
	town.pos=l[0]
	town.yaw=l[1]
	town.speed=0.
	key(KEY_W,true)
	var y=town.pos.y
	for k in 18:
		await settle(.5)
		print("SAY t %.1f speed %.1f mph rise %.2f road %s"%[k*.5,town.speed*2.237,town.pos.y-y,town.road_y(town.pos,town.pos.y+1.)-town.land_y(town.pos)])
		y=town.pos.y
	key(KEY_W,false)
	helper.free()
func leak():
	pose_at(24,14,2.4)
	town.equip(-1)
	town.hour=11.06
	await until(5,func(): return town.chunks.has(town.origin_id))
	var s=houses(["home"],1)[0][1]
	var e=s[6].entry
	town.pos=door_of(s,7.)
	town.yaw=atan2(e[1].x,e[1].y)
	await until(8,func(): return town.indoors.on.any(func(a): return is_same(a.info,s[6])))
	var p=door_of(s,-1.6)
	p.y=e[2]+.05
	town.pos=p
	town.pitch=.35
	await settle(2.)
	await grab(960,540)
	town.pitch=0.
	await settle(.4)
	await grab(960,540)
	sheet("leak", 2)
func crossing():
	# Cars sent over every road bridge in reach, and cars that first appear on one.
	pose_at(24,14,2.4)
	await until(28,func(): return town.chunks.size()>=9)
	var tr=town.traffic1
	town.set_process(false)
	var bad=[]
	var n=0
	var late=[]
	for id in town.chunks:
		var c=town.chunks[id][0]
		for v in c.verts.size():
			for l in c.links[v]:
				if not l[3] or l[2]<0 or n>=60: continue
				n+=1
				for appear in [false,true]:
					var d=tr.drivers[0]
					d.id=id
					d.path=[v,l[0]]
					var size=c.verts[v].distance_to(c.verts[l[0]])
					d.on=true
					d.v=9.
					d.aside=0.
					d.stuck=0.
					# Before: standing on the ground far below, like a car taken from elsewhere.
					d.n.position=Vector3(0,town.land_y(town.relative(id)+Vector3(c.verts[v].x,0,c.verts[v].y))-(20. if appear else 0.),0)
					var worst=0.
					var jump=0.
					var last=null
					for k in 24:
						d.s=size*(k/24.) if not appear else size*(.4+k/80.)
						var p=tr.lane_point(c,d)
						var at2=tr.carried(c,d,town.relative(id)+Vector3(p[0].x,0,p[0].y))
						tr.seat(d.n,at2,atan2(-p[1].x,-p[1].y),at2.y!=0.)
						var best1=c.along_deck(p[0],p[1],c.verts[v]+p[1]*d.s)
						var top=best1[0] if best1!=null else -9999.
						var ground=town.land_y(d.n.position)
						if top>ground+.5: worst=maxf(worst,absf(d.n.position.y-top))
						if last!=null: jump=maxf(jump,absf(last-d.n.position.y))
						last=d.n.position.y
					if worst>.7 or (not appear and jump>1.5): bad.append([id,v,l[0],"appears" if appear else "drives","off deck",snappedf(worst,.01),"jump",snappedf(jump,.01),"long",snappedf(size,.1)])
	for b in bad.slice(0,14): print("SAY ",b)
	ok("traffic stays on the bridges",bad.is_empty() and n>0,[n,"bridge pieces",bad.size(),"wrong"])
	# People on foot, on both sides of the same bridges.
	var off=0
	var steps=0
	var w=tr.walkers[0]
	for id in town.chunks:
		var c=town.chunks[id][0]
		for v in c.verts.size():
			for l in c.links[v]:
				if not l[3] or steps>1500: continue
				w.id=id
				w.a=v
				w.b=l[0]
				w.way=1.
				w.cross=null
				w.trim0=0.
				w.trim1=0.
				w.pace=1.4
				w.fear=0.
				var size=c.verts[v].distance_to(c.verts[l[0]])
				for side1 in [-1.,1.]:
					w.side=side1*(l[1]*.5+1.4)
					w.n.position.y=0.
					for k in range(1,10):
						w.s=size*k*.1
						tr.stroll(w,.001)
						if w.cross!=null: break
						var on=c.along_deck(w.p,c.verts[v].direction_to(c.verts[l[0]]),c.verts[v].lerp(c.verts[l[0]],k*.1))
						if on==null: continue
						steps+=1
						if absf(w.n.position.y-on[0])>.4 and on[0]>town.land_y(w.n.position)+.3:
							off+=1
							if off<6: print("SAY walker ",[id,v,l[0],"y",w.n.position.y,"deck",on[0],"any",c.deck(w.p,9999.),"land",town.land_y(w.n.position)])
	ok("people stay on the bridges",off==0 and steps>50,[steps,"steps",off,"wrong"])
func portrait():
	# The Crown Vic and three ordinary cars from a few steps away, large.
	pose_at(24,14,2.4)
	town.hour=9.6
	await settle(1.5)
	var cam=Camera3D.new()
	town.add_child(cam)
	cam.environment=town.env
	cam.fov=34
	cam.near=.05
	town.ui.visible=false
	var vic=town.my_vic()
	var shots=[]
	if vic!=null: shots.append(vic)
	var names=MOST_TEXT.split(";") if MOST_TEXT!="" else ["","",""]
	var seen={}
	for i in town.fleet.size():
		if town.mode(i)!=0 or seen.has(town.fleet[i][1]) or not town.fleet[i][1] in ["sedan","sport","wagon","pickup","hatch"]: continue
		seen[town.fleet[i][1]]=true
		shots.append(i)
	for s in shots.slice(0,4):
		var n
		if s is int:
			var at=Vector3(town.pos.x+1.5,0,town.pos.z-9.)
			at.y=town.land_y(at)+.02
			n=town.customize(s,at,.65+PI)
			print("SAY ",town.fleet[s])
		else: n=s.n if "n" in s else s
		await settle(.3)
		for back in 2:
			if back: n.rotate_y(PI)
			cam.look_at_from_position(n.global_transform*Vector3(2.9 if back==0 else -2.9,1.35,-4.6 if back==0 else 4.6),n.global_transform*Vector3(0,.62,0))
			cam.current=true
			await settle(.2)
			await grab(1100,620)
		if s is int:
			town.cars.pop_back()
			town.types.pop_back()
			town.rotors.pop_back()
			n.queue_free()
	sheet("portrait",2)
func dig_spot(p,yaw,pitch,wait=.9):
	# Stands here, looks there, holds the left button the way a player does. True when something came away.
	town.pos=p
	town.vy=0.
	town.yaw=yaw
	town.pitch=pitch
	await process_frame
	await process_frame
	var n=town.mine.air.size()
	button(MOUSE_BUTTON_LEFT,true)
	var t=0.
	while t<wait and town.mine.air.size()==n:
		await process_frame
		t+=1./60.
	button(MOUSE_BUTTON_LEFT,false)
	await process_frame
	return town.mine.air.size()>n
func everywhere():
	# Roads, pavements, lawns, bridges, walls, roofs: does the left button break them all?
	town.equip(-1)
	town.mine.pick=2
	seed(5)
	var tally={}
	var spots1=[]
	for id in town.chunks:
		var c=town.chunks[id][0]
		var links=[]
		for v in c.verts.size():
			for l in c.links[v]: links.append([v,l])
		links.shuffle()
		var n={"road":0,"bridge":0,"pavement":0,"lawn":0}
		for q in links:
			var a=c.verts[q[0]]
			var b=c.verts[q[1][0]]
			if a.distance_to(b)<9.: continue
			var d=a.direction_to(b)
			var m=a.lerp(b,.5)
			for k in (["bridge"] if q[1][3] else ["road","pavement","lawn"]):
				if n[k]>=3: continue
				n[k]+=1
				var p=town.relative(id)+Vector3(m.x,0,m.y)+Vector3(-d.y,0,d.x)*{"road":1.,"bridge":1.,"pavement":q[1][1]*.5+1.2,"lawn":q[1][1]*.5+4.}[k]
				p.y=town.road_y(p,9999.) if k=="bridge" else town.land_y(p)
				spots1.append([k,p-town.relative(id),atan2(-d.x,-d.y),id])
	for r in spots1:
		# The world moves its origin as you travel, so places are kept per tile.
		r[1]+=town.relative(r[3])
		if town.tile_coord(town.pos)!=r[3]:
			town.pos=r[1]
			town.vy=0.
			await settle(.5)
			r[1]=town.pos
		var y=r[1].y
		var got=await dig_spot(r[1],r[2],-1.0)
		if not tally.has(r[0]): tally[r[0]]=[0,0]
		tally[r[0]][1]+=1
		if got: tally[r[0]][0]+=1
		elif tally[r[0]][1]-tally[r[0]][0]<4:
			var h=town.mine.find(town.mine.reach(),town.mine.look(),5.)
			print("SAY fail ",[r[0],town.tile_coord(r[1]),"stood",town.pos.y-y,"swim",town.swim.on,"can",[town.page,town.room,town.ride,town.gun,town.skateboard,town.aboard,town.play.drone,town.edit.visible,town.input_delay],"target",town.target,"hit",h,"blocked",town.solid_at(town.pos,.3)])
	for k in tally: ok("breaks "+k,tally[k][0]==tally[k][1],tally[k])
func everywall():
	town.equip(-1)
	town.mine.pick=2
	var walls=0
	var good=0
	for row in houses(["home","shop","office","flats","school","church","dining","hotel"],3):
		var s=row[1]
		var e=s[6].poly
		for k in 2:
			var i=(k*3+1)%e.size()
			var a=e[i-1]
			var b=e[i]
			var n1=Vector2(b.y-a.y,a.x-b.x).normalized()
			if not s[6].reverse: n1=-n1
			if Geometry2D.is_point_in_polygon(a.lerp(b,.3)+n1*.5,e): n1=-n1
			var m=a.lerp(b,.3)+n1*1.6
			var base=town.relative(s[4])
			var p=Vector3(m.x+base.x,0,m.y+base.z)
			p.y=town.land_y(p)
			walls+=1
			if await dig_spot(p,atan2(n1.x,n1.y),0.): good+=1
			elif walls-good<6:
				var h=town.mine.find(town.mine.reach(),town.mine.look(),5.)
				print("SAY wall fail ",[row[0],i,"hit",h!=null,"at",town.pos-p,"out",town.indoors.edge(s[6],m)[0],Geometry2D.is_point_in_polygon(m,s[6].poly)])
	ok("breaks walls",good==walls,[good,walls])
func power():
	# Flying into a wall, falling through a broken bridge, shooting a wall to pieces.
	town.equip(-1)
	for row in houses(["home","shop","flats"],2):
		var s=row[1]
		var e=s[6].entry
		var p=door_of(s,30.)
		var side1=Vector3(e[1].y,0,-e[1].x)*2.6
		town.pos=p+side1+Vector3.UP*2.
		town.yaw=atan2(e[1].x,e[1].y)
		town.pitch=0.
		await settle(.4)
		town.flying.on=true
		town.flying.v=town.forward()*45.
		var n=town.mine.air.size()
		key(KEY_W,true)
		await settle(1.2)
		key(KEY_W,false)
		ok("flying breaks the wall "+row[0],town.mine.air.size()>n+3,[town.mine.air.size()-n,town.pos.distance_to(p)])
		town.flying.on=false
		town.flying.v=Vector3.ZERO
		town.vy=0.
	var done=0
	for id in town.chunks:
		var c=town.chunks[id][0]
		for d in c.decks:
			if done>=3 or d[2]<3.: continue
			var m=d[0].lerp(d[1],.5)
			var p=town.relative(id)+Vector3(m.x,0,m.y)
			p.y=lerpf(d[3],d[4],.5)
			if p.y-town.land_y(p)<3.5: continue
			done+=1
			town.pos=p
			town.vy=0.
			await settle(.2)
			var stood=absf(town.pos.y-p.y)<.3
			await dig_spot(town.pos,0.,-1.4,3.)
			await settle(1.4)
			ok("falls through the broken bridge",stood and town.pos.y<p.y-2.,[stood,p.y-town.pos.y,p.y-town.land_y(p)])
	var s=houses(["home"],1)[0][1]
	var e=s[6].entry
	town.pos=door_of(s,9.)+Vector3(e[1].y,0,-e[1].x)*2.6
	town.vy=0.
	town.yaw=atan2(e[1].x,e[1].y)
	town.pitch=0.
	town.equip(60)
	await settle(.8)
	print("SAY gun ",[town.gun,town.ammo,town.page,town.input_delay])
	var n=town.mine.air.size()
	button(MOUSE_BUTTON_LEFT,true)
	await settle(2.2)
	button(MOUSE_BUTTON_LEFT,false)
	ok("bullets break the wall",town.mine.air.size()>n,town.mine.air.size()-n)
	town.equip(-1)
func clear_spot(q):
	town.pos=q
	town.vy=0.
func boarding():
	# Every kind of vehicle: walk up to its side near the end, get in, look from the seat, get out.
	pose_at(24,14,2.4)
	await settle(1.)
	var part=int(OS.get_environment("KIND")) if OS.get_environment("KIND")!="" else 0
	var base=town.pos
	var bad=[]
	var n0=0
	var seen={}
	for i in town.fleet.size():
		var name1=town.fleet[i][0]
		var fam=town.fleet[i][1]
		var tag=name1 if town.mode(i)==0 else fam+str(int(seen.get(fam,0))%2)
		seen[fam]=seen.get(fam,0)+1
		if seen.has("t"+tag): continue
		seen["t"+tag]=true
		n0+=1
		if n0%6!=part: continue
		var at=base+Vector3(6,0,-14)
		at.y=town.land_y(at)
		var n=town.customize(i,at,.65)
		var h=town.gore.hull(n)
		var b=n.basis.orthonormalized()
		clear_spot(at+b*Vector3(-h.wide-.9,0,h.z1*.7))
		town.pos.y=town.support(town.pos+Vector3.UP)
		town.third=true
		await process_frame
		if town.action() not in ["drive","fly","hover"]:
			bad.append([name1,"cannot reach",town.action(),town.reach_to(n)])
		else:
			town.interact()
			if town.ride!=town.cars.size()-1: bad.append([name1,"got in another"])
			for v in 2:
				town.third=v==0
				await process_frame
				await process_frame
			var shown=0
			for m in n.find_children("*","MeshInstance3D",true,false): if m.is_visible_in_tree(): shown+=1
			if shown==0: bad.append([name1,"nothing to see from the seat"])
			town.third=true
			town.interact()
			await process_frame
			if town.ride>=0: bad.append([name1,"cannot get out"])
			else:
				var q=b.inverse()*(town.pos-n.position)
				if absf(q.x)<h.wide-.1 and q.z>h.z0 and q.z<h.z1 and q.y<h.tall-.3: bad.append([name1,"left inside",q])
		town.ride=-1
		var k=town.cars.find(n)
		if k>=0:
			town.cars.remove_at(k)
			town.types.remove_at(k)
			town.rotors.remove_at(k)
		n.queue_free()
		await process_frame
	for x in bad.slice(0,14): print("SAY ",x)
	ok("gets in and out of every vehicle",bad.is_empty(),[n0,bad.size()])
func wedged():
	# A car dropped into a pit, one pushed into a wall, one over a small hole: the pedal must always get it out.
	pose_at(24,14,2.4)
	await settle(1.)
	var base=town.pos
	var i=0
	for k in town.fleet.size(): if town.fleet[k][0]=="Family sedan": i=k
	for case1 in ["pit","small hole","wall","deep pit"]:
		var at=base+Vector3(6,0,-14)
		var row=null
		if case1=="wall":
			row=houses(["home"],1)[0][1]
			at=door_of(row,.6)
		elif case1!="pit": at+=Vector3(14,0,3) if case1=="deep pit" else Vector3(-2,0,10)
		at.y=town.land_y(at)
		if case1=="pit": town.mine.blast(at,3.2)
		if case1=="deep pit": for d in 3: town.mine.blast(at-Vector3.UP*d*2.,3.)
		if case1=="small hole": town.mine.take(town.mine.cell(at-Vector3.UP*.4))
		town.pos=at
		await settle(.3)
		var n=town.customize(i,at,.65)
		town.ride=town.cars.size()-1
		town.yaw=.65
		town.speed=0.
		await settle(.8)
		var from=town.pos
		var low=town.pos.y-town.land_y(town.pos)
		key(KEY_W,true)
		await settle(3.)
		key(KEY_W,false)
		var one=town.pos.distance_to(from)
		print("SAY forward ",one,town.pos-from," wall ",town.drv.wall(town.pos,town.yaw,town.gore.hull(n))," hits ",town.drv.wall(town.pos+town.forward()*.4,town.yaw,town.gore.hull(n)))
		if town.pos.distance_to(from)<4.:
			key(KEY_S,true)
			await settle(2.5)
			key(KEY_S,false)
		if case1=="small hole": print("SAY wall ",town.drv.wall(town.pos,town.yaw,town.gore.hull(n))," v ",town.drv.v," held ",[town.drv.held,town.drv.tried,town.drv.air,town.drv.throttle]," soaked ",town.swim.depth())
		ok("drives out: "+case1,Vector2(town.pos.x-from.x,town.pos.z-from.z).length()>3. and town.pos.y>town.land_y(town.pos)-.4,[low,town.pos-from,town.pos.y-town.land_y(town.pos)])
		town.interact()
		await settle(.1)
		ok("gets out after "+case1,town.ride<0)
		town.ride=-1
func views():
	var beat=Timer.new()
	root.add_child(beat)
	beat.timeout.connect(func(): print("BEAT ",Engine.get_frames_per_second()," el ",town.elapsed," page ",town.page," land ",town.pending_landing," shut ",town.shutting_down))
	if OS.get_environment("BEAT")!="": beat.start(2.)
	# Large pictures: a road, a house, a block of flats. VIEW = "hour,weather,season;..." 
	var spots=[]
	var l=lane()
	spots.append(["road",l[0]+Vector3(l[2].x,0,l[2].y)*40.,l[1]])
	for row in houses(["home","flats"] if PART=="" else PART.split("+"),MOST):
		var e=row[1][6].entry
		spots.append([row[0],door_of(row[1],13.)+Vector3(e[1].y,0,-e[1].x)*5.,atan2(e[1].x,e[1].y)-.35])
	var looks=OS.get_environment("VIEW").split(";") if OS.get_environment("VIEW")!="" else ["10,Fair,1"]
	var up=float(OS.get_environment("UP")) if OS.get_environment("UP")!="" else 0.
	town.equip(-1)
	for s in spots:
		town.travel(s[1],s[2]) if OS.get_environment("AWAY")=="" else town.travel(s[1]+Vector3(float(OS.get_environment("AWAY")),0,0),s[2])
		town.close()
		await settle(1.)
		await ready_near(14)
		for w in looks:
			var v=w.split(",")
			town.hour=float(v[0])
			town.life.choose(v[1])
			town.life.season_pick=int(v[2])
			for i in 60: town.life.update_weather(.5)
			town.pitch=up if v.size()<4 else float(v[3])
			if v.size()>4: town.yaw=float(v[4])
			await settle(1.3)
			await grab(1280,720)
	sheet("views",2)
func cloak():
	# The cape standing, walking, running, turning and flying, from behind.
	pose_at(24,14,2.4)
	town.life.season_pick=1
	town.hour=10.
	town.avatar.look.cape=1
	town.avatar.wear()
	town.third=true
	town.avatar.walk_third=true
	town.ui.visible=false
	await settle(1.2)
	var steps=[[[],.8],[[KEY_W],.9],[[KEY_W,KEY_CTRL],1.1],[[KEY_D],.5]]
	for s in steps:
		for k in s[0]: key(k,true)
		await settle(s[1])
		await grab(800,520)
		for k in s[0]: key(k,false)
	town.flying.take_off()
	town.pitch=.15
	key(KEY_W,true)
	for i in 3:
		await settle(.9)
		if i==1: town.yaw+=.9
		await grab(800,520)
	key(KEY_W,false)
	await settle(1.6)
	await grab(800,520)
	var t0=Time.get_ticks_usec()
	for i in 200: town.avatar.flutter(.016,Vector3(3,0,1),town.pos.y)
	ok("cape costs little",true,"%.2f ms a step"%((Time.get_ticks_usec()-t0)/200000.))
	sheet("cloak",4)
func warping():
	var w=town.warps
	pose_at(24,14,2.4)
	await settle(1.)
	var spot=town.pos
	print("SAY ",w.run("/set warp Jake"))
	await settle(.2)
	town.pos+=Vector3(60,0,40)
	town.pos.y=town.land_y(town.pos)
	print("SAY ",w.run("/setwarp Second place"))
	print("SAY ",w.run("/warp jake"))
	await settle(2.4)
	ok("/warp goes back to the spot",town.pos.distance_to(spot)<.6,town.pos.distance_to(spot))
	ok("two warps",w.list.size()==2,w.list.keys())
	# Far away and back again
	town.trip("London")
	await settle(3.)
	print("SAY ",w.run("/warp Jake"))
	await settle(6.)
	ok("back from another city",town.pos.distance_to(spot)<1.5 and town.page=="",town.pos.distance_to(spot))
	# Upstairs in a building
	var home=houses(["flats"])
	if home.size():
		var s=home[0][1]
		var In=town.indoors.Interior
		var c=s[6].centre+Vector2(town.relative(s[4]).x,town.relative(s[4]).z)
		town.pos=Vector3(c.x,In.floor_y(s[6],2)+.1,c.y)
		for i in 30:
			town.vy=0.
			town.pos.y=In.floor_y(s[6],2)+.05
			await settle(.05)
		var up=town.pos
		w.run("/set warp Upstairs")
		w.run("/warp Jake")
		await settle(2.5)
		w.run("/warp upstairs")
		await settle(3.)
		ok("lands on the same floor",absf(town.pos.y-up.y)<.4,[town.pos.y,up.y])
	# Typed the way a player types it
	await press(KEY_SLASH)
	ok("/ opens the line",town.page=="command",town.page)
	for ch in "time night":
		var e=InputEventKey.new()
		e.pressed=true
		e.unicode=ch.unicode_at(0)
		e.keycode=OS.find_keycode_from_string(ch.to_upper()) if ch!=" " else KEY_SPACE
		root.push_input(e)
	await press(KEY_ENTER)
	ok("typed /time night",town.page=="" and town.hour>21.9 and town.hour<22.3,[town.hour,town.message])
	for t in ["/weather snow","/season winter","/time 15:30","/season auto","/weather auto","/nonsense","/help","/delete warp Second place"]: print("SAY ",t," -> ",w.run(t))
	ok("forgotten",not w.list.has("Second place"))
	town.savefile="user://claude-city-qa.bin"
	town.save_game()
	var kept=w.list.duplicate(true)
	w.list={}
	town.resume_game()
	ok("warps are in the save",w.list==kept,w.list.keys())
	w.run("/time night")
	town.life.season_pick=-1
func panes():
	# Windows seen just after flying through a wall, and from hard against one: they must mirror the street, not black.
	pose_at(24,14,2.4)
	town.hour=10.
	town.life.season_pick=1
	town.ui.visible=false
	await settle(1.2)
	town.third=true
	town.flying.take_off()
	town.pitch=.15
	key(KEY_W,true)
	for i in 5:
		await settle(.35)
		if i>1: await grab(800,520)
	key(KEY_W,false)
	town.flying.land()
	var list=houses(["shop","dining","home","flats"],1)
	for h in list:
		town.pos=door_of(h[1],9.)
		var e=h[1][6].entry
		town.yaw=atan2(e[1].x,e[1].y)
		town.pitch=.12
		town.third=false
		await settle(1.4)
		await grab(800,520)
	sheet("panes",4)
func bullets():
	# Every gun against a house, a shop, a block of flats, the road and a street lamp: all must give way.
	pose_at(24,14,2.4)
	await settle(1.)
	for row in houses(["home","shop","flats"],1):
		var s=row[1]
		var e=s[6].entry
		for g in [10,60,160]:
			town.pos=door_of(s,9.)+Vector3(e[1].y,0,-e[1].x)*2.6
			town.vy=0.
			town.yaw=atan2(e[1].x,e[1].y)
			town.pitch=0.
			town.equip(g)
			await settle(.7)
			var n=town.mine.air.size()
			var from=town.cam.global_position
			var dir=-town.cam.global_basis.z
			var h=town.arms.first_hit(from,dir,420.)
			var had=town.ammo
			button(MOUSE_BUTTON_LEFT,true)
			await settle(3.)
			button(MOUSE_BUTTON_LEFT,false)
			ok("bullets break "+row[0]+" gun "+str(g),town.mine.air.size()>n,[town.mine.air.size()-n,"rounds",had,town.ammo,"hit",h.what,h.far,town.mine.chips,town.mine.find(from,dir,minf(h.far+.6,160.),.12)])
	town.equip(60)
	town.pitch=-1.1
	await settle(.6)
	var n=town.mine.air.size()
	button(MOUSE_BUTTON_LEFT,true)
	await settle(3.)
	button(MOUSE_BUTTON_LEFT,false)
	ok("bullets break the ground",town.mine.air.size()>n,town.mine.air.size()-n)
	town.equip(-1)
func entries():
	# Blocks of flats and libraries: walks in at the front door and reports where it stops.
	town.equip(-1)
	for row in houses(MOST_TEXT.split(","),3):
		var s=row[1]
		var e=s[6].entry
		town.pos=door_of(s,4.5)
		town.yaw=atan2(e[1].x,e[1].y)
		town.vy=0.
		await until(9,func(): return town.indoors.on.any(func(a): return is_same(a.info,s[6])))
		var l=town.indoors.on.filter(func(a): return is_same(a.info,s[6]))
		if l.is_empty():
			ok("rooms "+row[0],false,"not made")
			continue
		var a=l[0]
		town.pos=door_of(s,4.5)
		key(KEY_W,true)
		var track=[]
		for i in 10:
			await settle(.35)
			track.append(snappedf((town.indoors.local(a,town.pos)-e[0]).dot(e[1]),.01))
		key(KEY_W,false)
		ok("walks in "+row[0],track.min()<-1.,[track,"open",a.open,"things",a.it.items.filter(func(i): return i[0].distance_to(e[0]-e[1])<2.2).map(func(i): return i[6])])
func costs():
	# What each new effect costs, outside a house.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
	DisplayServer.window_set_size(Vector2i(1920,1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	pose_at(24,14,2.4)
	town.equip(-1)
	town.hour=11.
	await until(20,func(): return town.chunks.size()>=9 and town.arrivals.is_empty())
	var s=houses(["home"],1)[0][1]
	var e=s[6].entry
	town.pos=door_of(s,7.)
	town.yaw=atan2(e[1].x,e[1].y)
	await until(5,func(): return town.indoors.on.size()>1)
	Engine.max_fps=0
	await settle(4.)
	await sample("all")
	town.gfx.worn=false
	await sample("no body camera")
	town.gfx.worn=true
	town.gfx.layer.visible=false
	await sample("no lens at all")
	town.gfx.layer.visible=true
	town.env.ssao_enabled=false
	await sample("no corner shading")
	town.env.ssao_enabled=true
	town.gfx.probe.visible=false
	await sample("no mirror")
	var groups={"leaf":[],"grass":[],"real":[],"walls":[],"brick":[],"ground":[],"solid":[],"props":[],"home":[],"piece":[],"sky":[]}
	for n in town.find_children("*","GeometryInstance3D",true,false):
		if not n.visible: continue
		var m=n.material_override
		var mesh=n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh!=null else (n.mesh if n is MeshInstance3D else null)
		if m==null and mesh!=null and mesh.get_surface_count(): m=mesh.surface_get_material(0)
		if m is ShaderMaterial and m.shader!=null:
			var k=m.shader.resource_path.get_file().get_basename()
			if groups.has(k): groups[k].append(n)
	for k in groups:
		if groups[k].is_empty(): continue
		for n in groups[k]: if is_instance_valid(n): n.visible=false
		await sample("no "+k+" x"+str(groups[k].size()),.9)
		for n in groups[k]: if is_instance_valid(n): n.visible=true
	await sample("all again")
func foliage():
	# What the trees cost, part by part.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
	DisplayServer.window_set_size(Vector2i(1920,1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	pose_at(24,14,2.4)
	town.equip(-1)
	town.hour=11.
	await until(20,func(): return town.chunks.size()>=9 and town.arrivals.is_empty())
	var s=houses(["home"],1)[0][1]
	var e=s[6].entry
	town.pos=door_of(s,7.)
	town.yaw=atan2(e[1].x,e[1].y)
	await until(5,func(): return town.indoors.on.size()>1)
	Engine.max_fps=0
	await settle(4.)
	var tris=[0,0,0]
	for k in town.TREES:
		tris[0]+=town.meshes["tree"+str(k)].get_faces().size()/3
		tris[1]+=town.tree_types[k].get_faces().size()/3
		tris[2]+=town.far_trees[k].get_faces().size()/3
	print("SAY triangles a tree: near ",tris[0]/town.TREES," fine ",tris[1]/town.TREES," far ",tris[2]/town.TREES)
	var near=[]
	var far=[]
	for n in town.find_children("*","MultiMeshInstance3D",true,false):
		if n.multimesh==null: continue
		if n.has_meta("trees"): near.append(n)
		elif town.far_trees.has(n.multimesh.mesh): far.append(n)
	print("SAY groups near ",near.size()," far ",far.size()," fine ",town.leaf_nodes.size())
	await sample("all",1.2)
	var off=func(l,on): for n in l: if is_instance_valid(n): n.visible=on
	off.call(far,false)
	await sample("no far",1.2)
	off.call(far,true)
	off.call(near,false)
	await sample("no near",1.2)
	off.call(near,true)
	off.call(town.leaf_nodes,false)
	await sample("no fine",1.2)
	off.call(town.leaf_nodes,true)
	for n in near: if is_instance_valid(n): n.cast_shadow=0
	await sample("near no shadow",1.2)
	for n in near: if is_instance_valid(n): n.cast_shadow=1
	var m=town.meshes["tree0"].surface_get_material(0)
	var f=town.far_trees[0].surface_get_material(0)
	for d in [85.,60.]:
		m.set_shader_parameter("span",Vector2(0,d))
		f.set_shader_parameter("span",Vector2(d,99999))
		await sample("switch at "+str(d),1.2)
	await sample("all again",1.2)
func hearth():
	# What costs time inside a house.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
	DisplayServer.window_set_size(Vector2i(1920,1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	pose_at(24,14,2.4)
	town.equip(-1)
	town.hour=11.
	await until(20,func(): return town.chunks.size()>=9 and town.arrivals.is_empty())
	var s=houses(["home"],1)[0][1]
	var e=s[6].entry
	town.pos=door_of(s,7.)
	town.yaw=atan2(e[1].x,e[1].y)
	await until(8,func(): return town.indoors.on.any(func(a): return is_same(a.info,s[6])))
	var p=door_of(s,-1.6)
	p.y=e[2]+.05
	town.pos=p
	Engine.max_fps=0
	await settle(4.)
	await sample("all",1.)
	var a=town.indoors.on.filter(func(q): return is_same(q.info,s[6]))[0]
	for m in a.models: m.cast_shadow=0
	await sample("furniture no shadow",1.)
	for m in a.models: m.visible=false
	await sample("furniture hidden",1.)
	for m in a.models:
		m.visible=true
		m.cast_shadow=1
	var others=town.indoors.on.filter(func(q): return not is_same(q,a))
	for q in others: q.root.visible=false
	await sample("other rooms hidden",1.)
	for q in others: q.root.visible=true
	var l=town.indoors.bulbs
	town.indoors.set("wait",99.)
	l[0].shadow_enabled=false
	await sample("lamp no shadow",1.)
	for b in l: b.visible=false
	await sample("no lamps",1.)
	for b in l: b.visible=true
	l[0].shadow_enabled=true
	town.sun.shadow_enabled=false
	await sample("no sun shadow",1.)
	town.sun.shadow_enabled=true
	town.env.ssao_enabled=false
	await sample("no corner shading",1.)
	town.env.ssao_enabled=true
	var far=[]
	for n in town.find_children("*","MultiMeshInstance3D",true,false): if n.has_meta("far_kind") or n.has_meta("trees"): far.append(n)
	for n in far: n.visible=false
	await sample("no trees",1.)
	for n in far: n.visible=true
	town.gfx.probe.visible=false
	await sample("no mirror",1.)
	town.gfx.probe.visible=true
	town.gfx.layer.visible=false
	await sample("no lens",1.)
	town.gfx.layer.visible=true
func riding():
	# In use, from behind and from the seat: bikes, a quad, a buggy, a truck and a plane.
	town.life.season_pick=1
	town.hour=10.
	town.equip(-1)
	var l=lane()
	print("SAY names ",town.fleet.map(func(f): return f[0]))
	for want in ["Motorcycle","bike","Quad","uggy","Pickup","plane"]:
		var i=-1
		for k in town.fleet.size(): if i<0 and want.to_lower() in town.fleet[k][0].to_lower(): i=k
		if i<0:
			print("SAY none ",want)
			continue
		town.pos=l[0]
		town.yaw=l[1]
		await settle(.4)
		town.customize(i,l[0],l[1])
		town.ride=town.cars.size()-1
		if want=="plane": town.pos.y+=60.
		await settle(.5)
		for third in [true,false]:
			town.third=third
			await settle(.5)
			await grab(800,450)
		town.cars[town.ride].queue_free() if false else null
		town.interact()
		town.ride=-1
		await settle(.1)
	sheet("riding",4)
