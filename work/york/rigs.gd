extends "res://autos.gd"
# Everything on wheels or tracks that is not an ordinary car: motorcycles, scooters, quads, buggies, lorries and the tank.
# Each returns {"body":mesh,"front":mesh that steers,"wheels":[[z,x,radius,mesh key,steers]],"eye":..,"hip":..,"top":..}
const ALLOY=[Color(.52,.53,.55,0),.85,.30]
const IRON=[Color(.055,.057,.062,0),.55,.45]
const LEATHER=[Color(.022,.020,.019,0),0.,.62,18.]
const WOOD=[Color(.20,.125,.070,0),0.,.82,18.]
const PALE=[Color(.78,.78,.75,0),.05,.24]
const AMBER=[Color(.85,.33,.02,0),0.,.18]
const STACK=[Color(.60,.58,.55,0),.92,.20]
# wb wheelbase, rf/rr wheel radii, wf/wr tyre widths, rim, knob, fair, tank, seat, eng, bars, guard, lamp, pipe, bags, screen
const MOTO={
	"Yamaha YZ250F":{"wb":1.476,"rf":.347,"rr":.340,"wf":.085,"wr":.115,"rim":"wire","knob":1,"style":"dirt","eng":1,"lamp":"none","number":1,"pipe":"high"},
	"Trail bike":{"wb":1.42,"rf":.335,"rr":.315,"wf":.085,"wr":.115,"rim":"wire","knob":1,"style":"dirt","eng":1,"lamp":"round","pipe":"high","rack":1},
	"Enduro":{"wb":1.50,"rf":.345,"rr":.325,"wf":.09,"wr":.12,"rim":"wire","knob":1,"style":"dirt","eng":1,"lamp":"mask","pipe":"high","guards":1},
	"Supermoto":{"wb":1.46,"rf":.30,"rr":.30,"wf":.12,"wr":.16,"rim":"cast","style":"dirt","eng":1,"lamp":"mask","pipe":"high"},
	"Sport bike":{"wb":1.42,"rf":.30,"rr":.315,"wf":.12,"wr":.19,"rim":"cast","style":"race","eng":4,"lamp":"twin","pipe":"short"},
	"Cruiser":{"wb":1.66,"rf":.32,"rr":.32,"wf":.13,"wr":.18,"rim":"cast","style":"cruiser","eng":2,"lamp":"round","pipe":"dual"},
	"Touring bike":{"wb":1.64,"rf":.31,"rr":.31,"wf":.13,"wr":.18,"rim":"cast","style":"tourer","eng":2,"lamp":"round","pipe":"dual","bags":2,"screen":1},
	"Cafe racer":{"wb":1.42,"rf":.32,"rr":.32,"wf":.11,"wr":.13,"rim":"wire","style":"cafe","eng":2,"lamp":"round","pipe":"low","cowl":1},
	"Commuter motorcycle":{"wb":1.36,"rf":.30,"rr":.30,"wf":.10,"wr":.13,"rim":"cast","style":"naked","eng":1,"lamp":"round","pipe":"low"},
	"Scrambler":{"wb":1.45,"rf":.335,"rr":.32,"wf":.11,"wr":.15,"rim":"wire","knob":1,"style":"cafe","eng":2,"lamp":"round","pipe":"high"},
	"Adventure bike":{"wb":1.56,"rf":.345,"rr":.325,"wf":.11,"wr":.16,"rim":"wire","knob":1,"style":"adventure","eng":2,"lamp":"twin","pipe":"high","bags":3,"screen":1,"guards":1},
	"Trials bike":{"wb":1.32,"rf":.345,"rr":.325,"wf":.08,"wr":.11,"rim":"wire","knob":1,"style":"trials","eng":1,"lamp":"none","pipe":"short"},
	"Pit bike":{"wb":1.16,"rf":.25,"rr":.24,"wf":.075,"wr":.09,"rim":"wire","knob":1,"style":"dirt","eng":1,"lamp":"none","number":1,"pipe":"high"},
	"Flat tracker":{"wb":1.40,"rf":.335,"rr":.335,"wf":.11,"wr":.13,"rim":"cast","style":"tracker","eng":2,"lamp":"none","number":1,"pipe":"high"},
	"Bobber":{"wb":1.56,"rf":.32,"rr":.32,"wf":.13,"wr":.17,"rim":"wire","style":"bobber","eng":2,"lamp":"round","pipe":"dual"},
	"Chopper":{"wb":1.86,"rf":.345,"rr":.33,"wf":.085,"wr":.22,"rim":"wire","style":"chopper","eng":2,"lamp":"round","pipe":"dual"},
	"Sport tourer":{"wb":1.50,"rf":.30,"rr":.315,"wf":.12,"wr":.18,"rim":"cast","style":"race","eng":4,"lamp":"twin","pipe":"low","bags":2,"screen":1},
	"Courier motorcycle":{"wb":1.36,"rf":.31,"rr":.31,"wf":.09,"wr":.11,"rim":"cast","style":"naked","eng":1,"lamp":"round","pipe":"low","box":1}}
const SCOOT={
	"Motor scooter":{"r":.23,"lamp":"head","body":"modern"},
	"Cargo scooter":{"r":.23,"lamp":"apron","body":"modern","box":2},
	"Classic scooter":{"r":.22,"lamp":"head","body":"classic"},
	"Electric scooter":{"r":.21,"lamp":"slim","body":"slim"},
	"Delivery moped":{"r":.28,"lamp":"head","body":"moped","box":1}}
const QUAD={
	"Quad ATV":{"r":.29,"wb":1.22,"track":.44},
	"Farm quad":{"r":.31,"wb":1.28,"track":.45,"racks":1,"box":1},
	"Racing quad":{"r":.265,"wb":1.26,"track":.52,"race":1},
	"Trail quad":{"r":.32,"wb":1.30,"track":.46,"racks":1,"winch":1},
	"Utility quad":{"r":.31,"wb":1.44,"track":.46,"racks":1,"bed":1}}
const BUGGY={
	"Sand rail":{"r":.40,"rf":.33,"wb":2.65,"track":.88,"form":"rail"},
	"Desert buggy":{"r":.42,"rf":.38,"wb":2.75,"track":.92,"form":"desert","spare":1},
	"Rock crawler":{"r":.50,"rf":.50,"wb":2.75,"track":.94,"form":"crawler"},
	"Side-by-side UTV":{"r":.36,"rf":.36,"wb":2.20,"track":.76,"form":"utv","doors":1},
	"Ranch UTV":{"r":.33,"rf":.33,"wb":2.15,"track":.70,"form":"utv","bed":1,"roof":1},
	"Forest UTV":{"r":.36,"rf":.36,"wb":2.95,"track":.74,"form":"utv","roof":1,"rack":1,"four":1}}
static func has(name1):
	for t in [MOTO,SCOOT,QUAD,BUGGY,LORRY]:
		if t.has(name1): return true
	return name1=="Tank"
var wheels_made={}
var out={}
var lower={}
func loft(keys,mat,n=20,m=16,glass=false,a0=0.,a1=TAU):
	# A body through rounded sections. keys: [z, half width, half height, centre height, squareness, x]
	if not fine:
		n=9
		m=7
	var cols=[[],[],[],[],[],[]]
	for k in keys:
		for j in range(1,6): cols[j].append([k[0],k[j] if j<k.size() else ([0,0,0,0,1.,0.][j])])
	var rows=[]
	var closed=absf(a1-a0)>6.2
	if closed: rows.append(ring_of(cols,keys[0][0],m,.002,a0,a1))
	for i in n+1:
		var t=i/float(n)
		rows.append(ring_of(cols,lerpf(keys[0][0],keys[-1][0],t),m,1.,a0,a1))
	if closed: rows.append(ring_of(cols,keys[-1][0],m,.002,a0,a1))
	var mid=keys[int(keys.size()/2)]
	grid(rows,mat,Vector3(mid[5] if mid.size()>5 else 0.,mid[3],mid[0]),glass)
func ring_of(cols,z,m,k,a0,a1):
	var q=PackedVector3Array()
	var w=maxf(.001,curve(cols[1],z))*k
	var h=maxf(.001,curve(cols[2],z))*k
	var y=curve(cols[3],z)
	var e=curve(cols[4],z)
	var x=curve(cols[5],z)
	for i in m+1:
		var a=lerpf(a0,a1,i/float(m))
		var c=cos(a)
		var s1=sin(a)
		q.append(Vector3(x+signf(c)*pow(absf(c),e)*w,y+signf(s1)*pow(absf(s1),e)*h,z))
	return q
func begin():
	fresh()
	fine=lower.get("fine",true)
	s={"d":{"base":"rig"},"z":[-9.,9.],"reach":[0.,0.]}
func done(name1="body"): out[name1]=finish(false)
func disc(c,r,t,mat,n=28):
	# A flat round plate standing on the x axis.
	if not fine: n=10
	grid(lathe(c,[Vector2(-t*.5,.001),Vector2(-t*.5,r*.96),Vector2(-t*.3,r),Vector2(t*.3,r),Vector2(t*.5,r*.96),Vector2(t*.5,.001)],mat,n),mat,c)
func tread(r,w,knob,mat=RUBBER):
	# A round-shouldered tyre centred on the origin.
	var n=40 if fine else 12
	var rr=r-w*.62 if w<.2 else r*.60
	var h=w*.5
	patch=Vector2(TAU*r,.29)
	style=1. if knob else 0.
	var prof=[]
	for i in 12:
		var a=PI*(i/11.)
		var sq=.55 if w>.2 else .85
		prof.append(Vector2(-signf(cos(a))*pow(absf(cos(a)),sq)*h,lerpf(rr,r,pow(sin(a),sq))))
	grid(lathe(Vector3.ZERO,prof,mat,n),mat,Vector3(0,0,0))
	if knob and fine:
		# Blocks standing out of the tread
		var count=int(TAU*r/.052)
		for i in count:
			var a=TAU*i/count
			for x in ([-.32,.32] if i%2 else [-.08,.08] if w<.2 else [-.40,.0,.40]):
				block(Vector3(x*w,cos(a)*(r-.004)*(1. if absf(x)<.2 else .985),sin(a)*(r-.004)*(1. if absf(x)<.2 else .985)),Vector3(w*.24 if w<.2 else w*.30,.026,.036),[Color(.018,.018,.019,0),0.,.9],.2,Basis(Vector3.RIGHT,a))
	style=0.
	return rr
func moto_wheel(r,w,o,rear):
	begin()
	var rr=tread(r,w,o.get("knob",0))
	var black1=o.get("style","") in ["race","dirt","naked","trials"]
	var m=IRON if black1 else CHROME
	var n=36 if fine else 12
	var h=w*.36
	for f in [-1.,1.]: grid(lathe(Vector3.ZERO,[Vector2(f*h,rr*1.02),Vector2(f*h*1.1,rr*.98),Vector2(f*h*.8,rr*.93),Vector2(0,rr*.90)],m,n),m,Vector3(-f*2.,0,0))
	if o.rim=="wire":
		for k in (36 if fine else 12):
			var a=TAU*k/(36. if fine else 12.)
			var b1=a+(.45 if k%2 else -.45)
			var x=.035*(1. if k%4<2 else -1.)
			rod(Vector3(x,cos(b1)*.030,sin(b1)*.030),Vector3(0,cos(a)*rr*.94,sin(a)*rr*.94),.0022,CHROME,4)
	else:
		for k in 5:
			for g in [-.16,.16]:
				var a=TAU*k/5.+g*.6
				var b1=TAU*k/5.+g
				rod(Vector3(0,cos(a)*.035,sin(a)*.035),Vector3(0,cos(b1)*rr*.95,sin(b1)*rr*.95),.013,m,8,.010)
	rod(Vector3(-.06,0,0),Vector3(.06,0,0),.034,ALLOY,14)
	rod(Vector3(-.10,0,0),Vector3(.10,0,0),.011,CHROME,8)
	for f in ([-1.,1.] if o.get("style","")=="race" and not rear else [1.]):
		var c=Vector3(f*.062,0,0)
		var rd=rr*(.74 if not rear else .56)
		grid(lathe(c,[Vector2(-.002,rd*.62),Vector2(-.002,rd),Vector2(.002,rd),Vector2(.002,rd*.62)],STEEL,n),[Color(.45,.45,.46,0),.9,.25,15.],c)
		for k in 6:
			var a=TAU*k/6.
			rod(c+Vector3(0,cos(a)*.03,sin(a)*.03),c+Vector3(0,cos(a+.3)*rd*.66,sin(a+.3)*rd*.66),.005,ALLOY,5)
	if rear and not o.get("scoot",0):
		var c=Vector3(-.070,0,0)
		disc(c,rr*.36,.006,STEEL,30)
		for k in (30 if fine else 0): block(c+Vector3(0,cos(TAU*k/30.)*rr*.375,sin(TAU*k/30.)*rr*.375),Vector3(.005,.012,.009),STEEL,.2,Basis(Vector3.RIGHT,TAU*k/30.))
	return finish(false)
func plate_at(p,turn,seed=1.):
	style=seed
	patch=Vector2(.31,.155)
	var h=Vector3(.10,.065,0)
	var b=Basis.from_euler(turn)
	var rows=[PackedVector3Array(),PackedVector3Array()]
	for j in 2:
		for i in 2: rows[j].append(p+b*Vector3((i*2-1)*h.x,(j*2-1)*h.y,0))
	grid(rows,PLATE,p-b.z)
	style=0.
	patch=Vector2.ONE
func round_light(c,r,back=false,shell1=CHROME):
	# A free-standing lamp: bowl, bezel, reflector and glass.
	var f=1. if back else -1.
	var ax=Vector3(0,0,f)
	var n=24 if fine else 9
	var rows=[]
	for k in [[.001,-r*1.15],[r*.55,-r*1.0],[r*.92,-r*.55],[r*1.06,-.01],[r*1.08,.010],[r*1.0,.018],[r*.97,.004]]:
		var q=PackedVector3Array()
		for i in n+1: q.append(c+Vector3(cos(TAU*i/n)*k[0],sin(TAU*i/n)*k[0],0)+ax*k[1])
		rows.append(q)
	grid(rows,shell1,c-ax*r*.4)
	var dish=[]
	var lid=[]
	for k in 5:
		var t=k/4.
		var q=PackedVector3Array()
		var g=PackedVector3Array()
		for i in n+1:
			var e=Vector3(cos(TAU*i/n),sin(TAU*i/n),0)*r*.97*maxf(t,.002)
			q.append(c+e-ax*.03*(1.-t*t))
			g.append(c+e+ax*(.006+.018*(1.-t*t)))
		dish.append(q)
		lid.append(g)
	patch=Vector2(r,r)
	style=5.
	grid(dish,[LAMP[0],.6,.12,10.] if not back else [Color(.60,.02,.02,0),.35,.16,11.],c+ax*3.)
	if fine: grid(lid,RED if back else CLEAR,c-ax,true)
	style=0.
	patch=Vector2.ONE
func arc_guard(c,r,w,a0,a1,mat,thick=.012):
	# A mudguard: part of a hoop over a wheel, rolled at the edges.
	var n=16 if fine else 6
	var rows=[]
	for i in n+1:
		var a=lerpf(a0,a1,i/float(n))
		var q=PackedVector3Array()
		for k in [[-1.,-.028],[-.92,-.006],[-.5,.006],[0.,.010],[.5,.006],[.92,-.006],[1.,-.028]]:
			var rad=r+k[1]
			q.append(c+Vector3(k[0]*w*.5,cos(a)*rad,sin(a)*rad))
		rows.append(q)
	grid(rows,mat,c)
	var under=[]
	for q in rows:
		var u=PackedVector3Array()
		for p in q: u.append(p+(c+Vector3(p.x-c.x,0,0)-p).normalized()*thick)
		under.append(u)
	grid(under,BLACK,c,false,true)
func springs(a,b,r=.030):
	# A coil-over damper.
	rod(a,b,r*.35,CHROME,8)
	rod(a,a.lerp(b,.42),r*.60,IRON,10)
	if not fine: return
	var y=(b-a).normalized()
	var x=y.cross(Vector3.RIGHT if absf(y.x)<.8 else Vector3.UP).normalized()
	var z=x.cross(y)
	var last=null
	for i in 41:
		var t=i/40.
		var p=a.lerp(b,.10+.78*t)+(x*cos(t*TAU*6.)+z*sin(t*TAU*6.))*r
		if last!=null: rod(last,p,r*.17,[Color(.62,.05,.03,0),.2,.3],5)
		last=p
func motor(c,kind1,mat=ALLOY):
	# Engine: crankcase, finned cylinders, covers.
	loft([[c.z-.20,.10,.085,c.y,.7],[c.z-.12,.135,.115,c.y,.6],[c.z+.08,.14,.12,c.y,.6],[c.z+.22,.11,.10,c.y+.01,.7]],mat,12,18)
	for f in [-1.,1.]:
		disc(c+Vector3(f*.145,-.005,-.05),.085,.05,mat if f>0 else IRON,24)
		disc(c+Vector3(f*.16,-.005,-.05),.050,.05,CHROME,20)
		disc(c+Vector3(f*.135,.0,.13),.055,.05,mat,18)
	var barrels=[]
	if kind1==1: barrels=[[Vector3(0,.08,-.05),-.10,.075,1]]
	elif kind1==2: barrels=[[Vector3(0,.06,-.09),-.42,.070,1],[Vector3(0,.06,.05),.36,.070,1]]
	else: barrels=[[Vector3(0,.07,-.07),-.42,.075,4]]
	for b in barrels:
		var turn=Basis(Vector3.RIGHT,b[1])
		var wide1=b[2]*(1. if b[3]==1 else 2.6)
		for j in (9 if fine else 3):
			var y=.03+j*(.021 if fine else .07)
			block(c+b[0]+turn*Vector3(0,y,0),Vector3(wide1*2.,.008 if fine else .05,b[2]*2.),mat,.4,turn)
		block(c+b[0]+turn*Vector3(0,.11,0),Vector3(wide1*1.7,.20,b[2]*1.7),IRON,.3,turn)
		block(c+b[0]+turn*Vector3(0,.245,0),Vector3(wide1*1.9,.075,b[2]*1.9),mat,.6,turn)
func silencer(points,r,mat=CHROME):
	pipe(points.slice(0,points.size()-1),.021,mat,12)
	var a=points[-2]
	var b=points[-1]
	rod(a,b,r,mat if mat!=IRON else IRON,20,r*.92)
	rod(b-(b-a).normalized()*.01,b+(b-a).normalized()*.006,r*.55,BLACK,14)
func moto(name1):
	var o=MOTO[name1]
	var st=o.style
	var half=o.wb*.5
	var zf=-half-.02
	var zr=half-.02
	begin()
	var pg=SKIN
	var frame=IRON if st not in ["trials","dirt"] else [Color(.45,.46,.48,0),.7,.35]
	var small=.80 if name1=="Pit bike" else 1.
	var seat_y=.80
	if st in ["cruiser","bobber","chopper","tourer"]: seat_y=.70
	if st in ["dirt","adventure","trials"]: seat_y=.86
	if name1=="Pit bike": seat_y=.74
	var head=Vector3(0,.90 if st!="chopper" else .95,zf+(.40 if st!="chopper" else .80))
	if name1=="Pit bike": head=Vector3(0,.76,zf+.30)
	var crank=Vector3(0,.40 if st!="dirt" else .43,-.02)
	if name1=="Pit bike": crank.y=.34
	# Frame
	for f in [-1.,1.]:
		pipe([head+Vector3(f*.02,-.03,.02),Vector3(f*.12,crank.y+.20,crank.z-.24),Vector3(f*.12,crank.y-.13,crank.z-.12),Vector3(f*.12,crank.y-.13,crank.z+.20),Vector3(f*.11,crank.y+.10,.26),Vector3(f*.085,seat_y-.12,.30)],.016,frame,8)
		pipe([head+Vector3(f*.02,.0,.03),Vector3(f*.07,seat_y-.06,.10),Vector3(f*.085,seat_y-.10,.32),Vector3(f*.075,seat_y-.02,zr-(.02 if st!="bobber" else .3))],.014,frame,8)
		# Swing arm and shocks
		block(Vector3(f*.085,lerpf(crank.y+.02,o.rr,.5),lerpf(.24,zr,.5)),Vector3(.028,.05,zr-.20),ALLOY if st in ["race","adventure"] else frame,.4,Basis(Vector3.RIGHT,atan2(crank.y+.02-o.rr,zr-.24)))
		if st not in ["race","dirt","trials","adventure"]: springs(Vector3(f*.105,seat_y-.10,zr-.16),Vector3(f*.105,o.rr+.05,zr-.03),.026)
		# Foot pegs and levers
		rod(Vector3(f*.13,crank.y-.10,.12 if st not in ["cruiser","chopper","tourer","bobber"] else -.22),Vector3(f*.25,crank.y-.10,.12 if st not in ["cruiser","chopper","tourer","bobber"] else -.22),.014,BLACK,8)
	if st in ["race","dirt","trials","adventure"]: springs(Vector3(0,seat_y-.14,.22),Vector3(0,crank.y+.02,.30),.036)
	motor(crank,o.eng,IRON if st in ["race","naked","adventure"] else ALLOY)
	# Chain
	for y in [-1.,1.]: rod(Vector3(-.07,crank.y+y*.045,.16),Vector3(-.07,o.rr+y*.065,zr),.007,IRON,6)
	# Tank
	var ty=seat_y+.09
	if st in ["dirt","trials"]:
		loft([[head.z+.06,.05,.04,ty+.02,.8],[head.z+.16,.10,.085,ty-.02,.8],[-.10,.11,.09,ty-.05,.8],[.06,.07,.05,ty-.07,.8]],pg,14,18)
		for f in [-1.,1.]:
			# Radiators with their big plastic shrouds, sweeping back into the seat, and the side panel for the number.
			if st=="dirt" and name1!="Pit bike":
				block(Vector3(f*.105,ty-.20,head.z+.10),Vector3(.09,.24,.035),ALLOY,.2,Basis(Vector3.RIGHT,.35))
				for j in 5: block(Vector3(f*.105,ty-.12-j*.04,head.z+.068+j*.012),Vector3(.085,.006,.012),IRON,.3)
				loft([[head.z-.06,.006,.02,ty-.03,.9,f*.15],[head.z+.03,.011,.12,ty-.09,.75,f*.182],[head.z+.16,.012,.155,ty-.10,.7,f*.176],[-.02,.010,.075,ty-.075,.8,f*.125],[.10,.006,.02,ty-.09,.9,f*.095]],pg,18,16)
				loft([[.18,.006,.03,seat_y-.10,.8,f*.125],[.28,.010,.09,seat_y-.13,.7,f*.14],[.46,.010,.085,seat_y-.09,.7,f*.135],[zr-.04,.006,.03,seat_y-.03,.8,f*.10]],PALE,12,14)
			else: loft([[head.z-.05,.008,.05,ty-.06,.9,f*.13],[head.z+.12,.012,.13,ty-.08,.9,f*.155],[.0,.010,.07,ty-.10,.9,f*.12]],pg,10,12)
	elif st in ["cruiser","bobber","chopper","tourer"]:
		loft([[head.z+.03,.035,.035,ty+.10,.9],[head.z+.12,.105,.085,ty+.10,.85],[-.15,.155,.105,ty+.07,.85],[.02,.12,.075,ty+.03,.85],[.12,.03,.02,ty-.01,.9]],pg,20,22)
		disc(Vector3(0,ty+.18,-.18),.001,.001,CHROME)
		round_plate(Vector3(0,ty+.178,-.17),.045,CHROME)
	else:
		loft([[head.z+.03,.05,.04,ty+.06,.8],[head.z+.12,.135,.10,ty+.055,.75],[-.18,.155,.115,ty+.05,.72],[-.02,.105,.10,ty+.02,.8],[.06,.07,.05,ty-.02,.9]],pg,20,22)
		round_plate(Vector3(0,ty+.166,-.24),.032,CHROME)
	# Seat
	var tail_z=zr-.06
	if st=="race":
		loft([[-.02,.07,.03,seat_y-.01,.8],[.10,.135,.04,seat_y-.015,.7],[.28,.12,.035,seat_y+.0,.7],[.32,.09,.03,seat_y+.02,.7]],LEATHER,12,16)
		loft([[.26,.09,.04,seat_y-.01,.7],[.40,.11,.055,seat_y+.055,.7],[tail_z,.085,.045,seat_y+.10,.7],[tail_z+.16,.025,.015,seat_y+.125,.8]],pg,16,18)
	elif st=="cafe" and o.has("cowl"):
		loft([[-.04,.09,.03,seat_y-.02,.7],[.12,.125,.045,seat_y-.02,.65],[.30,.12,.045,seat_y-.01,.65]],LEATHER,12,16)
		loft([[.28,.115,.055,seat_y+.01,.7],[.40,.115,.075,seat_y+.03,.75],[tail_z+.05,.05,.03,seat_y+.02,.8]],pg,14,18)
	elif st in ["bobber","chopper"]:
		loft([[-.06,.07,.02,seat_y-.02,.8],[.10,.155,.040,seat_y-.02,.8],[.26,.15,.055,seat_y+.02,.8],[.34,.06,.03,seat_y+.06,.8]],LEATHER,14,18)
		for f in [-1.,1.]: springs(Vector3(f*.07,seat_y-.03,.26),Vector3(f*.06,seat_y-.15,.27),.020)
	elif st=="trials": loft([[-.02,.05,.02,seat_y-.10,.8],[.20,.06,.02,seat_y-.12,.8],[zr,.055,.015,seat_y-.02,.8]],pg,10,14)
	elif st=="dirt": loft([[-.16,.055,.04,seat_y-.01,.7],[.10,.085,.05,seat_y-.02,.6],[.45,.075,.035,seat_y+.02,.6],[zr-.16,.06,.02,seat_y+.03,.7]],LEATHER,16,16)
	else:
		loft([[-.03,.09,.035,seat_y-.02,.7],[.12,.145,.05,seat_y-.02,.62],[.30,.13,.045,seat_y+.0,.62],[.36,.135,.055,seat_y+.035,.62],[zr-.10,.11,.045,seat_y+.045,.65],[zr+.0,.06,.025,seat_y+.04,.8]],LEATHER,20,18)
	# Rear end
	var ly=seat_y+.05
	var lz=zr+.12
	if st=="dirt" or st=="trials":
		loft([[.42,.075,.02,seat_y-.01,.6],[zr,.085,.018,seat_y+.02,.6],[zr+.30,.06,.010,seat_y+.06,.7]],pg,12,14)
		ly=seat_y+.03
		lz=zr+.17
	elif st=="race":
		for f in [-1.,1.]: rod(Vector3(f*.03,seat_y+.08,zr+.03),Vector3(f*.05,seat_y-.02,zr+.10),.009,BLACK,8)
		ly=seat_y+.10
		lz=zr+.09
	else:
		arc_guard(Vector3(0,o.rr,zr),o.rr+.045,o.wr+.045,-.75 if st!="bobber" else -.3,1.55 if st in ["cruiser","tourer","bobber","chopper"] else 1.15,pg if st!="cafe" else IRON)
		ly=o.rr+(o.rr+.05)*.72
		lz=zr+(o.rr+.05)*.72+.03
	for f in [-1.,1.]:
		if st not in ["dirt","trials","tracker"] or name1 in ["Enduro","Supermoto","Trail bike"]:
			rod(Vector3(0,ly-.01,lz-.02),Vector3(f*.13,ly-.01,lz-.01),.006,BLACK,6)
			ball(Vector3(f*.15,ly-.01,lz),Vector3(.055,.038,.045),AMBER,10,6)
	if name1 not in ["Yamaha YZ250F","Pit bike","Trials bike","Flat tracker"]:
		block(Vector3(0,ly,lz),Vector3(.13,.05,.04),[Color(.55,.01,.012,0),.1,.12,2.],.5)
		plate_at(Vector3(0,ly-.13,lz+.02),Vector3(-.35,0,0))
	# Exhausts
	var pm=IRON if st in ["dirt","race"] else CHROME
	match o.pipe:
		"dual":
			for y in [0.,.075]: silencer([crank+Vector3(.09,.16,-.14 if y>0 else .10),crank+Vector3(.17,.05,-.20 if y>0 else .02),crank+Vector3(.18,-.08+y,.02),crank+Vector3(.18,-.09+y,.22),Vector3(.18,o.rr-.04+y,zr+.20)],.040,CHROME)
		"high": silencer([crank+Vector3(.06,.20,-.17),crank+Vector3(.14,.06,-.26),crank+Vector3(.16,.14,.0),Vector3(.15,seat_y-.20,.22),Vector3(.14,seat_y-.06,zr+.08)],.048,ALLOY if st!="cafe" else CHROME)
		"short": silencer([crank+Vector3(.08,.16,-.20),crank+Vector3(.10,-.12,-.22),crank+Vector3(.12,-.15,.10),Vector3(.13,crank.y-.10,.24),Vector3(.17,crank.y+.05,.50)],.055,ALLOY)
		_: 
			for f in ([-1.,1.] if o.eng!=1 else [1.]): silencer([crank+Vector3(f*.07,.18,-.18),crank+Vector3(f*.13,.0,-.28),crank+Vector3(f*.15,-.10,-.10),Vector3(f*.16,crank.y-.10,.20),Vector3(f*.17,o.rr+.02,zr+.10)],.042,CHROME)
	# Bodywork
	if st=="race":
		for f in [-1.,1.]:
			loft([[head.z-.30,.010,.03,.93,.9,f*.11],[head.z-.16,.018,.10,.86,.9,f*.165],[head.z+.02,.020,.17,.76,.9,f*.185],[head.z+.20,.018,.12,.72,.9,f*.18],[-.02,.010,.05,.70,.9,f*.15]],pg,22,18)
			loft([[head.z+.00,.008,.04,.58,.9,f*.15],[head.z+.12,.016,.12,.50,.9,f*.168],[-.08,.016,.13,.42,.9,f*.165],[.16,.010,.05,.34,.9,f*.13]],[Color(.020,.021,.024,0),.1,.16],16,16)
			for j in 3: block(Vector3(f*.199,.76-j*.045,head.z+.10+j*.02),Vector3(.010,.014,.11),BLACK,.4,Basis(Vector3.RIGHT,-.4))
		loft([[head.z-.36,.03,.03,.93,.8],[head.z-.28,.13,.10,.95,.75],[head.z-.10,.17,.13,.98,.75],[head.z+.06,.16,.08,.98,.8]],pg,14,20)
		loft([[-.30,.03,.02,.27,.9],[-.15,.14,.06,.27,.8],[.20,.10,.05,.28,.8]],pg,12,16)
		loft([[head.z-.26,.09,.05,1.03,.8],[head.z-.14,.135,.12,1.08,.85],[head.z+.0,.12,.17,1.08,.9]],[Color(.02,.025,.03,.45),0.,.03,24.],12,18,fine,.15,PI-.15)
		for f in [-1.,1.]:
			block(Vector3(f*.080,.945,head.z-.285),Vector3(.12,.035,.05),LAMP,.6,Basis.from_euler(Vector3(0,f*-.55,f*.25)))
			mirror_on(Vector3(f*.15,1.04,head.z-.16),Vector3(f*.30,1.12,head.z-.12),BLACK)
	if st in ["adventure"]:
		loft([[head.z-.34,.03,.02,.86,.8],[head.z-.18,.09,.05,.90,.8],[head.z,.10,.08,.92,.8]],pg,10,16)
		for f in [-1.,1.]:
			loft([[head.z-.10,.015,.06,.88,.8,f*.15],[head.z+.12,.02,.15,.82,.8,f*.19],[.0,.012,.06,.80,.8,f*.14]],pg,12,14)
			pipe([Vector3(f*.12,.75,head.z+.05),Vector3(f*.27,.68,-.20),Vector3(f*.24,.35,-.16),Vector3(f*.12,.30,-.10)],.013,CHROME,8)
			block(Vector3(f*.08,1.0,head.z-.22),Vector3(.11,.07,.06),LAMP,.5)
	if o.get("bags",0)>=2:
		for f in [-1.,1.]:
			if st=="tourer": loft([[zr-.32,.06,.10,.52,.7,f*.27],[zr-.12,.10,.15,.53,.65,f*.28],[zr+.18,.09,.13,.53,.65,f*.28],[zr+.30,.03,.05,.54,.8,f*.27]],pg,14,18)
			else:
				block(Vector3(f*.31,.62,zr-.02),Vector3(.21,.33,.42),ALLOY if st=="adventure" else pg,.25)
				for x in [-.12,.12]: block(Vector3(f*.418,.64,zr-.02+x),Vector3(.008,.30,.03),IRON,.3)
	if o.get("bags",0)==3:
		block(Vector3(0,seat_y+.23,zr+.10),Vector3(.42,.27,.34),ALLOY,.25)
		for x in [-.12,.12]: pipe([Vector3(x,seat_y+.02,zr-.14),Vector3(x,seat_y+.085,zr-.05),Vector3(x,seat_y+.085,zr+.28)],.010,IRON,8)
	if st=="tourer": loft([[zr-.02,.12,.10,seat_y+.19,.6],[zr+.05,.10,.09,seat_y+.20,.7]],LEATHER,4,16)
	if o.has("box"):
		block(Vector3(0,seat_y+.31,zr+.03),Vector3(.50,.46,.48),pg,.12)
		for x in [-.12,.12]: pipe([Vector3(x,seat_y+.0,zr-.14),Vector3(x,seat_y+.07,zr-.08),Vector3(x,seat_y+.07,zr+.24)],.011,IRON,8)
		block(Vector3(0,seat_y+.535,zr+.03),Vector3(.53,.03,.51),IRON,.3)
		block(Vector3(0,seat_y+.30,zr+.275),Vector3(.30,.05,.005),[Color(.85,.85,.82,0),0.,.3],.3)
	if o.has("rack"): 
		for x in [-.08,0.,.08]: rod(Vector3(x,seat_y+.07,zr-.12),Vector3(x,seat_y+.07,zr+.20),.008,IRON,6)
	done()
	# Steering half, built round the front wheel's centre
	begin()
	var h=head-Vector3(0,o.rf,zf)
	var rake=(h.z)/(h.y)
	var top1=h+Vector3(0,.10,.10*rake)
	for f in [-1.,1.]:
		var x=f*(o.wf*.5+.045)
		var bot=Vector3(x,0,-.02)
		var up1=Vector3(x,top1.y,top1.z-.02)
		if st=="race" or st=="dirt" or st=="trials" or st=="adventure":
			rod(bot,bot.lerp(up1,.42),.019,CHROME if st!="race" else ALLOY,12)
			rod(bot.lerp(up1,.36),up1,.027,[Color(.60,.42,.10,0),.8,.25] if st in ["race","dirt"] else IRON,14)
			if st=="dirt": block(bot.lerp(up1,.2)+Vector3(0,0,-.03),Vector3(.045,.24,.02),pg,.5,Basis(Vector3.RIGHT,atan(rake)))
		else:
			rod(bot,bot.lerp(up1,.40),.027,ALLOY,14)
			rod(bot.lerp(up1,.36),up1,.019,CHROME,12)
			if st in ["cruiser","tourer"]: rod(bot.lerp(up1,.40),up1,.032,CHROME,14)
	for t in [.80,.98]: block(Vector3(0,lerpf(0.,top1.y,t),lerpf(-.02,top1.z-.02,t)),Vector3(.20,.03,.07),ALLOY,.5,Basis(Vector3.RIGHT,atan(rake)))
	var hy={"race":.96,"cafe":.99,"chopper":1.20,"cruiser":1.04,"tourer":1.08,"bobber":1.0}.get(st,1.08)-o.rf
	if name1=="Pit bike": hy=.98-o.rf
	var bz=-.52-zf
	if st in ["cruiser","tourer","bobber"]: bz=-.40-zf
	if st=="chopper": bz=-.34-zf
	if name1=="Pit bike": bz=-.40-zf
	var wide1={"race":.30,"cafe":.31,"trials":.38,"chopper":.34}.get(st,.38)
	for f in [-1.,1.]:
		pipe([Vector3(f*.05,top1.y+.0,top1.z-.02),Vector3(f*(.09 if st!="chopper" else .16),lerpf(top1.y,hy,.92),lerpf(top1.z,bz,.55)-.02),Vector3(f*wide1*.62,hy,bz-.03),Vector3(f*wide1,hy-.012,bz+.05)],.0115,CHROME if st not in ["dirt","race"] else IRON,8)
		var g0=Vector3(f*(wide1-.115),hy-.008,bz+.012)
		var g1=Vector3(f*(wide1+.01),hy-.012,bz+.055)
		rod(g0,g1,.018,BLACK,10)
		rod(g0+Vector3(0,0,-.055),g1+Vector3(0,0,-.055),.006,ALLOY,6)
		rod(g0+Vector3(0,0,-.055),g0+Vector3(-f*.03,0,.0),.008,IRON,6)
		if o.has("guards") or st=="dirt" and name1!="Pit bike": loft([[bz-.09,.09,.045,hy,.8,f*(wide1-.04)],[bz-.04,.11,.055,hy,.8,f*(wide1-.03)]],pg,3,14)
		if st not in ["race","dirt","trials","tracker"]:
			if st=="cafe": mirror_on(Vector3(f*(wide1+.01),hy,bz+.05),Vector3(f*(wide1+.08),hy-.03,bz+.0),CHROME)
			else: mirror_on(Vector3(f*(wide1-.13),hy,bz),Vector3(f*(wide1-.06),hy+.17,bz-.03),CHROME if st in ["cruiser","chopper","bobber","tourer"] else BLACK)
	# Clocks, lamp, guard
	if st!="trials" and fine:
		for x in ([0.] if o.eng==1 or st in ["chopper","bobber"] else [-.05,.05]):
			round_light_dial(Vector3(x,top1.y+.055,top1.z-.07),.040)
	var lp=Vector3(0,top1.y-.06,top1.z-.17)
	match o.lamp:
		"round":
			round_light(lp,.088 if st not in ["chopper","bobber"] else .070,false,CHROME if st not in ["naked"] else IRON)
			for f in [-1.,1.]: 
				rod(lp+Vector3(f*.07,0,.06),lp+Vector3(f*.17,-.03,.06),.007,IRON,6)
				ball(lp+Vector3(f*.18,-.03,.05),Vector3(.05,.05,.06),AMBER,10,8)
		"mask":
			loft([[lp.z-.05,.05,.09,lp.y,.8],[lp.z-.01,.105,.135,lp.y+.01,.75],[lp.z+.05,.095,.12,lp.y+.03,.8]],pg,8,18)
			block(lp+Vector3(0,-.01,-.052),Vector3(.12,.075,.02),LAMP,.6)
	if o.has("number"):
		loft([[lp.z-.0,.08,.10,lp.y+.03,.55],[lp.z+.025,.10,.12,lp.y+.03,.55]],PALE,2,18)
	if o.has("screen") and st!="race":
		loft([[lp.z-.06,.10,.05,lp.y+.17,.8],[lp.z+.04,.19,.20,lp.y+.20,.85],[lp.z+.11,.18,.29,lp.y+.20,.9]],[Color(.03,.035,.04,.35),0.,.03,24.],10,18,fine,.10,PI-.10)
		if st=="tourer":
			loft([[lp.z-.03,.10,.06,lp.y+.02,.8],[lp.z+.02,.26,.15,lp.y+.02,.75],[lp.z+.12,.30,.12,lp.y+.03,.8]],pg,10,22)
			round_light(lp+Vector3(0,.01,-.045),.088)
	if st in ["dirt","adventure"]:
		loft([[-.34,.045,.008,.40+o.rf*.15,.6],[-.12,.07,.014,.44+o.rf*.15,.6],[.20,.055,.010,.44+o.rf*.15,.6]],pg,12,14)
	else: arc_guard(Vector3.ZERO,o.rf+.035,o.wf+.035,-1.05 if st in ["cruiser","tourer"] else -.75,1.25 if st in ["cruiser","tourer"] else .65,pg if st not in ["chopper"] else CHROME)
	for f in ([-1.,1.] if st=="race" else [1.]): block(Vector3(f*.062,.06,.115),Vector3(.045,.085,.05),[Color(.55,.03,.02,0),.1,.3] if st=="race" else IRON,.4,Basis(Vector3.RIGHT,.4))
	done("front")
	out.wheels=[[zf,0.,o.rf,moto_wheel(o.rf,o.wf,o,false),true],[zr,0.,o.rr,moto_wheel(o.rr,o.wr,o,true),false]]
	out.hip=Vector3(0,seat_y+.10,.12)
	out.reach=Vector3(wide1-.05,hy+o.rf,bz+zf+.03)
func round_plate(c,r,mat):
	var rows=[]
	var n=20 if fine else 8
	for k in [[.001,.012],[r*.85,.011],[r,.004],[r*1.02,-.01]]:
		var q=PackedVector3Array()
		for i in n+1: q.append(c+Vector3(cos(TAU*i/n)*k[0],k[1],sin(TAU*i/n)*k[0]))
		rows.append(q)
	grid(rows,mat,c-Vector3(0,.2,0))
func round_light_dial(c,r):
	rod(c,c+Vector3(0,.035,.025),r,CHROME,18)
	var up1=Vector3(0,.035,.025).normalized()
	rod(c+up1*.040,c+up1*.044,r*.9,[Color(.012,.013,.015,0),0.,.1],18)
	rod(c+up1*.046+Vector3(-.01,0,0),c+up1*.047+Vector3(r*.6,.0,-.01),.002,[Color(.9,.12,.04,0),0.,.3],4)
func mirror_on(a,b,mat):
	rod(a,b,.006,mat,6)
	ball(b+Vector3(0,.02,0),Vector3(.115,.075,.032),mat,14,8,.8)
	ball(b+Vector3(0,.02,.010),Vector3(.098,.060,.026),CHROME,14,8,.8)
func scooter(name1):
	var o=SCOOT[name1]
	var r=o.r
	var zf=-.64
	var zr=.62
	var moped=o.body=="moped"
	var classic=o.body=="classic"
	begin()
	# Rear body, seat, floor and leg shield
	if moped:
		loft([[-.10,.05,.05,.52,.8],[.10,.10,.10,.58,.8],[.40,.12,.09,.66,.75],[.78,.07,.05,.70,.8]],SKIN,16,18)
		loft([[-.46,.05,.06,.72,.8],[-.25,.055,.07,.55,.8],[.0,.06,.07,.46,.8],[.2,.06,.05,.46,.8]],SKIN,14,16)
	elif o.body=="slim":
		loft([[.12,.10,.12,.50,.7],[.30,.135,.13,.54,.65],[.62,.12,.09,.62,.65],[.84,.06,.03,.68,.8]],SKIN,16,18)
	else:
		loft([[.08,.12,.16,.46,.75],[.26,.17,.20,.50,.75 if classic else .65],[.55,.175,.17,.52,.85 if classic else .65],[.82,.10,.10,.57,.8],[.92,.03,.03,.60,.9]],SKIN,20,22)
		if classic:
			for f in [-1.,1.]:
				loft([[.18,.015,.05,.44,.9,f*.15],[.42,.075,.135,.44,.95,f*.165],[.70,.06,.11,.44,.95,f*.155],[.86,.01,.03,.47,.9,f*.13]],SKIN,18,18)
				for j in 5: block(Vector3(f*.243,.47-j*.018,.42),Vector3(.004,.006,.13),IRON,.3)
	loft([[.06,.10,.03,.735,.7],[.20,.15,.045,.75,.62],[.45,.14,.045,.765,.62],[.58,.13,.05,.79,.62],[.80,.09,.03,.79,.75]],LEATHER,16,18)
	if not moped:
		block(Vector3(0,.285,-.13),Vector3(.33,.045,.52),SKIN,.4)
		for x in [-.10,-.05,0.,.05,.10]: block(Vector3(x,.311,-.13),Vector3(.020,.008,.44),BLACK,.3)
		var rows=[]
		var n=12 if fine else 4
		for j in 7:
			var t=j/6.
			var q=PackedVector3Array()
			for i in n+1:
				var x=i/float(n)*2.-1.
				var w=lerpf(.20,.17,t)*(1. if t<.8 else lerpf(1.,.6,(t-.8)/.2))
				q.append(Vector3(x*w,lerpf(.27,.88,t),-.42-.06*sin(t*2.2)+.07*x*x))
			rows.append(q)
		grid(rows,SKIN,Vector3(0,.5,3.))
		var back=[]
		for q in rows:
			var b=PackedVector3Array()
			for p in q: b.append(p+Vector3(0,0,.03))
			back.append(b)
		grid(back,BLACK,Vector3(0,.5,-3.))
		if classic:
			for f in [-1.,1.]: pipe([Vector3(f*.20,.28,-.36),Vector3(f*.202,.45,-.375),Vector3(f*.19,.66,-.385),Vector3(f*.10,.88,-.40)],.007,CHROME,6)
	else:
		for f in [-1.,1.]: loft([[-.50,.008,.14,.55,.8,f*.15],[-.40,.010,.24,.50,.8,f*.17],[-.33,.006,.16,.46,.8,f*.17]],PALE,6,16)
		motor(Vector3(0,.32,.0),1)
	pipe([Vector3(0,.86,-.43),Vector3(0,.60,-.46),Vector3(0,.30,-.30)],.03,IRON,10)
	# Engine and exhaust
	if o.body!="slim":
		block(Vector3(-.12,.26,.52),Vector3(.10,.15,.40),IRON,.5)
		silencer([Vector3(.08,.30,.30),Vector3(.12,.20,.42),Vector3(.15,.25,.52),Vector3(.16,.30,.86)],.05,CHROME if classic else IRON)
	else: disc(Vector3(-.075,r,zr),.10,.03,ALLOY)
	for f in [-1.,1.]: 
		springs(Vector3(f*.115,.52,.60),Vector3(f*.115,.26,.64),.022)
		rod(Vector3(f*.02,.66,.92),Vector3(f*.13,.65,.90),.006,IRON,6)
		ball(Vector3(f*.14,.65,.90),Vector3(.055,.04,.05),AMBER,10,8)
	arc_guard(Vector3(0,r,zr),r+.05,.15,-.4,1.4,IRON)
	block(Vector3(0,.64,.905),Vector3(.13,.06,.05),[Color(.55,.01,.012,0),.1,.12,2.],.5)
	plate_at(Vector3(0,.49,.93),Vector3(-.2,0,0))
	if o.get("box",0):
		var big=1.12 if o.box==2 else 1.
		block(Vector3(0,.82+.25*big,.78),Vector3(.50,.50,.48)*big,SKIN if o.box==1 else PALE,.12)
		block(Vector3(0,.82+.505*big,.78),Vector3(.53,.03,.51)*big,IRON,.3)
		if o.box==2: 
			block(Vector3(0,.82+.25*big,.78),Vector3(.505,.10,.485)*big,SKIN,.10)
			block(Vector3(0,.70,-.60),Vector3(.40,.26,.26),IRON,.15)
		rod(Vector3(-.12,.80,.70),Vector3(-.12,.80,.95),.012,IRON,6)
		rod(Vector3(.12,.80,.70),Vector3(.12,.80,.95),.012,IRON,6)
	elif classic: 
		for x in [-.09,0.,.09]: rod(Vector3(x,.80,.80),Vector3(x,.80,1.02),.008,CHROME,6)
	done()
	begin()
	# Steering half
	var hy=1.00-r
	var hz=.10
	if classic or o.body in ["modern","moped"]:
		loft([[hz-.10,.05,.05,hy-.03,.8],[hz-.02,.11,.075,hy-.02,.8],[hz+.10,.07,.04,hy-.01,.8]],SKIN,12,18)
	for f in [-1.,1.]:
		rod(Vector3(f*.04,hy-.01,hz+.02),Vector3(f*.33,hy+.02,hz+.05),.013,CHROME if classic else SKIN,8)
		rod(Vector3(f*.23,hy+.012,hz+.04),Vector3(f*.345,hy+.022,hz+.055),.019,BLACK,10)
		rod(Vector3(f*.21,hy+.012,hz-.01),Vector3(f*.34,hy+.022,hz+.0),.006,ALLOY,6)
		mirror_on(Vector3(f*.20,hy+.01,hz+.03),Vector3(f*.28,hy+.20,hz+.02),CHROME if classic else BLACK)
		rod(Vector3(f*.075,0,.0),Vector3(f*.055,.42,.12),.020,ALLOY if not classic else SKIN,10)
	rod(Vector3(0,.40,.11),Vector3(0,hy-.03,hz+.03),.028,IRON,12)
	if o.lamp=="head": round_light(Vector3(0,hy-.01,hz-.105),.070 if not classic else .078)
	else: 
		block(Vector3(0,hy-.02,hz-.0),Vector3(.10,.05,.10),IRON,.5)
		block(Vector3(0,hy-.30,.13),Vector3(.20 if o.lamp=="apron" else .24,.09 if o.lamp=="apron" else .03,.05),LAMP,.6)
	if fine: round_light_dial(Vector3(0,hy+.04,hz+.03),.045)
	arc_guard(Vector3.ZERO,r+.04,.15,-1.3,1.0,SKIN)
	done("front")
	var w={"rim":"wire" if moped else "cast","style":"naked" if not classic else "cruiser","scoot":1}
	out.wheels=[[zf,0.,r,moto_wheel(r,.10,w,false),true],[zr,0.,r,moto_wheel(r,.11,w,true),false]]
	out.hip=Vector3(0,.88,.24)
	out.reach=Vector3(.29,hy+r+.02,hz+zf+.05)
func fat_wheel(r,w,f,mat=ALLOY,bead=false):
	# A wide off-road wheel, facing outwards on one side.
	begin()
	var rr=tread(r,w,1)
	var n=30 if fine else 10
	var h=w*.5*f
	grid(lathe(Vector3.ZERO,[Vector2(h*.80,rr*1.04),Vector2(h*.92,rr*1.0),Vector2(h*.85,rr*.94),Vector2(h*.25,rr*.86)],mat,n),mat,Vector3(-h*9.,0,0))
	grid(lathe(Vector3.ZERO,[Vector2(h*.28,rr*.88),Vector2(h*.42,rr*.55),Vector2(h*.52,rr*.30),Vector2(h*.52,.001)],mat,n),mat,Vector3(-h*9.,0,0))
	grid(lathe(Vector3.ZERO,[Vector2(-h*.85,rr*1.02),Vector2(-h*.2,rr*.8),Vector2(-h*.2,.001)],BLACK,n),BLACK,Vector3(h*9.,0,0))
	for k in (8 if fine else 0):
		var a=TAU*k/8.
		rod(Vector3(h*.33,cos(a)*rr*.70,sin(a)*rr*.70),Vector3(h*.365,cos(a)*rr*.70,sin(a)*rr*.70),rr*.11,BLACK,12)
	for k in (16 if bead and fine else 0):
		var a=TAU*k/16.
		rod(Vector3(h*.88,cos(a)*rr*.97,sin(a)*rr*.97),Vector3(h*.99,cos(a)*rr*.97,sin(a)*rr*.97),.008,CHROME,6)
	rod(Vector3(h*.4,0,0),Vector3(h*.78,0,0),rr*.20,IRON,14)
	for k in (4 if fine else 0): rod(Vector3(h*.50,cos(TAU*k/4.)*rr*.32,sin(TAU*k/4.)*rr*.32),Vector3(h*.62,cos(TAU*k/4.)*rr*.32,sin(TAU*k/4.)*rr*.32),.009,CHROME,6)
	return finish(false)
func four(zf,zr,xf,xr,rf,rr,wf,wr,mat=ALLOY,bead=false):
	out.wheels=[]
	for i in 2:
		for f in [-1.,1.]: out.wheels.append([[zf,zr][i],f*[xf,xr][i],[rf,rr][i],fat_wheel([rf,rr][i],[wf,wr][i],f,mat,bead),i==0])
func arms(zf,zr,xf,xr,rf,rr,y=.42):
	for i in 2:
		var z=[zf,zr][i]
		var x=[xf,xr][i]
		var r=[rf,rr][i]
		for f in [-1.,1.]:
			for dy in [-.05,.06]:
				rod(Vector3(f*.17,y-.06+dy,z-.14),Vector3(f*(x-.10),r+dy,z),.014,IRON,8)
				rod(Vector3(f*.17,y-.06+dy,z+.14),Vector3(f*(x-.10),r+dy,z),.014,IRON,8)
			rod(Vector3(f*.15,y-.04,z),Vector3(f*(x-.06),r,z),.018,STEEL,8)
			springs(Vector3(f*.20,y+.30,z+(.06 if i==0 else -.06)),Vector3(f*(x-.16),r+.02,z),.036)
func quad(name1):
	var o=QUAD[name1]
	var zf=-o.wb*.5
	var zr=o.wb*.5
	var race=o.has("race")
	begin()
	motor(Vector3(0,.44,.0),1,IRON)
	for f in [-1.,1.]:
		pipe([Vector3(f*.15,.36,zf-.12),Vector3(f*.17,.34,-.2),Vector3(f*.17,.34,.25),Vector3(f*.14,.55,zr+.15)],.018,IRON,8)
		pipe([Vector3(f*.12,.60,zf-.14),Vector3(f*.12,.66,-.2),Vector3(f*.12,.62,.30),Vector3(f*.14,.55,zr+.15)],.018,IRON,8)
		block(Vector3(f*.30,.33,.02),Vector3(.20,.025,.50),IRON,.3)
		# Mudguards that flow out of the body
		arc_guard(Vector3(f*(o.track-.08),o.r,zf),o.r+(.10 if not race else .07),.40,-1.2,1.05,SKIN)
		arc_guard(Vector3(f*(o.track-.08),o.r,zr),o.r+(.10 if not race else .07),.42,-1.1,1.2,SKIN)
		loft([[zf-.1,.03,.05,.74,.8,f*.16],[zf+.15,.10,.06,.76,.75,f*.19],[-.1,.05,.09,.66,.8,f*.17]],SKIN,12,16)
		loft([[.18,.03,.05,.70,.8,f*.16],[zr-.10,.10,.05,.76,.75,f*.19],[zr+.18,.05,.04,.74,.8,f*.17]],SKIN,12,16)
	arms(zf,zr,o.track,o.track,o.r,o.r,.46)
	loft([[zf-.30,.06,.05,.66,.7],[zf-.12,.14,.09,.74,.65],[-.28,.16,.09,.80,.7],[-.05,.09,.05,.78,.8]],SKIN,18,20)
	loft([[-.14,.10,.04,.80,.7],[.05,.13,.055,.80,.6],[.38,.15,.055,.82,.6],[zr+.05,.12,.04,.82,.7]],LEATHER,16,18)
	for f in [-1.,1.]:
		if race: block(Vector3(f*.07,.72,zf-.30),Vector3(.09,.05,.05),LAMP,.6)
		else: round_light(Vector3(f*.17,.72,zf-.24),.060,false,IRON)
		block(Vector3(f*.17,.72,zr+.22),Vector3(.09,.045,.04),[Color(.55,.01,.012,0),.1,.12,2.],.5)
	pipe([Vector3(-.20,.42,zf-.36),Vector3(-.20,.62,zf-.38),Vector3(.20,.62,zf-.38),Vector3(.20,.42,zf-.36),Vector3(-.20,.42,zf-.36)],.017,IRON if not race else ALLOY,8)
	for f in [-1.,1.]: rod(Vector3(f*.16,.45,zf-.36),Vector3(f*.15,.42,zf-.08),.015,IRON,8)
	silencer([Vector3(.08,.62,-.14),Vector3(.19,.52,-.05),Vector3(.18,.56,.25),Vector3(.17,.62,.34),Vector3(.17,.66,zr+.16)],.05,ALLOY)
	if o.has("racks"):
		for g in [[zf-.24,zf+.16,.90],[zr-.12,zr+.32,.92]]:
			if o.has("bed") and g[0]>0: continue
			for x in 6: rod(Vector3(-.34+x*.136,g[2],g[0]),Vector3(-.34+x*.136,g[2],g[1]),.008,IRON,6)
			for z in [g[0],(g[0]+g[1])*.5,g[1]]: rod(Vector3(-.36,g[2],z),Vector3(.36,g[2],z),.010,IRON,6)
			for f in [-1.,1.]: rod(Vector3(f*.20,g[2],(g[0]+g[1])*.5),Vector3(f*.17,.74,(g[0]+g[1])*.5),.010,IRON,6)
	if o.has("box"): block(Vector3(0,1.06,zr+.10),Vector3(.62,.26,.38),IRON,.2)
	if o.has("bed"):
		tub(Vector3(0,.88,zr+.20),Vector3(.86,.26,.66),SKIN)
	if o.has("winch"):
		rod(Vector3(-.10,.40,zf-.38),Vector3(.10,.40,zf-.38),.038,STEEL,14)
	done()
	begin()
	var bar=Vector3(0,1.06-o.r,.18)
	rod(Vector3(0,.40,.10),bar+Vector3(0,-.02,.02),.022,IRON,10)
	for f in [-1.,1.]:
		pipe([bar,bar+Vector3(f*.12,.02,.0),bar+Vector3(f*.36,.02,.06)],.012,CHROME,8)
		rod(bar+Vector3(f*.25,.02,.03),bar+Vector3(f*.37,.02,.062),.018,BLACK,10)
		rod(bar+Vector3(f*.23,.02,-.02),bar+Vector3(f*.36,.02,.01),.006,ALLOY,6)
	loft([[bar.z-.09,.05,.03,bar.y+.02,.7],[bar.z,.08,.045,bar.y+.02,.7],[bar.z+.06,.05,.02,bar.y+.02,.7]],SKIN if race else IRON,8,16)
	done("front")
	four(zf,zr,o.track,o.track,o.r,o.r,.19,.23,ALLOY if race else IRON,race)
	out.hip=Vector3(0,.92,.14)
	out.reach=Vector3(.31,1.08,zf+.22)
func tub(c,size1,mat):
	# An open box with thick walls.
	var h=size1*.5
	block(c-Vector3(0,h.y-.02,0),Vector3(size1.x,.04,size1.z),mat,.2)
	for f in [-1.,1.]:
		block(c+Vector3(f*(h.x-.02),0,0),Vector3(.04,size1.y,size1.z),mat,.3)
		block(c+Vector3(0,0,f*(h.z-.02)),Vector3(size1.x,size1.y,.04),mat,.3)
		block(c+Vector3(f*(h.x-.01),h.y,0),Vector3(.06,.035,size1.z+.02),mat,.4)
		block(c+Vector3(0,h.y,f*(h.z-.01)),Vector3(size1.x,.035,.06),mat,.4)
func buggy(name1):
	var o=BUGGY[name1]
	var zf=-o.wb*.52
	var zr=o.wb*.48
	var form=o.form
	var t=o.track
	begin()
	var lift=.62 if form=="crawler" else (.40 if form!="rail" else .34)
	var top1=lift+(1.28 if form!="rail" else 1.08)
	var tube=SKIN if form in ["rail","desert","crawler"] else IRON
	var R=.026 if form!="crawler" else .032
	var eye_z=.10 if form!="rail" else .02
	if o.has("four"): eye_z=-.35
	var w=.58 if form!="utv" else .62
	var a_z=eye_z-.62
	var b_z=eye_z+.46
	var tail=zr+.30 if form!="rail" else zr+.12
	# Cage
	for f in [-1.,1.]:
		pipe([Vector3(f*.26,lift+.06,zf-.30),Vector3(f*w*.9,lift,a_z-.05),Vector3(f*w,lift,eye_z),Vector3(f*w,lift+.02,b_z+.10),Vector3(f*.34,lift+.10,tail)],R,tube,10)
		pipe([Vector3(f*.24,lift+.30,zf-.24),Vector3(f*w*.88,lift+.50,a_z-.08),Vector3(f*w*.80,top1-.04,a_z+.40),Vector3(f*w*.80,top1,eye_z+.10),Vector3(f*w*.80,top1-.02,b_z),Vector3(f*w,lift+.02,b_z+.08)],R,tube,10)
		pipe([Vector3(f*w*.80,top1-.02,b_z),Vector3(f*.42,lift+.62,b_z+.62),Vector3(f*.34,lift+.14,tail)],R,tube,10)
		rod(Vector3(f*w*.88,lift+.50,a_z-.08),Vector3(f*w,lift,a_z+.02),R,tube,10)
		if form!="utv" or not o.has("doors"): rod(Vector3(f*w*.88,lift+.50,a_z-.08),Vector3(f*w,lift+.42,b_z+.02),R*.9,tube,10)
		if o.has("four"):
			pipe([Vector3(f*w*.80,top1-.02,b_z),Vector3(f*w*.80,top1-.02,b_z+.85),Vector3(f*w,lift+.02,b_z+.92)],R,tube,10)
	for p in [[top1-.04,a_z+.40,.80],[top1-.02,b_z,.80],[lift+.50,a_z-.08,.88],[lift+.62,b_z+.05,.92]]: rod(Vector3(-w*p[2],p[0],p[1]),Vector3(w*p[2],p[0],p[1]),R,tube,10)
	rod(Vector3(-w*.8,top1-.02,b_z),Vector3(w*.92,lift+.62,b_z+.05),R*.8,tube,8)
	# Floor, dash, seats, wheel
	block(Vector3(0,lift-.01,(a_z+b_z)*.5),Vector3(w*2.,.02,b_z-a_z+.4),IRON,.2)
	block(Vector3(0,lift+.44,a_z-.02),Vector3(w*1.66,.14,.10),TRIM,.4)
	var rows1=[0.] if not o.has("four") else [0.,.86]
	for z in rows1:
		for f in [-1.,1.]:
			chair(Vector3(f*.28,lift+.26,eye_z+.10+z),.46,.62)
			for x in [-.07,.07]: block(Vector3(f*.28+x,lift+.62,eye_z+.265+z),Vector3(.035,.44,.012),[Color(.55,.03,.02,0),0.,.7],.2)
	var ctr=Vector3(-.28,lift+.58,eye_z-.34)
	var ring1=[]
	for j in 25:
		var a=TAU*j/24.
		var q=PackedVector3Array()
		for i in 7:
			var b=TAU*i/6.
			var rad=.155+.015*cos(b)
			q.append(ctr+Vector3(sin(a)*rad,cos(a)*rad*.88,cos(a)*rad*-.45+.015*sin(b)))
		ring1.append(q)
	grid(ring1,BLACK,ctr)
	for g in [0.,PI,-PI*.5]: rod(ctr,ctr+Vector3(cos(g)*.15,sin(g)*.13,sin(g)*-.07),.010,ALLOY,6)
	rod(ctr,Vector3(-.28,lift+.42,a_z),.018,IRON,8)
	for x in [-.36,-.20,.10]: round_light_dial(Vector3(x,lift+.50,a_z+.01),.040)
	# Skin panels
	match form:
		"utv":
			loft([[zf-.40,.30,.10,lift+.20,.6],[zf-.20,.46,.18,lift+.26,.55],[zf+.25,.56,.17,lift+.38,.55],[a_z-.02,.60,.13,lift+.45,.6]],SKIN,20,24)
			for f in [-1.,1.]:
				arc_guard(Vector3(f*t,o.rf,zf),o.rf+.09,.32,-1.15,1.1,SKIN)
				arc_guard(Vector3(f*t,o.r,zr),o.r+.09,.34,-1.1,1.15,SKIN)
				block(Vector3(f*.28,lift+.30,zf-.40),Vector3(.20,.075,.06),LAMP,.6)
				if o.has("doors"): 
					block(Vector3(f*(w+.02),lift+.24,(a_z+b_z)*.5+.02),Vector3(.035,.42,b_z-a_z-.06),SKIN,.4)
					block(Vector3(f*(w+.04),lift+.30,(a_z+b_z)*.5+.02),Vector3(.01,.10,b_z-a_z-.30),BLACK,.4)
			style=1.
			patch=Vector2(.5,.2)
			block(Vector3(0,lift+.18,zf-.405),Vector3(.32,.13,.03),[Color(.030,.031,.034,0),.3,.45,12.],.2)
			patch=Vector2.ONE
			style=0.
			var z0=b_z+.16+(.86 if o.has("four") else 0.)
			if o.has("bed"): tub(Vector3(0,lift+.52,z0+.42),Vector3(1.28,.34,.92),SKIN)
			else: tub(Vector3(0,lift+.48,z0+.28),Vector3(1.18,.20,.62),IRON)
			if o.has("roof"): block(Vector3(0,top1+.035,eye_z+(.02 if not o.has("four") else .45)),Vector3(w*1.9,.045,1.05 if not o.has("four") else 1.92),SKIN if not o.has("bed") else IRON,.5)
		"rail":
			loft([[zf-.38,.06,.06,lift+.14,.7],[zf-.10,.22,.13,lift+.18,.65],[a_z,.46,.20,lift+.22,.6]],SKIN,16,20)
			blade(Vector3(0,top1+.10,b_z+.42),1.25,.42,.04,-.20,SKIN)
			for f in [-1.,1.]: rod(Vector3(f*.45,top1-.02,b_z),Vector3(f*.45,top1+.09,b_z+.40),.014,IRON,8)
		"desert":
			loft([[zf-.42,.16,.08,lift+.20,.65],[zf-.10,.40,.17,lift+.26,.6],[a_z-.02,.56,.22,lift+.28,.6]],SKIN,18,22)
			for f in [-1.,1.]:
				block(Vector3(f*(w+.01),lift+.20,(a_z+b_z)*.5+.02),Vector3(.025,.36,b_z-a_z-.02),SKIN,.4)
				round_light(Vector3(f*.22,lift+.32,zf-.36),.080,false,IRON)
				loft([[b_z+.12,.02,.10,lift+.30,.7,f*.48],[zr-.15,.05,.14,lift+.36,.7,f*.52],[zr+.35,.02,.06,lift+.44,.8,f*.46]],SKIN,12,16)
			block(Vector3(0,top1+.03,eye_z+.02),Vector3(w*1.7,.03,.90),SKIN,.4)
			for x in [-.36,-.12,.12,.36]: round_light(Vector3(x,top1+.12,a_z+.42),.075,false,IRON)
		"crawler":
			loft([[zf-.12,.28,.16,lift+.44,.45],[zf+.20,.40,.19,lift+.47,.45],[a_z-.02,.52,.16,lift+.50,.45]],SKIN,16,22)
			style=2.
			patch=Vector2(.5,.3)
			block(Vector3(0,lift+.42,zf-.14),Vector3(.40,.24,.03),[Color(.030,.031,.034,0),.3,.45,12.],.2)
			patch=Vector2.ONE
			style=0.
			for f in [-1.,1.]:
				round_light(Vector3(f*.26,lift+.46,zf-.16),.070,false,IRON)
				rod(Vector3(f*w,lift-.02,a_z),Vector3(f*w,lift-.02,b_z+.1),.045,IRON,12)
			rod(Vector3(-.55,lift+.02,zf-.42),Vector3(.55,lift+.02,zf-.42),.06,IRON,14)
			rod(Vector3(-.12,lift+.10,zf-.40),Vector3(.12,lift+.10,zf-.40),.05,STEEL,14)
			for i in 2:
				var z=[zf,zr][i]
				rod(Vector3(-t+.12,o.r,z),Vector3(t-.12,o.r,z),.055,IRON,14)
				ball(Vector3(.12,o.r,z),Vector3(.30,.30,.30),IRON,14,10)
				for f in [-1.,1.]: springs(Vector3(f*.42,lift+.50,z*.92),Vector3(f*.55,o.r+.06,z),.050)
	if form!="crawler": arms(zf,zr,t,t,o.rf,o.r,lift+.10)
	# Engine in the open behind
	if form in ["rail","desert"]:
		motor(Vector3(0,lift+.18,zr-.12),4,ALLOY)
		for f in [-1.,1.]: silencer([Vector3(f*.16,lift+.30,zr-.15),Vector3(f*.28,lift+.24,zr+.0),Vector3(f*.24,lift+.42,zr+.12),Vector3(f*.20,lift+.60,zr+.18),Vector3(f*.18,lift+.72,zr+.50)],.055,CHROME)
	for f in [-1.,1.]: block(Vector3(f*.36,lift+(.34 if form!="utv" else .40),tail+(.03 if form!="utv" else .28+(.55 if o.has("four") else 0.))),Vector3(.09,.06,.04),[Color(.55,.01,.012,0),.1,.12,2.],.5)
	if o.has("spare"):
		var c=Vector3(0,lift+.74,b_z+.42)
		var n=26 if fine else 10
		var rows=[]
		patch=Vector2(2.4,.29)
		for k in [[.21,.10],[.36,.12],[.40,.07],[.40,-.07],[.36,-.12],[.21,-.10]]:
			var q=PackedVector3Array()
			for i in n+1: q.append(c+Vector3(cos(TAU*i/n)*k[0],k[1],sin(TAU*i/n)*k[0]))
			rows.append(q)
		grid(rows,RUBBER,c)
		round_plate(c+Vector3(0,.06,0),.22,ALLOY)
	if o.has("rack"):
		for x in 5: rod(Vector3(-.5+x*.25,top1+.10,eye_z-.3),Vector3(-.5+x*.25,top1+.10,eye_z+1.2),.011,IRON,6)
		for z in [eye_z-.3,eye_z+.45,eye_z+1.2]: rod(Vector3(-.52,top1+.10,z),Vector3(.52,top1+.10,z),.012,IRON,6)
	done()
	four(zf,zr,t,t,o.rf,o.r,.24 if form!="crawler" else .34,.30 if form!="crawler" else .34,ALLOY if form!="utv" else IRON,form!="utv")
	out.eye=Vector3(-.28,lift+.94,eye_z+.02)
	out.top=44. if form in ["rail","desert"] else (22. if form=="crawler" else 30.)
# Lorries: a cab shaped like the cars, on a ladder chassis, with the working part behind.
const MID={"base":"truck","L":3.35,"at":-3.2,"W":2.20,"H":2.45,"fo":.95,"wb":5.0,"r":.46,"low":.42,"hood":1.38,"cowl":1.62,"cz":-1.50,"g0":-1.16,"g1":.02,"back":.10,"deck":1.55,"belt":1.48,"seats":1,"doors":2,"rear":"van","tum":.09,"square":1,"top":36.,"lamp":"wide","grille":"wide","rim":"bus","bow":.10}
const OVER={"base":"truck","L":2.10,"at":-3.0,"W":2.08,"H":2.40,"fo":.98,"wb":4.1,"r":.42,"low":.40,"hood":1.24,"cowl":1.36,"cz":-2.84,"g0":-2.48,"g1":-1.0,"back":-.93,"deck":1.30,"belt":1.24,"seats":1,"doors":2,"rear":"van","tum":.08,"square":1,"top":36.,"lamp":"wide","grille":"slot","rim":"bus","bow":.08}
const HEAVY={"base":"truck","L":4.30,"at":-4.1,"W":2.36,"H":3.02,"fo":1.05,"wb":5.2,"r":.52,"low":.50,"hood":1.70,"cowl":1.98,"cz":-2.02,"g0":-1.66,"g1":.08,"back":.17,"deck":1.92,"belt":1.84,"seats":1,"doors":2,"rear":"van","tum":.06,"square":1,"top":38.,"lamp":"quad","grille":"vertical","rim":"bus","chrome":1,"bow":.12}
const LORRY={
	"Tow truck":["mid","wrecker",{}],"Light recovery truck":["over","slide",{"lamp":"led","wb":4.7}],
	"Box truck":["mid","box",{"lamp":"stack","grille":"bars"}],"Light box truck":["over","box",{"lamp":"round"}],
	"Flatbed truck":["mid","flat",{"lamp":"quad","grille":"vertical","chrome":1}],"Short flatbed":["over","flat",{"wb":3.3,"lamp":"tall"}],
	"Dump truck":["heavy","dump",{"H":2.86,"lamp":"wide","grille":"wide","chrome":0,"L":3.60,"g1":-.62,"back":-.53}],"Semi tractor":["heavy","fifth",{}],
	"18-wheeler box trailer":["heavy","van",{"lamp":"led","grille":"wide"}],"18-wheeler tanker":["heavy","tanker",{"lamp":"round","grille":"vertical"}]}
func tail_bar(z,w,y):
	block(Vector3(0,y,z),Vector3(w,.12,.10),IRON,.3)
	for f in [-1.,1.]:
		for k in 3:
			var c=Vector3(f*(w*.5-.12-k*.13),y,z)
			round_light(c+Vector3(0,0,.05),.048,true,BLACK)
	plate_at(Vector3(-.0,y+.02,z+.056),Vector3.ZERO)
func chassis(z0,z1,y=.80):
	for f in [-1.,1.]:
		block(Vector3(f*.42,y,(z0+z1)*.5),Vector3(.08,.24,z1-z0),IRON,.15)
	var z=z0+.4
	while z<z1:
		block(Vector3(0,y,z),Vector3(.80,.14,.07),IRON,.2)
		z+=.95
	rod(Vector3(0,y-.12,z0),Vector3(0,y-.16,z1-1.2),.055,IRON,12)
func axle(z,r,w,twin=true):
	rod(Vector3(-w*.5+.3,r,z),Vector3(w*.5-.3,r,z),.075,IRON,14)
	ball(Vector3(0,r,z),Vector3(.36,.38,.36),IRON,14,10)
	for f in [-1.,1.]:
		for k in 4: block(Vector3(f*.50,r+.10+k*.022,z),Vector3(.075,.016,1.1-k*.22),STEEL,.3)
		if twin: block(Vector3(f*(w*.5-.30),r-.05,z+r+.16),Vector3(.56,.52,.012),BLACK,.1)
func lamp_dot(p,mat=AMBER,r=.022): ball(p,Vector3(r*2.4,r*1.5,r*1.6) if absf(p.x)<.9 else Vector3(r*1.2,r*1.5,r*2.6),[mat[0],0.,.15,1. if false else (2. if mat!=AMBER else 0.)],8,6)
func crate(z0,z1,y0,y1,w):
	# A dry-freight body: skins, posts, rails, roller door, marker lamps.
	var c=Vector3(0,(y0+y1)*.5,(z0+z1)*.5)
	var h=y1-y0
	block(c,Vector3(w,h,z1-z0),PALE,.05)
	for f in [-1.,1.]:
		var z=z0+.30
		while z<z1-.1:
			block(Vector3(f*(w*.5+.004),c.y,z),Vector3(.010,h-.20,.045),PALE,.4)
			z+=.42
		block(Vector3(f*w*.5,y0+.06,c.z),Vector3(.035,.12,z1-z0+.02),ALLOY,.3)
		block(Vector3(f*w*.5,y1-.04,c.z),Vector3(.035,.08,z1-z0+.02),ALLOY,.4)
		for q in [z0+.02,z1-.02]: block(Vector3(f*(w*.5-.02),c.y,q),Vector3(.07,h,.07),ALLOY,.4)
		block(Vector3(f*(w*.5+.006),y0+h*.30,c.z),Vector3(.012,h*.16,z1-z0-.16),SKIN,.3)
		z=z0+.15
		while z<z1:
			lamp_dot(Vector3(f*(w*.5+.022),y0+.06,z))
			z+=1.55
		for x in 3: lamp_dot(Vector3(f*(.12+x*.40),y1-.05,z1+.02),TAIL)
	# Rear doors with lock rods
	for j in 9: block(Vector3(0,y0+.20+j*(h-.32)/8.,z1+.006),Vector3(w-.16,.012,.012),IRON,.3)
	block(Vector3(0,c.y,z1+.008),Vector3(.014,h-.2,.014),BLACK,.3)
	for x in [-.62,-.22,.22,.62]:
		rod(Vector3(x*w*.45,y0+.10,z1+.035),Vector3(x*w*.45,y1-.10,z1+.035),.014,STEEL,8)
		block(Vector3(x*w*.45+.06,y0+h*.36,z1+.035),Vector3(.16,.03,.02),STEEL,.3)
func lorry(name1):
	var row=LORRY[name1]
	var d={"mid":MID,"over":OVER,"heavy":HEAVY}[row[0]].duplicate(true)
	d.merge(row[2],true)
	kind=name1
	fresh()
	s=Shapes.spec(d,name1)
	fine=lower.get("fine",true)
	hull()
	cabin()
	shut_lines()
	cladding()
	nose()
	if fine: interior()
	var w=d.W
	var cab_end=s.z[1]
	# Roof markers, steps, sun visor
	for x in 5: ball(house(d.g0+.10,1.)+Vector3((x-2)*.30,.02,0),Vector3(.10,.045,.07),AMBER,8,6)
	if row[0]=="heavy":
		loft([[d.g0-.22,w*.40,.01,d.H-.13,.4],[d.g0+.05,w*.43,.012,d.H-.03,.4]],SKIN,4,14)
		for f in [-1.,1.]:
			rod(Vector3(f*(w*.5-.06),.8,cab_end+.10),Vector3(f*(w*.5-.06),d.H+.30,cab_end+.10),.075,STACK,20)
			rod(Vector3(f*(w*.5-.06),1.15,cab_end+.10),Vector3(f*(w*.5-.06),2.2,cab_end+.10),.105,STACK,20)
			rod(Vector3(f*(w*.5-.06),d.H+.28,cab_end+.10),Vector3(f*(w*.5-.06),d.H+.46,cab_end+.17),.074,STACK,20)
			rod(Vector3(f*(w*.5-.19),.66,-1.45),Vector3(f*(w*.5-.19),.66,cab_end-.12),.30,CHROME,26)
			for z in [-1.25,-.55]: rod(Vector3(f*(w*.5-.19),.66,z-.03),Vector3(f*(w*.5-.19),.66,z+.03),.312,IRON,26)
			rod(house(d.g0+.25,.72)*Vector3(f,1,1)+Vector3(0,.07,-.1),house(d.g0+.25,.72)*Vector3(f,1,1)+Vector3(0,.07,.45),.045,CHROME,14,.03)
	out.body=finish()
	# Working half
	fresh()
	fine=lower.get("fine",true)
	var ax=[[s.wheel[0],s.r[0],false]]
	var z1=4.9
	var zr=s.wheel[1]
	match row[1]:
		"box":
			chassis(cab_end-.4,z1-.1)
			crate(cab_end+.16,z1,1.02,3.15 if row[0]=="mid" else 2.95,2.24)
			axle(zr,s.r[1],w)
			tail_bar(z1-.04,2.0,.82)
			ax.append([zr,s.r[1],true])
		"flat":
			if name1=="Short flatbed": z1=3.4
			chassis(cab_end-.4,z1-.1)
			var a=cab_end+.18
			for x in 13: block(Vector3((x-6)*.172,1.075,(a+z1)*.5),Vector3(.160,.05,z1-a),WOOD,.2)
			for f in [-1.,1.]:
				block(Vector3(f*1.13,1.05,(a+z1)*.5),Vector3(.07,.14,z1-a+.02),SKIN,.3)
				var z=a+.3
				while z<z1:
					block(Vector3(f*1.18,1.05,z),Vector3(.05,.09,.10),IRON,.3)
					lamp_dot(Vector3(f*1.172,1.0,z+.3))
					z+=.72
				block(Vector3(f*.98,1.62,a+.05),Vector3(.09,1.1,.08),SKIN,.3)
			for j in 6: block(Vector3(0,1.25+j*.18,a+.05),Vector3(1.95,.055,.045),SKIN,.3)
			block(Vector3(0,1.05,z1),Vector3(2.32,.14,.07),SKIN,.3)
			axle(zr,s.r[1],w)
			tail_bar(z1-.02,1.9,.86)
			ax.append([zr,s.r[1],true])
		"wrecker","slide":
			z1=4.7
			chassis(cab_end-.4,z1-.2)
			var a=cab_end+.18
			if row[1]=="wrecker":
				# Toolbox body, boom, winch and wheel lift
				for f in [-1.,1.]:
					block(Vector3(f*.92,1.18,(a+z1)*.5-.05),Vector3(.44,.72,z1-a-.15),SKIN,.12)
					for k in 3: 
						var z=lerpf(a+.55,z1-.65,k/2.)
						if absf(z-zr)>s.r[1]+.35 or true: block(Vector3(f*1.143,1.30,z),Vector3(.014,.36,.86),SKIN,.4)
						block(Vector3(f*1.156,1.30,z+.30),Vector3(.014,.05,.10),CHROME,.4)
					arc_guard(Vector3(f*.95,s.r[1],zr),s.r[1]+.10,.44,-1.5,1.5,IRON)
				block(Vector3(0,1.14,(a+z1)*.5),Vector3(1.42,.08,z1-a-.2),STEEL,.2)
				for f in [-1.,1.]: rod(Vector3(f*.24,1.35,a+.6),Vector3(f*.10,2.75,z1+.15),.075,IRON,12)
				block(Vector3(0,1.42,a+.75),Vector3(.95,.42,.60),IRON,.2)
				rod(Vector3(-.32,1.72,a+.75),Vector3(.32,1.72,a+.75),.13,STEEL,20)
				disc(Vector3(0,2.75,z1+.15),.13,.07,STEEL,20)
				rod(Vector3(0,2.70,z1+.27),Vector3(0,1.52,z1+.27),.010,IRON,6)
				ball(Vector3(0,1.46,z1+.27),Vector3(.09,.15,.05),[Color(.75,.45,.03,0),.2,.4],10,8)
				pipe([Vector3(0,1.40,z1+.27),Vector3(.05,1.33,z1+.27),Vector3(.0,1.28,z1+.27),Vector3(-.05,1.33,z1+.27)],.013,STEEL,8)
				block(Vector3(0,.55,z1+.35),Vector3(.16,.14,1.1),IRON,.3)
				block(Vector3(0,.50,z1+.85),Vector3(1.5,.12,.14),IRON,.3)
			else:
				var b=Basis(Vector3.RIGHT,-.0)
				z1=5.1
				block(Vector3(0,1.10,(a+z1)*.5),Vector3(2.22,.09,z1-a),STEEL,.2)
				for x in 9: block(Vector3((x-4)*.25,1.155,(a+z1)*.5),Vector3(.02,.012,z1-a-.1),IRON,.2)
				for f in [-1.,1.]: 
					block(Vector3(f*1.10,1.17,(a+z1)*.5),Vector3(.05,.16,z1-a),SKIN,.3)
					block(Vector3(f*.85,.72,1.0),Vector3(.42,.42,.9),SKIN,.12)
				block(Vector3(0,1.55,a+.03),Vector3(2.1,.85,.05),IRON,.1)
				rod(Vector3(-.22,1.30,a+.3),Vector3(.22,1.30,a+.3),.11,STEEL,18)
				rod(Vector3(0,.80,zr+.5),Vector3(0,.98,zr-1.2),.06,CHROME,12)
			axle(zr,s.r[1],w)
			tail_bar(z1-.05,2.0,.80)
			# Light bar on the cab
			var y=d.H+.10
			block(Vector3(0,y-.05,d.g0+.55),Vector3(1.5,.03,.24),IRON,.3)
			for f in [-1.,0.,1.]: block(Vector3(f*.49,y+.01,d.g0+.55),Vector3(.46,.10,.25),[Color(1.,.45,.05,0),0.,.15,4.],.4)
			ax.append([zr,s.r[1],true])
		"dump":
			z1=4.7
			chassis(cab_end-.4,z1-.3)
			var a=cab_end+.30
			var y0=1.22
			var y1=2.62
			# Tub with leaning front, thick rails, ribs, floor and tailgate
			for f in [-1.,1.]:
				block(Vector3(f*1.14,(y0+y1)*.5,(a+z1)*.5),Vector3(.06,y1-y0,z1-a),SKIN,.2)
				block(Vector3(f*1.17,y1,(a+z1)*.5),Vector3(.15,.12,z1-a+.06),SKIN,.4)
				var z=a+.25
				while z<z1:
					block(Vector3(f*1.20,(y0+y1)*.5-.04,z),Vector3(.09,y1-y0-.06,.10),SKIN,.3)
					z+=.62
				rod(Vector3(f*.40,.95,z1-.45),Vector3(f*.40,1.15,z1-.45),.06,STEEL,12)
			block(Vector3(0,y0,(a+z1)*.5),Vector3(2.3,.10,z1-a),IRON,.2)
			block(Vector3(0,(y0+y1)*.5,a),Vector3(2.3,y1-y0,.07),SKIN,.2)
			block(Vector3(0,(y0+y1)*.5-.02,z1),Vector3(2.24,y1-y0-.06,.07),SKIN,.2)
			for x in [-.75,-.25,.25,.75]: block(Vector3(x,(y0+y1)*.5-.02,z1+.05),Vector3(.08,y1-y0-.10,.07),SKIN,.3)
			# Cab shield and hoist
			block(Vector3(0,y1+.34,a-.62),Vector3(2.2,.05,1.35),SKIN,.4)
			block(Vector3(0,y1+.16,a-.0),Vector3(2.3,.42,.07),SKIN,.2)
			rod(Vector3(0,.75,a+.10),Vector3(0,1.9,a-.14),.12,CHROME,18)
			# A load of gravel
			var rows=[]
			var n=22 if fine else 6
			for j in n+1:
				var q=PackedVector3Array()
				for i in n+1:
					var x=(i/float(n)-.5)*2.2
					var z=lerpf(a+.05,z1-.05,j/float(n))
					var hump=(1.-pow(absf(x)/1.15,2.))*(1.-pow(absf(z-(a+z1)*.5)/((z1-a)*.5),2.))
					q.append(Vector3(x,y1-.34+.42*hump+.045*sin(x*23.+z*17.)*sin(z*29.-x*11.),z))
				rows.append(q)
			grid(rows,[Color(.17,.155,.135,0),0.,.95,18.],Vector3(0,-9,0))
			for z in [2.05,3.35]:
				axle(z,.52,2.36)
				ax.append([z,.52,true])
			tail_bar(z1-.15,1.9,.88)
		_:
			# Tractor unit
			chassis(cab_end-.4,3.9 if row[1]=="fifth" else 3.7,.86)
			for z in [1.75,3.05]:
				axle(z,.52,2.4)
				ax.append([z,.52,true])
				for f in [-1.,1.]: arc_guard(Vector3(f*.92,.52,z),.62,.60,-.75,.75,IRON)
			disc_flat(Vector3(0,1.10,2.3),.50,.07,IRON)
			block(Vector3(0,1.02,2.3),Vector3(.9,.12,.7),IRON,.3)
			block(Vector3(0,1.02,cab_end+.55),Vector3(1.5,.03,.80),STEEL,.2)
			for k in 3: 
				var p=Vector3((k-1)*.16,1.72,cab_end+.03)
				pipe([p,p+Vector3(.02,-.38,.35),p+Vector3(.0,-.30,.9),Vector3((k-1)*.10,1.35,1.3)],.014,[[Color(.6,.03,.03,0),0.,.5],[Color(.03,.10,.55,0),0.,.5],BLACK][k],6)
			if row[1]=="fifth": tail_bar(3.95,1.7,.86)
			else:
				var a=1.05
				var e=10.9
				var yb=1.26
				for z in [8.35,9.65]:
					axle(z,.52,2.44)
					ax.append([z,.52,true])
				for f in [-1.,1.]:
					block(Vector3(f*.45,yb-.10,8.9),Vector3(.10,.22,3.4),IRON,.2)
					block(Vector3(f*.80,.62,4.6),Vector3(.12,1.1,.12),STEEL,.2)
					block(Vector3(f*.80,.10,4.6),Vector3(.28,.04,.28),STEEL,.3)
				rod(Vector3(-.8,.75,4.6),Vector3(.8,.75,4.6),.03,STEEL,8)
				if row[1]=="van":
					crate(a,e,yb,3.95,2.46)
					for f in [-1.,1.]: block(Vector3(f*1.18,.82,6.2),Vector3(.03,.72,2.7),PALE,.1)
				else:
					# Polished tank with bands, hatches, walkway and ladder
					var keys=[[a+.05,.30,.30,2.42,1.],[a+.16,.85,.85,2.42,1.],[a+.42,1.16,1.10,2.42,1.],[a+.75,1.21,1.15,2.42,1.],[e-.75,1.21,1.15,2.42,1.],[e-.42,1.16,1.10,2.42,1.],[e-.16,.85,.85,2.42,1.],[e-.05,.30,.30,2.42,1.]]
					loft(keys,[Color(.70,.71,.73,0),.92,.15],50,44)
					for k in 7: 
						var z=lerpf(a+.8,e-.8,k/6.)
						loft([[z-.05,1.215,1.155,2.42,1.],[z-.03,1.245,1.185,2.42,1.],[z+.03,1.245,1.185,2.42,1.],[z+.05,1.215,1.155,2.42,1.]],STEEL,3,44,false)
					for f in [-1.,1.]:
						loft([[a+.8,.012,.17,2.42,.6,f*1.215],[e-.8,.012,.17,2.42,.6,f*1.215]],SKIN,2,12)
						block(Vector3(f*.75,1.20,(a+e)*.5),Vector3(.10,.20,e-a-1.4),IRON,.2)
						rod(Vector3(f*.42,3.70,a+1.),Vector3(f*.42,3.70,e-1.),.016,STEEL,6)
						for k in 7: rod(Vector3(f*.42,3.52,lerpf(a+1.,e-1.,k/6.)),Vector3(f*.42,3.70,lerpf(a+1.,e-1.,k/6.)),.013,STEEL,6)
						rod(Vector3(f*.22,1.1,e+.05),Vector3(f*.22,3.62,e-.42),.018,STEEL,6)
					for k in 9: rod(Vector3(-.22,1.2+k*.27,e+.04-k*.052),Vector3(.22,1.2+k*.27,e+.04-k*.052),.013,STEEL,6)
					block(Vector3(0,3.585,(a+e)*.5),Vector3(.75,.03,e-a-1.8),STEEL,.3)
					for k in 3: 
						round_plate(Vector3(0,3.64,lerpf(a+1.9,e-1.9,k/2.)),.29,ALLOY)
						rod(Vector3(0,3.56,lerpf(a+1.9,e-1.9,k/2.)),Vector3(0,3.65,lerpf(a+1.9,e-1.9,k/2.)),.27,ALLOY,20)
					rod(Vector3(-1.0,1.05,6.0),Vector3(-1.0,1.05,8.0),.10,ALLOY,14)
					for f in [-1.,1.]: patch=Vector2.ONE
					# Warning diamond
					for f in [-1.,1.]: block(Vector3(f*1.222,2.42,7.9),Vector3(.012,.30,.30),[Color(.75,.10,.03,0),0.,.4],.1,Basis(Vector3.RIGHT,PI/4.))
				tail_bar(e-.05,2.2,.92)
	out.load=finish(false)
	out.wheels=[]
	for q in ax:
		for f in [-1.,1.]:
			fresh()
			fine=lower.get("fine",true)
			var wide1=.29
			wheel(Vector3.ZERO,q[1],f,wide1)
			if q[2]: wheel(Vector3(-f*.33,0,0),q[1],f,wide1)
			out.wheels.append([q[0],f*(w*.5-.01) if q[0]<zr+.01 or row[0]!="heavy" else f*1.20,q[1],finish(false),q[0]<0.])
	out.eye=Vector3(s.eye[0],s.eye[1],s.eye[2])
	out.top=d.top
	out.spec=s
func disc_flat(c,r,t,mat):
	rod(c-Vector3(0,t*.5,0),c+Vector3(0,t*.5,0),r,mat,28)
func plate_hull(points,w0,w1,mat):
	# A welded box: side outline (z,y) with its own half width at every corner.
	var n=points.size()
	for k in n:
		var a=points[k]
		var b=points[(k+1)%n]
		var wa=a.z if a.z>0. else w0
		var wb1=b.z if b.z>0. else w0
		grid([PackedVector3Array([Vector3(-wa,a.y,a.x),Vector3(0,a.y,a.x),Vector3(wa,a.y,a.x)]),PackedVector3Array([Vector3(-wb1,b.y,b.x),Vector3(0,b.y,b.x),Vector3(wb1,b.y,b.x)])],mat,Vector3(0,w1.y,w1.x))
	for f in [-1.,1.]:
		var rows=[]
		var c=w1
		for t in [0.,1.]:
			var q=PackedVector3Array()
			for k in n+1:
				var a=points[k%n]
				var x=(a.z if a.z>0. else w0)
				q.append(Vector3(f*x,a.y,a.x) if t==0. else Vector3(f*w0,c.y,c.x))
			rows.append(q)
		grid(rows,mat,Vector3(0,c.y,c.x))
func tank():
	begin()
	var steel=SKIN
	var R=.34
	var tz=[-2.05,-1.36,-.67,.02,.71,1.40,2.09]
	# Hull: sloped nose, flat deck, square stern
	plate_hull([Vector3(-3.05,.92,0),Vector3(-2.25,1.36,0),Vector3(2.75,1.40,0),Vector3(3.0,1.15,0),Vector3(2.75,.55,0),Vector3(-2.45,.48,0)],.98,Vector2(0.,.95),steel)
	for f in [-1.,1.]:
		# Sponsons and side skirts
		block(Vector3(f*1.32,1.28,.10),Vector3(.72,.22,5.7),steel,.12)
		block(Vector3(f*1.32,1.10,-2.98),Vector3(.70,.30,.05),steel,.2,Basis(Vector3.RIGHT,.5))
		for k in 6: block(Vector3(f*1.70,1.06,-2.30+k*.90),Vector3(.045,.46,.87),steel,.25)
		for k in 6:
			for y in [.90,1.22]: 
				for z in [-.36,.36]: rod(Vector3(f*1.715,y,-2.30+k*.90+z),Vector3(f*1.735,y,-2.30+k*.90+z),.018,IRON,6)
		# Running gear
		for z in tz:
			for x in [1.17,1.45]:
				grid(lathe(Vector3(f*x,R+.075,z),[Vector2(-.085,R*.8),Vector2(-.085,R*.96),Vector2(-.06,R),Vector2(.06,R),Vector2(.085,R*.96),Vector2(.085,R*.8)],RUBBER,28 if fine else 10),RUBBER,Vector3(f*x,R+.075,z))
				grid(lathe(Vector3(f*x,R+.075,z),[Vector2(f*.08,R*.82),Vector2(f*.02,R*.70),Vector2(f*.05,R*.34),Vector2(f*.12,R*.30),Vector2(f*.13,.001)],steel,28 if fine else 10),steel,Vector3(f*(x-1.),R+.075,z))
			for k in (8 if fine else 0): rod(Vector3(f*1.55,R+.075+cos(TAU*k/8.)*R*.22,z+sin(TAU*k/8.)*R*.22),Vector3(f*1.59,R+.075+cos(TAU*k/8.)*R*.22,z+sin(TAU*k/8.)*R*.22),.018,IRON,6)
		for q in [[-2.78,.72,.27],[2.78,.72,.31]]:
			disc(Vector3(f*1.31,q[1],q[0]),q[2],.42,IRON,24)
			for k in (12 if fine else 0): block(Vector3(f*1.31,q[1]+cos(TAU*k/12.)*q[2],q[0]+sin(TAU*k/12.)*q[2]),Vector3(.46,.05,.05),IRON,.3,Basis(Vector3.RIGHT,TAU*k/12.))
		# Track links run round the wheels
		var path=[]
		for k in 7: path.append(Vector2(-2.78-sin(PI*k/6.+.0)*.31,.72+cos(PI*k/6.)*.31))
		path.append(Vector2(-2.30,.035))
		path.append(Vector2(2.30,.035))
		for k in 7: path.append(Vector2(2.78+sin(PI*k/6.)*.35,.72-cos(PI*k/6.)*.35))
		path.append(Vector2(1.2,1.0))
		path.append(Vector2(-1.2,1.0))
		path.append(path[0])
		var total=0.
		for k in path.size()-1: total+=path[k].distance_to(path[k+1])
		var count=88 if fine else 30
		var walk=0.
		var seg=0
		for k in count:
			var want=total*k/count
			while walk+path[seg].distance_to(path[seg+1])<want:
				walk+=path[seg].distance_to(path[seg+1])
				seg+=1
			var a=path[seg]
			var b=path[seg+1]
			var p=a.lerp(b,(want-walk)/a.distance_to(b))
			var turn=Basis(Vector3.RIGHT,-atan2(b.y-a.y,b.x-a.x))
			block(Vector3(f*1.31,p.y,p.x),Vector3(.60,.050,total/count*.90),IRON,.3,turn)
			if fine:
				for x in [-.16,.16]: block(Vector3(f*1.31+x,p.y,p.x)+turn*Vector3(0,-.035 if false else .0,0),Vector3(.22,.085,total/count*.55),RUBBER,.3,turn)
	for f in [-1.,1.]:
		round_light(Vector3(f*1.32,1.50,-2.80),.075,false,IRON)
		block(Vector3(f*1.32,1.20,2.98),Vector3(.24,.08,.05),[Color(.55,.01,.012,0),.1,.12,2.],.4)
		pipe([Vector3(f*.55,.80,-2.92),Vector3(f*.55,.74,-3.05),Vector3(f*.42,.74,-3.05),Vector3(f*.42,.80,-2.92)],.028,IRON,10)
	for k in 9: block(Vector3(0,1.42,1.55+k*.125),Vector3(1.5,.035,.05),IRON,.3,Basis(Vector3.RIGHT,.4))
	for f in [-1.,1.]:
		block(Vector3(f*.55,1.02,2.98),Vector3(.45,.24,.12),IRON,.2)
		block(Vector3(f*1.34,1.50,1.9),Vector3(.52,.26,1.3),steel,.12)
		rod(Vector3(f*1.36,1.44,-1.9),Vector3(f*1.36,1.44,-.2),.028,WOOD,8)
	pipe([Vector3(-.80,1.44,-1.55),Vector3(.0,1.45,-1.95),Vector3(.80,1.44,-1.55)],.024,STEEL,8)
	done()
	# The turret and the gun turn on their own.
	begin()
	# Turret: wedge cheeks, bustle rack, hatches
	loft([[-1.75,.30,.18,1.74,.35],[-1.30,.88,.30,1.78,.35],[-.40,1.28,.36,1.80,.38],[.70,1.24,.35,1.80,.38],[1.35,.98,.28,1.80,.38]],steel,18,28)
	rod(Vector3(0,1.38,-.05),Vector3(0,1.50,-.05),1.02,IRON,36)
	for q in [[-.45,.15,.30],[.48,.05,.34]]:
		rod(Vector3(q[0],2.10,q[1]),Vector3(q[0],2.22,q[1]),q[2],steel,26)
		round_plate(Vector3(q[0],2.225,q[1]),q[2]*.86,steel)
		for k in 7:
			var a=TAU*k/7.
			block(Vector3(q[0]+sin(a)*q[2]*.98,2.24,q[1]-cos(a)*q[2]*.98),Vector3(.13,.07,.05),[Color(.02,.05,.06,0),.0,.05],.3,Basis(Vector3.UP,-a))
	block(Vector3(-.50,2.24,-.72),Vector3(.30,.28,.34),steel,.2)
	block(Vector3(-.50,2.25,-.895),Vector3(.20,.17,.01),[Color(.04,.02,.05,0),.3,.03],.2)
	# Machine gun on the roof
	rod(Vector3(.48,2.25,-.28),Vector3(.48,2.42,-.28),.03,IRON,8)
	block(Vector3(.48,2.47,-.32),Vector3(.09,.12,.44),IRON,.3)
	rod(Vector3(.48,2.48,-.54),Vector3(.48,2.48,-1.15),.018,IRON,8)
	block(Vector3(.36,2.44,-.30),Vector3(.13,.14,.18),steel,.3)
	for f in [-1.,1.]:
		for k in 4: rod(Vector3(f*(1.20-.0*k),1.90,-.55+k*.17),Vector3(f*(1.42-.0*k),2.06,-.65+k*.17),.045,IRON,12)
		rod(Vector3(f*.75,2.10,1.05),Vector3(f*.75,3.55,1.35),.008,BLACK,5)
	# Stowage and engine deck
	for x in 9: rod(Vector3(-.9+x*.225,1.62,1.40),Vector3(-.9+x*.225,2.02,1.95),.011,IRON,5)
	for y in 3: rod(Vector3(-.95,1.62+y*.20,1.42+y*.26),Vector3(.95,1.62+y*.20,1.42+y*.26),.014,IRON,6)
	loft([[1.45,.75,.08,1.78,.8],[1.75,.82,.13,1.84,.8],[2.0,.70,.07,1.86,.8]],[Color(.11,.10,.065,0),0.,.95,16.],10,18)
	done("turret")
	begin()
	loft([[-2.02,.22,.17,1.76,.5],[-1.45,.34,.24,1.78,.5]],steel,6,18)
	rod(Vector3(0,1.78,-1.9),Vector3(0,1.78,-3.3),.105,steel,22,.095)
	rod(Vector3(0,1.78,-3.25),Vector3(0,1.78,-3.75),.135,steel,22)
	rod(Vector3(0,1.78,-3.7),Vector3(0,1.78,-5.35),.088,steel,22,.080)
	rod(Vector3(0,1.78,-5.33),Vector3(0,1.78,-5.48),.10,IRON,22)
	rod(Vector3(0,1.78,-5.47),Vector3(0,1.78,-5.485),.062,BLACK,20)
	for z in [-2.3,-2.75,-4.3,-4.85]: rod(Vector3(0,1.78,z),Vector3(0,1.78,z-.04),.112,IRON,22)
	done("barrel")
	out.wheels=[]
func build(name1,detail=true):
	lower={"fine":detail}
	out={}
	if MOTO.has(name1): moto(name1)
	elif SCOOT.has(name1): scooter(name1)
	elif QUAD.has(name1): quad(name1)
	elif BUGGY.has(name1): buggy(name1)
	elif LORRY.has(name1): lorry(name1)
	else: tank()
	return out
