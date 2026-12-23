extends SceneTree
# Pictures side by side: -- out.png height a.png b.png ...
func _initialize():
	var a=OS.get_cmdline_user_args()
	var ims=[]
	var w=0
	for p in a.slice(2):
		var im=Image.load_from_file("res://../"+p)
		im.convert(Image.FORMAT_RGB8)
		im.resize(im.get_width()*int(a[1])/im.get_height(),int(a[1]),Image.INTERPOLATE_LANCZOS)
		ims.append(im)
		w+=im.get_width()
	var o=Image.create(w,int(a[1]),false,Image.FORMAT_RGB8)
	w=0
	for im in ims:
		o.blit_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),Vector2i(w,0))
		w+=im.get_width()
	o.save_png("res://../"+a[0])
	quit()
