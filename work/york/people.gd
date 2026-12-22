extends RefCounted
# Smooth-bodied people. Front is -Z, feet at 0. Meshes are shared between everyone of the same look.
const Kit=preload("res://kit.gd")
const SKIN=["8d5a41","d9a17d","b07652","6a4231","ecc4a4","c68d68"]
const HAIR=["1d1816","3f291e","2a1c17","8a5a35","c59f63","55504d","6e2f1c"]
const PANTS=["252f3f","3c4a60","55503f","2c2d30","6a6258","1e2b45"]
const TOPS=["4c6f68","b98744","8b3630","45617a","cfc9ba","586a45","42474f","5c3550","35608c","1f2023","a3a9ad","7a4a2c"]
const SIDES=20
static var cache={}
static var mat
static func ring(keys,y):
	# Smooth interpolation through [y, half width, front depth, back depth, centre z].
	var i=0
	while i<keys.size()-2 and y>keys[i+1][0]: i+=1
	var a=keys[maxi(0,i-1)]
	var b=keys[i]
	var c=keys[i+1]
	var d=keys[mini(keys.size()-1,i+2)]
	var t=clampf((y-b[0])/(c[0]-b[0]),0,1)
	var out=[]
	for j in range(1,5): out.append(maxf(cubic_interpolate(b[j],c[j],a[j],d[j],t),.001) if j<4 else cubic_interpolate(b[j],c[j],a[j],d[j],t))
	return out
static func point(r,y,a,grow=0.):
	var x=cos(a)
	var z=sin(a)
	# Slightly squared ellipse reads more like a body than a perfect one.
	x=signf(x)*pow(absf(x),.88)
	z=signf(z)*pow(absf(z),.88)
	return Vector3(x*(r[0]+grow),y,r[3]+z*((r[1] if z<0 else r[2])+grow))
static func loft(k,keys,col,rough=.85,steps=14,grow=0.,skip=null,cap=true):
	var y0=keys[0][0]
	var y1=keys[-1][0]
	var ps=PackedVector3Array()
	var ns=PackedVector3Array()
	var grid=[]
	for i in steps+1:
		# Closer rings near the ends keep the caps round.
		var y=lerpf(y0,y1,.5-.5*cos(PI*i/steps))
		var r=ring(keys,y)
		var row=[]
		for j in SIDES: row.append(point(r,y,j*TAU/SIDES,grow))
		grid.append(row)
	var normal=func(i,j):
		var u=grid[i][(j+1)%SIDES]-grid[i][(j+SIDES-1)%SIDES]
		var v=grid[mini(steps,i+1)][j]-grid[maxi(0,i-1)][j]
		return v.cross(u).normalized()
	for i in steps:
		for j in SIDES:
			var j2=(j+1)%SIDES
			if skip!=null and skip.call((grid[i][j]+grid[i+1][j2])*.5): continue
			for e in [[i,j],[i,j2],[i+1,j2],[i,j],[i+1,j2],[i+1,j]]:
				ps.append(grid[e[0]][e[1]])
				ns.append(normal.call(e[0],e[1]))
	if cap:
		for e in [[0,-1.],[steps,1.]]:
			var mid=Vector3.ZERO
			for p in grid[e[0]]: mid+=p/SIDES
			for j in SIDES:
				ps.append_array(PackedVector3Array([mid,grid[e[0]][j],grid[e[0]][(j+1)%SIDES]]))
				for q in 3: ns.append(Vector3(0,e[1],0))
	k.add(ps,ns,col,rough,0.,0.)
static func at(x,y,z,r=Vector3.ZERO): return Transform3D(Basis.from_euler(r),Vector3(x,y,z))
static func tone(hex): return Color(hex).srgb_to_linear()
static func build(i,o={}):
	# o: the choices of the player's avatar; everyone else gets a look from their number.
	var slim=o.get("slim",i%2==0)
	var skin=tone(SKIN[o.get("skin",i*5%6)])
	var hair=tone(HAIR[o.get("tint",i*3%7)])
	var pants=tone(o.get("pants",PANTS[(i*7+i/4)%6]))
	var top=tone(o.get("top",TOPS[(i*5+i/3)%12]))
	var style=o.get("hair_style",0 if i%11==7 else ((3 if i%3==0 else 2) if slim and i%6!=4 else 1))
	var bare=o.get("cut",0)==0 if o.has("cut") else i%4!=1
	var tee=bare and (o.has("cut") or i%3==0)
	var jacket=o.cut==2 if o.has("cut") else (i%4==1 or i%5==2)
	var beard=o.get("beard",i%2==1 and i%3==1 and not (slim and i%6!=4))
	var hat=o.get("hat",TOPS[(i+3)%12] if i%7==3 else "")
	var long_hair=style>1
	var w=.93 if slim else 1.05
	var head=[[1.475,.030,.030,.05,-.030],[1.492,.047,.060,.06,-.026],[1.53,.062,.080,.080,-.014],[1.58,.070,.088,.094,-.004],[1.64,.075,.092,.104,.0],[1.695,.073,.086,.102,.004],[1.74,.055,.062,.080,.008],[1.765,.02,.025,.035,.012]]
	var out={}
	# Torso, neck and head
	var k=Kit.new()
	var hip=.172 if slim else .165
	var chest=.158 if slim else .178
	loft(k,[[.79,.10,.075,.09,.0],[.83,hip*.98,.103,.122,.0],[.92,hip*1.04,.112,.13,.0],[.99,hip*.96,.105,.115,.0]],pants,.9,8)
	loft(k,[[.885,hip*1.13,.127,.143,.0],[.95,hip*1.11,.124,.139,.0],[1.07,(.143 if slim else .166),.108,.106,.0],[1.22,chest*1.03,.130 if slim else .124,.110,.0],[1.33,chest*1.15,.114,.112,.004],[1.39,chest*1.10,.090,.098,.008],[1.425,chest*.80,.070,.082,.011],[1.452,.074,.058,.066,.012],[1.47,.056,.054,.058,.012]],top,.9,24)
	loft(k,[[1.40,.056,.056,.06,.014],[1.46,.051,.05,.056,.01],[1.53,.05,.045,.058,.006],[1.585,.05,.03,.06,.004]],skin,.55,6)
	var face_start=k.v.size()
	loft(k,head,skin,.55,18)
	# Face
	var dark=skin.darkened(.32)
	for f in [-1,1]:
		k.ball(at(f*.030,1.633,-.081),Vector3(.026,.015,.018),Color(.86,.85,.82),.25)
		k.ball(at(f*.030,1.633,-.0885),Vector3(.0115,.0125,.006),tone(["2d1d14","24344a","2f3d28"][i%3]),.15)
		k.ball(at(f*.030,1.6425,-.0825,Vector3(.2,0,0)),Vector3(.030,.008,.018),skin.darkened(.12),.6)
		k.ball(at(f*.031,1.657,-.0865,Vector3(0,0,-f*.10)),Vector3(.034,.0065,.010),hair.darkened(.2),.9)
		k.ball(at(f*.0745,1.625,.006,Vector3(0,f*.25,f*.08)),Vector3(.016,.056,.034),skin.darkened(.06),.6)
		k.ball(at(f*.0085,1.592,-.098),Vector3(.010,.008,.010),skin.darkened(.10),.6)
	k.ball(at(0,1.612,-.093,Vector3(.24,0,0)),Vector3(.017,.046,.024),skin,.5)
	k.ball(at(0,1.597,-.104),Vector3(.019,.016,.017),skin,.5)
	k.ball(at(0,1.5655,-.0875),Vector3(.042,.0085,.014),skin.lerp(Color("8c3d3a"),.45),.5)
	k.ball(at(0,1.5575,-.0865),Vector3(.036,.0095,.014),skin.lerp(Color("9c4a46"),.40),.5)
	k.ball(at(0,1.5615,-.0915),Vector3(.034,.002,.006),dark.darkened(.3),.8)
	# Hair is a second skin over the skull, open at the face.
	var line=1.683 if i%5 else 1.70
	var bald=style==0
	if not bald:
		var open=func(p): return p.z<-.012-(.05 if p.y>1.665 else 0.) and p.y<line or (p.y<(1.50 if long_hair else 1.575)) or (absf(p.x)>.045 and p.z<.022 and p.y<(1.55 if long_hair else 1.645) and p.z>-.03)
		loft(k,head,hair,.8,30,.0115,open,false)
		if hat=="": k.ball(at(.012 if i%2 else -.012,1.733,-.028,Vector3(.35,0,.12)),Vector3(.128,.058,.130),hair,.8)
	if long_hair:
		if style==3: k.ball(at(0,1.70,.125),Vector3(.075,.075,.075),hair,.8)
		else: loft(k,[[1.33,.05,.012,.03,.115],[1.40,.082,.022,.036,.105],[1.50,.088,.04,.045,.075],[1.60,.080,.05,.055,.062],[1.68,.05,.04,.045,.055]],hair,.8,12)
	if beard:
		loft(k,[[1.474,.028,.034,.02,-.034],[1.492,.05,.067,.03,-.028],[1.525,.066,.088,.03,-.014],[1.553,.0715,.091,.02,-.004]],hair.darkened(.1),.9,8,.003,func(p): return p.z>.0,false)
	if hat!="":
		loft(k,[[1.688,.083,.098,.112,.002],[1.72,.081,.094,.108,.004],[1.765,.055,.065,.075,.008],[1.782,.012,.015,.015,.01]],tone(hat),.9,10)
		k.ball(at(0,1.695,-.125,Vector3(-.12,0,0)),Vector3(.135,.012,.12),tone(hat).darkened(.1),.9)
	# Real heads are shorter than the sculpted one: about 7.5 heads to a body.
	for q in range(face_start,k.v.size()):
		var p=k.v[q]
		k.v[q]=Vector3(p.x*.96,1.765-(1.765-p.y)*.83,p.z*.95)
	if jacket:
		# Open jacket with a lighter shirt underneath
		var under=tone(TOPS[(i*7+4)%12]).lightened(.25)
		loft(k,[[.89,.055,.141,.02,-.0],[1.06,.05,.122,.02,-.002],[1.22,.05,.1425,.02,-.002],[1.34,.055,.126,.02,.0],[1.42,.05,.082,.02,.006]],under,.9,12)
	out.torso=k
	# Legs, hung from the hip
	k=Kit.new()
	loft(k,[[-.46,.058,.062,.062,-.004],[-.36,.066,.074,.066,-.006],[-.2,.081,.092,.084,-.004],[-.06,.092,.104,.106,.0],[.04,.09,.095,.115,.0]],pants,.9,12)
	out.leg=k
	k=Kit.new()
	loft(k,[[-.415,.050,.052,.055,.006],[-.36,.048,.05,.056,.006],[-.18,.056,.056,.074,.008],[-.04,.059,.062,.062,-.002],[.03,.056,.06,.058,-.004]],pants,.9,12)
	var shoe=tone(o.get("shoes",["1b1a1b","e3e1dc","4b3324","2c3138"][(i/2)%4]))
	loft(k,[[-.462,.041,.150,.062,.0],[-.445,.046,.158,.068,.0],[-.42,.044,.13,.066,.002],[-.395,.042,.075,.062,.004],[-.37,.045,.055,.06,.005]],shoe,.6,9)
	loft(k,[[-.474,.047,.160,.070,.0],[-.452,.048,.162,.071,.0]],Color(.80,.79,.76) if shoe.get_luminance()<.3 else Color(.9,.9,.88),.8,2)
	out.shin=k
	# Arms, hung from the shoulder; short or long sleeves
	k=Kit.new()
	loft(k,[[-.285,.040,.042,.044,.0],[-.15,.048,.052,.050,.0],[-.05,.052,.058,.056,.0],[.01,.046,.052,.051,.0],[.04,.028,.034,.034,.0],[.052,.008,.01,.01,.0]],top if not tee else skin,.88 if not tee else .55,12)
	if tee: loft(k,[[-.165,.057,.061,.059,.0],[-.05,.056,.062,.060,.0],[.01,.050,.056,.055,.0],[.045,.030,.036,.036,.0],[.057,.008,.01,.01,.0]],top,.9,10)
	out.arm=k
	k=Kit.new()
	var sleeve=not tee
	loft(k,[[-.255,.024,.029,.029,.0],[-.18,.029,.034,.033,.0],[-.07,.037,.041,.041,.0],[.02,.038,.041,.041,.0]],skin,.55,9)
	if sleeve: loft(k,[[-.235,.034,.038,.037,.0],[-.12,.040,.044,.043,.0],[.02,.0425,.045,.045,.0]],top,.9,8)
	loft(k,[[-.335,.014,.036,.034,-.004],[-.30,.0165,.041,.037,-.004],[-.262,.018,.034,.032,-.002],[-.24,.02,.027,.027,.0]],skin,.55,8)
	for q in 4:
		var z=-.030+q*.0195
		var size=[.070,.080,.076,.060][q]
		k.tube(Vector3(0,-.325,z),Vector3(.006,-.325-size*.55,z-.004),.0088,.0082,skin,.55)
		k.tube(Vector3(.006,-.325-size*.55,z-.004),Vector3(.016,-.325-size,z-.006),.0082,.0066,skin,.55)
	k.tube(Vector3(0,-.272,-.034),Vector3(.010,-.318,-.064),.0105,.0085,skin,.55)
	out.fore=k
	return out
static func look(i):
	i=posmod(i,36)
	if not cache.has(i):
		cache[i]=meshes(build(i))
	return cache[i]
static func meshes(parts):
	if mat==null:
		mat=ShaderMaterial.new()
		mat.shader=preload("res://props.gdshader")
	var row={}
	for name in parts: row[name]=parts[name].mesh(mat)
	return row
static func part(parent,m,p=Vector3.ZERO):
	var n=Node3D.new()
	parent.add_child(n)
	n.position=p
	return n
static func skin_on(n,m):
	var s=MeshInstance3D.new()
	n.add_child(s)
	s.mesh=m
	s.visibility_range_end=190
static func dress(n,i):
	# Children: 0,1 legs (first child = shin), 2,3 arms (first child = forearm), 4 upper body.
	Kit.prepare()
	var slim=posmod(i,36)%2==0
	wear(n,look(i),slim,(.955 if slim else 1.02)+.03*sin(i*3.6))
static func wear(n,m,slim,size):
	n.scale=Vector3.ONE*size
	for f in [-1,1]:
		var leg=part(n,null,Vector3(f*.088,.905,0))
		var shin=part(leg,null,Vector3(0,-.435,0))
		skin_on(leg,m.leg)
		skin_on(shin,m.shin)
	for f in [-1,1]:
		var arm=part(n,null,Vector3(f*(.180 if slim else .205),1.368,.008))
		arm.rotation.z=f*.10
		var fore=part(arm,null,Vector3(0,-.275,0))
		# Hands are modelled for the left side and mirrored for the right.
		fore.scale.x=-f
		skin_on(arm,m.arm)
		skin_on(fore,m.fore)
	skin_on(part(n,null),m.torso)
static func gait(n,phase,swing):
	# phase runs one full turn every two steps; swing 0 is standing still.
	for j in 2:
		var p=phase+j*PI
		var leg=n.get_child(j)
		leg.rotation.x=swing*sin(p)+swing*.10
		leg.get_child(0).rotation.x=-(.06+swing*1.75*pow(maxf(0.,cos(p)),1.5))
		var arm=n.get_child(j+2)
		arm.rotation.x=-swing*.85*sin(p)
		arm.get_child(0).rotation.x=.16+swing*(.55-.35*sin(p))
	var body=n.get_child(4)
	body.rotation.y=-sin(phase)*swing*.13
	body.position.y=0.
