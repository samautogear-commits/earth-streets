extends Node
# The first thing that runs: the shared-world server when asked for, otherwise the game itself.
func _ready():
	if "--server" in OS.get_cmdline_user_args(): add_child(preload("res://server.gd").new())
	else: get_tree().change_scene_to_file.call_deferred("res://town.tscn")
