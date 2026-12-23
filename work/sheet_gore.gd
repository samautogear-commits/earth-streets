extends SceneTree
# Puts several pictures on one sheet: --script ../sheet_gore.gd -- <out> <columns> <name> <name> ...
func _initialize():
	var a=OS.get_cmdline_user_args()
	var n=int(a[1])
	var list=a.slice(2)
	var w=2000/n
	var h=w*9/16
	var out=Image.create(w*n,h*ceili(list.size()/float(n)),false,Image.FORMAT_RGB8)
	for i in list.size():
		var im=Image.load_from_file(ProjectSettings.globalize_path("res://../%s.png"%list[i]))
		if im==null: continue
		im.convert(Image.FORMAT_RGB8)
		im.resize(w,h,Image.INTERPOLATE_LANCZOS)
		out.blit_rect(im,Rect2i(0,0,w,h),Vector2i(i%n*w,int(i/n)*h))
	out.save_png(ProjectSettings.globalize_path("res://../%s.png"%a[0]))
	quit()
