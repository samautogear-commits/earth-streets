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
var stage=0
var pin="bakery"
var held=false
var parcel
var framed
var photo=false
var rings=[]
var route=[Vector3(130,19,-165),Vector3(5,38,-122),Vector3(-78,32,25),Vector3(12,30,88),Vector3(125,22,32)]
var message=""
var ttl=0.0
var page="intro"
var third=false
var builds=[]
var selection=0
var parts=["Cedar crate","Planter","Bench","Lantern","Stone","Hedge"]
var history=[]
var hist=0
var views={}
var chatter=[]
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
func shape(p,s,c,parent=null,k=0,r=Vector3.ZERO):
	var id=str(k)+c
	if not meshes.has(id):
		var m
		if k==0: m=BoxMesh.new()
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
		m.material=mat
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
	shape(Vector3(0,-2.1,0),Vector3(382,4,434),"90b961")
	shape(Vector3(0,-3,0),Vector3(6000,3,6000),"358eae")
	for i in 64:
		var a=i*2.4
		var d=rng.randf_range(400,730)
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
		if abs(z)<10 or (x>106 and x<159): continue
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
	for j in route.size():
		var n=node(route[j])
		n.look_at(places.runway if j==0 else route[j-1])
		for i in 32:
			var a=i*TAU/32
			shape(Vector3(sin(a)*13,cos(a)*13,0),Vector3(2.65,.65,.65),gold if i%4 else "fff39c",n,0,Vector3(0,0,-a))
		rings.append(n)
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
var help=false
var auto=false
var previous_pins=[]
var stamps=[]
var stamp_nodes=[]
var finds=[Vector3(-209,.4,0),Vector3(-60,6,45),Vector3(-100,0,39),Vector3(111,.2,-56),Vector3(10,0,56),Vector3(-80,0,-81),Vector3(130,0,180)]
var find_titles=["Saltwater pier","Sunset roof","Echo tunnel","Helipad","Workshop","Pilot Way west","Runway south"]
var lamps=[]
var street_lights=[]
var hand=Node3D.new()
func _ready():
	get_tree().auto_accept_quit=false
	rng.seed=731
	add_child(cam)
	cam.fov=78
	cam.near=.055
	cam.far=1450
	cam.current=true
	cam.add_child(hand)
	shape(Vector3(.29,-.24,-.55),Vector3(.39,.15,.33),white,hand)
	shape(Vector3(.29,-.24,-.55),Vector3(.06,.16,.34),red,hand)
	shape(Vector3(.29,-.24,-.55),Vector3(.4,.16,.05),red,hand)
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("287bcc")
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
	for i in finds.size():
		var token=node(finds[i]+Vector3.UP*1.34)
		stamp_nodes.append(token)
		shape(Vector3.ZERO,Vector3(.87,.09,.87),gold,token,2,Vector3(PI/2,0,0))
		for f in [-1,1]:
			shape(Vector3(0,0,.05*f),Vector3(.65,.04,.65),mint,token,2,Vector3(PI/2,0,0))
			shape(Vector3(0,0,.08*f),Vector3(.44,.09,.04),white,token)
			shape(Vector3(0,0,.08*f),Vector3(.09,.46,.04),white,token)
	residents()
	vehicle(Vector3(1.36,0,68.7),0,gold)
	vehicle(Vector3(130,0,-82),1,red)
	vehicle(Vector3(111,.1,-61),2,mint)
	vehicle(Vector3(-33,6,34),0,red)
	parcel=node(Vector3(10,1.18,-16.8))
	shape(Vector3(0,.16,0),Vector3(.84,.32,.61),white,parcel)
	shape(Vector3(0,.16,0),Vector3(.14,.34,.63),red,parcel)
	shape(Vector3(0,.16,0),Vector3(.86,.34,.1),red,parcel)
	shape(Vector3(0,.36,0),Vector3(.25,.12,.25),red,parcel,1)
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
	edit.position=Vector2(44,620)
	edit.size=Vector2(750,50)
	edit.add_theme_font_size_override("font_size",22)
	edit.visible=false
	edit.text_submitted.connect(command)
	add_child(audio)
	var gen=AudioStreamGenerator.new()
	gen.mix_rate=22050
	gen.buffer_length=.15
	audio.stream=gen
	audio.play()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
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
		if bell>0:
			wave+=bell*.18*sin(phase*TAU*(660 if bell>.32 else 880))
			bell-=1.0/22050
		samples[i]=Vector2(wave,wave) if not muted else Vector2.ZERO
	playback.push_buffer(samples)
func save_game():
	var data=[]
	for c in cars: data.append([c.position,c.rotation.y])
	var made=[]
	for b in builds: made.append([b[0].position,b[1]])
	var f=FileAccess.open(savefile,FileAccess.WRITE)
	if f: f.store_var([pos,yaw,ride,speed,stage,held,parcel.position,data,places,views,made,hour,pin,photo,elapsed,muted,history,stamps])
func resume_game():
	if not FileAccess.file_exists(savefile): return
	var f=FileAccess.open(savefile,FileAccess.READ)
	var v=f.get_var()
	if not v is Array or v.size()<17: return
	pos=v[0]
	yaw=v[1]
	ride=v[2]
	speed=v[3]
	stage=v[4]
	held=v[5]
	parcel.position=v[6]
	for j in v[7].size():
		if j>=cars.size(): vehicle(v[7][j][0],0,colors[j%7])
		cars[j].position=v[7][j][0]
		cars[j].rotation.y=v[7][j][1]
	places=v[8]
	views=v[9]
	for b in v[10]: build(b[0],b[1])
	hour=v[11]
	pin=v[12]
	photo=v[13]
	elapsed=v[14]
	muted=v[15]
	history=v[16]
	if v.size()>17: stamps=v[17]
func finish():
	save_game()
	audio.stop()
	audio.stream=null
	await get_tree().create_timer(.21).timeout
	get_tree().quit()
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and parcel!=null: finish()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and page=="" and not edit.visible: menu("pause")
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
		framed.visible=stage>=9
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
	if stage==7:
		stage=8
		pin="home"
	note("Postcard saved   /   "+ProjectSettings.globalize_path(frame_path))
	save_game()
func build(p,i):
	var n=node(p)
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
	if abs(p.x+40)<3.7 and p.z>=52 and p.z<=72: return (72-p.z)*.3
	if p.y>5.4 and abs(p.x+43)<=22 and abs(p.z-36)<=16.15: return 6.0
	return 0.0
func blocked(p):
	if abs(p.x)>188 and not (p.x>=-217 and abs(p.z)<3) or abs(p.z)>212:
		return p.y<1
	var radius=.32 if ride<0 else 1.03
	for w in walls:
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
	if stage<=1 and not held and pos.distance_to(parcel.position)<4.2: return "take"
	if held and pos.distance_to(Vector3(100,0,-92))<5: return "deliver"
	if stage==8 and pos.distance_to(Vector3(5,0,59))<6.5: return "hang"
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
			auto=false
			third=false
		"take":
			held=true
			stage=1
			pin="club"
			note("Bea   /   Six warm buns for June at the flying club. Thanks!")
		"deliver":
			held=false
			stage=2
			pin="runway"
			note("June   /   Breakfast! Try the five golden gates. Press G for a guided flight.")
		"hang":
			stage=9
			pin=""
			framed.visible=true
			note("Breakfast delivered, sky explored. Your postcard is home!")
			menu("done")
		"drive","fly","hover":
			ride=nearest()
			pos=cars[ride].position
			yaw=cars[ride].rotation.y
			look=0
			pitch=0
			speed=0
			if types[ride]>0 and stage in range(2,7): pin=""
		"talk": note("Local tip   /   Take the ramp off Old York for a sunset view.")
		_: note("Move closer to a vehicle, the pastry box or a neighbor.")
	save_game()
func target():
	if pin=="bakery" and stage==0: return parcel.position
	if pin=="club" and stage==1: return Vector3(100,0,-92)
	if pin=="home" and stage==8: return Vector3(6,0,59)
	if pin!="" and places.has(pin): return places[pin]
	if stage>=2 and stage<7: return route[stage-2]
	if stage==1 and not held: return parcel.position
	return null
func travel(p,a=0.0):
	if ride>=0 and pos.y>ground(pos)+1:
		cars[ride].position=Vector3(130,0,-82) if types[ride]==1 else Vector3(111,.1,-61)
		cars[ride].rotation=Vector3.ZERO
	ride=-1
	third=false
	auto=false
	speed=0
	vy=0
	pos=p
	yaw=a
	pitch=0
	look=0
	note("Arrived in Sunhaven")
func drive(dt):
	var key=not edit.visible and page==""
	var w=float(Input.is_key_pressed(KEY_W))-float(Input.is_key_pressed(KEY_S)) if key else 0.0
	var turn=float(Input.is_key_pressed(KEY_A))-float(Input.is_key_pressed(KEY_D)) if key else 0.0
	var step=Vector3.ZERO
	var floor_y=ground(pos)
	if ride<0:
		step=(forward()*w+Vector3.UP.cross(forward())*turn).normalized()*(8 if key and Input.is_key_pressed(KEY_CTRL) else 4.6)*dt
		if key and Input.is_key_pressed(KEY_SPACE) and pos.y<=floor_y+.01: vy=5.7
		vy-=14*dt
	else:
		var k=types[ride]
		var climb=0.0
		if key: climb=float(Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_key_pressed(KEY_E))-float(Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_Q))
		if auto and stage>=2 and stage<7:
			var d=route[stage-2]-pos
			var angle=atan2(-d.x,-d.z)
			turn=clampf(angle_difference(yaw,angle)*3,-1,1)
			w=1 if speed<17 else 0
			climb=clampf(d.y*.24,-1,1)
		else: auto=false
		if w!=0: speed=move_toward(speed,[-6,-4,-9][k] if w<0 else [26,40,27][k],dt*(13 if w<0 else 7))
		else: speed=move_toward(speed,0,dt*([2.4,.9,4][k]))
		if key and Input.is_key_pressed(KEY_SPACE): speed=move_toward(speed,0,dt*19)
		yaw+=turn*dt*(1.55 if k!=1 else 1.04)*(1 if k==2 else clampf(speed/4,-1,1))
		step=forward()*speed*dt
		vy=-8 if k==0 else (climb*10 if k==2 or speed>9 else -5.0)
		cars[ride].rotation=Vector3(0,yaw,0)
		if k>0:
			if k==1: rotors[ride].rotation.z+=dt*29
			else: rotors[ride].rotation.y+=dt*26
			if pos.y>1: cars[ride].rotation.z=turn*.24
	pos.y=clampf(pos.y+vy*dt,0,155)
	var before=pos
	for part in [Vector3(step.x,0,0),Vector3(0,0,step.z)]:
		if not blocked(pos+part): pos+=part
	if ride>=0 and before.distance_to(pos)<step.length()*.2: speed=0
	pos.x=clampf(pos.x,-550,550)
	pos.z=clampf(pos.z,-550,550)
	if pos.y<=ground(pos):
		pos.y=ground(pos)
		vy=0
	if ride>=0:
		cars[ride].position=pos
		if types[ride]>0 and stage in range(2,7) and pos.distance_to(route[stage-2])<14:
			stage+=1
			pin=""
			note("Gate %d of 5   /   Nicely flown!"%(stage-2))
			if stage==7:
				auto=false
				note("Press F2 for your postcard. Use /go home to head back.")
			save_game()
func update_cam():
	var a=yaw+look
	cam.rotation=Vector3(pitch,a,0)
	cam.position=pos+Vector3(0,1.68,0)
	if ride>=0:
		if third:
			cam.position=pos+cam.basis.z*(8 if types[ride]==0 else 14)+Vector3(0,3.4,0)
			cam.look_at(pos+Vector3(0,1,0))
		elif types[ride]==0: cam.position=pos+Basis(Vector3.UP,yaw)*Vector3(-.38,1.44,-.07)
		else: cam.position.y+=.18
	hand.visible=held and ride<0
	parcel.visible=stage<=1 and not held
	for j in rings.size(): rings[j].visible=stage==j+2
func _process(delta):
	var dt=minf(delta,.05)
	if page=="intro":
		cam.position=Vector3(-3.6,3.2,73)
		cam.look_at(Vector3(-.9,1.2,65))
	if page=="" or page=="map":
		elapsed+=dt
		hour=fmod(hour+dt/90,24)
		motion()
		if page=="" or auto: drive(dt)
		update_cam()
		ttl-=dt
		last_save+=dt
		if last_save>12:
			save_game()
			last_save=0
	for j in finds.size():
		var token=stamp_nodes[j]
		token.visible=not stamps.has(j)
		token.rotation.y=elapsed*1.9
		token.position.y=finds[j].y+1.3+.16*sin(elapsed*3)
		if token.visible and page=="" and pos.distance_to(finds[j])<2.9:
			stamps.append(j)
			note("Sunhaven collection   /   "+find_titles[j]+"    %d of 7"%stamps.size())
			if stamps.size()==7:
				note("All seven stamps! The little red car on the roof is yours for the sunset.")
				pin="roof"
			save_game()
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

var options=["/go home","/go bakery","/go club","/go runway","/go roof","/go tunnel","/go pier","/gps target bakery","/gps clear","/gps map","/go save","/go list","/setwarp","/warp","/vehicle car","/vehicle plane","/vehicle helicopter","/time sunset","/time day","/help"]
func suggestion():
	for s in options:
		if s.begins_with(edit.text.to_lower()): return s
	return ""
func close_edit():
	edit.release_focus()
	edit.visible=false
	menu("")
func command(line):
	close_edit()
	line=line.strip_edges()
	if line.is_empty(): return
	history.append(line)
	if history.size()>30: history.pop_front()
	if not line.begins_with("/"):
		chatter.append(line)
		note("You   /   "+line)
		return
	var a=line.to_lower().split(" ",false)
	var name1=a[1] if a.size()>1 else ""
	var arg=a[2] if a.size()>2 else ""
	match a[0]:
		"/go","/warp","/home":
			if a[0]=="/home" or "old york" in line.to_lower(): name1="home"
			if name1=="save" and arg!="" and not places.has(arg):
				places[arg]=places.get(a[3],pos) if a.size()>3 else pos
				note("Saved   /   "+arg)
			elif name1=="list": note(", ".join(places.keys()))
			elif name1=="last" and previous_pins.size(): travel(places[previous_pins.back()])
			elif name1=="history": note(", ".join(previous_pins))
			elif name1=="": note("Sunhaven   /   East %d   South %d"%[pos.x,pos.z])
			elif places.has(name1):
				travel(places[name1],views.get(name1,0.0))
				previous_pins.append(name1)
			else: note("Unknown local place. Try /go list")
		"/setwarp","/sethome":
			if name1!="" and (not places.has(name1) or views.has(name1)):
				places[name1]=pos
				views[name1]=yaw+look
				note("View saved   /   "+name1)
		"/gps":
			if name1=="clear": pin=""
			elif places.has(arg): pin=arg
			else: menu("map")
		"/vehicle":
			var j={"car":0,"plane":1,"helicopter":2}.get(name1,-1)
			if j>=0 and ride<0:
				var p=pos+forward()*4
				if blocked(p): note("Find an open spot")
				else:
					cars[j].position=p
					cars[j].rotation=Vector3(0,yaw,0)
					note("Your vehicle is just ahead")
			else: note("On foot   /   /vehicle car, plane or helicopter")
		"/time": hour={"sunset":17.1,"night":21.0}.get(name1,9.0)
		"/help": menu("help")
		_: note("Unknown command   /   Try /help")
	save_game()
func _input(e):
	if edit.visible:
		if e is InputEventKey and e.pressed:
			match e.keycode:
				KEY_ESCAPE: close_edit()
				KEY_TAB:
					if suggestion()!="": edit.text=suggestion()
					edit.caret_column=edit.text.length()
				KEY_UP,KEY_DOWN:
					if history.size():
						hist=clampi(hist+(-1 if e.keycode==KEY_UP else 1),0,history.size()-1)
						edit.text=history[hist]
						edit.caret_column=edit.text.length()
				_: return
			get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F11:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if page!="":
		if e is InputEventMouseButton and e.pressed and e.button_index==1:
			if page=="map":
				for s in places:
					if project(places[s],true).distance_to(e.position)<26:
						pin=s
						note("GPS   /   "+s)
						break
			menu("")
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode==KEY_H: menu("help")
			elif e.keycode==KEY_X and page=="pause":
				finish()
			elif e.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_M,KEY_TAB,KEY_I,KEY_SPACE]: menu("")
		return
	if e is InputEventMouseMotion:
		if ride>=0: look-=e.relative.x*.0025
		else: yaw-=e.relative.x*.0025
		pitch=clampf(pitch-e.relative.y*.0025,-1.35,1.35)
	if e is InputEventMouseButton and e.pressed and e.button_index==2 and ride<0: interact()
	if not e is InputEventKey or not e.pressed or e.echo: return
	match e.keycode:
		KEY_ESCAPE: menu("pause")
		KEY_H: menu("help")
		KEY_M,KEY_TAB: menu("map")
		KEY_I: menu("bag")
		KEY_F1: hidden_ui=not hidden_ui
		KEY_F2: snapshot()
		KEY_F: interact()
		KEY_K: third=not third
		KEY_R:
			look=0
			pitch=0
		KEY_U: muted=not muted
		KEY_G:
			if ride>=0 and types[ride]>0 and stage in range(2,7):
				auto=not auto
				look=0
				pitch=0
				third=true
				note("Guided flight" if auto else "Manual flight")
		KEY_Q:
			if held and ride<0:
				parcel.position=pos+forward()*1.4+Vector3(0,.12,0)
				if blocked(parcel.position): parcel.position=pos+Vector3(0,.12,0)
				held=false
				pin=""
				note("Breakfast set down")
		KEY_T,KEY_SLASH:
			edit.visible=true
			edit.text="/" if e.keycode==KEY_SLASH else ""
			edit.grab_focus()
			edit.caret_column=edit.text.length()
			hist=history.size()
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			get_viewport().set_input_as_handled()
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:
			selection=e.keycode-KEY_1
			note(parts[selection]+"   /   B to place    Z to undo")
		KEY_B:
			if ride<0:
				var p=(pos+forward()*2.3).round()
				p.y=ground(p)
				for b in builds:
					if b[0].position.distance_to(p)<.2: p.y+=1
				if not blocked(p): build(p,selection)
				else: note("Choose an open space")
		KEY_Z:
			if builds.size(): builds.pop_back()[0].queue_free()
func box(x,y,w,h,c="10293cee",radius=12):
	var sb=StyleBoxFlat.new()
	sb.bg_color=Color(c)
	sb.set_corner_radius_all(radius)
	ui.draw_style_box(sb,Rect2(x,y,w,h))
func label(x,y,t,size=19,c="ffffff",bold=false):
	ui.draw_string(ThemeDB.fallback_font,Vector2(x,y),str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(c))
	if bold: ui.draw_string(ThemeDB.fallback_font,Vector2(x+.65,y),str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(c))
func project(p,big):
	return Vector2(620,353)+Vector2(p.x,p.z)*1.52 if big else Vector2(1154,121)+Vector2(p.x,p.z)*.46
func map_draw(big):
	if big:
		box(0,0,1280,720,"10293cef",0)
		box(281,14,695,686,"2c6567")
		label(38,65,"SUNHAVEN",28,white,true)
		label(38,99,"Choose a pin",21,gold)
		label(38,135,"Click a place on the map",16)
		label(38,158,"to set your GPS.",16)
		label(38,206,"M   /   Close map",16)
		label(38,259,"Town stamps    %d / 7"%stamps.size(),18,gold)
		for j in finds.size(): label(38,291+j*26,("✓   " if stamps.has(j) else "•   ")+find_titles[j],16,white if stamps.has(j) else gold)
		label(1008,64,"LOCAL TRAVEL",17,gold)
		for j in mini(places.size(),14): label(1008,106+32*j,"/go "+places.keys()[j],18)
	else: box(1044,12,220,218)
	for i in [-1,0,1]:
		ui.draw_line(project(Vector3(-105 if i else -180,0,i*80),big),project(Vector3(105 if i else 180,0,i*80),big),Color("92a6a6"),9 if big else 3)
		ui.draw_line(project(Vector3(i*100,0,-85),big),project(Vector3(i*100,0,85),big),Color("92a6a6"),9 if big else 3)
	ui.draw_line(project(Vector3(130,0,-195),big),project(Vector3(130,0,195),big),Color(white),11 if big else 4)
	for s in places:
		var p=project(places[s],big)
		ui.draw_circle(p,7 if big else 3,Color(gold if s==pin else white))
		if big: label(p.x-15,p.y-12,s.capitalize(),16,white,true)
	for j in finds.size():
		if big and not stamps.has(j): ui.draw_circle(project(finds[j],true),5,Color(gold))
	for c in cars: ui.draw_circle(project(c.position,big),4 if big else 2,Color("5bdaff"))
	var p=project(pos,big)
	if not big: p=p.clamp(Vector2(1050,26),Vector2(1254,222))
	ui.draw_circle(p,6,Color("49ffdf"))
	ui.draw_line(p,p+Vector2(0,-15).rotated(-yaw),Color("49ffdf"),4)
	if not big: label(1058,38,"N",15,gold)
func objective():
	if stage==0: return "Pick up the box inside Buttercup Bakery"
	if stage==1: return "Take breakfast inside the flying club" if held else "Pick up the pastry box"
	if stage<7: return "Fly through gate %d / 5    •    G  guided flight"%(stage-1)
	if stage==7: return "F2   Take a postcard photo"
	if stage==8: return "Hang the photo inside your workshop"
	return "Free roam   /   Where to tomorrow?"
func draw_ui():
	if page=="map":
		map_draw(true)
		return
	if page!="":
		box(0,0,1280,720,"122c4238",0)
		box(49,51,623,618,"10293cf7",24)
		label(91,110,"EARTH  STREETS      /      SUNHAVEN",19,gold,true)
		var title={"intro":"A good day to\ngo anywhere.","pause":"Taking a break","done":"Welcome home!","bag":"Your inventory","help":"Field guide"}[page]
		var y=186
		for line in title.split("\n"):
			label(88,y,line,54,white,true)
			y+=61
		var lines=[]
		match page:
			"intro":
				lines=["THE FLYING CLUB BREAKFAST","Bea has a box of warm buns for the pilots.","Find the red awning on Baker Street, then fly","a loop over the town you just drove through.","","WASD   Move      Mouse   Look      F   Interact","M   Map      H   Controls      F11   Fullscreen"]
				if stage>0:
					lines[1]="Welcome back. Your trip is saved."
					lines[2]=objective()
					lines[3]="Look for seven gold stamps around Sunhaven."
			"pause": lines=["SAVED LOCALLY","Progress saves every 12 seconds and on exit.","","H   Controls and commands","X   Save and quit"]
			"done": lines=["THE FLYING CLUB BREAKFAST  /  COMPLETE","June kept you a window seat for next time.","Your postcard is on the west wall.","","Try /time sunset and /go roof, or take the","helicopter out over the pier."]
			"bag": lines=["CARRYING","Pastry box   /   Q to put down" if held else "Free hands","Postcard saved" if photo else "Camera   /   F2","BUILD   /   1–6 select, B places, Z undoes","1   Crate      2   Planter      3   Bench","4   Lantern   5   Stone        6   Hedge","Selected   /   "+parts[selection],"Town stamps   /   %d of 7     •     Find the gold coins"%stamps.size()]
			"help": lines=["WASD   Move / drive       Ctrl   Run       Space   Jump / brake","F   Enter, exit or interact       K   Camera       R   Face ahead","Fly   W for speed, hold right / left mouse or E / Q for altitude","G   Guided flight during gates       R   Center view","I   Inventory & building     F2   Photo     U   Sound     F1   HUD","M   Map      T   Local notes      /   Command      Tab   Complete","/go bakery     /go list     /gps target club     /go save cafe bakery","/setwarp view      /warp view      /vehicle plane      /time sunset","Esc   Pause     X in pause menu   Save and quit"]
		for j in lines.size(): label(91,y+j*34,lines[j],16 if page=="help" else 19,gold if j==0 else white)
		box(90,574,535,56,gold,13)
		label(112,610,"ENTER     /     "+("Explore Sunhaven" if page=="intro" else "Back to town"),22,ink,true)
		return
	if hidden_ui and not edit.visible: return
	box(18,17,519,93)
	label(39,50,"SUNHAVEN    /    %02d:%02d    •    FLYING CLUB BREAKFAST"%[int(hour),int(hour*60)%60],15,gold,true)
	label(39,86,objective(),21,white,true)
	var dest=target()
	if dest!=null:
		var d=dest-pos
		var da=wrapf(atan2(-d.x,-d.z)-yaw-look,-PI,PI)
		var sx=clampf(640-da*480,125,1155)
		var name1=pin.capitalize() if pin!="" else ("Box" if stage==1 else "Gate")
		box(sx-89,130,178,38,"10293cf3")
		label(sx-77,155,("%s  %dm"%[name1,d.length()])+("  <" if da>.85 else ("  >" if da<-.85 else "")),17,gold,true)
		ui.draw_circle(Vector2(sx,178),5,Color(gold))
	map_draw(false)
	ui.draw_circle(Vector2(640,360),2,Color.WHITE)
	var act=action()
	if act!="" and (ride<0 or (pos.y<=ground(pos)+1 and abs(speed)<3)):
		var text1={"exit":"Get out","take":"Take pastry box","deliver":"Give June the box","hang":"Hang postcard","drive":"Drive","fly":"Board plane","hover":"Board helicopter","talk":"Say hello"}[act]
		box(514,532,252,46)
		label(535,562,"F    /    "+text1,19,gold,true)
	if ttl>0:
		box(184,585,912,43)
		label(206,613,message.left(98),17,white)
	box(18,651,1245,51)
	var hint="WASD   Walk     Ctrl   Run     F   Interact     M   Map     I   Inventory     /   Commands     H   Help     Esc   Pause"
	if ride>=0:
		hint="%03d km/h     "%int(abs(speed)*3.6)
		if types[ride]>0: hint+="%d m    W   Throttle    E / Q   Up / down    G   Guide    "%pos.y
		else: hint+="W / S   Gas / brake     A / D   Steer     Space   Stop     "
		hint+="R   Center     K   View     M   Map     H   Help"
	label(38,684,hint,17,white)
	if edit.visible:
		box(38,562,770,54)
		label(54,598,"Tab    "+suggestion() if suggestion()!="" else "Enter   Send locally     /     Esc   Cancel",18,gold)


