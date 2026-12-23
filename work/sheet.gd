extends SceneTree
# Stacks pictures: -- out.png scale a.png b.png ...
func _initialize():
	var a=OS.get_cmdline_user_args()
	var ims=[]
	var h=0
	var w=0
	for p in a.slice(2):
		var im=Image.load_from_file(p)
		im.convert(Image.FORMAT_RGB8)
		im.resize(int(im.get_width()*float(a[1])),int(im.get_height()*float(a[1])),Image.INTERPOLATE_LANCZOS)
		ims.append(im)
		h+=im.get_height()
		w=maxi(w,im.get_width())
	var o=Image.create(w,h,false,Image.FORMAT_RGB8)
	h=0
	for im in ims:
		o.blit_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),Vector2i(0,h))
		h+=im.get_height()
	o.save_png(a[0])
	quit()
