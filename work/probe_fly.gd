extends SceneTree
var town
func _initialize(): run()
func run():
	town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-fly.bin"
	root.add_child(town)
	await process_frame
	town.checking=true
	root.focus_exited.connect(func(): print("FOCUS lost, W held ",Input.is_key_pressed(KEY_W)))
	root.focus_entered.connect(func(): print("FOCUS gained"))
	for mode in ["normal","focus loss","held again"]:
		town.close()
		town.runway_reset()
		town.test_key(KEY_W,true)
		for i in 10: await process_frame
		if mode!="normal":
			# What the engine does when another window takes over
			town.test_key(KEY_W,false)
		if mode=="held again": town.test_key(KEY_W,true)
		for i in 500:
			if i%100==0: print("  t ",i," W ",Input.is_key_pressed(KEY_W)," focus ",root.has_focus()," speed ",snappedf(town.speed,.1)," page [",town.page,"] ride ",town.ride," ground ",town.on_ground)
			await process_frame
		print("FLY ",mode," speed ",snappedf(town.speed,.1)," altitude ",snappedf(town.pos.y-town.land_y(town.pos),.1)," W ",Input.is_key_pressed(KEY_W)," focus ",root.has_focus()," page ",town.page," throttle ",town.throttle)
		town.test_key(KEY_W,false)
	quit()
