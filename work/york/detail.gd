extends RefCounted
# Fills one 1/12-tile cell near the player with small things: props, porches, windows,
# doors, chimneys, garages, shopfronts, fences, hedges. Runs on a background thread.
const Kit=preload("res://kit.gd")
const TRIM=Color(.83,.83,.80)
const GLASS=Color(.055,.085,.105)
const DOORS=[Color(.30,.06,.06),Color(.05,.11,.19),Color(.07,.15,.10),Color(.23,.13,.08),Color(.09,.09,.10),Color(.75,.74,.70)]
const AWNING=[Color(.40,.07,.07),Color(.06,.22,.16),Color(.08,.13,.28),Color(.55,.40,.12),Color(.12,.12,.13)]
# Invented shop names, so the game never shows a real company's sign.
# What the map says is here decides the kind of shop; the names stay invented.
const KINDS={
	"restaurant":["THE COPPER POT","OLIVE & THYME","NOODLE HOUSE","GOLDEN PIZZA","HARBOR GRILL","LITTLE SPOON","SAFFRON TABLE"],"fast_food":["QUICK BITE","BURGER BARN","TACO CORNER","FRY STATION"],
	"cafe":["CORNER CAFÉ","MORNING CUP","BEAN STREET","THE DAILY GRIND"],"bar":["THE FOX & LANTERN","BLUE NOTE BAR","THE LAST CALL"],"beer":["THE OLD OAK","THE CROOKED CROWN"],
	"bakery":["MAPLE BAKERY","WARM CRUST"],"bank":["TOWN SAVINGS","FIRST TRUST"],"clothing_store":["THREAD & NEEDLE","CITY WARDROBE","SOFT COTTON"],"grocery":["GREEN GROCER","FRESH BASKET","DAILY MARKET"],
	"pharmacy":["TOWN PHARMACY"],"hairdresser":["THE BARBER","SHEAR STYLE"],"lodging":["GRAND STAR HOTEL","PARKSIDE INN","HOTEL MERIDIAN"],"library":["YORK BOOKS","PAPER TRAIL BOOKS"],"art_gallery":["WHITE WALL GALLERY","STUDIO NINE"],
	"museum":["CITY MUSEUM"],"theatre":["ROYAL THEATRE","STAR PLAYHOUSE"],"cinema":["THE PALACE CINEMA"],"laundry":["SPIN CYCLE LAUNDRY"],"dentist":["BRIGHT SMILE DENTAL"],"doctors":["FAMILY DOCTORS"],"hospital":["CITY CLINIC"],
	"ice_cream":["SCOOP HOUSE"],"alcohol_shop":["THE CORKSCREW"],"bicycle":["TWO WHEELS"],"car":["AUTO CARE GARAGE"],"music":["MUSIC ROOM"],"butcher":["VILLAGE BUTCHER"],"veterinary":["PAWS & CLAWS VET"],"post":["POST OFFICE"],"yoga":["STILL POINT YOGA"],
	"florist":["SUNRISE FLOWERS"],"jewelry":["SILVER & STONE"],"gift":["LITTLE GIFTS"],"toys":["LITTLE TOYS"],"hardware":["OAK HARDWARE"],"convenience":["24 HOUR MART"],"beauty":["GLOW SALON"],"optician":["CLEAR VIEW OPTICAL"],"furniture":["HEARTH & HOME"],"shoes":["SOLE MATES"],"electronics":["BRIGHT SPARK"],"mobile_phone":["CALL CORNER"],"pet":["HAPPY PETS"],"watches":["CLOCK REPAIR"],"stationery":["PAPER & INK"]}
const SHOPS=["MAPLE BAKERY","CORNER CAFÉ","YORK BOOKS","GREEN GROCER","TOWN PHARMACY","BLUE DOOR DINER","THREAD & NEEDLE","OAK HARDWARE","PAPER & INK","SUNRISE FLOWERS","THE BARBER","LITTLE TOYS","MUSIC ROOM","CLOCK REPAIR","NOODLE HOUSE","GOLDEN PIZZA"]
var c
var kit=Kit.new()
var rng=RandomNumberGenerator.new()
var groups={}
var labels=[]
var parked=[]
var lights=[]
var cell
var id
func put(name,t:Transform3D,x=0.,y=0.):
	if not groups.has(name): groups[name]=PackedFloat32Array()
	var b=t.basis
	var o=t.origin
	groups[name].append_array(PackedFloat32Array([b.x.x,b.y.x,b.z.x,o.x,b.x.y,b.y.y,b.z.y,o.y,b.x.z,b.y.z,b.z.z,o.z,1.,1.,1.,1.,x,y,0.,0.]))
func make(chunk,where):
	c=chunk
	cell=where
	id=chunk.base
	rng.seed=where.x*7919+where.y*104729+id.x*31+id.y
	for row in c.stuff.get(cell,[]): place(row)
	for i in c.home_cells.get(cell,[]): home(c.homes[i])
	for i in c.block_cells.get(cell,[]):
		relief(c.blocks[i])
		shopfront(c.blocks[i])
	return self
func place(row):
	var p=c.on3(row[1])
	var turn=Basis(Vector3.UP,row[2])
	var t=Transform3D(turn,p)
	var e=row[3]
	match row[0]:
		"shrub": put("flowers" if rng.randf()<.35 else "bush",Transform3D(turn.scaled(Vector3.ONE*e*1.5),p+Vector3.UP*.12))
		"signal":
			put("mast",t,e[1],e[2])
			put("arm",Transform3D(turn.scaled_local(Vector3(e[0],1,1)),p))
			put("head",t*Transform3D(Basis(),Vector3(-e[0]+.25,5.42,.08)),e[1],e[2])
			if e[0]>5.5: put("head",t*Transform3D(Basis(),Vector3(-e[0]*.55,5.32,.08)),e[1],e[2])
			put("head",t*Transform3D(Basis().scaled(Vector3.ONE*.8),Vector3(0,3.7,.2)),e[1],e[2])
		"stop":
			put("stop",t)
			put("stop_text",t)
		"speed":
			put("speed",t)
			put("limit"+e,t)
			put("number"+e,t)
		"blade":
			if e[1]==0: put("signpost",t)
			var top=p+Vector3.UP*(2.78+e[1]*.27)
			var size=clampf(e[0].length()*.095+.2,.9,2.3)
			put("blade",Transform3D(turn.scaled_local(Vector3(1,1,size/1.3)),top))
			for f in [-1.,1.]: labels.append([top+turn*Vector3(f*.016,0,0),row[2]+f*PI*.5,e[0],.0031,Color(.95,.96,.93)])
		"pole":
			put("pole",t)
			if e[0]: put("transformer",t)
			if e[1]:
				var lamp=Transform3D(turn*Basis(Vector3.UP,e[2]*PI*.5),p)
				put("polelamp",lamp)
				lights.append(lamp*Vector3(0,8.5,-2.35))
		"wires":
			var q=c.on3(e)
			var d=q-p
			if d.length()<4: return
			var side=Vector3(-d.z,0,d.x).normalized()
			put("wires",Transform3D(Basis(side,Vector3.UP,d),p))
		"lamp":
			put("lamp",t)
			lights.append(t*Vector3(0,7.75,-2.1))
		# The colour comes from the parking spot, so the same car is there every time.
		"parked": parked.append([p,row[2],absi(int(row[1].x*13.)*7919+int(row[1].y*13.)*104729+id.x*31+id.y*17)])
		"track":
			var d=e[1]-e[0]
			put("track",Transform3D(Basis(d.cross(Vector3.UP).normalized()*-1.,Vector3.UP,d),e[0]))
		"net": put("net",Transform3D(turn.scaled_local(Vector3(e,1,1)),p))
		"flood":
			put("flood",t)
			lights.append(t*Vector3(0,12.,-5.))
		"fuel":
			put("fuel",t)
			lights.append(t*Vector3(0,4.3,-3.))
			lights.append(t*Vector3(0,4.3,3.))
		_: put(row[0],t)
	if row[0]=="bin" and rng.randf()<.35: put("postbox",t*Transform3D(Basis(),Vector3(1.2,0,0)))
func v3(p,y): return Vector3(p.x,y,p.y)
func home(info):
	var r=RandomNumberGenerator.new()
	r.seed=info.seed
	var base=info.roof-info.floors*2.85
	if info.shed:
		return
	var front=info.front
	var door_cell=-1
	for i in info.poly.size():
		var a=info.poly[i-1]
		var b=info.poly[i]
		var width=a.distance_to(b)
		if width<1.6: continue
		var out2=Vector2(b.y-a.y,a.x-b.x).normalized()
		if info.reverse: out2=-out2
		var d=a.direction_to(b)
		var along=Vector3(d.x,0,d.y)
		var out=Vector3(out2.x,0,out2.y)
		var count=maxi(1,roundi(width/2.9))
		var step=width/count
		var shutter=DOORS[info.seed%5]
		for k in count:
			var mid=a+d*step*(k+.5)
			var is_door=i==front and info.has("door") and k==mini(count-1,int(info.door.distance_to(a)/step))
			var is_garage=i==front and info.get("garage",false) and k==count-1 and count>1
			for f in info.floors:
				var y=info.roof-(f+.5)*2.85
				var ground_floor=f==info.floors-1
				if ground_floor and is_door:
					door(info,r,v3(mid,base),along,out,width)
					continue
				if ground_floor and is_garage:
					garage(v3(b-d*1.75,base),along,out)
					continue
				if is_garage and k==count-1 and ground_floor: continue
				window(v3(mid,y),along,out,shutter if i==front and info.seed%3 else null)
		# Corner boards hide the seam between two walls.
		kit.box(Transform3D(Basis(along,Vector3.UP,out),v3(a,(base+info.roof)*.5)),Vector3(.16,info.roof-base,.16),TRIM*.95)
	if info.ridged and r.randf()<.75:
		var x=r.randf_range(-.6,.6)*info.half.x
		var at=info.centre+info.axis*x+info.across*info.half.y*.28
		var top=info.roof+info.rise+.75
		var t=Transform3D(Basis(v3(info.axis,0),Vector3.UP,v3(info.across,0)),v3(at,(info.roof+top)*.5))
		kit.box(t,Vector3(.75,top-info.roof,.6),Color(.32,.16,.12),.95)
		t.origin.y=top
		kit.soft(t,Vector3(.9,.14,.75),.03,Color(.5,.48,.45),.9)
		for f in [-1,1]: kit.tube(t*Vector3(f*.18,.05,0),t*Vector3(f*.18,.32,0),.09,.08,Color(.42,.22,.15),.9)
	if info.has("number") and front>=0 and info.has("door"):
		var dir=info.a.direction_to(info.b)
		var o=Vector3(info.out.x,0,info.out.y)
		var spot=v3(info.door-dir*1.02,base+1.75)+o*.12
		kit.box(Transform3D(Basis(v3(dir,0),Vector3.UP,o),spot-o*.03),Vector3(.12+info.number.length()*.11,.24,.03),Color(.06,.08,.10),.4)
		labels.append([spot,atan2(o.x,o.z),info.number,.0035,Color(.95,.93,.85)])
	if front>=0 and info.has("door"): yard(info,r)
func window(o,along,out,shutter):
	var t=Transform3D(Basis(along,Vector3.UP,out),o)
	for f in [-1,1]:
		kit.box(t*Transform3D(Basis(),Vector3(f*.60,0,.05)),Vector3(.10,1.5,.12),TRIM)
		kit.box(t*Transform3D(Basis(),Vector3(0,f*.71,.05)),Vector3(1.3,.1,.12),TRIM)
		if shutter!=null: kit.box(t*Transform3D(Basis(),Vector3(f*.84,0,.035)),Vector3(.34,1.46,.06),shutter,.7)
	kit.box(t*Transform3D(Basis(),Vector3(0,-.78,.1)),Vector3(1.44,.07,.24),TRIM)
func door(info,r,o,along,out,width):
	var t=Transform3D(Basis(along,Vector3.UP,out),o)
	var tint=DOORS[(info.seed/7)%6]
	kit.box(t*Transform3D(Basis(),Vector3(0,1.2,.05)),Vector3(1.32,2.42,.12),TRIM)
	kit.box(t*Transform3D(Basis(),Vector3(0,1.1,.09)),Vector3(.98,2.12,.1),tint,.45)
	for f in [-1,1]:
		for y in [.55,1.12]: kit.box(t*Transform3D(Basis(),Vector3(f*.22,y,.145)),Vector3(.3,.42,.015),tint*1.18,.5)
		kit.box(t*Transform3D(Basis(),Vector3(f*.22,1.75,.145)),Vector3(.3,.5,.015),GLASS,.1,.2,5.)
	kit.ball(t*Transform3D(Basis(),Vector3(.4,1.02,.17)),Vector3.ONE*.07,Color(.7,.55,.25),.25,.9)
	kit.ball(t*Transform3D(Basis(),Vector3(.86,1.95,.13)),Vector3(.13,.26,.14),Color(.9,.8,.6),.4,0.,4.)
	var foot=t*Vector3(0,0,1.9)
	var ground=c.height(Vector2(foot.x,foot.z))
	var covered=info.seed%5!=0
	var wide=clampf(width*.55,2.3,5.5) if info.seed%2 else 2.3
	var deep=2.1 if covered else 1.2
	# Keep the porch inside the wall it belongs to.
	var low=minf(ground,c.height(Vector2(o.x,o.z)))-.4
	kit.box(t*Transform3D(Basis(),Vector3(0,(low-o.y)*.5-.02,deep*.5)),Vector3(wide,maxf(.1,o.y-low),deep),Color(.50,.48,.45),.95)
	kit.box(t*Transform3D(Basis(),Vector3(0,.0,deep*.5)),Vector3(wide+.12,.07,deep+.1),Color(.46,.42,.38) if covered else Color(.58,.56,.53),.9)
	var end=t*Vector3(0,0,deep+.5)
	var drop=o.y-c.height(Vector2(end.x,end.z))
	var steps=clampi(ceili(drop/.18),0,14)
	for i in steps:
		var h=drop-(i+1)*drop/(steps+.0)
		kit.box(t*Transform3D(Basis(),Vector3(0,-drop+h*.5-.12,deep+.15+i*.28)),Vector3(1.5,h+.24,.3),Color(.56,.54,.51),.95)
	if covered:
		for f in [-1,1]:
			kit.tube(t*Vector3(f*(wide*.5-.12),0,deep-.12),t*Vector3(f*(wide*.5-.12),2.42,deep-.12),.085,.07,TRIM)
			kit.soft(t*Transform3D(Basis(),Vector3(f*(wide*.5-.12),.12,deep-.12)),Vector3(.25,.24,.25),.02,TRIM)
			if wide>3.2 or steps>2:
				var x0=.85
				var x1=wide*.5-.12
				if x1-x0>.2:
					kit.box(t*Transform3D(Basis(),Vector3(f*(x0+x1)*.5,.9,deep-.12)),Vector3(x1-x0,.06,.07),TRIM)
					for j in int((x1-x0)/.16)+1: kit.box(t*Transform3D(Basis(),Vector3(f*(x0+j*.16),.47,deep-.12)),Vector3(.03,.82,.03),TRIM)
				kit.box(t*Transform3D(Basis(),Vector3(f*(wide*.5-.12),.9,deep*.5)),Vector3(.07,.06,deep-.2),TRIM)
				for j in int(deep/.18): kit.box(t*Transform3D(Basis(),Vector3(f*(wide*.5-.12),.47,.1+j*.18)),Vector3(.03,.82,.03),TRIM)
		kit.box(t*Transform3D(Basis(),Vector3(0,2.5,deep-.12)),Vector3(wide+.1,.18,.16),TRIM)
		var shade=Color(.17,.17,.18)
		var tilt=Basis(Vector3.RIGHT,atan2(.5,deep+.3))
		kit.box(t*Transform3D(tilt,Vector3(0,2.83,deep*.5+.1)),Vector3(wide+.5,.09,sqrt(pow(deep+.4,2)+.25)),shade,.95)
		for f in [-1,1]: kit.quad(t*Vector3(f*(wide*.5+.1),2.56,0),t*Vector3(f*(wide*.5+.1),2.56,deep),t*Vector3(f*(wide*.5+.1),2.6,deep),t*Vector3(f*(wide*.5+.1),3.06,0),along*f,TRIM)
func garage(o,along,out):
	# The door stands on the driveway, even where the house floor is higher.
	var floor_y=o.y
	var foot=o+out*1.2
	o.y=minf(o.y,c.height(Vector2(foot.x,foot.z))+.03)
	var t=Transform3D(Basis(along,Vector3.UP,out),o)
	if floor_y-o.y>.12: kit.box(t*Transform3D(Basis(),Vector3(0,2.37+(floor_y-o.y)*.5,.045)),Vector3(2.95,floor_y-o.y,.11),TRIM)
	kit.box(t*Transform3D(Basis(),Vector3(0,1.17,.05)),Vector3(2.95,2.4,.12),TRIM)
	for i in 4:
		kit.box(t*Transform3D(Basis(),Vector3(0,.3+i*.545,.1)),Vector3(2.62,.525,.07),Color(.78,.77,.73),.6)
		for j in 4:
			if i<3: kit.box(t*Transform3D(Basis(),Vector3(-.98+j*.653,.3+i*.545,.138)),Vector3(.5,.33,.012),Color(.72,.71,.67),.6)
			else: kit.box(t*Transform3D(Basis(),Vector3(-.98+j*.653,1.935,.138)),Vector3(.5,.3,.012),GLASS,.12,.2)
func open_ground(p): return not c.built(p) and c.soil(p).r<.1 and p.x>1 and p.y>1 and p.x<c.side-1 and p.y<c.side-1
func fence(name,a,b,step):
	var n=maxi(1,roundi(a.distance_to(b)/step))
	for i in n:
		var p=a.lerp(b,i/float(n))
		var q=a.lerp(b,(i+1)/float(n))
		if not open_ground(p) or not open_ground(q) or not open_ground((p+q)*.5): continue
		var p3=c.on3(p)
		var q3=c.on3(q)
		var side=Vector3(-(q3-p3).z,0,(q3-p3).x).normalized()
		put(name,Transform3D(Basis(q3-p3,Vector3.UP,side),p3-Vector3.UP*.05))
func yard(info,r):
	var out=info.out
	var along=Vector2(-out.y,out.x)
	var wide=info.half.x if absf(along.dot(info.axis))>.7 else info.half.y
	var deep=info.half.y if absf(along.dot(info.axis))>.7 else info.half.x
	# Shrubs under the front windows
	for i in r.randi_range(3,8):
		var p=info.a.lerp(info.b,r.randf())+out*r.randf_range(.8,1.3)
		if p.distance_to(info.door)<2.2 or not open_ground(p): continue
		if info.has("drive") and Geometry2D.get_closest_point_to_segment(p,info.drive[0],info.drive[1]).distance_to(p)<2.3: continue
		var s=r.randf_range(.7,1.25)
		put("flowers" if r.randf()<.3 else "bush",Transform3D(Basis(Vector3.UP,r.randf()*TAU).scaled(Vector3(s,s*r.randf_range(.8,1.1),s)),c.on3(p)))
	if c.urban: return
	var side=wide+r.randf_range(2.6,4.5)
	var back=deep+r.randf_range(7,12)
	var kind=info.seed%6
	var m=info.centre
	if kind<4:
		# Back garden boundary, with a gate gap beside the house.
		var name=["panel","picket","hedge","iron"][kind]
		var step=1.1 if name!="hedge" else 1.
		var ring=[m+along*(wide+.4)+out*(deep-1.5),m+along*side+out*(deep-1.5),m+along*side-out*back,m-along*side-out*back,m-along*side+out*(deep-1.5),m-along*(wide+.4)+out*(deep-1.5)]
		for i in range(1,ring.size()): fence(name,ring[i-1],ring[i],step)
	var road=info.get("road",null)
	if road==null: return
	var gap=info.door.distance_to(road)
	if gap<9 or gap>40: return
	var ahead=info.door.direction_to(road)
	var cross=Vector2(-ahead.y,ahead.x)
	var walk=0.
	for i in 40:
		# First lawn point seen from the road.
		if c.soil(road-ahead*i*.5).r<.1:
			walk=i*.5+.45
			break
	if walk==0. or walk>9: return
	var edge=road-ahead*walk
	put("mailbox",Transform3D(Basis(Vector3.UP,atan2(-ahead.x,-ahead.y)),c.on3(edge+cross*2.2)))
	var house_y=c.height(info.door+out*2)
	var rise=house_y-c.height(edge)
	if rise>.9 and kind!=5:
		# Stone retaining wall where the lawn sits above the pavement.
		var h=clampf(rise*.35,.35,.95)
		for i in range(-9,9):
			var p=edge+cross*(i*.95+.47)
			if not open_ground(p) or absf(i+.5)<1.5: continue
			var g=c.on3(p)
			var t=Transform3D(Basis(v3(cross,0),Vector3.UP,v3(ahead,0)),g+Vector3.UP*(h*.5-.15))
			kit.soft(t,Vector3(1.0,h+.3,.34),.06,Color(.45,.43,.39)*r.randf_range(.8,1.12),.95)
			t.origin.y=g.y+h+.02
			kit.soft(t,Vector3(1.02,.1,.42),.03,Color(.56,.54,.5),.95)
	elif kind==4: fence("hedge",edge+cross*9,edge+cross*1.6,1.)
	elif kind==1:
		fence("picket",edge+cross*9,edge+cross*1.2,1.1)
		fence("picket",edge-cross*1.2,edge-cross*9,1.1)
func shop_name(p,r):
	var gap=20.
	var kind=null
	for row in c.shops:
		if absf(row[0].x-p.x)>gap or absf(row[0].y-p.y)>gap: continue
		var d=row[0].distance_to(p)
		var k=row[3] if KINDS.has(row[3]) else row[2]
		if d<gap and KINDS.has(k) and not used.has(row[0]):
			gap=d
			kind=[k,row[0]]
	if kind==null: return SHOPS[r.randi()%SHOPS.size()]
	used[kind[1]]=true
	return KINDS[kind[0]][r.randi()%KINDS[kind[0]].size()]
var used={}
var shops=[]
func relief(info):
	# Everything that stands proud of a big building's walls: foot, floor bands, columns, sills and the roof edge.
	if info.h<3. or info.shed: return
	var r=RandomNumberGenerator.new()
	r.seed=info.seed+5
	var stone=[Color(.60,.57,.51),Color(.66,.64,.60),Color(.50,.47,.43),Color(.42,.42,.43)][r.randi()%4]*lerpf(.62,.90,info.tone)
	var row=info.h/float(info.rows)
	var made=0
	var tall=info.h>34.
	for i in info.poly.size():
		var a=info.poly[i-1]
		var b=info.poly[i]
		var width=a.distance_to(b)
		if width<1.6: continue
		var n=Vector2(b.y-a.y,a.x-b.x).normalized()
		if info.reverse: n=-n
		var d=a.direction_to(b)
		var turn=Basis(v3(d,0),Vector3.UP,v3(n,0))
		var mid=(a+b)*.5
		# A wall shared with the house next door shows nothing.
		if c.built(mid+n*.9): continue
		var bar=func(y,high,deep,wide_more=0.,tone=stone): kit.box(Transform3D(turn,v3(mid+n*deep*.5,y)),Vector3(width+deep*2.*.0+wide_more,high,deep),tone,.86)
		# The foot of the wall and the roof edge, in two steps each.
		bar.call(info.high-.35,1.9,.14,.28)
		bar.call(info.high+.64,.12,.20,.40,stone*1.08)
		bar.call(info.roof+info.lip-.02,.16,.52,1.04,stone*1.10)
		bar.call(info.roof+info.lip-.24,.30,.34,.68)
		bar.call(info.roof+info.lip-.52,.14,.18,.36,stone*.92)
		if not tall and width>5. and info.brick:
			# Brackets holding up the cornice
			for k in mini(40,int(width/1.1)): kit.box(Transform3D(turn,v3(a+d*(k+.5)*width/int(width/1.1)+n*.17,info.roof+info.lip-.62)),Vector3(.16,.34,.34),stone*.96,.86)
		var cells=maxi(1,roundi(width/info.cellw))
		var step=width/cells
		var every=(5 if info.h>90. else 3) if tall else (2 if info.rows>3 else 1)
		for k in range(1,info.rows):
			if k%every==0 or k==info.rows-1:
				bar.call(info.roof-k*row,.20,.11,.22)
				made+=1
		# Columns from the ground to the roof
		var gap=1 if cells<=4 and not info.brick else (2 if cells<=16 else 4)
		if info.brick: gap=maxi(3,gap)
		var h1=info.roof-info.high
		for k in cells+1:
			if k%gap!=0 and k!=cells: continue
			var edge1=k==0 or k==cells
			var at=a+d*clampf(k*step,.2,width-.2)
			kit.box(Transform3D(turn,v3(at+n*.09,info.high+h1*.5-.2)),Vector3(.62 if edge1 else .44,h1,.24 if edge1 else .18),stone*(1. if edge1 else .95),.86)
			made+=1
		if not info.brick: continue
		# Stone sills and lintels at every window that can be seen from the street.
		for f in info.rows:
			var y=info.roof-(f+.5)*row
			if y-info.high>24. or y-info.high<1.2: continue
			for k in cells:
				if made>420: return
				made+=1
				var q=a+d*(k+.5)*step
				kit.box(Transform3D(turn,v3(q+n*.09,y-row*.315)),Vector3(step*.66,.11,.22),stone*1.06,.86)
				kit.box(Transform3D(turn,v3(q+n*.045,y+row*.325)),Vector3(step*.66,.20,.10),stone*.98,.86)
func shopfront(info):
	if info.h<3.2: return
	var best=-1
	var gap=26.
	var r=RandomNumberGenerator.new()
	r.seed=info.seed
	for i in info.poly.size():
		var a=info.poly[i-1]
		var b=info.poly[i]
		if a.distance_to(b)<6: continue
		var n=Vector2(b.y-a.y,a.x-b.x).normalized()
		if info.reverse: n=-n
		for k in range(2,int(gap/1.5)):
			var p=(a+b)*.5+n*k*1.5
			if c.built(p): break
			if c.road(p):
				if k*1.5<gap:
					gap=k*1.5
					best=i
				break
	if best<0 or gap>25 or (info.area>5200 and not c.urban): return
	var a=info.poly[best-1]
	var b=info.poly[best]
	var n=Vector2(b.y-a.y,a.x-b.x).normalized()
	if info.reverse: n=-n
	var d=a.direction_to(b)
	var width=a.distance_to(b)
	var units=clampi(roundi(width/8.5),1,9)
	var step=width/units
	var out=v3(n,0)
	var along=v3(d,0)
	for i in units:
		var mid=a+d*step*(i+.5)
		var g=c.height(mid+n*.8)
		var t=Transform3D(Basis(along,Vector3.UP,out),v3(mid,g))
		# Map buildings can overlap: one shopfront per stretch of wall.
		if shops.any(func(q): return q.distance_to(mid)<step*.9): continue
		shops.append(mid)
		var tone=AWNING[r.randi()%5]
		var w=step-.5
		kit.box(t*Transform3D(Basis(),Vector3(0,1.55,.07)),Vector3(w+.3,3.7,.14),Color(.13,.13,.135),.6)
		kit.box(t*Transform3D(Basis(),Vector3(0,.2,.16)),Vector3(w+.1,.55,.12),tone*.8,.6)
		var doorway=(r.randi()%3-1)*w*.33
		var panes=maxi(3,int(w/1.4))
		for j in panes:
			var x=-w*.5+(j+.5)*w/panes
			var is_door=absf(x-doorway)<w/panes*.55
			kit.box(t*Transform3D(Basis(),Vector3(x,1.2 if is_door else 1.6,.15)),Vector3(w/panes-.1,2.3 if is_door else 2.1,.03),Color(.10,.13,.145),.06,.35,6.)
			if is_door: kit.tube(t*Vector3(x+.3,.9,.21),t*Vector3(x+.3,1.4,.21),.018,.018,Color(.7,.7,.7),.3,.9)
		kit.box(t*Transform3D(Basis(),Vector3(0,3.05,.2)),Vector3(w+.2,.62,.16),tone,.5)
		if r.randf()<.7:
			var last=null
			for j in 7:
				# Curved fabric awning
				var u=j/6.*PI*.42
				var p=[Vector3(-w*.48,2.78-(1.-cos(u))*.95+.0,.2+sin(u)*1.35),Vector3(w*.48,2.78-(1.-cos(u))*.95,.2+sin(u)*1.35)]
				if last!=null: kit.quad(t*last[0],t*last[1],t*p[1],t*p[0],(out*sin(u)+Vector3.UP*cos(u)).normalized(),tone*(1.25 if j%2 else .95),.9)
				last=p
			kit.quad(t*last[0],t*last[1],t*(last[1]-Vector3.UP*.18),t*(last[0]-Vector3.UP*.18),out,tone,.9)
		labels.append([t*Vector3(0,3.05,.29),atan2(out.x,out.z),shop_name(mid,r),clampf(w*.0011,.005,.0085),Color(.97,.93,.82)])
