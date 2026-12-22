# One-time: true sky in the car's reflections, lit windows at 100 York, safe parachute landings. Already applied.
. (Join-Path $PSScriptRoot 'patchlib.ps1')
Read-Source 'vic.gd'
Set-Part 'var probe_wait=0.
' 'var probe_wait=0.
var dome=MeshInstance3D.new()
'
Set-Part '	probe.cull_mask=1
' '	probe.cull_mask=1|1<<18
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
'
Set-Part '		probe.global_position=' '		var sky=town.env.sky.sky_material
		for k in ["day","warm","cloudy","drift"]:
			var x=sky.get_shader_parameter(k)
			if x!=null: dome.material_override.set_shader_parameter(k,x)
		dome.global_position=car.global_position
		probe.global_position='
Save-Source 'vic.gd'
Read-Source 'sky.gdshader'
Set-Part '		// Reflections have no separate cloud pass; they get an even veil of cloud instead.
		if(cloud.r<cloud.a*.2)cloud=vec4(vec3(mix(.95,.55,cloudy)),clamp(cloudy*1.1,0.,1.)*smoothstep(.015,.16,y));
' ''
Save-Source 'sky.gdshader'
Read-Source 'town.gd'
Set-Part '					if home:
						shape(v+out*.14' '					if home and (floor_id*7+k*13+n*5+j*11+k*k)%17<7: glows.append(Transform3D(Basis(Vector3.UP,angle),v+out*.1275))
					if home:
						shape(v+out*.14'
Set-Part '	var n=0
	for data in geo.lots:
		if data[0]!=37: continue' '	var n=0
	var glows=[]
	for data in geo.lots:
		if data[0]!=37: continue'
Set-Part '	var a=.915
	var rot=Vector3(0,a,0)' '	# Somebody is home behind these windows after dark.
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
	lit.material_override.shader=Shader.new()
	lit.material_override.shader.code="shader_type spatial;render_mode unshaded,blend_add,depth_draw_never,shadows_disabled;global uniform float night;varying vec2 who;void vertex(){who=INSTANCE_CUSTOM.xy;if(night<.02)VERTEX*=0.;}void fragment(){float on=smoothstep(who.y*.5,who.y*.5+.2,night);float curtain=smoothstep(.0,.10,abs(UV.x-.5)-.18*who.x)*.35+.65;float shade=UV.y<who.x*.45?.72:1.;ALBEDO=mix(vec3(1.,.66,.33),vec3(.95,.86,.70),who.x)*on*curtain*shade*(.55+.35*UV.y);ALPHA=on;}"
	lit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lit)
	var a=.915
	var rot=Vector3(0,a,0)'
Save-Source 'town.gd'
Read-Source 'play.gd'
Set-Part '		town.rider.rotation=Vector3(0,town.yaw,0)
		var d=INF' '		town.rider.rotation=Vector3(0,town.yaw,0)
		# Never land wedged against a wall or a parked car.
		if town.blocked(town.pos):
			for i in 60:
				var q=town.pos+Vector3(cos(i*2.4),0,sin(i*2.4))*(.6+i*.22)
				q.y=town.support(q+Vector3.UP*.15)
				if not town.blocked(q):
					town.pos=q
					break
		var d=INF'
Save-Source 'play.gd'
'patched'
