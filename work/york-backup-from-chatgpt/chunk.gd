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
var water=Color8(0,0,255)
var grove=Color8(0,254,0)
var tarmac=Color8(243,0,0)
var random=RandomNumberGenerator.new()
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
	var start=a*(N/side)
	var end=b*(N/side)
	var n=start.distance_to(end)
	var w=maxi(1,roundi(width*N/side))
	var half=int(w/2)
	var size=Vector2i(w,w)
	var inc=maxf(1,w*.144)
	var count=ceili(n/inc)
	if count>6500: return
	for i in count+1:
		var p=Vector2i(start.lerp(end,float(i)/maxi(1,count)))
		if p.x>=-half and p.y>=-half and p.x<N+half and p.y<N+half:
			mask.fill_rect(Rect2i(p-Vector2i(half,half),size),c)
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
	var roof_color=Color(random.randf_range(.18,.59),.21,.99)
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
func make(id,w,b,img):
	base=id
	side=w
	random.seed=posmod(id.x,16384)*19931+id.y
	local_york=(Vector2(4772-id.x,6197-id.y)+Vector2(.837753742,.407426553))*side
	for j in 65:
		for i in 65: grid.append(dem(img,i,j))
	mask=Image.create(N,N,false,Image.FORMAT_RGB8)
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
					line(a,z,w1+2.9,verge)
				else:
					line(a,z,w1,tarmac if w1>=15 else (paved if w1>=4 else verge))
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
	for j in 4400:
		var q=Vector2(random.randf(),random.randf())*side
		if q.distance_to(local_york)<345 or occupied.has(Vector2i(q/16)): continue
		var px=Vector2i(q*(N/side))
		if px.x>=N or px.y>=N: continue
		var tint=mask.get_pixelv(px)
		if tint.b>.1 or tint.r>.1: continue
		if tint.g<.2 and (j>740 or routes.size()<12): continue
		var h=height(q)
		if h<.2 or h>2450: continue
		branches.append(Vector3(q.x,h-.18,q.y))
	mask.generate_mipmaps()
	return self

