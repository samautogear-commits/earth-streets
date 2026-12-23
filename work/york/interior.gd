extends RefCounted
# Builds the inside of one building: floors, walls with real window openings, stairs, rooms and
# furniture. Runs on a background thread. Everything is in the coordinates of its map tile.
const Kit=preload("res://kit.gd")
const Stuff=preload("res://furniture.gd")
const Pieces=preload("res://piece_plan.gd")
# Furniture with its own shape and pictures: {model: [[where, which block it belongs to]]}
var models={}
const SKIN=.20
const WALLS=[Color(.74,.70,.62),Color(.70,.72,.72),Color(.76,.74,.70),Color(.62,.68,.63),Color(.72,.66,.58),Color(.60,.66,.72)]
const WOODS=[Color(.36,.22,.12),Color(.46,.30,.17),Color(.27,.16,.09),Color(.52,.37,.22)]
const DINING=["restaurant","fast_food","cafe","bar","beer","ice_cream","bakery","food_court","biergarten","pub"]
const CARE=["doctors","hospital","dentist","clinic","veterinary","pharmacy","nursing_home"]
const LEARN=["school","college","kindergarten","university"]
var c
var info
var base
var kit=Kit.new()
var r=RandomNumberGenerator.new()
var air={}
var items=[]
var walls=[]
var lamps=[]
var spots=[]
var stairs=null
var levels=[]
var inner=PackedVector2Array()
var use=""
var name1=""
var level=0
var U
var V
var keep=[]
var glass=[]
var paint
var wood
static func height_of(i): return i.storey if i.has("storey") else 2.85 if i.h<=10.5 and i.cellw==2.9 else i.h/float(maxi(1,i.rows))
static func count_of(i): return i.floors if i.cellw==2.9 else i.rows
static func floor_y(i,f):
	# The height of a floor. The ground floor of a shop lies level with the pavement.
	var y=i.roof-i.get("drop",0.)-count_of(i)*height_of(i)
	if f==0 and i.has("entry"): return i.entry[2]
	return y+f*height_of(i)
const SORTS={"fast_food":"Restaurant","restaurant":"Restaurant","cafe":"Café","bar":"Bar","beer":"Pub","bank":"Bank","grocery":"Groceries","clothing_store":"Clothing","lodging":"Hotel","place_of_worship":"","doctors":"Doctors","dentist":"Dentist","pharmacy":"Pharmacy","fuel":"Fuel","hairdresser":"Hair","library":"Library","post":"Post Office","school":"School","hospital":"Hospital","alcohol_shop":"Wine & Spirits","bakery":"Bakery","ice_cream":"Ice Cream","veterinary":"Vet","car":"Cars","laundry":"Laundry","police":"Police","fire_station":"Fire Station","town_hall":"Town Hall","museum":"Museum","cinema":"Cinema","theatre":"Theatre"}
static func sort_name(row):
	# What kind of place it is, unless its name already says so.
	var t=SORTS.get(row[2],SORTS.get(row[3],str(row[3]).replace("_"," ").capitalize() if row[3]!="" else ""))
	return "" if t=="" or t.to_lower() in row[1].to_lower() else t
static func use_of(chunk,i):
	if i.has("use"): return i.use
	var small=i.cellw==2.9
	var best=INF
	var got=null
	for row in chunk.shops:
		if absf(row[0].x-i.mid.x)>i.half.x+i.half.y+14. or absf(row[0].y-i.mid.y)>i.half.x+i.half.y+14.: continue
		var d=0. if Geometry2D.is_point_in_polygon(row[0],i.poly) else INF
		if d>0.:
			for k in i.poly.size(): d=minf(d,row[0].distance_to(Geometry2D.get_closest_point_to_segment(row[0],i.poly[k-1],i.poly[k])))
		if small and d>0.: continue
		if d<best and d<9. and row[2] not in ["bus","railway","park","pitch","playground","swimming","parking","toilets","information"]:
			best=d
			got=row
	var kind="office" if i.get("shop",false)==false else "shop"
	if small and got==null:
		i.use=["home","",""]
		return i.use
	if got!=null:
		if got[3] in DINING or got[2] in DINING: kind="dining"
		elif got[3] in CARE or got[2] in CARE: kind="clinic"
		elif got[3] in LEARN or got[2] in LEARN: kind="school"
		elif got[3]=="bank" or got[2]=="bank": kind="bank"
		elif got[2] in ["library","museum","art_gallery"]: kind="library"
		elif got[2] in ["lodging"]: kind="hotel"
		elif got[2] in ["place_of_worship"]: kind="church"
		elif got[2] in ["office","town_hall","police","post","fire_station"]: kind="office"
		elif got[2] not in ["stadium","airport","cemetery"]: kind="shop"
	elif i.h>11.: kind="flats" if i.brick or i.seed%2 else "office"
	i.use=[kind,got[1] if got!=null else "",sort_name(got) if got!=null else ""]
	return i.use
var took=0
var focus=Vector2.ZERO
const REACH=21.
func make(chunk,i,where,dug,near_level,around):
	focus=around
	took=Time.get_ticks_msec()
	lay_out(chunk,i,where,dug,near_level)
	took=Time.get_ticks_msec()-took
	return self
func lay_out(chunk,i,where,dug,near_level):
	c=chunk
	info=i
	base=where
	air=dug
	level=near_level
	U=i.axis
	V=i.across
	r.seed=i.seed
	var g=use_of(c,i)
	use=g[0]
	name1=g[1]
	paint=WALLS[r.randi()%WALLS.size()]
	wood=WOODS[r.randi()%WOODS.size()]
	var best=0.
	for p in Geometry2D.offset_polygon(i.poly,-SKIN):
		if c.area_of(p)>best:
			best=c.area_of(p)
			inner=p
	if inner.size()<3: return self
	var n=count_of(i)
	if n>1: plan_stairs(n)
	for f in n:
		levels.append(floor_y(i,f))
		if n<=4 or absi(f-level)<=1: storey(f,n)
	return self
# --- small helpers in the plan of the building
func at(u,v): return info.centre+U*u+V*v
func uv(p): return Vector2((p-info.centre).dot(U),(p-info.centre).dot(V))
func v3(p,y): return Vector3(p.x,y,p.y)
func inside(p): return Geometry2D.is_point_in_polygon(p,inner)
func cell(p):
	# Things indoors are remembered far below the ground, so they never clash with real blocks.
	return Vector3i(roundi(p.x+base.x),floori(p.y+base.y+.55)-4000,roundi(p.z+base.z))
func face(a,b,d,e,normal,col,rough=.85,kind=19.): kit.quad(a,b,d,e,normal,col,rough,0.,kind)
func top_of(f): return floor_y(info,f+1)-.14 if f<count_of(info)-1 else info.roof-.10
# --- stairs
func plan_stairs(n):
	var rise=height_of(info)
	var long=maxf(3.1,rise*1.32)
	var e=info.get("entry",null)
	var best=null
	var score=-INF
	for turn in 2:
		var a=U if turn==0 else V
		var b=V if turn==0 else U
		var ha=info.half.x if turn==0 else info.half.y
		var hb=info.half.y if turn==0 else info.half.x
		if ha*2.<long+2.2: continue
		var s=-ha+.3
		while s+long+1.9<ha*2.-ha:
			for t in [-hb+.75,hb-.75,-hb*.5,hb*.5,0.]:
				var o=info.centre+a*(s+.95)+b*t
				var ok1=true
				for k in 7:
					for w in [-.52,.52]:
						if not inside(o+a*lerpf(-.95,long+.95,k/6.)+b*w): ok1=false
				if not ok1: continue
				var far=6.
				if e!=null:
					var door=e[0]-e[1]*1.1
					var q=door-o
					var gap=Vector2(maxf(0.,maxf(-.95-q.dot(a),q.dot(a)-long-.95)),maxf(0.,absf(q.dot(b))-.5)).length()
					if gap<1.1: continue
					far=minf(gap,7.)
				# Best against a wall, and not right behind the door.
				var hug=1. if not inside(o+a*long*.5+b*1.) or not inside(o+a*long*.5-b*1.) else 0.
				var v=hug*5.+far*.3-turn*.4
				if v>score:
					score=v
					best=[o,a,b,long]
			s+=.8
	if best==null: return
	stairs={"o":best[0],"a":best[1],"b":best[2],"long":best[3],"wide":1.0,"rise":rise}
	if e!=null and e[0].distance_to(best[0])>e[0].distance_to(best[0]+best[1]*best[3])+1.:
		# Begin at the end nearer the front door.
		stairs.o=best[0]+best[1]*best[3]
		stairs.a=-best[1]
func in_stairs(p,grow=0.):
	if stairs==null: return false
	var q=p-stairs.o
	return absf(q.dot(stairs.b))<.5+grow and q.dot(stairs.a)>-grow and q.dot(stairs.a)<stairs.long+grow
func flight(f):
	var s=stairs
	var y0=floor_y(info,f)
	var y1=floor_y(info,f+1)
	var n=ceili((y1-y0)/.19)
	var tall=(y1-y0)/n
	var deep=s.long/n
	var turn=Basis(v3(s.b,0),Vector3.UP,v3(s.a,0))
	for k in n:
		var o=v3(s.o+s.a*(k+.5)*deep,y0+(k+1)*tall)
		kit.box(Transform3D(turn,o-Vector3.UP*.022),Vector3(1.,.045,deep+.035),wood,.45,0.,10.)
		kit.box(Transform3D(turn,o+v3(-s.a*(deep*.5-.01),-tall*.5-.02)),Vector3(.98,tall,.02),Color(.78,.76,.71),.6)
	# Side boards and a handrail
	var a=v3(s.o,y0)
	var b=v3(s.o+s.a*s.long,y1)
	var way=(b-a)
	var tilt=Basis(v3(s.b,0),way.cross(v3(s.b,0)).normalized()*-1.,way.normalized())
	if tilt.y.y<0: tilt=Basis(-tilt.x,-tilt.y,tilt.z)
	for f1 in [-1.,1.]:
		kit.box(Transform3D(tilt,(a+b)*.5+v3(s.b*f1*.49,.02)),Vector3(.045,.30,way.length()),Color(.76,.74,.69),.5)
		if inside(s.o+s.a*s.long*.5+s.b*f1*.9):
			kit.box(Transform3D(tilt,(a+b)*.5+v3(s.b*f1*.47,.95)),Vector3(.055,.05,way.length()),wood*.8,.35,0.,10.)
			for k in n:
				var o=v3(s.o+s.a*(k+.5)*deep+s.b*f1*.47,y0+(k+1)*tall)
				kit.box(Transform3D(turn,o+Vector3.UP*.45),Vector3(.025,.88,.025),Color(.80,.79,.75),.5)
# --- one floor
func storey(f,n):
	r.seed=info.seed+f*977
	var first=kit.v.size()
	var y=floor_y(info,f)
	var top=top_of(f)
	var shop1=f==0 and use!="home" and info.get("shop",false)
	var hard=use!="home"
	var cover=Color(wood).lightened(.08) if use in ["home","flats","dining","library","hotel"] else ([Color(.56,.55,.52),Color(.44,.46,.48),Color(.60,.57,.50)][info.seed%3])
	var kind=10. if use in ["home","flats","dining","library","hotel"] else (12. if f==0 or use in ["clinic","shop"] else 14.)
	slab(f,y,top,n,cover,kind)
	shell(f,y,top,shop1)
	if stairs!=null:
		if f<n-1: flight(f)
		if f>0: rails(y)
	rooms(f,y,top,n)
	# Every point knows how high above its own floor it is, for soft shading.
	for i in range(first,kit.v.size()): kit.k[i].y=y
func parts(f,n,below):
	# The floor plan in triangles, with the stairwell left out.
	var hole=stairs!=null and (f>0 if below else f<n-1)
	if not hole: return [inner]
	var s=stairs
	var far=200.
	var out=[]
	# A few millimetres of overlap, so that no light shows between the pieces.
	for q in [[-far,.006,-far,far],[s.long-.006,far,-far,far],[0.,s.long,-far,-.5],[0.,s.long,.5,far]]:
		var box=PackedVector2Array([s.o+s.a*q[0]+s.b*q[2],s.o+s.a*q[1]+s.b*q[2],s.o+s.a*q[1]+s.b*q[3],s.o+s.a*q[0]+s.b*q[3]])
		out.append_array(Geometry2D.intersect_polygons(inner,box))
	return out
func slab(f,y,top,n,cover,kind):
	for p in parts(f,n,true):
		var idx=Geometry2D.triangulate_polygon(p)
		for i in range(0,idx.size()-2,3): tri(p,idx,i,y,Vector3.UP,cover,.42 if kind==10. else .6,kind)
	for p in parts(f,n,false):
		var idx=Geometry2D.triangulate_polygon(p)
		for i in range(0,idx.size()-2,3): tri(p,idx,i,top,Vector3.DOWN,Color(.80,.79,.76),.9,13.)
	if stairs!=null and f>0:
		# The cut edge of the floor round the stairwell.
		var s=stairs
		var q=[s.o-s.b*.5,s.o+s.a*s.long-s.b*.5,s.o+s.a*s.long+s.b*.5,s.o+s.b*.5]
		for i in 4:
			var a=q[i-1]
			var b=q[i]
			face(v3(a,y-.16),v3(b,y-.16),v3(b,y),v3(a,y),v3((s.o+s.a*s.long*.5-(a+b)*.5).normalized(),0),Color(.74,.73,.70))
func tri(p,idx,i,y,normal,col,rough,kind):
	kit.add(PackedVector3Array([v3(p[idx[i]],y),v3(p[idx[i+1]],y),v3(p[idx[i+2]],y)]),PackedVector3Array([normal,normal,normal]),col,rough,0.,kind)
func rails(y):
	var s=stairs
	for f in [-1.,1.]:
		if inside(s.o+s.a*s.long*.5+s.b*f*.85): rail(s.o+s.b*f*.53,s.o+s.a*s.long+s.b*f*.53,y)
	if inside(s.o-s.a*.4): rail(s.o-s.b*.53-s.a*.03,s.o+s.b*.53-s.a*.03,y)
func rail(a,b,y):
	var d=a.direction_to(b)
	var size=a.distance_to(b)
	var turn=Basis(v3(d,0),Vector3.UP,v3(Vector2(-d.y,d.x),0))
	kit.box(Transform3D(turn,v3((a+b)*.5,y+.97)),Vector3(size,.055,.07),wood*.8,.35,0.,10.)
	kit.box(Transform3D(turn,v3((a+b)*.5,y+.05)),Vector3(size,.05,.05),wood*.8,.4,0.,10.)
	for k in int(size/.13)+1: kit.box(Transform3D(turn,v3(a+d*minf(size,k*.13),y+.5)),Vector3(.025,.92,.025),Color(.80,.79,.75),.5)
	walls.append([a,b,y,y+1.02,null,0,0])
# --- outer walls, seen from inside
func shell(f,y,top,shop1):
	var poly=info.poly
	var hgt=height_of(info)
	var e=info.get("entry",null)
	for i in poly.size():
		var a=poly[i-1]
		var b=poly[i]
		var width=a.distance_to(b)
		if width<.05: continue
		var out=Vector2(b.y-a.y,a.x-b.x).normalized()
		if info.reverse: out=-out
		var d=a.direction_to(b)
		var york=info.has("storey")
		var n=maxi(1,roundi(width/info.cellw) if not york else int(width/info.cellw))
		var step=width/n
		var shared=c.built((a+b)*.5+out*.9) and not york or york and width<info.cellw
		var home1=info.cellw==2.9
		var hw=step*(.21 if home1 else (.28 if info.brick else .34))
		var hh=hgt*(.25 if home1 else (.29 if info.brick else .30))
		if york:
			hw=.84
			hh=.80
		var yc=info.roof-info.get("drop",0.)-(count_of(info)-f-.5)*hgt
		var holes=[]
		if e!=null and f==0 and absf((e[0]-a).dot(out))<.7 and (e[0]-a).dot(d)>.2 and (e[0]-a).dot(d)<width-.2 and e[1].dot(out)>.8:
			holes.append([(e[0]-a).dot(d)-.55,(e[0]-a).dot(d)+.55,y,y+2.16,true])
		var garage=home1 and f==0 and info.get("garage",false) and i==info.front and n>1
		if york and holes.size():
			var m=(holes[0][0]+holes[0][1])*.5
			holes=[[info.glass[0],m-.60,y+.06,y+2.16,false],holes[0],[m+.60,info.glass[1],y+.06,y+2.16,false]]
		if width>1.6 and not shared:
			if shop1 and e!=null and i==e[4]:
				# The whole shop window is open to the street.
				holes=c.openings(info,i)
			else:
				for k in n:
					if garage and k==n-1: continue
					var m=(k+.5)*step
					if holes.any(func(q): return m+hw>q[0]-.1 and m-hw<q[1]+.1): continue
					if yc-hh<y+.12 or yc+hh>top-.02: continue
					holes.append([m-hw,m+hw,yc-hh,yc+hh,false])
		holes.sort_custom(func(p,q): return p[0]<q[0])
		panel(a,d,out,width,y,top,holes,shared)
func panel(a,d,out,width,y,top,holes,shared):
	# One wall: plaster between the openings, deep reveals, sills, frames and curtains.
	var inward=v3(-out,0)
	var p=func(s,h,z=SKIN): return v3(a+d*s-out*z,h)
	var x=-SKIN
	var last=width+SKIN
	for h in holes+[[last,last,top,top,false]]:
		if h[0]>x: face(p.call(x,y),p.call(h[0],y),p.call(h[0],top),p.call(x,top),inward,paint)
		if h[1]<=h[0]: break
		if h[2]>y+.01: face(p.call(h[0],y),p.call(h[1],y),p.call(h[1],h[2]),p.call(h[0],h[2]),inward,paint)
		if h[3]<top-.01: face(p.call(h[0],h[3]),p.call(h[1],h[3]),p.call(h[1],top),p.call(h[0],top),inward,paint)
		var trim=Color(.80,.79,.75)
		# Reveals
		face(p.call(h[0],h[2]),p.call(h[0],h[2],0.),p.call(h[0],h[3],0.),p.call(h[0],h[3]),v3(d,0),trim,.6)
		face(p.call(h[1],h[2]),p.call(h[1],h[2],0.),p.call(h[1],h[3],0.),p.call(h[1],h[3]),v3(-d,0),trim,.6)
		face(p.call(h[0],h[3]),p.call(h[1],h[3]),p.call(h[1],h[3],0.),p.call(h[0],h[3],0.),Vector3.DOWN,trim,.6)
		if not h[4]: face(p.call(h[0],h[2]),p.call(h[1],h[2]),p.call(h[1],h[2],0.),p.call(h[0],h[2],0.),Vector3.UP,trim,.5)
		var turn=Basis(v3(d,0),Vector3.UP,v3(out,0))
		var m=(h[0]+h[1])*.5
		var w=h[1]-h[0]
		var tall=h[3]-h[2]
		# Casing on the room side
		for f in [-1.,1.]: kit.box(Transform3D(turn,p.call(m+f*(w*.5+.045),(h[2]+h[3])*.5,SKIN+.012)),Vector3(.09,tall+.18,.03),trim,.5)
		kit.box(Transform3D(turn,p.call(m,h[3]+.05,SKIN+.014)),Vector3(w+.2,.10,.035),trim,.5)
		if not h[4]:
			glass.append([p.call(h[0],h[2],.06),p.call(h[1],h[2],.06),p.call(h[1],h[3],.06),p.call(h[0],h[3],.06),v3(out,0)])
			kit.box(Transform3D(turn,p.call(m,h[2]-.02,SKIN+.05)),Vector3(w+.22,.04,.14),trim,.4)
			# Sash frame and bars
			if w<3.2:
				for f in [-1.,1.]: kit.box(Transform3D(turn,p.call(m+f*(w*.5-.025),(h[2]+h[3])*.5,.09)),Vector3(.05,tall,.05),trim,.4)
				for v in [h[2]+.025,(h[2]+h[3])*.5,h[3]-.025]: kit.box(Transform3D(turn,p.call(m,v,.09)),Vector3(w,.045,.05),trim,.4)
				if use in ["home","flats","hotel"] and w>.8 and w<2.6:
					var cloth=[Color(.66,.62,.54),Color(.30,.38,.46),Color(.52,.30,.26),Color(.38,.44,.36)][info.seed%4]
					kit.tube(p.call(m-w*.5-.25,h[3]+.16,SKIN+.09),p.call(m+w*.5+.25,h[3]+.16,SKIN+.09),.014,.014,Color(.25,.22,.2),.35,.8)
					for f in [-1.,1.]:
						for k in 4: kit.box(Transform3D(turn,p.call(m+f*(w*.5+.16-k*.065),(h[2]+h[3])*.5-.03,SKIN+.075+(k%2)*.03)),Vector3(.07,tall+.36,.02),cloth*(.9+.1*(k%2)),.95,0.,11.)
		x=h[1]
	# Skirting board and the join with the ceiling
	x=0.
	for h in holes.filter(func(q): return q[2]<y+.1)+[[width,width]]:
		if h[0]-x>.1: kit.box(Transform3D(Basis(v3(d,0),Vector3.UP,v3(out,0)),p.call((x+h[0])*.5,y+.055,SKIN+.008)),Vector3(h[0]-x,.11,.02),Color(.80,.79,.75),.5)
		x=h[1]
# --- rooms
func rooms(f,y,top,n):
	var w=info.half.x*2.-.4
	var d=info.half.y*2.-.4
	var e=info.get("entry",null)
	keep=[]
	if e!=null and f==0:
		for k in 5: keep.append(e[0]-e[1]*(.4+k*.55))
	if stairs!=null:
		for k in 3:
			if f<n-1: keep.append(stairs.o-stairs.a*(.2+k*.4))
			if f>0: keep.append(stairs.o+stairs.a*(stairs.long+.2+k*.4))
	var nx=1
	var nz=1
	var open1=f==0 and (use in ["shop","dining","bank","library","church"] or use in ["clinic","hotel","office","flats"] and w*d<170.)
	if use in ["home","flats","hotel"] and not open1:
		nx=clampi(roundi(w/4.6),1,6 if use=="home" else 30)
		nz=clampi(roundi(d/4.4),1,3 if use=="home" else 20)
	elif use=="school":
		nx=clampi(roundi(w/8.),1,16)
		nz=clampi(roundi(d/7.),1,12)
	elif not open1:
		nx=clampi(roundi(w/8.5),1,16)
		nz=clampi(roundi(d/7.5),1,12)
	elif d>9. or w>14.:
		# One big hall and a back room.
		if w>d*1.4: nx=2
		else: nz=2
	var us=[]
	var vs=[]
	for k in nx+1: us.append(lerpf(-w*.5,w*.5,k/float(nx)))
	for k in nz+1: vs.append(lerpf(-d*.5,d*.5,k/float(nz)))
	# The back room is the end away from the door.
	if open1 and e!=null and (nx==2 or nz==2):
		var q=uv(e[0])
		if nx==2: us[1]=(-w*.5+w*.26) if q.x>0 else (w*.5-w*.26)
		else: vs[1]=(-d*.5+d*.27) if q.y>0 else (d*.5-d*.27)
	var list=[]
	for i in nx:
		for j in nz: list.append({"u0":us[i],"u1":us[i+1],"v0":vs[j],"v1":vs[j+1],"i":i,"j":j,"kind":""})
	# Openings between rooms, and the walls either side of them.
	for q in list:
		if q.i<nx-1: divide(at(q.u1,q.v0),at(q.u1,q.v1),y,top,1.05 if f>0 or use!="home" or q.i%2 else 2.3)
		if q.j<nz-1: divide(at(q.u0,q.v1),at(q.u1,q.v1),y,top,1.05 if f>0 or use!="home" or q.i%2 else 2.3)
	assign(list,f,e)
	for k in list.size():
		# In a very big building only the rooms around the player are fitted out.
		if list[k].m.distance_to(focus)>REACH+maxf(list[k].u1-list[k].u0,list[k].v1-list[k].v0)*.5: continue
		r.seed=info.seed+f*977+k*7919
		furnish(list[k],f,y,top)
func divide(a,b,y,top,gap):
	# Nothing may stand across the way in.
	var hall=info.has("entry") and absf(y-info.entry[2])<.1
	var way=info.entry[0]-info.entry[1]*.95 if hall else Vector2.ZERO
	# A partition with a doorway in the middle, clipped to the shape of the building.
	for line in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a,b]),inner):
		var p=line[0]
		var q=line[-1]
		var size=p.distance_to(q)
		if size<.4: continue
		var d=p.direction_to(q)
		gap=minf(gap,size*.6)
		var m=size*.5
		# Slide the opening away from the stairs.
		# Never two doorways in line, or you could see through the whole building.
		var lean=clampf(size*.5-gap*.5-.25,0.,1.5)*(1. if (roundi(m+p.x*3.1+p.y*5.3)%2) else -1.)
		for t in [lean,-lean,0.,1.,-1.,1.8,-1.8,2.6,-2.6]:
			if m+t-gap*.5<.1 or m+t+gap*.5>size-.1: continue
			var ok1=true
			for k in 5: if in_stairs(p+d*(m+t+(k/4.-.5)*(gap+.3)),.35): ok1=false
			if ok1:
				m+=t
				break
		for k in 3: keep.append(p+d*(m+(k-1)*gap*.3))
		for part in [[0.,m-gap*.5],[m+gap*.5,size]]:
			var count=maxi(1,ceili((part[1]-part[0])/1.15))
			var step=(part[1]-part[0])/count
			if step<.04: continue
			for k in count:
				var u=p+d*(part[0]+k*step)
				var v=p+d*(part[0]+(k+1)*step)
				var mid=(u+v)*.5
				if hall and Geometry2D.get_closest_point_to_segment(way,u,v).distance_to(way)<.95: continue
				if in_stairs(mid,.1) or in_stairs(u,-.02) or in_stairs(v,-.02): continue
				var foot=cell(v3(mid,y))
				if air.has(foot): continue
				var from=kit.v.size()
				slab_wall(u,v,y,top)
				walls.append([u,v,y,top,foot,from,kit.v.size()])
		# Over the doorway, and its casing
		var turn=Basis(v3(d,0),Vector3.UP,v3(Vector2(-d.y,d.x),0))
		var o=p+d*m
		if in_stairs(o,.1): continue
		if top>y+2.2: kit.box(Transform3D(turn,v3(o,(y+2.12+top)*.5)),Vector3(gap,top-y-2.12,.10),paint,.85,0.,13.)
		for f in [-1.,1.]: kit.box(Transform3D(turn,v3(o+d*f*(gap*.5+.02),y+1.06)),Vector3(.09,2.12,.15),Color(.80,.79,.75),.5)
		kit.box(Transform3D(turn,v3(o,y+2.13)),Vector3(gap+.14,.09,.15),Color(.80,.79,.75),.5)
func slab_wall(u,v,y,top):
	var d=u.direction_to(v)
	var turn=Basis(v3(d,0),Vector3.UP,v3(Vector2(-d.y,d.x),0))
	var size=u.distance_to(v)
	kit.box(Transform3D(turn,v3((u+v)*.5,(y+top)*.5)),Vector3(size+.002,top-y,.10),paint,.85,0.,13.)
	kit.box(Transform3D(turn,v3((u+v)*.5,y+.055)),Vector3(size,.11,.13),Color(.80,.79,.75),.5)
func assign(list,f,e):
	# What each room is for.
	var front=INF
	var entry=list[0]
	for q in list:
		q.m=at((q.u0+q.u1)*.5,(q.v0+q.v1)*.5)
		q.far=q.m.distance_to(e[0]) if e!=null else 0.
		if q.far<front:
			front=q.far
			entry=q
	list.sort_custom(func(a,b): return a.far<b.far)
	var plan=[]
	match use:
		"home": plan=["living","kitchen","dining","bath","study","living","bed"] if f==0 else ["bed","bath","bed","bed","study","bath","bed"]
		"flats": plan=["lobby","store"] if f==0 and list.size()<3 else (["lobby"] if f==0 else []) + ["living","kitchen","bed","bath","living","kitchen","bed","bath"]
		"hotel": plan=["reception","store"] if f==0 else ["hotelroom"]
		"shop": plan=["shop","store"] if f==0 else ["office","meeting"]
		"dining": plan=["restaurant","kitchen"] if f==0 else ["restaurant","store"]
		"bank": plan=["bank","office"] if f==0 else ["office","meeting"]
		"clinic": plan=["waiting","ward"] if f==0 else ["ward","office"]
		"library": plan=["library","study"]
		"church": plan=["church","store"]
		"school": plan=["classroom","classroom","classroom","bathrooms"] if f>0 else ["reception","classroom","classroom","canteen","classroom"]
		_: plan=["lobby","office","meeting","office"] if f==0 else ["office","meeting","office"]
	for k in list.size(): list[k].kind=plan[k%plan.size()] if not (f==0 and k>=plan.size() and plan.size()>2) else plan[1+(k-1)%(plan.size()-1)]
	if use=="home" and list.size()==1: list[0].kind="studio" if count_of(info)==1 else ("living" if f==0 else "bed")
func furnish(q,f,y,top):
	var a=at((q.u0+q.u1)*.5,(q.v0+q.v1)*.5)
	var size=Vector2(q.u1-q.u0,q.v1-q.v0)
	if minf(size.x,size.y)<1.3: return
	var stuff=Stuff.new()
	stuff.k=kit
	stuff.r=r
	stuff.wood=wood
	var placed=[]
	# Lamps
	var bulbs=maxi(1,int(size.x/4.2))*maxi(1,int(size.y/4.2))
	var bx=maxi(1,int(size.x/4.2))
	for k in bulbs:
		var p=at(lerpf(q.u0,q.u1,(k%bx+.5)/bx),lerpf(q.v0,q.v1,(int(k/bx)+.5)/maxi(1,bulbs/bx)))
		if not inside(p) or in_stairs(p,.1): continue
		stuff.lamp(v3(p,top),use in ["home","flats","hotel","dining"])
		if lamps.size()<60: lamps.append(v3(p,top-.45))
	for row in Stuff.LISTS.get(q.kind,[]):
		var name=row[0]
		var most=row[1]
		if most<0: most=clampi(int(size.x*size.y/absf(most)),1,16)
		for m in most: place(stuff,q,name,y,top,placed,row[2] if row.size()>2 else "wall")
func place(stuff,q,name,y,top,placed,how):
	# Finds a free spot for one thing: against a wall, or out in the room.
	var s=Stuff.SIZE[name]
	var tries=48
	for t in tries:
		var p
		var out
		if how=="wall":
			var side=r.randi()%4
			var along=r.randf()
			if side<2:
				var u=q.u0+.07 if side==0 else q.u1-.07
				p=at(u,lerpf(q.v0+s.x*.5+.08,q.v1-s.x*.5-.08,along))
				out=U if side==0 else -U
				if q.v1-q.v0<s.x+.2: continue
			else:
				var v=q.v0+.07 if side==2 else q.v1-.07
				p=at(lerpf(q.u0+s.x*.5+.08,q.u1-s.x*.5-.08,along),v)
				out=V if side==2 else -V
				if q.u1-q.u0<s.x+.2: continue
			# Against the real wall where the building is not square.
			var back=0.
			while back<1.6 and not (inside(p+out*(back+.04)-Vector2(-out.y,out.x)*s.x*.5) and inside(p+out*(back+.04)+Vector2(-out.y,out.x)*s.x*.5)): back+=.08
			if back>=1.6: continue
			p+=out*back
		else:
			var turned=how=="turn" and r.randf()<.5
			out=(V if not turned else U)*(1. if r.randf()<.5 else -1.)
			var wx=s.x if not turned else s.y
			var wz=s.y if not turned else s.x
			var gap=.55 if how!="grid" else .3
			if q.u1-q.u0<wx+gap*2. or q.v1-q.v0<wz+gap*2.: continue
			var u=lerpf(q.u0+wx*.5+gap,q.u1-wx*.5-gap,r.randf())
			var v=lerpf(q.v0+wz*.5+gap,q.v1-wz*.5-gap,r.randf())
			if how=="grid":
				# Rows, as in a shop, a classroom or an office.
				u=q.u0+wx*.5+gap+(wx+1.05)*r.randi_range(0,maxi(0,int((q.u1-q.u0-wx-gap*2.)/(wx+1.05))))
				v=q.v0+wz*.5+gap+(wz+1.05)*r.randi_range(0,maxi(0,int((q.v1-q.v0-wz-gap*2.)/(wz+1.05))))
				out=V
			p=at(u,v)-out*s.y*.5
		var side1=Vector2(-out.y,out.x)
		var ok1=true
		for m in 9:
			var w=p+side1*s.x*(m%3-1)*.5+out*(s.y*(int(m/3)*.5)+.02)
			if not inside(w): ok1=false
			elif in_stairs(w,.12): ok1=false
		if not ok1: continue
		var mid=p+out*s.y*.5
		for z in keep:
			var g=z-mid
			if absf(g.dot(side1))<s.x*.5+.42 and absf(g.dot(out))<s.y*.5+.42: ok1=false
		for w in placed:
			var g=w[0]-mid
			var a1=absf(side1.dot(w[1]))
			var wx=lerpf(w[2].y,w[2].x,a1)
			var wz=lerpf(w[2].x,w[2].y,a1)
			var walkway=.06 if how=="wall" else .45
			if absf(g.dot(side1))<(s.x+wx)*.5+walkway and absf(g.dot(out))<(s.y+wz)*.5+walkway: ok1=false
		if not ok1: continue
		placed.append([mid,side1,Vector2(s.x,s.y)])
		var foot=cell(v3(mid,y))
		if air.has(foot): return
		var turn=Basis(v3(side1,0),Vector3.UP,v3(out,0))
		if turn.determinant()<0: turn=Basis(-turn.x,turn.y,turn.z)
		var where=Transform3D(turn,v3(p,y))
		stuff.top=top-y
		stuff.r=RandomNumberGenerator.new()
		stuff.r.seed=hash(foot)+info.seed
		var from=kit.v.size()
		if Pieces.SETS.has(name):
			var sets=Pieces.SETS[name]
			for part in sets[stuff.r.randi()%sets.size()]:
				if not models.has(part[0]): models[part[0]]=[]
				models[part[0]].append([where*Transform3D(Basis(Vector3.UP,part[4]),Vector3(part[1],part[2],part[3])),foot])
			if name in ["kitchenrun","basin","coffee","tub"]: stuff.build(name+"_more",where)
		else: stuff.build(name,where)
		if s.z>.12: items.append([mid,side1,Vector2(s.x,s.y)*.5,y,y+s.z,foot,name,from,kit.v.size()])
		if name in ["sofa","armchair","bed","single","officedesk","diningset","cafe","pew","schooldesk","counter","teller"]:
			spots.append([v3(mid+(out*(s.y*.5+.35) if name!="counter" and name!="teller" else out*.1),y),atan2(-out.x,-out.y),name])
		return
