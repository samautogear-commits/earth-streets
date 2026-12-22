extends RefCounted
# Small mesh builder. Colour is per vertex, UV holds (metallic, roughness), UV2.x a lamp kind.
static var ready=false
static var box_v:PackedVector3Array
static var box_n:PackedVector3Array
static var tube_v:PackedVector3Array
static var tube_n:PackedVector3Array
static var ball_v:PackedVector3Array
static var ball_n:PackedVector3Array
static var soft_v:PackedVector3Array
var v=PackedVector3Array()
var n=PackedVector3Array()
var c=PackedColorArray()
var u=PackedVector2Array()
var k=PackedVector2Array()
static func flat(m):
	var a=m.surface_get_arrays(0)
	var out=[PackedVector3Array(),PackedVector3Array()]
	for i in a[Mesh.ARRAY_INDEX]:
		out[0].append(a[Mesh.ARRAY_VERTEX][i])
		out[1].append(a[Mesh.ARRAY_NORMAL][i])
	return out
static func prepare():
	# Unit shapes, made once on the main thread and then only read.
	if ready: return
	var m=BoxMesh.new()
	var r=flat(m)
	box_v=r[0]
	box_n=r[1]
	m.subdivide_width=2
	m.subdivide_height=2
	m.subdivide_depth=2
	soft_v=flat(m)[0]
	m=CylinderMesh.new()
	m.top_radius=.5
	m.bottom_radius=.5
	m.height=1
	m.radial_segments=12
	m.rings=0
	r=flat(m)
	tube_v=r[0]
	tube_n=r[1]
	m=SphereMesh.new()
	m.radial_segments=14
	m.rings=7
	r=flat(m)
	ball_v=r[0]
	ball_n=r[1]
	ready=true
func add(points,normals,col,rough,metal,kind):
	v.append_array(points)
	n.append_array(normals)
	var size=points.size()
	var cs=PackedColorArray()
	cs.resize(size)
	cs.fill(col)
	c.append_array(cs)
	var us=PackedVector2Array()
	us.resize(size)
	us.fill(Vector2(metal,rough))
	u.append_array(us)
	us.fill(Vector2(kind,0))
	k.append_array(us)
func box(t:Transform3D,size:Vector3,col,rough=.75,metal=0.,kind=0.):
	add(Transform3D(t.basis.scaled_local(size),t.origin)*box_v,Transform3D(t.basis,Vector3.ZERO)*box_n,col,rough,metal,kind)
func ball(t:Transform3D,size:Vector3,col,rough=.75,metal=0.,kind=0.):
	add(Transform3D(t.basis.scaled_local(size),t.origin)*ball_v,Transform3D(t.basis,Vector3.ZERO)*ball_n,col,rough,metal,kind)
func tube(a:Vector3,b:Vector3,r0:float,r1:float,col,rough=.75,metal=0.,kind=0.):
	var y=b-a
	var x=y.cross(Vector3.RIGHT if absf(y.normalized().x)<.8 else Vector3.BACK).normalized()
	var z=x.cross(y).normalized()
	var ps=Transform3D(Basis(x,y,z),(a+b)*.5)*PackedVector3Array(tube_shape(r0,r1))
	add(ps,Transform3D(Basis(x,y.normalized(),z),Vector3.ZERO)*tube_n,col,rough,metal,kind)
func tube_shape(r0,r1):
	var out=tube_v.duplicate()
	for i in out.size():
		var r=2.*(r1 if out[i].y>0 else r0)
		out[i]=Vector3(out[i].x*r,out[i].y,out[i].z*r)
	return out
func soft(t:Transform3D,size:Vector3,r,col,rough=.6,metal=0.,kind=0.):
	# Box with rounded edges.
	var ps=PackedVector3Array()
	var ns=PackedVector3Array()
	r=minf(r,minf(size.x,minf(size.y,size.z))*.49)
	var inner=size*.5-Vector3.ONE*r
	for p in soft_v:
		var q=p*2.
		# Outer rows of the grid land on the rounded edge.
		var w=Vector3()
		for i in 3: w[i]=signf(q[i])*(size[i]*.5 if absf(q[i])>.9 else inner[i]) if absf(q[i])>.2 else 0.
		var core=w.clamp(-inner,inner)
		var d=w-core
		var nn=d.normalized()
		ps.append(core+nn*r)
		ns.append(nn)
	add(t*ps,Transform3D(t.basis,Vector3.ZERO)*ns,col,rough,metal,kind)
func quad(a,b,d,e,normal,col,rough=.8,metal=0.,kind=0.):
	var ns=PackedVector3Array()
	ns.resize(6)
	ns.fill(normal)
	add(PackedVector3Array([a,b,d,a,d,e]),ns,col,rough,metal,kind)
func lathe(rows,col,rough=.6,metal=0.,sides=16,at=Vector3.ZERO):
	# rows of [radius, height]
	var ps=PackedVector3Array()
	var ns=PackedVector3Array()
	for i in range(1,rows.size()):
		var a=rows[i-1]
		var b=rows[i]
		var slope=Vector2(b[1]-a[1],a[0]-b[0]).normalized()
		for j in sides:
			var p=j*TAU/sides
			var q=(j+1)*TAU/sides
			for e in [[a,p],[a,q],[b,q],[a,p],[b,q],[b,p]]:
				ps.append(at+Vector3(cos(e[1])*e[0][0],e[0][1],sin(e[1])*e[0][0]))
				ns.append(Vector3(cos(e[1])*slope.x,slope.y,sin(e[1])*slope.x))
	add(ps,ns,col,rough,metal,0.)
func arrays():
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_COLOR]=c
	a[Mesh.ARRAY_TEX_UV]=u
	a[Mesh.ARRAY_TEX_UV2]=k
	return a
func mesh(mat):
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays())
	m.surface_set_material(0,mat)
	return m
