extends SceneTree
# Makes everything the people are built from. Needs a window (it works on the graphics card):
#   Godot_console.exe --path york --script ../make_person.gd -- [paint] [bake]
# paint: person_cloth.res (repeating cloth, skin, hair), person_face.res, person_gear.res (pockets, zips, buttons)
# bake: person_parts.res (bodies, faces, clothes, shoes and hair with three levels of detail)
var rd
var pipe
var shader
func _initialize(): run()
func run():
	await process_frame
	var a=OS.get_cmdline_user_args()
	if a.is_empty() or "paint" in a: paint()
	if a.is_empty() or "bake" in a: load("res://../person_bake.gd").new().run()
	quit()
func picture(w,h,kind,layer):
	var b=rd.storage_buffer_create(w*h*16)
	var x=RDUniform.new()
	x.uniform_type=RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	x.add_id(b)
	var s=rd.uniform_set_create([x],shader,0)
	var l=rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(l,pipe)
	rd.compute_list_bind_uniform_set(l,s,0)
	var push=PackedInt32Array([w,h,kind,layer]).to_byte_array()
	rd.compute_list_set_push_constant(l,push,16)
	rd.compute_list_dispatch(l,(w+7)/8,(h+7)/8,1)
	rd.compute_list_end()
	rd.submit()
	rd.sync()
	var im=Image.create_from_data(w,h,false,Image.FORMAT_RGBAF,rd.buffer_get_data(b))
	rd.free_rid(b)
	im.convert(Image.FORMAT_RGBA8)
	return im
func keep(ims,name):
	for i in ims.size():
		ims[i].save_png("res://../person_%s_%d.png"%[name,i])
		ims[i].generate_mipmaps()
		ims[i].compress(Image.COMPRESS_BPTC,Image.COMPRESS_SOURCE_GENERIC)
	var t=Texture2DArray.new()
	t.create_from_images(ims)
	ResourceSaver.save(t,"res://person_%s.res"%name,ResourceSaver.FLAG_COMPRESS)
	print(name," layers ",ims.size()," ",ims[0].get_size()," format ",ims[0].get_format()," MB ",ims.size()*ims[0].get_data().size()/1048576.)
func paint():
	rd=RenderingServer.create_local_rendering_device()
	var src=RDShaderSource.new()
	src.source_compute=FileAccess.get_file_as_string("res://../person_paint.comp").replace("\r\n","\n")
	var spirv=rd.shader_compile_spirv_from_source(src)
	if spirv.compile_error_compute!="":
		print(spirv.compile_error_compute)
		return
	shader=rd.shader_create_from_spirv(spirv)
	pipe=rd.compute_pipeline_create(shader)
	keep(range(8).map(func(i): return picture(512,512,0,i)),"cloth")
	keep([picture(1024,1024,1,0),picture(1024,1024,2,0)],"face")
	keep(range(14).map(func(i): return picture(512,1024,3,i)),"gear")
