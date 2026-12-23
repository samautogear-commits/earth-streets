extends SceneTree
# Every vehicle on the game's own showroom stage.
# -- <prefix> sheet <id,id,...>   one picture each on a contact sheet, the Crown Vic (-7) first
# -- <prefix> big <id,id,...> [turn]      full size
# -- <prefix> list                 names and ids
# Cars are named by catalogue number, or by a part of their name.
var town
var turn_out=false
func _initialize(): run()
func ids(text):
	var out=[]
	for t in text.split(","):
		if t.is_valid_int(): out.append(int(t))
		elif t.contains("..") : out.append_array(range(int(t.get_slice("..",0)),int(t.get_slice("..",1))))
		else:
			for i in town.fleet.size():
				if town.fleet[i][0].to_lower()==t.to_lower():
					out.append(i)
					break
	return out
func run():
	var a=OS.get_cmdline_user_args()
	DisplayServer.window_set_position(Vector2i(-4200,0))
	town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-fleet-%d.bin"%OS.get_process_id()
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	town.set_process(false)
	if town.menus is Node: town.menus.set_process(false)
	town.set_process_input(false)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	root.disable_3d=true
	town.ui.visible=false
	if a[1]=="list":
		for i in town.fleet.size(): print(i," ",town.fleet[i][0]," | ",town.fleet[i][1])
	else:
		var g=town.get("garage")
		if g==null:
			g=load("res://garage.gd").new()
			town.add_child(g)
			g.setup(town)
		var list=ids(a[2])
		var sheet=a[1]=="sheet"
		var cols=6 if list.size()>12 else (4 if list.size()>6 else 3)
		if cols==6: turn_out=true
		var w=480 if cols<6 else 330
		var h=289 if cols<6 else 199
		var out=Image.create(cols*w,ceili(list.size()/float(cols))*h,false,Image.FORMAT_RGB8)
		for j in list.size():
			var t0=Time.get_ticks_msec()
			g.show_vehicle(list[j])
			var took=Time.get_ticks_msec()-t0
			if a.size()>3: g.turn=float(a[3])
			if a.size()>4: g.tilt=float(a[4])
			if a.size()>5: g.zoom=float(a[5])
			g.idle=99.
			g.aim()
			g.view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
			for k in (12 if j==0 else 5): await process_frame
			var im=g.view.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var name1="Crown Vic" if list[j]==-7 else town.fleet[list[j]][0]
			var tris=0
			print("SHOWN %d %s  %d ms  size %.2f x %.2f x %.2f"%[list[j],name1,took,g.size.x,g.size.y,g.size.z])
			if sheet:
				im.resize(w,h,Image.INTERPOLATE_LANCZOS)
				out.blit_rect(im,Rect2i(0,0,w,h),Vector2i(j%cols*w,int(j/cols)*h))
			else: im.save_png(ProjectSettings.globalize_path("res://../%s_%d.png"%[a[0],j]))
		if sheet: out.save_png(ProjectSettings.globalize_path("res://../%s_sheet.png"%a[0]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(town.savefile))
	town.finish()
	await process_frame
	quit()
