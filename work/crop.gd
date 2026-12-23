extends SceneTree
# Cuts and enlarges parts of pictures side by side: -- out.png scale x,y,w,h a.png b.png ...
func _init():
	var a=OS.get_cmdline_user_args()
	var k=float(a[1])
	var r=Array(a[2].split(",")).map(func(v): return int(v))
	var out=Image.create(int(r[2]*k)*(a.size()-3),int(r[3]*k),false,Image.FORMAT_RGB8)
	for i in a.size()-3:
		var im=Image.load_from_file(a[3+i]).get_region(Rect2i(r[0],r[1],r[2],r[3]))
		im.convert(Image.FORMAT_RGB8)
		im.resize(int(r[2]*k),int(r[3]*k),Image.INTERPOLATE_NEAREST if k>2 else Image.INTERPOLATE_LANCZOS)
		out.blit_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),Vector2i(i*im.get_width(),0))
	out.save_png(a[0])
	quit()
