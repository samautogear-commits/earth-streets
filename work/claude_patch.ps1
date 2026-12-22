$ErrorActionPreference='Stop'
$y=Join-Path $PSScriptRoot 'york'
$script:text=''
function Read-Source($f){ $script:text=[IO.File]::ReadAllText("$y\$f").Replace("`r`n","`n") }
function Save-Source($f){ [IO.File]::WriteAllText("$y\$f",$script:text.Replace("`n","`r`n")) }
function Set-Part($old,$new){
	$old=$old.Replace("`r`n","`n"); $new=$new.Replace("`r`n","`n")
	$i=$script:text.IndexOf($old)
	if($i -lt 0 -or $script:text.IndexOf($old,$i+1) -ge 0){ throw "Not exactly one match: $($old.Substring(0,[Math]::Min(90,$old.Length)))" }
	$script:text=$script:text.Remove($i,$old.Length).Insert($i,$new)
}
function Set-Function($name,$next,$new){
	$a=$script:text.IndexOf("`nfunc $name("); $b=$script:text.IndexOf("`n$next",$a+1)
	if($a -lt 0 -or $b -lt 0){ throw "Function not found: $name" }
	$script:text=$script:text.Remove($a+1,$b-$a-1).Insert($a+1,$new.Replace("`r`n","`n").TrimEnd()+"`n").Replace("`n`n`n`n","`n`n")
}

Read-Source 'chunk.gd'
Set-Part 'var random=RandomNumberGenerator.new()' 'var random=RandomNumberGenerator.new()
var at=Vector3.INF
var cells={}
var ground_v=PackedVector3Array()
var ground_n=PackedVector3Array()
var ground_uv=PackedVector2Array()
var ground_i=PackedInt32Array()'
Set-Function 'line' 'func polygon' 'func line(a:Vector2,b:Vector2,width:float,c:Color):
	# Fills the exact capsule between two points, so diagonal roads keep their real width.
	var p=a*(N/side)
	var q=b*(N/side)
	var half=maxf(width*N/side*.5,.72)
	if maxf(p.x,q.x)+half<0 or minf(p.x,q.x)-half>N: return
	var n=p.direction_to(q).orthogonal()*half
	var ring=[p+n,q+n,q-n,p-n]
	for y in range(maxi(0,floori(minf(p.y,q.y)-half)),mini(N,ceili(maxf(p.y,q.y)+half)+1)):
		var cy=y+.5
		var left=INF
		var right=-INF
		for e in [p,q]:
			var dy=absf(cy-e.y)
			if dy<half:
				var r=sqrt(half*half-dy*dy)
				left=minf(left,e.x-r)
				right=maxf(right,e.x+r)
		for k in 4:
			var u=ring[k-1]
			var v=ring[k]
			if (u.y<=cy)==(v.y<=cy): continue
			var x=u.x+(cy-u.y)/(v.y-u.y)*(v.x-u.x)
			left=minf(left,x)
			right=maxf(right,x)
		if left>right: continue
		var x1=maxi(0,roundi(left))
		var x2=mini(N,roundi(right))
		if x1<x2: mask.fill_rect(Rect2i(x1,y,x2-x1,1),c)'
Set-Part '	var style=random.randi_range(0,3)
	var tint=Color((style+.5)*.25,random.randf_range(.65,1.),.05)
	var roof_color=Color(random.randf_range(.18,.59),.21,.99)' '	var style=random.randi_range(0,3)
	var tint=Color((style+.5)*.25,random.randf_range(.65,1.),.05)
	if h>32 and style==0: tint.b=.13
	elif h<=12 and bounds.size.length()<36: tint=Color(random.randf(),random.randf_range(.74,1.),.4)
	elif h<=12 and style==3: tint.r=.125
	var roof_color=Color(random.randf_range(.12,.66),random.randf_range(.2,.62),.99)'
Set-Part 'func make(id,w,b,img):
	base=id' 'func index_shapes(where):
	# Collision lookup, in the same 56 m cells the game uses.
	at=where
	cells={}
	var offset=Vector2(at.x,at.z)
	var move=Transform2D(0,offset)
	for w in objects:
		var rect=Rect2(w[0].position+offset,w[0].size)
		var copy=[rect,w[1],w[2],move*w[3],base]
		for ix in range(floori((rect.position.x-6)/56),floori((rect.end.x+6)/56)+1):
			for iz in range(floori((rect.position.y-6)/56),floori((rect.end.y+6)/56)+1):
				var cell=Vector2i(ix,iz)
				if not cells.has(cell): cells[cell]=[]
				cells[cell].append(copy)
func build_ground():
	for j in 65:
		for i in 65:
			var k=j*65+i
			ground_uv.append(Vector2(i,j)/64.)
			ground_v.append(Vector3(i*side/64.,grid[k]-.045,j*side/64.))
			ground_n.append(Vector3(grid[k-mini(1,i)]-grid[k+mini(1,64-i)],side/32.,grid[k-65*mini(1,j)]-grid[k+65*mini(1,64-j)]).normalized())
			if j*i!=0: ground_i.append_array(PackedInt32Array([k-66,k-65,k-1,k-1,k-65,k]))
	for b in 4:
		var lower=ground_v.size()
		for i in 65:
			var index=[i,4160+i,i*65,i*65+64][b]
			ground_v.append(ground_v[index]-Vector3.UP*55)
			ground_n.append(Vector3.UP)
			ground_uv.append(ground_uv[index])
			if i>0:
				var prev=index-(1 if b<2 else 65)
				var a=lower+i
				ground_i.append_array(PackedInt32Array([prev,index,a,prev,a,a-1,index,prev,a,a,prev,a-1]))
func seal_edges():
	for b in 4:
		for i in 65:
			var index=[i,4160+i,i*65,i*65+64][b]
			ground_v[index].y=grid[index]-.045
			ground_v[4225+b*65+i].y=ground_v[index].y-55
func make(id,w,b,img,where=Vector3.ZERO):
	base=id'
Set-Part '	for j in 4400:' '	for j in 7600:
		if branches.size()>=2600: break'
Set-Part 'and (j>740 or routes.size()<12)' 'and (j>1900 or routes.size()<12)'
Set-Part '	mask.generate_mipmaps()
' '	mask.generate_mipmaps()
	build_ground()
	index_shapes(where)
'
Save-Source 'chunk.gd'

Read-Source 'town.gd'
Set-Function 'register' 'func land_y' 'func register(chunk):
	var where=relative(chunk.base)
	if chunk.at!=where: chunk.index_shapes(where)
	for cell in chunk.cells:
		if zones.has(cell): zones[cell].append_array(chunk.cells[cell])
		else: zones[cell]=chunk.cells[cell]
	chunk.cells={}'
Set-Function 'terrain_mesh' 'func attach_chunk' 'func terrain_mesh(chunk):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=chunk.ground_v
	arrays[Mesh.ARRAY_NORMAL]=chunk.ground_n
	arrays[Mesh.ARRAY_TEX_UV]=chunk.ground_uv
	arrays[Mesh.ARRAY_INDEX]=chunk.ground_i
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return m'
Set-Part '	var root=node(relative(id))
	var mat=ShaderMaterial.new()' '	for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		var nb=id+delta
		if not chunks.has(nb): continue
		var other=chunks[nb][0]
		for i in 65:
			var a=i*65+(64 if delta.x>0 else 0) if delta.x else i+(4160 if delta.y>0 else 0)
			var b=i*65+(64 if delta.x<0 else 0) if delta.x else i+(4160 if delta.y<0 else 0)
			chunk.grid[a]=other.grid[b]
	chunk.seal_edges()
	var root=node(relative(id))
	var mat=ShaderMaterial.new()'
Set-Part '	for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		var nb=id+delta
		if not chunks.has(nb): continue
		var other=chunks[nb][0]
		for i in 65:
			var a=i*65+(64 if delta.x>0 else 0) if delta.x else i+(4160 if delta.y>0 else 0)
			var b=i*65+(64 if delta.x<0 else 0) if delta.x else i+(4160 if delta.y<0 else 0)
			chunk.grid[a]=other.grid[b]
	chunks[id][2].mesh=terrain_mesh(chunk)
	if tile_coord' '	if tile_coord'
Set-Part '			pos.y=land_y(pos)
			find_open()
		elif ride>=0: pos.y=maxf(pos.y,land_y(pos)+5.)' '			pos.y=land_y(pos)
			find_open(arriving)
			arriving=false
		elif ride>=0: pos.y=maxf(pos.y,land_y(pos)+5.)'
Set-Part 'chunk.gd").new().make(id,side,pair[0],pair[1]))' 'chunk.gd").new().make(id,side,pair[0],pair[1],relative(id)))'
Set-Part 'work.make.bind(id,side,pair[0],pair[1])' 'work.make.bind(id,side,pair[0],pair[1],relative(id))'
Set-Part 'req.timeout=14' 'req.timeout=30'
Set-Part '		for id in chunks.keys():
			if id in demands: continue
			chunks[id][1].queue_free()
			chunks.erase(id)
			for cell in zones.keys():
				var group=zones[cell]
				for j in range(group.size()-1,-1,-1):
					if group[j][4]==id: group.remove_at(j)
				if group.is_empty(): zones.erase(cell)
' '		var dropped={}
		for id in chunks.keys():
			if id in demands: continue
			chunks[id][1].queue_free()
			chunks.erase(id)
			dropped[id]=true
		if dropped.size():
			for cell in zones.keys():
				var group=zones[cell].filter(func(w): return not dropped.has(w[4]))
				if group.is_empty(): zones.erase(cell)
				else: zones[cell]=group
'
Set-Part 'var pending_landing=false' 'var pending_landing=false
var arriving=false'
Set-Part '	vy=0
	speed=0
	if load_local(info[0]):
		pos.y=land_y(pos)
		find_open()' '	vy=0
	speed=0
	arriving=title!="100 York"
	if load_local(info[0]):
		pos.y=land_y(pos)
		find_open(arriving)
		arriving=false'
Set-Part 'func find_open():' 'func find_open(street=false):'
Set-Part '	if not blocked(pos) and clear_space(pos): return
	var nearest_road=null
	var dist=70.' '	# Arrivals go to the nearest street so nobody starts inside a courtyard.
	var clear=not blocked(pos) and clear_space(pos)
	if clear and not street: return
	var nearest_road=null
	var dist=170. if street else 70.'
Set-Part '		pos=nearest_road
		return
' '		pos=nearest_road
		return
	if clear: return
'
Set-Part 'for i in 30: active_pop' 'for i in 44: active_pop'
Set-Part 'for i in 20: driving_pop' 'for i in 28: driving_pop'
Set-Part '		if row[0].distance_squared_to(d)<180000:
			if current_id==origin_id and (row[0]-chunk.local_york).length()<85: continue
			list.append(row)
	list.sort_custom(func(a,b):return d.distance_squared_to(a[0])<d.distance_squared_to(b[0]))
	for j in mini(list.size(),48): tracks.append(list[j])' '		var gap=d.distance_squared_to(Geometry2D.get_closest_point_to_segment(d,row[0],row[1]))
		if gap<130000:
			if current_id==origin_id and (row[0]-chunk.local_york).length()<85: continue
			list.append([gap,row])
	list.sort_custom(func(a,b):return a[0]<b[0])
	for j in mini(list.size(),30): tracks.append(list[j][1])'
Set-Function 'add_limb' 'func create_trees' 'func add_limb(st,p,q,r,c,taper=.55,sides=6):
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
			st.set_uv(Vector2(j/float(sides),row[2]))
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
		st.add_vertex(p+across*x+along*y)'
Set-Function 'create_trees' 'func elm' 'func create_trees():
	# Unit-height trees. The base mesh is what you see everywhere; the second mesh
	# adds finer foliage and twigs to the trees closest to the player.
	var random=RandomNumberGenerator.new()
	random.seed=900721
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://leaf.gdshader")
	mat.set_shader_parameter("leaves",preload("res://leaves.png"))
	var spin=func(): return Vector3(random.randfn(),random.randfn(),random.randfn()).normalized()
	var species=[[.635,.36,.335,"55812f","5b4a3d"],[.6,.44,.33,"47702b","4d4239"],[.665,.33,.31,"6d9038","66584b"],[.63,.255,.345,"82a048","bdb8ab"]]
	for k in 5:
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var fine=SurfaceTool.new()
		fine.begin(Mesh.PRIMITIVE_TRIANGLES)
		if k<4:
			var kind=species[k]
			var mid=Vector3(.012*(k-1.5),kind[0],0)
			var radii=Vector3(kind[1],kind[2],kind[1])
			var col=Color(kind[3])
			var bark=Color(kind[4])
			var fork=Vector3(mid.x*.6,mid.y-radii.y*.72,0)
			add_limb(st,Vector3(0,-.04,0),Vector3(fork.x*.3,.05,0),.036,bark,.68)
			add_limb(st,Vector3(fork.x*.3,.05,0),fork,.0245,bark,.8)
			add_limb(st,fork,mid+Vector3(.01,radii.y*.45,.01),.0196,bark,.3,5)
			for j in 17:
				var dir=Vector3(0,1.-2.*(j+.5)/17.,0)
				var ring=sqrt(1.-dir.y*dir.y)
				dir.x=cos(j*2.39996+k)*ring
				dir.z=sin(j*2.39996+k)*ring
				var centre=mid+dir*radii*random.randf_range(.56,.74)
				var root=fork.lerp(mid,clampf(.1+(centre.y-fork.y)*.9,.05,.95))
				if dir.y<.75: add_limb(st,root,root.lerp(centre,.86),.0098,bark,.36,4)
				for z in 2: add_limb(fine,root.lerp(centre,.55),centre+spin.call()*.07,.0036,bark,.4,3)
				for i in 29:
					var out=spin.call()
					var p=centre+out*random.randf_range(.035,.135)
					var rel=(p-mid)/radii
					var shade=clampf(.5+.52*rel.length(),.55,1.04)*lerpf(.8,1.1,clampf(rel.y*.5+.5,0,1))*random.randf_range(.88,1.1)
					var tint=Color(col.r*shade,col.g*shade,col.b*shade).lerp(Color("a3b04e"),random.randf()*.13)
					var normal=(rel.normalized()+Vector3.UP*.32).normalized()
					var facing=(out+spin.call()*.8).normalized()
					if i<9: add_leaves(st,p,facing,spin.call(),random.randf_range(.082,.112),tint,false,normal)
					else: add_leaves(fine,centre+out*random.randf_range(.07,.165),facing,spin.call(),random.randf_range(.042,.062),tint,false,normal)
		else:
			var bark=Color("54443a")
			add_limb(st,Vector3(0,-.04,0),Vector3(0,.97,0),.021,bark,.08)
			for tier in 15:
				var t=tier/14.
				var reach=lerpf(.225,.028,pow(t,.86))
				var level=lerpf(.17,.965,t)
				var count=maxi(4,8-int(t*5))
				for j in count*3:
					var a=j*TAU/count+tier*1.31+random.randf()*.3
					var out=Vector3(cos(a),0,sin(a))
					var far=random.randf_range(.42,.62)
					var p=Vector3(0,level-reach*far*.42,0)+out*reach*far
					var shade=random.randf_range(.72,1.04)*lerpf(.82,1.1,t)
					var tint=Color(.20*shade,.36*shade,.21*shade)
					var tilt=(Vector3.UP+out*.5+spin.call()*.2).normalized()
					if j<count: add_leaves(st,p,tilt,out,reach*.52+.016,tint,true,(out+Vector3.UP*.7).normalized())
					else: add_leaves(fine,p+Vector3(0,random.randf_range(-.022,.022),0)+out*reach*.12,tilt+spin.call()*.3,out,reach*.31+.012,tint,true,(out+Vector3.UP*.7).normalized())
		st.set_material(mat)
		meshes["tree"+str(k)]=st.commit()
		fine.set_material(mat)
		tree_types.append(fine.commit())'
Save-Source 'town.gd'
'patched'
