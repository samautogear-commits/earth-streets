extends RefCounted
# Bridges: a deck that runs from bank to bank above whatever lies below, with parapets,
# girders and piers. Runs on the background thread, before the ground is lowered under water.
const DECK=Color(.082,.082,.086)
const STONE=Color(.42,.41,.39)
const STEEL=Color(.17,.20,.20)
var c
var segs=[]
func plan(chunk,lines,under):
	# lines: [path, width, class, layer]. under: roads and rails that may pass below.
	c=chunk
	var rows=[]
	for l in lines:
		for piece in inside(l[0]): rows.append([piece[0],l[1],l[2],piece[1],piece[2]])
	# Pieces of one bridge arrive separately: join them end to end, so it has one smooth line.
	var again=true
	while again and rows.size()<400:
		again=false
		for i in rows.size():
			for j in rows.size():
				if i==j or absf(rows[i][1]-rows[j][1])>5. or rows[i][4] or rows[j][3]: continue
				var a=rows[i][0]
				var b=rows[j][0]
				if a[-1].distance_to(b[0])>.6 or a[-2].direction_to(a[-1]).dot(b[0].direction_to(b[1]))<.75: continue
				if rows.any(func(r): return r!=rows[i] and r!=rows[j] and r[0][0].distance_to(b[0])<.6): continue
				rows[i][0]=a+b.slice(1)
				rows[i][1]=maxf(rows[i][1],rows[j][1])
				rows[i][4]=rows[j][4]
				rows.remove_at(j)
				again=true
				break
			if again: break
	for r in rows: bridge(r,under)
func inside(path):
	# The part of a line that lies in this tile: [points, cut at the start, cut at the end].
	var out=[]
	var frame=Rect2(0,0,c.side,c.side)
	var now=[]
	var cut=false
	for i in range(1,path.size()):
		var a=path[i-1]
		var b=path[i]
		var t0=0.
		var t1=1.
		var d=b-a
		for k in 2:
			if absf(d[k])<.0001:
				if a[k]<0 or a[k]>c.side: t1=-1.
				continue
			var u=(0.-a[k])/d[k]
			var v=(c.side-a[k])/d[k]
			t0=maxf(t0,minf(u,v))
			t1=minf(t1,maxf(u,v))
		if t0>=t1:
			if now.size()>1: out.append([PackedVector2Array(now),cut,true])
			now=[]
			continue
		if now.is_empty():
			now=[a.lerp(b,t0)]
			cut=t0>0. or (i>1)
		now.append(a.lerp(b,t1))
		if t1<1.:
			out.append([PackedVector2Array(now),cut,true])
			now=[]
	if now.size()>1: out.append([PackedVector2Array(now),cut,false])
	return out
func bridge(r,under):
	var path=r[0]
	var half=r[1]*.5+(.9 if r[1]>=6. else .35)
	var size=0.
	for i in range(1,path.size()): size+=path[i-1].distance_to(path[i])
	if size<3.: return
	var big=r[1]>=8.
	var wide_water=12. if big else 5.
	var ya=c.height(path[0])
	var yb=c.height(path[-1])
	# Cut at the tile border: both tiles choose the same height there.
	if r[3]: ya+=wide_water
	if r[4]: yb+=wide_water
	var n=maxi(2,ceili(size/4.))
	var pts=[]
	var s=0.
	var seg=1
	var base=0.
	for i in n+1:
		s=size*i/n
		while seg<path.size()-1 and s>base+path[seg-1].distance_to(path[seg]):
			base+=path[seg-1].distance_to(path[seg])
			seg+=1
		pts.append(path[seg-1].lerp(path[seg],clampf((s-base)/maxf(.001,path[seg-1].distance_to(path[seg])),0.,1.)))
	# How much it has to rise in the middle to clear what passes below.
	var rise=0.
	for i in range(1,n):
		var t=i/float(n)
		var g=c.height(pts[i])
		var need=0.
		if c.soil(pts[i]).g>.75: need=1.6
		for u in under:
			if absf(u[0].x-pts[i].x)>u[2] or absf(u[0].y-pts[i].y)>u[2]: continue
			if Geometry2D.get_closest_point_to_segment(pts[i],u[0],u[1]).distance_to(pts[i])<4.: need=5.2
		if need>0.: rise=maxf(rise,(g+need-lerpf(ya,yb,t))/maxf(.35,4.*t*(1.-t)))
	rise=clampf(rise,0.,size*.055)
	if r[3] or r[4]: rise=0.
	var last=null
	var d1=Vector2.RIGHT
	for i in n+1:
		var t=i/float(n)
		var y=lerpf(ya,yb,t)+rise*4.*t*(1.-t)
		y=maxf(y,c.height(pts[i])+.02)
		if i<n: d1=pts[i].direction_to(pts[i+1])
		var o=Vector2(-d1.y,d1.x)
		var now=[pts[i],y,o]
		if last!=null: piece(last,now,half,r,i)
		if i>0 and i<n and i%6==3 and y-c.height(pts[i])>3.2: pier(now,half)
		last=now
func at(row,x,up): 
	var p=row[0]+row[2]*x
	return Vector3(p.x,row[1]+up,p.y)
func piece(a,b,half,r,i):
	var road=r[2]!="rail"
	var wide=r[1]>=6.
	var top=DECK if road and wide else (Color(.30,.28,.26) if not road else Color(.36,.34,.31))
	face(at(a,-half,0),at(a,half,0),at(b,half,0),at(b,-half,0),Vector3.UP,top)
	var deep=-1.15 if wide else -.45
	face(at(a,-half,deep),at(a,half,deep),at(b,half,deep),at(b,-half,deep),Vector3.DOWN,STONE*.55)
	for f in [-1.,1.]:
		var out=Vector3(a[2].x,0,a[2].y)*f
		var e=half*f
		face(at(a,e,deep),at(b,e,deep),at(b,e,.02),at(a,e,.02),out,STONE*.82)
		if wide:
			# Raised footway edge and a solid parapet with a rail on top.
			var x0=(half-.30)*f
			face(at(a,e,.0),at(b,e,.0),at(b,e,.82),at(a,e,.82),out,STONE)
			face(at(a,x0,.0),at(b,x0,.0),at(b,x0,.82),at(a,x0,.82),-out,STONE*.96)
			face(at(a,x0,.82),at(b,x0,.82),at(b,e,.82),at(a,e,.82),Vector3.UP,STONE*1.12)
			for h in [1.02,1.16]:
				face(at(a,e-.10*f,h),at(b,e-.10*f,h),at(b,e-.10*f,h+.07),at(a,e-.10*f,h+.07),out,STEEL)
				face(at(a,e-.18*f,h+.07),at(b,e-.18*f,h+.07),at(b,e-.10*f,h+.07),at(a,e-.10*f,h+.07),Vector3.UP,STEEL*1.3)
			post(a,e-.14*f,.82,1.23)
		else:
			face(at(a,e,.95),at(b,e,.95),at(b,e,1.05),at(a,e,1.05),out,STEEL)
			face(at(a,e,.45),at(b,e,.45),at(b,e,.50),at(a,e,.50),out,STEEL)
			post(a,e,-.1,1.05)
	if wide:
		# Lane paint, a hair above the tarmac.
		var twin=r[1]>=8. and r[5] if r.size()>5 else r[1]>=8.
		if twin:
			for x in [-.15,.15]: face(at(a,x-.05,.012),at(a,x+.05,.012),at(b,x+.05,.012),at(b,x-.05,.012),Vector3.UP,Color(.93,.66,.12))
		for x in [-half+.75,half-.75]: face(at(a,x-.05,.012),at(a,x+.05,.012),at(b,x+.05,.012),at(b,x-.05,.012),Vector3.UP,Color(.88,.88,.84))
	c.decks.append([a[0],b[0],half,a[1],b[1],road])
	var k=c.decks.size()-1
	var box=Rect2(a[0],Vector2.ZERO).expand(b[0]).grow(half+1.)
	for x in range(floori(box.position.x/40.),floori(box.end.x/40.)+1):
		for z in range(floori(box.position.y/40.),floori(box.end.y/40.)+1):
			var cell=Vector2i(x,z)
			if not c.deck_cells.has(cell): c.deck_cells[cell]=[]
			c.deck_cells[cell].append(k)
func post(a,x,y0,y1):
	var o=Vector3(a[2].x,0,a[2].y)*.035
	var d=Vector3(a[2].y,0,-a[2].x)*.035
	var p=at(a,x,y0)
	var q=at(a,x,y1)
	for n in [o,-o,d,-d]:
		var s=Vector3(-n.z,0,n.x)
		face(p+n-s,p+n+s,q+n+s,q+n-s,n.normalized(),STEEL)
func pier(a,half):
	# A wall-like column under the deck, and the beam it carries.
	var o=Vector3(a[2].x,0,a[2].y)
	var d=Vector3(a[2].y,0,-a[2].x)
	var low=c.height(a[0])-6.
	var m=Vector3(a[0].x,0,a[0].y)
	for row in [[half*.55,.55,low,a[1]-1.9,STONE*.86],[half*.98,.75,a[1]-1.95,a[1]-1.1,STONE*.92]]:
		var x=o*row[0]
		var z=d*row[1]
		c.piers.append([a[0],a[2],row[0],row[1],row[2],row[3]])
		var spot1=Vector2i(floori(a[0].x/40.),floori(a[0].y/40.))
		for i1 in range(-1,2):
			for j1 in range(-1,2):
				var key1=spot1+Vector2i(i1,j1)
				if not c.pier_cells.has(key1): c.pier_cells[key1]=[]
				c.pier_cells[key1].append(c.piers.size()-1)
		var lo=m+Vector3.UP*row[2]
		var hi=m+Vector3.UP*row[3]
		for f in [-1.,1.]:
			face(lo-x+z*f,lo+x+z*f,hi+x+z*f,hi-x+z*f,d*f,row[4])
			face(lo+x*f-z,lo+x*f+z,hi+x*f+z,hi+x*f-z,o*f,row[4])
		face(lo-x-z,lo+x-z,lo+x+z,lo-x+z,Vector3.DOWN,row[4]*.6)
func face(a,b,d,e,normal,tint):
	c.span_v.append_array(PackedVector3Array([a,b,d,a,d,e]))
	for i in 6:
		c.span_n.append(normal)
		c.span_c.append(Color(tint,.95))
