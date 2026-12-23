extends RefCounted
# Meshes for street furniture, fences and shrubs. Built once when the game starts.
const Kit=preload("res://kit.gd")
const STEEL=Color(.44,.46,.47)
const DARK=Color(.045,.05,.052)
const TIMBER=Color(.27,.205,.155)
var meshes={}
var mat=ShaderMaterial.new()
var leaf=ShaderMaterial.new()
var rng=RandomNumberGenerator.new()
func at(x,y,z,r=Vector3.ZERO): return Transform3D(Basis.from_euler(r),Vector3(x,y,z))
func done(name,k): meshes[name]=k.mesh(mat)
func words(name,text,size,p,col,turn=0.,line=1.):
	var t=TextMesh.new()
	t.text=text
	t.font_size=64
	t.pixel_size=size/64.
	t.depth=0.
	t.line_spacing=line
	var m=StandardMaterial3D.new()
	m.albedo_color=col
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	var a=t.get_mesh_arrays()
	var vs=a[Mesh.ARRAY_VERTEX]
	a[Mesh.ARRAY_VERTEX]=Transform3D(Basis(Vector3.UP,turn),p)*PackedVector3Array(vs)
	var out=ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	out.surface_set_material(0,m)
	meshes[name]=out
func make():
	Kit.prepare()
	rng.seed=4411
	mat.shader=preload("res://props.gdshader")
	var k=Kit.new()
	# Signal mast, a one-metre arm that is stretched to reach, and the lamp head.
	k.lathe([[.24,0],[.24,.12],[.15,.22],[.125,.9],[.095,6.25],[.0,6.3]],STEEL,.45,.6)
	k.soft(at(0,1.12,.15),Vector3(.13,.22,.1),.02,Color(.75,.62,.1))
	k.soft(at(.02,2.65,.2),Vector3(.34,.36,.2),.04,DARK)
	k.box(at(.02,2.65,.305),Vector3(.22,.22,.01),Color(.95,.42,.1),.4,0,1.)
	done("mast",k)
	k=Kit.new()
	k.tube(Vector3(0,5.75,0),Vector3(-1,5.95,0),.075,.045,STEEL,.45,.6)
	done("arm",k)
	k=Kit.new()
	k.soft(at(0,0,-.03),Vector3(.56,1.32,.04),.02,DARK)
	k.soft(at(0,0,.06),Vector3(.36,1.12,.22),.06,Color(.10,.105,.1))
	for i in 3:
		var y=.355-i*.355
		k.ball(at(0,y,.165),Vector3(.255,.255,.07),[Color(1,.07,.04),Color(1,.62,.05),Color(.08,1,.38)][i],.3,0.,i+1.)
		for j in 9:
			var a0=PI*(j/9.*1.3-.15)
			var a1=PI*((j+1)/9.*1.3-.15)
			var p0=Vector3(cos(a0)*.15,y+sin(a0)*.15,.16)
			var p1=Vector3(cos(a1)*.15,y+sin(a1)*.15,.16)
			k.quad(p0,p1,p1+Vector3(0,-.02,.2),p0+Vector3(0,-.02,.2),Vector3(cos(a0),sin(a0),0),DARK)
	done("head",k)
	# Signs
	k=Kit.new()
	k.tube(Vector3.ZERO,Vector3(0,2.75,0),.03,.03,STEEL,.5,.7)
	for side in [[.40,.035,Color(.9,.9,.88)],[.365,.041,Color(.68,.035,.05)]]:
		for i in 8:
			var a0=(i+.5)*TAU/8
			var a1=(i+1.5)*TAU/8
			k.quad(Vector3(0,2.35,side[1]),Vector3(cos(a0)*side[0],2.35+sin(a0)*side[0],side[1]),Vector3(cos(a1)*side[0],2.35+sin(a1)*side[0],side[1]),Vector3(0,2.35,side[1]),Vector3.BACK,side[2],.4)
	for i in 8:
		var a0=(i+.5)*TAU/8
		var a1=(i+1.5)*TAU/8
		k.quad(Vector3(0,2.35,.031),Vector3(cos(a0)*.4,2.35+sin(a0)*.4,.031),Vector3(cos(a1)*.4,2.35+sin(a1)*.4,.031),Vector3(0,2.35,.031),Vector3.FORWARD,STEEL,.5,.6)
	done("stop",k)
	words("stop_text","STOP",.27,Vector3(0,2.35,.046),Color(.95,.95,.93))
	k=Kit.new()
	k.tube(Vector3.ZERO,Vector3(0,2.7,0),.03,.03,STEEL,.5,.7)
	k.soft(at(0,2.3,.035),Vector3(.62,.78,.012),.006,Color(.08,.08,.08))
	k.soft(at(0,2.3,.04),Vector3(.58,.74,.012),.006,Color(.9,.9,.88),.45)
	done("speed",k)
	for n in ["25","35","45"]:
		words("limit"+n,"SPEED\nLIMIT",.13,Vector3(0,2.5,.05),Color(.04,.04,.04),0.,-22.)
		words("number"+n,n,.36,Vector3(0,2.17,.05),Color(.04,.04,.04))
	k=Kit.new()
	k.tube(Vector3.ZERO,Vector3(0,3.2,0),.032,.032,STEEL,.5,.7)
	done("signpost",k)
	k=Kit.new()
	k.soft(at(0,0,0),Vector3(.022,.23,1.3),.01,Color(.02,.27,.15),.4)
	done("blade",k)
	# Wooden utility pole
	k=Kit.new()
	k.tube(Vector3(0,-.4,0),Vector3(0,10.3,0),.17,.115,TIMBER,.95)
	k.soft(at(0,9.55,.13),Vector3(2.5,.12,.1),.015,TIMBER*.9,.95)
	for f in [-1,1]:
		k.tube(Vector3(f*.75,9.5,.16),Vector3(0,8.85,.13),.018,.018,STEEL,.5,.6)
		for x in [.45,1.12]: k.lathe([[.03,0],[.05,.03],[.03,.07],[.05,.1],[.028,.15],[.0,.17]],Color(.36,.27,.23),.25,0.,8,Vector3(f*x,9.61,.13))
	k.lathe([[.03,0],[.05,.05],[.0,.17]],Color(.36,.27,.23),.25,0.,8,Vector3(0,10.3,0))
	k.box(at(0,1.7,.165),Vector3(.09,.14,.01),Color(.75,.75,.7))
	done("pole",k)
	k=Kit.new()
	k.lathe([[.0,7.0],[.24,7.03],[.27,7.1],[.27,7.86],[.24,7.93],[.1,7.98],[.0,8.0]],Color(.52,.55,.55),.45,.3,16,Vector3(0,0,-.46))
	for x in [-.12,.12]: k.lathe([[.035,7.95],[.06,8.0],[.035,8.06],[.055,8.1],[.02,8.24],[0,8.25]],Color(.4,.28,.22),.3,0.,8,Vector3(x,0,-.46))
	k.box(at(0,7.5,-.2),Vector3(.1,.5,.12),STEEL,.5,.5)
	done("transformer",k)
	# A one-metre long span of sagging cables, stretched between poles.
	k=Kit.new()
	for w in [[-1.12,9.78,.75,.012],[-.45,9.78,.75,.012],[.45,9.78,.75,.012],[1.12,9.78,.75,.012],[0,7.0,.9,.024],[.06,6.35,1.05,.03]]:
		var last=null
		for i in 13:
			var t=i/12.
			var p=Vector3(w[0],w[1]-w[2]*4.*t*(1.-t),t)
			if last!=null:
				var r=w[3]
				for j in 3:
					var a0=j*TAU/3
					var a1=(j+1)*TAU/3
					var o0=Vector3(cos(a0),sin(a0),0)
					var o1=Vector3(cos(a1),sin(a1),0)
					k.quad(last+o0*r,last+o1*r,p+o1*r,p+o0*r,(o0+o1).normalized(),Color(.03,.03,.033),.8)
			last=p
	done("wires",k)
	# Lamp on a wooden pole, and a free-standing street light
	k=Kit.new()
	lamp_arm(k,8.1,2.1)
	done("polelamp",k)
	k=Kit.new()
	k.lathe([[.2,0],[.2,.1],[.12,.25],[.1,.9],[.062,7.6],[.0,7.65]],Color(.10,.115,.115),.45,.5)
	lamp_arm(k,7.35,1.9,Color(.10,.115,.115))
	done("lamp",k)
	# Hydrant, bin, mailboxes
	k=Kit.new()
	var red=Color(.62,.07,.05)
	k.lathe([[.17,0],[.17,.05],[.11,.06],[.105,.5],[.14,.52],[.14,.56],[.12,.6],[.08,.68],[.03,.72],[.03,.77],[0,.78]],red,.4,.1)
	for f in [-1,1]: k.tube(Vector3(0,.4,0),Vector3(f*.18,.4,0),.05,.055,Color(.78,.78,.74),.4,.3)
	k.tube(Vector3(0,.36,0),Vector3(0,.36,-.2),.075,.08,Color(.78,.78,.74),.4,.3)
	done("hydrant",k)
	k=Kit.new()
	k.lathe([[.25,.04],[.28,.1],[.30,.85],[.31,.88],[.31,.92],[.27,1.02],[.16,1.1],[.15,1.09],[.15,.9]],Color(.06,.15,.12),.45,.3)
	for i in 18:
		var a=i*TAU/18
		k.tube(Vector3(cos(a)*.29,.1,sin(a)*.29),Vector3(cos(a)*.315,.85,sin(a)*.315),.012,.012,Color(.05,.12,.10),.45,.3)
	done("bin",k)
	k=Kit.new()
	k.soft(at(0,.52,0),Vector3(.1,1.05,.1),.012,Color(.55,.43,.32),.9)
	k.soft(at(0,1.06,0),Vector3(.19,.14,.48),.03,Color(.13,.14,.15),.4,.4)
	k.tube(Vector3(0,1.12,-.24),Vector3(0,1.12,.24),.095,.095,Color(.13,.14,.15),.4,.4)
	k.box(at(.105,1.17,.06),Vector3(.01,.03,.2),red)
	done("mailbox",k)
	k=Kit.new()
	var blue=Color(.05,.13,.33)
	k.soft(at(0,.72,0),Vector3(.52,.95,.5),.05,blue,.35,.2)
	k.ball(at(0,1.17,0),Vector3(.52,.5,.5),blue,.35,.2)
	k.box(at(0,1.2,-.245),Vector3(.36,.05,.02),DARK)
	for x in [-.2,.2]:
		for z in [-.18,.18]: k.tube(Vector3(x,0,z),Vector3(x,.3,z),.03,.03,blue)
	done("postbox",k)
	# Bus stop
	k=Kit.new()
	var frame=Color(.12,.13,.14)
	for x in [-1.75,0,1.75]: k.soft(at(x,1.2,.62),Vector3(.07,2.4,.07),.015,frame,.4,.6)
	for x in [-1.75,1.75]: k.soft(at(x,1.2,-.5),Vector3(.07,2.4,.07),.015,frame,.4,.6)
	k.soft(at(0,2.44,.05,Vector3(.05,0,0)),Vector3(3.8,.09,1.6),.03,frame,.4,.5)
	for x in [-.875,.875]: k.box(at(x,1.32,.62),Vector3(1.62,1.8,.015),Color(.42,.52,.55),.08,.3)
	k.box(at(1.75,1.32,.06),Vector3(.02,1.8,1.0),Color(.55,.42,.22),.4,0.,5.)
	k.soft(at(0,.47,.35),Vector3(2.6,.06,.4),.02,Color(.42,.29,.19),.7)
	for x in [-1,1]: k.soft(at(x,.23,.35),Vector3(.06,.46,.34),.015,frame)
	k.tube(Vector3(-2.4,0,-.3),Vector3(-2.4,2.75,-.3),.035,.035,STEEL,.5,.6)
	k.soft(at(-2.4,2.5,-.3),Vector3(.04,.5,.42),.015,Color(.04,.2,.42),.4)
	done("shelter",k)
	# Fences, stretched to fit. Plain boxes: there are thousands, and rounded edges on them cost more than the rest of the street.
	k=Kit.new()
	var paint=Color(.86,.86,.83)
	for y in [.3,.78]: k.box(at(.5,y,0),Vector3(1,.07,.035),paint)
	for i in 8:
		var x=(i+.5)/8.
		k.box(at(x,.53,-.03),Vector3(.075,.92,.022),paint)
		k.box(at(x,.985,-.03,Vector3(0,0,PI/4)),Vector3(.053,.053,.022),paint)
	k.box(at(0,.56,.02),Vector3(.1,1.16,.1),paint)
	done("picket",k)
	k=Kit.new()
	for i in 9:
		var tone=TIMBER*rng.randf_range(1.45,1.95)
		tone.a=1
		k.box(at((i+.5)/9.,.9+rng.randf()*.02,0),Vector3(.107,1.72,.022),tone,.95)
	for y in [.35,1.45]: k.box(at(.5,y,.03),Vector3(1,.09,.035),TIMBER*1.4)
	k.box(at(0,.95,.03),Vector3(.1,1.95,.1),TIMBER*1.3,.95)
	done("panel",k)
	k=Kit.new()
	for y in [.25,1.02]: k.box(at(.5,y,0),Vector3(1,.035,.03),DARK,.4,.6)
	for i in 8: k.box(at((i+.5)/8.,.65,0),Vector3(.017,1.1,.017),DARK,.4,.6)
	k.box(at(0,.65,0),Vector3(.06,1.35,.06),DARK,.4,.6)
	done("iron",k)
	# Doors: the leaf alone, its foot in the middle of the doorway.
	k=Kit.new()
	k.box(at(0,1.07,0),Vector3(1.04,2.12,.05),Color(.92,.92,.92),.42)
	for g in [-1,1]:
		for f in [-1,1]:
			for y in [.45,1.08]: k.soft(at(f*.25,y,g*.027),Vector3(.36,.50,.022),.01,Color(1,1,1),.42)
			k.box(at(f*.25,1.72,g*.028),Vector3(.34,.52,.006),Color(.30,.36,.38),.08,.1,5.)
			k.box(at(f*.25,1.72,g*.030),Vector3(.02,.52,.012),Color(1,1,1),.42)
		k.tube(Vector3(.43,1.02,0),Vector3(.43,1.02,g*.07),.014,.014,Color(.75,.60,.30),.25,.9)
		k.ball(at(.43,1.02,g*.085),Vector3(.07,.07,.05),Color(.75,.60,.30),.22,.9)
	done("door",k)
	k=Kit.new()
	for f in [-1,1]: k.box(at(f*.49,1.07,0),Vector3(.08,2.12,.05),Color(.16,.165,.17),.35,.6)
	for y in [.07,2.09]: k.box(at(0,y,0),Vector3(.94,.12,.05),Color(.16,.165,.17),.35,.6)
	k.box(at(0,1.08,0),Vector3(.92,1.92,.008),Color(.10,.13,.145),.05,.3,7.)
	for g in [-1,1]:
		k.tube(Vector3(.36,.80,g*.075),Vector3(.36,1.40,g*.075),.014,.014,STEEL,.2,.9)
		for y in [.86,1.34]: k.tube(Vector3(.36,y,0),Vector3(.36,y,g*.075),.010,.010,STEEL,.2,.9)
	done("glassdoor",k)
	shrubs()
	meshes.merge(preload("res://places.gd").new().make(mat))
	return self
func lamp_arm(k,y,reach,col=STEEL):
	var last=Vector3(0,y,0)
	for i in range(1,8):
		var t=i/7.
		var p=Vector3(0,y+sin(t*PI*.5)*.55,-reach*t)
		k.tube(last,p,.032,.03,col,.45,.5)
		last=p
	k.soft(at(0,last.y-.01,last.z-.25,Vector3(.08,0,0)),Vector3(.26,.11,.62),.05,col,.4,.5)
	k.ball(at(0,last.y-.065,last.z-.27),Vector3(.2,.05,.42),Color(.95,.9,.8),.2,0.,4.)
func leaf_quad(st,p,facing,size,tint,normal):
	var up=Vector3(rng.randfn(),rng.randfn(),rng.randfn())
	var x=facing.cross(up).normalized()*size
	var y=x.cross(facing).normalized()*size
	for i in [0,1,2,0,2,3]:
		var a=[-1,1,1,-1][i]
		var b=[-1,-1,1,1][i]
		st.set_color(Color(tint,1.))
		st.set_uv(Vector2(.25+a*.245,.5+b*.49))
		st.set_normal((normal+(x*a+y*b)*.8/size*.35).normalized())
		st.add_vertex(p+x*a+y*b)
func shrubs():
	leaf.shader=preload("res://leaf.gdshader")
	leaf.set_shader_parameter("bark",preload("res://surf_bark.webp"))
	leaf.set_shader_parameter("bark_relief",preload("res://surf_bark_r.webp"))
	leaf.set_shader_parameter("leaves",preload("res://leaves.png"))
	leaf.set_shader_parameter("still",.25)
	for kind in 3:
		# Round bush, flowering bush, and one metre of clipped hedge.
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in ([130,130,120][kind]):
			var d=Vector3(rng.randfn(),absf(rng.randfn())*.9-.1,rng.randfn()).normalized()
			var p=Vector3(d.x*.46,.34+d.y*.4,d.z*.46)*rng.randf_range(.72,1.)
			var tint=Color("3f6229").lerp(Color("69883d"),rng.randf()*clampf(p.y,.1,1))
			var size=rng.randf_range(.15,.21)
			if kind==1 and i%5==0:
				tint=Color("c9a4bd") if i%2 else Color("e9e2dc")
				size=.1
			if kind==2:
				p=Vector3(rng.randf_range(-.02,1.02),rng.randf_range(.08,1.1),rng.randf_range(-.26,.26))
				d=Vector3(0,0,signf(p.z)) if i%3 else Vector3.UP
				if i%3: p.z=signf(p.z)*.27
				else: p.y=1.1
				tint=Color("2f4f26").lerp(Color("4c6c33"),rng.randf())
			leaf_quad(st,p,(d+Vector3(rng.randfn(),rng.randfn(),rng.randfn())*.35).normalized(),size,tint,(d+Vector3.UP*.4).normalized())
		st.set_material(leaf)
		meshes[["bush","flowers","hedge"][kind]]=st.commit()
	# Grass tuft: curved tapered blades.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 27:
		var a=rng.randf()*TAU
		var root=Vector3(rng.randf_range(-.29,.29),0,rng.randf_range(-.29,.29))
		var out=Vector3(cos(a),0,sin(a))
		var wide=Vector3(-out.z,0,out.x)*.0062
		var h=rng.randf_range(.055,.135)
		var lean=rng.randf_range(.02,.1)
		var mid=root+out*lean*.35+Vector3.UP*h*.6
		var tip=root+out*lean+Vector3.UP*h
		for row in [[root-wide,0.],[root+wide,0.],[mid+wide*.7,.6],[root-wide,0.],[mid+wide*.7,.6],[mid-wide*.7,.6],[mid-wide*.7,.6],[mid+wide*.7,.6],[tip,1.]]:
			st.set_color(Color(row[1],rng.randf(),0))
			st.set_normal((Vector3.UP*1.5+out*.4).normalized())
			st.add_vertex(row[0])
	var grass=ShaderMaterial.new()
	grass.shader=preload("res://grass.gdshader")
	st.set_material(grass)
	meshes["grass"]=st.commit()
