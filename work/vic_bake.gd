extends SceneTree
# Builds the 2011 Crown Victoria Police Interceptor once and stores it as ready-made meshes.
# Metres; front is -Z, right is +X. Real figures: 5.385 long, 1.963 wide, 1.443 high, 2.913 wheelbase.
var Kit
const N=2.7
const NR=3.1
const LF=.66
const LR=.58
const WZ=[-1.64,1.273]
const WY=.352
const FRONT=[[.16,-2.50],[.20,-2.585],[.26,-2.655],[.34,-2.685],[.46,-2.692],[.52,-2.688],[.545,-2.672],[.558,-2.640],[.566,-2.603],[.60,-2.590],[.70,-2.560],[.76,-2.532],[.80,-2.50]]
const REAR=[[.20,2.55],[.25,2.62],[.34,2.683],[.48,2.692],[.53,2.686],[.556,2.662],[.570,2.622],[.60,2.608],[.80,2.578],[.92,2.538],[1.0,2.49]]
const SIDE=[[.16,.865],[.22,.915],[.30,.947],[.45,.976],[.58,.9815],[.72,.975],[.86,.957],[1.02,.925]]
const TOP=[[-2.55,.808],[-2.40,.830],[-2.1,.866],[-1.64,.918],[-1.0,.962],[0.,.985],[1.2,1.008],[2.0,1.022],[2.35,1.010],[2.55,.985]]
const CROWN=[[-2.5,.014],[-2.2,.040],[-1.6,.066],[-1.0,.072],[1.6,.040],[2.5,.022]]
const RAD=[[-2.52,.026],[-2.3,.045],[-1.9,.075],[2.1,.075],[2.45,.045]]
const LOW=[[-2.6,.19],[-2.1,.20],[-1.2,.235],[.9,.24],[1.7,.27],[2.6,.255]]
const BLACK=Color(.012,.012,.013)
const PLASTIC=Color(.022,.022,.024)
const CHROME=Color(.80,.81,.83)
const GREY=Color(.10,.10,.105)
var edge=PackedVector2Array()
func pch(k,x):
	# Smooth curve through the key points that never overshoots.
	if x<=k[0][0]: return k[0][1]
	var n=k.size()
	if x>=k[n-1][0]: return k[n-1][1]
	var i=0
	while x>k[i+1][0]: i+=1
	var h=k[i+1][0]-k[i][0]
	var d=(k[i+1][1]-k[i][1])/h
	var m=[d,d]
	if i>0:
		var q=(k[i][1]-k[i-1][1])/(k[i][0]-k[i-1][0])
		m[0]=0. if q*d<=0 else 2.*q*d/(q+d)
	if i<n-2:
		var q=(k[i+2][1]-k[i+1][1])/(k[i+2][0]-k[i+1][0])
		m[1]=0. if q*d<=0 else 2.*q*d/(q+d)
	var t=(x-k[i][0])/h
	return k[i][1]+h*(t*m[0]+t*t*(3.*d-2.*m[0]-m[1])+t*t*t*(m[0]+m[1]-2.*d))
func barrel(z): return 1.-.021*pow(absf(z)/2.3,2.4)
func bare(s,y):
	var zf=pch(FRONT,y)
	var zr=pch(REAR,y)
	var w=pch(SIDE,y)
	var x=w
	var z
	if s<1.:
		var a=s*PI*.5
		x=w*pow(sin(a),2./N)
		z=zf+LF*(1.-pow(maxf(cos(a),0.),2./N))
	elif s<=2.: z=lerpf(zf+LF,zr-LR,s-1.)
	else:
		var a=(3.-s)*PI*.5
		x=w*pow(maxf(sin(a),0.),2./NR)
		z=zr-LR*(1.-pow(maxf(cos(a),0.),2./NR))
	x*=barrel(z)
	for wz in WZ:
		var d=Vector2(z-wz,y-WY).length()-.402
		x+=.013*(1. if d<0. else exp(-d*d*230.))*clampf(x*3.-1.8,0,1)
	return Vector3(x,y,z)
func skin(s,y,lift=0.):
	var p=bare(s,y)
	if lift==0.: return p
	var t=bare(minf(s+.004,3.),y)-bare(maxf(s-.004,0.),y)
	return p+Vector3(t.z,0,-t.x).normalized()*lift
func sx(x,y,back=false):
	# Where on the outline a given sideways position lies.
	var w=pch(SIDE,y)*.985
	var a=asin(clampf(pow(clampf(x/w,0.,1.),(NR if back else N)*.5),0.,1.))/(PI*.5)
	return 3.-a if back else a
func sz(z,y,back=false):
	if back: return 3.-acos(pow(clampf(1.-(pch(REAR,y)-z)/LR,0.,1.),NR*.5))/(PI*.5)
	return acos(pow(clampf(1.-(z-pch(FRONT,y))/LF,0.,1.),N*.5))/(PI*.5)
func x_at(z,y):
	var a=pch(FRONT,y)+LF
	var b=pch(REAR,y)-LR
	if z<a: return bare(sz(z,y),y).x
	if z>b: return bare(sz(z,y,true),y).x
	return bare(1.+(z-a)/(b-a),y).x
func rim(s):
	# Height where the side ends and the top panels begin.
	var z=bare(s,.80).z
	return pch(TOP,z)-pch(RAD,z)
func deck(x,z):
	var ax=absf(x)
	var h=pch(TOP,z)+pch(CROWN,z)*(1.-pow(minf(1.,ax/.94),2.))
	if z<-.9:
		# Raised centre of the bonnet, between two creases that spread towards the windscreen.
		var c=lerpf(.43,.66,smoothstep(-2.5,-1.05,z))
		h+=.016*(1.-smoothstep(c-.012,c+.055,ax))*smoothstep(-2.53,-2.2,z)
	var d=9.
	var q=Vector2(ax,z)
	for i in range(1,edge.size()):
		var g=Geometry2D.get_closest_point_to_segment(q,edge[i-1],edge[i]).distance_squared_to(q)
		if g<d: d=g
	d=sqrt(d)
	var r=pch(RAD,z)
	if d<r: h-=r*(1.-sqrt(maxf(0.,1.-pow(1.-d/r,2.))))
	return h
func smin(a,b,k):
	var h=maxf(k-absf(a-b),0.)/k
	return minf(a,b)-h*h*k*.25
func cabin(x,z):
	var ax=absf(x)
	var d=.918-.034*smoothstep(.9,1.7,z)-.02*smoothstep(-.7,-1.1,z)-ax
	var dd=minf(d,.66)
	var side=.968+.03*smoothstep(0.,1.6,z)+1.78*dd-1.32*dd*dd
	var a=z+1.075-.17*pow(ax/.8,2.)
	var shield=1.0+a*.605-.10*a*a
	var roof=1.443-.045*pow(ax/.6,2.)-.030*pow((z-.2)/.7,2.)
	var b=1.655-.13*pow(ax/.7,2.)-z
	var back=1.055+b*.565-.125*b*b
	return smin(smin(smin(shield,roof,.06),back,.07),side,.05)
# ---- Mesh helpers ----
func grid(k,rows,col,rough,metal,kind,out=null,extra=null,uv=null):
	# rows of points; the normal faces away from "out" (a point), or as wound when null.
	var m=rows.size()
	var n=rows[0].size()
	var ns=[]
	var vote=0.
	for j in m:
		var r=PackedVector3Array()
		for i in n:
			var c=(rows[j][mini(i+1,n-1)]-rows[j][maxi(i-1,0)]).cross(rows[mini(j+1,m-1)][i]-rows[maxi(j-1,0)][i])
			c=c.normalized() if c.length_squared()>1e-16 else Vector3.ZERO
			r.append(c)
			if out!=null: vote+=c.dot(rows[j][i]-out)
		ns.append(r)
	var f=-1. if vote<0. else 1.
	for j in m:
		for i in n:
			if ns[j][i]==Vector3.ZERO:
				for o in [[0,1],[0,-1],[1,0],[-1,0],[0,2],[0,-2]]:
					var jj=clampi(j+o[0],0,m-1)
					var ii=clampi(i+o[1],0,n-1)
					if ns[jj][ii]!=Vector3.ZERO: ns[j][i]=ns[jj][ii]
	for j in m-1:
		for i in n-1:
			var t=[[j,i],[j,i+1],[j+1,i+1],[j,i],[j+1,i+1],[j+1,i]]
			if f>0: t.reverse()
			for e in t:
				k.v.append(rows[e[0]][e[1]])
				k.n.append(ns[e[0]][e[1]]*f)
				k.c.append(col)
				k.u.append(Vector2(metal,rough) if uv==null else uv.call(e[1]/float(n-1),e[0]/float(m-1)))
				k.k.append(Vector2(kind,0.) if extra==null else (extra[e[0]][e[1]] if extra is Array else Vector2(kind,extra)))
func patch(k,q,nx,ny,lift,col,rough,metal,kind=0.,extra=null,uv=null):
	# q: four (place, height) corners on the bodywork, starting low and inside.
	var rows=[]
	for j in ny+1:
		var r=PackedVector3Array()
		for i in nx+1:
			var a=q[0].lerp(q[1],i/float(nx)).lerp(q[3].lerp(q[2],i/float(nx)),j/float(ny))
			r.append(skin(a.x,a.y,lift))
		rows.append(r)
	grid(k,rows,col,rough,metal,kind,Vector3(0,.5,0),extra,uv)
func wall(k,q,n,l0,l1,col,rough,metal,kind=0.,sides=4):
	# Three sides only where the piece carries on across the middle of the car.
	var loop=[]
	for e in sides:
		for i in n: loop.append(q[e].lerp(q[(e+1)%4],i/float(n)))
	loop.append(q[sides%4])
	var rows=[PackedVector3Array(),PackedVector3Array()]
	var mid=Vector3.ZERO
	for a in loop:
		rows[0].append(skin(a.x,a.y,l0))
		rows[1].append(skin(a.x,a.y,l1))
		mid+=rows[0][-1]/loop.size()
	grid(k,rows,col,rough,metal,kind,mid)
	for i in range(k.n.size()-(loop.size()-1)*6,k.n.size()): k.n[i]=-k.n[i]
func mirrored(k):
	var size=k.v.size()
	for t in range(0,size,3):
		for i in [t,t+2,t+1]:
			k.v.append(k.v[i]*Vector3(-1,1,1))
			k.n.append(k.n[i]*Vector3(-1,1,1))
			k.c.append(k.c[i])
			k.u.append(k.u[i])
			k.k.append(k.k[i])
func label(k,o,right,up,rect,kind=0.):
	# A flat picture from the artwork sheet, centred at o.
	var a=rect.position/2048.
	var b=rect.end/2048.
	var n=right.cross(up).normalized()
	for e in [[-1,-1,a.x,b.y],[1,1,b.x,a.y],[1,-1,b.x,b.y],[-1,-1,a.x,b.y],[-1,1,a.x,a.y],[1,1,b.x,a.y]]:
		k.v.append(o+right*.5*e[0]+up*.5*e[1])
		k.n.append(n)
		k.c.append(Color.WHITE)
		k.u.append(Vector2(e[2],e[3]))
		k.k.append(Vector2(kind,0))
func store(m,k,mat):
	if k.v.is_empty(): return
	var st=SurfaceTool.new()
	var raw=ArrayMesh.new()
	raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,k.arrays())
	st.create_from(raw,0)
	st.index()
	st.commit(m)
	m.surface_set_material(m.get_surface_count()-1,mat)
func hoop(k,o,axis,r,thick,col,rough,metal,kind=0.,n=40,from=0.,to=TAU):
	var x=axis.cross(Vector3.UP if absf(axis.y)<.9 else Vector3.RIGHT).normalized()
	var y=axis.cross(x).normalized()
	for i in n:
		var a=lerpf(from,to,i/float(n))
		var b=lerpf(from,to,(i+1)/float(n))
		k.tube(o+(x*cos(a)+y*sin(a))*r,o+(x*cos(b)+y*sin(b))*r,thick,thick,col,rough,metal,kind)
func soft(k,t,size,r,col,rough=.6,metal=0.,kind=0.):
	# Box with truly round edges; more steps where the rounding is large.
	r=minf(r,minf(size.x,minf(size.y,size.z))*.499)
	var m=7 if r>.03 else (4 if r>.012 else 2)
	var core=size*.5-Vector3.ONE*r
	var rows=[]
	var ns=[]
	for h in 2:
		for i in m+1:
			var b=(-PI*.5+i*PI*.5/m) if h==0 else i*PI*.5/m
			var l=PackedVector3Array()
			var o=PackedVector3Array()
			for q in 4:
				for j in m+1:
					var a=q*PI*.5+j*PI*.5/m
					var d=Vector3(cos(a)*cos(b),sin(b),sin(a)*cos(b))
					l.append(t*(Vector3(core.x*(1. if q in [0,3] else -1.),core.y*(-1. if h==0 else 1.),core.z*(1. if q<2 else -1.))+d*r))
					o.append((t.basis*d).normalized())
			l.append(l[0])
			o.append(o[0])
			rows.append(l)
			ns.append(o)
	stitch(k,rows,ns,col,rough,metal,kind)
	for y in [-1.,1.]:
		var c=[]
		for e in [[-1,-1],[1,-1],[1,1],[-1,1]]: c.append(t*Vector3(e[0]*core.x,y*size.y*.5,e[1]*core.z))
		k.quad(c[0],c[1],c[2],c[3],(t.basis*Vector3(0,y,0)).normalized(),col,rough,metal,kind)
func stitch(k,rows,ns,col,rough,metal,kind):
	for i in rows.size()-1:
		for j in rows[0].size()-1:
			for e in [[i,j],[i,j+1],[i+1,j+1],[i,j],[i+1,j+1],[i+1,j]]:
				k.v.append(rows[e[0]][e[1]])
				k.n.append(ns[e[0]][e[1]])
				k.c.append(col)
				k.u.append(Vector2(metal,rough))
				k.k.append(Vector2(kind,0))
func pipe(k,line,r,col,rough,metal,kind=0.,sides=12):
	# Smooth round tube along any line of points.
	var rows=[]
	var ns=[]
	var up=Vector3.UP
	for i in line.size():
		var d=(line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
		if line[0].distance_to(line[-1])<.0001 and i in [0,line.size()-1]: d=(line[1]-line[-2]).normalized()
		if i==0: up=Vector3.UP if absf(d.y)<.8 else Vector3.RIGHT
		var x=d.cross(up).normalized()
		up=x.cross(d).normalized()
		var l=PackedVector3Array()
		var o=PackedVector3Array()
		for j in sides+1:
			var q=x*cos(TAU*j/sides)+up*sin(TAU*j/sides)
			l.append(line[i]+q*r)
			o.append(q)
		rows.append(l)
		ns.append(o)
	stitch(k,rows,ns,col,rough,metal,kind)
func ring(k,o,axis,r,thick,col,rough,metal,n=48,kind=0.):
	var x=axis.cross(Vector3.UP if absf(axis.y)<.9 else Vector3.RIGHT).normalized()
	var y=axis.cross(x).normalized()
	var line=[]
	for i in n+1: line.append(o+(x*cos(TAU*i/n)+y*sin(TAU*i/n))*r)
	pipe(k,line,thick,col,rough,metal,kind)
func at(p,rot=Vector3.ZERO): return Transform3D(Basis.from_euler(rot),p)
# ---- Bodywork ----
func shell(k,fine):
	var ss=[]
	for i in (84 if fine else 18)+1: ss.append(i/(84. if fine else 18.))
	for i in range(1,(70 if fine else 18)): ss.append(1.+i/(70. if fine else 18.))
	for i in (84 if fine else 18)+1: ss.append(2.+i/(84. if fine else 18.))
	var fixed=[0.,.215,.24,.27,.30,.34,.38,.42,.46,.49,.51,.525,.536,.546,.553,.559,.564,.569,.576,.59] if fine else [0.,.26,.36,.48,.545,.566,.59]
	var ups=13 if fine else 5
	var rows=[]
	var marks=[]
	for s in ss:
		var top=rim(s)
		var low=pch(LOW,bare(s,.3).z)
		var r=PackedVector3Array()
		var m=PackedVector2Array()
		for y in fixed:
			var h=maxf(y,low)
			r.append(skin(s,h))
			m.append(Vector2(s,h))
		for i in range(1,ups+1):
			var h=lerpf(.59,top,i/float(ups))
			r.append(skin(s,h))
			m.append(Vector2(s,h))
		rows.append(r)
		marks.append(m)
	grid(k,rows,Color.WHITE,.1,0.,0.,Vector3(0,.5,0),marks)
	for i in k.u.size(): k.u[i]=Vector2.ZERO
	# Bonnet, wing tops and boot
	var offs=[0.,.004,.012,.022,.034,.048,.064,.085,.12] if fine else [0.,.02,.06]
	var parts=26 if fine else 6
	var tops=[]
	for s in ss:
		var p=skin(s,rim(s))
		var r=PackedVector3Array()
		for o in offs:
			var x=maxf(0.,p.x-o)
			r.append(Vector3(x,p.y if o==0. else deck(x,p.z),p.z))
		var start=r[-1].x
		for i in range(1,parts+1):
			var x=start*(1.-i/float(parts))
			r.append(Vector3(x,deck(x,p.z),p.z))
		tops.append(r)
	var d=Kit.new()
	grid(d,tops,Color.WHITE,.1,0.,-1.,Vector3(0,-4.,0))
	for t in range(0,d.v.size(),3):
		var hidden=true
		for i in 3:
			var p=d.v[t+i]
			if p.z<-.99 or p.z>1.56 or cabin(p.x,p.z)<p.y+.03: hidden=false
		if hidden: continue
		for i in 3:
			k.v.append(d.v[t+i])
			k.n.append(d.n[t+i])
			k.c.append(d.c[t+i])
			k.u.append(Vector2.ZERO)
			k.k.append(Vector2(-1,0))
func house(k,fine,lift):
	var rows=[]
	var nz=112 if fine else 26
	var nu=46 if fine else 12
	for j in nz+1:
		var z=lerpf(-1.17,1.76,j/float(nz))
		var line=PackedVector2Array()
		for i in 161:
			var x=.945*(1.-i/160.)
			line.append(Vector2(x,maxf(cabin(x,z),(deck(x,z) if fine else pch(TOP,z))-.05)))
		var total=PackedFloat32Array([0.])
		for i in range(1,161): total.append(total[-1]+line[i].distance_to(line[i-1]))
		var r=PackedVector3Array()
		for i in nu+1:
			var want=total[-1]*i/nu
			var a=clampi(total.bsearch(want),1,160)
			var q=line[a-1].lerp(line[a],clampf(inverse_lerp(total[a-1],total[a],want),0,1))
			r.append(Vector3(q.x,q.y,z))
		rows.append(r)
	var from=k.v.size()
	grid(k,rows,Color.WHITE,.1,0.,-2.,Vector3(0,.4,.2))
	for i in range(from,k.v.size()):
		# Exact slope of the surface gives perfectly smooth reflections.
		var p=k.v[i]
		var e=.004
		var g=Vector3(-(cabin(p.x+e,p.z)-cabin(p.x-e,p.z)),2.*e,-(cabin(p.x,p.z+e)-cabin(p.x,p.z-e))).normalized()
		k.n[i]=g
		k.v[i]=p+g*lift
		k.u[i]=Vector2(1,0)
func in_quad(q,c):
	for i in 4:
		var e=c[(i+1)%4]-c[i]
		var w=q-c[i]
		if e.y*w.x-e.x*w.y>0.: return false
	return true
func in_glass(p,n):
	var q=Vector2(p.z,p.y)
	if absf(n.x)>.62:
		var a=in_quad(q,[Vector2(-.80,.985),Vector2(.105,.995),Vector2(.105,1.40),Vector2(-.17,1.40)]) and q.y<1.352+.02*q.x
		var b=in_quad(q,[Vector2(.205,.997),Vector2(1.075,1.008),Vector2(.80,1.40),Vector2(.205,1.40)]) and q.y<1.362-.055*q.x*q.x
		return a or b
	var ax=absf(p.x)
	if p.z<0.: return ax<lerpf(.835,.565,clampf((p.y-1.)/.385,-.2,1.2)) and p.y>1.015-.03*ax and p.y<1.388-.03*ax*ax
	return ax<lerpf(.745,.555,clampf((p.y-1.07)/.30,-.2,1.2)) and p.y>1.085 and p.y<1.366
# ---- Parts ----
func front_end(k,lens,q):
	# Headlamps: chrome bucket, bulbs, amber corner marker, clear cover
	var l=q.lamp
	var cut=.56
	var a=[l[0],l[0].lerp(l[1],cut),l[3].lerp(l[2],cut),l[3]]
	var b=[a[1],l[1],l[2],a[2]]
	patch(k,a,10,4,-.075,Color(.72,.73,.74),.10,.95,1.)
	patch(k,b,10,4,-.045,Color(.74,.75,.76),.12,.95,1.)
	wall(k,a,8,0.,-.076,Color(.55,.56,.57),.14,.9)
	wall(k,b,8,0.,-.046,Color(.55,.56,.57),.14,.9)
	patch(k,[a[1]-Vector2(.006,0),a[1]+Vector2(.006,0),a[2]+Vector2(.006,0),a[2]-Vector2(.006,0)],2,4,-.006,Color(.35,.36,.37),.2,.8)
	var c=[b[0].lerp(b[1],.30).lerp(b[3].lerp(b[2],.30),.36),b[0].lerp(b[1],.92).lerp(b[3].lerp(b[2],.92),.30),b[0].lerp(b[1],.90).lerp(b[3].lerp(b[2],.90),.72),b[0].lerp(b[1],.30).lerp(b[3].lerp(b[2],.30),.76)]
	patch(k,c,8,3,-.018,Color(.85,.33,.03),.16,.1,4.)
	wall(k,c,5,-.018,-.044,Color(.7,.28,.03),.2,.1)
	# Deep polished bowl with the bulb and its glare cap in the middle
	var m=a[0].lerp(a[1],.50).lerp(a[3].lerp(a[2],.50),.50)
	var p=skin(m.x,m.y,-.030)
	var turned=Basis(Vector3.UP,-.16)
	var bowl=[]
	for r in [[.069,.002],[.066,-.006],[.056,-.026],[.040,-.044],[.020,-.054],[.0,-.057]]:
		var o=PackedVector3Array()
		for i in 41: o.append(p+turned*Vector3(cos(TAU*i/40.)*r[0],sin(TAU*i/40.)*r[0],-r[1]))
		bowl.append(o)
	grid(k,bowl,CHROME,.07,.97,8.,p-turned*Vector3(0,0,-.5),.30)
	ring(k,p,turned*Vector3.BACK,.0695,.0032,CHROME,.12,.95,40)
	k.ball(at(p+turned*Vector3(0,0,.018)),Vector3(.026,.026,.046),Color(.95,.95,.92),.08,.1,8.)
	for j in range(k.k.size()-Kit.ball_v.size(),k.k.size()): k.k[j]=Vector2(8.,.9)
	k.ball(at(p+turned*Vector3(0,0,-.004)),Vector3(.022,.022,.018),CHROME,.12,.95)
	patch(lens,l,34,6,.0035,Color(1,1,1),.03,0.)
	wall(k,l,14,.004,-.008,BLACK,.45,0.)
	# Grille: surround, two layers of honeycomb, hidden warning lights, radiator
	var g=q.grille
	patch(k,[g[0]+Vector2(0,.0),g[1],g[2],g[3]],24,5,-.020,BLACK,.42,0.,15.)
	patch(k,g,24,5,-.030,BLACK,.5,0.,15.)
	patch(k,g,24,5,-.085,Color(.006,.006,.007),.8,.2)
	wall(k,g,12,.010,-.086,BLACK,.3,0.,0.,3)
	var rim1=[g[0]+Vector2(0,-.012),g[1]+Vector2(.022,-.012),g[2]+Vector2(.022,.013),g[3]+Vector2(0,.013)]
	for e in [[rim1[0],rim1[1],g[1],g[0]],[g[1],rim1[1],rim1[2],g[2]],[g[3],g[2],rim1[2],rim1[3]]]: patch(k,e,16,2,.010,Color(.014,.015,.017),.12,0.)
	for i in 4:
		var x=.175+.036*i
		soft(k,at(skin(sx(x,.655),.655,-.052)),Vector3(.030,.030,.02),.006,Color(.55,.10,.10),.1,.2,5.)
	soft(k,at(skin(sx(.23,.655),.655,-.066)),Vector3(.165,.046,.02),.006,BLACK,.5)
	# Lower intake
	patch(k,q.intake,16,3,-.07,Color(.006,.006,.007),.8,0.)
	wall(k,q.intake,10,0.,-.071,PLASTIC,.55,0.,0.,3)
	for i in 3: k.tube(skin(0.,.25+i*.02,-.02),skin(sx(.48,.25+i*.02),.25+i*.02,-.02),.004,.004,PLASTIC,.6)
	# Air dam below the bumper
	var rows=[PackedVector3Array(),PackedVector3Array()]
	for i in 25:
		rows[0].append(skin(i/24.*.80,.205,-.05))
		rows[1].append(skin(i/24.*.80,.205,-.06)-Vector3(0,.055,0))
	grid(k,rows,PLASTIC,.7,0.,10.,Vector3(0,.2,0))
func rear_end(k,lens,q):
	var t=q.tail
	patch(k,t,16,6,-.045,Color(.40,.03,.03),.25,.5,2.)
	wall(k,t,10,0.,-.046,Color(.25,.01,.01),.3,.2)
	for i in 2:
		var m=t[0].lerp(t[1],.5).lerp(t[3].lerp(t[2],.5),.30+.38*i)
		k.ball(at(skin(m.x,m.y,-.028)),Vector3(.045,.045,.045),Color(.9,.3,.25),.1,.1,2.)
	patch(lens,t,28,8,.0045,Color(.62,.010,.014),.05,0.)
	var u=t[0].lerp(t[3],.50)
	var v=t[1].lerp(t[2],.50)
	patch(k,[u-Vector2(0,.003),v-Vector2(0,.003),v+Vector2(0,.003),u+Vector2(0,.003)],20,1,.006,Color(.10,.004,.005),.3,0.)
	# Bright strip below each lamp
	patch(k,[t[0]-Vector2(0,.024),t[1]-Vector2(0,.024),t[1]-Vector2(0,.004),t[0]-Vector2(0,.004)],24,2,.007,CHROME,.12,.95)
	# Black panel between the lamps, reversing lamps either side of the plate
	var hi=.862
	var lo=.634
	patch(k,[Vector2(3.,lo),Vector2(sx(.606,lo,true),lo),Vector2(sx(.672,hi,true),hi),Vector2(3.,hi)],20,6,.005,Color(.008,.008,.010),.10,0.)
	var rv=[Vector2(sx(.172,.655,true),.655),Vector2(sx(.262,.655,true),.655),Vector2(sx(.315,.842,true),.842),Vector2(sx(.172,.842,true),.842)]
	patch(k,rv,6,5,.007,Color(.42,.43,.45),.10,.8,3.)
	wall(k,rv,4,.012,.004,Color(.25,.26,.27),.2,.7)
	soft(k,at(Vector3(0,.846,2.592)),Vector3(.34,.022,.03),.006,BLACK,.3)
	k.ball(at(Vector3(.10,.836,2.596)),Vector3(.05,.012,.014),Color(.95,.95,.9),.2,0.,3.)
	# Twin exhaust, tucked up under the bumper
	var ex=Vector3(.60,.224,2.37)
	k.tube(ex-Vector3(0,0,.45),ex+Vector3(0,-.01,.10),.036,.040,Color(.52,.50,.47),.28,.9)
	k.tube(ex+Vector3(0,-.0088,.085),ex+Vector3(0,-.0102,.102),.034,.034,Color(.01,.01,.01),.9)
	hoop(k,ex+Vector3(0,-.01,.10),Vector3.BACK,.038,.003,Color(.6,.58,.55),.25,.9,0.,20)
func sides(k):
	for z in [-.065,.905]:
		# Door handle: black pull in a dished cup, with lock
		var y=.858 if z<.5 else .868
		var x=pch(SIDE,y)*barrel(z)
		soft(k,at(Vector3(x-.004,y,z)),Vector3(.018,.052,.168),.008,Color(.008,.008,.009),.45)
		soft(k,at(Vector3(x+.020,y+.006,z)),Vector3(.018,.026,.150),.008,PLASTIC,.38,0.,10.)
		if z<.5: k.tube(Vector3(x+.002,y-.006,z+.108),Vector3(x+.010,y-.006,z+.108),.011,.011,CHROME,.2,.9)
	# Mirror
	var m=Vector3(1.045,1.045,-.665)
	soft(k,at(m,Vector3(0,.16,0)),Vector3(.225,.142,.105),.050,PLASTIC,.34,0.,10.)
	soft(k,at(m+Vector3(-.006,.0,.050),Vector3(0,.16,0)),Vector3(.150,.084,.010),.004,Color(.85,.88,.90),.03,1.)
	soft(k,at(m+Vector3(-.125,-.035,.0),Vector3(0,.1,-.3)),Vector3(.11,.06,.07),.02,PLASTIC,.4,0.,10.)
	# Wheel arches: inner liners, rolled lips
	for i in 2:
		var rows=[]
		var lip=[]
		for j in 41:
			var a=PI*1.10*j/40.-PI*.05
			var z=WZ[i]-cos(a)*.402
			var y=WY+sin(a)*.402
			var x=x_at(z,maxf(y,.21))
			rows.append(PackedVector3Array([Vector3(x-.010,y,z),Vector3(x-.42,y,z)]))
			lip.append(Vector3(x-.005,y,z))
		grid(k,rows,Color(.012,.012,.012),.85,0.,10.,Vector3(.7,WY+1.2,WZ[i]))
		pipe(k,lip,.0068,Color(.014,.015,.018),.12,0.)
		k.box(at(Vector3(.40,.50,WZ[i])),Vector3(.02,.56,.82),Color(.01,.01,.01),.9)
		# Hub, caliper, suspension arm
		k.tube(Vector3(.30,WY,WZ[i]),Vector3(.72,WY,WZ[i]),.045,.045,Color(.10,.09,.085),.6,.5)
		soft(k,at(Vector3(.745,WY+.10,WZ[i]+(.09 if i==0 else -.09))),Vector3(.085,.16,.10),.02,Color(.20,.20,.21),.5,.6)
	# Mud guard, jacking sill
	k.box(at(Vector3(.80,.235,-1.225)),Vector3(.24,.10,.012),PLASTIC,.7)
	soft(k,at(Vector3(.905,.232,-.19)),Vector3(.07,.05,2.02),.015,PLASTIC,.6,0.,10.)
func under(k):
	k.box(at(Vector3(0,.235,0)),Vector3(1.62,.03,2.3),Color(.018,.018,.018),.9)
	k.box(at(Vector3(0,.26,2.05)),Vector3(1.1,.05,.9),Color(.018,.018,.018),.9)
	k.box(at(Vector3(0,.26,-2.0)),Vector3(1.0,.06,1.0),Color(.018,.018,.018),.9)
	k.tube(Vector3(-.55,WY,1.273),Vector3(.55,WY,1.273),.05,.05,Color(.06,.055,.05),.7,.3)
	k.ball(at(Vector3(0,WY-.01,1.29)),Vector3(.30,.28,.30),Color(.07,.065,.06),.6,.4)
	k.tube(Vector3(0,.32,-.8),Vector3(0,.33,1.2),.05,.05,Color(.09,.08,.075),.6,.4)
	for f in [-.62,.62]:
		k.tube(Vector3(f*.5,.24,-.9),Vector3(f*.7,.225,1.0),.035,.035,Color(.35,.33,.30),.4,.8)
		soft(k,at(Vector3(f*.78,.235,1.86)),Vector3(.20,.12,.55),.05,Color(.33,.31,.29),.45,.7)
func outside(k,decal,glass_like):
	# Things that are only on one side: pillar spotlight, aerials, wipers, badges, plate
	var s=Vector3(-.955,1.135,-.80)
	k.tube(Vector3(-.80,1.09,-.72),s+Vector3(.03,0,.02),.012,.012,BLACK,.35,.4)
	k.ball(at(s+Vector3(0,0,.012)),Vector3(.155,.155,.15),Color(.010,.010,.011),.10)
	k.tube(s+Vector3(0,0,-.030),s+Vector3(0,0,-.066),.079,.080,Color(.012,.012,.013),.12)
	k.ball(at(s+Vector3(0,0,-.052)),Vector3(.146,.146,.040),Color(.80,.83,.85),.05,.7,16.)
	hoop(k,s+Vector3(0,0,-.066),Vector3.BACK,.077,.004,CHROME,.15,.95,0.,30)
	k.ball(at(s+Vector3(0,0,-.066)),Vector3(.034,.034,.03),Color(.95,.95,.9),.1,.2)
	for a in [[Vector3(.30,deck(.30,2.02),2.02),.42],[Vector3(-.28,deck(.28,2.10),2.10),.30],[Vector3(0,1.440,.42),.05]]:
		k.tube(a[0],a[0]+Vector3(0,.030,0),.017,.012,BLACK,.4)
		k.tube(a[0]+Vector3(0,.03,0),a[0]+Vector3(0,.03+a[1],.02),.0032,.0018,BLACK,.4)
	soft(k,at(Vector3(.05,1.447,.62)),Vector3(.07,.034,.10),.014,BLACK,.35)
	for w in [[Vector3(-.58,1.003,-1.075),Vector3(-.06,1.028,-1.03)],[Vector3(.02,1.003,-1.105),Vector3(.56,1.028,-1.015)]]:
		# Each blade follows the curve of the windscreen.
		var p=w[0]
		var pts=[]
		for i in 13:
			var x=lerpf(w[0].x-.02,w[1].x+.03,i/12.)
			var z=-1.03+.17*pow(x/.8,2.)+.035*i/12.
			pts.append(Vector3(x,cabin(x,z)+.010,z))
		for i in 12: k.tube(pts[i],pts[i+1],.0055,.0055,Color(.010,.010,.010),.6)
		for i in 9: k.tube(pts[i]+Vector3(0,.012,-.004) if i else p,pts[i+1]+Vector3(0,.012,-.004),.0058,.005,Color(.014,.014,.015),.42)
		k.ball(at(p),Vector3(.045,.03,.045),BLACK,.4)
	# Badges
	var g=skin(0.,.655,.006)
	label(decal,g+Vector3(0,0,-.012),Vector3(-.150,0,0),Vector3(0,.0615,.022),Rect2(0,0,512,208))
	var b=skin(3.,.912,.004)
	label(decal,b+Vector3(0,0,.002),Vector3(.105,0,0),Vector3(0,.0425,-.013),Rect2(0,0,512,208))
	label(decal,skin(3.,.675,.012)*Vector3(0,1,1)+Vector3(-.455,0,-.009),Vector3(.225,0,.012),Vector3(0,.0190,-.002),Rect2(512,0,768,64))
	label(decal,skin(3.,.675,.012)*Vector3(0,1,1)+Vector3(.455,0,-.009),Vector3(.225,0,-.012),Vector3(0,.0190,-.002),Rect2(512,64,768,64))
	label(decal,Vector3(0,.748,2.606),Vector3(.305,0,0),Vector3(0,.1525,-.022),Rect2(768,640,600,300))
	soft(k,at(Vector3(0,.748,2.597),Vector3(-.145,0,0)),Vector3(.316,.164,.010),.004,Color(.03,.03,.032),.3)
func interior(k,decal):
	var dash=Color(.085,.084,.086)
	var low=Color(.20,.195,.19)
	var cloth=Color(.115,.114,.120)
	# Dashboard, extruded along a gentle curve
	var prof=[[-1.04,.955],[-.92,.975],[-.76,.985],[-.62,.975],[-.545,.950],[-.520,.915],[-.525,.850],[-.545,.775],[-.60,.700],[-.70,.635]]
	var rows=[]
	for e in prof:
		var r=PackedVector3Array()
		for i in 21:
			var x=lerpf(-.80,.80,i/20.)
			r.append(Vector3(x,e[1]-.018*pow(absf(x)/.8,3.),e[0]-.045*pow(absf(x)/.8,2.)))
		rows.append(r)
	grid(k,rows,dash,.62,0.,10.,Vector3(0,.70,-.85))
	# Bright line and wood-free trim across the dash
	for i in 20:
		var a=lerpf(-.79,.79,i/20.)
		var b=lerpf(-.79,.79,(i+1)/20.)
		k.tube(Vector3(a,.905-.018*pow(absf(a)/.8,3.),-.517-.045*pow(a/.8,2.)),Vector3(b,.905-.018*pow(absf(b)/.8,3.),-.517-.045*pow(b/.8,2.)),.0035,.0035,Color(.25,.25,.26),.3,.8)
	# Vents
	for x in [-.70,-.13,.13,.70]:
		soft(k,at(Vector3(x,.932,-.535-.04*pow(x/.8,2.))),Vector3(.115,.052,.03),.010,BLACK,.5)
		for j in 4: k.box(at(Vector3(x,.916+j*.0105,-.519-.04*pow(x/.8,2.))),Vector3(.10,.0025,.012),Color(.05,.05,.055),.5)
	# Instruments under their hood
	soft(k,at(Vector3(-.40,.990,-.60)),Vector3(.46,.030,.20),.014,dash,.6,0.,10.)
	soft(k,at(Vector3(-.40,.912,-.545),Vector3(-.12,0,0)),Vector3(.43,.150,.03),.012,BLACK,.5)
	label(decal,Vector3(-.40,.915,-.5265),Vector3(.375,0,0),Vector3(0,.1405,-.018),Rect2(0,256,1024,384),1.)
	# Centre: radio, climate, switch box, microphone
	soft(k,at(Vector3(0,.800,-.535)),Vector3(.24,.20,.05),.012,BLACK,.5)
	label(decal,Vector3(0,.846,-.5085),Vector3(.21,0,0),Vector3(0,.095,.0),Rect2(1024,256,512,256),1.)
	label(decal,Vector3(0,.750,-.5085),Vector3(.21,0,0),Vector3(0,.088,.0),Rect2(1536,256,512,256),1.)
	soft(k,at(Vector3(.0,.52,-.20)),Vector3(.25,.34,.62),.02,Color(.030,.030,.032),.55,.2,10.)
	soft(k,at(Vector3(0,.700,-.32),Vector3(.55,0,0)),Vector3(.23,.022,.15),.006,BLACK,.4,.3)
	label(decal,Vector3(0,.7125,-.3135),Vector3(.21,0,0),Vector3(0,.070*sin(.55)+.030,-.066),Rect2(0,1120,768,256),1.)
	soft(k,at(Vector3(.115,.70,-.18)),Vector3(.050,.085,.032),.012,BLACK,.5)
	var cord=Vector3(.115,.66,-.18)
	for i in 26:
		var a=i*1.35
		var p=Vector3(.12+cos(a)*.010,.655-sin(i/26.*PI)*.10,-.18-i*.006+sin(a)*.010)
		k.tube(cord,p,.0035,.0035,BLACK,.5)
		cord=p
	# Laptop on its swivel mount
	k.tube(Vector3(.12,.66,-.06),Vector3(.20,.80,-.16),.018,.018,Color(.10,.10,.105),.4,.6)
	soft(k,at(Vector3(.23,.812,-.18),Vector3(.10,-.28,0)),Vector3(.30,.026,.22),.008,Color(.05,.05,.055),.5)
	for j in 5:
		for i in 11: k.box(at(Vector3(.23,.812,-.18),Vector3(.10,-.28,0))*Transform3D(Basis(),Vector3(-.115+i*.023,.0145,-.065+j*.024)),Vector3(.018,.004,.018),Color(.016,.016,.018),.6)
	var lid=at(Vector3(.23,.812,-.18),Vector3(.10,-.28,0))*at(Vector3(0,.115,-.135),Vector3(-.22,0,0))
	soft(k,lid,Vector3(.30,.215,.014),.006,Color(.05,.05,.055),.5)
	label(decal,lid*Vector3(0,.003,.0085),lid.basis*Vector3(.268,0,0),lid.basis*Vector3(0,.172,0),Rect2(0,640,768,480),2.)
	# Steering wheel
	var c=Vector3(-.40,.885,-.365)
	var axis=Vector3(0,.36,.93).normalized()
	ring(k,c,axis,.187,.0160,Color(.030,.030,.032),.46,0.,72,10.)
	soft(k,Transform3D(Basis.looking_at(-axis,Vector3.UP),c-axis*.012),Vector3(.185,.150,.055),.026,Color(.042,.042,.045),.5,0.,10.)
	for f in [-1.,1.]: k.tube(c-axis*.012+Vector3(f*.08,-.01,0),c+Vector3(f*.180,-.03,.010),.017,.013,Color(.042,.042,.045),.5)
	k.tube(c-axis*.012-Vector3(0,.06,-.02),c+(Vector3(0,-1,.38).normalized())*.180,.017,.013,Color(.042,.042,.045),.5)
	label(decal,c+axis*.0185,Vector3(.062,0,0),Vector3(0,.0236,-.0092),Rect2(0,0,512,208))
	k.tube(c-axis*.04,c-axis*.26,.034,.045,dash,.6,0.,10.)
	# Column gear lever, indicator stalk, key
	k.tube(c-axis*.09+Vector3(.03,.02,0),c+Vector3(.205,.085,-.065),.007,.006,CHROME,.2,.9)
	k.ball(at(c+Vector3(.212,.089,-.063)),Vector3(.045,.026,.026),BLACK,.35)
	k.tube(c-axis*.09-Vector3(.03,0,0),c+Vector3(-.19,.035,-.075),.008,.006,BLACK,.4)
	k.box(at(c+Vector3(.055,-.065,-.075)),Vector3(.012,.028,.018),CHROME,.3,.9)
	# Seats: bolstered cloth buckets, vinyl bench behind
	for f in [-1.,1.]:
		var x=f*.405
		soft(k,at(Vector3(x,.515,.10),Vector3(.10,0,0)),Vector3(.50,.17,.52),.06,cloth,.95,0.,11.)
		soft(k,at(Vector3(x,.80,.385),Vector3(-.24,0,0)),Vector3(.47,.62,.13),.055,cloth,.95,0.,11.)
		for g in [-1.,1.]:
			soft(k,at(Vector3(x+g*.225,.56,.09),Vector3(.10,0,g*.1)),Vector3(.085,.16,.50),.04,cloth*.8,.95,0.,11.)
			soft(k,at(Vector3(x+g*.215,.78,.35),Vector3(-.24,g*.25,0)),Vector3(.075,.52,.13),.035,cloth*.8,.95,0.,11.)
			k.tube(Vector3(x+g*.06,1.08,.455),Vector3(x+g*.06,1.17,.475),.006,.006,CHROME,.2,.9)
		soft(k,at(Vector3(x,1.185,.475),Vector3(-.12,0,0)),Vector3(.27,.17,.095),.04,cloth,.95,0.,11.)
		soft(k,at(Vector3(x,.40,.10)),Vector3(.40,.10,.42),.02,BLACK,.7)
		# Belts and their buckles
		k.quad(Vector3(f*.70,1.24,.36),Vector3(f*.70,1.24,.41),Vector3(f*.705,.50,.43),Vector3(f*.705,.50,.38),Vector3(-f,0,0),Color(.03,.03,.032),.7)
		soft(k,at(Vector3(x-f*.27,.60,.24)),Vector3(.024,.07,.032),.008,Color(.35,.03,.03),.4)
	soft(k,at(Vector3(0,.50,1.02),Vector3(.08,0,0)),Vector3(1.40,.16,.50),.06,Color(.070,.069,.072),.42,0.,10.)
	soft(k,at(Vector3(0,.80,1.30),Vector3(-.36,0,0)),Vector3(1.40,.62,.14),.06,Color(.070,.069,.072),.42,0.,10.)
	# Prisoner screen
	soft(k,at(Vector3(0,.74,.565)),Vector3(1.36,.42,.018),.006,Color(.05,.05,.052),.45,.4)
	for f in [-.66,.66]: k.tube(Vector3(f,.52,.565),Vector3(f*.86,1.345,.565),.014,.014,BLACK,.4,.5)
	k.tube(Vector3(-.57,1.345,.565),Vector3(.57,1.345,.565),.014,.014,BLACK,.4,.5)
	k.tube(Vector3(0,.94,.565),Vector3(0,1.34,.565),.009,.009,BLACK,.4,.5)
	for i in 17: k.tube(Vector3(.05+i*.033,.95,.565),Vector3(.045+i*.029,1.34,.565),.0022,.0022,Color(.07,.07,.07),.4,.6)
	# Doors: panel, armrest, grab handle, window switches, speaker
	for f in [-1.,1.]:
		for z in [[-.80,.13],[.19,.98]]:
			var mid=(z[0]+z[1])*.5
			soft(k,at(Vector3(f*.862,.70,mid)),Vector3(.045,.54,z[1]-z[0]),.018,low*.6,.7,0.,10.)
			soft(k,at(Vector3(f*.822,.745,mid+.04)),Vector3(.085,.055,.44),.02,low*.5,.6,0.,10.)
			soft(k,at(Vector3(f*.834,.86,mid-.12)),Vector3(.02,.03,.11),.008,CHROME,.25,.9)
			hoop(k,Vector3(f*.838,.52,mid-.22),Vector3(f,0,0),.066,.005,BLACK,.5,0.,0.,26)
			for j in 3: k.box(at(Vector3(f*.822,.776,mid-.06+j*.045)),Vector3(.024,.008,.026),BLACK,.4)
	# Floor, transmission tunnel, pedals, firewall
	k.box(at(Vector3(0,.275,.1)),Vector3(1.66,.02,2.1),Color(.065,.062,.060),.98,0.,12.)
	soft(k,at(Vector3(0,.33,.2)),Vector3(.30,.14,2.0),.06,Color(.065,.062,.060),.98,0.,12.)
	k.box(at(Vector3(0,.55,-1.0),Vector3(.25,0,0)),Vector3(1.66,.66,.02),Color(.022,.022,.022),.95,0.,12.)
	for q in [[-.46,.12],[-.31,.07]]:
		soft(k,at(Vector3(q[0],.40,-.80),Vector3(-.5,0,0)),Vector3(q[1],.07 if q[1]>.1 else .15,.02),.006,BLACK,.7)
		k.tube(Vector3(q[0],.42,-.81),Vector3(q[0],.66,-.90),.008,.008,GREY,.5,.6)
	# Mirror, visors, dome light and pillar trims
	soft(k,at(Vector3(0,1.292,-.40),Vector3(.10,.22,0)),Vector3(.245,.062,.030),.014,BLACK,.4)
	soft(k,at(Vector3(-.003,1.292,-.3835),Vector3(.10,.22,0)),Vector3(.230,.050,.004),.0015,Color(.80,.84,.86),.03,1.)
	k.tube(Vector3(0,1.31,-.41),Vector3(0,1.36,-.43),.008,.008,BLACK,.4)
	for f in [-1.,1.]: soft(k,at(Vector3(f*.36,1.372,-.170),Vector3(.06,0,-f*.07)),Vector3(.40,.016,.15),.007,Color(.40,.39,.375),.9,0.,11.)
	soft(k,at(Vector3(0,1.400,.10)),Vector3(.14,.020,.12),.008,Color(.7,.7,.66),.4)
	# Parcel shelf
	k.box(at(Vector3(0,1.035,1.47)),Vector3(1.40,.02,.36),Color(.065,.062,.060),.95,0.,12.)
	# Hidden warning lights: visor bar, rear deck bar, side windows, high brake lamp
	soft(k,at(Vector3(0,1.362,-.285),Vector3(.10,0,0)),Vector3(.84,.028,.040),.008,BLACK,.5)
	for i in 12:
		if i in [5,6]: continue
		var x=-.44+i*.08
		soft(k,at(Vector3(x*.87,1.362,-.308),Vector3(.10,0,0)),Vector3(.062,.022,.012),.004,Color(.40,.06,.06) if i<6 else Color(.05,.08,.40),.08,.2,5. if i<6 else 6.)
	soft(k,at(Vector3(0,1.075,1.585)),Vector3(1.02,.040,.05),.008,BLACK,.5)
	for i in 12:
		if i in [5,6]: continue
		var x=-.44+i*.08
		soft(k,at(Vector3(x,1.077,1.612)),Vector3(.066,.026,.012),.004,Color(.40,.06,.06) if i<6 else Color(.05,.08,.40),.08,.2,5. if i<6 else 6.)
	soft(k,at(Vector3(0,1.085,1.612)),Vector3(.15,.032,.014),.004,Color(.35,.02,.02),.1,.1,2.)
	for f in [-1.,1.]: soft(k,at(Vector3(f*.80,1.03,.93),Vector3(0,f*.1,0)),Vector3(.02,.030,.11),.005,Color(.40,.06,.06) if f<0 else Color(.05,.08,.40),.08,.2,5. if f<0 else 6.)
	# Blue side of the grille lights
	for i in range(k.v.size()):
		if k.k[i].x==5. and k.v[i].z<-2. and k.v[i].x>0.:
			k.k[i]=Vector2(6,0)
			k.c[i]=Color(.05,.08,.45)
func tyre():
	var k=Kit.new()
	var lathe=func(rows,col,rough,metal,kind,n):
		var out=[]
		for r in rows:
			var l=PackedVector3Array()
			for i in n+1: l.append(Vector3(r[0],cos(TAU*i/n)*r[1],sin(TAU*i/n)*r[1]))
			out.append(l)
		var from=k.v.size()
		grid(k,out,col,rough,metal,kind)
		# Each ring's own slope decides which way it faces.
		for i in range(from,k.v.size()):
			var p=k.v[i]
			if kind==13. and k.n[i].dot(Vector3(p.x*.8,p.y,p.z)-Vector3(0,p.y,p.z).normalized()*.27)<0.: k.n[i]=-k.n[i]
			if kind!=13. and k.n[i].x<0.: k.n[i]=-k.n[i]
	var tr=[]
	for r in [[-.095,.222],[-.108,.238],[-.1175,.268],[-.1165,.298],[-.110,.322],[-.098,.3405],[-.080,.3490],[-.045,.3512],[0.,.3518]]: tr.append(r)
	for i in range(tr.size()-2,-1,-1): tr.append([-tr[i][0],tr[i][1]])
	lathe.call(tr,Color(.020,.020,.021),.86,0.,13.,72)
	# Black steel wheel with its rolled rim, then the dished centre
	var steel=Color(.018,.018,.020)
	lathe.call([[.100,.221],[.108,.2235],[.110,.218],[.103,.2115],[.092,.207],[.082,.200],[.050,.196],[-.09,.196]],steel,.30,.35,0.,64)
	lathe.call([[.050,.197],[.058,.182],[.066,.166],[.066,.150],[.058,.128],[.060,.112],[.074,.096],[.082,.080]],steel,.32,.35,14.,72)
	# Chrome cap with its five raised lobes
	lathe.call([[.070,.079],[.082,.076],[.090,.067],[.096,.050],[.103,.034],[.107,.018],[.108,.0]],CHROME,.14,.97,0.,48)
	for i in 5:
		var a=TAU*i/5.
		k.ball(at(Vector3(.092,cos(a)*.054,sin(a)*.054)),Vector3(.028,.028,.028),CHROME,.14,.97)
	k.tube(Vector3(.084,.205,0),Vector3(.112,.186,0),.004,.004,BLACK,.5)
	# Brake disc
	lathe.call([[.020,.166],[.028,.166],[.028,.09]],Color(.15,.145,.14),.35,.8,0.,48)
	lathe.call([[-.06,.20],[-.05,.0]],Color(.01,.01,.01),.9,0.,0.,24)
	for i in range(0,k.v.size(),3):
		var n=(k.v[i+1]-k.v[i]).cross(k.v[i+2]-k.v[i])
		if n.dot(k.n[i]+k.n[i+1]+k.n[i+2])>0.:
			for a in [k.v,k.n,k.c,k.u,k.k]:
				var t=a[i+1]
				a[i+1]=a[i+2]
				a[i+2]=t
	return k
func facing(k):
	# Winding must agree with the normals for back faces to be found.
	for i in range(0,k.v.size(),3):
		var n=(k.v[i+1]-k.v[i]).cross(k.v[i+2]-k.v[i])
		if n.dot(k.n[i]+k.n[i+1]+k.n[i+2])>0.:
			for a in [k.v,k.n,k.c,k.u,k.k]:
				var t=a[i+1]
				a[i+1]=a[i+2]
				a[i+2]=t
func _initialize():
	Kit=load("res://kit.gd")
	Kit.prepare()
	var began=Time.get_ticks_msec()
	for i in 121:
		var s=3.*i/120.
		var p=bare(s,.80)
		p=bare(s,rim(s))
		edge.append(Vector2(p.x,p.z))
	var q={
		"lamp":[Vector2(sx(.480,.578),.578),Vector2(sz(-2.175,.578),.578),Vector2(sz(-2.205,.735),.735),Vector2(sx(.492,.757),.757)],
		"grille":[Vector2(0.,.586),Vector2(sx(.400,.586),.586),Vector2(sx(.440,.748),.748),Vector2(0.,.754)],
		"intake":[Vector2(0.,.232),Vector2(sx(.50,.232),.232),Vector2(sx(.56,.300),.300),Vector2(0.,.300)],
		"tail":[Vector2(sx(.632,.622,true),.622),Vector2(sz(2.245,.622,true),.622),Vector2(sz(2.350,.900,true),.900),Vector2(sx(.690,.908,true),.908)]}
	# The tail is measured from the other end, so its corners run the other way round.
	var body=ShaderMaterial.new()
	body.shader=load("res://vic_paint.gdshader")
	for name in q:
		var c=PackedVector2Array(q[name])
		if name=="tail": c=PackedVector2Array([c[1],c[0],c[3],c[2]])
		body.set_shader_parameter(name,c)
	var far_body=body.duplicate()
	far_body.set_shader_parameter("simple",true)
	var glass=ShaderMaterial.new()
	glass.shader=load("res://vic_glass.gdshader")
	var parts=ShaderMaterial.new()
	parts.shader=load("res://vic_parts.gdshader")
	var clear=ShaderMaterial.new()
	clear.shader=load("res://vic_lens.gdshader")
	var art=ShaderMaterial.new()
	art.shader=load("res://vic_decal.gdshader")
	art.set_shader_parameter("art",load("res://vic_art.png"))
	var paint=Kit.new()
	shell(paint,true)
	house(paint,true,0.)
	mirrored(paint)
	facing(paint)
	var panes=Kit.new()
	house(panes,true,-.0035)
	mirrored(panes)
	var kept=Kit.new()
	for t in range(0,panes.v.size(),3):
		var keep=false
		for i in 3: if in_glass(panes.v[t+i],panes.n[t+i]): keep=true
		if keep:
			for i in 3:
				kept.v.append(panes.v[t+i])
				kept.n.append(panes.n[t+i])
				kept.c.append(panes.c[t+i])
				kept.u.append(panes.u[t+i])
				kept.k.append(panes.k[t+i])
	facing(kept)
	print("body ",Time.get_ticks_msec()-began," ms")
	var k=Kit.new()
	var lens=Kit.new()
	var decal=Kit.new()
	front_end(k,lens,q)
	rear_end(k,lens,q)
	sides(k)
	mirrored(k)
	mirrored(lens)
	facing(lens)
	# Left and right headlamps flash in turn.
	for i in k.k.size(): if k.k[i].x==8. and k.v[i].x<0.: k.k[i].x=7.
	under(k)
	outside(k,decal,null)
	interior(k,decal)
	facing(k)
	var m=ArrayMesh.new()
	store(m,paint,body)
	store(m,k,parts)
	store(m,decal,art)
	store(m,lens,clear)
	store(m,kept,glass)
	var tris=0
	for i in m.get_surface_count(): tris+=m.surface_get_array_index_len(i)/3
	print("NEAR ",tris," triangles ",m.get_aabb()," save ",ResourceSaver.save(m,"res://vic_near.res",ResourceSaver.FLAG_COMPRESS))
	var f=Kit.new()
	shell(f,false)
	house(f,false,0.)
	mirrored(f)
	facing(f)
	var fm=ArrayMesh.new()
	store(fm,f,far_body)
	var fw=Kit.new()
	for i in 2:
		for g in [-1.,1.]:
			fw.tube(Vector3(g*.73,WY,WZ[i]),Vector3(g*.955,WY,WZ[i]),.350,.350,Color(.02,.02,.021),.85)
			fw.ball(at(Vector3(g*.955,WY,WZ[i])),Vector3(.03,.15,.15),CHROME,.2,.9)
	facing(fw)
	store(fm,fw,parts)
	print("FAR ",fm.surface_get_array_index_len(0)/3," save ",ResourceSaver.save(fm,"res://vic_far.res",ResourceSaver.FLAG_COMPRESS))
	var wm=ArrayMesh.new()
	store(wm,tyre(),parts)
	print("WHEEL ",wm.surface_get_array_index_len(0)/3," save ",ResourceSaver.save(wm,"res://vic_wheel.res",ResourceSaver.FLAG_COMPRESS))
	print("BAKED ",Time.get_ticks_msec()-began," ms")
	quit()
