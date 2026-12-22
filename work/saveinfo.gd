extends SceneTree
func _init():
	var f=FileAccess.open(OS.get_environment("APPDATA")+"/Earth Streets Skyline/city.save",FileAccess.READ)
	if f:
		var v=f.get_var()
		print("Saved sound muted=",v[9]," pos=",v[0]," ride=",v[2])
	print("Devices ",AudioServer.get_output_device_list())
	quit()
