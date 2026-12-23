extends SceneTree
# bake_fleet.gd -- <from> <count> : turns the glTF vehicles in work/models/vehicles into the game's own files in york/fleet.
# Each one is turned to face -Z, set on the ground, scaled so that its length is 1, cut into body and wheels,
# given simpler versions for the distance, and its pictures are packed for the graphics card.
# Needs a window (or --headless); run in several copies with different ranges to go faster.
const SRC="../models/vehicles"
const OUT="res://fleet"
const Plan=preload("res://fleet_plan.gd")
func _init(): run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args()
	var list=Plan.MODELS.keys()
	list.sort()
	if a.size()==1: list=a[0].split(",")
	elif a.size()>1: list=list.slice(int(a[0]),int(a[0])+int(a[1]))
	DirAccess.make_dir_recursive_absolute(OUT)
	for slug in list: bake(slug)
	quit()
func bake(slug):
	var plan=Plan.MODELS[slug]
	var d=GLTFDocument.new()
	var s=GLTFState.new()
	if d.append_from_file(SRC.path_join(slug+".glb"),s)!=OK:
		print("BAD ",slug)
		return
	var scene=d.generate_scene(s)
	root.add_child(scene)
	var node=scene.find_children("*","MeshInstance3D",true,false)[0]
	var mat=node.mesh.surface_get_material(0)
	var arr=node.mesh.surface_get_arrays(0)
	var turn=Transform3D(Basis(Vector3.UP,PI+plan.get("turn",0.)),Vector3.ZERO)*node.global_transform
	var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	var nn:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
	var idx:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
	var box=AABB(turn*v[0],Vector3.ZERO)
	for i in v.size():
		v[i]=turn*v[i]
		nn[i]=(turn.basis*nn[i]).normalized()
		box=box.expand(v[i])
	var size=box.size
	var k=1./size.z
	var shift=Vector3(-box.get_center().x,-box.position.y,-box.get_center().z)
	for i in v.size(): v[i]=(v[i]+shift)*k
	size*=k
	# Wheels
	var tri=PackedByteArray()
	tri.resize(idx.size()/3)
	var wheels=[]
	if plan.get("wheels",true): wheels=find_wheels(v,idx,size,plan)
	for w in wheels.size():
		var o=wheels[w]
		for t in tri.size():
			if tri[t]!=0: continue
			var inside=true
			for j in 3:
				var p=v[idx[t*3+j]]
				var r=Vector2(p.z-o.z,p.y-o.y).length()
				if r>o.r*1.035 or p.x<o.x0 or p.x>o.x1:
					inside=false
					break
			if inside: tri[t]=w+1
	# Rotors and propellers come away too: {name: [centre, radius, half depth, axis]}
	var spin=plan.get("spin",[])
	for w in spin.size():
		var o=spin[w]
		var c=Vector3(o[0],o[1],o[2])
		for t in tri.size():
			if tri[t]!=0: continue
			var mid=(v[idx[t*3]]+v[idx[t*3+1]]+v[idx[t*3+2]])/3.-c
			var deep=mid[o[5]]
			mid[o[5]]=0.
			if absf(deep)<o[4] and mid.length()<o[3]: tri[t]=wheels.size()+w+1
	var out=preload("res://fleet_model.gd").new()
	out.slug=slug
	out.size=size
	out.body=piece(v,nn,uv,idx,tri,0,Vector3.ZERO,true)
	for w in wheels.size():
		var o=wheels[w]
		var at=Vector3((o.x0a+o.x1a)*.5,o.y,o.z)
		out.wheels.append(piece(v,nn,uv,idx,tri,w+1,at,false))
		out.hubs.append(at)
		out.radii.append(o.r)
	for w in spin.size():
		var at=Vector3(spin[w][0],spin[w][1],spin[w][2])
		out.spinners.append(piece(v,nn,uv,idx,tri,wheels.size()+w+1,at,false))
		out.spin_at.append(at)
		out.spin_axis.append(spin[w][5])
		out.spin_r.append(spin[w][3])
	# Outline from the side: heights from nose to tail.
	var top=PackedFloat32Array()
	top.resize(24)
	for i in v.size():
		if absf(v[i].x)<size.x*.40:
			var j=clampi(int((v[i].z+.5)*24.),0,23)
			top[j]=maxf(top[j],v[i].y)
	out.top=top
	# Pictures
	var alb=mat.albedo_texture.get_image()
	var mr=mat.roughness_texture.get_image()
	var nor=mat.normal_texture.get_image() if mat.normal_texture else null
	for im in [alb,mr,nor]: if im!=null and im.is_compressed(): im.decompress()
	var got=paint_of(alb,mr,v,nn,uv,idx,tri,size,plan)
	out.paint=got[0]
	out.repaint=got[1]
	mask(alb,mr,out.paint,got[1])
	out.albedo=pack(alb,plan.get("tex",2048),Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_SRGB,true)
	out.surface=pack(mr,512,Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_GENERIC,false)
	if nor!=null: out.normal=pack(nor,512,Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_NORMAL,false,true)
	ResourceSaver.save(out,OUT.path_join(slug+".res"),ResourceSaver.FLAG_COMPRESS)
	var f=FileAccess.get_file_as_bytes(OUT.path_join(slug+".res")).size()
	print("BAKED ",slug," size ",size.snappedf(.001)," wheels ",wheels.map(func(o): return [snappedf(o.z,.001),snappedf(o.r,.001),snappedf(o.x0a,.001),snappedf(o.x1a,.001)])," tris ",out.wheels.map(func(m): return tris(m))," body ",tris(out.body)," spin ",out.spinners.map(func(m): return tris(m))," paint ",out.paint.to_html(false)," ",snappedf(got[2],.01)," KB ",f/1024)
	scene.free()
func tris(m): return m.surface_get_array_index_len(0)/3 if m!=null else 0
func pack(im,most,mode,source,srgb,normal=false):
	im=im.duplicate()
	im.clear_mipmaps()
	if im.get_width()>most: im.resize(most,most,Image.INTERPOLATE_LANCZOS)
	im.convert(Image.FORMAT_RGB8)
	im.generate_mipmaps(normal)
	im.compress(mode,source)
	return ImageTexture.create_from_image(im)
func find_wheels(v,idx,size,plan):
	# Tyres touch the ground: group the lowest points, then find the circle through each group's tread.
	if plan.has("hubs"):
		# Given by hand: [z, radius, inner x, outer x], mirrored unless the wheel is in the middle
		var out1=[]
		for h in plan.hubs:
			for f in ([-1.,1.] if h[2]>0. else [1.]):
				var a=minf(f*h[2],f*h[3])
				var b=maxf(f*h[2],f*h[3])
				out1.append({"z":h[0],"r":h[1],"y":h[1],"x0":a,"x1":b,"x0a":a,"x1a":b})
		return out1
	var low=[]
	for p in v: if p.y<size.y*.022: low.append(p)
	var groups=[]
	low.sort_custom(func(a,b): return a.z<b.z)
	var single=plan.get("bike",false)
	for p in low:
		var home=null
		for g in groups:
			if absf(p.z-g.z1)<.035 and (single or signf(p.x)==signf(g.x)): home=g
		if home==null:
			groups.append({"z0":p.z,"z1":p.z,"x":p.x,"x0":p.x,"x1":p.x,"n":1})
		else:
			home.z1=maxf(home.z1,p.z)
			home.x0=minf(home.x0,p.x)
			home.x1=maxf(home.x1,p.x)
			home.n+=1
	var out=[]
	for g in groups:
		if g.n<6 or g.x1-g.x0<size.x*.02: continue
		var best=-1.
		var pick=null
		var wide=g.x1-g.x0
		var pts=[]
		for p in v: if p.x>g.x0-wide*.25 and p.x<g.x1+wide*.25 and p.y<size.y*(.98 if single else .62) and absf(p.z-(g.z0+g.z1)*.5)<.24: pts.append(Vector2(p.z,p.y))
		var most=plan.get("rmax",.13 if not single else .20)
		var r=plan.get("rmin",.045 if not single else .10)
		while r<most:
			for dz in range(-4,5):
				var c=Vector2((g.z0+g.z1)*.5+dz*.003,r)
				var bins={}
				for p in pts:
					var q=p-c
					if absf(q.length()-r)<r*.022: bins[int((q.angle()+PI)/TAU*40.)]=true
				# The lower half of a tyre is never hidden.
				var score=0.
				for j in bins: score+=1. if j<21 else .55
				score*=1.+r*.8
				if score>best:
					best=score
					pick=[c.x,r]
			r+=.0012
		if best<12.: continue
		# The tyre is wider at its belly than where it touches the road.
		var belly=[]
		for p in v:
			var q=Vector2(p.z-pick[0],p.y-pick[1])
			if q.length()>pick[1]*.86 and q.length()<pick[1]*1.03 and p.y<pick[1]*.7 and p.x>g.x0-size.x*.12 and p.x<g.x1+size.x*.12: belly.append(p.x)
		belly.sort()
		if belly.size()>20:
			g.x0=minf(g.x0,belly[int(belly.size()*.02)])
			g.x1=maxf(g.x1,belly[int(belly.size()*.98)])
			wide=(g.x1-g.x0)*(.35 if single else 1.)
		var side=signf(g.x0+g.x1)
		var out0=g.x0-wide*.30
		var out1=g.x1+wide*.30
		if not single:
			if side>0.:
				out1=9.
				out0=g.x0-wide*.35
			else:
				out0=-9.
				out1=g.x1+wide*.35
		out.append({"z":pick[0],"r":pick[1],"y":pick[1],"x0":out0,"x1":out1,"x0a":g.x0,"x1a":g.x1})
	# Two groups on the same tyre are one.
	var i=0
	while i<out.size():
		var j=i+1
		while j<out.size():
			if absf(out[i].z-out[j].z)<out[i].r*.8 and (single or signf(out[i].x0a+out[i].x1a)==signf(out[j].x0a+out[j].x1a)): out.remove_at(j)
			else: j+=1
		i+=1
	return out
func piece(v,nn,uv,idx,tri,which,at,lods):
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var map={}
	var p=PackedVector3Array()
	var n=PackedVector3Array()
	var u=PackedVector2Array()
	var ix=PackedInt32Array()
	for t in tri.size():
		if tri[t]!=which: continue
		for j in 3:
			var i=idx[t*3+j]
			if not map.has(i):
				map[i]=p.size()
				p.append(v[i]-at)
				n.append(nn[i])
				u.append(uv[i])
			ix.append(map[i])
	if ix.is_empty(): return null
	a[Mesh.ARRAY_VERTEX]=p
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_TEX_UV]=u
	a[Mesh.ARRAY_INDEX]=ix
	var st=SurfaceTool.new()
	st.create_from_arrays(a)
	st.generate_tangents()
	var im=ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES,st.commit_to_arrays(),[],{},null,"",Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	im.generate_lods(25.,60.,[])
	return im.get_mesh()
func paint_of(alb,mr,v,nn,uv,idx,tri,size,plan):
	# The colour most of the bodywork has, and whether it can be told apart from everything else.
	var bins={}
	var total=0.
	var w=alb.get_width()
	var h=alb.get_height()
	for t in tri.size():
		if tri[t]!=0: continue
		var a=idx[t*3]
		var b=idx[t*3+1]
		var c=idx[t*3+2]
		var area=(v[b]-v[a]).cross(v[c]-v[a]).length()
		var mid=(v[a]+v[b]+v[c])/3.
		if nn[a].y<-.4 or mid.y<size.y*.22: continue
		var q=(uv[a]+uv[b]+uv[c])/3.
		var col=alb.get_pixel(clampi(int(fposmod(q.x,1.)*w),0,w-1),clampi(int(fposmod(q.y,1.)*h),0,h-1))
		var key=Vector3i(int(col.r*9.),int(col.g*9.),int(col.b*9.))
		if not bins.has(key): bins[key]=[0.,Vector3.ZERO]
		bins[key][0]+=area
		bins[key][1]+=Vector3(col.r,col.g,col.b)*area
		total+=area
	var best=null
	for key in bins:
		var m=bins[key][1]/bins[key][0]
		var sat=maxf(m.x,maxf(m.y,m.z))-minf(m.x,minf(m.y,m.z))
		# Prefer real colour over glass, tyres and shadow.
		var score=bins[key][0]*(1.+sat*2.)
		if maxf(m.x,maxf(m.y,m.z))<.16: score*=.5
		if best==null or score>best[0]: best=[score,m,bins[key][0]]
	if plan.has("paint"):
		var c1=Color(plan.paint)
		return [c1,plan.get("repaint",true),1.]
	var m=best[1]
	var top=maxf(m.x,maxf(m.y,m.z))
	var sat=(top-minf(m.x,minf(m.y,m.z)))
	return [Color(m.x,m.y,m.z),plan.get("wheels",true) and plan.get("repaint",sat>.16 or top>.42),best[2]/maxf(.0001,total)]
func mask(alb,mr,paint,on):
	# The unused first channel of the surface picture says where the paint is.
	mr.convert(Image.FORMAT_RGB8)
	alb.convert(Image.FORMAT_RGB8)
	mr.resize(1024,1024,Image.INTERPOLATE_BILINEAR)
	var small=alb.duplicate()
	small.resize(1024,1024,Image.INTERPOLATE_BILINEAR)
	var ad=small.get_data()
	var md=mr.get_data()
	var pm=maxf(paint.r,maxf(paint.g,paint.b))
	var pr=paint.r/pm
	var pg=paint.g/pm
	var pb=paint.b/pm
	var sat=1.-minf(pr,minf(pg,pb))
	for i in 1024*1024:
		var k=0.
		if on:
			var r=ad[i*3]/255.
			var g=ad[i*3+1]/255.
			var b=ad[i*3+2]/255.
			var m=maxf(.004,maxf(r,maxf(g,b)))
			var off=absf(r/m-pr)+absf(g/m-pg)+absf(b/m-pb)
			if sat>.25: k=clampf(2.1-off*(2.3 if m>pm*.4 else 1.6),0.,1.)*clampf((m/pm-.05)*9.,0.,1.)
			else: k=clampf(2.0-off*5.,0.,1.)*clampf((m/pm-.42)*5.,0.,1.)
			if m>pm*1.9: k=0.
		md[i*3]=int(k*255.)
	mr.set_data(1024,1024,false,Image.FORMAT_RGB8,md)
