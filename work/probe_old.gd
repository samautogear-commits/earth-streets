extends SceneTree
func _initialize(): run()
func run():
	var town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-old.bin"
	root.add_child(town)
	for i in 400: await process_frame
	print("OLDSAVE at ",town.coordinates(town.pos)," ride ",town.ride," builds ",town.builds.size()," rooms ",town.room_items.size()," cars ",town.cars.size()," above ground ",town.pos.y-town.land_y(town.pos)," blocked ",town.blocked(town.pos)," muted ",town.muted," hour ",town.hour," tiles ",town.chunks.size())
	root.get_texture().get_image().save_png("res://../old_save.png")
	quit()
