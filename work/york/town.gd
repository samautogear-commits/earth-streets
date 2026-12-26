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
var york_elms=[]
var walls=[]
var cam=Camera3D.new()
var sun=DirectionalLight3D.new()
var env=Environment.new()
var ui=Control.new()
var edit=LineEdit.new()
const geo=preload("res://york_data.gd")
const origin_id=Vector2i(4772,6197)
var york=Vector3(1567.7,0,762.42)
var places={"100 York":[40.0878625,-75.127842],"Philadelphia":[39.9526,-75.1635],"Times Square":[40.758,-73.9855],"London":[51.5,-.1246],"Paris":[48.8583,2.2945],"Shibuya":[35.6585,139.7013],"Sydney":[-33.857,151.215],"NE Philadelphia Air":[40.0819,-75.0106],"Grand Canyon":[36.06,-112.109],"San Francisco":[37.7955,-122.393],"Rome":[41.8902,12.4922],"Cape Town":[-33.925,18.423],"Rio de Janeiro":[-22.9068,-43.1729],"Honolulu":[21.3069,-157.8583],"Singapore":[1.2868,103.8545],"Reykjavík":[64.1466,-21.9426],"Cairo":[30.0444,31.2357],"Mumbai":[18.922,72.8347],"Mexico City":[19.4326,-99.1332],"Mount Fuji":[35.3606,138.7274]}
var spawn=york+Vector3(20,34,19)
var york_lots=[]
var locals=[]
var york_cars=[]
var york_car=0
var pos=spawn
var yaw=.78
var pitch=.142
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
# Time chosen on the menu: this computer keeps its own clock, or stops it.
var own_clock=false
var still_clock=false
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
	box_mesh.subdivide_width=3
	box_mesh.subdivide_height=3
	box_mesh.subdivide_depth=3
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
	# Furniture and walls are matt; only what is outdoors gets the polished finish.
	var matt=parent!=null and parent==room
	if k==0 and parent!=null and s.length()<10:
		# Indoors only cushions are soft; books, shelves and frames have real edges.
		if not matt or (s.x+s.y+s.z-maxf(s.x,maxf(s.y,s.z))-minf(s.x,minf(s.y,s.z))>.42 and maxf(s.x,maxf(s.y,s.z))<1.1): k=4
	var id=str(k)+c+("m" if matt else "")
	if not meshes.has(id):
		var m
		if k==6: m=QuadMesh.new()
		elif k==0: m=BoxMesh.new()
		elif k==4: m=soft_box()
		elif k==1:
			m=SphereMesh.new()
			m.height=1
			m.radial_segments=32 if matt else 10
			m.rings=16 if matt else 5
		else:
			m=CylinderMesh.new()
			m.height=1
			m.radial_segments=12
			if k==3: m.top_radius=0
		var mat:Material=StandardMaterial3D.new()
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
		if k==0 and c in ["8f8a82","b4afa6","a9a39a","bcb7ad","b7b4ae","8a4b3c"]:
			# Cast stone and roof-edge brick, weathered by the same scans as the ground and walls.
			var bricks=c=="8a4b3c"
			mat.albedo_texture=preload("res://surf_brick.webp") if bricks else preload("res://surf_walk.webp")
			mat.albedo_color=Color(1.,.92,.90) if bricks else Color(c)*1.55
			mat.uv1_triplanar=true
			mat.uv1_world_triplanar=true
			mat.uv1_scale=Vector3.ONE*(.45 if bricks else .33)
			mat.roughness=.88
			mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if k==6:
			mat.albedo_texture=preload("res://elm.png")
			mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold=.46
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if c in ["304854","3d5358","536470","293e4c","5e717b"]:
			# Window glass that mirrors the street, with a room behind it.
			mat=ShaderMaterial.new()
			mat.shader=preload("res://window.gdshader")
		if c==glass:
			mat.metallic=.52
			mat.roughness=.22
		if matt and mat is StandardMaterial3D and not mat.emission_enabled and k!=6:
			mat=ShaderMaterial.new()
			mat.shader=preload("res://indoor.gdshader")
			mat.set_shader_parameter("tint",Color(c))
			mat.set_shader_parameter("gloss",.4 if c in [white,dark] else .14)
			mat.set_shader_parameter("view",1. if c=="abcddd" else 0.)
		elif k==4 and mat is StandardMaterial3D and c not in [dark,ink,wood]:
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
		if id.begins_with("6"): inst.visibility_range_end=740
		if id.begins_with("auto"): inst.visibility_range_end=160
		if id.begins_with("tree"):
			inst.visibility_range_end=2600
			inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(inst)
	batch.clear()
func solid(p,s,c):
	shape(p,s,c)
	walls.append([Rect2(p.x-s.x/2,p.z-s.z/2,s.x,s.z),p.y-s.y/2,p.y+s.y/2])
func sign3(p,txt,size=0.016,a=0.0,c=white):
	var l=Label3D.new()
	add_child(l)
	l.position=p
	l.visibility_range_end=160
	l.rotation.y=a
	l.font_size=64
	l.pixel_size=size
	l.modulate=Color(c)
	l.outline_size=0
	l.text=txt
	l.double_sided=true
func vehicle(p,k,c,a=0.0,npc=false,kind=""):
	var n=node(p)
	n.rotation.y=a
	var rotor=node(Vector3.ZERO,n)
	if k==0:
		if Rigs.has(kind): rig(n,kind,c)
		else: sedan(n,c,npc,kind)
	elif k==1:
		Planes.fit(self,n,rotor,c,kind if kind!="" else "plane trainer")
		Kit.fly(self,n,rotor,kind if kind!="" else "plane trainer",maxi(0,Planes.variant))
	else:
		Copters.fit(self,n,rotor,c,kind)
		var fam1="heli utility"
		for f1 in fleet: if f1[0]==kind: fam1=f1[1]
		Kit.fly(self,n,rotor,fam1,absi(kind.hash()))
	if not npc:
		# What it takes to build the same one in another player's game.
		n.set_meta("made",[k,str(c),str(n.get_meta("model",kind))])
		cars.append(n)
		types.append(k)
		rotors.append(rotor)
	return n
func motion(dt):
	york_movement()
	know_land(dt)
	traffic1.update(dt)

var savefile="user://earth-streets-2028-10.save"
var life=preload("res://life.gd").new()
var play=preload("res://play.gd").new()
var updater=preload("res://updater.gd").new()
var aboard=null
var worlds_ready=false
var frame_path="user://earth-postcard.png"
var last_save=0.0
var lamps=[]
var moon=DirectionalLight3D.new()
var lamps_lit=0.
var street_lights=[]
var hand=Node3D.new()
var mixer=preload("res://mixer.gd").new()
var gfx=preload("res://gfx.gd").new()
var menus=preload("res://menus.gd").new()
var garage=preload("res://garage.gd").new()
# The pages Esc steps back through.
var trail=[]
var gore=preload("res://gore.gd").new()
var warps=preload("res://warps.gd").new()
var action1=preload("res://action.gd").new()
var drv=preload("res://drv.gd").new()
var arms=preload("res://arms.gd").new()
var flying=preload("res://flying.gd").new()
var breaks=preload("res://breaks.gd").new()
var swim=preload("res://swim.gd").new()
var indoors=preload("res://indoors.gd").new()
var residents=preload("res://residents.gd").new()
var dark_level=0.
func gap2(w): return w[0].get_center().distance_to(Vector2(pos.x,pos.z))
func dark_now(): return dark_level
var mine=null
var net=preload("res://net.gd").new()
var reliefs=[preload("res://surf_road_r.webp"),preload("res://surf_walk_r.webp"),preload("res://surf_brick_r.webp"),preload("res://relief3.png")]
var cloud_shift=0.
func _ready():
	get_tree().auto_accept_quit=false
	add_child(mixer)
	mixer.setup(self)
	rng.seed=731
	var atlas=preload("res://materials.png").get_image()
	if atlas.is_compressed(): atlas.decompress()
	var half=int(atlas.get_width()/2)
	# Road, pavement and brick are scans; the lawn comes from the older picture.
	tiles=[preload("res://surf_road.webp"),preload("res://surf_walk.webp"),preload("res://surf_brick.webp")]
	var lawn=atlas.get_region(Rect2i(half+3,half+3,half-6,half-6))
	lawn.generate_mipmaps()
	tiles.append(ImageTexture.create_from_image(lawn))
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
	env.sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	env.sky.radiance_size=Sky.RADIANCE_SIZE_256
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.ssao_enabled=true
	env.ssao_radius=2.2
	env.ssao_intensity=2.6
	env.ssao_power=1.35
	env.ssao_light_affect=.12
	env.ssil_radius=6.
	env.ssil_intensity=.9
	env.glow_enabled=true
	env.glow_intensity=.55
	env.glow_bloom=.02
	env.glow_hdr_threshold=1.6
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled=true
	env.adjustment_saturation=1.13
	env.adjustment_contrast=1.14
	env.tonemap_exposure=.82
	env.adjustment_color_correction=film_look()
	env.ssr_max_steps=40
	env.ssr_fade_in=.12
	env.ssr_depth_tolerance=.35
	env.fog_enabled=true
	env.fog_density=.00016
	env.fog_aerial_perspective=.75
	env.fog_sun_scatter=.22
	cam.environment=env
	add_child(sun)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=150
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits=true
	sun.light_angular_distance=.5
	sun.shadow_blur=1.
	sun.directional_shadow_split_1=.06
	sun.directional_shadow_split_2=.17
	sun.directional_shadow_split_3=.42
	sun.light_color=Color("ffe4bb")
	add_child(beam)
	beam.spot_range=48
	beam.spot_angle=34
	beam.light_color=Color("fff1dc")
	moon.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	moon.light_color=Color(.62,.72,1.)
	moon.shadow_enabled=true
	moon.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance=70.
	moon.visible=false
	add_child(moon)
	for i in 40:
		var lamp=OmniLight3D.new()
		add_child(lamp)
		lamp.light_color=Color("ffce8e")
		lamp.omni_range=34
		lamp.omni_attenuation=1.35
		lamp.light_specular=.25
		lamp.visible=false
		lamps.append(lamp)
	add_child(gfx)
	gfx.setup(self)
	add_child(gore)
	add_child(warps)
	warps.setup(self)
	gore.setup(self)
	add_child(action1)
	action1.setup(self)
	drv.setup(self)
	arms.setup(self)
	flying.setup(self)
	breaks.setup(self)
	swim.setup(self)
	indoors.setup(self)
	residents.setup(self)
	planet_start()
	add_child(life)
	life.setup(self)
	add_child(play)
	play.setup(self)
	add_child(updater)
	updater.setup(self)
	add_child(garage)
	garage.setup(self)
	add_child(menus)
	menus.setup(self)
	worlds_ready=true
	starter_plane=cars.size()
	var airport=nearest_strip(pos)
	vehicle(airport,1,red,-.843)
	vehicle(york_ground(24,60),2,mint)
	framed=Sprite3D.new()
	add_child(framed)
	framed.position=Vector3(0,-900,0)
	framed.rotation.y=PI/2
	mine=preload("res://mine.gd").new()
	add_child(mine)
	mine.setup(self)
	add_child(net)
	net.setup(self)
	if checking: flight_check()
	else: resume_game()
	park_vic()
	if photo: show_photo()
	if not load_local(tile_coord(pos)):
		map_notice="Loading saved location   •   T  Travel"
		pending_landing=true
	stream_step(true)
	add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.draw.connect(draw_ui)
	ui.add_child(edit)
	edit.add_theme_font_size_override("font_size",16)
	for look1 in ["normal","focus"]:
		var plate1=StyleBoxFlat.new()
		plate1.bg_color=Color("20282ef0")
		plate1.set_corner_radius_all(5)
		plate1.content_margin_left=12
		plate1.border_color=Color("d2ff37" if look1=="focus" else "ffffff18")
		plate1.set_border_width_all(1)
		edit.add_theme_stylebox_override(look1,plate1)
	edit.add_theme_color_override("font_placeholder_color",Color("93a0a7"))
	edit.visible=false
	edit.text_changed.connect(refresh)
	edit.text_submitted.connect(destination_search)
	studio_setup()
	prepare()
	bar_icons()
	add_child(audio)
	sound_setup()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	update_cam()
	if not checking: get_tree().create_timer(9.).timeout.connect(updater.check)
func film_look():
	# Print-film toning: cool, slightly lifted shadows and warm highlights.
	# It also keeps every channel away from pure 0 and 1, which the upscaler turns into black dots.
	var g=Gradient.new()
	g.offsets=PackedFloat32Array([0.,.12,.35,.62,.86,1.])
	g.colors=PackedColorArray([Color(.012,.014,.019),Color(.112,.118,.128),Color(.348,.350,.354),Color(.630,.622,.612),Color(.872,.858,.836),Color(.984,.974,.952)])
	var t=GradientTexture1D.new()
	t.width=1024
	t.use_hdr=true
	t.gradient=g
	return t
func sfx():
	if shutting_down: return
	var k=types[ride] if ride>=0 else -1
	var dt=get_process_delta_time()
	# On foot there is no engine and no wind loop: only the world around you.
	if k<0:
		if audio.playing: audio.stop()
	else:
		var want=sounds[[0,2,1][k]]
		var loud=0.
		var tone=1.
		if k==0:
			var e=drv.engine_sound()
			want=action1.clip(e[0])
			tone=e[1]
			loud=e[2]-(5. if not third else 0.)
		else:
			loud=-10.+[0.,6.*throttle,0.][k]
			tone=[1.,.7+throttle*.55,.86+minf(.3,speed*.004)+absf(rotor_velocity.y)*.004][k]
		if audio.stream!=want:
			audio.stream=want
			if want.loop_mode==AudioStreamWAV.LOOP_DISABLED:
				want.loop_mode=AudioStreamWAV.LOOP_FORWARD
				want.loop_end=roundi(want.get_length()*want.mix_rate)
		if not audio.playing:
			audio.volume_db=-40.
			audio.play()
		audio.volume_db=-80. if muted or page!="" else move_toward(maxf(audio.volume_db,-46.),loud,dt*60.)
		audio.pitch_scale=lerpf(audio.pitch_scale,tone,.22)
	gun_sound.volume_db=-80 if muted else -5
	# Air rushing past, only at real speed. It stops completely otherwise.
	var air=clampf((absf(speed)-(16. if k==0 else 26.))/70.,0.,1.) if k>=0 and k<2 else 0.
	if air<=0. or muted:
		if breeze.playing: breeze.stop()
	else:
		if not breeze.playing: breeze.play()
		breeze.volume_db=linear_to_db(air*.42)
	if k!=0:
		action1.hold("skid",0.)
		action1.hold("roll",0.)
func cycle_sound():
	var devices=AudioServer.get_output_device_list()
	if devices.size()>0:
		output=devices[(devices.find(AudioServer.output_device)+1)%devices.size()]
		AudioServer.output_device=output
	ping(true)
var chime=AudioStreamPlayer.new()
var output="Default"
var db=0.0
func ping(test=false):
	if test: muted=false
	mixer.apply()
	if not muted:
		chime.volume_db=-12
		chime.play()
	if test: note("Test   •   "+AudioServer.output_device+"     /     Shift + U   Next output")
func sound_setup():
	if output in AudioServer.get_output_device_list(): AudioServer.output_device=output
	audio.bus="Engines"
	breeze.bus="Engines"
	gun_sound.bus="Effects"
	chime.bus="Effects"
	add_child(chime)
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=24000
	var pcm=PackedByteArray()
	pcm.resize(48000)
	for i in 24000:
		var v=0.0
		for j in 3:
			var t=i/24000.-j*.135
			if t>0: v+=sin(TAU*[440.,554.37,659.25][j]*t)*exp(-5*t)*minf(t*125,1)
		pcm.encode_s16(i*2,int(v*6900))
	wav.data=pcm
	chime.stream=wav
	ping()
	for j in 14:
		var sound=load("res://tone%d.wav"%j)
		if j<4:
			sound.loop_mode=AudioStreamWAV.LOOP_FORWARD
			sound.loop_end=roundi(sound.get_length()*sound.mix_rate)
		sounds.append(sound)
	add_child(gun_sound)
	gun_sound.max_polyphony=6
	add_child(breeze)
	breeze.stream=sounds[3]
	breeze.volume_db=-42
	sfx()
var shutting_down=false
func finish():
	if shutting_down: return
	shutting_down=true
	save_game()
	chime.stop()
	audio.stop()
	gun_sound.stop()
	breeze.stop()
	life.stop()
	play.stop()
	gore.stop()
	action1.hush()
	drv.stop()
	for n in cars:
		if n.has_meta("vic"): n.get_meta("vic").stop()
	gun_sound.stream=null
	breeze.stream=null
	audio.stream=null
	await get_tree().create_timer(.21).timeout
	get_tree().quit()
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready(): finish()
	if not checking and what==NOTIFICATION_APPLICATION_FOCUS_OUT and page=="" and is_node_ready(): menus.open("pause",false)
func note(t):
	message=t
	ttl=4.5
	bell=.52
func menu(to):
	page=to
	if to=="": trail=[]
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if page=="" else Input.MOUSE_MODE_VISIBLE
func show_page(to):
	# A page without a list: leave whatever was open first.
	avatar.leave()
	edit.release_focus()
	edit.visible=false
	menu(to)
func back():
	# Esc: one step back, and out into the street from the last one.
	if trail.is_empty():
		close()
		return
	var left=trail.duplicate()
	var to=left.pop_back()
	menus.open(to,false)
	trail=left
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
	if i==3 or (i>=6 and bag[i-6][0] in ["Torch","Lantern","Ghost Torch","Glimmerstone","Campfire"]):
		# Light for caves and dark rooms
		var glow1=OmniLight3D.new()
		n.add_child(glow1)
		glow1.position=Vector3(0,2.5 if i==3 else .95,0)
		glow1.light_color=Color(1.,.72,.40)
		glow1.light_energy=2.6
		glow1.omni_range=11.
		glow1.omni_attenuation=1.3
		glow1.distance_fade_enabled=true
		glow1.distance_fade_begin=50.
		glow1.distance_fade_length=15.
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
	if room!=null: return inside.y
	if absf(p.x-york.x)<42 and absf(p.z-york.z)<45:
		var d=Basis(Vector3.UP,-.915)*(p-york_ground(8.34,4.55))
		if absf(d.x)<3.16 and d.z>=0 and d.z<12.35:
			return maxf(land_y(p),york_ground(8.34,4.55).y+.273-.061*d.z)
	return land_y(p)
func roof_edge(w,q):
	# How low the feet can be here and still step onto this building's roof.
	if w.size()<6 or w[5]==null: return w[2]
	return minf(w[2],roof_top(w,q)-.65)
func roof_top(w,q):
	# The height of the roof above this spot, along its real slope.
	if w.size()<6 or w[5]==null: return w[2]
	var s=w[5]
	return s[4]+s[5]*clampf(1.-absf((q-s[0]).dot(s[2]))/s[3].y,0.,1.)
func wall_gap(p):
	# Distance to the nearest wall that is in the way; below zero inside one. Also the way out.
	var best=[INF,Vector2.ZERO,null]
	var q=Vector2(p.x,p.z)
	var list=nearby_shapes(p)
	if absf(p.x-york.x)<410 and absf(p.z-york.z)<410: list=list+york_lots
	for w in list:
		if p.y+.02>=roof_edge(w,q) or p.y+1.7<=w[1] or not w[0].grow(1.).has_point(q): continue
		var gap=INF
		var near=q
		for k in w[3].size():
			var at=Geometry2D.get_closest_point_to_segment(q,w[3][k-1],w[3][k])
			if at.distance_to(q)<gap:
				gap=at.distance_to(q)
				near=at
		var in1=Geometry2D.is_point_in_polygon(q,w[3])
		if in1: gap=-gap
		if gap<best[0]: best=[gap,(near-q).normalized() if in1 else (q-near).normalized(),w]
	return best
var caught=0.
func shake_free(dt):
	# Never stay stuck in a wall or on the edge of a roof.
	if indoors.at(pos)!=null:
		indoors.unstick(dt)
		return
	if mine.open_near(pos): return
	var g=wall_gap(pos)
	if g[2]==null or g[0]>=.32:
		caught=0.
		return
	caught+=dt
	var top=roof_top(g[2],Vector2(pos.x,pos.z))
	if top-pos.y<1.3 and g[0]<.1:
		pos.y=top
		vy=0.
		return
	var push=g[1]*minf(.34-g[0],dt*(3.+caught*6.))
	pos+=Vector3(push.x,0,push.y)
func blocked(p):
	return solid_at(p,.32 if ride<0 else 1.03)
func solid_at(p,radius):
	# Is there a wall, a parked car, a vehicle or a block within this distance of a standing person here?
	if room!=null:
		var q=p-inside
		if absf(q.x)>5.59 or absf(q.z)>4.62 or q.y>2.12: return true
		for obstacle in fittings:
			if obstacle.has_point(Vector2(q.x,q.z)): return true
	if room==null:
		if ride<0 and action1.touching(p,radius*.8): return true
		if not chunks.has(tile_coord(p)) and (ride<0 or types[ride]==0): return true
		var home1=indoors.hit(p,radius) if ride<0 else -1
		if home1==1: return true
		if home1==0: pass
		elif mine!=null and mine.open_near(p):
			if mine.solid(p,radius): return true
		else:
			if p.y+.65<land_y(p): return true
			if absf(p.x-york.x)<410 and absf(p.z-york.z)<410 and york_hit(p,radius): return true
			var q=Vector2(p.x,p.z)
			for w in nearby_shapes(p):
				if p.y<w[2] and p.y+1.7>w[1] and w[0].grow(radius).has_point(q) and york_distance(q,w)<radius and p.y+.02<roof_edge(w,q): return true
	for b in builds:
		var d=p-b[0].position
		if d.y> -1.64 and d.y<.98 and abs(d.x)<.48+radius and abs(d.z)<.48+radius: return true
	return false
func support_soft(p): return support(p)
var fling=Vector3.ZERO
func thrown_out():
	# The vehicle has just blown up: its driver lands beside it.
	if ride<0: return
	var n=cars[ride]
	var old=ride
	ride=-1
	flight_id=-1
	yaw+=look
	look=0
	speed=0
	pitch=0
	third=avatar.walk_third
	var side1=forward().cross(Vector3.UP)
	var best=pos+Vector3.UP*1.5
	for d in [-side1,side1,-forward(),forward()]:
		if not blocked(pos+d*3.4+Vector3.UP*.3):
			best=pos+d*3.4+Vector3.UP*.4
			fling=d*7.
			break
	pos=best
	vy=6.5
	hurt_flash=1.
	note("Your "+(Real.short(fleet[n.get_meta("catalog",0)][0]) if n.get_meta("catalog",-1)>=0 else "car")+" is wrecked")
var hurt_flash=0.
func reach_to(n):
	var gap=pos-n.position
	if gap.length_squared()>1600. or absf(gap.y)>6.: return 999.
	var h=gore.hull(n)
	var q=n.global_transform.basis.orthonormalized().inverse()*gap
	var out=Vector2(maxf(0.,absf(q.x)-h.wide),maxf(0.,maxf(h.z0-q.z,q.z-h.z1))).length()
	return minf(gap.length(),out+2.4)
func nearest():
	var best=-1
	var dist=5.0
	for j in cars.size():
		# Measured to the bodywork, not the middle: a bus or an airliner can be boarded anywhere along its side.
		var d=reach_to(cars[j])
		if d<dist:
			dist=d
			best=j
	return best
func action():
	if aboard!=null: return "get off" if aboard.v<1. else ""
	if ride>=0: return "exit"
	if room!=null:
		if pos.distance_to(inside+Vector3(3.9,0,-2.8))<2.05: return "browse shelf"
		return "go outside"
	if life.train_near(pos)!=null: return "board train"
	var j=nearest()
	if j>=0: return ["drive","fly","hover"][types[j]]
	if parked_at(pos,1.5)!=null or driver_at()!=null: return "drive"
	for t in people:
		if t[0].position.distance_to(pos)<2.6: return "talk"
	return ""
func interact():
	match action():
		"go outside": leave_room()
		"browse shelf":
			var item=stock[(stock_start+stock_idx)%stock.size()]
			stock_idx+=1
			recent(item)
			equip(-1)
			bar_icons()
			note(entries[3][item][0]+" added to the hotbar")
		"board train":
			aboard=life.train_near(pos)
			aboard.wait=maxf(aboard.wait,3.)
			look=0
			pitch=0
			third=false
			note("Enjoy the ride")
		"get off": leave_train()
		"exit":
			if types[ride]>0 and pos.y>support(pos)+26:
				play.jump()
				return
			var side=forward().cross(Vector3.UP)
			var old=ride
			ride=-1
			var high=types[old]>0 and pos.y>support(pos)+1.
			if not high: cars[old].rotation=Vector3(0,yaw,0)
			# Beside the driver's door if there is room, further out for a wide plane or a lorry.
			action1.close=[]
			for e in action1.around(pos,40.): action1.close.append([e.n,action1.outline(e.n)])
			var out=false
			for d in [2.2,3.2,4.4,6.,8.,11.]:
				for v in [-side,side,-forward(),forward()]:
					var q=pos+v*d
					q.y=support(q)
					if absf(q.y-pos.y)<3. and not blocked(q):
						pos=q
						out=true
						break
				if out: break
			if not out:
				# Boxed in, or in the air: climb out over the roof, or step off beside it.
				if high: pos+=side*-3.
				else: pos.y+=gore.hull(cars[old]).tall+.15
				vy=0.
			yaw+=look
			look=0
			speed=0
			third=avatar.walk_third
		"drive","fly","hover":
			ride=nearest()
			if ride<0:
				var spot1=parked_at(pos,1.5)
				ride=borrow(spot1) if spot1!=null else take_over(driver_at())
			pos=cars[ride].position
			yaw=cars[ride].rotation.y
			look=0
			pitch=0
			speed=0
			third=cars[ride].has_meta("catalog")
		"talk": note(["Someone hid gold stars all over town. I found one on a roof.","Press Y if you want some work. Taxis pay best.","Jump out of a helicopter and press Space. Trust me.","The train stops at the station. You can ride it.","Press O if you don't like the weather.","Try the radio. Press N in the car.","Real weather? Esc, then World and jobs."][int(elapsed)%7])
	save_game()
func leave_train():
	var t=aboard
	aboard=null
	third=false
	var n=t.cars[2]
	for f in [-1.,1.]:
		for far in [2.9,4.,6.]:
			var p=n.global_transform*Vector3(f*far,0,0)
			p.y=land_y(p)
			if not blocked(p):
				pos=p
				yaw=n.rotation.y
				return
	pos.y=land_y(pos)
func find_pad(p):
	# Open ground for an aircraft left in mid-air.
	var spot=traffic1.pick(20,240,true)
	if spot!=null:
		var c=chunks[spot[0]][0]
		var q=c.verts[spot[1]].lerp(c.verts[spot[2][0]],.5)
		p=relative(spot[0])+Vector3(q.x,0,q.y)
	p.y=land_y(p)
	return p
func thin_hit(p,radius):
	# Tree trunks and posts.
	var id=tile_coord(p)
	if not chunks.has(id): return false
	var c=chunks[id][0]
	var v=p-relative(id)
	var q=Vector2(v.x,v.z)
	var a=Vector2i(((q-Vector2.ONE*(radius+.6))/8.).floor())
	var b=Vector2i(((q+Vector2.ONE*(radius+.6))/8.).floor())
	for x in range(a.x,b.x+1):
		for y in range(a.y,b.y+1):
			for w in c.posts.get(Vector2i(x,y),[]):
				if p.y<w.w and Vector2(w.x,w.y).distance_to(q)<w.z+radius: return true
	return false
func drive(dt):
	if play.chute>0:
		play.fall(dt)
		return
	if aboard!=null:
		var n=aboard.cars[2]
		pos=n.global_transform*Vector3(.55,1.05,0)
		yaw=n.rotation.y
		return
	if ride>=0 and types[ride]==2:
		helicopter(dt)
		return
	rotor_id=-1
	if ride>=0 and types[ride]==1:
		fly(dt)
		return
	flight_id=-1
	if flying.on and ride<0:
		flying.step(dt)
		return
	if ride>=0:
		drv.step(dt)
		return
	drv.ride=-1
	if ride<0 and room==null and not skateboard and swim.step(dt): return
	var key=not edit.visible and page=="" and net.down<=0.
	var mode1=mode_now()
	var w=Keys.axis(mode1,"ahead","back") if key else 0.0
	var turn=Keys.axis(mode1,"left","right") if key else 0.0
	var step=Vector3.ZERO
	var floor_y=support(pos)
	if ride<0:
		var landed=pos.y<=floor_y+.01
		step=(forward()*w+Vector3.UP.cross(forward())*turn).normalized()*(8 if key and Keys.held("foot","run") else 4.6)*dt
		step*=swim.wade(dt,step.length()) if room==null else 1.
		foot_sound(step.length(),landed)
		step+=fling*dt
		fling=fling.move_toward(Vector3.ZERO,dt*(5. if landed else 1.5)*3.)
		if key and Keys.held("foot","jump") and landed:
			vy=5.7
			start_jump=elapsed
			action1.play("step_hard",null,-20.,.8)
		vy-=14*dt
		if vy>0. and (indoors.low(pos) or indoors.at(pos)==null and mine.low_roof(pos)): vy=0.
		if skateboard:
			speed=move_toward(speed,15*w,dt*(7 if w!=0 else 1.5))
			step=forward()*speed*dt+Vector3.UP.cross(forward())*turn*dt*4
	pos.y=clampf(pos.y+vy*dt,floor_y,15000)
	if ride<0 and room==null: shake_free(dt)
	if ride<0 and room==null and mine.open_near(pos) and mine.solid(pos,.26) and not mine.solid_at(pos+Vector3.UP):
		# Caught on the edge just stepped off: slide clear of it.
		pos.x=move_toward(pos.x,roundf(pos.x),dt*3.5)
		pos.z=move_toward(pos.z,roundf(pos.z),dt*3.5)
	var before=pos
	for part in [Vector3(step.x,0,0),Vector3(0,0,step.z)]:
		if not body_hits(pos+part): pos+=part
	if ride>=0 and before.distance_to(pos)<step.length()*.2: speed=0
	if pos.y<=support(pos):
		pos.y=support(pos)
		vy=0
	if ride>=0:
		cars[ride].position=pos
var foot_far=0.
var foot_air=0.
func foot_sound(d,landed):
	# A step every so often, on whatever is underfoot.
	var soft=room==null and arms.surface(pos)!="road" and not paved(pos)
	if not landed:
		foot_air=minf(foot_air,vy)
		return
	if foot_air<-3.:
		action1.play("step_grass" if soft else "step_hard",null,-12.,.8)
		if foot_air<-9.: action1.play("crash",null,-22.,.5)
	foot_air=0.
	if skateboard: return
	foot_far+=d
	if foot_far<(1.25 if d/maxf(.001,get_process_delta_time())>6. else .92): return
	foot_far=0.
	action1.play("step_grass" if soft else "step_hard",null,-17.,randf_range(.92,1.08))
func paved(p):
	# Pavement: within a few steps of a road.
	var c=chunks.get(tile_coord(p))
	if c==null: return false
	var q=p-relative(c[0].base)
	for d in [Vector2(2.4,0),Vector2(-2.4,0),Vector2(0,2.4),Vector2(0,-2.4)]:
		if c[0].road(Vector2(q.x,q.z)+d): return true
	return false
func update_cam():
	aim_cam()
	if play.chute>0: play.pose()
	elif play.canopy.visible: play.pose()
	if life.cabin!=null: life.cabin.visible=false
	if aboard!=null:
		var b=aboard.cars[2].global_basis
		rider.visible=false
		if third:
			# Beside the train where there is room, otherwise right above the line.
			for side1 in [.26,-.26,.0]:
				cam.basis=Basis.from_euler(Vector3(clampf(pitch-.12,-1.2,.3),atan2(b.z.x,b.z.z)+look+side1,0))
				cam.position=pos+cam.basis.z*30.+Vector3.UP*5.5
				cam.position.y=maxf(cam.position.y,land_y(cam.position)+1.5)
				if not [.12,.3,.5,.75,1.].any(func(f): return blocked(pos.lerp(cam.position,f)-Vector3.UP*.8)): break
			cam.look_at(pos+Vector3.UP*2.5)
		else:
			cam.basis=b*Basis.from_euler(Vector3(pitch,look-1.02,0))
			cam.position=life.sit(aboard)
		hand.visible=false
	if play.drone: play.fly_drone(get_process_delta_time())
func aim_cam():
	var a=yaw+look
	cam.rotation=Vector3(pitch,a,0)
	cam.position=pos+Vector3(0,1.68,0)
	if ride>=0:
		if third:
			var zoom=cars[ride].scale.z
			var length=9.0 if types[ride]==0 else 15.5
			# Closer behind a motorcycle, further back behind a lorry.
			var up=4.3
			var eyes=1.
			if types[ride]==0: drv.view(cam,gore.hull(cars[ride]))
			else:
				cam.position=pos+cam.basis.z*length*zoom+Vector3(0,up*zoom,0)
				cam.look_at(pos+Vector3(0,eyes,0))
		elif types[ride]==0:
			cam.basis=cars[ride].basis.orthonormalized()*Basis.from_euler(Vector3(pitch,look,0))
			cam.position=pos+cars[ride].basis.orthonormalized()*cars[ride].get_meta("eye",Vector3(0,1.55,.25))*cars[ride].scale.y
		else: cam.position.y=pos.y+1.86*cars[ride].scale.y
		if types[ride]==1 and flight_id==ride:
			var scale1=cars[ride].scale.y
			if third:
				var chase=Basis.from_euler(Vector3(clampf(asin(-attitude.z.y)*.42+pitch,-1.3,1.3),yaw+look,0))
				var back=scale1*cars[ride].get_meta("cam",1.)
				cam.position=pos+chase.z*15*back+Vector3.UP*4.6*back
				cam.position.y=maxf(cam.position.y,land_y(cam.position)+1.65)
				cam.look_at(pos+Vector3.UP*1.65*scale1)
			else:
				cam.basis=attitude*Basis.from_euler(Vector3(pitch,look,0))
				cam.position=pos+attitude*(cars[ride].get_meta("eye",Vector3(0,1.86,0))*scale1)
	if ride>=0 and types[ride]==2 and not third:
		var b=cars[ride].basis.orthonormalized()
		cam.basis=b*Basis.from_euler(Vector3(pitch,look,0))
		cam.position=pos+b*(cars[ride].get_meta("eye",Vector3(0,1.86,0))*cars[ride].scale.y)
	deck.visible=skateboard and ride<0
	avatar.blow(get_process_delta_time())
	rider.visible=deck.visible or (ride<0 and third) or (ride>=0 and third and types[ride]==0 and avatar.sit(cars[ride]))
	pilot_view()
	driver_view()
	if deck.visible:
		deck.position=pos+Vector3.UP*.08
		deck.rotation=Vector3(0,yaw,TAU*clampf((elapsed-start_jump)/.74,0,1) if pos.y>ground(pos)+.1 else 0.0)
		rider.position=pos+Vector3.UP*.22
		rider.rotation.y=yaw+1.1
		People.surf(rider)
		cam.position=pos+cam.basis.z*4.25+Vector3(0,1.85,0)
		cam.look_at(pos+Vector3.UP*1.16)
	if flying.on and ride<0:
		rider.visible=true
		flying.pose(rider,get_process_delta_time())
		flying.view(cam)
	elif rider.visible and not deck.visible and ride<0:
		rider.position=pos
		rider.rotation=Vector3(0,yaw,0)
		var walking=["ahead","back","left","right"].any(func(d): return Keys.held("foot",d))
		People.gait(rider,elapsed*(13. if Keys.held("foot","run") else 9.),.56 if walking else 0.)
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
	if swim.on and ride<0 and rider.visible and not flying.on: swim.pose(rider,get_process_delta_time())
	swim.see(cam)
	hand.visible=gun>=0 and not skateboard and ride<0 and page=="" and not third and not flying.on and not swim.on
func _process(delta):
	var dt=minf(delta,.05)
	# The short pause after choosing something from a menu, whatever you are doing.
	input_delay=maxf(0.,input_delay-dt)
	if not shutting_down: stream_step()
	if not shutting_down:
		plant_near()
		detail_step()
		grass_step()
	RenderingServer.global_shader_parameter_set("eye",cam.global_position)
	RenderingServer.global_shader_parameter_set("signal_clock",fmod(elapsed,3000.))
	if page=="" and not shutting_down and not pending_landing and room==null and not chunks.has(tile_coord(pos)):
		pending_landing=true
		map_notice="Waiting for map data   •   T  Travel   /   Backspace  Recover"
	if page=="" and not shutting_down and not pending_landing:
		elapsed+=dt
		if not still_clock: hour=fmod(hour+dt/130,24)
		motion(dt)
		life.update(dt)
		if not play.drone: drive(dt)
		drv.fly_shells(dt)
		action1.update(dt)
		drive_lamps(dt)
		play.update(dt)
		gore.update(dt)
		update_cam()
		if absf(gore.jolt)>.0005 and ride>=0:
			cam.position.y+=gore.jolt
			cam.rotation.x+=gore.jolt*.12
		if combat_on(): cam.fov=lerpf(cam.fov,85.,.2) if ride<0 else (drv.fov if types[ride]==0 and third else 85.)
		cooldown-=dt
		arms.update(dt)
		action1.rattle(cam)
		net.sway(cam)
		hurt_flash=maxf(0.,hurt_flash-dt*.8)
		ttl-=dt
		last_save+=dt
		if last_save>12:
			save_game()
			last_save=0
	var light=clampf(sin((hour-6)*PI/12),0,1)
	var dusk=smoothstep(.30,.02,light)
	dusk_now=dusk
	# Street lamps have a light switch: on for the whole night, off for the whole day.
	lamps_lit=move_toward(lamps_lit,1. if light<.17 else 0.,dt*.9)
	if light>.25: lamps_lit=0.
	RenderingServer.global_shader_parameter_set("lamps_on",lamps_lit)
	light_lamps(dusk)
	# The moon crosses the sky from dusk to dawn.
	var past=fposmod(hour-17.6,24.)/12.8
	var up=Vector3(cos(past*PI)*.86,sin(past*PI)*.70+.02,-.42).normalized()
	moon.visible=dusk>.02 and light<=.001 and past<1. and room==null
	if moon.visible:
		moon.look_at_from_position(Vector3.ZERO,-up,Vector3.UP)
		moon.light_energy=.34*dusk*smoothstep(.0,.16,up.y)*lerpf(1.,.12,smoothstep(.5,.95,life.cloud))
	if not shutting_down:
		for n in cars:
			if n.has_meta("vic"): n.get_meta("vic").update(dt)
	sun.rotation=Vector3(-.05-light*1.0,(hour-12)*.22+.55,0)
	var warm=smoothstep(.55,.05,light)
	sun.light_color=Color(1.,.945,.86).lerp(Color(1.,.56,.27),warm)
	var grey=smoothstep(.55,1.,life.cloud)
	sun.light_energy=smoothstep(.0,.30,light)*3.5*lerpf(1.,.10,grey)
	sun.shadow_opacity=1.-.7*grey
	sun.visible=light>.001
	# Moonlight: the sky alone leaves the ground black at night.
	env.ambient_light_color=Color(.60,.59,.57).lerp(Color(.44,.50,.66),dusk)
	env.ambient_light_sky_contribution=lerpf(.48,.25,dusk)
	env.ambient_light_energy=lerpf(.72,.58,dusk)*lerpf(1.,1.28,grey)+life.flash*.9*(.4+dusk)
	env.background_energy_multiplier=1.
	# Eyes adapt after dark.
	env.tonemap_exposure=lerpf(.82,1.22,dusk)
	env.adjustment_contrast=lerpf(1.14,1.03,dusk)
	env.fog_light_color=Color(.62,.74,.88).lerp(Color(.80,.52,.38),warm*(1.-dusk)).lerp(Color(.02,.03,.055),dusk)
	env.fog_light_energy=.9*lerpf(1.,.78,grey*(1.-dusk))
	env.fog_density=.00022+warm*(1.-dusk)*.00030+pow(life.mist,2.6)*.0085+life.rain_now*.0006+life.snow_now*.0016
	# Wet streets mirror the lights and buildings.
	env.ssr_enabled=life.wet>.3 and room==null
	var rich=gfx.level==3 and room==null
	if env.sdfgi_enabled!=rich:
		env.sdfgi_enabled=rich
		env.volumetric_fog_enabled=rich
	var sky1=env.sky.sky_material
	sky1.set_shader_parameter("moon",up.snapped(Vector3.ONE*.0005).normalized())
	sky1.set_shader_parameter("phase",.93-.75*absf(fmod(Time.get_unix_time_from_system()/86400./29.53,1.)*2.-1.))
	sky1.set_shader_parameter("day",smoothstep(0.,.4,light))
	sky1.set_shader_parameter("cloudy",snappedf(life.cloud,.02))
	sky1.set_shader_parameter("flash",snappedf(life.flash,.1))
	sky1.set_shader_parameter("warm",warm*(1.-dusk*.8))
	sky1.set_shader_parameter("drift",floorf(elapsed*.1)*.01)
	RenderingServer.global_shader_parameter_set("cloud_shift",fmod(elapsed*.0022,400.))
	gfx.update(dt)
	RenderingServer.global_shader_parameter_set("night",dusk)
	dark_level=dusk
	sfx()
	drv.traffic_sound(dt)
	if page=="" and ride<0 and not skateboard and gun<0: aim_build()
	elif ghost: ghost.visible=false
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
const Items=preload("res://items.gd")
const bag=catalog.bag
const lime="d2ff37"
const dark="12171b"
const finishes=["eb6044","499bbb","f0bb48","637964","eee2cb","af8ac3","277b78","b44861","98afbc","3b4151"]
var tiles=[]
var zones={}
func paint(i):
	# Liveries that belong to the job: school bus yellow, the black cab and so on.
	var info=Autos.spec(fleet[i][0]) if mode(i)==0 else null
	if info!=null and info.d.has("paint"): return info.d.paint
	if fleet[i][0]=="Tank": return "565a40"
	var own=Real.colour(fleet[i][0])
	if own!="": return own
	var tag=fleet[i][2].get_slice("-",fleet[i][2].get_slice_count("-")-1)
	return {"arctic":"dce9ee","coast":"2aa9bb","dawn":"ee8456","sunset":"ec5628","forest":"457757","midnight":"28334e","rescue":"f6472b","graphite":"343c48","horizon":"ffbd32","island":"00c997","metro":"8660d4","sport":gold,"sky":"70b4df"}.get(tag,finishes[i%10] if mode(i)!=0 or fleet[i][1] in ["bike","quad","buggy"] else SHOWROOM[i%SHOWROOM.size()])
# Colours cars really leave the factory in.
const SHOWROOM=["8c1a1f","b4b9bd","1c3557","e4e6e4","14161a","555b61","28453a","7d3a22","bfb39c","2f5478","6b7278","3a1a20"]
func mode(i):
	var fam=fleet[i][1]
	return 2 if fam.begins_with("heli") else (1 if fam.begins_with("plane") or fam=="jet" else 0)
const Vic=preload("res://vic.gd")
var dusk_now=0.
func undercover(p,a):
	var n=node(p)
	n.rotation.y=a
	n.set_meta("catalog",-7)
	Vic.new().setup(self,n)
	cars.append(n)
	types.append(0)
	rotors.append(node(Vector3.ZERO,n))
	return n
func vic_car():
	for n in cars:
		if n.has_meta("vic"): return n
	return null
func my_vic():
	# The undercover car, if the player is driving it.
	return cars[ride].get_meta("vic") if ride>=0 and cars[ride].has_meta("vic") else null
func park_vic():
	# First start: leave it at the kerb by 100 York.
	if vic_car()!=null: return
	var spot=york_ground(20,19)
	for j in [4,-1,5,6]:
		var q=york_door+york_turn*Vector3(7.35+j*5.95,0,7.6)
		q.y=land_y(q)
		if not york_hit(q,2.4):
			spot=q
			break
	undercover(spot,york_facing+PI*.5)
func bring_vic():
	if ride>=0 or aboard!=null or room!=null or play.chute>0:
		note("Get out first, then ask for the undercover car")
		return
	var n=vic_car()
	if n==null: n=undercover(pos,yaw)
	for i in 16:
		var d=forward().rotated(Vector3.UP,(1 if i%2 else -1)*int((i+1)/2)*.39)
		var q=pos+d*6.5
		q.y=land_y(q)
		var side=d.cross(Vector3.UP)
		if blocked(q) or blocked(q+side*2.) or blocked(q-side*2.) or absf(q.y-pos.y)>2.5: continue
		traffic1.seat(n,q,atan2(-side.x,-side.z))
		note("Crown Vic delivered")
		return
	note("No room here   •   Try a street")
func customize(i,p,a):
	if i==-7: return undercover(p,a)
	var k=mode(i)
	var c=paint(i)
	var f=fleet[i][1]
	if k==1:
		# Which member of its family this aircraft is.
		var first=i
		while first>0 and fleet[first-1][1]==f: first-=1
		Planes.variant=i-first if i>first or (i+1<fleet.size() and fleet[i+1][1]==f) else -1
	var n=vehicle(p,k,c,a,false,f if k==1 else (car_kind(f,i) if k==0 else fleet[i][0]))
	Planes.variant=-1
	n.set_meta("catalog",i)
	var big=f in ["bus","articulated","tanker","box","tractor","dump","flatbed","recovery","van"]
	n.set_meta("long",big)
	n.set_meta("quick","sport" if f=="sport" else ("electric" if "lectric" in fleet[i][0] or Real.row(fleet[i][0])[0]=="Tesla" else ""))
	var bike=f in ["bike","scooter","touring","quad"]
	var jet="jet" in f or "jumbo" in f
	if k!=0 or bike or f=="tank": n.set_meta("top",[20 if f=="tank" else 41,155 if jet else 78,55][k]+i%9)
	var r=rotors.back()
	if k==0:
		if n.has_meta("rig") or n.has_meta("real"): pass
		elif bike:
			n.remove_meta("eye")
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
			n.remove_meta("eye")
			for a1 in n.get_children(): a1.visible=false
			for side in [-1,1]: shape(Vector3(1.19*side,.55,0),Vector3(.67,1.08,4.9),dark,n)
			shape(Vector3(0,1.34,0),Vector3(2.48,1,2.75),c,n)
			shape(Vector3(0,1.73,-2.3),Vector3(.23,.24,4),ink,n)
		elif big and f not in ["bus","van","box","articulated"]:
			var length=8 if f in ["articulated","bus","tanker"] else 3.7
			shape(Vector3(0,.65,1.2+length/2),Vector3(2.19,.45,length),ink,n)
			if f=="tanker": shape(Vector3(0,1.92,1.2+length/2),Vector3(2.34,length,2.34),white,n,2,Vector3(PI/2,0,0))
			elif f not in ["flatbed","recovery","tractor"]:
				shape(Vector3(0,1.77,1.2+length/2),Vector3(2.24,2.32,length),c,n)
			for side in [-1,1]:
				shape(Vector3(1.04*side,.46,length),Vector3(.93,.38,.93),dark,n,2,Vector3(0,0,PI/2))
				shape(Vector3(1.1*side,1.15,1.2+length/2),Vector3(.13,.6,length),c,n)
		else:
			if f=="buggy": n.scale=Vector3.ONE*.88
			if f=="articulated": n.scale=Vector3(1,1,1.35)
			
	elif k==1:
		n.scale=Vector3.ONE*(2.8 if "jumbo" in f else (1.65 if "cargo" in f or "regional" in f else 1.0+float(f.hash()%7)*.04))
	else:
		if "lift" in f or "skycrane" in f or "tandem" in f: n.scale=Vector3.ONE*1.36
	return n


var gun=-1
var kick=0.0
var cooldown=0.0
var ammo=0
var reload_time=0.0
const classes=["Pistol","Carbine","Scattergun","SMG","Marksman","Revolver","Burst","Heavy","Compact","Longshot"]
const series=["Axis","Ferry","Cross","Jetty","Mile","Deck","Radio","Signal","Loft","Nova"]
const finishes_names=["Ember","Tide","Honey","Olive","Chalk","Iris","Lagoon","Berry","Ice","Carbon"]
func gun_name(i): return arms.title(i)
func capacity(i):
	return int([17,30,7,30,10,6,30,100,15,5][int(i/50)]*(1.35 if i%10==8 else 1.))
func rate(i):
	return [.17,.082,.80,.070,.30,.42,.078,.080,.15,1.25][int(i/50)]*(1.+.05*(int(i/10)%5))
func equip(i):
	if i>=0: skateboard=false
	gun=i
	reload_time=0
	cooldown=0
	arms.hold(i)
	if gun>=0: ammo=capacity(i)
func gun_length(i): return arms.size_of(i)+(.05 if int(i/50) in [0,5,8] else .24)
func gun_body(root,i): arms.body_for(root,i)

func combat_on():
	return gun<0 or ride>=0 or skateboard or flying.on
const material_colors={"red":"c65041","blue":"3872b4","green":"539659","gold":"e5b452","iron":"b8c3cb","diamond":"52d2cf","pink":"e287a3","orange":"ff9332","white":"ebe8db","black":"30313a","copper":"cb8053","stone":"878884","oak":"ad8056","wood":"b0794d","glass":"65afcb","grass":"6c9240","sand":"d1b77f","dirt":"966342","water":"376ca9","quartz":"e7e0ca","snow":"eeffff","brick":"ab5336","coal":"2a3238","lapis":"345ea4","emerald":"44ba71"}
func prop(n,i):
	Items.put(n,bag[i-6],i)
var checking=OS.get_cmdline_user_args().has("--flight-check")
func save_game():
	if checking and not savefile.ends_with("city-qa.bin"): return
	if room!=null: store_room()
	var data=[]
	for c in cars: data.append([c.position,c.rotation.y,c.get_meta("catalog",-1),record_spot(c)])
	var made=[]
	for b in (outside_objects if room!=null else builds): made.append([b[0].position,b[1],record_spot(b[0])])
	var f=FileAccess.open(savefile,FileAccess.WRITE)
	if not f: push_error("Save failed: ",FileAccess.get_open_error())
	if f: f.store_var([outside_pos if room!=null else pos,outside_yaw if room!=null else yaw,ride,speed,data,made,hour,photo,elapsed,muted,gun,selection,places,pin,[attitude,air_velocity,rates,throttle,flap,level,on_ground,wheel_mode,wheel_angle,auto_launch],quick,active_slot,output,db,room_items,anchor,play.pack(),mixer.pack(),gfx.pack(),mine.regions,mine.stock,mine.pick,warps.pack()])
func resume_game():
	var path=savefile
	# First start: carry on from the older game, whose own save is only read, never written.
	if not FileAccess.file_exists(path) and path.ends_with("2028-10.save"): path="user://earth-streets-2028-8.save"
	if not FileAccess.file_exists(path) and path.ends_with("2028-8.save"): path="user://earth-streets-2028.save"
	if not FileAccess.file_exists(path) and path.ends_with("2028.save"): path="user://earth-streets-2027.save"
	if not FileAccess.file_exists(path) and path.ends_with("2027.save"): path="user://planet.save"
	if not FileAccess.file_exists(path): return
	var f=FileAccess.open(path,FileAccess.READ)
	if not f: return
	var v=f.get_var()
	if not v is Array or v.size()<15: return
	if v.size()>20 and v[20]!=anchor: rebase(v[20])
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
		if car.size()>3: cars[j].set_meta("gps",car[3])
	for b in v[5]:
		build(b[0],b[1])
		if b.size()>2: builds.back()[0].set_meta("gps",b[2])
	hour=v[6]
	photo=v[7]
	elapsed=v[8]
	muted=v[9]
	if v.size()>19: room_items=v[19]
	if v.size()>21: play.unpack(v[21])
	if v.size()>22: mixer.unpack(v[22])
	if v.size()>23: gfx.unpack(v[23])
	if v.size()>25:
		mine.regions=v[24]
		if v[25] is Dictionary: mine.stock=v[25]
		if v.size()>26: mine.pick=v[26]
		if v.size()>27: warps.unpack(v[27])
		mine.switch_region()
	if v.size()>18:
		output=v[17]
		db=v[18]
	if path!=savefile:
		# The first start of this version always has its sound on.
		muted=false
		mixer.levels[0]=maxi(80,mixer.levels[0])
		mixer.apply()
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
	third=ride>=0 or avatar.walk_third
var tab=0
var offset=0
var entries=[]
var filtered=[]
var category=0


var skateboard=false
var input_delay=0.0
const labels=["Vehicles","Vehicles","Weapons","Inventory","Travel","Pause","Vehicles","Character"]


func street_spot():
	# The nearest free place in a driving lane, facing along the street.
	var best=null
	var dist=60.
	for id in chunks:
		var offset1=relative(id)
		if pos.x<offset1.x-60. or pos.z<offset1.z-60. or pos.x>offset1.x+side+60. or pos.z>offset1.z+side+60.: continue
		var pt=Vector2(pos.x-offset1.x,pos.z-offset1.z)
		for section in chunks[id][0].routes:
			var long=section[0].distance_to(section[1])
			if section[2]<5. or long<9.: continue
			var dir=section[0].direction_to(section[1])
			var along=(pt-section[0]).dot(dir)
			for step1 in [0.,7.,-7.,14.,-14.,22.,-22.]:
				var s=clampf(along+step1,4.,long-4.)
				for f in [-1.,1.]:
					# f picks the direction of travel; its lane is on the right, or on the left where people drive there.
					var q=section[0]+dir*s+Vector2(-dir.y,dir.x)*f*(-1. if land[1] else 1.)*clampf(section[2]*.25,1.2,2.6)
					var gap=q.distance_to(pt)
					if gap>=dist: continue
					var p=offset1+Vector3(q.x,0,q.y)
					p.y=land_y(p)
					if not lane_clear(p,Vector3(dir.x,0,dir.y)): continue
					dist=gap
					best=[p,atan2(-dir.x*f,-dir.y*f)]
	return best
func lane_clear(p,way):
	var wide=Vector3(way.z,0,-way.x)
	for q in [p,p+way*2.4,p-way*2.4,p+way*2.4+wide*.6,p+way*2.4-wide*.6,p-way*2.4+wide*.6,p-way*2.4-wide*.6]:
		q.y=land_y(q)
		if absf(q.y-p.y)>1. or blocked(q): return false
	for d in traffic1.drivers:
		if d.on and d.n.position.distance_to(p)<4.5+d.half: return false
	for c in cars:
		if c.position.distance_to(p)<5.2: return false
	return true
const tools_list=["Walk","Skateboard","Sunrise","Noon","Sunset","Midnight","Photo","Map","Clear GPS","Save spot","Undo build","Sound","Fullscreen","Save game","Controls","Save & quit","Test sound  /  U","Change output","Volume down","Volume up","Check for updates","Taxi job","Delivery job","Race","Weather  /  O","Live weather","Radio  /  N","Drone camera  /  F3","Stop job","Undercover Crown Vic","Sound settings  /  U","Graphics","Blood"]
const filters=[["All","Cars","Bikes","Trucks","Other"],["All","Planes","Helicopters","Jets"],["All","Pistol","Carbine","Scattergun","SMG","Marksman","Revolver","Burst","Heavy","Compact","Longshot"],["All","Build","Items","Blocks","Creatures","Other"],["All","Cities","Airfields","Local"],["All"],[],[]]
var deck
var rider
var start_jump=0.0
func prepare():
	if deck==null:
		deck=node(Vector3.ZERO)
		rider=node(Vector3.ZERO)
		avatar.setup(self)
		avatar.wear()
		shape(Vector3(0,.132,0),Vector3(.32,.055,.94),dark,deck)
		shape(Vector3(0,.1,0),Vector3(.325,.03,.94),lime,deck)
		for f in [-1,1]:
			shape(Vector3(0,.17,f*.5),Vector3(.31,.065,.17),dark,deck,0,Vector3(-f*.34,0,0))
			for b in [-1,1]: shape(Vector3(b*.13,.061,f*.32),Vector3(.096,.068,.096),white,deck,2,Vector3(0,0,PI/2))
		deck.visible=false
		rider.visible=false
	entries=[[],[],[],[],[],[],[],[]]
	entries[0].append(["2011 Ford Crown Victoria",-7,"Cars","4a545c"])
	for i in fleet.size():
		var fam=fleet[i][1]
		var k=mode(i)
		var group="Cars"
		if k==2: group="Helicopters"
		elif k==1: group="Jets" if "jet" in fam or "jumbo" in fam else "Planes"
		elif fam in ["bike","scooter","touring","quad"]: group="Bikes"
		elif fam in ["tank","buggy"]: group="Other"
		elif fam not in ["sport","sedan","open","wagon","hatch"]: group="Trucks"
		entries[mini(k,1)].append([Real.title(fleet[i][0]),i,group,paint(i)])
	for j in 500:
		var i=(j%10)*50+int(j/10)*17%50
		entries[2].append([gun_name(i),i,classes[int(i/50)],finishes[i%10]])
	for i in parts.size(): entries[3].append([parts[i],i,"Build",finishes[i]])
	for i in bag.size(): entries[3].append([bag[i][0],i+6,bag[i][1],finishes[bag[i][0].hash()%10]])
	for s in places:
		entries[4].append([s,s,"Airfields" if s.ends_with(" Air") else ("Local" if s=="100 York" or s.begins_with("Spot") else "Cities"),lime])
	# Sound settings sits next to the sound switch; testing, speakers and volume live inside it.
	for i in [0,1,2,3,4,5,6,7,31,32,29,30,11,24,25,26,20,21,22,23,28,14,8,9,10,27,12,13,15]: entries[5].append([tools_list[i],i,"",lime])
func refresh(t=""):
	if page=="grid" and tab in [0,1,6]: menus.filter(t)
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
	# Tabs: 0, 1 and 6 are the one Vehicles page; 5 was the old settings page.
	trail=[]
	if i==5:
		tab=5
		menus.at=0
		show_page("pause")
		return
	tab=i
	dragging=-1
	category=0
	menu("grid")
	avatar.leave()
	var cars1=tab in [0,1,6]
	edit.visible=tab!=7
	edit.position=Vector2(42,169) if cars1 else Vector2(878,66)
	edit.size=Vector2(330,34) if cars1 else Vector2(360,38)
	edit.placeholder_text="Address, city, or lat, lon   •   Enter" if tab==4 else "Search by name"
	edit.release_focus()
	edit.clear()
	refresh()
	if cars1: menus.garage_open(4 if tab==1 else 0,-7 if tab==6 else (cars[ride].get_meta("catalog",null) if ride>=0 else null))
	if tab==7: avatar.open()
func close():
	input_delay=.26
	avatar.leave()
	edit.release_focus()
	edit.visible=false
	menu("")
	bar_icons()
	update_cam()
func choose(row,right=false):
	if room!=null and tab in [0,1]: leave_room()
	var i=row[1]
	if tab==6: tab=0
	var in_air=false
	close()
	match tab:
		0,1:
			if ride>=0 and pos.y>support(pos)+1:
				travel(pos)
				if tab==0: pos.y=land_y(pos)
			if tab==1 and not right:
				if mode(i)==1:
					# Near Philadelphia the runway; anywhere else you start in the air above where you are.
					var here1=coordinates(outside_pos if room!=null else pos)
					in_air=Vector2(here1[0]-40.0819,(here1[1]+75.0106)*.765).length()>.5
					if in_air: travel(pos,yaw)
					else:
						airport_trip()
						travel(nearest_strip(pos),-.843)
				else:
					travel(pos+Vector3.UP*35,yaw)
					pos.y=maxf(land_y(pos)+36,pos.y)
			elif ride>=0:
				var spot=pos+forward()*6
				if not blocked(spot): pos=spot
				ride=-1
			know_land(9.)
			var lane=street_spot() if tab==0 or (right and mode(i)==1) else null
			if lane!=null:
				pos=lane[0]
				yaw=lane[1]
			elif not in_air and blocked(pos): find_open()
			if ride<0 and lane==null and not in_air:
				for c in cars:
					if c.position.distance_to(pos)<3:
						var spot=pos+forward()*6
						if not blocked(spot): pos=spot
			flight_id=-1
			# There is one undercover car, so choosing it brings that one here.
			var n=vic_car() if i==-7 else null
			if n==null: n=customize(i,pos,yaw)
			else:
				n.position=pos
				n.rotation=Vector3(0,yaw,0)
			ride=cars.find(n)
			if tab==1 and not right and types[ride]==1 and not in_air: clear_runway()
			third=true
			speed=0
			look=0
			pitch=0
			skateboard=false
			cam.fov=85
			note(row[0])
			if in_air: air_start()
			elif types[ride]==1: note(row[0]+"   •   Hold "+Keys.cap("plane","ahead")+" to take off")
		2:
			if ride>=0: travel(pos+forward()*2.8,yaw)
			skateboard=false
			carry(i)
			note(row[0]+"   •   Slot "+str(active_slot+1)+"   •   Scroll the wheel to switch")
		3:
			selection=i
			equip(-1)
			note(row[0])
		4:
			if right: pin=i
			else: trip(i)
		5: tool(i)
	save_game()
func tool(i):
			match i:
				0,1:
					if ride>=0: travel(pos+forward()*2.8,yaw)
					equip(-1)
					skateboard=i==1
				2,3,4,5: warps.time([7.5,12.,17.3,23.][i-2])
				6: snapshot()
				7: menu("map")
				8: pin=""
				9:
					places["Spot "+str(places.size())]=coordinates(outside_pos if room!=null else pos)
					prepare()
					note("Location added to Travel")
				10: undo()
				11:
					muted=not muted
					ping()
					note("Sound off" if muted else "Sound on")
				12: fullscreen()
				13: note("Saved locally")
				14: show_page("help")
				15: finish()
				16: ping(true)
				17: cycle_sound()
				20: updater.press()
				21,22,23: play.start(["taxi","delivery","race"][i-21])
				24: note("Weather   •   "+life.cycle())
				25:
					life.live=not life.live
					if life.live:
						life.ask_live()
						note("Getting the real weather here")
					else:
						life.mode="Auto"
						note("Live weather off")
				26: play.tune(play.station+1)
				27: play.toggle_drone()
				29: bring_vic()
				30: open_sound()
				31: note("Graphics   •   "+gfx.cycle())
				32: note("Blood   •   "+gore.cycle())
				28:
					if play.job!="": play.cancel("Job stopped")
				18,19:
					db=clampf(db+(-3 if i==18 else 3),-30,6)
					ping(true)
func open_sound(): show_page("sound")
func fullscreen():
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
func undo():
	if builds.size():
		net.unbuilt(builds.back())
		builds.pop_back()[0].queue_free()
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
	pending_landing=false
	map_notice=""
	if room!=null: leave_room()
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
	var code=Keys.of(e)
	var shift=e is InputEventWithModifiers and e.shift_pressed
	if Keys.hit(code,["menu"])=="screen": fullscreen()
	if page!="":
		if menus.input(e) or edit.has_focus() and e is InputEventKey: 
			if not edit.has_focus() or not e is InputEventKey or code==KEY_ESCAPE: get_viewport().set_input_as_handled()
			return
		if page=="sound":
			mixer.input(e)
			get_viewport().set_input_as_handled()
			return
		if page!="grid": return
		# Lists: weapons, places, the inventory and the character.
		if tab==3 and e is InputEventMouseButton and (dragging>=0 or e.position.y>=174):
			pack_click(e)
			return
		var what=Keys.hit(code,["page"])
		if what=="flip_on": flip(1)
		elif what=="flip_back": flip(-1)
		elif what in ["tap","tap2"]:
			var p=e.position
			if p.y<120: return
			if tab==7: avatar.click(p)
			elif p.y<174:
				var x=42.
				for j in filters[tab].size():
					var w=menus.wide(filters[tab][j],15)+24.
					if p.x>=x and p.x<x+w:
						category=j
						refresh(edit.text)
					x+=w+5.
			elif p.y>=618:
				if p.x>1110: flip(1)
				elif p.x>985: flip(-1)
			elif cell(p)>=0: choose(filtered[cell(p)],what=="tap2")
		return
	if e is InputEventMouseMotion and play.drone:
		play.drone_look.x-=e.relative.x*.0025
		play.drone_look.y=clampf(play.drone_look.y-e.relative.y*.0025,-1.5,1.5)
		return
	if e is InputEventMouseMotion:
		if ride>=0: look-=e.relative.x*.0025
		else: yaw-=e.relative.x*.0025
		pitch=clampf(pitch-e.relative.y*.0025,-1.32,1.32)
	if code==0: return
	var groups=[mode_now(),"any","menu"]
	if ride<0: groups=["fly","any","menu"] if flying.on else (["gun","foot","any","menu"] if gun>=0 else ["foot","gun","any","menu"])
	var act=Keys.hit(code,groups,shift)
	if play.drone and act not in ["drone","photo","hud","weather","radio","pause"]: return
	if play.chute>0 and act in ["use","skate","place","runway","job","travel","vehicles","inventory","weapons"]: return
	var hands=ride<0 and not skateboard and play.chute==0 and aboard==null
	var free=hands and gun<0
	if ride<0 and code==KEY_SPACE and aboard==null and play.chute==0 and not play.drone: flying.tap()
	match act:
		"craft": if free: mine.craft()
		"place": if free: edit_block(2)
		"remove": if free: edit_block(1)
		"pick": if free: edit_block(3)
		"slot": if hands: pack_select(code-KEY_1)
		"slot_back","slot_next": if hands: pack_select(posmod(active_slot+(-1 if act=="slot_back" else 1),9))
		"faster","slower": flying.gear(1 if act=="faster" else -1)
		"up","down":
			if code<0 and ride>=0 and types[ride]==2: rotor_lift=1.0 if act=="up" else -1.0
		"climb","sink":
			set_wheel_pitch(1.0 if act=="climb" else -1.0)
			get_viewport().set_input_as_handled()
		"speakers": cycle_sound()
		"recover": recover()
		"runway": runway_reset()
		"lights":
			var v=vic_car()
			if my_vic()!=null: my_vic().lights()
			elif ride<0 and v!=null and v.position.distance_to(pos)<9.: v.get_meta("vic").lights()
		"level":
			wheel_mode=false
			wheel_angle=0
			level=not level
		"siren": if my_vic()!=null: my_vic().wail()
		"undo": undo()
		"vehicles","inventory","travel","weapons","map","controls","audio","pause": menus.open(act,false)
		"use": interact()
		"command": warps.open_line()
		"camera":
			third=not third
			if ride<0: avatar.walk_third=third
		"job": play.menu_job()
		"weather": note("Weather   •   "+life.cycle())
		"radio": play.tune(play.station+1)
		"horn":
			play.honk()
			net.horn()
		"beams":
			beams_mode=(beams_mode+1)%3
			note("Headlights   •   "+["Automatic","On","Off"][beams_mode])
		"drone": play.toggle_drone()
		"hud": hidden_ui=not hidden_ui
		"photo": snapshot()
		"holster":
			equip(-1)
			building=false
		"centre","reload":
			look=0
			pitch=0
			if gun>=0 and ride<0: arms.reload()
		"skate":
			skateboard=not skateboard
			equip(-1)
			speed=0
		"flap": flap=not flap
func glyph(x,y,row):
	# A small pin for a place on the Travel page.
	ui.draw_circle(Vector2(x,y-6),14,Color(lime))
	ui.draw_circle(Vector2(x,y-6),6,Color(dark))
	box(x-2,y+5,4,14,lime)
func grid():
	menus.veil(.86)
	var said1={2:"Click one to carry it",3:"Click one to hold it, or drag it to a numbered quick slot",4:"Click a place to go there",7:""}.get(tab,"")
	if tab==4 and map_notice!="": said1=map_notice
	menus.head(labels[tab],said1)
	if tab==7:
		avatar.draw()
		menus.foot([["Esc","Back"]])
		return
	var x0=42.
	for j in filters[tab].size():
		var w=menus.wide(filters[tab][j],15)+24.
		var on=category==j
		box(x0,130,w,30,lime if on else "20282ee0",4)
		menus.text(x0+12,151,filters[tab][j],15,dark if on else "eef2f3",menus.heavy if on else null)
		x0+=w+5.
	if tab==3:
		draw_pack()
		return
	var over=cell(ui.get_local_mouse_position())
	for j in mini(20,filtered.size()-offset):
		var row=filtered[offset+j]
		var x=42+j%5*240
		var y=174+int(j/5)*108
		box(x,y,230,98,"3b474fee" if over==offset+j else "1b2228dd",6)
		if over==offset+j: box(x,y+8,3,82,lime,1)
		if tab==2: ui.draw_texture_rect_region(studio.get_texture(),Rect2(x+11,y+2,208,67),Rect2(j%5*216,int(j/5)*150,216,150))
		else: glyph(x+115,y+35,row)
		var txt=row[0]
		if txt.length()>26: txt=txt.left(24)+"…"
		menus.text(x+14,y+85,txt,15,"eef2f3")
	if over>=0 and tab==2: menus.text(43,640,filtered[over][0]+"   •   %d rounds   •   %d a minute"%[capacity(filtered[over][1]),60/rate(filtered[over][1])],16)
	if tab==4 and pin!="": menus.text(43,640,"Pinned: "+pin.left(60),16)
	pager(20)
	menus.foot([["Esc","Back"],["Left click","Go there"],["Right click","Pin it"]] if tab==4 else [["Esc","Back"],["Left click","Carry it"]])
func pager(count):
	if filtered.size()<=count: return
	menus.text(960,652,"%d of %d"%[int(offset/count)+1,maxi(1,ceili(filtered.size()/float(count)))],15,menus.MUTED,null,true)
	for j in 2: menus.button(Rect2(985+125*j,630,115,36),["Previous","Next"][j])
func draw_ui():
	play.mini.visible=page=="" and not hidden_ui and not play.drone and room==null
	if play.mini.visible: play.mini.queue_redraw()
	menus.mouse=ui.get_local_mouse_position()
	if menus.draw(): return
	match page:
		"grid": grid()
		"sound": mixer.draw()
		"map": map_ui()
		"credits": credits()
	if page!="": return
	if map_notice!="":
		box(350,86,580,43,"0b1014d8",7)
		label(370,114,map_notice,16,white)
	if gfx.counter: menus.text(1258,704,"%d fps"%Engine.get_frames_per_second(),14,"eef2f3",null,true)
	if hidden_ui: return
	label(13,712,"OpenFreeMap   © OpenMapTiles   © OpenStreetMap contributors",11,"fffdf4b0")
	if play.drone: return
	if hurt_flash>0.: ui.draw_rect(Rect2(-400,-400,2080,1520),Color(.55,.02,.01,hurt_flash*.38))
	arms.draw(ui)
	mine.draw(ui)
	play.draw_hud()
	net.hud()
	var ask=hint_now()
	if ride<0 and not skateboard and play.chute==0 and aboard==null: draw_bar()
	if ride<0 and flying.on: flying.draw(ui)
	if ask.size(): menus.prompt(ask[0],ask[1])
	if ttl>0 and message!="" and message.length()<114:
		var w1=ThemeDB.fallback_font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		box(622-w1/2,29,w1+36,40,"0b1014d8",8)
		label(640-w1/2,55,message,16,"f0f3f6")
	play.draw_intro()
func hint_now():
	# One short prompt, and only when there is something to do right here.
	if play.chute==1: return [Keys.cap("foot","jump"),"Open parachute"]
	if play.chute>1: return []
	if aboard!=null: return [Keys.cap("foot","use"),"Get off"] if aboard.v<1. else []
	if ride>=0:
		if types[ride]==1 and on_ground and absf(speed)<1.: return [Keys.cap("plane","ahead"),"Hold to take off"]
		return []
	if gun>=0 or skateboard: return []
	var what=action()
	return [] if what=="" else [Keys.cap("foot","use"),what.capitalize()]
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
var crash_wait=0.0
var flight_time=0.0
const airport_id=Vector2i(4778,6197)
func nearest_strip(_p):
	var pt=relative(airport_id)+Vector3(.094,0,.723)*side
	pt.y=land_y(pt)
	return pt
func clear_runway():
	# Aircraft left at the start of the runway are moved to a parking row beside it.
	var strip=nearest_strip(pos)
	var way=Vector3(-sin(-.843),0,-cos(-.843))
	var out=Vector3(-way.z,0,way.x)
	var row=0.
	var taken=[]
	for i in cars.size():
		if types[i]==0 or i==ride: continue
		if cars[i].position.distance_to(strip)<48.: taken.append(i)
	for i in taken:
		var size=16.*cars[i].scale.x
		var free=false
		while not free and row<900.:
			row+=size*.5
			var p=strip+out*(30.+size*.5)+way*row
			p.y=land_y(p)
			free=true
			for j in cars.size():
				if j!=i and types[j]>0 and cars[j].position.distance_to(p)<size*.5+8.*cars[j].scale.x: free=false
			if free:
				cars[i].position=p
				cars[i].rotation=Vector3(0,-.843+PI*.5,0)
			row+=size*.5
func airport_trip():
	pending_landing=false
	map_notice=""
	if room!=null: leave_room()
	rebase(airport_id)
	load_local(airport_id)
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
	on_ground=pos.y<=land_y(pos)+.5
	flight_time=0
	trim_speed=24.0 if cars[ride].get_meta("top",82)<110 else 34.0
	if cars[ride].scale.x>2: trim_speed=40.0
func runway_reset():
	if room!=null: leave_room()
	airport_trip()
	var spot=nearest_strip(pos)
	if ride<0 or types[ride]!=1:
		ride=starter_plane
	pos=spot
	clear_runway()
	yaw=-.843
	look=0
	pitch=0
	third=true
	speed=0
	vy=0
	skateboard=false
	cars[ride].rotation=Vector3(0,yaw,0)
	cars[ride].position=pos
	reset_flight()
	note("Hold "+Keys.cap("plane","ahead")+" to take off")
func mode_now():
	# Which set of controls works right now.
	if ride>=0: return ["car","plane","heli"][types[ride]]
	return "fly" if flying.on else "foot"
func fly(dt):
	if flight_id!=ride: reset_flight()
	var elevator=clampf(Keys.axis("plane","up","down"),-1,1)
	var bank=Keys.axis("plane","left","right")
	var rudder=clampf(Keys.axis("plane","yaw_left","yaw_right"),-1,1)
	if elevator or bank or rudder: level=false
	if elevator!=0:
		wheel_mode=false
		wheel_angle=0
		auto_launch=elevator>0
	var count=maxi(1,ceili(dt*120))
	for j in count:
		air_step(dt/count,elevator,bank,rudder,Keys.axis("plane","ahead","back"),Keys.held("plane","jump"))
		if crash_wait>0:
			runway_reset()
			note("Back at the airstrip   /   "+("Hard landing" if crash_wait==1 else "Obstacle or map edge"))
			crash_wait=0
			break
	cars[ride].position=pos
	var scale_factor=cars[ride].scale
	cars[ride].basis=attitude.scaled_local(scale_factor)
	spin_props(dt)
func spin_props(dt):
	# Idles on the ground, blurs into a disc at power.
	var n=cars[ride]
	rotors[ride].rotation.z+=dt*(7.+throttle*38.)
	for p in n.get_meta("props",[]): p.rotation.z=rotors[ride].rotation.z
	for p in n.get_meta("discs",[]): p.visible=throttle>.12
var seen_inside=null
func driver_view():
	var n=cars[ride] if ride>=0 and types[ride]==0 and cars[ride].has_meta("real") else null
	if seen_inside!=null and is_instance_valid(seen_inside) and seen_inside!=n: Kit.look(self,seen_inside,false)
	seen_inside=n
	if n!=null: Kit.look(self,n,not third and not play.drone and page!="photo")
func pilot_view():
	# From the pilot's seat the cabin walls give way to the instrument panel.
	for i in cars.size():
		if cars[i].has_meta("outer"):
			Kit.air_look(cars[i],i==ride and not third and not play.drone and page!="photo")
			continue
		if types[i]!=1 or not cars[i].has_meta("plane"): continue
		var parts1=cars[i].get_meta("plane")
		var inside1=i==ride and not third and not play.drone and page!="photo"
		parts1.skin.visible=not inside1 or cars[i].get_meta("cabin",false)
		parts1.dash.visible=inside1 and not cars[i].get_meta("cabin",false)
func air_start():
	# Anywhere else on Earth there may be no runway near: begin in the air, level and trimmed.
	pos.y=land_y(pos)+420.
	reset_flight()
	on_ground=false
	auto_launch=false
	level=true
	throttle=.7
	air_velocity=forward()*maxf(trim_speed*1.9,cars[ride].get_meta("top",82)*.72)
	speed=air_velocity.length()
	cars[ride].position=pos
	note("You are flying")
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
		if not Keys.held("plane","free"):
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
	if not on_ground and not stalled:
		# Fast aircraft would need kilometres to turn; carry the whole flight path round with the bank.
		var swing=sin(roll)*(.30 if heavy else .12)*h
		attitude=(Basis(Vector3.UP,swing)*attitude).orthonormalized()
		air_velocity=air_velocity.rotated(Vector3.UP,swing)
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
	if on_ground: pos.y=land_y(pos)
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
	if pos.y>15000: air_velocity.y=minf(0,air_velocity.y)
	
	if pos.y<land_y(pos)-.2: crash_wait=2
	if pos.y<land_y(pos)+1100:
		var span=5.25*cars[ride].scale.x
		var tall1=cars[ride].scale.y
		if blocked(pos) or blocked(pos+nose*1.7*cars[ride].scale.z+up*.6*tall1) or blocked(pos-nose*4.8*cars[ride].scale.z+up*tall1) or blocked(pos+right*span+up*1.75*tall1) or blocked(pos-right*span+up*1.75*tall1): crash_wait=2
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
var rotor_velocity=Vector3.ZERO
var rotor_id=-1
var rotor_lift=0.0
var tilt=0.0
var bank_angle=0.0
var spin=0.0
func support(p):
	var base=ground(p)
	if room==null: base=maxf(base,road_y(p,p.y+(.6 if ride<0 else 1.4)))
	var home1=indoors.floor_at(p) if room==null and ride<0 else null
	if home1!=null and home1>-9000.: base=home1
	elif mine!=null and room==null and base<=land_y(p)+.6: base=mine.base(p,base)
	if home1==null and room==null and ride<0: base=maxf(base,indoors.step_at(p))
	for b in builds:
		var d=p-b[0].position
		if d.y>=.98 and absf(d.x)<.76 and absf(d.z)<.76: base=maxf(base,b[0].position.y+1)
	if absf(p.x-york.x)<410 and absf(p.z-york.z)<410:
		for w in york_lots:
			if w[2]>base and w[2]<=p.y+.21 and w[0].has_point(Vector2(p.x,p.z)) and Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),w[3]) and not (mine!=null and mine.gone(p,w[2])): base=w[2]
	if room==null and home1==null:
		for w in nearby_shapes(p):
			var top=w[2]
			if w.size()>5 and w[5]!=null: top=roof_top(w,Vector2(p.x,p.z))
			if top<=p.y+(.18 if top==w[2] else .68) and top>base and w[0].grow(.1).has_point(Vector2(p.x,p.z)) and york_distance(Vector2(p.x,p.z),w)<.1 and not (mine!=null and mine.gone(p,top)): base=top
	return base
func body_hits(p):
	if blocked(p) or life.hits_train(p+Vector3.UP): return true
	# A trunk or post that already touches the player never traps them.
	var solid1=ride<0 or types[ride]==0
	if solid1 and thin_hit(p,.3 if ride<0 else .8) and not thin_hit(pos,.3 if ride<0 else .8): return true
	if ride<0: return false
	var n=cars[ride]
	var f=forward()
	var tail=9 if n.get_meta("long",false) else 2
	if solid1 and thin_hit(p+f*1.75,.7) and not thin_hit(pos+f*1.75,.7): return true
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
		rotor_safe=pos
		rotor_velocity=Vector3.ZERO
		tilt=0
		bank_angle=0
		spin=0
	var n=cars[ride]
	var ahead=Keys.axis("heli","ahead","back")
	var steer=Keys.axis("heli","left","right")
	var side=Keys.axis("heli","yaw_right","yaw_left")
	var lift=Keys.axis("heli","up","down")
	if abs(rotor_lift)>.001: lift=clampf(lift+rotor_lift*2,-1,1)
	rotor_lift=move_toward(rotor_lift,0,dt*1.15)
	var hover=Keys.held("heli","jump")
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
		next.y=minf(15000,next.y)
		if rotor_hits(next):
			for axis in [1,0,2]:
				var slide=pos
				slide[axis]=next[axis]
				if not rotor_hits(slide): pos=slide
				else: rotor_velocity[axis]=0
		else: pos=next
	if rotor_hits(pos):
		unstick_rotor()
	elif not rotor_hits(pos+rotor_velocity.normalized()*.9):
		rotor_safe=pos
	speed=rotor_velocity.length()
	n.position=pos
	rotors[ride].rotation.y+=dt*(29+speed*.05)
	if n.has_meta("rotor2"): n.get_meta("rotor2").rotation.y-=dt*31
	if n.has_meta("tail_rotor"): n.get_meta("tail_rotor").rotation.x+=dt*43
	for p in n.get_meta("discs",[]): p.visible=true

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
	if kind in ["dolphin","cod","salmon","fish","pufferfish","tropical fish","squid","glow squid","axolotl","tadpole","spikefish","turtle"]:
		var skin={"dolphin":"6dacc5","salmon":"dc7356","axolotl":"f7b1ad","turtle":"72ad5a"}.get(kind,c)
		shape(Vector3(0,.44,0),Vector3(1.45,.59,.65),skin,n,1)
		shape(Vector3(-.71,.4,0),Vector3(.43,.14,.73),skin,n,1)
		shape(Vector3(.62,.4,0),Vector3(.53,.22,.36),skin,n,1)
		for f in [-1,1]:
			shape(Vector3(.48,.5,f*.23),Vector3(.081,.082,.084),dark,n,1)
			shape(Vector3(.12,.38,.38*f),Vector3(.28,.12,.53),skin,n,1)
		return
	if kind in ["bee","bat","chicken","parrot","helper sprite","nightwing","imp","gloam dragon"]:
		var skin={"bee":gold,"chicken":white,"bat":dark,"helper sprite":"74e6ec"}.get(kind,c)
		shape(Vector3(0,.65,0),Vector3(.98,.68,.71),skin,n,1)
		for f in [-1,1]:
			shape(Vector3(.37,.73,.16*f),Vector3(.11,.12,.13),dark,n,1)
			shape(Vector3(0,.96,.48*f),Vector3(.63,.119,.88),white,n,1,Vector3(-f*.53,0,0))
			if kind=="bee": shape(Vector3(f*.16,.65,0),Vector3(.11,.69,.72),dark,n,1)
			if kind=="chicken": shape(Vector3(.13,.2,f*.17),Vector3(.07,.42,.07),gold,n)
		return
	if "spider" in kind or kind in ["silverfish","gloamtick","crab"]:
		shape(Vector3(0,.32,0),Vector3(.68,.52,.89),dark,n,1)
		for f in [-1,1]:
			for j in 4: shape(Vector3(.43*f,.24,-.42+j*.28),Vector3(.79,.103,.12),c,n,0,Vector3(0,.35*f,-.45*f))
			shape(Vector3(.13*f,.4,-.4),Vector3(.09,.09,.11),red,n,1)
		return
	if kind in ["settler","player","witch","zombie","skeleton","duner","fizzler","marauder","gloamwalker","iron colossus","axeman","flamekin","sunken","conjurer","rimebone","snow colossus"]:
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
		if i>=GUN:
			var size1=gun_length(i-GUN)
			gun_body(item,i-GUN)
			item.position=Vector3(0,.045,(size1-(0 if int((i-GUN)/50) in [0,5,8] else .24))*.5)
			root.rotation=Vector3(.15,-1.21,.07)
			root.scale=Vector3.ONE*minf(3.4,1.75/(size1+.24))
			continue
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
		root.rotation=Vector3(.36,2.6,0) if i<6 else Vector3(-.36,2.6,0)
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
# Guns share the nine quick slots with everything else. In a slot, a gun is GUN plus its number.
const GUN=100000
func pack_select(slot):
	active_slot=slot
	var i=quick[slot]
	building=i<GUN
	if building: selection=i
	equip(-1 if building else i-GUN)
	close()
func carry(i):
	# Puts a gun in the bar. It never pushes out another gun while there is any other slot to use.
	var slot=quick.find(GUN+i)
	if slot<0:
		slot=active_slot
		for k in 9:
			if quick[(active_slot+k)%9]<GUN:
				slot=(active_slot+k)%9
				break
		quick[slot]=GUN+i
	active_slot=slot
	building=false
	equip(i)
	bar_icons()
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
				recent(idx)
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
	if i>=GUN:
		label(899,212,"WEAPON",15,lime,true)
		ui.draw_texture_rect_region(studio.get_texture(),Rect2(935,211,224,224),Rect2(j%9*120,int(j/9)*120,120,120))
		label(899,455,gun_name(i-GUN).left(28),18,white,true)
		menus.text(899,515,"Click to hold it",15,"c3ccd0")
		menus.text(899,543,"Drag it to another quick slot",15,"c3ccd0")
	elif i>=0:
		var row=entries[3][i]
		label(899,212,row[2].to_upper()+"     /     "+str(i+1),15,lime,true)
		ui.draw_texture_rect_region(studio.get_texture(),Rect2(935,211,224,224),Rect2(j%9*120,int(j/9)*120,120,120))
		label(899,455,row[0].left(28),18,white,true)
		if row[0].length()>28: label(899,477,row[0].substr(28,29),16,white)
		menus.text(899,515,"Click to hold it",15,"c3ccd0")
		menus.text(899,543,"Drag it to a numbered quick slot",15,"c3ccd0")
		menus.text(899,571,"Right click fills the next slot",15,"c3ccd0")
	menus.text(850,652,"Page %d of %d"%[int(offset/36)+1,maxi(1,ceili(filtered.size()/36.0))],15,menus.MUTED,null,true)
	for k in 2: menus.button(Rect2(953+k*143,632,134,38),["Previous","Next"][k])
	menus.foot([["Esc","Close"],["I","Close"],["1 – 9","Quick slots"],["Wheel","More items"]])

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
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://sky.gdshader")
	var puff=NoiseTexture3D.new()
	puff.width=64
	puff.height=64
	puff.depth=64
	puff.seamless=true
	puff.noise=FastNoiseLite.new()
	puff.noise.noise_type=FastNoiseLite.TYPE_PERLIN
	puff.noise.frequency=.055
	puff.noise.fractal_octaves=4
	puff.noise.seed=2028
	mat.set_shader_parameter("puff",puff)
	return mat

func york_ground(x,z):
	var q=york+Vector3(x,0,z)
	q.y=land_y(q)
	return q
func york_distance(q,w):
	if Geometry2D.is_point_in_polygon(q,w[3]): return 0.0
	var best=INF
	for k in w[3].size():
		best=minf(best,q.distance_to(Geometry2D.get_closest_point_to_segment(q,w[3][k-1],w[3][k])))
	return best
func york_hit(p,radius):
	var q=Vector2(p.x,p.z)
	for w in york_lots:
		if p.y<w[2] and p.y+1.7>w[1] and w[0].grow(radius).has_point(q) and york_distance(q,w)<=radius: return true
	return false
const york_facing_guess=.915
func lobby(poly,roof,high,h,way):
	var axis=Vector2(1,0)
	var best=0.
	for i in poly.size():
		var e=poly[i]-poly[i-1]
		if e.length()>best:
			best=e.length()
			axis=e.normalized()
	var across=axis.orthogonal()
	var lo=Vector2.INF
	var hi=-Vector2.INF
	for p in poly:
		var q=Vector2(p.dot(axis),p.dot(across))
		lo=lo.min(q)
		hi=hi.max(q)
	var half=(hi-lo)*.5
	var centre=axis*(lo.x+hi.x)*.5+across*(lo.y+hi.y)*.5
	if half.y>half.x:
		var t=axis
		axis=across
		across=-t
		half=Vector2(half.y,half.x)
	var turn=Basis(Vector3.UP,.915)
	var o=way+turn*Vector3(.83,0,0)
	var wall=0
	var gap=INF
	var at1=Vector2.ZERO
	for i in poly.size():
		var q=Geometry2D.get_closest_point_to_segment(Vector2(o.x,o.z),poly[i-1],poly[i])
		if q.distance_to(Vector2(o.x,o.z))<gap:
			gap=q.distance_to(Vector2(o.x,o.z))
			wall=i
			at1=q
	var out=(poly[wall]-poly[wall-1]).normalized().orthogonal()
	if out.dot(Vector2(turn.z.x,turn.z.z))<0: out=-out
	return {"poly":poly,"mid":centre,"area":half.x*half.y*4.,"roof":roof,"h":h,"floors":12,"rows":12,"axis":axis,"across":across,"centre":centre,"half":half,"rise":0.,"r":.1,"front":wall,"reverse":Geometry2D.is_polygon_clockwise(poly),
		"high":high,"shed":false,"ridged":false,"cellw":3.3,"brick":true,"lip":0.,"tone":.9,"seed":100,"storey":3.04,"drop":.35,"use":["flats","100 York"],"shop":false,"entry":[at1,out,high+.02,"plain",wall],"step_to":way.y+.273,"glass":[poly[wall-1].distance_to(Vector2(way.x,way.z))-3.05,poly[wall-1].distance_to(Vector2(way.x,way.z))+3.05]}
func york_town():
	var walls_st=SurfaceTool.new()
	walls_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://brick.gdshader")
	mat.set_shader_parameter("brick",tiles[2])
	mat.set_shader_parameter("relief",reliefs[2])
	var top_st=SurfaceTool.new()
	top_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cap=StandardMaterial3D.new()
	cap.albedo_color=Color("555557")
	var n=0
	var glows=[]
	for data in geo.lots:
		if data[0]!=37: continue
		var poly=PackedVector2Array()
		var low=INF
		var high=-INF
		var h=data[0]
		for j in range(0,data[1].size(),2):
			var p=york_ground(data[1][j],data[1][j+1])
			low=minf(low,p.y-.6)
			high=maxf(high,p.y)
			poly.append(Vector2(p.x,p.z))
		var bounds=Rect2(poly[0],Vector2.ZERO)
		for v in poly: bounds=bounds.expand(v)
		var roof=high+h
		var home=h==37
		var peak=2.4 if not home and bounds.size.length()<31 else 0.0
		york_lots.append([bounds,low,roof+peak,poly])
		var way=york_ground(8.34,4.55)
		var info={}
		if home:
			# The same record as every other building, so its rooms, walls and floors work alike.
			info=lobby(poly,roof,high,h,way)
			york_lots[-1].append_array([origin_id,null,info])
		var tint=Color("cda9a4") if home else Color(["ffefdc","cfb8ab","ecdac7","bbafa4","e0c4ae"][n%5])
		n+=1
		for j in poly.size():
			var a=poly[j-1]
			var b=poly[j]
			var d=(b-a).normalized()
			var f=Vector2(-d.y,d.x)
			if Geometry2D.is_point_in_polygon((a+b)*.5+f*.05,poly): f=-f
			var out=Vector3(f.x,0,f.y)
			var angle=atan2(f.x,f.y)
			var width=a.distance_to(b)
			var count=int(width/(3.3 if home else 4.45))
			# The wall is left open where there are windows and the front door.
			var cols=[0.]
			for k in count: cols.append_array([(k+.5)*width/count-.84,(k+.5)*width/count+.84])
			cols.append(width)
			var piece=func(x0,x1,y0,y1):
				if x1-x0<.01 or y1-y0<.01: return
				for uv in [Vector2(x0,y0),Vector2(x1,y0),Vector2(x1,y1),Vector2(x1,y1),Vector2(x0,y1),Vector2(x0,y0)]:
					walls_st.set_color(tint)
					walls_st.set_normal(out)
					walls_st.set_uv(uv*.31)
					walls_st.add_vertex(Vector3(a.x+d.x*uv.x,low+uv.y,a.y+d.y*uv.x))
			var door_at=a.distance_to(info.entry[0]) if home and info.entry[4]==j else -99.
			for k in cols.size()-1:
				var glazed=k%2==1
				var y0=0.
				for floor_id in range(int(h/3.06)-1,-1,-1):
					var v=roof-1.87-floor_id*3.04-low
					var lowest=floor_id==int(h/3.06)-1
					if lowest and door_at>-9. and absf((cols[k]+cols[k+1])*.5-door_at)<6.:
						# Entrance hall: open behind its glass front.
						var g0=info.glass[0]
						var g1=info.glass[1]
						piece.call(cols[k],minf(cols[k+1],g0),0.,info.entry[2]-low+2.16)
						piece.call(maxf(cols[k],g1),cols[k+1],0.,info.entry[2]-low+2.16)
						piece.call(maxf(cols[k],g0),minf(cols[k+1],g1),0.,info.entry[2]-low)
						y0=info.entry[2]-low+2.16
						continue
					if not glazed: continue
					piece.call(cols[k],cols[k+1],y0,v-.80)
					y0=v+.80
				piece.call(cols[k],cols[k+1],y0,roof-low)
			var rows=int(h/3.06)
			var rot=Vector3(0,angle,0)
			for k in count:
				var p=a.lerp(b,(k+.5)/count)
				for floor_id in rows:
					var v=Vector3(p.x,roof-1.87-floor_id*3.04,p.y)
					if home and j==12 and floor_id==rows-1 and absf(v.x-8)<4: continue
					if home and door_at>-9. and floor_id==rows-1 and absf(a.distance_to(Vector2(v.x,v.z))-door_at)<6.: continue
					if home:
						var side1=Vector3(d.x,0,d.y)
						for f1 in [-1,1]:
							shape(v+out*.034+side1*f1*.88,Vector3(.10,1.78,.13),"e4e0d6",null,0,rot)
							shape(v+out*.034+Vector3.UP*f1*.845,Vector3(1.86,.09,.13),"e4e0d6",null,0,rot)
					else: shape(v+out*.034,Vector3(1.86,1.78,.09),"e4e0d6",null,0,rot)
					shape(v+out*.093,Vector3(1.68,1.59,.065),["304854","3d5358","536470","293e4c","5e717b"][(floor_id*7+k*k+n+j)%5],null,0,rot)
					shape(v+out*.139,Vector3(.074,1.69,.075),white,null,0,rot)
					if home and (floor_id*7+k*13+n*5+j*11+k*k)%17<7: glows.append(Transform3D(Basis(Vector3.UP,angle),v+out*.1275))
					if home:
						shape(v+out*.14+Vector3(0,.39,0),Vector3(1.74,.07,.055),white,null,0,rot)
						shape(v+out*.11-Vector3(0,.86,0),Vector3(1.98,.105,.35),"b7b4ae",null,0,rot)
						# Concrete lintel, and here and there somebody's air conditioner under the sill.
						shape(v+out*.045+Vector3(0,.99,0),Vector3(2.16,.19,.12),"a9a39a",null,0,rot)
						if (floor_id*5+k*11+j*3)%7<2:
							shape(v+out*.17-Vector3(0,1.17,0),Vector3(.72,.44,.36),"c9c7bf",null,0,rot)
							shape(v+out*.355-Vector3(0,1.17,0),Vector3(.60,.33,.02),"4a4d4f",null,0,rot)
							for g in 4: shape(v+out*.368-Vector3(0,1.05+g*.08,0),Vector3(.60,.018,.02),"9b9d9b",null,0,rot)
			if home and width>1.2:
				var middle=(a+b)*.5
				var run=Vector3(width+.16,0,0)
				var at1=func(y): return Vector3(middle.x,y,middle.y)
				# Stone base, a band above the ground floor, the roof edge with its coping, and downpipes.
				shape(at1.call((high+.83+low)*.5)+out*.05,Vector3(width+.12,high+.83-low,.12),"8f8a82",null,0,rot)
				shape(at1.call(high+.86)+out*.07,Vector3(width+.16,.07,.17),"b4afa6",null,0,rot)
				shape(at1.call(roof-.42)+out*.05,Vector3(width+.12,.16,.12),"a9a39a",null,0,rot)
				shape(at1.call(roof+.42),Vector3(width+.10,.92,.30),"8a4b3c",null,0,rot)
				shape(at1.call(roof+.92),Vector3(width+.26,.12,.46),"bcb7ad",null,0,rot)
				if width>9.:
					for e in [.5/count,1.-.5/count] if count>2 else []:
						var q=a.lerp(b,e+(1. if e<.5 else -1.)*.5/count)
						shape(Vector3(q.x,(roof+high)*.5,q.y)+out*.12,Vector3(.11,roof-high,.11),"6f5148",null,2,rot)
						for g in int(h/6.): shape(Vector3(q.x,high+3.+g*6.,q.y)+out*.09,Vector3(.19,.06,.17),"5e453d",null,0,rot)
						shape(Vector3(q.x,roof-.62,q.y)+out*.16,Vector3(.32,.34,.26),"6f5148",null,0,rot)
			if peak>0:
				for point in [a,b,bounds.get_center()]:
					top_st.add_vertex(Vector3(point.x,roof+(peak if point==bounds.get_center() else 0.),point.y))
		if home:
			# On the roof: lift house, tanks, vents and an aerial.
			var spots=[]
			for i in 60:
				var q=bounds.position+Vector2(fmod(i*.618,1.),fmod(i*.755,1.))*bounds.size
				if york_distance(q,[bounds,low,roof,poly])>0. or poly.size()<3: continue
				var clear=true
				for k in poly.size(): clear=clear and q.distance_to(Geometry2D.get_closest_point_to_segment(q,poly[k-1],poly[k]))>4.2
				if clear and spots.all(func(s): return s.distance_to(q)>7.): spots.append(q)
			for i in mini(9,spots.size()):
				var q=Vector3(spots[i].x,roof,spots[i].y)
				var r1=Vector3(0,york_facing_guess,0)
				if i%3==0:
					shape(q+Vector3.UP*1.6,Vector3(4.6,3.2,3.6),"8a4b3c",null,0,r1)
					shape(q+Vector3.UP*3.27,Vector3(4.9,.16,3.9),"bcb7ad",null,0,r1)
				elif i%3==1:
					shape(q+Vector3.UP*.75,Vector3(2.4,1.3,1.5),"aeb1b0",null,0,r1)
					for g in 5: shape(q+Vector3(0,.38+g*.18,0),Vector3(2.46,.03,1.56),"6d7173",null,0,r1)
				else:
					shape(q+Vector3.UP*.5,Vector3(.5,1.,.5),"999c9a",null,2)
					shape(q+Vector3.UP*1.06,Vector3(.8,.14,.8),"7d8180",null,2)
					shape(q+Vector3(1.4,2.2,0),Vector3(.05,4.4,.05),"8d9091",null,2)
		for index in Geometry2D.triangulate_polygon(poly):
			top_st.set_normal(Vector3.UP)
			top_st.add_vertex(Vector3(poly[index].x,roof,poly[index].y))
	for st in [walls_st,top_st]:
		var ins=MeshInstance3D.new()
		ins.mesh=st.commit()
		ins.material_override=mat if st==walls_st else cap
		add_child(ins)
	# Somebody is home behind these windows after dark.
	var many=MultiMesh.new()
	many.transform_format=MultiMesh.TRANSFORM_3D
	many.use_custom_data=true
	many.mesh=QuadMesh.new()
	many.mesh.size=Vector2(1.66,1.57)
	many.instance_count=glows.size()
	for i in glows.size():
		many.set_instance_transform(i,glows[i])
		many.set_instance_custom_data(i,Color(fmod(i*.618,1.),fmod(i*.377,1.),0,0))
	var lit=MultiMeshInstance3D.new()
	lit.multimesh=many
	lit.material_override=ShaderMaterial.new()
	lit.material_override.shader=load("res://lit_window.gdshader")
	lit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lit)
	var a=.915
	var rot=Vector3(0,a,0)
	var b=Basis(Vector3.UP,a)
	var door=york_ground(8.34,4.55)
	# The glass front, with the right-hand door left as an opening.
	shape(door+b*Vector3(-1.47,1.64,.20),Vector3(3.46,3.36,.40),"293e4c",null,0,rot)
	shape(door+b*Vector3(2.30,1.64,.20),Vector3(1.80,3.36,.40),"293e4c",null,0,rot)
	shape(door+b*Vector3(.83,3.15,.20),Vector3(1.14,.34,.40),"293e4c",null,0,rot)
	var hall=york_lots.filter(func(w): return w.size()>6)[0][6].entry[2]-door.y
	for i in 3: shape(door+b*Vector3(.83,(.27+hall)*.5-i*.07,.35+.35*(i+1)),Vector3(2.2,hall-.27-i*.16+.1,.7),"b4afa6",null,0,rot)
	# Frame, transom, kick plates and push bars of the glass doors, a mat, an intercom.
	for y in [.05,2.46,3.22]: shape(door+b*Vector3(0,y,.47),Vector3(6.4,.10,.13),"a9acab",null,0,rot)
	for f in [-1]:
		shape(door+b*Vector3(f*.82,.24,.46),Vector3(1.42,.28,.05),"8d9091",null,0,rot)
		shape(door+b*Vector3(f*.82,1.05,.56),Vector3(1.20,.05,.05),"999c9a",null,0,rot)
	for f in [-1,1]:
		shape(door+b*Vector3(f*2.63,.09,3.62),Vector3(.44,.20,.44),"7d8180",null,2)
		shape(door+b*Vector3(f*2.63,3.02,3.62),Vector3(.34,.14,.34),"7d8180",null,2)
		# Stone planters either side of the path
		var tub=door+b*Vector3(f*3.75,.0,4.6)
		shape(tub+Vector3.UP*.33,Vector3(1.05,.74,1.05),"a9a39a",null,0,rot)
		shape(tub+Vector3.UP*.72,Vector3(1.17,.09,1.17),"bcb7ad",null,0,rot)
		shape(tub+Vector3.UP*.74,Vector3(.95,.08,.95),"3a2c20",null,0,rot)
		mount(node(tub+Vector3.UP*.70),props.meshes["flowers"]).scale=Vector3(.85,.9,.85)
	shape(door+b*Vector3(0,.015,1.55),Vector3(3.0,.03,1.7),"26282a",null,0,rot)
	shape(door+b*Vector3(3.36,1.42,.50),Vector3(.24,.42,.06),"5b6062",null,0,rot)
	shape(door+b*Vector3(0,3.06,2.5),Vector3(7.64,.07,7.03),"8d9091",null,2,rot)
	shape(door+b*Vector3(0,3.48,2.5),Vector3(7.70,.07,7.09),"8d9091",null,2,rot)
	for f in [-1,1]:
		for i in [0,1,2]:
			shape(door+b*Vector3(f*(.065+i*1.54),1.52,.51),Vector3(.095,3.18,.13),"ccbfb1",null,0,rot)
		if f<0: shape(door+b*Vector3(f*.24,1.19,.64),Vector3(.053,.62,.08),white,null,2)
		shape(door+b*Vector3(f*2.63,1.56,3.62),Vector3(.24,3.45,.24),white,null,2)
		shape(door+b*Vector3(f*4.05,1.82,.27),Vector3(1.12,3.72,.45),mint,null,0,rot)
		sign3(door+b*Vector3(f*4.05,2,.53),"Y\nO\nR\nK",.009,a)
		for j in 9:
			var p=door+b*Vector3(f*(5.2+j*.89),.5,2.1)
			p.y=land_y(p)+.37
			var shrub=mount(node(p-Vector3.UP*.45),props.meshes["flowers" if j%2 else "bush"])
			shrub.scale=Vector3(1.45,1.35+.2*sin(j*2.),1.45)
			shrub.rotation.y=j*1.9+f
	shape(door+b*Vector3(0,3.27,2.5),Vector3(7.58,.38,6.97),"f4eddb",null,2,rot)
	shape(door+b*Vector3(0,3.81,6.03),Vector3(3.66,.99,.19),"193937",null,0,rot)
	sign3(door+b*Vector3(0,3.81,6.15),"1 0 0",.012,a)
	shape(door+b*Vector3(0,-.19,6.1),Vector3(6,.3,12.2),"cabfae",null,0,Vector3(.061,a,0))
	bake()
	spawn=york_ground(20,19)
	pos=spawn
	places["100 York"]=coordinates(spawn)
	york_car=cars.size()
	york_door=door
	york_turn=b
	york_facing=a
	for j in 4:
		var q=door+b*Vector3(7.35+j*5.85,0,8.8)
		q.y=land_y(q)
		if not york_hit(q,2) and j<4: vehicle(q,0,["f2a516","9fb8c4","d9dde0","7e1c24"][j],a+PI*.5,false,["sport","hybrid","electric","family"][j])
	for j in 3:
		var citizen=person(Vector3.ZERO,j+3)
		locals.append(citizen)
var york_door=Vector3.ZERO
var york_turn=Basis.IDENTITY
var york_facing=0.
func york_movement():
	var active=york_block.visible and pos.distance_to(york)<780 and room==null
	for j in locals.size():
		var n=locals[j]
		# On the ground: gore.gd has this one.
		if n.has_meta("down"): continue
		n.visible=active
		if not active: continue
		var was=n.position
		var t=elapsed*.099+j*2.9
		if j<3:
			var q=york_ground(8.34,4.55)+Basis(Vector3.UP,.915)*Vector3(sin(t)*10,0,6.6+j)
			q.y=land_y(q)
			n.position=q
			n.position.y=ground(q)
			n.rotation.y=.915+(-PI*.5 if cos(t)>0 else PI*.5)
		else:
			var z=28+sin(t*.35)*68
			n.position=york_ground(34.7-.365*z,z)
			n.rotation.y=-.35+(PI if cos(t*.35)>0 else 0)
		if n.has_meta("back"):
			# Got up somewhere else: walk back to the usual way.
			var d=n.position-was
			var step=get_process_delta_time()*1.5
			if d.length()<step*2.: n.remove_meta("back")
			else:
				n.position=was+d.normalized()*step
				n.position.y=ground(n.position)
				n.rotation.y=atan2(-d.x,-d.z)
		People.gait(n,elapsed*4.5+j,.36)

var bodies={}
# Cross sections describe a continuous surface in local coordinates.
func contour(id,sections,c,auto=false):
	var key=id+str(c)
	if bodies.has(key): return bodies[key]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count=24 if auto else 12
	for k in sections.size():
		var row=sections[k]
		for j in count:
			var a=TAU*j/count
			var x=cos(a)
			var y=sin(a)
			var power=.49 if auto else .85
			var dx=sign(x)*pow(abs(x),power)*row[1]
			var dy=sign(y)*pow(abs(y),power)
			var o=row[4] if row.size()>4 else 0.
			if auto:
				st.add_vertex(Vector3(dx*(1.-o*dy),row[2]+dy*row[3],row[0]))
			else:
				st.add_vertex(Vector3(dx,row[0],row[2]+dy*row[3]))
			if k==0: continue
			var m=k*count+j
			var next=k*count+(j+1)%count
			var ids=[m-count,next,m,m-count,next-count,next] if not auto else [m-count,m,next,m-count,next,next-count]
			for idx in ids: st.add_index(idx)
	st.generate_normals()
	var m=st.commit()
	var paint_mat=StandardMaterial3D.new()
	paint_mat.albedo_color=Color(c)
	paint_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	paint_mat.roughness=.26 if auto else .88
	paint_mat.metallic=.41 if auto else 0
	if c=="294152":
		paint_mat.metallic=.64
		paint_mat.roughness=.12
	m.surface_set_material(0,paint_mat)
	bodies[key]=m
	return m
func mount(n,m):
	var part=MeshInstance3D.new()
	n.add_child(part)
	part.mesh=m
	return part
const Autos=preload("res://autos.gd")
const Kit=preload("res://fleet_kit.gd")
const Rigs=preload("res://rigs.gd")
const Copters=preload("res://copters.gd")
const Keys=preload("res://keys.gd")
const Planes=preload("res://planes.gd")
const Country=preload("res://country.gd")
var land=["us",false]
var land_wait=0.
var avatar=preload("res://avatar.gd").new()
func know_land(dt):
	land_wait-=dt
	if land_wait>0.: return
	land_wait=.7
	var g=coordinates(outside_pos if room!=null else pos)
	land=Country.find(g[0],g[1])
const street_paints=["e6e8ea","16181c","8b9097","3a3f46","74171f","1f3b57","b7bdc2","43523f","93adba","b9a98a","c9ccd0","25282d"]
const street_types=["family","suv","supermini","electric","suv","pickup","family","van","electric","hybrid","family","sport","suv","pickup"]
var car_models={}
var coats={}
var car_glass
var car_count=0
# Which finished design a catalogue car, or a street car, uses.
func car_base(kind):
	var info=Autos.spec("family" if kind=="interceptor" else kind)
	return info.d.base if info!=null else ""
func car_model(kind,detail,wheels=true):
	var key=kind+str(detail)+str(wheels)
	if not car_models.has(key): car_models[key]=Autos.new().make(kind,detail,wheels)
	return car_models[key]
func coat(c):
	if not coats.has(c):
		var m=ShaderMaterial.new()
		m.shader=preload("res://auto.gdshader")
		m.set_shader_parameter("paint",Color(c))
		m.set_shader_parameter("glyphs",preload("res://glyphs.png"))
		coats[c]=m
	return coats[c]
func cut_coat(c,mesh):
	# Paint for one particular body: it knows where the lamps and grille are let in.
	var key=str(c)+str(mesh.get_instance_id())
	if not coats.has(key):
		var m=coat(c).duplicate()
		var a=PackedVector4Array()
		var b=PackedVector4Array()
		var z=PackedVector2Array()
		var list=mesh.get_meta("cuts")
		for i in 8:
			var q=list[mini(i,list.size()-1)]
			a.append(q[0])
			b.append(q[1])
			z.append(q[2])
		m.set_shader_parameter("cut_count",mini(8,list.size()))
		m.set_shader_parameter("cut_a",a)
		m.set_shader_parameter("cut_b",b)
		m.set_shader_parameter("cut_z",z)
		coats[key]=m
	return coats[key]
func dress(part,c):
	if part.mesh.has_meta("cuts"): part.set_surface_override_material(0,cut_coat(c,part.mesh))
	else: part.set_surface_override_material(0,coat(c))
	if part.mesh.get_surface_count()>1:
		part.set_surface_override_material(1,pane())
	return part
func pane():
	if car_glass==null:
		car_glass=ShaderMaterial.new()
		car_glass.shader=preload("res://pane.gdshader")
	return car_glass
const Real=preload("res://real.gd")
var letter_mat=StandardMaterial3D.new()
var sides={}
func side_letters(n,name1,mesh):
	# Maker's name on the tank or shrouds of a motorcycle, laid on whatever surface is there.
	if not Rigs.MOTO.has(name1): return
	if not sides.has(name1):
		var spots=[]
		var q=Real.SIDE[Rigs.MOTO[name1].style]
		var y=q[0]-(.12 if name1=="Pit bike" else 0.)
		var tri=mesh.generate_triangle_mesh()
		for f in [-1.,1.]:
			var hit=tri.intersect_ray(Vector3(f*2.,y,q[1]),Vector3(-f,0,0)) if tri else {}
			if hit.is_empty(): continue
			var a=tri.intersect_ray(Vector3(f*2.,y,q[1]-.05),Vector3(-f,0,0))
			var b=tri.intersect_ray(Vector3(f*2.,y+.03,q[1]),Vector3(-f,0,0))
			var X=((a.position-hit.position) if not a.is_empty() else Vector3(0,0,-1)).normalized()*f
			var U=((b.position-hit.position) if not b.is_empty() else Vector3.UP).normalized()
			var Z=X.cross(U).normalized()
			spots.append(Transform3D(Basis(X,Z.cross(X),Z),hit.position+Z*.004))
		sides[name1]=spots
	var word=Real.row(name1)[0].to_upper()
	for t in sides[name1]:
		if not letter_meshes.has("side:"+word):
			var m1=TextMesh.new()
			m1.text=word
			m1.font=ThemeDB.fallback_font
			m1.font_size=32
			m1.pixel_size=.0026
			m1.depth=.003
			m1.curve_step=3.
			var ink1=StandardMaterial3D.new()
			ink1.albedo_color=Color(.93,.93,.91) if word!="SUZUKI" else Color(.02,.03,.12)
			ink1.roughness=.35
			m1.material=ink1
			letter_meshes["side:"+word]=m1
		var m=MeshInstance3D.new()
		m.mesh=letter_meshes["side:"+word]
		n.add_child(m)
		m.transform=t
		var wide=m.mesh.get_aabb().size.x
		m.scale=Vector3.ONE*minf(1.,Real.SIDE[Rigs.MOTO[name1].style][2]/wide)
		m.visibility_range_end=30.
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
var letter_meshes={}
func lettering(near):
	# The maker's and model's names in chrome on the back.
	if not near.mesh.has_meta("words"): return
	letter_mat.albedo_color=Color(.72,.73,.75)
	letter_mat.metallic=.9
	letter_mat.roughness=.22
	for w in near.mesh.get_meta("words"):
		if not letter_meshes.has(w[0]):
			var t=TextMesh.new()
			t.text=w[0]
			t.font=ThemeDB.fallback_font
			t.font_size=32
			t.pixel_size=.0017
			t.depth=.005
			t.curve_step=3.
			t.material=letter_mat
			letter_meshes[w[0]]=t
		var m=MeshInstance3D.new()
		m.mesh=letter_meshes[w[0]]
		near.add_child(m)
		m.transform=w[1]
		var wide=m.mesh.get_aabb().size.x
		if wide>w[2]: m.scale=Vector3.ONE*w[2]/wide
		m.visibility_range_end=26.
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func sedan(n,c,npc,kind=""):
	if kind=="":
		kind=street_types[car_count%street_types.size()]
		car_count+=1
	n.set_meta("kind",kind)
	if npc: kind=Real.street(kind,hash([n.get_instance_id(),c]))
	n.set_meta("model",kind)
	n.set_meta("tint",c)
	if Kit.fit(self,n,kind,c,npc):
		var s1=Autos.spec(kind)
		if not npc:
			n.set_meta("base",s1.d.base)
			n.set_meta("eye",Vector3(s1.eye[0],s1.eye[1],s1.eye[2]))
			n.set_meta("top",s1.top_speed)
		else: n.remove_meta("wheels")
		return
	var plan=Autos.spec(kind).d
	gfx.ground(n,plan.W*1.16,plan.L*1.06)
	var near=dress(mount(n,car_model(kind,true,npc)),c)
	lettering(near)
	near.visibility_range_end=42 if npc else 80
	near.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var far=dress(mount(n,car_model(kind,false)),c)
	far.visibility_range_begin=42 if npc else 80
	far.visibility_range_end=420
	# The simple body throws the shadow for the detailed one.
	var shade=dress(mount(n,car_model(kind,false)),c)
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shade.visibility_range_end=42 if npc else 80
	if npc: return
	var info=Autos.spec(kind)
	n.set_meta("base",info.d.base)
	n.set_meta("eye",Vector3(info.eye[0],info.eye[1],info.eye[2]))
	n.set_meta("top",info.top_speed)
	var maker=Autos.new()
	var wheels=[]
	for i in 2:
		for f in [-1,1]:
			var key=kind+"wheel"+str(i)+str(f)
			if not car_models.has(key): car_models[key]=maker.make_wheel(kind,i,f)
			maker.s=info
			var hub=node(maker.hub(i,f),n)
			var w=dress(mount(hub,car_models[key]),c)
			w.visibility_range_end=95
			wheels.append([hub,w,info.r[i],i])
	n.set_meta("wheels",wheels)
var lamp_time=0
func light_lamps(dusk):
	# Real light from the street lamps nearest the player, plus the headlights.
	beam.visible=beams_now()>.05 and ride>=0 and types[ride]==0 and room==null
	if beam.visible:
		var b=cars[ride].basis.orthonormalized()
		beam.transform=Transform3D(b*Basis(Vector3.RIGHT,-.07),pos+b.y*.75-b.z*2.3)
		beam.light_energy=beams_now()*lerpf(5.,22.,dusk)
	for l in lamps: l.visible=l.visible and lamps_lit>0. and room==null
	if lamps_lit<=0. or room!=null or Time.get_ticks_msec()<lamp_time: return
	lamp_time=Time.get_ticks_msec()+400
	var spots=[]
	for row in details.values():
		for v in row[4]:
			var gap=v.distance_squared_to(pos)
			if gap<44000: spots.append([gap,v])
	spots.sort_custom(func(a,b): return a[0]<b[0])
	for j in lamps.size():
		lamps[j].visible=j<spots.size()
		if j<spots.size(): lamps[j].position=spots[j][1]
		lamps[j].light_energy=lamps_lit*62.*(1.-smoothstep(130.,205.,sqrt(spots[j][0]) if j<spots.size() else 999.))
var beam=SpotLight3D.new()
# 0 automatic after dark or in rain, 1 on, 2 off
var beams_mode=0
func lamp_set(n,shine,brake1,back1):
	# The lamps on one vehicle: headlights, brake lights and reversing lights.
	if not n.has_meta("lit"):
		var list=[]
		for m in n.find_children("*","MeshInstance3D",true,false): list.append(m)
		n.set_meta("lit",list)
		n.set_meta("lit_now",Vector3(-9,0,0))
	var want=Vector3(shine,brake1,back1)
	if n.get_meta("lit_now").is_equal_approx(want): return
	n.set_meta("lit_now",want)
	for m in n.get_meta("lit"):
		if not is_instance_valid(m): continue
		m.set_instance_shader_parameter("beams",shine)
		m.set_instance_shader_parameter("brake",brake1)
		m.set_instance_shader_parameter("reverse",back1)
var lamp_speed=0.
var lamp_last=-1
var lamp_brake=0.
func drive_lamps(dt):
	if lamp_last>=0 and lamp_last!=ride and lamp_last<cars.size() and types[lamp_last]==0: lamp_set(cars[lamp_last],0.,0.,0.)
	lamp_last=ride
	if ride<0 or types[ride]!=0 or cars[ride].has_meta("vic"): return
	var slow=absf(speed)<absf(lamp_speed)-dt*4. or Keys.held("car","jump") or (speed>.5 and Keys.held("car","back"))
	lamp_speed=speed
	lamp_brake=move_toward(lamp_brake,1. if slow and page=="" else 0.,dt*9.)
	lamp_set(cars[ride],beams_now(),snappedf(lamp_brake,.1),1. if speed<-.2 else 0.)
func beams_now():
	if beams_mode==1: return 1.
	return 0. if beams_mode==2 else maxf(.8 if life.rain_now>.3 else 0.,clampf(dusk_now*1.4,0.,1.))
var lean=Vector2.ZERO
func roll_wheels(n,dt,turn):
	if not n.has_meta("wheels"): return
	for w in n.get_meta("wheels"):
		w[1].rotation.x=fposmod(w[1].rotation.x-speed*dt/w[2],TAU)
		if w[3]==0: w[0].rotation.y=lerp_angle(w[0].rotation.y,turn*.46/(1.+absf(speed)*.03),1.-exp(-dt*9.))
func rig(n,name1,c):
	# Motorcycles, quads, buggies, lorries and the tank.
	if Kit.has(name1):
		n.set_meta("kind",name1)
		n.set_meta("model",name1)
		n.set_meta("tint",c)
		n.set_meta("base","rig")
		if Kit.fit(self,n,name1,c,false): return
	var key="rig:"+name1
	if not car_models.has(key):
		car_models[key]=Rigs.new().build(name1)
		car_models[key+":far"]=Rigs.new().build(name1,false)
	var o=car_models[key]
	var o2=car_models[key+":far"]
	n.set_meta("kind",name1)
	n.set_meta("base","rig")
	n.set_meta("rig",o)
	var foot=o.body.get_aabb()
	if o.has("load"): foot=foot.merge(o.load.get_aabb())
	var under=gfx.ground(n,maxf(.8,foot.size.x*1.12),foot.size.z*1.05+.2)
	under.position.z=foot.get_center().z
	for part in ["body","load","turret","barrel"]:
		if not o.has(part): continue
		var on=n
		if part=="turret":
			on=node(Vector3.ZERO,n)
			n.set_meta("turret",on)
		elif part=="barrel":
			var pivot=node(Vector3(0,1.78,-1.5),n.get_meta("turret"))
			pivot.set_meta("z",-1.5)
			n.set_meta("barrel",pivot)
			on=node(Vector3(0,-1.78,1.5),pivot)
		var near=dress(mount(on,o[part]),c)
		near.visibility_range_end=80
		near.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var far=dress(mount(on,o2[part]),c)
		far.visibility_range_begin=80
		far.visibility_range_end=600
		var shade=dress(mount(on,o2[part]),c)
		shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shade.visibility_range_end=80
	var wheels=[]
	for w in o.wheels:
		var hub=node(Vector3(w[1],w[2],w[0]),n)
		if w[4] and o.has("front") and not hub.get_parent().has_meta("steer"):
			# On four wheels the handlebars stand in the middle, not over one wheel.
			var post=hub if absf(w[1])<.05 else node(Vector3(0,w[2],w[0]),n)
			n.set_meta("steer",post)
			dress(mount(post,o.front),c).visibility_range_end=300
		var m=dress(mount(hub,w[3]),c)
		m.visibility_range_end=300
		wheels.append([hub,m,w[2],0 if w[4] else 1])
	n.set_meta("wheels",wheels)
	if o.has("eye"): n.set_meta("eye",o.eye)
	side_letters(n,name1,o.body)
	if o.has("hip"): n.set_meta("hip",o.hip)
	if o.has("top"): n.set_meta("top",o.top)
func car_kind(f,i):
	# Every named car has a body of its own.
	if Rigs.has(fleet[i][0]) or Autos.spec(fleet[i][0])!=null: return fleet[i][0]
	match f:
		"sport","open": return "sport"
		"sedan": return ["family","electric"][i%2]
		"hatch": return "city" if i%6==0 else ("hybrid" if i%6==3 else "supermini")
		"wagon": return "suv" if i%4==3 else "estate"
		"buggy": return "suv"
		"bus","articulated": return "bus"
		"van","box": return "van"
	return "pickup"

func combine(n,key,gloss=.8):
	if not bodies.has(key):
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for child in n.get_children():
			if not child is MeshInstance3D: continue
			var arr=child.mesh.surface_get_arrays(0)
			var col=child.mesh.surface_get_material(0).albedo_color
			var norm=child.transform.basis.inverse().transposed()
			for i in (arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX]!=null else range(arr[0].size())):
				st.set_color(col)
				st.set_normal((norm*arr[1][i]).normalized())
				st.add_vertex(child.transform*arr[0][i])
		st.index()
		var mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.roughness=gloss
		var m=st.commit()
		m.surface_set_material(0,mat)
		bodies[key]=m
	for child in n.get_children():
		if child is MeshInstance3D: child.free()
	mount(n,bodies[key])
func park_auto(p,c,a):
	var key="auto"+c
	if not bodies.has(key):
		var tmp=vehicle(Vector3.ZERO,0,c,0,true)
		tmp.free()
	meshes[key]=bodies[key]
	if not batch.has(key): batch[key]=[]
	batch[key].append(Transform3D(Basis(Vector3.UP,a),p))
const People=preload("res://people.gd")
func person(p,i):
	var n=node(p)
	People.dress(n,i)
	return n
var rotor_safe=Vector3.ZERO

func unstick_rotor():
	var n=cars[ride]
	rotor_velocity=Vector3.ZERO
	rotor_lift=0
	bank_angle=0
	spin=0
	tilt=0
	n.rotation=Vector3(0,yaw,0)
	if not rotor_hits(pos): return
	if pos.distance_to(rotor_safe)<18 and not rotor_hits(rotor_safe):
		pos=rotor_safe
		return
	for radius in [1,2,3,5,8,12,18,24]:
		for j in 16:
			var a=j*PI/8
			var p=pos+Vector3(sin(a),0,cos(a))*radius
			if not rotor_hits(p):
				pos=p
				return
	for step in 170:
		pos.y+=4
		if not rotor_hits(pos): return
	pos.y=maxf(pos.y,land_y(pos)+900)
func recover():
	if pending_landing or room!=null:
		trip("100 York")
		return
	if ride>=0 and types[ride]==1:
		runway_reset()
		return
	if ride>=0 and types[ride]==2:
		pos.y=maxf(pos.y+45,land_y(pos)+65)
		while rotor_hits(pos) and pos.y<14000: pos.y+=45
		rotor_id=-1
		rotor_lift=0
		cars[ride].position=pos
		cars[ride].rotation=Vector3.ZERO
		speed=0
		yaw=0
		look=0
		pitch=0
		third=true
	else:
		trip("100 York")
		skateboard=false
	note("Back in open space")
var building=false
var ghost
var target=-1
var cursor=Vector3.ZERO
var can_add=false
func recent(idx):
	# Into the bar without disturbing the other slots.
	if quick.has(idx): active_slot=quick.find(idx)
	else: quick[active_slot]=idx
	selection=idx
func bar_icons():
	var keep=tab
	var all=filtered
	tab=3
	filtered=[]
	pack_models()
	filtered=all
	tab=keep
func draw_bar():
	box(350,584,580,65,"0b1018ca",12)
	for j in 9:
		var x=357+j*63
		var active=active_slot==j
		box(x,589,61,55,lime if active else "303a40bb",7)
		if active: box(x+2,591,57,51,"37434a",6)
		ui.draw_texture_rect_region(studio.get_texture(),Rect2(x+7,589,55,55),Rect2(j*120,480,120,120))
		label(x+5,604,str(j+1),12,lime if active else "e1e8e8",true)
	if building:
		ui.draw_circle(Vector2(640,360),3,Color("1b3138"))
		ui.draw_circle(Vector2(640,360),1.5,Color.WHITE)
func aim_build():
	if not ghost:
		ghost=MeshInstance3D.new()
		add_child(ghost)
		# A thin outline where the next block will go.
		ghost.mesh=ImmediateMesh.new()
		ghost.mesh.surface_begin(Mesh.PRIMITIVE_LINES)
		for axis in 3:
			for a in [-.5,.5]:
				for b in [-.5,.5]:
					var p0=Vector3.ZERO
					p0[(axis+1)%3]=a
					p0[(axis+2)%3]=b
					var p1=p0
					p0[axis]=-.5
					p1[axis]=.5
					ghost.mesh.surface_add_vertex(p0)
					ghost.mesh.surface_add_vertex(p1)
		ghost.mesh.surface_end()
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color=Color(.03,.04,.05,.55)
		ghost.material_override=mat
		ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.visible=false
	target=-1
	if not building and builds.is_empty(): return
	var origin=pos+Vector3.UP*1.56
	var ray=-Basis.from_euler(Vector3(pitch,yaw,0)).z
	var hit=7.
	target=-1
	for j in builds.size():
		var v=builds[j][0].position
		if v.distance_squared_to(pos)>72: continue
		var pt=AABB(v-Vector3(.5,0,.5),Vector3.ONE).intersects_ray(origin,ray)
		if pt==null or origin.distance_to(pt)>=hit: continue
		target=j
		hit=origin.distance_to(pt)
		var delta=pt-v-Vector3(0,.5,0)
		var axis=delta.abs().max_axis_index()
		cursor=v
		cursor[axis]+=sign(delta[axis])
	if target<0:
		var q=origin+ray*clampf(-1.56/minf(-.01,ray.y),.4,4.6)
		cursor=Vector3(round(q.x),0,round(q.z))
		cursor.y=ground(cursor)
		if room==null: cursor.y=mine.base(Vector3(cursor.x,pos.y,cursor.z),cursor.y)
		for j in 64:
			var above=false
			for b in builds:
				if b[0].position.distance_to(cursor)<.75:
					above=true
					cursor.y+=1.
					break
			if not above: break
		if room==null:
			# Against a wall, a cliff or the side of a hole.
			var face1=mine.find(origin,ray,4.8,.09)
			if face1!=null and face1.normal.y<.5 and face1.kind!=20: cursor=mine.middle(face1.c)+face1.normal-Vector3(0,.5,0)
	if not building: return
	var d=pos-cursor
	can_add=not blocked(cursor+Vector3.UP*.04) and cursor.y>=(mine.base(cursor,ground(cursor)) if room==null else ground(cursor))-.22 and not (absf(d.x)<.81 and absf(d.z)<.81 and d.y<1 and d.y> -1.8)
	ghost.visible=can_add and not hidden_ui and mine.aim==null
	ghost.position=cursor+Vector3.UP*.5
func edit_block(button):
	building=true
	aim_build()
	if button==2 and can_add:
		build(cursor,selection)
		action1.play("place")
		net.built(builds.back())
		mine.placed(builds.back())
	elif button==1 and target>=0:
		net.unbuilt(builds[target])
		builds.pop_at(target)[0].queue_free()
		action1.play("break",null,-4.)
		input_delay=.25
	elif button==3 and target>=0:
		recent(builds[target][1])
		bar_icons()

var room=null
var inside=Vector3(0,12000,0)
var outside_pos=Vector3.ZERO
var outside_yaw=0.0
var outside_objects=[]
var room_id=""
var room_items={}
var fittings=[]
var stock_start=0
var stock_idx=0
var stock=[]
func entrance():
	if room!=null or ride>=0: return null
	var q=Vector2(pos.x,pos.z)
	var best=3.95
	var hit=null
	var group=nearby_shapes(pos).duplicate()
	if pos.distance_to(york)<420: group.append_array(york_lots)
	for w in group:
		var rect=w[0]
		if minf(rect.size.x,rect.size.y)<1 or w[2]-w[1]<2.5 or pos.y>w[2]+.25 or pos.y<w[1]-1.5 or not rect.grow(best).has_point(q): continue
		var dist=york_distance(q,w) if w.size()>=4 else q.distance_to(q.clamp(rect.position,rect.end))
		if dist<best:
			best=dist
			hit=w
	return hit
func furnishing(p,s,col,collide=false,mode1=0,a=0.0):
	shape(p,s,col,room,mode1,Vector3(0,a,0))
	if collide: fittings.append(Rect2(p.x-s.x*.5-.2,p.z-s.z*.5-.2,s.x+.4,s.z+.4))
func rug(p,s,c):
	furnishing(p,s,c)
	for i in range(-3,4):
		furnishing(p+Vector3(0,.019,i*s.z/8.),Vector3(s.x*.97,.009,.031),white)
func enter_room(w):
	if w==null or room!=null: return
	outside_pos=pos
	outside_yaw=yaw
	outside_objects=builds
	builds=[]
	skateboard=false
	third=false
	building=false
	vy=0
	speed=0
	pos=inside+Vector3(0,0,3.55)
	yaw=.08
	pitch=-.08
	var center=w[0].get_center()
	var loc=coordinates(Vector3(center.x,0,center.y))
	room_id="%.5f_%.5f"%loc
	var seed1=abs(room_id.hash())
	var style=seed1%4
	if w[2]-w[1]>33 and w.size()>=4: style=0
	room=node(inside)
	fittings=[]
	var wall=["e4d7c0","e5e1d5","dedbd9","e7d8c9"][style]
	var accent=["306964","884d36","384d63","6b7851"][seed1%4]
	var timber=["b78763","9c6f52","b88c63"][seed1%3]
	var names=["Apartment","Corner café","Design studio","Book shop"]
	var lamp=OmniLight3D.new()
	room.add_child(lamp)
	lamp.position=Vector3(0,3.24,-.5)
	lamp.light_color=Color("ffe2bc")
	lamp.light_energy=1.33
	lamp.omni_range=10.8
	lamp.omni_attenuation=.52
	lamp.light_specular=.3
	lamp.shadow_enabled=true
	lamp.shadow_bias=.04
	lamp.shadow_blur=2.2
	var sky_lamp=OmniLight3D.new()
	room.add_child(sky_lamp)
	sky_lamp.position=Vector3(-4.3,2,-2.5)
	sky_lamp.light_color=Color("c7e9ff")
	sky_lamp.omni_range=7.8
	sky_lamp.light_energy=1.48
	sky_lamp.omni_attenuation=.66
	sky_lamp.light_specular=.3
	furnishing(Vector3(0,-.11,0),Vector3(12.5,.2,10.4),timber)
	furnishing(Vector3(0,3.98,0),Vector3(12.5,.25,10.4),wall)
	for j in 37: furnishing(Vector3(0,0,-4.96+j*.276),Vector3(12,.016,.265),Color(timber).darkened((j*7%11)*.009).to_html(false))
	for f in [-1,1]:
		furnishing(Vector3(0,1.93,5.08*f),Vector3(12.3,4,.18),accent if f<0 else wall)
		furnishing(Vector3(f*6.06,1.93,0),Vector3(.18,4,10.3),wall)
		furnishing(Vector3(f*5.91,.097,0),Vector3(.13,.19,10),white)
		furnishing(Vector3(0,.097,4.91*f),Vector3(12,.19,.13),white)
		furnishing(Vector3(f*2.8,3.47,0),Vector3(.035,.83,.035),dark, false,2)
		furnishing(Vector3(f*2.8,3.05,0),Vector3(.84,.43,.84),"fff39c",false,1)
		for k in range(-1,2):
			furnishing(Vector3(-5.93,2.08,k*2.6),Vector3(.16,2.38,2.26),"abcddd")
			furnishing(Vector3(-5.8,2.08,k*2.6),Vector3(.13,2.5,.095),white)
			furnishing(Vector3(-5.8,2.08,k*2.6),Vector3(.13,.092,2.28),white)
			furnishing(Vector3(-5.8,2.08,k*2.6+1.12*f),Vector3(.16,2.48,.16),white)
	var painting=Sprite3D.new()
	room.add_child(painting)
	painting.texture=preload("res://elm.png")
	painting.position=Vector3(-2.35,2.24,-4.81)
	painting.pixel_size=1.77/painting.texture.get_height()
	furnishing(Vector3(-2.35,2.24,-4.93),Vector3(2.22,2.07,.099),timber)
	furnishing(Vector3(-2.35,2.24,-4.866),Vector3(2.09,1.94,.055),white)
	furnishing(Vector3(0,1.34,4.961),Vector3(1.68,2.7,.17),timber)
	furnishing(Vector3(.61,1.18,4.79),Vector3(.13,.13,.16),gold,false,1)
	rug(Vector3(-1.24,.025,-.87),Vector3(5.82,.018,4.23),accent)
	for k in 3:
		var rect=Vector3(4.52,1.24,-3.26+k*2.67)
		furnishing(rect+Vector3(.94,0,0),Vector3(.76,2.48,2.4),timber,true)
		for j in 5:
			furnishing(rect+Vector3(.61,j*.473-1.155,0),Vector3(.67,.068,2.36),timber)
			for h in 9:
				var tall=.22+.054*((j*3+h+k*2)%4)
				furnishing(rect+Vector3(.463,j*.473-1.12+tall*.5,h*.229-.931),Vector3(.33,tall,.192),finishes[(h+j*3+seed1+k)%10])
	for f in [-1,1]:
		var bowl=Vector3(f*4.89,.301,3.87)
		furnishing(bowl,Vector3(.79,.602,.79),"c2916a",true,2)
		for j in 9:
			shape(bowl+Vector3(.26*sin(j),.85,.26*cos(j)),Vector3(.35,1.39+.41*sin(j),.21),["407445","729149","8aaf57"][j%3],room,1,Vector3(.56*cos(j),0,-.47*sin(j)))
	if style==0:
		furnishing(Vector3(-2.9,.44,-3.22),Vector3(4.1,.75,1.29),accent,true)
		furnishing(Vector3(-2.9,.93,-3.77),Vector3(4.1,1.04,.31),accent)
		for k in 3:
			furnishing(Vector3(-4.21+k*1.31,.802,-3.18),Vector3(1.27,.26,1.03),"acc2ab")
			furnishing(Vector3(-4.21+k*1.31,1.126,-3.47),Vector3(1.04,.79,.37),["e6b97a","658280","d9c59b"][k],false,1)
		furnishing(Vector3(1.84,.362,-3.48),Vector3(2.2,.65,2.84),timber,true)
		furnishing(Vector3(1.84,.765,-3.48),Vector3(2.28,.29,2.84),white)
		furnishing(Vector3(1.84,.925,-3.01),Vector3(2.273,.14,1.925),"83a8ab")
		for f in [-1,1]: furnishing(Vector3(1.84+f*.53,.973,-4.41),Vector3(.993,.286,.684),white,false,1)
	if style==1:
		furnishing(Vector3(-1.8,.614,-3.42),Vector3(5.2,1.22,1.2),timber,true)
		furnishing(Vector3(-1.8,1.238,-3.42),Vector3(5.45,.128,1.39),white)
		for j in 6: furnishing(Vector3(-3.83+j*.77,1.423,-3.42),Vector3(.46,.26,.41),"d49749",false,1)
	if style==3:
		for x in [-3.7,-1.65,.4,2.45]:
			furnishing(Vector3(x,1.1,-4.13),Vector3(1.76,2.2,.68),timber,true)
			for row in 4:
				for k in 7: furnishing(Vector3(x-.71+k*.23,.31+row*.53,-3.71),Vector3(.186,.378,.255),finishes[(k+row*3)%10])
	for t in (1 if style==0 else 3):
		var q=Vector3(-2.29,0,-.8) if style==0 else [Vector3(-3.74,0,-.72),Vector3(.31,0,-.88),Vector3(2.97,0,1.86)][t]
		var high=.53 if style==0 else .87
		furnishing(q+Vector3(0,high,0),Vector3(1.96,.12,1.18),timber,true,2 if style==1 else 0)
		for f in [-1,1]:
			for g in [-1,1]: furnishing(q+Vector3(f*.62,high*.5,g*.37),Vector3(.088,high,.088),dark,false,2)
			if style!=0:
				furnishing(q+Vector3(0,.24,f*1.086),Vector3(.62,.481,.59),accent,true)
				furnishing(q+Vector3(0,.728,f*1.33),Vector3(.62,.605,.127),accent)
		furnishing(q+Vector3(-.21,high+.187,.084),Vector3(.178,.255,.178),white,false,2)
		if style==2:
			furnishing(q+Vector3(.27,high+.46,-.29),Vector3(1.09,.626,.095),dark)
			furnishing(q+Vector3(.27,high+.473,-.23),Vector3(1,.532,.06),glass)
		else:
			furnishing(q+Vector3(.393,high+.119,.112),Vector3(.527,.107,.43),red)
	stock_start=seed1
	stock_idx=0
	if stock.is_empty():
		for entry in entries[3]:
			if entry[0] in ["Apple","Oak Stairs","Red Tulip","Bookshelf","Gold Block","Lantern","Stone","Planter","Bench","Glass Bottle","Blue Orchid","Oak Log","Oak Door"]: stock.append(entry[1])
	for item in room_items.get(room_id,[]): build(inside+item[0],item[1])
	note(names[style]+"    •    Browse the shelves in the far right corner")
func store_room():
	var things=[]
	for b in builds: things.append([b[0].position-inside,b[1]])
	room_items[room_id]=things
func leave_room():
	if room==null: return
	store_room()
	for b in builds: b[0].queue_free()
	builds=outside_objects
	room.queue_free()
	room=null
	pos=outside_pos
	yaw=outside_yaw
	speed=0
	pitch=0
	vy=0
	skateboard=false
	ttl=0

func gable(p,w,d,c):
	var h=w*.219
	for f in [-1,1]:
		shape(p+Vector3(f*w*.245,h*.5,0),Vector3(w*.559,.265,d+.64),c,null,0,Vector3(0,0,-f*.42))
	for j in 10:
		var ratio=(j+.5)/10.
		shape(p+Vector3(0,h*ratio,0),Vector3(maxf(w*(1-ratio),.05),h*.105,d-.6),"8a7163")

var anchor=origin_id
var side=1871.3152137
var chunks={}
var demands=[]
var pending={}
var errors={}
var template="https://tiles.openfreemap.org/planet/20261220_080001_pt/{z}/{x}/{y}.pbf"
var net_headers=PackedStringArray(["User-Agent: EarthStreetsPlanet/1.0 (Godot Windows)"])
# Two pieces of the map are built side by side: tile -> [thread, builder].
var makers={}
var drawing=false
var world_mat=ShaderMaterial.new()
var york_block
var home_shapes=[]
var york_prev
var active_pop=[]
var driving_pop=[]
var tree_types=[]
var leaf_nodes=[]
var foliage_origin=Vector3.INF
var itinerary=""
var refresh_time=0.
var current_id=origin_id
var pending_landing=false
var arriving=false
var live=false
var search_request
var map_notice=""
var lod_timer=0.
func tile_size(id):
	return 40075016.686/16384/cosh(PI*(1-2*(id.y+.5)/16384.))
func tile_coord(p):
	return anchor+Vector2i(floori(p.x/side),floori(p.z/side))
func relative(id):
	return Vector3((id.x-anchor.x)*side,0,(id.y-anchor.y)*side)
func coordinates(p):
	var x=anchor.x+p.x/side
	var y=anchor.y+p.z/side
	return [rad_to_deg(atan(sinh(PI*(1-y/8192)))),wrapf(x/16384.*360-180,-180,180)]
func project(loc):
	var x=(loc[1]+180)/360.*16384.
	var z=(1.-asinh(tan(deg_to_rad(clampf(loc[0],-85.05,85.05))))/PI)*8192.
	return [Vector2i(floori(x),floori(z)),x-floor(x),z-floor(z)]
func local_point(loc):
	var info=project(loc)
	return relative(info[0])+Vector3(info[1]*side,0,info[2]*side)
func nearby_shapes(p):
	return zones.get(Vector2i(floori(p.x/56),floori(p.z/56)),[])
var drop_time=0
func drop_step():
	# Tiles left behind go one at a time, a moment apart, so there is no pause.
	if Time.get_ticks_msec()<drop_time: return
	for id in chunks.keys():
		if id in demands: continue
		for key in details.keys():
			if key[0]==id:
				drop_detail(key)
				drop_time=Time.get_ticks_msec()+25
				return
		var chunk=chunks[id][0]
		for cell in chunk.get_meta("filed",[]):
			if not zones.has(cell): continue
			var group=zones[cell].filter(func(w): return w[4]!=id)
			if group.is_empty(): zones.erase(cell)
			else: zones[cell]=group
		chunks[id][1].queue_free()
		chunks.erase(id)
		mine.forget_tile(id)
		drop_time=Time.get_ticks_msec()+200
		return
func register(chunk):
	var where=relative(chunk.base)
	if chunk.at!=where: chunk.index_shapes(where)
	chunk.set_meta("filed",chunk.cells.keys())
	for cell in chunk.cells:
		if zones.has(cell): zones[cell].append_array(chunk.cells[cell])
		else: zones[cell]=chunk.cells[cell]
	chunk.cells={}

func land_y(p):
	var id=tile_coord(p)
	if not chunks.has(id):
		if id==airport_id: return 35.
		if id==origin_id: return 90.
		return 0.
	var chunk=chunks[id][0]
	var v=p-relative(id)
	return chunk.height(Vector2(v.x,v.z))
func road_y(p,below):
	# Where wheels or feet stand: a bridge deck no higher than this, or the ground.
	var y=land_y(p)
	var c=chunks.get(tile_coord(p))
	if c==null or c[0].decks.is_empty(): return y
	var v=p-relative(tile_coord(p))
	var d=c[0].deck(Vector2(v.x,v.z),below)
	if d<=y: return y
	# Not where the bridge has been broken away.
	return y if mine!=null and mine.open.has(mine.cell(Vector3(p.x,d-.5,p.z))) else d
func water_y(p):
	# The surface of the water here, or -9999 where the ground is dry.
	var c=chunks.get(tile_coord(p))
	if c==null or c[0].sheet.is_empty(): return -9999.
	var v=p-relative(tile_coord(p))
	var q=Vector2(v.x,v.z)
	var y=c[0].surface(q)
	return y if y>c[0].height(q)+.03 else -9999.
func key_name(id,dem=false):
	return ("e%d_%d.bin" if dem else "v%d_%d.bin")%[posmod(id.x,16384),id.y]
func coarse_name(id): return "h%d_%d.bin"%[posmod(id.x,16384)>>2,id.y>>2]
func fine_name(id,k): return "f%d_%d.bin"%[posmod(id.x,16384)*2+k%2,id.y*2+int(k/2)]
func has_fine(id): return range(4).all(func(k): return FileAccess.file_exists(file_at(fine_name(id,k))))
func has_height(id):
	# Best first: four fine laser-survey tiles, then one ordinary tile, then the coarse one.
	if has_fine(id): return true
	if not range(4).any(func(k): return errors.has(fine_name(id,k))): return false
	return FileAccess.file_exists(file_at(key_name(id,true))) or (errors.has(key_name(id,true)) and FileAccess.file_exists(file_at(coarse_name(id))))

func file_at(k):
	if FileAccess.file_exists("res://seed/"+k): return "res://seed/"+k
	return "user://earth/"+k
func local_data(id):
	var path=file_at(key_name(id))
	var hpath=file_at(key_name(id,true))
	var deep=FileAccess.file_exists(hpath)
	if not deep: hpath=file_at(coarse_name(id))
	if FileAccess.file_exists(path) and has_fine(id):
		var all=Image.create(512,512,false,Image.FORMAT_RGB8)
		var good=true
		for k in 4:
			var one=Image.new()
			if one.load_png_from_buffer(FileAccess.get_file_as_bytes(file_at(fine_name(id,k))))!=OK or one.get_width()!=256: good=false
			else:
				one.convert(Image.FORMAT_RGB8)
				all.blit_rect(one,Rect2i(0,0,256,256),Vector2i(k%2,int(k/2))*256)
		if good: return [FileAccess.get_file_as_bytes(path),all,true]
	if not FileAccess.file_exists(path) or not FileAccess.file_exists(hpath): return []
	var img=Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(hpath))!=OK: return []
	return [FileAccess.get_file_as_bytes(path),img,deep]

func load_local(id):
	if chunks.has(id): return true
	var pair=local_data(id)
	if pair.is_empty(): return false
	attach_chunk(preload("res://chunk.gd").new().make(id,side,pair[0],pair[1],relative(id),pair[2]))
	return true
func terrain_mesh(chunk):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=chunk.ground_v
	arrays[Mesh.ARRAY_NORMAL]=chunk.ground_n
	arrays[Mesh.ARRAY_TEX_UV]=chunk.ground_uv
	arrays[Mesh.ARRAY_TEX_UV2]=chunk.ground_w
	arrays[Mesh.ARRAY_INDEX]=chunk.ground_i
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return m

var water_mat=ShaderMaterial.new()
var arrivals=[]
func attach_chunk(chunk):
	if chunks.has(chunk.base): return
	while not attach_part(chunk): OS.delay_usec(200)
func attach_part(chunk):
	# Returns true once every part of the tile is in the world.
	var id=chunk.base
	var stage=chunk.get_meta("stage",0)
	chunk.set_meta("stage",stage+1)
	if stage==0:
		chunk.set_meta("root",node(relative(id)))
		chunk.set_meta("streets",ImageTexture.create_from_image(chunk.mask))
		return false
	var root=chunk.get_meta("root")
	if stage==1:
		if chunk.walls_mesh!=null: mount(root,chunk.walls_mesh).material_override=world_mat
		return false
	if stage==2:
		if chunk.marks_mesh!=null:
			var stripes=mount(root,chunk.marks_mesh)
			stripes.visibility_range_end=side*1.25
			stripes.material_override=kerb_mat
			stripes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if chunk.span_mesh!=null: mount(root,chunk.span_mesh).material_override=kerb_mat
		return false
	if stage==3:
		for key in chunk.tree_far:
			var inst=many(root,far_trees[key.z],chunk.tree_far[key],false)
			inst.visibility_range_end=1800
			inst.set_meta("far_kind",key.z)
			if tile_gap(id)>LIGHT_AT: inst.multimesh.mesh=light_trees[key.z]
			inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk.tree_far.clear()
		if chunk.beacons.size() and worlds_ready:
			var data=PackedFloat32Array()
			for p in chunk.beacons: data.append_array(PackedFloat32Array([1,0,0,p.x,0,1,0,p.y,0,0,1,p.z]))
			many(root,life.beacon,data,false).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return false
	if stage==4:
		for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var nb=id+delta
			if not chunks.has(nb): continue
			var other=chunks[nb][0]
			var g=chunk.G
			for i in g+1:
				var a=i*(g+1)+(g if delta.x>0 else 0) if delta.x else i+((g+1)*g if delta.y>0 else 0)
				var b=i*(g+1)+(g if delta.x<0 else 0) if delta.x else i+((g+1)*g if delta.y<0 else 0)
				chunk.grid[a]=other.grid[b]
				if chunk.top.size() and other.top.size(): chunk.top[a]=other.top[b]
		chunk.seal_edges()
		chunk.water_edges()
		# The ground goes to the graphics card from another thread.
		chunk.set_meta("job",WorkerThreadPool.add_task(func(): chunk.set_meta("ground",terrain_mesh(chunk))))
		return false
	if not WorkerThreadPool.is_task_completed(chunk.get_meta("job")): return false
	WorkerThreadPool.wait_for_task_completion(chunk.get_meta("job"))
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://ground.gdshader")
	mat.set_shader_parameter("grass",tiles[3])
	mat.set_shader_parameter("paving",tiles[1])
	mat.set_shader_parameter("asphalt",tiles[0])
	mat.set_shader_parameter("grass_relief",reliefs[3])
	mat.set_shader_parameter("paving_relief",reliefs[1])
	mat.set_shader_parameter("asphalt_relief",reliefs[0])
	mat.set_shader_parameter("litter",preload("res://surf_litter.webp"))
	mat.set_shader_parameter("streets",chunk.get_meta("streets"))
	var terrain=mount(root,chunk.get_meta("ground"))
	terrain.material_override=mat
	terrain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pool=chunk.pool
	if pool!=null:
		var a1=[]
		a1.resize(Mesh.ARRAY_MAX)
		a1[Mesh.ARRAY_VERTEX]=pool[0]
		a1[Mesh.ARRAY_TEX_UV]=pool[1]
		a1[Mesh.ARRAY_INDEX]=pool[2]
		var up1=PackedVector3Array()
		up1.resize(pool[0].size())
		up1.fill(Vector3.UP)
		a1[Mesh.ARRAY_NORMAL]=up1
		var m1=ArrayMesh.new()
		m1.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a1)
		var sea1=mount(root,m1)
		sea1.material_override=water_mat
		sea1.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunks[id]=[chunk,root,terrain]
	register(chunk)
	# Nothing waits underground once the real height is known.
	for i in cars.size():
		var p=cars[i].position
		if i!=ride and tile_coord(p)==id and p.y<land_y(p)-.5: cars[i].position.y=land_y(p)
	if tile_coord(pos)==id and room==null and is_node_ready():
		if ride<0 or types[ride]==0:
			pos.y=land_y(pos)
			find_open(arriving)
			arriving=false
		elif ride>=0: pos.y=maxf(pos.y,land_y(pos)+5.)
		pending_landing=false
		map_notice=""
	print("Earth tile ",id," lots ",chunk.objects.size()," roads ",chunk.routes.size()," trees ",chunk.tree_p.size()," homes ",chunk.homes.size()," junctions ",chunk.control.filter(func(j): return j!=null and j.type==1).size()," built in ",chunk.took," ms")
	return true

func request_height(id):
	if range(4).any(func(k): return errors.has(fine_name(id,k))): request_data(id,true)
	else:
		for k in 4: request_data(id,true,k)
func request_data(id,h,part=-1):
	var k=key_name(id,h) if part<0 else fine_name(id,part)
	if pending.has(k) or pending.size()>=6 or errors.get(k,0)>Time.get_ticks_msec() or FileAccess.file_exists(file_at(k)): return
	var req=HTTPRequest.new()
	add_child(req)
	req.timeout=30
	req.body_size_limit=13000000
	pending[k]=req
	var x=posmod(id.x,16384)
	var y=id.y
	var url=template.replace("{z}","14").replace("{x}",str(x)).replace("{y}",str(y))
	if h: url="https://s3.amazonaws.com/elevation-tiles-prod/terrarium/14/%d/%d.png"%[x,y]
	if part>=0: url="https://s3.amazonaws.com/elevation-tiles-prod/terrarium/15/%d/%d.png"%[x*2+part%2,y*2+int(part/2)]
	req.request_completed.connect(func(result,status,headers,data):
		pending.erase(k)
		req.queue_free()
		if result==0 and status==200 and data.size()>0 and ((h and data[0]==137) or (not h and data[0] in [26,31])):
			var f=FileAccess.open("user://earth/"+k,FileAccess.WRITE)
			if f: f.store_buffer(data)
			live=true
		else:
			errors[k]=Time.get_ticks_msec()+25000
			if part>=0: return
			if tile_coord(pos)==id: map_notice="Map unavailable   •   T  Travel to an installed place"
			print("Tile unavailable ",k," status ",status," result ",result)
	)
	if req.request(url,net_headers)!=OK:
		req.queue_free()
		pending.erase(k)
		errors[k]=Time.get_ticks_msec()+30000
func stream_step(force=false):
	if room!=null: return
	for made in makers.keys():
		if makers[made][0].is_alive(): continue
		var complete=makers[made][0].wait_to_finish()
		makers.erase(made)
		if complete!=null and demands.has(complete.base) and absf(complete.side-side)<.001: arrivals.append(complete)
	if arrivals.size():
		# One piece of the new tile per frame, so driving stays smooth.
		var c=arrivals[0]
		if not demands.has(c.base) or chunks.has(c.base) or absf(c.side-side)>.001 or c.at!=relative(c.base):
			if c.has_meta("root") and is_instance_valid(c.get_meta("root")): c.get_meta("root").queue_free()
			arrivals.pop_front()
		elif attach_part(c): arrivals.pop_front()
		return
	if not force and Time.get_ticks_msec()<refresh_time: return
	refresh_time=Time.get_ticks_msec()+170
	var center=tile_coord(pos)
	if abs(center.x-anchor.x)>3 or abs(center.y-anchor.y)>3:
		rebase(center)
		center=tile_coord(pos)
	current_id=center
	if demands.is_empty() or demands[0]!=center:
		demands.clear()
		for j in range(-1,2):
			for i in range(-1,2):
				var key=center+Vector2i(i,j)
				if key.y>=0 and key.y<16384: demands.append(key)
		demands.sort_custom(func(a,b): return pos.distance_squared_to(relative(a)+Vector3(.5,0,.5)*side)<pos.distance_squared_to(relative(b)+Vector3(.5,0,.5)*side))
	drop_step()
	for id in demands:
		if chunks.has(id) or makers.has(id) or arrivals.any(func(c): return c.base==id): continue
		if not FileAccess.file_exists(file_at(key_name(id))) or not has_height(id):
			request_data(id,false)
			request_height(id)
			continue
		if makers.size()<2:
			var pair=local_data(id)
			if not pair.is_empty():
				var work=preload("res://chunk.gd").new()
				makers[id]=[Thread.new(),work]
				makers[id][0].start(work.make.bind(id,side,pair[0],pair[1],relative(id),pair[2]),Thread.PRIORITY_LOW)
func record_spot(n):
	if maxf(absf(n.position.x),absf(n.position.z))<side*6 or not n.has_meta("gps"): n.set_meta("gps",coordinates(n.position))
	return n.get_meta("gps")
func rebase(id):
	if anchor==id: return
	last_pop=Vector3.INF
	var old_anchor=anchor
	foliage_origin=Vector3.INF
	var point=coordinates(pos)
	var records=[]
	for c in cars: records.append([c,record_spot(c)])
	for b in builds: records.append([b[0],record_spot(b[0])])
	anchor=id
	indoors.reset()
	if mine!=null: mine.switch_region()
	side=tile_size(id) if id!=origin_id else 1871.3152137
	for obj in records:
		var v=local_point(obj[1])
		v.y=obj[0].position.y
		obj[0].position=v
	var moved=local_point(point)
	moved.y=pos.y
	pos=moved
	rotor_safe=pos
	for entry in chunks.values(): entry[1].queue_free()
	for key in details.keys(): drop_detail(key)
	gore.reset()
	action1.reset()
	traffic1.reset()
	if worlds_ready:
		if aboard!=null:
			aboard=null
			third=false
		life.reset()
		play.reset()
	chunks.clear()
	zones.clear()
	demands.clear()
	york=relative(origin_id)+Vector3(1567.701,0,762.424)
	var shift=york-Vector3(1567.701,0,762.424)
	york_lots=home_shapes.duplicate(true)
	for k in york_lots.size(): if york_lots[k].size()>6: york_lots[k][6]=home_shapes[k][6]
	for w in york_lots:
		w[0].position+=Vector2(shift.x,shift.z)
		w[3]=Transform2D(0,Vector2(shift.x,shift.z))*w[3]
	york_prev=york
	york_block.position=york-Vector3(1567.701,0,762.424)
	york_block.visible=abs(id.x-4772)<=2 and abs(id.y-6197)<=2
	spawn=york+Vector3(20,89,19)
	if abs(id.x-old_anchor.x)<=4 and abs(id.y-old_anchor.y)<=4: load_local(tile_coord(pos))
func trip(title):
	if room!=null: leave_room()
	var info=project(places[title])
	travel(pos)
	rebase(info[0])
	pos=Vector3(info[1]*side,0,info[2]*side)
	look=0
	yaw=.78 if title=="100 York" else .0
	pitch=.142 if title=="100 York" else 0.
	vy=0
	speed=0
	know_land(9.)
	arriving=title!="100 York"
	if load_local(info[0]):
		pos.y=land_y(pos)
		find_open(arriving)
		arriving=false
		pending_landing=false
		map_notice=""
	else:
		pending_landing=true
		map_notice="Loading "+title.left(42)+"    •    T  Travel"
	stream_step(true)
	update_cam()
func find_open(street=false):
	var id=tile_coord(pos)
	if not chunks.has(id): return
	# Arrivals go to the nearest street so nobody starts inside a courtyard.
	var clear=not blocked(pos) and clear_space(pos)
	if clear and not street: return
	var nearest_road=null
	var dist=170. if street else 70.
	for section in chunks[id][0].routes:
		var offset1=relative(id)
		var pt=Vector2(pos.x-offset1.x,pos.z-offset1.z)
		var curve=Geometry2D.get_closest_point_to_segment(pt,section[0],section[1])
		var dir=section[0].direction_to(section[1])
		for f in [-1,1]:
			var target1=curve+Vector2(dir.y,-dir.x)*(section[2]*.5+.65)*f
			if target1.distance_to(pt)>dist: continue
			var landing=offset1+Vector3(target1.x,0,target1.y)
			landing.y=land_y(landing)
			if not clear_space(landing): continue
			dist=target1.distance_to(pt)
			nearest_road=landing
			yaw=atan2(-dir.x,-dir.y)
	if nearest_road!=null:
		pos=nearest_road
		return
	if clear: return
	for radius in [1,2,4,6,9,14,19,28,38,52,72,110,160,220]:
		for j in 20:
			var p=pos+Vector3(cos(j*.31416),0,sin(j*.31416))*radius
			p.y=land_y(p)
			if clear_space(p):
				pos=p
				return
	pos.y=support(pos+Vector3.UP*1500)
func minable(n,made):
	# Building parts with an ordinary surface get one that can be dug away.
	for c in n.get_children(): minable(c,made)
	if not (n is MeshInstance3D or n is MultiMeshInstance3D) or n in cars: return
	var m=n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n.multimesh else null)
	if m==null or m.get_surface_count()!=1: return
	var old=n.material_override if n.material_override else m.surface_get_material(0)
	if not old is StandardMaterial3D or old.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED: return
	if not made.has(old):
		var s=ShaderMaterial.new()
		s.shader=preload("res://solid.gdshader")
		s.set_shader_parameter("tint",old.albedo_color)
		s.set_shader_parameter("gloss",old.roughness)
		s.set_shader_parameter("metal",old.metallic)
		if old.emission_enabled: s.set_shader_parameter("glow",Color(old.emission,old.emission_energy_multiplier))
		if old.albedo_texture and old.uv1_triplanar:
			s.set_shader_parameter("skin",old.albedo_texture)
			s.set_shader_parameter("skinned",1.)
			s.set_shader_parameter("grain",old.uv1_scale.x)
		made[old]=s
	n.material_override=made[old]
func planet_start():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://earth"))
	world_mat.shader=preload("res://walls.gdshader")
	world_mat.set_shader_parameter("facade",preload("res://facade.png"))
	world_mat.set_shader_parameter("brick",tiles[2])
	world_mat.set_shader_parameter("brick_relief",reliefs[2])
	world_mat.set_shader_parameter("facade_relief",preload("res://facade_relief.png"))
	world_mat.set_shader_parameter("paving",tiles[1])
	york=Vector3(1567.701,0,762.424)
	york_prev=york
	create_trees()
	props=preload("res://props.gd").new().make()
	preload("res://piece_plan.gd").ask()
	# The models that drive about in traffic are ready before the first car turns the corner.
	for name1 in ["bus","family","suv","supermini","electric","pickup","van","interceptor"]: Kit.ask(Kit.Plan.slug(name1))
	for k in TREES: far_trees.append(meshes["far"+str(k)])
	for k in TREES: light_trees.append(thinned(far_trees[k]))
	kerb_mat.shader=preload("res://marks.gdshader")
	water_mat.shader=preload("res://water.gdshader")
	load_local(origin_id)
	load_local(Vector2i(4773,6197))
	var start=get_child_count()
	drawing=true
	york_town()
	drawing=false
	home_shapes=york_lots.duplicate(true)
	york_block=node(Vector3.ZERO)
	for j in range(get_child_count()-2,start-1,-1):
		var child=get_child(j)
		if child not in cars and child not in locals and child not in york_cars: child.reparent(york_block,false)
	minable(york_block,{})
	for i in 44: active_pop.append(person(Vector3.ZERO,i))
	for i in 40: driving_pop.append(vehicle(Vector3.ZERO,0,"d9a514" if i in [3,17,29] else ("23627a" if i%13==5 else street_paints[i*5%12]),0,true,"bus" if i%13==5 else ""))
	traffic1.setup(self,driving_pop,active_pop)
	var req=HTTPRequest.new()
	add_child(req)
	req.timeout=12
	req.request_completed.connect(func(result,status,headers,b):
		if status==200:
			var data=JSON.parse_string(b.get_string_from_utf8())
			if data is Dictionary and data.has("tiles") and data.tiles.size() and str(data.tiles[0]).begins_with("https://tiles.openfreemap.org/planet/"):
				template=data.tiles[0]
		req.queue_free()
	)
	req.request("https://tiles.openfreemap.org/planet",net_headers)
func _exit_tree():
	for m in makers.values(): m[0].wait_to_finish()
	makers.clear()
	if detail_worker.is_started(): detail_worker.wait_to_finish()
	indoors.finish()
	if play.thinker.is_started(): play.thinker.wait_to_finish()
	if grass_worker.is_started(): grass_worker.wait_to_finish()
	# The muzzle flash hangs on a gun only while one is held. Left over, it crashed the game as it closed.
	if arms.glow.get_parent()==null: arms.glow.free()

var traffic1=preload("res://traffic.gd").new()
var props
var kerb_mat=ShaderMaterial.new()
var far_trees=[]
var light_trees=[]
var veil_trees=[]
var tree_look_at=0.
var details={}
var detail_worker=Thread.new()
var detail_key
var detail_work
var detail_time=0
var grass_worker=Thread.new()
var grass_at=Vector3.INF
var grass_node
var kerbside={}
func many(parent,m,data,custom=true):
	# One MultiMesh from a ready-made buffer.
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=custom
	mm.use_custom_data=custom
	mm.mesh=m
	mm.instance_count=data.size()/(20 if custom else 12)
	mm.buffer=data
	var inst=MultiMeshInstance3D.new()
	inst.multimesh=mm
	parent.add_child(inst)
	return inst
func drop_detail(key):
	var row=details[key]
	if row[0]: row[0].queue_free()
	for spot in row[1]: kerbside.erase(spot)
	details.erase(key)
func detail_step():
	indoors.step(get_process_delta_time())
	tree_look_at-=get_process_delta_time()
	if tree_look_at<=0.:
		tree_look_at=.5
		ease_trees()
	# Small things exist only close to the player; one cell is built at a time.
	if detail_worker.is_started() and not detail_worker.is_alive():
		var made=detail_worker.wait_to_finish()
		if details.has(detail_key) and details[detail_key][2]==made.c: attach_detail(detail_key,made)
		return
	if Time.get_ticks_msec()<detail_time: return
	detail_time=Time.get_ticks_msec()+60
	var want=[]
	if room!=null: return
	var high=pos.y-land_y(pos)
	for id in chunks:
		var c=chunks[id][0]
		var q=pos-relative(id)
		var size=side/c.CELLS
		for j in range(maxi(0,int((q.z-250)/size)),mini(c.CELLS,int((q.z+250)/size)+1)):
			for i in range(maxi(0,int((q.x-250)/size)),mini(c.CELLS,int((q.x+250)/size)+1)):
				var gap=Vector2(maxf(maxf(i*size-q.x,q.x-(i+1)*size),0),maxf(maxf(j*size-q.z,q.z-(j+1)*size),0)).length()
				if gap<235 and high<260: want.append([gap,[id,Vector2i(i,j)]])
	want.sort_custom(func(a,b): return a[0]<b[0])
	var keep={}
	for w in want: keep[w[1]]=true
	for key in details.keys():
		if not keep.has(key):
			var c=chunks[key[0]][0]
			var size=side/c.CELLS
			var q=pos-relative(key[0])-Vector3(key[1].x+.5,0,key[1].y+.5)*size
			if Vector2(q.x,q.z).length()>420 or high>300: drop_detail(key)
	var budget=3
	for w in want:
		var key=w[1]
		if not details.has(key):
			details[key]=[near_trees(key),[],chunks[key[0]][0],false,[]]
			budget-=1
			if budget==0: break
	if detail_worker.is_started(): return
	for w in want:
		var key=w[1]
		if details.has(key) and not details[key][3]:
			detail_key=key
			detail_work=preload("res://detail.gd").new()
			detail_worker.start(detail_work.make.bind(details[key][2],key[1]),Thread.PRIORITY_LOW)
			return
func redraw_trees(id,cell):
	# One tree fewer: its patch is drawn again.
	foliage_origin=Vector3.INF
	var row=details.get([id,cell])
	if row==null: return
	for n in row[0].get_children():
		if n.has_meta("trees"): n.queue_free()
	fill_trees([id,cell],row[0])
func near_trees(key):
	var c=chunks[key[0]][0]
	var root=Node3D.new()
	chunks[key[0]][1].add_child(root)
	fill_trees(key,root)
	return root
func fill_trees(key,root):
	var c=chunks[key[0]][0]
	var data={}
	for i in c.tree_cells.get(key[1],[]):
		var p=c.tree_p[i]
		var h=c.tree_h[i]
		var b=Basis(Vector3.UP,p.x+2*p.z).scaled_local(Vector3(h*.95,h,h*.95))
		var k=c.tree_k[i]
		if not data.has(k): data[k]=PackedFloat32Array()
		data[k].append_array(PackedFloat32Array([b.x.x,b.y.x,b.z.x,p.x,b.x.y,b.y.y,b.z.y,p.y,b.x.z,b.y.z,b.z.z,p.z]))
	for k in data:
		var full=many(root,meshes["tree"+str(k)],data[k],false)
		full.set_meta("trees",1)
		full.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The shadow comes from the simple shape of the same tree.
		var veil=many(root,veil_trees[k],data[k],false)
		veil.set_meta("trees",1)
		veil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
const LIGHT_AT=230.
func tile_gap(id):
	# Distance from the player to the nearest edge of a tile, 0 inside it.
	var q=pos-relative(id)
	return Vector2(maxf(0.,maxf(-q.x,q.x-side)),maxf(0.,maxf(-q.z,q.z-side))).length()
func ease_trees():
	# Tiles further off draw their trees with a third of the leaves, each a little larger.
	var limit=LIGHT_AT if indoors.at(pos)==null else 1.
	for id in chunks:
		var root=chunks[id][1]
		var gap=tile_gap(id)
		var was=root.get_meta("light_trees",gap>LIGHT_AT)
		var now=gap>(limit-40. if was and limit>40. else limit)
		root.set_meta("light_trees",now)
		if now==was: continue
		for n in root.get_children():
			if n.has_meta("far_kind"): n.multimesh.mesh=(light_trees if now else far_trees)[n.get_meta("far_kind")]
func thinned(m):
	var a=m.surface_get_arrays(0)
	var v=a[Mesh.ARRAY_VERTEX]
	var c=a[Mesh.ARRAY_COLOR]
	var u=a[Mesh.ARRAY_TEX_UV]
	var nn=a[Mesh.ARRAY_NORMAL]
	var idx=a[Mesh.ARRAY_INDEX]
	if idx==null or idx.is_empty(): idx=PackedInt32Array(range(v.size()))
	var out=[PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedVector2Array()]
	var i=0
	var card=0
	while i<idx.size():
		var leaf=c[idx[i]].a>.5 and i+5<idx.size()
		var n=6 if leaf else 3
		var keep=true
		var mid=Vector3.ZERO
		if leaf:
			keep=card%3==0
			card+=1
			mid=(v[idx[i]]+v[idx[i+2]])*.5
		if keep:
			for j in n:
				var q=idx[i+j]
				out[0].append(mid+(v[q]-mid)*1.6 if leaf else v[q])
				out[1].append(nn[q])
				out[2].append(c[q])
				out[3].append(u[q])
		i+=n
	var b=[]
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX]=out[0]
	b[Mesh.ARRAY_NORMAL]=out[1]
	b[Mesh.ARRAY_COLOR]=out[2]
	b[Mesh.ARRAY_TEX_UV]=out[3]
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,b)
	mesh.surface_set_material(0,m.surface_get_material(0))
	return mesh
const reach={"mast":430,"arm":430,"head":430,"pole":400,"polelamp":330,"lamp":380,"wires":260,"transformer":260,"stop":260,"shelter":300,"panel":240,"picket":240,"iron":220,"hedge":240}
func attach_detail(key,made):
	var row=details[key]
	row[3]=true
	var root=row[0]
	var insts={}
	row.append(insts)
	row.append(made.groups)
	for name in made.groups:
		var inst=many(root,props.meshes[name],made.groups[name])
		insts[name]=inst
		inst.visibility_range_end=reach.get(name,210)
		if name in ["wires","stop_text","limit25","limit35","limit45","number25","number35","number45","blade"]: inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if made.kit.v.size():
		var house=mount(root,made.kit.mesh(props.mat))
		house.visibility_range_end=235
	for l in made.labels:
		var text=Label3D.new()
		root.add_child(text)
		text.position=l[0]
		text.rotation.y=l[1]
		text.text=l[2]
		text.pixel_size=l[3]
		text.font_size=52
		text.outline_size=0
		text.modulate=l[4]
		text.double_sided=false
		text.shaded=l[3]<.004
		text.visibility_range_end=95
	var offset=relative(key[0])
	breaks.fresh(row,offset)
	indoors.fresh()
	var g2=coordinates(offset+Vector3(side*.5,0,side*.5))
	var here2=Country.find(g2[0],g2[1])
	for car in made.parked:
		var at=offset+car[0]
		if at.distance_to(pos)<4.5: continue
		var n=node(car[0],root)
		var mix=Country.MIX[here2[0]]
		var kind=mix[car[2]%mix.size()]
		var tint1=street_paints[(car[2]>>5)%12] if kind!="cab" else Country.TAXI.uk
		if here2[1]: car[1]+=PI
		sedan(n,tint1,true,kind)
		traffic1.seat(n,at,car[1])
		n.position-=offset
		var spot=Vector2i(floori(at.x/6),floori(at.z/6))
		if kerbside.has(spot):
			n.queue_free()
			continue
		kerbside[spot]=[at,car[1],n,kind,tint1]
		row[1].append(spot)
	for v in made.lights: row[4].append(offset+v)
func parked_at(p,radius):
	# The parked car that touches this point, if any.
	var cell=Vector2i(floori(p.x/6),floori(p.z/6))
	for i in range(-1,2):
		for j in range(-1,2):
			var car=kerbside.get(cell+Vector2i(i,j))
			if car==null: continue
			var d=p-car[0]
			if d.y>1.45 or d.y<-1.7: continue
			var q=d.rotated(Vector3.UP,-car[1])
			if absf(q.x)<.92+radius and absf(q.z)<2.35+radius: return cell+Vector2i(i,j)
	return null
func driver_at():
	# Somebody else's car, slow enough to pull open the door.
	for d in traffic1.drivers:
		if d.on and not d.get("wreck",false) and d.n.visible and d.n.position.distance_squared_to(pos)<200. and reach_to(d.n)<3.9 and action1.speed_of({"n":d.n,"kind":"driver","d":d}).length()<7.: return d
	return null
func take_over(d):
	var at1=d.n.position
	var turn1=d.n.rotation.y
	var model=d.n.get_meta("model","Family sedan")
	var n=vehicle(at1,0,d.n.get_meta("tint","8b9097"),turn1,false,model)
	n.set_meta("bare",true)
	for i in fleet.size():
		if fleet[i][0]==model:
			n.set_meta("catalog",i)
			break
	# Its driver comes back later in another car.
	d.on=false
	d.land=""
	d.n.visible=false
	gore.scare(at1,14.)
	return cars.size()-1
func borrow(spot):
	# Turns a parked car into one that can be driven.
	var car=kerbside[spot]
	kerbside.erase(spot)
	var model=car[2].get_meta("model",car[3])
	car[2].queue_free()
	var n=vehicle(car[0],0,car[4],car[1],false,model)
	n.set_meta("bare",true)
	for i in fleet.size():
		if mode(i)==0 and (fleet[i][0]==model or car_kind(fleet[i][1],i)==model) and fleet[i][1] not in ["bike","scooter","touring","quad","tank"]:
			n.set_meta("catalog",i)
			break
	return cars.size()-1
func grow_grass(list,p,origin):
	var data=PackedFloat32Array()
	var r=RandomNumberGenerator.new()
	var step=.5
	for j in range(floori((p.z-27)/step),floori((p.z+27)/step)):
		for i in range(floori((p.x-27)/step),floori((p.x+27)/step)):
			r.seed=(i+origin.x*2531)*73856093^(j+origin.y*2531)*19349663
			var q=Vector2(i+r.randf(),j+r.randf())*step
			if q.distance_squared_to(Vector2(p.x,p.z))>729: continue
			for row in list:
				var v=q-Vector2(row[1].x,row[1].z)
				if v.x<0 or v.y<0 or v.x>=side or v.y>=side: continue
				var tint=row[0].soil(v)
				if tint.r>.06 or tint.g>.6 or row[0].built(v): break
				var s=r.randf_range(.75,1.3)
				var a=r.randf()*TAU
				data.append_array(PackedFloat32Array([cos(a)*s,0,sin(a)*s,q.x,0,s*r.randf_range(.7,1.2),0,row[0].height(v)-.055,-sin(a)*s,0,cos(a)*s,q.y]))
				break
	return [data,anchor]
func grass_step():
	if grass_worker.is_started():
		if grass_worker.is_alive(): return
		var made=grass_worker.wait_to_finish()
		if grass_node: grass_node.queue_free()
		grass_node=null
		if made[1]==anchor and made[0].size():
			grass_node=many(self,props.meshes["grass"],made[0],false)
			grass_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if room!=null or pos.distance_to(grass_at)<5 or pos.y>land_y(pos)+30 or absf(speed)>32: return
	var list=[]
	for id in chunks:
		var q=pos-relative(id)
		if q.x>-40 and q.z>-40 and q.x<side+40 and q.z<side+40: list.append([chunks[id][0],relative(id)])
	if list.is_empty(): return
	grass_at=pos
	grass_worker.start(grow_grass.bind(list,pos,anchor),Thread.PRIORITY_LOW)


var last_pop=Vector3.INF
var nearby_labels=[]
func plant_near():
	if room==null and pos.distance_to(foliage_origin)>23. and chunks.has(tile_coord(pos)): leaf_detail()
	if room!=null or not chunks.has(tile_coord(pos)) or pos.distance_to(last_pop)<86: return
	last_pop=pos
	current_id=tile_coord(pos)
	for n in nearby_labels: n.queue_free()
	nearby_labels.clear()
	var seen={}
	for id in chunks:
		var data=chunks[id][0]
		for desc in data.names:
			if desc[2]!="place": continue
			var p=relative(id)+Vector3(desc[0].x,0,desc[0].y)
			p.y=land_y(p)
			if p.distance_to(pos)>210 or seen.has(desc[1]) or nearby_labels.size()>65: continue
			seen[desc[1]]=true
			var nameplate=Label3D.new()
			add_child(nameplate)
			nameplate.text=desc[1]
			nameplate.position=p+Vector3.UP*(3.6 if desc[2]=="transportation_name" else 5.8)
			nameplate.font_size=44
			nameplate.pixel_size=.0062
			nameplate.outline_size=8
			nameplate.modulate=Color(1.,.97,.9,.72)
			nameplate.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			nameplate.visibility_range_end=67
			nearby_labels.append(nameplate)
func add_limb(st,p,q,r,c,taper=.55,sides=6):
	var d=q-p
	var right=d.normalized().cross(Vector3.RIGHT if absf(d.normalized().x)<.9 else Vector3.UP).normalized()*r
	var front=d.normalized().cross(right).normalized()*r
	var bark=Color(c,0.)
	for j in sides:
		var a=j*TAU/sides
		var b=(j+1)*TAU/sides
		var u=right*cos(a)+front*sin(a)
		var v=right*cos(b)+front*sin(b)
		for row in [[p+u,u,0],[p+v,v,0],[q+taper*v,v,1],[p+u,u,0],[q+taper*v,v,1],[q+taper*u,u,1]]:
			st.set_color(bark)
			st.set_uv(Vector2((j if row[1]==u else j+1)/float(sides),row[2]))
			st.set_normal(row[1].normalized())
			st.add_vertex(row[0])
func add_leaves(st,p,facing,up,size,c,pine,normal):
	var f=facing.normalized()
	var across=f.cross(up)
	if across.length()<.05: across=f.cross(Vector3(.31,.2,.93))
	across=across.normalized()*size
	var along=across.cross(f).normalized()*size
	var left=.5 if pine else 0.
	for k in [0,1,2,0,2,3]:
		var x=[-1,1,1,-1][k]
		var y=[-1,-1,1,1][k]
		st.set_color(Color(c,1.))
		st.set_uv(Vector2(left+.25+x*.245,.5+y*.49))
		st.set_normal((normal+(across*x+along*y)*.9).normalized())
		st.add_vertex(p+across*x+along*y)

const TreePlan=preload("res://tree_plan.gd")
const TREES=65
func create_trees():
	# Grown once by work/bake_trees.gd. The first shape is what you see everywhere, the second adds finer
	# foliage and twigs to the trees closest to the player, the third is the light one for the distance.
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://leaf.gdshader")
	mat.set_shader_parameter("bark",preload("res://surf_bark.webp"))
	mat.set_shader_parameter("bark_relief",preload("res://surf_bark_r.webp"))
	mat.set_shader_parameter("leaves",preload("res://leaves.png"))
	mat.set_shader_parameter("span",Vector2(0,115))
	var far_mat=mat.duplicate()
	far_mat.set_shader_parameter("span",Vector2(115,99999))
	var veil_mat=mat.duplicate()
	for k in TREES:
		var row=[]
		for i in 3:
			var m=load("res://trees/%d_%d.res"%[k,i])
			m.surface_set_material(0,far_mat if i==2 else mat)
			row.append(m)
		meshes["tree"+str(k)]=row[0]
		tree_types.append(row[1])
		meshes["far"+str(k)]=row[2]
		var veil=row[2].duplicate()
		veil.surface_set_material(0,veil_mat)
		veil_trees.append(veil)
func destination_search(value):
	if page!="grid" or tab!=4: return
	var query=value.strip_edges()
	if query=="": return
	if filtered.size()>0:
		choose(filtered[0])
		return
	var pieces=query.split(",")
	if pieces.size()==2 and pieces[0].strip_edges().is_valid_float() and pieces[1].strip_edges().is_valid_float():
		add_trip(query,float(pieces[0]),float(pieces[1]))
		return
	if is_instance_valid(search_request): return
	map_notice="Looking up "+query.left(40)
	search_request=HTTPRequest.new()
	add_child(search_request)
	search_request.timeout=12
	search_request.request_completed.connect(func(result,status,headers,b):
		search_request.queue_free()
		if tab!=4 or page!="grid" or edit.text.strip_edges()!=query: return
		if status==200:
			var obj=JSON.parse_string(b.get_string_from_utf8())
			if obj is Dictionary and obj.has("features") and obj.features.size()>0:
				var pt=obj.features[0].geometry.coordinates
				add_trip(query,pt[1],pt[0])
				return
		map_notice="No result. Try a place with a country, or decimal latitude, longitude."
	)
	search_request.request("https://photon.komoot.io/api/?limit=1&q="+query.uri_encode(),net_headers)
func add_trip(query,lat,lon):
	if abs(lat)>85.05 or abs(lon)>180:
		map_notice="Enter latitude within 85.05° of the equator, longitude within 180°."
		return
	places[query]=[lat,lon]
	prepare()
	close()
	trip(query)
func map_ui():
	var point=pos if room==null else outside_pos
	var loc=coordinates(point)
	menus.veil(.90)
	menus.head("Map")
	menus.text(42,152,play.street,22,"eef2f3",menus.heavy)
	menus.text(42,176,play.area,15,menus.MUTED)
	for r1 in [["Latitude","%.5f°"%loc[0],222],["Longitude","%.5f°"%loc[1],252],["North","Up",282]]:
		menus.text(42,r1[2],r1[0],14,menus.MUTED)
		menus.text(290,r1[2],r1[1],15,"eef2f3",null,true)
	menus.text(42,330,"Right click a place in Travel",14,menus.MUTED)
	menus.text(42,350,"to pin it on this map.",14,menus.MUTED)
	var ctr=Vector2(777,396)
	var scale1=.39
	var frame=Rect2(325,134,898,528)
	box(321,130,906,536,"2a3d37",5)
	for id in chunks:
		var chunk=chunks[id][0]
		var at=relative(id)-point
		var offset1=ctr+Vector2(at.x,at.z)*scale1
		for path in chunk.routes:
			var a=offset1+path[0]*scale1
			var b=offset1+path[1]*scale1
			if frame.has_point(a) and frame.has_point(b): ui.draw_line(a,b,Color("d4d3b9"),maxf(1,path[2]*scale1))
		for w in chunk.objects:
			var r=Rect2(offset1+w[0].position*scale1,w[0].size*scale1)
			if frame.encloses(r): ui.draw_rect(r,Color("738181"))
		var used=[]
		for desc in chunk.names:
			var v=offset1+desc[0]*scale1
			if not frame.grow(-48).has_point(v) or desc[2]=="poi": continue
			var cell=Vector2i(v/Vector2(97,41))
			if cell in used: continue
			used.append(cell)
			label(v.x-29,v.y,desc[1].left(18),12)
	ui.draw_circle(ctr,7,Color(lime))
	ui.draw_line(ctr,ctr+Vector2(0,-23).rotated(-yaw),Color(lime),5)
	if places.has(pin):
		var pt=local_point(places[pin])-point
		ui.draw_circle(ctr+(Vector2(pt.x,pt.z)*scale1).limit_length(281),8,Color(red))
		menus.text(42,400,"Pinned: "+pin.left(26),15,red)
	menus.foot([["Esc","Back"],["T","Travel"]])
	label(330,680,"OpenFreeMap   •   © OpenMapTiles    •    © OpenStreetMap contributors   /   openstreetmap.org/copyright    •    Mapzen terrain   /   USGS 3DEP",10,"93a0a7")
func flight_check():
	await get_tree().process_frame
	if "--audio-check" in OS.get_cmdline_user_args():
		for id in [york_car,starter_plane+1,starter_plane,-1]:
			ride=id
			pos=cars[id].position if id>=0 else spawn
			if id==starter_plane: pos=spawn+Vector3.UP*180
			if id<0:
				equip(3)
				gun_sound.stream=sounds[4]
				gun_sound.play()
			for frame in 68: await get_tree().process_frame
			print("Audio ",id," ",AudioServer.get_bus_peak_volume_left_db(0,0)," ",AudioServer.output_device)
		finish()
		return
	if "--route-check" in OS.get_cmdline_user_args():
		await verify_world()
		return
	runway_reset()
	test_key(KEY_W,true)
	for i in 16:
		if i==6 or i==14: test_scroll(MOUSE_BUTTON_WHEEL_DOWN)
		if i==10: test_scroll(MOUSE_BUTTON_WHEEL_UP)
		for j in 60: await get_tree().process_frame
		print("FLIGHT ",i," speed ",speed," altitude ",pos.y-land_y(pos)," W held ",Input.is_key_pressed(KEY_W)," focus ",get_window().has_focus()," page [",page,"]")
		# Windows releases the test key when another window comes to the front.
		if not Input.is_key_pressed(KEY_W): test_key(KEY_W,true)
	test_key(KEY_W,false)
	finish()
func verify_world():
	savefile="user://city-qa.bin"
	print("SPAWN ",coordinates(pos)," blocked ",blocked(pos)," arsenal ",entries[2].size()," slots ",entries[3].size()," fleet ",entries[0].size()+entries[1].size())
	travel(york_ground(9.8,5.8),.915)
	interact()
	print("ENTER ",room!=null)
	pos=inside+Vector3(3.81,0,-2.8)
	interact()
	print("SHELF ",entries[3][quick[0]][0])
	build(inside+Vector3(1,0,1),4)
	leave_room()
	interact()
	print("ROOM REENTRY ",builds.size())
	leave_room()
	travel(Vector3(side-1,0,737),-PI*.5)
	for j in 300:
		pos.z=650+j
		pos.y=land_y(pos)
		if not blocked(pos) and not blocked(pos+Vector3.RIGHT*2): break
	var start=tile_coord(pos)
	test_key(KEY_W,true)
	for j in 40: drive(1./60)
	test_key(KEY_W,false)
	print("WALK ",start," to ",tile_coord(pos)," height ",pos.y," blocked ",blocked(pos))
	trip("100 York")
	ride=starter_plane+1
	pos=york_ground(0,0)+Vector3.UP*13
	yaw=0
	rotor_id=-1
	var wedged=rotor_hits(pos)
	helicopter(.016)
	print("ROTOR blocked ",wedged," clear ",not rotor_hits(pos))
	recover()
	print("RECOVERY ",not rotor_hits(pos)," altitude ",pos.y-land_y(pos))
	travel(spawn,.78)
	pitch=-.59
	pack_select(4)
	edit_block(2)
	print("BUILD ",builds.size()," quick ",quick.size())
	if builds.size():
		var q=builds.back()[0].position
		var delta=q+Vector3.UP*.75-pos-Vector3.UP*1.56
		yaw=atan2(-delta.x,-delta.z)
		pitch=asin(delta.normalized().y)
		edit_block(3)
		edit_block(1)
		print("PICK REMOVE ",builds.size()," selected ",selection)
	for title in ["Times Square","London","Paris","Sydney","Shibuya","100 York"]:
		trip(title)
		print("PLACE ",title," ",coordinates(pos)," loaded ",chunks.has(tile_coord(pos))," blocked ",blocked(pos))
	quick[7]=7
	save_game()
	quick[7]=44
	resume_game()
	print("RESUME ",quick[7]," indoor objects ",room_items.size()," sound muted ",muted)
	if "--online" in OS.get_cmdline_user_args():
		trip("San Francisco")
		var end=Time.get_ticks_msec()+26000
		while pending_landing and Time.get_ticks_msec()<end: await get_tree().process_frame
		print("ONLINE ",tile_coord(pos)," loaded ",chunks.has(tile_coord(pos))," live ",live," status ",map_notice)
	finish()

func credits():
	menus.veil(.92)
	menus.head("Credits")
	var lines=FileAccess.get_file_as_string("res://Map credits.txt").split("\n")
	var tall=minf(25.,540./maxf(1.,lines.size()))
	for i in lines.size(): menus.text(42,146+i*tall,lines[i],int(minf(16.,tall*.72)),lime if i==0 else "dfe5e7")
	menus.foot([["Esc","Back"]])

func clear_space(p):
	if blocked(p): return false
	for dir in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var q=p+dir*1.72
		q.y=land_y(q)
		if blocked(q) or absf(q.y-p.y)>1.08: return false
	return true
func leaf_detail():
	# Finer foliage on the trees closest to the player.
	foliage_origin=pos
	for n in leaf_nodes: n.queue_free()
	leaf_nodes.clear()
	var options=[]
	for id in chunks:
		var c=chunks[id][0]
		var q=pos-relative(id)
		var size=side/c.CELLS
		for j in range(maxi(0,int((q.z-75)/size)),mini(c.CELLS,int((q.z+75)/size)+1)):
			for i in range(maxi(0,int((q.x-75)/size)),mini(c.CELLS,int((q.x+75)/size)+1)):
				for t in c.tree_cells.get(Vector2i(i,j),[]):
					var gap=c.tree_p[t].distance_squared_to(q)
					if gap<5600: options.append([gap,c,t,id])
	options.sort_custom(func(a,b): return a[0]<b[0])
	for j in mini(options.size(),46):
		var c=options[j][1]
		var t=options[j][2]
		var p=c.tree_p[t]
		var h=c.tree_h[t]
		var obj=mount(self,tree_types[c.tree_k[t]])
		obj.transform=Transform3D(Basis(Vector3.UP,p.x+2*p.z).scaled_local(Vector3(h*.95,h,h*.95)),relative(options[j][3])+p)
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		leaf_nodes.append(obj)
