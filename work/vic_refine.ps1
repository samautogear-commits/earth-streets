# One-time refinements to the Crown Victoria builder after comparing it with photos. Already applied.
$W=$PSScriptRoot; $u=New-Object Text.UTF8Encoding($false)
function Edit-Text($path,$pairs){ $t=[IO.File]::ReadAllText($path).Replace("`r`n","`n"); for($i=0;$i -lt $pairs.Count;$i+=2){ $a=$pairs[$i].Replace("`r`n","`n"); if($t.IndexOf($a) -lt 0){ "MISSING in $(Split-Path $path -Leaf): $($a.Substring(0,[Math]::Min(70,$a.Length)))" } else { $t=$t.Replace($a,$pairs[$i+1].Replace("`r`n","`n")) } }; [IO.File]::WriteAllText($path,$t,$u) }
Edit-Text "$W\vic_bake.gd" @(
'k.soft(','soft(k,',
'[.60,-2.588],[.70,-2.548],[.76,-2.508],[.80,-2.46]]','[.60,-2.590],[.70,-2.560],[.76,-2.532],[.80,-2.50]]',
'[[-2.55,.768],[-2.40,.792],[-2.1,.838],[-1.64,.902]','[[-2.55,.808],[-2.40,.830],[-2.1,.866],[-1.64,.918]',
'[Vector2(sx(.432,.574),.574),Vector2(sz(-2.13,.574),.574),Vector2(sz(-2.215,.712),.712),Vector2(sx(.446,.738),.738)]','[Vector2(sx(.480,.578),.578),Vector2(sz(-2.175,.578),.578),Vector2(sz(-2.205,.735),.735),Vector2(sx(.492,.757),.757)]',
'[Vector2(0.,.583),Vector2(sx(.330,.583),.583),Vector2(sx(.378,.728),.728),Vector2(0.,.734)]','[Vector2(0.,.586),Vector2(sx(.400,.586),.586),Vector2(sx(.440,.748),.748),Vector2(0.,.754)]',
'[Vector2(sx(.640,.622,true),.622),Vector2(sz(2.265,.622,true),.622),Vector2(sz(2.395,.900,true),.900),Vector2(sx(.735,.905,true),.905)]','[Vector2(sx(.632,.622,true),.622),Vector2(sz(2.245,.622,true),.622),Vector2(sz(2.350,.900,true),.900),Vector2(sx(.690,.908,true),.908)]',
'	var cut=.60','	var cut=.56',
'	for i in 2:
		var m=a[0].lerp(a[1],.32+.40*i).lerp(a[3].lerp(a[2],.32+.40*i),.52)
		var p=skin(m.x,m.y,-.050)
		k.ball(at(p),Vector3(.050,.050,.050),Color(.9,.92,.94),.06,.2,8.)
		k.k[-1]=k.k[-1]
		for j in range(k.k.size()-Kit.ball_v.size(),k.k.size()): k.k[j]=Vector2(8.,.35 if i==0 else .85)
		hoop(k,p-Vector3(0,0,.004),Vector3.BACK,.040,.004,CHROME,.12,.95,0.,24)','	# Deep polished bowl with the bulb and its glare cap in the middle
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
	k.ball(at(p+turned*Vector3(0,0,-.004)),Vector3(.022,.022,.018),CHROME,.12,.95)',
'	# Bumper step pad, reflectors, twin exhaust, tow hook
	patch(k,[Vector2(sx(.66,.40,true),.385),Vector2(sx(.86,.40,true),.385),Vector2(sx(.86,.42,true),.410),Vector2(sx(.66,.42,true),.410)],8,1,.003,Color(.45,.01,.012),.12,0.,2.)
	var ex=Vector3(.62,.232,2.56)','	# Twin exhaust, tucked up under the bumper
	var ex=Vector3(.60,.222,2.44)',
'			var x=bare(1.+inverse_lerp(pch(FRONT,.6)+LF,pch(REAR,.6)-LR,clampf(z,-1.94,2.02)),clampf(y,.22,.80)).x if z>-1.92 and z<2.02 else bare(sz(z,clampf(y,.22,.8)) if z<0 else sz(z,clampf(y,.22,.8),true),clampf(y,.22,.8)).x
			rows.append(PackedVector3Array([Vector3(x-.004,y,z),Vector3(x-.42,y,z)]))
			lip.append(Vector3(x+.001,y,z))','			var x=x_at(z,maxf(y,.21))
			rows.append(PackedVector3Array([Vector3(x-.010,y,z),Vector3(x-.42,y,z)]))
			lip.append(Vector3(x-.005,y,z))',
'		for j in 40: k.tube(lip[j],lip[j+1],.0055,.0055,Color(.013,.014,.016),.1)','		pipe(k,lip,.0068,Color(.014,.015,.018),.12,0.)',
'func rim(s):','func x_at(z,y):
	var a=pch(FRONT,y)+LF
	var b=pch(REAR,y)-LR
	if z<a: return bare(sz(z,y),y).x
	if z>b: return bare(sz(z,y,true),y).x
	return bare(1.+(z-a)/(b-a),y).x
func rim(s):',
'func at(p,rot=Vector3.ZERO)','func soft(k,t,size,r,col,rough=.6,metal=0.,kind=0.):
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
func at(p,rot=Vector3.ZERO)',
'	hoop(k,c,axis,.187,.0155,Color(.020,.020,.021),.48,0.,10.,56)','	ring(k,c,axis,.187,.0160,Color(.030,.030,.032),.46,0.,72,10.)',
'Color(.040,.040,.043)','Color(.085,.084,.086)','Color(.075,.073,.072)','Color(.20,.195,.19)','var cloth=Color(.060,.060,.064)','var cloth=Color(.115,.114,.120)',
'Color(.035,.035,.037),.42,0.,10.','Color(.070,.069,.072),.42,0.,10.','Color(.028,.027,.027)','Color(.065,.062,.060)','Color(.026,.026,.028)','Color(.042,.042,.045)',
'Color(.16,.155,.15),.9,0.,11.','Color(.40,.39,.375),.9,0.,11.',
'at(Vector3(0,1.337,-.375),Vector3(.10,0,0)),Vector3(.96,.034,.045)','at(Vector3(0,1.366,-.350),Vector3(.10,0,0)),Vector3(.90,.030,.040)',
'at(Vector3(x,1.337,-.401),Vector3(.10,0,0))','at(Vector3(x*.93,1.366,-.373),Vector3(.10,0,0))',
'Vector3(f*.36,1.362,-.27)','Vector3(f*.36,1.385,-.225)',
'[[.074,.094],[.084,.090],[.092,.080],[.098,.060],[.106,.040],[.110,.022],[.111,.0]]','[[.070,.079],[.082,.076],[.090,.067],[.096,.050],[.103,.034],[.107,.018],[.108,.0]]',
'cos(a)*.064,sin(a)*.064)),Vector3(.030,.034,.034)','cos(a)*.054,sin(a)*.054)),Vector3(.028,.028,.028)',
'Color(.34,.33,.32),.30,.9','Color(.15,.145,.14),.35,.8',
'Color(.80,.82,.84),.10,.6,3.','Color(.42,.43,.45),.10,.8,3.',
'Vector3(.185,0,.012)','Vector3(.225,0,.012)','Vector3(.185,0,-.012)','Vector3(.225,0,-.012)','Vector3(0,.0155,-.002)','Vector3(0,.0190,-.002)',
'	store(fm,f,far_body)','	store(fm,f,far_body)
	var fw=Kit.new()
	for i in 2:
		for g in [-1.,1.]:
			fw.tube(Vector3(g*.73,WY,WZ[i]),Vector3(g*.955,WY,WZ[i]),.350,.350,Color(.02,.02,.021),.85)
			fw.ball(at(Vector3(g*.955,WY,WZ[i])),Vector3(.03,.15,.15),CHROME,.2,.9)
	facing(fw)
	store(fm,fw,parts)')
Edit-Text "$W\york\vic_paint.gdshader" @(
'vec3(.012,.013,.016)','vec3(.018,.019,.023)',
'gap=min(gap,seg(z,vec2(1.085,1.0),vec2(1.03,.86)));','gap=min(gap,seg(z,vec2(1.090,1.0),vec2(1.064,.86)));',
'if(z.x<1.10&&z.x>.80&&z.y<.80)gap=min(gap,arc);
				gap=min(gap,seg(z,vec2(1.03,.86),vec2(1.10,.79)));','if(z.x<1.045&&z.x>.80&&z.y<.80)gap=min(gap,arc);
				gap=min(gap,seg(z,vec2(1.064,.86),vec2(1.042,.762)));',
'if(!FRONT_FACING){ col=vec3(.045,.043,.042);','if(!FRONT_FACING){ col=p.y>1.02?vec3(.36,.35,.335):vec3(.10,.098,.095);')
Edit-Text "$W\york\vic_lens.gdshader" @('vec3(.30,.004,.006)','vec3(.150,.002,.003)','mix(.62,.95,f)','mix(.70,.95,f)','abs(p.x)>.80','abs(p.x)>.84')
Edit-Text "$W\york\vic_decal.gdshader" @('	if(t.a<.5)discard;','	ALPHA=t.a;')
Edit-Text "$W\york\vic_parts.gdshader" @('smoothstep(6.,1.5,length(VERTEX))','smoothstep(2.2,.5,length(VERTEX))')
Edit-Text "$W\vic_art.ps1" @("896 34 46 'e9edf0'","896 35 60 'e9edf0'","898 98 54 '50565b'","898 98 68 '50565b'","896 96 54 'eef1f3'","896 96 68 'eef1f3'","Txt 'PURSUIT  P235/55R17  98W      M+S      PURSUIT  P235/55R17  98W' 1280 992 44 '4a4c4e' 'Bahnschrift SemiBold'","")
Edit-Text "$W\vic_show.gd" @('-.862,','-.836,','[.862,','[.836,','Color(.10,.10,.10)','Color(.22,.22,.22)')
