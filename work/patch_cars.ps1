$ErrorActionPreference='Stop'
. "$PSScriptRoot\patchlib.ps1"
Read-Source 'autos.gd'
Set-Part '"belt":[[-2.32,.42],[-1.8,.60],[-1.35,.715],[-.7,.70],[.3,.76],[1.25,.90],[2.26,.87]]' '"belt":[[-2.32,.43],[-1.85,.67],[-1.42,.785],[-1.0,.765],[-.6,.755],[.3,.79],[1.25,.92],[2.26,.88]]'
Set-Part '"top":[[-2.32,.44],[-1.8,.58],[-1.35,.66],[-.9,.76],[.4,.80],[1.3,.93],[2.26,.93]]' '"top":[[-2.32,.45],[-1.8,.64],[-1.35,.745],[-.9,.80],[.4,.83],[1.3,.95],[2.26,.93]]'
Set-Part '"roof":[[-1.32,.665],[-.75,.90]' '"roof":[[-1.26,.76],[-.75,.925]'
Set-Part '"r":[.335,.36],"low":.125' '"r":[.325,.355],"low":.125'
Set-Part '"top":[[-2.78,.99],[-2.4,1.20],[-1.9,1.33],[2.78,1.33]]' '"top":[[-2.78,.99],[-2.4,1.20],[-1.9,1.33],[-1.2,1.2],[2.78,1.16]]'
Set-Part '"top":[[-5.7,1.3],[5.7,1.3]]' '"top":[[-5.7,1.3],[-5.2,1.26],[5.7,1.24]]'
Set-Part '	for z in [s.z[0],s.z[1]]:
		rows=[PackedVector3Array(),PackedVector3Array()]' '	# Sill that joins the body to the bottom of the windows.
	rows=[]
	for z in zs:
		if z<s.roof[0][0] or z>s.roof.back()[0]: continue
		rows.append(PackedVector3Array([body(z,.6),body(z,.6)+Vector3(-.03,.006,0),house(z,.02)+Vector3(-.03,.004,0)]))
	if rows.size()>1: both(rows,PAINT,Vector3(0,-3,0))
	for z in [s.z[0],s.z[1]]:
		rows=[PackedVector3Array(),PackedVector3Array()]'
Save-Source 'autos.gd'

Read-Source 'town.gd'
Set-Function 'sedan' 'func combine' 'const Autos=preload("res://autos.gd")
const street_paints=["e6e8ea","16181c","8b9097","3a3f46","74171f","1f3b57","b7bdc2","43523f","93adba","b9a98a","c9ccd0","25282d"]
const street_types=["family","suv","hybrid","electric","suv","pickup","family","van","electric","hybrid","family","sport","suv","pickup"]
var car_models={}
var coats={}
var car_glass
var car_count=0
func car_model(kind,detail,wheels=true):
	var key=kind+str(detail)+str(wheels)
	if not car_models.has(key): car_models[key]=Autos.new().make(kind,detail,wheels)
	return car_models[key]
func coat(c):
	if not coats.has(c):
		var m=ShaderMaterial.new()
		m.shader=preload("res://auto.gdshader")
		m.set_shader_parameter("paint",Color(c))
		coats[c]=m
	return coats[c]
func dress(part,c):
	part.set_surface_override_material(0,coat(c))
	if part.mesh.get_surface_count()>1:
		if car_glass==null:
			car_glass=StandardMaterial3D.new()
			car_glass.vertex_color_use_as_albedo=true
			car_glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			car_glass.metallic=.3
			car_glass.roughness=.05
		part.set_surface_override_material(1,car_glass)
		part.set_surface_override_material(0,coat(c))
	return part
func sedan(n,c,npc,kind=""):
	if kind=="":
		kind=street_types[car_count%street_types.size()]
		car_count+=1
	n.set_meta("kind",kind)
	var near=dress(mount(n,car_model(kind,true,npc)),c)
	near.visibility_range_end=62 if npc else 95
	var far=dress(mount(n,car_model(kind,false)),c)
	far.visibility_range_begin=62 if npc else 95
	far.visibility_range_end=520
	if npc: return
	var info=Autos.specs[kind]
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
func roll_wheels(n,dt,turn):
	if not n.has_meta("wheels"): return
	for w in n.get_meta("wheels"):
		w[1].rotation.x=fposmod(w[1].rotation.x-speed*dt/w[2],TAU)
		if w[3]==0: w[0].rotation.y=lerp_angle(w[0].rotation.y,turn*.46/(1.+absf(speed)*.03),1.-exp(-dt*9.))
func car_kind(f,i):
	match f:
		"sport","open": return "sport"
		"sedan": return ["family","electric"][i%2]
		"hatch": return "hybrid"
		"wagon","buggy": return "suv"
		"bus","articulated": return "bus"
		"van","box": return "van"
	return "pickup"'
Set-Part 'func vehicle(p,k,c,a=0.0,npc=false):' 'func vehicle(p,k,c,a=0.0,npc=false,kind=""):'
Set-Part '		sedan(n,c,npc)
' '		sedan(n,c,npc,kind)
'
Set-Part '			if obj is MeshInstance3D: obj.visibility_range_end=330' '			if obj is MeshInstance3D and k!=0: obj.visibility_range_end=330'
Set-Part '	var n=vehicle(p,k,c,a)
	n.set_meta("catalog",i)' '	var n=vehicle(p,k,c,a,false,car_kind(f,i))
	n.set_meta("catalog",i)'
Set-Part '	n.set_meta("top",([20 if f=="tank" else (31 if big else (62 if f in ["sport","open"] else 41)),155 if jet else 78,55][k])+i%9)' '	if k!=0 or bike or f=="tank": n.set_meta("top",[20 if f=="tank" else 41,155 if jet else 78,55][k]+i%9)'
Set-Part '			n.remove_meta("pane")
			for a1' '			n.remove_meta("eye")
			for a1'
Set-Part '		elif f=="tank":
' '		elif f=="tank":
			n.remove_meta("eye")
			for a1 in n.get_children(): a1.visible=false
'
Set-Part '		elif big or f=="pickup":' '		elif big and f not in ["bus","van","box","articulated"]:'
Set-Part '			elif f not in ["pickup","flatbed","recovery","tractor"]:' '			elif f not in ["flatbed","recovery","tractor"]:'
Set-Part '				if f=="bus":
					for j in 8: shape(Vector3(0,2.18,1.7+j),Vector3(2.27,1,.87),glass,n)
' ''
Set-Part '			n.scale=Vector3(1+(i%5)*.025,.97 if f in ["sport","open"] else 1.05, .88 if f=="hatch" else (1.15 if f=="wagon" else 1+(i%4)*.025))
			if f=="open":
				n.get_child(3).visible=false
				n.set_meta("open",true)
			if f in ["sport","open"]:
				shape(Vector3(0,1.33,1.9),Vector3(2.2,.09,.33),dark,n)
				for side in [-1,1]: shape(Vector3(side*.69,1.19,1.9),Vector3(.07,.34,.08),dark,n)
' '			if f=="buggy": n.scale=Vector3.ONE*.88
			if f=="articulated": n.scale=Vector3(1,1,1.35)
'
Set-Part '	for c in cars:
		if c.has_meta("pane"):
			c.get_meta("pane").visible=third or ride<0 or cars[ride]!=c
			if not c.has_meta("open"): c.get_child(3).visible=third or ride<0 or cars[ride]!=c
' ''
Set-Part 'cam.position=pos+Basis(Vector3.UP,yaw)*Vector3(-.38,1.344,-.07)*cars[ride].scale.y' 'cam.position=pos+cars[ride].basis.orthonormalized()*cars[ride].get_meta("eye",Vector3(0,1.55,.25))*cars[ride].scale.y'
Set-Part '		if k>0:
			if cars[ride].has_meta("rotor2")' '		roll_wheels(cars[ride],dt,turn)
		if k>0:
			if cars[ride].has_meta("rotor2")'
Set-Part 'cars[ride].get_meta("top",[38,82,48][k]),dt*(13 if w<0 else 7)' 'cars[ride].get_meta("top",[38,82,48][k]),dt*(13 if w<0 else (15 if cars[ride].get_meta("kind","")=="sport" else (11 if cars[ride].get_meta("kind","")=="electric" else 7)))'
Set-Part 'driving_pop.append(vehicle(Vector3.ZERO,0,finishes[i%10],0,true))' 'driving_pop.append(vehicle(Vector3.ZERO,0,street_paints[i*5%12],0,true))'
Set-Part 'york_cars.append(vehicle(Vector3.ZERO,0,finishes[j%10],0,true))' 'york_cars.append(vehicle(Vector3.ZERO,0,street_paints[j*7%12],0,true))'
Set-Part 'vehicle(q,0,["22596b","a54436","c1c8ca","212c39","e0e6dd","7c969e"][j],a+PI*.5)' 'vehicle(q,0,["f2a516","9fb8c4","d9dde0","7e1c24"][j],a+PI*.5,false,["sport","hybrid","electric","family"][j])'
Save-Source 'town.gd'
'patched cars'
