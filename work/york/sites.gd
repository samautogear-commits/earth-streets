extends RefCounted
# Real places from the map that are more than streets and houses: railways, sports fields,
# playgrounds, cemeteries, pools, churches, fuel stations, bus stops. Runs on the background thread.
const LINE=Color(.93,.93,.90)
const TURF=[Color(.105,.185,.05),Color(.135,.225,.065)]
const CLAY=Color(.40,.215,.115)
const BALLAST=Color(.27,.25,.23)
var c
var s
var rng=RandomNumberGenerator.new()
func plan(chunk,streets):
	c=chunk
	s=streets
	rng.seed=c.base.x*977+c.base.y*31
	for row in c.sites: site(row[0],row[1])
	for row in c.rails: railway(row)
	places()
	numbers()
	waters()
	stars()
func box_of(poly):
	# Oriented box along the longest side.
	var axis=Vector2.RIGHT
	var best=0.
	for i in poly.size():
		var e=poly[i]-poly[i-1]
		if e.length()>best:
			best=e.length()
			axis=e.normalized()
	var across=axis.orthogonal()
	var lo=Vector2.INF
	var hi=-Vector2.INF
	for p in poly:
		var q=Vector2(p.dot(axis),p.dot(across))
		lo=lo.min(q)
		hi=hi.max(q)
	var half=(hi-lo)*.5
	var mid=axis*(lo.x+hi.x)*.5+across*(lo.y+hi.y)*.5
	if half.y>half.x: return [mid,across,-axis,Vector2(half.y,half.x)]
	return [mid,axis,across,half]
func patch(a,b,d,tint,lift,depth=0):
	# Triangle split until it follows the ground.
	var ab=a.distance_squared_to(b)
	var bd=b.distance_squared_to(d)
	var da=d.distance_squared_to(a)
	var top=maxf(ab,maxf(bd,da))
	if top>42. and depth<12:
		if top==ab:
			var m=(a+b)*.5
			patch(a,m,d,tint,lift,depth+1)
			patch(m,b,d,tint,lift,depth+1)
		elif top==bd:
			var m=(b+d)*.5
			patch(a,b,m,tint,lift,depth+1)
			patch(a,m,d,tint,lift,depth+1)
		else:
			var m=(d+a)*.5
			patch(a,b,m,tint,lift,depth+1)
			patch(m,b,d,tint,lift,depth+1)
		return
	c.marks_v.append_array(PackedVector3Array([c.on3(a,lift),c.on3(b,lift),c.on3(d,lift)]))
	for i in 3:
		c.marks_n.append(Vector3.UP)
		c.marks_c.append(tint)
func cover(poly,tint,lift):
	var index=Geometry2D.triangulate_polygon(poly)
	for i in range(0,index.size()-2,3): patch(poly[index[i]],poly[index[i+1]],poly[index[i+2]],tint,lift)
func mown(poly,b):
	# Alternating stripes, like a freshly cut pitch.
	var n=maxi(2,roundi(b[3].x*2/7.))
	var w=b[3].x*2/n
	for i in n:
		var x=-b[3].x+i*w
		var strip=PackedVector2Array([b[0]+b[1]*x-b[2]*(b[3].y+1),b[0]+b[1]*(x+w)-b[2]*(b[3].y+1),b[0]+b[1]*(x+w)+b[2]*(b[3].y+1),b[0]+b[1]*x+b[2]*(b[3].y+1)])
		for part in Geometry2D.intersect_polygons(poly,strip): cover(part,TURF[i%2],.05)
func at(b,x,y): return b[0]+b[1]*x+b[2]*y
func outline(b,x0,y0,x1,y1,w=.06,tint=LINE):
	var ring=[at(b,x0,y0),at(b,x1,y0),at(b,x1,y1),at(b,x0,y1)]
	for i in 4: s.strip(ring[i-1],ring[i],w,tint,.085)
func circle(b,x,y,r,w=.06,tint=LINE,n=20):
	for i in n:
		s.strip(at(b,x+cos(i*TAU/n)*r,y+sin(i*TAU/n)*r),at(b,x+cos((i+1)*TAU/n)*r,y+sin((i+1)*TAU/n)*r),w,tint,.085)
func disc(p,r,tint,lift=.07):
	var ring=PackedVector2Array()
	for i in 14: ring.append(p+Vector2.from_angle(i*TAU/14)*r)
	cover(ring,tint,lift)
func inside(p): return p.x>0 and p.y>0 and p.x<c.side and p.y<c.side
func site(type,poly):
	if poly.size()>1 and poly[0].distance_to(poly[-1])<.05: poly=poly.slice(0,poly.size()-1)
	if poly.size()<3: return
	var b=box_of(poly)
	if not inside(b[0]): return
	var area=c.area_of(poly)
	var half=b[3]
	match type:
		"pitch":
			if area<90 or area>40000: return
			var american=posmod(c.base.x,16384)>2300 and posmod(c.base.x,16384)<5300 and c.base.y<7300
			var square=half.y/half.x
			var full=area/(4*half.x*half.y)
			if half.x<17 and half.y<10.5: court(poly,b,true)
			elif half.x<24 and half.y<13 and full>.8: court(poly,b,false)
			elif american and half.x>24 and (square>.72 or full<.8): diamond(poly,b)
			elif full>.72 and half.y>11: football(poly,b)
			else: mown(poly,b)
		"track":
			# The infield arrives as a second outline inside the first.
			for old in c.get_meta("tracks",[]):
				if Geometry2D.is_point_in_polygon(poly[0],old):
					mown(poly,b)
					return
			c.set_meta("tracks",c.get_meta("tracks",[])+[poly])
			if area>500 and area<30000: cover(poly,Color(.40,.12,.075),.045)
		"playground":
			if area<40: return
			if area<2500: cover(poly,Color(.30,.24,.17),.045)
			var kinds=["swing","slide","climber","seesaw"]
			var spots=0
			for i in 24:
				var p=at(b,rng.randf_range(-.8,.8)*half.x,rng.randf_range(-.8,.8)*half.y)
				if not Geometry2D.is_point_in_polygon(p,poly) or not s_clear(p,2.2): continue
				if c.get_meta("toys",[]).any(func(q): return q.distance_to(p)<5.5): continue
				c.set_meta("toys",c.get_meta("toys",[])+[p])
				s.put(kinds[spots%4],p,rng.randf()*TAU)
				spots+=1
				if spots>5: break
			var p=at(b,half.x*.7,half.y*.7)
			if s_clear(p,1.): s.put("parkbench",p,atan2(p.x-b[0].x,p.y-b[0].y))
		"cemetery":
			var count=0
			var turn=atan2(-b[2].x,-b[2].y)
			for j in range(-int(half.y/3.6),int(half.y/3.6)+1):
				for i in range(-int(half.x/2.3),int(half.x/2.3)+1):
					if rng.randf()<.42: continue
					var p=at(b,i*2.3+rng.randf_range(-.15,.15),j*3.6)
					if not Geometry2D.is_point_in_polygon(p,poly) or not inside(p) or c.soil(p).r>.1 or c.built(p): continue
					s.put("grave%d"%(rng.randi()%3),p,turn+rng.randf_range(-.06,.06))
					count+=1
					if count>1300: return
		"pool":
			if area<12 or area>3000: return
			for ring in Geometry2D.offset_polygon(poly,1.1): cover(ring,Color(.66,.64,.59),.05)
			cover(poly,Color(.055,.42,.52,.5),.08)
		"pier":
			if area<20000: cover(poly,Color(.24,.18,.13),.07)
func s_clear(p,r):
	if not inside(p): return false
	for d in [Vector2.ZERO,Vector2(r,0),Vector2(-r,0),Vector2(0,r),Vector2(0,-r)]:
		if c.road(p+d) or c.built(p+d): return false
	return true
func court(poly,b,hoops):
	var half=b[3]
	cover(poly,Color(.10,.17,.27) if hoops else Color(.07,.19,.13),.05)
	if hoops:
		var x=minf(half.x-.6,14.)
		var y=minf(half.y-.5,7.5)
		if x<5 or y<3: return
		outline(b,-x,-y,x,y)
		s.strip(at(b,0,-y),at(b,0,y),.05,LINE,.085)
		circle(b,0,0,1.8)
		for f in [-1.,1.]:
			var base=at(b,f*(x-1.2),0)
			outline(b,f*x,-2.45,f*(x-5.8),2.45)
			circle(b,f*(x-1.6),0,minf(6.75,y-.4),.05,LINE,28)
			s.put("hoop",at(b,f*(x+.3),0),atan2(b[1].x*f,b[1].y*f))
	else:
		# One or more tennis courts side by side.
		var n=maxi(1,int(half.y*2/16.))
		var x=minf(11.9,half.x-2.)
		for i in n:
			var y=(i-(n-1)*.5)*half.y*2/n
			var w=minf(5.5,half.y/n-1.)
			var m=[at(b,0,y),b[1],b[2],Vector2(x,w)]
			cover(PackedVector2Array([at(m,-x,-w),at(m,x,-w),at(m,x,w),at(m,-x,w)]),Color(.06,.13,.26),.065)
			outline(m,-x,-w,x,w)
			outline(m,-x,-w*.75,x,w*.75)
			for f in [-1.,1.]: s.strip(at(m,f*6.4,-w*.75),at(m,f*6.4,w*.75),.05,LINE,.085)
			s.strip(at(m,-6.4,0),at(m,6.4,0),.05,LINE,.085)
			s.put("net",m[0],atan2(b[1].x,b[1].y),w)
func football(poly,b):
	mown(poly,b)
	var x=minf(b[3].x*.93,55.)
	var y=minf(b[3].y*.9,36.)
	var k=clampf(y/34.,.35,1.)
	outline(b,-x,-y,x,y,.08)
	s.strip(at(b,0,-y),at(b,0,y),.08,LINE,.085)
	circle(b,0,0,9.15*k,.08)
	for f in [-1.,1.]:
		outline(b,f*x,-20.1*k,f*(x-16.5*k),20.1*k,.08)
		outline(b,f*x,-9.1*k,f*(x-5.5*k),9.1*k,.08)
		s.put("goal",at(b,f*x,0),atan2(b[1].x*f,b[1].y*f))
	if b[3].x>34:
		for f in [-1.,1.]:
			for g in [-1.,1.]:
				var p=at(b,f*x*.7,g*(b[3].y+2.))
				if s_clear(p,.6): s.put("flood",p,atan2(b[2].x*g,b[2].y*g))
			if s_clear(at(b,f*8.,b[3].y+3.),3.): s.put("stand",at(b,f*8.,b[3].y+3.),atan2(b[2].x,b[2].y))
func diamond(poly,b):
	mown(poly,b)
	# Home plate goes in the corner with the most room in front of it.
	var best=null
	for p in poly:
		var dir=(b[0]-p).normalized()
		var score=p.distance_to(b[0])
		if best==null or score<best[1]: best=[p,score,dir]
	var size=clampf(minf(b[3].x,b[3].y)*.62,14.,27.4)
	var d=best[2]
	var home=best[0]+d*size*.28
	var l=d.rotated(PI/4)
	var r=d.rotated(-PI/4)
	var infield=home+d*size*.72
	var fan=PackedVector2Array([home-d*2.5])
	for i in 13: fan.append(infield+d.rotated(-PI*.62+i*PI*1.24/12.)*size*.86)
	for part in Geometry2D.intersect_polygons(fan,poly): cover(part,CLAY,.065)
	var m=size*.12
	var grass=PackedVector2Array([home+d*m*1.4,home+l*(size-m)+r*m,home+(l+r)*(size-m),home+r*(size-m)+l*m])
	cover(grass,TURF[1],.08)
	disc(home+d*size*.67,1.7,CLAY,.095)
	for q in [home,home+l*size,home+r*size,home+(l+r)*size]: s.strip(q-d*.25,q+d*.25,.25,LINE,.11)
	for q in [l,r]: s.strip(home,home+q*size*2.1,.05,LINE,.10)
	s.put("backstop",home-d*4.,atan2(d.x,d.y))
func clip(path):
	# Pieces of a line that lie inside this tile, ending exactly on its border.
	var out=[]
	var now=PackedVector2Array()
	var frame=PackedVector2Array([Vector2.ZERO,Vector2(c.side,0),Vector2(c.side,c.side),Vector2(0,c.side)])
	return Geometry2D.intersect_polyline_with_polygon(path,frame)
func railway(row):
	for path in clip(row[0]):
		# Even spacing makes both the track and the trains bend smoothly.
		var points=PackedVector2Array([path[0]])
		for i in range(1,path.size()):
			var n=maxi(1,roundi(path[i-1].distance_to(path[i])/8.))
			for k in n: points.append(path[i-1].lerp(path[i],(k+1)/float(n)))
		if points.size()<2: continue
		var level=PackedVector3Array()
		for i in points.size():
			# Railways have gentle slopes, so the line is averaged over 50 m but stays on top of the ground.
			var y=0.
			var n=0
			for k in range(maxi(0,i-3),mini(points.size(),i+4)):
				y+=maxf(c.height(points[k]),c.deck(points[k],INF,true))
				n+=1
			level.append(Vector3(points[i].x,maxf(maxf(c.height(points[i]),c.deck(points[i],INF,true))+.04,y/n),points[i].y))
		if row[1]!="yard" or points.size()>14: c.tracks.append([level,row[2],row[1]])
		for i in range(1,points.size()):
			var a=level[i-1]
			var b=level[i]
			var o=(b-a).cross(Vector3.UP).normalized()
			var up=Vector3.UP*.16
			s.face(a-o*1.65+up,a+o*1.65+up,b+o*1.65+up,b-o*1.65+up,Vector3.UP,BALLAST)
			for f in [-1.,1.]: s.face(a+o*1.65*f+up,b+o*1.65*f+up,b+o*2.6*f-Vector3.UP*.5,a+o*2.6*f-Vector3.UP*.5,(o*f+Vector3.UP).normalized(),BALLAST*.9)
			s.put("track",points[i-1],0.,[a+up,b+up])
			if i%6==3 and row[2]=="rail" and row[1]=="":
				var q=points[i]+Vector2(o.x,o.z)*3.
				if inside(q) and not c.road(q) and not c.built(q): s.put("catenary",q,atan2(o.x,o.z))
func nearest_block(p,limit):
	var best=null
	var gap=limit
	for list in [c.blocks,c.homes]:
		for info in list:
			if info.mid.distance_to(p)>gap+info.half.length(): continue
			var d=0. if Geometry2D.is_point_in_polygon(p,info.poly) else info.mid.distance_to(p)-info.half.x*.6
			if d<gap:
				gap=d
				best=info
	return best
func by_road(p,out,reach=60.):
	# A free spot on the pavement next to p, and the direction away from the road.
	var r=s.road_near(p)
	if r==null or r[1]>reach: return null
	var o=r[0].direction_to(p) if r[1]>.5 else Vector2(-r[3].y,r[3].x)
	var q=s.clear_spot(r[0]+o*(r[2]*.5+out),o,5.)
	return null if q==null else [q,o]
func places():
	var stops=[]
	var flags=[]
	for row in c.pois:
		var p=row[0]
		match row[1]:
			"bus":
				if row[2]!="bus_stop" or stops.any(func(q): return q.distance_to(p)<14.): continue
				var spot=by_road(p,2.4,30.)
				if spot==null: continue
				stops.append(p)
				s.put("shelter" if c.urban or posmod(int(p.x+p.y),3)==0 else "busstop",spot[0],atan2(spot[1].x,spot[1].y))
			"fuel":
				if row[2]!="fuel": continue
				for i in 40:
					var q=p+Vector2.from_angle(i*2.4)*i*.55
					if not c.built(q) and not c.built(q+Vector2(5,0)) and not c.built(q-Vector2(5,0)) and not c.built(q+Vector2(0,5)) and not c.built(q-Vector2(0,5)) and inside(q):
						var r=s.road_near(q)
						if r!=null and r[1]<r[2]*.5+6.5: continue
						s.put("fuel",q,atan2(r[3].x,r[3].y) if r!=null else 0.)
						break
			"monument":
				if s_clear(p,2.): s.put("statue",p,rng.randf()*TAU)
			"entrance":
				if row[2]=="subway_entrance" and s_clear(p,.8): s.put("subway",p,rng.randi_range(0,3)*PI*.5)
			"school","police","fire_station","town_hall","post","library":
				if flags.any(func(q): return q.distance_to(p)<45.): continue
				var spot=by_road(p,4.,90.)
				if spot!=null:
					flags.append(p)
					s.put("flag",spot[0],rng.randf()*TAU)
			"place_of_worship":
				if row[2]=="christian":
					var info=nearest_block(p,14.)
					if info!=null and not info.has("spire"): spire(info)
			"garden","park":
				if s_clear(p,3.) and c.soil(p).r<.1: s.put("fountain" if row[1]=="garden" or rng.randf()<.4 else "gazebo",p,rng.randf()*TAU)
	c.real_stops=stops.size()
func wall(a,b,y0,y1,tint):
	c.quad(Vector3(a.x,y0,a.y),Vector3(b.x,y0,b.y),Vector3(b.x,y1,b.y),Vector3(a.x,y1,a.y),Vector3(b.y-a.y,0,a.x-b.x).normalized(),tint)
func spire(info):
	info.spire=true
	var size=clampf(minf(info.half.y*.42,2.6),1.2,2.6)
	var mid=info.centre+info.axis*(info.half.x-size)
	if not Geometry2D.is_point_in_polygon(mid,info.poly): mid=info.mid
	var ring=[]
	for q in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1)]: ring.append(mid+(info.axis*q.x+info.across*q.y)*size)
	var low=info.roof-1.
	var top=info.roof+info.rise+size*1.7
	var tip=Vector3(mid.x,top+size*4.2,mid.y)
	for i in 4:
		var a=ring[i-1]
		var b=ring[i]
		if (b-a).cross(mid-a)>0:
			var t=a
			a=b
			b=t
		wall(a,b,low,top,Color(.6,.92,.4))
		var n=Vector3(b.y-a.y,0,a.x-b.x).normalized()
		c.tri(Vector3(a.x,top,a.y),Vector3(b.x,top,b.y),tip,(n+Vector3.UP*.24).normalized(),Color(.2,.35,.99),Vector2(0,9),Vector2(size*2,9),Vector2(size,0))
func numbers():
	# Real house numbers, given to the nearest front door.
	for row in c.numbers:
		var best=null
		var gap=16.
		for cell in near_cells(row[0]):
			for i in c.home_cells.get(cell,[]):
				var info=c.homes[i]
				var d=0. if Geometry2D.is_point_in_polygon(row[0],info.poly) else info.mid.distance_to(row[0])
				if d<gap:
					gap=d
					best=info
		if best!=null and not best.has("number"): best.number=row[1]
func near_cells(p):
	var k=c.cell_of(p)
	return [k,k+Vector2i(1,0),k-Vector2i(1,0),k+Vector2i(0,1),k-Vector2i(0,1)]
func waters():
	# Places with open water all around, for boats.
	var n=int(c.side/70)
	for j in range(1,n):
		for i in range(1,n):
			var p=Vector2(i,j)*70.
			var ok=true
			for d in [Vector2.ZERO,Vector2(32,0),Vector2(-32,0),Vector2(0,32),Vector2(0,-32)]:
				var q=c.soil(p+d)
				if q.g<.7 or q.r>.2: ok=false
			if ok: c.sea.append(p)
func stars():
	# Ten hidden stars per tile: on lawns, pavements and flat roofs. Always in the same places.
	var r=RandomNumberGenerator.new()
	r.seed=posmod(c.base.x,16384)*7717+c.base.y*13
	for i in 10:
		for tries in 30:
			if i>6 and c.blocks.size():
				var info=c.blocks[r.randi()%c.blocks.size()]
				if not info.ridged and Geometry2D.is_point_in_polygon(info.mid,info.poly):
					c.stars.append(Vector3(info.mid.x,info.roof+1.1,info.mid.y))
					break
			var p=Vector2(r.randf_range(20,c.side-20),r.randf_range(20,c.side-20))
			var road=s.road_near(p)
			if road==null or road[1]>45 or not s_clear(p,1.2) or c.soil(p).g>.6: continue
			c.stars.append(c.on3(p,1.1))
			break
