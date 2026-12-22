extends "res://../show_vic.gd"
# Close views of the undercover car with a longer lens. Part: vicclose
func vicclose():
	var n=town.vic_car()
	var v=n.get_meta("vic")
	town.pos=n.position+Vector3(4,0,4)
	town.hour=10.
	await until(3,func(): return false)
	await near(n,Vector3(-4.0,1.35,-6.6),Vector3(.1,.62,-.2),"p1")
	await near(n,Vector3(-4.4,1.4,5.4),Vector3(0,.65,.1),"p2")
	town.hour=21.6
	v.lights()
	await until(3,func(): return false)
	v.beat=.01
	await near(n,Vector3(-4.4,1.4,5.4),Vector3(0,.65,.1),"p3")
	v.beat=.48
	await near(n,Vector3(-4.0,1.35,-6.6),Vector3(.1,.62,-.2),"p4")
func near(n,off,aim,label):
	town.menu("photo")
	town.ui.visible=false
	town.cam.global_position=n.global_transform*off
	town.cam.look_at(n.global_transform*aim)
	town.cam.fov=40
	await frames(3)
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../%s_%s.png"%[prefix,label]))
	print("SNAP ",label)
