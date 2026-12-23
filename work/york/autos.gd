extends RefCounted
# Original car designs built from curves. Front is -Z, units are metres.
# "body" is a lofted shell with cut wheel arches; "house" is the glass cabin that sits on it.
# Lamps, grilles and intakes are real openings: the shell is cut there (see auto.gdshader) and the part sits inside it.
const Shapes=preload("res://shapes.gd")
# The cars that fill the streets, by the short names traffic uses.
const STREET={"sport":"Serrano Road","hybrid":"Hybrid sedan","electric":"Electric sedan","family":"Family sedan","suv":"Nissan Rogue","pickup":"Crew-cab pickup","van":"Panel van","supermini":"Honda Fit LX","estate":"Estate wagon","city":"Microcar","kei":"Kei hatchback","cab":"Town cab","bus":"City bus"}
static func spec(kind1): return Shapes.pick(STREET.get(kind1,kind1))
const PAINT=[Color(1,1,1,1),.42,.2,9.]
const SKIN=[Color(1,1,1,1),.42,.2]
const BLACK=[Color(.014,.015,.017,0),.0,.42]
const TRIM=[Color(.034,.035,.038,0),.0,.66,18.]
const CHROME=[Color(.80,.81,.83,0),.96,.10]
const STEEL=[Color(.40,.41,.43,0),.85,.38]
const RUBBER=[Color(.020,.020,.021,0),0.,.86,13.]
const CLOTH=[Color(.050,.050,.054,0),0.,.90,16.]
const LAMP=[Color(.42,.45,.48,0),.75,.06,1.]
const TAIL=[Color(.52,.012,.016,0),.1,.14,2.]
const SCREEN=[Color(.05,.09,.12,0),0.,.2,3.]
const PLATE=[Color(.8,.81,.78,0),0.,.5,14.]
const CLEAR=[Color(.60,.63,.65,.13),0.,.03,21.]
const RED=[Color(.42,.006,.010,.50),0.,.04,22.]
var s
var fine=true
var data=[]
var kind=""
var patch=Vector2.ONE
var style=0.
# Openings in the shell, as corners (distance from the middle, height), at the front and at the back.
var cuts=[[],[]]
func curve(keys,z):
	if z<=keys[0][0]: return keys[0][1]
	var n=keys.size()
	if z>=keys[n-1][0]: return keys[n-1][1]
	var i=0
	while z>keys[i+1][0]: i+=1
	var a=keys[i]
	var b=keys[i+1]
	var h=b[0]-a[0]
	var d=(b[1]-a[1])/h
	var m0=d
	var m1=d
	if i>0: m0=(b[1]-keys[i-1][1])/(b[0]-keys[i-1][0])
	if i<n-2: m1=(keys[i+2][1]-a[1])/(keys[i+2][0]-a[0])
	var t=(z-a[0])/h
	return a[1]+t*h*m0+t*t*(3*(b[1]-a[1])-h*(2*m0+m1))+t*t*t*(2*(a[1]-b[1])+h*(m0+m1))
func ends(z):
	# 0 at the very tip of the car, 1 once the corner has finished rounding.
	var f=clampf((z-s.z[0])/s.nose[0],0,1)
	var r=clampf((s.z[1]-z)/s.nose[2],0,1)
	return [pow(1.-pow(1.-f,2.3),1/2.3),pow(1.-pow(1.-r,2.3),1/2.3)]
func ring(z):
	# half width, lower edge, shoulder, crown
	var e=ends(z)
	var k=minf(e[0],e[1])
	var w=curve(s.w,z)*lerpf(s.nose[1],1.,e[0])*lerpf(s.nose[3],1.,e[1])
	var low=s.low+.09*(1.-k)
	for i in 2:
		var d=absf(z-s.wheel[i])
		var r=s.r[i]+.062
		if d<r: low=maxf(low,s.r[i]+sqrt(r*r-d*d))
	return [w,low,curve(s.belt,z)-.055*(1.-k),curve(s.top,z)-.075*(1.-k)]
func flank(h):
	var c=s.d.get("crease",1.)
	var x=1.-.075*pow(1.-h/.55,2) if h<.55 else 1.-.04*pow((h-.55)/.45,2)
	return x+.007*c*exp(-pow((h-.76)/.05,2))-.010*c*exp(-pow((h-.50)/.15,2))+.005*exp(-pow((h-.16)/.06,2))
func body(z,v,lift=0.)->Vector3:
	var r=ring(z)
	var x
	var y
	if v<=.6:
		var h=v/.6
		y=lerpf(r[1],r[2],h)
		x=r[0]*flank(clampf((y-s.low)/(r[2]-s.low),0,1))
		for i in 2:
			var d=Vector2(z-s.wheel[i],y-s.r[i]).length()-s.r[i]-.062
			x+=.026*exp(-d*d*190.)
	else:
		var a=(v-.6)/.4*PI*.5
		x=r[0]*.96*pow(maxf(0.,cos(a)),.72)
		y=r[2]+(r[3]-r[2])*sin(a)
	return Vector3(x+(lift if v<.72 else 0.),y+(lift if v>=.55 else 0.),z)
func house(z,u,lift=0.)->Vector3:
	var r=ring(z)
	var base=r[2]-.012
	var h=maxf(.004,curve(s.roof,z)-base)
	var a=u*PI*.5
	var sq=float(s.d.get("square",0))
	var y=pow(sin(a),.60-.10*sq)*h
	var x=(r[0]-.045)*pow(maxf(0.,cos(a)),.46-.12*sq)*(1.-s.tumble*y)
	var tilt=Vector2(cos(a),sin(a))*lift
	return Vector3(x+tilt.x,base+y+tilt.y,z)
func side_at(z,y):
	var r=ring(z)
	if y<s.low+.02: return 0.
	if y<=r[2]: return r[0]*flank(clampf((y-s.low)/(r[2]-s.low),0,1))
	if y>=r[3]: return 0.
	return r[0]*.96*pow(sqrt(maxf(0.,1.-pow((y-r[2])/(r[3]-r[2]),2))),.72)
func tip(x,y,back):
	# Where a horizontal line at (x, y) first meets the nose or tail.
	var a=s.z[1] if back else s.z[0]
	var dir=-1. if back else 1.
	var lo=0.
	var hi=1.1
	for i in 15:
		var m=(lo+hi)*.5
		if side_at(a+dir*m,y)>=absf(x): hi=m
		else: lo=m
	return a+dir*hi
func grid(rows,mat,centre,glass=false,flip=false):
	var n=rows[0].size()
	var m=rows.size()
	var vote=0.
	var norms=PackedVector3Array()
	for j in m:
		var up1=rows[mini(j+1,m-1)]
		var dn=rows[maxi(j-1,0)]
		var here=rows[j]
		for i in n:
			var q=(here[mini(i+1,n-1)]-here[maxi(i-1,0)]).cross(up1[i]-dn[i])
			q=q.normalized() if q.length_squared()>1e-14 else Vector3.ZERO
			norms.append(q)
			vote+=q.dot(here[i]-centre)
	var out=1. if vote>=0 else -1.
	if flip: out=-out
	for j in m:
		for i in n:
			var k=j*n+i
			norms[k]=norms[k]*out if norms[k]!=Vector3.ZERO else (rows[j][i]-centre).normalized()
	lay(rows,norms,mat,out>0.,glass)
func lay(rows,norms,mat,ahead,glass=false):
	var d=data[1 if glass else 0]
	var base=d[0].size()
	var n=rows[0].size()
	var m=rows.size()
	var mr=Vector2(mat[1],mat[2])
	var k2=Vector2(mat[3] if mat.size()>3 else 0.,style)
	for j in m:
		d[0].append_array(rows[j])
		for i in n:
			d[2].append(mat[0])
			d[3].append(mr)
			d[4].append(k2)
			d[6].append(i/float(n-1)*patch.x)
			d[6].append(j/float(m-1)*patch.y)
	d[1].append_array(norms)
	for j in m-1:
		for i in n-1:
			var a=base+j*n+i
			if ahead: d[5].append_array(PackedInt32Array([a,a+n,a+1,a+1,a+n,a+n+1]))
			else: d[5].append_array(PackedInt32Array([a,a+1,a+n,a+1,a+n+1,a+n]))
func mirror(rows):
	var out=[]
	for r in rows:
		var q=PackedVector3Array()
		for p in r: q.append(Vector3(-p.x,p.y,p.z))
		out.append(q)
	return out
func both(rows,mat,centre,glass=false):
	grid(rows,mat,centre,glass)
	grid(mirror(rows),mat,centre*Vector3(-1,1,1),glass)
func laid(kind1,quad,mat,nz,nu,lift=.007):
	# quad: four (z, height) corners on one of the curved surfaces.
	var rows=[]
	for j in nz+1:
		var q=PackedVector3Array()
		for i in nu+1:
			var a=quad[0].lerp(quad[1],j/float(nz)).lerp(quad[3].lerp(quad[2],j/float(nz)),i/float(nu))
			q.append(house(a.x,a.y,lift) if kind1=="house" else body(a.x,a.y,lift))
		rows.append(q)
	both(rows,mat,Vector3(0,.5,quad[0].x))
func stripe(kind1,a,b,width,mat,steps,lift=.009):
	var rows=[]
	for j in steps+1:
		var c=a.lerp(b,j/float(steps))
		var p=house(c.x,c.y,lift) if kind1=="house" else body(c.x,c.y,lift)
		var e=a.lerp(b,(j+.05)/float(steps))
		var ahead=house(e.x,e.y,lift) if kind1=="house" else body(e.x,e.y,lift)
		var up=house(c.x,c.y+.01,lift) if kind1=="house" else body(c.x,c.y+.01,lift)
		var along=(ahead-p).normalized()
		var normal=along.cross((up-p).normalized()) if along.cross((up-p).normalized()).length()>.2 else along.cross((house(c.x+.01,c.y,lift) if kind1=="house" else body(c.x+.01,c.y,lift))-p)
		var side=normal.normalized().cross(along).normalized()*width*.5
		rows.append(PackedVector3Array([p-side,p+side]))
	both(rows,mat,Vector3(0,.5,a.x))
func face(quad,mat,back=false,lift=.008,nx=8,ny=3,pair=true):
	# quad: four (x, y) corners projected onto the nose or tail.
	var dir=1. if back else -1.
	var rows=[]
	if not fine:
		nx=maxi(2,int(nx/3.))
		ny=1
	for j in ny+1:
		var q=PackedVector3Array()
		for i in nx+1:
			var a=quad[0].lerp(quad[1],i/float(nx)).lerp(quad[3].lerp(quad[2],i/float(nx)),j/float(ny))
			q.append(Vector3(a.x+(.004 if a.x>.3 else 0.),a.y,tip(a.x,a.y,back)+dir*lift))
		rows.append(q)
	if pair: both(rows,mat,Vector3(0,.5,0))
	else: grid(rows,mat,Vector3(0,.5,0))
func ball(p,size,mat,n=10,m=6,power=1.):
	if not fine:
		n=6
		m=4
	var rows=[]
	for j in m+1:
		var b=PI*(j/float(m)-.5)
		var q=PackedVector3Array()
		for i in n+1:
			var a=TAU*i/n
			var c=Vector3(cos(a)*cos(b),sin(b),sin(a)*cos(b))
			if power!=1.: c=Vector3(signf(c.x)*pow(absf(c.x),power),signf(c.y)*pow(absf(c.y),power),signf(c.z)*pow(absf(c.z),power))
			q.append(p+c*size*.5)
		rows.append(q)
	grid(rows,mat,p)
func lathe(p,profile,mat,n):
	# profile: (offset along x, radius)
	var rows=[]
	for k in profile:
		var q=PackedVector3Array()
		for i in n+1: q.append(p+Vector3(k.x,cos(TAU*i/n)*k.y,sin(TAU*i/n)*k.y))
		rows.append(q)
	return rows
func stations():
	var out=[]
	var a=s.z[0]
	var b=s.z[1]
	var tips=15 if fine else 4
	for i in tips:
		out.append(a+s.nose[0]*pow(i/float(tips-1),2))
		out.append(b-s.nose[2]*pow(i/float(tips-1),2))
	for w in 2:
		var r=s.r[w]+.062
		var n=18 if fine else 6
		for i in n+1: out.append(s.wheel[w]-cos(PI*i/n)*r*1.0005)
	var gap=.13 if fine else .7
	var z=a+s.nose[0]
	while z<b-s.nose[2]:
		var free=true
		for w in 2:
			if absf(z-s.wheel[w])<s.r[w]+.09: free=false
		if free: out.append(z)
		z+=gap
	out.sort()
	var clean=[]
	for v in out:
		if v<a or v>b: continue
		if clean.is_empty() or v-clean.back()>.0009: clean.append(v)
	return clean
func hull():
	var zs=stations()
	var low=[0.,.05,.12,.2,.3,.4,.47,.53,.575,.6] if fine else [0.,.2,.46,.6]
	var high=[.6,.63,.67,.72,.78,.86,.93,1.] if fine else [.6,.7,1.]
	var rows=[]
	for z in zs:
		var q=PackedVector3Array()
		for v in low: q.append(body(z,v))
		rows.append(q)
	both(rows,PAINT,Vector3(0,.5,0))
	# Bonnet and boot; the middle is left open for the cabin (and load bed).
	var c0=s.roof[0][0]+.03
	var c1=s.roof.back()[0]-.03
	for part in [[s.z[0],c0],[c1,s.bed[0] if s.has("bed") else s.z[1]]]+([[s.bed[1],s.z[1]]] if s.has("bed") else []):
		if part[1]-part[0]<.02: continue
		rows=[]
		var list=[part[0]]
		for z in zs:
			if z>part[0]+.004 and z<part[1]-.004: list.append(z)
		list.append(part[1])
		for z in list:
			var q=PackedVector3Array()
			for v in high: q.append(body(z,v))
			rows.append(q)
		both(rows,PAINT,Vector3(0,-3,(part[0]+part[1])*.5))
	# Sill that joins the body to the bottom of the windows.
	rows=[]
	for z in zs:
		if z<s.roof[0][0] or z>s.roof.back()[0]: continue
		rows.append(PackedVector3Array([body(z,.6),body(z,.6)+Vector3(-.03,.006,0),house(z,.02)+Vector3(-.03,.004,0)]))
	if rows.size()>1: both(rows,PAINT,Vector3(0,-3,0))
	for z in [s.z[0],s.z[1]]:
		rows=[PackedVector3Array(),PackedVector3Array()]
		for v in low+high:
			var p=body(z,v)
			rows[0].append(p)
			rows[1].append(Vector3(0,p.y,z))
		both(rows,PAINT,Vector3(0,.5,0))
	# Wheel wells and floor.
	for w in 2:
		if s.wheel[w]>s.z[1]: continue
		var r=s.r[w]+.062
		rows=[]
		var n=14 if fine else 5
		for i in n+1:
			var a=PI*i/n
			var z=s.wheel[w]-cos(a)*r
			var y=s.r[w]+sin(a)*r
			var x=ring(z)[0]*.965
			rows.append(PackedVector3Array([Vector3(x,y,z),Vector3(x-.40,y,z)]))
		grid(rows,TRIM,Vector3(ring(s.wheel[w])[0]-.2,s.r[w],s.wheel[w]),false,true)
		grid(mirror(rows),TRIM,Vector3(-ring(s.wheel[w])[0]+.2,s.r[w],s.wheel[w]),false,true)
	rows=[]
	for z in [s.z[0]+.12,s.wheel[0]-s.r[0]-.05,s.wheel[0]+s.r[0]+.05,s.wheel[1]-s.r[1]-.05,s.wheel[1]+s.r[1]+.05,s.z[1]-.12]:
		if s.wheel[1]>s.z[1] and z>s.z[1]-.13 and z!=s.z[1]-.12: continue
		var x=ring(z)[0]*.9
		if absf(z-s.wheel[0])<s.r[0]+.1 or absf(z-s.wheel[1])<s.r[1]+.1: x-=.3
		rows.append(PackedVector3Array([Vector3(-x,s.low+.03,z),Vector3(x,s.low+.03,z)]))
	grid(rows,TRIM,Vector3(0,3,0))
	if s.has("bed"):
		var a=s.bed[0]
		var b=s.bed[1]
		var x=s.w[2][1]-.085
		var top1=curve(s.belt,(a+b)*.5)+.012
		var deep=top1-.50
		for wall in [[Vector3(x,top1,a),Vector3(x,top1,b),Vector3(x,deep,a),Vector3(x,deep,b)],[Vector3(-x,top1,a),Vector3(-x,top1,b),Vector3(-x,deep,a),Vector3(-x,deep,b)],[Vector3(-x,top1+.1,a),Vector3(x,top1+.1,a),Vector3(-x,deep,a),Vector3(x,deep,a)],[Vector3(-x,top1,b),Vector3(x,top1,b),Vector3(-x,deep,b),Vector3(x,deep,b)],[Vector3(-x,deep,a),Vector3(x,deep,a),Vector3(-x,deep,b),Vector3(x,deep,b)]]:
			grid([PackedVector3Array([wall[0],wall[1]]),PackedVector3Array([wall[2],wall[3]])],TRIM,Vector3(0,1.4,(a+b)*.5),false,true)
		for f in [-1,1]:
			var q=s.w[2][1]*.965
			grid([PackedVector3Array([Vector3(f*x,top1,a),Vector3(f*x,top1,b)]),PackedVector3Array([Vector3(f*q,top1-.01,a),Vector3(f*q,top1-.01,b)])],PAINT,Vector3(0,-9,0))
func glass_mat():
	if not fine: return [Color(.020,.026,.030,0),.0,.06]
	return [Color(.012,.017,.018,.50),0.,.03,24.]
func slices(z0,z1):
	# Where to cut the cabin: closely where the roof line turns.
	var out=[]
	var parts=[[z0,s.glass[0],12],[s.glass[0],s.glass[1],maxi(8,int((s.glass[1]-s.glass[0])*6))],[s.glass[1],z1,14]] if fine else [[z0,s.glass[0],3],[s.glass[0],s.glass[1],3],[s.glass[1],z1,4]]
	for q in parts:
		for j in q[2]: out.append(lerpf(q[0],q[1],j/float(q[2])))
	out.append(z1)
	return out
func cabin():
	var d=s.d
	var z0=s.roof[0][0]
	var z1=s.roof.back()[0]
	var g0=s.glass[0]
	var g1=s.glass[1]
	if d.has("open"):
		roadster(z0,z1,g0,g1)
		mirrors()
		return
	var tall=d.get("rear","")
	var nu=14 if fine else 5
	var rows=[]
	for z in slices(z0,z1):
		var q=PackedVector3Array()
		for i in nu+1: q.append(house(z,.015+.985*i/nu))
		rows.append(q)
	both(rows,glass_mat(),Vector3(0,.5,0),fine)
	var steps=maxi(10,int((g1-g0)*7)) if fine else 3
	laid("house",[Vector2(g0,.43),Vector2(g1,.43),Vector2(g1+.03,1.),Vector2(g0-.05,1.)],SKIN if not (d.has("dark") and d.base in ["mid","hatch"]) else [Color(.016,.017,.019,0),.2,.08],steps,8 if fine else 3,.009)
	# Pillars, roof rail and the black edge of the windscreen
	stripe("house",Vector2(z0+.02,.10),Vector2(g0+.03,.455),.050 if d.base!="bus" else .10,SKIN,14 if fine else 3,.012)
	stripe("house",Vector2(g0,.435),Vector2(g1,.435),.030,SKIN,steps,.013)
	if fine:
		stripe("house",Vector2(g0+.04,.405),Vector2(minf(g1,s.side[1]+.02),.405),.012,BLACK,steps,.012)
		laid("house",[Vector2(z0+.012,.16),Vector2(z0+.065,.16),Vector2(z0+.05,1.),Vector2(z0+.0,1.)],BLACK,2,10,.003)
		laid("house",[Vector2(g0-.075,.47),Vector2(g0-.03,.47),Vector2(g0-.04,1.),Vector2(g0-.10,1.)],BLACK,2,10,.003)
	# Rear quarter
	var a=s.side[0]
	var b=s.side[1]
	var n1=(14+int((z1-a)*5)) if fine else 3
	if z1-a>.06:
		laid("house",[Vector2(a,.012),Vector2(z1,.012),Vector2(z1,.24),Vector2(a+.02,.24)],SKIN,n1,5 if fine else 1,.009)
		laid("house",[Vector2(a+.02,.23),Vector2(z1-.02,.23),Vector2(g1+.03,.46),Vector2(b,.46)],SKIN,n1,6 if fine else 1,.0095)
	if tall in ["van","bus"]:
		# Upright back: painted, with windows let into it
		laid("house",[Vector2(g1-.02,.012),Vector2(z1,.012),Vector2(z1,1.),Vector2(g1-.02,1.)],SKIN,14 if fine else 4,14 if fine else 4,.010)
		var high=curve(s.roof,g1)
		var low1=d.deck
		var at=func(y):
			var lo=g1
			var hi=z1
			for i in 14:
				var m=(lo+hi)*.5
				if curve(s.roof,m)>y: lo=m
				else: hi=m
			return lo
		var q0=at.call(lerpf(low1,high,.86))
		var q1=at.call(lerpf(low1,high,.36))
		laid("house",[Vector2(q0,.46),Vector2(q1,.46),Vector2(q1,.94),Vector2(q0,.94)],[Color(.016,.020,.022,0),0.,.05],8 if fine else 2,6 if fine else 2,.016)
	if s.post>-8: stripe("house",Vector2(s.post,.012),Vector2(s.post,.45),.075,BLACK,8 if fine else 2,.0105)
	if tall=="bus":
		var z=s.doors[1]+.12
		var step1=1.18 if d.L>8. else .98
		while z<g1-.3:
			stripe("house",Vector2(z,.012),Vector2(z,.44),.085,BLACK,5 if fine else 1,.0105)
			z+=step1
	if d.get("kit",[]).has("windows") or (tall=="van" and d.seats==2): 
		stripe("house",Vector2(1.0,.012),Vector2(1.0,.44),.12,SKIN,5 if fine else 1,.0105)
	if fine and d.base!="bus":
		var bright=d.has("chrome") or (d.base in ["sedan","wagon","suv"] and not d.has("dark") and not d.get("clad",0))
		var sash=[Color(.60,.61,.63,0),.92,.22] if bright else BLACK
		stripe("house",Vector2(z0+.22,.02),Vector2(minf(a,z1-.05),.02),.016 if not bright else .021,sash,18,.013)
		if bright: stripe("house",Vector2(g0+.05,.418),Vector2(minf(g1,s.side[1]+.02),.418),.011,sash,steps,.0165)
		# Rubber between the front and rear door glass
		if d.has("doors")==false and s.doors.size()>2: stripe("house",Vector2(s.doors[1],.012),Vector2(s.doors[1],.41),.014,BLACK,6,.0125)
	mirrors()
func mirrors():
	if not fine: return
	var d=s.d
	var z=s.d.cz+.46
	var big=1.9 if d.base in ["bus","truck"] else (1.25 if d.base in ["van","pickup","suv"] else 1.)
	var shell=CHROME if d.get("chrome",0)==2 else (BLACK if d.has("dark") or d.base=="bus" else SKIN)
	for f in [-1,1]:
		var c=Vector3(f*(ring(z)[0]+.075),curve(s.belt,z)+.115*big,z)
		if d.base in ["bus","truck"]: c=Vector3(f*(d.W*.5+.16),d.cowl+.50,(s.z[0]+.02) if d.base=="bus" and d.fo>1.5 else d.cz+.22)
		ball(c,Vector3(.215,.140*big,.135),shell,16,10,.72)
		ball(c+Vector3(0,0,.036),Vector3(.180,.108*big,.085),CHROME,14,8,.68)
		if d.base in ["bus","truck"]:
			for y in [-.16,.16]: rod(c+Vector3(-f*.02,y,-.02),Vector3(f*(d.W*.5-.09),c.y+y*1.3,c.z+(.10 if d.fo>1.5 and d.base=="bus" else .16)),.013,BLACK,6)
		else: rod(c+Vector3(-f*.02,-.045*big,-.01),Vector3(f*(ring(z)[0]-.03),c.y-.095*big,z-.015),.018,BLACK,8)
		if d.base not in ["bus","truck"]: block(c+Vector3(f*.085,0,-.045),Vector3(.045,.014,.05),[Color(.85,.36,.03,0),0.,.15],.4)
func roadster(z0,z1,g0,g1):
	# No roof: a framed windscreen, a trimmed cockpit and the hood folded behind the seats.
	var d=s.d
	var nz=12 if fine else 4
	var nu=12 if fine else 4
	var rows=[]
	for j in nz+1:
		var t=j/float(nz)
		var z=lerpf(z0+.01,g0,t)
		var q=PackedVector3Array()
		for i in nu+1: q.append(house(z,lerpf(lerpf(.10,.455,t),1.,i/float(nu))))
		rows.append(q)
	both(rows,glass_mat(),Vector3(0,.5,g0+2.),fine)
	var frame=CHROME if d.has("chrome") else BLACK
	stripe("house",Vector2(z0+.01,.09),Vector2(g0+.01,.45),.050,SKIN if frame==BLACK else CHROME,14 if fine else 3,.010)
	rows=[]
	for k in [[-.035,.006],[-.012,.020],[.014,.016],[.020,-.006],[.0,-.014]]:
		var q=PackedVector3Array()
		for i in nu+1:
			var p=house(g0,lerpf(.44,1.,i/float(nu)))
			q.append(p+Vector3(0,k[1],k[0]))
		rows.append(q)
	both(rows,frame,Vector3(0,house(g0,1.).y-.004,g0))
	if fine: laid("house",[Vector2(z0+.012,.16),Vector2(z0+.05,.16),Vector2(z0+.04,1.),Vector2(z0+.0,1.)],BLACK,2,10,.003)
	# Padded rim round the cockpit and trimmed inner sides
	rows=[]
	var inner=[]
	var floor1=s.low+.10
	for j in (17 if fine else 5):
		var z=lerpf(z0+.03,z1-.02,j/(16. if fine else 4.))
		var p=body(z,.6)
		rows.append(PackedVector3Array([p+Vector3(-.026,.004,0),p+Vector3(-.045,.016,0),p+Vector3(-.075,.012,0),p+Vector3(-.092,-.02,0)]))
		inner.append(PackedVector3Array([p+Vector3(-.090,-.015,0),p+Vector3(-.080,-.20,0),p+Vector3(-.095,-.24,0),Vector3(p.x-.10,floor1,z)]))
	both(rows,TRIM,Vector3(ring(0.)[0]-.06,-3.,0))
	both(inner,CLOTH,Vector3(9.,.5,0))
	# Rear deck of the cockpit and the folded hood
	var bz=g1+.10
	var p=body(bz,.6)
	var q=body(z1-.02,.6)
	grid([PackedVector3Array([Vector3(-p.x+.03,p.y+.012,bz),Vector3(0,p.y+.06,bz),Vector3(p.x-.03,p.y+.012,bz)]),PackedVector3Array([Vector3(-q.x+.03,curve(s.top,z1)-.03,z1),Vector3(0,curve(s.top,z1)+.0,z1),Vector3(q.x-.03,curve(s.top,z1)-.03,z1)])],TRIM,Vector3(0,-9,0))
	grid([PackedVector3Array([Vector3(-p.x+.03,p.y+.012,bz),Vector3(0,p.y+.06,bz),Vector3(p.x-.03,p.y+.012,bz)]),PackedVector3Array([Vector3(-p.x+.03,floor1,bz),Vector3(0,floor1,bz),Vector3(p.x-.03,floor1,bz)])],CLOTH,Vector3(0,.5,bz+9))
	if d.base=="open" and not d.get("kit",[]).has("pods"):
		for k in 3:
			ball(Vector3(0,p.y+.075+k*.018,bz+.10+k*.065),Vector3((p.x-.09)*2.,.085,.17),[Color(.030,.028,.028,0),0.,.92,16.],22,8,.62)
	elif d.has("mid"):
		for f in [-1,1]: ball(Vector3(f*.36,p.y+.09,bz+.22),Vector3(.42,.17,.80),SKIN,14,8,.75)
func shut_lines():
	if not fine: return
	var d=s.d
	var arch=s.wheel[1]-s.r[1]-.075
	for z in s.doors:
		if z>arch and z<s.wheel[1]+s.r[1]+.07: stripe("body",Vector2(arch,.32),Vector2(z,.6),.0085,BLACK,10,.0022)
		if z<=arch or z>=s.wheel[1]+s.r[1]+.07: stripe("body",Vector2(z,.09),Vector2(z,.6),.0085,BLACK,14,.0022)
		if z>arch and z<s.wheel[1]+s.r[1]+.07: stripe("body",Vector2(arch,.1),Vector2(arch,.32),.0085,BLACK,8,.0022)
	var last=minf(s.doors.back(),arch)
	stripe("body",Vector2(s.doors[0],.1),Vector2(last,.1),.0085,BLACK,10,.0022)
	stripe("body",Vector2(s.wheel[0]+s.r[0]+.09,.03),Vector2(arch-.01,.03),.050,TRIM if d.get("clad",0) or not d.has("dark") else BLACK,12,.006)
	# Fuel flap
	if d.get("grille","")!="none" and d.base not in ["bus","van"] and not d.has("bed"):
		var z=s.wheel[1]+.12
		var h=.545
		for q in [[z-.075,h-.05,z+.075,h-.05],[z-.075,h+.035,z+.075,h+.035],[z-.075,h-.05,z-.075,h+.035],[z+.075,h-.05,z+.075,h+.035]]: stripe("body",Vector2(q[0],q[1]),Vector2(q[2],q[3]),.004,BLACK,3,.002)
	if d.base=="bus": return
	for j in s.doors.size()-1:
		var z=minf(s.doors[j+1]-.17,arch+.25)
		var p=body(z,.50)
		for f in [-1,1]:
			var mat=CHROME if d.has("chrome") else (BLACK if d.has("dark") or d.get("clad",0) else SKIN)
			ball(Vector3(f*(p.x-.004),p.y,z),Vector3(.018,.052,.17),BLACK,12,6,.7)
			ball(Vector3(f*(p.x+.016),p.y+.008,z),Vector3(.022,.026,.185),mat,12,6,.6)
func trimmings():
	# Bumpers are parts of their own, with a seam to the wing; small lamps mark the corners.
	var d=s.d
	if not fine or d.base in ["bus","truck"]: return
	var a=s.z[0]
	var b=s.z[1]
	var f0=s.wheel[0]-s.r[0]-.075
	var r1=s.wheel[1]+s.r[1]+.075
	if f0-a>.16: 
		stripe("body",Vector2(f0,.40),Vector2(lerpf(f0,a,.80),.50),.0080,BLACK,10,.0020)
		var p=body(lerpf(f0,a,.52),.33)
		for f in [-1.,1.]: ball(Vector3(f*(p.x+.001),p.y,p.z),Vector3(.014,.026,.115),[Color(.80,.26,.02,0),0.,.12],10,6,.6)
	if b-r1>.16:
		stripe("body",Vector2(r1,.40),Vector2(lerpf(r1,b,.80),.50),.0080,BLACK,10,.0020)
		var p=body(lerpf(r1,b,.52),.33)
		for f in [-1.,1.]: ball(Vector3(f*(p.x+.001),p.y,p.z),Vector3(.014,.026,.115),[TAIL[0],0.,.12],10,6,.6)
func cladding():
	trimmings()
	# Matt mouldings round the arches of anything built for rough ground; a fine lip on the rest.
	var on=float(s.d.get("clad",0))
	if on==0. and not fine: return
	for i in 2:
		if s.wheel[i]>s.z[1]: continue
		var rows=[]
		var r=s.r[i]+.058
		var n=22 if fine else 6
		var w1=.075 if on else .016
		for j in n+1:
			var ang=PI*j/float(n)
			var q=PackedVector3Array()
			for k in [0.,.15,.8,1.]:
				var z=s.wheel[i]-cos(ang)*(r+k*w1)
				var y=s.r[i]+sin(ang)*(r+k*w1)
				var out={0.:-.03,.15:.022 if on else .006,.8:.016 if on else .004,1.:-.002}[k]
				q.append(Vector3(side_at(z,maxf(y,s.low+.03))+out,y,z))
			rows.append(q)
		if on or not fine: both(rows,TRIM if on else SKIN,Vector3(0,.4,s.wheel[i]))
		else:
			# The turned-in edge lies in the shade of the arch; only the lip is painted.
			both(rows.map(func(q): return q.slice(0,2)),BLACK,Vector3(0,.4,s.wheel[i]))
			both(rows.map(func(q): return q.slice(1)),SKIN,Vector3(0,.4,s.wheel[i]))
func chair(p,w=.50,high=.66):
	# Cushion, bolsters, back and head restraint.
	ball(p+Vector3(0,-.02,0),Vector3(w*.80,.19,.50),CLOTH,14,8,.55)
	ball(p+Vector3(0,high*.5,.27),Vector3(w*.74,high,.15),CLOTH,14,10,.6)
	for f in [-1,1]:
		ball(p+Vector3(f*w*.41,.01,-.01),Vector3(.10,.20,.48),CLOTH,10,8,.7)
		ball(p+Vector3(f*w*.40,high*.46,.235),Vector3(.10,high*.82,.17),CLOTH,10,10,.7)
	ball(p+Vector3(0,high+.055,.315),Vector3(.26,.17,.095),CLOTH,12,8,.65)
	for f in [-1,1]: rod(p+Vector3(f*.06,high-.06,.30),p+Vector3(f*.06,high+.01,.31),.006,CHROME,5)
func interior():
	var d=s.d
	var e=Vector3(s.eye[0],s.eye[1],s.eye[2])
	var floor1=s.low+.10
	var seat=e.y-.68
	var end=s.roof.back()[0]
	var wide1=minf(.52,d.W*.5*.60)
	for f in [-1,1]: chair(Vector3(f*absf(e.x),seat,e.z+.10),wide1)
	if d.base=="bus":
		var z=maxf(s.doors[1]+.6,e.z+1.1)
		while z<s.glass[1]-.5:
			for x in [-.72,-.28,.28,.72]:
				if absf(x)*2.4<d.W*.92: chair(Vector3(x*d.W/2.5,seat-.05,z),.42)
			rod(Vector3(-.13*d.W/2.5,seat-.4,z+.3),Vector3(-.13*d.W/2.5,d.H-.15,z+.3),.016,[Color(.85,.60,.08,0),.2,.3],6)
			z+=.84
	elif d.seats==2 or d.base in ["sedan","hatch","wagon","suv"]:
		var z=minf(e.z+.98,end-.55)
		ball(Vector3(0,seat-.02,z),Vector3(d.W*.70,.19,.52),CLOTH,18,8,.5)
		ball(Vector3(0,seat+.30,z+.26),Vector3(d.W*.70,.62,.16),CLOTH,18,10,.5)
		for f in [-1,1]: ball(Vector3(f*absf(e.x),seat+.66,z+.30),Vector3(.24,.14,.09),CLOTH,12,8,.65)
	var dz=maxf(e.z-.70,d.cz+.36)
	var half=minf(ring(dz)[0]-.09,1.1)
	# Dashboard with a rounded hood, vents and a centre stack
	var rows=[]
	for k in [Vector2(-.30,-.235),Vector2(.0,-.215),Vector2(.10,-.225),Vector2(.145,-.255),Vector2(.135,-.30),Vector2(.10,-.33),Vector2(.115,-.42),Vector2(.06,-.52)]:
		var q=PackedVector3Array()
		for i in 13:
			var t=i/6.-1.
			q.append(Vector3(half*t,e.y+k.y-.02*t*t,dz+k.x-.05*t*t))
		rows.append(q)
	grid(rows,TRIM,Vector3(0,e.y-.5,dz-.4))
	ball(Vector3(e.x,e.y-.215,dz+.02),Vector3(.40,.085,.26),TRIM,14,8,.7)
	for x in [e.x-.23,e.x+.27,-e.x-.20,-e.x+.22]: block(Vector3(clampf(x,-half+.08,half-.08),e.y-.285,dz+.135),Vector3(.11,.05,.02),[Color(.022,.022,.024,0),.1,.4,12.],.3)
	for x in [[-half+.05,e.x-.02],[e.x+.32,half-.05]]:
		if x[1]-x[0]>.1: rod(Vector3(x[0],e.y-.345,dz+.115),Vector3(x[1],e.y-.345,dz+.115),.007,CHROME,6)
	block(Vector3(0,e.y-.30,dz+.150),Vector3(.27,.17,.018),BLACK,.3)
	block(Vector3(0,e.y-.46,dz+.13),Vector3(.24,.10,.06),TRIM,.3)
	for f in [-1,0,1]: rod(Vector3(f*.07,e.y-.445,dz+.155),Vector3(f*.07,e.y-.445,dz+.180),.017,CHROME,12)
	if d.base!="bus":
		block(Vector3(0,seat-.02,e.z-.15),Vector3(.19,.22,1.05),TRIM,.35)
		rod(Vector3(0,seat+.08,e.z-.34),Vector3(0,seat+.20,e.z-.36),.011,CHROME,8)
		ball(Vector3(0,seat+.215,e.z-.362),Vector3(.045,.055,.045),BLACK,10,8)
	# Steering wheel
	var ctr=Vector3(e.x,e.y-.30,dz+.26)
	rows=[]
	for j in 33:
		var a=TAU*j/32
		var q=PackedVector3Array()
		for i in 9:
			var b=TAU*i/8
			var rad=.178+.0145*cos(b)
			q.append(ctr+Vector3(sin(a)*rad,cos(a)*rad*.95,cos(a)*rad*-.32+.0145*sin(b)))
		rows.append(q)
	grid(rows,BLACK,ctr)
	ball(ctr+Vector3(0,0,-.01),Vector3(.13,.11,.05),BLACK,12,8,.8)
	for g in [0.,PI,-PI*.5]:
		var a=Vector3(cos(g),sin(g)*.95,sin(g)*-.32)
		rod(ctr+a*.04,ctr+a*.172,.014,BLACK,6)
	rod(ctr+Vector3(0,-.02,-.02),ctr+Vector3(0,-.05,-.22),.03,BLACK,8)
	for q in [[Vector3(e.x,e.y-.250,dz+.150),.13,.040,1.],[Vector3(0,e.y-.30,dz+.163),.115,.065,2.]]:
		style=q[3]
		patch=Vector2(1.,1.)
		grid([PackedVector3Array([q[0]+Vector3(-q[1],q[2],-.012),q[0]+Vector3(q[1],q[2],-.012)]),PackedVector3Array([q[0]+Vector3(-q[1],-q[2],0),q[0]+Vector3(q[1],-q[2],0)])],SCREEN,q[0]-Vector3(0,0,1))
	style=0.
	# Door cards
	if not d.has("open"):
		rows=[]
		for j in 9:
			var z=lerpf(dz,end-.1,j/8.)
			var p=body(z,.6)
			rows.append(PackedVector3Array([p+Vector3(-.045,-.004,0),p+Vector3(-.075,-.05,0),p+Vector3(-.085,-.20,0),p+Vector3(-.115,-.24,0),Vector3(p.x-.10,floor1,z)]))
		both(rows,TRIM,Vector3(9.,.5,0))
		# Headlining
		rows=[]
		for j in 7:
			var z=lerpf(s.glass[0]+.03,s.glass[1]-.02,j/6.)
			var q=PackedVector3Array()
			for i in 9: 
				var p=house(z,lerpf(.45,1.,i/8.),-.012)
				q.append(p)
			rows.append(q)
		both(rows,[Color(.16,.16,.155,0),0.,.95],Vector3(0,9.,0))
	var toe=minf(dz-.1,maxf(s.wheel[0]+s.r[0]+.07,dz-.7))
	grid([PackedVector3Array([Vector3(-half,floor1,toe),Vector3(half,floor1,toe)]),PackedVector3Array([Vector3(-half,floor1,dz),Vector3(half,floor1,dz)])],CLOTH,Vector3(0,-9,0))
	grid([PackedVector3Array([Vector3(-half,floor1,toe),Vector3(half,floor1,toe)]),PackedVector3Array([Vector3(-half,e.y-.24,toe),Vector3(half,e.y-.24,toe)])],TRIM,Vector3(0,floor1,toe-9))
	grid([PackedVector3Array([Vector3(-half,floor1,dz),Vector3(half,floor1,dz)]),PackedVector3Array([Vector3(-half,floor1,end),Vector3(half,floor1,end)])],CLOTH,Vector3(0,-9,0))
	if not d.has("open"): ball(Vector3(0,house(s.glass[0],1.).y-.09,s.glass[0]-.06),Vector3(.23,.06,.03),BLACK,12,8,.7)
	else: ball(Vector3(0,house(s.glass[0],1.).y-.05,s.glass[0]-.03),Vector3(.22,.055,.03),BLACK,12,8,.7)
func fresh():
	data=[]
	cuts=[[],[]]
	words=[]
	style=0.
	patch=Vector2.ONE
	for i in 2: data.append([PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedVector2Array(),PackedVector2Array(),PackedInt32Array(),PackedFloat32Array()])
func bend(p,q=Vector3.ZERO):
	# Bows the nose and tail in plan and leans them, so no end of a car is a flat wall. Returns the new z and normal.
	var back=p.z>0.
	var tip1=s.z[1] if back else s.z[0]
	var reach=s.reach[1 if back else 0]
	var t=clampf(absf(p.z-tip1)/reach,0.,1.) if (p.z<tip1)==back else 0.
	if t>=1.: return [p.z,q]
	var form=s.form[1 if back else 0]
	var w=s.d.W*.5
	var mid=(s.low+s.ends_y[1 if back else 0])*.5
	var half=maxf(.12,s.ends_y[1 if back else 0]-mid)
	var h=clampf((p.y-mid)/half,-1.3,1.6)
	var dir=-1. if back else 1.
	var k=1.-t*t*(3.-2.*t)
	var g=form[0]*pow(p.x/w,2.)+form[1]*(h+1.)+form[2]*h*h
	var gx=dir*k*form[0]*2.*p.x/(w*w)
	var gy=dir*k*(form[1]+2.*form[2]*h)/half if absf(h)<1.3 else 0.
	var gz=1.-6.*t*(1.-t)/reach*g
	var n=Vector3(q.x-gx*q.z/gz,q.y-gy*q.z/gz,q.z/gz).normalized() if q!=Vector3.ZERO else q
	return [p.z+dir*k*g,n]
func finish(shape_ends=true):
	var m=ArrayMesh.new()
	if shape_ends:
		for d in data:
			var ps=d[0]
			var ns=d[1]
			for i in ps.size():
				var z=ps[i].z
				if z>s.z[0]+s.reach[0] and z<s.z[1]-s.reach[1]: continue
				var r=bend(ps[i],ns[i])
				ps[i].z=r[0]
				ns[i]=r[1]
			d[0]=ps
			d[1]=ns
	for i in 2:
		var d=data[i]
		if d[0].is_empty(): continue
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=d[0]
		a[Mesh.ARRAY_NORMAL]=d[1]
		a[Mesh.ARRAY_COLOR]=d[2]
		a[Mesh.ARRAY_TEX_UV]=d[3]
		a[Mesh.ARRAY_TEX_UV2]=d[4]
		a[Mesh.ARRAY_INDEX]=d[5]
		a[Mesh.ARRAY_CUSTOM0]=d[6]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_CUSTOM_RG_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	# Tell the paint where the openings are: corners, and how far back each one reaches.
	var list=[]
	for back in 2:
		for q in cuts[back]:
			var far=-9. if back==1 else 9.
			for c in q:
				var z=tip(absf(c.x),c.y,back==1)
				z=bend(Vector3(c.x,c.y,z))[0]
				far=maxf(far,z) if back==0 and far<9. else (minf(far,z) if back==1 and far>-9. else z)
			var left=0. if absf(q[0].x)>.001 else -.2
			list.append([Vector4(q[0].x+left,q[0].y,q[1].x,q[1].y),Vector4(q[2].x,q[2].y,q[3].x+left,q[3].y),Vector2(far+(.02 if back==0 else -.02),-1. if back==0 else 1.)])
	if not list.is_empty(): m.set_meta("cuts",list)
	if not words.is_empty(): m.set_meta("words",words)
	return m
func make(name1,detail,with_wheels=true):
	kind=name1
	s=spec(name1)
	fine=detail
	fresh()
	hull()
	cabin()
	shut_lines()
	cladding()
	nose()
	tail()
	extras()
	if fine: interior()
	if with_wheels:
		for i in 2:
			for f in [-1,1]: wheel(hub(i,f),s.r[i],f)
	return finish()
func hub(i,f):
	return Vector3(f*(curve(s.w,s.wheel[i])*.985+.008),s.r[i],s.wheel[i])
func make_wheel(name1,i,f):
	kind=name1
	s=spec(name1)
	fine=true
	fresh()
	wheel(Vector3.ZERO,s.r[i],f)
	return finish(false)
func size_of(quad): return Vector2((quad[0].distance_to(quad[1])+quad[3].distance_to(quad[2]))*.5,(quad[0].distance_to(quad[3])+quad[1].distance_to(quad[2]))*.5)
func hole(quad,back,depth,floor_mat,kind1,centred=false,cover=null,rim=BLACK,nx=10,ny=5):
	# An opening in the nose or tail: walls going in, the part at the bottom and, for lamps, a clear cover flush with the paint.
	patch=size_of(quad)*(Vector2(2.,1.) if centred else Vector2.ONE)
	if not fine:
		var flat=floor_mat.duplicate()
		face(quad if not centred else [Vector2(-quad[1].x,quad[1].y),quad[1],quad[2],Vector2(-quad[2].x,quad[2].y)],flat,back,.007,4,1,not centred)
		return
	if cuts[int(back)].size()<4: cuts[int(back)].append(quad)
	style=kind1
	var full=[Vector2(-quad[1].x,quad[1].y),quad[1],quad[2],Vector2(-quad[2].x,quad[2].y)] if centred else quad
	face(full,floor_mat,back,-depth,nx,ny,not centred)
	style=0.
	# Walls
	var ring1=[]
	var n=full.size()
	var dir=1. if back else -1.
	for lift in [.001,-depth]:
		var row=PackedVector3Array()
		for k in n+1:
			var from=full[k%n]
			var to=full[(k+1)%n]
			for i in (8 if k<n else 1):
				var q=from.lerp(to,i/8.)
				row.append(Vector3(q.x,q.y,tip(q.x,q.y,back)+dir*lift))
		ring1.append(row)
	var c=(full[0]+full[2])*.5
	var centre=Vector3(c.x,c.y,tip(c.x,c.y,back))
	if centred: grid(ring1,rim,centre,false,true)
	else:
		grid(ring1,rim,centre,false,true)
		grid(mirror(ring1),rim,centre*Vector3(-1,1,1),false,true)
	if cover!=null:
		style=kind1
		var lid=face_rows(full,back,.0025,12,5)
		if centred: grid(lid,cover,Vector3(0,.5,0),true)
		else: both(lid,cover,Vector3(0,.5,0),true)
		style=0.
func face_rows(quad,back,lift,nx,ny):
	var dir=1. if back else -1.
	var rows=[]
	for j in ny+1:
		var q=PackedVector3Array()
		for i in nx+1:
			var a=quad[0].lerp(quad[1],i/float(nx)).lerp(quad[3].lerp(quad[2],i/float(nx)),j/float(ny))
			q.append(Vector3(a.x,a.y,tip(a.x,a.y,back)+dir*lift))
		rows.append(q)
	return rows
func edge(quad,back,mat,t=.010,lift=.010,centred=false):
	# A bright or black bead round an opening.
	if not fine: return
	var full=[Vector2(-quad[1].x,quad[1].y),quad[1],quad[2],Vector2(-quad[2].x,quad[2].y)] if centred else quad
	var c=(full[0]+full[1]+full[2]+full[3])*.25
	var dir=1. if back else -1.
	var rows=[PackedVector3Array(),PackedVector3Array(),PackedVector3Array()]
	for k in 5:
		var from=full[k%4]
		var to=full[(k+1)%4]
		for i in (10 if k<4 else 1):
			var q=from.lerp(to,i/10.)
			var off=(q-c).normalized()*t
			for j in 3:
				var e=q+off*(j-.2)*.6
				rows[j].append(Vector3(e.x,e.y,tip(e.x,e.y,back)+dir*(lift if j==1 else .001)))
	if centred: grid(rows,mat,Vector3(0,.5,0))
	else: both(rows,mat,Vector3(0,.5,0))
func rod(a,b,r,mat,n=10,r1=-1.):
	# A round bar with closed ends.
	if r1<0.: r1=r
	if not fine: n=5
	var y=(b-a).normalized()
	var x=y.cross(Vector3.RIGHT if absf(y.x)<.8 else Vector3.UP).normalized()
	var z=x.cross(y)
	var rows=[]
	for row in [[a,.001],[a,r*.8],[a+y*r*.2,r],[b-y*r1*.2,r1],[b,r1*.8],[b,.001]]:
		var q=PackedVector3Array()
		for i in n+1: q.append(row[0]+(x*cos(TAU*i/n)+z*sin(TAU*i/n))*row[1])
		rows.append(q)
	round_grid(rows,mat,a,b)
func round_grid(rows,mat,a,b):
	# Rods curve round their own line, so the outward side is judged from it.
	var n=rows[0].size()
	var y=(b-a).normalized()
	var vote=0.
	var norms=PackedVector3Array()
	for j in rows.size():
		for i in n:
			var p=rows[j][i]
			var out=(p-a-y*(p-a).dot(y)).normalized()
			if j==2 and i<n-1: vote+=(rows[j][i+1]-p).cross(rows[j+1][i]-p).dot(out)
			if j<2: out=(out*(.35 if j==1 else 0.)-y).normalized()
			elif j>rows.size()-3: out=(out*(.35 if j==rows.size()-2 else 0.)+y).normalized()
			norms.append(out)
	lay(rows,norms,mat,vote>0.)
func pipe(points,r,mat,n=8):
	for i in points.size()-1:
		rod(points[i],points[i+1],r,mat,n)
		if fine and i>0: ball(points[i],Vector3.ONE*r*2.04,mat,8,6)
func block(p,size1,mat,soft1=.18,turn=Basis.IDENTITY):
	# A box with rounded edges.
	var h=size1*.5
	var r=maxf(.0005,minf(h.x,minf(h.y,h.z))*soft1)
	var inner=h-Vector3.ONE*r
	for axis in 3:
		var u=(axis+1)%3
		var v=(axis+2)%3
		for f in [-1.,1.]:
			var rows=[]
			var norms=PackedVector3Array()
			for j in ([-h[v],-inner[v],inner[v],h[v]] if fine else [-h[v],h[v]]):
				var q=PackedVector3Array()
				for i in ([-h[u],-inner[u],inner[u],h[u]] if fine else [-h[u],h[u]]):
					var e=Vector3.ZERO
					e[axis]=f*h[axis]
					e[u]=i
					e[v]=j
					var nn=Vector3.ZERO
					nn[axis]=f
					if fine:
						var core=e.clamp(-inner,inner)
						nn=(e-core).normalized()
						e=core+nn*r
					q.append(p+turn*e)
					norms.append((turn*nn).normalized())
				rows.append(q)
			lay(rows,norms,mat,f>0.)
func ring_at(c,r0,r1,mat,axis=Vector3.BACK,n=28,out=.0):
	# A flat or dished ring, for lamp bezels.
	if not fine: n=10
	var x=axis.cross(Vector3.UP if absf(axis.y)<.8 else Vector3.RIGHT).normalized()
	var y=x.cross(axis).normalized()
	var rows=[]
	for k in [[r1,.0],[lerpf(r1,r0,.35),1.],[r0,.25]]:
		var q=PackedVector3Array()
		for i in n+1: q.append(c+(x*cos(TAU*i/n)+y*sin(TAU*i/n))*k[0]+axis*out*k[1])
		rows.append(q)
	grid(rows,mat,c-axis)
func round_lamp(x,y,r,back,mat,pair=true):
	# A round lamp in its own pod: bezel, reflector and a domed glass.
	var z=tip(x,y,back)
	var axis=Vector3(0,0,1. if back else -1.)
	for f in ([-1.,1.] if pair else [1.]):
		var c=Vector3(x*f,y,z)+axis*.012
		var shell=[]
		var n=26 if fine else 9
		for k in [[r*1.16,-.16],[r*1.17,.0],[r*1.12,.020],[r*1.01,.024],[r*.98,.008]]:
			var q=PackedVector3Array()
			for i in n+1: q.append(c+Vector3(cos(TAU*i/n)*k[0],sin(TAU*i/n)*k[0],0)+axis*k[1])
			shell.append(q)
		grid(shell,CHROME if s.d.has("chrome") or not back else BLACK,c-axis*.3)
		var dish=[]
		var lid=[]
		for k in 5:
			var t=k/4.
			var q=PackedVector3Array()
			var g=PackedVector3Array()
			for i in n+1:
				var e=Vector3(cos(TAU*i/n),sin(TAU*i/n),0)*r*maxf(t,.002)
				q.append(c+e-axis*.05*(1.-t*t))
				g.append(c+e+axis*(.010+.022*(1.-t*t)))
			dish.append(q)
			lid.append(g)
		patch=Vector2(r,r)
		style=5.
		grid(dish,mat,c+axis*3.,false,true)
		if fine: grid(lid,RED if back else CLEAR,c-axis,true)
		style=0.
func nose():
	var d=s.d
	var a=s.z[0]
	var w=curve(s.w,a)
	var low=s.low
	var y1=d.hood-.065
	var y0=low+.10
	var F=y1-y0
	var P=func(x,y): return Vector2(x*w,y)
	var lamp=[LAMP[0],.6,.12,10.]
	var big=clampf(F/.40,.8,2.2)
	var chrome=d.get("chrome",0)
	var bead=CHROME if chrome else BLACK
	var inner=.44
	match d.get("lamp","wide"):
		"slim": hole([P.call(.47,y1-.085),P.call(.95,y1-.035),P.call(.96,y1+.030),P.call(.53,y1-.020)],false,.055,lamp,1.,false,CLEAR)
		"led": hole([P.call(.45,y1-.110),P.call(.96,y1-.075),P.call(.96,y1+.012),P.call(.48,y1-.018)],false,.055,lamp,2.,false,CLEAR)
		"wide":
			hole([P.call(.47,y1-.145*big),P.call(.96,y1-.120*big),P.call(.97,y1+.012),P.call(.50,y1-.018)],false,.065,lamp,0.,false,CLEAR)
			if chrome: edge([P.call(.47,y1-.145*big),P.call(.96,y1-.120*big),P.call(.97,y1+.012),P.call(.50,y1-.018)],false,CHROME,.008,.007)
		"quad":
			var h=.17*minf(big,1.35)
			hole([P.call(.46,y1-h),P.call(.955,y1-h),P.call(.955,y1-.005),P.call(.46,y1-.005)],false,.07,lamp,3.,false,CLEAR)
			edge([P.call(.46,y1-h),P.call(.955,y1-h),P.call(.955,y1-.005),P.call(.46,y1-.005)],false,bead,.010,.010)
		"stack":
			hole([P.call(.66,y1-.27*minf(big,1.3)),P.call(.965,y1-.26*minf(big,1.3)),P.call(.965,y1-.005),P.call(.66,y1-.012)],false,.07,lamp,4.,false,CLEAR)
			edge([P.call(.66,y1-.27*minf(big,1.3)),P.call(.965,y1-.26*minf(big,1.3)),P.call(.965,y1-.005),P.call(.66,y1-.012)],false,bead,.010,.010)
			inner=.62
		"tall":
			hole([P.call(.64,y1-.20),P.call(.955,y1-.14),P.call(.965,y1+.11),P.call(.74,y1+.0)],false,.06,lamp,0.,false,CLEAR)
			inner=.58
		"round":
			var r=.088*clampf(big,.9,1.35)
			round_lamp(w*(.72 if d.base!="bus" else .78),y1-r*.98,r,false,lamp)
			inner=.50
	var mesh=[Color(.030,.031,.034,0),.3,.45,12.]
	var g=null
	match d.get("grille","bars"):
		"bars":
			g=[P.call(0.,y1-.15*big),P.call(inner-.05,y1-.15*big),P.call(inner-.02,y1-.012),P.call(0.,y1-.012)]
			hole(g,false,.045,mesh,1.,true)
		"wide":
			g=[P.call(0.,y1-.25*minf(big,1.7)),P.call(inner-.04,y1-.25*minf(big,1.7)),P.call(inner-.03,y1-.008),P.call(0.,y1-.008)]
			hole(g,false,.055,mesh,3.,true)
		"mesh":
			g=[P.call(0.,y1-.235*big),P.call(inner-.10,y1-.235*big),P.call(inner-.02,y1-.040),P.call(0.,y1-.040)]
			hole(g,false,.05,mesh,0.,true)
		"egg":
			g=[P.call(0.,y1-F*.62),P.call(inner-.16,y1-F*.62),P.call(inner-.03,y1-.030),P.call(0.,y1-.030)]
			hole(g,false,.06,mesh,4.,true)
		"kidney":
			# Two tall kidneys side by side
			var h=.20*minf(big,1.6)
			var q=[P.call(.030,y1-h),P.call(.27,y1-h),P.call(.30,y1-.004),P.call(.030,y1-.004)]
			hole(q,false,.05,mesh,2.)
			edge(q,false,CHROME if not d.has("dark") else BLACK,.012,.014)
		"seven":
			# Seven upright slots
			for j in 4:
				var x=j*.115
				var q=[P.call(maxf(0.,x-.036),y1-.25),P.call(x+.036,y1-.25),P.call(x+.036,y1-.02),P.call(maxf(0.,x-.036),y1-.02)]
				hole(q,false,.05,mesh,0.,j==0)
				edge(q,false,BLACK,.006,.008,j==0)
		"vee":
			# Dark mesh held by a bright V
			g=[P.call(0.,y1-.235*big),P.call(inner-.17,y1-.235*big),P.call(inner-.02,y1-.020),P.call(0.,y1-.020)]
			hole(g,false,.05,mesh,0.,true)
			for f in [-1.,1.]:
				var line=[]
				for t in 7:
					var u=t/6.
					var v=Vector2(lerpf(inner-.03,inner-.19,minf(1.,u*1.35))*w if u<.75 else lerpf(inner-.19,.10,(u-.75)*4.)*w,lerpf(y1-.012,y1-.215*big,minf(1.,u*1.35)))
					line.append(Vector3(v.x*f,v.y,tip(v.x,v.y,false)-.016))
				pipe(line,.013,CHROME,8)
			g=null
		"spindle":
			for part in [[P.call(0.,y1-F*.38),P.call(.20,y1-F*.38),P.call(.36,y1-.02),P.call(0.,y1-.02)],[P.call(0.,y1-F*.86),P.call(.46,y1-F*.86),P.call(.20,y1-F*.39),P.call(0.,y1-F*.39)]]:
				hole(part,false,.05,mesh,0.,true)
				edge(part,false,CHROME,.009,.012,true)
		"vertical":
			g=[P.call(0.,y1-.255*minf(big,1.6)),P.call(.235,y1-.255*minf(big,1.6)),P.call(.265,y1+.0),P.call(0.,y1+.0)]
			hole(g,false,.05,mesh,2.,true)
		"slot":
			g=[P.call(0.,y1-.060),P.call(inner-.06,y1-.055),P.call(inner-.03,y1-.020),P.call(0.,y1-.020)]
			hole(g,false,.035,mesh,1.,true)
	if g!=null: edge(g,false,bead,.013 if chrome else .008,.012,true)
	# Lower intake
	if d.has("clad") and d.clad or d.base in ["van","bus"] or chrome==2 or d.get("grille","")=="spindle": pass
	else:
		var sporty=d.base in ["mid","coupe","muscle"] or d.has("dark")
		var top1=minf(y0+F*(.40 if sporty else .30),(g[0].y-.045) if g!=null else 9.)
		if fine and not sporty: face([Vector2(-w*.66,low+.055),Vector2(w*.66,low+.055),Vector2(w*.72,y0-.022),Vector2(-w*.72,y0-.022)],TRIM,false,.005,18,3,false)
		if top1-y0>.03:
			hole([P.call(0.,y0-.012),P.call(.56,y0-.012),P.call(.50,top1),P.call(0.,top1)],false,.05,mesh,0.,true)
			if sporty: hole([P.call(.63,y0+.005),P.call(.92,y0+.02),P.call(.93,minf(y1-.16,y0+F*.55)),P.call(.69,minf(y1-.18,y0+F*.42))],false,.05,mesh,0.)
	if chrome==2 or d.base in ["pickup","truck"] or (d.base=="suv" and d.has("square")):
		# A separate bumper bar standing off the body
		var m=CHROME if chrome else TRIM
		var h=.055 if d.base!="pickup" else .085
		var yb=y0+F*(.18 if d.base!="pickup" else .16)
		bumper(yb,h,m,false,w)
	elif d.base in ["van","bus"] or (d.has("clad") and d.clad):
		face([Vector2(-w*.90,y0-.03),Vector2(w*.90,y0-.03),Vector2(w*.97,y0+F*.34),Vector2(-w*.97,y0+F*.34)],TRIM,false,.014,18,4,false)
		if fine:
			for f in [-1.,1.]:
				var fx=w*.70*f
				ball(Vector3(fx,y0+F*.15,tip(absf(fx),y0+F*.15,false)-.012),Vector3(.13,.085,.05),[LAMP[0],.6,.12,1.],12,8)
	if fine and d.base!="bus":
		# A plain badge and a plate
		emblem(y1+(.012 if g==null else -.075 if d.get("grille","") in ["mesh","wide","egg","bars"] and Real.row(kind)[0] not in ["BMW","Porsche","Ferrari"] else .012),false)
	if chrome!=0 or d.base in ["pickup","van","truck","suv","sedan","hatch","wagon","city"]:
		plate(y0+F*.12 if d.base!="bus" else y0+F*.2,false,.030 if chrome!=2 else .085)
	if fine:
		stripe("body",Vector2(a+.30,.68),Vector2(d.cz,.68),.0085,BLACK,14,.0018)
		if d.cz-a>.9: wipers()
func plate(y,back,lift=.016):
	if not fine: return
	style=1. if back else 2.
	patch=Vector2(.31,.155)
	face([Vector2(-.155,y-.0775),Vector2(.155,y-.0775),Vector2(.155,y+.0775),Vector2(-.155,y+.0775)],PLATE,back,lift,2,1,false)
	style=0.
func bumper(y,h,mat,back,w):
	# Swept bar with a rounded face that wraps round the corners.
	var dir=1. if back else -1.
	var rows=[]
	for k in [[-1.,.01],[-.92,.055],[-.5,.085],[.5,.085],[.92,.055],[1.,.01]]:
		var q=PackedVector3Array()
		var n=20 if fine else 6
		for i in n+1:
			var x=lerpf(-w*.985,w*.985,i/float(n))
			q.append(Vector3(x*(1.+k[1]*.3),y+h*k[0],tip(minf(absf(x),w*.96),y,back)+dir*k[1]))
		rows.append(q)
	grid(rows,mat,Vector3(0,y,0))
func wipers():
	var z=s.d.cz
	for f in [[-.42,.10],[.18,.70]]:
		var h=.115
		var a=Vector3(s.w[0][1]*f[0]*.9,house(z+.02,.95).y+.012,z+.03)
		var b=house(z+.10,.80,.012)
		b.x=s.w[0][1]*f[1]*.8
		b.y=house(z+.09,.9,.014).y
		b.z=z+.09
		rod(a,b,.006,BLACK,5)
func tail():
	var d=s.d
	var b=s.z[1]
	var w=curve(s.w,b)
	var y1=d.deck-.115
	var y0=s.low+.12
	if d.base=="bus" and d.H>3.: y1=d.deck-.2
	var F=y1-y0
	var P=func(x,y): return Vector2(x*w,y)
	var red=[Color(.42,.012,.014,0),.35,.16,11.]
	var chrome=d.get("chrome",0)
	match d.get("tail","classic"):
		"strip":
			hole([P.call(0.,y1-.085),P.call(.965,y1-.075),P.call(.970,y1-.012),P.call(0.,y1-.030)],true,.030,red,1.,true,RED,BLACK,24,3)
		"classic": hole([P.call(.46,y1-.140),P.call(.965,y1-.135),P.call(.970,y1-.005),P.call(.46,y1-.012)],true,.045,red,0.,false,RED)
		"led": hole([P.call(.46,y1-.105),P.call(.965,y1-.125),P.call(.970,y1-.002),P.call(.50,y1-.022)],true,.045,red,2.,false,RED)
		"tall": hole([P.call(.745,y1-minf(.33,F*.70)),P.call(.965,y1-minf(.33,F*.70)),P.call(.970,y1+.0),P.call(.760,y1-.004)],true,.045,red,3.,false,RED)
		"pill": hole([P.call(.52,y1-.105),P.call(.925,y1-.095),P.call(.930,y1-.018),P.call(.53,y1-.022)],true,.045,red,4.,false,RED)
		"round":
			var r=.062 if d.base!="bus" else .085
			if d.base in ["city","van","bus","pickup"]:
				round_lamp(w*.84,y1-r*1.4,r,true,red)
				round_lamp(w*.84,y1-r*4.1,r,true,red)
			else:
				round_lamp(w*.80,y1-r*1.35,r,true,red)
				round_lamp(w*.58,y1-r*1.35,r,true,red)
	var tall=d.get("rear","") in ["van","bus"]
	plate(y1-.21 if F>.46 else y0+F*.36,true)
	if chrome==2 or d.base=="pickup": bumper(y0+F*.12,.055 if d.base!="pickup" else .085,CHROME if chrome else TRIM,true,w)
	else: face([Vector2(-w*.80,y0-.045),Vector2(w*.80,y0-.045),Vector2(w*.74,y0+F*.24),Vector2(-w*.74,y0+F*.24)],TRIM,true,.010,14,3,false)
	if not fine: return
	if d.base in ["mid","coupe","muscle"] or d.has("dark"):
		for j in 5: block(Vector3((j-2)*w*.27,y0+.015,b+.0),Vector3(.010,F*.30,.11),BLACK,.2)
	# Reflectors low in the corners
	for f in [-1.,1.]: face([Vector2(f*w*.70-.05,y0+F*.27),Vector2(f*w*.70+.05,y0+F*.27),Vector2(f*w*.70+.05,y0+F*.32),Vector2(f*w*.70-.05,y0+F*.32)],[Color(.45,.01,.012,0),.1,.2,11.],true,.006,3,1,false)
	# Lid line, handle, badge
	if d.base in ["sedan","coupe","muscle","open"]:
		stripe("body",Vector2(maxf(d.back+.02,b-.42),.70),Vector2(b-.05,.70),.0055,BLACK,8,.0018)
	face([Vector2(-w*.70,y0+F*.34),Vector2(w*.70,y0+F*.34),Vector2(w*.70,y0+F*.34+.0055),Vector2(-w*.70,y0+F*.34+.0055)],BLACK,true,.0025,14,1,false)
	emblem(y1-.055,true)
	letters(y1-.185 if F>.46 else y0+F*.42,w)
	var n=int(d.get("exhaust",0 if d.get("grille","")=="none" and d.base!="mid" else 1))
	var pipes={0:[],1:[.58],2:[-.60,.60],4:[-.64,-.50,.50,.64]}[n]
	if d.base=="mid" and n==1: pipes=[-.10,.10]
	for x in pipes:
		var c=Vector3(x*w,y0+(-.02 if d.base!="mid" else F*.25),b-.10)
		var rows=[]
		for k in [[.034,0.],[.046,.0],[.048,.12],[.040,.125],[.036,.06],[.001,.05]]:
			var q=PackedVector3Array()
			for i in 17: q.append(c+Vector3(cos(TAU*i/16.)*k[0]*1.15,sin(TAU*i/16.)*k[0],k[1]))
			rows.append(q)
		grid(rows.slice(1,4),CHROME,c)
		grid(rows.slice(3,6),BLACK,c+Vector3(0,0,1),false)
const Real=preload("res://real.gd")
const BLUE=[Color(.010,.045,.19,0),.3,.2]
const GOLD=[Color(.83,.55,.13,0),.9,.22]
const SCARLET=[Color(.50,.012,.018,0),.1,.25]
var words=[]
func letters(y,w):
	# Maker on the left, model on the right, like the real thing. Set in type by town.gd.
	var r=Real.row(kind)
	if r[1]=="": return
	var name1=r[1].to_upper()
	for cut in [" 1964"," 1965"," 1990"," 1951"," 1978"," RALLY BUILD"," TRACK BUILD"," TAXI"]: name1=name1.replace(cut,"")
	words=[[r[0].to_upper(),-1.],[name1,1.]]
	for j in 2:
		var x=words[j][1]*w*.47
		var p=Vector3(x,y,tip(absf(x),y,true))
		p.z=bend(p)[0]
		var q=Vector3(x+.05,y,tip(absf(x+.05),y,true))
		q.z=bend(q)[0]
		var u=Vector3(x,y+.05,tip(absf(x),y+.05,true))
		u.z=bend(u)[0]
		var X=(q-p).normalized()
		var Z=X.cross((u-p).normalized()).normalized()
		words[j]=[words[j][0],Transform3D(Basis(X,Z.cross(X),Z),p+Z*.004),w*.44]
func emblem(y,back):
	var maker=Real.row(kind)[0]
	var out1=.012 if back else -.012
	var r=.046 if back else .055
	var P=func(x,v): return Vector3(x*r*(-1. if back else 1.)*-1.,y+v*r,tip(absf(x*r),y+v*r,back)+out1)
	var loop=func(cx,cy,rx,ry,t=.075,mat=CHROME):
		var line=[]
		for i in 21: line.append(P.call(cx+cos(i*PI*.1)*rx,cy+sin(i*PI*.1)*ry))
		pipe(line,t*r,mat,6)
	var bar=func(points,t=.09,mat=CHROME):
		var line=[]
		for q in points: line.append(P.call(q[0],q[1]))
		pipe(line,t*r,mat,6)
	var disc=func(mat,rx=1.,ry=1.): ball(Vector3(0,y,tip(0.,y,back)+out1*.3),Vector3(rx*r*2.,ry*r*2.,.016),mat,16,8)
	match maker:
		"Toyota":
			loop.call(0,0,1.25,.85)
			loop.call(0,.32,.75,.42)
			loop.call(0,0,.33,.80)
		"Honda":
			bar.call([[-.95,.85],[-.70,-.85],[.70,-.85],[.95,.85],[-.95,.85]],.07)
			bar.call([[-.50,.62],[-.38,-.60]],.13)
			bar.call([[.50,.62],[.38,-.60]],.13)
			bar.call([[-.42,-.02],[.42,-.02]],.11)
		"Nissan":
			loop.call(0,0,1.,1.,.10)
			bar.call([[-1.25,0],[1.25,0]],.20)
		"Ford":
			disc.call(BLUE,1.55,.68)
			loop.call(0,0,1.55,.68,.07)
			bar.call([[-.9,-.15],[-.4,.22],[0.,-.12],[.4,.18],[.9,-.1]],.06)
		"Chevrolet":
			for f in [-.55,.55]: bar.call([[f*2.4,-.22+f*.1],[f*.4,-.22+f*.1]],.30,GOLD)
			bar.call([[0,.42],[0,-.55]],.38,GOLD)
		"BMW":
			disc.call(BLUE)
			loop.call(0,0,1.,1.,.13,BLACK)
			bar.call([[-.42,.42],[-.40,.40]],.36,PLATE)
			bar.call([[.42,-.42],[.40,-.40]],.36,PLATE)
		"Mercedes-Benz","Mercedes-AMG":
			loop.call(0,0,1.2,1.2,.09)
			for a in 3: bar.call([[0,0],[sin(a*TAU/3.)*1.15,cos(a*TAU/3.)*1.15]],.09)
		"Volkswagen":
			disc.call(BLUE)
			loop.call(0,0,1.,1.,.08)
			bar.call([[-.42,.85],[0,.05],[.42,.85]],.08)
			bar.call([[-.82,.45],[-.42,-.75],[0,-.05],[.42,-.75],[.82,.45]],.08)
		"Audi":
			for k in 4: loop.call((k-1.5)*1.05,0,.66,.66,.09)
		"Tesla":
			bar.call([[-.9,.72],[0,.88],[.9,.72]],.10)
			bar.call([[0,.62],[0,-1.]],.13)
		"Subaru":
			disc.call(BLUE,1.3,.75)
			loop.call(0,0,1.3,.75,.08)
			for q in [[-.6,.1],[.1,.3],[.5,.15],[.2,-.25],[.6,-.2]]: bar.call([q,[q[0]+.03,q[1]]],.12)
		"Volvo":
			loop.call(0,0,.85,.85,.11)
			bar.call([[.6,.6],[1.15,1.15]],.11)
			if not back: bar.call([[-3.6,-3.1],[3.6,3.1]],.10)
		"Mazda":
			loop.call(0,0,1.15,.88)
			bar.call([[-1.05,.30],[-.35,.22],[0,-.35],[.35,.22],[1.05,.30]],.09)
		"Dodge":
			for f in [0.,.7]: bar.call([[f-.55,-.6],[f-.10,.6]],.17,SCARLET)
		"Ferrari":
			disc.call(GOLD,.72,.95)
			bar.call([[-.05,.45],[.10,.0],[-.08,-.5]],.13,BLACK)
		"Lamborghini":
			disc.call(BLACK,.85,1.)
			loop.call(0,0,.85,1.,.07,GOLD)
			bar.call([[-.35,-.1],[.1,.15],[.4,-.25]],.12,GOLD)
		"Porsche":
			disc.call(GOLD,.78,1.)
			bar.call([[-.45,.3],[-.1,.3]],.10,SCARLET)
			bar.call([[.1,-.35],[.45,-.35]],.10,SCARLET)
			bar.call([[0,.1],[.02,-.1]],.17,BLACK)
		"Lexus":
			loop.call(0,0,1.25,.90)
			bar.call([[.05,.60],[-.45,-.35],[.75,-.35]],.10)
		"Mini":
			loop.call(0,0,.85,.85,.11)
			for f in [-1.,1.]: for v in [.25,0.,-.25]: bar.call([[f*1.0,v],[f*(2.1-absf(v)*1.4),v]],.06)
		"Fiat":
			disc.call(SCARLET)
			loop.call(0,0,1.,1.,.09)
		"Alfa Romeo":
			disc.call(PLATE)
			loop.call(0,0,1.,1.,.14,BLUE)
			bar.call([[-.35,.45],[-.35,-.45]],.10,SCARLET)
			bar.call([[-.6,0],[-.1,0]],.10,SCARLET)
		"Peugeot","Lotus","Smart","Skoda":
			disc.call({"Lotus":GOLD,"Skoda":[Color(.02,.20,.08,0),.2,.25]}.get(maker,STEEL))
			loop.call(0,0,1.,1.,.09)
		"Suzuki": bar.call([[.7,.45],[0,.95],[-.6,.45],[.6,-.35],[0,-.95],[-.7,-.45]],.12,SCARLET)
		"Ram": bar.call([[-.7,.5],[-.95,.0],[-.4,.5],[0,-.8],[.4,.5],[.95,.0],[.7,.5]],.12)
		"Bentley","Aston Martin","Morgan","LEVC":
			disc.call(BLACK,.42,.42)
			for f in [-1.,1.]: for v in [.18,0.,-.18]: bar.call([[f*.4,v],[f*(2.2-absf(v)*2.),v+.12]],.08)
		"Jeep","Land Rover","Grumman","Meyers": pass
		_: disc.call(CHROME,.95,.55)
func extras():
	var d=s.d
	var kit=d.get("kit",[])
	var a=s.z[0]
	var b=s.z[1]
	var w=d.W*.5
	var top1=func(z): return house(z,1.).y if z>s.roof[0][0] and z<s.roof[-1][0] and not d.has("open") else body(z,1.).y
	match d.get("wing",""):
		"lip":
			var hatchy=d.get("rear","")=="wagon" or d.base in ["hatch"]
			var z=d.g1+.14 if hatchy else b-.10
			var y=(d.H-.035) if hatchy else d.deck+.012
			blade(Vector3(0,y,z),w*(1.36 if hatchy else 1.5),.17,.030,-.14)
		"duck": blade(Vector3(0,d.deck+.035,b-.10),w*1.62,.20,.075,-.42)
		"gt":
			var hatchy=d.base in ["hatch"]
			var y=(d.H+.16) if hatchy else d.deck+.27
			var z=(d.g1+.18) if hatchy else b-.16
			blade(Vector3(0,y,z),w*1.84,.27,.030,-.12,BLACK)
			for f in [-1.,1.]:
				block(Vector3(f*w*.92,y-.02,z),Vector3(.012,.15,.31),BLACK,.1)
				rod(Vector3(f*w*.46,y-.01,z),Vector3(f*w*.46,y-.29,z-.05),.016,BLACK,6)
	if "splitter" in kit:
		var rows=[]
		var n=20 if fine else 6
		for k in [.0,.075]:
			var q=PackedVector3Array()
			for i in n+1:
				var x=lerpf(-w*.93,w*.93,i/float(n))
				q.append(Vector3(x,s.low+.045-k*.1,tip(absf(x)*.98,s.low+.13,false)-k+.03))
			rows.append(q)
		grid(rows,BLACK,Vector3(0,-9,0))
		var under=[]
		for q in rows:
			var r=PackedVector3Array()
			for p in q: r.append(p-Vector3(0,.016,0))
			under.append(r)
		grid(under,BLACK,Vector3(0,9,0))
		grid([rows[1],under[1]],BLACK,Vector3(0,.1,0))
	if "canards" in kit and fine:
		for f in [-1.,1.]:
			var y=s.low+.26
			var z=tip(w*.93,y,false)+.09
			blade(Vector3(f*(side_at(z,y)+.012),y,z),.07,.16,.008,.22,BLACK)
	if "skirts" in kit: 
		for f in [-1.,1.]: block(Vector3(f*(w*.965),s.low+.03,(s.wheel[0]+s.wheel[1])*.5),Vector3(.10,.055,s.wheel[1]-s.wheel[0]-s.r[0]*2.-.20),BLACK,.3)
	if "scoop" in kit:
		var z=lerpf(a,d.cz,.62)
		var y=body(z,1.).y
		ball(Vector3(0,y,z),Vector3(.46,.12,.62),SKIN,14,8,.62)
		ball(Vector3(0,y+.012,z-.275),Vector3(.38,.055,.09),BLACK,10,6,.6)
	if "stripe" in kit:
		for f in [.955,.90]:
			pass
		for span in [[a+.10,d.cz-.02,"body"],[d.g0+.02,d.g1-.02,"house"],[d.back+.05,b-.06,"body"]]:
			if span[1]-span[0]<.15 or (span[2]=="house" and d.has("open")): continue
			var u0=.86 if span[2]=="body" else .72
			var u1=.955 if span[2]=="body" else .90
			laid(span[2],[Vector2(span[0],u0),Vector2(span[1],u0),Vector2(span[1],u1),Vector2(span[0],u1)],[Color(.86,.86,.84,0),.1,.18],14 if fine else 3,3,.0105 if span[2]=="house" else .004)
	if "number" in kit and fine:
		var z=(s.doors[0]+minf(s.doors[-1],s.wheel[1]-.3))*.5
		var y=lerpf(s.low,d.belt,.60)
		var rows=[]
		patch=Vector2(.46,.46)
		style=float(1+absi(s.name.hash())%98)
		for j in 7:
			var q=PackedVector3Array()
			for i in 7:
				var zz=z+(i/6.-.5)*.46
				var yy=y+(j/6.-.5)*.46
				q.append(Vector3(side_at(zz,yy)+.004,yy,zz))
			rows.append(q)
		both(rows,[Color(.88,.88,.86,0),0.,.35,17.],Vector3(0,.5,z))
		style=0.
	if "flaps" in kit:
		for i in 2:
			for f in [-1.,1.]: block(Vector3(f*(w*.90),s.low+.03,s.wheel[i]+s.r[i]+.075),Vector3(.24,.26,.012),[Color(.62,.03,.03,0),0.,.6] if i==1 else BLACK,.1)
	if "pods" in kit:
		var y=d.hood+.045
		for x in ([-.42,-.15,.15,.42] if d.base!="open" else [-.3,.3]):
			var z=tip(absf(x),d.hood-.10,false)-.045
			var c=Vector3(x,y,z)
			ball(c+Vector3(0,0,.035),Vector3(.185,.185,.13),BLACK,14,8)
			if fine:
				ring_at(c+Vector3(0,0,-.012),.076,.094,CHROME,Vector3.FORWARD,20,.012)
			ball(c+Vector3(0,0,-.002),Vector3(.155,.155,.05),LAMP,14,8)
		rod(Vector3(-.55,y-.10,tip(.3,d.hood-.10,false)-.02),Vector3(.55,y-.10,tip(.3,d.hood-.10,false)-.02),.018,BLACK,8)
	if "bullbar" in kit:
		var z=a-.10
		var y=s.low+.16
		for f in [-1.,1.]: pipe([Vector3(f*.34,y-.02,z+.12),Vector3(f*.36,y+.05,z),Vector3(f*.36,d.hood-.04,z-.01),Vector3(f*.30,d.hood+.02,z+.05)],.028,BLACK,10)
		for h in [.30,.72]: rod(Vector3(-w*.80 if h<.5 else -.36,lerpf(y,d.hood,h),z),Vector3(w*.80 if h<.5 else .36,lerpf(y,d.hood,h),z),.026,BLACK,10)
	if "rack" in kit:
		var z0=d.g0+.18
		var z1=minf(d.g1-.12,d.g0+2.1)
		for f in [-1.,1.]:
			var q=house(lerpf(z0,z1,.5),.66,.055)
			pipe([Vector3(f*q.x,house(z0,.66).y,z0),Vector3(f*q.x,q.y,z0+.10),Vector3(f*q.x,q.y,z1-.10),Vector3(f*q.x,house(z1,.66).y,z1)],.017,CHROME if d.has("chrome") else BLACK,8)
		if d.base=="suv" and d.has("square") or d.base=="van":
			for j in 7:
				var z=lerpf(z0+.12,z1-.12,j/6.)
				var q=house(z,.66,.055)
				rod(Vector3(-q.x,q.y+.03,z),Vector3(q.x,q.y+.03,z),.013,BLACK,6)
		else:
			for t in [.22,.72]:
				var z=lerpf(z0,z1,t)
				var q=house(z,.66,.055)
				block(Vector3(0,maxf(q.y,d.H+.035),z),Vector3(q.x*2.,.022,.065),BLACK,.4)
	if "ladder" in kit:
		if d.base=="pickup":
			for f in [-1.,1.]:
				for z in [s.bed[0]+.05,s.bed[1]-.05]: rod(Vector3(f*(w-.10),d.deck,z),Vector3(f*(w-.12),d.H+.10,z),.022,STEEL,8)
				rod(Vector3(f*(w-.12),d.H+.10,d.cz+.3),Vector3(f*(w-.12),d.H+.10,s.bed[1]),.024,STEEL,8)
				rod(Vector3(.12+f*.17,d.H+.16,d.cz+.2),Vector3(.12+f*.17,d.H+.16,s.bed[1]+.25),.018,[Color(.75,.55,.10,0),.2,.4],8)
			for j in 9: rod(Vector3(-.05,d.H+.16,lerpf(d.cz+.35,s.bed[1]+.1,j/8.)),Vector3(.29,d.H+.16,lerpf(d.cz+.35,s.bed[1]+.1,j/8.)),.011,[Color(.75,.55,.10,0),.2,.4],6)
			for z in [s.bed[0]+.05,s.bed[1]-.05]: rod(Vector3(-w+.12,d.H+.10,z),Vector3(w-.12,d.H+.10,z),.022,STEEL,8)
		else:
			for f in [-1.,1.]: rod(Vector3(-w*.55+f*.15,d.deck-.15,b+.05),Vector3(-w*.55+f*.15,d.H-.03,d.back+.02),.014,STEEL,8)
			for j in 6: rod(Vector3(-w*.55-.15,lerpf(d.deck-.1,d.H-.1,j/5.),lerpf(b+.05,d.back+.03,j/5.)),Vector3(-w*.55+.15,lerpf(d.deck-.1,d.H-.1,j/5.),lerpf(b+.05,d.back+.03,j/5.)),.011,STEEL,6)
	if "spare" in kit:
		var c=Vector3(.12,lerpf(s.low,d.deck,.72),b+.13)
		var keep=data
		data=[data[0],data[1]]
		disc_wheel(c,s.r[1]*.96)
	if "snorkel" in kit:
		var z=d.cz-.12
		var x=body(z,.62).x-.03
		pipe([Vector3(x,d.cowl-.12,z-.2),Vector3(x+.035,d.cowl+.03,z),house(d.g0,.30,.05),house(d.g0+.02,.30,.05)+Vector3(0,.20,0)],.033,BLACK,10)
		block(house(d.g0+.02,.30,.05)+Vector3(0,.23,-.02),Vector3(.085,.10,.11),BLACK,.4)
	if "beacon" in kit or "ranger" in kit and false:
		ball(Vector3(0,d.H+.06,d.g0+.35),Vector3(.15,.15,.15),[Color(1.,.45,.05,0),0.,.15,4.],12,8,.8)
		rod(Vector3(0,d.H-.01,d.g0+.35),Vector3(0,d.H+.02,d.g0+.35),.09,BLACK,12)
	if "lightbar" in kit:
		var y=d.H+.075
		var z=lerpf(d.g0,d.g1,.30)
		block(Vector3(0,y-.045,z),Vector3(w*1.15,.03,.24),BLACK,.3)
		for f in [-1.,1.]:
			block(Vector3(f*w*.33,y+.005,z),Vector3(w*.44,.085,.27),[Color(.75,.02,.03,0) if f<0 else Color(.02,.10,.80,0),0.,.12,5. if f<0 else 6.],.4)
		block(Vector3(0,y+.005,z),Vector3(w*.22,.08,.25),[Color(.8,.82,.85,0),.4,.12],.4)
	if "taxi" in kit:
		var y=d.H+.075
		var z=lerpf(d.g0,d.g1,.18)
		style=1.
		patch=Vector2(.52,.15)
		block(Vector3(0,y,z),Vector3(.56,.15,.17),[Color(.95,.86,.55,0),0.,.3,19.],.35)
		style=0.
	if "checks" in kit and fine:
		patch=Vector2(2.2,.085)
		var y0=lerpf(s.low,d.belt,.70)
		var rows=[]
		for j in 3:
			var q=PackedVector3Array()
			for i in 25:
				var z=lerpf(s.wheel[0]+s.r[0]+.10,s.wheel[1]-s.r[1]-.10,i/24.)
				q.append(Vector3(side_at(z,y0+j*.045)+.0045,y0+j*.045,z))
			rows.append(q)
		both(rows,[Color(.03,.03,.03,0),0.,.3,20.],Vector3(0,.5,0))
	if "patrol" in kit or "ranger" in kit:
		var dark1=Color(.018,.030,.075,0) if "patrol" in kit else Color(.05,.16,.09,0)
		var z0=s.wheel[0]+s.r[0]+.09
		var z1=s.wheel[1]-s.r[1]-.09
		var rows=[]
		for j in 5:
			var q=PackedVector3Array()
			var y=lerpf(lerpf(s.low,d.belt,.42),lerpf(s.low,d.belt,.74),j/4.)
			for i in 19:
				var z=lerpf(z0+j*.05,z1+j*.05-.2,i/18.)
				q.append(Vector3(side_at(z,y)+.0045,y,z))
			rows.append(q)
		both(rows,[dark1,0.,.22],Vector3(0,.5,0))
	if "band" in kit:
		var y=lerpf(s.low,d.belt,.52)
		for j in 2:
			var rows=[]
			for k in 3:
				var q=PackedVector3Array()
				for i in 41:
					var z=lerpf(a+d.nose if d.has("nose") else a+.5,b-.25,i/40.)
					var yy=y+j*.16+k*(.055 if j==0 else .02)
					q.append(Vector3(side_at(z,yy)+.004,yy,z) if ring(z)[1]<yy else Vector3(side_at(z,ring(z)[1]+.02)+.004,ring(z)[1]+.02,z))
				rows.append(q)
			both(rows,[[Color(.86,.87,.88,0),Color(.93,.60,.10,0)][j],0.,.22],Vector3(0,.5,0))
	if "twotone" in kit: laid("body",[Vector2(a+.30,.36),Vector2(b-.20,.36),Vector2(b-.20,.70),Vector2(a+.30,.70)],[Color(.88,.86,.78,0),.05,.16],30 if fine else 6,6,.004)
	if "poptop" in kit:
		block(Vector3(0,d.H+.045,lerpf(d.g0,d.g1,.52)),Vector3(w*1.5,.12,(d.g1-d.g0)*.72),[Color(.88,.86,.78,0),0.,.35],.6)
	if "awning" in kit:
		rod(Vector3(w*.93,d.H-.10,d.g0+.9),Vector3(w*.93,d.H-.10,d.g1-.35),.055,[Color(.80,.80,.78,0),.1,.45],12)
	if "windows" in kit and fine:
		for f in [-1.,1.]: block(Vector3(f*(house(.2,.2).x+.004),lerpf(d.belt,d.H,.38),1.55),Vector3(.02,.42,.012),BLACK,.1)
	if "podroof" in kit:
		for z in [lerpf(d.g0,d.g1,.30),lerpf(d.g0,d.g1,.74)]: block(Vector3(0,d.H+.055,z),Vector3(w*1.3,.20,1.7),SKIN,.5)
	if "sign" in kit and fine:
		patch=Vector2(1.5,.24)
		style=2.
		var z=d.g0-.02
		grid([PackedVector3Array([Vector3(-.75,d.H-.42,z-.12),Vector3(.75,d.H-.42,z-.12)]),PackedVector3Array([Vector3(-.75,d.H-.17,z-.03),Vector3(.75,d.H-.17,z-.03)])],[Color(.02,.02,.02,0),0.,.3,19.],Vector3(0,d.H-.5,9.))
		style=0.
	if "school" in kit:
		for h in [.34,.66]:
			var y=lerpf(s.low,d.belt,h)
			var rows=[]
			for k in 2:
				var q=PackedVector3Array()
				for i in 41:
					var z=lerpf(a+1.9,b-.3,i/40.)
					var yy=maxf(y+k*.045,ring(z)[1]+.02+k*.03)
					q.append(Vector3(side_at(z,yy)+.014,yy,z))
				rows.append(q)
			both(rows,[Color(.02,.02,.02,0),0.,.5],Vector3(0,.5,0))
		for f in [-1.,1.]:
			for z in [d.g0+.10,b-.10]:
				ball(house(minf(z+.12,d.g1-.05),.72,.03)*Vector3(f,1,1),Vector3(.17,.17,.12),[Color(.8,.04,.02,0),0.,.15,2.],12,8)
		rod(Vector3(-w-.045,d.belt-.22,s.doors[1]+.6),Vector3(-w-.02,d.belt-.22,s.doors[1]+.6),.22,[Color(.70,.02,.03,0),0.,.4],8)
	if "hatchway" in kit and fine:
		laid("house",[Vector2(.1,.06),Vector2(1.7,.06),Vector2(1.7,.36),Vector2(.1,.36)],[Color(.18,.17,.15,0),0.,.6],10,6,.013)
		block(Vector3(w*.98+.16,d.belt+.03,.9),Vector3(.34,.03,1.6),STEEL,.2)
	if "hoop" in kit and d.base!="pickup" or (d.base=="pickup" and "hoop" in kit):
		var z=d.g1-.12 if d.base!="pickup" else s.bed[0]+.10
		var y=d.H-.06 if d.base!="pickup" else d.H-.04
		for f in [-1.,1.]:
			if d.base=="pickup": pipe([Vector3(f*(w-.12),d.deck-.1,z+.4),Vector3(f*(w-.20),y,z),Vector3(0,y,z)],.036,BLACK,10)
			else: pipe([Vector3(f*(w*.30-.17),d.belt-.25,z),Vector3(f*(w*.30-.17)+f*.0,y-.06,z),Vector3(f*(w*.30-.08),y,z),Vector3(f*(w*.30+.17),y,z),Vector3(f*(w*.30+.23),y-.06,z),Vector3(f*(w*.30+.23),d.belt-.25,z)],.026,CHROME if d.has("chrome") else BLACK,10)
	if d.get("mid",0):
		# Engine lid slats and side intakes
		for j in 5:
			var z=lerpf(d.g1+.12,d.back-.10,j/4.)
			if z<d.back-.05: laid("house",[Vector2(z,.52),Vector2(z+.10,.52),Vector2(z+.085,1.),Vector2(z-.015,1.)],BLACK,2,6,.016)
		laid("body",[Vector2(s.doors[1]+.05,.24),Vector2(s.doors[1]+.34,.34),Vector2(s.doors[1]+.32,.56),Vector2(s.doors[1]+.08,.48)],BLACK,6,4,.005)
	if fine and not d.has("open"): 
		# Shark-fin aerial
		var z=d.g1-.10
		loft_fin(Vector3(0,house(z,1.).y,z))
func loft_fin(p):
	ball(p+Vector3(0,.004,0),Vector3(.050,.030,.17),SKIN,10,6)
	ball(p+Vector3(0,.022,.030),Vector3(.020,.075,.085),SKIN,10,6)
func blade(p,span,chord,thick,pitch,mat=SKIN):
	# A small wing section.
	var rows=[]
	var turn1=Basis(Vector3.RIGHT,pitch)
	for k in [[0.,0.],[.04,.40],[.20,.62],[.55,.45],[1.,.03],[.6,-.25],[.2,-.38],[.03,-.28],[0.,0.]]:
		var q=PackedVector3Array()
		for i in 7:
			var t=i/6.-.5
			var fade=1. if absf(t)<.4 else .92
			q.append(p+turn1*Vector3(span*t,k[1]*thick*fade,(k[0]-.5)*chord*fade))
		rows.append(q)
	grid(rows,mat,p)
	if span>.05:
		for f in [-1.,1.]: ball(p+Vector3(f*span*.5,0,0),Vector3(.012,thick*.8,chord*.86),mat,8,5)
func disc_wheel(c,r):
	# A spare wheel seen from behind.
	var n=26 if fine else 10
	var rows=[]
	patch=Vector2(TAU*r,.24)
	for k in [[r*.62,.11],[r*.92,.12],[r,.075],[r,-.075],[r*.92,-.11],[r*.6,-.10]]:
		var q=PackedVector3Array()
		for i in n+1: q.append(c+Vector3(cos(TAU*i/n)*k[0],sin(TAU*i/n)*k[0],k[1]))
		rows.append(q)
	grid(rows,RUBBER,c)
	var cap=[]
	for k in [[r*.62,.105],[r*.5,.085],[r*.24,.115],[.001,.12]]:
		var q=PackedVector3Array()
		for i in n+1: q.append(c+Vector3(cos(TAU*i/n)*k[0],sin(TAU*i/n)*k[0],k[1]))
		cap.append(q)
	grid(cap,STEEL,c-Vector3(0,0,1))
func wheel(p,r,out,width=.0):
	var d=s.d
	if width==0.: width={"mid":.29,"coupe":.26,"muscle":.27,"pickup":.27,"suv":.26,"bus":.30,"truck":.29,"city":.17,"van":.225}.get(d.base,.22)
	if d.get("chrome",0)==2 and d.base in ["open","coupe"]: width=.18
	var n=40 if fine else 12
	var h=width*.5
	var c=p-Vector3(out*h,0,0)
	var f=out*h
	var look=d.get("rim","spoke")
	var part={"mid":.76,"coupe":.75,"muscle":.72,"pickup":.62,"suv":.66,"bus":.60,"truck":.58,"van":.64,"city":.66,"open":.72}.get(d.base,.70)
	if look in ["rugged","steel"]: part=minf(part,.62)
	if d.get("chrome",0)==2: part=.64
	var rr=r*part
	# Tyre: rounded shoulders, bulging sidewall, bead.
	patch=Vector2(TAU*r,width)
	var tyre=[Vector2(-h*.86,rr*.98),Vector2(-h*.98,lerpf(rr,r,.30)),Vector2(-h*1.03,lerpf(rr,r,.58)),Vector2(-h*.96,lerpf(rr,r,.86)),Vector2(-h*.82,r*.992),Vector2(-h*.5,r),Vector2(h*.5,r),Vector2(h*.82,r*.992),Vector2(h*.96,lerpf(rr,r,.86)),Vector2(h*1.03,lerpf(rr,r,.58)),Vector2(h*.98,lerpf(rr,r,.30)),Vector2(h*.86,rr*.98)]
	if not fine: tyre=[tyre[0],tyre[2],tyre[4],tyre[7],tyre[9],tyre[11]]
	style=1. if look=="rugged" else 0.
	grid(lathe(c,tyre,RUBBER,n),RUBBER,c)
	style=0.
	if d.get("chrome",0)==2 and fine:
		# Whitewall
		grid(lathe(c,[Vector2(f*1.035,lerpf(rr,r,.42)),Vector2(f*1.042,lerpf(rr,r,.62))],RUBBER,n),[Color(.78,.77,.73,0),0.,.6],c-Vector3(f*3,0,0))
	var rim=[Color(s.rim,0.),.85,.24]
	var dark1=[Color(.045,.046,.05,0),.6,.42]
	if d.get("chrome",0)==2: rim=CHROME
	# Rolled lip and deep barrel
	grid(lathe(c,[Vector2(f*.90,rr*1.03),Vector2(f*1.00,rr*1.02),Vector2(f*1.01,rr*.985),Vector2(f*.92,rr*.955),Vector2(f*.84,rr*.94)],rim,n),rim,c-Vector3(f*4,0,0))
	if fine: grid(lathe(c,[Vector2(f*.84,rr*.94),Vector2(f*.55,rr*.93),Vector2(-f*.4,rr*.90)],dark1,n),dark1,c-Vector3(f*4,0,0))
	if not fine:
		grid(lathe(c,[Vector2(f*.7,rr*.94),Vector2(f*.86,.001)],rim,n),[Color(s.rim,0.).darkened(.5),.6,.4],c-Vector3(f*4,0,0))
		return
	grid(lathe(c,[Vector2(-f*.35,rr*.92),Vector2(-f*.30,.001)],BLACK,n),BLACK,c-Vector3(f*4,0,0))
	# Brake disc, its hat and the caliper
	var disc=minf(rr*.80,.19)
	patch=Vector2(TAU,1.)
	grid(lathe(c,[Vector2(f*.02,disc),Vector2(f*.10,disc),Vector2(f*.10,disc*.52),Vector2(f*.30,disc*.48),Vector2(f*.32,.001)],STEEL,n),[Color(.52,.52,.53,0),.9,.26,15.],c-Vector3(f*4,0,0))
	var hot=[Color(.62,.02,.02,0),.1,.3] if d.has("dark") or d.base in ["mid","coupe"] else [Color(.20,.20,.21,0),.6,.5]
	for j in 5:
		var a=PI*.30+j*.13
		block(c+Vector3(f*.12,cos(a)*disc*.80,sin(a)*disc*.80),Vector3(h*.52,disc*.42,disc*.20),hot,.3,Basis(Vector3.RIGHT,a))
	var hubz=.80
	match look:
		"steel","dish","bus":
			# Pressed steel with vent slots or a smooth dish
			var bowl=[Vector2(f*.60,rr*.93),Vector2(f*.34,rr*.78),Vector2(f*.38,rr*.62),Vector2(f*.62,rr*.50),Vector2(f*.62,rr*.34),Vector2(f*.50,rr*.30),Vector2(f*.50,.001)]
			if look=="dish": bowl=[Vector2(f*.70,rr*.94),Vector2(f*.92,rr*.80),Vector2(f*.98,rr*.58),Vector2(f*.86,rr*.44),Vector2(f*1.0,rr*.32),Vector2(f*1.10,rr*.12),Vector2(f*1.12,.001)]
			patch=Vector2(TAU,rr)
			style=0. if look!="dish" else 1.
			grid(lathe(c,bowl,rim,n),[(Color(.30,.31,.33,0) if look=="steel" and d.base!="bus" else Color(s.rim,0.)) if look!="dish" else rim[0],rim[1],rim[2]+.06,23.],c-Vector3(f*4,0,0))
			style=0.
			hubz=.66
		"wire":
			for k in 40:
				var a=TAU*k/40.
				var b1=a+(.5 if k%2 else -.5)
				rod(c+Vector3(f*(.95 if k%4<2 else .55),cos(b1)*rr*.17,sin(b1)*rr*.17),c+Vector3(f*(.55 if k%4<2 else .75),cos(a)*rr*.94,sin(a)*rr*.94),.0042,CHROME,4)
			rod(c+Vector3(f*.2,0,0),c+Vector3(f*1.06,0,0),rr*.17,CHROME,16)
			hubz=1.05
		"aero":
			grid(lathe(c,[Vector2(f*.80,rr*.95),Vector2(f*.95,rr*.80),Vector2(f*.99,rr*.3),Vector2(f*.99,.001)],rim,n),dark1,c-Vector3(f*4,0,0))
			spokes(c,rr,f,5,.34,.30,rim,.0,1.04,1.01)
		"mesh":
			for g in [-1.,1.]: spokes(c,rr,f,10,.045,.036,rim,g*.30,.84,.95)
		"turbine": spokes(c,rr,f,14,.060,.085,rim,.26,.80,.97)
		"twin":
			for g in [-1.,1.]: spokes(c,rr,f,5,.070,.060,rim,g*.13,.80,.95,g*.10)
		"rugged":
			spokes(c,rr,f,6,.15,.12,dark1 if d.has("dark") else rim,.0,.66,.86)
			for k in 12:
				var a=TAU*k/12.
				rod(c+Vector3(f*.92,cos(a)*rr*.955,sin(a)*rr*.955),c+Vector3(f*1.05,cos(a)*rr*.955,sin(a)*rr*.955),.0085,CHROME,6)
		_:
			var count=int(d.get("spokes",5))
			spokes(c,rr,f,count,.17 if count<=5 else (.13 if count<=7 else .085),.115 if count<=5 else (.09 if count<=7 else .055),rim,.0,.80,.95)
	# Hub, nuts and centre cap
	if look!="wire":
		rod(c+Vector3(f*.15,0,0),c+Vector3(f*hubz,0,0),rr*.27,rim if look!="steel" else STEEL,20)
		for k in 5:
			var a=TAU*k/5.+.3
			rod(c+Vector3(f*(hubz-.05),cos(a)*rr*.185,sin(a)*rr*.185),c+Vector3(f*(hubz+.10),cos(a)*rr*.185,sin(a)*rr*.185),rr*.034,CHROME,6)
		rod(c+Vector3(f*(hubz-.02),0,0),c+Vector3(f*(hubz+.07),0,0),rr*.115,BLACK if d.get("chrome",0)!=2 else CHROME,16)
func spokes(c,rr,f,count,half0,half1,mat,twist,z0,z1,shift=0.):
	# Arms from the hub to the lip with a rounded, crowned face.
	for k in count:
		var a=TAU*k/count
		var rows=[]
		for j in 6:
			var t=j/5.
			var rad=lerpf(rr*.17,rr*.965,t)
			var ang=a+twist*t+shift*(1.-t)
			var half=lerpf(half0,half1,sin(t*PI*.5))*rr*(1.+.35*pow(t,6.))
			var at=c+Vector3(0,cos(ang)*rad,sin(ang)*rad)
			var side=Vector3(0,-sin(ang),cos(ang))*half
			var zz=f*(lerpf(z0,z1,t*t)-.06*sin(t*PI))
			rows.append(PackedVector3Array([at-side+Vector3(zz-f*.42,0,0),at-side*.96+Vector3(zz-f*.07,0,0),at-side*.70+Vector3(zz,0,0),at+Vector3(zz+f*.025,0,0),at+side*.70+Vector3(zz,0,0),at+side*.96+Vector3(zz-f*.07,0,0),at+side+Vector3(zz-f*.42,0,0)]))
		grid(rows,mat,c-Vector3(f*3.,0,0))
