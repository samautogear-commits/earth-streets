extends SceneTree
func _init():
	var file=FileAccess.open("res://../outputs/Engine credits.txt",FileAccess.WRITE)
	file.store_string("Earth Streets • Sunhaven\nGodot Engine 4.8\n\n"+Engine.get_license_text()+"\n")
	for entry in Engine.get_copyright_info():
		file.store_string("\n"+entry.name+"\n")
		for part in entry.parts:
			file.store_string("\n".join(part.copyright)+"\n"+part.license+"\n")
	for key in Engine.get_license_info():
		file.store_string("\n"+key+"\n"+Engine.get_license_info()[key]+"\n")
	file.close()
	quit()
