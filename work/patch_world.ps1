. "$PSScriptRoot\patchlib.ps1"
Read-Source 'town.gd'
# --- elevation: zoom-14 terrain tiles, falling back to zoom 12
Set-Function 'key_name' 'func file_at' 'func key_name(id,dem=false):
	return ("e%d_%d.bin" if dem else "v%d_%d.bin")%[posmod(id.x,16384),id.y]
func coarse_name(id): return "h%d_%d.bin"%[posmod(id.x,16384)>>2,id.y>>2]
func has_height(id):
	# The coarser terrain is only used once the detailed tile is known to be missing.
	return FileAccess.file_exists(file_at(key_name(id,true))) or (errors.has(key_name(id,true)) and FileAccess.file_exists(file_at(coarse_name(id))))'
Set-Function 'local_data' 'func load_local' 'func local_data(id):
	var path=file_at(key_name(id))
	var hpath=file_at(key_name(id,true))
	var deep=FileAccess.file_exists(hpath)
	if not deep: hpath=file_at(coarse_name(id))
	if not FileAccess.file_exists(path) or not FileAccess.file_exists(hpath): return []
	var img=Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(hpath))!=OK: return []
	return [FileAccess.get_file_as_bytes(path),img,deep]'
Set-Part 'make(id,side,pair[0],pair[1],relative(id)))' 'make(id,side,pair[0],pair[1],relative(id),pair[2]))'
Set-Part 'work.make.bind(id,side,pair[0],pair[1],relative(id))' 'work.make.bind(id,side,pair[0],pair[1],relative(id),pair[2])'
Set-Part 'if not FileAccess.file_exists(file_at(key_name(id))) or not FileAccess.file_exists(file_at(key_name(id,true))):' 'if not FileAccess.file_exists(file_at(key_name(id))) or not has_height(id):'
Set-Part 'terrarium/12/%d/%d.png"%[x>>2,y>>2]' 'terrarium/14/%d/%d.png"%[x,y]'
# --- attaching a tile
Set-Part '		for i in 65:
			var a=i*65+(64 if delta.x>0 else 0) if delta.x else i+(4160 if delta.y>0 else 0)
			var b=i*65+(64 if delta.x<0 else 0) if delta.x else i+(4160 if delta.y<0 else 0)
' '		var g=chunk.G
		for i in g+1:
			var a=i*(g+1)+(g if delta.x>0 else 0) if delta.x else i+((g+1)*g if delta.y>0 else 0)
			var b=i*(g+1)+(g if delta.x<0 else 0) if delta.x else i+((g+1)*g if delta.y<0 else 0)
'
Set-Part '	mat.set_shader_parameter("central",preload("res://avenues.png"))
	mat.set_shader_parameter("york",chunk.local_york)
	mat.set_shader_parameter("size",side)
' ''
Set-Part '	if chunk.markings.size()>0:
		var lanes=[]
		lanes.resize(Mesh.ARRAY_MAX)
		lanes[Mesh.ARRAY_VERTEX]=chunk.markings
' '	if chunk.marks_v.size()>0:
		var lanes=[]
		lanes.resize(Mesh.ARRAY_MAX)
		lanes[Mesh.ARRAY_VERTEX]=chunk.marks_v
		lanes[Mesh.ARRAY_NORMAL]=chunk.marks_n
		lanes[Mesh.ARRAY_COLOR]=chunk.marks_c
'
Set-Part '		var stripe=StandardMaterial3D.new()
		stripe.cull_mode=BaseMaterial3D.CULL_DISABLED
		stripe.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		stripe.albedo_color=Color("e1d7b0")
		stripes.material_override=stripe
' '		stripes.material_override=kerb_mat
'
Set-Part '		chunk.markings.clear()
' '		chunk.marks_v.clear()
		chunk.marks_n.clear()
		chunk.marks_c.clear()
'
Set-Part '	for v in chunk.branches: elm(v,8.1+fposmod(v.x*37+v.z*45,8.7))
	var begin=get_child_count()
	bake()
	for j in range(get_child_count()-1,begin-1,-1): get_child(j).reparent(root,false)
' '	for key in chunk.tree_far:
		var inst=many(root,far_trees[key.z],chunk.tree_far[key],false)
		inst.visibility_range_end=2300
		inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.tree_far.clear()
'
Set-Part '" trees ",chunk.branches.size())' '" trees ",chunk.tree_p.size()," homes ",chunk.homes.size()," junctions ",chunk.control.filter(func(j): return j!=null and j.type==1).size()," built in ",chunk.took," ms")'
Set-Part '			chunks[id][1].queue_free()
			chunks.erase(id)
' '			chunks[id][1].queue_free()
			chunks.erase(id)
			for key in details.keys():
				if key[0]==id: drop_detail(key)
'
Set-Part '	for entry in chunks.values(): entry[1].queue_free()
	chunks.clear()
' '	for entry in chunks.values(): entry[1].queue_free()
	for key in details.keys(): drop_detail(key)
	traffic1.reset()
	chunks.clear()
'
Set-Part '	last_pop=Vector3.INF
	tracks.clear()
' '	last_pop=Vector3.INF
'
Set-Part '	for n in active_pop+driving_pop: n.visible=false
' ''
Set-Part '		assign_population()
	for id in demands:' '	for id in demands:'
Set-Part '	stream_step(true)
	assign_population()
' '	stream_step(true)
'
# --- start-up
Set-Part '	create_trees()
	load_local(origin_id)' '	create_trees()
	props=preload("res://props.gd").new().make()
	for k in 5: far_trees.append(meshes["far"+str(k)])
	kerb_mat.shader=preload("res://marks.gdshader")
	load_local(origin_id)'
Set-Part '	for i in 28: driving_pop.append(vehicle(Vector3.ZERO,0,street_paints[i*5%12],0,true))
' '	for i in 40: driving_pop.append(vehicle(Vector3.ZERO,0,street_paints[i*5%12],0,true))
	traffic1.setup(self,driving_pop,active_pop)
'
Set-Part '	if tile_worker.is_started(): tile_worker.wait_to_finish()

var tracks=[]' '	if tile_worker.is_started(): tile_worker.wait_to_finish()
	if detail_worker.is_started(): detail_worker.wait_to_finish()
	if grass_worker.is_started(): grass_worker.wait_to_finish()

var tracks=[]'
Set-Function 'assign_population' 'var last_pop' ''
Set-Part 'var tracks=[]
var walkers_pool=[]
' 'var traffic1=preload("res://traffic.gd").new()
var props
var kerb_mat=ShaderMaterial.new()
var far_trees=[]
var details={}
var detail_worker=Thread.new()
var detail_key
var detail_time=0
var grass_worker=Thread.new()
var grass_at=Vector3.INF
var grass_node
var kerbside={}
func many(parent,m,data,custom=true):
	# One MultiMesh from a ready-made buffer.
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=custom
	mm.mesh=m
	mm.instance_count=data.size()/(16 if custom else 12)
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
			detail_worker.start(preload("res://detail.gd").new().make.bind(details[key][2],key[1]),Thread.PRIORITY_LOW)
			return
func near_trees(key):
	var c=chunks[key[0]][0]
	var root=Node3D.new()
	chunks[key[0]][1].add_child(root)
	var data={}
	for i in c.tree_cells.get(key[1],[]):
		var p=c.tree_p[i]
		var h=c.tree_h[i]
		var b=Basis(Vector3.UP,p.x+2*p.z).scaled_local(Vector3(h*.95,h,h*.95))
		var k=c.tree_k[i]
		if not data.has(k): data[k]=PackedFloat32Array()
		data[k].append_array(PackedFloat32Array([b.x.x,b.y.x,b.z.x,p.x,b.x.y,b.y.y,b.z.y,p.y,b.x.z,b.y.z,b.z.z,p.z]))
	for k in data: many(root,meshes["tree"+str(k)],data[k],false)
	return root
const reach={"mast":430,"arm":430,"head":430,"pole":400,"polelamp":330,"lamp":380,"wires":260,"transformer":260,"stop":260,"shelter":300,"panel":240,"picket":240,"iron":220,"hedge":240}
func attach_detail(key,made):
	var row=details[key]
	row[3]=true
	var root=row[0]
	for name in made.groups:
		var inst=many(root,props.meshes[name],made.groups[name])
		inst.visibility_range_end=reach.get(name,210)
		if name in ["wires","stop_text","limit25","limit35","limit45","number25","number35","number45","blade"]: inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if made.kit.v.size():
		var house=mount(root,made.kit.mesh(props.mat))
		house.visibility_range_end=360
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
	for car in made.parked:
		var at=offset+car[0]
		if at.distance_to(pos)<4.5: continue
		var n=node(car[0],root)
		var kind=street_types[car[2]%street_types.size()]
		sedan(n,street_paints[(car[2]>>5)%12],true,kind)
		traffic1.seat(n,at,car[1])
		n.position-=offset
		var spot=Vector2i(floori(at.x/6),floori(at.z/6))
		if kerbside.has(spot):
			n.queue_free()
			continue
		kerbside[spot]=[at,car[1],n,kind,street_paints[(car[2]>>5)%12]]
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
func borrow(spot):
	# Turns a parked car into one that can be driven.
	var car=kerbside[spot]
	kerbside.erase(spot)
	car[2].queue_free()
	var n=vehicle(car[0],0,car[4],car[1],false,car[3])
	for i in fleet.size():
		if mode(i)==0 and car_kind(fleet[i][1],i)==car[3] and fleet[i][1] not in ["bike","scooter","touring","quad","tank"]:
			n.set_meta("catalog",i)
			break
	return cars.size()-1
func grow_grass(list,p,origin):
	var data=PackedFloat32Array()
	var r=RandomNumberGenerator.new()
	var step=.74
	for j in range(floori((p.z-36)/step),floori((p.z+36)/step)):
		for i in range(floori((p.x-36)/step),floori((p.x+36)/step)):
			r.seed=(i+origin.x*2531)*73856093^(j+origin.y*2531)*19349663
			var q=Vector2(i+r.randf(),j+r.randf())*step
			if q.distance_squared_to(Vector2(p.x,p.z))>1296: continue
			for row in list:
				var v=q-Vector2(row[1].x,row[1].z)
				if v.x<0 or v.y<0 or v.x>=side or v.y>=side: continue
				var tint=row[0].soil(v)
				if tint.r>.06 or tint.g>.6 or row[0].built(v): break
				var s=r.randf_range(.7,1.35)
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
	if room!=null or pos.distance_to(grass_at)<7 or pos.y>land_y(pos)+30 or absf(speed)>32: return
	var list=[]
	for id in chunks:
		var q=pos-relative(id)
		if q.x>-40 and q.z>-40 and q.x<side+40 and q.z<side+40: list.append([chunks[id][0],relative(id)])
	if list.is_empty(): return
	grass_at=pos
	grass_worker.start(grow_grass.bind(list,pos,anchor),Thread.PRIORITY_LOW)
'
Set-Part '			ride=nearest()
			pos=cars[ride]' '			ride=nearest()
			if ride<0: ride=borrow(parked_at(pos,1.5))
			pos=cars[ride]'
Set-Part '	if j>=0: return ["drive","fly","hover"][types[j]]
' '	if j>=0: return ["drive","fly","hover"][types[j]]
	if parked_at(pos,1.5)!=null: return "drive"
'
Set-Part '	if room==null:
		if not chunks.has(tile_coord(p)) and' '	if room==null:
		if parked_at(p,radius*.8)!=null: return true
		if not chunks.has(tile_coord(p)) and'
Set-Function 'motion' 'var savefile' 'func motion(dt):
	york_movement()
	traffic1.update(dt)
'
Set-Part '		motion()
' '		motion(dt)
'
Set-Part '	if not shutting_down: plant_near()
' '	if not shutting_down:
		plant_near()
		detail_step()
		grass_step()
	RenderingServer.global_shader_parameter_set("eye",cam.global_position)
	RenderingServer.global_shader_parameter_set("signal_clock",fmod(elapsed,3000.))
'
# --- slopes under the player''s own car
Set-Part '		cars[ride].rotation=Vector3(0,yaw,0)
		roll_wheels(cars[ride],dt,turn)' '		cars[ride].rotation=Vector3(0,yaw,0)
		if k==0:
			traffic1.seat(cars[ride],pos,yaw)
			lean=lean.lerp(Vector2(cars[ride].rotation.x,cars[ride].rotation.z),1.-exp(-dt*10.))
			cars[ride].rotation=Vector3(lean.x,yaw,lean.y)
		roll_wheels(cars[ride],dt,turn)'
Set-Part 'func roll_wheels(n,dt,turn):' 'var lean=Vector2.ZERO
func roll_wheels(n,dt,turn):'
Set-Part '		elif types[ride]==0: cam.position=pos+cars[ride]' '		elif types[ride]==0:
			cam.basis=cars[ride].basis.orthonormalized()*Basis.from_euler(Vector3(pitch,look,0))
			cam.position=pos+cars[ride]'
# --- Jenkintown block: only 100 York itself is hand-made, the rest comes from the map
Set-Part '	for data in geo.lots:
		var poly=PackedVector2Array()' '	for data in geo.lots:
		if data[0]!=37: continue
		var poly=PackedVector2Array()'
Set-Part '	shape(path+Vector3(0,1.7,0),Vector3(.095,3.6,.095),ink,null,2)
	shape(path+Vector3(0,3.38,0),Vector3(3.42,.58,.1),"216052",null,0,Vector3(0,.34,0))
	sign3(path+Vector3(.028,3.38,.065),"Old York Rd",.0068,.34)
' ''
Set-Part '	var path=york_ground(29.8,25)
	var image=preload("res://avenues.png").get_image()
	if image.is_compressed(): image.decompress()
	rng.seed=12393
	for j in 1070:
		var x=rng.randf_range(-368,368)
		var z=rng.randf_range(-368,368)
		var q=york_ground(x,z)
		if x*x+z*z>115600 or image.get_pixel(roundi(x*4)+1536,roundi(z*4)+1536).g>.18 or york_hit(q,3.8) or q.distance_to(door)<29: continue
		elm(q,rng.randf_range(6,18))
	for coords in [[2,18],[8,27],[13,32],[2,35],[31,-12],[28,4],[36,-19],[26,28],[15,49]]:
		elm(york_ground(coords[0],coords[1]),10.8)
' ''
Set-Part '	for j in 12:
		var citizen=person' '	for j in 3:
		var citizen=person'
Set-Part '	for j in 13: york_cars.append(vehicle(Vector3.ZERO,0,street_paints[j*7%12],0,true))
' ''
Set-Part '	for j in york_cars.size():
		var n=york_cars[j]
		n.visible=active
		if not active: continue
		var f=1 if j%2 else -1
		var z=fposmod(elapsed*10*f+j*37,206)-92
		var x=(46 if f>0 else 56)-z*.36
		n.position=york_ground(x,z)
		n.rotation.y=-.345+(PI if f>0 else 0)
' ''
# --- trees
Set-Part '		meshes["tree"+str(k)]=st.commit()
		fine.set_material(mat)
		tree_types.append(fine.commit())
' '		meshes["tree"+str(k)]=st.commit()
		fine.set_material(mat)
		tree_types.append(fine.commit())
		# Light version for everything past the detailed ring.
		var low=SurfaceTool.new()
		low.begin(Mesh.PRIMITIVE_TRIANGLES)
		if k<4:
			var kind=species[k]
			var mid=Vector3(0,kind[0],0)
			var radii=Vector3(kind[1],kind[2],kind[1])
			add_limb(low,Vector3(0,-.04,0),mid,.026,Color(kind[4]),.4,3)
			for j in 26:
				var dir=Vector3(0,1.-2.*(j+.5)/26.,0)
				var ring=sqrt(1.-dir.y*dir.y)
				dir.x=cos(j*2.39996+k)*ring
				dir.z=sin(j*2.39996+k)*ring
				var shade=lerpf(.62,1.02,dir.y*.5+.5)*random.randf_range(.85,1.12)
				var tint=Color(kind[3])
				add_leaves(low,mid+dir*radii*random.randf_range(.62,.86),(dir+spin.call()*.35).normalized(),spin.call(),random.randf_range(.16,.215),Color(tint.r*shade,tint.g*shade,tint.b*shade),false,(dir+Vector3.UP*.3).normalized())
		else:
			add_limb(low,Vector3(0,-.04,0),Vector3(0,.9,0),.02,Color("54443a"),.1,3)
			for tier in 8:
				var t=tier/7.
				for j in 4:
					var a=j*TAU/4+tier*.8
					var out=Vector3(cos(a),0,sin(a))
					var span=lerpf(.23,.05,t)
					var shade=lerpf(.75,1.02,t)
					add_leaves(low,Vector3(0,lerpf(.16,.93,t),0)+out*span*.5,(Vector3.UP+out*.6).normalized(),out,span*.62+.02,Color(.20*shade,.36*shade,.21*shade),true,(out+Vector3.UP*.7).normalized())
		low.set_material(far_mat)
		meshes["far"+str(k)]=low.commit()
'
Set-Part '	var spin=func(): return' '	mat.set_shader_parameter("span",Vector2(0,190))
	var far_mat=mat.duplicate()
	far_mat.set_shader_parameter("span",Vector2(190,99999))
	var spin=func(): return'
Set-Function 'elm' 'func destination_search' ''
$i=$script:text.IndexOf("`nfunc leaf_detail("); $script:text=$script:text.Substring(0,$i+1)+@"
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

"@.Replace("`r`n","`n")
Set-Part '	current_id=tile_coord(pos)
	assign_population()
' '	current_id=tile_coord(pos)
'
Set-Part '		for desc in data.names:
			var p=' '		for desc in data.names:
			if desc[2]!="place": continue
			var p='
Save-Source 'town.gd'
'patched world'
