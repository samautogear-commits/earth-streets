extends RefCounted
const geo=preload("res://york_data.gd")
const N=2048
const step=64
var mask:Image
var side:float
var base:Vector2i
var grid=PackedFloat32Array()
var roads=[]
var names=[]
var objects=[]
var markings=PackedVector3Array()
var vertex=PackedVector3Array()
var uv=PackedVector2Array()
var norms=PackedVector3Array()
var color=PackedColorArray()
var branches=[]
var routes=[]
var local_york:Vector2
var paved=Color8(255,0,0)
var verge=Color8(73,0,0)
# Red holds roads and pavement. Green holds woodland (low) and water (full).
var water=Color8(0,255,0)
var grove=Color8(0,90,0)
var tarmac=Color8(243,0,0)
var random=RandomNumberGenerator.new()
var at=Vector3.INF
var cells={}
var ground_v=PackedVector3Array()
var ground_n=PackedVector3Array()
var ground_uv=PackedVector2Array()
var ground_i=PackedInt32Array()
func dem(dem_image:Image,i:int,j:int):
	var px=posmod(base.x,4)*64+i
	var py=posmod(base.y,4)*64+j
	var value=0.
	if dem_image:
		var c=dem_image.get_pixel(mini(px,255),mini(py,255))
		value=maxf(-.35,c.r8*256+c.g8+c.b8/256.-32768.)
	if abs(base.x-4772)<=1 and base.y==6197:
		var off=Vector2(i,j)*(side/64.)-local_york
		var outer=maxf(absf(off.x),absf(off.y))
		if outer<490:
			var u=off.x/50.+10
			var v=off.y/50.+10
			var a=int(u)
			var b=int(v)
			var near=lerpf(lerpf(geo.terrain[b][a],geo.terrain[b][a+1],u-a),lerpf(geo.terrain[b+1][a],geo.terrain[b+1][a+1],u-a),v-b)
			value=lerpf(90.18+near,value,smoothstep(380,490,outer))
	return value
func height(p:Vector2):
	var x=clampf(p.x*64./side,0,63.9999)
	var z=clampf(p.y*64./side,0,63.9999)
	var i=int(z)*65+int(x)
	var a=x-int(x)
	var b=z-int(z)
	if a+b<=1.: return grid[i]*(1-a-b)+grid[i+1]*a+grid[i+65]*b
	return grid[i+66]*(a+b-1)+grid[i+1]*(1-b)+grid[i+65]*(1-a)
func line(a:Vector2,b:Vector2,width:float,c:Color):
	# Fills the exact capsule between two points, with blended edge pixels.
	# Mostly horizontal segments are scanned by column so both kinds stay smooth.
	var p=a*(N/side)
	var q=b*(N/side)
	var half=maxf(width*N/side*.5,.72)
	if maxf(p.x,q.x)+half<0 or minf(p.x,q.x)-half>N: return
	if maxf(p.y,q.y)+half<0 or minf(p.y,q.y)-half>N: return
	var flip=absf(q.x-p.x)>absf(q.y-p.y)
	if flip:
		p=Vector2(p.y,p.x)
		q=Vector2(q.y,q.x)
	var n=p.direction_to(q).orthogonal()*half
	var ring=[p+n,q+n,q-n,p-n]
	for y in range(maxi(0,floori(minf(p.y,q.y)-half)),mini(N,ceili(maxf(p.y,q.y)+half)+1)):
		var cy=y+.5
		var left=INF
		var right=-INF
		for e in [p,q]:
			var dy=absf(cy-e.y)
			if dy<half:
				var r=sqrt(half*half-dy*dy)
				left=minf(left,e.x-r)
				right=maxf(right,e.x+r)
		for k in 4:
			var u=ring[k-1]
			var v=ring[k]
			if (u.y<=cy)==(v.y<=cy): continue
			var x=u.x+(cy-u.y)/(v.y-u.y)*(v.x-u.x)
			left=minf(left,x)
			right=maxf(right,x)
		if left>right: continue
		var x1=ceili(left)
		var x2=floori(right)
		blend(x1-1,y,x1-left,c,flip)
		blend(x2,y,right-x2,c,flip)
		x1=maxi(0,x1)
		x2=mini(N,x2)
		if x1<x2: mask.fill_rect(Rect2i(y,x1,1,x2-x1) if flip else Rect2i(x1,y,x2-x1,1),c)
func blend(x,y,amount,c,flip):
	if x<0 or x>=N or amount<=.02: return
	var at1=Vector2i(y,x) if flip else Vector2i(x,y)
	var old=mask.get_pixelv(at1)
	if old.r<=c.r: mask.set_pixelv(at1,old.lerp(c,minf(1.,amount)))
func polygon(path,c):
	var minz=N
	var maxz=0
	var q=PackedVector2Array()
	for p in path:
		var scaled=p*(N/side)
		q.append(scaled)
		minz=mini(minz,int(scaled.y))
		maxz=maxi(maxz,int(scaled.y))
	var edges=[]
	for k in q.size():
		var a=q[k-1]
		var b=q[k]
		if a.y>b.y:
			var t=b
			b=a
			a=t
		if b.y>a.y: edges.append(Vector4(a.x,a.y,(b.x-a.x)/(b.y-a.y),b.y))
	edges.sort_custom(func(a,b):return a.y<b.y)
	var active=[]
	var index=0
	for y in range(maxi(0,minz),mini(N,maxz+1)):
		while index<edges.size() and edges[index].y<=y:
			active.append(edges[index])
			index+=1
		var xs=[]
		for j in range(active.size()-1,-1,-1):
			var e=active[j]
			if e.w<=y: active.remove_at(j)
			else: xs.append(int(e.x+(y-e.y)*e.z))
		xs.sort()
		for k in range(1,xs.size(),2):
			var x1=maxi(0,xs[k-1])
			var x2=mini(N,xs[k])
			if x1<x2: mask.fill_rect(Rect2i(x1,y,x2-x1,1),c)
func house(poly,props):
	if poly.size()<3: return
	var bounds=Rect2(poly[0],Vector2.ZERO)
	for pt in poly: bounds=bounds.expand(pt)
	var mid=bounds.get_center()
	if mid.distance_to(local_york)<324: return
	if minf(bounds.size.x,bounds.size.y)<1.5: return
	if bounds.end.x<0 or bounds.end.y<0 or bounds.position.x>side or bounds.position.y>side: return
	var h=clampf(float(props.get("render_height",6)),2.8,950)
	var lower=maxf(0,float(props.get("render_min_height",0)))
	if h<=lower: return
	var high=height(mid)
	var low=high
	for v in poly:
		low=minf(low,height(v))
		high=maxf(high,height(v))
	var roof=high+h
	low=high+lower if lower>.1 else low-1.2
	var pitched=0.
	if h<=9 and bounds.size.length()<35 and Geometry2D.is_point_in_polygon(mid,poly):
		pitched=minf(minf(bounds.size.x,bounds.size.y)*.24,3.4)
	objects.append([bounds,low,roof+pitched,poly])
	var style=random.randi_range(0,3)
	var tint=Color((style+.5)*.25,random.randf_range(.65,1.),.05)
	if h>32 and style==0: tint.b=.13
	elif h<=12 and bounds.size.length()<36: tint=Color(random.randf(),random.randf_range(.74,1.),.4)
	elif h<=12 and style==3: tint.r=.125
	var roof_color=Color(random.randf_range(.12,.66),random.randf_range(.2,.62),.99)
	var reverse=Geometry2D.is_polygon_clockwise(poly)
	for i in poly.size():
		var a=poly[i-1]
		var b=poly[i]
		if a==b: continue
		var normal=Vector3(b.y-a.y,0,a.x-b.x).normalized()
		if reverse: normal=-normal
		var width=a.distance_to(b)
		var pa=Vector3(a.x,low,a.y)
		var pb=Vector3(b.x,low,b.y)
		var ra=Vector3(a.x,roof,a.y)
		var rb=Vector3(b.x,roof,b.y)
		var row=roof-low
		for v in [pa,pb,rb,pa,rb,ra]:
			vertex.append(v)
			norms.append(normal)
			uv.append(Vector2(width if v==pb or v==rb else 0.,row if v==pa or v==pb else 0.))
			color.append(tint)
		if pitched>0:
			var top=Vector3(mid.x,roof+pitched,mid.y)
			var slope=(rb-ra).cross(top-ra).normalized()
			if slope.y<0: slope=-slope
			for v in [ra,rb,top]:
				vertex.append(v)
				norms.append(slope)
				uv.append(Vector2(v.x,v.z))
				color.append(roof_color)
	if pitched==0:
		var idx=Geometry2D.triangulate_polygon(poly)
		for i in idx:
			vertex.append(Vector3(poly[i].x,roof,poly[i].y))
			norms.append(Vector3.UP)
			uv.append(poly[i])
			color.append(roof_color)
func index_shapes(where):
	# Collision lookup, in the same 56 m cells the game uses.
	at=where
	cells={}
	var offset=Vector2(at.x,at.z)
	var move=Transform2D(0,offset)
	for w in objects:
		var rect=Rect2(w[0].position+offset,w[0].size)
		var copy=[rect,w[1],w[2],move*w[3],base]
		for ix in range(floori((rect.position.x-6)/56),floori((rect.end.x+6)/56)+1):
			for iz in range(floori((rect.position.y-6)/56),floori((rect.end.y+6)/56)+1):
				var cell=Vector2i(ix,iz)
				if not cells.has(cell): cells[cell]=[]
				cells[cell].append(copy)
func build_ground():
	for j in 65:
		for i in 65:
			var k=j*65+i
			ground_uv.append(Vector2(i,j)/64.)
			ground_v.append(Vector3(i*side/64.,grid[k]-.045,j*side/64.))
			ground_n.append(Vector3(grid[k-mini(1,i)]-grid[k+mini(1,64-i)],side/32.,grid[k-65*mini(1,j)]-grid[k+65*mini(1,64-j)]).normalized())
			if j*i!=0: ground_i.append_array(PackedInt32Array([k-66,k-65,k-1,k-1,k-65,k]))
	for b in 4:
		var lower=ground_v.size()
		for i in 65:
			var index=[i,4160+i,i*65,i*65+64][b]
			ground_v.append(ground_v[index]-Vector3.UP*55)
			ground_n.append(Vector3.UP)
			ground_uv.append(ground_uv[index])
			if i>0:
				var prev=index-(1 if b<2 else 65)
				var a=lower+i
				ground_i.append_array(PackedInt32Array([prev,index,a,prev,a,a-1,index,prev,a,a,prev,a-1]))
func seal_edges():
	for b in 4:
		for i in 65:
			var index=[i,4160+i,i*65,i*65+64][b]
			ground_v[index].y=grid[index]-.045
			ground_v[4225+b*65+i].y=ground_v[index].y-55
func make(id,w,b,img,where=Vector3.ZERO):
	base=id
	side=w
	random.seed=posmod(id.x,16384)*19931+id.y
	local_york=(Vector2(4772-id.x,6197-id.y)+Vector2(.837753742,.407426553))*side
	for j in 65:
		for i in 65: grid.append(dem(img,i,j))
	mask=Image.create(N,N,false,Image.FORMAT_RG8)
	mask.fill(Color.BLACK)
	var houses=[]
	var streets=[]
	var rivers=[]
	var runways=[]
	var labels={}
	for row in preload("res://vector_tile.gd").new().decode(b):
		var path=row[1]
		for j in path.size(): path[j]*=side
		var props=row[2]
		var type=props.get("class","")
		match row[0]:
			"building": houses.append([path,props])
			"water": rivers.append([path,0])
			"waterway": rivers.append([path,8 if type=="river" else 2])
			"park","landcover":
				if type in ["wood","forest","park","garden","scrub","nature_reserve"]: polygon(path,grove)
			"transportation":
				if type in ["ferry","aerialway","transit"]: continue
				var width={"motorway":11,"trunk":10,"primary":10,"secondary":9,"tertiary":8,"minor":6.8,"service":4.4,"rail":3.7,"track":3.2}.get(type,2.)
				if row[3]==3: polygon(path,verge)
				else: streets.append([path,width])
			"aeroway":
				if type in ["taxiway","runway","apron","helipad"]:
					if row[3]==3: polygon(path,tarmac)
					else: runways.append([path,42 if type=="runway" else 17])
			"transportation_name","place","poi":
				var label=props["name"].left(42)
				if labels.has(label) or names.size()>520: continue
				var p=path[int(path.size()/2)]
				if not Rect2(0,0,side,side).has_point(p): continue
				labels[label]=true
				if row[0]!="poi" or props.get("class","") in ["shop","school","cafe","hospital","museum","stadium","airport","railway"]:
					names.append([p,label,row[0]])
	for river in rivers:
		if river[1]==0: polygon(river[0],water)
		else:
			for j in range(1,river[0].size()): line(river[0][j-1],river[0][j],river[1],water)
	for pass1 in 2:
		for s in streets+runways:
			var w1=s[1]
			for i in range(1,s[0].size()):
				var a=s[0][i-1]
				var z=s[0][i]
				if pass1==0:
					if w1>=6 and w1<=11 and a.distance_to(z)>28: routes.append([a,z,w1])
					line(a,z,w1+(2.9 if w1>=4 else .3),verge)
				else:
					# Footpaths stop at the kerb instead of cutting across the road.
					if w1>=4: line(a,z,w1,tarmac if w1>=15 else paved)
					if w1>=8 and a.distance_to(z)>3.5:
						var along=a.direction_to(z)
						var lateral=Vector2(-along.y,along.x)*(.45 if w1>15 else .13)
						var length=a.distance_to(z)
						var n=maxi(1,roundi(length/(20 if w1>15 else 9)))
						for k in n:
							var mid=a.lerp(z,(k+.5)/n)
							var start=mid-along*minf(length*.23/n,5.4 if w1>15 else 2.5)
							var end=mid*2-start
							for v in [start-lateral,start+lateral,end+lateral,start-lateral,end+lateral,end-lateral]:
								markings.append(Vector3(v.x,height(v)+.026,v.y))
	for lot in houses:
		var poly=lot[0]
		house(poly,lot[1])
		if poly.size()>2 and poly.size()<200:
			var a=Rect2(poly[0],Vector2.ZERO)
			for pt in poly: a=a.expand(pt)
			roads.append(a.grow(2.5))
	var occupied={}
	for r in roads:
		for x in range(int(r.position.x/16),int(r.end.x/16)+1):
			for y in range(int(r.position.y/16),int(r.end.y/16)+1): occupied[Vector2i(x,y)]=true
	roads.clear()
	for j in 7600:
		if branches.size()>=2600: break
		var q=Vector2(random.randf(),random.randf())*side
		if q.distance_to(local_york)<345 or occupied.has(Vector2i(q/16)): continue
		var px=Vector2i(q*(N/side))
		if px.x>=N or px.y>=N: continue
		var tint=mask.get_pixelv(px)
		if tint.g>.6 or tint.r>.1: continue
		if tint.g<.2 and (j>1900 or routes.size()<12): continue
		var h=height(q)
		if h<.2 or h>2450: continue
		branches.append(Vector3(q.x,h-.18,q.y))
	mask.generate_mipmaps()
	build_ground()
	index_shapes(where)
	return self

