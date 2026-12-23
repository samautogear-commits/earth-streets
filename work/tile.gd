extends SceneTree
# tile.gd -- out.png columns width in1.png in2.png ...   puts pictures side by side
func _initialize():
	var a=OS.get_cmdline_user_args()
	var n=int(a[1])
	var w=int(a[2])
	var h=int(w*9/16)
	var list=a.slice(3)
	var out=Image.create(n*w+(n-1)*6,ceili(list.size()/float(n))*(h+6)-6,false,Image.FORMAT_RGB8)
	for i in list.size():
		var p=Image.load_from_file(list[i])
		p.convert(Image.FORMAT_RGB8)
		p.resize(w,h,Image.INTERPOLATE_LANCZOS)
		out.blit_rect(p,Rect2i(0,0,w,h),Vector2i(i%n*(w+6),int(i/n)*(h+6)))
	out.save_png(a[0])
	quit()
