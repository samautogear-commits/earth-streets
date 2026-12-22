extends SceneTree
func _init():
	var image=Image.new()
	image.load_svg_from_string(FileAccess.get_file_as_string("res://mark.svg"))
	image.save_png(ProjectSettings.globalize_path("res://../planet.png"))
	quit()
