extends RefCounted
# Draws one hot air balloon: envelope, skirt, ropes, burner, basket and what hangs on it.
const GORES=24
const TONES=[["b81a12","e8b226","f2ead8"],["123f80","e6e4dc","d8482a"],["12694e","efc33a","f4efe2"],["6f2168","ee8130","f6d04a"],["e0590f","182a50","f3ede0"]]
static var mat
var st
var c
var k=0.
func v(p,n,uv=Vector2.ZERO):
	st.set_color(c)
	st.set_normal(n)
	st.set_uv(uv)
	st.set_uv2(Vector2(k,0))
	st.add_vertex(p)
func face(p,n,uv=null):
	# Four corners in order; which way round does not matter, both sides are drawn.
	var turn=[0,1,2,0,2,3] if (p[1]-p[0]).cross(p[2]-p[0]).dot(n[0])<0. else [0,2,1,0,3,2]
	for i in turn: v(p[i],n[i],uv[i] if uv!=null else Vector2.ZERO)
func tube(a,b,r,r1=-1.,m=8):
	if r1<0.: r1=r
	var up=(b-a).normalized()
	var x=up.cross(Vector3.RIGHT if absf(up.x)<.8 else Vector3.UP).normalized()
	var z=up.cross(x)
	for i in m:
		var u=x*cos(i*TAU/m)+z*sin(i*TAU/m)
		var w=x*cos((i+1)*TAU/m)+z*sin((i+1)*TAU/m)
		face([a+u*r,a+w*r,b+w*r1,b+u*r1],[u,w,w,u])
func box(p,s):
	var h=s*.5
	for ax in 3:
		for f in [-1.,1.]:
			var n=Vector3.ZERO
			n[ax]=f
			var q=[]
			for e in [[-1,-1],[1,-1],[1,1],[-1,1]]:
				var o=Vector3.ZERO
				o[ax]=h[ax]*f
				o[(ax+1)%3]=h[(ax+1)%3]*e[0]
				o[(ax+2)%3]=h[(ax+2)%3]*e[1]
				q.append(p+o)
			face(q,[n,n,n,n])
func ink(hex,kind): 
	c=Color(hex).srgb_to_linear()
	k=kind
func radius(u):
	# The natural shape: a round crown running down into a cone.
	if u>.42: return 7.7*sqrt(maxf(0.,1.-pow((u-.60)/.402,2))) if u>.60 else 7.7*(1.-.10*pow((.60-u)/.18,2))
	return lerpf(1.35,6.93,pow(u/.42,.86))
func skin(i,s,j,u):
	var t=TONES[i]
	match i:
		0: return t[s%2] if j<21 or j>24 else t[2]
		1: return t[2] if j in [14,15,24,25] else (t[0] if (int(s/2)+int(j/5))%2 else t[1])
		2:
			var z=j-absi(s%8-4)*1.6
			return t[int(posmod(z,12.)/4.)]
		3: return t[posmod(int((s+j*.55)/2.),3)]
		_:
			if j>=11 and j<=22: return t[2] if (s+int(j/2))%2==0 and j%12<8 else t[1]
			return t[0]
func make(i):
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	k=0.
	var rows=34
	var at=func(a,j,bulge):
		var u=j/float(rows)
		return Vector3(cos(a),0,sin(a))*(radius(u)*(1.+bulge*smoothstep(0.,.25,u)*smoothstep(1.,.86,u)))+Vector3(0,5.4+u*17.2,0)
	var cut=4
	for s in GORES:
		for j in rows:
			c=Color(skin(i,s,j,j/float(rows))).srgb_to_linear()
			for q in cut:
				var x0=(s+q/float(cut))*TAU/GORES
				var x1=(s+(q+1)/float(cut))*TAU/GORES
				# Each panel blows out between its two load tapes.
				var b0=sin(PI*q/float(cut))*.034
				var b1=sin(PI*(q+1)/float(cut))*.034
				var p=[at.call(x0,j,b0),at.call(x1,j,b1),at.call(x1,j+1,b1),at.call(x0,j+1,b0)]
				var n=[]
				for h in 4:
					var x=[x0,x1,x1,x0][h]
					var z=j+[0,0,1,1][h]
					var u=z/float(rows)
					var slope=(radius(minf(1.,u+.01))-radius(maxf(0.,u-.01)))/(.02*17.2) if u<.99 else -9.
					var lean=(.5-[q,q+1,q+1,q][h]/float(cut))*.42
					n.append((Vector3(cos(x),-slope,sin(x)).normalized()-Vector3(-sin(x),0,cos(x))*lean).normalized())
				face(p,n,[Vector2(s+q/float(cut),j/float(rows)),Vector2(s+(q+1)/float(cut)-.0001,j/float(rows)),Vector2(s+(q+1)/float(cut)-.0001,(j+1)/float(rows)),Vector2(s+q/float(cut),(j+1)/float(rows))])
	# The fireproof skirt under the mouth
	c=Color(TONES[i][1]).srgb_to_linear()*.8
	for s in 24:
		var a=s*TAU/24
		var b=(s+1)*TAU/24
		var A=Vector3(cos(a),0,sin(a))
		var B=Vector3(cos(b),0,sin(b))
		face([A*1.08+Vector3.UP*4.3,B*1.08+Vector3.UP*4.3,B*1.35+Vector3.UP*5.45,A*1.35+Vector3.UP*5.45],[A,B,B,A],[Vector2(s,.0),Vector2(s+.999,.0),Vector2(s+.999,.03),Vector2(s,.03)])
	# Ropes from the load tapes to the frame, and the crown ring
	ink("2a2622",2.)
	for s in 12:
		var a=(s*2)*TAU/GORES
		var corner=Vector3(.62*signf(cos(a)+.001),2.95,.62*signf(sin(a)+.001))
		tube(corner,at.call(a,1.4,0.),.011,.011,4)
	ink("b9bcbe",4.)
	tube(Vector3(0,22.55,0),Vector3(0,22.66,0),.42,.42,20)
	# Burner on its frame: uprights in padded covers, twin coils
	for x in [-.62,.62]:
		for z in [-.62,.62]:
			ink("7a1c14",2.)
			tube(Vector3(x*1.02,1.15,z*1.02),Vector3(x,2.85,z),.045,.045,10)
	ink("a9adb0",4.)
	for f in [-1.,1.]:
		tube(Vector3(f*.64,2.92,-.66),Vector3(f*.64,2.92,.66),.028)
		tube(Vector3(-.66,2.92,f*.64),Vector3(.66,2.92,f*.64),.028)
		tube(Vector3(-.62,2.92,f*.16),Vector3(.62,2.92,f*.16),.020)
	for f in [-.19,.19]:
		tube(Vector3(f,2.80,0),Vector3(f,3.02,0),.10,.13,16)
		for h in 5:
			for s in 16:
				var a=s*TAU/16
				var b=(s+1)*TAU/16
				tube(Vector3(f+cos(a)*.150,3.02+h*.055,sin(a)*.150),Vector3(f+cos(b)*.150,3.02+h*.055+.003,sin(b)*.150),.016,.016,5)
	ink("1a1a1b",2.)
	for f in [-.19,.19]: tube(Vector3(f,2.80,0),Vector3(f*2.6,1.25,f*2.6),.014,.014,5)
	# The basket: four woven walls, a leather roll round the top, runners below
	ink("a8703a",1.)
	for f in [-1.,1.]:
		box(Vector3(f*.80,.62,0),Vector3(.075,1.12,1.60))
		box(Vector3(0,.62,f*.80),Vector3(1.60,1.12,.075))
	ink("6a4a2a",2.)
	box(Vector3(0,.09,0),Vector3(1.6,.05,1.6))
	for x in [-.55,0.,.55]: box(Vector3(x,.03,0),Vector3(.09,.07,1.72))
	ink("4a2415",2.)
	for f in [-1.,1.]:
		tube(Vector3(f*.80,1.19,-.80),Vector3(f*.80,1.19,.80),.066,.066,12)
		tube(Vector3(-.80,1.19,f*.80),Vector3(.80,1.19,f*.80),.066,.066,12)
		box(Vector3(0,.13,f*.845),Vector3(1.68,.16,.03))
		box(Vector3(f*.845,.13,0),Vector3(.03,.16,1.68))
		for g in [-1.,1.]: box(Vector3(f*.80,.64,g*.80),Vector3(.12,1.14,.12))
	# Gas bottles, a coiled rope and sandbags
	for q in [Vector3(-.60,0,-.60),Vector3(.60,0,.60)]:
		ink("c9ccce",4.)
		tube(q+Vector3(0,.12,0),q+Vector3(0,.82,0),.15,.15,18)
		tube(q+Vector3(0,.82,0),q+Vector3(0,.92,0),.15,.05,18)
		ink("b0241a",2.)
		tube(q+Vector3(0,.92,0),q+Vector3(0,1.0,0),.05,.05,10)
	ink("c8a468",2.)
	for h in 4: for s in 12:
		var a=s*TAU/12
		var b=(s+1)*TAU/12
		tube(Vector3(.92,.62+h*.035+cos(a)*.17,sin(a)*.17),Vector3(.92,.62+h*.035+cos(b)*.17,sin(b)*.17),.017,.017,5)
	ink("8a7a58",2.)
	for q in [Vector3(-.93,.72,.35),Vector3(-.93,.72,-.35),Vector3(.3,.72,-.93)]: tube(q,q+Vector3(0,.32,0),.10,.055,10)
	if mat==null:
		mat=ShaderMaterial.new()
		mat.shader=preload("res://balloon.gdshader")
	st.set_material(mat)
	return st.commit()
func fire():
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	ink("ffffff",3.)
	for f in [-.19,.19]:
		var last=.05
		for j in 7:
			var r=[.10,.17,.20,.17,.11,.05,.0][j]
			tube(Vector3(f,3.25+j*.32,0),Vector3(f,3.25+(j+1)*.32,0),last,r,10)
			last=r
	st.set_material(mat)
	return st.commit()
