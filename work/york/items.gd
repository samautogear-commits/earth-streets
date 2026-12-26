extends RefCounted
# Models for everything in the inventory. Each is one mesh, made the first time it is needed.
const WOOD=[["dark oak","4a3018","3a2a1c"],["ashen oak","ddd2cc","6d6560"],["oak","b08a52","5c4a30"],["spruce","74532f","3b2718"],["birch","d3c08a","d8d6cd"],["jungle","a87a55","5a4a22"],["acacia","b0623a","67605a"],["mangrove","7a3432","54442c"],["cherry","e0a8a2","3b2430"],["bamboo","d0b650","8a9a3c"],["scarlet","78354c","5c2030"],["teal","2f7a78","1d5a5c"],["poplar","c9ba8c","8f8a74"]]
const DYES=[["light blue","5aa9d6"],["light gray","a3a39c"],["white","e9ecec"],["orange","e2701c"],["magenta","b845ae"],["yellow","efbf2c"],["lime","76b722"],["pink","e58aa8"],["gray","4a5054"],["cyan","168a94"],["purple","7631a4"],["blue","323a9c"],["brown","6e4526"],["green","51691c"],["red","9e2822"],["black","1b1b20"]]
# name, colour, second colour, surface, roughness, light (-1 metal)
const STUFF=[
	["darksteel","45403f","2c2829",12,.42,-1],["chainmail","8b9096","4a4d52",12,.5,-1],["diamond","4fd8d0","a8fff4",16,.12,0],["emerald","1fbf58","8cf7a8",16,.12,0],["lapis","2549a8","5a7fe0",16,.4,0],["amethyst","8d62c9","cfa8f2",16,.15,0],["sparkstone","b01508","5e0b05",10,.8,.25],["golden","f0b93a","b47a18",12,.25,-1],["gold","f0b93a","b47a18",12,.25,-1],["iron","cfd0ce","8a8c8e",12,.35,-1],
	["oxidized","4f9a82","63b79a",24,.8,0],["weathered","6c9a72","4f9a82",24,.75,0],["exposed","a87a5c","6f9a7c",24,.6,0],["copper","c56c49","8f4a30",12,.38,-1],["coal","1f2022","3a3b3e",16,.55,0],["quartz","ebe4da","cfc3b6",17,.4,0],
	["murk","0a2830","1a8f98",19,.7,.15],["obsidian","150f22","3d2b63",16,.12,0],["tidemarble","5fa394","3c7d78",5,.5,0],["violet tile","a97ba9","7c567d",17,.6,0],["far stone","dbdd9f","b0b276",5,.85,0],["cinder brick","34181d","180a0d",6,.8,0],["cinderrock","7a2f2f","4c1b1c",5,.95,0],["blackstone","2c2730","15131a",4,.8,0],["basalt","4e4e52","2f2f34",2,.85,0],["underslate","4c4c52","2f2f35",4,.8,0],["tuff","6b6d65","4b4e47",4,.9,0],["calcite","e0e1db","c0c2bb",4,.8,0],["dripstone","86695a","5f483d",2,.9,0],
	["cinnabar","a5352b","6c1f1b",4,.7,0],["sulfur","d3c93d","96902a",4,.85,0],["ghostshale","4a5a60","2c373c",4,.85,0],["resin","e8741c","a4460c",17,.3,0],["andesite","8a8d8b","6b6e6d",21,.7,0],["diorite","cfcfd0","8d8d90",21,.6,0],["granite","9c6a56","c49a86",21,.65,0],["red sandstone","b9622a","8f4718",17,.9,0],["sandstone","dccf9f","b4a472",17,.9,0],
	["mossy","7f8a68","4f6a33",5,.95,0],["cobble","8b8a88","55534f",5,.9,0],["bedrock","4b4b4b","1f1f1f",5,.9,0],["packed mud","8e6b4f","6b4d38",10,.95,0],["mud","3c3a3f","2a2629",10,.6,0],["ghost s","503d32","2e211b",10,.95,0],["red sand","bf6a24","9a4f16",10,.95,0],["sand","dccfa0","b9a878",10,.95,0],["gravel","85807d","5a5552",10,.95,0],["clay","a0a6b2","878d99",0,.7,0],["snow","f3f8fa","dfe9ef",0,.8,0],
	["blue ice","6ea4f2","a8caff",13,.08,0],["ice","93b8f2","d0e2ff",13,.08,0],["terracotta","985e43","7b4833",0,.85,0],["brick","9b5341","b8aea2",6,.85,0],["stone","868686","5e5e5e",4,.85,0],["dirt","7d573a","593c27",10,.95,0],["farmland","5a3a22","3c2516",10,.95,0],["podzol","6b4a22","6b4a2e",18,.95,0],["mycelium","75666c","6b4a2e",18,.95,0],["grass","5c8f36","74502f",18,.95,0],["path","96804a","74502f",18,.95,0],
	["moss","5a7030","3f5220",7,.95,0],["honey","eda11f","c06a0c",0,.15,0],["slime","72c05c","4a9a3a",0,.15,0],["hay","c8a01e","8e2d1a",15,.95,0],["kelp","34421e","22301a",15,.9,0],["sponge","c6bd46","8d8a2a",5,.95,0],["bone","e3dfc8","bdb696",2,.8,0],["wart","7a0e10","4a0709",22,.9,0],["glimmerstone","f2c069","7a4d22",19,.6,1.],["gladelight","f3964a","c25a1c",19,.7,1.],["toadlight","f6ebc2","d8c58a",19,.5,1.],["lantern","dbe9e0","8fb8b4",19,.4,1.],["magma","c4511a","2a1410",19,.8,.7],["tearful","1c0f35","8a2be6",19,.2,.5],["leather","9a5c36","6a3c20",20,.7,0],["wooden","a17a48","5c4a30",1,.8,0],["flint","3b3b3d","1f1f21",16,.4,0],["turtle","4fae4a","2f7a33",17,.6,0]]
static var cache={}
static var solid
static var clear
var st
var gl
var c=Color.WHITE
var d=Color.GRAY
var k=0
var rough=.7
var light=0.
var glass=false
var at=Transform3D.IDENTITY
static func put(n,entry,i):
	if not cache.has(i): cache[i]=new().make(entry[0].to_lower(),entry[1],i)
	var m=MeshInstance3D.new()
	m.mesh=cache[i]
	n.add_child(m)
	return m
static func has_word(name1,list):
	for w in list: if w in name1: return true
	return false
static func hue(name1)->Variant:
	for r in DYES: if r[0] in name1: return Color(r[1])
	return null
static func timber(name1)->Variant:
	for r in WOOD: if r[0] in name1: return r
	return null
# --- drawing
func pen(col,kind1=0,second=null,r=.7,l=0.):
	c=Color(col).srgb_to_linear() if col is String else col.srgb_to_linear()
	d=(Color(second) if second is String else second).srgb_to_linear() if second!=null else c.darkened(.4)
	k=kind1
	rough=r
	light=l
	glass=false
func tint(f):
	c=Color(c.r*f,c.g*f,c.b*f)
func use(name1):
	# Picks the material a thing is called after.
	for r in STUFF:
		if r[0] in name1:
			pen(r[1],r[3],r[2],r[4],r[5])
			return true
	return false
func v(p,n):
	var s=gl if glass else st
	s.set_color(c)
	s.set_normal((at.basis*n).normalized())
	s.set_uv(Vector2(floor(clampf(d.r,0,1)*63.+.5)+64.*floor(clampf(d.g,0,1)*63.+.5)+4096.*floor(clampf(d.b,0,1)*63.+.5),light))
	s.set_uv2(Vector2(k,rough))
	s.add_vertex(at*p)
func tri(a,b,e,na,nb,ne):
	if (b-a).cross(e-a).dot(na+nb+ne)>0.:
		v(a,na);v(e,ne);v(b,nb)
	else:
		v(a,na);v(b,nb);v(e,ne)
func quad(a,b,e,f,n):
	tri(a,b,e,n,n,n)
	tri(a,e,f,n,n,n)
func box(p,s,r=Vector3.ZERO,bevel=.02):
	# A box with its edges taken off, so that they catch the light.
	var keep=at
	at=at*Transform3D(Basis.from_euler(r),p)
	var h=s*.5
	var b=minf(bevel,minf(h.x,minf(h.y,h.z))*.45)
	var q=h-Vector3.ONE*b
	for ax in 3:
		var u=(ax+1)%3
		var w=(ax+2)%3
		for f in [-1.,1.]:
			var n=Vector3.ZERO
			n[ax]=f
			var y=[]
			for e in [[-1,-1],[1,-1],[1,1],[-1,1]]:
				var o=Vector3.ZERO
				o[ax]=h[ax]*f
				o[u]=q[u]*e[0]
				o[w]=q[w]*e[1]
				y.append(o)
			quad(y[0],y[1],y[2],y[3],n)
			# the edge between this axis and the next
			for g in [-1.,1.]:
				var m=Vector3.ZERO
				m[ax]=f
				m[u]=g
				var z=[]
				for e in [-1.,1.]:
					var o=Vector3.ZERO
					o[ax]=h[ax]*f
					o[u]=q[u]*g
					o[w]=q[w]*e
					z.append(o)
					o[ax]=q[ax]*f
					o[u]=h[u]*g
					z.append(o)
				quad(z[0],z[1],z[3],z[2],m.normalized())
	for x in [-1.,1.]: for y in [-1.,1.]: for z in [-1.,1.]:
		var n=Vector3(x,y,z)/sqrt(3.)
		tri(Vector3(h.x*x,q.y*y,q.z*z),Vector3(q.x*x,h.y*y,q.z*z),Vector3(q.x*x,q.y*y,h.z*z),n,n,n)
	at=keep
func lathe(p,rows,r=Vector3.ZERO,sides=20,squash=Vector3.ONE):
	# Turned shapes: rows of [radius, height].
	var keep=at
	at=at*Transform3D(Basis.from_euler(r)*Basis.from_scale(squash),p)
	for j in rows.size()-1:
		var a=rows[j]
		var b=rows[j+1]
		var dn=Vector2(b[1]-a[1],a[0]-b[0]).normalized()
		var na=dn
		var nb=dn
		if j>0:
			var e=Vector2(a[1]-rows[j-1][1],rows[j-1][0]-a[0]).normalized()
			if e.dot(dn)>.72: na=(e+dn).normalized()
		if j<rows.size()-2:
			var e=Vector2(rows[j+2][1]-b[1],b[0]-rows[j+2][0]).normalized()
			if e.dot(dn)>.72: nb=(e+dn).normalized()
		for i in sides:
			var u=Vector2.from_angle(i*TAU/sides)
			var w=Vector2.from_angle((i+1)*TAU/sides)
			var f=func(o,m,x): return [Vector3(o.x*x[0],x[1],o.y*x[0]),Vector3(o.x*m.x,m.y,o.y*m.x)/squash]
			var A=f.call(u,na,a)
			var B=f.call(w,na,a)
			var C=f.call(w,nb,b)
			var D=f.call(u,nb,b)
			if a[0]>.0001: tri(A[0],B[0],C[0],A[1],B[1],C[1])
			if b[0]>.0001: tri(A[0],C[0],D[0],A[1],C[1],D[1])
	at=keep
func ball(p,s,r=Vector3.ZERO,sides=18):
	var rows=[]
	for j in 11: rows.append([maxf(0.,sin(j*PI/10.))*.5,-cos(j*PI/10.)*.5])
	lathe(p,rows,r,sides,s)
func rod(a,b,ra,rb=-1.,sides=10):
	if rb<0.: rb=ra
	var y=(b-a)
	var up=y.normalized()
	var x=up.cross(Vector3.RIGHT if absf(up.x)<.8 else Vector3.UP).normalized()
	var keep=at
	at=at*Transform3D(Basis(x,up,x.cross(up)*-1.),a)
	if at.basis.determinant()<0.: at.basis.z*=-1.
	var l=y.length()
	lathe(Vector3.ZERO,[[0.,0.],[ra,0.],[rb,l],[0.,l]],Vector3.ZERO,sides)
	at=keep
func plate(points,z,thick):
	# A flat outline with a thickness, bevelled towards its edges like a blade.
	var poly=PackedVector2Array(points)
	var ids=Geometry2D.triangulate_polygon(poly)
	for f in [-1.,1.]:
		for j in range(0,ids.size(),3):
			var o=[]
			for h in 3: o.append(Vector3(poly[ids[j+h]].x,poly[ids[j+h]].y,z+f*thick*.5))
			tri(o[0],o[1],o[2],Vector3(0,0,f),Vector3(0,0,f),Vector3(0,0,f))
	for j in poly.size():
		var a=poly[j]
		var b=poly[(j+1)%poly.size()]
		var n=Vector3(b.y-a.y,a.x-b.x,0).normalized()
		if Geometry2D.is_point_in_polygon((a+b)*.5+Vector2(n.x,n.y)*.002,poly): n=-n
		quad(Vector3(a.x,a.y,z-thick*.5),Vector3(b.x,b.y,z-thick*.5),Vector3(b.x,b.y,z+thick*.5),Vector3(a.x,a.y,z+thick*.5),n)
func leaf(p,dir,size,wide=.4,bend=.3):
	# A curved leaf or petal, thick enough to be seen from both sides.
	var side=dir.cross(Vector3.UP if absf(dir.y)<.9 else Vector3.RIGHT).normalized()
	var up=side.cross(dir).normalized()
	var last:Variant=null
	for j in 6:
		var t=j/5.
		var w=sin(PI*pow(t,.75))*size*wide*.5
		var m=p+dir*size*t+up*(-bend*t*t*size)
		var row=[m-side*w,m+up*-w*.35,m+side*w]
		if last!=null:
			for h in 2:
				for f in [1.,-1.]:
					var n=up*f
					tri(last[h],last[h+1],row[h+1],n,n,n)
					tri(last[h],row[h+1],row[h],n,n,n)
		last=row
# --- what each thing is
func make(q,group,i):
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	gl=SurfaceTool.new()
	gl.begin(Mesh.PRIMITIVE_TRIANGLES)
	if group=="Creatures": creature(q,i)
	else: thing(q,i)
	if solid==null:
		solid=ShaderMaterial.new()
		solid.shader=preload("res://items.gdshader")
		clear=StandardMaterial3D.new()
		clear.vertex_color_use_as_albedo=true
		clear.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		clear.albedo_color=Color(1,1,1,.42)
		clear.roughness=.06
		clear.metallic_specular=.8
	st.set_material(solid)
	var m=st.commit()
	gl.set_material(clear)
	return gl.commit(m)
func paint(q,i):
	# Colour and surface for anything not made of something better known.
	var dye=hue(q)
	if "glazed" in q:
		var e=[["f2f2ec","2c7fb0"],["e2701c","1f8a94"],["b845ae","e9c8e4"],["5aa9d6","f0f0ea"],["efbf2c","9a5a1c"],["76b722","e6d23c"],["e58aa8","fff0f2"],["4a5054","a9b2b4"],["a3a39c","2f8a92"],["168a94","3a3f42"],["7631a4","2a1140"],["323a9c","7fb4e8"],["6e4526","3a9a9c"],["51691c","d9d4a8"],["9e2822","e86a5a"],["1b1b20","a02a22"]]
		pen(dye if dye!=null else Color("aa8866"),11,e[absi(q.hash())%16][1],.12)
	elif "wool" in q or "carpet" in q or "cushion" in q or "bed" in q.split(" ") or "banner" in q or "harness" in q or "bundle" in q: pen(dye if dye!=null else Color("9a6238"),8,null,.96)
	elif "powder" in q and "concrete" in q: pen(dye,10,dye.darkened(.25),.97)
	elif "concrete" in q: pen(dye,0,null,.6)
	elif "terracotta" in q and dye!=null: pen(dye.lerp(Color("985e43"),.42),0,null,.85)
	elif "huddler" in q: pen(dye if dye!=null else Color("8f6690"),17,null,.6)
	elif "candle" in q: pen(dye if dye!=null else Color("e6cfa0"),0,null,.45)
	elif dye!=null and not has_word(q,["ice","sandstone","sand","stone","orchid","mushroom","tulip","brick"]): pen(dye,0,null,.55)
	elif timber(q)!=null and not use_first(q):
		var t=timber(q)
		pen(t[1],1,t[2],.72)
	elif not use(q):
		var h=absi(q.hash())
		pen(Color.from_hsv((h%97)/97.,.30+(h%7)*.05,.50+(h%5)*.07),[0,4,17,20,21][h%5],null,.65)
	if "brick" in q and k in [4,17,5,0]: k=6
	elif "tile" in q and k==4: k=17
	elif has_word(q,["polished","smooth","cut ","chiseled","pillar"]) and k in [4,5,10,21,2]: 
		if k!=21: k=17
		rough=.42
	elif "cracked" in q: k=6
func use_first(q): return "brick" in q
func thing(q,i):
	var w=q.split(" ")[-1]
	var has=func(list): return has_word(q,list)
	var t=timber(q)
	if t==null: t=WOOD[2]
	var hard=func(): pen("6b4a2a",1,"4a3018",.75)
	if w in ["egg"] and "dragon" not in q:
		var h=absi(q.hash())
		pen(Color.from_hsv((h%89)/89.,.45,.72) if "hatching" in q else Color("e6d9bd"),0,null,.4)
		lathe(Vector3.ZERO,[[0,0],[.17,.02],[.30,.14],[.37,.36],[.34,.58],[.25,.80],[.13,.95],[0,1.]])
		if "hatching" in q:
			pen(Color.from_hsv(fmod((h%89)/89.+.42,1.),.6,.42),0,null,.4)
			for j in 13:
				var a=j*2.4
				var y=.12+j*.062
				var r=.375*sqrt(maxf(0.,1.-pow((y-.38)/(.40 if y<.38 else .64),2)))
				ball(Vector3(cos(a)*r,y,sin(a)*r),Vector3(.13,.13,.13)*(.6+.5*fmod(j*.37,1.)),Vector3.ZERO,10)
	elif has.call(["pickaxe","sword","shovel","spear","mace","trident"]) or w in ["axe","hoe","stick","rod"] and "lightning" not in q and "far" not in q: tool(q,w)
	elif w in ["log","wood","stem","bark"] and not has.call(["dripleaf","melon","pumpkin","mushroom"]) or "block of bamboo" in q:
		var strip="stripped" in q
		var wide=.98
		if strip: pen(t[1],15,t[1],.8)
		else: pen(t[2],2,Color(t[2]).darkened(.5),.95)
		lathe_square(wide)
		pen(t[1],3,t[2],.85)
		for y in [.0,1.]: box(Vector3(0,.5+(y-.5)*.985,0),Vector3(.965,.02,.965),Vector3.ZERO,.004)
	elif "leaves" in q or w=="azalea":
		var g="4f7d2c"
		for e in [["cherry","efb3cf"],["spruce","3c5e3a"],["birch","74904a"],["dark oak","3f6a22"],["jungle","3f8a22"],["acacia","6d8f2c"],["mangrove","5a8a30"],["azalea","5f7f34"],["ashen","8a948a"],["poplar","a4a83a"]]: if e[0] in q: g=e[1]
		foliage(Vector3(0,.5,0),Vector3(.98,.98,.98),g,"flowering" in q or "cherry" in q)
	elif "slab" in q:
		paint(q,i)
		box(Vector3(0,.25,0),Vector3(.995,.5,.995))
	elif "stairs" in q:
		paint(q,i)
		box(Vector3(0,.25,0),Vector3(.995,.5,.995))
		box(Vector3(0,.75,.25),Vector3(.995,.5,.495))
	elif w=="wall":
		paint(q,i)
		box(Vector3(0,.5,0),Vector3(.5,1,.5))
		box(Vector3(0,.40,0),Vector3(.995,.8,.34))
	elif w=="fence" or "fence gate" in q:
		paint(q,i)
		for x in [-.375,.375]:
			box(Vector3(x,.5,0),Vector3(.2,1,.2))
			ball(Vector3(x,1.02,0),Vector3(.2,.16,.2))
		for y in [.4,.76]: box(Vector3(0,y,0),Vector3(.6,.14,.09))
		if "gate" in q:
			for x in [-.17,.17]: box(Vector3(x,.58,-.01),Vector3(.09,.44,.1))
			pen("55575a",12,null,.45,-1)
			box(Vector3(0,.60,-.07),Vector3(.12,.07,.05))
	elif "trapdoor" in q:
		paint(q,i)
		for x in [-.41,.41]: box(Vector3(x,.09,0),Vector3(.17,.18,.99))
		for z in [-.41,0,.41]: box(Vector3(0,.09,z),Vector3(.66,.17,.15))
		tint(.8)
		box(Vector3(0,.09,0),Vector3(.7,.08,.8))
		pen("4c4e52",12,null,.45,-1)
		for x in [-.3,.3]: box(Vector3(x,.19,.44),Vector3(.13,.03,.12))
		rod(Vector3(-.09,.21,-.41),Vector3(.09,.21,-.41),.018)
	elif w=="door":
		paint(q,i)
		for x in [-.40,.40]: box(Vector3(x,1,0),Vector3(.18,2,.16))
		for y in [.10,1.02,1.9]: box(Vector3(0,y,0),Vector3(.64,.2,.155))
		box(Vector3(0,.55,0),Vector3(.12,.75,.14))
		tint(.86)
		for x in [-.19,.19]: box(Vector3(x,.56,0),Vector3(.28,.74,.08),Vector3.ZERO,.03)
		for x in [0.]: box(Vector3(x,1.46,0),Vector3(.05,.7,.10))
		box(Vector3(0,1.46,0),Vector3(.62,.05,.10))
		pen("bcd9e6",0,null,.1)
		glass=true
		box(Vector3(0,1.46,0),Vector3(.62,.70,.03),Vector3.ZERO,.004)
		pen("c79a3e",12,null,.25,-1)
		for z in [-1.,1.]:
			box(Vector3(.40,1.0,z*.085),Vector3(.07,.22,.02))
			rod(Vector3(.40,1.02,z*.09),Vector3(.40,1.02,z*.15),.016)
			ball(Vector3(.40,1.02,z*.17),Vector3(.075,.075,.06))
	elif w=="sign":
		paint(q,i)
		var up=.95 if "hanging" not in q else .45
		box(Vector3(0,up,0),Vector3(1.,.55,.08))
		for y in [-.29,.29]: box(Vector3(0,up+y,0),Vector3(1.06,.06,.12))
		for x in [-.51,.51]: box(Vector3(x,up,0),Vector3(.06,.6,.12))
		if "hanging" in q:
			box(Vector3(0,1.12,0),Vector3(1.1,.1,.14))
			pen("55575a",12,null,.4,-1)
			for x in [-.38,.38]: for j in 4: box(Vector3(x,.82+j*.07,0),Vector3(.045,.07,.02) if j%2 else Vector3(.02,.07,.045),Vector3.ZERO,.006)
		else: box(Vector3(0,.32,.0),Vector3(.12,.7,.12))
		pen("2a2018",0,null,.9)
		for j in 3: box(Vector3([-.06,.02,-.12][j],up+.14-j*.13,-.045),Vector3([.66,.5,.4][j],.035,.006),Vector3.ZERO,.002)
	elif w=="banner":
		hard.call()
		box(Vector3(0,.03,0),Vector3(.4,.06,.4))
		rod(Vector3(0,0,.05),Vector3(0,1.95,.05),.035)
		rod(Vector3(-.45,1.86,0),Vector3(.45,1.86,0),.03)
		paint(q,i)
		box(Vector3(0,1.12,-.03),Vector3(.8,1.42,.035),Vector3(.03,0,0))
		pen(c.lightened(.55).linear_to_srgb(),8,null,.95)
		box(Vector3(0,1.12,-.05),Vector3(.12,1.4,.035),Vector3(.03,0,0))
	elif w=="bed":
		hard.call()
		for x in [-.44,.44]: for z in [-.93,.93]: box(Vector3(x,.14,z),Vector3(.11,.28,.11))
		box(Vector3(0,.27,0),Vector3(.98,.16,1.96))
		box(Vector3(0,.55,.95),Vector3(.98,.6,.07))
		pen("ece8de",8,null,.95)
		box(Vector3(0,.42,0),Vector3(.93,.2,1.86),Vector3.ZERO,.07)
		box(Vector3(0,.56,.66),Vector3(.66,.14,.36),Vector3.ZERO,.06)
		paint(q,i)
		box(Vector3(0,.46,-.26),Vector3(.99,.2,1.36),Vector3.ZERO,.07)
	elif has.call(["plate"]) and "chest" not in q:
		paint(q,i)
		box(Vector3(0,.035,0),Vector3(.88,.07,.88),Vector3.ZERO,.02)
	elif w=="button":
		paint(q,i)
		box(Vector3(0,.5,0),Vector3(.42,.3,.2),Vector3.ZERO,.04)
	elif w in ["carpet"]:
		paint(q,i)
		box(Vector3(0,.035,0),Vector3(.995,.07,.995),Vector3.ZERO,.02)
	elif "cushion" in q:
		paint(q,i)
		ball(Vector3(0,.2,0),Vector3(1.05,.42,1.05))
		box(Vector3(0,.2,0),Vector3(.78,.24,.78),Vector3.ZERO,.10)
	elif w in ["pane","bars"] or "ladder" in q:
		paint(q,i)
		if w=="pane":
			var col=hue(q)
			pen(col if col!=null else Color("cfe6ee"),0,null,.1)
			glass=true
			box(Vector3(0,.5,0),Vector3(.96,.96,.05),Vector3.ZERO,.01)
			pen("dfe6e8",0,null,.3)
			for x in [-.485,.485]: box(Vector3(x,.5,0),Vector3(.03,1,.07),Vector3.ZERO,.008)
			for y in [.015,.985]: box(Vector3(0,y,0),Vector3(.95,.03,.07),Vector3.ZERO,.008)
		elif w=="bars":
			for j in 5: rod(Vector3(-.4+j*.2,0,0),Vector3(-.4+j*.2,1,0),.028)
			for y in [.12,.88]: box(Vector3(0,y,0),Vector3(.98,.07,.07))
		else:
			hard.call()
			for x in [-.36,.36]: box(Vector3(x,.5,0),Vector3(.1,1,.1))
			for j in 4: rod(Vector3(-.36,.14+j*.24,-.02),Vector3(.36,.14+j*.24,-.02),.035)
	elif "glass" in q and "spy" not in q:
		var col=hue(q)
		pen(col if col!=null else Color("d6edf4"),0,null,.1)
		glass=true
		box(Vector3(0,.5,0),Vector3(.97,.97,.97),Vector3.ZERO,.02)
		pen(col.lightened(.2) if col!=null else Color("dfe9ec"),0,null,.25)
		for a in [-1,1]: for b in [-1,1]:
			box(Vector3(a*.48,.5,b*.48),Vector3(.04,1,.04),Vector3.ZERO,.01)
			box(Vector3(0,.5+a*.48,b*.48),Vector3(.93,.04,.04),Vector3.ZERO,.01)
			box(Vector3(a*.48,.5+b*.48,0),Vector3(.04,.04,.93),Vector3.ZERO,.01)
	elif "candle" in q:
		if "cake" in q: cake()
		var y=.5 if "cake" in q else 0.
		paint(q,i)
		lathe(Vector3(0,y,0),[[0,0],[.12,0],[.115,.42],[.09,.45],[0,.43]])
		pen("20201f",0,null,.9)
		rod(Vector3(0,y+.43,0),Vector3(.01,y+.51,0),.012)
		flame(Vector3(.01,y+.50,0),.16)
	elif w=="cake": cake()
	elif "chest" in q.split(" ") and "boat" not in q and "raft" not in q and "rail cart" not in q:
		if "gloam" in q: pen("1a2b2e",17,"0b1214",.4)
		elif "copper" in q: use(q)
		else: pen("9a6a30",1,"5c3c18",.7)
		box(Vector3(0,.32,0),Vector3(.88,.62,.88))
		box(Vector3(0,.77,0),Vector3(.90,.27,.90),Vector3.ZERO,.06)
		pen("3a3b3d",12,null,.4,-1)
		for x in [-.41,.41]: box(Vector3(x,.46,0),Vector3(.07,.90,.92),Vector3.ZERO,.01)
		box(Vector3(0,.64,0),Vector3(.90,.035,.92))
		pen("d8b04a",12,null,.25,-1)
		box(Vector3(0,.62,-.47),Vector3(.13,.2,.05))
	elif has.call(["boat","raft"]): boat(q,t)
	elif "rail cart" in q:
		pen("6d7176",12,null,.45,-1)
		box(Vector3(0,.26,0),Vector3(.86,.1,1.16))
		for x in [-.42,.42]: box(Vector3(x,.52,0),Vector3(.07,.5,1.2))
		for z in [-.57,.57]: box(Vector3(0,.52,z),Vector3(.86,.5,.07))
		pen("33363a",12,null,.4,-1)
		for x in [-.36,.36]: for z in [-.36,.36]: rod(Vector3(x-.04,.13,z),Vector3(x+.04,.13,z),.13,.13,16)
		if "tnt" in q or "chest" in q or "furnace" in q or "hopper" in q or "nest cage" in q or "order" in q:
			pen("b3301f" if "tnt" in q else ("9a6a30" if "chest" in q else "5d5f62"),1 if "chest" in q else 0,null,.7)
			box(Vector3(0,.72,0),Vector3(.68,.68,.68))
	elif has.call(["bucket"]):
		pen("c3c6c8",12,null,.3,-1)
		lathe(Vector3.ZERO,[[0,.0],[.25,0],[.37,.66],[.40,.67],[.40,.71],[.36,.71],[.25,.06],[0,.05]],Vector3.ZERO,24)
		for j in 10:
			var a=j*PI/10
			var b=(j+1)*PI/10
			rod(Vector3(cos(a)*.39,.68+sin(a)*.34,0),Vector3(cos(b)*.39,.68+sin(b)*.34,0),.014,-1,6)
		if q!="bucket":
			pen("ff7a18" if "lava" in q else ("f4f4ee" if has.call(["milk","snow"]) else "3a78c8"),19 if "lava" in q else 0,"c03208",.1,1. if "lava" in q else 0.)
			lathe(Vector3.ZERO,[[.35,.60],[0,.61]],Vector3.ZERO,24)
			if has.call(["cod","salmon","fish","axolotl","tadpole"]): fish(Vector3(0,.70,0),.55,q)
	elif has.call(["bottle","potion","breath"]):
		var h=absi(q.hash())
		pen(Color("9a2fd0") if "breath" in q else (Color("e69a1c") if "honey" in q else Color.from_hsv((h%61)/61.,.75,.85)),0,null,.1,.12)
		if q!="glass bottle": lathe(Vector3.ZERO,[[0,.03],[.20,.04],[.29,.16],[.30,.30],[.25,.42],[0,.42]],Vector3.ZERO,22)
		pen("dcebf0",0,null,.05)
		glass=true
		lathe(Vector3.ZERO,[[0,0],[.22,.0],[.32,.14],[.33,.32],[.25,.50],[.11,.60],[.10,.80],[.14,.82],[.14,.87],[.09,.87]],Vector3.ZERO,24)
		pen("a5784a",22,"7c5530",.9)
		lathe(Vector3.ZERO,[[.085,.76],[.09,.94],[0,.95]])
	elif has.call(["chestplate","tunic","leggings","pants","helmet","boots","cap","glider wings","horse armor","nautilus armor"]): armour(q)
	elif has.call(["torch"]) and "flower" not in q:
		pen("8a6238",15,"6b4a2a",.85)
		box(Vector3(0,.32,0),Vector3(.12,.64,.12))
		pen("2a2320",22,"120d0b",.95)
		box(Vector3(0,.66,0),Vector3(.15,.14,.15),Vector3.ZERO,.04)
		flame(Vector3(0,.68,0),.40,"5ad8ff" if "ghost" in q else ("7dff6a" if "copper" in q else ("ff3a1a" if "sparkstone" in q else "ffc65a")))
	elif w=="lantern" and "sea" not in q:
		pen("3d4348",12,null,.4,-1)
		if "copper" in q: use(q)
		box(Vector3(0,.04,0),Vector3(.44,.08,.44))
		box(Vector3(0,.58,0),Vector3(.44,.07,.44))
		box(Vector3(0,.66,0),Vector3(.28,.1,.28))
		for x in [-.19,.19]: for z in [-.19,.19]: box(Vector3(x,.31,z),Vector3(.035,.5,.035),Vector3.ZERO,.006)
		for j in 8: rod(Vector3(cos(j*TAU/8)*.09,.79+sin(j*TAU/8)*.09,0),Vector3(cos((j+1)*TAU/8)*.09,.79+sin((j+1)*TAU/8)*.09,0),.016,-1,6)
		flame(Vector3(0,.12,0),.36,"5ad8ff" if "ghost" in q else "ffc65a")
		pen("ffeec8",0,null,.05)
		glass=true
		box(Vector3(0,.31,0),Vector3(.36,.46,.36),Vector3.ZERO,.01)
	elif has.call(["campfire","fire"]) and not has.call(["coral","fly","ball","work","charge"]):
		if "campfire" in q:
			for j in 4:
				pen("5c4128",2,"2c1d12",.95)
				rod(Vector3(-.46,.10+.12*(j%2),-.24+.24*j if j%2==0 else 0.),Vector3(.46,.10,-.24+.24*j if j%2==0 else 0.),.09)
				rod(Vector3(-.24+.16*j,.24,-.44),Vector3(-.24+.16*j,.24,.44),.075)
		for j in 7: flame(Vector3(.22*cos(j*2.4)*(1. if j>0 else 0.),.18,.22*sin(j*2.4)*(1. if j>0 else 0.)),.55+.3*fmod(j*.61,1.),"5ad8ff" if "ghost" in q else "ffb347")
	elif has.call(["rail"]):
		pen("6b4a2a",1,"4a3018",.8)
		for j in 5: box(Vector3(0,.04,-.4+j*.2),Vector3(.92,.07,.1))
		pen("e0b040" if "powered" in q else "a9adb0",12,null,.3,-1)
		for x in [-.32,.32]: box(Vector3(x,.10,0),Vector3(.06,.07,1.))
		if q!="rail":
			pen("b01508",0,null,.5,.4)
			box(Vector3(0,.08,0),Vector3(.10,.05,.9))
	elif w in ["head","skull"]: creature_head(q,i)
	elif has.call(["bookshelf"]) or w=="shelf":
		pen(t[1],14 if "book" in q else 1,t[2],.75)
		if w=="shelf":
			box(Vector3(0,.5,.32),Vector3(1,1,.12))
			for y in [.08,.9]: box(Vector3(0,y,0),Vector3(1,.12,.7))
			for x in [-.45,.45]: box(Vector3(x,.5,0),Vector3(.1,.8,.6))
		else: box(Vector3(0,.5,0),Vector3(.99,.99,.99))
	elif has.call(["runed book","book"]) or w in ["quill"]:
		pen("6d2f8a" if "runed" in q else ("7a2a22" if "written" in q else "7b4a26"),20,null,.6,.12 if "runed" in q else 0.)
		for z in [-.10,.10]: box(Vector3(0,.45,z),Vector3(.64,.88,.035),Vector3.ZERO,.012)
		box(Vector3(-.32,.45,0),Vector3(.05,.88,.23),Vector3.ZERO,.02)
		pen("ece2c6",15,"ece2c6",.9)
		box(Vector3(.0,.45,0),Vector3(.60,.82,.17),Vector3.ZERO,.004)
		pen("d8b04a",12,null,.25,-1)
		for x in [-.26,.26]: for y in [.06,.84]: box(Vector3(x,y,-.115),Vector3(.10,.10,.012))
		ball(Vector3(0,.5,-.12),Vector3(.16,.16,.04))
	elif has.call(["disc"]):
		pen("17181a",0,null,.25)
		rod(Vector3(0,.45,-.012),Vector3(0,.45,.012),.44,.44,40)
		pen("2c2d31",0,null,.2)
		for r in [.38,.31,.24]: rod(Vector3(0,.45,-.015),Vector3(0,.45,.015),r,r,40)
		pen(Color.from_hsv(fmod(absi(q.hash())%53/53.,1.),.7,.8),0,null,.6)
		rod(Vector3(0,.45,-.02),Vector3(0,.45,.02),.15,.15,30)
		pen("0c0c0d",0)
		rod(Vector3(0,.45,-.023),Vector3(0,.45,.023),.022)
	elif has.call(["ingot"]) or q in ["brick","cinder brick","resin brick"]:
		if not use(q): paint(q,i)
		if w=="brick": k=22
		for f in [1.]:
			var keep=at
			at=Transform3D(Basis.from_euler(Vector3(0,.35,0)),Vector3(0,.12,0))
			prism(.92,.44,.72,.30,.24)
			at=keep
	elif w in ["nugget","scrap","wreckage"] and "ancient" not in q:
		if not use(q): paint(q,i)
		for j in 3: ball(Vector3([-.16,.16,.0][j],[.14,.13,.33][j],[0,.05,.02][j]),Vector3(.34,.25,.28),Vector3(j,j*2,0),7)
	elif q in ["diamond","emerald","amethyst shard","cinder quartz","quartz","lapis lazuli","chime shard","tidemarble shard","tidemarble crystals","flint","cinder star","far crystal","jewel of the sea","coal","charcoal","ice crystal"] or has.call(["cluster"," bud"]) or w in ["crystal","icicle","spike"]: gem(q)
	elif has.call(["dye","sparkstone dust","powder","sugar","gunpowder","glimmerstone dust","bone meal","dust"]) and "concrete" not in q and "snow" not in q:
		if "flamekin" in q: pen("f0a01c",10,"c05a0c",.9,.4)
		elif "gun" in q: pen("6a6a6c",10,"3c3c3e",.95)
		elif has.call(["sugar","bone"]): pen("f2f2ee",10,"dcdcd6",.95)
		else: paint(q,i)
		k=10
		lathe(Vector3.ZERO,[[0,0],[.44,0],[.40,.06],[.26,.20],[.10,.33],[0,.35]],Vector3.ZERO,18,Vector3(1,1,.8))
		for j in 9: ball(Vector3(cos(j*2.4)*(.36+.02*j),.03,sin(j*2.4)*(.32+.01*j)),Vector3.ONE*(.05+.02*(j%3)),Vector3.ZERO,6)
	elif has.call(["apple","melon slice","potato","carrot","beetroot","berries","hollowbloom fruit","melon seeds","pumpkin pie","bread","cookie","steak","porkchop","beef","mutton","chicken","rabbit","cod","salmon","pufferfish","tropical fish","stew","soup","flesh","spider eye","honeycomb","golden carrot"]) and not has.call(["stick","boots","carrots","potatoes","beetroots","seeds","hide","foot","honeycomb block","waxed"]): food(q)
	elif has.call(["ore"]) and w=="ore":
		var base="4c4c52" if "underslate" in q else ("7a2f2f" if "cinder" in q else "868686")
		use(q.replace("underslate","").replace("cinder gold","gold").replace("cinder quartz","quartz"))
		pen(c.linear_to_srgb(),9,base,.75)
		box(Vector3(0,.5,0),Vector3(.995,.995,.995))
	elif has.call(["pot","sherd"]) and not has.call(["potato","spotted"]):
		if "sherd" in q:
			pen("a4583a",22,"7b3c24",.85)
			plate([Vector2(-.36,.08),Vector2(.1,.0),Vector2(.38,.24),Vector2(.30,.72),Vector2(.02,.86),Vector2(-.30,.66)],0,.09)
			pen("5c2c1a",0,null,.9)
			var h=absi(q.hash())
			for j in 4: box(Vector3(-.12+.08*((h>>j)%4),.24+j*.12,-.05),Vector3(.12+.06*((h>>(j+3))%4),.045,.012),Vector3(0,0,((h>>j)%3-1)*.6),.004)
		else:
			pen("a4583a",22,"8a4529",.85)
			if "decorated" in q: lathe(Vector3.ZERO,[[0,0],[.34,0],[.46,.18],[.47,.58],[.38,.78],[.20,.86],[.20,.94],[.27,1.],[.20,1.],[.14,.92]],Vector3.ZERO,28)
			else:
				lathe(Vector3.ZERO,[[0,0],[.21,0],[.30,.42],[.35,.42],[.36,.55],[.30,.55],[.28,.48],[0,.48]],Vector3.ZERO,24)
				pen("4a3222",10,"2f1f14",.98)
				lathe(Vector3.ZERO,[[.29,.50],[0,.51]])
	elif has.call(["wheat","seeds","crop","beans","sugar cane","bamboo","kelp","seagrass","vines","roots","lichen","sprouts","grass","fern","bush","sapling","pod sprout","tulip","orchid","allium","bluet","daisy","cornflower","dandelion","poppy","lily","rose","peony","lilac","sunflower","flameflower","eyeflower","petals","wildflowers","pitcher","plant","flower","blossom","dripleaf","mushroom","fungus","wart","carrots","potatoes","beetroots","cactus","coral","pickle","stem","cane","shoot","litter","shrub","cavern","pad"]) and not has.call(["block","coral block","teal wart","cinder wart block"]) and not (w=="grass" and "tall" not in q and "short" not in q and "sea" not in q and "dry" not in q): plant(q,w)
	elif has.call(["anvil"]):
		pen("44474b",12,null,.5,-1)
		box(Vector3(0,.10,0),Vector3(.72,.2,.76))
		box(Vector3(0,.25,0),Vector3(.5,.12,.56))
		box(Vector3(0,.44,0),Vector3(.26,.32,.40))
		box(Vector3(0,.78,0),Vector3(.62,.38,.99),Vector3.ZERO,.03)
		lathe(Vector3(0,.82,-.49),[[.20,0],[.13,.16],[0,.30]],Vector3(-PI/2,0,0),14,Vector3(1,1,.7))
	elif has.call(["bell"]):
		pen("6d6f72",4,"4a4c50",.8)
		for x in [-.42,.42]: box(Vector3(x,.5,0),Vector3(.13,1,.2))
		hard.call()
		box(Vector3(0,.90,0),Vector3(.9,.13,.13))
		pen("f0b93a",12,null,.22,-1)
		lathe(Vector3(0,.22,0),[[.0,.03],[.27,0],[.29,.03],[.22,.12],[.19,.36],[.15,.50],[.06,.58],[0,.60]],Vector3.ZERO,24)
	elif has.call(["bow"]) and w in ["bow","crossbow"]:
		hard.call()
		var cross="cross" in q
		var last:Variant=null
		for j in 13:
			var a=(j-6)/6.
			var p=Vector3(.34*(1.-a*a)-.1,.62+a*.6,0)
			if cross: p=Vector3(a*.55,.92-a*a*.22,0)
			if last!=null: rod(last,p,.045-.02*absf(a))
			last=p
		if cross:
			box(Vector3(0,.52,0),Vector3(.10,.95,.12))
			pen("8a8d90",12,null,.35,-1)
			box(Vector3(0,.93,-.07),Vector3(.16,.10,.03))
		pen("e8e4d8",0,null,.8)
		if cross:
			rod(Vector3(-.55,.70,0),Vector3(0,.40,-.07),.009,-1,5)
			rod(Vector3(.55,.70,0),Vector3(0,.40,-.07),.009,-1,5)
		else: rod(Vector3(-.1,.02,0),Vector3(-.1,1.22,0),.009,-1,5)
	elif has.call(["arrow"]):
		pen("9a7848",1,null,.8)
		rod(Vector3(0,.05,0),Vector3(0,1.05,0),.022)
		if "spectral" in q: pen("f0c040",12,null,.3,-1)
		else: pen("9da1a4",12,null,.35,-1)
		lathe(Vector3(0,1.0,0),[[.02,0],[.075,.02],[0,.2]],Vector3.ZERO,4,Vector3(1,1,.4))
		pen("ece8e0",8,null,.95)
		for j in 3: box(Vector3(cos(j*TAU/3)*.05,.16,sin(j*TAU/3)*.05),Vector3(.10,.24,.008),Vector3(0,-j*TAU/3,0),.003)
	elif w in ["map","paper","pattern","template","painting","frame","tag","name tag"]:
		if "template" in q:
			pen("5d6166",17,"35383c",.5)
			box(Vector3(0,.5,0),Vector3(.66,.9,.10),Vector3.ZERO,.03)
			pen(Color.from_hsv(absi(q.hash()+i*7)%71/71.,.6,.8),16,null,.2)
			ball(Vector3(0,.55,-.05),Vector3(.3,.36,.09),Vector3.ZERO,8)
		else:
			if has.call(["painting","frame"]):
				hard.call()
				for x in [-.45,.45]: box(Vector3(x,.5,0),Vector3(.09,.99,.09))
				for y in [.05,.95]: box(Vector3(0,y,0),Vector3(.9,.09,.09))
			pen("e4d6ae" if "paper" not in q else "f2efe6",22,"cbb98a",.95)
			box(Vector3(0,.5,0),Vector3(.86,.88,.018),Vector3(.0,.0,0),.004)
			if w!="paper" and "frame" not in q:
				var h=absi(q.hash()+i)
				for j in 6:
					pen(["5c8f3c","3f7fb8","8c6b3c","b0432e","3a6e34","5f7fa0"][j],0,null,.9)
					ball(Vector3(-.26+.13*((h>>j)%5),.24+.10*j,-.008),Vector3(.30,.17,.016),Vector3(0,0,j),10)
	elif has.call(["snowball","slimeball","pearl","eye of gloam","fireball","charge","clay ball","magma cream","gust charge","orb"]):
		pen({"snow":"f4f8fa","slim":"78c860","gloa":"1f7a68","eye ":"5fae5a","clay":"a0a6b2","magm":"d0701c"}.get(q.substr(0,4),"e8702a"),19 if has.call(["fire","magma"]) else 0,null,.2 if "pearl" in q or "eye" in q else .7,.6 if has.call(["fire","orb"]) else 0.)
		ball(Vector3(0,.42,0),Vector3(.72,.72,.72),Vector3.ZERO,26)
		if "eye" in q:
			pen("12301f",0,null,.1)
			ball(Vector3(0,.42,-.30),Vector3(.16,.44,.16))
	elif has.call(["compass","clock"]):
		pen("f0b93a" if "clock" in q else "b9bcbe",12,null,.25,-1)
		rod(Vector3(0,.45,-.06),Vector3(0,.45,.06),.44,.44,36)
		pen("f4efe0" if "compass" in q else "3a62b0",0,null,.6)
		rod(Vector3(0,.45,-.065),Vector3(0,.45,-.03),.36,.36,36)
		pen("c02218",0,null,.4)
		plate([Vector2(-.04,.45),Vector2(0,.76),Vector2(.04,.45)],-.075,.012)
		pen("2a2a2c",0,null,.4)
		plate([Vector2(-.04,.45),Vector2(0,.14),Vector2(.04,.45)],-.075,.012)
		pen("d8b04a",12,null,.2,-1)
		ball(Vector3(0,.45,-.08),Vector3(.07,.07,.04))
	elif has.call(["shield"]):
		pen("7c5a34",1,"4a3018",.7)
		plate([Vector2(-.40,1.05),Vector2(.40,1.05),Vector2(.40,.45),Vector2(.24,.16),Vector2(0,0),Vector2(-.24,.16),Vector2(-.40,.45)],0,.08)
		pen("a4a8ab",12,null,.35,-1)
		for x in [-.40,.40]: box(Vector3(x,.75,0),Vector3(.05,.62,.12))
		box(Vector3(0,1.05,0),Vector3(.85,.05,.12))
		ball(Vector3(0,.62,-.05),Vector3(.24,.24,.14))
	elif has.call(["shears"]):
		pen("c3c6c8",12,null,.25,-1)
		for f in [-1.,1.]: plate([Vector2(0,.40),Vector2(f*.05,.36),Vector2(f*.17,.95),Vector2(f*.10,1.0)],f*.012,.02)
		pen("a03024",0,null,.5)
		for f in [-1.,1.]: for j in 10: rod(Vector3(f*.13+cos(j*TAU/10)*.12,.18+sin(j*TAU/10)*.15,0),Vector3(f*.13+cos((j+1)*TAU/10)*.12,.18+sin((j+1)*TAU/10)*.15,0),.028,-1,8)
	elif w in ["chain"]:
		if not use(q): pen("5a5f66",12,null,.4,-1)
		for j in 4:
			for a in 10:
				var f=func(x): return Vector3(cos(x)*.075,0,0) if j%2 else Vector3(0,0,cos(x)*.075)
				var g=a*TAU/10
				var h=(a+1)*TAU/10
				rod(f.call(g)+Vector3.UP*(.13+j*.24+sin(g)*.15),f.call(h)+Vector3.UP*(.13+j*.24+sin(h)*.15),.024,-1,6)
	elif has.call(["far rod","lightning rod","lever","tripwire hook"]):
		if "lightning" in q: use("copper")
		else: pen("8a8a88",4,"5e5e5e",.8)
		box(Vector3(0,.05,0),Vector3(.3,.1,.3))
		if "far rod" in q: pen("fff6ea",0,null,.3,1.)
		elif "lever" in q: hard.call()
		rod(Vector3(0,.08,0),Vector3(.28 if "lever" in q else 0.,.95,0),.045)
	elif has.call(["cauldron","hopper","composter","barrel"]):
		if "barrel" in q or "composter" in q: pen("8f6a3a",1,"4a3018",.75)
		else: pen("45484c",12,null,.55,-1)
		if "barrel" in q: 
			lathe(Vector3.ZERO,[[0,0],[.40,0],[.48,.30],[.49,.5],[.48,.70],[.40,1.],[.36,1.],[.36,.95],[0,.95]],Vector3.ZERO,24)
			pen("4a4d51",12,null,.45,-1)
			for y in [.16,.84]: lathe(Vector3.ZERO,[[.455,y-.04],[.468,y-.03],[.468,y+.03],[.455,y+.04]],Vector3.ZERO,24)
		elif "hopper" in q:
			for x in [-.44,.44]: box(Vector3(x,.80,0),Vector3(.12,.38,.99))
			for z in [-.44,.44]: box(Vector3(0,.80,z),Vector3(.8,.38,.12))
			lathe(Vector3.ZERO,[[.0,0],[.14,0],[.17,.30],[.40,.62],[0,.62]],Vector3.ZERO,4)
		else:
			for x in [-.44,.44]: box(Vector3(x,.56,0),Vector3(.12,.86,.99))
			for z in [-.44,.44]: box(Vector3(0,.56,z),Vector3(.78,.86,.12))
			box(Vector3(0,.22,0),Vector3(.8,.1,.8))
			for x in [-.42,.42]: for z in [-.42,.42]: box(Vector3(x,.09,z),Vector3(.15,.18,.15))
			if q!="cauldron" and "composter" not in q:
				pen("ff7a18" if "lava" in q else ("f2f6f8" if "snow" in q else "3a70c0"),19 if "lava" in q else 0,"c03208",.06,1. if "lava" in q else 0.)
				box(Vector3(0,.82,0),Vector3(.77,.04,.77))
	elif has.call(["furnace","smoker","dispenser","dropper","observer","auto maker","jukebox","note block","table","loom","lectern","stonecutter","grindstone","brewing stand","beacon","nest cage","vault","piston","tnt","pumpkin","o'lantern","melon","nest","beehive","lamp","bulb","target","waystone","anchor","homing","puzzle","order","layout","light","tide core","core","scaffolding","daylight","sensor","wailing horn","repeater","comparator","frame","rune","grate","statue","challenge"]): machine(q,w,i)
	elif w in ["air","void","barrier","light","marker","interaction","display"]:
		pen("cfe4ee",0,null,.1)
		glass=true
		box(Vector3(0,.5,0),Vector3(.9,.9,.9))
	elif w=="cobweb" or w=="string":
		pen("f0f2f3",0,null,.6)
		for j in 8: rod(Vector3(0,.5,0),Vector3(cos(j*TAU/8)*.5,.5+sin(j*TAU/8)*.5,0),.008,-1,4)
		for r in [.14,.26,.38]: for j in 8: rod(Vector3(cos(j*TAU/8)*r,.5+sin(j*TAU/8)*r,0),Vector3(cos((j+1)*TAU/8)*r,.5+sin((j+1)*TAU/8)*r,0),.007,-1,4)
	elif w in ["feather","bone","fragment","key","tear","membrane","scute","shell","horn","rocket","star","charm","undying","saddle","lead","brush","spyglass","bowl","leather","hide","foot","wheat","cloth","steel"] or has.call(["rabbit hide"]): trinket(q,w,i)
	else:
		paint(q,i)
		if hue(q)==null and timber(q)==null and "block" not in q and not solid_name(q): lump(q)
		else: box(Vector3(0,.5,0),Vector3(.995,.995,.995))
func solid_name(q):
	for r in STUFF: if r[0] in q: return true
	return has_word(q,["planks","concrete","terracotta","wool","tiles","mosaic","moss crust","soil","tnt"])
func lathe_square(w): box(Vector3(0,.5,0),Vector3(w,.99,w),Vector3.ZERO,.05)
func prism(l,w,l2,w2,h):
	# A bar with sloping sides.
	var a=[Vector3(-l/2,0,-w/2),Vector3(l/2,0,-w/2),Vector3(l/2,0,w/2),Vector3(-l/2,0,w/2)]
	var b=[Vector3(-l2/2,h,-w2/2),Vector3(l2/2,h,-w2/2),Vector3(l2/2,h,w2/2),Vector3(-l2/2,h,w2/2)]
	quad(b[0],b[1],b[2],b[3],Vector3.UP)
	quad(a[0],a[1],a[2],a[3],Vector3.DOWN)
	for j in 4:
		var n=(a[(j+1)%4]-a[j]).cross(b[j]-a[j]).normalized()
		if n.dot(a[j]+a[(j+1)%4])<0.: n=-n
		quad(a[j],a[(j+1)%4],b[(j+1)%4],b[j],n)
func flame(p,s,col="ffc65a"):
	pen(col,0,null,.6,1.3)
	lathe(p,[[0,0],[.16*s,.10*s],[.22*s,.30*s],[.15*s,.60*s],[.05*s,.88*s],[0,s]],Vector3.ZERO,10)
	pen("fffbe0",0,null,.6,1.6)
	lathe(p,[[0,-.01],[.225*s,.16*s],[.20*s,.24*s],[0,.42*s]],Vector3.ZERO,10)
func foliage(p,s,g,flowers=false):
	pen(g,7,null,.8)
	box(p,s*.93,Vector3.ZERO,.08)
	for j in 130:
		var a=Vector3(sin(j*12.9898),sin(j*78.233+1.),sin(j*37.719+2.))
		var m=a.abs().max_axis_index()
		a[m]=signf(a[m])
		var n=Vector3.ZERO
		n[m]=a[m]
		pen(Color(g).lightened(.16*fmod(j*.37,1.)).darkened(.20*fmod(j*.71,1.)) if not flowers or j%5 else Color("ffd3e6"),0,null,.75)
		leaf(p+a*s*.455,(n+Vector3(sin(j*3.1),cos(j*5.7),sin(j*7.3))*.9).normalized(),.17,.55)
func cake():
	pen("e8c890",22,"c08a4a",.9)
	lathe(Vector3.ZERO,[[0,0],[.46,0],[.46,.36],[0,.36]],Vector3.ZERO,30)
	pen("fbf7f2",0,null,.4)
	lathe(Vector3.ZERO,[[.47,.30],[.485,.36],[.47,.46],[.40,.49],[0,.49]],Vector3.ZERO,30)
	for j in 12: ball(Vector3(cos(j*TAU/12)*.475,.28-.03*(j%3),sin(j*TAU/12)*.475),Vector3(.10,.20,.05),Vector3(0,-j*TAU/12+PI/2,0),10)
	pen("c81e1e",0,null,.2)
	for j in 6: ball(Vector3(cos(j*TAU/6)*.32,.52,sin(j*TAU/6)*.32),Vector3(.12,.12,.12))
func tool(q,w):
	if "wood" in q: pen("b08a52",1,"5c4a30",.75)
	elif not use(q): pen("868686",4,"5e5e5e",.8)
	if k in [12]: k=12
	var head=[c,d,k,rough,light]
	var blade=func():
		c=head[0];d=head[1];k=head[2];rough=head[3];light=head[4]
	var wood1=func(): pen("7c5630",15,"4a3018",.75)
	if w in ["stick","rod"]:
		if "flamekin" in q or "gustling" in q: pen("f2a81c" if "flamekin" in q else "9ab0dd",19,"b8500c",.6,.8)
		else: wood1.call()
		rod(Vector3(0,0,0),Vector3(0,1.15,0),.045)
		if "fishing" in q or "on a stick" in q or "fungus on" in q:
			pen("e8e8e2",0)
			rod(Vector3(0,1.13,0),Vector3(.45,.55,0),.006,-1,4)
		return
	if "sword" in q:
		blade.call()
		plate([Vector2(-.085,.36),Vector2(.085,.36),Vector2(.075,1.18),Vector2(0,1.36),Vector2(-.075,1.18)],0,.028)
		tint(.72)
		box(Vector3(0,.76,0),Vector3(.035,.78,.042),Vector3.ZERO,.012)
		blade.call()
		box(Vector3(0,.34,0),Vector3(.44,.07,.10),Vector3.ZERO,.02)
		for x in [-.22,.22]: ball(Vector3(x,.34,0),Vector3(.09,.09,.11))
		pen("4a2c18",20,null,.7)
		rod(Vector3(0,.06,0),Vector3(0,.31,0),.034)
		pen("2c1a0e",20,null,.7)
		for j in 5: lathe(Vector3(0,.08+j*.046,0),[[.034,0],[.040,.008],[.034,.016]],Vector3.ZERO,12)
		blade.call()
		ball(Vector3(0,.03,0),Vector3(.11,.11,.11))
		return
	if "mace" in q:
		wood1.call()
		rod(Vector3(0,0,0),Vector3(0,.75,0),.04)
		pen("5c6068",12,null,.4,-1)
		box(Vector3(0,.95,0),Vector3(.42,.42,.42),Vector3.ZERO,.06)
		for v1 in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK,Vector3.UP]: rod(Vector3(0,.95,0)+v1*.2,Vector3(0,.95,0)+v1*.33,.07,.0)
		return
	if "trident" in q or "spear" in q:
		if "trident" in q: pen("3d8f86",12,null,.35,-1)
		else: wood1.call()
		rod(Vector3(0,0,0),Vector3(0,1.25,0),.03)
		if "trident" not in q: blade.call()
		if "trident" in q:
			box(Vector3(0,1.2,0),Vector3(.42,.05,.06))
			for x in [-.19,0,.19]: lathe(Vector3(x,1.2,0),[[.03,0],[.028,.22],[.055,.24],[0,.38]],Vector3.ZERO,8)
		else: plate([Vector2(0,1.62),Vector2(.10,1.32),Vector2(.04,1.18),Vector2(-.04,1.18),Vector2(-.10,1.32)],0,.04)
		return
	# A long handle, thicker at the end, with its head wedged on.
	wood1.call()
	lathe(Vector3.ZERO,[[0,0],[.052,.01],[.045,.10],[.036,.5],[.040,1.1],[0,1.11]],Vector3.ZERO,12,Vector3(1,1,1.25))
	pen("3a2414",20,null,.8)
	for j in 6: lathe(Vector3(0,.10+j*.04,0),[[.043,0],[.050,.01],[.043,.02]],Vector3.ZERO,12,Vector3(1,1,1.25))
	blade.call()
	if "pickaxe" in q:
		var up=[]
		var low=[]
		for j in 15:
			var x=(j-7)/7.
			var y=1.06-.30*x*x
			var h=.075*(1.-pow(absf(x),2.6))+.006
			up.append(Vector2(x*.58,y+h))
			low.push_front(Vector2(x*.56,y-h*.8))
		plate(up+low,0,.075)
		box(Vector3(0,1.03,0),Vector3(.17,.17,.13),Vector3.ZERO,.02)
	elif "shovel" in q:
		plate([Vector2(-.17,1.05),Vector2(.17,1.05),Vector2(.19,1.38),Vector2(.11,1.56),Vector2(0,1.62),Vector2(-.11,1.56),Vector2(-.19,1.38)],0,.035)
		rod(Vector3(0,.94,0),Vector3(0,1.16,0),.055)
		tint(.8)
		box(Vector3(0,1.25,0),Vector3(.05,.40,.05),Vector3.ZERO,.02)
	elif w=="hoe":
		box(Vector3(0,1.05,0),Vector3(.14,.14,.12))
		plate([Vector2(0,1.12),Vector2(.42,1.10),Vector2(.46,.92),Vector2(.38,.90),Vector2(.32,1.02),Vector2(0,1.02)],0,.05)
	else:
		plate([Vector2(-.13,1.08),Vector2(.10,1.10),Vector2(.30,1.24),Vector2(.42,1.22),Vector2(.46,.98),Vector2(.40,.76),Vector2(.28,.74),Vector2(.10,.92),Vector2(-.13,.94)],0,.05)
		box(Vector3(0,1.01,0),Vector3(.20,.17,.13),Vector3.ZERO,.02)
func boat(q,t):
	pen(t[1],1,t[2],.7)
	if "raft" in q:
		for j in 7: rod(Vector3(-.45+j*.15,.12,-.9),Vector3(-.45+j*.15,.12,.9),.085,-1,12)
	else:
		# A hull bent from planks: ribs from stem to stern.
		var rows=[]
		for j in 11:
			var z=(j-5)/5.
			var w=.42*pow(1.-pow(absf(z),2.6),.6)+.02
			var up=.44+.16*z*z
			var ring=[]
			for h in 9:
				var a=PI*h/8.
				ring.append(Vector3(-cos(a)*w,up-sin(a)*(.42-.12*z*z),z*.95))
			rows.append(ring)
		for j in 10: for h in 8:
			var m=(rows[j][h]+rows[j+1][h+1])*.5
			var n=Vector3(m.x*2.,-.6*sin(PI*(h+.5)/8.),m.z*.5).normalized()
			quad(rows[j][h],rows[j+1][h],rows[j+1][h+1],rows[j][h+1],n)
			quad(rows[j][h]*Vector3(.93,1,.97)+Vector3.UP*.02,rows[j+1][h]*Vector3(.93,1,.97)+Vector3.UP*.02,rows[j+1][h+1]*Vector3(.93,1,.97)+Vector3.UP*.02,rows[j][h+1]*Vector3(.93,1,.97)+Vector3.UP*.02,-n)
		tint(.75)
		for j in 10: for h in [0,8]: rod(rows[j][h],rows[j+1][h],.026,-1,6)
		for z in [-.3,.35]: box(Vector3(0,.36,z),Vector3(.74,.045,.2))
	pen("8a6238",15,"5c4a30",.75)
	for f in [-1.,1.]:
		rod(Vector3(f*.3,.52,.1),Vector3(f*.95,.24,-.25),.022)
		box(Vector3(f*1.0,.215,-.275),Vector3(.32,.13,.025),Vector3(0,f*.5,-f*.4))
	if "chest" in q:
		pen("9a6a30",1,"5c3c18",.7)
		box(Vector3(0,.55,.52),Vector3(.5,.42,.42))
func gem(q):
	if "lapis" in q: pen("2549a8",16,"5a7fe0",.35)
	elif "chime" in q: pen("0c3a44",16,"2fc0c8",.15,.1)
	elif "star" in q: pen("f6ffff",16,null,.1,.6)
	elif "sea" in q: pen("3aa8d8",16,null,.08,.4)
	elif "far crystal" in q: pen("e07af0",16,null,.1,.6)
	elif "coal" in q: pen("26262a",16,null,.6)
	elif has_word(q,["ice","icicle"]): pen("b8dcff",13,null,.05)
	elif not use(q): pen("d8d0c8",16,null,.2)
	if "diamond" in q or "emerald" in q or "star" in q or "far crystal" in q:
		# Cut: a flat table, a wide girdle and a point below.
		var n=8 if "diamond" in q else 6
		k=0
		rough=.05
		for j in n:
			var a=Vector2.from_angle(j*TAU/n)
			var b=Vector2.from_angle((j+1)*TAU/n)
			var m=(a+b).normalized()
			var base=c
			tint(.75+.5*fmod(j*.38,1.))
			quad(Vector3(a.x*.26,.86,a.y*.26),Vector3(b.x*.26,.86,b.y*.26),Vector3(b.x*.44,.64,b.y*.44),Vector3(a.x*.44,.64,a.y*.44),Vector3(m.x,.9,m.y).normalized())
			tint(.8)
			tri(Vector3(a.x*.44,.64,a.y*.44),Vector3(b.x*.44,.64,b.y*.44),Vector3(0,.04,0),Vector3(m.x,-.7,m.y),Vector3(m.x,-.7,m.y),Vector3(m.x,-.7,m.y))
			c=base.lightened(.25)
			tri(Vector3(a.x*.26,.86,a.y*.26),Vector3(b.x*.26,.86,b.y*.26),Vector3(0,.86,0),Vector3.UP,Vector3.UP,Vector3.UP)
			c=base
	elif has_word(q,["shard","cluster","bud","quartz","crystal","icicle","spike"]):
		for j in (7 if "cluster" in q or "crystals" in q else 4):
			var a=j*2.4
			var lean=Vector3(cos(a)*.34,1.,sin(a)*.34).normalized() if j>0 else Vector3.UP
			var l=.95 if j==0 else .45+.3*fmod(j*.618,1.)
			var o=Vector3(cos(a),0,sin(a))*(.13 if j>0 else 0.)
			rod(o,o+lean*l*.72,.10,.085,6)
			rod(o+lean*l*.72,o+lean*l,.085,.0,6)
	else:
		for j in 4: ball(Vector3([0,.2,-.19,.02][j],[.34,.22,.2,.6][j],[0,.08,.05,.0][j]),Vector3(.5,.44,.42)*(1. if j==0 else .68),Vector3(j,j*1.7,j*.6),6)
func fish(p,s,q):
	var skin={"salm":"c8543c","cod":"b09468","raw ":"b09468","puff":"e2b52a","trop":"f07a1c","axol":"f2b0b4"}.get(q.substr(0,4),"8f9aa2")
	if "salmon" in q: skin="c8543c"
	if "cooked" in q: skin="a8683a"
	pen(skin,5 if "puffer" in q else 20,null,.35)
	if "puffer" in q:
		ball(p,Vector3(.8,.72,.7)*s)
		for j in 26:
			var y=1.-2.*(j+.5)/26.
			var r=sqrt(1.-y*y)
			var n=Vector3(cos(j*2.4)*r,y,sin(j*2.4)*r)
			rod(p+n*.34*s,p+n*.48*s,.02*s,0.,5)
	else:
		lathe(p-Vector3(.55*s,0,0),[[0,0],[.10*s,.04*s],[.19*s,.20*s],[.21*s,.42*s],[.15*s,.72*s],[.05*s,.98*s],[0,1.*s]],Vector3(0,0,-PI/2),16,Vector3(1,1,.55))
		tint(.75)
		plate([Vector2(p.x+.40*s,p.y),Vector2(p.x+.64*s,p.y+.20*s),Vector2(p.x+.57*s,p.y),Vector2(p.x+.64*s,p.y-.20*s)],p.z,.02*s)
		plate([Vector2(p.x-.20*s,p.y+.18*s),Vector2(p.x+.04*s,p.y+.33*s),Vector2(p.x+.16*s,p.y+.14*s)],p.z,.018*s)
		plate([Vector2(p.x-.06*s,p.y-.17*s),Vector2(p.x+.10*s,p.y-.30*s),Vector2(p.x+.14*s,p.y-.13*s)],p.z,.018*s)
	for f in [-1.,1.]:
		pen("f4f4ee",0,null,.1)
		ball(p+Vector3(-.40,.045,f*.085)*s,Vector3(.085,.085,.05)*s)
		pen("0a0a0c",0,null,.05)
		ball(p+Vector3(-.41,.045,f*.105)*s,Vector3(.05,.05,.03)*s)
func food(q):
	if "apple" in q:
		if "gold" in q: use("gold")
		else: pen("b5211c",22,"d86a2c",.2)
		lathe(Vector3.ZERO,[[0,.10],[.16,.03],[.33,.14],[.44,.40],[.42,.64],[.28,.78],[.10,.77],[0,.68]],Vector3.ZERO,28)
		pen("5a3a1c",0)
		rod(Vector3(0,.68,0),Vector3(.05,.96,0),.02)
		pen("4f8f2c",7)
		leaf(Vector3(.03,.86,0),Vector3(.8,.45,-.2).normalized(),.34,.5)
	elif "slice" in q:
		pen("d5302c",22,"e85a50",.3)
		var o=[]
		for j in 11: o.append(Vector2(cos(PI+j*PI/10)*.52,.62+sin(PI+j*PI/10)*.52))
		plate(o,0,.20)
		pen("e6efc8",0)
		for j in 10: rod(Vector3(o[j].x,o[j].y,0),Vector3(o[j+1].x,o[j+1].y,0),.05)
		pen("3f8f2c",0,null,.35)
		for j in 10: rod(Vector3(o[j].x,o[j].y-.03,0)*Vector3(1.04,1,1),Vector3(o[j+1].x,o[j+1].y-.03,0)*Vector3(1.04,1,1),.05)
		pen("1a120e",0,null,.2)
		for j in 7: ball(Vector3(-.30+j*.10,.42-.10*sin(j*PI/6),-.10),Vector3(.045,.075,.03))
	elif "carrot" in q:
		if "gold" in q: use("gold")
		else: pen("e8751c",22,"d0590c",.5)
		lathe(Vector3.ZERO,[[0,0],[.05,.08],[.11,.34],[.17,.64],[.18,.76],[.10,.82],[0,.82]],Vector3.ZERO,18)
		pen("4f9a2c",7)
		for j in 9: leaf(Vector3(0,.80,0),Vector3(cos(j*2.4)*.45,1,sin(j*2.4)*.45).normalized(),.42,.22,.5)
	elif "potato" in q:
		pen("c9a05a" if "poison" not in q else "9aa84a",22,"a67c3c",.8)
		if "baked" in q: tint(.8)
		ball(Vector3(0,.36,0),Vector3(.92,.62,.62),Vector3(0,.4,.2))
		tint(.55)
		for j in 7: ball(Vector3(-.3+j*.1,.38+.18*sin(j*2.),-.28+.04*absf(j-3)),Vector3(.05,.03,.03))
	elif "beetroot" in q and "soup" not in q:
		pen("8a1f3c",22,"5f1026",.5)
		lathe(Vector3.ZERO,[[0,0],[.03,.10],[.20,.26],[.30,.46],[.24,.64],[0,.68]])
		pen("5a8f2c",7)
		for j in 6: leaf(Vector3(0,.64,0),Vector3(cos(j)*.4,1,sin(j)*.4).normalized(),.46,.35)
	elif "berries" in q:
		pen("f09a2c" if "glow" in q else "c01c24",0,null,.15,.6 if "glow" in q else 0.)
		for j in 7: ball(Vector3(cos(j*2.4)*.05*j,.24+.05*(j%4),sin(j*2.4)*.05*j),Vector3(.26,.26,.26))
		pen("3f7a2c",7)
		for j in 3: leaf(Vector3(0,.45,0),Vector3(cos(j*2.1),.4,sin(j*2.1)).normalized(),.36,.5)
	elif "bread" in q:
		pen("c5863c",22,"95581e",.8)
		ball(Vector3(0,.26,0),Vector3(1.2,.52,.56))
		pen("ecd09a",22,"d8b070",.9)
		for j in 4: box(Vector3(-.32+j*.21,.49-.04*absf(j-1.5),0),Vector3(.05,.05,.30),Vector3(0,.5,0),.02)
	elif "cookie" in q:
		pen("c08a4c",22,"95602a",.9)
		lathe(Vector3.ZERO,[[0,0],[.40,0],[.45,.05],[.40,.12],[0,.15]],Vector3.ZERO,26)
		pen("3a2114",0,null,.35)
		for j in 9: ball(Vector3(cos(j*2.4)*.115*sqrt(j),.13,sin(j*2.4)*.115*sqrt(j)),Vector3(.10,.07,.09),Vector3.ZERO,8)
	elif "pie" in q:
		pen("c5863c",22,"95581e",.8)
		lathe(Vector3.ZERO,[[0,0],[.36,0],[.47,.20],[.50,.22],[.46,.27],[.40,.22],[0,.22]],Vector3.ZERO,30)
		pen("d8711c",22,"b8560e",.45)
		lathe(Vector3.ZERO,[[.42,.21],[.3,.25],[0,.26]],Vector3.ZERO,30)
	elif has_word(q,["stew","soup"]):
		pen("7c5630",15,"4a3018",.75)
		lathe(Vector3.ZERO,[[0,0],[.20,0],[.40,.20],[.46,.42],[.42,.42],[.36,.28],[0,.28]],Vector3.ZERO,28)
		pen("9a1f30" if "beet" in q else "b8743c",22,"d8a060",.25)
		lathe(Vector3.ZERO,[[.415,.37],[0,.385]],Vector3.ZERO,28)
		pen("e8d8b8",22,"b03a24",.5)
		for j in 6: ball(Vector3(cos(j*2.4)*.09*sqrt(j)*1.4,.39,sin(j*2.4)*.13*sqrt(j)),Vector3(.13,.08,.12),Vector3.ZERO,8)
	elif has_word(q,["cod","salmon","fish"]): fish(Vector3(0,.35,0),1.1,q)
	elif "chicken" in q or "rabbit" in q:
		pen("a8622a" if "cooked" in q else "eebfa8",22,"7c4014" if "cooked" in q else "e09a86",.35)
		ball(Vector3(0,.32,0),Vector3(.62,.52,.78))
		for f in [-1.,1.]: lathe(Vector3(f*.22,.30,-.22),[[0,0],[.10,.03],[.15,.16],[.09,.32],[.05,.42]],Vector3(-1.1,0,-f*.35),12)
		pen("f0e8d4",0)
		for f in [-1.,1.]: ball(Vector3(f*.36,.48,-.62),Vector3(.10,.10,.10))
	elif "eye" in q:
		pen("a01c24",22,"5c0c12",.15)
		ball(Vector3(0,.36,0),Vector3(.62,.62,.62))
		pen("120406",0,null,.05)
		ball(Vector3(0,.36,-.27),Vector3(.24,.30,.12))
	elif "honeycomb" in q:
		pen("eaa020",0,"b86a0c",.2)
		for j in 7: rod(Vector3([0,.26,.13,-.13,-.26,-.13,.13][j],.45+[0,0,.225,.225,0,-.225,-.225][j],-.06),Vector3([0,.26,.13,-.13,-.26,-.13,.13][j],.45+[0,0,.225,.225,0,-.225,-.225][j],.06),.14,.14,6)
	else:
		var done=has_word(q,["cooked","steak"])
		pen("7a4322" if done else ("8a4a34" if "flesh" in q else "c43a34"),22,"4c2410" if done else "e08078",.4)
		plate([Vector2(-.46,.18),Vector2(-.30,.04),Vector2(.10,.05),Vector2(.42,.20),Vector2(.46,.46),Vector2(.24,.62),Vector2(-.10,.58),Vector2(-.40,.46)],0,.16)
		pen("ecd8c0",22,"d8b89a",.5)
		var o=[Vector3(-.40,.46,0),Vector3(-.10,.58,0),Vector3(.24,.62,0),Vector3(.46,.46,0)]
		for j in 3: rod(o[j],o[j+1],.07)
		box(Vector3(-.10,.32,-.082),Vector3(.09,.26,.012),Vector3(0,0,.5))
func plant(q,w):
	var green="4a7d2c"
	if has_word(q,["dead","dry"]): green="9a7a44"
	elif "teal" in q or "twisting" in q: green="1f8a80"
	elif "scarlet" in q or "weeping" in q: green="8a1c24"
	elif "ashen" in q: green="8f9a8c"
	if "cactus" in q and "flower" not in q:
		pen("4f7d34",15,"2f5a22",.75)
		lathe(Vector3.ZERO,[[0,0],[.40,0],[.42,.5],[.40,.94],[0,1.]],Vector3.ZERO,12)
		pen("efe8c8",0)
		for j in 72:
			var a=(j%12)*TAU/12
			var y=.1+int(j/12)*.16
			rod(Vector3(cos(a)*.41,y,sin(a)*.41),Vector3(cos(a)*.48,y+.03,sin(a)*.48),.008,0.,4)
	elif "coral" in q:
		var col={"tube":"3050d0","brain":"d45a9a","bubble":"a01c9c","fire":"b02430","horn":"e0c43c"}
		var h="8a8580"
		if "dead" not in q: for e in col: if e in q: h=col[e]
		pen(h,5,null,.85)
		for j in 9:
			var a=j*2.4
			var dir=Vector3(cos(a)*.5,1,sin(a)*.5).normalized() if "fan" not in q else Vector3(cos(j*PI/8),.25+sin(j*PI/8),0).normalized()
			rod(Vector3(0,.0,0),dir*.55,.07,.05,8)
			ball(dir*.58,Vector3(.16,.16,.16),Vector3.ZERO,8)
			for f in [-1.,1.]: rod(dir*.32,dir*.45+dir.cross(Vector3.BACK)*f*.22,.045,.03,7)
	elif "mushroom" in q or "fungus" in q:
		pen("e8dcc4",15,"cdbf9f",.85)
		lathe(Vector3.ZERO,[[0,0],[.13,0],[.10,.2],[.11,.44],[0,.44]])
		pen("b8241c" if "red" in q else ("2a8a84" if "teal" in q else ("9a1c20" if "scarlet" in q else "8a6242")),22,null,.35)
		lathe(Vector3.ZERO,[[.12,.40],[.42,.38],[.44,.46],[.36,.64],[.18,.76],[0,.79]],Vector3.ZERO,26)
		pen("f4eee0" if "red" in q else ("f08a2c" if "fung" in q or "warp" in q or "crim" in q else "a07a56"),0,null,.6)
		for j in 9: ball(Vector3(cos(j*2.4)*(.12+.028*j),.76-.028*j-.006*j*j*.5,sin(j*2.4)*(.12+.028*j)),Vector3(.13,.06,.13),Vector3.ZERO,10)
	elif "dripleaf" in q or "pad" in q:
		pen("4f8f34",0,"6fae4a",.4)
		if "pad" not in q: rod(Vector3(0,0,0),Vector3(0,.8,.2),.04)
		lathe(Vector3(0,.82 if "pad" not in q else .03,0),[[0,0],[.48,.0],[.50,.03],[0,.05]],Vector3.ZERO,22)
	elif "sunflower" in q or has_word(q,["rose bush","lilac","peony"]) or has_word(q,["tulip","orchid","allium","bluet","daisy","cornflower","dandelion","poppy","lily","rose","flameflower","eyeflower","petals","wildflowers","blossom","flower","pitcher"]):
		var dye=hue(q)
		var col=dye if dye!=null else Color({"alli":"b070d8","azur":"eef0f2","oxey":"f2f4f4","corn":"3a5fd0","dand":"f4cc1c","gold":"f0c030","popp":"c81e1e","lily":"fbfbf6","blig":"1c1a1c","rose":"c01c2a","lila":"c890d0","peon":"efb0d4","sunf":"f2c01c","flam":"f08a1c","clos":"8a8f96","open":"e8902c","pink":"f2a0c4","wild":"f4e080","cave":"e06ab0","cact":"f06aa8","holl":"b088b8","pitc":"5a78c8"}.get(q.substr(0,4),"f0e0e8"))
		var big="sunflower" in q
		var many=has_word(q,["petals","wildflowers","bush","lilac","peony","bluet"])
		for s in (6 if many else 1):
			var a=s*2.4
			var foot=Vector3(cos(a),0,sin(a))*(.13*sqrt(s) if many else 0.)
			var tall=(1.25 if big else .78)-.07*s
			var top=foot*1.7+Vector3(.03,tall,0)
			pen(green,0,null,.8)
			rod(foot,top,.024 if not big else .035,.018)
			for j in 3: leaf(foot.lerp(top,.15+j*.2),Vector3(cos(j*2.4+s),.8,sin(j*2.4+s)).normalized(),.34,.28)
			# The bloom leans towards the viewer and the sky.
			var face=Vector3(0,.72,-.7).normalized()
			var u=face.cross(Vector3.RIGHT).normalized()
			var r=(.30 if big else .20)*(.7 if many else 1.)
			if has_word(q,["tulip"]):
				for j in 6:
					pen(col.darkened(.12*(j%2)),0,null,.5)
					leaf(top,Vector3(cos(j*TAU/6)*.35,1,sin(j*TAU/6)*.35).normalized(),.30,.62,-.35)
			elif has_word(q,["allium","lilac","peony","rose","dandelion"]):
				for j in 34:
					var y=1.-2.*(j+.5)/34.
					var x=Vector3(cos(j*2.4)*sqrt(1.-y*y),y,sin(j*2.4)*sqrt(1.-y*y))
					pen(col.darkened(.22*fmod(j*.37,1.)),0,null,.6)
					leaf(top+x*r*.35,(x+Vector3.UP*.3).normalized(),r*.8,.6)
			else:
				for j in (18 if big or "daisy" in q or "corn" in q else 8):
					var n1=18 if big or "daisy" in q or "corn" in q else 8
					var t=j*TAU/n1
					pen(col.darkened(.14*(j%2)),0,null,.55)
					leaf(top,(Vector3.RIGHT*cos(t)+u*sin(t)+face*.25).normalized(),r*1.25,.34 if n1==18 else .72,.1)
				pen("5a3a1c" if big else "e8b41c",5,null,.8)
				ball(top+face*.02,Vector3.ONE*(r*1.05 if big else r*.55))
	elif has_word(q,["sapling","pod sprout","bush","shrub","fern"]):
		pen("6b4a2c",2,null,.9)
		rod(Vector3.ZERO,Vector3(0,.55,0),.035,.02)
		for j in 26:
			var a=j*2.4
			var y=.12+j*.028
			if j%4==0:
				pen("6b4a2c",2,null,.9)
				rod(Vector3(0,y,0),Vector3(cos(a)*.24,y+.14,sin(a)*.24),.014,.008,5)
			pen(Color(green if "cherry" not in q else "e89ac0").lightened(.2*fmod(j*.61,1.)),0,null,.7)
			for z in 3: leaf(Vector3(cos(a+z)*.13,y+.06,sin(a+z)*.13),Vector3(cos(a+z*.7),.5+.3*z,sin(a+z*.7)).normalized(),.30,.45 if "fern" not in q else .2)
	elif has_word(q,["cane","bamboo"]):
		pen("7fae4a" if "cane" in q else "8fa83c",15,"5f8f30",.6)
		for s in 3:
			var x=[-.2,.18,.02][s]
			var z=[.1,.14,-.18][s]
			for j in 5: lathe(Vector3(x,j*.2,z),[[.055,0],[.045,.02],[.045,.18],[.055,.2]],Vector3.ZERO,10)
			for j in 3: leaf(Vector3(x,.4+j*.25,z),Vector3(cos(s+j*2.),.7,sin(s+j*2.)).normalized(),.36,.16)
	else:
		# Blades, stalks and roots.
		var ear=has_word(q,["wheat","crop"])
		for j in 26:
			var a=j*2.4
			var r=.075*sqrt(j)
			var h=(.55+.4*fmod(j*.618,1.))
			pen(Color("d0a83a" if "wheat" in q and "seed" not in q else green).lightened(.18*fmod(j*.37,1.)),0,null,.8)
			if "seeds" in q or "beans" in q:
				pen("8f6a34" if "beans" in q or "pumpkin" not in q else "ece0c0",0,null,.6)
				ball(Vector3(cos(a)*r,.07+.03*(j%3),sin(a)*r),Vector3(.12,.07,.09),Vector3(0,a,.3),8)
			else:
				leaf(Vector3(cos(a)*r,0,sin(a)*r),Vector3(cos(a)*.22,1,sin(a)*.22).normalized(),h,.10,.35)
				if ear and j%2:
					for z in 5: ball(Vector3(cos(a)*r*1.5,h*.72+z*.045,sin(a)*r*1.5),Vector3(.06,.08,.06),Vector3.ZERO,6)
		if has_word(q,["carrots","beetroots","potatoes"]):
			pen("e8751c" if "carrots" in q else ("8a1f3c" if "beet" in q else "c9a05a"),22,null,.6)
			for j in 4: ball(Vector3(cos(j*TAU/4)*.2,.05,sin(j*TAU/4)*.2),Vector3(.16,.2,.16))
func armour(q):
	if "leather" in q or has_word(q,["tunic","pants","cap"]): pen("8f5a34",20,"5c3820",.7)
	elif "glider wings" in q: pen("8d8aa0",8,null,.7)
	elif not use(q): pen("b8bcc0",12,null,.4,-1)
	if "glider wings" in q:
		for f in [-1.,1.]: plate([Vector2(f*.02,1.05),Vector2(f*.24,1.10),Vector2(f*.50,.70),Vector2(f*.44,.10),Vector2(f*.20,.25),Vector2(f*.05,.6)],f*.02,.045)
	elif has_word(q,["helmet","cap","shell"]):
		lathe(Vector3.ZERO,[[.38,.10],[.41,.12],[.42,.40],[.36,.66],[.22,.82],[0,.88]],Vector3.ZERO,24)
		tint(.55)
		lathe(Vector3.ZERO,[[.36,.11],[.0,.55]],Vector3.ZERO,24)
		tint(1.6)
		box(Vector3(0,.42,-.42),Vector3(.78,.09,.07),Vector3.ZERO,.02)
		box(Vector3(0,.27,-.43),Vector3(.09,.36,.06),Vector3.ZERO,.02)
		box(Vector3(0,.72,0),Vector3(.06,.30,.72),Vector3.ZERO,.02)
	elif has_word(q,["chestplate","tunic"]):
		lathe(Vector3.ZERO,[[.30,.0],[.33,.03],[.31,.24],[.40,.62],[.42,.86],[.26,.98],[.20,.96]],Vector3.ZERO,22,Vector3(1,1,.62))
		for f in [-1.,1.]:
			ball(Vector3(f*.42,.86,0),Vector3(.32,.30,.38))
			ball(Vector3(f*.15,.66,-.20),Vector3(.28,.32,.12))
		tint(.6)
		box(Vector3(0,.14,-.0),Vector3(.66,.06,.44),Vector3.ZERO,.02)
	elif has_word(q,["leggings","pants"]):
		lathe(Vector3.ZERO,[[.33,.74],[.35,.78],[.33,1.0],[.29,1.0]],Vector3.ZERO,20,Vector3(1,1,.64))
		for f in [-1.,1.]:
			lathe(Vector3(f*.17,0,0),[[.11,.0],[.14,.04],[.13,.36],[.17,.80],[.0,.82]],Vector3.ZERO,16)
			tint(.8)
			ball(Vector3(f*.17,.40,-.09),Vector3(.24,.20,.16))
			tint(1.25)
	elif "boots" in q:
		for f in [-1.,1.]:
			lathe(Vector3(f*.20,.10,.06),[[.13,0],[.13,.40],[.16,.46],[.12,.46]],Vector3.ZERO,16)
			box(Vector3(f*.20,.11,-.06),Vector3(.27,.18,.50),Vector3.ZERO,.07)
			tint(.45)
			box(Vector3(f*.20,.03,-.06),Vector3(.28,.05,.52),Vector3.ZERO,.02)
			tint(1./.45)
	else:
		ball(Vector3(0,.55,.1),Vector3(.62,.55,1.0))
		ball(Vector3(0,.85,-.46),Vector3(.34,.60,.36),Vector3(.5,0,0))
		ball(Vector3(0,1.08,-.70),Vector3(.26,.26,.52),Vector3(-.4,0,0))
func machine(q,w,i):
	var stone1=func(): pen("7b7b7a",4,"55555a",.85)
	var wood1=func(): pen("8f6a3a",1,"4a3018",.75)
	var full=Vector3(.995,.995,.995)
	var mid=Vector3(0,.5,0)
	if has_word(q,["pumpkin","o'lantern","melon"]):
		pen("5c8f2c" if "melon" in q else "d8761c",15,"3f6a1c" if "melon" in q else "a8500c",.5)
		k=0
		for j in 10: ball(Vector3(cos(j*TAU/10)*.24,.46,sin(j*TAU/10)*.24),Vector3(.46,.90,.46))
		pen("6b7a30",2)
		rod(Vector3(0,.86,0),Vector3(.05,1.08,0),.06,.045)
		if has_word(q,["carved","o'lantern","jack"]):
			var on="o'l" in q
			pen("ffc040" if on else "1c0c04",0,null,.7,1.2 if on else 0.)
			for f in [-1.,1.]: plate([Vector2(f*.08,.52),Vector2(f*.28,.52),Vector2(f*.18,.72)],-.455,.05)
			plate([Vector2(-.28,.36),Vector2(-.18,.28),Vector2(-.08,.34),Vector2(0,.26),Vector2(.08,.34),Vector2(.18,.28),Vector2(.28,.36),Vector2(.16,.18),Vector2(-.16,.18)],-.44,.06)
	elif has_word(q,["furnace","smoker"]):
		stone1.call()
		if "blast" in q: pen("6a6e73",12,null,.45,-1)
		box(mid,full)
		pen("4a4b4e",12,null,.5,-1)
		box(Vector3(0,.30,-.49),Vector3(.66,.44,.06))
		box(Vector3(0,.76,-.49),Vector3(.62,.20,.05))
		pen("ff8a24",19,"a02c08",.8,1.)
		box(Vector3(0,.27,-.505),Vector3(.52,.30,.05))
		pen("2a2b2e",12,null,.5,-1)
		for j in 5: box(Vector3(-.22+j*.11,.30,-.53),Vector3(.025,.36,.02),Vector3.ZERO,.006)
		box(Vector3(0,1.0,0),Vector3(.9,.03,.9))
	elif has_word(q,["tnt"]):
		pen("b3301f",0,null,.7)
		for x in 3: for z in 3: rod(Vector3(-.33+x*.33,.0,-.33+z*.33),Vector3(-.33+x*.33,1.,-.33+z*.33),.165,-1,12)
		pen("ece6d8",8,null,.9)
		box(mid,Vector3(1.0,.32,1.0))
		pen("1c1a1a",0)
		for f in [[-.27,"T"],[0,"N"],[.27,"T"]]:
			if f[1]=="T":
				box(Vector3(-f[0],.57,-.503),Vector3(.18,.045,.012),Vector3.ZERO,.003)
				box(Vector3(-f[0],.49,-.503),Vector3(.045,.19,.012),Vector3.ZERO,.003)
			else:
				for x in [-.07,.07]: box(Vector3(x,.495,-.503),Vector3(.04,.2,.012),Vector3.ZERO,.003)
				box(Vector3(0,.495,-.503),Vector3(.04,.21,.012),Vector3(0,0,-.6),.003)
		pen("d8d0b8",0)
		rod(Vector3(0,1,0),Vector3(.06,1.14,.03),.016)
	elif has_word(q,["working","cartography","fletching","smith","loom","lectern","jukebox","note block","table"]) and "rune" not in q:
		wood1.call()
		if "lectern" in q:
			box(Vector3(0,.07,0),Vector3(.9,.14,.9))
			box(Vector3(0,.5,0),Vector3(.36,.8,.36))
			box(Vector3(0,.98,0),Vector3(.9,.10,.76),Vector3(-.4,0,0))
			return
		box(Vector3(0,.42,0),Vector3(.94,.84,.94))
		tint(.75)
		box(Vector3(0,.91,0),Vector3(1.,.18,1.))
		for x in [-.44,.44]: for z in [-.44,.44]: box(Vector3(x,.42,z),Vector3(.13,.86,.13))
		if has_word(q,["note","jukebox"]):
			pen("1a1512",0)
			rod(Vector3(0,1.0,0),Vector3(0,1.01,0),.3,.3,24)
			for j in 5: box(Vector3(0,.25+j*.1,-.475),Vector3(.5,.035,.02),Vector3.ZERO,.006)
		else:
			pen("d8c08a" if "carto" in q else "c39a5c",11 if "carto" in q else 1,"5c4a30",.8)
			box(Vector3(0,1.0,0),Vector3(.8,.03,.8))
			pen("a8acaf",12,null,.3,-1)
			box(Vector3(-.2,.52,-.49),Vector3(.08,.34,.03),Vector3(0,0,.3))
			box(Vector3(.2,.60,-.49),Vector3(.22,.11,.05))
			pen("5c3a1c",15)
			box(Vector3(.2,.42,-.49),Vector3(.05,.30,.04))
			for j in 2:
				pen("4a3018",1)
				box(Vector3(-.13+j*.26,1.02,0),Vector3(.02,.012,.78),Vector3.ZERO,.003)
				box(Vector3(0,1.02,-.13+j*.26),Vector3(.78,.012,.02),Vector3.ZERO,.003)
	elif "rune" in q or "beacon" in q or "far portal frame" in q or "tide core" in q or "waystone" in q or "anchor" in q:
		pen("150f22" if "rune" in q or "anchor" in q else ("cfcfa0" if "far" in q else ("6d7074" if "wayst" in q else "30313c")),16 if "rune" in q else 17,null,.25)
		box(Vector3(0,.36 if "beacon" not in q else .1,0),Vector3(.995,.72 if "beacon" not in q else .2,.995))
		if "rune" in q:
			pen("a81c24",8,null,.95)
			box(Vector3(0,.735,0),Vector3(1.,.05,1.))
			pen("52d2cf",16,null,.1)
			for x in [-.43,.43]: for z in [-.43,.43]: box(Vector3(x,.75,z),Vector3(.16,.07,.16))
			pen("7b4a26",20)
			for f in [-1.,1.]: box(Vector3(f*.2,1.0,0),Vector3(.40,.04,.54),Vector3(0,0,f*.35))
			pen("f0e6c8",15,"f0e6c8")
			for f in [-1.,1.]: box(Vector3(f*.18,1.04,0),Vector3(.35,.05,.48),Vector3(0,0,f*.35))
		elif "beacon" in q:
			pen("8ff4f0",16,null,.05,1.2)
			box(Vector3(0,.46,0),Vector3(.52,.52,.52),Vector3.ZERO,.05)
			pen("d6edf4",0)
			glass=true
			box(mid,Vector3(.99,.99,.99))
		else:
			pen("3ae0b0" if "far" in q else "8a40e0",19,null,.1,.7)
			ball(Vector3(0,.74,0),Vector3(.5,.32,.5))
	elif has_word(q,["brewing"]):
		stone1.call()
		for j in 3: lathe(Vector3(cos(j*TAU/3+PI/2)*.28,0,sin(j*TAU/3+PI/2)*.28),[[0,.10],[.2,.10],[.2,0]],Vector3.ZERO,14)
		pen("f0a81c",19,"b8500c",.5,.7)
		rod(Vector3(0,.05,0),Vector3(0,.95,0),.05)
		pen("dcebf0",0)
		glass=true
		for j in 3: lathe(Vector3(cos(j*TAU/3+PI/2)*.28,.12,sin(j*TAU/3+PI/2)*.28),[[0,0],[.12,.03],[.14,.14],[.05,.26],[.05,.36]],Vector3.ZERO,14)
	elif has_word(q,["stonecutter","grindstone"]):
		stone1.call()
		if "grind" in q:
			rod(Vector3(-.17,.56,0),Vector3(.17,.56,0),.42,.42,26)
			wood1.call()
			for x in [-.28,.28]: box(Vector3(x,.32,0),Vector3(.12,.64,.24))
		else:
			box(Vector3(0,.28,0),Vector3(1,.56,1))
			pen("c3c6c8",12,null,.25,-1)
			var o=[]
			for j in 32: o.append(Vector2.from_angle(j*TAU/32)*(.40 if j%2 else .34)+Vector2(0,.56))
			plate(o,0,.025)
	elif has_word(q,["repeater","comparator","daylight","sensor","wailing horn"]):
		if "daylight" in q: wood1.call()
		elif "murk" in q: use("murk")
		else: stone1.call()
		var h=.14 if has_word(q,["repeater","comparator"]) else .45
		box(Vector3(0,h/2,0),Vector3(.995,h,.995))
		if h<.2:
			pen("b01508",0,null,.5,.5)
			box(Vector3(0,h+.005,0),Vector3(.08,.02,.8))
			for z in ([-.28,.1] if "rep" in q else [-.28]): rod(Vector3(0,h,z),Vector3(0,h+.24,z),.05)
			if "comp" in q: for x in [-.25,.25]: rod(Vector3(x,h,.28),Vector3(x,h+.24,.28),.05)
		elif "daylight" in q:
			pen("a8c8e8",13,null,.1)
			box(Vector3(0,h,0),Vector3(.86,.03,.86))
		else:
			pen("1fa8b0",0,null,.4,.5)
			for x in [-.34,.34]: for z in [-.34,.34]: leaf(Vector3(x,h,z),Vector3(x,1.6,z).normalized(),.5,.3)
	elif has_word(q,["nest cage","vault","grate","scaffolding"]):
		if "scaff" in q: pen("d0b650",15,"8a7a2c",.8)
		elif "grate" in q: use(q)
		else: pen("2c3a44",12,null,.45,-1)
		for a in [-1,1]: for b in [-1,1]:
			box(Vector3(a*.45,.5,b*.45),Vector3(.10,1,.10))
			box(Vector3(0,.5+a*.45,b*.45),Vector3(.9,.10,.10))
			box(Vector3(a*.45,.5+b*.45,0),Vector3(.10,.10,.9))
		if "scaff" not in q:
			for f in [-1,1]: for j in [-.2,0.,.2]:
				box(Vector3(j,.5,f*.46),Vector3(.045,.84,.045))
				box(Vector3(0,.5+j,f*.46),Vector3(.84,.045,.045))
				box(Vector3(f*.46,.5,j),Vector3(.045,.84,.045))
			if "grate" not in q: flame(Vector3(0,.25,0),.5,"ff8a3a" if "grim" not in q else "5ad8ff")
	elif "piston" in q:
		stone1.call()
		k=5
		box(Vector3(0,.37,0),Vector3(.995,.74,.995))
		wood1.call()
		box(Vector3(0,.90,0),Vector3(.995,.2,.995))
		pen("9a9d9f",12,null,.4,-1)
		box(Vector3(0,.77,0),Vector3(.7,.08,.7))
		if "sticky" in q:
			pen("72c05c",0,null,.15)
			box(Vector3(0,1.0,0),Vector3(.86,.05,.86),Vector3.ZERO,.02)
	elif has_word(q,["beehive","nest"]):
		pen("c99a44",15 if "nest" in q else 1,"8a6426",.85)
		box(mid,full)
		pen("2c1808",0)
		box(Vector3(0,.34,-.495),Vector3(.5,.13,.03))
		pen("eaa020",0,null,.15)
		for x in [-.18,.05,.2]: ball(Vector3(x,.20,-.50),Vector3(.07,.22,.05))
	elif has_word(q,["lamp","bulb","light"]):
		pen("5c3a20" if "lamp" in q else "8f4a30",17,null,.6)
		if "bulb" in q: use(q)
		box(mid,Vector3(.96,.96,.96))
		pen("ffcf7a",19,"a0601c",.3,1.)
		for ax in 3: for f in [-1.,1.]:
			var o=mid
			o[ax]+=f*.482
			var s=Vector3(.66,.66,.66)
			s[ax]=.03
			box(o,s,Vector3.ZERO,.01)
	elif "statue" in q:
		use(q)
		if light<0. and k!=24: k=12
		box(Vector3(0,.42,0),Vector3(.44,.4,.3),Vector3.ZERO,.05)
		box(Vector3(0,.80,0),Vector3(.52,.36,.42),Vector3.ZERO,.05)
		rod(Vector3(0,.95,0),Vector3(0,1.10,0),.03)
		ball(Vector3(0,1.14,0),Vector3(.13,.13,.13))
		for f in [-1.,1.]:
			box(Vector3(f*.12,.12,0),Vector3(.15,.24,.2))
			box(Vector3(f*.29,.38,0),Vector3(.12,.42,.18))
			pen("201008",0,null,.1)
			ball(Vector3(f*.12,.82,-.21),Vector3(.09,.09,.04))
			use(q)
	else:
		if "target" in q: pen("ece4d0",15,"ece4d0",.9)
		elif has_word(q,["order","puzzle","layout"]): pen(["b8743c","5a4a9a","4a9a7a"][i%3],17,null,.6)
		else: stone1.call()
		box(mid,full)
		if "target" in q:
			for r in [[.42,"c0302a"],[.32,"efe8da"],[.22,"c0302a"],[.11,"efe8da"]]:
				pen(r[1],0,null,.85)
				rod(Vector3(0,.5,-.50-.012*(.45-r[0])*10.*.3),Vector3(0,.5,.5),r[0],r[0],28)
		else:
			pen("2a2b2e",0,null,.5)
			box(Vector3(0,.5,-.495),Vector3(.42,.34,.03),Vector3.ZERO,.02)
			pen("55575b",17,null,.5)
			box(Vector3(0,.5,-.50),Vector3(.24,.16,.05),Vector3.ZERO,.02)
func trinket(q,w,i):
	match w:
		"feather":
			pen("f2f2ee",15,"f2f2ee",.9)
			plate([Vector2(0,.12),Vector2(.14,.4),Vector2(.17,.8),Vector2(.05,1.1),Vector2(-.10,.85),Vector2(-.12,.4)],0,.015)
			pen("cfc8b8",0)
			rod(Vector3(0,-.02,0),Vector3(.04,1.05,0),.016,.004)
		"bone":
			pen("ece6d2",0,null,.6)
			rod(Vector3(0,.14,0),Vector3(0,.86,0),.055)
			for y in [.10,.90]: for f in [-1.,1.]: ball(Vector3(f*.075,y,0),Vector3(.17,.17,.15))
		"key":
			pen("d8b04a" if "grim" not in q else "3a6a78",12,null,.25,-1)
			rod(Vector3(0,.05,0),Vector3(0,.7,0),.04)
			for j in 12: rod(Vector3(cos(j*TAU/12)*.17,.86+sin(j*TAU/12)*.17,0),Vector3(cos((j+1)*TAU/12)*.17,.86+sin((j+1)*TAU/12)*.17,0),.04,-1,8)
			for y in [.08,.2]: box(Vector3(.12,y,0),Vector3(.2,.07,.05))
		"bowl":
			pen("7c5630",15,"4a3018",.75)
			lathe(Vector3.ZERO,[[0,0],[.20,0],[.40,.20],[.46,.42],[.42,.42],[.34,.18],[0,.10]],Vector3.ZERO,28)
		"saddle":
			pen("7a4424",20,null,.5)
			ball(Vector3(0,.5,0),Vector3(.62,.24,.86))
			ball(Vector3(0,.62,-.36),Vector3(.24,.30,.14))
			ball(Vector3(0,.62,.38),Vector3(.52,.26,.14))
			for f in [-1.,1.]: box(Vector3(f*.31,.34,0),Vector3(.04,.42,.34),Vector3(0,0,f*.15),.015)
			pen("b9bcbe",12,null,.3,-1)
			for f in [-1.,1.]: box(Vector3(f*.36,.08,0),Vector3(.05,.05,.2))
		"spyglass":
			pen("c56c49",12,null,.3,-1)
			lathe(Vector3.ZERO,[[0,0],[.09,0],[.09,.36],[.12,.37],[.12,.78],[.15,.80],[.15,.92],[0,.90]],Vector3.ZERO,22)
			pen("b48ae0",0,null,.05)
			lathe(Vector3.ZERO,[[.125,.925],[0,.95]],Vector3.ZERO,22)
		"rocket":
			pen("c8302a",15,"ece6d8",.7)
			rod(Vector3(0,.35,0),Vector3(0,.85,0),.12,-1,16)
			pen("ece6d8",0)
			rod(Vector3(0,.85,0),Vector3(0,1.08,0),.15,0.,16)
			pen("9a7848",1)
			rod(Vector3(.10,0,0),Vector3(.10,.75,0),.018)
		"charm","undying":
			use("gold")
			box(Vector3(0,.34,0),Vector3(.30,.46,.2),Vector3.ZERO,.05)
			box(Vector3(0,.78,0),Vector3(.44,.36,.28),Vector3.ZERO,.06)
			for f in [-1.,1.]: box(Vector3(f*.32,.44,0),Vector3(.32,.13,.12),Vector3(0,0,f*.3),.04)
			pen("1fbf58",0,null,.05,.3)
			for f in [-1.,1.]: ball(Vector3(f*.10,.80,-.14),Vector3(.11,.11,.05))
		"brush":
			pen("7c5630",15)
			rod(Vector3(0,0,0),Vector3(0,.6,0),.045)
			pen("c56c49",12,null,.3,-1)
			box(Vector3(0,.64,0),Vector3(.2,.14,.11))
			pen("d8c49a",15,"d8c49a",.95)
			box(Vector3(0,.82,0),Vector3(.19,.26,.09))
		_:
			if has_word(q,["leather","hide"]):
				pen("9a5c36",20,null,.75)
				plate([Vector2(-.34,.05),Vector2(-.12,.16),Vector2(.14,.14),Vector2(.38,.02),Vector2(.32,.34),Vector2(.42,.76),Vector2(.14,.70),Vector2(0,.86),Vector2(-.14,.70),Vector2(-.42,.78),Vector2(-.30,.36)],0,.04)
			elif "scute" in q:
				use("turtle") if "turtle" in q else pen("b3865f",17,"815438",.6)
				for j in 4: ball(Vector3(0,.12+j*.12,j*.03),Vector3(.8-j*.12,.18,.56))
			elif "shell" in q:
				pen("d8b090",15,"a8745c",.35)
				for j in 9: ball(Vector3(cos(j*.75)*.04*(9-j),.12+j*.075,sin(j*.75)*.04*(9-j)),Vector3.ONE*(.50-j*.045))
			elif "horn" in q:
				pen("cdbb98",2,"5a4a38",.5)
				for j in 8: rod(Vector3(sin(j*.2)*.6,j*.11,0),Vector3(sin((j+1)*.2)*.6,(j+1)*.11,0),.14-j*.016,.124-j*.016,14)
			else:
				lump(q)
func lump(q):
	# Small loose things nobody knows the shape of: a handful of it.
	k=k if k!=17 else 0
	for j in 5: ball(Vector3([0,.2,-.2,.06,-.05][j],[.24,.15,.16,.42,.13][j],[0,.10,.06,.0,-.2][j]),Vector3(.46,.38,.42)*(1. if j==0 else .66),Vector3(j,j*1.3,0),14)
func eyes(p,gap,s,col="101012"):
	for f in [-1.,1.]:
		pen("f4f2ec",0,null,.08)
		ball(p+Vector3(f*gap,0,0),Vector3(s,s,s*.6))
		pen(col,0,null,.04)
		ball(p+Vector3(f*gap,0,-s*.2),Vector3(s*.6,s*.62,s*.4))
func creature_head(q,i):
	var skin="d8d4c8"
	if "blight" in q: skin="2c2c2e"
	elif "zombie" in q: skin="5a8a48"
	elif "fizzler" in q: skin="58a83c"
	elif "dragon" in q: skin="1c1a20"
	elif "boarkin" in q: skin="e8a48c"
	elif "player" in q: skin="c08a68"
	pen(skin,20 if "skel" not in q else 22,null,.7)
	box(Vector3(0,.42,0),Vector3(.72,.72,.72),Vector3.ZERO,.14)
	box(Vector3(0,.16,-.20),Vector3(.50,.26,.44),Vector3.ZERO,.08)
	eyes(Vector3(0,.48,-.36),.17,.16,"d03ad0" if "dragon" in q else "101012")
	pen("180c0c",0)
	box(Vector3(0,.18,-.42),Vector3(.34,.06,.03))
func creature(q,i):
	# Smooth bodies with a coat, legs that bend and eyes that look at you.
	if "armadillo" in q:
		pen("a87856",17,"6b4630",.6)
		for j in 7:
			var a=j/6.
			ball(Vector3(0,.42+.06*sin(a*PI),-.36+a*.76),Vector3(.62*(.72+.34*sin(a*PI)),.60*(.70+.34*sin(a*PI)),.24))
		pen("c09a80",20,null,.6)
		ball(Vector3(0,.36,-.60),Vector3(.26,.26,.44),Vector3(.35,0,0))
		for f in [-1.,1.]:
			ball(Vector3(f*.12,.56,-.46),Vector3(.09,.24,.05))
			for z in [-.26,.28]: rod(Vector3(f*.20,.26,z),Vector3(f*.22,.0,z-.03),.065,.05)
		rod(Vector3(0,.34,.40),Vector3(0,.12,.80),.07,.02)
		eyes(Vector3(0,.42,-.68),.10,.06)
		return
	if has_word(q,["dolphin","cod","salmon","fish","squid","axolotl","tadpole","spikefish","turtle","nautilus"]) and "silver" not in q:
		if "squid" in q:
			pen("2f4a60" if "glow" not in q else "3ab0a0",20,null,.3,.0 if "glow" not in q else .4)
			lathe(Vector3(0,.55,0),[[0,.75],[.18,.68],[.30,.40],[.28,.10],[.20,0],[0,0]])
			for j in 8:
				var a=j*TAU/8
				rod(Vector3(cos(a)*.17,.58,sin(a)*.17),Vector3(cos(a)*.30,.28,sin(a)*.30),.05,.04)
				rod(Vector3(cos(a)*.30,.28,sin(a)*.30),Vector3(cos(a)*.24,.0,sin(a)*.24),.04,.01)
			eyes(Vector3(0,.72,-.24),.13,.11)
		elif "turtle" in q:
			pen("4f8a44",17,"2c5a2c",.5)
			lathe(Vector3(0,.18,0),[[.0,.0],[.52,.02],[.54,.10],[.42,.26],[.22,.36],[0,.38]],Vector3.ZERO,20,Vector3(1,1,1.2))
			pen("a8b868",20,null,.6)
			ball(Vector3(0,.34,-.76),Vector3(.26,.26,.36))
			for f in [-1.,1.]:
				ball(Vector3(f*.56,.14,-.34),Vector3(.62,.08,.28),Vector3(0,f*.5,0))
				ball(Vector3(f*.40,.12,.52),Vector3(.32,.07,.22),Vector3(0,-f*.5,0))
			eyes(Vector3(0,.38,-.88),.09,.07)
		elif "spikefish" in q:
			pen("6a9a88" if "elder" not in q else "b0ac9a",20,"d08a3a",.5)
			box(Vector3(0,.6,0),Vector3(.8,.8,.8),Vector3.ZERO,.18)
			pen("d0803a",0)
			for j in 14:
				var y=1.-2.*(j+.5)/14.
				var n=Vector3(cos(j*2.4)*sqrt(1.-y*y),y,sin(j*2.4)*sqrt(1.-y*y))
				if n.z>-.6: rod(Vector3(0,.6,0)+n*.42,Vector3(0,.6,0)+n*.78,.05,0.)
			eyes(Vector3(0,.62,-.42),.0,.34,"a02020")
		elif "dolphin" in q:
			pen("7f98a8",20,null,.2)
			lathe(Vector3(-.85,.5,0),[[0,0],[.05,.03],[.06,.18],[.16,.30],[.25,.62],[.22,1.0],[.10,1.45],[.04,1.7],[0,1.72]],Vector3(0,0,-PI/2),20)
			plate([Vector2(-.10,.70),Vector2(.14,1.04),Vector2(.22,.68)],0,.05)
			for f in [-1.,1.]:
				ball(Vector3(-.18,.36,f*.30),Vector3(.18,.05,.42),Vector3(f*.5,f*.4,0))
				ball(Vector3(.92,.5,f*.18),Vector3(.26,.04,.40),Vector3(0,-f*.5,0))
				pen("0a0a0c",0,null,.04)
				ball(Vector3(-.50,.55,f*.185),Vector3(.05,.05,.04))
				pen("7f98a8",20,null,.2)
		else:
			fish(Vector3(0,.5,0),1.3,q)
			if "axolotl" in q:
				pen("d8607a",0)
				for f in [-1.,1.]: for j in 3: leaf(Vector3(-.45,.58,f*.10),Vector3(.25+.2*j,.7-.3*j,f).normalized(),.26,.3)
		return
	if has_word(q,["bee","bat","chicken","parrot","helper sprite","nightwing","imp","dragon"]) and "beetle" not in q:
		if "bee" in q:
			for j in 6:
				pen("eab02c" if j%2==0 else "2c1c14",23,null,.9)
				ball(Vector3(0,.6,-.30+j*.13),Vector3.ONE*(.44+.18*sin((j+.7)/6.*PI))*Vector3(1,.95,.5))
			pen("2c1c14",0)
			for f in [-1.,1.]: rod(Vector3(f*.08,.78,-.42),Vector3(f*.14,.98,-.56),.014)
			eyes(Vector3(0,.64,-.40),.14,.12)
			pen("e4f0f6",0)
			glass=true
			for f in [-1.,1.]: ball(Vector3(f*.36,.96,.02),Vector3(.58,.03,.32),Vector3(0,f*.4,f*.4))
			return
		var skin={"chic":"f2efe8","parr":"c8281c","bat":"4a382c","help":"5ac8e8","nigh":"4a5a90","imp":"8fa4b8","gloa":"17151b"}.get(q.substr(0,4),"8a8a90")
		pen(skin,23,null,.85)
		ball(Vector3(0,.50,.04),Vector3(.50,.52,.72),Vector3(-.2,0,0))
		ball(Vector3(0,.88,-.28),Vector3(.32,.36,.32))
		rod(Vector3(0,.60,-.18),Vector3(0,.84,-.28),.14,.11)
		for f in [-1.,1.]:
			for j in 4: leaf(Vector3(f*.24,.62-j*.04,-.16+j*.05),Vector3(f*(.25 if "chic" in q else 1.3),-.25,1.).normalized(),.52-j*.05,.34)
		for j in 5: leaf(Vector3(0,.52,.34),Vector3((j-2)*.22,.75,1).normalized(),.42,.32)
		if "chic" in q or "parr" in q:
			pen("e8a02c" if "chic" in q else "3a3a3c",0,null,.4)
			lathe(Vector3(0,.87,-.42),[[.07,0],[.05,.07],[0,.16]],Vector3(-PI/2,0,0),8,Vector3(1,1,.7))
			for f in [-1.,1.]:
				rod(Vector3(f*.12,.28,.0),Vector3(f*.13,.03,-.02),.025)
				for z in [-1.,0.,1.]: rod(Vector3(f*.13,.02,-.02),Vector3(f*.13+z*.07,.015,-.15),.016,.008,6)
			if "chic" in q:
				pen("c81e1e",20)
				for j in 3: ball(Vector3(0,1.06-.01*j,-.34+j*.08),Vector3(.05,.13,.10))
				ball(Vector3(0,.76,-.44),Vector3(.07,.13,.05))
		eyes(Vector3(0,.93,-.41),.095,.065)
		return
	if has_word(q,["spider","silverfish","gloamtick"]):
		pen("2a221e" if "cave" not in q else "123a40",23,null,.8)
		ball(Vector3(0,.42,.38),Vector3(.72,.62,.86))
		ball(Vector3(0,.38,-.14),Vector3(.44,.38,.42))
		ball(Vector3(0,.38,-.44),Vector3(.40,.36,.36))
		for f in [-1.,1.]: for j in 4:
			var a=(j-1.5)*.5
			var kn=Vector3(f*.62*cos(a),.74,sin(a)*.62-.1)
			rod(Vector3(f*.15,.38,-.2+j*.07),kn,.05,.035)
			rod(kn,Vector3(f*1.05*cos(a),.0,sin(a)*1.05-.1),.035,.012)
		pen("c01810",0,null,.05,.7)
		for j in 6: ball(Vector3((j%3-1)*.11,.42+int(j/3)*.09,-.60),Vector3(.07,.07,.05))
		return
	if has_word(q,["slime","magma jelly","sulfur jelly","huddler","wailer"]):
		if "magma" in q: pen("4a1408",19,"ff7a18",.6,.5)
		elif "wailer" in q: pen("f0f0ee",20,null,.8)
		elif "huddl" in q: pen("8f6690",17,null,.5)
		else: pen("72c05c" if "slime" in q else "d3c93d",0,null,.08)
		box(Vector3(0,.62 if "wailer" in q else .5,0),Vector3(.95,.95,.95),Vector3.ZERO,.16)
		if "wailer" in q: for j in 9: rod(Vector3((j%3-1)*.28,.2,(int(j/3)-1)*.28),Vector3((j%3-1)*.3,-.28-.05*(j%4),(int(j/3)-1)*.3),.07,.03)
		eyes(Vector3(0,.66,-.48),.2,.18)
		pen("1c1010",0)
		box(Vector3(0,.36,-.49),Vector3(.26,.06,.03))
		return
	if has_word(q,["settler","player","witch","zombie","skeleton","duner","fizzler","marauder","gloamwalker","colossus","axeman","flamekin","sunken","conjurer","rimebone","trickster","boarkin","blight","deep hulk","giant","mirebone","drybone","trader","gustling","chillbite","barkling"]) and not has_word(q,["horse","nautilus","llama"]): 
		biped(q,i)
		return
	beast(q,i)
func biped(q,i):
	var bone1=has_word(q,["skeleton","rimebone","mirebone","drybone","blight"])
	var skin="b98a6a"
	var cloth="6b4a34"
	for e in [["zombi","5a8a48","2c7a80"],["duner","a08a5c","8a6a3c"],["sunk","4a9a8a","5a7a5c"],["fizz","4fa83a","4fa83a"],["gloam","18161c","18161c"],["iron","d0ccc4","d0ccc4"],["copper","c56c49","c56c49"],["snow","f4f8fa","f4f8fa"],["blight","2a2a2c","2a2a2c"],["skel","dcd8cc","dcd8cc"],["rimebone","b8c4c4","6a7c80"],["mirebone","8f9a7a","6a7a4a"],["flamekin","f2a81c","c8701c"],["gustling","9ab0dd","6a7ec0"],["deep hulk","0f3038","123c46"],["witch","b98a6a","4a2c5c"],["maraud","9aa4a4","3a3f48"],["axem","9aa4a4","2c3038"],["conjurer","9aa4a4","2c2c34"],["trick","9aa4a4","2c4a9a"],["boarkin","e0987c","7a5230"],["trader","b98a6a","2c5aa0"],["barkl","6a5a50","4a3e38"],["chill","c4dcec","8ab0cc"],["giant","5a8a48","2c7a80"]]:
		if e[0] in q:
			skin=e[1]
			cloth=e[2]
	var tall=1.25 if has_word(q,["gloam","colossus","deep hulk"]) and "copper" not in q and "snow" not in q else (.62 if "copper" in q else 1.)
	var wide=(1.7 if has_word(q,["iron","deep hulk"]) else (.62 if bone1 or "gloam" in q else 1.))
	var limb=.075*wide
	var keep=at
	at=at*Transform3D(Basis.from_scale(Vector3(1,tall,1)),Vector3.ZERO)
	var body=func(): pen(cloth,8 if cloth!=skin else 20,null,.85)
	var flesh=func(): pen(skin,20,null,.65)
	if "snow" in q:
		pen("f4f8fa",0,null,.85)
		for e in [[.38,.80],[.98,.62],[1.46,.46]]: ball(Vector3(0,e[0],0),Vector3.ONE*e[1])
		pen("e8751c",0)
		rod(Vector3(0,1.46,-.2),Vector3(0,1.44,-.48),.05,0.)
		eyes(Vector3(0,1.55,-.19),.09,.06)
	elif "fizzler" in q:
		flesh.call()
		k=7
		box(Vector3(0,.72,0),Vector3(.44,.80,.28),Vector3.ZERO,.10)
		box(Vector3(0,1.36,0),Vector3(.54,.54,.54),Vector3.ZERO,.08)
		for x in [-.12,.12]: for z in [-.2,.2]: box(Vector3(x,.17,z),Vector3(.23,.36,.26),Vector3.ZERO,.06)
		pen("0c120a",0)
		for f in [-1.,1.]: box(Vector3(f*.13,1.44,-.27),Vector3(.13,.13,.02))
		box(Vector3(0,1.27,-.27),Vector3(.13,.18,.02))
		for f in [-1.,1.]: box(Vector3(f*.09,1.20,-.27),Vector3(.07,.18,.02))
	else:
		body.call()
		lathe(Vector3.ZERO,[[0,.78],[.17*wide,.79],[.16*wide,.98],[.22*wide,1.30],[.19*wide,1.44],[.07*wide,1.50],[0,1.50]],Vector3.ZERO,18,Vector3(1,1,.60))
		if has_word(q,["settler","witch","conjurer","trickster","trader"]): lathe(Vector3.ZERO,[[.33,.08],[.27,.5],[.18,.98],[0,1.]],Vector3.ZERO,18,Vector3(1,1,.7))
		for f in [-1.,1.]:
			body.call()
			tint(.7)
			rod(Vector3(f*.10*wide,.84,0),Vector3(f*.11*wide,.44,-.02),limb*1.15,limb*.85)
			rod(Vector3(f*.11*wide,.44,-.02),Vector3(f*.11*wide,.08,.01),limb*.85,limb*.65)
			pen("2a2320",20,null,.5)
			ball(Vector3(f*.11*wide,.05,-.05),Vector3(.13*wide,.11,.27))
			body.call()
			var hand=Vector3(f*.30*wide,.76,-.12)
			if "zomb" in q or "duner" in q or "sunk" in q or "giant" in q: hand=Vector3(f*.22,1.30,-.62)
			var elbow=Vector3(f*.28*wide,1.08,-.0).lerp(hand,.25)
			ball(Vector3(f*.22*wide,1.38,0),Vector3.ONE*limb*2.2)
			rod(Vector3(f*.22*wide,1.38,0),elbow,limb,limb*.8)
			flesh.call()
			rod(elbow,hand,limb*.75,limb*.55)
			ball(hand,Vector3(.10,.13,.12)*sqrt(wide))
		flesh.call()
		rod(Vector3(0,1.45,0),Vector3(0,1.60,0),.055*wide)
		ball(Vector3(0,1.70,-.01),Vector3(.26,.33,.29))
		ball(Vector3(0,1.60,-.06),Vector3(.20,.16,.20))
		if bone1:
			pen("16120f",0)
			for f in [-1.,1.]: ball(Vector3(f*.06,1.71,-.13),Vector3(.075,.08,.05))
			box(Vector3(0,1.57,-.15),Vector3(.13,.03,.03))
		else: eyes(Vector3(0,1.72,-.135),.058,.048,"e040e0" if "gloam" in q else ("c01810" if has_word(q,["zomb","deep hulk","iron"]) else "101012"))
		if has_word(q,["settler","witch","marauder","conjurer","axeman","trickster","iron","trader"]):
			flesh.call()
			tint(.9)
			ball(Vector3(0,1.63,-.17),Vector3(.065,.17,.10))
		if "boarkin" in q:
			flesh.call()
			ball(Vector3(0,1.64,-.16),Vector3(.15,.11,.10))
			for f in [-1.,1.]: leaf(Vector3(f*.12,1.76,0),Vector3(f,-.35,0).normalized(),.22,.6)
		if "witch" in q:
			pen("1c1620",8)
			lathe(Vector3(0,1.80,0),[[.0,.0],[.32,.0],[.31,.03],[.15,.05],[.09,.28],[0,.52]],Vector3(.1,0,.1),18)
		elif has_word(q,["player","zomb","sunk"]) and "settl" not in q:
			pen("33231a",23,null,.8)
			lathe(Vector3(0,1.70,.0),[[.143,-.02],[.15,.05],[.12,.13],[0,.18]],Vector3(.15,0,0),16)
		if "flamekin" in q or "gustling" in q:
			pen("f2a81c" if "flamekin" in q else "9ab0dd",19,null,.5,.8)
			for j in 10: rod(Vector3(cos(j*TAU/10)*.42,.3+.12*(j%4),sin(j*TAU/10)*.42),Vector3(cos(j*TAU/10)*.42,.75+.12*(j%4),sin(j*TAU/10)*.42),.045)
	at=keep
func beast(q,i):
	# Anything on four legs: length, height, build, neck, and its own colours.
	var skin="9a7a5a"
	var second="5c4632"
	var tall=.50
	var body=Vector3(.46,.46,.95)
	var neck=.22
	var head=Vector3(.27,.28,.36)
	for e in [["pig","eaa49c","d08078",.30,Vector3(.52,.52,.95),.06,Vector3(.36,.36,.36)],["cow","5c4030","e8e4dc",.58,Vector3(.60,.62,1.20),.14,Vector3(.32,.36,.46)],["toadstool ox","a02420","e8e4dc",.58,Vector3(.60,.62,1.20),.14,Vector3(.32,.36,.46)],["sheep","ece8de","d8c8b4",.44,Vector3(.66,.62,1.0),.14,Vector3(.24,.28,.36)],["horse","7a4c2a","2a1c12",.86,Vector3(.50,.56,1.25),.62,Vector3(.24,.28,.58)],["donkey","7a6a5c","3a302a",.72,Vector3(.46,.50,1.1),.48,Vector3(.24,.28,.52)],["mule","5c3f2a","2a1c12",.78,Vector3(.46,.50,1.15),.52,Vector3(.24,.28,.54)],["wolf","c4c0ba","8a857e",.46,Vector3(.32,.38,.80),.18,Vector3(.25,.25,.36)],["fox","d8722a","f2eee6",.32,Vector3(.28,.30,.72),.14,Vector3(.24,.24,.34)],["cat","c98a4a","f0e4d0",.30,Vector3(.22,.26,.62),.14,Vector3(.22,.21,.23)],["ocelot","d8a848","6b4a24",.34,Vector3(.24,.28,.70),.14,Vector3(.22,.21,.24)],["rabbit","b89a78","efe6da",.16,Vector3(.24,.28,.42),.10,Vector3(.19,.20,.24)],["panda","f0eee8","1c1c1e",.40,Vector3(.72,.70,1.05),.10,Vector3(.50,.46,.44)],["polar","eeece4","d8d4c8",.58,Vector3(.74,.74,1.35),.18,Vector3(.40,.38,.52)],["llama","d8c49a","8a6a44",.74,Vector3(.48,.52,.95),.68,Vector3(.22,.26,.36)],["camel","c89a5c","9a7038",1.0,Vector3(.56,.62,1.30),.70,Vector3(.24,.28,.50)],["goat","dcd8d0","a8a094",.52,Vector3(.44,.50,.90),.26,Vector3(.24,.28,.40)],["tuskbeast","c0705c","6a3a2c",.50,Vector3(.74,.80,1.30),.06,Vector3(.48,.46,.66)],["rotting tusker","c87a6a","5a7a4c",.50,Vector3(.74,.80,1.30),.06,Vector3(.48,.46,.66)],["siege beast","5c5a58","3a3836",.72,Vector3(.95,1.0,1.60),.14,Vector3(.56,.60,.66)],["rootsnout","9a2f24","3f7a4a",.46,Vector3(1.0,.86,1.50),.06,Vector3(.52,.46,.70)],["frog","c8703c","e0b088",.10,Vector3(.44,.30,.50),.04,Vector3(.42,.24,.28)],["lava strutter","8a2c2c","5c2020",.80,Vector3(.72,.62,.72),.0,Vector3(.5,.4,.3)]]:
		if e[0] in q:
			skin=e[1];second=e[2];tall=e[3];body=e[4];neck=e[5];head=e[6]
	if "zombie" in q: skin="5a8a5c"
	elif "skeleton" in q: skin="dcd8cc"
	var mid=tall+body.y*.5
	pen(skin,23,second,.9)
	var wool="sheep" in q
	# chest, belly and rump, each its own muscle
	for e in [[-.27,1.,.46],[.0,.94,.62],[.28,.98,.46]]: ball(Vector3(0,mid+(.02 if e[0]<0. else 0.),e[0]*body.z),Vector3(body.x*e[1],body.y*e[1],body.z*e[2]),Vector3.ZERO,22)
	if wool:
		pen("f0ece2",8,null,.97)
		for j in 60:
			var y=1.-2.*(j+.5)/60.
			var r=sqrt(1.-y*y)
			ball(Vector3(cos(j*2.4)*r*body.x*.46,mid+y*body.y*.46,sin(j*2.4)*r*body.z*.47),Vector3.ONE*.21,Vector3.ZERO,8)
	if "cow" in q or "panda" in q:
		pen(second,23,null,.9)
		for j in 5: ball(Vector3(body.x*.40*(1 if j%2 else -1),mid+.08*sin(j*2.),(-.30+j*.15)*body.z),Vector3(.13,.30,.32)*body.y*1.4)
	if "camel" in q:
		pen(skin,23)
		ball(Vector3(0,mid+body.y*.46,.05),Vector3(.40,.52,.62))
	var nb=Vector3(0,mid+body.y*.22,-body.z*.40)
	var nt=nb+Vector3(0,neck*.90+.06,-neck*.55-.10)
	pen(skin if not wool else second,23,null,.9)
	rod(nb,nt,minf(body.y*.36,.20),minf(head.y*.44,.17),14)
	var hc=nt+Vector3(0,head.y*.12,-head.z*.22)
	ball(hc,Vector3(head.x,head.y,head.z*.72))
	ball(hc+Vector3(0,-head.y*.16,-head.z*.36),Vector3(head.x*.68,head.y*.60,head.z*.62))
	pen("2c1c1a" if "pig" not in q else "c0665e",20,null,.3)
	if "pig" in q or "tusk" in q or "rotting" in q: rod(hc+Vector3(0,-head.y*.12,-head.z*.58),hc+Vector3(0,-head.y*.12,-head.z*.74),head.x*.24,head.x*.26,14)
	else: ball(hc+Vector3(0,-head.y*.08,-head.z*.655),Vector3(head.x*.28,head.y*.18,head.z*.10))
	eyes(hc+Vector3(0,head.y*.13,-head.z*.24),head.x*.38,maxf(.045,head.x*.17))
	var pads=second if has_word(q,["cow","panda","fox","toadstool ox"]) else skin
	for f in [-1.,1.]:
		pen(skin if "panda" not in q else second,23,null,.9)
		var long=.52 if "rabbit" in q else (.30 if has_word(q,["donkey","mule"]) else head.y*.62)
		leaf(hc+Vector3(f*head.x*.34,head.y*.36,head.z*.05),Vector3(f*(.15 if "rabbit" in q else .75),1. if not has_word(q,["cow","sheep","pig","goat"]) else .25,.05).normalized(),long,.42)
		for z in [-1.,1.]:
			var hip=Vector3(f*body.x*.30,tall+body.y*.24,z*body.z*.33)
			var kn=Vector3(f*body.x*.31,tall*.52,z*body.z*.33+(.05 if z>0. else -.02)*tall*2.)
			var foot=Vector3(f*body.x*.31,.05,z*body.z*.34)
			var r=clampf(body.x*.17,.05,.15)
			pen(skin if "panda" not in q else second,23,null,.9)
			rod(hip,kn,r*1.35,r*.8)
			pen(pads,23,null,.9)
			ball(kn,Vector3.ONE*r*1.62)
			rod(kn,foot,r*.78,r*.58)
			pen("2a221e",20,null,.5)
			lathe(Vector3(foot.x,0,foot.z),[[0,0],[r*.95,0],[r*.70,.09],[0,.09]],Vector3.ZERO,12)
	pen(skin if not has_word(q,["horse","donkey","mule"]) else second,23,null,.9)
	var tail=Vector3(0,mid+body.y*.26,body.z*.49)
	if has_word(q,["fox","wolf"]):
		ball(tail+Vector3(0,-.06,.24),Vector3(.18,.18,.58),Vector3(.35,0,0))
		if "fox" in q:
			pen(second,23)
			ball(tail+Vector3(0,-.17,.50),Vector3(.12,.12,.18))
	elif has_word(q,["pig","rabbit","sheep","panda","polar","goat","tuskbeast"]): ball(tail+Vector3(0,0,.03),Vector3.ONE*.12)
	else:
		rod(tail,tail+Vector3(0,-tall*.55,.14),.035,.025)
		if has_word(q,["horse","donkey","mule","cow","camel"]): ball(tail+Vector3(0,-tall*.75,.15),Vector3(.09,tall*.7,.09))
	if has_word(q,["horse","donkey","mule"]):
		pen(second,23)
		for j in 10: leaf(nb.lerp(nt,j/9.)+Vector3(0,.10,.10),Vector3(.8,-.4,.45).normalized(),.26,.4)
	if has_word(q,["cow","goat","toadstool ox","siege beast","tuskbeast","rotting tusker"]):
		pen("e4dcc4",15,"a89a7c",.5)
		for f in [-1.,1.]:
			var h0=hc+Vector3(f*head.x*.34,head.y*.40,.0)
			var h1=h0+Vector3(f*.10,.10,-.02)
			rod(h0,h1,.045,.032)
			rod(h1,h1+Vector3(f*.02,.13,-.06 if "goat" not in q else .12),.032,.0)
	if "toadstool ox" in q:
		for e in [Vector3(-.1,mid+body.y*.46,.2),Vector3(.12,mid+body.y*.45,-.15)]:
			pen("e8dcc4",0)
			rod(e,e+Vector3(0,.13,0),.035)
			pen("b8241c",0,null,.3)
			lathe(e+Vector3(0,.11,0),[[0,0],[.13,0],[.10,.08],[0,.12]])
