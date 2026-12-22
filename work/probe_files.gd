extends "res://../show_sound.gd"
# Measures the sound files only, without starting the game.
func _initialize():
	var names=OS.get_cmdline_user_args()
	for name in names: print("FILE %-12s "%name,file("res://%s.wav"%name))
	quit()
