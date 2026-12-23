extends RefCounted
# Runs person_sculpt.comp on the graphics card and turns the shapes into meshes with levels of detail.
var rd
var shader
var pipe
var buffers=[]
var params
const CELLS=9000000
const POINTS=400000
func start():
	rd=RenderingServer.create_local_rendering_device()
	var src=RDShaderSource.new()
	src.source_compute=FileAccess.get_file_as_string("res://../person_sculpt.comp").replace("\r\n","\n")
	var spirv=rd.shader_compile_spirv_from_source(src)
	if spirv.compile_error_compute!="":
		print(spirv.compile_error_compute)
		return false
	shader=rd.shader_create_from_spirv(spirv)
	pipe=rd.compute_pipeline_create(shader)
	for size in [CELLS*4,CELLS*4,POINTS*80,POINTS*2*24,16,256]: buffers.append(rd.storage_buffer_create(size))
	var us=[]
	for i in buffers.size():
		var x=RDUniform.new()
		x.uniform_type=RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		x.binding=i
		x.add_id(buffers[i])
		us.append(x)
	params=rd.uniform_set_create(us,shader,0)
	return true
func go(mode,part,lo,cell,size,count,points=0):
	var push=PackedFloat32Array([lo.x,lo.y,lo.z,cell]).to_byte_array()+PackedInt32Array([size.x,size.y,size.z,0,mode,part,points,0]).to_byte_array()
	var l=rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(l,pipe)
	rd.compute_list_bind_uniform_set(l,params,0)
	rd.compute_list_set_push_constant(l,push,push.size())
	var groups=int(ceil(count/64.))
	rd.compute_list_dispatch(l,mini(groups,65535),int(ceil(groups/65535.)),1)
	rd.compute_list_end()
	rd.submit()
	rd.sync()
func sculpt(part,p,box,cell):
	# p: the 64 numbers of the shape. Returns corners, slopes, bones and triangles, all still at full detail.
	p=PackedFloat32Array(p)
	p.resize(64)
	rd.buffer_update(buffers[5],0,256,p.to_byte_array())
	rd.buffer_update(buffers[4],0,16,PackedInt32Array([0,0,0,0]).to_byte_array())
	var size=Vector3i((box.size/cell).ceil())+Vector3i.ONE*2
	var total=size.x*size.y*size.z
	if total>CELLS: print("TOO BIG ",part," ",total)
	for m in 3: go(m,part,box.position,cell,size,total)
	var n=rd.buffer_get_data(buffers[4]).to_int32_array()
	if n[0]>POINTS: print("TOO MANY ",n)
	go(3,part,box.position,cell,size,n[0],n[0])
	var v=rd.buffer_get_data(buffers[2],0,n[0]*80).to_float32_array()
	var out={"n":n[0],"index":rd.buffer_get_data(buffers[3],0,n[1]*24).to_int32_array(),"raw":v}
	return out
func locks(p,roots):
	# roots: [place, length, seed]. Returns 8 stops of place and slope for each.
	p=PackedFloat32Array(p)
	p.resize(64)
	rd.buffer_update(buffers[5],0,256,p.to_byte_array())
	var v=PackedFloat32Array()
	for r in roots: v.append_array(PackedFloat32Array([r[0].x,r[0].y,r[0].z,r[1],0,0,0,r[2],0,0,0,0,0,0,0,0,0,0,0,0]))
	rd.buffer_update(buffers[2],0,v.size()*4,v.to_byte_array())
	go(4,20,Vector3.ZERO,1.,Vector3i.ONE,roots.size(),roots.size())
	return rd.buffer_get_data(buffers[0],0,roots.size()*8*24).to_float32_array()
func shape(part,p,box,cell,goals):
	# goals: triangles wanted near, middle and far.
	var s=sculpt(part,p,box,cell)
	var v=s.raw
	var ps=PackedVector3Array()
	var ns=PackedVector3Array()
	ps.resize(s.n)
	ns.resize(s.n)
	for i in s.n:
		ps[i]=Vector3(v[i*20],v[i*20+1],v[i*20+2])
		ns[i]=Vector3(v[i*20+4],v[i*20+5],v[i*20+6])
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=ps
	a[Mesh.ARRAY_NORMAL]=ns
	a[Mesh.ARRAY_INDEX]=s.index
	var im=ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES,a)
	im.generate_lods(25.,60.,[])
	var steps=[s.index]
	for i in im.get_surface_lod_count(0): steps.append(im.get_surface_lod_indices(0,i))
	# Simplify once more, less strictly, for the far level.
	for r in 3:
		if steps[-1].size()/3<goals[-1]*1.3: break
		a[Mesh.ARRAY_INDEX]=steps[-1]
		var im2=ImporterMesh.new()
		im2.add_surface(Mesh.PRIMITIVE_TRIANGLES,a)
		im2.generate_lods(80.,80.,[])
		for i in im2.get_surface_lod_count(0): steps.append(im2.get_surface_lod_indices(0,i))
	var sizes=steps.map(func(x): return x.size()/3)
	var pick=[]
	for g in goals:
		var best=steps[0]
		for x in steps:
			if absf(log(x.size()/3./g))<absf(log(best.size()/3./g)): best=x
		pick.append(best)
	# Keep only the corners in use. Every triangle belongs to one bone, so a torn-off part ends cleanly:
	# corners on a border between two bones are stored once for each.
	var map_={}
	var keep=PackedInt32Array()
	var owner_=PackedInt32Array()
	var levels=[]
	for x in pick:
		var y=PackedInt32Array()
		y.resize(x.size())
		for i in range(0,x.size(),3):
			var t=[int(v[x[i]*20+8]),int(v[x[i+1]*20+8]),int(v[x[i+2]*20+8])]
			var own=t[1] if t[1]==t[2] else t[0]
			for j in 3:
				var e=x[i+j]*17+own
				if not map_.has(e):
					map_[e]=keep.size()
					keep.append(x[i+j])
					owner_.append(own)
				y[i+j]=map_[e]
		levels.append(y)
	var out={"v":PackedVector3Array(),"n":PackedVector3Array(),"ao":PackedFloat32Array(),"aux":PackedVector3Array(),"bones":PackedInt32Array(),"weights":PackedFloat32Array(),"top":owner_,"levels":levels}
	for e in keep:
		out.v.append(ps[e])
		out.n.append(ns[e])
		out.ao.append(v[e*20+3])
		out.aux.append(Vector3(v[e*20+16],v[e*20+17],v[e*20+18]))
		for j in 4:
			out.bones.append(int(v[e*20+8+j]))
			out.weights.append(v[e*20+12+j])
	print("part %d full %d levels %s -> %s corners %d"%[part,s.index.size()/3,str(sizes.slice(0,8)),str(levels.map(func(x): return x.size()/3)),keep.size()])
	return out
