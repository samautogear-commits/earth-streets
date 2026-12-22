extends RefCounted
# Original aircraft built from curves. Front is -Z, wheels stand at y 0. Colour alpha 1 is painted, 0 is not.
# Each design has a "skin" (hidden from the pilot's seat), a "frame" that always shows, and a "dash" for the pilot.
const Kit=preload("res://kit.gd")
const PAINT=Color(1,1,1,1)
const PALE=Color(.82,.84,.86,0)
const GREY=Color(.33,.35,.37,0)
const STEEL=Color(.62,.64,.67,0)
const BLACK=Color(.022,.023,.026,0)
const GLASS=Color(.025,.04,.052,0)
static var made={}
var k
func at(p,r=Vector3.ZERO): return Transform3D(Basis.from_euler(r),p)
func smooth(keys,z):
	var i=0
	while i<keys.size()-2 and z>keys[i+1][0]: i+=1
	var a=keys[maxi(0,i-1)]
	var b=keys[i]
	var c=keys[i+1]
	var d=keys[mini(keys.size()-1,i+2)]
	var t=clampf((z-b[0])/(c[0]-b[0]),0.,1.)
	var out=[]
	for j in range(1,4): out.append(cubic_interpolate(b[j],c[j],a[j],d[j],t))
	return [maxf(out[0],.004),maxf(out[1],.004),out[2]]
func spot(keys,z,a,lift=0.):
	var r=smooth(keys,z)
	return Vector3(cos(a)*(r[0]+lift),r[2]+sin(a)*(r[1]+lift),z)
func tri(ps,ns,p,n):
	# Every triangle faces the way its normals point.
	var mid=n[0]+n[1]+n[2]
	var good=(p[2]-p[0]).cross(p[1]-p[0]).dot(mid)>0.
	for i in ([0,1,2] if good else [0,2,1]):
		ps.append(p[i])
		ns.append(n[i])
func sheet(rows,normals,col,rough,metal,kind=0.):
	var ps=PackedVector3Array()
	var ns=PackedVector3Array()
	for i in rows.size()-1:
		for j in rows[i].size()-1:
			var p=[rows[i][j],rows[i][j+1],rows[i+1][j+1],rows[i+1][j]]
			var n=[normals[i][j],normals[i][j+1],normals[i+1][j+1],normals[i+1][j]]
			tri(ps,ns,[p[0],p[1],p[2]],[n[0],n[1],n[2]])
			tri(ps,ns,[p[0],p[2],p[3]],[n[0],n[2],n[3]])
	k.add(ps,ns,col,rough,metal,kind)
func patch(keys,z0,z1,a0,a1,col,rough=.4,metal=.2,lift=0.,nz=6,na=8,kind=0.,slope=0.):
	# Part of a hull's surface between two stations and two angles (degrees). slope leans the ends back.
	var rows=[]
	var normals=[]
	for i in nz+1:
		var row=PackedVector3Array()
		var nn=PackedVector3Array()
		for j in na+1:
			var a=deg_to_rad(lerpf(a0,a1,j/float(na)))
			var z=lerpf(z0,z1,i/float(nz))+slope*absf(sin(a))
			var p=spot(keys,z,a,lift)
			var u=spot(keys,z+.02,a,lift)-spot(keys,z-.02,a,lift)
			var v=spot(keys,z,a+.02,lift)-spot(keys,z,a-.02,lift)
			var n=u.cross(v).normalized()
			var c=Vector3(0,smooth(keys,z)[2],z)
			if n.dot(p-c)<0.: n=-n
			row.append(p)
			nn.append(n)
		rows.append(row)
		normals.append(nn)
	sheet(rows,normals,col,rough,metal,kind)
func hull(keys,col,belly=null,low=-150.,high=-30.,steps=26,z0=null,z1=null):
	# A whole body; the belly can have its own colour.
	var a=keys[0][0] if z0==null else z0
	var b=keys[-1][0] if z1==null else z1
	if belly==null: patch(keys,a,b,0.,360.,col,.28,.25,0.,steps,24)
	else:
		patch(keys,a,b,high,360.+low,col,.28,.25,0.,steps,18)
		patch(keys,a,b,low,high,belly,.35,.25,0.,steps,8)
	for z in [a,b]:
		var r=smooth(keys,z)
		if r[0]>.03: k.ball(at(Vector3(0,r[2],z)),Vector3(r[0]*2.,r[1]*2.,.05),col,.3,.2)
const AIRFOIL=[[0.,0.],[.03,.36],[.12,.78],[.32,1.],[.62,.66],[.85,.27],[1.,.02],[.85,-.12],[.55,-.32],[.3,-.42],[.1,-.36],[.03,-.2]]
func foil(root,tip,ca,cb,thick,up,col,tip_col=null,cut=.86,steps=6):
	# A wing or fin from its leading edge root to its leading edge tip.
	for part in ([[0.,1.,col]] if tip_col==null else [[0.,cut,col],[cut,1.,tip_col]]):
		var rows=[]
		var normals=[]
		for i in steps+1:
			var t=lerpf(part[0],part[1],i/float(steps))
			var chord=lerpf(ca,cb,t)
			# Rounded tip
			var fade=1. if t<.94 else sqrt(maxf(.02,1.-pow((t-.94)/.0605,2)))
			var row=PackedVector3Array()
			var nn=PackedVector3Array()
			for j in AIRFOIL.size()+1:
				var q=AIRFOIL[j%AIRFOIL.size()]
				var before=AIRFOIL[(j+AIRFOIL.size()-1)%AIRFOIL.size()]
				var next=AIRFOIL[(j+1)%AIRFOIL.size()]
				row.append(root.lerp(tip,t)+Vector3(0,0,(1.-fade)*chord*.35+q[0]*chord*lerpf(.6,1.,fade))+up*q[1]*thick*fade*lerpf(1.,cb/ca,t))
				var d=Vector2((next[0]-before[0])*chord,(next[1]-before[1])*thick)
				nn.append((up*d.x-Vector3(0,0,1)*d.y).normalized())
			rows.append(row)
			normals.append(nn)
		sheet(rows,normals,part[2],.3,.25)
func wings(root,tip,ca,cb,thick,col,tip_col=null,cut=.86):
	for f in [-1.,1.]: foil(root*Vector3(f,1,1),tip*Vector3(f,1,1),ca,cb,thick,Vector3.UP,col,tip_col,cut)
func fin(root,tip,ca,cb,thick,col,tip_col=null): foil(root,tip,ca,cb,thick,Vector3.RIGHT,col,tip_col,.7)
func wheel(p,r,w=.17,twin=0.):
	for s in ([0.] if twin==0. else [-twin,twin]):
		var c=p+Vector3(s,0,0)
		k.tube(c-Vector3(w*.5,0,0),c+Vector3(w*.5,0,0),r,r,BLACK,.9)
		k.tube(c-Vector3(w*.53,0,0),c+Vector3(w*.53,0,0),r*.5,r*.5,STEEL,.35,.7)
func leg(a,b,r=.05): k.tube(a,b,r,r*.85,STEEL,.35,.7)
func engine(p,r,length,col,open=true):
	# A jet engine pod: lip, fan, cowl and exhaust.
	var pod=[[p.z-length*.5,r*.92,r*.92,p.y],[p.z-length*.44,r,r,p.y],[p.z-length*.05,r*1.02,r*1.02,p.y],[p.z+length*.34,r*.74,r*.74,p.y],[p.z+length*.5,r*.5,r*.5,p.y]]
	var old=k
	k=Kit.new()
	hull(pod,col,null,0,0,12)
	patch(pod,p.z-length*.5,p.z-length*.43,0,360,STEEL,.15,.9,.012,2,20)
	k.tube(Vector3(0,p.y,p.z-length*.505),Vector3(0,p.y,p.z-length*.49),r*.80,r*.80,BLACK,.5)
	for j in 12:
		var a=j*TAU/12
		k.box(Transform3D(Basis(Vector3.BACK,a)*Basis(Vector3.UP,.5),Vector3(-sin(a)*r*.42,p.y+cos(a)*r*.42,p.z-length*.512)),Vector3(r*.17,r*.68,.012),GREY,.3,.8)
	k.ball(at(Vector3(0,p.y,p.z-length*.51)),Vector3(r*.4,r*.4,r*.5),STEEL,.25,.8)
	k.tube(Vector3(0,p.y,p.z+length*.46),Vector3(0,p.y,p.z+length*.6),r*.5,r*.36,GREY,.3,.85)
	var part=k
	k=old
	for i in part.v.size(): part.v[i].x+=p.x
	join(k,part)
func join(a,b):
	a.v.append_array(b.v)
	a.n.append_array(b.n)
	a.c.append_array(b.c)
	a.u.append_array(b.u)
	a.k.append_array(b.k)
func lights(span,y,z,tail):
	k.ball(at(Vector3(-span,y,z)),Vector3(.12,.09,.2),Color(.7,.03,.03,0),.2,0.,2.)
	k.ball(at(Vector3(span,y,z)),Vector3(.12,.09,.2),Color(.05,.6,.2,0),.2)
	k.ball(at(tail),Vector3(.1,.1,.1),Color(.7,.03,.03,0),.2,0.,2.)
func panel(eye,wide,far=.80):
	# What the pilot sees: coaming, instruments and the control wheel.
	k=Kit.new()
	var y=eye.y-.25
	var z=eye.z-far
	k.soft(at(Vector3(0,y,z-.04)),Vector3(wide,.05,.24),.02,Color(.05,.052,.056,0),.9)
	k.box(at(Vector3(0,y-.20,z+.04)),Vector3(wide*.97,.36,.03),Color(.10,.105,.11,0),.7)
	for j in 6:
		var p=Vector3((j%3-1)*.15+eye.x,y-.10-int(j/3)*.14,z+.06)
		k.tube(p-Vector3(0,0,.01),p+Vector3(0,0,.012),.062,.062,BLACK,.3)
		k.tube(p+Vector3(0,0,.012),p+Vector3(0,0,.014),.052,.052,Color(.05,.09,.12,0),.2,0.,3.)
		k.box(at(p+Vector3(0,.018,.017),Vector3(0,0,j*.7)),Vector3(.006,.05,.003),Color(.95,.95,.9,0),.4)
	k.tube(Vector3(eye.x,y-.24,z+.05),Vector3(eye.x,y-.18,z+.22),.018,.018,STEEL,.3,.7)
	k.box(at(Vector3(eye.x,y-.18,z+.23)),Vector3(.30,.03,.03),BLACK,.6)
	for f in [-1,1]: k.box(at(Vector3(eye.x+f*.15,y-.13,z+.23),Vector3(0,0,-f*.2)),Vector3(.03,.13,.03),BLACK,.6)
	return k
func blades(count,r):
	k=Kit.new()
	for j in count:
		var a=j*TAU/count
		var b=Basis(Vector3.BACK,a)
		k.box(Transform3D(b*Basis(Vector3.UP,.42),b*Vector3(0,r*.5,0)),Vector3(.13,r,.022),BLACK,.4,.3)
		k.box(Transform3D(b*Basis(Vector3.UP,.3),b*Vector3(0,r*.94,0)),Vector3(.115,r*.12,.024),Color(.85,.68,.1,0),.5)
	k.ball(at(Vector3(0,0,-.06)),Vector3(.36,.36,.52),PAINT,.2,.3)
	return k
func light_plane(f):
	# Single engined and small twin aircraft.
	var twin="twin" in f or f=="plane trimotor"
	var tri="trimotor" in f
	var biplane="biplane" in f
	var low=f=="plane sport" or (twin and not tri)
	var open=f in ["plane parasol","plane ultralight"] or biplane
	var old="legacy" in f or f in ["plane parasol","plane taildragger"]
	var bush=f in ["plane bush","plane short field"]
	var L=1.25 if tri else (1.1 if twin else (.9 if f in ["plane pocket trainer","plane ultralight"] else 1.))
	var W=1.18 if tri else (1.05 if twin else 1.)
	var nose=.62 if twin and not tri else 1.
	var body=[[-2.55*L,.24*nose,.24*nose,1.22],[-2.42*L,.42*nose,.38*nose,1.22],[-1.9*L,.50*W,.44,1.24],[-1.1*L,.55*W,.50,1.28],[0.,.58*W,.58,1.34],[1.1*L,.54*W,.54,1.38],[2.1*L,.36*W,.40,1.45],[3.4*L,.20,.25,1.56],[4.75*L,.05,.12,1.66]]
	var top=[[-1.12,.30,.03,1.70],[-.6,.50*W,.42,1.72],[.0,.54*W,.52,1.74],[.8,.50*W,.47,1.74],[1.5,.34*W,.28,1.70],[2.3*L,.10,.03,1.66]]
	var eye=Vector3(-.22 if not open and not low else 0.,1.90,.05)
	k=Kit.new()
	hull(body,PAINT,PALE,-165,-15,30,-1.05)
	for s in [-1,1]:
		var a=[-4,5] if s>0 else [175,184]
		patch(body,-1.0,4.3*L,a[0],a[1],PALE,.3,.2,.008,20,2)
	if not open:
		hull(top,PAINT if not low else GLASS,null,0,0,16)
		if low:
			for z in [-.42,.28,.9]: patch(top,z,z+.07,2,178,PAINT,.3,.3,.012,1,14)
		else:
			patch(top,-1.05,-.52,12,168,GLASS,.05,.3,.012,5,14)
			for row in [[-.44,.16],[.24,.80],[.88,1.40]]:
				patch(top,row[0],row[1],-6,48,GLASS,.05,.3,.012,4,5)
				patch(top,row[0],row[1],132,186,GLASS,.05,.3,.012,4,5)
	else:
		# Open cockpit: padded rim, little windscreen and headrest.
		for j in 16:
			var a=j*TAU/16
			var b=(j+1)*TAU/16
			k.tube(Vector3(cos(a)*.34,1.88,.05+sin(a)*.42),Vector3(cos(b)*.34,1.88,.05+sin(b)*.42),.045,.045,Color(.16,.09,.05,0),.8)
		k.ball(at(Vector3(0,1.86,.05)),Vector3(.62,.05,.78),BLACK,.95)
		k.ball(at(Vector3(0,1.92,.85)),Vector3(.40,.36,1.1),PAINT,.3,.2)
		k.box(at(Vector3(0,2.02,-.50),Vector3(-.5,0,0)),Vector3(.56,.32,.015),Color(.45,.55,.6,0),.05,.4)
	var skin=k
	k=Kit.new()
	if not twin or tri:
		hull(body,PAINT,PALE,-165,-15,12,null,-1.0)
		for f1 in [-1,1]:
			k.soft(at(Vector3(f1*.24,1.26,-2.47*L)),Vector3(.24,.16,.1),.04,BLACK,.7)
			k.tube(Vector3(f1*.36,.92,-1.9*L),Vector3(f1*.40,.80,-1.6*L),.045,.045,STEEL,.4,.8)
		k.ball(at(Vector3(0,1.00,-2.44*L)),Vector3(.18,.13,.1),Color(.9,.93,.95,0),.1,.1,1.)
	else: hull(body,PAINT,PALE,-165,-15,12,null,-1.0)
	var span=5.5 if not tri else 6.4
	var wy=2.30 if not low else .98
	if f=="plane parasol": wy=2.62
	if biplane: wy=2.62
	var chord=1.72 if bush or tri else (1.5 if not low else 1.62)
	var inner=0. if not low else .3
	var lead=-.72 if not low else -.55
	var tip_colour=PALE if not old else GREY
	wings(Vector3(inner,wy,lead),Vector3(span,wy+(.10 if not low else .42),lead+(.05 if not low else .22)),chord,chord*(.88 if not low else .62),.17 if not low else .20,PAINT,tip_colour)
	if biplane: wings(Vector3(.4,.96,lead+.45),Vector3(span*.92,1.10,lead+.5),chord*.92,chord*.86,.15,PAINT,tip_colour)
	# Struts and wires
	if not low:
		for s in [-1.,1.]:
			if biplane:
				for z in [-.45,.55]:
					leg(Vector3(s*3.7,1.08,z+.2),Vector3(s*3.7,2.62,z),.045)
					leg(Vector3(s*.42,1.70,z+.1),Vector3(s*.72,2.60,z),.035)
				for q in [[.6,1.02,3.7,2.6],[3.7,1.1,.7,2.58]]: k.tube(Vector3(s*q[0],q[1],.0),Vector3(s*q[2],q[3],.0),.009,.009,STEEL,.3,.8)
			elif wy>2.5:
				for z in [-.45,.5]:
					leg(Vector3(s*.44,1.60,z),Vector3(s*.6,2.60,z),.035)
					leg(Vector3(s*.5,1.05,z),Vector3(s*2.8,2.60,z),.045)
			else:
				leg(Vector3(s*.54*W,1.02,-.15),Vector3(s*2.9,2.30,-.28),.05)
				if bush or tri: leg(Vector3(s*.54*W,1.02,.0),Vector3(s*2.9,2.30,.42),.045)
	# Tail
	var tz=4.0*L
	wings(Vector3(.04,1.68,tz-.35),Vector3(1.75,1.72,tz-.05),1.02,.68,.10,PAINT,tip_colour)
	fin(Vector3(0,1.62,tz-.55),Vector3(0,3.02 if not old else 2.72,tz+(.35 if not old else .05)),1.38,.74 if not old else .95,.10,PAINT,tip_colour)
	# Wheels
	var rad=.36 if bush else (.30 if tri or twin else .25)
	for s in [-1.,1.]:
		leg(Vector3(s*.42,.98,.30),Vector3(s*1.12,rad,.42),.06)
		wheel(Vector3(s*1.2,rad,.42),rad,.24 if bush else .16)
		if f in ["plane sport","plane trainer","plane pocket trainer"]: k.ball(at(Vector3(s*1.2,rad+.05,.50)),Vector3(.27,.38,1.0),PAINT,.3,.2)
	leg(Vector3(0,.95,-1.75*L),Vector3(0,rad*.9,-1.85*L),.05)
	wheel(Vector3(0,rad*.9,-1.88*L),rad*.9,.14)
	lights(span,wy+(.1 if not low else .42),lead+.4,Vector3(0,3.02 if not old else 2.72,tz+.7))
	var props=[]
	var r=1.0 if not old else 1.08
	if not twin or tri: props.append([Vector3(0,1.22,-2.62*L),2 if not tri else 3,r*.98])
	if twin:
		var ex=1.75 if not tri else 2.1
		var ey=1.18 if not tri else 1.86
		for s in [-1.,1.]:
			var pod=[[-1.72,.2,.2,ey],[-1.62,.33,.32,ey],[-1.0,.37,.37,ey],[0.,.31,.34,ey],[1.1,.05,.08,ey+.02]]
			var keep=k
			k=Kit.new()
			hull(pod,PAINT,PALE,-165,-15,12)
			k.soft(at(Vector3(0,ey+.02,-1.66)),Vector3(.42,.13,.1),.04,BLACK,.7)
			if tri:
				for z in [-.6,.3]: leg(Vector3(0,ey+.3,z),Vector3(0,2.3,z),.05)
			for i in k.v.size(): k.v[i].x+=s*ex
			join(keep,k)
			k=keep
			props.append([Vector3(s*ex,ey,-1.80),3,.86])
	var frame=k
	return {"skin":skin,"frame":frame,"dash":panel(eye,.98 if not open else .7),"props":props,"eye":eye,"cam":1.}
func hauler(f):
	# High wing turboprops: commuter, stretched commuter and cargo.
	var cargo="cargo" in f
	var L=1.15 if "stretch" in f else 1.
	var R=1.28 if cargo else .92
	var cy=.62+R
	var body=[[-5.4*L,.10,.10,cy-.22],[-5.2*L,R*.45,R*.42,cy-.18],[-4.5*L,R*.82,R*.80,cy-.05],[-3.6*L,R,R,cy],[1.4*L,R,R,cy],[3.4*L,R*.74,R*.72,cy+.22],[5.2*L,R*.34,R*.36,cy+.58],[6.3*L,.08,.14,cy+.80]]
	var eye=Vector3(-.30,cy+R*.42,-4.35*L)
	k=Kit.new()
	hull(body,PALE,PAINT,-168,-12,34)
	patch(body,-4.62*L,-4.12*L,28,152,GLASS,.05,.3,.012,3,16,0.,-.12)
	for s in [0,1]:
		var a=[-6,6] if s==0 else [174,186]
		patch(body,-5.0*L,5.2*L,a[0],a[1],PAINT,.28,.25,.010,24,2)
		var side=[14,34] if s==0 else [146,166]
		if cargo:
			for z in [-2.9,2.0]: patch(body,z,z+.36,side[0],side[1],GLASS,.05,.3,.012,2,3)
		else:
			for j in int(9*L): patch(body,-3.3*L+j*.56,-3.02*L+j*.56,side[0],side[1],GLASS,.05,.3,.012,2,3)
		patch(body,-3.72*L,-3.69*L,-30 if s==0 else 210,48 if s==0 else 132,BLACK,.6,0.,.012,1,6)
	var skin=k
	k=Kit.new()
	var span=7.4
	var wy=cy+R*.98
	wings(Vector3(0,wy,-1.35),Vector3(span,wy+.12,-.95),1.9,1.05,.24,PALE,PAINT)
	k.ball(at(Vector3(0,wy-.05,-.4)),Vector3(R*1.5,.5,3.4),PALE,.3,.2)
	var props=[]
	for x in ([2.5,4.7] if cargo else [2.45]):
		for s in [-1.,1.]:
			var ey=wy-.12
			var pod=[[-2.9,.2,.2,ey],[-2.75,.36,.38,ey],[-1.9,.40,.44,ey],[-.4,.34,.38,ey],[1.0,.06,.1,ey+.05]]
			var keep=k
			k=Kit.new()
			hull(pod,PAINT,PALE,-165,-15,14)
			k.soft(at(Vector3(0,ey-.24,-2.82)),Vector3(.36,.14,.12),.05,BLACK,.7)
			k.tube(Vector3(.36,ey-.02,-1.2),Vector3(.42,ey-.02,-.8),.09,.09,GREY,.4,.8)
			for i in k.v.size(): k.v[i].x+=s*x
			join(keep,k)
			k=keep
			props.append([Vector3(s*x,ey,-3.0),4 if not cargo else 6,1.08])
	var tz=5.1*L
	var fy=cy+R*.55
	fin(Vector3(0,fy,tz-1.4),Vector3(0,fy+2.5,tz-.15),2.3,1.2,.17,PAINT)
	wings(Vector3(.02,fy+2.45,tz-.25),Vector3(2.5,fy+2.5,tz+.15),1.15,.7,.12,PALE,PAINT)
	for s in [-1.,1.]:
		k.ball(at(Vector3(s*R*.98,cy-R*.72,.55)),Vector3(.75,.62,2.6),PALE,.3,.2)
		leg(Vector3(s*R*.98,cy-R*.8,.55),Vector3(s*(R+.12),.32,.55),.08)
		wheel(Vector3(s*(R+.12),.32,.35 if cargo else .55),.32,.2,.14)
		if cargo: wheel(Vector3(s*(R+.12),.32,1.05),.32,.2,.14)
	leg(Vector3(0,cy-R*.8,-3.9*L),Vector3(0,.27,-3.95*L),.07)
	wheel(Vector3(0,.27,-3.95*L),.27,.15,.12)
	k.ball(at(Vector3(0,cy-R*.62,-4.85*L)),Vector3(.2,.16,.2),Color(.9,.93,.95,0),.1,.1,1.)
	lights(span,wy+.12,-.6,Vector3(0,fy+2.6,tz+.95))
	var frame=k
	return {"skin":skin,"frame":frame,"dash":panel(eye,1.5),"props":props,"eye":eye,"cam":1.15}
func liner(f):
	# Swept wing jets: executive, regional and jumbo.
	var big="jumbo" in f
	var small="executive" in f
	var R=.80 if small else (1.18 if big else 1.0)
	var cy=.72+R+(.55 if big else 0.)
	var z0=-5.6 if small else (-10.6 if big else -8.4)
	var z1=5.6 if small else (11.2 if big else 8.6)
	var body=[[z0,.05,.05,cy-R*.24],[z0+.28,R*.36,R*.34,cy-R*.22],[z0+1.0,R*.70,R*.70,cy-R*.12],[z0+2.2,R*.96,R*.97,cy-.01],[z0+3.2,R,R,cy],[z1-(4.2 if not small else 2.9),R,R,cy],[z1-2.,R*.70,R*.70,cy+R*.22],[z1-.6,R*.28,R*.30,cy+R*.52],[z1,.05,.07,cy+R*.62]]
	var eye=Vector3(-R*.32,cy+R*.50,z0+(1.75 if not small else 1.6))
	k=Kit.new()
	hull(body,PALE,PAINT,-150,-30,44)
	if big:
		var hump=[[z0+1.2,.10,.05,cy+R*.62],[z0+2.2,R*.66,R*.62,cy+R*.62],[z0+3.4,R*.74,R*.80,cy+R*.62],[z0+7.0,R*.70,R*.70,cy+R*.60],[z0+9.2,R*.3,R*.12,cy+R*.62]]
		hull(hump,PALE,null,0,0,18)
		eye=Vector3(-.35,cy+R*1.12,z0+2.35)
		patch(hump,z0+1.85,z0+2.2,30,150,GLASS,.05,.3,.012,3,14,0.,-.10)
		for s in [[16,34],[146,164]]:
			for j in 9: patch(hump,z0+3.0+j*.42,z0+3.16+j*.42,s[0],s[1],GLASS,.05,.3,.012,1,2)
	else: patch(body,z0+1.15,z0+1.62,30,150,GLASS,.05,.3,.012,3,16,0.,-.12)
	for s in [0,1]:
		var a=[-9,-3] if s==0 else [183,189]
		patch(body,z0+.6,z1-1.0,a[0],a[1],PAINT,.28,.25,.010,30,2)
		var side=[9,25] if s==0 else [155,171]
		var gap=.56 if small else .40
		var n=int((z1-z0-(5.6 if small else 7.4))/gap)
		for j in n: patch(body,z0+2.7+j*gap,z0+2.7+j*gap+gap*.46,side[0],side[1],GLASS,.05,.3,.012,1,2)
		for z in ([z0+2.35] if small else [z0+2.35,z1-4.5]):
			for d in [0.,.42]: patch(body,z+d,z+d+.02,-22 if s==0 else 202,42 if s==0 else 138,BLACK,.6,0.,.012,1,6)
	var skin=k
	k=Kit.new()
	var span=6.2 if small else (11.4 if big else 8.2)
	var mid=(z0+z1)*.5
	var ca=2.3 if small else (4.6 if big else 3.2)
	var sweep=2.3 if small else (5.2 if big else 3.6)
	var wy=cy-R*.72
	var up=.45 if small else .95
	var lead=mid-ca*.55
	wings(Vector3(R*.45,wy,lead),Vector3(span,wy+up,lead+sweep),ca,ca*.30,.26 if not big else .4,PALE,STEEL,.93)
	k.ball(at(Vector3(0,wy-.02,mid+.2)),Vector3(R*1.75,R*.8,ca*1.7),PALE,.3,.2)
	for s in [-1.,1.]:
		foil(Vector3(s*(span-.06),wy+up,lead+sweep+.05),Vector3(s*(span+.22),wy+up+(.75 if not big else 1.1),lead+sweep+.75),ca*.28,ca*.12,.05,Vector3.RIGHT,PAINT)
	var fy=cy+R*.62
	var tall=2.3 if small else (3.9 if big else 2.9)
	fin(Vector3(0,fy,z1-(2.6 if small else (4.3 if big else 3.4))),Vector3(0,fy+tall,z1-.4),2.2 if small else (3.9 if big else 3.0),1.0 if small else 1.4,.18,PAINT)
	if big: wings(Vector3(.1,cy+R*.45,z1-2.9),Vector3(4.2,cy+R*.75,z1-.9),2.3,.9,.18,PALE)
	else: wings(Vector3(.02,fy+tall-.05,z1-.75),Vector3(2.3 if small else 3.0,fy+tall,z1-.05),1.2,.6,.12,PALE)
	if big:
		for s in [-1.,1.]:
			for row in [[3.9,.62],[7.2,.56]]:
				var ez=lead+sweep*(row[0]/span)-.55
				var ey=wy+up*(row[0]/span)-.82
				engine(Vector3(s*row[0],ey,ez),row[1],2.5,PALE)
				k.soft(at(Vector3(s*row[0],ey+.60,ez+.75)),Vector3(.13,.55,1.9),.05,PALE,.3,.2)
	else:
		for s in [-1.,1.]:
			engine(Vector3(s*(R+.50),cy+R*.42,z1-(3.4 if small else 4.3)),.40 if small else .52,2.0 if small else 2.6,PAINT)
			k.box(at(Vector3(s*(R+.08),cy+R*.36,z1-(3.3 if small else 4.1))),Vector3(.55,.10,1.1),PALE,.3,.2)
	var wr=.27 if small else .38
	for s in [-1.,1.]:
		var gx=1.5 if small else (2.1 if big else 1.9)
		leg(Vector3(s*gx,wy+.1,mid+.7),Vector3(s*gx,wr,mid+.8),.09)
		for z in ([0.] if small else [-.42,.42]): wheel(Vector3(s*gx,wr,mid+.8+z),wr,.2,.17)
		k.box(at(Vector3(s*(gx+.32),wy-.45,mid+.8)),Vector3(.03,.7,.8),PALE,.3,.2)
	leg(Vector3(0,cy-R*.7,z0+1.9),Vector3(0,wr*.8,z0+1.8),.08)
	wheel(Vector3(0,wr*.8,z0+1.8),wr*.8,.15,.13)
	k.ball(at(Vector3(0,cy-R*.95,z0+2.3)),Vector3(.24,.14,.2),Color(.9,.93,.95,0),.1,.1,1.)
	lights(span,wy+up,lead+sweep+.3,Vector3(0,fy+tall,z1+.45))
	var frame=k
	return {"skin":skin,"frame":frame,"dash":panel(eye,1.3),"props":[],"eye":eye,"cam":1.25 if not big else 1.5}
func fighter(f):
	# The fast ones: a twin tailed fighter and a delta.
	var delta="delta" in f
	var cy=1.45
	var body=[[-6.4,.02,.02,cy-.05],[-5.6,.17,.16,cy-.03],[-4.4,.38,.36,cy],[-3.0,.55,.50,cy+.03],[-1.0,.78,.54,cy],[1.6,.92,.52,cy],[3.6,.80,.46,cy],[4.7,.62,.38,cy]]
	var bubble=[[-4.2,.08,.03,cy+.26],[-3.5,.30,.38,cy+.32],[-2.7,.35,.50,cy+.34],[-1.8,.30,.38,cy+.38],[-.6,.12,.06,cy+.44]]
	var eye=Vector3(0,cy+.66,-2.75)
	k=Kit.new()
	hull(body,PAINT,PALE,-165,-15,20,-4.4)
	hull(bubble,Color(.10,.085,.04,0),null,0,0,16)
	patch(bubble,-3.45,-3.39,4,176,PAINT,.3,.2,.012,1,12)
	var skin=k
	k=Kit.new()
	hull(body,PAINT,PALE,-165,-15,12,null,-4.35)
	k.tube(Vector3(0,cy-.05,-6.35),Vector3(0,cy-.05,-7.0),.02,.008,STEEL,.3,.8)
	for s in [-1.,1.]:
		# Intakes and exhausts
		k.soft(at(Vector3(s*.80,cy-.10,-1.35)),Vector3(.50,.62,3.2),.12,PAINT,.32,.25)
		k.soft(at(Vector3(s*.80,cy-.10,-2.94)),Vector3(.40,.50,.06),.02,BLACK,.8)
		var ex=.40
		k.tube(Vector3(s*ex,cy,4.4),Vector3(s*ex,cy,5.5),.40,.31,GREY,.35,.85)
		k.tube(Vector3(s*ex,cy,5.46),Vector3(s*ex,cy,5.52),.27,.27,Color(1.,.35,.1,0),.4,0.,2.)
	if delta:
		wings(Vector3(.6,cy-.05,-2.6),Vector3(4.9,cy-.08,3.0),6.4,.9,.20,PAINT,PALE,.9)
		wings(Vector3(.62,cy+.22,-3.5),Vector3(1.9,cy+.26,-2.7),1.0,.35,.06,PAINT)
		fin(Vector3(0,cy+.40,1.6),Vector3(0,cy+2.5,4.1),3.0,1.0,.13,PAINT,PALE)
	else:
		wings(Vector3(.5,cy+.05,-2.8),Vector3(1.3,cy+.05,-.7),3.0,1.2,.10,PAINT)
		wings(Vector3(.7,cy,-.6),Vector3(4.9,cy-.05,1.7),3.2,1.0,.17,PAINT,PALE,.9)
		wings(Vector3(.7,cy-.02,3.6),Vector3(2.7,cy-.06,4.9),1.7,.8,.10,PAINT,PALE)
		for s in [-1.,1.]: foil(Vector3(s*.78,cy+.32,2.4),Vector3(s*1.25,cy+2.2,3.9),2.0,.95,.10,Vector3.RIGHT,PAINT,PALE,.8)
	for s in [-1.,1.]:
		leg(Vector3(s*.75,cy-.4,1.0),Vector3(s*1.05,.32,1.1),.08)
		wheel(Vector3(s*1.12,.32,1.1),.32,.2)
	leg(Vector3(0,cy-.4,-3.2),Vector3(0,.25,-3.3),.06)
	wheel(Vector3(0,.25,-3.3),.25,.15)
	k.ball(at(Vector3(0,.78,-3.25)),Vector3(.15,.15,.12),Color(.9,.93,.95,0),.1,.1,1.)
	lights(4.9,cy-.05,2.0 if not delta else 3.4,Vector3(0,cy+.45,4.6))
	var frame=k
	return {"skin":skin,"frame":frame,"dash":panel(eye,.62,.74),"props":[],"eye":eye,"cam":1.}
func design(f):
	Kit.prepare()
	if "jumbo" in f or "executive" in f or "regional" in f: return liner(f)
	if "commuter" in f or "cargo" in f: return hauler(f)
	if "jet" in f: return fighter(f)
	return light_plane(f)
static var disc
static func fit(town,n,rotor,c,f):
	# Dresses node n as aircraft family f. The first propeller hangs on rotor, the others copy its turn.
	if not made.has(f):
		var d=new().design(f)
		var row={"props":[],"eye":d.eye,"cam":d.cam}
		for part in ["skin","frame","dash"]: row[part]=d[part].mesh(null)
		for p in d.props:
			var key="blades%d"%p[1]
			if not made.has(key): made[key]=new().blades(p[1],1.).mesh(null)
			row.props.append([p[0],made[key],p[2]])
		made[f]=row
	var row=made[f]
	var coat=town.coat(c)
	var parts={}
	for part in ["skin","frame","dash"]:
		var m=MeshInstance3D.new()
		n.add_child(m)
		m.mesh=row[part]
		m.material_override=coat
		m.visibility_range_end=1600 if part!="dash" else 30
		parts[part]=m
	parts.dash.visible=false
	if disc==null:
		disc=CylinderMesh.new()
		disc.top_radius=1.
		disc.bottom_radius=1.
		disc.height=.01
		disc.radial_segments=28
		disc.material=StandardMaterial3D.new()
		disc.material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		disc.material.albedo_color=Color(.12,.13,.14,.16)
		disc.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		disc.material.cull_mode=BaseMaterial3D.CULL_DISABLED
	var props=[]
	var discs=[]
	for i in row.props.size():
		var p=row.props[i]
		var hub=rotor
		if i>0:
			hub=Node3D.new()
			n.add_child(hub)
			props.append(hub)
		hub.position=p[0]
		var m=MeshInstance3D.new()
		hub.add_child(m)
		m.mesh=p[1]
		m.scale=Vector3(p[2],p[2],1)
		m.material_override=coat
		m.visibility_range_end=900
		var blur=MeshInstance3D.new()
		hub.add_child(blur)
		blur.mesh=disc
		blur.rotation.x=PI*.5
		blur.scale=Vector3(p[2],1,p[2])
		blur.visible=false
		blur.visibility_range_end=500
		discs.append(blur)
	n.set_meta("plane",parts)
	n.set_meta("props",props)
	n.set_meta("discs",discs)
	n.set_meta("eye",row.eye)
	n.set_meta("cam",row.cam)
