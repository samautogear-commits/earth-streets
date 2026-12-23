extends Node
# The showroom: one stage with the same light, camera and turntable for every vehicle.
const VIC=-7
var town
var view=SubViewport.new()
var cam=Camera3D.new()
var table=Node3D.new()
var twin=Node3D.new()
var floor1=MeshInstance3D.new()
var env=Environment.new()
var shown=-999
var model
var size=Vector3(2,1.5,5)
var turn=.62
var tilt=.17
var zoom=1.
var idle=0.
var held=false
var spinners=[]
func setup(owner):
	town=owner
	add_child(view)
	view.size=Vector2i(1920,1080)
	view.own_world_3d=true
	view.msaa_3d=Viewport.MSAA_4X
	view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	env.background_mode=Environment.BG_SKY
	env.background_color=Color(.022,.025,.030)
	env.sky=Sky.new()
	env.sky.radiance_size=Sky.RADIANCE_SIZE_256
	env.sky.sky_material=ShaderMaterial.new()
	env.sky.sky_material.shader=preload("res://studio_sky.gdshader")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy=1.
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_exposure=1.12
	env.adjustment_enabled=true
	env.adjustment_contrast=1.16
	env.adjustment_saturation=1.16
	env.ssao_enabled=true
	env.ssao_radius=.6
	env.ssao_intensity=2.2
	env.glow_enabled=true
	env.glow_intensity=.28
	env.glow_hdr_threshold=2.6
	env.fog_enabled=false
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_light_color=Color(.022,.025,.030)
	env.fog_sky_affect=0.
	view.add_child(cam)
	cam.environment=env
	cam.fov=26.
	cam.near=.05
	for l in [[Vector3(-1.05,.5,0),1.15,true,Color(1.,.97,.93)],[Vector3(-.35,-2.3,0),.8,false,Color(.80,.89,1.)],[Vector3(-.28,2.5,0),.55,false,Color(1.,.90,.78)]]:
		var s=DirectionalLight3D.new()
		view.add_child(s)
		s.rotation=l[0]
		s.light_energy=l[1]
		s.shadow_enabled=l[2]
		s.light_color=l[3]
		s.shadow_blur=2.2
		s.directional_shadow_max_distance=60.
	view.add_child(table)
	view.add_child(twin)
	twin.scale=Vector3(1,-1,1)
	# Dark polished floor: the mirrored twin shows faintly through it.
	view.add_child(floor1)
	floor1.mesh=PlaneMesh.new()
	floor1.mesh.size=Vector2(400,400)
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="shader_type spatial;render_mode cull_disabled;uniform float ring=3.;varying vec3 p;void vertex(){p=VERTEX;}void fragment(){float r=length(p.xz);float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);ALBEDO=vec3(.010,.011,.013);ROUGHNESS=.55;SPECULAR=.10;ALPHA=mix(.94,.72,f)*(1.-smoothstep(ring*1.0,ring*3.2,r));float line=smoothstep(.018,.0,abs(r-ring));EMISSION=vec3(.80,1.,.22)*line*.55;}"
	floor1.material_override=m
func lamps(on):
	# Shows that every lamp works: headlights, tail lamps and brake lights.
	for g in [table,twin]:
		for c in g.get_children():
			for m in c.find_children("*","MeshInstance3D",true,false):
				if shown==VIC:
					for s in m.mesh.get_surface_count() if m.mesh else 0:
						var mat=m.get_active_material(s)
						if mat is ShaderMaterial:
							mat.set_shader_parameter("beams",1. if on else 0.)
							mat.set_shader_parameter("brake",.7 if on else 0.)
				else:
					m.set_instance_shader_parameter("beams",1. if on else 0.)
					m.set_instance_shader_parameter("brake",.7 if on else 0.)
# In the menu the vehicle stands right of the list.
var beside=false
func clear():
	for g in [table,twin]:
		for c in g.get_children():
			g.remove_child(c)
			c.free()
	spinners=[]
	model=null
	shown=-999
func make(id):
	# The vehicle itself, not added to the ones that stand in the streets.
	var n
	if id==VIC:
		n=Node3D.new()
		var body=MeshInstance3D.new()
		body.mesh=load("res://vic_near.res")
		n.add_child(body)
		town.gfx.ground(n)
		for w in town.Vic.WHEELS:
			var wheel=MeshInstance3D.new()
			wheel.mesh=load("res://vic_wheel.res")
			wheel.position=Vector3(w[0],town.Vic.RADIUS,w[1])
			if w[0]<0: wheel.rotation.y=PI
			n.add_child(wheel)
		return n
	n=town.customize(id,Vector3.ZERO,0.)
	town.cars.pop_back()
	town.types.pop_back()
	town.rotors.pop_back()
	n.get_parent().remove_child(n)
	return n
func bounds(n,at=Transform3D.IDENTITY,box=null,rotors=true):
	for c in n.get_children():
		# A spinning rotor is wider than the machine: it may run out of the picture.
		if not rotors and not c is MeshInstance3D: continue
		if not c is Node3D or not c.visible: continue
		var t=at*c.transform
		if c is MeshInstance3D and c.mesh and c.mesh!=town.gfx.patch and c.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and c.visibility_range_begin<1.:
			var b=t*c.get_aabb()
			box=b if box==null else box.merge(b)
		box=bounds(c,t,box)
	return box
func show_vehicle(id):
	if id==shown: return
	clear()
	shown=id
	for g in [table,twin]:
		var n=make(id)
		g.add_child(n)
		n.position=Vector3.ZERO
		n.rotation=Vector3.ZERO
		only_near(n,g==twin)
		if g==table: model=n
	var b=bounds(model,model.transform,null,id==VIC or town.mode(id)!=2)
	if id!=VIC and town.mode(id)==2: b.size.y=maxf(b.size.y,3.2)
	if b==null: b=AABB(Vector3(-1,0,-2),Vector3(2,1.5,4))
	size=b.size
	model.position=Vector3(-b.get_center().x,-b.position.y,-b.get_center().z)
	twin.get_child(0).position=model.position
	turn=.62
	tilt=.17
	zoom=1.
	idle=0.
	aim()
func only_near(n,flat=false):
	# No far models in here, however big the vehicle is.
	for c in n.get_children():
		if c is GeometryInstance3D:
			if c.visibility_range_begin>1.: c.visible=false
			c.visibility_range_end=0.
			if flat: c.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		only_near(c,flat)
func aim():
	var long=Vector2(size.x,size.z).length()
	var far=maxf(1.7+long*1.10,size.y*3.0)*zoom
	var look=Vector3(0,size.y*.40,0)
	table.rotation.y=turn+PI
	twin.rotation.y=turn+PI
	cam.position=look+Vector3(0,sin(tilt),cos(tilt))*far
	if beside:
		far=maxf(far*1.34,Vector2(size.x,size.z).length()*1.78*zoom)
		cam.position=look+Vector3(0,sin(tilt),cos(tilt))*far
	cam.look_at(look)
	cam.h_offset=-far*tan(deg_to_rad(13.))*1.78*.27 if beside else 0.
	cam.v_offset=-far*tan(deg_to_rad(13.))*.15 if beside else 0.
	cam.far=far*8.
	env.fog_depth_begin=far+long*.25
	env.fog_depth_end=far+long*2.0
	floor1.material_override.set_shader_parameter("ring",long*.60)
func drag(by):
	turn+=by.x*.008
	tilt=clampf(tilt+by.y*.005,.03,1.1)
	idle=2.5
	aim()
func near(step):
	zoom=clampf(zoom*(1.-step*.1),.5,1.25)
	idle=2.5
	aim()
func update(dt,on):
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if on and shown!=-999 else SubViewport.UPDATE_DISABLED
	if not on: return
	if held: return
	idle-=dt
	if idle<0.:
		turn+=dt*.16
		aim()
