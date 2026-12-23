extends RefCounted
# People: one skinned body on a skeleton, put together from sculpted parts (made by work/make_person.gd).
# Front is -Z, feet at 0, left is -X. A look is shared by everyone who wears it.
const SKIN=["8d5a41","d9a17d","b07652","5a3626","dfb898","c68d68"]
const HAIR=["231b17","3a2519","22160f","7d4f2f","b98d54","77736f","632a18"]
const PANTS=["2b3a55","42597a","6b6148","2c2d30","857a5f","1f2c4a"]
const TOPS=["4c6f68","b98744","8b3630","45617a","cfc9ba","586a45","42474f","5c3550","35608c","1f2023","a3a9ad","7a4a2c"]
const SHOES=["1b1a1b","dddbd5","4b3324","2c3138"]
static var cache={}
static var mats=[]
static var parts={}
static func ready():
	if mats.size(): return
	parts=load("res://person_parts.res").get_meta("parts")
	for path in ["res://person.gdshader","res://person_hair.gdshader"]:
		var m=ShaderMaterial.new()
		m.shader=load(path)
		m.set_shader_parameter("cloth",load("res://person_cloth.res"))
		if mats.is_empty():
			m.set_shader_parameter("face",load("res://person_face.res"))
			m.set_shader_parameter("gear",load("res://person_gear.res"))
		mats.append(m)
static func tone(hex): return Color(hex).srgb_to_linear()
# ---- What a person wears ----
static func build(i,o={}):
	# o: the choices of the player's avatar; everyone else gets a look from their number.
	# Returns rows of [part, colour, second colour, choices].
	var own=not o.is_empty()
	var slim=o.get("slim",i%2==0)
	var s="_1" if slim else "_0"
	var a=posmod(i*7+3,6)+(6 if slim else 0)
	var skin=tone(SKIN[o.get("skin",i*5%6)])
	if own:
		skin=tone(o.skin_hex)
		a=o.face+(6 if slim else 0)
	if i%6 in [0,3] and not own: a=(8 if slim else 2) if i%4<2 else (7 if slim else 4)
	var age=[.15,.45,.1,.95,.05,.55,.0,.1,.0,.75,.05,.35][a]
	var hair=tone(HAIR[o.get("tint",5 if age>.7 else i*3%7)])
	if not own and i%6 in [0,2,3]: hair=tone(HAIR[(i/6)%3 if (i/6)%3!=1 else 0])
	if own: hair=tone(o.hair_hex)
	var pants=tone(o.get("pants",PANTS[(i*7+i/4)%6]))
	var top=tone(o.get("top",TOPS[(i*5+i/3)%12]))
	var other=tone(o.other) if own else tone(TOPS[(i*7+4)%12]).lightened(.18)
	var shoes=tone(o.get("shoes",SHOES[(i/2)%4]))
	# Hair: 0 shaved, 1 cropped, 2 short, 3 curls, 4 bob, 5 long, 6 bun, 7 pony tail
	var style
	if own: style=o.style
	elif slim: style=[5,4,7,3,6,5,7,2][(i/2)%8]
	else: style=[2,1,2,0,3,2,1][(i/2)%7]
	var hat=o.get("hat",TOPS[(i+3)%12] if i%9==3 else "")
	if hat!="": style={0:0,1:1,2:1,3:1,4:4,5:5,6:4,7:7}[style]
	var beard=o.beard if own else (0. if slim else [.08,.9,.14,.35,.06,.75,.2][(i/2)%7])
	var seed_=fposmod(i*.377+(o.face*.13 if own else 0.),1.)
	var lips=0. if not slim else [.55,.0,.85,.65,.0,.95][(i/2)%6]
	var row=[]
	var c=skin
	c.a=lips
	row.append(["head%d"%a,c,hair,[beard,0. if style==0 and slim else (.45 if style==0 else .95),seed_,.75 if slim else .25]])
	# What the upper half wears
	var top_kind
	if own: top_kind=o.kind
	else: top_kind=[3,5,6,7,3,9,4,6,3,7,5,3][(i*5+i/12)%12]
	var plain=[0.,0.,0.,0.]
	var pattern=o.pattern if own else [0,1,3,0,0,4,3,0][(i*3+i/8)%8]
	var gear=func(l,pat=0): return [(l+1)/16.,pat/8.,seed_,0.]
	var under_arm=2
	match top_kind:
		3:
			row.append(["3"+s,top,other,gear.call(0,pattern)])
			under_arm=1
		4: row.append(["4"+s,top,other,[0.,(1 if pattern==1 else 0)/8.,seed_,0.]])
		5: row.append(["5"+s,top,other,gear.call(1,3 if pattern==3 else 0)])
		6:
			var p2=[2,0,5,2][(i/3)%4]
			row.append(["6"+s,top.lerp(Color(.75,.74,.70),.35 if p2!=2 else .0),other if p2==2 else top.darkened(.3),gear.call(2,p2)])
			row.append(["23"+s,top.lerp(Color(.75,.74,.70),.35 if p2!=2 else .0),other,[0.,p2/8.,seed_,0.]])
		7:
			var leather=own or (i/2)%3!=1
			row.append(["7"+s,top.darkened(.35) if leather else top,other,gear.call(3)])
			row.append(["8"+s,other,top,plain])
		9:
			row.append(["9"+s,top.darkened(.45),other,gear.call(4,3)])
			row.append(["8"+s,other,top,plain])
	row.append([str(under_arm)+s,skin,hair,[0.,0.,seed_,0.]])
	if own and o.gloves!="": row[-1].append(tone(o.gloves))
	# Lower half
	var skirt=slim and (o.legs>1 if own else i%8 in [2,4])
	var jeans=posmod(i*7+i/4,6) in [0,1,5] if not own else o.legs==0
	if skirt:
		row.append(["12_1" if (o.legs==2 if own else i%8==2) else "12b_1",pants if i%16<8 else top,other,[0.,(2 if i%3==0 else 0)/8.,seed_,0.]])
		row.append(["13_1",Color(.012,.012,.014),other,plain])
	elif jeans: row.append(["10"+s,pants,other,gear.call(5)])
	else: row.append(["11"+s,pants,other,gear.call(6)])
	if not skirt and top_kind in [7,9]: row.append(["22"+s,tone("2a1a10"),other,plain])
	# Shoes
	var foot=[14,15]
	if own: foot=[[14,15],[16,17],[18,17]][o.foot]
	elif skirt or i%5==2: foot=[18,17]
	elif (not own and i%4 in [0,1] and not jeans): foot=[16,17]
	var pale=shoes.get_luminance()>.2
	row.append([str(foot[0])+s,shoes,other,plain])
	row.append([str(foot[1])+s,Color(.62,.61,.58) if foot[1]==15 else Color(.02,.018,.016),other,plain])
	if hat!="": row.append(["hat",tone(hat),other,plain])
	var tied=hair
	tied.a=style/10.
	if style>0:
		row.append(["hair%d"%style,tied,hair,[0.,1. if hat!="" else 0.,seed_,0.]])
		if hat=="": row.append(["cards%d"%style,tied,hair,[0.,0.,seed_,0.]])
	return row
static func look(i):
	i=posmod(i,36)
	if not cache.has(i): cache[i]=meshes(build(i))
	return cache[i]
static func fill8(c,n):
	var one=PackedByteArray([clampi(int(c.r*255.+.5),0,255),clampi(int(c.g*255.+.5),0,255),clampi(int(c.b*255.+.5),0,255),clampi(int(c.a*255.+.5),0,255)])
	var w=PackedInt32Array()
	w.resize(n)
	w.fill(one.decode_s32(0))
	return w.to_byte_array()
# Edge lengths (m) that decide when each level is shown: near to about 7 m, middle to about 20 m.
const STEPS=[.009,.028]
static func meshes(rows):
	# Joins the parts into one mesh: surface 0 skin and clothes, surface 1 hair.
	ready()
	var m=ArrayMesh.new()
	for side in 2:
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		var v=PackedVector3Array()
		var n=PackedVector3Array()
		var c=PackedColorArray()
		var uv=PackedVector2Array()
		var uv2=PackedVector2Array()
		var rest=PackedFloat32Array()
		var c1=PackedByteArray()
		var c2=PackedByteArray()
		var bones=PackedInt32Array()
		var weights=PackedFloat32Array()
		var levels=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
		for r in rows:
			var hairy=r[0].begins_with("hair") or r[0].begins_with("cards")
			if hairy!=(side==1): continue
			var p=parts[r[0]]
			var base=v.size()
			var size=p[0].size()
			v.append_array(p[0])
			n.append_array(p[1])
			var fill=PackedColorArray()
			fill.resize(size)
			fill.fill(r[1])
			if r.size()>4:
				# Gloves: whatever moves with the hands
				for e in size:
					var held=0.
					for k in 4: if p[5][e*4+k] in [7,13]: held+=p[6][e*4+k]
					if held>.35: fill[e]=r[4]
			c.append_array(fill)
			uv.append_array(p[2])
			uv2.append_array(p[3])
			rest.append_array(p[4])
			c1.append_array(fill8(r[2],size))
			c2.append_array(fill8(Color(r[3][0],r[3][1],r[3][2],r[3][3]),size))
			bones.append_array(p[5])
			weights.append_array(p[6])
			for k in 3:
				var from=p[7][k]
				var to=PackedInt32Array()
				to.resize(from.size())
				for e in from.size(): to[e]=from[e]+base
				levels[k].append_array(to)
		if v.is_empty(): continue
		a[Mesh.ARRAY_VERTEX]=v
		a[Mesh.ARRAY_NORMAL]=n
		a[Mesh.ARRAY_COLOR]=c
		a[Mesh.ARRAY_TEX_UV]=uv
		a[Mesh.ARRAY_TEX_UV2]=uv2
		a[Mesh.ARRAY_CUSTOM0]=rest
		a[Mesh.ARRAY_CUSTOM1]=c1
		a[Mesh.ARRAY_CUSTOM2]=c2
		a[Mesh.ARRAY_BONES]=bones
		a[Mesh.ARRAY_WEIGHTS]=weights
		a[Mesh.ARRAY_INDEX]=levels[0]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{STEPS[0]:levels[1],STEPS[1]:levels[2]},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT|Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT|Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
		m.surface_set_material(m.get_surface_count()-1,mats[side])
	return m
# ---- Skeleton ----
const BONES=["Hips","Spine","Chest","Neck","Head","ArmL","ForeL","HandL","LegL","ShinL","FootL","ArmR","ForeR","HandR","LegR","ShinR","FootR"]
const PARENT=[-1,0,1,2,3,2,5,6,0,8,9,2,11,12,0,14,15]
const ARM_OUT=.13
static func joint(b,slim):
	# Where each joint sits when the person stands, in metres.
	var sx=.160 if slim else .180
	match b:
		0: return Vector3(0,.955,.012)
		1: return Vector3(0,1.075,.022)
		2: return Vector3(0,1.225,.028)
		3: return Vector3(0,1.462,.030)
		4: return Vector3(0,1.556,.012)
	var f=1. if b>10 else -1.
	match (b-5)%6:
		0: return Vector3(f*sx,1.415,.016)
		1: return Vector3(f*(sx+.293*sin(ARM_OUT)),1.415-.293*cos(ARM_OUT),.022)
		2: return Vector3(f*(sx+.546*sin(ARM_OUT)),1.415-.546*cos(ARM_OUT),.004)
		3: return Vector3(f*(.092 if slim else .09),.915,.006)
		4: return Vector3(f*(.087 if slim else .09),.492,.004)
	return Vector3(f*(.083 if slim else .092),.082,.026)
static func under(b):
	# This bone and everything that hangs from it.
	var out=[]
	for i in 17:
		var q=i
		while q>=0 and q!=b: q=PARENT[q]
		if q==b: out.append(i)
	return out
static func bits(list):
	var m=0
	for b in list: m|=1<<b
	return m
static var skins={}
static func skeleton(slim):
	var s=Skeleton3D.new()
	for b in 17:
		s.add_bone(BONES[b])
		s.set_bone_parent(b,PARENT[b])
		var at=joint(b,slim)-(joint(PARENT[b],slim) if b else Vector3.ZERO)
		s.set_bone_rest(b,Transform3D(Basis.IDENTITY,at))
		s.set_bone_pose_position(b,at)
	if not skins.has(slim):
		var k=Skin.new()
		for b in 17: k.add_bind(b,Transform3D(Basis.IDENTITY,-joint(b,slim)))
		skins[slim]=k
	return s
static func dress(n,i):
	var slim=posmod(i,36)%2==0
	wear(n,look(i),slim,(.955 if slim else 1.02)+.03*sin(i*3.6))
	n.set_meta("look",i)
	put(n,"girth",[.0,.006,.018,-.004,.010,.030,.002,.014][posmod(i*5+i/8,8)])
static func wear(n,m,slim,size):
	n.scale=Vector3.ONE*size
	var s=skeleton(slim)
	n.add_child(s)
	var b=MeshInstance3D.new()
	s.add_child(b)
	b.mesh=m
	b.skin=skins[slim]
	b.skeleton=NodePath("..")
	b.visibility_range_end=190
	n.set_meta("rig",s)
	n.set_meta("body",b)
	n.set_meta("slim",slim)
	n.set_meta("gone",0)
	n.set_meta("hits",[])
	turn(s,0,Vector3.ZERO)
	gait(n,0.,0.)
# ---- Movement ----
static func turn(s,b,e): s.set_bone_pose_rotation(b,Quaternion.from_euler(e))
static func settle(n,s,lift=0.):
	# The hips drop until the lower foot stands on the ground.
	var slim=n.get_meta("slim")
	var low=0.
	for b in [8,14]:
		var q=s.get_bone_pose_rotation(b)
		var p=q*(joint(b+1,slim)-joint(b,slim)+s.get_bone_pose_rotation(b+1)*(joint(b+2,slim)-joint(b+1,slim)))
		low=minf(low,joint(b,slim).y+p.y-joint(b+2,slim).y) if b==14 else joint(b,slim).y+p.y-joint(b+2,slim).y
	s.set_bone_pose_position(0,joint(0,slim)+Vector3(0,lift-low,0))
static func gait(n,phase,swing):
	# phase runs one full turn every two steps; swing 0 stands, .42 walks, 1 runs in fear.
	var s=n.get_meta("rig")
	var run=smoothstep(.55,.95,swing)
	var amp=lerpf(swing,.64,run)
	for j in 2:
		var p=phase+j*PI
		var f=j*2-1.
		var leg=8+j*6
		var arm=5+j*6
		var fly=pow(maxf(0.,cos(p+.35)),1.5)
		turn(s,leg,Vector3(amp*sin(p)+amp*.12+run*.12,0,f*.012))
		turn(s,leg+1,Vector3(-(.04+amp*(1.75+run*.45)*fly+amp*.28*maxf(0.,sin(p-.9))),0,0))
		# The heel lands first, then the foot rolls over the toes.
		turn(s,leg+2,Vector3(amp*(.42*maxf(0.,sin(p))-.75*maxf(0.,-sin(p-.35)))+.03,-f*.09,0))
		var fold=lerpf(.16+swing*(.50-.35*sin(p)),1.55-.35*sin(p),run)
		turn(s,arm,Vector3(-amp*lerpf(.80,.95,run)*sin(p)-run*.15,0,f*run*.10))
		turn(s,arm+1,Vector3(fold,f*.25,0))
		turn(s,arm+2,Vector3(.05,0,-f*.06))
	var sway=sin(phase)*amp
	turn(s,0,Vector3(-run*.13,sway*.12,cos(phase)*amp*.05))
	turn(s,1,Vector3(-amp*.03-run*.08,-sway*.12,-cos(phase)*amp*.05))
	turn(s,2,Vector3(-run*.06,-sway*.16,0))
	turn(s,3,Vector3(run*.12,sway*.08,0))
	turn(s,4,Vector3(run*.10,sway*.08,0))
	settle(n,s,run*.05*absf(cos(phase)))
static func surf(n):
	# Side-on over a skateboard: knees bent, arms out for balance.
	var s=n.get_meta("rig")
	for j in 2:
		var f=j*2-1.
		turn(s,8+j*6,Vector3(.42,0,f*.30))
		turn(s,9+j*6,Vector3(-.72,0,0))
		turn(s,10+j*6,Vector3(.30,0,-f*.26))
		turn(s,5+j*6,Vector3(.12+f*.1,0,f*.85))
		turn(s,6+j*6,Vector3(.45,0,f*.10))
		turn(s,7+j*6,Vector3.ZERO)
	turn(s,0,Vector3(-.16,0,0))
	turn(s,1,Vector3(-.10,.18,0))
	turn(s,2,Vector3(.02,.22,0))
	turn(s,3,Vector3(.10,.28,0))
	turn(s,4,Vector3(.08,.30,0))
	settle(n,s)
static func seat(n,bike=false):
	# At the wheel, or astride a bike. The hips stay where they stand.
	var s=n.get_meta("rig")
	for j in 2:
		var f=j*2-1.
		turn(s,8+j*6,Vector3(1.02 if bike else 1.38,0,f*(.30 if bike else .05)))
		turn(s,9+j*6,Vector3(-1.25 if bike else -1.05,0,0))
		turn(s,10+j*6,Vector3(.2,0,0))
		turn(s,5+j*6,Vector3(.95 if bike else .78,0,-f*.08))
		turn(s,6+j*6,Vector3(.16 if bike else .62,0,-f*.06))
		turn(s,7+j*6,Vector3(-.1,0,0))
	for b in 5: turn(s,b,Vector3(-.10 if bike and b in [1,2] else (.12 if bike and b in [3,4] else 0.),0,0))
	s.set_bone_pose_position(0,joint(0,n.get_meta("slim")))
static func dive(n,open,t):
	# Falling flat with arms and legs spread, or hanging under a parachute.
	var s=n.get_meta("rig")
	for j in 2:
		var f=j*2-1.
		var w=sin(t*3.+j*2.)*.05
		turn(s,8+j*6,Vector3(.12+w,0,f*.10) if open else Vector3(-.10+w,0,f*.32))
		turn(s,9+j*6,Vector3(-.22 if open else -.75,0,0))
		turn(s,10+j*6,Vector3(-.5,0,0))
		turn(s,5+j*6,Vector3(.15,0,f*2.45) if open else Vector3(-.2+w,0,f*1.45))
		turn(s,6+j*6,Vector3(.2,0,f*.35) if open else Vector3(.1,0,f*.9))
		turn(s,7+j*6,Vector3.ZERO)
	for b in 5: turn(s,b,Vector3(.10 if not open and b in [1,2,3,4] else 0.,0,0))
	s.set_bone_pose_position(0,joint(0,n.get_meta("slim")))
# ---- Damage ----
static func wound(n,bone,local_point,size):
	# A bloody wound at a point of that bone's rest space; the ninth replaces the first.
	var b=BONES.find(bone) if bone is String or bone is StringName else bone
	var hits=n.get_meta("hits")
	var p=joint(b,n.get_meta("slim"))+local_point
	var k=n.get_meta("next_hit",0)
	n.set_meta("next_hit",(k+1)%8)
	var v=Vector4(p.x,p.y,p.z,size)
	if k<hits.size(): hits[k]=v
	else: hits.append(v)
	put(n,"wound%d"%k,v)
static func soak(n,amount): put(n,"soaked",clampf(amount,0.,1.))
static func clean(n):
	for k in 8: put(n,"wound%d"%k,Vector4.ZERO)
	n.set_meta("hits",[])
	n.set_meta("next_hit",0)
	n.set_meta("gone",0)
	put(n,"gone",0)
	n.get_meta("body").skin=skins[n.get_meta("slim")]
	put(n,"soaked",0.)
	expression(n,0)
	for c in n.get_meta("rig").get_children():
		if c.has_meta("stump"): c.queue_free()
static func put(n,key,v): n.get_meta("body").set_instance_shader_parameter(key,v)
static func expression(n,k): put(n,"mood",float(k))
static func sever(n,bone):
	var b=BONES.find(bone)
	var gone=n.get_meta("gone")|bits(under(b))
	n.set_meta("gone",gone)
	put(n,"gone",gone)
	rebind(n,gone,-1)
	stump(n,b,false)
static func rebind(n,gone,onto):
	# Cloth on the border still leans on bones that are gone: let it follow the bone that is left.
	var slim=n.get_meta("slim")
	var key=[slim,gone,onto]
	if not skins.has(key):
		var k=Skin.new()
		for b in 17:
			var q=b
			if (gone>>b)&1:
				q=onto
				if q<0:
					q=b
					while (gone>>q)&1 and PARENT[q]>=0: q=PARENT[q]
			k.add_bind(q,Transform3D(Basis.IDENTITY,-joint(q,slim)))
		skins[key]=k
	n.get_meta("body").skin=skins[key]
static func piece(n,bone):
	# The part that came off, posed as it was; its rig keeps the person's own bone positions.
	var b=BONES.find(bone)
	var o=Node3D.new()
	var from=n.get_meta("rig")
	wear(o,n.get_meta("body").mesh,n.get_meta("slim"),n.scale.x)
	var to=o.get_meta("rig")
	for q in 17: to.set_bone_pose(q,from.get_bone_pose(q))
	var gone=((1<<17)-1)&~bits(under(b))|n.get_meta("gone")
	o.set_meta("gone",gone)
	o.set_meta("look",n.get_meta("look",0))
	put(o,"gone",gone)
	rebind(o,gone,b)
	for k in n.get_meta("hits").size(): put(o,"wound%d"%k,n.get_meta("hits")[k])
	o.set_meta("hits",n.get_meta("hits").duplicate())
	put(o,"soaked",.35)
	if b==4: expression(o,2)
	stump(o,b,true)
	return o
static func stump(n,b,far):
	# Raw flesh and bone over the open end. far: on the part that flew off.
	var s=n.get_meta("rig")
	var a=BoneAttachment3D.new()
	s.add_child(a)
	a.bone_idx=b if far else PARENT[b]
	a.set_meta("stump",b)
	var m=MeshInstance3D.new()
	a.add_child(m)
	m.mesh=raw_end()
	var r=.052 if b==4 else (.050 if (b-5)%6==0 else (.041 if (b-5)%6==1 else (.080 if (b-5)%6==3 else .055)))
	m.scale=Vector3(r,r,r)
	if not far:
		m.position=joint(b,n.get_meta("slim"))-joint(PARENT[b],n.get_meta("slim"))
		if b!=4: m.rotation.x=PI
	elif b==4: m.rotation.x=PI
	m.visibility_range_end=60.
static var raw_mesh
static func raw_end():
	# One torn end for every limb, radius 1: ragged muscle, a broken bone and hanging shreds. The cut faces up.
	if raw_mesh!=null: return raw_mesh
	ready()
	var rng=RandomNumberGenerator.new()
	rng.seed=9
	var v=PackedVector3Array()
	var bony=PackedFloat32Array()
	var rows=[]
	# Radius, height, share of bone from the rim to the middle
	for q in [[.92,-.55,0.],[.95,-.12,0.],[.88,.08,0.],[.72,.05,0.],[.45,.14,0.],[.32,.06,0.],[.27,.10,1.],[.26,.42,1.],[.17,.46,1.],[.12,.20,.4]]:
		var row=[]
		for j in 20:
			var u=j*TAU/20.
			var k=(rng.randf()-.5)*(.16 if q[2]==0. else .05)
			var y=q[1]+(rng.randf()-.5)*(.26 if q[2]==0. else (.22 if q[1]>.3 else .04))
			row.append(Vector3(cos(u)*(q[0]+k),y,sin(u)*(q[0]+k)))
		rows.append([row,q[2]])
	for i in rows.size()-1:
		for j in 20:
			var a=rows[i][0][j]
			var b=rows[i][0][(j+1)%20]
			var c=rows[i+1][0][j]
			var d=rows[i+1][0][(j+1)%20]
			v.append_array(PackedVector3Array([a,b,c,b,d,c]))
			bony.append_array(PackedFloat32Array([rows[i][1],rows[i][1],rows[i+1][1],rows[i][1],rows[i+1][1],rows[i+1][1]]))
	for j in 9:
		# Shreds of skin and sinew
		var u=j*TAU/9.+rng.randf()*.5
		var o=Vector3(cos(u),0,sin(u))
		var t=Vector3(-sin(u),0,cos(u))*rng.randf_range(.08,.20)
		var top=o*rng.randf_range(.75,1.02)
		v.append_array(PackedVector3Array([top-t,top+t,o*1.12+t*.6+Vector3.UP*rng.randf_range(.2,.45),top-t,o*1.12+t*.6+Vector3.UP*.3,o*rng.randf_range(.95,1.15)+Vector3.UP*rng.randf_range(.30,.60)]))
		for k in 6: bony.append(0.)
	var n=PackedVector3Array()
	n.resize(v.size())
	for i in range(0,v.size(),3):
		var f=(v[i+2]-v[i]).cross(v[i+1]-v[i]).normalized()
		for k in 3: n[i+k]=(f+v[i+k]*Vector3(.6,.4,.6)).normalized()
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	var c=PackedColorArray()
	var uv=PackedVector2Array()
	var uv2=PackedVector2Array()
	var rest=PackedFloat32Array()
	for i in v.size():
		c.append(Color(1,1,1,bony[i]))
		uv.append(Vector2.ZERO)
		uv2.append(Vector2(11.9,20))
		rest.append_array(PackedFloat32Array([v[i].x,v[i].y,v[i].z,0]))
	a[Mesh.ARRAY_COLOR]=c
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=uv2
	a[Mesh.ARRAY_CUSTOM0]=rest
	raw_mesh=ArrayMesh.new()
	raw_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	raw_mesh.surface_set_material(0,mats[0])
	return raw_mesh
