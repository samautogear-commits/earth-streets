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
		if k==0: m=BoxMesh.new()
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
	var h=rng.randf_range(3.7,6.4)
	shape(Vector3(x,h*.37,z),Vector3(.4,h*.74,.4),wood,null,2)
	for j in 4:
		var a=j*2.1
		shape(Vector3(x+cos(a),h+j*.52,z+sin(a)),Vector3(4,4.8,4),["437951","548852","71a44e","88b654"][j],null,1)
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
	shape(b+Vector3(0,4.35,0),Vector3(15,.4,11),ink)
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
	shape(Vector3(0,-2.1,0),Vector3(3920,4,4240),"90b961")
	shape(Vector3(0,-3,0),Vector3(6000,3,6000),"358eae")
	for i in 64:
		var a=i*2.4
		var d=rng.randf_range(2700,3300)
		shape(Vector3(cos(a)*d,-25,sin(a)*d),Vector3(220,rng.randf_range(110,350),220),"689095",null,3)
		shape(Vector3(rng.randf_range(-500,500),rng.randf_range(105,160),rng.randf_range(-500,500)),Vector3(85,12,40),"fffaf1",null,1)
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
	shape(Vector3(-43,5.82,36),Vector3(44,.36,32),"b8b7ac")
	for x in [-64,-22]:
		for z in range(21,53,10): solid(Vector3(x,3,z),Vector3(.8,6,.8),white)
	for x in range(-62,-23,4): shape(Vector3(x,6.03,25),Vector3(.12,.04,6),white)
	shape(Vector3(-40,2.88,62),Vector3(7,.24,20.88),road,null,0,Vector3(.29146,0,0))
	for x in [-44,-36]: shape(Vector3(x,3.12,62),Vector3(.35,.6,20.88),white,null,0,Vector3(.29146,0,0))
	sign3(Vector3(-53,5.31,52.2),"SUNSET   PARKING",.014)
	shape(Vector3(-53,5.35,52),Vector3(12,1.25,.35),mint)
	for x in [-107,-93]: solid(Vector3(x,3,40),Vector3(1,6,28),ink)
	shape(Vector3(-100,6,40),Vector3(15,1,28),ink)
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

var savefile="user://town.save"
var frame_path="user://postcard.png"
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
	cam.near=.055
	cam.far=2510
	cam.current=true
	cam.add_child(hand)
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("116bb6")
	sky.sky_horizon_color=Color("ffecd3")
	sky.ground_horizon_color=Color("ffecd3")
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d8e7ff")
	env.ambient_light_energy=.64
	env.fog_enabled=true
	env.fog_density=.00125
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
	residents()
	vehicle(Vector3(1.36,0,68.7),0,gold)
	vehicle(Vector3(130,0,-82),1,red)
	vehicle(Vector3(111,.1,-61),2,mint)
	vehicle(Vector3(-33,6,34),0,red)
	framed=Sprite3D.new()
	add_child(framed)
	framed.position=Vector3(3.17,2,59)
	framed.rotation.y=PI/2
	resume_game()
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
	prepare()
	add_child(audio)
	var gen=AudioStreamGenerator.new()
	gen.mix_rate=22050
	gen.buffer_length=.15
	audio.stream=gen
	audio.play()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	update_cam()
func sfx():
	if not audio.playing: return
	var playback=audio.get_stream_playback()
	if playback==null: return
	var count=playback.get_frames_available()
	var samples=PackedVector2Array()
	samples.resize(count)
	var freq=34+abs(speed)*3
	for i in count:
		phase+=1.0/22050
		var wave=.011*sin(phase*79)*sin(phase*61)
		if ride>=0: wave+=.055*(sin(phase*TAU*freq)+.37*sin(phase*TAU*freq*2))
		elif fmod(phase,6)<.37: wave+=.025*sin(phase*TAU*1600+12*sin(phase*41))*sin(phase*PI/.37)
		if kick>0: wave+=randf_range(-.22,.22)*kick
		if bell>0:
			wave+=bell*.18*sin(phase*TAU*(660 if bell>.32 else 880))
			bell-=1.0/22050
		samples[i]=Vector2(wave,wave) if not muted else Vector2.ZERO
	playback.push_buffer(samples)
func finish():
	save_game()
	audio.stop()
	audio.stream=null
	await get_tree().create_timer(.21).timeout
	get_tree().quit()
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready(): finish()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and page=="" : open_grid(5)
func note(t):
	message=t
	ttl=4.5
	bell=.52
func menu(to):
	page=to
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if page=="" else Input.MOUSE_MODE_VISIBLE
func show_photo():
	if not FileAccess.file_exists(frame_path): return
	var img=Image.load_from_file(frame_path)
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
func forward():
	return Vector3(-sin(yaw),0,-cos(yaw))
func ground(p):
	for ramp in ramps:
		var delta=p-ramp[0]
		if abs(delta.x)<6 and abs(delta.z)<7.5: return 1.5+delta.z*.2*ramp[1]
	if abs(p.x+40)<3.7 and p.z>=52 and p.z<=72: return (72-p.z)*.3
	if p.y>5.4 and abs(p.x+43)<=22 and abs(p.z-36)<=16.15: return 6.0
	return 0.0
func blocked(p):
	if abs(p.x)>1950 or abs(p.z)>2110: return true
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
			if pos.y>ground(pos)+1:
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
	var key=not edit.visible and page==""
	var w=float(Input.is_key_pressed(KEY_W))-float(Input.is_key_pressed(KEY_S)) if key else 0.0
	var turn=float(Input.is_key_pressed(KEY_A))-float(Input.is_key_pressed(KEY_D)) if key else 0.0
	var step=Vector3.ZERO
	var floor_y=ground(pos)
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
	pos.y=clampf(pos.y+vy*dt,0,440)
	var before=pos
	for part in [Vector3(step.x,0,0),Vector3(0,0,step.z)]:
		if not blocked(pos+part): pos+=part
	if ride>=0 and before.distance_to(pos)<step.length()*.2: speed=0
	pos.x=clampf(pos.x,-1950,1950)
	pos.z=clampf(pos.z,-2110,2110)
	if pos.y<=ground(pos):
		pos.y=ground(pos)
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
	deck.visible=skateboard and ride<0
	rider.visible=deck.visible
	if deck.visible:
		deck.position=pos+Vector3.UP*.08
		deck.rotation=Vector3(0,yaw,TAU*clampf((elapsed-start_jump)/.74,0,1) if pos.y>ground(pos)+.1 else 0.0)
		rider.position=pos+Vector3.UP*.22
		rider.rotation.y=yaw+1.1
		rider.get_child(0).rotation.x=.31
		rider.get_child(1).rotation.x=-.31
		cam.position=pos+cam.basis.z*4.25+Vector3(0,1.85,0)
		cam.look_at(pos+Vector3.UP*1.16)
	hand.visible=gun>=0 and not skateboard and ride<0 and page=="" and not hidden_ui
func _process(delta):
	var dt=minf(delta,.05)
	if page=="":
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
	sun.light_energy=light*.87
	env.ambient_light_energy=.31+light*.25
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
	var center=Vector3(round(pos.x/400)*400,0,round(pos.z/420)*420)
	for i in citycars.size():
		var n=citycars[i]
		n.visible=center!=Vector3.ZERO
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
	return series[int(i/10)%5]+" "+classes[int(i/50)]+" "+finishes_names[i%10]
func capacity(i):
	return [12,27,6,34,10,6,24,60,16,5][int(i/50)]+int(i/10)%5
func rate(i):
	return [.24,.105,.71,.076,.54,.4,.16,.11,.15,.94][int(i/50)]*(1.0-(i%10)*.018)
func equip(i):
	if i>=0: skateboard=false
	gun=i
	for n in hand.get_children(): n.free()
	reload_time=0
	cooldown=0
	if gun<0: return
	ammo=capacity(i)
	var k=int(i/50)
	var c=finishes[i%10]
	var length=[.26,.59,.64,.38,.72,.33,.49,.63,.31,.89][k]+.018*(int(i/10)%5)
	shape(Vector3(0,0,-.12),Vector3(.103,.126,.34),dark,hand)
	shape(Vector3(0,.04,-.14),Vector3(.11,.076,.33),c,hand)
	shape(Vector3(0,-.105,-.06),Vector3(.074,.18,.095),ink,hand,0,Vector3(-.27,0,0))
	shape(Vector3(0,.02,-length*.5),Vector3(.056,length,.056),ink,hand,2,Vector3(PI/2,0,0))
	shape(Vector3(0,.02,-length),Vector3(.074,.076,.072),c,hand,2,Vector3(PI/2,0,0))
	if length>.38:
		shape(Vector3(0,-.088,-.23),Vector3(.08,.23,.1),c,hand,0,Vector3(.23,0,0))
		shape(Vector3(0,-.015,-length*.59),Vector3(.095,.104,length*.41),c,hand)
	if k in [4,9,6]:
		shape(Vector3(0,.134,-.14),Vector3(.087,.29,.087),dark,hand,2,Vector3(PI/2,0,0))
		shape(Vector3(0,.134,.009),Vector3(.065,.013,.065),glass,hand,2,Vector3(PI/2,0,0))
	if k==2: shape(Vector3(.044,.02,-length*.5),Vector3(.047,length,.047),dark,hand,2,Vector3(PI/2,0,0))
	if k==5: shape(Vector3(0,0,-.17),Vector3(.156,.15,.156),glass,hand,2,Vector3(PI/2,0,0))
	for j in 1+int(i/10)%5: shape(Vector3(0,.082,-.05-j*.028),Vector3(.114,.011,.012),white,hand)
	flash=node(Vector3(0,.02,-length-.12),hand)
	shape(Vector3.ZERO,Vector3(.18,.16,.34),"fff39c",flash,1)
	flash.visible=false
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
		for j in (7 if k==2 else (3 if k==6 else 1)):
			var spread=(.067 if k==2 else (.002+.002*(gun%5)))*(.45 if aim else 1.0)
			shoot((-cam.basis.z+cam.basis.x*randf_range(-spread,spread)+cam.basis.y*randf_range(-spread,spread)).normalized())
		if ammo<=0: reload_time=1.12
	flash.visible=kick>.59
	hand.position=Vector3(.075 if aim else .246,-.207+kick*.023-minf(reload_time,.4)*.77,-.318+kick*.062)
	hand.rotation=Vector3(kick*.096,.065,0)
func prop(n,i):
	var entry=bag[i-6]
	var c=finishes[entry[0].hash()%10]
	if entry[1]=="Blocks":
		shape(Vector3(0,.5,0),Vector3.ONE,[c,wood,"cabfae","c17e63",glass,"90b961"][i%6],n)
	elif entry[1]=="Mobs":
		shape(Vector3(0,.79,0),Vector3(.81,.83,1.04),c,n,1)
		shape(Vector3(0,1.26,-.42),Vector3(.7,.64,.69),c,n,1)
		for f in [-1,1]:
			shape(Vector3(f*.16,1.29,-.712),Vector3(.092,.092,.092),dark,n,1)
			for a in [-1,1]: shape(Vector3(f*.24,.29,a*.29),Vector3(.17,.59,.17),ink,n)
	else:
		shape(Vector3(0,.23,0),Vector3(.79,.46,.79),ink,n,2)
		shape(Vector3(0,.86,0),Vector3(.65,.65,.65),c,n,1+i%3)
	var badge=Label3D.new()
	n.add_child(badge)
	badge.text=entry[0]
	badge.position.y=1.87
	badge.pixel_size=.0045
	badge.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	badge.visibility_range_end=14
func save_game():
	var data=[]
	for c in cars: data.append([c.position,c.rotation.y,c.get_meta("catalog",-1)])
	var made=[]
	for b in builds: made.append([b[0].position,b[1]])
	var f=FileAccess.open(savefile,FileAccess.WRITE)
	if f: f.store_var([pos,yaw,ride,speed,data,made,hour,photo,elapsed,muted,gun,selection,places,pin])
func resume_game():
	if not FileAccess.file_exists(savefile): return
	var f=FileAccess.open(savefile,FileAccess.READ)
	var v=f.get_var()
	if not v is Array or v.size()!=14: return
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
const filters=[["All","Cars","Bikes","Trucks","Other"],["All","Planes","Helicopters","Jets"],["All","Pistol","Carbine","Scattergun","SMG","Marksman","Revolver","Burst","Heavy","Compact","Longshot"],["All","Build","Items","Blocks","Mobs","Other"],["All"],["All"]]
var deck
var rider
var start_jump=0.0
func prepare():
	if deck==null:
		deck=node(Vector3.ZERO)
		rider=person(Vector3.ZERO,1)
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
	for i in 500: entries[2].append([gun_name(i),i,classes[int(i/50)],finishes[i%10]])
	for i in parts.size(): entries[3].append([parts[i],i,"Build",finishes[i]])
	for i in bag.size(): entries[3].append([bag[i][0],i+6,bag[i][1],finishes[bag[i][0].hash()%10]])
	for s in ["Banks skate plaza","East strip","West coast"]:
		entries[4].append([s,s,"Go",lime])
	for s in places:
		if s in ["Banks skate plaza","East strip","West coast"]: continue
		entries[4].append([s.capitalize(),s,"Go",lime])
	for i in tools_list.size(): entries[5].append([tools_list[i],i,"",lime])
func refresh(t=""):
	filtered.clear()
	offset=0
	for row in entries[tab]:
		if category!=0 and row[2]!=filters[tab][category]: continue
		if t.is_empty() or row[0].to_lower().contains(t.to_lower()): filtered.append(row)
func open_grid(i):
	tab=i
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
			if ride>=0 and pos.y>ground(pos)+1: travel(places.runway)
			if tab==1 and not right: travel(Vector3(130,0,154))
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
	offset=clampi(offset+20*d,0,20*maxi(0,int((filtered.size()-1)/20)))
func cell(p):
	var x=floori((p.x-42)/240)
	var y=floori((p.y-174)/108)
	if x<0 or x>=5 or y<0 or y>=4: return -1
	var idx=offset+x+y*5
	return idx if idx<filtered.size() else -1


func travel(p,a=0.0):
	ttl=0
	if ride>=0 and pos.y>ground(pos)+1:
		cars[ride].position=Vector3(130,0,-134)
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
	if e is InputEventMouseMotion:
		if ride>=0: look-=e.relative.x*.0025
		else: yaw-=e.relative.x*.0025
		pitch=clampf(pitch-e.relative.y*.0025,-1.32,1.32)
	if click and e.button_index==2 and ride<0 and gun<0: interact()
	if not key: return
	match e.keycode:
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
			if ride<0:
				var p=(pos+forward()*2.4).round()
				p.y=ground(p)
				for b in builds:
					if b[0].position.distance_to(p)<.2: p.y+=1
				if not blocked(p): build(p,selection)
		KEY_Z: undo()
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
	label(43,53,"FREERIDE",32,lime,true)
	label(240,50,"%d   /   %s"%[filtered.size(),labels[tab].to_upper()],19,white)
	for j in 6:
		box(42+j*200,80,191,41,lime if j==tab else "283038",5)
		label(59+j*200,108,labels[j],19,dark if j==tab else "eff1ef",true)
	for j in filters[tab].size():
		label(45+j*108,153,filters[tab][j],15,lime if category==j else "b5c0c3",category==j)
	var over=cell(ui.get_local_mouse_position())
	for j in mini(20,filtered.size()-offset):
		var row=filtered[offset+j]
		var x=42+j%5*240
		var y=174+int(j/5)*108
		box(x,y,230,98,"47565b" if over==offset+j else "242d34",7)
		if over==offset+j: box(x,y,4,98,lime,2)
		glyph(x+115,y+35,row)
		var txt=row[0]
		if txt.length()>26: txt=txt.left(24)+"…"
		label(x+12,y+85,txt,14 if txt.length()>20 else 16,"f0f4f5",true)
	var hint=["Click to drive","Click for runway   /   Right click to fly here","Click to equip   /   X to holster","Click to select   /   B to place   /   Z to undo","Click to travel   /   Right click to pin","Click a setting"][tab]
	if over>=0:
		hint=filtered[over][0]+"    •    "+hint
		if tab==2: hint+="    •    %d rounds"%capacity(filtered[over][1])
	label(43,645,hint,17,white)
	label(43,686,"TAB   Close      •      Wheel or arrows   Browse",16,"98a7af")
	label(820,672,"Page %d / %d"%[int(offset/20)+1,maxi(1,ceili(filtered.size()/20.0))],17,white)
	for j in 2:
		box(990+122*j,629,113,53,lime,6)
		label(1011+122*j,663,["‹   Prev","Next   ›"][j],19,dark,true)
func map_ui():
	box(0,0,1280,720,"12181cf5",0)
	label(43,63,"SUNHAVEN",35,lime,true)
	label(43,107,"T   Travel grid",20,white)
	label(43,145,"Right click a destination",17)
	label(43,169,"in Travel to pin it here.",17)
	label(43,222,"Any key to close",16)
	for zone in regions+[[Vector3.ZERO,"Sunhaven"]]:
		var q=Vector2(779,360)+Vector2(zone[0].x,zone[0].z)*.168
		box(q.x-33,q.y-34,66,69,"314249",3)
		ui.draw_line(q-Vector2(33,0),q+Vector2(33,0),Color("7a8d90"),3)
		ui.draw_line(q-Vector2(0,35),q+Vector2(0,35),Color("7a8d90"),3)
		label(q.x-28,q.y-10,zone[1].left(9),10,white)
	var dot=Vector2(779,360)+Vector2(pos.x,pos.z)*.168
	ui.draw_circle(dot,7,Color(lime))
	ui.draw_line(dot,dot+Vector2(0,-17).rotated(-yaw),Color(lime),4)
	if places.has(pin): ui.draw_circle(Vector2(779,360)+Vector2(places[pin].x,places[pin].z)*.168,8,Color(red))
func draw_ui():
	if page=="grid": grid();return
	if page=="map": map_ui();return
	if page=="help":
		box(243,95,794,530,"13191df8",15)
		label(285,161,"FREERIDE   /   CONTROLS",30,lime,true)
		var lines=["Tab   All grids       I   Inventory       T   Travel       J   Guns       Esc   Settings","WASD   Move or steer     Ctrl   Run     Space   Jump or brake     V   Skate","F   Enter or leave     K   Camera     R   Center view or reload","Aircraft     W   Throttle     E / Q   Climb or descend     S   Slow down","Guns     Left click   Fire     Right click   Aim     X   Holster","Building     Select from inventory     B   Place     Z   Undo","M   Map     F1   Hide HUD     F2   Photo     F11   Fullscreen","Esc   Open settings to save and quit","Any key to return"]
		for i in lines.size(): label(285,213+i*44,lines[i],18,white)
		return
	if hidden_ui: return
	box(25,23,267,46,"10161bec",6)
	label(41,53,"FREERIDE",20,lime,true)
	label(177,53,"%02d:%02d"%[int(hour),int(hour*60)%60],19)
	box(24,647,469,49,"10161bed",6)
	label(40,678,"TAB   Browse    I   Inventory    H   Help    Esc   Menu",17,white,true)
	var info=""
	if ride>=0:
		info="%d km/h    "%int(abs(speed)*3.6)
		info+=("%d m    E / Q    Up / down    K  View"%pos.y) if types[ride]>0 else "F  Exit     K  View     R  Center"
	elif gun>=0: info=gun_name(gun)+"    "+("Reloading" if reload_time>0 else "%d / %d"%[ammo,capacity(gun)])
	elif action()!="": info="F    "+action().capitalize()
	elif skateboard: info="V  Walk    •    Space  Kickflip"
	if info!="":
		box(866,647,389,49,"10161bed",6)
		label(885,678,info,18,lime,true)
	if ttl>0:
		box(25,589,738,43,"10161bed",6)
		label(42,617,message.left(75),17,white)
	if pin!="" and places.has(pin):
		var d=places[pin]-pos
		var angle=wrapf(atan2(-d.x,-d.z)-yaw-look,-PI,PI)
		var x=clampf(640-angle*428,150,1130)
		box(x-123,89,246,39,dark,6)
		label(x-105,115,pin+"   %d m"%d.length(),17,lime)
	if gun>=0 and ride<0 and not skateboard:
		for f in [-1,1]:
			ui.draw_line(Vector2(640+f*5,360),Vector2(640+f*12,360),Color.WHITE,2)
			ui.draw_line(Vector2(640,360+f*5),Vector2(640,360+f*12),Color.WHITE,2)


