extends "res://../show_vic2.gd"
# 100 York by day and by night. Part: tower
func tower():
	for h in [10.,21.6]:
		town.hour=h
		await until(2.5,func(): return false)
		town.menu("photo")
		town.ui.visible=false
		town.cam.global_position=town.spawn+Vector3(46,9,62)
		town.cam.look_at(town.spawn+Vector3(-25,14,-20))
		await frames(4)
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../%s_tower%d.png"%[prefix,int(h)]))
