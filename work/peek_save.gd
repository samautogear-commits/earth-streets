extends SceneTree
# Prints the simple settings in a saved game. Reads only.
func _init():
	var v=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.READ).get_var()
	for i in v.size():
		var s=str(v[i])
		print(i," ",s.left(230))
	quit()
