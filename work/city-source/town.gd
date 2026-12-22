extends Node3D
const ink="193447"
const gold="ffb440"
const white="fff2d4"
const mint="298e88"
const red="e45537"
const wood="ae6542"
const glass="37637a"
const road="505967"
const colors=[red,mint,gold,"7998bf","bd6461","477f9a","e6a568"]
var batch={}
var meshes={}
var walls=[]
var cam=Camera3D.new()
var sun=DirectionalLight3D.new()
var env=Environment.new()
var ui=Control.new()
var edit=LineEdit.new()
var places={"home":Vector3(10,0,66),"bakery":Vector3(10,0,-9),"club":Vector3(100,0,-85),"runway":Vector3(130,0,-84),"roof":Vector3(-40,6,35),"tunnel":Vector3(-100,0,22),"pier":Vector3(-166,0,0)}
var spawn=Vector3(2.6,0,73)
var pos=spawn
var yaw=0.0
var pitch=0.0
var look=0.0
var speed=0.0
var vy=0.0
var ride=-1
var cars=[]
var types=[]
var rotors=[]
var people=[]
var traffic=[]
var elapsed=0.0
var hour=8.5
var pin=""
var framed
var photo=false
var message=""
var ttl=0.0
var page=""
var third=false
var builds=[]
var selection=0
var parts=["Cedar crate","Planter","Bench","Lantern","Stone","Hedge"]
var sounds=[]
var gun_sound=AudioStreamPlayer.new()
var breeze=AudioStreamPlayer.new()
var audio=AudioStreamPlayer.new()
var phase=0.0
var bell=0.0
var muted=false
var hidden_ui=false
var rng=RandomNumberGenerator.new()
func node(p,parent=self):
	var n=Node3D.new()
	parent.add_child(n)
	n.position=p
	return n
func soft_box():
	var box_mesh=BoxMesh.new()
	box_mesh.subdivide_width=7
	box_mesh.subdivide_height=7
	box_mesh.subdivide_depth=7
	var a=box_mesh.get_mesh_arrays()
	var vs=a[Mesh.ARRAY_VERTEX]
	var ns=a[Mesh.ARRAY_NORMAL]
	for i in vs.size():
		var v=vs[i]
		var inner=v.clamp(Vector3.ONE*-.375,Vector3.ONE*.375)
		ns[i]=(v-inner).normalized()
		vs[i]=inner+ns[i]*.125
	a[Mesh.ARRAY_VERTEX]=vs
	a[Mesh.ARRAY_NORMAL]=ns
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return result
func shape(p,s,c,parent=null,k=0,r=Vector3.ZERO):
	if k==0 and parent!=null and s.length()<10: k=4
	var id=str(k)+c
	if not meshes.has(id):
		var m
		if k==6: m=QuadMesh.new()
		elif k==0: m=BoxMesh.new()
		elif k==4: m=soft_box()
		elif k==1:
			m=SphereMesh.new()
			m.height=1
			m.radial_segments=10
			m.rings=5
		else:
			m=CylinderMesh.new()
			m.height=1
			m.radial_segments=12
			if k==3: m.top_radius=0
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(c)
		mat.roughness=0.78
		if c=="fff39c" or c=="49ffdf":
			mat.emission_enabled=true
			mat.emission=Color(c)
		if k==0 and c in [road,"cabfae","b8b7ac","c17e63","90b961","e1ad80"]:
			var slot=0 if c==road else (3 if c=="90b961" else (2 if c in ["c17e63","e1ad80"] else 1))
			mat.albedo_texture=tiles[slot]
			mat.albedo_color=Color("bebfc1") if slot==3 else Color.WHITE
			mat.uv1_triplanar=true
			mat.uv1_world_triplanar=true
			mat.uv1_scale=Vector3.ONE*[.23,.22,.16,.18][slot]
			mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if k==6:
			mat.albedo_texture=preload("res://elm.png")
			mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold=.46
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if c==glass:
			mat.metallic=.52
			mat.roughness=.22
		if k==4 and c not in [dark,ink,wood]:
			mat.roughness=.31
			mat.metallic=.21
		if k==4: m.surface_set_material(0,mat)
		else: m.material=mat
		meshes[id]=m
	var t=Transform3D(Basis.from_euler(r).scaled_local(s),p)
	if parent==null:
		if not batch.has(id): batch[id]=[]
		batch[id].append(t)
		return
	var obj=MeshInstance3D.new()
	parent.add_child(obj)
	obj.mesh=meshes[id]
	obj.transform=t
func bake():
	for id in batch:
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=meshes[id]
		m.instance_count=batch[id].size()
		for j in m.instance_count: m.set_instance_transform(j,batch[id][j])
		var inst=MultiMeshInstance3D.new()
		inst.multimesh=m
		if id.begins_with("6"): inst.visibility_range_end=900
		add_child(inst)
	batch.clear()
func solid(p,s,c):
	shape(p,s,c)
	walls.append([Rect2(p.x-s.x/2,p.z-s.z/2,s.x,s.z),p.y-s.y/2,p.y+s.y/2])
func sign3(p,txt,size=0.016,a=0.0,c=white):
	var l=Label3D.new()
	add_child(l)
	l.position=p
	l.rotation.y=a
	l.font_size=64
	l.pixel_size=size
	l.modulate=Color(c)
	l.outline_size=0
	l.text=txt
	l.double_sided=true
func tree(x,z):
	var height=rng.randf_range(6.5,10.4)
	elm(Vector3(x,0,z),height)
func elm(p,h):
	var r=sin(p.x*31+p.z*.718)
	var col="a9c79b" if r<-.3 else ("dedda9" if r>.56 else "b3caab")
	for i in 3:
		shape(p+Vector3.UP*h*.5,Vector3(h*.89,h,1),col,null,6,Vector3(0,r+i*PI/3,0))
func street(x,z,length,vertical):
	var d=Vector3(0,0,1) if vertical else Vector3(1,0,0)
	var side=Vector3(d.z,0,d.x)
	var p=Vector3(x,0,z)
	shape(p-Vector3(0,.08,0),d*length+side*11+Vector3(0,.16,0),road)
	for i in [-1,1]:
		shape(p+side*i*6.8,d*length+side*2.6+Vector3(0,.16,0),"cabfae")
		shape(p+side*i*5.22+Vector3(0,.013,0),d*length+side*.09+Vector3(0,.015,0),white)
	for j in range(-int(length/2)+3,int(length/2),6):
		var q=p+d*j
		if vertical and abs(q.z)<6: continue
		shape(q+Vector3(0,.018,0),d*2.7+side*.13+Vector3(0,.02,0),gold)
		if j%24 in [3,-21] or (j+int(length/2)-3)%30==0:
			var t=q+side*5.7
			street_lights.append(t+Vector3(0,4.7,0)-side*1.2)
			shape(t+Vector3(0,2.6,0),Vector3(.14,5.2,.14),ink,null,2)
			shape(t+Vector3(0,5.2,0)-side*.6,Vector3(.25,.16,.25)+side*1.5,ink)
			shape(t+Vector3(0,5,0)-side*1.2,Vector3(.5,.25,.5),"fff39c",null,1)
func house(x,z,i):
	var h=6+3*(i%3)
	var base=Vector3(x,0,z)
	solid(base+Vector3(0,h*.5,0),Vector3(12,h,12),["e1ad80","efcd94","c17e63","8bafb2","efdcbc"][i%5])
	for y in range(2,h,3):
		for j in [-4,-1.4,1.4,4]:
			for f in [-1,1]:
				for d in [Vector3(j,y,6*f),Vector3(6*f,y,j)]:
					var ax=Vector3(1,0,.08) if abs(d.z)==6 else Vector3(.08,0,1)
					shape(base+d,ax*1.56+Vector3(0,1.78,0),glass)
					shape(base+d-Vector3(0,.9,0),ax*2+Vector3(.19,.14,.19),white)
					shape(base+d,Vector3(.17,1.8,.17),white)
	shape(base+Vector3(0,h,0),Vector3(12.7,.45,12.7),ink)
	shape(base+Vector3(0,h+.55,0),Vector3(11,.85,11),["984a34","58707c"][i%2])
	shape(base+Vector3(4,h+1,3),Vector3(1,2.7,1),"a25b44")
	for f in [-1,1]:
		shape(base+Vector3(0,1.3,6.1*f),Vector3(1.5,2.6,.22),mint)
		shape(base+Vector3(0,2.8,6.4*f),Vector3(2.5,.25,1.1),white)
func shop(x,z,title,c):
	var b=Vector3(x,0,z)
	shape(b,Vector3(14,.14,10),"d79c68")
	solid(b+Vector3(0,2,-5),Vector3(14,4,.25),white)
	for f in [-1,1]:
		solid(b+Vector3(f*7,2,0),Vector3(.25,4,10),white)
		solid(b+Vector3(f*4.2,.55,5),Vector3(5.6,1.1,.25),c)
		for j in range(3,7): shape(b+Vector3(f*j,2,5),Vector3(.1,2,.14),c)
		shape(b+Vector3(f*4,1.2,5),Vector3(5.8,.15,.5),white)
		for j in 3:
			shape(b+Vector3(f*(3+j),1.5,5.1),Vector3(.48,.6,.48),"628942",null,1)
			shape(b+Vector3(f*(3+j),1.81,5.1),Vector3(.32,.28,.32),red,null,1)
	solid(b+Vector3(0,3.55,5),Vector3(14,1.3,.4),c)
	solid(b+Vector3(0,4.35,0),Vector3(15,.4,11),ink)
	sign3(b+Vector3(0,3.62,5.23),title,.011)
	for j in range(-10,11):
		shape(b+Vector3(j*.66,2.92,5.7),Vector3(.66,.15,1.5),white if j%2 else c,null,0,Vector3(.21,0,0))
	solid(b+Vector3(1,.53,-1),Vector3(6,1.06,1.1),wood)
	shape(b+Vector3(1,1.1,-1),Vector3(6.3,.12,1.3),white)
	for j in 4:
		shape(b+Vector3(0,.6+j*.85,-4.6),Vector3(10,.11,.8),wood)
		for i in 12:
			shape(b+Vector3(i*.76-4.2,.9+j*.85,-4.55),Vector3(.62,.42,.55),gold if c==red else colors[(j+i)%7],null,1 if c==red else 0)
	for j in [-4,0,4]:
		shape(b+Vector3(j,3.7,1),Vector3(.56,.46,.56),"fff39c",null,1)

func world():
	make_land()
	shape(Vector3(0,-3,0),Vector3(65000,3,65000),"358eae")
	for i in 64:
		var a=i*2.4
		var d=rng.randf_range(28200,33000)
		shape(Vector3(cos(a)*d,-25,sin(a)*d),Vector3(220,rng.randf_range(110,350),220),"689095",null,3)
		rng.randf();rng.randf();rng.randf()
	for x in [-100,0,100]: street(x,0,171,true)
	for z in [-80,0,80]: street(0,z,211 if z else 366,false)
	for x in [-100,0,100]:
		for z in [-80,0,80]:
			shape(Vector3(x,.052,z),Vector3(16.4,.12,16.4),road)
			for f in [-1,1]:
				for j in range(-4,5): shape(Vector3(x+j,.127,z+f*6),Vector3(.5,.02,1.7),white)
			var t=Vector3(x-6,0,z-6)
			shape(t+Vector3(0,1.75,0),Vector3(.09,3.5,.09),ink)
			shape(t+Vector3(0,3.3,0),Vector3(3.6,.61,.1),mint)
			sign3(t+Vector3(0,3.3,.06),{-80:"Pilot Way",0:"Baker St",80:"Old York Rd"}[z],.006)
	shop(10,-16,"BUTTERCUP   /   BAKERY",red)
	shop(10,59,"100    OLD YORK    •    WORKSHOP",mint)
	shop(100,-92,"SUNHAVEN    FLYING CLUB",glass)
	for x in [-123,-82,-65,-48,-31,-15,16,34,52,70,84]:
		for z in [-100,-60,-39,-17,17,39,60,101]:
			if (x==16 and z in [-17,60]) or (x<0 and x>-90 and z in [17,39,60]) or (x==-123 and z==39): continue
			house(x,z,rng.randi_range(0,99))
	for i in 470:
		var x=rng.randf_range(-186,182)
		var z=rng.randf_range(-210,210)
		if abs(z)<10 or abs(x)<10 or (x>106 and x<159): continue
		if abs(z)>115 or x < -135 or x>160: tree(x,z)
	for z in [-90,-70,-10,10,70,90]:
		for x in [-129,-88,-68,-48,-28,-11,23,42,60,79,90]:
			tree(x,z)
	for z in range(-60,65,16):
		for x in [-110,-90,-10,90]: tree(x,z)
	# West garage and pedestrian promenade
	shape(Vector3(-43,0,36),Vector3(44,.1,32),road)
	solid(Vector3(-43,5.82,36),Vector3(44,.36,32),"b8b7ac")
	for x in [-64,-22]:
		for z in range(21,53,10): solid(Vector3(x,3,z),Vector3(.8,6,.8),white)
	for x in range(-62,-23,4): shape(Vector3(x,6.03,25),Vector3(.12,.04,6),white)
	shape(Vector3(-40,2.88,62),Vector3(7,.24,20.88),road,null,0,Vector3(.29146,0,0))
	for x in [-44,-36]: shape(Vector3(x,3.12,62),Vector3(.35,.6,20.88),white,null,0,Vector3(.29146,0,0))
	sign3(Vector3(-53,5.31,52.2),"SUNSET   PARKING",.014)
	shape(Vector3(-53,5.35,52),Vector3(12,1.25,.35),mint)
	for x in [-107,-93]: solid(Vector3(x,3,40),Vector3(1,6,28),ink)
	solid(Vector3(-100,6,40),Vector3(15,1,28),ink)
	for z in range(28,54,4): shape(Vector3(-100,5.45,z),Vector3(3,.1,.25),"fff39c")
	for i in 45: shape(Vector3(-181-i*.85,0,0),Vector3(.82,.3,6),wood)
	shape(Vector3(130,.02,0),Vector3(18,.12,394),road)
	shape(Vector3(115,.013,-80),Vector3(23,.1,15),road)
	for j in range(-185,190,10):
		shape(Vector3(130,.1,j),Vector3(.35,.02,5),white)
		for x in [121,139]: shape(Vector3(x,.25,j),Vector3(.25,.4,.25),"fff39c")
	for x in [124,126,128,132,134,136]: shape(Vector3(x,.1,-182),Vector3(1,.02,10),white)
	shape(Vector3(111,.1,-61),Vector3(16,.15,16),glass)
	for x in [109,113]: shape(Vector3(x,.19,-61),Vector3(.7,.04,7),white)
	shape(Vector3(111,.19,-61),Vector3(4,.04,.7),white)
	bake()
func vehicle(p,k,c,a=0.0,npc=false):
	var n=node(p)
	n.rotation.y=a
	var rotor=node(Vector3.ZERO,n)
	if k==0:
		shape(Vector3(0,.66,0),Vector3(1.97,.63,4.12),c,n)
		shape(Vector3(0,.96,.25),Vector3(1.9,.22,2.62),c,n)
		shape(Vector3(0,1.77,.27),Vector3(1.87,.09,2.1),c,n)
		shape(Vector3(0,1.04,1.5),Vector3(1.9,.13,.9),c,n)
		shape(Vector3(0,.67,-2.07),Vector3(1,.27,.03),ink,n)
		shape(Vector3(0,.63,2.08),Vector3(.55,.22,.04),white,n)
		for f in [-1,1]:
			shape(Vector3(f*.72,.78,-2.07),Vector3(.42,.22,.06),"fff39c",n)
			shape(Vector3(f*.7,.84,2.07),Vector3(.51,.2,.04),"ce2d28",n)
			shape(Vector3(f*1.05,1.2,-.77),Vector3(.29,.14,.2),c,n)
			shape(Vector3(f*.45,1.16,.5),Vector3(.65,.65,.18),ink,n)
			for j in [-1,1]:
				shape(Vector3(f*.87,1.3,.25+j*1.16),Vector3(.1,.88,.11),ink,n)
				shape(Vector3(f*.95,.4,j*1.32),Vector3(.77,.28,.77),"17222b",n,2,Vector3(0,0,PI/2))
				shape(Vector3(f*1.1,.4,j*1.32),Vector3(.42,.04,.42),white,n,2,Vector3(0,0,PI/2))
		shape(Vector3(0,1,-.85),Vector3(1.74,.23,.44),ink,n)
		for i in 14:
			var a1=i*TAU/14
			shape(Vector3(-.38+.18*sin(a1),1.1+.18*cos(a1),-.52),Vector3(.096,.03,.04),ink,n,0,Vector3(0,0,-a1))
		if not npc:
			var tint=MeshInstance3D.new()
			n.add_child(tint)
			tint.mesh=BoxMesh.new()
			tint.scale=Vector3(1.72,.66,2.28)
			tint.position=Vector3(0,1.37,.25)
			var window=StandardMaterial3D.new()
			window.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			window.albedo_color=Color(.12,.24,.29,.28)
			window.roughness=.16
			tint.material_override=window
		if npc: shape(Vector3(0,1.32,.26),Vector3(1.74,.6,2.31),glass,n)
	else:
		shape(Vector3(0,.87,0),Vector3(1.68,.88,3.6),c,n,1)
		shape(Vector3(0,1.2,2.8),Vector3(.4,.44,4.7),c,n)
		shape(Vector3(0,1.92,4.82),Vector3(.16,1.65,1),c,n)
		shape(Vector3(0,1.46,4.52),Vector3(3,.11,.75),white,n)
		shape(Vector3(0,1.43,.63),Vector3(1.33,1.35,.53),ink,n)
		shape(Vector3(0,1.31,-.86),Vector3(1.24,.36,.47),ink,n)
		shape(Vector3(0,2.22,0),Vector3(1.65,.11,2.1),white,n)
		for f in [-1,1]:
			shape(Vector3(f*.74,1.66,-.92),Vector3(.075,1.2,.09),ink,n)
			shape(Vector3(f*.86,.49,0),Vector3(.1,1,.12),ink,n)
			if k==1:
				shape(Vector3(f*.86,.31,0),Vector3(.55,.21,.55),ink,n,2,Vector3(0,0,PI/2))
				shape(Vector3(f*3,2.25,0),Vector3(5.9,.17,1.55),c,n)
				shape(Vector3(f*5.46,2.25,0),Vector3(.42,.2,1.6),white,n)
			else: shape(Vector3(f*.86,.11,0),Vector3(.14,.16,3.5),ink,n)
		rotor.position=Vector3(0,1,-1.84) if k==1 else Vector3(0,2.6,0)
		shape(Vector3.ZERO,Vector3(2.6,.07,.055) if k==1 else Vector3(10,.06,.21),ink,rotor)
		shape(Vector3.ZERO,Vector3(.32,.32,.32),gold,rotor,1)
	if not npc:
		cars.append(n)
		types.append(k)
		rotors.append(rotor)
	return n
func person(p,i):
	var n=node(p)
	var skin=["8e573c","e8a474","bd7756"][i%3]
	for f in [-1,1]:
		shape(Vector3(.13*f,.46,0),Vector3(.2,.84,.22),ink,n)
	for f in [-1,1]:
		shape(Vector3(.32*f,1,0),Vector3(.14,.58,.18),skin,n)
		shape(Vector3(.31*f,1.21,0),Vector3(.2,.27,.27),colors[i%7],n)
		shape(Vector3(.13*f,.1,-.05),Vector3(.22,.15,.34),white,n)
	shape(Vector3(0,1.08,0),Vector3(.54,.69,.36),colors[i%7],n)
	shape(Vector3(0,1.64,0),Vector3(.43,.53,.44),skin,n,1)
	shape(Vector3(0,1.8,.025),Vector3(.49,.3,.49),"492f2b",n,1)
	for f in [-1,1]: shape(Vector3(.086*f,1.65,-.21),Vector3(.042,.058,.04),ink,n)
	return n
func residents():
	for i in 18:
		var z=[-6.8,6.8,73,-73,87,-87][i%6]
		people.append([person(Vector3(0,.1,z),i),i,z])
	for i in 7:
		traffic.append(vehicle(Vector3.ZERO,0,colors[i],0,true))
	for p in [Vector3(10,0,-18),Vector3(100,0,-94)]:
		person(p,3).rotation.y=PI
	vehicle(Vector3(17,0,-5),0,"3273ad",PI*.5,true)
	people.append([person(Vector3(17,0,-6),2),18,-6])
func motion():
	for t in people:
		var n=t[0]
		var old=n.position
		if t[1]==18:
			var q=abs(fmod(elapsed,42)-21)
			n.position=Vector3(17,0,-6).lerp(Vector3(10,0,-9),clampf((21-q)/6,0,1)).lerp(Vector3(10,0,-15),clampf((15-q)/5,0,1))
			n.visible=q<20
		else: n.position.x=82*sin(elapsed*.021+t[1]*.79)
		if old.distance_to(n.position)>.00001:
			n.rotation.y=atan2(old.x-n.position.x,old.z-n.position.z)
			n.get_child(0).rotation.x=.5*sin(elapsed*9+t[1])
			n.get_child(1).rotation.x=-n.get_child(0).rotation.x
	for i in traffic.size():
		var n=traffic[i]
		var points=[Vector3(-97.5,0,-77.5),Vector3(97.5,0,-77.5),Vector3(97.5,0,77.5),Vector3(-97.5,0,77.5)]
		var d=fmod(elapsed*7+i*100,700)
		for j in 4:
			var a=points[j]
			var b=points[(j+1)%4]
			if d<a.distance_to(b):
				n.position=a.move_toward(b,d)
				n.rotation.y=atan2(a.x-b.x,a.z-b.z)
				break
			d-=a.distance_to(b)

var savefile="user://city.save"
var frame_path="user://city-postcard.png"
var last_save=0.0
var lamps=[]
var street_lights=[]
var hand=Node3D.new()
func _ready():
	get_tree().auto_accept_quit=false
	rng.seed=731
	var atlas=preload("res://materials.png").get_image()
	if atlas.is_compressed(): atlas.decompress()
	var half=int(atlas.get_width()/2)
	for j in 4:
		var tile=atlas.get_region(Rect2i((j%2)*half+3,int(j/2)*half+3,half-6,half-6))
		tile.generate_mipmaps()
		tiles.append(ImageTexture.create_from_image(tile))
	add_child(cam)
	cam.fov=85
	cam.near=.18
	cam.far=9050
	cam.current=true
	cam.add_child(hand)
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("116bb6")
	sky.sky_horizon_color=Color("ffecd3")
	sky.ground_horizon_color=Color("ffecd3")
	env.sky.sky_material=cloud_sky()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d8e7ff")
	env.ambient_light_energy=.64
	env.fog_enabled=true
	env.fog_density=.00024
	env.fog_light_color=Color("cde8ff")
	cam.environment=env
	add_child(sun)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=135
	sun.light_color=Color("ffe4bb")
	for i in 6:
		var lamp=OmniLight3D.new()
		add_child(lamp)
		lamp.light_color=Color("ffce8e")
		lamp.omni_range=12
		lamps.append(lamp)
	world()
	expand_world()
	city_build()
	woodland()
	dress_streets()
	residents()
	vehicle(Vector3(1.36,0,68.7),0,gold)
	starter_plane=cars.size()
	vehicle(Vector3(130,0,-82),1,red)
	vehicle(Vector3(111,.1,-61),2,mint)
	vehicle(Vector3(-33,6,34),0,red)
	framed=Sprite3D.new()
	add_child(framed)
	framed.position=Vector3(3.17,2,59)
	framed.rotation.y=PI/2
	if checking: flight_check()
	else: resume_game()
	if photo: show_photo()
	add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.draw.connect(draw_ui)
	ui.add_child(edit)
	edit.position=Vector2(864,24)
	edit.size=Vector2(365,43)
	edit.placeholder_text="Filter by name"
	edit.add_theme_font_size_override("font_size",19)
	edit.visible=false
	edit.text_changed.connect(refresh)
	studio_setup()
	prepare()
	add_child(audio)
	sound_setup()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	update_cam()
func sfx():
	if shutting_down: return
	var k=types[ride] if ride>=0 else -1
	var id=[0,2,1][k] if k>=0 else 3
	if audio.stream!=sounds[id]:
		audio.stream=sounds[id]
		audio.play()
	if not audio.playing: audio.play()
	audio.volume_db=-80 if muted else (-32 if k<0 else -7)
	var tone=[.84+minf(1.6,abs(speed)*.04),.81+throttle*.79,.81+minf(.39,speed*.004)+absf(rotor_velocity.y)*.004,1.0][id if id==3 else k]
	audio.pitch_scale=lerpf(audio.pitch_scale,tone,.13)
	gun_sound.volume_db=-80 if muted else -3
	breeze.volume_db=-80 if muted else clampf(-46+abs(speed)*.35,-46,-15)
func sound_setup():
	for j in 14:
		var sound=load("res://tone%d.wav"%j)
		if j<4:
			sound.loop_mode=AudioStreamWAV.LOOP_FORWARD
			sound.loop_end=int(sound.data.size()/2)
		sounds.append(sound)
	add_child(gun_sound)
	gun_sound.max_polyphony=6
	add_child(breeze)
	breeze.stream=sounds[3]
	breeze.volume_db=-42
	breeze.play()
	sfx()
var shutting_down=false
func finish():
	if shutting_down: return
	shutting_down=true
	save_game()
	audio.stop()
	gun_sound.stop()
	breeze.stop()
	gun_sound.stream=null
	breeze.stream=null
	audio.stream=null
	await get_tree().create_timer(.21).timeout
	get_tree().quit()
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready(): finish()
	if not checking and what==NOTIFICATION_APPLICATION_FOCUS_OUT and page=="" : open_grid(5)
func note(t):
	message=t
	ttl=4.5
	bell=.52
func menu(to):
	page=to
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if page=="" else Input.MOUSE_MODE_VISIBLE
func show_photo():
	var saved=frame_path if FileAccess.file_exists(frame_path) else "user://postcard.png"
	if not FileAccess.file_exists(saved): return
	var img=Image.load_from_file(saved)
	if img:
		framed.texture=ImageTexture.create_from_image(img)
		framed.pixel_size=3.8/img.get_width()
		framed.visible=true
func snapshot():
	ui.visible=false
	hand.visible=false
	await RenderingServer.frame_post_draw
	var img=get_viewport().get_texture().get_image()
	var err=img.save_png(frame_path)
	ui.visible=true
	if err!=OK:
		note("Could not save photo")
		return
	photo=true
	show_photo()
	note("Postcard saved   /   "+ProjectSettings.globalize_path(frame_path))
	save_game()
func build(p,i):
	var n=node(p)
	if i>=6: prop(n,i)
	builds.append([n,i])
	match i:
		0,4,5:
			shape(Vector3(0,.5,0),Vector3(.99,1,.99),[wood,"","","","adaba0","4b873e"][i],n)
			if i==0:
				for x in [-.37,.37]: shape(Vector3(x,.5,0),Vector3(.09,1.02,1.02),ink,n)
		1:
			shape(Vector3(0,.27,0),Vector3(.8,.55,.8),"b75439",n,2)
			for j in 6:
				shape(Vector3(.22*cos(j),.75,.22*sin(j)),Vector3(.33,.53,.33),"589942",n,1)
				shape(Vector3(.22*cos(j),1,.22*sin(j)),Vector3(.23,.23,.23),colors[j],n,1)
		2:
			shape(Vector3(0,.55,0),Vector3(2,.15,.66),wood,n)
			for x in [-.78,.78]: shape(Vector3(x,.25,0),Vector3(.13,.5,.6),ink,n)
			shape(Vector3(0,.93,-.32),Vector3(2,.6,.1),wood,n)
		3:
			shape(Vector3(0,1.2,0),Vector3(.13,2.4,.13),ink,n)
			shape(Vector3(0,2.5,0),Vector3(.5,.62,.5),"fff39c",n)
			shape(Vector3(0,2.91,0),Vector3(.84,.3,.84),ink,n,3)
	if i<6: wrap_texture(n,i)
func forward():
	return Vector3(-sin(yaw),0,-cos(yaw))
func ground(p):
	if abs(p.x)>2020 or abs(p.z)>2150: return land_y(p)
	for ramp in ramps:
		var delta=p-ramp[0]
		if abs(delta.x)<6 and abs(delta.z)<7.5: return 1.5+delta.z*.2*ramp[1]
	if abs(p.x+40)<3.7 and p.z>=52 and p.z<=72: return (72-p.z)*.3
	if p.y>5.4 and abs(p.x+43)<=22 and abs(p.z-36)<=16.15: return 6.0
	return 0.0
func blocked(p):
	if p.y+.65<land_y(p): return true
	if abs(p.x)>19500 or abs(p.z)>21100: return true
	if abs(p.x)<210 and abs(p.z)<220:
		for w in walls:
			if p.y<w[2] and p.y+1.7>w[1] and w[0].grow(.32 if ride<0 else 1.03).has_point(Vector2(p.x,p.z)): return true
	var radius=.32 if ride<0 else 1.03
	var local=zones.get(Vector2i(roundi(p.x/400),roundi(p.z/420)),[])
	for w in local:
		if p.y<w[2] and p.y+1.7>w[1] and w[0].grow(radius).has_point(Vector2(p.x,p.z)): return true
	for b in builds:
		var d=p-b[0].position
		if abs(d.y)<.91 and abs(d.x)<.48+radius and abs(d.z)<.48+radius: return true
	return false
func nearest():
	var best=-1
	var dist=5.0
	for j in cars.size():
		var d=pos.distance_to(cars[j].position)
		if d<dist:
			dist=d
			best=j
	return best
func action():
	if ride>=0: return "exit"
	var j=nearest()
	if j>=0: return ["drive","fly","hover"][types[j]]
	for t in people:
		if t[0].position.distance_to(pos)<2.6: return "talk"
	return ""
func interact():
	match action():
		"exit":
			if pos.y>support(pos)+1 or (types[ride]==1 and speed>3):
				note("Land before getting out")
				return
			var side=forward().cross(Vector3.UP)
			var old=ride
			ride=-1
			for v in [-side,side,-forward(),forward()]:
				if not blocked(pos+v*2.2):
					pos+=v*2.2
					break
			cars[old].rotation=Vector3(0,yaw,0)
			yaw+=look
			look=0
			speed=0
			third=false
		"drive","fly","hover":
			ride=nearest()
			pos=cars[ride].position
			yaw=cars[ride].rotation.y
			look=0
			pitch=0
			speed=0
			third=cars[ride].has_meta("catalog")
		"talk": note("Local tip   /   Look for the ramps in West End.")
	save_game()
func drive(dt):
	if ride>=0 and types[ride]==2:
		helicopter(dt)
		return
	rotor_id=-1
	if ride>=0 and types[ride]==1:
		fly(dt)
		return
	flight_id=-1
	var key=not edit.visible and page==""
	var w=float(Input.is_key_pressed(KEY_W))-float(Input.is_key_pressed(KEY_S)) if key else 0.0
	var turn=float(Input.is_key_pressed(KEY_A))-float(Input.is_key_pressed(KEY_D)) if key else 0.0
	var step=Vector3.ZERO
	var floor_y=support(pos)
	if ride<0:
		step=(forward()*w+Vector3.UP.cross(forward())*turn).normalized()*(8 if key and Input.is_key_pressed(KEY_CTRL) else 4.6)*dt
		if key and Input.is_key_pressed(KEY_SPACE) and pos.y<=floor_y+.01:
			vy=5.7
			start_jump=elapsed
		vy-=14*dt
		if skateboard:
			speed=move_toward(speed,15*w,dt*(7 if w!=0 else 1.5))
			step=forward()*speed*dt+Vector3.UP.cross(forward())*turn*dt*4
	else:
		var k=types[ride]
		var climb=0.0
		if key: climb=float(Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_key_pressed(KEY_E))-float(Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_Q))
		if w!=0: speed=move_toward(speed,[-6,-4,-9][k] if w<0 else cars[ride].get_meta("top",[38,82,48][k]),dt*(13 if w<0 else 7))
		else: speed=move_toward(speed,0,dt*([2.4,.9,4][k]))
		if key and Input.is_key_pressed(KEY_SPACE): speed=move_toward(speed,0,dt*19)
		yaw+=turn*dt*(1.55 if k!=1 else 1.04)*(1 if k==2 else clampf(speed/4,-1,1))
		step=forward()*speed*dt
		vy=-8 if k==0 else (climb*19 if k==2 or speed>9 else -5.0)
		cars[ride].rotation=Vector3(0,yaw,0)
		if k>0:
			if cars[ride].has_meta("rotor2"): cars[ride].get_meta("rotor2").rotation.y-=dt*26
			if k==1: rotors[ride].rotation.z+=dt*29
			else: rotors[ride].rotation.y+=dt*26
			if pos.y>1: cars[ride].rotation.z=turn*.24*cars[ride].scale.x/cars[ride].scale.z
	pos.y=clampf(pos.y+vy*dt,floor_y,3600)
	var before=pos
	for part in [Vector3(step.x,0,0),Vector3(0,0,step.z)]:
		if not body_hits(pos+part): pos+=part
	if ride>=0 and before.distance_to(pos)<step.length()*.2: speed=0
	pos.x=clampf(pos.x,-19500,19500)
	pos.z=clampf(pos.z,-21100,21100)
	if pos.y<=support(pos):
		pos.y=support(pos)
		vy=0
	if ride>=0:
		cars[ride].position=pos
func update_cam():
	var a=yaw+look
	cam.rotation=Vector3(pitch,a,0)
	cam.position=pos+Vector3(0,1.68,0)
	if ride>=0:
		if third:
			var zoom=cars[ride].scale.z
			var length=9.0 if types[ride]==0 else 15.5
			if cars[ride].get_meta("long",false): length=18
			cam.position=pos+cam.basis.z*length*zoom+Vector3(0,4.3*zoom,0)
			cam.look_at(pos+Vector3(0,1,0))
		elif types[ride]==0: cam.position=pos+Basis(Vector3.UP,yaw)*Vector3(-.38,1.44,-.07)
		else: cam.position.y=pos.y+1.86*cars[ride].scale.y
		if types[ride]==1 and flight_id==ride:
			var scale1=cars[ride].scale.y
			if third:
				var chase=Basis.from_euler(Vector3(clampf(asin(-attitude.z.y)*.42+pitch,-1.3,1.3),yaw+look,0))
				cam.position=pos+chase.z*17*scale1+Vector3.UP*5.2*scale1
				cam.position.y=maxf(cam.position.y,land_y(cam.position)+1.65)
				cam.look_at(pos+Vector3.UP*1.65*scale1)
			else:
				cam.basis=attitude*Basis.from_euler(Vector3(pitch,look,0))
				cam.position=pos+attitude.y*1.86*scale1
	if ride>=0 and types[ride]==2 and not third:
		var b=cars[ride].basis.orthonormalized()
		cam.basis=b*Basis.from_euler(Vector3(pitch,look,0))
		cam.position=pos+b.y*1.86*cars[ride].scale.y
	deck.visible=skateboard and ride<0
	rider.visible=deck.visible or (ride<0 and third)
	if deck.visible:
		deck.position=pos+Vector3.UP*.08
		deck.rotation=Vector3(0,yaw,TAU*clampf((elapsed-start_jump)/.74,0,1) if pos.y>ground(pos)+.1 else 0.0)
		rider.position=pos+Vector3.UP*.22
		rider.rotation.y=yaw+1.1
		rider.get_child(0).rotation.x=.31
		rider.get_child(1).rotation.x=-.31
		cam.position=pos+cam.basis.z*4.25+Vector3(0,1.85,0)
		cam.look_at(pos+Vector3.UP*1.16)
	if rider.visible and not deck.visible:
		rider.position=pos
		rider.rotation=Vector3(0,yaw,0)
		var walking=Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D)
		rider.get_child(0).rotation.x=sin(elapsed*10)*.54 if walking else 0
		rider.get_child(1).rotation.x=-rider.get_child(0).rotation.x
		cam.position=pos+cam.basis.z*4.1+Vector3.UP*2.1+cam.basis.x*.52
		cam.look_at(pos+Vector3.UP*1.45+cam.basis.x*.52)
	if third or deck.visible:
		var focus=pos+Vector3.UP*1.65
		var line=cam.position-focus
		for j in range(1,19):
			var q=focus+line*(j/18.0)
			if blocked(q):
				cam.position=focus+line*((j-1)/18.0)
				break
	hand.visible=gun>=0 and not skateboard and ride<0 and page=="" and not third
func _process(delta):
	var dt=minf(delta,.05)
	if page=="" and not shutting_down:
		elapsed+=dt
		hour=fmod(hour+dt/130,24)
		motion()
		outer_motion()
		drive(dt)
		update_cam()
		combat(dt)
		ttl-=dt
		last_save+=dt
		if last_save>12:
			save_game()
			last_save=0
	var light=clampf(sin((hour-6)*PI/12),0,1)
	if light<.45:
		street_lights.sort_custom(func(a,b): return pos.distance_squared_to(a)<pos.distance_squared_to(b))
	for j in lamps.size():
		lamps[j].visible=light<.45
		lamps[j].position=street_lights[j]
		lamps[j].light_energy=maxf(0,.45-light)*6
	sun.rotation=Vector3(-.11-light*.96,(hour-12)*.22+.55,0)
	sun.light_energy=light*1.03
	env.ambient_light_energy=.28+light*.21
	env.background_energy_multiplier=.09+light*.85
	env.fog_light_energy=.21+light*.79
	sfx()
	ui.queue_redraw()

func box(x,y,w,h,c="10293cee",radius=12):
	var sb=StyleBoxFlat.new()
	sb.bg_color=Color(c)
	sb.set_corner_radius_all(radius)
	ui.draw_style_box(sb,Rect2(x,y,w,h))
func label(x,y,t,size=19,c="ffffff",bold=false):
	ui.draw_string(ThemeDB.fallback_font,Vector2(x,y),str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(c))
	if bold: ui.draw_string(ThemeDB.fallback_font,Vector2(x+.65,y),str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(c))

const catalog=preload("res://catalog.gd").data
const fleet=catalog.fleet
const bag=catalog.bag
const lime="d2ff37"
const dark="12171b"
const finishes=["eb6044","499bbb","f0bb48","637964","eee2cb","af8ac3","277b78","b44861","98afbc","3b4151"]
const titles=["Breakwater","West End","Foundry","Southbank","Oaks","Heights","Arcade","Terminal","Yards","Vista"]
var zones={}
var tiles=[]
var regions=[]
var ramps=[]
var citycars=[]
func expand_world():
	for i in range(-4,5):
		for j in range(-4,5):
			if i==0 and j==0: continue
			var base=Vector3(i*400,0,j*420)
			var id=abs(i*17+j*23)%10
			var loc=titles[id]+" "+str(i+5)+str(j+5)
			places[loc]=base+Vector3(3,0,58)
			regions.append([base,loc])
			var rects=[]
			zones[Vector2i(i,j)]=rects
			shape(base+Vector3(0,-.04,0),Vector3(400,.16,15),road)
			shape(base+Vector3(0,-.025,0),Vector3(15,.16,420),road)
			for f in [-1,1]:
				shape(base+Vector3(f*9,0,0),Vector3(3,.18,420),"cabfae")
				shape(base+Vector3(0,.01,f*9),Vector3(400,.18,3),"cabfae")
				shape(base+Vector3(f*130,-.045,0),Vector3(12,.14,270),road)
				shape(base+Vector3(0,-.035,f*130),Vector3(270,.14,12),road)
			for a in range(-194,200,10):
				if abs(a)<10: continue
				shape(base+Vector3(a,.081,0),Vector3(5,.03,.17),gold)
				shape(base+Vector3(0,.081,a),Vector3(.17,.03,5),gold)
			for x in [-100,-55,-25,25,55,100]:
				for z in [-99,-57,-26,26,57,99]:
					if x>0 and z>0: continue
					if id in [0,4,9] and rng.randf()<.65:
						tree(base.x+x,base.z+z)
						continue
					var h=rng.randi_range(2,6)*3 if id not in [2,5,6] else rng.randi_range(5,19)*3
					var b=base+Vector3(x,0,z)
					var c=["c17e63","cabfae","8aa4ad","b8b7ac","a8725a"][rng.randi_range(0,4)]
					shape(b+Vector3(0,h*.5,0),Vector3(23,h,22),c)
					rects.append([Rect2(b.x-11.5,b.z-11,23,22),0,h])
					shape(b+Vector3(0,h,0),Vector3(24,.58,23),ink)
					shape(b+Vector3(3,h+1,3),Vector3(5,2,5),glass)
					for y in range(2,h,3):
						shape(b+Vector3(0,y,0),Vector3(23.1,1.72,22.1),glass)
					for a in range(-9,11,4):
						shape(b+Vector3(a,h*.5,0),Vector3(.42,h,22.33),c)
						shape(b+Vector3(0,h*.5,a),Vector3(23.28,h,.4),c)
					if abs(z)==26:
						shape(b+Vector3(0,3,-sign(z)*11.65),Vector3(15,.46,2.4),finishes[id])
						shape(b+Vector3(0,1.4,-sign(z)*11.13),Vector3(3,2.8,.22),ink)
			for a in range(-175,190,21):
				for f in [-1,1]:
					if abs(a)>14: tree(base.x+a,base.z+f*157)
					if abs(a)>14: tree(base.x+f*154,base.z+a)
			var lot=base+Vector3(64,0,64)
			shape(lot,Vector3(101,.12,101),"cabfae")
			if id in [3,6,1,5]:
				shape(lot+Vector3(0,3.4,-47),Vector3(84,6.8,.55),"c17e63")
				rects.append([Rect2(lot.x-42,lot.z-47.3,84,.6),0,6.8])
				shape(lot+Vector3(0,3.48,-46.65),Vector3(46,5.8,.11),dark)
				sign3(lot+Vector3(0,3.63,-46.55),"F R E E R I D E    /    "+titles[id].to_upper(),.048,0,lime)
				for side in [-1,1]:
					for j2 in 5:
						shape(lot+Vector3(side*(25+j2*3),3.4,-46.54),Vector3(1.77,5.6,.16),lime if j2%2 else red,null,0,Vector3(0,0,-.49))
				for x in [-26,0,26]:
					for f in [-1,1]:
						var q=lot+Vector3(x,0,f*25)
						shape(q+Vector3(0,1.4,0),Vector3(12,.4,15.3),"b8b7ac",null,0,Vector3(-f*.1974,0,0))
						ramps.append([q,f])
					shape(lot+Vector3(x,1,0),Vector3(.14,.14,21),ink)
					for f in [-1,1]: shape(lot+Vector3(x,.5,f*9),Vector3(.14,1,.14),ink)
			elif id in [7,9]:
				shape(lot+Vector3(0,.08,0),Vector3(22,.12,94),road)
				for a in range(-40,41,8): shape(lot+Vector3(0,.16,a),Vector3(.5,.02,4),white)
				vehicle(lot+Vector3(0,.13,27),1,finishes[id])
			elif id in [4,0]:
				shape(lot+Vector3(0,.08,0),Vector3(75,.1,75),"327c93",null,2)
				for f in [-1,1]: shape(lot+Vector3(f*33,.22,0),Vector3(8,.2,81),wood)
			else:
				for a in range(-40,41,5): shape(lot+Vector3(a,.09,0),Vector3(.15,.04,75),white)
			for a in [-3,-2,-1,1,2,3]:
				shape(base+Vector3(6,4,a*33),Vector3(.16,8,.16),ink)
				shape(base+Vector3(5.5,8,a*33),Vector3(1.4,.23,.54),"fff39c")
			shape(base+Vector3(-10,3,10),Vector3(8,1.4,.24),dark)
			shape(base+Vector3(-10,1.5,10),Vector3(.15,3,.15),ink)
			sign3(base+Vector3(-10,3,10.15),loc.to_upper(),.009,0,lime)
			if j%3==0: vehicle(base+Vector3(5.8,0,49),0,finishes[id])
		bake()
	for f in [-1,1]:
		shape(Vector3(0,-.049,f*147),Vector3(13,.14,126),road)
		shape(Vector3(f*190,-.05,0),Vector3(30,.14,11),road)
		for x in range(-1850,1900,75):
			tree(x,1950*f)
			tree(1840*f,x)
	bake()
	places["Banks skate plaza"]=Vector3(-336,0,497)
	places["East strip"]=Vector3(464,0,95)
	places["West coast"]=Vector3(-1935,0,20)
	for i in 10:
		var n=vehicle(Vector3(0,0,0),0,finishes[i],0,true)
		citycars.append(n)
func outer_motion():
	update_city()
	if abs(pos.x)>1900 or abs(pos.z)>2000: return
	var center=Vector3(round(pos.x/400)*400,0,round(pos.z/420)*420)
	for i in citycars.size():
		var n=citycars[i]
		n.visible=center!=Vector3.ZERO and i<10
		if not n.visible: continue
		var f=1 if i%2==0 else -1
		var z=f*(fmod(elapsed*12+i*87,410)-205)
		n.position=center+(Vector3(-f*3,0,z) if i<5 else Vector3(z,0,f*3))
		n.rotation.y=(PI if f>0 else 0)+(.5*PI if i>=5 else 0.0)
func paint(i):
	var tag=fleet[i][2].get_slice("-",fleet[i][2].get_slice_count("-")-1)
	return {"arctic":"dce9ee","coast":"2aa9bb","dawn":"ee8456","sunset":"ec5628","forest":"457757","midnight":"28334e","rescue":"f6472b","graphite":"343c48","horizon":"ffbd32","island":"00c997","metro":"8660d4","sport":gold,"sky":"70b4df"}.get(tag,finishes[i%10])
func mode(i):
	var fam=fleet[i][1]
	return 2 if fam.begins_with("heli") else (1 if fam.begins_with("plane") or fam=="jet" else 0)
func customize(i,p,a):
	var k=mode(i)
	var c=paint(i)
	var f=fleet[i][1]
	var n=vehicle(p,k,c,a)
	n.set_meta("catalog",i)
	var big=f in ["bus","articulated","tanker","box","tractor","dump","flatbed","recovery","van"]
	n.set_meta("long",big)
	var bike=f in ["bike","scooter","touring","quad"]
	var jet="jet" in f or "jumbo" in f
	n.set_meta("top",([20 if f=="tank" else (31 if big else (62 if f in ["sport","open"] else 41)),155 if jet else 78,55][k])+i%9)
	var r=rotors.back()
	if k==0:
		if bike:
			for a1 in n.get_children(): a1.visible=false
			for side in [-1,1]:
				for x in ([-.51,.51] if f=="quad" else [0]):
					shape(Vector3(x,.39,side*.89),Vector3(.78,.19,.78),dark,n,2,Vector3(0,0,PI/2))
					shape(Vector3(x,.39,side*.89),Vector3(.5,.21,.5),glass,n,2,Vector3(0,0,PI/2))
				shape(Vector3(.17*side,.8,-.76),Vector3(.07,1.07,.08),ink,n,0,Vector3(.32,0,0))
			shape(Vector3(0,.65,0),Vector3(.5,.54,1.69),c,n,1)
			shape(Vector3(0,.96,.22),Vector3(.42,.16,.95),dark,n)
			shape(Vector3(0,1.29,-.64),Vector3(1,.09,.09),dark,n)
			shape(Vector3(0,1.15,-.93),Vector3(.29,.29,.2),"fff39c",n,1)
		elif f=="tank":
			for side in [-1,1]: shape(Vector3(1.19*side,.55,0),Vector3(.67,1.08,4.9),dark,n)
			shape(Vector3(0,1.34,0),Vector3(2.48,1,2.75),c,n)
			shape(Vector3(0,1.73,-2.3),Vector3(.23,.24,4),ink,n)
		elif big or f=="pickup":
			var length=8 if f in ["articulated","bus","tanker"] else 3.7
			shape(Vector3(0,.65,1.2+length/2),Vector3(2.19,.45,length),ink,n)
			if f=="tanker": shape(Vector3(0,1.92,1.2+length/2),Vector3(2.34,length,2.34),white,n,2,Vector3(PI/2,0,0))
			elif f not in ["pickup","flatbed","recovery","tractor"]:
				shape(Vector3(0,1.77,1.2+length/2),Vector3(2.24,2.32,length),c,n)
				if f=="bus":
					for j in 8: shape(Vector3(0,2.18,1.7+j),Vector3(2.27,1,.87),glass,n)
			for side in [-1,1]:
				shape(Vector3(1.04*side,.46,length),Vector3(.93,.38,.93),dark,n,2,Vector3(0,0,PI/2))
				shape(Vector3(1.1*side,1.15,1.2+length/2),Vector3(.13,.6,length),c,n)
		else:
			n.scale=Vector3(1+(i%5)*.025,.97 if f in ["sport","open"] else 1.05, .88 if f=="hatch" else (1.15 if f=="wagon" else 1+(i%4)*.025))
			if f=="open": n.get_child(3).visible=false
			if f in ["sport","open"]:
				shape(Vector3(0,1.33,1.9),Vector3(2.2,.09,.33),dark,n)
				for side in [-1,1]: shape(Vector3(side*.69,1.19,1.9),Vector3(.07,.34,.08),dark,n)
			for side in [-1,1]: shape(Vector3(.23*side,.981,-1.53),Vector3(.15,.014,.97),white,n)
	elif k==1:
		if jet:
			r.visible=false
			for side in [-1,1]:
				shape(Vector3(2.7*side,1.96,1),Vector3(6.6,.21,1.4),c,n,0,Vector3(0,-side*.51,0))
		if jet or "twin" in f or "commuter" in f or "trimotor" in f or "cargo" in f:
			for side in [-1,1]:
				shape(Vector3(2.51*side,1.61,0),Vector3(.96,2.88,.96),white,n,2,Vector3(PI/2,0,0))
				shape(Vector3(2.51*side,1.61,-1.45),Vector3(.77,.08,.77),dark,n,2,Vector3(PI/2,0,0))
			shape(Vector3(0,1.45,3),Vector3(1.68,1.66,6),c,n,1)
			for j in 6: shape(Vector3(0,1.6,1+j*.52),Vector3(1.62,.36,.32),glass,n)
		if "biplane" in f:
			shape(Vector3(0,.98,0),Vector3(10,.16,1.4),c,n)
			for side in [-1,1]: shape(Vector3(4*side,1.6,0),Vector3(.09,1.3,.09),ink,n)
		n.scale=Vector3.ONE*(2.8 if "jumbo" in f else (1.65 if "cargo" in f or "regional" in f else 1.0+float(f.hash()%7)*.04))
	else:
		shape(Vector3(0,1.24,1.28),Vector3(1.87,1.86,2.7),c,n,1)
		shape(Vector3(0,1.44,4.85),Vector3(.13,1.88,.11),white,n,0,Vector3(.5,0,0))
		if "tandem" in f or "coaxial" in f:
			var r2=node(Vector3(0,3.13,4 if "tandem" in f else 0),n)
			shape(Vector3.ZERO,Vector3(9,.09,.16),ink,r2)
			n.set_meta("rotor2",r2)
		if "medevac" in f:
			shape(Vector3(0,1.43,1.52),Vector3(1.93,.18,.78),white,n)
			shape(Vector3(0,1.43,1.52),Vector3(1.92,.78,.18),white,n)
		if "lift" in f or "skycrane" in f: n.scale=Vector3(1.32,1.34,1.55)
	return n


var gun=-1
var kick=0.0
var cooldown=0.0
var ammo=0
var reload_time=0.0
var flash
var marks=[]
const classes=["Pistol","Carbine","Scattergun","SMG","Marksman","Revolver","Burst","Heavy","Compact","Longshot"]
const series=["Axis","Ferry","Cross","Jetty","Mile","Deck","Radio","Signal","Loft","Nova"]
const finishes_names=["Ember","Tide","Honey","Olive","Chalk","Iris","Lagoon","Berry","Ice","Carbon"]
func gun_name(i):
	return series[(int(i/10)+int(i/50))%10]+" "+classes[int(i/50)]+" "+str(101+i)
func capacity(i):
	return [12,27,6,34,10,6,24,60,16,5][int(i/50)]+int(i/10)%5+int(i%10/3)
func rate(i):
	return [.24,.105,.71,.076,.54,.4,.16,.11,.15,.94][int(i/50)]*(1.0-(i%10)*.018+.04*(int(i/10)%5))
func equip(i):
	if i>=0: skateboard=false
	gun=i
	for n in hand.get_children(): n.free()
	reload_time=0
	cooldown=0
	if gun<0: return
	ammo=capacity(i)
	var length=gun_length(i)
	gun_body(hand,i)
	flash=node(Vector3(0,.025,-length-.09),hand)
	shape(Vector3.ZERO,Vector3(.135,.13,.21),"fff39c",flash,1)
	flash.visible=false
func gun_length(i):
	return [.29,.64,.69,.43,.83,.37,.55,.75,.34,1.02][int(i/50)]+.029*(int(i/10)%5)+.012*(i%10)
func gun_body(root,i):
	var k=int(i/50)
	var model=int(i/10)%5
	var kit=i%10
	var length=gun_length(i)
	var c=finishes[(model*2+k)%10]
	var metal=["28333c","293c36","44454a","353235","384557"][model]
	var frame=.245+.02*model
	var small=k in [0,5,8]
	shape(Vector3(0,0,-frame*.46),Vector3(.092,.108,frame),metal,root)
	shape(Vector3(0,.047,-frame*.49),Vector3(.103,.052,frame+.025),c,root)
	shape(Vector3(0,-.099,-.063),Vector3(.075,.176,.081),dark,root,0,Vector3(-.27,0,0))
	for j in 5: shape(Vector3(0,-.066-.021*j,-.057),Vector3(.081,.009,.086),metal,root)
	shape(Vector3(0,.02,-length*.5),Vector3(.043,length,.043),dark,root,2,Vector3(PI/2,0,0))
	var tube=.042+.006*kit
	shape(Vector3(0,.021,-length+tube*.41),Vector3(.052+.005*model,tube,.052+.005*model),metal,root,2,Vector3(PI/2,0,0))
	if not small:
		shape(Vector3(0,-.012,-length*.54),Vector3(.083,.099,length*.53),wood if model==3 else metal,root)
		for j in 4+kit:
			shape(Vector3(0,.036,-frame-.022*j),Vector3(.086,.012,.013),dark,root)
		shape(Vector3(0,-.011,.11),Vector3(.091,.112,.24),wood if model==3 else metal,root)
		shape(Vector3(0,-.042,.227),Vector3(.102,.149,.046),dark,root)
		if k==7 or kit==8:
			shape(Vector3(0,-.115,-.2),Vector3(.168,.14,.168),metal,root,2,Vector3(0,0,PI/2))
		elif k==2:
			shape(Vector3(0,-.04,-length*.50),Vector3(.049,length*.83,.049),metal,root,2,Vector3(PI/2,0,0))
			shape(Vector3(0,-.056,-length*.55),Vector3(.117,.077,.19),wood,root)
		else:
			shape(Vector3(0,-.112,-.218),Vector3(.065,.144+.007*kit,.081),c,root,0,Vector3(.07*model,0,0))
	elif k==5:
		shape(Vector3(0,0,-.185),Vector3(.15,.152,.15),glass,root,2,Vector3(PI/2,0,0))
	elif k==8:
		shape(Vector3(0,-.16,-.062),Vector3(.082,.11,.1),metal,root)
	if k in [4,9] or kit==9:
		shape(Vector3(0,.095,-.119),Vector3(.048,.06,.11),metal,root)
		shape(Vector3(0,.14,-.18),Vector3(.082,.27+.014*kit,.082),dark,root,2,Vector3(PI/2,0,0))
		shape(Vector3(0,.14,.022),Vector3(.079,.027,.079),glass,root,2,Vector3(PI/2,0,0))
	elif kit in [2,4,6,8] or k in [1,3,6]:
		for f in [-1,1]: shape(Vector3(f*.035,.104,-.11),Vector3(.012,.07,.027),metal,root)
		shape(Vector3(0,.141,-.11),Vector3(.08,.012,.028),metal,root)
	else:
		for f in [-1,1]: shape(Vector3(f*.024,.081,-.033),Vector3(.013,.019,.022),dark,root)
		shape(Vector3(0,.082,-frame),Vector3(.01,.028,.014),white,root)
	if model==2 or kit==5:
		shape(Vector3(.066,.008,-.233),Vector3(.046,.148,.046),metal,root,2,Vector3(PI/2,0,0))
	if k==9 or (kit==7 and not small):
		for f in [-1,1]: shape(Vector3(f*.049,-.089,-length*.63),Vector3(.014,.24,.017),dark,root,0,Vector3(.1,0,.43*f))
func shoot(dir):
	var from=cam.global_position
	var dist=190.0
	if dir.y<-.001: dist=minf(dist,(from.y-.12)/-dir.y)
	for list in [walls,zones.get(Vector2i(roundi(pos.x/400),roundi(pos.z/420)),[])]:
		for w in list:
			var h=AABB(Vector3(w[0].position.x,w[1],w[0].position.y),Vector3(w[0].size.x,w[2]-w[1],w[0].size.y)).intersects_ray(from,dir)
			if h!=null: dist=minf(dist,h.distance_to(from))
	for b in builds:
		var hit=AABB(b[0].position-Vector3(.5,0,.5),Vector3.ONE).intersects_ray(from,dir)
		if hit!=null: dist=minf(dist,hit.distance_to(from))
	var p=from+dir*maxf(.2,dist-.015)
	var n=node(p)
	if dist<189: shape(Vector3.ZERO,Vector3(.21,.21,.21),finishes[gun%10],n,1)
	marks.append(n)
	if marks.size()>90: marks.pop_front().queue_free()
	var ray=node(from+dir*(dist*.5))
	ray.look_at(p)
	shape(Vector3.ZERO,Vector3(.013,.013,maxf(.02,dist-.5)),"fff39c",ray)
	get_tree().create_timer(.055).timeout.connect(ray.queue_free)
func combat(dt):
	cooldown-=dt
	kick=maxf(0,kick-dt*9)
	if gun<0 or ride>=0 or skateboard:
		cam.fov=85
		return
	if reload_time>0:
		reload_time-=dt
		if reload_time<=0: ammo=capacity(gun)
	var aim=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	cam.fov=lerpf(cam.fov,48 if aim else 85,dt*13)
	input_delay-=dt
	if input_delay<=0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and cooldown<=0 and reload_time<=0:
		ammo-=1
		cooldown=rate(gun)
		kick=1
		var k=int(gun/50)
		gun_sound.stream=sounds[k+4]
		gun_sound.pitch_scale=.88+(gun%10)*.03
		gun_sound.play()
		for j in (7 if k==2 else (3 if k==6 else 1)):
			var spread=(.067 if k==2 else (.00065 if k in [4,9] else .002+.002*(gun%5)))*(.45 if aim else 1.0)
			shoot((-cam.basis.z+cam.basis.x*randf_range(-spread,spread)+cam.basis.y*randf_range(-spread,spread)).normalized())
		if ammo<=0: reload_time=1.12
	flash.visible=kick>.59
	hand.position=Vector3(.017 if aim else .202,-.154+kick*.023-minf(reload_time,.4)*.77,-.365+kick*.062)
	if aim: hand.position.y=-.104
	hand.rotation=Vector3(kick*(.046+rate(gun)*.13),.065,0)
const material_colors={"red":"c65041","blue":"3872b4","green":"539659","gold":"e5b452","iron":"b8c3cb","diamond":"52d2cf","pink":"e287a3","orange":"ff9332","white":"ebe8db","black":"30313a","copper":"cb8053","stone":"878884","oak":"ad8056","wood":"b0794d","glass":"65afcb","grass":"6c9240","sand":"d1b77f","dirt":"966342","water":"376ca9","quartz":"e7e0ca","snow":"eeffff","brick":"ab5336","coal":"2a3238","lapis":"345ea4","emerald":"44ba71"}
func prop(n,i):
	var entry=bag[i-6]
	var c=finishes[entry[0].hash()%10]
	var name1=entry[0].to_lower()
	for tag in material_colors:
		if name1.contains(tag): c=material_colors[tag]
	if name1=="armadillo": armadillo(n)
	elif name1=="armadillo scute":
		for j in 5: shape(Vector3(0,.18+j*.092,j*.035),Vector3(.93-j*.068,.19,.65),"b3865f" if j%2 else "815438",n,1)
	elif "egg" in name1:
		shape(Vector3(0,.54,0),Vector3(.76,1.07,.76),c,n,1)
		for j in 10:
			shape(Vector3(.35*sin(j*2),.54+.19*sin(j*3),.35*cos(j*2)),Vector3(.14,.13,.14),finishes[(i+2)%10],n,1)
	elif entry[1]=="Mobs":
		animal(n,i,c)
	elif "sword" in name1 or "axe" in name1 or "shovel" in name1 or "hoe" in name1 or "stick" in name1:
		shape(Vector3(0,.51,0),Vector3(.09,.99,.104),wood,n)
		shape(Vector3(0,.92,0),Vector3(.75,.13,.14),c,n)
		if "sword" in name1: shape(Vector3(0,1.32,0),Vector3(.17,.82,.1),c,n)
		elif "axe" in name1: shape(Vector3(.3,.86,0),Vector3(.23,.37,.12),c,n)
	elif "door" in name1 or "sign" in name1 or "banner" in name1:
		shape(Vector3(0,.6,0),Vector3(.12,1.2,.12),wood,n)
		shape(Vector3(0,1,0),Vector3(.95,1.05,.11),c,n)
	elif "orchid" in name1 or "flower" in name1 or "sapling" in name1 or "tulip" in name1 or "seeds" in name1:
		shape(Vector3(0,.44,0),Vector3(.09,.84,.09),"407842",n)
		for j in 5: shape(Vector3(.23*cos(j*1.26),.88+.23*sin(j*1.26),0),Vector3(.32,.32,.32),c,n,1)
	elif "boat" in name1:
		shape(Vector3(0,.31,0),Vector3(1.5,.55,.92),wood,n,1)
		shape(Vector3(0,.58,0),Vector3(1.24,.09,.72),c,n,1)
	elif "pot" in name1 or "bottle" in name1 or "bucket" in name1:
		shape(Vector3(0,.37,0),Vector3(.77,.74,.77),c,n,2)
		shape(Vector3(0,.76,0),Vector3(.89,.12,.89),white,n,2)
	elif "apple" in name1 or "fruit" in name1 or "melon" in name1:
		shape(Vector3(0,.51,0),Vector3(.94,.94,.94),red if "apple" in name1 else c,n,1)
		shape(Vector3(0,1.02,0),Vector3(.085,.24,.085),wood,n)
		shape(Vector3(.13,1.08,0),Vector3(.32,.18,.16),mint,n,1)
	elif entry[1]=="Blocks" or "planks" in name1 or "block" in name1 or "log" in name1 or "slab" in name1 or "stairs" in name1 or "ore" in name1:
		var half="stairs" in name1 or "slab" in name1
		shape(Vector3(0,.25 if half else .5,0),Vector3(1,.5 if half else 1,1),c,n)
		if "stairs" in name1: shape(Vector3(0,.75,-.25),Vector3(1,.5,.5),c,n)
		if "ore" in name1:
			for j in 5: shape(Vector3(.32*sin(j*4),.55+.31*cos(j*4),.5),Vector3(.17,.19,.06),finishes[i%10],n)
	else:
		shape(Vector3(0,.17,0),Vector3(.79,.34,.79),ink,n,2)
		shape(Vector3(0,.69,0),Vector3(.73,.78,.73),c,n,1+i%3)
	wrap_texture(n,i)
	var badge=Label3D.new()
	n.add_child(badge)
	badge.text=entry[0]
	badge.position.y=1.87
	badge.pixel_size=.0045
	badge.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	badge.visibility_range_end=14
var checking=OS.get_cmdline_user_args().has("--flight-check")
func save_game():
	if checking and not savefile.ends_with("city-qa.bin"): return
	var data=[]
	for c in cars: data.append([c.position,c.rotation.y,c.get_meta("catalog",-1)])
	var made=[]
	for b in builds: made.append([b[0].position,b[1]])
	var f=FileAccess.open(savefile,FileAccess.WRITE)
	if not f: push_error("Save failed: ",FileAccess.get_open_error())
	if f: f.store_var([pos,yaw,ride,speed,data,made,hour,photo,elapsed,muted,gun,selection,places,pin,[attitude,air_velocity,rates,throttle,flap,level,on_ground,wheel_mode,wheel_angle,auto_launch],quick,active_slot])
func resume_game():
	var path=savefile
	if not checking and not FileAccess.file_exists(path): path="user://town.save"
	if not FileAccess.file_exists(path): return
	var f=FileAccess.open(path,FileAccess.READ)
	if not f: return
	var v=f.get_var()
	if not v is Array or v.size()<15: return
	if v.size()>=17:
		quick=v[15]
		active_slot=v[16]
	pos=v[0]
	yaw=v[1]
	ride=v[2]
	speed=v[3]
	for j in v[4].size():
		var car=v[4][j]
		if j>=cars.size(): customize(car[2],car[0],car[1])
		cars[j].position=car[0]
		cars[j].rotation.y=car[1]
	for b in v[5]: build(b[0],b[1])
	hour=v[6]
	photo=v[7]
	elapsed=v[8]
	muted=v[9]
	equip(v[10])
	selection=v[11]
	places=v[12]
	pin=v[13]
	if ride>=0 and types[ride]==1:
		reset_flight()
		attitude=v[14][0]
		air_velocity=v[14][1]
		rates=v[14][2]
		throttle=v[14][3]
		flap=v[14][4]
		level=v[14][5]
		on_ground=v[14][6]
		if v[14].size()>=10:
			wheel_mode=v[14][7]
			wheel_angle=v[14][8]
			auto_launch=v[14][9]
	third=ride>=0
var tab=0
var offset=0
var entries=[]
var filtered=[]
var category=0


var skateboard=false
var input_delay=0.0
const labels=["Garage","Aircraft","Guns","Inventory","Travel","Controls"]
const tools_list=["Walk","Skateboard","Sunrise","Noon","Sunset","Midnight","Photo","Map","Clear GPS","Save spot","Undo build","Sound","Fullscreen","Save game","Controls","Save & quit"]
const filters=[["All","Cars","Bikes","Trucks","Other"],["All","Planes","Helicopters","Jets"],["All","Pistol","Carbine","Scattergun","SMG","Marksman","Revolver","Burst","Heavy","Compact","Longshot"],["All","Build","Items","Blocks","Mobs","Other"],["All","Cities","Airfields","Local"],["All"]]
var deck
var rider
var start_jump=0.0
func prepare():
	if deck==null:
		deck=node(Vector3.ZERO)
		rider=person(Vector3.ZERO,1)
		shape(Vector3(0,1.88,0),Vector3(.53,.23,.51),ink,rider,1)
		shape(Vector3(0,1.87,-.23),Vector3(.46,.04,.24),lime,rider)
		shape(Vector3(0,1.11,.23),Vector3(.48,.63,.19),dark,rider)
		shape(Vector3(0,1.16,.34),Vector3(.3,.08,.04),lime,rider)
		shape(Vector3(0,.132,0),Vector3(.32,.055,.94),dark,deck)
		shape(Vector3(0,.1,0),Vector3(.325,.03,.94),lime,deck)
		for f in [-1,1]:
			shape(Vector3(0,.17,f*.5),Vector3(.31,.065,.17),dark,deck,0,Vector3(-f*.34,0,0))
			for b in [-1,1]: shape(Vector3(b*.13,.061,f*.32),Vector3(.096,.068,.096),white,deck,2,Vector3(0,0,PI/2))
		deck.visible=false
		rider.visible=false
	entries=[[],[],[],[],[],[]]
	for i in fleet.size():
		var fam=fleet[i][1]
		var k=mode(i)
		var group="Cars"
		if k==2: group="Helicopters"
		elif k==1: group="Jets" if "jet" in fam or "jumbo" in fam else "Planes"
		elif fam in ["bike","scooter","touring","quad"]: group="Bikes"
		elif fam in ["tank","buggy"]: group="Other"
		elif fam not in ["sport","sedan","open","wagon","hatch"]: group="Trucks"
		entries[mini(k,1)].append([fleet[i][0],i,group,paint(i)])
	for j in 500:
		var i=(j%10)*50+int(j/10)*17%50
		entries[2].append([gun_name(i),i,classes[int(i/50)],finishes[i%10]])
	for i in parts.size(): entries[3].append([parts[i],i,"Build",finishes[i]])
	for i in bag.size(): entries[3].append([bag[i][0],i+6,bag[i][1],finishes[bag[i][0].hash()%10]])
	for m in metros: entries[4].append([m[1],m[1],"Cities",lime])
	for s in ["Banks skate plaza","East strip","West coast"]:
		entries[4].append([s,s,"Local",lime])
	for s in places:
		if s in ["Banks skate plaza","East strip","West coast"] or s in city_names: continue
		entries[4].append([s.capitalize(),s,"Airfields" if s.ends_with(" Air") else "Local",lime])
	for i in tools_list.size(): entries[5].append([tools_list[i],i,"",lime])
func refresh(t=""):
	filtered.clear()
	offset=0
	for row in entries[tab]:
		if category!=0 and row[2]!=filters[tab][category]: continue
		if t.is_empty() or row[0].to_lower().contains(t.to_lower()): filtered.append(row)
	if tab==3 and t.is_empty() and category==0:
		var curated=[]
		for title in ["Cedar crate","Planter","Bench","Lantern","Stone","Hedge","Armadillo","Apple","Oak Stairs","Blue Orchid","Axolotl","Bee","Bamboo","Copper Block","Rabbit","Iron Axe","Gold Block","Dolphin","Oak Boat","Chicken","Glass Bottle","Red Tulip","Leather","Oak Log","Pig","Iron Sword","Bucket","Spider","Cat","Quartz Block","Turtle","Oak Door","Snow Block","Salmon","Water Bucket","Black Banner"]:
			for row in filtered:
				if row[0]==title:
					curated.append(row)
					filtered.erase(row)
					break
		filtered=curated+filtered
	pack_models()
func open_grid(i):
	tab=i
	dragging=-1
	category=0
	menu("grid")
	edit.visible=true
	edit.release_focus()
	edit.clear()
	refresh()
func close():
	input_delay=.26
	edit.release_focus()
	edit.visible=false
	menu("")
	update_cam()
func choose(row,right=false):
	var i=row[1]
	close()
	match tab:
		0,1:
			if ride>=0 and pos.y>support(pos)+1: travel(places.runway)
			if tab==1 and not right: travel(nearest_strip(pos))
			elif ride>=0:
				var spot=pos+forward()*6
				if not blocked(spot): pos=spot
				ride=-1
			if blocked(pos) or (abs(pos.x-10)<7 and abs(pos.z+16)<6): travel(spawn)
			if ride<0:
				for c in cars:
					if c.position.distance_to(pos)<3:
						var spot=pos+forward()*6
						if not blocked(spot): pos=spot
			flight_id=-1
			var n=customize(i,pos,yaw)
			ride=cars.size()-1
			third=true
			speed=0
			look=0
			pitch=0
			skateboard=false
			cam.fov=85
			note(row[0]+"   •   K  change camera")
		2:
			if ride>=0: travel(pos+forward()*2.8,yaw)
			skateboard=false
			equip(i)
			note(row[0]+"    •    Left click fire    Right click aim")
		3:
			selection=i
			equip(-1)
			note(row[0]+"    •    B  place     Z  undo")
		4:
			if right: pin=i
			else: travel(places[i])
		5:
			match i:
				0,1:
					if ride>=0: travel(pos+forward()*2.8,yaw)
					equip(-1)
					skateboard=i==1
				2,3,4,5: hour=[7.5,12,17.3,23][i-2]
				6: snapshot()
				7: menu("map")
				8: pin=""
				9:
					places["Spot "+str(places.size())]=pos
					prepare()
					note("Location added to Travel")
				10: undo()
				11: muted=not muted
				12: fullscreen()
				13: note("Saved locally")
				14: menu("help")
				15: finish()
	save_game()
func fullscreen():
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
func undo():
	if builds.size(): builds.pop_back()[0].queue_free()
func flip(d):
	var count=36 if tab==3 else 20
	offset=clampi(offset+count*d,0,count*maxi(0,int((filtered.size()-1)/count)))
	dragging=-1
	pack_models()
func cell(p):
	var x=floori((p.x-42)/240)
	var y=floori((p.y-174)/108)
	if x<0 or x>=5 or y<0 or y>=4: return -1
	var idx=offset+x+y*5
	return idx if idx<filtered.size() else -1


func travel(p,a=0.0):
	flight_id=-1
	ttl=0
	if ride>=0 and pos.y>support(pos)+1:
		cars[ride].position=nearest_strip(pos)
	ride=-1
	speed=0
	vy=0
	pos=p
	yaw=a
	look=0
	third=false
	pitch=0
func _input(e):
	var key=e is InputEventKey and e.pressed and not e.echo
	var click=e is InputEventMouseButton and e.pressed
	if key and e.keycode==KEY_F11: fullscreen()
	if page!="":
		if key and e.keycode in [KEY_ESCAPE,KEY_TAB]:
			close()
			get_viewport().set_input_as_handled()
			return
		if page!="grid":
			if key and e.keycode==KEY_T: open_grid(4)
			elif click or key: close()
			return
		if edit.has_focus() and key: return
		if tab==3 and e is InputEventMouseButton and (dragging>=0 or e.position.y>=174):
			pack_click(e)
			return
		if key and e.keycode==KEY_RIGHT: flip(1)
		if key and e.keycode==KEY_LEFT: flip(-1)
		if click:
			var p=e.position
			if e.button_index==4: flip(-1)
			elif e.button_index==5: flip(1)
			elif p.y<75:
				if p.x<830: close()
			elif p.y<125:
				var j=int((p.x-42)/200)
				if j>=0 and j<6: open_grid(j)
			elif p.y<174:
				var j=int((p.x-42)/108)
				if j>=0 and j<filters[tab].size():
					category=j
					refresh(edit.text)
			elif p.y>=610:
				if p.x>1110: flip(1)
				elif p.x>985: flip(-1)
				else: close()
			elif cell(p)>=0: choose(filtered[cell(p)],e.button_index==2)
		return
	if click and ride>=0 and types[ride]==2 and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		rotor_lift=1.0 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1.0
		return
	if click and ride>=0 and types[ride]==1 and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		set_wheel_pitch(1.0 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1.0)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion:
		if ride>=0: look-=e.relative.x*.0025
		else: yaw-=e.relative.x*.0025
		pitch=clampf(pitch-e.relative.y*.0025,-1.32,1.32)
	if click and e.button_index==2 and ride<0 and gun<0: interact()
	if not key: return
	if e.keycode>=KEY_1 and e.keycode<=KEY_9 and ride<0:
		pack_select(e.keycode-KEY_1)
		return
	match e.keycode:
		KEY_P: runway_reset()
		KEY_L:
			if ride>=0 and types[ride]==1:
				wheel_mode=false
				wheel_angle=0
				level=not level
		KEY_TAB,KEY_G: open_grid(0)
		KEY_I: open_grid(3)
		KEY_T: open_grid(4)
		KEY_J: open_grid(2)
		KEY_ESCAPE: open_grid(5)
		KEY_H: menu("help")
		KEY_M: menu("map")
		KEY_F: interact()
		KEY_K: third=not third
		KEY_F1: hidden_ui=not hidden_ui
		KEY_F2: snapshot()
		KEY_X: equip(-1)
		KEY_R:
			look=0
			pitch=0
			if gun>=0: reload_time=1
		KEY_V:
			if ride<0:
				skateboard=not skateboard
				equip(-1)
				speed=0
		KEY_B:
			if ride>=0 and types[ride]==1: flap=not flap
			if ride<0:
				var p=(pos+forward()*2.4).round()
				p.y=ground(p)
				for b in builds:
					if b[0].position.distance_to(p)<.2: p.y+=1
				if not blocked(p): build(p,selection)
		KEY_Z:
			if ride<0: undo()
func glyph(x,y,row):
	var c=row[3]
	var i=row[1]
	var t=row[2]
	match tab:
		0:
			if t=="Bikes":
				ui.draw_line(Vector2(x-33,y+10),Vector2(x+19,y-9),Color(c),8)
				ui.draw_line(Vector2(x+36,y+12),Vector2(x+15,y-18),Color(c),6)
			else:
				box(x-54,y-3,108,19,c,6)
				box(x-28,y-19,58,21,c,5)
				box(x-22,y-15,23,12,dark,2)
				box(x+5,y-15,19,12,dark,2)
				if t=="Trucks": box(x-64,y-28,60,40,c,2)
				box(x+45,y,9,6,white,2)
			for f in [-1,1]:
				ui.draw_circle(Vector2(x+f*34,y+13),12,Color(dark))
				ui.draw_circle(Vector2(x+f*34,y+13),6,Color("b7bfc2"))
		1:
			if mode(i)==2:
				box(x-26,y-8,67,29,c,13)
				box(x-56,y,43,6,c)
				box(x-57,y-11,6,19,c)
				box(x+14,y-5,19,13,dark)
				box(x+2,y-19,5,13,white)
				box(x-48,y-22,106,4,white)
			else:
				ui.draw_colored_polygon(PackedVector2Array([Vector2(x-66,y+12),Vector2(x-14,y-3),Vector2(x,y-29),Vector2(x+14,y-3),Vector2(x+66,y+12),Vector2(x+7,y+8),Vector2(x+15,y+23),Vector2(x-15,y+23),Vector2(x-7,y+8)]),Color(c))
				box(x-4,y-16,8,15,dark)
		2:
			var l=30 if int(i/50) in [0,5,8] else 54
			box(x-l,y-9,l*2,15,c,3)
			box(x+l,y-7,18,7,white,2)
			box(x-l+4,y,12,24,c,3)
			if l>30: box(x-7,y,13,21,"89969a",2)
			if int(i/50) in [4,6,9]: box(x-30,y-19,32,8,c,3)
		3:
			if t=="Blocks" or t=="Build":
				box(x-21,y-21,42,42,c,4)
				box(x-21,y-21,42,10,"ffffff55",3)
				box(x+9,y-21,12,42,"00000045",3)
			else:
				ui.draw_circle(Vector2(x,y),24,Color(c))
				label(x-11,y+7,row[0].left(2),17,dark,true)
		4:
			ui.draw_circle(Vector2(x,y-6),14,Color(lime))
			ui.draw_circle(Vector2(x,y-6),6,Color(dark))
			box(x-2,y+5,4,14,lime)
		5: label(x-15,y+9,["↗","»","◔","☀","◕","☾","◉","⌖","×","+","↶","♫","□","↓","?","×"][i],29,lime,true)
func grid():
	box(0,0,1280,720,"0d1218f7",0)
	label(43,53,"SKYLINE",32,lime,true)
	label(240,50,"%d   /   %s"%[filtered.size(),labels[tab].to_upper()],19,white)
	for j in 6:
		box(42+j*200,80,191,41,lime if j==tab else "283038",5)
		label(59+j*200,108,labels[j],19,dark if j==tab else "eff1ef",true)
	for j in filters[tab].size():
		label(45+j*108,153,filters[tab][j],15,lime if category==j else "b5c0c3",category==j)
	if tab==3:
		draw_pack()
		return
	var over=cell(ui.get_local_mouse_position())
	for j in mini(20,filtered.size()-offset):
		var row=filtered[offset+j]
		var x=42+j%5*240
		var y=174+int(j/5)*108
		box(x,y,230,98,"47565b" if over==offset+j else "242d34",7)
		if over==offset+j: box(x,y,4,98,lime,2)
		if tab==2:
			ui.draw_texture_rect_region(studio.get_texture(),Rect2(x+11,y+2,208,67),Rect2(j%5*216,int(j/5)*150,216,150))
		else: glyph(x+115,y+35,row)
		var txt=row[0]
		if tab==5 and row[1]==11: txt="Sound off" if muted else "Sound on"
		if txt.length()>26: txt=txt.left(24)+"…"
		label(x+12,y+85,txt,14 if txt.length()>20 else 16,"f0f4f5",true)
	var hint=["Click to drive","Click for runway   /   Right click to fly here","Click to equip   /   X to holster","Click to select   /   B to place   /   Z to undo","Click to travel   /   Right click to pin","Click a setting"][tab]
	if over>=0:
		hint=filtered[over][0]+"    •    "+hint
		if tab==2: hint+="    •    %d rounds    /    %d rpm"%[capacity(filtered[over][1]),60/rate(filtered[over][1])]
	label(43,645,hint,17,white)
	label(43,686,"TAB   Close      •      Wheel or arrows   Browse",16,"98a7af")
	label(820,672,"Page %d / %d"%[int(offset/20)+1,maxi(1,ceili(filtered.size()/20.0))],17,white)
	for j in 2:
		box(990+122*j,629,113,53,lime,6)
		label(1011+122*j,663,["‹   Prev","Next   ›"][j],19,dark,true)
func map_ui():
	box(0,0,1280,720,"12181cf5",0)
	label(43,63,"SKYLINE",35,lime,true)
	label(43,107,"T   Travel grid",20,white)
	label(43,145,"Right click a destination",17)
	label(43,169,"in Travel to pin it here.",17)
	label(43,222,"Any key to close",16)
	label(43,286,"39.2 × 42.4 km",23,lime)
	label(43,318,"P   Plane at nearest runway",17)
	for zone in metros+[[Vector3.ZERO,"Sunhaven"]]:
		var q=Vector2(779,360)+Vector2(zone[0].x,zone[0].z)*.0159
		box(q.x-40,q.y-42,81,85,"314249",3)
		ui.draw_line(q-Vector2(33,0),q+Vector2(33,0),Color("7a8d90"),3)
		ui.draw_line(q-Vector2(0,35),q+Vector2(0,35),Color("7a8d90"),3)
		label(q.x-33,q.y-10,zone[1].left(10),12,white)
	var dot=Vector2(779,360)+Vector2(pos.x,pos.z)*.0159
	ui.draw_circle(dot,7,Color(lime))
	ui.draw_line(dot,dot+Vector2(0,-17).rotated(-yaw),Color(lime),4)
	if places.has(pin): ui.draw_circle(Vector2(779,360)+Vector2(places[pin].x,places[pin].z)*.0159,8,Color(red))
func draw_ui():
	if page=="grid": grid();return
	if page=="map": map_ui();return
	if page=="help":
		box(243,95,794,530,"13191df8",15)
		label(285,161,"SKYLINE   /   CONTROLS",30,lime,true)
		var lines=["Tab   All grids       I   Inventory       T   Travel       J   Guns       Esc   Settings","WASD   Move or steer     Ctrl   Run     Space   Jump or brake     V   Skate","F   Enter or leave     K   Camera     R   Center view or reload","P  Runway   Hold W to take off   Wheel down/up  Climb/descend   L  Level","Guns     Left click   Fire     Right click   Aim     X   Holster","Inventory   Drag to slots 1–9     B   Place     Z   Undo     K   Avatar view","M   Map    F1   HUD    F2   Photo    F11   Fullscreen    Shift   Unrestricted flight","Helicopter   W/S tilt   Z/C strafe   A/D yaw   E/Q lift   Space hover","Any key to return"]
		for i in lines.size(): label(285,213+i*44,lines[i],18,white)
		return
	if hidden_ui: return
	var tip="WASD  Move     F  Interact     K  View     Tab  Browse     I  Pack     H  Controls     Esc  Menu"
	if ride>=0:
		tip=["W/S  Drive     A/D  Steer     Space  Brake     F  Exit     K  View     Tab  Browse","W/S  Power     Wheel ↓/↑  Climb / descend     A/D  Roll     Z/C  Yaw     L  Level     K  View     P  Reset","W/S  Tilt     A/D  Turn     Z/C  Strafe     E/Q or wheel ↓/↑  Lift / lower     Space  Hover     K  View     F  Exit"][types[ride]]
	elif gun>=0: tip="Left click  Fire     Right click  Aim     R  Reload     X  Holster     J  Guns     I  Pack     H  Controls"
	elif skateboard: tip="WASD  Skate     Space  Kickflip     V  Walk     Tab  Browse     H  Controls"
	elif selection>0: tip="1–9  Quick slots     B  Place     Z  Undo     I  Pack     F  Interact     H  Controls     Esc  Menu"
	var width=ThemeDB.fallback_font.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	box(621-width/2,656,width+38,42,"10161bd5",8)
	label(640-width/2,683,tip,16,"f3f6fa")
var starter_plane=0
var air_velocity=Vector3.ZERO
var attitude=Basis.IDENTITY
var rates=Vector3.ZERO
var throttle=0.0
var flight_id=-1
var wheel_angle=0.0
var wheel_mode=false
var auto_launch=true
func set_wheel_pitch(step):
	if flight_id!=ride: reset_flight()
	if on_ground and step<0:
		wheel_mode=false
		wheel_angle=0
		auto_launch=true
		return
	level=false
	wheel_mode=true
	if signf(wheel_angle)!=signf(step): wheel_angle=0.0
	wheel_angle=clampf(wheel_angle+step*8.0,-24.0,24.0)
	auto_launch=wheel_angle>0
	ttl=0
var stalled=false
var flap=false
var on_ground=true
var landing_speed=0.0
var g_force=1.0
var level=false
var trim_speed=26.0
var runways=[]
var metros=[]
var crash_wait=0.0
var flight_time=0.0
func nearest_strip(p):
	var best=runways[0]
	for strip in runways:
		if strip.distance_squared_to(p)<best.distance_squared_to(p): best=strip
	return best
func reset_flight():
	flight_id=ride
	wheel_angle=0
	wheel_mode=false
	auto_launch=true
	attitude=Basis(Vector3.UP,yaw)
	rates=Vector3.ZERO
	air_velocity=forward()*speed
	throttle=0.0
	flap=false
	stalled=false
	level=false
	on_ground=pos.y<.2
	flight_time=0
	trim_speed=24.0 if cars[ride].get_meta("top",82)<110 else 34.0
	if cars[ride].scale.x>2: trim_speed=40.0
func runway_reset():
	var spot=nearest_strip(pos)
	if ride<0 or types[ride]!=1:
		ride=starter_plane
	pos=spot
	yaw=0
	look=0
	pitch=0
	third=true
	speed=0
	vy=0
	skateboard=false
	cars[ride].rotation=Vector3.ZERO
	cars[ride].position=pos
	reset_flight()
	note("Hold W to take off    •    Scroll down to climb    /    Scroll up to descend")
func controls(positive,negative):
	return float(Input.is_key_pressed(positive))-float(Input.is_key_pressed(negative))
func fly(dt):
	if flight_id!=ride: reset_flight()
	var elevator=clampf(controls(KEY_E,KEY_Q)+controls(KEY_DOWN,KEY_UP),-1,1)
	var bank=controls(KEY_A,KEY_D)
	var rudder=clampf(controls(KEY_Z,KEY_C)+controls(KEY_LEFT,KEY_RIGHT),-1,1)
	if elevator or bank or rudder: level=false
	if elevator!=0:
		wheel_mode=false
		wheel_angle=0
		auto_launch=elevator>0
	var count=maxi(1,ceili(dt*120))
	for j in count:
		air_step(dt/count,elevator,bank,rudder,controls(KEY_W,KEY_S),Input.is_key_pressed(KEY_SPACE))
		if crash_wait>0:
			runway_reset()
			note("Back at the airstrip   /   "+("Hard landing" if crash_wait==1 else "Obstacle or map edge"))
			crash_wait=0
			break
	cars[ride].position=pos
	var scale_factor=cars[ride].scale
	cars[ride].basis=attitude.scaled_local(scale_factor)
	rotors[ride].rotation.z+=dt*(2+throttle*43)
func air_step(h,elevator,bank,rudder,power,brakes):
	var top=float(cars[ride].get_meta("top",82))*1.43
	var heavy=trim_speed>30
	throttle=clampf(throttle+power*h*.62,0,1)
	if brakes and on_ground: throttle=0
	if on_ground and throttle<.1 and speed<3 and not wheel_mode: auto_launch=true
	var nose=-attitude.z
	var right=attitude.x
	var up=attitude.y
	var v=air_velocity.length()
	var fwd=air_velocity.dot(nose)
	var alpha=atan2(-air_velocity.dot(up),maxf(1,fwd))
	var slip=atan2(air_velocity.dot(right),maxf(1,fwd))
	var density=exp(-pos.y/8800.0)
	var pressure=pow(maxf(fwd,0)/trim_speed,2)*density
	var authority=clampf(v/trim_speed,.04,1.45)
	var angle=asin(clampf(nose.y,-1,1))
	var roll=atan2(right.y,up.y)
	var trim=(1.0/maxf(.44,pressure)-.64-(.38 if flap else 0.0))/5.3
	trim=clampf(trim,-.12,.19)
	if on_ground and auto_launch and throttle>.72 and v>=trim_speed*.82 and not brakes and elevator>=0:
		if not wheel_mode and elevator==0:
			wheel_angle=8
			wheel_mode=true
			level=false
		elevator=maxf(elevator,.85)
	if wheel_mode and not on_ground and not stalled:
		var target_angle=deg_to_rad(wheel_angle)
		if wheel_angle<0 and pos.y<45:
			target_angle=maxf(target_angle,-atan2(2.0+pos.y*.26,maxf(1,v)))
		var desired_climb=sin(target_angle)*v
		elevator=clampf((trim+target_angle-angle)*2.45+(desired_climb-air_velocity.y)*.036,-1,1)
	if level and not on_ground:
		bank=clampf(-roll*1.8,-1,1)
		elevator=clampf((trim-angle)*3.0-air_velocity.y*.046,-1,1)
	var max_rate=.36 if heavy else .5
	var pitch_rate=elevator*max_rate*authority+clampf((trim-alpha)*2.15,-.95,.95)
	var roll_rate=bank*(.74 if heavy else 1.15)*authority
	var yaw_rate=rudder*.55*authority-slip*1.7
	if absf(bank)<.01 and absf(roll)<1.45: roll_rate-=roll*.58
	if not on_ground:
		if not Input.is_key_pressed(KEY_SHIFT):
			pitch_rate=clampf(pitch_rate,(-.55-angle)*1.7,(.53-angle)*1.7)
			roll_rate=clampf(roll_rate,(-1.14-roll)*2.5,(1.14-roll)*2.5)
		yaw_rate+=sin(roll)*9.81/maxf(12,v)
	if on_ground:
		pitch_rate=elevator*authority*.47-angle*1.9
		if angle>=.18: pitch_rate=minf(0,pitch_rate)
		if angle<=0: pitch_rate=maxf(0,pitch_rate)
		roll_rate=-roll*6
		yaw_rate=(rudder+bank)*clampf(v/7,0,1)*clampf(11/maxf(v,1),.21,1.15)
	var limit=.35 if flap else .30
	stalled=not on_ground and (absf(alpha)>limit or v<trim_speed*.57)
	if stalled:
		pitch_rate-=clampf(alpha*2.3+.52,-1.25,1.55)
		roll_rate*=.46
	rates=rates.lerp(Vector3(pitch_rate,yaw_rate,roll_rate),1-exp(-h*5.1))
	attitude=(attitude*Basis.from_euler(rates*h)).orthonormalized()
	nose=-attitude.z
	up=attitude.y
	right=attitude.x
	var cl=clampf(.64+alpha*5.3+(.38 if flap else 0.0),-1.46,2.05)
	if absf(alpha)>limit: cl*=maxf(.13,1.0-(absf(alpha)-limit)*3.25)
	var lift=clampf(pressure*cl*9.81,-38,65)
	var thrust_max=19.0 if heavy else 13.8
	var drag=(thrust_max*pow(v/top,2)+pressure*(.54*cl*cl+(.48 if flap else 0.0)+(.94 if brakes else 0.0)))*density
	var lift_dir=right.cross(air_velocity.normalized()).normalized()
	var push=nose*(thrust_max*throttle*sqrt(density))
	var acceleration=push+lift_dir*lift-air_velocity.normalized()*drag-Vector3.UP*9.81-right*air_velocity.dot(right)*1.55
	g_force=lift/9.81
	air_velocity+=acceleration*h
	if on_ground:
		var heading=Vector3(nose.x,0,nose.z).normalized()
		var ground_speed=move_toward(maxf(0,air_velocity.dot(heading)),0,h*(17.0 if brakes else .72))
		air_velocity=heading*ground_speed+Vector3.UP*maxf(0,air_velocity.y)
		if lift>10.4 and nose.y>.042 and ground_speed>trim_speed*.7:
			on_ground=false
			air_velocity.y=maxf(.9,air_velocity.y)
		else: air_velocity.y=0
	pos+=air_velocity*h
	if not on_ground:
		flight_time+=h
		if pos.y<=land_y(pos):
			landing_speed=-air_velocity.y
			wheel_angle=0
			wheel_mode=false
			auto_launch=false
			if landing_speed>8.5 or absf(roll)>.48 or nose.y<-.30: crash_wait=1
			elif flight_time>2: note("Touchdown    /    %.1f m/s    •    Hold Space to brake"%landing_speed)
			pos.y=land_y(pos)
			air_velocity.y=0
			on_ground=true
			flight_time=0
			level=false
	speed=air_velocity.length()
	yaw=atan2(-nose.x,-nose.z)
	if pos.y>3600: air_velocity.y=minf(0,air_velocity.y)
	if absf(pos.x)>19500 or absf(pos.z)>21100: crash_wait=2
	if pos.y<land_y(pos)-.2: crash_wait=2
	if pos.y<1100:
		var span=5.25*cars[ride].scale.x
		if blocked(pos) or blocked(pos+nose*1.7*cars[ride].scale.z) or blocked(pos-nose*4.8*cars[ride].scale.z+up) or blocked(pos+right*span+up*1.75) or blocked(pos-right*span+up*1.75): crash_wait=2
const city_names=["Aster","Bellport","Canyon","Dunlin","Ember","Fairview","Grove","Halcyon","Ibis","Juniper","Kestrel","Linden","Marlowe","Northstar","Orchid","Portside","Quartz","Raven","Solace","Tideway","Union","Vale","Willow","York","Zephyr","Beacon","Copper","Delta","Elm","Finch","Granite","Harbor","Indigo","Jade","Kingston","Lakeview","Mirage","Newhaven","Oxford","Palisade","Reed","Sable","Trinity","Upland","Verde","Wren","Yarrow","Zenith"]
func city_build():
	var shader=Shader.new()
	shader.code="""shader_type spatial;
	uniform sampler2D facade0 : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
	uniform sampler2D facade1 : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
	uniform sampler2D facade2 : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
	uniform sampler2D facade3 : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
	varying vec3 wp;
	varying float block_style;
	varying vec3 wn;
	void vertex(){
		wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
		wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
		block_style=fract(sin(dot(floor(MODEL_MATRIX[3].xz),vec2(7.39,13.89)))*421.);
	}
	void fragment(){
		vec2 p=vec2(abs(wn.x)>0.5?wp.z:wp.x,wp.y);
		vec2 uv=p*vec2(.061,-.064);
		vec3 surface;
		if(block_style<.25) surface=texture(facade0,uv).rgb;
		else if(block_style<.50) surface=texture(facade1,uv).rgb;
		else if(block_style<.75) surface=texture(facade2,uv).rgb;
		else surface=texture(facade3,uv).rgb;
		float dist=distance(wp,CAMERA_POSITION_WORLD);
		float spec=(block_style<.25||block_style>.75)?1.:.35;
		vec3 pane=surface*(.8+.22*COLOR.rgb);
		if(abs(wn.y)>.6) pane=vec3(.19,.21,.23);
		ALBEDO=pane;
		ROUGHNESS=.78-.49*spec;
		METALLIC=.19*spec;
		EMISSION=pane*(.16+.18*spec)*step(abs(wn.y),.4);
	}"""
	var mat=ShaderMaterial.new()
	mat.shader=shader
	var sheet=preload("res://facade.png").get_image()
	if sheet.is_compressed(): sheet.decompress()
	var half=int(sheet.get_width()/2)
	for u in 4:
		var tile=sheet.get_region(Rect2i((u%2)*half+2,int(u/2)*half+2,half-4,half-4))
		tile.generate_mipmaps()
		mat.set_shader_parameter("facade"+str(u),ImageTexture.create_from_image(tile))
	var m=BoxMesh.new()
	m.material=mat
	rng.seed=450221
	for i in range(-3,4):
		for j in range(-3,4):
			if i==0 and j==0: continue
			var id=metros.size()
			var city=city_names[id]
			var base=Vector3(i*5400,0,j*5800)
			var runway=base+Vector3(0,0,2130)
			metros.append([base,city])
			runways.append(runway)
			places[city]=base+Vector3(4,0,254)
			places[city+" Air"]=runway
			var fx=finishes[id%10]
			var wall_color=["7492a6","507489","84766c","475976","507c80","759099"][id%6]
			for f in [-1,1]:
				shape(base+Vector3(25*f,.106,1600),Vector3(.35,.028,1050),white)
				for b in range(1100,2140,52):
					shape(base+Vector3(25*f,.56,b),Vector3(.55,.94,.55),"fff39c")
				for x in [4,8,12,16,20]:
					shape(base+Vector3(x*f,.13,2075),Vector3(2,.03,40),white)
			for b in range(1120,2100,33): shape(base+Vector3(0,.115,b),Vector3(1,.034,17),white)
			pass
			for b in [1530,1630,1730]:
				city_box(base+Vector3(135,12,b),Vector3(50,24,80),fx)
			var transforms=[]
			var shades=[]
			for x in range(-6,6):
				for z in range(-6,6):
					var center=base+Vector3(180*x+90,0,180*z+90)
					var dist=center.distance_to(base)
					if rng.randf()<.14 and dist>225:
						shape(center+Vector3(0,.019,0),Vector3(140,.09,140),"90b961")
						for t in 6:
							var p=center+Vector3(rng.randf_range(-55,55),6,rng.randf_range(-55,55))
							shape(p,Vector3(12,15,12),"437951",null,1)
						continue
					var height=roundi((56+float(id%6)*17+360*exp(-dist/380))*rng.randf_range(.43,1.26))
					if x==0 and z==0: height=386+id*4
					var width=rng.randi_range(63,117)
					var depth=rng.randi_range(58,111)
					var tint=Color(wall_color).lerp(Color("dedacb"),rng.randf_range(.02,.46))
					var floors=3 if height>190 else 1
					for tier in floors:
						var size=Vector3(width*(1-.21*tier),float(height)/floors,depth*(1-.22*tier))
						var p=center+Vector3.UP*(tier+.5)*size.y
						transforms.append(Transform3D(Basis.IDENTITY.scaled(size),p))
						shades.append(tint)
						index_wall(p,size)
						if floors==3: shape(p+Vector3.UP*size.y*.49,Vector3(size.x+1.2,2,size.z+1.2),fx)
					var roof=center+Vector3.UP*height
					shape(roof+Vector3(0,3,0),Vector3(16,6,14),"6a7679")
					index_wall(roof+Vector3(0,3,0),Vector3(16,6,14))
					if height>300:
						index_wall(center+Vector3(0,height+19,0),Vector3(3,41,3))
						shape(center+Vector3(0,height+19,0),Vector3(2.8,40,2.8),ink)
						shape(center+Vector3(0,height+39,0),Vector3(4,4,4),"fff39c")
					for f in [-1,1]:
						var side=center+Vector3(f*58,12,f*55)
						var s=Vector3(26,24+id%4*7,24)
						side.y=s.y*.5
						transforms.append(Transform3D(Basis.IDENTITY.scaled(s),side))
						shades.append(tint.darkened(.18))
						index_wall(side,s)
			var blocks=MultiMesh.new()
			blocks.transform_format=MultiMesh.TRANSFORM_3D
			blocks.use_colors=true
			blocks.mesh=m
			blocks.instance_count=transforms.size()
			for t in transforms.size():
				blocks.set_instance_transform(t,transforms[t])
				blocks.set_instance_color(t,shades[t])
			var inst=MultiMeshInstance3D.new()
			add_child(inst)
			inst.multimesh=blocks
			inst.visibility_range_end=8500
			bake()
	places["Skyline runway"]=nearest_strip(Vector3.ZERO)
func index_wall(p,s):
	for x in range(roundi((p.x-s.x*.5-3)/400),roundi((p.x+s.x*.5+3)/400)+1):
		for z in range(roundi((p.z-s.z*.5-3)/420),roundi((p.z+s.z*.5+3)/420)+1):
			var key=Vector2i(x,z)
			if not zones.has(key): zones[key]=[]
			zones[key].append([Rect2(p.x-s.x*.5,p.z-s.z*.5,s.x,s.z),p.y-s.y*.5,p.y+s.y*.5])
func city_box(p,s,c):
	shape(p,s,c)
	index_wall(p,s)
func nearest_city(p):
	var best=Vector3.ZERO
	for m in metros:
		if p.distance_squared_to(m[0])<p.distance_squared_to(best): best=m[0]
	return best


func test_key(code,down):
	var e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func test_scroll(button):
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=button
		e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
func flight_check():
	await get_tree().process_frame
	if OS.get_cmdline_user_args().has("--city-check"):
		city_check()
		return
	if OS.get_cmdline_user_args().has("--jumbo"):
		open_grid(1)
		choose(entries[1].back())
	test_key(KEY_P,true)
	test_key(KEY_P,false)
	test_scroll(MOUSE_BUTTON_WHEEL_UP)
	test_key(KEY_W,true)
	for i in 16:
		if i==6: test_scroll(MOUSE_BUTTON_WHEEL_DOWN)
		if i==14: test_scroll(MOUSE_BUTTON_WHEEL_DOWN)
		if i==10: test_scroll(MOUSE_BUTTON_WHEEL_UP)
		for frame in 60: await get_tree().process_frame
		print("CHECK ",i+1," kph=",roundi(speed*3.6)," alt=",snappedf(pos.y,.01)," climb=",snappedf(air_velocity.y,.01)," pitch=",roundi(rad_to_deg(asin(-attitude.z.y)))," throttle=",throttle," mode=",page)
	test_key(KEY_W,false)
	finish()



var heights=PackedFloat32Array()
const NX=785
const NZ=849
func land_y(p):
	var x=clampf(p.x*.02+392,0,783.999)
	var z=clampf(p.z*.02+424,0,847.999)
	var i=int(z)*NX+int(x)
	var u=x-int(x)
	var v=z-int(z)
	if u+v<=1: return heights[i]*(1-u-v)+heights[i+1]*u+heights[i+NX]*v
	return heights[i+NX+1]*(u+v-1)+heights[i+NX]*(1-u)+heights[i+1]*(1-v)
func make_land():
	var noise=FastNoiseLite.new()
	noise.seed=471
	noise.frequency=.00068
	noise.fractal_octaves=4
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in NZ:
		for i in NX:
			var x=(i-392)*50
			var z=(j-424)*50
			var dx=absf(wrapf(x,-2700,2700))
			var dz=absf(wrapf(z,-2900,2900))
			var region=noise.get_noise_2d(x*.36+10032,z*.36-4001)
			var mx=absf(wrapf(x,-2700,2700))
			var mz=wrapf(z,-2900,2900)
			var setback=maxf(dx,dz)
			var mask=smoothstep(80,930+region*380,minf(dx,dz))*smoothstep(1160,2460+region*500,setback)*smoothstep(2180,3200,maxf(abs(x),abs(z)))
			if mz>980 and mz<2380: mask*=smoothstep(185,750,mx)
			var h=mask*(.72+region*.55)*(160+720*pow(1.0-absf(noise.get_noise_2d(x,z)),2))
			heights.append(h)
			st.add_vertex(Vector3(x,h-.11,z))
			if i>0 and j>0:
				var t=j*NX+i
				for k in [t-NX-1,t-NX,t-1,t-1,t-NX,t]: st.add_index(k)
	st.generate_normals()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://ground.gdshader")
	mat.set_shader_parameter("grass",tiles[3])
	mat.set_shader_parameter("paving",tiles[1])
	mat.set_shader_parameter("asphalt",tiles[0])
	var terrain=MeshInstance3D.new()
	terrain.mesh=st.commit()
	terrain.material_override=mat
	terrain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(terrain)
var forest_count=0
func woodland():
	var rnd=RandomNumberGenerator.new()
	rnd.seed=882
	var tree_mesh=grove_mesh()
	for x in range(-10,10):
		for z in range(-11,11):
			var mm=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.use_colors=true
			mm.mesh=tree_mesh
			mm.instance_count=672
			var n=0
			for b in 56:
				var bx=(x+rnd.randf())*2000
				var bz=(z+rnd.randf())*2000
				for a in 12:
					var p=Vector3(bx+rnd.randfn(0,48),0,bz+rnd.randfn(0,48))
					if absf(p.x)>19565 or absf(p.z)>21160 or (absf(p.x)<1910 and absf(p.z)<2010): continue
					var dx=absf(wrapf(p.x,-2700,2700))
					var dz=absf(wrapf(p.z,-2900,2900))
					if minf(dx,dz)<33 or maxf(dx,dz)<1140 or (dx<185 and dz<2180): continue
					p.y=land_y(p)
					if p.y>720: continue
					var h=rnd.randf_range(12,29)
					var col=Color("245136").lerp(Color("799244"),rnd.randf()*.7)
					var w=h*rnd.randf_range(.57,.98)
					mm.set_instance_transform(n,Transform3D(Basis(Vector3.UP,rnd.randf()*TAU).scaled_local(Vector3(w,h,w)),p))
					mm.set_instance_color(n,col)
					n+=1
			forest_count+=n
			mm.visible_instance_count=n
			var inst=MultiMeshInstance3D.new()
			inst.multimesh=mm
			inst.visibility_range_end=4700
			inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(inst)

var rotor_velocity=Vector3.ZERO
var rotor_id=-1
var rotor_lift=0.0
var tilt=0.0
var bank_angle=0.0
var spin=0.0
func support(p):
	var base=ground(p)
	var group=walls if abs(p.x)<205 and abs(p.z)<220 else zones.get(Vector2i(roundi(p.x/400),roundi(p.z/420)),[])
	for w in group:
		if w[2]<=p.y+.18 and w[2]>base and w[0].grow(.28).has_point(Vector2(p.x,p.z)): base=w[2]
	return base
func body_hits(p):
	if blocked(p): return true
	if ride<0: return false
	var n=cars[ride]
	var f=forward()
	var tail=9 if n.get_meta("long",false) else 2
	return blocked(p+f*1.75) or blocked(p-f*tail) or (tail>3 and blocked(p-f*4.5))
func rotor_hits(p):
	var n=cars[ride]
	var b=n.basis.orthonormalized()
	if blocked(p) or blocked(p+b.z*n.scale.z*4.6+b.y*1.05): return true
	for j in 8:
		var a=j*PI/4
		if blocked(p+(b.x*cos(a)+b.z*sin(a))*4.84*n.scale.x+b.y*2.45*n.scale.y): return true
	return false
func helicopter(dt):
	if rotor_id!=ride:
		rotor_id=ride
		rotor_velocity=Vector3.ZERO
		tilt=0
		bank_angle=0
		spin=0
	var n=cars[ride]
	var ahead=controls(KEY_W,KEY_S)
	var steer=controls(KEY_A,KEY_D)
	var side=controls(KEY_C,KEY_Z)
	var lift=controls(KEY_E,KEY_Q)
	if abs(rotor_lift)>.001: lift=clampf(lift+rotor_lift*2,-1,1)
	rotor_lift=move_toward(rotor_lift,0,dt*1.15)
	var hover=Input.is_key_pressed(KEY_SPACE)
	if hover:
		ahead=0
		steer=0
		side=0
		lift=0
	var floor_y=support(pos)
	var air=clampf((pos.y-floor_y)/2,0,1)
	spin=lerpf(spin,steer*(1.37-speed*.006),1-exp(-dt*4))
	yaw+=spin*dt
	var forward_v=forward()
	var right=forward_v.cross(Vector3.UP)
	var lateral=rotor_velocity.dot(right)
	tilt=lerpf(tilt,-ahead*.40*air,1-exp(-dt*3.7))
	bank_angle=lerpf(bank_angle,clampf(-side*.34+spin*.34+lateral*.005,-.56,.56)*air,1-exp(-dt*3.5))
	n.rotation=Vector3(tilt,yaw,bank_angle)
	var top=94.0+float(n.get_meta("catalog",0)%11)
	var desired=forward_v*(-sin(tilt)*top/.3894)+right*(side*49)*air
	desired.y=lift*(32 if lift>0 else 24)
	var wind=1-exp(-dt*(2.25 if hover else .51))
	var new_v=rotor_velocity.lerp(desired,wind)
	new_v.y=lerpf(rotor_velocity.y,desired.y,1-exp(-dt*3.6))
	rotor_velocity=new_v
	var steps=maxi(1,ceili(new_v.length()*dt/.55))
	for j in steps:
		var next=pos+rotor_velocity*(dt/steps)
		var surface=support(pos)
		if next.y<=surface and rotor_velocity.y<=0:
			next.y=surface
			rotor_velocity.y=0
		next.y=minf(3600,next.y)
		if rotor_hits(next):
			rotor_velocity=Vector3.ZERO
			break
		pos=next
	speed=rotor_velocity.length()
	n.position=pos
	rotors[ride].rotation.y+=dt*(29+speed*.05)
	if n.has_meta("rotor2"): n.get_meta("rotor2").rotation.y-=dt*31

var texmats={}
func wrap_texture(n,id):
	for obj in n.get_children():
		if not obj is MeshInstance3D: continue
		var src=obj.mesh.surface_get_material(0)
		if src==null: continue
		var key=str(id%12)+src.albedo_color.to_html()
		if not texmats.has(key):
			var m=StandardMaterial3D.new()
			m.albedo_texture=tiles[[1,0,1,2,3,1][id%6]]
			m.albedo_color=src.albedo_color.lightened(.09)
			m.uv1_triplanar=true
			m.uv1_scale=Vector3.ONE*(.29+.06*(id%5))
			m.uv1_offset=Vector3(id%7*.11,id%9*.08,0)
			m.roughness=.74
			m.albedo_color*=1.55 if id%6 in [1,3,4] else 1.12
			texmats[key]=m
		obj.material_override=texmats[key]
func armadillo(n):
	shape(Vector3(0,.45,0),Vector3(1.13,.68,.64),"a86d47",n,1)
	for j in 8:
		var h=sqrt(1-pow((j-3.5)/5.0,2))
		shape(Vector3((j-3.5)*.128,.54,0),Vector3(.19,.82*h,.82*h),"ba8458" if j%2 else "895343",n,1)
	shape(Vector3(.56,.36,0),Vector3(.45,.4,.44),"bd936f",n,1)
	shape(Vector3(.76,.29,0),Vector3(.36,.23,.25),"c99f79",n,1)
	shape(Vector3(.935,.3,0),Vector3(.11,.11,.14),dark,n,1)
	for f in [-1,1]:
		shape(Vector3(.55,.59,f*.14),Vector3(.14,.31,.13),"a56c59",n,1)
		shape(Vector3(.69,.41,f*.17),Vector3(.086,.091,.083),dark,n,1)
		for a in [-1,1]: shape(Vector3(.32*a,.145,f*.22),Vector3(.16,.3,.12),"966442",n,1)
	for j in 6: shape(Vector3(-.52-.09*j,.36-.04*j,0),Vector3(.17,.18-j*.021,.17-j*.019),"83523e",n,1)
func animal(n,i,c):
	var kind=bag[i-6][0].to_lower()
	if kind in ["dolphin","cod","salmon","fish","pufferfish","tropical fish","squid","glow squid","axolotl","tadpole","guardian","turtle"]:
		var skin={"dolphin":"6dacc5","salmon":"dc7356","axolotl":"f7b1ad","turtle":"72ad5a"}.get(kind,c)
		shape(Vector3(0,.44,0),Vector3(1.45,.59,.65),skin,n,1)
		shape(Vector3(-.71,.4,0),Vector3(.43,.14,.73),skin,n,1)
		shape(Vector3(.62,.4,0),Vector3(.53,.22,.36),skin,n,1)
		for f in [-1,1]:
			shape(Vector3(.48,.5,f*.23),Vector3(.081,.082,.084),dark,n,1)
			shape(Vector3(.12,.38,.38*f),Vector3(.28,.12,.53),skin,n,1)
		return
	if kind in ["bee","bat","chicken","parrot","allay","phantom","vex","ender dragon"]:
		var skin={"bee":gold,"chicken":white,"bat":dark,"allay":"74e6ec"}.get(kind,c)
		shape(Vector3(0,.65,0),Vector3(.98,.68,.71),skin,n,1)
		for f in [-1,1]:
			shape(Vector3(.37,.73,.16*f),Vector3(.11,.12,.13),dark,n,1)
			shape(Vector3(0,.96,.48*f),Vector3(.63,.119,.88),white,n,1,Vector3(-f*.53,0,0))
			if kind=="bee": shape(Vector3(f*.16,.65,0),Vector3(.11,.69,.72),dark,n,1)
			if kind=="chicken": shape(Vector3(.13,.2,f*.17),Vector3(.07,.42,.07),gold,n)
		return
	if "spider" in kind or kind in ["silverfish","endermite","crab"]:
		shape(Vector3(0,.32,0),Vector3(.68,.52,.89),dark,n,1)
		for f in [-1,1]:
			for j in 4: shape(Vector3(.43*f,.24,-.42+j*.28),Vector3(.79,.103,.12),c,n,0,Vector3(0,.35*f,-.45*f))
			shape(Vector3(.13*f,.4,-.4),Vector3(.09,.09,.11),red,n,1)
		return
	if kind in ["villager","player","witch","zombie","skeleton","husk","creeper","pillager","enderman","iron golem","vindicator","blaze","drowned","evoker","stray","snow golem"]:
		shape(Vector3(0,1,0),Vector3(.66,.85,.46),c,n)
		shape(Vector3(0,1.65,0),Vector3(.53,.59,.48),"ae8864",n,1)
		for f in [-1,1]:
			shape(Vector3(.19*f,.36,0),Vector3(.21,.7,.27),ink,n)
			shape(Vector3(.42*f,1,0),Vector3(.17,.74,.22),c,n)
			shape(Vector3(.11*f,1.68,-.224),Vector3(.061,.071,.05),ink,n)
		return
	c={"pig":"f7a19a","rabbit":"e1d6c0","cat":"eeaa69","cow":"695343","horse":"926341","sheep":white,"wolf":"939495","panda":white}.get(kind,c)
	if kind in ["cat","wolf","fox","horse","cow","pig","rabbit"]:
		shape(Vector3(0,1,.65),Vector3(.13,.7,.13),c,n,0,Vector3(.44,0,0))
	var h=.32+.12*(i%5)
	shape(Vector3(0,h+.24,0),Vector3(.81,.69,1.08),c,n,1)
	shape(Vector3(0,h+.63,-.48),Vector3(.68,.6,.64),c,n,1)
	for f in [-1,1]:
		shape(Vector3(f*.16,h+.67,-.756),Vector3(.092,.092,.092),dark,n,1)
		shape(Vector3(f*.22,h+.93,-.48),Vector3(.15,.63 if kind=="rabbit" else .15+.096*(i%4),.11),c,n,1)
		for a in [-1,1]: shape(Vector3(f*.24,h/2,a*.29),Vector3(.17,h,.17),ink,n)
var quick=[0,1,2,3,4,5,6,7,8]
var active_slot=0
var dragging=-1
var studio
var display_models
func studio_setup():
	studio=SubViewport.new()
	studio.size=Vector2i(1080,600)
	studio.transparent_bg=true
	studio.own_world_3d=true
	studio.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(studio)
	display_models=node(Vector3.ZERO,studio)
	var viewer=Camera3D.new()
	studio.add_child(viewer)
	viewer.projection=Camera3D.PROJECTION_ORTHOGONAL
	viewer.size=10
	viewer.position.z=8
	viewer.environment=Environment.new()
	viewer.environment.background_mode=Environment.BG_COLOR
	viewer.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	viewer.environment.ambient_light_color=Color.WHITE
	viewer.environment.ambient_light_energy=.83
	var key=DirectionalLight3D.new()
	studio.add_child(key)
	key.rotation=Vector3(-.68,-.63,0)
	key.light_energy=1.18
func pack_models():
	if tab==2:
		gun_previews()
		return
	if tab!=3 or studio==null: return
	for n in display_models.get_children(): n.free()
	for j in 45:
		var i
		if j>=36: i=quick[j-36]
		elif j+offset<filtered.size(): i=filtered[j+offset][1]
		else: continue
		var root=node(Vector3((j%9-4)*2,4-int(j/9)*2,0),display_models)
		var item=node(Vector3.ZERO,root)
		if i<6:
			build(Vector3.ZERO,i)
			var made=builds.pop_back()[0]
			made.reparent(item,false)
		else: prop(item,i)
		var bounds=AABB()
		for model in (item.get_child(0) if i<6 else item).get_children():
			if model is Label3D: model.visible=false
			elif model is MeshInstance3D: bounds=bounds.merge(model.transform*model.get_aabb())
		item.position=-bounds.get_center()
		root.rotation=Vector3(.33,-.53,0) if i==7 or (i>=6 and bag[i-6][0] in ["Dolphin","Salmon","Turtle","Chicken","Bee","Axolotl"]) else Vector3(.33,2.6,0)
		root.scale=Vector3.ONE*1.37/maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
	studio.render_target_update_mode=SubViewport.UPDATE_ONCE
func pack_cell(p):
	var a=floori((p.x-43)/90)
	var b=floori((p.y-177)/90)
	if a<0 or a>=9 or b<0 or b>=5: return -1
	return b*9+a
func pack_id(j):
	if j<0: return -1
	if j>=36: return quick[j-36]
	return filtered[offset+j][1] if offset+j<filtered.size() else -1
func pack_select(slot):
	active_slot=slot
	selection=quick[slot]
	equip(-1)
	close()
func pack_click(e):
	var j=pack_cell(e.position)
	var idx=pack_id(j)
	if e.pressed:
		if e.button_index==4 or e.button_index==5: flip(1 if e.button_index==5 else -1)
		elif e.position.y>=612:
			if e.position.x>1090: flip(1)
			elif e.position.x>945: flip(-1)
			else: close()
		elif idx>=0:
			if e.button_index==2:
				quick[active_slot]=idx
				active_slot=(active_slot+1)%9
				pack_models()
			else: dragging=j
	elif dragging>=0:
		var start=dragging
		dragging=-1
		if j>=36 and j!=start:
			var from=pack_id(start)
			if start>=36: quick[start-36]=quick[j-36]
			quick[j-36]=from
			active_slot=j-36
			pack_models()
		elif start==j and idx>=0:
			if j>=36: pack_select(j-36)
			else:
				quick[active_slot]=idx
				pack_select(active_slot)
func draw_pack():
	var hover=pack_cell(ui.get_local_mouse_position())
	for j in 45:
		var x=43+j%9*90
		var y=177+int(j/9)*90
		var fill="394d54" if j>=36 else "222d34"
		if j==hover: fill="576568"
		if j==active_slot+36: box(x-2,y-2,89,89,lime,8)
		box(x,y,85,85,fill,6)
		if j>=36: label(x+5,y+16,str(j-35),13,lime)
	ui.draw_texture_rect(studio.get_texture(),Rect2(41,175,810,450),false)
	var j=hover if pack_id(hover)>=0 else (0 if filtered.size()>0 else 36+active_slot)
	if dragging>=0: j=dragging
	var i=pack_id(j)
	box(876,177,355,444,"212c32",10)
	if i>=0:
		var row=entries[3][i]
		label(899,212,row[2].to_upper()+"     /     "+str(i+1),15,lime,true)
		ui.draw_texture_rect_region(studio.get_texture(),Rect2(935,211,224,224),Rect2(j%9*120,int(j/9)*120,120,120))
		label(899,455,row[0].left(28),18,white,true)
		if row[0].length()>28: label(899,477,row[0].substr(28,29),16,white)
		label(899,515,"Click to equip    •    B to place",16)
		label(899,546,"Drag to a numbered quick slot",16)
		label(899,577,"Right click to fill the next slot",16)
	label(43,665,"1–9   Quick slots      •      Wheel   Browse      •      Tab   Close",17,white)
	label(749,666,"Page %d / %d"%[int(offset/36)+1,maxi(1,ceili(filtered.size()/36.0))],17,lime)
	for k in 2:
		box(953+k*143,638,134,48,lime,6)
		label(978+k*143,669,["‹   Back","Next   ›"][k],18,dark,true)

func grove_mesh():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk=CylinderMesh.new()
	trunk.height=.6
	trunk.radial_segments=4
	trunk.rings=0
	trunk.top_radius=.022
	trunk.bottom_radius=.055
	st.append_from(trunk,0,Transform3D(Basis.IDENTITY,Vector3(0,.24,0)))
	var crown=SphereMesh.new()
	crown.radial_segments=6
	crown.rings=3
	crown.height=1
	st.append_from(crown,0,Transform3D(Basis.IDENTITY.scaled(Vector3(.9,.73,.87)),Vector3(.03,.65,0)))
	st.append_from(crown,0,Transform3D(Basis.IDENTITY.scaled(Vector3(.67,.56,.66)),Vector3(-.22,.53,.15)))
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=1
	st.set_material(mat)
	return st.commit()

var walkers=[]
var furniture=[]
var city_anchor=Vector3.ZERO
const shop_names=["ROAST","FIELD & CO.","NORTHLINE","STUDIO 81","THE RECORD ROOM","DAYBREAK","NOVA","COAST CYCLES","GRAND HOTEL","LINDEN BOOKS","WEST MARKET","FERN","CORNER DELI","PHOTOLAB"]
func decor(p,s,c,k=0):
	shape(p,s,c,null,k)
func dress_streets():
	for i in 42: citycars.append(vehicle(Vector3.ZERO,0,finishes[(i*7)%10],0,true))
	for i in 98: walkers.append(person(Vector3.ZERO,i))
	for ix in range(-2,3):
		for iz in range(-2,3):
			var start=get_child_count()
			for side in [-1,1]:
				for axis in 2:
					var d=Vector3(0,0,1) if axis==0 else Vector3(1,0,0)
					var perp=Vector3(d.z,0,d.x)*side
					var asphalt_edge=perp*13
					decor(asphalt_edge+d*90,Vector3(.19,.19,.19)+d*155,"c2bbac")
					for q in [22,67,110,155]:
						var p=asphalt_edge+d*q
						decor(p+Vector3.UP*3.6,Vector3(.18,7.2,.18),ink,2)
						decor(p+Vector3.UP*7.2-perp*1.25,Vector3(.24,.22,.24)+perp.abs()*2.5,ink)
						decor(p+Vector3.UP*7.05-perp*2.25,Vector3(.37,.14,.37)+perp.abs()*.88,"fff39c")
						var tr=p+d*9+perp*1.6
						decor(tr+Vector3.UP*.31,Vector3(2.15,.62,2.15),"8d8176")
						elm(tr+Vector3.UP*.48,8.3+sin(ix+iz+q)*1.6)
					var stop=asphalt_edge+d*18
					decor(stop+Vector3.UP*1.45,Vector3(.12,2.9,.12),ink,2)
					decor(stop+Vector3.UP*3,Vector3(.49,1.33,.49),dark)
					for t in 3: decor(stop+Vector3.UP*(3.4-t*.38)-d*.26,Vector3(.28,.28,.28),[red,gold,"49ffdf"][t],1)
					var p1=perp*14.6+d*49
					decor(p1+Vector3.UP*.55,Vector3(.44,.12,.44)+d*2.3,wood)
					decor(p1+Vector3.UP*.93+perp*.25,Vector3(.12,.55,.12)+d*2.6,wood)
					for f in [-1,1]: decor(p1+Vector3.UP*.25+d*f*.93,Vector3(.22,.55,.22),ink)
					decor(p1+d*3+Vector3.UP*.52,Vector3(.72,1.04,.72),ink,2)
					decor(p1+d*6+Vector3.UP*.51,Vector3(.46,1,.46),red,2)
					for off in [35,145]:
						var idx=posmod(ix*17+iz*23+axis*3+side*2+off,14)
						var front=perp*(19 if axis==0 else 23)+d*off
						var tint=finishes[idx%10]
						decor(front+Vector3.UP*4.73-perp*.27,Vector3(.4,1.29,.4)+d*19,tint)
						decor(front+Vector3.UP*3.92-perp*1.12,Vector3(.2,.18,.2)+d*19+perp.abs()*2.33,tint)
						decor(front+Vector3.UP*1.93-perp*.09,Vector3(.1,3.8,.1)+d*19,"264456")
						for j in range(-9,10,3):
							decor(front+Vector3.UP*1.9-perp*.24+d*j,Vector3(.11,3.8,.11),dark)
							decor(front+Vector3.UP*3.57-perp*.2+d*j,Vector3(.13,.09,.13)+d*1.65,"fff39c")
						sign3(front+Vector3.UP*4.71-perp*.53,shop_names[idx],.016,atan2(-perp.x,-perp.z),white)
					for j in [61,94,127]:
						var car=perp*10.3+d*j
						var color=finishes[posmod(ix*3+iz*7+side*j,10)]
						decor(car+Vector3.UP*.71,Vector3(1.98,.73,1.98)+d*2.65,color)
						decor(car+Vector3.UP*1.29,Vector3(1.74,.54,1.74)+d*.97,glass)
						decor(car+Vector3.UP*1.58,Vector3(1.87,.105,1.87)+d*.99,color)
						for f in [-1,1]:
							decor(car+d*2.35*f+Vector3.UP*.71,Vector3(.15,.17,.15)+perp.abs()*1.37,dark)
							for k in [-1,1]:
								decor(car+d*2.35*f+Vector3.UP*.88+perp*.73*k,Vector3(.14,.22,.14)+perp.abs()*.23,red if f>0 else white)
								decor(car+d*1.47*f+perp*.98*k+Vector3.UP*.4,Vector3(.49,.49,.49),glass,1)
							for k in [-1,1]: decor(car+Vector3.UP*.4+d*1.47*f+perp*.91*k,Vector3(.75,.76,.75),dark,1)
			bake()
			var chunk=node(Vector3.ZERO)
			for j in range(get_child_count()-2,start-1,-1):
				var obj=get_child(j)
				obj.reparent(chunk,false)
				if obj is Label3D: obj.visibility_range_end=155
			chunk.visible=false
			furniture.append([chunk,ix,iz])
func update_city():
	var center=nearest_city(pos)
	var nearby=center!=Vector3.ZERO and center.distance_to(pos)<1490
	var anchor=center+Vector3(round((pos.x-center.x)/180)*180,0,round((pos.z-center.z)/180)*180)
	for group in furniture:
		var p=anchor+Vector3(group[1]*180,0,group[2]*180)
		var delta=p-center
		group[0].visible=nearby and delta.x>=-1080 and delta.x<1080 and delta.z>=-1080 and delta.z<1080
		group[0].position=p
	for j in walkers.size():
		var n=walkers[j]
		n.visible=nearby and pos.y<200
		if not n.visible: continue
		var s=1 if j%2 else -1
		var x=180*(j%3-1)+s*(15.5+1.8*sin(j*31.0))
		var z=fposmod(elapsed*(1.06+.17*(j%4))+j*61,360)-180
		var d=Vector3(x,0,z*s) if j<49 else Vector3(z*s,0,x)
		n.position=anchor+d
		n.visible=absf(n.position.x-center.x)<1080 and absf(n.position.z-center.z)<1080
		n.rotation.y=(PI if s>0 else 0)+(.5*PI if j>=49 else 0.0)
		n.get_child(0).rotation.x=.49*sin(elapsed*8+j)
		n.get_child(1).rotation.x=-n.get_child(0).rotation.x
	for j in citycars.size():
		var n=citycars[j]
		n.visible=nearby
		if not nearby: continue
		var f=1 if j%2==0 else -1
		var horizontal=j>=26
		var lane=180*(j%3-1)
		var along=fposmod((elapsed*11+j*77)*f,540)-270
		var d=Vector3(lane-f*3.6,0,along) if not horizontal else Vector3(along,0,lane+f*3.6)
		n.position=anchor+d
		n.visible=absf(n.position.x-center.x)<1100 and absf(n.position.z-center.z)<1100
		n.rotation.y=(PI if f>0 else 0)+(.5*PI if horizontal else 0.0)

func gun_previews():
	for n in display_models.get_children(): n.free()
	for j in mini(20,filtered.size()-offset):
		var i=filtered[offset+j][1]
		var root=node(Vector3((j%5-2)*3.6,3.75-int(j/5)*2.5,0),display_models)
		var length=gun_length(i)
		var item=node(Vector3(0,.045,(length-(0 if int(i/50) in [0,5,8] else .24))*.5),root)
		gun_body(item,i)
		root.rotation=Vector3(.15,-1.21,.07)
		root.scale=Vector3.ONE*minf(5.2,3.26/(length+.24))
	studio.render_target_update_mode=SubViewport.UPDATE_ONCE
func cloud_sky():
	var sh=Shader.new()
	sh.code="""shader_type sky;
	float random2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
	float n(vec2 p){
		vec2 f=fract(p); f=f*f*(3.-2.*f); vec2 i=floor(p);
		return mix(mix(random2(i),random2(i+vec2(1.,0.)),f.x),mix(random2(i+vec2(0.,1.)),random2(i+vec2(1.)),f.x),f.y);
	}
	void sky(){
		float y=max(0.,EYEDIR.y);
		vec3 c=mix(vec3(.85,.91,.98),vec3(.075,.32,.68),pow(y,.46));
		vec2 p=EYEDIR.xz/(y+.08)*2.28;
		float clouds=.5*n(p)+.28*n(p*2.4)+.14*n(p*5.3)+.08*n(p*13.);
		c=mix(c,vec3(.99,.96,.9),smoothstep(.52,.74,clouds)*smoothstep(.02,.2,y)*.95);
		if(LIGHT0_ENABLED)c+=vec3(1.,.86,.62)*pow(max(0.,dot(EYEDIR,LIGHT0_DIRECTION)),240.)*1.8;
		COLOR=c;
	}"""
	var mat=ShaderMaterial.new()
	mat.shader=sh
	return mat

func city_check():
	savefile="user://city-qa.bin"
	print("trees ",forest_count," effects ",sounds.size()," slots ",entries[3].size())
	ride=starter_plane+1
	pos=Vector3(0,0,-3670)
	yaw=0
	test_key(KEY_E,true)
	for j in 120: drive(1.0/60)
	test_key(KEY_E,false)
	test_key(KEY_W,true)
	for j in 480: drive(1.0/60)
	test_key(KEY_W,false)
	print("Cruise ",speed," tilt ",rad_to_deg(tilt)," altitude ",pos.y)
	test_key(KEY_SPACE,true)
	for j in 180: drive(1.0/60)
	test_key(KEY_SPACE,false)
	print("Hover ",speed," tilt ",tilt)
	var ctr=metros[0][0]
	var obstacles=zones[Vector2i(roundi(ctr.x/400),roundi(ctr.z/420))]
	var chosen
	for w in obstacles:
		if w[0].size.x==26:
			chosen=w
			break
	if chosen!=null:
		var pt=chosen[0].get_center()
		pos=Vector3(pt.x,chosen[2]+11,pt.y)
		rotor_velocity=Vector3.ZERO
		test_key(KEY_Q,true)
		for j in 130: drive(1.0/60)
		test_key(KEY_Q,false)
		print("Roof ",chosen[2]," landed ",pos.y," blocked just below ",blocked(pos-Vector3.UP*.5))
	ride=starter_plane
	yaw=0
	reset_flight()
	pos=Vector3(ctr.x+90,180,ctr.z+90)
	on_ground=false
	air_velocity=Vector3(0,0,-66)
	air_step(.00833,0,0,0,0,false)
	print("Aircraft impact ",crash_wait," inside ",blocked(pos))
	runway_reset()
	for i in 500: equip(i)
	equip(-1)
	open_grid(3)
	for j in 88:
		offset=j*36
		pack_models()
	print("Preview check complete")
	quick[5]=7
	save_game()
	quick[5]=0
	resume_game()
	print("Saved slot restored ",quick[5])
	finish()

