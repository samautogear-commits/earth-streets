extends RefCounted
# Every control in the game, once. The game reads its input from this table and the
# Controls page is drawn from it, so the page can never disagree with the game.
# Mouse: -1 left, -2 right, -3 middle, -4 wheel up, -5 wheel down.
const LMB=-1
const RMB=-2
const MMB=-3
const UP=-4
const DOWN=-5
# where it works, what it does, keys, the words on the Controls page
const LIST=[
	["foot","ahead",[KEY_W],"Walk forward"],
	["foot","back",[KEY_S],"Walk back"],
	["foot","left",[KEY_A],"Step left"],
	["foot","right",[KEY_D],"Step right"],
	["foot","run",[KEY_CTRL],"Run"],
	["foot","jump",[KEY_SPACE],"Jump. Twice quickly: fly"],
	["fly","ahead",[KEY_W],"Fly where you look"],
	["fly","back",[KEY_S],"Fly backwards"],
	["fly","left",[KEY_A],"Fly left"],
	["fly","right",[KEY_D],"Fly right"],
	["fly","up",[KEY_SPACE],"Up. Twice quickly: stop flying"],
	["fly","down",[KEY_SHIFT],"Down, and land"],
	["fly","run",[KEY_CTRL],"Full speed"],
	["fly","faster",[DOWN],"Fly faster, up to full speed"],
	["fly","slower",[UP],"Fly slower, down to a stop"],
	["fly","slot",[KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9],"Quick slots"],
	["fly","place",[RMB,KEY_B],"Place item"],
	["fly","remove",[LMB],"Mine or remove item"],
	["foot","use",[KEY_F],"Get in, open doors, talk, board"],
	["foot","skate",[KEY_V],"Skateboard on or off"],
	["foot","centre",[KEY_R],"Look straight ahead"],
	["foot","slot",[KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9],"Quick slots"],
	["foot","slot_back",[UP],"Previous slot"],
	["foot","slot_next",[DOWN],"Next slot"],
	["foot","place",[RMB,KEY_B],"Place item"],
	["foot","remove",[LMB],"Mine or remove item"],
	["foot","craft",[KEY_C],"Craft from mined materials"],
	["foot","pick",[MMB],"Copy item"],
	["foot","undo",[KEY_Z],"Undo the last item"],
	["foot","lights",[KEY_L],"Police lights, near the police car"],
	["gun","fire",[LMB],"Fire"],
	["gun","aim",[RMB],"Aim"],
	["gun","reload",[KEY_R],"Reload"],
	["gun","holster",[KEY_X],"Put it away"],
	["car","ahead",[KEY_W],"Accelerate"],
	["car","back",[KEY_S],"Brake, then reverse"],
	["car","left",[KEY_A],"Steer left"],
	["car","right",[KEY_D],"Steer right"],
	["car","jump",[KEY_SPACE],"Handbrake"],
	["car","use",[KEY_F],"Get out"],
	["car","fire",[LMB],"Fire the tank's gun"],
	["car","horn",[KEY_Q],"Horn"],
	["car","beams",[KEY_C],"Headlights: automatic, on, off"],
	["car","centre",[KEY_R],"Look straight ahead"],
	["car","lights",[KEY_L],"Police lights"],
	["car","siren",[KEY_Z],"Police siren"],
	["plane","ahead",[KEY_W],"More power"],
	["plane","back",[KEY_S],"Less power"],
	["plane","left",[KEY_A],"Roll left"],
	["plane","right",[KEY_D],"Roll right"],
	["plane","up",[KEY_E,KEY_DOWN],"Nose up"],
	["plane","down",[KEY_Q,KEY_UP],"Nose down"],
	["plane","yaw_left",[KEY_Z,KEY_LEFT],"Rudder left"],
	["plane","yaw_right",[KEY_C,KEY_RIGHT],"Rudder right"],
	["plane","climb",[DOWN],"Climb steadily"],
	["plane","sink",[UP],"Descend steadily"],
	["plane","level",[KEY_L],"Fly level"],
	["plane","flap",[KEY_B],"Flaps"],
	["plane","jump",[KEY_SPACE],"Wheel brakes"],
	["plane","free",[KEY_SHIFT],"Hold: no automatic help"],
	["plane","centre",[KEY_R],"Look straight ahead"],
	["plane","use",[KEY_F],"Get out, or skydive"],
	["heli","ahead",[KEY_W],"Fly forward"],
	["heli","back",[KEY_S],"Fly back"],
	["heli","left",[KEY_A],"Turn left"],
	["heli","right",[KEY_D],"Turn right"],
	["heli","yaw_left",[KEY_Z],"Slide left"],
	["heli","yaw_right",[KEY_C],"Slide right"],
	["heli","up",[KEY_E,DOWN],"Rise"],
	["heli","down",[KEY_Q,UP],"Sink"],
	["heli","jump",[KEY_SPACE],"Hover on the spot"],
	["heli","centre",[KEY_R],"Look straight ahead"],
	["heli","use",[KEY_F],"Get out, or skydive"],
	["drone","ahead",[KEY_W],"Fly forward"],
	["drone","back",[KEY_S],"Fly back"],
	["drone","left",[KEY_A],"Fly left"],
	["drone","right",[KEY_D],"Fly right"],
	["drone","up",[KEY_E],"Up"],
	["drone","down",[KEY_Q],"Down"],
	["drone","run",[KEY_CTRL],"Fast"],
	["any","camera",[KEY_K],"Inside or outside view"],
	["any","radio",[KEY_N],"Next radio station"],
	["any","job",[KEY_Y],"Start or stop a job"],
	["any","weather",[KEY_O],"Change the weather"],
	["any","runway",[KEY_P],"Go to the airport runway"],
	["any","recover",[KEY_BACKSPACE],"Rescue me if stuck"],
	["any","drone",[KEY_F3],"Drone camera"],
	["any","photo",[KEY_F2],"Take a photo"],
	["any","hud",[KEY_F1],"Hide or show the display"],
	["any","command",[KEY_SLASH],"Type a command: /warp Jake"],
	["menu","pause",[KEY_ESCAPE],"Pause, back, resume"],
	["menu","inventory",[KEY_I],"Open or close the inventory"],
	["menu","vehicles",[KEY_TAB,KEY_G],"Vehicles"],
	["menu","travel",[KEY_T],"Travel"],
	["menu","weapons",[KEY_J],"Weapons"],
	["menu","map",[KEY_M],"Map"],
	["menu","controls",[KEY_H],"This list"],
	["menu","audio",[KEY_U],"Audio"],
	["menu","speakers",[[KEY_SHIFT,KEY_U]],"Next speakers"],
	["menu","screen",[KEY_F11],"Full screen"],
	["page","enter",[KEY_ENTER,KEY_KP_ENTER],"Choose"],
	["page","before",[KEY_UP],"Move up"],
	["page","after",[KEY_DOWN],"Move down"],
	["page","flip_back",[KEY_LEFT,UP],"Previous page"],
	["page","flip_on",[KEY_RIGHT,DOWN],"Next page"],
	["page","tab_back",[KEY_Q],"Page to the left"],
	["page","tab_on",[KEY_E],"Page to the right"],
	["page","mute",[KEY_M],"Sound off or on, in Audio"],
	["page","tap",[LMB],"Select or drag"],
	["page","tap2",[RMB],"Pin, or fill a slot"]]
const PAGES=[
	["On Foot",[["","foot"],["With a weapon","gun"]]],
	["Driving",[["","car"],["Anywhere","any"]]],
	["Planes",[["","plane"],["Flying like a superhero","fly"]]],
	["Helicopters",[["","heli"],["Drone camera","drone"]]],
	["Menus",[["","menu"],["Inside a menu","page"]]]]
const NAMES={LMB:"Left click",RMB:"Right click",MMB:"Middle click",UP:"Wheel up",DOWN:"Wheel down",KEY_ESCAPE:"Esc",KEY_SLASH:"/",KEY_BACKSPACE:"Backspace",KEY_UP:"↑",KEY_DOWN:"↓",KEY_LEFT:"←",KEY_RIGHT:"→",KEY_CTRL:"Ctrl",KEY_TAB:"Tab",KEY_ENTER:"Enter"}
static func of(e):
	# The number of the key or mouse button that has just gone down; 0 for anything else.
	if e is InputEventKey and e.pressed and not e.echo: return e.keycode
	if e is InputEventMouseButton and e.pressed: return {MOUSE_BUTTON_LEFT:LMB,MOUSE_BUTTON_RIGHT:RMB,MOUSE_BUTTON_MIDDLE:MMB,MOUSE_BUTTON_WHEEL_UP:UP,MOUSE_BUTTON_WHEEL_DOWN:DOWN}.get(e.button_index,0)
	return 0
static func hit(code,groups,shift=false):
	# What a key does right now. The first group that knows the key decides.
	if code==0: return ""
	for g in groups:
		if shift:
			for r in LIST:
				if r[0]==g and r[2][0] is Array and r[2][0][1]==code: return r[1]
		for r in LIST:
			if r[0]==g and code in r[2]: return r[1]
	return ""
static func held(group,what):
	for r in LIST:
		if r[0]!=group or r[1]!=what: continue
		for k in r[2]:
			if k is Array or k<=UP: continue
			if k<0:
				if Input.is_mouse_button_pressed([0,MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE][-k]): return true
			elif Input.is_key_pressed(k): return true
	return false
static func axis(group,plus,minus): return float(held(group,plus))-float(held(group,minus))
static func title(k):
	if k is Array: return title(k[0])+" + "+title(k[1])
	return NAMES[k] if NAMES.has(k) else OS.get_keycode_string(k)
static func cap(group,what):
	# The first key for something, for prompts such as "F  Drive".
	for r in LIST:
		if r[0]==group and r[1]==what: return title(r[2][0])
	return ""
static func caps(r):
	if r[2].size()>4: return [title(r[2][0])+" – "+title(r[2][-1])]
	var out=[]
	for k in r[2]:
		if not k is int or k!=KEY_KP_ENTER: out.append(title(k))
	return out
static func clashes():
	# Two uses for one key in one place would be a mistake.
	var bad=[]
	for mode in [["foot","any","menu"],["gun","any","menu"],["car","any","menu"],["plane","any","menu"],["heli","any","menu"],["fly","any","menu"],["page"]]:
		var seen={}
		for r in LIST:
			if not r[0] in mode: continue
			for k in r[2]:
				if seen.has(str(k)): bad.append([mode[0],title(k),seen[str(k)],r[1]])
				seen[str(k)]=r[1]
	return bad
