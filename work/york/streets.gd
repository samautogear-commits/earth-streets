extends RefCounted
# Plans one tile's road network: junction control, markings, kerbs, medians,
# driveways, street furniture positions and trees. Runs on the background thread.
const YELLOW=Color(.93,.66,.12)
const WHITE=Color(.88,.88,.84)
const STONE=Color(.335,.322,.298)
var c
var rng
var index={}
var names={}
var near={}
static func signal_state(clock,phase,group)->int:
	# 0 red, 1 yellow, 2 green. props.gdshader uses the same timing.
	var t=fposmod(clock+phase+group*15.,30.)
	return 2 if t<11.5 else (1 if t<14. else 0)
func add_vertex(p):
	var k=Vector2i((p/.7).round())
	if index.has(k): return index[k]
	index[k]=c.verts.size()
	c.verts.append(p)
	c.links.append([])
	c.control.append(null)
	return c.verts.size()-1
func plan(chunk,streets,runways,signs):
	c=chunk
	rng=c.random
	var frame=Rect2(-12,-12,c.side+24,c.side+24)
	for s in streets:
		if s[1]<6 or s[3]=="rail": continue
		var last=-1
		for p in s[0]:
			if not frame.has_point(p):
				last=-1
				continue
			var v=add_vertex(p)
			if last>=0 and last!=v:
				var known=false
				for l in c.links[last]:
					if l[0]==v: known=true
				if not known:
					c.links[last].append([v,s[1],s[2],s[4]])
					c.links[v].append([last,s[1],-s[2],s[4]])
			last=v
	for s in signs:
		for i in range(1,s[0].size()): bucket(names,s[0][i-1],s[0][i],[s[0][i-1],s[0][i],s[1]],70.)
	for v in c.verts.size():
		for l in c.links[v]:
			if l[0]>v: bucket(near,c.verts[v],c.verts[l[0]],[c.verts[v],c.verts[l[0]],l[1]],50.)
	junctions()
	yards()
	doors()
	paint()
	for r in runways:
		for i in range(1,r[0].size()): dashes(r[0][i-1],r[0][i],0.,.9,10.,22.,WHITE,4.,4.)
	furniture()
	preload("res://sites.gd").new().plan(c,self)
	trees()
func bucket(table,a,b,row,size):
	var n=maxi(1,ceili(a.distance_to(b)/size))
	var seen={}
	for i in n+1:
		var k=Vector2i((a.lerp(b,i/float(n))/size).floor())
		if seen.has(k): continue
		seen[k]=true
		if not table.has(k): table[k]=[]
		table[k].append(row)
func street_name(p,dir):
	var k=Vector2i((p/70.).floor())
	var best=""
	var gap=9.
	for i in range(-1,2):
		for j in range(-1,2):
			for row in names.get(k+Vector2i(i,j),[]):
				if absf(row[0].direction_to(row[1]).dot(dir))<.86: continue
				var d=p.distance_to(Geometry2D.get_closest_point_to_segment(p,row[0],row[1]))
				if d<gap:
					gap=d
					best=row[2]
	return best
func heading(v,l):
	# Direction a road leaves a junction, looking a little way along it.
	var from=v
	var to=l[0]
	var start=c.verts[v]
	for i in 4:
		if start.distance_to(c.verts[to])>7 or c.links[to].size()!=2: break
		var next=c.links[to][0][0] if c.links[to][1][0]==from else c.links[to][1][0]
		from=to
		to=next
	return start.direction_to(c.verts[to])
func junctions():
	var masters=[]
	for v in c.verts.size():
		var arms=c.links[v]
		if arms.size()<3: continue
		var wide=0
		var top=0.
		for l in arms:
			top=maxf(top,l[1])
			if l[1]>=8.8: wide+=1
		var info={"type":0,"r":top*.5,"arms":[],"ref":Vector2.RIGHT,"phase":0.,"small":[]}
		var largest=0.
		for l in arms:
			var d=heading(v,l)
			info.arms.append([l[0],l[1],l[2],d])
			if l[1]>largest:
				largest=l[1]
				info.ref=d
		if wide>=3:
			info.type=1
			info.phase=fposmod(c.verts[v].x*.037+c.verts[v].y*.051,30.)
			for m in masters:
				if c.verts[m].distance_to(c.verts[v])<32:
					info.phase=c.control[m].phase
					info.ref=c.control[m].ref
					break
			masters.append(v)
		else:
			info.type=2
			for a in info.arms:
				# Only the road that ends here, or the smaller road, has to stop.
				var through=false
				for b in info.arms:
					if a!=b and a[3].dot(b[3])<-.86 and a[1]>=b[1]-.1: through=true
				if a[1]<largest-.5 or (arms.size()==3 and not through) or (arms.size()>3 and largest<8.8): info.small.append(a[0])
			if info.small.is_empty(): info.type=0
		c.control[v]=info
func put(kind,p,yaw=0.,extra=null):
	if p.x<0 or p.y<0 or p.x>=c.side or p.y>=c.side: return
	var cell=c.cell_of(p)
	if not c.stuff.has(cell): c.stuff[cell]=[]
	c.stuff[cell].append([kind,p,yaw,extra])
func clear_spot(p,out,limit=7.):
	# Moves a post outwards until it is off the road and out of buildings.
	for i in int(limit/.5):
		if not c.road(p) and not c.built(p): return p
		p+=out*.5
	return null
func road_near(p):
	var k=Vector2i((p/50.).floor())
	var best=null
	var gap=75.
	for i in range(-1,2):
		for j in range(-1,2):
			for row in near.get(k+Vector2i(i,j),[]):
				var q=Geometry2D.get_closest_point_to_segment(p,row[0],row[1])
				var d=p.distance_to(q)
				if d<gap:
					gap=d
					best=[q,d,row[2],row[0].direction_to(row[1])]
	return best
func doors():
	# Every building gets one front door that can be walked through: [place, way out, floor, kind, wall].
	for info in c.homes:
		if info.shed or info.area<20.: continue
		var i=info.front
		if i<0 or not info.has("door"): i=best_wall(info,2.4)
		if i<0: continue
		var a=info.poly[i-1]
		var b=info.poly[i]
		var size=a.distance_to(b)
		var n=Vector2(b.y-a.y,a.x-b.x).normalized()
		if info.reverse: n=-n
		var count=maxi(1,roundi(size/2.9))
		var k=mini(count-1,int(info.door.distance_to(a)/(size/count))) if info.has("door") else int(count/2)
		info.entry=[a.lerp(b,(k+.5)/count),n,info.roof-info.floors*2.85,"home",i]
	for info in c.blocks:
		if info.h<3.2 or info.area<20.: continue
		var i=best_wall(info,2.4)
		if i<0: continue
		var a=info.poly[i-1]
		var b=info.poly[i]
		var size=a.distance_to(b)
		var n=Vector2(b.y-a.y,a.x-b.x).normalized()
		if info.reverse: n=-n
		var count=maxi(1,roundi(size/info.cellw))
		var m=a.lerp(b,(int(count/2)+.5)/count)
		# The floor lies above the highest bit of ground inside.
		var y=info.high
		for f in [Vector2(.5,.5),Vector2(-.5,.5),Vector2(.5,-.5),Vector2(-.5,-.5),Vector2.ZERO]: y=maxf(y,c.height(info.centre+info.axis*info.half.x*f.x+info.across*info.half.y*f.y))
		var gap=26.
		for k in range(2,17):
			var p=(a+b)*.5+n*k*1.5
			if c.built(p): break
			if c.road(p):
				gap=k*1.5
				break
		info.shop=gap<=25. and size>=6. and (info.area<=5200 or c.urban) and info.h>=3.5
		info.shop_span=[.45,size-.45]
		info.entry=[m,n,y+.05,"shop" if info.shop else "plain",i]
func best_wall(info,least):
	# The wall that faces a road, is long enough and is not shared with a neighbour.
	var best=-1
	var score=-INF
	for i in info.poly.size():
		var a=info.poly[i-1]
		var b=info.poly[i]
		var size=a.distance_to(b)
		if size<least: continue
		var n=Vector2(b.y-a.y,a.x-b.x).normalized()
		if info.reverse: n=-n
		var m=(a+b)*.5
		if c.built(m+n*.9) and c.built(m+n*2.): continue
		var v=minf(size,14.)*.5-maxf(0.,info.high-c.height(m+n*1.5))*3.
		for k in range(2,17):
			var p=m+n*k*1.5
			if c.built(p): break
			if c.road(p):
				v+=40.-k*1.5
				break
		if v>score:
			score=v
			best=i
	return best
func yards():
	for info in c.homes:
		var r=road_near(info.mid)
		if r==null: continue
		var want=info.mid.direction_to(r[0])
		var score=-9.
		for i in info.poly.size():
			var a=info.poly[i-1]
			var b=info.poly[i]
			var size=a.distance_to(b)
			if size<2.7: continue
			var n=Vector2(b.y-a.y,a.x-b.x).normalized()
			if info.reverse: n=-n
			var q=n.dot(want)+minf(size,9.)*.035
			if q>score:
				score=q
				info.front=i
				info.out=n
				info.a=a
				info.b=b
		info.road=r[0]
		if info.front<0 or info.shed or score<.55: continue
		var along=info.a.direction_to(info.b)
		var size=info.a.distance_to(info.b)
		info.door=info.a+along*size*(.5 if size<7 else .36)
		var gap=r[1]
		if gap>48: continue
		if not c.urban and gap>7:
			# Driveway beside or in front of the house, and a front path.
			var start=info.b-along*1.7+info.out*.3 if size>8.5 else info.b+along*2.1-info.out*3.
			var goal=road_near(start)
			if goal!=null and not blocked_line(start+info.out,goal[0]):
				c.line(start,goal[0],3.1,c.paved)
				info.drive=[start,goal[0]]
				info.garage=size>8.5 and info.floors>0
			var gate=road_near(info.door+info.out*2)
			if gate!=null and not blocked_line(info.door+info.out*1.5,gate[0]): c.line(info.door+info.out*.4,gate[0]-info.door.direction_to(gate[0])*(gate[2]*.5+.6),1.25,c.verge)
func blocked_line(a,b):
	var n=ceili(a.distance_to(b)/1.8)
	for i in n+1:
		if c.built(a.lerp(b,i/float(maxi(1,n)))): return true
	return false
func strip(a,b,half,tint,lift=-.027):
	# A flat painted quad that follows the ground exactly: cut where the ground bends, and only there.
	var o=a.direction_to(b).orthogonal()*half
	var cuts=bends(a,b)
	var p=a
	for i in range(1,cuts.size()):
		var q=a.lerp(b,cuts[i])
		face(c.on3(p-o,lift),c.on3(p+o,lift),c.on3(q+o,lift),c.on3(q-o,lift),Vector3.UP,tint)
		p=q
func bends(a,b):
	# The ground is a net of flat triangles. Every net line that the stripe crosses can be a fold.
	var k=c.G/c.side
	var u=a*k
	var v=b*k
	var t=[0.,1.]
	for row in [[u.x,v.x],[u.y,v.y],[u.x+u.y,v.x+v.y]]:
		var low=minf(row[0],row[1])
		var far=row[1]-row[0]
		if absf(far)<.001: continue
		for i in range(ceili(low),floori(maxf(row[0],row[1]))+1): t.append(clampf((i-row[0])/far,0.,1.))
	t.sort()
	var y=[]
	for s in t: y.append(c.height(a.lerp(b,s)))
	var out=[0.]
	var last=0
	for i in range(1,t.size()-1):
		# Keep this fold if the stripe would float or sink by more than 3 mm without it.
		for j in range(last+1,i+1):
			var s=(t[j]-t[last])/maxf(.000001,t[i+1]-t[last])
			if absf(lerpf(y[last],y[i+1],s)-y[j])>.003:
				if t[i]>t[last]:
					out.append(t[i])
					last=i
				break
	out.append(1.)
	return out
func face(a,b,d,e,normal,tint):
	c.marks_v.append_array(PackedVector3Array([a,b,d,a,d,e]))
	for i in 6:
		c.marks_n.append(normal)
		c.marks_c.append(tint)
func dashes(a,b,offset,half,on,off,tint,t0,t1):
	var size=a.distance_to(b)
	var d=a.direction_to(b)
	var o=Vector2(-d.y,d.x)*offset
	var s=t0
	while s<size-t1:
		var e=minf(size-t1,s+on)
		if e-s>.5: strip(a+d*s+o,a+d*e+o,half,tint)
		s+=on+off
func ribbon(a,b,offset,sgn,t0,t1,w):
	# Raised kerb with a road-side face; it stops where other tarmac joins.
	var size=a.distance_to(b)-t0-t1
	if size<.6: return
	var d=a.direction_to(b)
	var o=Vector2(-d.y,d.x)*sgn
	var n=maxi(1,ceili(size/3.2))
	var free=[]
	for i in n+1: free.append(not c.road(a+d*(t0+size*i/n)+o*(offset+1.15)))
	var last=null
	for i in n+1:
		if not free[i] or (n>2 and not ((i>0 and free[i-1]) or (i<n and free[i+1]))):
			last=null
			continue
		var p=a+d*(t0+size*i/n)+o*offset
		var y=c.height(p)
		var h=.165 if (i==0 or free[i-1]) and (i==n or free[i+1]) else -.02
		var now=[Vector3(p.x,y-.06,p.y),Vector3(p.x+o.x*.02,y+h-.005,p.y+o.y*.02),Vector3(p.x+o.x*1.42,y+h,p.y+o.y*1.42),Vector3(p.x+o.x*1.44,y-.05,p.y+o.y*1.44)]
		if last!=null:
			var out=-Vector3(o.x,0,o.y)
			face(last[0],now[0],now[1],last[1],out,STONE)
			face(last[1],now[1],now[2],last[2],Vector3.UP,STONE*1.12)
			face(last[2],now[2],now[3],last[3],-out,STONE)
		last=now
func median(a,b,t0,t1):
	var size=a.distance_to(b)-t0-t1
	if size<16: return false
	var d=a.direction_to(b)
	var o=Vector2(-d.y,d.x)
	var n=ceili(size/4.)
	var last=null
	for i in n+1:
		var t=i/float(n)
		var half=.75*sqrt(clampf(minf(t,1.-t)*size/1.4,0.,1.))
		var p=a+d*(t0+size*t)
		var y=c.height(p)
		var ring=[]
		for k in [-1.,1.]:
			var q=p+o*half*k
			ring.append([Vector3(q.x,y-.06,q.y),Vector3(q.x,y+.17,q.y)])
		if last!=null:
			for k in 2: face(last[k][0],ring[k][0],ring[k][1],last[k][1],Vector3(o.x,0,o.y)*(1 if k else -1),STONE)
			face(last[0][1],ring[0][1],ring[1][1],last[1][1],Vector3.UP,STONE*1.08)
		if i>0 and i<n and i%3==0: put("shrub",p,rng.randf()*TAU,.62)
		last=ring
	return true
func paint():
	for v in c.verts.size():
		var a=c.verts[v]
		for l in c.links[v]:
			if l[0]<v or l[3]: continue
			var b=c.verts[l[0]]
			var w=l[1]
			var j0=c.control[v]
			var j1=c.control[l[0]]
			var size=a.distance_to(b)
			var t0=j0.r+(6.2 if j0.type==1 else 2.2) if j0 else 0.
			var t1=j1.r+(6.2 if j1.type==1 else 2.2) if j1 else 0.
			if t0+t1<size and w>=7.5:
				if l[2]!=0:
					if w>=8.6: dashes(a,b,0.,.07,3.,7.,WHITE,t0,t1)
				else:
					var island=w>=12 and not c.urban and median(a,b,t0+(16. if j0 else 0.),t1+(16. if j1 else 0.))
					if not island or t0>0 or t1>0:
						for f in [-1.,1.]:
							if island:
								if t0>0: dashes(a,b,f*.15,.055,99.,0.,YELLOW,t0,size-t0-15.)
								if t1>0: dashes(a,b,f*.15,.055,99.,0.,YELLOW,size-t1-15.,t1)
							else: dashes(a,b,f*.15,.055,999.,0.,YELLOW,t0,t1)
					if w>=12:
						for f in [-1.,1.]: dashes(a,b,f*w*.25,.06,3.,7.,WHITE,t0,t1)
			for f in [-1.,1.]: ribbon(a,b,w*.5-.02,f,0.,0.,w)
		var j=c.control[v]
		if j==null or j.type!=1:
			if j:
				for arm in j.arms:
					if arm[0] in j.small and arm[2]!=1:
						var d=arm[3]
						var right=Vector2(d.y,-d.x)
						var p=a+d*(j.r+2.2)
						strip(p+right*.3,p+right*(arm[1]*.5-.35),.2,WHITE)
			continue
		for arm in j.arms:
			if a.distance_to(c.verts[arm[0]])<14 and c.control[arm[0]]!=null and c.control[arm[0]].type==1: continue
			var d=arm[3]
			var o=Vector2(-d.y,d.x)
			var w=arm[1]
			var count=int(w/.95)
			for k in count:
				var x=(k-(count-1)*.5)*.95
				strip(a+d*(j.r+1.1)+o*x,a+d*(j.r+3.9)+o*x,.24,WHITE)
			if arm[2]==1: continue
			var right=-o
			var p=a+d*(j.r+5.1)
			strip(p+(right*.25 if arm[2]==0 else -right*(w*.5-.4)),p+right*(w*.5-.4),.24,WHITE)
			if w>=12 and arm[2]==0:
				arrow(a+d*(j.r+12.)+right*w*.125,-d,-1.)
				arrow(a+d*(j.r+12.)+right*w*.37,-d,1.)
func arrow(p,d,turn):
	var o=Vector2(-d.y,d.x)*turn
	strip(p-d*1.5,p+d*.6,.09,WHITE)
	strip(p+d*.5,p+d*.5+o*.7,.09,WHITE)
	var tip=p+d*.5+o*1.35
	var a=c.on3(tip,-.026)
	var b=c.on3(p+d*.92+o*.62,-.026)
	var e=c.on3(p+d*.08+o*.62,-.026)
	c.marks_v.append_array(PackedVector3Array([a,b,e]))
	for i in 3:
		c.marks_n.append(Vector3.UP)
		c.marks_c.append(WHITE)
func yaw_of(d): return atan2(-d.x,-d.y)
func furniture():
	for v in c.verts.size():
		var j=c.control[v]
		var a=c.verts[v]
		if j:
			var named=[]
			for arm in j.arms:
				var d=arm[3]
				var travel=-d
				var right=Vector2(-travel.y,travel.x)
				var label=street_name(a+d*9.,d)
				if label!="": named.append([label,d])
				if arm[2]==1: continue
				if j.type==1:
					if a.distance_to(c.verts[arm[0]])<26 and c.control[arm[0]]!=null and c.control[arm[0]].type==1: continue
					var p=clear_spot(a+travel*(j.r+1.6)+right*(arm[1]*.5+.9),right,4.)
					# Split roads have no far corner, so the post stands at the stop line instead.
					if p==null: p=clear_spot(a+d*(j.r+2.)+right*(arm[1]*.5+.9),right,7.)
					if p==null: p=clear_spot(a+d*(j.r+7.)+right*(arm[1]*.5+.9),right,7.)
					if p==null: continue
					var reach=clampf((p-a).dot(right)-arm[1]*.12,3.,11.)
					var group=0 if absf(d.dot(j.ref))>.7 else 1
					put("signal",p,yaw_of(travel),[reach,j.phase,group])
				elif arm[0] in j.small:
					var p=clear_spot(a+d*(j.r+2.4)+right*(arm[1]*.5+.9),right)
					if p!=null: put("stop",p,yaw_of(travel))
			if named.size() and j.type!=0:
				var d=j.arms[0][3]
				var p=clear_spot(a+(d+d.orthogonal()).normalized()*(j.r*1.42+1.2),(d+d.orthogonal()).normalized())
				if p!=null:
					var used={}
					for n in named:
						if used.has(n[0]) or used.size()>1: continue
						used[n[0]]=true
						put("blade",p,yaw_of(n[1]),[n[0],used.size()-1])
	# Walk each street once, placing things at even spacing.
	var done={}
	for v in c.verts.size():
		for l in c.links[v]:
			var start_ok=c.links[v].size()!=2
			if not start_ok or done.has(Vector2i(v,l[0])): continue
			var path=[v,l[0]]
			while c.links[path[-1]].size()==2:
				var t=path[-1]
				var next=c.links[t][0][0] if c.links[t][1][0]==path[-2] else c.links[t][1][0]
				if next==v: break
				path.append(next)
			for i in range(1,path.size()):
				done[Vector2i(path[i-1],path[i])]=true
				done[Vector2i(path[i],path[i-1])]=true
			walk(path,l[1],l[2])
	light_lots()
func light_lots():
	# Car parks, drives and back lanes have lamps of their own wherever the street lamps do not reach.
	var lit={}
	var mark=func(p): lit[Vector2i((p/26.).floor())]=lit.get(Vector2i((p/26.).floor()),[])+[p]
	for list in c.stuff.values():
		for row in list: if row[0] in ["lamp","pole"]: mark.call(row[1])
	var ways=[]
	for r in c.lanes:
		if r[1]<4. or r[1]>15. or r[3]=="rail" or r[4]: continue
		for i in range(1,r[0].size()): ways.append([r[0][i-1],r[0][i],r[1]])
	for r in ways:
		var long=r[0].distance_to(r[1])
		if long<6.: continue
		var d=r[0].direction_to(r[1])
		var o=Vector2(-d.y,d.x)
		var s=minf(long*.5,9.)
		while s<long:
			var p=r[0]+d*s
			s+=13.
			var cell=Vector2i((p/26.).floor())
			var dark=true
			for x in range(-1,2):
				for y in range(-1,2):
					for q in lit.get(cell+Vector2i(x,y),[]): if q.distance_to(p)<25.: dark=false
			if not dark: continue
			for f in [-1.,1.]:
				var q=clear_spot(p+o*f*(r[2]*.5+.8),o*f,3.)
				if q==null: continue
				put("lamp",q,yaw_of(-o*f))
				mark.call(q)
				break
func walk(path,w,flow):
	var total=0.
	for i in range(1,path.size()): total+=c.verts[path[i-1]].distance_to(c.verts[path[i]])
	if total<24: return
	var major=w>=8.8
	var sgn=1. if rng.randf()<.5 else -1.
	var spots=[]
	var s=rng.randf_range(9,17)
	var poles=not c.urban
	var gap=37. if poles else 30.
	var seg=1
	var base=0.
	var prev=null
	var k=0
	while s<total-8:
		var p0=c.verts[path[seg-1]]
		var p1=c.verts[path[seg]]
		var size=p0.distance_to(p1)
		if s>base+size:
			base+=size
			seg+=1
			if seg>=path.size(): break
			continue
		var d=p0.direction_to(p1)
		var o=Vector2(-d.y,d.x)
		var p=p0+d*(s-base)
		if poles:
			var q=clear_spot(p+o*sgn*(w*.5+1.0),o*sgn,4.)
			if q!=null:
				put("pole",q,yaw_of(d),[k%4==1,true,sgn])
				if prev!=null and prev.distance_to(q)<62: put("wires",prev,0.,q)
				prev=q
			else: prev=null
		if major or c.urban:
			var q=clear_spot(p-o*sgn*(w*.5+.8),-o*sgn,3.)
			if q!=null and (not poles or k%2==0): put("lamp",q,yaw_of(o*sgn))
			if k%3==1:
				q=clear_spot(p-o*sgn*(w*.5+1.3)+d*6.,-o*sgn,3.)
				if q!=null: put("bin",q,yaw_of(o*sgn))
			if major and k%7==3 and c.pois.filter(func(q): return q[1]=="bus").size()<6:
				q=clear_spot(p+o*sgn*(w*.5+2.5)+d*9.,o*sgn,4.)
				if q!=null: put("shelter",q,yaw_of(-o*sgn))
		if k%5==2:
			var q=clear_spot(p+o*sgn*(w*.5+.75)+d*7.,o*sgn,3.)
			if q!=null: put("hydrant",q,yaw_of(-o*sgn))
		if k%8==1:
			var right=Vector2(-d.y,d.x)
			var q=clear_spot(p+right*(w*.5+.9)+d*12.,right,3.)
			if q!=null: put("speed",q,yaw_of(d),"45" if w>14 else ("35" if major else "25"))
		if w<10 and flow==0:
			for f in [-1.,1.]:
				for t in [-9.,1.,11.]:
					if rng.randf()>(.24 if not c.urban else .55): continue
					var q=p+d*t+o*f*(w*.5-.98)
					if minf(s+t,total-s-t)<15 or c.road(q+o*f*2.6): continue
					# Cars park facing the way their side of the street travels.
					put("parked",q,yaw_of(d*f))
		s+=gap
		k+=1
func add_tree(p,h,kind):
	if p.x<1 or p.y<1 or p.x>c.side-1 or p.y>c.side-1: return
	if c.deck(p,INF)>-9000.: return
	# Keep the forecourt of 100 York clear.
	if p.distance_to(c.local_york+Vector2(15,9.8))<17: return
	var y=c.height(p)
	if y<.2 or y>2900: return
	# Cherries, plums and maples from Japan stay small; poplars and firs grow tallest.
	var grown=TreePlan.KINDS[kind][8]
	h=clampf(h*grown,2.6,26.) if grown>=.7 else clampf(h*grown,2.4,8.5)
	var i=c.tree_p.size()
	c.tree_p.append(Vector3(p.x,y-.12,p.y))
	c.tree_h.append(h)
	c.tree_k.append(kind)
	var cell=c.cell_of(p)
	if not c.tree_cells.has(cell): c.tree_cells[cell]=PackedInt32Array()
	c.tree_cells[cell].append(i)
	var basis=Basis(Vector3.UP,p.x+2*p.y).scaled_local(Vector3(h*.95,h,h*.95))
	var key=Vector3i(int(p.x*2/c.side),int(p.y*2/c.side),kind)
	if not c.tree_far.has(key): c.tree_far[key]=PackedFloat32Array()
	c.tree_far[key].append_array(PackedFloat32Array([basis.x.x,basis.y.x,basis.z.x,p.x,basis.x.y,basis.y.y,basis.z.y,y-.12,basis.x.z,basis.y.z,basis.z.z,p.y]))
func room_for(p,r):
	if c.road(p) or c.built(p): return false
	for d in [Vector2(r,0),Vector2(-r,0),Vector2(0,r),Vector2(0,-r)]:
		if c.built(p+d): return false
	return true
# Which kinds grow together. Every few blocks have their own mixture, so that no two streets look alike.
const TreePlan=preload("res://tree_plan.gd")
var groves=[]
func grove(p,kind):
	var q=Vector2i((p/230.).floor())
	if groves.is_empty():
		# What grows here depends on how far north or south the place is.
		var lat=rad_to_deg(atan(sinh(PI*(1.-2.*(c.base.y+.5)/16384.))))
		groves=TreePlan.groves(c.number,TreePlan.climate(lat)).slice(0,4)
	return groves[posmod(hash([c.number,q]),groves.size())][kind]
func trees():
	for row in c.routes:
		var a=row[0]
		var b=row[1]
		var w=row[2]
		if w>14: continue
		var d=a.direction_to(b)
		var o=Vector2(-d.y,d.x)
		var kind=rng.randi_range(0,3)
		for f in [-1.,1.]:
			var s=rng.randf_range(5,14)
			while s<a.distance_to(b)-5:
				var p=a+d*s+o*f*(w*.5+rng.randf_range(2.9,4.6))
				if rng.randf()<(.56 if c.urban else .90) and room_for(p,2.4): add_tree(p,rng.randf_range(7.5,10.5) if c.urban else rng.randf_range(8.5,15.5),grove((a+b)*.5,kind) if rng.randf()<.6 else grove(p,rng.randi_range(0,3)))
				s+=rng.randf_range(9.5,16.)
	for info in c.homes:
		if info.shed: continue
		for j in rng.randi_range(3,6):
			var a=rng.randf()*TAU
			var p=info.mid+Vector2(cos(a),sin(a))*(info.half.x+rng.randf_range(4.,13.))
			if room_for(p,2.6) and c.soil(p).r<.1: add_tree(p,rng.randf_range(6.5,17.),grove(p,4 if rng.randf()<.2 else (3 if rng.randf()<.4 else rng.randi_range(0,2))))
	var step=6.8
	var n=int(c.side/step)
	var found=0
	for j in n:
		for i in n:
			var p=Vector2(i+rng.randf()*.9,j+rng.randf()*.9)*step
			var tint=c.soil(p)
			if tint.r>.06 or tint.g<.1 or tint.g>.6: continue
			if rng.randf()>(.88 if tint.g>.3 else .2) or not room_for(p,2.): continue
			found+=1
			if found>5200: return
			add_tree(p,rng.randf_range(9.,20.) if tint.g>.3 else rng.randf_range(8,16),grove(p,4 if rng.randf()<(.22 if tint.g>.3 else .1) else rng.randi_range(0,3)))
	if c.homes.size()+c.blocks.size()<250:
		for j in 900:
			var p=Vector2(rng.randf(),rng.randf())*c.side
			var tint=c.soil(p)
			if tint.r<.06 and tint.g<.6 and room_for(p,2): add_tree(p,rng.randf_range(6,15),grove(p,rng.randi_range(0,4)))
