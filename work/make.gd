extends SceneTree
func _init():
	var img=Image.new()
	img.load_svg_from_string(FileAccess.get_file_as_string("res://free/mark.svg"))
	img.save_png("res://icon.png")
	quit()
