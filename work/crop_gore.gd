extends SceneTree
# Cuts a piece out of a picture and enlarges it: -- <name> <x> <y> <w> <h> <out>
func _initialize():
	var a=OS.get_cmdline_user_args()
	var im=Image.load_from_file(ProjectSettings.globalize_path("res://../%s.png"%a[0]))
	im=im.get_region(Rect2i(int(a[1]),int(a[2]),int(a[3]),int(a[4])))
	im.resize(1200,1200*im.get_height()/im.get_width(),Image.INTERPOLATE_NEAREST)
	im.save_png(ProjectSettings.globalize_path("res://../%s.png"%a[5]))
	quit()
