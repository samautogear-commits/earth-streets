extends "res://../show_sound.gd"
# After the fix. Parts: quiet page
func quiet():
	tap.buffer_length=1.
	AudioServer.add_bus_effect(0,tap)
	town.muted=false
	town.mixer.hush=false
	town.ping()
	town.close()
	ok("no loops on foot",not town.audio.playing and not town.breeze.playing)
	await hear("standing, fair, day")
	town.hour=22.
	await hear("standing, night")
	town.hour=10.
	var v=board()
	await hear("car, parked")
	town.test_key(KEY_W,true)
	await until(2.,func(): return false)
	await hear("car, moving")
	town.test_key(KEY_W,false)
	town.speed=0
	town.ride=-1
	sky_now("Rain")
	await hear("rain")
	sky_now("Fair")
	await until(2.,func(): return false)
	ok("loops stop when you get out",not town.audio.playing and not town.breeze.playing)
	v.stop()
func click(p,down=true):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	e.position=p
	town._input(e)
func press_key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	town._input(e)
func page():
	var m=town.mixer
	town.muted=false
	m.hush=false
	await until(1.,func(): return town.page=="")
	press_key(KEY_U)
	ok("U opens sound settings",town.page=="sound")
	click(Vector2(m.LEFT+m.WIDE*.3,m.TOP+m.STEP))
	var e=InputEventMouseMotion.new()
	e.position=Vector2(m.LEFT+m.WIDE*.25,m.TOP+m.STEP)
	town._input(e)
	click(e.position,false)
	var b=AudioServer.get_bus_index("Engines")
	ok("slider drags",m.levels[1]==25 and absf(AudioServer.get_bus_volume_db(b)-linear_to_db(.0625))<.1,"%d, %.1f dB"%[m.levels[1],AudioServer.get_bus_volume_db(b)])
	click(Vector2(m.LEFT,m.TOP+m.STEP*3))
	click(Vector2(m.LEFT,m.TOP+m.STEP*3),false)
	ok("slider to off",m.levels[3]==0 and AudioServer.is_bus_mute(AudioServer.get_bus_index("Weather")))
	await frames(4)
	town.ui.visible=true
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	await frames(4)
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../n28_sound.png"))
	press_key(KEY_M)
	ok("mute",town.muted and AudioServer.is_bus_mute(0))
	press_key(KEY_M)
	ok("unmute",not town.muted and not AudioServer.is_bus_mute(0))
	m.hush=true
	m._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	var gone=AudioServer.is_bus_mute(0)
	m._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	ok("quiet when away",gone and not AudioServer.is_bus_mute(0))
	town.save_game()
	m.levels=m.BASE.duplicate()
	town.resume_game()
	ok("settings saved",m.levels[1]==25 and m.levels[3]==0,str(m.levels))
	for row in m.buttons(): if row[4]=="reset": click(Vector2(row[0]+9,row[1]+9))
	ok("reset",m.levels==m.BASE)
	for row in m.buttons(): if row[4]=="done": click(Vector2(row[0]+9,row[1]+9))
	ok("done closes",town.page=="")
	var buses=[town.audio.bus,town.breeze.bus,town.chime.bus,town.play.radio.bus,town.play.horn.bus,town.life.voices.birds.bus,town.life.voices.rain.bus,town.vic_car().get_meta("vic").siren.bus]
	ok("every sound has a slider",not "Master" in buses.map(func(x): return str(x)),str(buses))
	town.open_grid(5)
	await frames(5)
	town.ui.visible=true
	await frames(3)
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../n28_settings.png"))
func garage():
	town.open_grid(0)
	await frames(5)
	town.ui.visible=true
	await frames(3)
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../n28_garage.png"))
	var count=town.cars.size()
	ok("first in the Garage",town.filtered[0][0]=="2011 Ford Crown Victoria")
	town.choose(town.filtered[0])
	await frames(5)
	ok("driving it",town.my_vic()!=null and town.cars.size()==count,"%d cars  %s"%[town.cars.size(),town.message])
	town.interact()
	await frames(3)
	ok("got out",town.ride<0)
	town.open_grid(0)
	town.choose(town.filtered[3])
	await frames(3)
	ok("other cars still work",town.ride==town.cars.size()-1 and town.my_vic()==null and town.cars.size()==count+1)
