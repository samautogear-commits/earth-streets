extends Node
# Picture quality: four levels, the camera lens pass, reflections of the street, and shadows under cars.
const LEVELS=["Low","Medium","High","Ultra"]
# scale, anti-aliasing, shadow map, shadow distance, corner shading, bounced light, reflections every (s)
const ROWS=[
	[.67,Viewport.MSAA_DISABLED,2048,90.,false,false,0.],
	[.85,Viewport.MSAA_2X,4096,130.,true,false,1.6],
	[1.,Viewport.MSAA_4X,4096,120.,true,false,.7],
	[1.,Viewport.MSAA_4X,8192,260.,true,true,.35]]
var town
var level=2
var row=ROWS[2]
var layer=CanvasLayer.new()
var pane=ColorRect.new()
var probe=ReflectionProbe.new()
var dome=MeshInstance3D.new()
var probe_at=Vector3.INF
var probe_wait=0.
var probe_hour=-9.
var probe_home=false
var cabin=false
var patch
# Heavy views drop the drawing size a little, so movement stays at 60 pictures a second.
var ease=1.
var ease_wait=6.
var cost=12.
# Choices on the Graphics page
var blur=true
var grain=true
var counter=false
# The look of a camera worn on the body, as in police footage.
var worn=true
var focus=0.
func setup(owner):
	town=owner
	# Behind the interface, in front of the world.
	layer.layer=-1
	add_child(layer)
	layer.add_child(pane)
	pane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pane.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pane.material=ShaderMaterial.new()
	pane.material.shader=preload("res://lens.gdshader")
	town.add_child(probe)
	probe.size=Vector3(420,260,420)
	probe.max_distance=230.
	probe.cull_mask=1|1<<17
	probe.reflection_mask=1
	probe.enable_shadows=false
	probe.box_projection=false
	probe.ambient_mode=ReflectionProbe.AMBIENT_DISABLED
	probe.update_mode=ReflectionProbe.UPDATE_ONCE
	probe.blend_distance=40.
	probe.mesh_lod_threshold=8.
	probe.visible=false
	town.add_child(dome)
	dome.mesh=SphereMesh.new()
	dome.mesh.radius=210.
	dome.mesh.height=420.
	dome.layers=1<<17
	dome.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.material_override=ShaderMaterial.new()
	dome.material_override.shader=preload("res://vic_sky.gdshader")
	town.cam.cull_mask&=~(1<<17)
	apply()
func apply():
	row=ROWS[level]
	var v=get_viewport()
	ease=1.
	ease_wait=6.
	RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(),true)
	scale()
	v.msaa_3d=row[1]
	RenderingServer.directional_shadow_atlas_set_size(row[2],true)
	town.sun.directional_shadow_max_distance=row[3]
	# Two shadow maps look the same as four at eye level and leave more time for everything else.
	var fine=level==3
	town.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if fine else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	town.sun.directional_shadow_split_1=.06 if fine else .19
	town.sun.directional_shadow_blend_splits=fine
	town.sun.light_angular_distance=.5 if fine else 0.
	town.env.ssil_enabled=row[5]
	# Ultra only: light that bounces between buildings, and air you can see the sun in.
	var all=level==3
	town.env.sdfgi_enabled=all and town.room==null
	town.env.sdfgi_use_occlusion=true
	town.env.sdfgi_cascades=5
	town.env.sdfgi_min_cell_size=.35
	town.env.sdfgi_energy=1.
	town.env.sdfgi_bounce_feedback=.45
	town.env.volumetric_fog_enabled=all and town.room==null
	town.env.volumetric_fog_density=.0016
	town.env.volumetric_fog_albedo=Color(.92,.95,1.)
	town.env.volumetric_fog_anisotropy=.62
	town.env.volumetric_fog_length=180.
	town.env.volumetric_fog_ambient_inject=.15
	town.env.volumetric_fog_sky_affect=0.
	pane.material.set_shader_parameter("grain",.012 if grain else 0.)
	pane.material.set_shader_parameter("sharp",.32 if row[0]>=1. else .1)
	shade()
	probe_at=Vector3.INF
func shade():
	# The car's mirrors take the time that corner shading would.
	town.env.ssao_enabled=row[4] and not cabin
func cycle():
	level=(level+1)%LEVELS.size()
	apply()
	return LEVELS[level]
func pack(): return {"worn":worn,"level":level,"blood":town.gore.blood,"told":town.gore.told,"blur":blur,"grain":grain,"counter":counter}
func unpack(d):
	if d is Dictionary:
		level=clampi(int(d.get("level",2)),0,LEVELS.size()-1)
		town.gore.set_blood(clampi(int(d.get("blood",0)),0,2))
		town.gore.told=bool(d.get("told",false))
		blur=bool(d.get("blur",true))
		worn=bool(d.get("worn",true))
		grain=bool(d.get("grain",true))
		counter=bool(d.get("counter",false))
	apply()
func steady(dt):
	var id=get_viewport().get_viewport_rid()
	cost=lerpf(cost,RenderingServer.viewport_get_measured_render_time_gpu(id),minf(1.,dt*1.5))
	ease_wait-=dt
	if ease_wait>0. or level==3 or town.page!="": return
	var to=ease
	if cost>14.8: to=maxf(.78,ease-(.12 if cost>20. else .06))
	elif cost<14.8*pow(ease/minf(1.,ease+.06),2.)-1.6: to=minf(1.,ease+.06)
	if is_equal_approx(to,ease): return
	ease=to
	ease_wait=1.6
	scale()
func scale():
	var v=get_viewport()
	var s=row[0]*ease
	v.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR if s<.995 else Viewport.SCALING_3D_MODE_BILINEAR
	v.fsr_sharpness=1.1
	v.scaling_3d_scale=minf(s,1.)
var last_basis=Basis.IDENTITY
var last_at=Vector3.ZERO
var swing=Vector3.ZERO
func film(dt):
	# Light shafts from the low sun, and a trace of blur when the view swings or speeds.
	var cam=town.cam
	var b=cam.global_basis.orthonormalized()
	var m=pane.material
	var to=town.sun.global_basis.z
	var low=1.-smoothstep(.35,.95,to.y)
	var facing=(-b.z).dot(to)
	var power=smoothstep(.30,.85,facing)*lerpf(.30,.85,low)*clampf(town.sun.light_energy/2.,0.,1.) if row[0]>.7 and town.room==null and town.sun.visible else 0.
	if power>.004:
		var size=Vector2(get_viewport().get_visible_rect().size)
		m.set_shader_parameter("sun_at",cam.unproject_position(cam.global_position+to*900.)/size)
	var tone=town.sun.light_color
	m.set_shader_parameter("shaft",Vector3(tone.r,tone.g*.93,tone.b*.82)*power)
	# Turning left moves the picture right.
	var turn=last_basis.inverse()*b
	var move=(cam.global_position-last_at).dot(-b.z)/maxf(dt,.004)
	last_basis=b
	last_at=cam.global_position
	var shutter=clampf(.45*.0167/maxf(dt,.004),.15,.6)
	var want=Vector3(turn.z.x*.42,turn.z.y*.75,clampf(absf(move)-9.,0.,70.)*.00085)*shutter
	# A jump to another place is not movement.
	if absf(move)>400. or turn.z.z<.93 or town.page!="" or row[0]<.7 or not blur: want=Vector3.ZERO
	swing=swing.lerp(want.clamp(Vector3(-.035,-.035,0.),Vector3(.035,.035,.03)),.5)
	m.set_shader_parameter("swing",swing)
func update(dt):
	film(dt)
	pane.material.set_shader_parameter("worn",1. if worn and not town.page in ["garage","vehicles","character"] else 0.)
	var out=1. if town.page in ["pause","help","world","sound","map","credits"] or town.page=="grid" else 0.
	focus=move_toward(focus,out,dt*7.)
	pane.material.set_shader_parameter("soft",focus)
	# No open sky to mirror indoors.
	town.env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY if town.room==null else Environment.REFLECTION_SOURCE_DISABLED
	steady(dt)
	# Glass and paint reflect the street the player is really in.
	probe_wait-=dt
	var on=row[6]>0. and town.room==null and town.pos.y<town.land_y(town.pos)+90.
	probe.visible=on and probe_at!=Vector3.INF
	if not on: return
	var here=town.cam.global_position+Vector3.UP*1.2
	var fast=absf(town.speed)
	# A picture taken inside a wall is black, and every window on the street would mirror it.
	var home=town.indoors.at(here)!=null or town.indoors.at(town.pos)!=null
	if not home and (town.solid_at(here,.9) or town.blocked(here)):
		if here.distance_to(probe_at)>70.: probe.visible=false
		return
	if home!=probe_home:
		probe_home=home
		probe_at=Vector3.INF
		probe_wait=0.
		# What is mirrored indoors stays indoors.
		probe.size=Vector3(16,7,16) if home else Vector3(420,260,420)
		probe.blend_distance=2. if home else 40.
	if probe_wait>0.: return
	if here.distance_to(probe_at)<maxf(5.,fast*.5) and absf(town.hour-probe_hour)<.12: return
	probe_wait=row[6]
	probe_at=here
	probe_hour=town.hour
	probe.global_position=here
	dome.global_position=here
	tint(dome.material_override)
	probe.visible=true
func tint(m):
	var s=town.env.sky.sky_material
	for k in ["day","warm","cloudy","drift"]:
		var x=s.get_shader_parameter(k)
		if x!=null: m.set_shader_parameter(k,x)
	m.set_shader_parameter("sun",town.sun.global_basis.z)
func ground(n,wide=2.15,long=5.2):
	# One soft dark patch, shared by every car.
	if patch==null:
		patch=PlaneMesh.new()
		patch.size=Vector2.ONE
		patch.material=ShaderMaterial.new()
		patch.material.shader=preload("res://contact.gdshader")
	var m=MeshInstance3D.new()
	n.add_child(m)
	m.mesh=patch
	m.scale=Vector3(wide,1.,long)
	m.position.y=.035
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end=110.
	return m
