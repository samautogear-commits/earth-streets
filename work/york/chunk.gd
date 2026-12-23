extends RefCounted
# Builds one map tile on a background thread: terrain, roads, buildings, trees.
# Small details (signs, porches, fences...) are added later, near the player, by detail.gd.
const geo=preload("res://york_data.gd")
const N=2048
const B=1024
const G=288
const S=G+1
const CELLS=12
var mask:Image
var solid:Image
var side:float
var base:Vector2i
var grid=PackedFloat32Array()
var names=[]
var objects=[]
var marks_v=PackedVector3Array()
var marks_n=PackedVector3Array()
var marks_c=PackedColorArray()
var vertex=PackedVector3Array()
var uv=PackedVector2Array()
var norms=PackedVector3Array()
var color=PackedColorArray()
var routes=[]
var lanes=[]
var homes=[]
var blocks=[]
var home_cells={}
var block_cells={}
var stuff={}
var shops=[]
var urban=false
# Extra real-world places, filled in by sites.gd
var sites=[]
var rails=[]
var tracks=[]
var pois=[]
var numbers=[]
var sea=PackedVector2Array()
var stars=[]
var beacons=PackedVector3Array()
var real_stops=0
var street_signs=[]
# Thin solid things (trunks, posts), in 8 m squares: x, z, radius, top.
var posts={}
# Road network used by traffic, signals and signs
var verts=PackedVector2Array()
var links=[]
var control=[]
# Trees
var tree_p=PackedVector3Array()
var tree_h=PackedFloat32Array()
var tree_k=PackedByteArray()
var number=0
var tree_cells={}
var tree_far={}
var local_york:Vector2
var york_poly=PackedVector2Array()
var paved=Color8(255,0,0)
var verge=Color8(73,0,0)
# Red holds roads and pavement. Green holds parks (low), woodland (middle) and water (full).
var water=Color8(0,255,0)
var grove=Color8(0,90,0)
var lawn=Color8(0,45,0)
var tarmac=Color8(243,0,0)
var took=0
var random=RandomNumberGenerator.new()
var at=Vector3.INF
var cells={}
# Bridges
var decks=[]
var deck_cells={}
var piers=[]
var pier_cells={}
func bridge_at(p:Vector3,grow=0.)->Variant:
	# The part of a bridge at this very spot: [underside, top], or nothing. grow widens it to whole blocks.
	var q=Vector2(p.x,p.z)
	var cell=Vector2i(floori(q.x/40.),floori(q.y/40.))
	for k in deck_cells.get(cell,[]):
		var d=decks[k]
		var ab=d[1]-d[0]
		var t=(q-d[0]).dot(ab)/maxf(.0001,ab.length_squared())
		if t<-.12 or t>1.12: continue
		var off=absf((q-d[0]).cross(ab.normalized()))
		if off>d[2]+grow: continue
		var y=lerpf(d[3],d[4],clampf(t,0.,1.))
		var low=y-(1.15 if d[2]>=3. else .45)
		var high=y+(1.0 if off>d[2]-.32-grow else 0.)
		if p.y>=low-grow and p.y<=high+grow: return [low,high]
	for k in pier_cells.get(cell,[]):
		var d=piers[k]
		if absf((q-d[0]).dot(d[1]))<=d[2]+grow and absf((q-d[0]).dot(d[1].orthogonal()))<=d[3]+grow and p.y>=d[4]-grow and p.y<=d[5]+grow: return [d[4],d[5]]
	return null
var span_v=PackedVector3Array()
var span_n=PackedVector3Array()
var span_c=PackedColorArray()
# Water: the height of its surface at every ground point, and where there is any.
var top=PackedFloat32Array()
var sheet=PackedByteArray()
var stream=Color8(0,204,0)
var ground_v=PackedVector3Array()
var ground_n=PackedVector3Array()
var ground_uv=PackedVector2Array()
var ground_w=PackedVector2Array()
var ground_i=PackedInt32Array()
func elevation(img:Image,deep:bool):
	# deep: a zoom-14 lidar tile (about 7 m per sample here). Otherwise a zoom-12 tile.
	img.convert(Image.FORMAT_RGB8)
	var raw=img.get_data()
	var w=img.get_width()
	var h=img.get_height()
	var span=w if deep else w/4.
	var ox=0. if deep else posmod(base.x,4)*span
	var oy=0. if deep else posmod(base.y,4)*span
	grid.resize(S*S)
	for j in S:
		# Samples sit at pixel centres, so tile edges are extrapolated by half a pixel.
		var y=oy+j*span/G-.5
		var y0=clampi(floori(y),0,h-2)
		var fy=y-y0
		for i in S:
			var x=ox+i*span/G-.5
			var x0=clampi(floori(x),0,w-2)
			var fx=x-x0
			var k=(y0*w+x0)*3
			var m=k+w*3
			var a=raw[k]*256.+raw[k+1]+raw[k+2]/256.
			var b=raw[k+3]*256.+raw[k+4]+raw[k+5]/256.
			var c=raw[m]*256.+raw[m+1]+raw[m+2]/256.
			var d=raw[m+3]*256.+raw[m+4]+raw[m+5]/256.
			grid[j*S+i]=maxf(-.35,lerpf(lerpf(a,b,fx),lerpf(c,d,fx),fy)-32768.)
func height(p:Vector2)->float:
	var x=clampf(p.x*G/side,0,G-.0001)
	var z=clampf(p.y*G/side,0,G-.0001)
	var i=int(z)*S+int(x)
	var a=x-int(x)
	var b=z-int(z)
	if a+b<=1.: return grid[i]*(1-a-b)+grid[i+1]*a+grid[i+S]*b
	return grid[i+S+1]*(a+b-1)+grid[i+1]*(1-b)+grid[i+S]*(1-a)
func surface(p:Vector2)->float:
	# How high the water stands here, or far below everything where there is none.
	if sheet.is_empty(): return -9999.
	var x=clampf(p.x*G/side,0,G-.0001)
	var z=clampf(p.y*G/side,0,G-.0001)
	var i=int(z)*S+int(x)
	if not (sheet[i] and sheet[i+1] and sheet[i+S] and sheet[i+S+1]): return -9999.
	var a=x-int(x)
	var b=z-int(z)
	return lerpf(lerpf(top[i],top[i+1],a),lerpf(top[i+S],top[i+S+1],a),b)
func deck(p:Vector2,below:float,rail=false)->float:
	# The highest bridge deck here that is not above the given height.
	var best=-9999.
	for k in deck_cells.get(Vector2i(floori(p.x/40.),floori(p.y/40.)),[]):
		var d=decks[k]
		if rail and d[5]: continue
		var ab=d[1]-d[0]
		var t=(p-d[0]).dot(ab)/maxf(.0001,ab.length_squared())
		if t<-.12 or t>1.12: continue
		if absf((p-d[0]).cross(ab.normalized()))>d[2]: continue
		var y=lerpf(d[3],d[4],clampf(t,0.,1.))
		if y<=below and y>best: best=y
	return best
func along_deck(p:Vector2,dir:Vector2,mid=null)->Variant:
	# The bridge that carries somebody going this way: [height, place between its railings], or nothing.
	# mid: the middle of the road, which tells twin bridges side by side apart.
	var best=null
	var least=INF
	if mid==null: mid=p
	for k in deck_cells.get(Vector2i(floori(p.x/40.),floori(p.y/40.)),[]):
		var d=decks[k]
		var ab=(d[1]-d[0]).normalized()
		if absf(ab.dot(dir))<.8: continue
		var t=(p-d[0]).dot(ab)/maxf(.0001,d[0].distance_to(d[1]))
		if t<-.12 or t>1.12: continue
		var off=ab.cross(p-d[0])
		if absf(off)>d[2]+1.6: continue
		var y=lerpf(d[3],d[4],clampf(t,0.,1.))
		var far=absf(ab.cross(mid-d[0]))+absf(clampf(t,0.,1.)-t)*d[0].distance_to(d[1])
		if far>=least: continue
		least=far
		var room=maxf(.1,d[2]-.65)
		best=[y,p+Vector2(-ab.y,ab.x)*(clampf(off,-room,room)-off)]
	return best
func carve():
	# Lays rivers and lakes into the ground: the bed goes down with the distance from the bank,
	# and the old surface is kept as the water level. Only the wet cells are visited.
	var wet=PackedByteArray()
	wet.resize(S*S)
	var cells1=PackedInt32Array()
	var bytes=mask.get_data()
	for j in S:
		var row=clampi(int(j*float(N)/G),0,N-1)*N
		for i in S:
			var at=(row+clampi(int(i*float(N)/G),0,N-1))*2
			if bytes[at+1]>229 and bytes[at]<38:
				wet[j*S+i]=1
				cells1.append(j*S+i)
	if cells1.is_empty(): return
	top=grid.duplicate()
	# Survey noise on the water is smoothed away. The border stays, so neighbouring tiles meet.
	var inner1=PackedInt32Array()
	for k in cells1:
		var i=k%S
		if i>0 and i<G and k>=S and k<S*G: inner1.append(k)
	for n in 9:
		var old=top.duplicate()
		for k in inner1:
			var sum=0.
			var w=0
			if wet[k-1]:
				sum+=old[k-1]
				w+=1
			if wet[k+1]:
				sum+=old[k+1]
				w+=1
			if wet[k-S]:
				sum+=old[k-S]
				w+=1
			if wet[k+S]:
				sum+=old[k+S]
				w+=1
			if w: top[k]=lerpf(old[k],sum/w,.7)
	var ring=wet.duplicate()
	var depth=PackedByteArray()
	depth.resize(S*S)
	var left=cells1
	for n in range(1,12):
		var next=ring.duplicate()
		var still=PackedInt32Array()
		for k in left:
			depth[k]=n
			var i=k%S
			if (i>0 and not ring[k-1]) or (i<G and not ring[k+1]) or (k>=S and not ring[k-S]) or (k<S*G and not ring[k+S]): next[k]=0
			else: still.append(k)
		ring=next
		left=still
		if left.is_empty(): break
	var bed=[0.,1.1,2.0,2.8,3.5,4.1,4.7,5.2,5.7,6.2,6.6,7.]
	for k in cells1:
		var i=k%S
		grid[k]=top[k]-(3. if i==0 or k<S or i==G or k>=S*G else bed[depth[k]])
	# The sheet of water reaches a little under the banks, level with the water beside it.
	sheet=wet.duplicate()
	var rim=cells1
	for n in 3:
		var had=sheet.duplicate()
		var fresh=PackedInt32Array()
		for from in rim:
			var fx=from%S
			var fz=int(from/S)
			for k in [from-1,from+1,from-S,from+S,from-S-1,from+S+1,from+S-1,from-S+1]:
				if k<0 or k>=S*S or sheet[k] or absi(k%S-fx)>1: continue
				var i=k%S
				var j=int(k/S)
				var sum=0.
				var w=0
				for z in range(maxi(0,j-1),mini(G,j+1)+1):
					for x in range(maxi(0,i-1),mini(G,i+1)+1):
						if had[z*S+x]:
							sum+=top[z*S+x]
							w+=1
				if w:
					top[k]=sum/w
					sheet[k]=1
					fresh.append(k)
		rim=fresh
	for k in S*S: if sheet[k]: top[k]-=.12
var walls_mesh=null
var marks_mesh=null
var span_mesh=null
func solid_mesh(v,n,c,t=null):
	if v.size()==0: return null
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_COLOR]=c
	if t!=null: a[Mesh.ARRAY_TEX_UV]=t
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m
func ready_meshes():
	walls_mesh=solid_mesh(vertex,norms,color,uv)
	marks_mesh=solid_mesh(marks_v,marks_n,marks_c)
	span_mesh=solid_mesh(span_v,span_n,span_c)
	for a in [vertex,norms,color,uv,marks_v,marks_n,marks_c,span_v,span_n,span_c]: a.clear()
var pool=null
var pool_at={}
func water_edges():
	# The neighbours' heights are only known once the tile joins the world.
	if pool==null: return
	var v=pool[0]
	for b in 4:
		for i in S:
			var m=edge(b,i)
			if pool_at.has(m): v[pool_at[m]].y=top[m]
	pool[0]=v
func water_mesh():
	# [vertices, uv, index] of the water, or nothing.
	if sheet.is_empty(): return null
	var v=PackedVector3Array()
	var t=PackedVector2Array()
	var idx=PackedInt32Array()
	var where={}
	var step=side/G
	for j in G:
		for i in G:
			var k=j*S+i
			if not sheet[k] or not sheet[k+1]: continue
			var q=[k,k+1,k+S,k+S+1]
			if not q.all(func(m): return sheet[m]) or not q.any(func(m): return top[m]>grid[m]-.02): continue
			for m in q:
				if where.has(m): continue
				where[m]=v.size()
				v.append(Vector3((m%S)*step,top[m],int(m/S)*step))
				t.append(Vector2(top[m]-grid[m],0))
			for m in [0,1,2,2,1,3]: idx.append(where[q[m]])
	pool_at=where
	return [v,t,idx] if v.size() else null
func on3(p:Vector2,lift=0.)->Vector3:
	return Vector3(p.x,height(p)+lift,p.y)
func road(p:Vector2)->bool:
	var x=int(p.x*N/side)
	var y=int(p.y*N/side)
	if x<0 or y<0 or x>=N or y>=N: return false
	return mask.get_pixel(x,y).r>.55
func soil(p:Vector2)->Color:
	return mask.get_pixel(clampi(int(p.x*N/side),0,N-1),clampi(int(p.y*N/side),0,N-1))
func built(p:Vector2)->bool:
	var x=int(p.x*B/side)
	var y=int(p.y*B/side)
	if x<0 or y<0 or x>=B or y>=B: return false
	return solid.get_pixel(x,y).r>.5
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
func polygon(path,c,img=null,n=N):
	if img==null: img=mask
	var minz=n
	var maxz=0
	var q=PackedVector2Array()
	for p in path:
		var scaled=p*(n/side)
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
	for y in range(maxi(0,minz),mini(n,maxz+1)):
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
			var x2=mini(n,xs[k])
			if x1<x2: img.fill_rect(Rect2i(x1,y,x2-x1,1),c)
func area_of(poly):
	var t=0.
	for i in poly.size(): t+=poly[i-1].cross(poly[i])
	return absf(t)*.5
func cell_of(p:Vector2)->Vector2i:
	return Vector2i(clampi(int(p.x*CELLS/side),0,CELLS-1),clampi(int(p.y*CELLS/side),0,CELLS-1))
func quad(a,b,c,d,normal,tint,ua=Vector2(0,-1),ub=Vector2(0,-1),uc=Vector2(0,-1),ud=Vector2(0,-1)):
	vertex.append_array(PackedVector3Array([a,b,c,a,c,d]))
	uv.append_array(PackedVector2Array([ua,ub,uc,ua,uc,ud]))
	for i in 6:
		norms.append(normal)
		color.append(tint)
func tri(a,b,c,normal,tint,ua=Vector2(0,-1),ub=Vector2(0,-1),uc=Vector2(0,-1)):
	vertex.append_array(PackedVector3Array([a,b,c]))
	uv.append_array(PackedVector2Array([ua,ub,uc]))
	for i in 3:
		norms.append(normal)
		color.append(tint)
var rail_cells={}
func over_rail(poly,box):
	# True when open railway runs right through this outline.
	var hits=0
	for x in range(floori(box.position.x/60.),floori(box.end.x/60.)+1):
		for y in range(floori(box.position.y/60.),floori(box.end.y/60.)+1):
			for q in rail_cells.get(Vector2i(x,y),[]):
				if box.has_point(q) and Geometry2D.is_point_in_polygon(q,poly): hits+=1
	return hits>=2
func house(poly,props,known):
	if poly.size()<3: return
	if poly[0].distance_to(poly[-1])<.05: poly=poly.slice(0,poly.size()-1)
	if poly.size()<3: return
	var bounds=Rect2(poly[0],Vector2.ZERO)
	for pt in poly: bounds=bounds.expand(pt)
	var mid=bounds.get_center()
	if minf(bounds.size.x,bounds.size.y)<1.5: return
	if bounds.end.x<0 or bounds.end.y<0 or bounds.position.x>side or bounds.position.y>side: return
	# A building on a tile border arrives with both tiles. The one that holds its middle draws it,
	# or it would stand there twice in two styles. Pieces cut off by the map stay with both.
	var rim=side*.0145
	if bounds.position.x>-rim and bounds.position.y>-rim and bounds.end.x<side+rim and bounds.end.y<side+rim and not (mid.x>=0 and mid.y>=0 and mid.x<side and mid.y<side): return
	if york_poly.size() and (Geometry2D.is_point_in_polygon(mid,york_poly) or (mid.distance_to(york_poly[0])<150 and Geometry2D.is_point_in_polygon(york_poly[0].lerp(york_poly[1],.5),poly))): return
	var area=area_of(poly)
	var diag=bounds.size.length()
	var h=float(props.get("render_height",5))
	if absf(h-5.)<.01:
		# No height on the map: judge from footprint and surveyed neighbours.
		var near=known.get(Vector2i(mid/130.),[0.,0])
		var typical=near[0]/near[1] if near[1]>=3 else 0.
		if area<38: h=2.6
		elif diag<31: h=[3.3,5.6,5.8,6.1,6.6,8.2][random.randi_range(0,5)] if typical<10 else typical*random.randf_range(.7,1.1)
		elif typical>0: h=clampf(typical*random.randf_range(.68,1.18),3.6,70)
		elif area>1500: h=random.randf_range(5.5,9.5)
		else: h=random.randf_range(4.8,10.5)
	h=clampf(h,2.4,950)
	var lower=maxf(0,float(props.get("render_min_height",0)))
	# Houses stand on a low plinth and are a whole number of floors high.
	if lower<.1 and (area<38 and h<4 or h<=10.5 and diag<38 and area>=38): h=maxi(1,roundi(h/2.85))*2.85+.32
	if h<=lower: return
	if h<30. and not rail_cells.is_empty() and over_rail(poly,bounds): return
	var high=height(mid)
	var low=high
	for v in poly:
		var y=height(v)
		low=minf(low,y)
		high=maxf(high,y)
	var roof=high+h
	low=high+lower if lower>.1 else low-1.2
	var home=h<=10.5 and diag<38 and area>=38 and lower<.1
	var shed=area<38 and h<4
	polygon(poly,Color.WHITE,solid,B)
	var style=random.randi_range(0,3)
	var cellw=3.2
	var cellh=4.
	var tint=Color((style+.5)*.25,random.randf_range(.68,1.),.05)
	if home or shed:
		tint=Color(random.randf(),random.randf_range(.76,1.),.4)
		cellw=2.9
		cellh=2.85
	elif h>32 and style==0: tint.b=.13
	elif style==0 or (h<=12 and style==3):
		tint.r=.125
		cellw=3.33
		cellh=3.04
	var floors=maxi(1,roundi((h-lower)/cellh))
	var ys=floors*cellh/(h-lower)
	if (home or shed) and lower<.1:
		floors=maxi(1,roundi((h-.32)/2.85))
		ys=1.
	var roof_color=Color(random.randf_range(.12,.66),random.randf_range(.2,.62),.99)
	var reverse=Geometry2D.is_polygon_clockwise(poly)
	# Oriented box along the longest wall, for ridged roofs.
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
	var centre=axis*(lo.x+hi.x)*.5+across*(lo.y+hi.y)*.5
	var half=(hi-lo)*.5
	if half.y>half.x:
		var t=axis
		axis=across
		across=-t
		half=Vector2(half.y,half.x)
	var ridged=(home or shed) and area/(4*half.x*half.y)>.66 and half.y<9.5
	var rise=clampf(half.y*random.randf_range(.58,.86),.8,3.9) if ridged else 0.
	var lip=0. if home or shed or lower>.1 else .75
	# The last part is the true shape of a sloping roof, to walk on.
	objects.append([bounds,low,roof+rise if ridged else roof,poly,[centre,axis,across,half,roof,rise] if ridged else null])
	var hue=props.get("colour",null)
	if hue is String and hue.is_valid_html_color():
		# The map knows this building's real colour: pick the closest wall.
		var paint=Color(hue)
		tint.g=clampf(.62+paint.get_luminance()*.5,.66,1.)
		if home or shed:
			tint.r=.2 if paint.h<.11 and paint.s>.33 else (.4 if paint.s<.16 else (.6 if paint.h>.45 else (.77 if paint.h<.17 else .95)))
		elif paint.s>.27 and (paint.h<.10 or paint.h>.94) and h<60:
			tint=Color(.125,tint.g,.05)
			ys=maxi(1,roundi((h-lower)/3.04))*3.04/(h-lower)
			cellw=3.33
	var plain=tint
	# The walls go up last, once it is known where the doors and shop windows are.
	var wall=[poly,low,roof,lip,ys,cellw,reverse,plain,null]
	# How high the wall is above the ground travels in the see-through channel, for mud and moss at its foot.
	plain.a=1. if roof-high>50. or lower>.1 else clampf((roof-high)/51.,.01,.985)
	wall[7]=plain
	walls.append(wall)
	if ridged:
		var over=.38 if home else .16
		var ux=Vector3(axis.x,0,axis.y)
		var vx=Vector3(across.x,0,across.y)
		var c=Vector3(centre.x,roof,centre.y)
		var slope=rise/half.y
		var hip=home and random.randf()<.3
		var end=half.x+over
		var peak=end-(half.y+over) if hip else end
		peak=maxf(peak,.2)
		var crest=c+Vector3.UP*(rise+.1)
		for f in [-1.,1.]:
			var e0=c+vx*f*(half.y+over)-ux*end-Vector3.UP*(over*slope-.1)
			var e1=e0+ux*2*end
			var r0=crest-ux*peak
			var r1=crest+ux*peak
			var nn=(vx*f*rise+Vector3.UP*half.y).normalized()
			var run=sqrt(half.y*half.y+rise*rise)
			quad(e0,e1,r1,r0,nn,roof_color,Vector2(0,run),Vector2(end*2,run),Vector2(end+peak,0),Vector2(end-peak,0))
			quad(e0,e1,e1-Vector3.UP*.17,e0-Vector3.UP*.17,vx*f,Color(.5,.95,.55))
			for g in [-1.,1.]:
				var eave=e1 if g>0 else e0
				var top1=r1 if g>0 else r0
				if hip:
					if f>0: tri(eave,eave-vx*2*(half.y+over),top1,(ux*g*rise+Vector3.UP*half.y).normalized(),roof_color,Vector2(0,run),Vector2(half.y*2,run),Vector2(half.y,0))
				else:
					quad(eave,top1,top1-Vector3.UP*.2,eave-Vector3.UP*.2,ux*g,Color(.5,.95,.55))
		if hip:
			for g in [-1.,1.]:
				var e0=c+ux*g*end-vx*(half.y+over)-Vector3.UP*(over*slope-.1)
				var e1=e0+vx*2*(half.y+over)
				quad(e0,e1,e1-Vector3.UP*.17,e0-Vector3.UP*.17,ux*g,Color(.5,.95,.55))
		else:
			for g in [-1.,1.]:
				var m=c+ux*g*half.x
				tri(m-vx*half.y,m+vx*half.y,m+Vector3.UP*rise,ux*g,plain)
	var crowned=home and not ridged and crown(poly,roof,half,roof_color)
	if not (home or shed) and lower<.1: rooftop(poly,centre,axis,across,half,roof,h,area,mid)
	var idx=Geometry2D.triangulate_polygon(poly)
	if crowned: idx=PackedInt32Array()
	for i in range(0,idx.size()-2,3):
		var p=[poly[idx[i]],poly[idx[i+1]],poly[idx[i+2]]]
		tri(Vector3(p[0].x,roof,p[0].y),Vector3(p[1].x,roof,p[1].y),Vector3(p[2].x,roof,p[2].y),Vector3.UP,roof_color,p[0],p[1],p[2])
	var info={"poly":poly,"mid":mid,"area":area,"roof":roof,"h":h,"floors":floors,"axis":axis,"across":across,"centre":centre,"half":half,"rise":rise,"r":tint.r,"front":-1,"reverse":reverse,"high":high,"shed":shed,"ridged":ridged,"cellw":cellw,"rows":maxi(1,roundi((h-lower)*ys/cellh)),"brick":tint.r<.25 and tint.b<.2,"lip":lip,"tone":tint.g,"seed":random.randi()}
	if not Rect2(0,0,side,side).has_point(mid) or lower>.1: return
	wall[8]=info
	objects[-1].append(info)
	var list=homes if home or shed else blocks
	var index1=home_cells if home or shed else block_cells
	var cell=cell_of(mid)
	if not index1.has(cell): index1[cell]=[]
	index1[cell].append(list.size())
	list.append(info)
var walls=[]
func raise_walls():
	for w in walls:
		var poly=w[0]
		var info=w[8]
		for i in poly.size():
			var a=poly[i-1]
			var b=poly[i]
			var width=a.distance_to(b)
			if width<.05: continue
			var normal=Vector3(b.y-a.y,0,a.x-b.x).normalized()
			if w[6]: normal=-normal
			var low=w[1]
			var top=w[2]+w[3]
			var across1=maxi(1,roundi(width/w[5]))*w[5]
			if width<1.6: across1=0.
			var y0=-w[3]
			var y1=(w[2]-low)*w[4]
			var d=(b-a)/width
			var part=func(s0,s1,h0,h1):
				if s1-s0<.005 or h1-h0<.005: return
				var p=a+d*s0
				var q=a+d*s1
				var u0=s0/width*across1
				var u1=s1/width*across1
				var v0=lerpf(y1,y0,(h0-low)/(top-low))
				var v1=lerpf(y1,y0,(h1-low)/(top-low))
				quad(Vector3(p.x,h0,p.y),Vector3(q.x,h0,q.y),Vector3(q.x,h1,q.y),Vector3(p.x,h1,p.y),normal,w[7],Vector2(u0,v0),Vector2(u1,v0),Vector2(u1,v1),Vector2(u0,v1))
			var x=0.
			for h in (openings(info,i) if info!=null else []):
				part.call(x,h[0],low,top)
				part.call(h[0],h[1],low,h[2])
				part.call(h[0],h[1],h[3],top)
				x=h[1]
			part.call(x,width,low,top)
	walls.clear()
static func openings(info,i):
	# Doorway and shop windows in one wall: [from, to, bottom, top, is a door], in order along it.
	var e=info.get("entry",null)
	if e==null or e[4]!=i: return []
	var m=info.poly[i-1].distance_to(e[0])
	var out=[[m-.55,m+.55,e[2],e[2]+2.16,true]]
	if info.get("shop",false):
		var u=info.shop_span
		if m-.67>u[0]+.3: out.push_front([u[0],m-.67,e[2]+.52,e[2]+2.66,false])
		if u[1]>m+.67+.3: out.append([m+.67,u[1],e[2]+.52,e[2]+2.66,false])
	return out
func crown(poly,roof,half,tint):
	# Hipped roof for L and T shaped houses: every wall gets its own slope, with a small flat top.
	var ring=poly if not Geometry2D.is_polygon_clockwise(poly) else PackedVector2Array(range(poly.size()).map(func(i): return poly[poly.size()-1-i]))
	var depth=minf(half.y*.42,2.6)
	var outer=[]
	var inner=[]
	var n=ring.size()
	for i in n:
		var a=ring[i-1].direction_to(ring[i])
		var b=ring[i].direction_to(ring[(i+1)%n])
		if a==Vector2.ZERO or b==Vector2.ZERO or a.dot(b)<-.5: return false
		# Inward side of an anticlockwise outline.
		var m=(Vector2(-a.y,a.x)+Vector2(-b.y,b.x))
		var k=2./maxf(.35,m.length_squared())
		inner.append(ring[i]+m*k*depth)
		outer.append(ring[i]-m*k*.36)
	var top=PackedVector2Array(inner)
	for i in n:
		if not Geometry2D.is_point_in_polygon(inner[i],ring): return false
		if inner[i-1].direction_to(inner[i]).dot(ring[i-1].direction_to(ring[i]))<.9: return false
	var cap=Geometry2D.triangulate_polygon(top)
	if cap.is_empty(): return false
	var rise=depth*.74
	for i in n:
		var a=outer[i-1]
		var b=outer[i]
		var c=inner[i]
		var d=inner[i-1]
		var out=Vector3(b.y-a.y,0,a.x-b.x).normalized()
		var size=a.distance_to(b)
		var y=roof-.18
		quad(Vector3(a.x,y,a.y),Vector3(b.x,y,b.y),Vector3(c.x,roof+rise,c.y),Vector3(d.x,roof+rise,d.y),(out*rise+Vector3.UP*depth).normalized(),tint,Vector2(0,depth*1.3),Vector2(size,depth*1.3),Vector2(size-depth,0),Vector2(depth,0))
		quad(Vector3(a.x,y,a.y),Vector3(b.x,y,b.y),Vector3(b.x,y-.17,b.y),Vector3(a.x,y-.17,a.y),out,Color(.5,.95,.55))
	for i in range(0,cap.size()-2,3):
		var p=[top[cap[i]],top[cap[i+1]],top[cap[i+2]]]
		tri(Vector3(p[0].x,roof+rise,p[0].y),Vector3(p[1].x,roof+rise,p[1].y),Vector3(p[2].x,roof+rise,p[2].y),Vector3.UP,tint,p[0],p[1],p[2])
	return true
func block(mid,ux,vx,size,y,high,tint):
	# Plain box standing on a roof.
	var a=mid-ux*size.x-vx*size.y
	var b=mid+ux*size.x-vx*size.y
	var c=mid+ux*size.x+vx*size.y
	var d=mid-ux*size.x+vx*size.y
	var ring=[a,b,c,d]
	for i in 4:
		var p=ring[i-1]
		var q=ring[i]
		var out=((p+q)*.5-mid).normalized()
		quad(Vector3(p.x,y,p.y),Vector3(q.x,y,q.y),Vector3(q.x,y+high,q.y),Vector3(p.x,y+high,p.y),Vector3(out.x,0,out.y),tint)
	quad(Vector3(a.x,y+high,a.y),Vector3(b.x,y+high,b.y),Vector3(c.x,y+high,c.y),Vector3(d.x,y+high,d.y),Vector3.UP,tint)
func rooftop(poly,centre,axis,across,half,roof,h,area,mid):
	# Lift housings, air conditioning, water tanks and warning lights on flat roofs.
	if not Rect2(0,0,side,side).has_point(mid) or area<130: return
	var count=1 if area<420 else (2 if area<1500 else 5)
	for i in count:
		var p=centre+axis*random.randf_range(-.6,.6)*half.x+across*random.randf_range(-.55,.55)*half.y
		var big=i==0 and h>14 and area>220
		var size=Vector2(random.randf_range(2.,3.4),random.randf_range(1.6,2.6)) if big else Vector2(random.randf_range(.8,1.7),random.randf_range(.7,1.2))
		var ok=true
		for q in [axis*size.x+across*size.y,axis*size.x-across*size.y,-axis*size.x+across*size.y,-axis*size.x-across*size.y]:
			if not Geometry2D.is_point_in_polygon(p+q,poly): ok=false
		if ok: block(p,axis,across,size,roof,random.randf_range(2.6,3.8) if big else random.randf_range(.9,1.6),Color(random.randf_range(.0,.25),random.randf_range(.55,1.),.8))
	if h>75:
		# Mast with a red light, so towers read at night.
		var tall=clampf(h*.12,6.,26.)
		block(centre if Geometry2D.is_point_in_polygon(centre,poly) else mid,axis,across,Vector2(.22,.22),roof,tall,Color(.1,.5,.8))
		beacons.append(Vector3(centre.x,roof+tall+.3,centre.y))
const THIN={"pole":.2,"lamp":.16,"signal":.2,"stop":.08,"speed":.08,"blade":.08,"hydrant":.2,"bin":.3,"flag":.12,"flood":.25,"catenary":.2,"statue":1.1,"fountain":2.6,"hoop":.15,"busstop":.08,"subway":.0}
func add_post(p,r,top):
	var k=Vector2i((p/8.).floor())
	if not posts.has(k): posts[k]=[]
	posts[k].append(Vector4(p.x,p.y,r,top))
func index_posts():
	for i in tree_p.size(): add_post(Vector2(tree_p[i].x,tree_p[i].z),.16+tree_h[i]*.011,tree_p[i].y+tree_h[i]*.6)
	for cell in stuff:
		for row in stuff[cell]:
			if THIN.has(row[0]) and THIN[row[0]]>0: add_post(row[1],THIN[row[0]],height(row[1])+(7. if row[0] in ["pole","lamp","signal","flag","flood","catenary"] else 1.7))
func index_shapes(where):
	# Collision lookup, in the same 56 m cells the game uses.
	at=where
	cells={}
	var offset=Vector2(at.x,at.z)
	var move=Transform2D(0,offset)
	for w in objects:
		var rect=Rect2(w[0].position+offset,w[0].size)
		var copy=[rect,w[1],w[2],move*w[3],base,[w[4][0]+offset]+w[4].slice(1) if w[4]!=null else null,w[5] if w.size()>5 else null]
		for ix in range(floori((rect.position.x-6)/56),floori((rect.end.x+6)/56)+1):
			for iz in range(floori((rect.position.y-6)/56),floori((rect.end.y+6)/56)+1):
				var cell=Vector2i(ix,iz)
				if not cells.has(cell): cells[cell]=[]
				cells[cell].append(copy)
func edge(b,i):
	return [i,S*G+i,i*S,i*S+G][b]
func build_ground():
	var step=side/G
	ground_v.resize(S*S)
	ground_n.resize(S*S)
	ground_uv.resize(S*S)
	ground_w.resize(S*S)
	ground_i.resize(G*G*6)
	var w=0
	for j in S:
		for i in S:
			var k=j*S+i
			ground_uv[k]=Vector2(i,j)/G
			ground_w[k]=Vector2(sheet[k] if sheet.size() else 0,maxf(0.,top[k]-grid[k]) if sheet.size() and sheet[k] else 0.)
			ground_v[k]=Vector3(i*step,grid[k]-.045,j*step)
			ground_n[k]=Vector3(grid[k-mini(1,i)]-grid[k+mini(1,G-i)],step*2,grid[k-S*mini(1,j)]-grid[k+S*mini(1,G-j)]).normalized()
			if i and j:
				ground_i[w]=k-S-1
				ground_i[w+1]=k-S
				ground_i[w+2]=k-1
				ground_i[w+3]=k-1
				ground_i[w+4]=k-S
				ground_i[w+5]=k
				w+=6
	for b in 4:
		var lower=ground_v.size()
		for i in S:
			var index=edge(b,i)
			ground_v.append(ground_v[index]-Vector3.UP*55)
			ground_n.append(Vector3.UP)
			ground_uv.append(ground_uv[index])
			ground_w.append(ground_w[index])
			if i>0:
				var prev=index-(1 if b<2 else S)
				var a=lower+i
				ground_i.append_array(PackedInt32Array([prev,index,a,prev,a,a-1,index,prev,a,a,prev,a-1]))
func seal_edges():
	for b in 4:
		for i in S:
			var index=edge(b,i)
			ground_v[index].y=grid[index]-.045
			ground_v[S*S+b*S+i].y=ground_v[index].y-55
func make(id,w,b,img,where=Vector3.ZERO,deep=false):
	took=Time.get_ticks_msec()
	base=id
	side=w
	random.seed=posmod(id.x,16384)*19931+id.y
	number=random.seed
	local_york=(Vector2(4772-id.x,6197-id.y)+Vector2(.837753742,.407426553))*side
	if absf(local_york.x)<4000 and absf(local_york.y)<4000:
		for lot in geo.lots:
			if lot[0]==37:
				for j in range(0,lot[1].size(),2): york_poly.append(local_york+Vector2(lot[1][j],lot[1][j+1]))
	elevation(img,deep)
	mask=Image.create(N,N,false,Image.FORMAT_RG8)
	mask.fill(Color.BLACK)
	solid=Image.create(B,B,false,Image.FORMAT_L8)
	solid.fill(Color.BLACK)
	if york_poly.size():
		polygon(york_poly,Color.WHITE,solid,B)
		# Paved entrance of 100 York: no grass or props on it.
		var door=local_york+Vector2(8.34,4.55)
		var out=Vector2(sin(.915),cos(.915))
		var wide=out.orthogonal()*3.3
		polygon(PackedVector2Array([door-wide,door+wide,door+wide+out*12.8,door-wide+out*12.8]),Color.WHITE,solid,B)
	var houses=[]
	var streets=[]
	var bridges=[]
	var rivers=[]
	var runways=[]
	var signs=[]
	street_signs=signs
	var labels={}
	var known={}
	var tall=0.
	var counted=0
	for row in preload("res://vector_tile.gd").new().decode(b):
		var path=row[1]
		for j in path.size(): path[j]*=side
		var props=row[2]
		var type=props.get("class","")
		match row[0]:
			"building":
				# This outline is drawn as separate, more exact parts; both together would cut through each other.
				if props.get("hide_3d",false): continue
				houses.append([path,props])
				var h=float(props.get("render_height",5))
				if absf(h-5.)>.01 and path.size():
					var cell=Vector2i(path[0]/130.)
					var old=known.get(cell,[0.,0])
					known[cell]=[old[0]+h,old[1]+1]
					tall+=h
					counted+=1
			"water":
				if type=="swimming_pool": sites.append(["pool",path])
				else: rivers.append([path,0])
			"landuse":
				if type in ["pitch","track","playground","cemetery"]:
					sites.append([type,path])
					# Bare ground under a pitch, so no tall grass or trees grow on it.
					if type in ["pitch","track"] and path.size()>2 and area_of(path)<40000: polygon(path,verge)
			"housenumber":
				if props.has("housenumber") and path.size(): numbers.append([path[0],str(props.housenumber).left(7)])
			"waterway": rivers.append([path,8 if type=="river" else 2])
			"park","landcover":
				if type in ["wood","forest","scrub"]: polygon(path,grove)
				elif type in ["park","garden","nature_reserve","grass"] and row[0]=="landcover": polygon(path,lawn)
			"transportation":
				if type in ["rail","transit"] and row[3]==2 and props.get("brunnel","")=="tunnel": continue
				if type in ["rail","transit"] and row[3]==2 and props.get("brunnel","")=="bridge": bridges.append([path,4.6,"rail"])
				if type in ["rail","transit"] and row[3]==2: rails.append([path,str(props.get("service","")),str(props.get("subclass","rail"))])
				if type=="pier":
					if row[3]==3: sites.append(["pier",path])
					continue
				if type in ["ferry","aerialway","transit"]: continue
				var width={"motorway":14.5,"trunk":14,"primary":13.6,"secondary":12.4,"tertiary":10,"minor":8.6,"service":4.4,"rail":3.7,"track":3.2}.get(type,2.)
				var flow=int(props.get("oneway",0))
				if flow!=0 and width>=8: width*=.72
				if props.get("ramp",0): width=6.2
				if row[3]==3: polygon(path,verge)
				else:
					var over=props.get("brunnel","")=="bridge" and type!="rail" and path.size()>1
					if over: bridges.append([path,width,type])
					streets.append([path,width,flow,type,over])
			"aeroway":
				if type in ["taxiway","runway","apron","helipad"]:
					if row[3]==3: polygon(path,tarmac)
					else: runways.append([path,42 if type=="runway" else 17])
			"transportation_name","place","poi":
				var label=props["name"].left(42)
				if row[0]=="transportation_name":
					if path.size()>1: signs.append([path,label])
				var p=path[int(path.size()/2)]
				if row[0]=="poi" and Rect2(0,0,side,side).has_point(p):
					pois.append([p,type,str(props.get("subclass",""))])
					if shops.size()<1600: shops.append([p,label,type,str(props.get("subclass",""))])
				if labels.has(label) or names.size()>520: continue
				if not Rect2(0,0,side,side).has_point(p): continue
				labels[label]=true
				if row[0]!="poi" or type in ["shop","school","cafe","hospital","museum","stadium","airport","railway"]:
					names.append([p,label,row[0]])
	urban=counted>60 and tall/counted>13.
	for river in rivers:
		if river[1]==0: polygon(river[0],water)
		else:
			for j in range(1,river[0].size()): line(river[0][j-1],river[0][j],river[1],stream if river[1]<5 else water)
	lanes=streets
	for pass1 in 2:
		for s in streets+runways:
			if s.size()>4 and s[4]: continue
			var w1=s[1]
			for i in range(1,s[0].size()):
				var a=s[0][i-1]
				var z=s[0][i]
				if pass1==0:
					if w1>=6 and w1<=15 and a.distance_to(z)>28: routes.append([a,z,w1])
					line(a,z,w1+(4.2 if w1>=6 else (1.2 if w1>=4 else .3)),verge)
				# Footpaths stop at the kerb instead of cutting across the road.
				elif w1>=4: line(a,z,w1,tarmac if w1>15 else paved)
	if bridges.size():
		var under=[]
		for s in streets:
			if s[4] or s[1]<4: continue
			for i in range(1,s[0].size()): under.append([s[0][i-1],s[0][i],s[0][i-1].distance_to(s[0][i])+4.])
		for row in rails:
			for i in range(1,row[0].size()): under.append([row[0][i-1],row[0][i],row[0][i-1].distance_to(row[0][i])+4.])
		preload("res://spans.gd").new().plan(self,bridges,under)
	carve()
	for row in rails:
		if row[1]!="": continue
		for i in range(1,row[0].size()):
			var size=row[0][i].distance_to(row[0][i-1])
			for k in ceili(size/5.):
				var q=row[0][i-1].lerp(row[0][i],k*5./maxf(size,.01))
				var cell=Vector2i((q/60.).floor())
				if not rail_cells.has(cell): rail_cells[cell]=[]
				rail_cells[cell].append(q)
	for lot in houses: house(lot[0],lot[1],known)
	preload("res://streets.gd").new().plan(self,streets,runways,signs)
	raise_walls()
	mask.generate_mipmaps()
	index_posts()
	build_ground()
	index_shapes(where)
	pool=water_mesh()
	ready_meshes()
	took=Time.get_ticks_msec()-took
	return self
