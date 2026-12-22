extends SceneTree
func _init():
	for file in ["v4772_6197","v4778_6197","v4824_6157"]:
		var t=Time.get_ticks_msec()
		var features=preload("res://vector_tile.gd").new().decode(FileAccess.get_file_as_bytes("res://seed/"+file+".bin"))
		print(file," count ",features.size()," time ",Time.get_ticks_msec()-t)
		var k=0
		for f in features:
			if f[0]=="building" and k<2:
				print(f[2])
				k+=1
			if f[0]=="aeroway" and f[2].get("class","")=="runway": print(f)
	quit()
