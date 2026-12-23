extends SceneTree
# Pictures of every menu page, and a check that the keys do what the Controls page says.
# Godot_console.exe --path york --script ../show_menus.gd -- <prefix> [keys|pictures]
var town
var prefix="m"
var bad=0
func _initialize():
	var a=OS.get_cmdline_user_args()
	if a.size(): prefix=a[0]
	run(a[1] if a.size()>1 else "keys,pictures")
func frames(n): 
	for i in n: await process_frame
func at(t): print("AT %s %.1f s"%[t,Time.get_ticks_msec()/1000.])
func ok(what,good,more=""):
	if not good: bad+=1
	print("PASS " if good else "FAIL ",what,"   ",more)
func press(k,shift=false):
	var e=InputEventKey.new()
	e.keycode=k
	e.shift_pressed=shift
	e.pressed=true
	town._input(e)
func tap(p,b=1,down=true):
	var e=InputEventMouseButton.new()
	e.button_index=b
	e.pressed=down
	e.position=p
	town._input(e)
func keep(label):
	town.ui.visible=true
	await frames(5)
	at(label)
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../%s_%s.png"%[prefix,label]))
func run(what):
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,true)
	DisplayServer.window_set_size(Vector2i(1920,1080))
	DisplayServer.window_set_position(Vector2i(-4200,0))
	town=load("res://town.tscn").instantiate()
	town.savefile="user://claude-qa-menus.bin"
	root.add_child(town)
	await process_frame
	town.checking=true
	town.muted=true
	town.close()
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
	for n in [town,town.play,town.mixer]:
		n.set_process_input(false)
		n.set_process_unhandled_input(false)
	town.trip("100 York")
	town.hour=10.
	var end=Time.get_ticks_msec()+12000
	while town.chunks.size()<1 and Time.get_ticks_msec()<end: await process_frame
	await frames(60)
	at("ready")
	if "keys" in what: await keys()
	if "pictures" in what: await pictures()
	if "stage" in what: await stage()
	if what.begins_with("drive"): await driving(what.substr(6))
	town.close()
	print("DONE bad ",bad)
	town.finish()
func keys():
	var m=town.menus
	ok("no key has two jobs in one place",town.Keys.clashes().is_empty(),str(town.Keys.clashes()))
	# I: opens and closes the inventory, and nothing else opens it.
	press(KEY_I)
	ok("I opens inventory",m.where()=="inventory" and town.page=="grid")
	press(KEY_I)
	ok("I closes inventory",town.page=="")
	var others=[]
	for k in range(KEY_A,KEY_Z+1)+[KEY_TAB,KEY_ESCAPE,KEY_F1,KEY_F2,KEY_BACKSPACE,KEY_SPACE,KEY_ENTER]+range(KEY_0,KEY_9+1):
		if k in [KEY_I,KEY_P,KEY_F]: continue
		press(k)
		if town.page!="" and m.where()=="inventory": others.append(OS.get_keycode_string(k))
		town.close()
		await frames(1)
	ok("no other key opens it",others.is_empty(),str(others))
	if town.play.drone: town.play.toggle_drone()
	town.hidden_ui=false
	# Esc: pause, back one step, resume; the clock stops meanwhile.
	press(KEY_ESCAPE)
	ok("Esc pauses",town.page=="pause")
	var was=town.elapsed
	await frames(12)
	ok("the world stands still",town.elapsed==was)
	ok("mouse is free in a menu",Input.mouse_mode==Input.MOUSE_MODE_VISIBLE)
	for i in range(1,10):
		if m.PAUSE[i][1]=="save": continue
		tap(m.pause_row(i).get_center())
		m.mouse=m.pause_row(i).get_center()
		var here=m.where()
		ok("pause row "+m.PAUSE[i][0],here==m.PAUSE[i][1],here)
		await frames(2)
		press(KEY_ESCAPE)
		ok("  Esc goes back",town.page=="pause",town.page)
	press(KEY_ESCAPE)
	ok("Esc resumes",town.page=="" )
	await frames(2)
	for row in [[KEY_TAB,"vehicles"],[KEY_G,"vehicles"],[KEY_T,"travel"],[KEY_J,"weapons"],[KEY_M,"map"],[KEY_H,"controls"],[KEY_U,"audio"]]:
		press(row[0])
		var got=m.where()
		var one=town.page!=""
		if row[0]!=KEY_G: press(row[0])
		else: press(KEY_ESCAPE)
		ok(OS.get_keycode_string(row[0])+" opens and closes "+row[1],got==row[1] and one and town.page=="",got)
	# Typing in a search box is typing.
	press(KEY_I)
	town.edit.grab_focus()
	press(KEY_I)
	press(KEY_T)
	ok("typing I does not close it",m.where()=="inventory" and town.page=="grid")
	press(KEY_ESCAPE)
	ok("Esc leaves while typing",town.page=="")
	at("vehicles")
	press(KEY_TAB)
	await frames(20)
	m.pick(4)
	await frames(30)
	at("shown")
	ok("stage shows the choice",town.garage.shown==4)
	m.garage_input(InputEventKey.new(),"enter")
	await frames(3)
	ok("Drive now",town.page=="" and town.ride>=0 and town.cars[town.ride].get_meta("catalog",-1)==4)
	press(KEY_C)
	await frames(4)
	ok("headlights key",town.beams_mode==1 and town.cars[town.ride].get_meta("lit_now").x>.9)
	town.beams_mode=0
	var turn=town.third
	press(KEY_K)
	ok("K changes the view",town.third!=turn)
	press(KEY_F)
	await frames(2)
	ok("F gets out",town.ride<0)
	var sound=InputEventKey.new()
	# Graphics choices
	m.open("graphics",false)
	for j in 4:
		m.mouse=m.chip(136,j,4).get_center()
		tap(m.mouse)
		ok("quality "+town.gfx.LEVELS[j],town.gfx.level==j)
	m.mouse=m.chip(136,2,4).get_center()
	tap(m.mouse)
	town.close()
func pictures():
	var m=town.menus
	await frames(30)
	town.ui.visible=true
	await keep("play")
	for p in ["pause","controls","graphics","world","audio","travel","weapons","inventory","character","map","credits","warps","command"]:
		m.open(p,false)
		await frames(8)
		await keep(p)
		town.close()
func stage():
	var m=town.menus
	for row in [[-7,"vic"],[45,"truck"],[22,"car"],[8,"moto"],[223,"heli"],[330,"plane"]]:
		m.open("vehicles",false)
		m.pick(row[0])
		await frames(40)
		if row[0]==22: m.press("lamps")
		await keep("v_"+row[1])
		town.close()
func driving(ids):
	# On the street: behind it, from the front corner, and from the driver's seat.
	town.ui.visible=false
	town.hidden_ui=true
	town.hour=float(OS.get_environment("HOUR")) if OS.get_environment("HOUR")!="" else 10.
	for id in ids.split(","):
		var i=int(id)
		town.travel(town.york_ground(24,14),2.4)
		for r in town.entries[0]+town.entries[1]:
			if r[1]==i:
				town.tab=mini(town.mode(i),1) if i>=0 else 0
				town.choose(r,true)
				break
		town.look=.5
		await frames(12)
		await keep("d%d_chase"%i)
		var n=town.cars[town.ride]
		town.menu("photo")
		var h=town.gore.hull(n)
		print("HULL %d %s long %.2f wide %.2f tall %.2f heavy %.1f axles %s"%[i,n.get_meta("kind",""),h.long,h.wide,h.tall,h.heavy,str(h.axle)])
		var d=maxf(3.2,h.long*.85)
		town.cam.global_position=n.global_transform*Vector3(-d*.75,h.tall*.75+.3,h.z0-d*.45)
		town.cam.look_at(n.global_transform*Vector3(0,h.tall*.45,(h.z0+h.z1)*.5-.2))
		town.lamp_set(n,1.,0.,0.)
		town.ui.visible=false
		await frames(8)
		await keep("d%d_front"%i)
		town.menu("")
		town.third=false
		town.look=0.
		town.pitch=-.12
		await frames(8)
		await keep("d%d_seat"%i)
		town.third=true
		town.pitch=0.
