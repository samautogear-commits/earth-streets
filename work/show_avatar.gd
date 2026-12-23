extends SceneTree
# Pictures of the character page: every tab, then every ready-made look.   -- <prefix>
var town
func _initialize(): run()
func frames(n): for i in n: await process_frame
func run():
	var pre=OS.get_cmdline_user_args()[0]
	DisplayServer.window_set_position(Vector2i(-4200,0))
	town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-avatar-%d.bin"%OS.get_process_id()
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	await frames(10)
	town.open_grid(7)
	var a=town.avatar
	var sheet=Image.create(960*3,540*2,false,Image.FORMAT_RGB8)
	for i in a.PAGES.size():
		a.part=i
		if i==1: a.apply(a.LOOKS[3][1])
		if i==4: a.apply(a.LOOKS[1][1])
		if i==4: a.turned=PI*.80
		await frames(70)
		var im=root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(960,540,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(im,Rect2i(0,0,960,540),Vector2i(i%3*960,int(i/3)*540))
	sheet.save_png(ProjectSettings.globalize_path("res://../%s_tabs.png"%pre))
	var out=Image.create(8*300,2*540,false,Image.FORMAT_RGB8)
	a.part=0
	for i in 16:
		a.apply(a.LOOKS[i%8][1])
		if i==9: a.look.style=6; 
		a.turned=.35 if i<8 else PI+.35
		await frames(24)
		var im=root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var k=im.get_width()/1280.
		im=im.get_region(Rect2i(Vector2i(Vector2(150,140)*k),Vector2i(Vector2(278,480)*k)))
		im.resize(300,518,Image.INTERPOLATE_LANCZOS)
		out.blit_rect(im,Rect2i(0,0,300,518),Vector2i(i%8*300,int(i/8)*540))
	out.save_png(ProjectSettings.globalize_path("res://../%s_looks.png"%pre))
	print("DONE")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(town.savefile))
	town.finish()
	await process_frame
	quit()
