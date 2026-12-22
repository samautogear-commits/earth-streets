extends SceneTree
# Prints the shape of a save without personal detail. Reads only.
func _initialize():
	for name in ["earth-streets-2027.save","planet.save"]:
		var f=FileAccess.open("user://"+name,FileAccess.READ)
		var v=f.get_var()
		print(name," parts ",v.size()," cars ",v[4].map(func(c): return c[2] if c.size()>2 else "?")," builds ",v[5].size()," places ",v[12].size()," ride ",v[2])
	quit()
