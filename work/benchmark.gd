extends SceneTree
func _init():
	for id in [Vector2i(4772,6197),Vector2i(4773,6197),Vector2i(4824,6157)]:
		var t=Time.get_ticks_msec()
		var img=Image.new()
		img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://seed/h%d_%d.bin"%[id.x>>2,id.y>>2]))
		var chunk=preload("res://chunk.gd").new().make(id,1871.315,FileAccess.get_file_as_bytes("res://seed/v%d_%d.bin"%[id.x,id.y]),img)
		print(id," houses ",chunk.objects.size()," h ",chunk.height(chunk.local_york)," verts ",chunk.vertex.size()," routes ",chunk.routes.size()," trees ",chunk.branches.size()," time ",Time.get_ticks_msec()-t)
	quit()
