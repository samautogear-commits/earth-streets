extends SceneTree
func _initialize():
	# Read only: shows the sound settings stored in the player save.
	for n in ["planet.save"]:
		var p=OS.get_environment("APPDATA")+"/Earth Streets Planet/"+n
		if not FileAccess.file_exists(p):
			print(n," missing")
			continue
		var v=FileAccess.open(p,FileAccess.READ).get_var()
		print(n," size ",v.size()," muted ",v[9]," output ",v[17] if v.size()>17 else "-"," db ",v[18] if v.size()>18 else "-")
	quit()
