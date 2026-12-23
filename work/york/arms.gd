extends RefCounted
# Weapons: how they are built, held, aimed, fired and reloaded. Each class has five real designs and ten fit-outs.
const Kit=preload("res://kit.gd")
# name, barrel length, stock, magazine, furniture, sight
const DESIGNS=[
	[["Glock 17",.114,"","17"],["M1911",.127,"","45"],["SIG P226",.112,"","17"],["Beretta 92",.125,"","92"],["HK USP",.108,"","17"]],
	[["M4A1",.37,"tele","curve"],["AK-47",.415,"wood","banana"],["SCAR-L",.355,"fold","curve"],["G36",.40,"fold","clear"],["HK416",.36,"tele","curve"]],
	[["Remington 870",.46,"wood","pump"],["Mossberg 590",.47,"poly","pump"],["Benelli M4",.47,"tele","tubefed"],["SPAS-12",.50,"fold","pump"],["Winchester 1897",.51,"wood","pump"]],
	[["MP5",.225,"fold","slim"],["UMP45",.20,"fold","box"],["Uzi",.26,"fold","in"],["MP7",.18,"tele","in"],["Vector",.16,"fold","box"]],
	[["SR-25",.51,"tele","box"],["M14",.56,"wood","box"],["Dragunov SVD",.62,"skel","curve"],["HK417",.51,"tele","box"],["Mk 14 EBR",.56,"tele","box"]],
	[["Colt Python",.152,"","wheel"],["S&W Model 29",.165,"","wheel"],["Ruger GP100",.107,"","wheel"],["Colt Peacemaker",.14,"","wheel"],["S&W 686",.152,"","wheel"]],
	[["M16A4",.508,"poly","curve"],["FAMAS",.488,"bull","box"],["AUG",.508,"bull","clear"],["AN-94",.405,"poly","banana"],["Tavor",.46,"bull","curve"]],
	[["M249",.465,"poly","drum"],["PKM",.62,"skel","drum"],["M60",.56,"poly","drum"],["RPK",.59,"wood","banana"],["MG4",.48,"fold","drum"]],
	[["Glock 19",.102,"","17"],["Walther PPK",.083,"","45"],["SIG P365",.079,"","17"],["Makarov PM",.093,"","45"],["HK P30",.098,"","17"]],
	[["M24",.61,"poly","bolt"],["AWM",.69,"thumb","bolt"],["Kar98k",.60,"wood","bolt"],["M82",.74,"skel","box"],["Mosin-Nagant",.73,"wood","bolt"]]]
# What each long gun is aimed with, as on the real ones.
const AIM=[[],
	["tube","leaf","holo","handle","micro"],["bead","bead","ghost","notch","bead"],["drum","micro","hooded","micro","holo"],
	["mil","duplex","pso","acog","bdc"],[],["carry","famas","donut","leaf","prism"],["ghost","leaf","leaf","leaf","holo"],[],
	["mil","hash","post","bdc","pu"]]
const RETICLE={"mil":[0,14.],"hash":[1,11.],"post":[2,17.],"bdc":[3,13.],"pu":[4,19.],"pso":[5,18.],"acog":[6,21.],"duplex":[7,16.],"donut":[8,40.]}
const FIT=["Black","Flat dark earth","Olive","Two-tone","Grey","Desert","Silver","Woodland","Extended","Scoped"]
const SKINS=[["17181a","17181a"],["8d7752","1b1b1c"],["4b5038","1a1b1a"],["75695a","202123"],["5d6063","27292b"],["b39b70","25231f"],["17181a","9a9da1"],["3c4631","2b261e"],["1b1c1e","1b1c1e"],["1d1e20","202224"]]
var town
var parts={}
var body
var stock1
var clear=ShaderMaterial.new()
var slide
var mag
var hands
var lens
var recoil=0.
var recoil_v=0.
var climb=0.
var bloom=0.
var aim=0.
var sway=Vector2.ZERO
var bob=0.
var mark_t=0.
var mark_dead=false
var length=.5
var sight=.06
var scoped=false
var muzzle=Vector3.ZERO
var port=Vector3.ZERO
var mat
var glow=MeshInstance3D.new()
var lamp=OmniLight3D.new()
var pane=ColorRect.new()
var shots=0
var reload_from=1.
var clicked=false
var inside=false
func setup(owner):
	town=owner
	mat=ShaderMaterial.new()
	mat.shader=preload("res://gun.gdshader")
	clear.shader=preload("res://glass.gdshader")
	var q=QuadMesh.new()
	q.size=Vector2.ONE*.34
	q.material=ShaderMaterial.new()
	q.material.shader=preload("res://muzzle.gdshader")
	glow.mesh=q
	glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.light_color=Color(1.,.72,.38)
	lamp.omni_range=11.
	lamp.visible=false
	town.cam.add_child(lamp)
	town.gfx.layer.add_child(pane)
	pane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pane.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pane.material=ShaderMaterial.new()
	pane.material.shader=preload("res://scope.gdshader")
	pane.visible=false
static func title(i):
	var k=int(i/50)
	return DESIGNS[k][int(i/10)%5][0]+"  "+FIT[i%10]
static func size_of(i): return DESIGNS[int(i/50)][int(i/10)%5][1]
func tone(hex): return Color(hex).srgb_to_linear()
# ---- Building ----
var K
var main
var trim
var steel
func B(x,y,z,sx,sy,sz,col,r=.006,rough=.55,metal=0.,turn=Basis.IDENTITY,kind=0.):
	K.soft(Transform3D(turn,Vector3(x,y,z)),Vector3(sx,sy,sz),r,col,rough,metal,kind)
func T(z0,z1,y,r,col,rough=.38,metal=.9,x=0.,r1=-1.): K.tube(Vector3(x,y,z0),Vector3(x,y,z1),r,r if r1<0. else r1,col,rough,metal)
func rail(z0,z1,y,wide=.021):
	B(0,y,(z0+z1)*.5,wide*.72,.006,absf(z1-z0),steel,.001,.5,.4)
	for j in int(absf(z1-z0)/.0105): B(0,y+.0045,maxf(z0,z1)-.004-j*.0105,wide,.0045,.0055,steel,.001,.5,.4)
func ring(z0,z1,y,r_out,r_in,col,rough=.4,metal=.6):
	# An open tube you can see through.
	var ps=PackedVector3Array()
	var ns=PackedVector3Array()
	for j in 28:
		var a=Vector3(cos(TAU*j/28.),sin(TAU*j/28.),0)
		var b=Vector3(cos(TAU*(j+1)/28.),sin(TAU*(j+1)/28.),0)
		var o=Vector3(0,y,0)
		for q in [[a*r_out,b*r_out,1.],[b*r_in,a*r_in,-1.]]:
			var p=[o+q[0]+Vector3(0,0,z0),o+q[1]+Vector3(0,0,z0),o+q[1]+Vector3(0,0,z1),o+q[0]+Vector3(0,0,z1)]
			for i in [0,1,2,0,2,3]:
				ps.append(p[i])
				ns.append(((a if (i in [0,3])==(q[2]>0.) else b))*q[2])
		for z in [z0,z1]:
			var p=[o+a*r_out+Vector3(0,0,z),o+b*r_out+Vector3(0,0,z),o+b*r_in+Vector3(0,0,z),o+a*r_in+Vector3(0,0,z)]
			for i in [0,1,2,0,2,3]:
				ps.append(p[i])
				ns.append(Vector3(0,0,1. if z==maxf(z0,z1) else -1.))
	K.add(ps,ns,col,rough,metal,0.)
func pane_at(z,y,r,kind):
	# A round piece of glass: kind 2 clear with a dot, 3 coated.
	var ps=PackedVector3Array()
	var ns=PackedVector3Array()
	for j in 24:
		for q in [Vector3.ZERO,Vector3(cos(TAU*j/24.),sin(TAU*j/24.),0)*r,Vector3(cos(TAU*(j+1)/24.),sin(TAU*(j+1)/24.),0)*r]:
			ps.append(Vector3(0,y,z)+q)
			ns.append(Vector3(q.x,q.y,r*2.5).normalized())
	K.add(ps,ns,Color.WHITE,.02,0.,kind)
func grip(z,y,h,lean=.30,col=null):
	if col==null: col=main
	var t=Basis(Vector3.RIGHT,-lean)
	B(0,y-h*.5,z+h*.5*sin(lean),.031,h,.049,col,.011,.72,0.,t)
	for j in 7: B(0,y-h*.18-j*h*.10,z+h*(.18+j*.10)*sin(lean)-.0225,.027,.004,.007,col.darkened(.25),.001,.8,0.,t)
	for f in [-1.,1.]: B(f*.0155,y-h*.52,z+h*.52*sin(lean),.003,h*.62,.034,col.darkened(.18),.001,.88,0.,t)
func guard(z,y):
	# Trigger and its guard
	for q in [[0.,-.030,-.034,.007,.004,.050],[0.,-.016,-.059,.007,.030,.004]]: B(q[0],y+q[1],z+q[2],q[3],q[4],q[5],trim,.0015)
	B(0,y-.013,z-.032,.006,.022,.006,steel,.002,.3,.9,Basis(Vector3.RIGHT,.35))
func handgun(d,k,fit):
	var L=d[1]
	var h=.118 if k==0 else .098
	var old=d[3]=="45"
	var wood=tone("5a3420") if old else main
	grip(-.012,.012,h,.27,wood)
	B(0,.004,-.062,.027,.020,.150,main,.004,.62 if not old else .35,0. if not old else .8)
	guard(-.020,.004)
	B(.0165,.006,-.03,.003,.005,.030,steel,.001,.4,.8)
	B(-.0165,.004,-.028,.004,.010,.010,steel,.003,.5,.5)
	if not old: rail(-.080,-.128,-.008,.020)
	# The slide is a part of its own, so it can jump back
	var s=Kit.new()
	var keep=K
	var z1=-L-.022
	B(0,-.018-h*.98+.012,.030,.036,.012,.056,main,.004,.7)
	K=s
	B(0,.033,(z1+.022)*.5,.0265,.031,.022-z1,trim,.0045 if not old else .010,.34,.85)
	for f in [-1.,1.]:
		for j in 7: B(f*.0133,.032,.012-j*.0055,.0012,.022,.0022,trim.darkened(.5),.0004,.5,.6)
	B(.0128,.040,-.052,.0040,.014,.034,tone("6d6f72"),.001,.25,1.)
	T(z1+.004,z1-.004,.033,.0072,tone("55585c"),.25,1.)
	T(z1-.0035,z1-.0045,.033,.0046,Color(.002,.002,.002),1.,0.)
	# Every maker marks its sights in its own way.
	var white=Color(.95,.95,.92)
	var lit=Color(.35,1.,.45)
	var orange=Color(1.,.42,.06)
	var plain=d[0] in ["M1911","Walther PPK","Makarov PM"]
	B(0,.0515,z1+.012,.0034 if not plain else .0024,.0062,.0065 if not plain else .013,trim,.0008)
	if not plain: K.ball(Transform3D(Basis.IDENTITY,Vector3(0,.0525,z1+.0158)),Vector3.ONE*(.0036 if d[0] in ["Glock 19","SIG P365"] else .0030),{"Glock 19":orange,"SIG P365":lit,"HK USP":lit,"HK P30":lit}.get(d[0],white),.4,0.,1.)
	for f in [-1.,1.]:
		B(f*(.0066 if not plain else .0056),.0515 if not plain else .0505,.010,.0068,.0066 if not plain else .0050,.007,trim,.0008)
		if d[0] in ["Beretta 92","HK USP","SIG P365","HK P30"]: K.ball(Transform3D(Basis.IDENTITY,Vector3(f*.0066,.0525,.0138)),Vector3.ONE*.0026,lit if d[0]!="Beretta 92" else white,.4,0.,1.)
		if d[0].begins_with("Glock"): B(f*.0045,.0520,.0138,.0008,.0050,.0008,white,.0002,.4,0.,Basis.IDENTITY,1.)
	if d[0].begins_with("Glock"): B(0,.0494,.0138,.0098,.0008,.0008,white,.0002,.4,0.,Basis.IDENTITY,1.)
	if d[0]=="SIG P226": B(0,.0500,.0138,.0010,.0040,.0008,white,.0002,.4,0.,Basis.IDENTITY,1.)
	parts.slide=s
	K=Kit.new()
	B(0,.012-h*.55,-.012+h*.28*sin(.27)+.012,.022,h*.92,.034,steel,.003,.4,.8,Basis(Vector3.RIGHT,-.27))
	parts.mag=K
	K=keep
	sight=.0530
	port=Vector3(.02,.045,-.05)
	muzzle=Vector3(0,.033,z1-.01)
	if fit==8:
		T(z1-.005,z1-.155,.033,.0165,steel,.5,.5)
		muzzle.z=z1-.165
	parts.left=[Vector3(-.018,-.045,-.020),false]
func revolver(d,fit):
	var L=d[1]
	var shine=tone("8d9094") if fit in [6,4] else trim
	var rough=.20 if fit==6 else .30
	grip(.004,-.002,.105,.42,tone("4a2817") if fit!=2 else main)
	B(0,.016,-.052,.022,.050,.092,shine,.005,rough,.95)
	guard(-.022,-.004)
	# Cylinder with six chambers
	var c=Kit.new()
	var keep=K
	K=c
	T(-.030,-.074,.020,.0215,shine,rough,.95)
	for j in 6:
		var a=TAU*j/6.
		var p=Vector3(cos(a)*.0136,.020+sin(a)*.0136,0)
		K.tube(p+Vector3(0,0,-.0735),p+Vector3(0,0,-.0745),.0062,.0062,Color(.003,.003,.003),1.,0.)
		var b=a+PI/6.
		K.tube(Vector3(cos(b)*.0222,.020+sin(b)*.0222,-.045),Vector3(cos(b)*.0222,.020+sin(b)*.0222,-.0745),.0036,.0036,shine.darkened(.7),.5,.9)
	parts.slide=c
	K=keep
	T(-.074,-.074-L,.030,.0088,shine,rough,.95)
	B(0,.0405,-.074-L*.5,.008,.007,L,shine,.002,rough,.95)
	B(0,.0165,-.074-L*.5,.014,.012,L*.92,shine,.005,rough,.95)
	T(-.0745-L,-.0755-L,.030,.0052,Color(.002,.002,.002),1.,0.)
	B(0,.0485,-.074-L+.012,.0032,.012,.020,shine,.001)
	K.ball(Transform3D(Basis.IDENTITY,Vector3(0,.0525,-.074-L+.0225)),Vector3.ONE*.0034,{"S&W Model 29":Color(1.,.18,.05),"Ruger GP100":Color(.35,1.,.45),"S&W 686":Color(1.,.42,.06)}.get(d[0],tone("9a9da1")),.4,0.,1. if d[0] in ["S&W Model 29","Ruger GP100","S&W 686"] else 0.)
	for f in [-1.,1.]: B(f*.0062,.0480,-.012,.0060,.0070,.007,shine,.001)
	B(0,.038,.006,.008,.020,.012,shine,.003,.3,.9,Basis(Vector3.RIGHT,-.5))
	sight=.0505
	muzzle=Vector3(0,.030,-.09-L)
	port=Vector3.INF
	parts.left=[Vector3(-.018,-.045,-.018),false]
func stock(kind,z,wood):
	var y=.004
	match kind:
		"tele":
			T(z,z+.165,.010,.0135,steel,.45,.7)
			B(0,-.004,z+.135,.030,.052,.105,main,.010,.7)
			B(0,-.030,z+.150,.024,.040,.070,main,.008,.72,0.,Basis(Vector3.RIGHT,-.35))
			B(0,-.014,z+.192,.032,.108,.014,tone("141414"),.006,.9)
		"wood","poly":
			var col=wood if kind=="wood" else main
			B(0,-.012,z+.055,.032,.044,.13,col,.014,.5 if kind=="wood" else .7,0.,Basis(Vector3.RIGHT,.16))
			B(0,-.040,z+.180,.036,.084,.165,col,.016,.5 if kind=="wood" else .7,0.,Basis(Vector3.RIGHT,.10))
			B(0,-.048,z+.268,.037,.122,.018,tone("161412"),.007,.9)
		"fold":
			for q in [.012,-.052]: B(0,q*.7,z+.10,.012,.012,.20,steel,.004,.5,.6,Basis(Vector3.RIGHT,.05 if q>0 else .14))
			B(0,-.026,z+.200,.028,.110,.018,tone("161616"),.007,.88)
			B(0,.006,z+.10,.026,.020,.11,main,.008,.75)
		"skel":
			B(0,.0,z+.11,.026,.022,.22,main,.008,.6)
			B(0,-.056,z+.12,.022,.016,.20,main,.006,.6,0.,Basis(Vector3.RIGHT,.22))
			B(0,-.036,z+.225,.032,.118,.022,tone("161616"),.008,.9)
			B(0,.022,z+.13,.030,.022,.09,main,.010,.75)
		"thumb":
			B(0,-.010,z+.13,.044,.052,.27,main,.014,.72)
			B(0,-.058,z+.20,.040,.056,.13,main,.014,.72)
			B(0,.024,z+.16,.034,.020,.12,main,.009,.75)
			B(0,-.034,z+.270,.042,.122,.018,tone("141414"),.007,.9)
		"bull":
			B(0,-.012,z+.10,.044,.080,.25,main,.018,.68)
			B(0,-.050,z+.19,.040,.050,.07,main,.012,.68)
			B(0,-.026,z+.225,.042,.128,.014,tone("141414"),.006,.9)
func magazine(kind,z,fit):
	var keep=K
	K=Kit.new()
	var long=1.32 if fit==8 else 1.
	match kind:
		"curve","banana","clear","slim":
			var bend={"curve":.085,"banana":.17,"clear":.10,"slim":.075}[kind]
			var wide=.0225 if kind!="slim" else .018
			var deep={"slim":.034}.get(kind,.060)
			var a=.05
			var p=Vector3(0,-.020,z)
			for j in int(7*long):
				var q=Basis(Vector3.RIGHT,a)
				K.soft(Transform3D(q,p),Vector3(wide,.030,deep),.004,tone("2b2d2f") if kind!="clear" else tone("30302a"),.45,.55 if kind in ["curve","banana","slim"] else 0.)
				if j%2==0: for f in [-1.,1.]: K.soft(Transform3D(q,p+q*Vector3(f*wide*.5,0,-deep*.12)),Vector3(.0015,.026,deep*.5),.0005,tone("1c1d1f"),.5,.4)
				p+=q*Vector3(0,-.0235,0)
				a+=bend*.95
		"box": K.soft(Transform3D(Basis(Vector3.RIGHT,.08),Vector3(0,-.062*long,z)),Vector3(.026,.105*long,.076),.005,tone("26282a"),.45,.5)
		"in": K.soft(Transform3D(Basis(Vector3.RIGHT,-.06),Vector3(0,-.150,-.004)),Vector3(.022,.090*long,.036),.004,tone("26282a"),.45,.5)
		"drum":
			K.soft(Transform3D(Basis.IDENTITY,Vector3(-.012,-.082,z+.012)),Vector3(.082,.118,.115),.014,tone("4b4e36"),.8,0.)
			K.soft(Transform3D(Basis.IDENTITY,Vector3(-.012,-.024,z+.012)),Vector3(.076,.010,.105),.004,tone("2b2d22"),.6,.2)
			for j in 9:
				# The belt runs up into the feed tray
				var a=j/8.
				var p=Vector3(-.052+.030*a,-.018+.036*sin(a*PI*.5),z-.004)
				K.tube(p+Vector3(0,0,.022),p-Vector3(0,0,.012),.0052,.0052,tone("b48a3c"),.25,1.)
				K.tube(p-Vector3(0,0,.012),p-Vector3(0,0,.028),.0045,.0012,tone("a5622f"),.3,1.)
	parts.mag=K
	K=keep
func scope(z,kind):
	# Every telescope has its own tube, bells and turrets.
	var y=.092
	var big={"hash":1.18,"bdc":1.12,"pu":.80,"post":.82,"pso":.92,"duplex":.94}.get(kind,1.)
	if kind in ["acog","donut"]:
		# Short and squat: one block with a wide eye.
		y=.080
		B(0,.057,z,.028,.022,.120,trim,.003,.5,.4)
		ring(z-.075,z+.066,y,.0215,.0180,trim,.45,.4)
		ring(z-.092,z-.070,y,.0255,.0215,trim,.45,.4)
		ring(z+.060,z+.082,y,.0235,.0190,tone("0c0c0d"),.8,.0)
		if kind=="acog":
			# The red fibre that lights the reticle
			K.tube(Vector3(0,y+.0225,z-.055),Vector3(0,y+.0225,z+.030),.0032,.0032,Color(1.,.10,.04),.2,0.,1.)
		B(0,y+.026,z+.046,.020,.010,.016,trim,.002)
		pane_at(z-.086,y,.0220,3.)
		pane_at(z+.074,y,.0192,3.)
	else:
		var brass=kind in ["pu","post"]
		var tube=trim if not brass else tone("17181b")
		for q in [-.045,.045]:
			B(0,.062,z+q,.024,.022,.014,steel,.003,.4,.7)
			ring(z+q-.007,z+q+.007,y,.0205,.0170,steel,.4,.7)
			if not brass: for f in [-1.,1.]: K.ball(Transform3D(Basis.IDENTITY,Vector3(f*.021,y,z+q)),Vector3.ONE*.007,tone("8a8d91"),.25,1.)
		var l=.105*big
		ring(z-l,z+l,y,.0172,.0150,tube,.42,.5)
		ring(z-l-.075*big,z-l,y,.0275*big if not brass else .0205,.0245*big if not brass else .0180,tube,.42,.5)
		ring(z+l,z+l+.053,y,.0225 if not brass else .0195,.0190 if not brass else .0168,tube,.42,.5)
		if kind=="pso": ring(z+l+.050,z+l+.085,y,.0245,.0195,tone("0c0c0d"),.85,0.)
		T(z-.020,z+.020,y,.0205,tube,.42,.5)
		var knob=.0125 if kind in ["mil","hash","bdc"] else .0095
		var up=.040 if kind in ["mil","hash"] else .032
		K.tube(Vector3(0,y,z),Vector3(0,y+up,z),knob,knob,tube,.5,.4)
		K.tube(Vector3(0,y,z),Vector3(up,y,z),knob,knob,tube,.5,.4)
		if kind in ["mil","hash","bdc"]:
			for j in 12: B(cos(j*TAU/12)*knob,y+up-.008,z+sin(j*TAU/12)*knob,.0022,.012,.0022,steel,.0004,.6,.3)
			K.tube(Vector3(-.030,y,z),Vector3(0,y,z),.0115,.0115,tube,.5,.4)
		pane_at(z-l-.069*big,y,.0250*big if not brass else .0178,3.)
		pane_at(z+l+.045,y,.0195 if not brass else .0166,3.)
	sight=y
	scoped=true
	parts.power=RETICLE[kind][1]
	parts.reticle=RETICLE[kind][0]
func window(x0,x1,y0,y1,z,style):
	var g=Kit.new()
	g.quad(Vector3(x0,y0,z),Vector3(x1,y0,z),Vector3(x1,y1,z),Vector3(x0,y1,z),Vector3(0,0,1),Color.WHITE,.02,0.,0.)
	parts.glass=g
	parts.dot=style
func reflex(z,y,kind="micro"):
	# Sights with a window and a lit mark; the frame differs from maker to maker.
	match kind:
		"holo":
			# A wide, square window in a hood, on a long box.
			B(0,y+.010,z+.004,.036,.020,.078,trim,.004,.55,.3)
			for f in [-1.,1.]:
				B(f*.0215,y+.034,z-.020,.0036,.036,.034,trim,.001,.5,.4)
				K.ball(Transform3D(Basis.IDENTITY,Vector3(f*.010,y+.010,z+.044)),Vector3.ONE*.008,tone("0a0a0b"),.8,0.)
			B(0,y+.0535,z-.020,.047,.0036,.036,trim,.001,.5,.4)
			window(-.0197,.0197,y+.020,y+.0518,z-.020,1)
			sight=y+.0360
		"tube":
			# A long round tube with the battery on its side.
			for q in [-.010,.018]: ring(z+q-.006,z+q+.006,y+.030,.0225,.0190,steel,.4,.7)
			B(0,y+.006,z+.004,.022,.016,.034,steel,.003,.45,.6)
			ring(z-.052,z+.052,y+.030,.0205,.0178,trim,.45,.4)
			ring(z-.060,z-.050,y+.030,.0218,.0178,tone("0c0c0d"),.8,0.)
			K.tube(Vector3(.016,y+.030,z-.012),Vector3(.034,y+.030,z-.012),.0105,.0105,trim,.5,.4)
			K.tube(Vector3(.0,y+.048,z-.012),Vector3(0,y+.057,z-.012),.0060,.0060,trim,.5,.4)
			window(-.0175,.0175,y+.0125,y+.0475,z-.040,0)
			sight=y+.030
		"prism":
			# An open lens on a low arm, with a triangle.
			B(0,y+.005,z+.006,.028,.010,.060,trim,.003,.5,.4)
			ring(z-.020,z-.015,y+.032,.0225,.0195,trim,.5,.4)
			B(0,y+.052,z-.017,.010,.006,.010,trim,.002,.5,.4)
			window(-.0192,.0192,y+.0130,y+.0510,z-.0175,2)
			sight=y+.032
		_:
			# A tiny tube on a raised mount.
			B(0,y+.007,z,.022,.014,.032,steel,.002,.45,.5)
			ring(z-.018,z+.018,y+.029,.0172,.0147,trim,.45,.4)
			K.tube(Vector3(.013,y+.029,z),Vector3(.023,y+.029,z),.0085,.0085,trim,.5,.4)
			K.tube(Vector3(0,y+.043,z),Vector3(0,y+.050,z),.0050,.0050,trim,.5,.4)
			window(-.0145,.0145,y+.0145,y+.0435,z-.012,0)
			sight=y+.029
func irons(z0,z1,y,kind="leaf"):
	# Notch, peep, bead or drum: z0 is near the eye, z1 at the muzzle.
	var post=func(h,wide=.0030): B(0,h-.011,z1,wide,.024,.0045,steel,.0007,.5,.6)
	var ears=func(h,lean): for f in [-1.,1.]: B(f*.0100,h-.003,z1,.0022,.026,.008,steel,.001,.5,.6,Basis(Vector3.BACK,-f*lean))
	match kind:
		"bead":
			# Shotguns: no rear sight at all, a brass bead over a grooved rib.
			B(0,y+.003,(z0+z1)*.5-.02,.0085,.005,absf(z1-z0)-.05,steel,.001,.6,.4)
			for j in 12: B(0,y+.0058,lerpf(z0-.05,z1+.02,j/11.),.0086,.0010,.004,tone("0b0b0c"),.0003,.9,0.)
			K.ball(Transform3D(Basis.IDENTITY,Vector3(0,y+.0100,z1+.004)),Vector3.ONE*.0062,tone("d8a840"),.2,1.)
			sight=y+.0135
		"ghost":
			# A big thin ring close to the eye.
			sight=y+.0300
			B(0,y+.004,z0,.022,.012,.020,steel,.002,.5,.6)
			B(0,y+.012,z0,.006,.012,.006,steel,.001,.5,.6)
			ring(z0-.0025,z0+.0025,sight,.0108,.0084,steel,.5,.6)
			post.call(sight)
			ears.call(sight,.10)
		"drum":
			# The turning drum and hooded post of the German guns.
			sight=y+.0300
			B(0,y+.004,z0,.020,.012,.018,steel,.002,.5,.6)
			ring(z0-.006,z0+.006,sight,.0125,.0052,steel,.45,.7)
			K.tube(Vector3(-.013,sight-.012,z0),Vector3(.013,sight-.012,z0),.0080,.0080,steel,.45,.7)
			ring(z1-.007,z1+.007,sight,.0125,.0104,steel,.45,.7)
			B(0,(y+sight-.012)*.5,z1,.008,sight-.012-y+.006,.010,steel,.001,.5,.6)
			B(0,sight-.0055,z1,.0026,.011,.0040,steel,.0006,.5,.6)
		"hooded":
			sight=y+.0240
			B(0,y+.004,z0,.020,.010,.014,steel,.001,.5,.6)
			for f in [-1.,1.]:
				B(f*.0130,sight-.004,z0,.0026,.030,.014,steel,.001,.5,.6)
				B(f*.0130,sight-.004,z1,.0026,.030,.014,steel,.001,.5,.6)
			ring(z0-.0012,z0+.0012,sight,.0098,.0036,steel,.5,.6)
			post.call(sight)
		"notch":
			sight=y+.0170
			for f in [-1.,1.]: B(f*.0075,y+.010,z0,.0090,.016,.004,steel,.001,.5,.6)
			B(0,y+.004,z0,.024,.008,.006,steel,.001,.5,.6)
			B(0,y+.006,z1,.0070,.018,.022,steel,.001,.5,.6)
			K.ball(Transform3D(Basis.IDENTITY,Vector3(0,sight-.002,z1+.0115)),Vector3.ONE*.0042,Color(1.,.35,.05),.3,0.,1.)
		"carry":
			# The carrying handle with its peep, and the tall front tower.
			sight=y+.0560
			B(0,y+.040,z0-.070,.017,.010,.150,trim,.004,.55,.4)
			for q in [.0,-.140]: B(0,y+.018,z0+q,.017,.040,.020,trim,.004,.55,.4,Basis(Vector3.RIGHT,.3 if q<0. else -.1))
			for f in [-1.,1.]: B(f*.0115,sight-.002,z0+.002,.0030,.024,.022,steel,.001,.5,.6)
			ring(z0-.0012,z0+.0012,sight,.0085,.0030,steel,.5,.6)
			for f in [-1.,1.]: B(0,(y+sight)*.5-.010,z1+f*.014,.0085,sight-y-.006,.0070,steel,.001,.5,.6,Basis(Vector3.RIGHT,f*.42))
			B(0,sight-.012,z1,.011,.006,.016,steel,.001,.5,.6)
			post.call(sight,.0026)
			ears.call(sight,.0)
		_:
			# A sliding leaf with a narrow notch, and a post between two horns.
			sight=y+.0200
			B(0,y+.003,z0-.020,.014,.008,.056,steel,.002,.5,.6)
			B(0,y+.010,z0-.018,.011,.004,.050,steel,.001,.5,.6,Basis(Vector3.RIGHT,-.05))
			B(0,sight-.0080,z0+.004,.0190,.0105,.0050,steel,.001,.5,.6)
			for f in [-1.,1.]: B(f*.0058,sight-.0012,z0+.004,.0075,.0040,.0050,steel,.0008,.5,.6)
			B(0,y+.004,z1,.013,.014,.016,steel,.001,.5,.6)
			post.call(sight,.0028)
			ring(z1-.004,z1+.004,sight-.002,.0125,.0106,steel,.5,.6)
func housing(z,y,kind):
	# Sights that are built into the gun itself.
	if kind=="handle":
		B(0,y+.042,z-.050,.030,.030,.120,main,.006,.6)
		for q in [.0,-.17]: B(0,y+.014,z+q,.018,.042,.026,main,.005,.6)
		B(0,y+.030,z-.140,.020,.012,.120,main,.004,.6)
		ring(z+.006,z+.022,y+.062,.0190,.0158,tone("0c0c0d"),.7,0.)
		ring(z-.030,z+.008,y+.062,.0178,.0158,main,.6,0.)
		window(-.0155,.0155,y+.0465,y+.0775,z-.010,3)
		sight=y+.062
	else:
		# The long handle of the FAMAS, looked along between its two walls.
		for f in [-1.,1.]:
			B(f*.0115,y+.050,z-.090,.0040,.018,.230,main,.002,.6)
			for q in [.01,-.19]: B(f*.0115,y+.020,z+q,.0050,.050,.020,main,.002,.6)
		B(0,y+.040,z-.090,.024,.005,.230,main,.002,.6)
		ring(z+.010,z+.013,y+.056,.0085,.0032,steel,.5,.6)
		B(0,y+.049,z-.190,.0026,.014,.004,steel,.0005,.5,.6)
		sight=y+.056
func long_gun(d,k,model,fit):
	var L=d[1]
	var bull=d[2]=="bull"
	var wood=tone(["5b3318","6d4120","4d2b16","63391c","54301a"][model])
	var old=d[2]=="wood" or d[0] in ["RPK","AN-94"]
	var front=-.215 if k in [1,4,6] else (-.165 if k==3 else -.225)
	if bull: front=-.13
	var y=.022
	# Receiver
	B(0,.018,front*.5+.012,.034,.046,-front+.046,trim,.006,.42,.7)
	B(0,-.010,front*.5+.004,.028,.026,-front+.010,main if not old else trim,.004,.55,.25)
	for q in [[.0175,.006,-.030],[.0175,.002,-.112],[-.0175,.006,-.052]]: K.tube(Vector3(q[0]*.9,q[1],q[2]),Vector3(q[0]*1.12,q[1],q[2]),.0036,.0036,steel,.3,.9)
	B(.0178,.022,front*.62,.0022,.017,.055,tone("4d4f52"),.0006,.25,1.)
	B(-.0178,.000,-.018,.004,.006,.022,steel,.001,.4,.8)
	port=Vector3(.024,.024,front*.62)
	if k==9 or d[3]=="bolt":
		var keep=K
		K=Kit.new()
		T(-.010,-.075,.030,.0085,tone("8a8d91"),.2,1.)
		K.tube(Vector3(.006,.028,-.018),Vector3(.046,.004,-.012),.0046,.0040,tone("55585c"),.3,1.)
		K.ball(Transform3D(Basis.IDENTITY,Vector3(.050,.001,-.011)),Vector3.ONE*.018,tone("202224"),.35,.6)
		parts.slide=K
		K=keep
	else:
		var keep=K
		K=Kit.new()
		B(.020,.030,front*.62+.004,.004,.010,.050,tone("7d8084"),.001,.2,1.)
		K.tube(Vector3(.016,.030,front*.62-.020),Vector3(.036,.030,front*.62-.020),.0042,.0042,tone("2c2e30"),.4,.8)
		parts.slide=K
		K=keep
	if d[2]!="thumb" and not (d[2]=="wood" and k in [2,4,9]): grip(-.002 if not bull else -.085,-.012,.092,.33,main if d[2]!="wood" else wood)
	guard(-.018 if not bull else -.10,-.014)
	var rest=K
	K=Kit.new()
	stock(d[2],.024,wood)
	parts.stock=K
	K=rest
	# Barrel, fore-end, gas system
	var end=front-L*.78
	T(front,end,y,.0092 if k!=7 else .0110,trim,.36,.92)
	var fore=front-L*(.36 if k!=9 else .30)
	var g=main if not old else wood
	if k==2:
		T(front,front-L*.70,.000,.0110,trim,.4,.85)
		var keep=K
		if d[3]=="pump": K=Kit.new()
		B(0,.000,front-L*.36,.040,.038,.150,g,.014,.55 if old else .72)
		for j in 9: B(0,.000,front-L*.36+.060-j*.015,.0415,.030,.004,g.darkened(.35),.002,.8)
		if d[3]=="pump":
			parts.slide=K
			K=keep
	elif k in [4,9] and d[2] in ["wood","poly","thumb"]:
		B(0,-.004,(front+fore)*.5-.01,.036,.036,front-fore+.09,g,.014,.5 if old else .72)
	else:
		B(0,.012 if not bull else .006,(front+fore)*.5,.041,.046,front-fore,g,.012 if old else .006,.5 if old else .6)
		if not old:
			for f in [-1.,1.]:
				for j in int((front-fore)/.028): B(f*.0208,.012,front-.018-j*.028,.0014,.014,.016,tone("050505"),.0005,.95)
	var gas=fore-.018
	if k in [1,3,4,6,7] and not bull:
		B(0,y+.010,gas,.016,.030,.018,trim,.003,.4,.8)
		if old: T(front,gas,y+.026,.0068,trim,.4,.8)
	# Muzzle
	T(end+.002,end-.040,y,.0128 if k!=9 else .0165,steel,.4,.85)
	for j in 4: B(0,y,end-.010-j*.0075,.0270 if k!=9 else .034,.0050,.0034,tone("060606"),.0005,.9)
	T(end-.0395,end-.0410,y,.0062,Color(.002,.002,.002),1.,0.)
	muzzle=Vector3(0,y,end-.05)
	if fit==8 and k!=2:
		T(end-.030,end-.215,y,.0200,steel,.55,.4)
		muzzle.z=end-.22
	var top=.044
	if not old or k in [4,9]: rail(.018,front if k!=9 else -.13,top)
	if d[3] in ["curve","banana","clear","slim","box","in","drum"]: magazine(d[3],front*.80 if not bull else .085,fit)
	var kind=AIM[k][model]
	if k in [4,9]: scope(-.085,kind)
	elif fit==9: scope(-.085,["","acog","duplex","acog","","","acog","bdc"][k])
	elif kind=="donut": scope(-.050,kind)
	elif kind in ["holo","tube","micro","prism"]: reflex(-.070,top+.004,kind)
	elif kind in ["handle","famas"]: housing(-.020,top,kind)
	else: irons(-.02,end+.03 if k==2 else gas,top-.002,kind)
	if k==7 or k==9:
		for f in [-1.,1.]:
			K.tube(Vector3(f*.010,-.006,fore-.03),Vector3(f*.050,-.014,fore+.150),.0056,.0050,steel,.4,.8)
			B(f*.052,-.015,fore+.156,.012,.010,.020,tone("141414"),.003,.9)
	if fit in [3,5,7] and k in [1,3,6]:
		B(0,-.052,front-.055,.024,.075,.028,main,.009,.75,0.,Basis(Vector3.RIGHT,.08))
		parts.left=[Vector3(-.004,-.055,front-.050),true]
	else: parts.left=[Vector3(0,-.012 if k!=2 else -.016,lerpf(front,fore,.55) if k!=2 else front-L*.36),false]
	if fit in [4,7]:
		# Torch on the side
		T(front-.02,front-.085,.012,.0105,steel,.4,.7,.034)
		K.tube(Vector3(.034,.012,front-.0852),Vector3(.034,.012,front-.0856),.0085,.0085,Color(.8,.85,.9),.1,1.)
func hand(at,left,skin,sleeve,glove):
	# A closed hand round a grip, with its forearm.
	var f=-1. if left else 1.
	var pose=parts.get("wrap","grip")
	var col=glove if glove!=null else skin
	var rough=.62 if glove==null else .85
	var hue=2. if glove==null else 4.
	if pose=="grip":
		B(at.x+f*.020,at.y-.004,at.z+.010,.021,.074,.058,col,.010,rough,0.,Basis(Vector3.RIGHT,-.30),hue)
		for j in 4:
			if j==0 and not left:
				# Trigger finger along the guard
				K.tube(Vector3(at.x+f*.021,at.y+.026,at.z-.012),Vector3(at.x+f*.013,at.y+.024,at.z-.044),.0086,.0078,col,rough,0.,hue)
				K.ball(Transform3D(Basis.IDENTITY,Vector3(at.x+f*.013,at.y+.024,at.z-.044)),Vector3.ONE*.0158,col,rough,0.,hue)
				K.tube(Vector3(at.x+f*.013,at.y+.024,at.z-.044),Vector3(at.x-f*.002,at.y+.022,at.z-.050),.0078,.0068,col,rough,0.,hue)
				continue
			var y=at.y+.022-j*.0200
			var z=at.z-.024+j*.0062
			K.tube(Vector3(at.x+f*.023,y,z+.018),Vector3(at.x+f*.012,y,z-.012),.0096,.0090,col,rough,0.,hue)
			K.ball(Transform3D(Basis.IDENTITY,Vector3(at.x+f*.012,y,z-.012)),Vector3.ONE*.0184,col,rough,0.,hue)
			K.tube(Vector3(at.x+f*.012,y,z-.012),Vector3(at.x-f*.017,y-.001,z-.008),.0090,.0080,col,rough,0.,hue)
			K.ball(Transform3D(Basis.IDENTITY,Vector3(at.x-f*.017,y-.001,z-.008)),Vector3.ONE*.0162,col,rough,0.,hue)
		K.tube(Vector3(at.x+f*.012,at.y+.030,at.z+.026),Vector3(at.x-f*.018,at.y+.034,at.z-.006),.0108,.0092,col,rough,0.,hue)
		K.ball(Transform3D(Basis.IDENTITY,Vector3(at.x-f*.018,at.y+.034,at.z-.006)),Vector3.ONE*.0186,col,rough,0.,hue)
	else:
		# Palm up, under the fore-end
		B(at.x,at.y-.030,at.z,.058,.022,.078,col,.010,rough)
		for j in 4:
			var z=at.z-.030+j*.0195
			K.tube(Vector3(at.x+.022,at.y-.028,z),Vector3(at.x+.030,at.y-.004,z),.0094,.0088,col,rough,0.,hue)
			K.ball(Transform3D(Basis.IDENTITY,Vector3(at.x+.030,at.y-.004,z)),Vector3.ONE*.0180,col,rough,0.,hue)
			K.tube(Vector3(at.x+.030,at.y-.004,z),Vector3(at.x+.022,at.y+.014,z),.0088,.0074,col,rough,0.,hue)
			K.ball(Transform3D(Basis.IDENTITY,Vector3(at.x+.022,at.y+.014,z)),Vector3.ONE*.0150,col,rough,0.,hue)
		K.tube(Vector3(at.x-.024,at.y-.026,at.z+.020),Vector3(at.x-.030,at.y+.006,at.z-.008),.0110,.0086,col,rough,0.,hue)
		K.ball(Transform3D(Basis.IDENTITY,Vector3(at.x-.030,at.y+.006,at.z-.008)),Vector3.ONE*.0174,col,rough,0.,hue)
	var wrist=Vector3(at.x+f*.018,at.y-.040,at.z+.052) if pose=="grip" else Vector3(at.x-.004,at.y-.040,at.z+.044)
	var elbow=wrist+(Vector3(f*.085,-.17,.27) if not left else Vector3(-.13,-.17,.24))
	var cuff=wrist.lerp(elbow,.20)
	K.ball(Transform3D(Basis.IDENTITY,wrist),Vector3.ONE*.052,col,rough,0.,hue)
	K.tube(wrist,cuff,.0245,.0275,skin,.62,0.,2.)
	K.tube(cuff,cuff.lerp(elbow,.06),.0385,.0370,sleeve,.92,0.,4.)
	K.tube(cuff.lerp(elbow,.05),elbow,.0360,.0520,sleeve,.92,0.,4.)
func make(i,with_hands):
	# Returns the finished pieces of weapon i.
	Kit.prepare()
	parts={}
	scoped=false
	var k=int(i/50)
	var model=int(i/10)%5
	var fit=i%10
	var d=DESIGNS[k][model]
	main=tone(SKINS[fit][0])
	trim=tone(SKINS[fit][1])
	steel=tone("1a1b1d")
	K=Kit.new()
	if k in [0,8]: handgun(d,k,fit)
	elif k==5: revolver(d,fit)
	else: long_gun(d,k,model,fit)
	parts.body=K
	if with_hands:
		var look=town.avatar.options()
		var skin=tone(town.People.SKIN[look.skin])
		var sleeve=tone(look.top) if look.cut!=0 else null
		var gloves=tone(look.get("gloves","1b1c1e")) if look.get("gloves","1b1c1e")!="" else null
		K=Kit.new()
		parts.wrap="grip"
		var bull=d[2]=="bull"
		hand(Vector3(0,-.048,-.004 if not bull else -.088),false,skin,sleeve if sleeve!=null else skin,gloves)
		parts.right=K
		K=Kit.new()
		parts.wrap="grip" if k in [0,5,8] or parts.left[1] else "under"
		hand(parts.left[0],true,skin,sleeve if sleeve!=null else skin,gloves)
		parts.other=K
	return parts
func body_for(root,i):
	# Preview for the Weapons page
	var p=make(i,false)
	for key in ["body","slide","mag","stock"]:
		if not p.has(key): continue
		var m=MeshInstance3D.new()
		m.mesh=p[key].mesh(mat)
		root.add_child(m)
func hold(i):
	for n in town.hand.get_children():
		if n!=glow: n.free()
	slide=null
	mag=null
	hands=null
	if glow.get_parent()!=null: glow.get_parent().remove_child(glow)
	if i<0: return
	var p=make(i,true)
	var add=func(key):
		var m=MeshInstance3D.new()
		m.mesh=p[key].mesh(mat)
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		town.hand.add_child(m)
		return m
	body=add.call("body")
	stock1=add.call("stock") if p.has("stock") else null
	if p.has("glass"):
		add.call("glass").mesh.surface_set_material(0,clear)
		clear.set_shader_parameter("mark",p.get("dot",0))
	pane.material.set_shader_parameter("kind",p.get("reticle",0))
	if p.has("slide"): slide=add.call("slide")
	if p.has("mag"): mag=add.call("mag")
	add.call("right")
	hands=add.call("other")
	town.hand.add_child(glow)
	glow.position=muzzle
	glow.visible=false
	length=-muzzle.z
	recoil=0.
	shots=0
	bloom=0.
# ---- Firing ----
const KICK=[.030,.017,.075,.012,.040,.062,.019,.021,.026,.095]
const HURT=[26.,30.,11.,20.,58.,48.,28.,34.,22.,120.]
func fire():
	var k=int(town.gun/50)
	var act=town.action1
	shots+=1
	act.play("gun%d"%k,null,-3. if town.gun%10!=8 or k==2 else -15.,randf_range(.97,1.03)*(1. if town.gun%10!=8 else 1.25))
	recoil_v+=KICK[k]*24.*(.75 if aim>.6 else 1.)
	climb+=KICK[k]*(.55 if aim>.6 else .8)
	town.yaw+=randf_range(-1,1)*KICK[k]*.10
	bloom=minf(1.,bloom+[.35,.20,.8,.16,.5,.6,.2,.22,.35,1.][k])
	glow.visible=town.gun%10!=8 or k==2
	glow.rotation.z=randf()*TAU
	glow.scale=Vector3.ONE*randf_range(.7,1.15)*[.55,.95,1.35,.7,1.15,1.,.95,1.2,.5,1.7][k]
	lamp.visible=glow.visible
	lamp.position=Vector3(.1,-.05,-.9)
	lamp.light_energy=5.
	var g=town.hand.global_transform
	if port!=Vector3.INF and k!=9 and town.gun%50/10!=99:
		var r=town.cam.global_basis
		act.throw(g*port,r*Vector3(randf_range(1.5,2.6),randf_range(1.2,2.4),randf_range(-.2,.6)),Vector3(.0105,.0105,.045) if k!=2 else Vector3(.021,.021,.066),Color(.72,.52,.20) if k!=2 else Color(.62,.08,.06),1. if k!=2 else 0.,.25,6.,0.,"hit")
	for j in 2: act.puff(0,g*muzzle,-town.cam.global_basis.z*randf_range(1.,3.)+Vector3.UP*.3,.03,.30 if k!=9 else .7,randf_range(.35,.8),Color(.5,.5,.5)*.6)
	for j in ([1,1,8,1,1,1,1,1,1,1][k]):
		var spread=([.010,.007,.040,.012,.003,.007,.006,.011,.013,.002][k]*(.35 if aim>.6 else 1.))*(1.+bloom*1.3)+(.012 if moving() and aim<.6 else 0.)
		if scoped and aim>.8: spread=.0003
		var b=town.cam.global_basis
		var a=randf()*TAU
		var r=sqrt(randf())*spread
		bullet((-b.z+b.x*cos(a)*r+b.y*sin(a)*r).normalized(),k,HURT[k])
func moving(): return ["ahead","back","left","right"].any(func(d): return town.Keys.held("foot",d))
func first_hit(from,dir,far,skip_people=false):
	# The nearest solid thing on a line: {far, at, normal, what, e}
	var out={"far":far,"at":from+dir*far,"normal":-dir,"what":"","e":null}
	var g=town.gore
	if town.room!=null:
		var q=from-town.inside
		for axis in 3:
			if absf(dir[axis])<.0001: continue
			var wall=[5.9,3.6 if dir.y>0. else 0.,4.95][axis]*(1. if dir[axis]>0. else -1.)
			var t=(wall-q[axis])/dir[axis]
			if t>0. and t<out.far:
				out.far=t
				out.normal=Vector3.ZERO
				out.normal[axis]=-signf(dir[axis])
				out.what="brick"
		out.at=from+dir*out.far
		return out
	var solid=town.mine.ray(from,dir,out.far) if town.mine!=null else null
	if solid!=null: out.merge(solid,true)
	else:
		var wall=g.ray_walls(from,from+dir*out.far)
		if wall!=null and wall[0]<1.:
			out.far*=wall[0]
			out.normal=wall[1]
			out.what="brick" if absf(wall[1].y)<.5 else surface(from+dir*out.far)
		var y=land(from,dir,out.far)
		if y<out.far:
			out.far=y
			out.normal=g.slope_at(from+dir*y)
			out.what=surface(from+dir*y)
	# Trunks and posts
	var reach=minf(out.far,70.)
	var t=.6
	while t<reach:
		var p=from+dir*t
		if town.thin_hit(p,.02):
			out.far=t
			out.normal=-dir
			out.what="wood"
			break
		t+=.22
	var car=town.action1.shot_vehicle(from,dir,out.far)
	if car!=null:
		out.far=car[0]
		out.normal=car[3]
		out.what="metal"
		out.e=car[1]
	out.at=from+dir*out.far
	return out
func land(from,dir,far):
	# Where a line meets the ground.
	var t=0.
	var step=1.
	var was=from.y-town.land_y(from)
	while t<far:
		var to=minf(far,t+step)
		var p=from+dir*to
		var gap=p.y-town.land_y(p)
		if gap<0.:
			var a=t
			var b=to
			for i in 9:
				var m=(a+b)*.5
				var q=from+dir*m
				if q.y<town.land_y(q): b=m
				else: a=m
			return b
		t=to
		step=clampf(gap*.6,.6,30.)
		was=gap
		if t>=far: break
	return far+1.
func surface(p):
	var id=town.tile_coord(p)
	if not town.chunks.has(id): return "grass"
	var v=p-town.relative(id)
	return "road" if town.chunks[id][0].road(Vector2(v.x,v.z)) else "grass"
func bullet(dir,k,harm):
	var from=town.cam.global_position
	var act=town.action1
	var hit=first_hit(from,dir,420.)
	var struck=town.gore.shot_at(from,dir,hit.far+.01,town.gun) if town.room==null else -1.
	var tip=town.hand.global_transform*muzzle
	var him=town.net.target(from,dir,struck if struck>=0. else hit.far)
	if him!=null: struck=him[1]
	var far=struck if struck>=0. else hit.far
	var end=from+dir*far
	if k!=2 or randf()<.4:
		if far>6. and (k!=9 or true): act.puff(3,tip+(end-tip).normalized()*2.,(end-tip).normalized()*320.,.010,0.,minf(.16,maxf(.02,(far-3.)/320.)))
	town.net.shot(tip,end)
	if him!=null:
		town.net.shot_player(him[0],harm*.8,dir)
		marker(false)
		return
	if struck>=0.:
		marker(town.gore.last_dead)
		return
	if hit.what=="": return
	act.impact(hit.at,hit.normal,hit.what,.8 if k!=9 else 1.6)
	if hit.e!=null:
		var gone=hit.e.n.get_meta("burnt",false)
		act.hurt(hit.e,harm*.42,hit.at)
		act.play("dig_metal",hit.at,-7.,randf_range(1.2,1.7))
		if not gone: marker(hit.e.n.get_meta("burnt",false))
		if hit.e.kind=="driver" and not gone: hit.e.d.scared=6.
	else:
		act.mark(hit.at,hit.normal,.055 if k!=9 else .11,0)
		if town.mine!=null and town.room==null: town.mine.chip(from,dir,far,[1.1,1.2,.9,.8,2.4,1.8,1.2,1.5,.9,4.5][k])
		if randf()<.5: act.play("dig_"+("stone" if hit.what in ["brick","road","stone"] else ("wood" if hit.what=="wood" else "dirt")),hit.at,-13.,randf_range(1.3,1.9))
	town.gore.scare(end,16.)
func marker(dead):
	mark_t=.32 if not dead else .55
	mark_dead=dead
	town.action1.play("kill" if dead else "hit",null,-7. if dead else -10.)
# ---- Every frame ----
func update(dt):
	var t=town
	mark_t=maxf(0.,mark_t-dt)
	lamp.light_energy=maxf(0.,lamp.light_energy-dt*90.)
	lamp.visible=lamp.light_energy>.1
	if t.gun<0 or t.ride>=0 or t.skateboard or t.flying.on or t.page!="":
		aim=0.
		pane.visible=false
		inside=false
		return false
	var k=int(t.gun/50)
	var want=t.Keys.held("gun","aim") and t.reload_time<=0.
	aim=move_toward(aim,1. if want else 0.,dt*(4.4 if k!=9 else 3.4))
	var a=smoothstep(0.,1.,aim)
	recoil_v-=(recoil*210.+recoil_v*21.)*dt
	recoil+=recoil_v*dt
	bloom=maxf(0.,bloom-dt*3.)
	# The muzzle climbs, and settles again.
	var up=climb*minf(1.,dt*22.)
	climb-=up
	t.pitch=clampf(t.pitch+up*.62,-1.32,1.32)
	var power=parts.get("power",52.)
	inside=scoped and aim>.82
	t.cam.fov=lerpf(85.,power if inside else (60. if scoped else 54.),a if not inside else 1.)
	pane.visible=inside
	if inside:
		var v=t.get_viewport().get_visible_rect().size
		pane.material.set_shader_parameter("ratio",v.x/v.y)
		pane.material.set_shader_parameter("kick",recoil*.6)
		var s=t.elapsed
		sway=Vector2(sin(s*.9)+.5*sin(s*2.3),cos(s*.7)+.4*sin(s*1.9))*.0011
		t.cam.rotation.x+=sway.y
		t.cam.rotation.y+=sway.x
	var walk=moving()
	bob+=dt*(8.6 if walk else 1.6)*(1.35 if t.Keys.held("foot","run") else 1.)
	var amp=(.0065 if walk else .0016)*(1.-a*.85)
	var small=k in [0,5,8]
	var hip=Vector3(.150 if not small else .125,-.200 if not small else -.140,-.31 if not small else -.42)
	var seen=Vector3(0,-sight,(-.27 if scoped else -.175) if not small else -.33)
	if stock1!=null: stock1.visible=a<.55
	var at=hip.lerp(seen,a)+Vector3(sin(bob*.5)*amp*1.4,-absf(sin(bob*.5))*amp,0)
	at.z+=recoil*.62
	at.y+=recoil*.05
	var turn=Vector3(recoil*(1.1 if small else .42),lerpf(.045,0.,a),lerpf(-.02,0.,a)+recoil*.12)
	if walk and t.Keys.held("foot","run") and aim<.05 and t.cooldown<-.35: turn+=Vector3(-.10,.42,.10)
	# Reload: tip the weapon, drop the magazine, push a new one in.
	if t.reload_time>0.:
		var q=1.-t.reload_time/reload_from
		var tip=smoothstep(0.,.18,q)*(1.-smoothstep(.80,1.,q))
		turn+=Vector3(.30*tip,.25*tip,-.45*tip)
		at+=Vector3(-.03,-.05,.02)*tip
		var out=smoothstep(.16,.36,q)*(1.-smoothstep(.46,.68,q))
		if mag!=null: mag.position=Vector3(0,-.22*out,.03*out)
		if hands!=null: hands.position=Vector3(-.02,-.24,.10)*smoothstep(.05,.24,q)*(1.-smoothstep(.62,.84,q))
		if slide!=null and q>.80: slide.position.z=.030*sin((q-.80)*5.*PI)
	else:
		if mag!=null: mag.position=Vector3.ZERO
		if hands!=null: hands.position=Vector3.ZERO
		if slide!=null:
			var since=t.rate(t.gun)-t.cooldown
			if k==5: slide.position.z=0.
			elif k==9 or DESIGNS[k][int(t.gun/10)%5][3]=="pump":
				var q=clampf((since-.22)/.42,0.,1.)
				slide.position.z=(.075 if k==9 else .085)*sin(q*PI) if shots>0 else 0.
				if q>.05 and not clicked and shots>0:
					clicked=true
					t.action1.play("dig_metal",null,-13.,1.5)
			else: slide.position.z=.036*clampf(1.-since/.07,0.,1.) if shots>0 and since>=0. else 0.
	t.hand.position=at
	t.hand.rotation=turn
	t.hand.visible=t.hand.visible and not inside
	glow.visible=glow.visible and t.rate(t.gun)-t.cooldown<.035
	if t.reload_time>0.:
		t.reload_time-=dt
		if t.reload_time<=0.: t.ammo=t.capacity(t.gun)
	elif t.input_delay<=0. and t.Keys.held("gun","fire") and t.cooldown<=0.:
		if t.ammo<=0: reload()
		else:
			clicked=false
			t.ammo-=1
			t.cooldown=t.rate(t.gun)
			fire()
			if t.ammo<=0: reload()
	return true
func reload():
	if town.reload_time>0. or town.ammo>=town.capacity(town.gun): return
	reload_from=[1.5,2.0,2.4,1.8,2.2,2.3,2.0,3.4,1.4,2.6][int(town.gun/50)]
	town.reload_time=reload_from
	town.action1.play("reload",null,-6.)
func draw(ui):
	# Rounds left, bottom right
	if town.gun>=0 and town.ride<0 and town.room==null and not town.skateboard and not town.flying.on:
		var full=town.capacity(town.gun)
		var low=town.ammo<=maxi(1,full/5)
		var text1=str(town.ammo) if town.reload_time<=0. else "--"
		town.label(1236-town.menus.wide("/ "+str(full),20)-12-town.menus.wide(text1,42),672,text1,42,"ff6a4d" if low else "ffffff",true)
		town.label(1236-town.menus.wide("/ "+str(full),20),672,"/ "+str(full),20,"c6d0d4")
		if town.reload_time>0.: town.label(1236-town.menus.wide("Reloading",15),694,"Reloading",15,"d2ff37")
	# Crosshair and hit marker
	var c=Vector2(640,360)
	var tone1=Color(1,1,1,.92)
	var dark1=Color(0,0,0,.45)
	if town.gun>=0 and not inside and town.ride<0 and not town.skateboard and not town.flying.on and not town.third or (town.gun>=0 and town.third and town.ride<0 and not town.flying.on):
		var fade=1.-smoothstep(.25,.7,aim)
		if fade>.01:
			var gap=5.+bloom*15.+(5. if moving() else 0.)
			var g=int(town.gun/50)
			var bold=Color(tone1,tone1.a*fade)
			var deep=Color(dark1,dark1.a*fade)
			if g==2:
				# Shotguns show the circle their pellets land in.
				for j in 4:
					ui.draw_arc(c,gap+17.,j*PI/2.+.28,(j+1)*PI/2.-.28,14,deep,5.)
					ui.draw_arc(c,gap+17.,j*PI/2.+.28,(j+1)*PI/2.-.28,14,bold,2.4)
			elif g==5:
				for d in [Vector2(0,-1),Vector2(.87,.5),Vector2(-.87,.5)]:
					ui.draw_line(c+d*gap,c+d*(gap+10.),deep,5.)
					ui.draw_line(c+d*gap,c+d*(gap+9.),bold,2.6)
			elif g in [4,9]:
				# No help without the telescope.
				ui.draw_circle(c,3.,deep)
			elif g in [0,8,3]:
				for d in [Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]+([Vector2.UP] if g==3 else []):
					ui.draw_line(c+d*(gap-1.),c+d*(gap+7.),deep,4.)
					ui.draw_line(c+d*gap,c+d*(gap+6.),bold,2.)
			else: for d in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
				ui.draw_line(c+d*(gap-1.),c+d*(gap+9.),Color(dark1,dark1.a*fade),4.)
				ui.draw_line(c+d*gap,c+d*(gap+8.),Color(tone1,tone1.a*fade),2.)
			ui.draw_circle(c,1.6,Color(tone1,fade))
	if mark_t>0.:
		var f=mark_t/(.55 if mark_dead else .32)
		var far=8.+(1.-f)*4.+(3. if mark_dead else 0.)
		for d in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
			var q=d.normalized()
			ui.draw_line(c+q*far,c+q*(far+11.),Color(0,0,0,.5*f),5.)
			ui.draw_line(c+q*far,c+q*(far+11.),Color(1.,.16,.12,f) if mark_dead else Color(1,1,1,f),2.6)
