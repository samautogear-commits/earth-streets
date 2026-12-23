extends "res://../bake_fleet.gd"
# bake_pieces.gd [slug,slug] : the furniture in work/models/furniture becomes york/pieces/*.res, in metres, back to the wall.
const Pieces=preload("res://piece_plan.gd")
func run():
	var a=OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute("res://pieces")
	for slug in (Pieces.MODELS.keys() if a.is_empty() else a[0].split(",")): one(slug)
	quit()
func one(slug):
	var o=Pieces.MODELS[slug]
	var d=GLTFDocument.new()
	var s=GLTFState.new()
	if d.append_from_file("../models/furniture/"+slug+".glb",s)!=OK:
		print("BAD ",slug)
		return
	var scene=d.generate_scene(s)
	root.add_child(scene)
	var node=scene.find_children("*","MeshInstance3D",true,false)[0]
	var mat=node.mesh.surface_get_material(0)
	var arr=node.mesh.surface_get_arrays(0)
	var turn=Transform3D(Basis(Vector3.UP,o.get("turn",0.)),Vector3.ZERO)*node.global_transform
	var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	var nn:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
	var box=AABB(turn*v[0],Vector3.ZERO)
	for i in v.size():
		v[i]=turn*v[i]
		nn[i]=(turn.basis*nn[i]).normalized()
		box=box.expand(v[i])
	var k=o.w/box.size.x if o.has("w") else o.h/box.size.y
	var shift=Vector3(-box.get_center().x,-box.position.y,-box.position.z)
	for i in v.size(): v[i]=(v[i]+shift)*k
	var idx:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
	var tri=PackedByteArray()
	tri.resize(idx.size()/3)
	var out=preload("res://fleet_model.gd").new()
	out.slug=slug
	out.size=box.size*k
	out.body=piece(v,nn,arr[Mesh.ARRAY_TEX_UV],idx,tri,0,Vector3.ZERO,true)
	var alb=mat.albedo_texture.get_image()
	var mr=mat.roughness_texture.get_image()
	var nor=mat.normal_texture.get_image() if mat.normal_texture else null
	for im in [alb,mr,nor]: if im!=null and im.is_compressed(): im.decompress()
	out.albedo=pack(alb,1024,Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_SRGB,true)
	out.surface=pack(mr,512,Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_GENERIC,false)
	if nor!=null: out.normal=pack(nor,512,Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_NORMAL,false,true)
	ResourceSaver.save(out,"res://pieces/"+slug+".res",ResourceSaver.FLAG_COMPRESS)
	print("PIECE ",slug," ",out.size.snappedf(.01)," tris ",tris(out.body))
	scene.free()
