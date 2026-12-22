extends Node3D
# The undercover 2011 Crown Victoria Police Interceptor: its lights, siren, gauges and mirrors.
const WHEELS=[[-.836,-1.64],[.836,-1.64],[-.836,1.273],[.836,1.273]]
const RADIUS=.352
var town
var car
var lights_on=false
var siren_on=false
var body
var parts
var lens
var beat=0.
var siren=AudioStreamPlayer3D.new()
var air=AudioStreamPlayer3D.new()
var lamps=[]
var needles=[]
var probe=ReflectionProbe.new()
var probe_wait=0.
var dome=MeshInstance3D.new()
var mirror=SubViewport.new()
var rear_cam=Camera3D.new()
var rear_env
var panes=[]
var tick=0
var mirror_every=3
var was_inside=false
var last_speed=0.
var brake=0.
var revs=0.
func setup(owner,n):
	town=owner
	car=n
	n.add_child(self)
	n.set_meta("vic",self)
	n.set_meta("kind","interceptor")
	n.set_meta("eye",Vector3(-.40,1.175,.13))
	n.set_meta("top",57.7)
	# Its own copies of the materials, so only this car flashes.
	body=MeshInstance3D.new()
	body.mesh=load("res://vic_near.res")
	add_child(body)
	body.visibility_range_end=70
	body.layers=2
	parts=body.mesh.surface_get_material(1).duplicate()
	lens=body.mesh.surface_get_material(3).duplicate()
	body.set_surface_override_material(1,parts)
	body.set_surface_override_material(3,lens)
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for shade in 2:
		var far=MeshInstance3D.new()
		far.mesh=load("res://vic_far.res")
		add_child(far)
		far.layers=2
		for i in far.mesh.get_surface_count():
			if far.mesh.surface_get_material(i) is ShaderMaterial and far.mesh.surface_get_material(i).shader==parts.shader: far.set_surface_override_material(i,parts)
		if shade: far.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		far.visibility_range_begin=0 if shade else 70
		far.visibility_range_end=70 if shade else 450
	var wheels=[]
	for i in 4:
		var hub=Node3D.new()
		n.add_child(hub)
		hub.position=Vector3(WHEELS[i][0],RADIUS,WHEELS[i][1])
		var spin=Node3D.new()
		hub.add_child(spin)
		var w=MeshInstance3D.new()
		w.mesh=load("res://vic_wheel.res")
		w.layers=2
		w.visibility_range_end=70
		spin.add_child(w)
		if i%2==0: w.rotation.y=PI
		wheels.append([hub,spin,RADIUS,int(i/2)])
	n.set_meta("wheels",wheels)
	for i in 4:
		var l=OmniLight3D.new()
		add_child(l)
		l.light_color=Color(1,.05,.04) if i%2==0 else Color(.08,.22,1)
		l.omni_range=30
		l.light_cull_mask=1
		l.omni_attenuation=.9
		l.position=Vector3(-.75 if i%2==0 else .75,1.05,-3.1 if i<2 else 3.1)
		l.visible=false
		lamps.append(l)
	for row in [[-.3605,.053],[-.4916,.047]]:
		var pivot=Node3D.new()
		add_child(pivot)
		pivot.position=Vector3(row[0],.918,-.5215)
		var m=MeshInstance3D.new()
		m.mesh=BoxMesh.new()
		m.mesh.size=Vector3(row[1],.0022,.0010)
		var red=StandardMaterial3D.new()
		red.albedo_color=Color(1,.24,.06)
		red.emission_enabled=true
		red.emission=Color(1,.2,.04)
		red.emission_energy_multiplier=.8
		m.mesh.material=red
		m.position.x=row[1]*.42
		m.layers=2
		pivot.add_child(m)
		needles.append(pivot)
	# Reflections of the real street around the car
	add_child(probe)
	probe.size=Vector3(60,24,60)
	probe.origin_offset=Vector3(0,.9,0)
	probe.position=Vector3(0,.2,0)
	probe.box_projection=false
	probe.cull_mask=1|1<<18
	# Probes do not draw the sky here, so they get a dome that nothing else can see.
	add_child(dome)
	dome.mesh=SphereMesh.new()
	dome.mesh.radius=130.
	dome.mesh.height=260.
	dome.layers=1<<18
	dome.top_level=true
	dome.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.material_override=ShaderMaterial.new()
	dome.material_override.shader=load("res://vic_sky.gdshader")
	town.cam.cull_mask&=~(1<<18)
	probe.reflection_mask=2
	probe.max_distance=140
	probe.enable_shadows=false
	probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
	probe.update_mode=ReflectionProbe.UPDATE_ONCE
	probe.visible=false
	probe.top_level=true
	# A mirror that really shows the road behind
	add_child(mirror)
	mirror.size=Vector2i(512,116)
	mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
	mirror.msaa_3d=Viewport.MSAA_DISABLED
	mirror.positional_shadow_atlas_size=0
	mirror.add_child(rear_cam)
	rear_cam.fov=17
	rear_cam.far=260
	mirror.mesh_lod_threshold=6.
	rear_cam.near=.3
	rear_cam.cull_mask=1
	rear_env=town.env.duplicate()
	for k in ["ssao_enabled","ssil_enabled","ssr_enabled","glow_enabled","sdfgi_enabled","volumetric_fog_enabled"]: rear_env.set(k,false)
	rear_cam.environment=rear_env
	for row in [[Vector3(-.003,1.292,-.3810),Vector3(.10,.22,0),Vector2(.224,.046),0.,1.],[Vector3(-1.039,1.045,-.6085),Vector3(0,-.16,0),Vector2(.182,.106),.0,.36],[Vector3(1.039,1.045,-.6085),Vector3(0,.16,0),Vector2(.182,.106),.64,.36]]:
		var q=MeshInstance3D.new()
		q.mesh=QuadMesh.new()
		q.mesh.size=row[2]
		q.position=row[0]
		q.rotation=row[1]
		q.layers=2
		var m=ShaderMaterial.new()
		m.shader=Shader.new()
		m.shader.code="shader_type spatial;render_mode unshaded,shadows_disabled,fog_disabled;uniform sampler2D view:source_color,filter_linear;uniform vec2 part=vec2(0.,1.);uniform vec2 size=vec2(.2,.1);void fragment(){vec2 c=abs(UV-.5)*size-size*.5+min(size.x,size.y)*.3;if(length(max(c,0.))>min(size.x,size.y)*.3)discard;vec2 q=vec2(part.x+(1.-UV.x)*part.y,UV.y);ALBEDO=texture(view,q).rgb*vec3(.86,.91,.93);}"
		m.set_shader_parameter("view",mirror.get_texture())
		m.set_shader_parameter("part",Vector2(1.-row[3]-row[4],row[4]))
		m.set_shader_parameter("size",row[2])
		q.material_override=m
		q.visible=false
		q.visibility_range_end=6
		add_child(q)
		panes.append(q)
	for row in [[siren,"sfx_siren"],[air,"sfx_airhorn"]]:
		add_child(row[0])
		row[0].stream=load("res://%s.wav"%row[1])
		row[0].unit_size=24.
		row[0].bus="Horns"
		row[0].max_distance=520.
		row[0].position=Vector3(0,.6,-2.3)
	siren.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	siren.stream.loop_end=int(siren.stream.get_length()*siren.stream.mix_rate)
func lights():
	lights_on=not lights_on
	beat=0.
	town.note("Police lights on" if lights_on else "Police lights off")
func wail():
	siren_on=not siren_on
	if siren_on: siren.play()
	else: siren.stop()
	town.note("Siren on" if siren_on else "Siren off")
func horn():
	if not town.muted: air.play()
func stop():
	for s in [siren,air]:
		s.stop()
		s.stream=null
func burst(t):
	# Four quick flashes, then dark while the other colour takes its turn.
	return 1. if t<.40 and fmod(t,.10)<.055 else 0.
func update(dt):
	tick+=1
	var mine=town.ride>=0 and town.cars[town.ride]==car
	if siren_on and not mine:
		siren_on=false
		siren.stop()
	var near=car.global_position.distance_to(town.cam.global_position)
	var inside=mine and not town.third and not town.play.drone and town.page!="photo"
	var v=town.speed if mine else 0.
	var slowing=mine and (v<last_speed-dt*3. or (Input.is_key_pressed(KEY_SPACE) and town.page==""))
	last_speed=v
	brake=move_toward(brake,1. if slowing else 0.,dt*9.)
	parts.set_shader_parameter("brake",brake)
	lens.set_shader_parameter("brake",brake)
	parts.set_shader_parameter("reverse",1. if mine and v<-.2 else 0.)
	parts.set_shader_parameter("beams",.8 if mine and town.life.rain_now>.3 else 0.)
	# Gauges
	var mph=absf(v)*2.237
	var gear=fmod(absf(v),14.)/14.
	revs=lerpf(revs,(.8 if mine else 0.)+(gear*3.4+minf(absf(v)*.03,1.2) if absf(v)>.5 else 0.),1.-exp(-dt*6.))
	needles[0].rotation.z=-(.75*PI+1.5*PI*clampf(mph/140.,0,1))
	needles[1].rotation.z=-(.75*PI+1.5*PI*clampf(revs/7.,0,1))
	# Strobes
	beat+=dt
	var s=Vector4.ZERO
	if lights_on:
		var t=fmod(beat,.96)
		s.x=burst(t)
		s.y=burst(t-.48) if t>=.48 else 0.
		var w=fmod(beat,.52)
		s.z=1. if w<.22 else 0.
		s.w=1. if w>=.26 and w<.48 else 0.
	parts.set_shader_parameter("strobe",s)
	var dark=clampf(town.dusk_now,0.,1.)
	for i in 4:
		lamps[i].visible=lights_on and near<260.
		lamps[i].light_energy=(s.x if i%2==0 else s.y)*lerpf(2.4,8.,dark)
	siren.volume_db=-80. if town.muted else (-9. if inside else -1.)
	air.volume_db=-6. if inside else 1.
	# Mirrors only work while you sit in the car.
	for q in panes: q.visible=inside
	if inside!=was_inside:
		# The mirrors take the time that corner shading would.
		was_inside=inside
		town.env.ssao_enabled=not inside
	if inside and tick%mirror_every==0:
		var b=car.global_transform
		rear_cam.global_transform=Transform3D(b.basis.orthonormalized()*Basis(Vector3.UP,PI),b*Vector3(0,1.32,.3))
		for k in ["ambient_light_color","ambient_light_sky_contribution","ambient_light_energy","fog_light_color","fog_light_energy","fog_density"]: rear_env.set(k,town.env.get(k))
		mirror.render_target_update_mode=SubViewport.UPDATE_ONCE
	# Refresh reflections as the surroundings change.
	probe.visible=near<45.
	probe_wait-=dt
	if probe.visible and probe_wait<0.:
		probe_wait=.30 if absf(v)>1. else 2.5
		var sky=town.env.sky.sky_material
		for k in ["day","warm","cloudy","drift"]:
			var x=sky.get_shader_parameter(k)
			if x!=null: dome.material_override.set_shader_parameter(k,x)
		dome.global_position=car.global_position
		probe.global_position=car.global_position+Vector3(0,.2+.002*(tick%7),0)
