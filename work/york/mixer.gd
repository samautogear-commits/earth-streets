extends Node
# Sound settings: one slider per kind of sound, the speaker choice, and what happens when the player switches away.
const ROWS=[["Everything","Master"],["Engines","Engines"],["Nature","Nature"],["Weather","Weather"],["Siren and horns","Horns"],["Effects","Effects"],["Radio","Radio"]]
const BASE=[80,80,60,70,80,80,80]
const LEFT=452.
const WIDE=390.
const TOP=186.
const STEP=45.
var town
var levels=BASE.duplicate()
var hush=true
var away=false
var held=-1
func setup(owner):
	town=owner
	for row in ROWS:
		if AudioServer.get_bus_index(row[1])<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,row[1])
			AudioServer.set_bus_send(AudioServer.bus_count-1,"Master")
	apply()
func apply():
	for i in ROWS.size():
		var b=AudioServer.get_bus_index(ROWS[i][1])
		# Squared, so half way sounds about half as loud.
		var x=levels[i]/100.
		AudioServer.set_bus_volume_db(b,linear_to_db(maxf(x*x,.00001)))
		AudioServer.set_bus_mute(b,levels[i]==0 or (i==0 and (town.muted or (away and hush))))
func pack(): return {"levels":levels.duplicate(),"hush":hush}
func unpack(d):
	if d is Dictionary:
		var l=d.get("levels",[])
		for i in mini(l.size(),levels.size()): levels[i]=clampi(int(l[i]),0,100)
		hush=bool(d.get("hush",true))
	apply()
func _notification(what):
	if town==null: return
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_FOCUS_IN:
		away=what==NOTIFICATION_APPLICATION_FOCUS_OUT
		apply()
func slide(x):
	levels[held]=clampi(roundi((x-LEFT)/WIDE*20.)*5,0,100)
	if held==0 and levels[0]>0: town.muted=false
	apply()
func row_at(p):
	var i=int((p.y-TOP+STEP*.5)/STEP)
	return i if p.y>=TOP-STEP*.5 and i<ROWS.size() and p.x>LEFT-190. and p.x<LEFT+WIDE+75. else -1
func done():
	held=-1
	town.save_game()
func input(e):
	# Returns nothing; the game hands over every event while this page is open.
	if e is InputEventMouseMotion and held>=0: slide(e.position.x)
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed and held>=0:
		if held in [0,5]: town.ping()
		elif held==4: town.play.toot()
		done()
	elif e is InputEventMouseButton and e.pressed:
		var i=row_at(e.position)
		if i>=0:
			held=i
			if e.button_index==MOUSE_BUTTON_LEFT: slide(e.position.x)
			elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				levels[i]=clampi(levels[i]+(5 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -5),0,100)
				apply()
				done()
			else: held=-1
			return
		if e.button_index!=MOUSE_BUTTON_LEFT: return
		for b in buttons():
			if Rect2(b[0],b[1],b[2],42).has_point(e.position):
				press(b[4])
				return
		if not Rect2(243,82,794,556).has_point(e.position): town.close()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE,KEY_TAB,KEY_U: town.close()
			KEY_M: press("mute")
func buttons():
	return [
		[285,512,226,"Sound is off" if town.muted else "Sound is on","mute"],
		[525,512,226,"Quiet when away   "+("on" if hush else "off"),"hush"],
		[765,512,230,"Reset sliders","reset"],
		[285,566,466,"Speakers   "+AudioServer.output_device.left(38),"device"],
		[765,566,230,"Done","done"]]
func press(what):
	match what:
		"mute":
			town.muted=not town.muted
			town.ping()
		"hush": hush=not hush
		"reset":
			levels=BASE.duplicate()
			town.muted=false
			town.ping()
		"device": town.cycle_sound()
		"done": town.close()
	apply()
	town.save_game()
func draw():
	var mouse=town.ui.get_local_mouse_position()
	town.box(243,82,794,556,"13191df8",15)
	town.label(285,140,"SOUND",30,town.lime,true)
	town.label(420,138,"Drag a slider, or use the wheel over it",15,"98a7af")
	for i in ROWS.size():
		var y=TOP+i*STEP
		var full=WIDE*levels[i]/100.
		var on=held==i or (held<0 and row_at(mouse)==i)
		var dim=town.muted or levels[i]==0
		town.label(285,y+6,ROWS[i][0],18,"ffffff" if on else "dfe5e7",i==0)
		town.box(LEFT,y-3,WIDE,6,"3a454c",3)
		if full>5: town.box(LEFT,y-3,full,6,"7f8d94" if dim else town.lime,3)
		town.ui.draw_circle(Vector2(LEFT+full,y),11 if on else 9,Color("aab4b9") if dim else Color("ffffff"))
		town.label(LEFT+WIDE+26,y+6,"Off" if levels[i]==0 else str(levels[i]),17,"dfe5e7")
	for b in buttons():
		var over=Rect2(b[0],b[1],b[2],42).has_point(mouse)
		var main=b[4]=="done"
		town.box(b[0],b[1],b[2],42,town.lime if main else ("47565b" if over else "283038"),7)
		town.label(b[0]+16,b[1]+27,b[3],15,town.dark if main else "f0f4f5",main)
