# One-time: sound settings page, no constant noise. Already applied.
. (Join-Path $PSScriptRoot 'patchlib.ps1')
Read-Source 'town.gd'
Set-Part "func _ready():
	get_tree().auto_accept_quit=false
" "var mixer=preload(`"res://mixer.gd`").new()
func _ready():
	get_tree().auto_accept_quit=false
	add_child(mixer)
	mixer.setup(self)
"
Set-Function 'sfx' 'func cycle_sound' @'
func sfx():
	if shutting_down: return
	var k=types[ride] if ride>=0 else -1
	var dt=get_process_delta_time()
	# On foot there is no engine and no wind loop: only the world around you.
	if k<0:
		if audio.playing: audio.stop()
	else:
		var id=[0,2,1][k]
		if audio.stream!=sounds[id]: audio.stream=sounds[id]
		if not audio.playing:
			audio.volume_db=-40.
			audio.play()
		var push=clampf(absf(speed)/42.,0.,1.) if k==0 else (throttle if k==1 else 1.)
		var loud=[-21.,-15.,-13.][k]+[11.,7.,0.][k]*push-(4. if k==0 and not third else 0.)
		audio.volume_db=-80. if muted else move_toward(audio.volume_db,loud,dt*30.)
		var tone=[.62+minf(1.25,absf(speed)*.027),.7+throttle*.55,.86+minf(.3,speed*.004)+absf(rotor_velocity.y)*.004][k]
		audio.pitch_scale=lerpf(audio.pitch_scale,tone,.13)
	gun_sound.volume_db=-80 if muted else -5
	# Air rushing past, only at real speed. It stops completely otherwise.
	var air=clampf((absf(speed)-(16. if k==0 else 26.))/70.,0.,1.) if k>=0 and k<2 else 0.
	if air<=0. or muted:
		if breeze.playing: breeze.stop()
	else:
		if not breeze.playing: breeze.play()
		breeze.volume_db=linear_to_db(air*.42)
'@
Set-Part '	AudioServer.set_bus_mute(0,muted)
	AudioServer.set_bus_volume_db(0,db)
	if not muted:
		chime.volume_db=-4
' '	mixer.apply()
	if not muted:
		chime.volume_db=-12
'
Set-Part '+"     "+str(int(db))+" dB     /     Shift + U   Next output")' '+"     /     Shift + U   Next output")'
Set-Part '	if output in AudioServer.get_output_device_list(): AudioServer.output_device=output
	add_child(chime)
' '	if output in AudioServer.get_output_device_list(): AudioServer.output_device=output
	audio.bus="Engines"
	breeze.bus="Engines"
	gun_sound.bus="Effects"
	chime.bus="Effects"
	add_child(chime)
'
Set-Part '	breeze.volume_db=-42
	breeze.play()
' '	breeze.volume_db=-42
'
Set-Part 'room_items,anchor,play.pack()])' 'room_items,anchor,play.pack(),mixer.pack()])'
Set-Part '	if v.size()>21: play.unpack(v[21])
' '	if v.size()>21: play.unpack(v[21])
	if v.size()>22: mixer.unpack(v[22])
'
Set-Part '"Stop job","Undercover car"]' '"Stop job","Undercover car","Sound settings  /  U"]'
Set-Part '	for i in tools_list.size(): entries[5].append([tools_list[i],i,"",lime])' '	# Sound settings sits next to the sound switch; testing, speakers and volume live inside it.
	for i in [0,1,2,3,4,5,6,7,29,30,11,24,25,26,20,21,22,23,28,14,8,9,10,27,12,13,15]: entries[5].append([tools_list[i],i,"",lime])'
Set-Part '"♪","◎","×"][i]' '"♪","◎","×","♬"][i]'
Set-Part '				29: bring_vic()
' '				29: bring_vic()
				30: open_sound()
'
Set-Part 'func fullscreen():
' 'func open_sound():
	edit.visible=false
	menu("sound")
func fullscreen():
'
Set-Part '	if page!="":
		if key and e.keycode in [KEY_ESCAPE,KEY_TAB]:
			close()' '	if page=="sound":
		mixer.input(e)
		get_viewport().set_input_as_handled()
		return
	if page!="":
		if key and e.keycode in [KEY_ESCAPE,KEY_TAB]:
			close()'
Set-Part '			else: ping(true)
		KEY_BACKSPACE' '			else: open_sound()
		KEY_BACKSPACE'
Set-Part '"Sound off   •   U to restore"' '"Sound off   •   U  Sound settings"'
Set-Part 'hint="Audio   /   "+AudioServer.output_device.left(74)+"    •    "+str(int(db))+" dB"' 'hint="Click a setting    •    U   Sound settings"'
Set-Part 'U   Enable & test sound     Backspace   Recover     Esc   Settings & audio' 'U   Sound settings     Shift + U   Next speakers     Backspace   Recover     Esc   Settings'
Set-Part '	if page=="grid": grid();return
' '	if page=="grid": grid();return
	if page=="sound": mixer.draw();return
'
Save-Source 'town.gd'

Read-Source 'life.gd'
Set-Part '		add_child(p)
		p.stream=load("res://%s.wav"%row[1])
' '		p.bus="Nature" if row[0] in ["birds","night"] else "Weather"
		add_child(p)
		p.stream=load("res://%s.wav"%row[1])
'
Set-Part '	loop(t.sound.stream)
' '	loop(t.sound.stream)
	t.sound.bus="Engines"
	t.horn.bus="Horns"
'
Set-Part 'lerpf(-26.,-3.,clampf(t.v/20.,0,1))' 'lerpf(-32.,-9.,clampf(t.v/20.,0,1))'
Set-Part 'voice("rain",.55*rain_now*out,dt)' 'voice("rain",.42*rain_now*out,dt)'
Set-Part 'voice("wind",clampf(.05+mist*.10+snow_now*.2+(1.-near)*.35,0.,.5)*out,dt)' '# No wind at all on a calm day.
	voice("wind",clampf(mist*.06+snow_now*.2+(1.-near)*.3*(0. if town.ride>=0 else 1.),0.,.4)*out,dt)'
Save-Source 'life.gd'

Read-Source 'play.gd'
Set-Part '	add_child(radio)
' '	radio.bus="Radio"
	fx.bus="Effects"
	horn.bus="Horns"
	add_child(radio)
'
Set-Part '	horn.volume_db=-6.
' '	toot()
func toot():
	if town.muted: return
	horn.volume_db=-6.
'
Set-Part '.7 if town.cars[town.ride].get_meta("kind","") in' '.7 if town.ride>=0 and town.cars[town.ride].get_meta("kind","") in'
Save-Source 'play.gd'

Read-Source 'vic.gd'
Set-Part '		row[0].unit_size=24.
' '		row[0].unit_size=24.
		row[0].bus="Horns"
'
Save-Source 'vic.gd'

Read-Source 'updater.gd'
Set-Part 'VERSION="2028.1"' 'VERSION="2028.2"'
Save-Source 'updater.gd'
'patched'
