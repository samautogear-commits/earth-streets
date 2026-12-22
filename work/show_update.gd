extends "res://../show28.gd"
# Presses Update against the stand-in server. Parts: fresh tampered same
func run():
	town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-update-"+part+"-city-qa.bin"
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	town.close()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	town.updater.press()
	var seen=[]
	var end=Time.get_ticks_msec()+60000
	while Time.get_ticks_msec()<end:
		var s=town.updater.state
		if seen.is_empty() or seen[-1]!=s:
			seen.append(s)
			print(part," ",s,"   ",town.message)
		if s in ["failed","current"]: break
		await process_frame
	town.finish()
