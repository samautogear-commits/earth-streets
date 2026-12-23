extends "res://rigs.gd"
# Ten families of helicopter, each its own airframe, with ten differently equipped members.
# Front is -Z, skids or wheels stand at y 0. The body is one skin with real windows cut out of it.
const PANE=[Color(.010,.016,.018,.34),0.,.03,24.]
const HAZE=[Color(.012,.018,.020,.62),0.,.03,24.]
func point(cols,z,phi):
	# phi is measured from the top of the body, in degrees, positive to the right.
	var a=deg_to_rad(phi)
	var e=curve(cols[4],z)
	var sn=sin(a)
	var cs=cos(a)
	return Vector3(signf(sn)*pow(absf(sn),e)*maxf(.001,curve(cols[1],z)),curve(cols[3],z)+signf(cs)*pow(absf(cs),e)*maxf(.001,curve(cols[2],z)),z)
func skin(keys,windows,mat=SKIN,belly=null,line=110.):
	# windows: [z0, z1, phi0, phi1, slope]; both sides at once.
	var cols=[[],[],[],[],[]]
	for k in keys:
		for j in range(1,5): cols[j].append([k[0],k[j]])
	var zs=[]
	var n=34 if fine else 10
	for i in n+1: zs.append(lerpf(keys[0][0],keys[-1][0],i/float(n)))
	var fs=[]
	var m=18 if fine else 6
	for i in m+1: fs.append(180.*i/m)
	for w in windows:
		for k in 2: zs.append(w[k])
		for k in [2,3]: fs.append(w[k])
	if belly!=null: fs.append(line)
	zs.sort()
	fs.sort()
	zs=tidy(zs,.012)
	fs=tidy(fs,.8)
	var all=[]
	for f in range(fs.size()-1,0,-1): all.append(-fs[f])
	all.append_array(fs)
	var rows=[]
	var norms=[]
	for z in zs:
		var q=PackedVector3Array()
		var nn=PackedVector3Array()
		for f in all:
			var p=point(cols,z,f)
			var du=point(cols,z,f+1.5)-point(cols,z,f-1.5)
			var dv=point(cols,minf(z+.02,keys[-1][0]),f)-point(cols,maxf(z-.02,keys[0][0]),f)
			var c=dv.cross(du)
			c=c.normalized() if c.length_squared()>1e-14 else Vector3(0,0,-1. if z<0 else 1.)
			if c.dot(p-Vector3(0,curve(cols[3],z),z))<0.: c=-c
			q.append(p)
			nn.append(c)
		rows.append(q)
		norms.append(nn)
	for j in zs.size()-1:
		var run=PackedVector3Array()
		for i in all.size()-1:
			var zm=(zs[j]+zs[j+1])*.5
			var fm=absf(all[i]+all[i+1])*.5
			var use=mat
			var glass=false
			for w in windows:
				if zm>w[0] and zm<w[1] and fm>w[2] and fm<w[3]:
					use=w[4] if w.size()>4 else PANE
					glass=use[0].a>.0 and use[0].a<.99
			if use==mat and belly!=null and fm>line: use=belly
			if not fine and glass:
				use=[Color(.02,.028,.032,0),0.,.06]
				glass=false
			lay([PackedVector3Array([rows[j][i],rows[j][i+1]]),PackedVector3Array([rows[j+1][i],rows[j+1][i+1]])],PackedVector3Array([norms[j][i],norms[j][i+1],norms[j+1][i],norms[j+1][i+1]]),use,false,glass)
	# Rounded ends
	for e in [0,-1]:
		var k=keys[e]
		if k[1]>.03: ball(Vector3(0,k[3],k[0]),Vector3(k[1]*2.,k[2]*2.,.06),mat,18,10)
	# Dark seals round the glass
	if fine:
		for w in windows:
			if w.size()>5: continue
			for f in [-1.,1.]:
				var loop=[]
				for t in 9: loop.append(point(cols,lerpf(w[0],w[1],t/8.),f*w[2]))
				for t in range(1,7): loop.append(point(cols,w[1],f*lerpf(w[2],w[3],t/6.)))
				for t in range(1,9): loop.append(point(cols,lerpf(w[1],w[0],t/8.),f*w[3]))
				for t in range(1,7): loop.append(point(cols,w[0],f*lerpf(w[3],w[2],t/6.)))
				for t in loop.size()-1: 
					if loop[t].distance_to(loop[t+1])>.004: rod(loop[t],loop[t+1],.010,BLACK,5)
	return cols
func tidy(a,gap):
	var out1=[]
	for v in a:
		if out1.is_empty() or v-out1.back()>gap: out1.append(v)
	return out1
func wing(root,tip,ca,cb,thick,up,mat):
	# A tapered fin or tailplane between two leading edges.
	var prof=[[0.,0.],[.04,.42],[.14,.80],[.34,1.],[.66,.62],[1.,.03],[.66,-.62],[.34,-1.],[.14,-.80],[.04,-.42],[0.,0.]]
	var rows=[]
	for i in 6:
		var t=i/5.
		var chord=lerpf(ca,cb,t)
		var th=thick*lerpf(1.,cb/ca,t)*(1. if i<5 else .4)
		var q=PackedVector3Array()
		for k in prof: q.append(root.lerp(tip,t)+Vector3(0,0,k[0]*chord)+up*k[1]*th*.5)
		rows.append(q)
	grid(rows,mat,root.lerp(tip,.5)+Vector3(0,0,lerpf(ca,cb,.5)*.4))
	var last=PackedVector3Array()
	for p in rows[5]: last.append(tip+Vector3(0,0,cb*.4))
	grid([rows[5],last],mat,root)
func skids(w,z0,z1,y=.72,high=0.):
	for f in [-1.,1.]:
		pipe([Vector3(f*w,.22,z0-.42),Vector3(f*w,.085,z0-.22),Vector3(f*w,.055,z0),Vector3(f*w,.055,z1)],.050,IRON,12)
		for z in [z0+.45,z1-.55]:
			pipe([Vector3(0,y+high+.02,z),Vector3(f*w*.55,y+high-.02,z),Vector3(f*w*.93,.40,z),Vector3(f*w,.07,z)],.036,IRON,10)
		block(Vector3(f*w*1.0,.115,z0+.95),Vector3(.15,.02,.42),BLACK,.3)
func wheels_at(list):
	for q in list:
		for f in [-1.,1.]:
			var p=Vector3(f*q[0],q[2],q[1])
			rod(p+Vector3(-f*.02,.0,0),p+Vector3(-f*q[3],q[4],0),.045,STEEL,12)
			for x in ([0.] if q[2]<.24 else [-.09,.09]):
				grid(lathe(p+Vector3(x,0,0),[Vector2(-.07,q[2]*.6),Vector2(-.075,q[2]*.9),Vector2(-.04,q[2]),Vector2(.04,q[2]),Vector2(.075,q[2]*.9),Vector2(.07,q[2]*.6)],RUBBER,22 if fine else 9),RUBBER,p+Vector3(x,0,0))
				rod(p+Vector3(x-.05,0,0),p+Vector3(x+.05,0,0),q[2]*.6,ALLOY,18)
func seats_at(z,y,w,rows1=1,gap=.92):
	block(Vector3(0,y-.27,z+.02+gap*(rows1-1)*.5),Vector3(w*1.62,.04,1.25+gap*(rows1-1)),TRIM,.2)
	for r in rows1:
		for f in [-1.,1.]: chair(Vector3(f*w*.46,y,z+r*gap),minf(.48,w*.80),.62)
	# Instrument panel, pedestal and sticks
	var pz=z-.68
	block(Vector3(0,y+.24,pz),Vector3(w*1.05,.30,.16),TRIM,.35,Basis(Vector3.RIGHT,-.25))
	block(Vector3(0,y+.41,pz-.09),Vector3(w*1.15,.04,.24),BLACK,.4)
	for f in [-1.,1.]:
		style=1.
		grid([PackedVector3Array([Vector3(f*w*.27-.15,y+.35,pz+.066),Vector3(f*w*.27+.15,y+.35,pz+.066)]),PackedVector3Array([Vector3(f*w*.27-.15,y+.17,pz+.112),Vector3(f*w*.27+.15,y+.17,pz+.112)])],SCREEN,Vector3(0,y,pz-9.))
		style=0.
		pipe([Vector3(f*w*.46,y-.24,z-.30),Vector3(f*w*.46,y+.08,z-.34),Vector3(f*w*.46-.02,y+.20,z-.28)],.012,IRON,6)
	block(Vector3(0,y-.05,z-.30),Vector3(.20,.34,.75),TRIM,.3)
func mast(p,h,cowl=true):
	rod(p-Vector3(0,.35,0),p+Vector3(0,h,0),.055,STEEL,16)
	if cowl: rod(p-Vector3(0,.35,0),p-Vector3(0,-.02,0),.20,IRON,22,.10)
	disc_flat(p+Vector3(0,h*.45,0),.17,.03,STEEL)
	for k in 3:
		var a=TAU*k/3.
		rod(p+Vector3(cos(a)*.16,h*.45,sin(a)*.16),p+Vector3(cos(a)*.13,h*.95,sin(a)*.13),.010,CHROME,6)
func blades(count,r,chord=.24,droop=.10):
	# A main rotor round its own hub.
	begin()
	rod(Vector3(0,-.10,0),Vector3(0,.10,0),.13,STEEL,20)
	ball(Vector3(0,.10,0),Vector3(.24,.14,.24),IRON,16,8)
	for k in count:
		var turn=Basis(Vector3.UP,TAU*k/count)
		var rows=[]
		for i in 9:
			var t=i/8.
			var x=lerpf(.62,r,t)
			var c=chord*(1. if t<.94 else .72)
			var y=-droop*t*t
			var q=PackedVector3Array()
			for g in [[-.5,0.],[-.42,.055],[-.2,.075],[.1,.055],[.5,.0],[.1,-.035],[-.2,-.05],[-.42,-.04],[-.5,0.]]: q.append(turn*(Vector3(x,y+g[1]*.55+.03*g[0]*(1.-t),g[0]*c)))
			rows.append(q)
		grid(rows.slice(0,8),[Color(.030,.032,.035,0),.1,.5],turn*Vector3(r*.5,-.02,0))
		grid(rows.slice(7,9),[Color(.80,.62,.05,0),.0,.45],turn*Vector3(r*.96,-droop*.9,0))
		block(turn*Vector3(.40,.0,0),Vector3(.62,.07,.10),STEEL,.4,turn)
		block(turn*Vector3(.66,.0,0),Vector3(.16,.085,.16),IRON,.4,turn)
		rod(turn*Vector3(.20,-.09,.10),turn*Vector3(.42,-.02,.12),.012,CHROME,6)
	return finish(false)
func small_rotor(count,r):
	begin()
	rod(Vector3(-.06,0,0),Vector3(.09,0,0),.055,STEEL,14)
	for k in count:
		var turn=Basis(Vector3.RIGHT,TAU*k/count)
		block(turn*Vector3(.03,r*.55,0),Vector3(.022,r*.90,.125),[Color(.035,.036,.04,0),.1,.45],.4,turn*Basis(Vector3.UP,.18))
		block(turn*Vector3(.03,r*.965,0),Vector3(.024,r*.08,.126),[Color(.75,.05,.03,0),0.,.45],.4,turn*Basis(Vector3.UP,.18))
	return finish(false)
func intake(x,y,z,w,h,l):
	loft([[z,w,h,y,.7,x],[z+l*.25,w*1.12,h*1.12,y,.7,x],[z+l*.7,w,h,y,.75,x],[z+l,w*.55,h*.55,y,.9,x]],SKIN,12,18)
	style=0.
	patch=Vector2(w*2.,h*2.)
	block(Vector3(x,y,z-.005),Vector3(w*1.5,h*1.5,.03),[Color(.030,.031,.034,0),.3,.45,12.],.4)
	patch=Vector2.ONE
func stack(a,b,r):
	rod(a,b,r,STACK,20,r*1.05)
	rod(b-(b-a).normalized()*.02,b+(b-a).normalized()*.004,r*.86,BLACK,18)
func doorline(cols,z0,z1,f0,f1,handle=true):
	if not fine: return
	for f in [-1.,1.]:
		var loop=[]
		for t in 7: loop.append(point(cols,lerpf(z0,z1,t/6.),f*f0))
		for t in range(1,9): loop.append(point(cols,z1,f*lerpf(f0,f1,t/8.)))
		for t in range(1,7): loop.append(point(cols,lerpf(z1,z0,t/6.),f*f1))
		for t in range(1,9): loop.append(point(cols,z0,f*lerpf(f1,f0,t/8.)))
		for t in loop.size()-1: rod(loop[t],loop[t+1],.0045,BLACK,4)
		if handle: 
			var p=point(cols,z1-.12,f*lerpf(f0,f1,.62))
			block(p+Vector3(f*.008,0,0),Vector3(.022,.035,.13),CHROME,.4)
func beacon(p,mat): 
	ball(p,Vector3(.085,.085,.085),mat,10,6)
const RED_LAMP=[Color(.65,.02,.02,0),0.,.15,2.]
const GREEN_LAMP=[Color(.02,.50,.10,0),0.,.15]
func extras_for(v,o):
	# What sets the ten members of a family apart.
	var y=o.belly
	match v:
		1:
			round_light(Vector3(.30,y-.10,o.nose+.75),.13,false,IRON)
			rod(Vector3(.30,y+.05,o.nose+.80),Vector3(.30,y-.05,o.nose+.80),.03,IRON,10)
		2:
			# Camera ball under the chin
			rod(Vector3(0,y+.06,o.nose+.62),Vector3(0,y-.04,o.nose+.62),.09,IRON,16)
			ball(Vector3(0,y-.12,o.nose+.62),Vector3(.30,.30,.30),IRON,20,14)
			ball(Vector3(0,y-.13,o.nose+.50),Vector3(.13,.13,.09),[Color(.03,.02,.05,0),.4,.03],14,8)
		3:
			# Emergency floats on the skids
			var fy=.17 if o.track<1.13 and not o.has("second") and not o.has("fan") else y+.12
			var fx=o.track if fy<.2 else o.side+.10
			for f in [-1.,1.]: loft([[-1.25,.05,.05,fy,.9,f*fx],[-1.0,.13,.12,fy,.9,f*fx],[.95,.13,.12,fy,.9,f*fx],[1.2,.05,.05,fy,.9,f*fx]],[Color(.75,.55,.06,0),0.,.6],14,16)
		4:
			# Rescue hoist
			pipe([Vector3(.45,o.roof-.05,.25),Vector3(o.side+.30,o.roof+.05,.25),Vector3(o.side+.42,o.roof-.02,.25)],.04,IRON,12)
			rod(Vector3(o.side+.30,o.roof-.02,.12),Vector3(o.side+.30,o.roof-.02,.38),.085,STEEL,18)
			rod(Vector3(o.side+.40,o.roof-.03,.25),Vector3(o.side+.40,o.roof-.42,.25),.006,STEEL,5)
			ball(Vector3(o.side+.40,o.roof-.47,.25),Vector3(.06,.12,.05),[Color(.75,.45,.03,0),.2,.4],10,8)
		5:
			for f in [-1.,1.]: loft([[-.35,.06,.05,y+.20,.8,f*(o.side+.16)],[-.10,.17,.16,y+.20,.7,f*(o.side+.17)],[.95,.17,.16,y+.20,.7,f*(o.side+.17)],[1.35,.05,.05,y+.22,.8,f*(o.side+.15)]],SKIN,16,18)
		6:
			# Loudspeakers and two lamps
			for f in [-1.,1.]:
				round_light(Vector3(f*.32,y-.02,o.nose+.55),.09,false,IRON)
				block(Vector3(f*(o.side+.08),y+.12,.35),Vector3(.16,.22,.34),IRON,.3)
		7:
			# Wire cutters above and below, tall aerials
			for q in [[o.roof+.18,.18],[y-.16,-.18]]: block(Vector3(0,q[0],o.nose+1.05),Vector3(.02,.34,.10),IRON,.2,Basis(Vector3.RIGHT,-signf(q[1])*.5))
			for z in [1.1,1.9]: rod(Vector3(0,o.roof-.05,z),Vector3(0,o.roof+.42,z+.12),.007,BLACK,5)
		8:
			# Weather radar in a black nose
			ball(Vector3(0,o.chin,o.nose+.06),Vector3(.44,.38,.40),BLACK,20,14)
		9:
			block(Vector3(0,y-.10,.30),Vector3(.62,.24,1.35),SKIN,.45)
	if v%3==0: 
		for f in [-1.,1.]: rod(Vector3(f*o.side*.55,o.chin-.02,o.nose+.35),Vector3(f*o.side*.55,o.chin-.04,o.nose-.12),.012,STEEL,6)
func airframe(f,v):
	begin()
	var o={"rotor":Vector3(0,2.62,0),"count":2+(v%3),"r":5.,"tail":null,"belly":.60,"nose":-2.2,"roof":2.0,"side":.78,"track":.95,"chin":1.05}
	var pale=PALE
	var y0=0.
	match f:
		"heli scout":
			# A glass egg for two on a slim boom
			var keys=[[-1.75,.05,.05,1.05,1.],[-1.60,.32,.34,1.08,.95],[-1.15,.60,.62,1.18,.92],[-.45,.70,.74,1.26,.9],[.25,.66,.70,1.28,.88],[.85,.42,.46,1.34,.9],[1.25,.17,.19,1.42,1.]]
			var cols=skin(keys,[[-1.62,-.52,1.6,72.],[-1.55,-.78,78.,118.],[-.44,.20,28.,98.]],SKIN,pale,112.)
			doorline(cols,-.50,.26,22.,124.)
			loft([[1.0,.15,.17,1.40,.95],[2.6,.095,.10,1.50,1.],[4.75,.060,.065,1.60,1.]],SKIN,16,16)
			seats_at(-.30,.86,.62)
			motor(Vector3(0,1.06,.78),4,ALLOY)
			intake(0.,1.98,-.1,.17,.12,.95)
			wing(Vector3(0,1.62,4.35),Vector3(0,2.35,4.75),.55,.30,.05,Vector3.RIGHT,SKIN)
			wing(Vector3(0,1.56,4.35),Vector3(0,1.02,4.62),.45,.25,.05,Vector3.RIGHT,SKIN)
			wing(Vector3(0,1.60,3.65),Vector3(.62,1.60,3.75),.35,.25,.04,Vector3.UP,SKIN)
			skids(.88,-1.05,1.05,.62)
			mast(Vector3(0,2.05,0),.52)
			stack(Vector3(.16,1.05,1.05),Vector3(.26,.92,1.42),.045)
			o.merge({"rotor":Vector3(0,2.60,0),"count":2 if v%2==0 else 3,"tail":Vector3(.10,1.61,4.72),"tr":.50,"eye":Vector3(-.28,1.68,-.18),"belly":.58,"nose":-1.75,"roof":1.98,"side":.68,"track":.88},true)
		"heli patrol","heli mountain":
			var m=f=="heli mountain"
			var keys=[[-2.35,.05,.05,.98,1.],[-2.18,.30,.26,1.0,.9],[-1.65,.60,.52,1.14,.82],[-.95,.76,.70,1.28,.78],[.35,.78,.72,1.30,.75],[1.10,.62,.56,1.38,.80],[1.75,.30,.32,1.52,.9]]
			if m: keys=[[-2.30,.05,.05,1.02,1.],[-2.10,.36,.30,1.06,.8],[-1.50,.72,.60,1.22,.68],[-.80,.84,.72,1.32,.62],[.45,.84,.72,1.32,.62],[1.15,.64,.52,1.42,.72],[1.80,.28,.28,1.55,.9]]
			for k in keys: k[3]+=.16 if m else 0.
			var cols=skin(keys,[[-1.92,-.92,1.6,64.],[-2.05,-1.42,100.,130.],[-.86,-.12,34.,92.],[-.02,.72,34.,92.,HAZE]],SKIN,pale if not m else BLACK,118.)
			doorline(cols,-.90,-.07,26.,134.)
			doorline(cols,-.05,.80,26.,134.)
			loft([[1.45,.30,.30,1.54+(.16 if m else 0.),.9],[3.0,.17,.18,1.66+(.16 if m else 0.),1.],[5.0,.10,.11,1.76+(.16 if m else 0.),1.]],SKIN,18,18)
			y0=.16 if m else 0.
			seats_at(-.62,.92+y0,.72,2)
			loft([[-.75,.16,.06,1.98+y0,.7],[-.30,.40,.20,2.04+y0,.65],[.80,.40,.20,2.04+y0,.65],[1.60,.20,.12,1.86+y0,.8]],SKIN,18,20)
			for g in [-1.,1.]:
				block(Vector3(g*.395,2.06+y0,-.05),Vector3(.03,.20,.44),[Color(.030,.031,.034,0),.3,.45,12.],.3)
				stack(Vector3(g*.24,2.02+y0,.85),Vector3(g*.36,2.24+y0,1.22),.085)
			wing(Vector3(0,1.80+y0,4.55),Vector3(0,2.72+y0,5.05),.72,.42,.06,Vector3.RIGHT,SKIN)
			wing(Vector3(0,1.74+y0,4.60),Vector3(0,1.12+y0,4.95),.55,.32,.06,Vector3.RIGHT,SKIN)
			for g in [-1.,1.]:
				wing(Vector3(0,1.70+y0,3.55),Vector3(g*.95,1.70+y0,3.68),.42,.32,.05,Vector3.UP,SKIN)
				if m: wing(Vector3(g*.95,1.45+y0,3.58),Vector3(g*.95,2.05+y0,3.72),.40,.28,.03,Vector3.RIGHT,SKIN)
			skids(.95 if not m else 1.05,-1.25,1.15,.68,y0)
			mast(Vector3(0,2.14+y0,.02),.46-y0*.5)
			o.merge({"rotor":Vector3(0,2.64+y0*.5,.02),"count":2 if not m else 3,"tail":Vector3(.13,1.80+y0,4.95),"tr":.72,"eye":Vector3(-.33,1.76+y0,-.52),"belly":.62+y0,"nose":-2.35,"roof":2.05+y0,"side":.78 if not m else .84,"track":.95 if not m else 1.05,"chin":1.0+y0},true)
			if not m and v%2==1:
				for g in [-1.,1.]: ball(Vector3(g*.30,.62,-1.35),Vector3(.10,.05,.14),[Color(.02,.10,.80,0) if g>0 else Color(.75,.02,.03,0),0.,.12,6. if g>0 else 5.],10,6)
		"heli utility":
			# Broad cabin with sliding doors and a deep chin
			var keys=[[-2.75,.06,.05,.95,1.],[-2.55,.44,.28,.98,.8],[-1.95,.82,.56,1.14,.62],[-1.25,1.02,.76,1.34,.52],[.95,1.05,.78,1.36,.50],[1.60,.76,.60,1.46,.62],[2.25,.40,.36,1.62,.8]]
			var cols=skin(keys,[[-2.22,-1.38,1.6,58.],[-2.42,-1.80,104.,136.],[-1.28,-.62,36.,88.],[-.42,.22,38.,86.,HAZE],[.30,.90,38.,86.,HAZE]],SKIN,pale,122.)
			doorline(cols,-1.32,-.56,28.,136.)
			doorline(cols,-.50,1.0,28.,136.)
			loft([[1.95,.40,.38,1.60,.8],[3.6,.24,.25,1.74,.9],[5.4,.14,.16,1.92,1.]],SKIN,18,18)
			seats_at(-1.02,.88,.92,3,.86)
			loft([[-.9,.18,.06,2.08,.7],[-.45,.50,.24,2.14,.6],[.95,.50,.24,2.14,.6],[1.95,.26,.16,1.96,.8]],SKIN,18,20)
			for g in [-1.,1.]: block(Vector3(g*.49,2.16,-.15),Vector3(.03,.24,.55),[Color(.030,.031,.034,0),.3,.45,12.],.3)
			stack(Vector3(0,2.12,1.65),Vector3(0,2.20,2.20),.17)
			wing(Vector3(0,1.96,4.85),Vector3(0,3.05,5.65),.95,.50,.08,Vector3.RIGHT,SKIN)
			for g in [-1.,1.]: wing(Vector3(0,1.80,3.75),Vector3(g*1.30,1.80,3.88),.55,.40,.06,Vector3.UP,SKIN)
			skids(1.12,-1.45,1.35,.64)
			mast(Vector3(0,2.30,.02),.34)
			o.merge({"rotor":Vector3(0,2.74,.02),"count":2 if v%3!=1 else 4,"chord":.34,"tail":Vector3(.13,2.86,5.62),"tr":.80,"eye":Vector3(-.42,1.76,-.92),"belly":.60,"nose":-2.75,"roof":2.14,"side":1.05,"track":1.12,"chin":.96},true)
		"heli executive":
			# Long, sleek, wheels tucked under sponsons, fan in the tail
			var keys=[[-3.05,.04,.04,1.02,1.],[-2.75,.30,.22,1.04,.9],[-2.05,.68,.48,1.16,.78],[-1.20,.86,.70,1.32,.70],[1.10,.88,.72,1.34,.68],[2.0,.62,.52,1.42,.78],[3.0,.30,.30,1.52,.95],[4.5,.17,.20,1.62,1.]]
			var cols=skin(keys,[[-2.16,-1.30,1.6,60.],[-1.18,-.60,36.,84.],[-.46,.04,38.,82.,HAZE],[.14,.64,38.,82.,HAZE],[.74,1.20,40.,80.,HAZE]],SKIN,BLACK if v%2 else pale,116.)
			doorline(cols,-1.24,-.52,28.,132.)
			doorline(cols,-.50,.70,28.,132.)
			seats_at(-.95,.94,.78,3,.82)
			loft([[-1.05,.14,.04,2.04,.8],[-.45,.44,.21,2.08,.7],[1.20,.46,.22,2.08,.7],[2.35,.18,.12,1.86,.9]],SKIN,20,20)
			for g in [-1.,1.]:
				intake(g*.36,2.10,-.35,.12,.11,.8)
				stack(Vector3(g*.30,2.06,1.55),Vector3(g*.42,2.16,1.98),.095)
				loft([[.35,.05,.05,.86,.8,g*.86],[.75,.16,.17,.86,.75,g*.92],[1.55,.16,.17,.86,.75,g*.92],[2.15,.04,.05,.92,.8,g*.80]],SKIN,16,16)
				wing(Vector3(0,1.62,3.75),Vector3(g*1.05,1.62,3.92),.50,.36,.05,Vector3.UP,SKIN)
				wing(Vector3(g*1.05,1.34,3.82),Vector3(g*1.05,2.05,4.05),.44,.30,.04,Vector3.RIGHT,SKIN)
			# Fan duct
			var c=Vector3(0,1.78,4.95)
			for g in [-1.,1.]: ring_at(c+Vector3(g*.10,0,0),.40,.56,SKIN,Vector3(g,0,0),32,.03)
			grid(lathe(c,[Vector2(-.12,.41),Vector2(.12,.41)],SKIN,30),BLACK,c,false,true)
			grid(lathe(c,[Vector2(-.105,.56),Vector2(.105,.56)],SKIN,30),SKIN,c)
			wing(Vector3(0,2.18,4.80),Vector3(0,3.02,5.40),.80,.45,.10,Vector3.RIGHT,SKIN)
			wheels_at([[1.0,1.15,.20,.12,.55],[.09,-1.95,.17,.05,.60]])
			mast(Vector3(0,2.26,.02),.36)
			o.merge({"rotor":Vector3(0,2.70,.02),"count":4+v%2,"chord":.21,"tail":Vector3(-.02,1.78,4.95),"tr":.39,"fan":8,"eye":Vector3(-.36,1.78,-.85),"belly":.62,"nose":-3.05,"roof":2.10,"side":.88,"track":1.0,"chin":1.03},true)
		"heli medevac":
			# A pod with clamshell doors under a high boom
			var keys=[[-2.45,.06,.06,.98,1.],[-2.25,.42,.34,1.02,.8],[-1.70,.76,.62,1.18,.66],[-1.0,.90,.76,1.32,.58],[1.05,.90,.78,1.34,.56],[1.55,.74,.68,1.32,.62],[1.95,.30,.36,1.28,.8]]
			var cols=skin(keys,[[-1.98,-1.10,1.6,62.],[-2.12,-1.52,102.,134.],[-1.0,-.38,36.,90.],[-.14,.62,38.,86.,HAZE],[1.18,1.62,34.,84.,HAZE]],SKIN,pale,104.)
			doorline(cols,-1.04,-.32,28.,136.)
			doorline(cols,-.26,.98,28.,136.)
			seats_at(-.78,.90,.84,2,.95)
			loft([[-.9,.20,.05,2.08,.7],[-.4,.52,.22,2.12,.62],[1.3,.50,.24,2.10,.65],[2.4,.24,.20,2.02,.8],[5.0,.12,.13,2.12,1.]],SKIN,28,20)
			for g in [-1.,1.]:
				intake(g*.40,2.14,-.40,.13,.12,.8)
				stack(Vector3(g*.36,2.10,1.35),Vector3(g*.50,2.18,1.80),.095)
				wing(Vector3(0,2.10,4.35),Vector3(g*1.15,2.10,4.48),.48,.36,.05,Vector3.UP,SKIN)
				wing(Vector3(g*1.15,1.70,4.40),Vector3(g*1.15,2.55,4.62),.52,.34,.04,Vector3.RIGHT,SKIN)
				# The cross on each flank
				var p=point(cols,.24,g*106.)
				var red=[Color(.70,.015,.02,0),0.,.25]
				var lean1=Basis(Vector3.BACK,g*.05)
				block(p+Vector3(g*.012,-.06,0),Vector3(.016,.40,.135),red,.2,lean1)
				block(p+Vector3(g*.012,-.06,0),Vector3(.016,.135,.40),red,.2,lean1)
				block(Vector3(g*.20,1.0,1.93),Vector3(.012,.5,.02),BLACK,.2)
			wing(Vector3(0,2.18,4.55),Vector3(0,3.05,5.15),.70,.42,.07,Vector3.RIGHT,SKIN)
			block(Vector3(0,1.02,.62),Vector3(.55,.10,1.7),PALE,.4)
			skids(1.02,-1.25,1.20,.64)
			mast(Vector3(0,2.28,.02),.36)
			o.merge({"rotor":Vector3(0,2.72,.02),"count":4,"tail":Vector3(.12,2.92,5.12),"tr":.62,"eye":Vector3(-.38,1.76,-.68),"belly":.58,"nose":-2.45,"roof":2.12,"side":.90,"track":1.02,"chin":1.0},true)
		"heli lift":
			# A big transport: sponsons, tricycle wheels, tail ramp
			var keys=[[-3.35,.06,.06,1.10,1.],[-3.10,.48,.36,1.12,.8],[-2.45,.86,.68,1.24,.62],[-1.70,1.0,.84,1.38,.50],[1.70,1.02,.86,1.40,.48],[2.60,.72,.62,1.60,.6],[3.40,.34,.34,1.84,.85],[4.9,.20,.24,2.02,1.]]
			var win=[[-2.72,-1.92,1.6,60.],[-2.86,-2.26,104.,134.],[-1.82,-1.24,38.,84.]]
			for j in 4: win.append([-.92+j*.64,-.56+j*.64,50.,78.,HAZE])
			var cols=skin(keys,win,SKIN,pale,126.)
			doorline(cols,-1.88,-1.18,30.,136.)
			doorline(cols,-1.06,.08,34.,138.)
			seats_at(-1.60,.96,.92,1)
			for j in 4:
				for g in [-1.,1.]: chair(Vector3(g*.62,.92,-.45+j*.62),.44,.55)
			block(Vector3(0,.68,.6),Vector3(1.7,.04,4.0),TRIM,.2)
			loft([[-1.5,.22,.05,2.20,.7],[-.9,.62,.27,2.28,.6],[1.5,.62,.28,2.28,.6],[2.7,.28,.18,2.14,.8]],SKIN,20,22)
			for g in [-1.,1.]:
				intake(g*.36,2.34,-1.30,.20,.18,1.3)
				stack(Vector3(g*.42,2.30,1.40),Vector3(g*.66,2.36,1.78),.15)
				loft([[-.1,.08,.08,.86,.8,g*1.02],[.55,.27,.30,.86,.7,g*1.12],[1.75,.27,.30,.86,.7,g*1.12],[2.4,.07,.08,.92,.8,g*.98]],SKIN,18,18)
			wing(Vector3(0,2.10,4.30),Vector3(0,3.35,5.20),1.10,.60,.12,Vector3.RIGHT,SKIN)
			wing(Vector3(0,2.05,4.25),Vector3(-1.35,2.10,4.45),.60,.42,.07,Vector3.UP,SKIN)
			wheels_at([[1.22,1.25,.28,.12,.52],[.13,-2.35,.22,.06,.62]])
			mast(Vector3(0,2.52,.02),.30)
			o.merge({"rotor":Vector3(0,2.92,.02),"count":4+v%2,"chord":.32,"r":5.3,"tail":Vector3(.14,3.10,5.18),"tr":.85,"eye":Vector3(-.42,1.84,-1.52),"belly":.56,"nose":-3.35,"roof":2.30,"side":1.02,"track":1.22,"chin":1.10},true)
		"heli skycrane":
			# Cab and spine only, on tall legs, with a winch in the middle
			var keys=[[-3.0,.06,.06,1.42,1.],[-2.80,.42,.36,1.44,.8],[-2.25,.74,.62,1.54,.62],[-1.55,.80,.72,1.62,.55],[-.95,.72,.66,1.68,.58],[-.72,.42,.40,1.86,.7]]
			var cols=skin(keys,[[-2.55,-1.78,1.6,62.],[-2.66,-2.10,100.,134.],[-1.68,-1.16,38.,92.]],SKIN,pale,118.)
			doorline(cols,-1.74,-1.08,28.,132.)
			seats_at(-1.72,1.24,.74,1)
			block(Vector3(0,1.42,-.90),Vector3(1.0,.62,.05),IRON,.2)
			loft([[-1.1,.36,.26,2.02,.6],[.2,.42,.30,2.04,.6],[1.6,.34,.27,2.02,.65],[4.9,.17,.18,2.12,.8]],SKIN,24,20)
			for g in [-1.,1.]:
				loft([[-.95,.20,.20,2.38,.9,g*.42],[-.70,.25,.25,2.38,.9,g*.42],[.75,.24,.24,2.38,.9,g*.42],[1.05,.17,.17,2.38,.95,g*.44]],SKIN,16,20)
				block(Vector3(g*.42,2.38,-.975),Vector3(.32,.32,.03),[Color(.030,.031,.034,0),.3,.45,12.],.5)
				stack(Vector3(g*.44,2.38,.95),Vector3(g*.64,2.42,1.30),.14)
				pipe([Vector3(g*.30,1.95,.70),Vector3(g*1.25,1.45,.95),Vector3(g*1.50,.42,1.0)],.085,SKIN,14)
				rod(Vector3(g*.30,1.90,1.50),Vector3(g*1.42,.90,1.02),.045,STEEL,10)
				loft([[-.55,.05,.05,1.55,.9,g*.62],[-.30,.20,.24,1.55,.9,g*.62],[.55,.20,.24,1.55,.9,g*.62],[.80,.05,.05,1.55,.9,g*.62]],pale,14,18)
			for j in 9: 
				var z=1.0+j*.42
				for g in [-1.,1.]: rod(Vector3(g*lerpf(.30,.15,j/8.),1.86,z),Vector3(-g*lerpf(.28,.13,j/8.),1.86,z+.40),.016,IRON,5)
			rod(Vector3(-.24,1.62,.35),Vector3(.24,1.62,.35),.17,STEEL,22)
			rod(Vector3(0,1.48,.35),Vector3(0,.78,.35),.014,IRON,6)
			ball(Vector3(0,.72,.35),Vector3(.15,.22,.13),[Color(.75,.45,.03,0),.2,.4],14,10)
			pipe([Vector3(0,.62,.35),Vector3(.09,.52,.35),Vector3(.0,.44,.35),Vector3(-.09,.51,.35)],.022,STEEL,8)
			wing(Vector3(0,2.20,4.40),Vector3(0,3.40,5.20),.95,.55,.10,Vector3.RIGHT,SKIN)
			wing(Vector3(0,3.25,4.98),Vector3(-1.25,3.28,5.12),.55,.38,.06,Vector3.UP,SKIN)
			wheels_at([[1.52,1.0,.34,.02,.10],[.13,-1.95,.24,.05,.85]])
			mast(Vector3(0,2.42,.02),.40)
			o.merge({"rotor":Vector3(0,2.92,.02),"count":5+v%2,"chord":.30,"r":5.3,"tail":Vector3(.14,3.12,5.20),"tr":.85,"eye":Vector3(-.34,2.10,-1.62),"belly":.96,"nose":-3.0,"roof":2.24,"side":.78,"track":1.5,"chin":1.42},true)
		"heli tandem":
			# Long hull, a rotor on a pylon at either end
			var keys=[[-3.55,.06,.06,1.08,1.],[-3.32,.46,.36,1.12,.8],[-2.70,.84,.68,1.24,.60],[-1.95,.96,.84,1.38,.48],[2.6,.98,.86,1.40,.46],[3.7,.90,.74,1.52,.50],[4.6,.56,.40,1.78,.65]]
			var win=[[-2.96,-2.18,1.6,60.],[-3.06,-2.48,104.,134.],[-2.06,-1.52,40.,84.]]
			for j in 6: win.append([-1.05+j*.68,-.73+j*.68,54.,76.,HAZE])
			var cols=skin(keys,win,SKIN,pale if v%2 else null,128.)
			doorline(cols,-1.40,-.62,36.,138.)
			seats_at(-1.88,.96,.88,1)
			for j in 6:
				for g in [-1.,1.]: chair(Vector3(g*.66,.90,-.35+j*.58),.42,.52)
			block(Vector3(0,.66,1.0),Vector3(1.7,.04,5.2),TRIM,.2)
			loft([[-3.0,.10,.05,1.98,.8],[-2.35,.42,.34,2.20,.65],[-1.55,.42,.36,2.22,.65],[-.6,.24,.14,2.16,.75],[1.6,.22,.12,2.20,.75]],SKIN,22,20)
			loft([[1.5,.10,.08,2.20,.8],[2.5,.34,.42,2.44,.7],[3.3,.40,.78,2.62,.7],[4.1,.36,.72,2.66,.75],[4.75,.10,.40,2.62,.9]],SKIN,24,20)
			for g in [-1.,1.]:
				loft([[2.45,.18,.18,2.50,.9,g*.62],[2.65,.24,.24,2.50,.9,g*.62],[3.75,.23,.23,2.50,.9,g*.62],[4.05,.17,.17,2.50,.95,g*.62]],SKIN,14,20)
				block(Vector3(g*.62,2.50,2.43),Vector3(.30,.30,.03),[Color(.030,.031,.034,0),.3,.45,12.],.5)
				stack(Vector3(g*.62,2.50,4.0),Vector3(g*.74,2.54,4.35),.15)
				loft([[-1.9,.05,.06,.82,.8,g*.98],[-1.4,.20,.24,.82,.6,g*1.06],[3.0,.20,.24,.82,.6,g*1.06],[3.5,.05,.06,.86,.8,g*.98]],SKIN,20,18)
			block(Vector3(0,1.02,4.18),Vector3(1.2,.07,1.05),IRON,.2,Basis(Vector3.RIGHT,-.62))
			wheels_at([[1.10,-1.55,.26,.06,.50],[1.10,2.85,.26,.06,.50]])
			mast(Vector3(0,2.52,-2.0),.30)
			mast(Vector3(0,3.38,3.75),.30)
			o.merge({"rotor":Vector3(0,2.92,-2.0),"second":Vector3(0,3.76,3.75),"count":3,"chord":.34,"r":4.1,"eye":Vector3(-.40,1.86,-1.80),"belly":.54,"nose":-3.55,"roof":2.24,"side":.98,"track":1.1,"chin":1.10},true)
		_:
			# Coaxial: two rotors on one mast, no tail rotor, a box tail
			var keys=[[-2.45,.06,.06,1.02,1.],[-2.28,.44,.38,1.06,.78],[-1.75,.80,.66,1.20,.60],[-1.05,.92,.80,1.34,.52],[.75,.92,.80,1.36,.52],[1.45,.74,.62,1.42,.60],[2.05,.44,.40,1.52,.75]]
			var cols=skin(keys,[[-2.02,-1.18,1.6,60.],[-2.14,-1.60,102.,136.],[-1.08,-.46,36.,88.],[-.22,.52,40.,84.,HAZE]],SKIN,pale,120.)
			doorline(cols,-1.14,-.40,28.,136.)
			doorline(cols,-.32,.66,30.,136.)
			seats_at(-.86,.92,.84,2,.92)
			loft([[-1.0,.22,.06,2.08,.7],[-.5,.50,.26,2.16,.6],[.9,.50,.27,2.16,.6],[1.9,.24,.18,1.96,.8]],SKIN,18,20)
			for g in [-1.,1.]:
				loft([[-.85,.17,.17,2.10,.9,g*.62],[-.62,.21,.21,2.10,.9,g*.64],[.55,.20,.20,2.10,.9,g*.64],[.85,.14,.14,2.08,.95,g*.66]],SKIN,14,18)
				block(Vector3(g*.62,2.10,-.875),Vector3(.26,.26,.03),[Color(.030,.031,.034,0),.3,.45,12.],.5)
				stack(Vector3(g*.66,2.08,.78),Vector3(g*.84,2.10,1.08),.115)
				loft([[1.6,.12,.15,1.52,.85,g*.52],[4.3,.08,.10,1.64,.95,g*.62]],SKIN,12,14)
				wing(Vector3(g*.95,1.10,3.95),Vector3(g*.95,2.55,4.35),.80,.58,.07,Vector3.RIGHT,SKIN)
				wing(Vector3(0,1.66,4.0),Vector3(g*.98,1.66,4.05),.62,.58,.06,Vector3.UP,SKIN)
			wheels_at([[1.05,.95,.27,.22,.55],[.70,-1.65,.20,.25,.62]])
			mast(Vector3(0,2.36,.02),1.05)
			o.merge({"rotor":Vector3(0,2.72,.02),"second":Vector3(0,3.36,.02),"count":3,"chord":.26,"r":4.8,"eye":Vector3(-.38,1.78,-.78),"belly":.56,"nose":-2.45,"roof":2.18,"side":.92,"track":1.05,"chin":1.02},true)
	extras_for(v,o)
	# Lamps every aircraft carries
	round_light(Vector3(0,o.belly+.02,o.nose+.95),.085,false,IRON)
	var bz=-1.35 if f=="heli skycrane" else .1
	beacon(Vector3(-o.side+.01,o.chin+.27,bz),RED_LAMP)
	beacon(Vector3(o.side-.01,o.chin+.27,bz),GREEN_LAMP)
	beacon(Vector3(0,o.belly-.01,.12),RED_LAMP)
	rod(Vector3(0,o.belly+.05,.30),Vector3(0,o.belly-.24,.42),.008,BLACK,5)
	o.mesh=finish(false)
	return o
static var frames={}
static func fit(town,n,rotor,c,name1):
	var i=0
	for k in town.fleet.size():
		if town.fleet[k][0]==name1: i=k
	var f=town.fleet[i][1] if town.fleet[i][1].begins_with("heli") else "heli utility"
	var v=maxi(0,name1.hash()%10)
	# The ten members of a family follow each other in the catalogue.
	var first=i
	while first>0 and town.fleet[first-1][1]==f: first-=1
	if town.fleet[i][1]==f: v=(i-first)%10
	var key=f+str(v)
	if not frames.has(key):
		var maker=new()
		maker.lower={"fine":true}
		var o=maker.airframe(f,v)
		o.far=null
		maker.lower={"fine":false}
		o.far=maker.airframe(f,v).mesh
		maker.lower={"fine":true}
		var rk="rotor%d_%.1f_%.2f"%[o.count,o.r,o.get("chord",.24)]
		if not frames.has(rk): frames[rk]=maker.blades(o.count,o.r,o.get("chord",.24))
		o.blades=frames[rk]
		if o.tail!=null: o.fan=maker.small_rotor(o.get("fan",2 if v%2 else 4),o.tr)
		frames[key]=o
	var o=frames[key]
	var put=func(parent,mesh,far=900.,near=0.):
		var m=town.dress(town.mount(parent,mesh),c)
		m.visibility_range_begin=near
		m.visibility_range_end=far
		return m
	put.call(n,o.mesh,120.)
	put.call(n,o.far,1200.,120.)
	rotor.position=o.rotor
	put.call(rotor,o.blades)
	var discs=[]
	var spin=func(hub,r,side):
		var blur=MeshInstance3D.new()
		hub.add_child(blur)
		blur.mesh=town.Planes.wash()
		blur.scale=Vector3(r,1,r)
		if side: blur.rotation.z=PI*.5
		blur.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blur.visible=false
		blur.visibility_range_end=700
		discs.append(blur)
	spin.call(rotor,o.r,false)
	if o.has("second"):
		var r2=town.node(o.second,n)
		put.call(r2,o.blades)
		spin.call(r2,o.r,false)
		r2.rotation.y=.9
		n.set_meta("rotor2",r2)
	if o.tail!=null:
		var t=town.node(o.tail,n)
		put.call(t,o.fan)
		spin.call(t,o.tr,true)
		n.set_meta("tail_rotor",t)
	town.gfx.ground(n,o.side*2.6,(5.2-o.nose)*.75)
	n.set_meta("discs",discs)
	n.set_meta("eye",o.eye)
	n.set_meta("shell",o.far)
