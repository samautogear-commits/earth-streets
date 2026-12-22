extends RefCounted
# Original car designs built from curves. Front is -Z, units are metres.
# "body" is a lofted shell with cut wheel arches; "house" is the glass cabin that sits on it.
# Every panel, lamp and shut line is a patch laid on one of those two curved surfaces.
const specs={
	"sport":{"z":[-2.32,2.26],"wheel":[-1.42,1.32],"r":[.325,.355],"low":.125,"nose":[.5,.70,.34,.84],
		"w":[[-2.32,.95],[-1.42,1.0],[-.4,.955],[1.25,1.03],[2.26,.98]],
		"belt":[[-2.32,.43],[-1.85,.67],[-1.42,.785],[-1.0,.765],[-.6,.755],[.3,.79],[1.25,.92],[2.26,.88]],
		"top":[[-2.32,.45],[-1.8,.64],[-1.35,.745],[-.9,.80],[.4,.83],[1.3,.95],[2.26,.93]],
		"roof":[[-1.26,.76],[-.75,.925],[-.22,1.075],[.15,1.13],[.5,1.11],[1.2,1.015],[2.0,.93]],
		"glass":[-.24,.55],"side":[.72,.42],"post":-9.,"doors":[-.88,.55],"tumble":.34,"eye":[-.36,.93,.10],"spokes":10,"rim":"24262b","top_speed":88},
	"hybrid":{"z":[-2.28,2.28],"wheel":[-1.42,1.28],"r":[.325,.325],"low":.19,"nose":[.62,.62,.2,.86],
		"w":[[-2.28,.86],[-1.3,.885],[.6,.89],[2.28,.85]],
		"belt":[[-2.28,.62],[-1.7,.77],[-1.1,.87],[.5,.95],[1.6,1.03],[2.28,1.0]],
		"top":[[-2.28,.66],[-1.8,.84],[-1.25,.98],[.5,1.0],[1.7,1.12],[2.28,1.13]],
		"roof":[[-1.32,.965],[-.8,1.20],[-.3,1.385],[.12,1.465],[.65,1.43],[1.4,1.275],[2.08,1.13]],
		"glass":[-.34,1.18],"side":[1.55,1.02],"post":.22,"doors":[-.82,.22,1.12],"tumble":.36,"eye":[-.36,1.19,.05],"spokes":5,"rim":"a9adb3","top_speed":46},
	"electric":{"z":[-2.38,2.36],"wheel":[-1.47,1.42],"r":[.35,.35],"low":.165,"nose":[.55,.66,.26,.84],
		"w":[[-2.38,.90],[-1.45,.94],[0,.93],[1.4,.95],[2.36,.90]],
		"belt":[[-2.38,.58],[-1.8,.76],[-1.2,.84],[.5,.90],[1.6,.97],[2.36,.95]],
		"top":[[-2.38,.62],[-1.85,.82],[-1.2,.955],[.5,.97],[1.8,1.07],[2.36,1.06]],
		"roof":[[-1.26,.945],[-.75,1.165],[-.28,1.345],[.15,1.435],[.7,1.41],[1.4,1.235],[2.0,1.075]],
		"glass":[-.32,.98],"side":[1.42,.88],"post":.2,"doors":[-.86,.2,1.08],"tumble":.36,"eye":[-.37,1.15,.05],"spokes":7,"rim":"3a3d43","top_speed":66},
	"family":{"z":[-2.45,2.43],"wheel":[-1.46,1.38],"r":[.335,.335],"low":.185,"nose":[.5,.70,.2,.85],
		"w":[[-2.45,.89],[-1.45,.92],[.3,.915],[1.4,.925],[2.43,.88]],
		"belt":[[-2.45,.68],[-1.9,.82],[-1.0,.89],[.6,.93],[1.6,.985],[2.43,.97]],
		"top":[[-2.45,.73],[-1.95,.90],[-1.0,1.005],[.6,1.02],[1.75,1.10],[2.43,1.08]],
		"roof":[[-1.06,.995],[-.65,1.185],[-.2,1.365],[.2,1.44],[.7,1.43],[1.2,1.31],[1.78,1.10]],
		"glass":[-.24,.92],"side":[1.33,.86],"post":.22,"doors":[-.8,.22,1.06],"tumble":.36,"eye":[-.37,1.17,.06],"spokes":10,"rim":"c3c6ca","top_speed":54},
	"suv":{"z":[-2.42,2.40],"wheel":[-1.46,1.40],"r":[.385,.385],"low":.27,"nose":[.38,.80,.22,.86],
		"w":[[-2.42,.94],[-1.45,.975],[0,.965],[1.4,.98],[2.40,.94]],
		"belt":[[-2.42,.92],[-1.9,1.04],[-1.0,1.07],[.6,1.09],[1.6,1.13],[2.40,1.12]],
		"top":[[-2.42,.99],[-1.95,1.13],[-1.1,1.19],[.6,1.2],[2.40,1.2]],
		"roof":[[-1.12,1.185],[-.75,1.42],[-.38,1.63],[0,1.745],[.8,1.77],[1.7,1.72],[2.02,1.58],[2.28,1.20]],
		"glass":[-.42,1.86],"side":[1.92,1.72],"post":.22,"doors":[-.86,.22,1.12],"tumble":.24,"eye":[-.38,1.46,.02],"spokes":6,"rim":"b4b7bc","top_speed":50},
	"pickup":{"z":[-2.92,2.92],"wheel":[-1.88,1.76],"r":[.415,.415],"low":.36,"nose":[.3,.86,.2,.88],
		"w":[[-2.92,.97],[-1.85,1.01],[0,.995],[1.75,1.01],[2.92,.985]],
		"belt":[[-2.92,1.06],[-2.3,1.13],[0,1.14],[2.92,1.17]],
		"top":[[-2.92,1.13],[-2.35,1.24],[-1.4,1.29],[0,1.28],[2.92,1.18]],
		"roof":[[-1.42,1.285],[-1.05,1.54],[-.7,1.76],[-.35,1.88],[.3,1.90],[.66,1.85],[.86,1.60],[.96,1.28]],
		"glass":[-.74,.62],"side":[.70,.60],"post":-.1,"doors":[-1.14,-.1,.8],"tumble":.24,"bed":[1.06,2.80],"eye":[-.4,1.56,-.38],"spokes":6,"rim":"9da1a7","top_speed":48},
	"van":{"z":[-2.78,2.78],"wheel":[-1.9,1.62],"r":[.365,.365],"low":.25,"nose":[.4,.80,.2,.88],
		"w":[[-2.78,.97],[-1.9,1.01],[2.4,1.01],[2.78,.99]],
		"belt":[[-2.78,.92],[-2.3,1.08],[-1.6,1.14],[2.78,1.14]],
		"top":[[-2.78,.99],[-2.4,1.20],[-1.9,1.33],[-1.2,1.2],[2.78,1.16]],
		"roof":[[-2.22,1.255],[-1.85,1.64],[-1.45,2.06],[-1.05,2.34],[-.4,2.47],[1.6,2.49],[2.55,2.47],[2.73,2.38]],
		"glass":[-1.36,2.73],"side":[-.62,-.62],"post":-9.,"doors":[-1.72,-.56,1.0],"tumble":.10,"eye":[-.42,1.72,-.95],"spokes":8,"rim":"8c9096","top_speed":40},
	"supermini":{"z":[-2.02,1.98],"wheel":[-1.26,1.24],"r":[.315,.315],"low":.17,"nose":[.5,.66,.18,.88],
		"w":[[-2.02,.82],[-1.2,.865],[.4,.87],[1.98,.83]],
		"belt":[[-2.02,.66],[-1.6,.80],[-.9,.89],[.5,.94],[1.98,.98]],
		"top":[[-2.02,.71],[-1.65,.88],[-1.0,1.0],[.5,1.02],[1.98,1.06]],
		"roof":[[-1.08,.985],[-.72,1.19],[-.32,1.38],[.05,1.47],[.7,1.475],[1.35,1.41],[1.70,1.29],[1.93,1.03]],
		"glass":[-.36,1.5],"side":[1.24,.98],"post":.18,"doors":[-.78,.18,.98],"tumble":.30,"eye":[-.35,1.20,.02],"spokes":5,"rim":"b4b7bc","top_speed":48},
	"estate":{"z":[-2.42,2.42],"wheel":[-1.45,1.38],"r":[.335,.335],"low":.18,"nose":[.5,.70,.2,.86],
		"w":[[-2.42,.89],[-1.45,.92],[.3,.915],[1.4,.92],[2.42,.88]],
		"belt":[[-2.42,.68],[-1.9,.82],[-1.0,.89],[.6,.93],[2.42,.99]],
		"top":[[-2.42,.73],[-1.95,.90],[-1.0,1.005],[.6,1.02],[2.42,1.07]],
		"roof":[[-1.06,.995],[-.65,1.185],[-.2,1.365],[.2,1.45],[.9,1.465],[1.7,1.42],[2.12,1.30],[2.36,1.04]],
		"glass":[-.24,1.92],"side":[1.64,1.36],"post":.22,"doors":[-.8,.22,1.06],"tumble":.33,"eye":[-.37,1.17,.06],"spokes":10,"rim":"a9adb3","top_speed":56},
	"city":{"z":[-1.38,1.34],"wheel":[-.90,.90],"r":[.285,.285],"low":.18,"nose":[.42,.70,.2,.86],
		"w":[[-1.38,.77],[-.8,.81],[.8,.82],[1.34,.78]],
		"belt":[[-1.38,.72],[-.95,.85],[0,.92],[1.34,.96]],
		"top":[[-1.38,.77],[-1.0,.95],[-.6,1.03],[1.34,1.04]],
		"roof":[[-.90,.98],[-.60,1.24],[-.27,1.45],[.05,1.54],[.6,1.53],[1.02,1.39],[1.29,1.02]],
		"glass":[-.30,.92],"side":[.62,.50],"post":-9.,"doors":[-.60,.44],"tumble":.28,"eye":[-.33,1.24,.02],"spokes":8,"rim":"c3c6ca","top_speed":38},
	"kei":{"z":[-1.70,1.70],"wheel":[-1.18,1.20],"r":[.285,.285],"low":.17,"nose":[.28,.78,.14,.90],
		"w":[[-1.70,.71],[-1.1,.735],[1.70,.725]],
		"belt":[[-1.70,.84],[-1.3,.95],[1.70,1.0]],
		"top":[[-1.70,.90],[-1.35,1.04],[1.70,1.06]],
		"roof":[[-1.38,1.03],[-1.14,1.34],[-.90,1.62],[-.6,1.76],[0,1.80],[1.3,1.79],[1.54,1.70],[1.66,1.22]],
		"glass":[-.92,1.42],"side":[1.24,1.16],"post":.05,"doors":[-.86,.05,.92],"tumble":.12,"eye":[-.32,1.36,-.20],"spokes":6,"rim":"9da1a7","top_speed":38},
	"cab":{"z":[-2.28,2.28],"wheel":[-1.42,1.42],"r":[.345,.345],"low":.20,"nose":[.42,.70,.24,.82],
		"w":[[-2.28,.84],[-1.4,.885],[1.4,.89],[2.28,.84]],
		"belt":[[-2.28,.78],[-1.8,.92],[-1.0,.98],[2.28,.98]],
		"top":[[-2.28,.84],[-1.85,1.03],[-1.0,1.10],[2.28,1.04]],
		"roof":[[-1.02,1.085],[-.72,1.36],[-.38,1.62],[0,1.77],[.7,1.82],[1.4,1.76],[1.85,1.50],[2.12,1.05]],
		"glass":[-.44,1.60],"side":[1.42,1.12],"post":.25,"doors":[-.80,.25,1.02],"tumble":.20,"eye":[-.38,1.42,-.05],"spokes":8,"rim":"8c9096","top_speed":42},
	"bus":{"z":[-5.7,5.7],"wheel":[-3.55,3.0],"r":[.5,.5],"low":.32,"nose":[.3,.86,.12,.9],
		"w":[[-5.7,1.24],[0,1.27],[5.7,1.24]],
		"belt":[[-5.7,1.22],[5.7,1.22]],"top":[[-5.7,1.3],[-5.2,1.26],[5.7,1.24]],
		"roof":[[-5.66,1.36],[-5.52,2.2],[-5.36,2.86],[-4.9,3.08],[0,3.12],[5.2,3.1],[5.64,2.96]],
		"glass":[-5.32,5.64],"side":[5.2,5.2],"post":-3.6,"doors":[-5.0,-3.85],"tumble":.03,"eye":[-.6,2.0,-4.7],"spokes":8,"rim":"9da1a7","top_speed":31}
}
const PAINT=[Color(1,1,1,1),.42,.2]
const BLACK=[Color(.018,.019,.022,0),.0,.42]
const TRIM=[Color(.05,.052,.057,0),.0,.72]
const CHROME=[Color(.78,.79,.81,0),.95,.16]
const RUBBER=[Color(.022,.022,.024,0),0.,.88]
const CLOTH=[Color(.085,.083,.085,0),0.,.93]
const LAMP=[Color(.9,.93,.95,0),.15,.08,1.]
const TAIL=[Color(.52,.012,.016,0),.1,.14,2.]
const SCREEN=[Color(.05,.09,.12,0),0.,.2,3.]
const PLATE=[Color(.8,.81,.78,0),0.,.6]
var s
var fine=true
var data=[]
var kind=""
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
	var x=1.-.075*pow(1.-h/.55,2) if h<.55 else 1.-.04*pow((h-.55)/.45,2)
	return x+.007*exp(-pow((h-.76)/.05,2))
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
	var y=pow(sin(a),.60)*h
	var x=(r[0]-.045)*pow(maxf(0.,cos(a)),.46)*(1.-s.tumble*y)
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
	var d=data[1 if glass else 0]
	var base=d[0].size()
	var n=rows[0].size()
	var m=rows.size()
	var vote=0.
	var norms=PackedVector3Array()
	for j in m:
		for i in n:
			var p=rows[j][i]
			var du=rows[j][mini(i+1,n-1)]-rows[j][maxi(i-1,0)]
			var dv=rows[mini(j+1,m-1)][i]-rows[maxi(j-1,0)][i]
			var q=du.cross(dv)
			q=q.normalized() if q.length_squared()>1e-14 else Vector3.ZERO
			norms.append(q)
			vote+=q.dot(p-centre)
	var out=1. if vote>=0 else -1.
	if flip: out=-out
	for j in m:
		for i in n:
			var q=norms[j*n+i]*out
			if q==Vector3.ZERO: q=(rows[j][i]-centre).normalized()
			d[0].append(rows[j][i])
			d[1].append(q)
			d[2].append(mat[0])
			d[3].append(Vector2(mat[1],mat[2]))
			d[4].append(Vector2(mat[3] if mat.size()>3 else 0.,0))
	for j in m-1:
		for i in n-1:
			var a=base+j*n+i
			var t=[a,a+1,a+n,a+1,a+n+1,a+n]
			if out>0: t=[a,a+n,a+1,a+1,a+n,a+n+1]
			for k in t: d[5].append(k)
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
func wheel(p,r,out,width=.235):
	var n=30 if fine else 12
	var h=width*.5
	var c=p-Vector3(out*h,0,0)
	var rr=r*.70
	grid(lathe(c,[Vector2(-h*.9,rr),Vector2(-h,r*.80),Vector2(-h*.96,r*.93),Vector2(-h*.72,r),Vector2(h*.72,r),Vector2(h*.96,r*.93),Vector2(h,r*.80),Vector2(h*.9,rr)],RUBBER,n),RUBBER,c)
	var rim=[Color(s.rim,0.),.82,.27]
	var f=out*h
	grid(lathe(c,[Vector2(f*.93,rr*1.02),Vector2(f*1.0,rr*.985),Vector2(f*.86,rr*.93),Vector2(f*.1,rr*.88)],rim,n),rim,c-Vector3(f*3,0,0))
	if not fine:
		grid(lathe(c,[Vector2(f*.8,rr*.93),Vector2(f*.9,.0)],rim,n),[Color(s.rim,0.).darkened(.45),.6,.4],c-Vector3(f*3,0,0))
		return
	grid(lathe(c,[Vector2(f*.1,rr*.9),Vector2(f*.12,0)],BLACK,n),BLACK,c-Vector3(f*3,0,0))
	grid(lathe(c,[Vector2(f*.3,rr*.76),Vector2(f*.32,rr*.3)],CHROME,n),[Color(.42,.42,.43,0),.8,.4],c-Vector3(f*3,0,0))
	for k in s.spokes:
		var a=TAU*k/s.spokes
		var twin=.09 if s.spokes==5 else 0.
		for g in ([-1,1] if twin>0 else [0]):
			var rows=[]
			for j in 5:
				var t=j/4.
				var rad=lerpf(rr*.16,rr*.95,t)
				var ang=a+g*twin*t
				var half=lerpf(rr*.105,rr*(.062 if s.spokes>7 else .095),t)
				var at=c+Vector3(0,cos(ang)*rad,sin(ang)*rad)
				var side=Vector3(0,-sin(ang),cos(ang))*half
				var face1=Vector3(f*lerpf(.80,.93,t),0,0)
				var deep=Vector3(f*lerpf(.45,.55,t),0,0)
				rows.append(PackedVector3Array([at-side+deep,at-side*.9+face1,at+side*.9+face1,at+side+deep]))
			grid(rows,rim,c-Vector3(f*2,0,0))
	ball(c+Vector3(f*.84,0,0),Vector3(.05,rr*.42,rr*.42),rim,12,6)
func stations():
	var out=[]
	var a=s.z[0]
	var b=s.z[1]
	var tips=11 if fine else 4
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
		if clean.is_empty() or v-clean.back()>.0025: clean.append(v)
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
		var x=ring(z)[0]*.9
		if absf(z-s.wheel[0])<s.r[0]+.1 or absf(z-s.wheel[1])<s.r[1]+.1: x-=.3
		rows.append(PackedVector3Array([Vector3(-x,s.low+.03,z),Vector3(x,s.low+.03,z)]))
	grid(rows,TRIM,Vector3(0,3,0))
	if s.has("bed"):
		var a=s.bed[0]
		var b=s.bed[1]
		var x=s.w[2][1]-.085
		var top1=curve(s.belt,2.)+.012
		var deep=.72
		for wall in [[Vector3(x,top1,a),Vector3(x,top1,b),Vector3(x,deep,a),Vector3(x,deep,b)],[Vector3(-x,top1,a),Vector3(-x,top1,b),Vector3(-x,deep,a),Vector3(-x,deep,b)],[Vector3(-x,top1+.1,a),Vector3(x,top1+.1,a),Vector3(-x,deep,a),Vector3(x,deep,a)],[Vector3(-x,top1,b),Vector3(x,top1,b),Vector3(-x,deep,b),Vector3(x,deep,b)],[Vector3(-x,deep,a),Vector3(x,deep,a),Vector3(-x,deep,b),Vector3(x,deep,b)]]:
			grid([PackedVector3Array([wall[0],wall[1]]),PackedVector3Array([wall[2],wall[3]])],TRIM,Vector3(0,1.4,(a+b)*.5),false,true)
		for f in [-1,1]:
			var q=s.w[2][1]*.965
			grid([PackedVector3Array([Vector3(f*x,top1,a),Vector3(f*x,top1,b)]),PackedVector3Array([Vector3(f*q,top1-.01,a),Vector3(f*q,top1-.01,b)])],PAINT,Vector3(0,-9,0))
func cabin():
	var z0=s.roof[0][0]
	var z1=s.roof.back()[0]
	var nz=30 if fine else 9
	var nu=12 if fine else 5
	var rows=[]
	for j in nz+1:
		var z=lerpf(z0,z1,j/float(nz))
		var q=PackedVector3Array()
		for i in nu+1: q.append(house(z,.015+.985*i/nu))
		rows.append(q)
	var pane=[Color(.045,.06,.068,.52),.2,.045]
	if not fine: pane=[Color(.035,.045,.052,0),.45,.09]
	both(rows,pane,Vector3(0,.5,0),fine)
	var g0=s.glass[0]
	var g1=s.glass[1]
	var roof_mat=BLACK if kind=="electric" else PAINT
	if kind=="electric": roof_mat=[Color(.02,.022,.027,0),.35,.07]
	var long=g1-g0
	var steps=maxi(8,int(long*7)) if fine else 3
	laid("house",[Vector2(g0,.43),Vector2(g1,.43),Vector2(g1+.03,1.),Vector2(g0-.05,1.)],roof_mat,steps,8 if fine else 3,.009)
	stripe("house",Vector2(z0+.02,.10),Vector2(g0+.03,.455),.085 if kind!="bus" else .14,PAINT,12 if fine else 3,.012)
	stripe("house",Vector2(g0,.435),Vector2(g1,.435),.035,PAINT if kind!="electric" else BLACK,steps,.013)
	# Rear quarter
	var a=s.side[0]
	var b=s.side[1]
	if z1-a>.06:
		laid("house",[Vector2(a,.012),Vector2(z1,.012),Vector2(z1,.24),Vector2(a+.02,.24)],PAINT,10 if fine else 2,3 if fine else 1,.009)
		laid("house",[Vector2(a+.02,.23),Vector2(z1-.02,.23),Vector2(g1+.03,.46),Vector2(b,.46)],PAINT,10 if fine else 2,5 if fine else 1,.0095)
	if curve(s.roof,z1)-curve(s.belt,z1)>.6:
		rows=[PackedVector3Array(),PackedVector3Array()]
		for i in nu+1:
			var p=house(z1,.015+.985*i/nu,.006)
			rows[0].append(p)
			rows[1].append(Vector3(0,p.y,z1))
		both(rows,PAINT,Vector3(0,.5,0))
	if s.post>-8: stripe("house",Vector2(s.post,.012),Vector2(s.post,.45),.085,BLACK,8 if fine else 2,.0105)
	if fine:
		stripe("house",Vector2(z0+.22,.02),Vector2(minf(a,z1-.05),.02),.022,CHROME if kind in ["family","suv","estate","cab"] else BLACK,16,.013)
		for f in [-1,1]:
			var base=Vector3(f*(ring(z0+.4)[0]-.02),curve(s.belt,z0+.4)+.10,z0+.46)
			ball(base+Vector3(f*.115,.03,0),Vector3(.21,.135,.13),PAINT,12,8,.75)
			ball(base+Vector3(f*.115,.03,.032),Vector3(.175,.105,.09),CHROME,10,6,.75)
			ball(base+Vector3(f*.03,-.03,0),Vector3(.14,.05,.07),BLACK,8,5)
func shut_lines():
	if not fine: return
	for z in s.doors:
		if z>s.wheel[1]-s.r[1]-.07 and z<s.wheel[1]+s.r[1]+.07:
			stripe("body",Vector2(s.wheel[1]-s.r[1]-.07,.3),Vector2(z,.6),.011,BLACK,8,.003)
		else: stripe("body",Vector2(z,.09),Vector2(z,.6),.011,BLACK,10,.003)
	stripe("body",Vector2(s.doors[0],.1),Vector2(minf(s.doors.back(),s.wheel[1]-s.r[1]-.08),.1),.011,BLACK,8,.003)
	stripe("body",Vector2(s.wheel[0]+s.r[0]+.09,.03),Vector2(s.wheel[1]-s.r[1]-.09,.03),.075,TRIM,10,.006)
	stripe("body",Vector2(s.z[0]+.28,.68),Vector2(s.roof[0][0],.68),.011,BLACK,12,.003)
	if kind=="van" or kind=="bus": return
	for j in s.doors.size()-1:
		var z=s.doors[j+1]-.19
		var p=body(z,.49)
		for f in [-1,1]: ball(Vector3(f*(p.x+.012),p.y,z),Vector3(.036,.03,.19),CHROME if kind=="family" else PAINT,8,5)
func lamps():
	var a=s.z[0]
	var V2=func(x,y): return Vector2(x,y)
	var w=s.w[0][1]
	var t=s.w.back()[1]
	match kind:
		"sport":
			face([V2.call(.50,.455),V2.call(w*.95,.56),V2.call(w*.95,.60),V2.call(.56,.485)],BLACK,false,.006)
			face([V2.call(.55,.468),V2.call(w*.93,.572),V2.call(w*.93,.590),V2.call(.58,.482)],LAMP,false,.010,8,1)
			face([V2.call(.22,.17),V2.call(w*.86,.18),V2.call(w*.90,.40),V2.call(.40,.31)],BLACK,false,.007)
			face([V2.call(-.2,.17),V2.call(.2,.17),V2.call(.3,.27),V2.call(-.3,.27)],BLACK,false,.007,6,2,false)
			face([V2.call(.20,.155),V2.call(w*.82,.16),V2.call(w*.82,.185),V2.call(.2,.18)],TRIM,false,.03,8,1)
			face([V2.call(-.8,.60),V2.call(.8,.60),V2.call(.86,.80),V2.call(-.86,.80)],BLACK,true,.006,12,3,false)
			face([V2.call(.34,.70),V2.call(t*.90,.74),V2.call(t*.90,.79),V2.call(.42,.73)],TAIL,true,.012)
			face([V2.call(-.72,.20),V2.call(.72,.20),V2.call(.62,.42),V2.call(-.62,.42)],TRIM,true,.012,10,2,false)
			for f in [-1,1]: ball(Vector3(f*.17,.50,s.z[1]+.01),Vector3(.15,.12,.12),CHROME,12,6)
			laid("body",[Vector2(.55,.22),Vector2(.96,.36),Vector2(.92,.56),Vector2(.62,.50)],BLACK,6,4,.005)
			for j in 4: laid("house",[Vector2(.80+j*.24,.5),Vector2(.93+j*.24,.5),Vector2(.91+j*.24,1.),Vector2(.78+j*.24,1.)],BLACK,2,6,.016)
			for f in [-1,1]: ball(Vector3(f*.72,1.0,2.02),Vector3(.045,.22,.2),BLACK,8,5)
			ball(Vector3(0,1.115,2.06),Vector3(1.86,.035,.30),BLACK,16,6,.6)
		"hybrid":
			face([V2.call(.40,.63),V2.call(w*.97,.76),V2.call(w*.97,.83),V2.call(.50,.67)],BLACK,false,.006)
			face([V2.call(.46,.648),V2.call(w*.95,.785),V2.call(w*.95,.815),V2.call(.52,.665)],LAMP,false,.010,8,1)
			face([V2.call(-.62,.25),V2.call(.62,.25),V2.call(.52,.43),V2.call(-.52,.43)],BLACK,false,.007,12,3,false)
			face([V2.call(-.8,.90),V2.call(.8,.90),V2.call(.8,.945),V2.call(-.8,.945)],TAIL,true,.010,16,1,false)
			face([V2.call(.62,.70),V2.call(t*.97,.76),V2.call(t*.97,.95),V2.call(.70,.93)],TAIL,true,.008)
			face([V2.call(-.66,.22),V2.call(.66,.22),V2.call(.6,.38),V2.call(-.6,.38)],TRIM,true,.008,10,2,false)
		"electric":
			face([V2.call(.46,.60),V2.call(w*.98,.70),V2.call(w*.98,.755),V2.call(.54,.645)],BLACK,false,.006)
			face([V2.call(.50,.612),V2.call(w*.96,.715),V2.call(w*.96,.742),V2.call(.56,.64)],LAMP,false,.010,8,1)
			face([V2.call(-.66,.235),V2.call(.66,.235),V2.call(.56,.335),V2.call(-.56,.335)],BLACK,false,.007,12,2,false)
			face([V2.call(.34,.86),V2.call(t*.98,.80),V2.call(t*.98,.90),V2.call(.38,.905)],TAIL,true,.009)
			face([V2.call(-.7,.20),V2.call(.7,.20),V2.call(.62,.36),V2.call(-.62,.36)],TRIM,true,.008,10,2,false)
		"family":
			face([V2.call(-.60,.27),V2.call(.60,.27),V2.call(.70,.52),V2.call(-.70,.52)],BLACK,false,.007,14,4,false)
			for j in 4: face([V2.call(-.62-j*.018,.31+j*.052),V2.call(.62+j*.018,.31+j*.052),V2.call(.62+j*.018,.322+j*.052),V2.call(-.62-j*.018,.322+j*.052)],CHROME,false,.014,14,1,false)
			face([V2.call(-.42,.585),V2.call(.42,.585),V2.call(.44,.635),V2.call(-.44,.635)],BLACK,false,.007,10,1,false)
			face([V2.call(.44,.60),V2.call(w*.98,.70),V2.call(w*.98,.79),V2.call(.48,.665)],[Color(.12,.13,.14,0),.4,.1],false,.006)
			face([V2.call(.48,.625),V2.call(w*.96,.735),V2.call(w*.96,.775),V2.call(.50,.655)],LAMP,false,.010,8,1)
			face([V2.call(.46,.82),V2.call(t*.98,.78),V2.call(t*.98,.93),V2.call(.44,.90)],TAIL,true,.009)
			face([V2.call(-.46,.875),V2.call(.46,.875),V2.call(.46,.895),V2.call(-.46,.895)],CHROME,true,.010,10,1,false)
			face([V2.call(-.62,.23),V2.call(.62,.23),V2.call(.58,.36),V2.call(-.58,.36)],TRIM,true,.008,10,2,false)
			for f in [-1,1]: ball(Vector3(f*.56,.27,s.z[1]-.02),Vector3(.12,.07,.12),CHROME,10,6)
		"supermini","estate","city","kei","cab":
			var h=curve(s.belt,a)
			var hb=curve(s.belt,s.z[1])
			var l=s.low
			if kind=="cab":
				face([V2.call(-.36,l+.16),V2.call(.36,l+.16),V2.call(.32,h-.04),V2.call(-.32,h-.04)],BLACK,false,.007,8,4,false)
				for j in 6: face([V2.call(-.30+j*.112,l+.18),V2.call(-.27+j*.112,l+.18),V2.call(-.27+j*.112,h-.06),V2.call(-.30+j*.112,h-.06)],CHROME,false,.016,2,3,false)
				for f in [-1,1]:
					ball(Vector3(f*.58,h-.13,tip(.58,h-.13,false)+.02),Vector3(.25,.25,.14),CHROME,14,8)
					ball(Vector3(f*.58,h-.13,tip(.58,h-.13,false)-.005),Vector3(.205,.205,.13),LAMP,14,8)
				ball(Vector3(0,curve(s.roof,-.12)+.055,-.12),Vector3(.46,.15,.17),[Color(1.,.62,.12,0),0.,.3,1.],12,8,.6)
			else:
				var gap=.40 if kind!="kei" else .34
				face([V2.call(-gap*.9,h-.13),V2.call(gap*.9,h-.13),V2.call(gap,h-.05),V2.call(-gap,h-.05)],BLACK,false,.007,10,2,false)
				face([V2.call(gap+.02,h-.17),V2.call(w*.97,h-.13),V2.call(w*.97,h+.015),V2.call(gap+.05,h-.045)],[Color(.12,.13,.14,0),.4,.1],false,.006)
				face([V2.call(gap+.06,h-.145),V2.call(w*.94,h-.105),V2.call(w*.94,h-.03),V2.call(gap+.08,h-.07)],LAMP,false,.011,8,1)
				face([V2.call(-w*.66,l+.08),V2.call(w*.66,l+.08),V2.call(w*.58,l+.24),V2.call(-w*.58,l+.24)],BLACK,false,.008,12,3,false)
				if kind=="estate":
					for j in 3: face([V2.call(-gap*.9,h-.118+j*.024),V2.call(gap*.9,h-.118+j*.024),V2.call(gap*.9,h-.110+j*.024),V2.call(-gap*.9,h-.110+j*.024)],CHROME,false,.014,10,1,false)
			var side1=t*(.93 if kind in ["kei","cab"] else .97)
			face([V2.call(t*.70,hb-.27),V2.call(side1,hb-.27),V2.call(side1,hb-.04),V2.call(t*.74,hb-.04)],TAIL,true,.010,5,4)
			if kind=="estate": face([V2.call(-t*.72,hb-.085),V2.call(t*.72,hb-.085),V2.call(t*.72,hb-.065),V2.call(-t*.72,hb-.065)],CHROME,true,.012,12,1,false)
			face([V2.call(-t*.76,l+.05),V2.call(t*.76,l+.05),V2.call(t*.72,l+.18),V2.call(-t*.72,l+.18)],TRIM,true,.012,12,2,false)
			if kind=="estate" and fine: stripe("house",Vector2(-.1,.60),Vector2(1.7,.60),.03,CHROME,14,.045)
			# Long plates at both ends; the small ones are for the narrow boxy car.
			var pw=.26 if kind!="kei" else .165
			var ph=.056 if kind!="kei" else .08
			var pf=l+.16 if kind!="cab" else l+.08
			face([V2.call(-pw,pf-ph),V2.call(pw,pf-ph),V2.call(pw,pf+ph),V2.call(-pw,pf+ph)],PLATE,false,.022,4,1,false)
			face([V2.call(-pw,hb-.20-ph),V2.call(pw,hb-.20-ph),V2.call(pw,hb-.20+ph),V2.call(-pw,hb-.20+ph)],PLATE if kind!="cab" else [Color(.86,.70,.10,0),0.,.6],true,.016,4,1,false)
			return
		"suv","pickup","van","bus":
			var low1=s.low
			var high1=curve(s.belt,a)
			var gw={"suv":.52,"pickup":.62,"van":.46,"bus":.5}[kind]
			var gy=lerpf(low1,high1,.50)
			face([V2.call(-gw*.92,gy),V2.call(gw*.92,gy),V2.call(gw,high1-.10),V2.call(-gw,high1-.10)],BLACK,false,.007,12,4,false)
			for j in (3 if kind!="bus" else 0):
				var y=lerpf(gy+.05,high1-.15,j/2.)
				face([V2.call(-gw*.94,y),V2.call(gw*.94,y),V2.call(gw*.94,y+.026),V2.call(-gw*.94,y+.026)],CHROME if kind!="van" else TRIM,false,.017,12,1,false)
			face([V2.call(gw+.05,high1-.27),V2.call(w*.98,high1-.25),V2.call(w*.98,high1-.07),V2.call(gw+.06,high1-.10)],[Color(.14,.15,.16,0),.5,.1],false,.006)
			face([V2.call(gw+.08,high1-.19),V2.call(w*.95,high1-.18),V2.call(w*.95,high1-.10),V2.call(gw+.08,high1-.12)],LAMP,false,.011)
			face([V2.call(-w*.8,low1+.10),V2.call(w*.8,low1+.10),V2.call(w*.8,gy-.09),V2.call(-w*.8,gy-.09)],TRIM if kind!="pickup" else CHROME,false,.012,14,3,false)
			var hy=curve(s.belt,s.z[1])
			face([V2.call(t*.80,hy-.36),V2.call(t*.99,hy-.36),V2.call(t*.99,hy-.06),V2.call(t*.80,hy-.06)],TAIL,true,.010,5,4)
			face([V2.call(-t*.82,low1+.09),V2.call(t*.82,low1+.09),V2.call(t*.82,low1+.26),V2.call(-t*.82,low1+.26)],TRIM if kind!="pickup" else CHROME,true,.018,12,2,false)
			if kind=="van":
				stripe("body",Vector2(s.doors[1],.33),Vector2(s.wheel[1]-s.r[1]-.1,.33),.10,TRIM,8,.012)
				laid("house",[Vector2(-.55,.012),Vector2(2.73,.012),Vector2(2.73,.45),Vector2(-.55,.45)],PAINT,18 if fine else 2,6 if fine else 2,.009)
				if fine:
					stripe("house",Vector2(1.0,.03),Vector2(1.0,.43),.011,BLACK,8,.013)
					stripe("house",Vector2(-.52,.05),Vector2(2.6,.05),.02,BLACK,14,.013)
			if kind=="bus" and fine:
				for j in 8: stripe("house",Vector2(-2.4+j*1.05,.012),Vector2(-2.4+j*1.05,.44),.09,BLACK,4,.011)
			if kind in ["suv","pickup"]:
				# Matt cladding around the arches
				for i in 2:
					var rows=[]
					var r=s.r[i]+.058
					for j in (19 if fine else 6):
						var ang=PI*j/(18. if fine else 5.)
						var q=PackedVector3Array()
						for k in [0.,.03,.075]:
							var z=s.wheel[i]-cos(ang)*(r+k)
							var y=s.r[i]+sin(ang)*(r+k)
							q.append(Vector3(side_at(z,maxf(y,s.low+.03))+.032-k*.12,y,z))
						rows.append(q)
					both(rows,TRIM,Vector3(0,.4,s.wheel[i]))
			if kind=="suv" and fine:
				stripe("house",Vector2(-.25,.56),Vector2(1.75,.56),.035,CHROME,14,.05)
	var py=.60 if kind in ["sport","hybrid"] else (.69 if kind in ["electric","family"] else .80)
	face([Vector2(-.155,py-.075),Vector2(.155,py-.075),Vector2(.155,py+.075),Vector2(-.155,py+.075)],PLATE,true,.016,2,1,false)
func interior():
	var e=Vector3(s.eye[0],s.eye[1],s.eye[2])
	var floor1=s.low+.10
	var seat=e.y-.68
	for row in ([0.] if kind in ["sport","van","bus","city"] else [0.,.88]):
		for f in [-1,1]:
			var p=Vector3(f*absf(e.x),seat,e.z+.10+row)
			ball(p+Vector3(0,-.02,0),Vector3(.50,.20,.52),CLOTH,10,6,.6)
			ball(p+Vector3(0,.33,.27),Vector3(.48,.66,.17),CLOTH,10,8,.6)
			ball(p+Vector3(0,.70,.31),Vector3(.25,.17,.10),CLOTH,8,6,.7)
	var dz=e.z-.70
	var half=minf(ring(dz)[0]-.09,1.1)
	var rows=[]
	for k in [Vector2(.16,-.46),Vector2(.15,-.24),Vector2(.02,-.215),Vector2(-.16,-.24),Vector2(-.42,-.27)]:
		rows.append(PackedVector3Array([Vector3(-half,e.y+k.y,dz+k.x),Vector3(half,e.y+k.y,dz+k.x)]))
	grid(rows,TRIM,Vector3(0,e.y-.7,dz-.3))
	var ctr=Vector3(e.x,e.y-.30,dz+.26)
	rows=[]
	for j in 21:
		var a=TAU*j/20
		var q=PackedVector3Array()
		for i in 7:
			var b=TAU*i/6
			var rad=.178+.015*cos(b)
			q.append(ctr+Vector3(sin(a)*rad,cos(a)*rad*.95,cos(a)*rad*-.32+.015*sin(b)))
		rows.append(q)
	grid(rows,BLACK,ctr)
	ball(ctr+Vector3(0,0,-.01),Vector3(.13,.11,.05),BLACK,8,6)
	ball(ctr,Vector3(.34,.028,.02),BLACK,6,4)
	for q in [[Vector3(e.x,e.y-.215,dz+.125),.13,.045],[Vector3(0,e.y-.25,dz+.19),.15,.085]]:
		grid([PackedVector3Array([q[0]+Vector3(-q[1],q[2],-.03),q[0]+Vector3(q[1],q[2],-.03)]),PackedVector3Array([q[0]+Vector3(-q[1],-q[2],0),q[0]+Vector3(q[1],-q[2],0)])],SCREEN,q[0]-Vector3(0,0,1))
	# Footwell: floor and bulkhead ahead of the dashboard, so no road shows through.
	var toe=minf(dz-.1,maxf(s.wheel[0]+s.r[0]+.07,dz-.7))
	grid([PackedVector3Array([Vector3(-half,floor1,toe),Vector3(half,floor1,toe)]),PackedVector3Array([Vector3(-half,floor1,dz),Vector3(half,floor1,dz)])],CLOTH,Vector3(0,-9,0))
	grid([PackedVector3Array([Vector3(-half,floor1,toe),Vector3(half,floor1,toe)]),PackedVector3Array([Vector3(-half,e.y-.24,toe),Vector3(half,e.y-.24,toe)])],TRIM,Vector3(0,floor1,toe-9))
	grid([PackedVector3Array([Vector3(-half,floor1,dz),Vector3(half,floor1,dz)]),PackedVector3Array([Vector3(-half,floor1,s.roof.back()[0]),Vector3(half,floor1,s.roof.back()[0])])],CLOTH,Vector3(0,-9,0))
	ball(Vector3(0,house(s.glass[0],1.).y-.09,s.glass[0]-.06),Vector3(.23,.06,.03),BLACK,8,5,.7)
func fresh():
	data=[]
	for i in 2: data.append([PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedVector2Array(),PackedVector2Array(),PackedInt32Array()])
func finish():
	var m=ArrayMesh.new()
	for d in data:
		if d[0].is_empty(): continue
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=d[0]
		a[Mesh.ARRAY_NORMAL]=d[1]
		a[Mesh.ARRAY_COLOR]=d[2]
		a[Mesh.ARRAY_TEX_UV]=d[3]
		a[Mesh.ARRAY_TEX_UV2]=d[4]
		a[Mesh.ARRAY_INDEX]=d[5]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m
func make(name1,detail,with_wheels=true):
	kind=name1
	s=specs[kind]
	fine=detail
	fresh()
	hull()
	cabin()
	shut_lines()
	lamps()
	if fine: interior()
	if with_wheels:
		for i in 2:
			for f in [-1,1]: wheel(hub(i,f),s.r[i],f)
	return finish()
func hub(i,f):
	return Vector3(f*(curve(s.w,s.wheel[i])*.985+.008),s.r[i],s.wheel[i])
func make_wheel(name1,i,f):
	kind=name1
	s=specs[kind]
	fine=true
	fresh()
	wheel(Vector3.ZERO,s.r[i],f)
	return finish()
