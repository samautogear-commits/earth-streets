. "$PSScriptRoot\patchlib.ps1"
Read-Source 'vector_tile.gd'
Set-Part '"transportation_name","poi","place"]: continue' '"transportation_name","poi","place","landuse","housenumber"]: continue'
Save-Source 'vector_tile.gd'

Read-Source 'chunk.gd'
Set-Part "var urban=false`n" @'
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
# Thin solid things (trunks, posts), in 8 m squares: x, z, radius, top.
var posts={}

'@
Set-Part @'
			"water": rivers.append([path,0])
'@ @'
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
'@
Set-Part 'if type in ["ferry","aerialway","transit"]: continue' @'
if type in ["rail","transit"] and row[3]==2: rails.append([path,str(props.get("service","")),str(props.get("subclass","rail"))])
				if type=="pier":
					if row[3]==3: sites.append(["pier",path])
					continue
				if type in ["ferry","aerialway","transit"]: continue
'@
Set-Part 'if row[0]=="poi" and Rect2(0,0,side,side).has_point(p) and shops.size()<400: shops.append([p,label,type])' @'
if row[0]=="poi" and Rect2(0,0,side,side).has_point(p):
					pois.append([p,type,str(props.get("subclass",""))])
					if shops.size()<1600: shops.append([p,label,type,str(props.get("subclass",""))])
'@
Set-Part @'
	var plain=tint
	for i in poly.size():
'@ @'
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
	for i in poly.size():
'@
Set-Part 'var idx=Geometry2D.triangulate_polygon(poly)' @'
var crowned=home and not ridged and crown(poly,roof,half,roof_color)
	if not (home or shed) and lower<.1: rooftop(poly,centre,axis,across,half,roof,h,area,mid)
	var idx=Geometry2D.triangulate_polygon(poly)
	if crowned: idx=PackedInt32Array()
'@
Set-Part "func index_shapes(where):" @'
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
'@
Set-Part "	build_ground()`n	index_shapes(where)" "	index_posts()`n	build_ground()`n	index_shapes(where)"
Save-Source 'chunk.gd'

Read-Source 'streets.gd'
Set-Part "	furniture()`n	trees()" "	furniture()`n	preload(`"res://sites.gd`").new().plan(c,self)`n	trees()"
Set-Part 'if major and k%7==3:' 'if major and k%7==3 and c.pois.filter(func(q): return q[1]=="bus").size()<6:'
Save-Source 'streets.gd'
