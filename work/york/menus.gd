extends Node
# The pause menu and its pages. One style, one page at a time, Esc always goes back one step.
const Keys=preload("res://keys.gd")
const LIME="d2ff37"
const TEXT="eef2f3"
const MUTED="93a0a7"
const DARK="11161a"
const VIC=-7
const PAUSE=[["Resume","resume","Back to the street"],["Multiplayer","online","Who is playing with you, and your name"],["Vehicles","vehicles","Every car, bike, truck, plane and helicopter on one stage"],["Travel","travel","Any address or city on Earth"],["Weapons","weapons","Choose what you carry"],["Character","character","Face, hair and clothes"],["World and jobs","world","Time of day, weather, radio, work and tools"],["Controls","controls","Every key, grouped by what you are doing"],["Graphics","graphics","Picture quality and display"],["Audio","audio","Volume for each kind of sound, and speakers"],["Save game","save","Your place, money and things are also saved as you play"],["Save and quit","quit","Close Earth Streets"]]
const KINDS=["All","Cars","Bikes","Trucks","Planes","Jets","Helicopters","Other"]
const ROW=29.
const SHOWN=15
var town
var regular
var heavy
var spaced
var at=0
var mouse=Vector2(-1,-1)
var said=""
var said_time=0.
# Vehicles page
var kind=0
var rows=[]
var first=0.
var picked=VIC
var wait=0.
var turning=false
var sliding=false
var info={}
var glow=0.
var last_tap=-9999
func setup(owner):
	town=owner
	regular=ThemeDB.fallback_font
	heavy=FontVariation.new()
	heavy.base_font=regular
	heavy.variation_embolden=.75
	spaced=FontVariation.new()
	spaced.base_font=regular
	spaced.variation_embolden=.55
	spaced.spacing_glyph=2
# --- drawing helpers
func text(x,y,t,size=17,c=TEXT,font=null,right=false):
	font=regular if font==null else font
	if right: x-=font.get_string_size(str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	town.ui.draw_string(font,Vector2(x,y),str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(c))
func wide(t,size=17,font=null): return (regular if font==null else font).get_string_size(str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
func line(x,y,w,c="ffffff1c"): town.ui.draw_rect(Rect2(x,y,w,1),Color(c))
func over(r): return r.has_point(mouse)
func button(r,t,main=false,on=false):
	var hot=over(r)
	town.box(r.position.x,r.position.y,r.size.x,r.size.y,LIME if main or on else ("3b474fee" if hot else "20282ee0"),5)
	if hot and (main or on): town.box(r.position.x,r.position.y,r.size.x,r.size.y,"ffffff30",5)
	var size=16
	text(r.position.x+(r.size.x-wide(t,size,heavy if main or on else regular))*.5,r.position.y+r.size.y*.5+6,t,size,DARK if main or on else TEXT,heavy if main or on else regular)
func veil(strength=.80):
	# The game stays visible, dimmed, behind every menu.
	town.ui.draw_rect(Rect2(-400,-400,2080,1520),Color(.030,.040,.048,strength))
func head(title,sub=""):
	text(42,38,"EARTH STREETS",12,LIME,spaced)
	text(40,78,title,34,TEXT,heavy)
	if sub!="": text(42,102,sub,15,MUTED)
	line(42,114,1196)
func foot(pairs):
	# Keys that work on this page, straight from the control table.
	var x=42.
	for p in pairs:
		x+=cap(x,687,p[0])+9.
		text(x,702,p[1],14,MUTED)
		x+=wide(p[1],14)+26.
	text(1238,702,"Developed by Sam Segal   •   "+town.updater.VERSION,12,"6f7c84",null,true)
func cap(x,y,t):
	# One key, drawn like a key.
	var w=maxf(24.,wide(t,13,heavy)+14.)
	town.box(x,y,w,21,"4a565e",4)
	town.box(x+1,y+1,w-2,18,"262f36",4)
	text(x+(w-wide(t,13,heavy))*.5,y+15,t,13,TEXT,heavy)
	return w
func prompt(key,t):
	# The short line in the middle of the screen: "F  Drive".
	var w=wide(t,18)
	var k=maxf(26.,wide(key,15,heavy)+16.)
	var x=640.-(w+k+38.)*.5
	town.box(x,528,w+k+38.,42,"0b1014d8",8)
	town.box(x+10,536,k,26,"e8edee",5)
	text(x+10+(k-wide(key,15,heavy))*.5,555,key,15,DARK,heavy)
	text(x+k+22.,556,t,18)
# --- pages
func open(what,from=true):
	var trail=town.trail.duplicate()
	if from and town.page!="": trail.append(where())
	match what:
		"resume":
			town.close()
			return
		"pause": town.show_page("pause")
		"vehicles": town.open_grid(0)
		"travel": town.open_grid(4)
		"weapons": town.open_grid(2)
		"inventory": town.open_grid(3)
		"character": town.open_grid(7)
		"audio": town.show_page("sound")
		"controls": town.show_page("help")
		"save":
			town.save_game()
			say("Game saved")
			return
		"quit":
			town.finish()
			return
		_: town.show_page(what)
	town.trail=trail
	if what=="pause": at=0
func where():
	# The name of the page on screen now.
	if town.page=="grid": return {0:"vehicles",1:"vehicles",2:"weapons",3:"inventory",4:"travel",6:"vehicles",7:"character"}.get(town.tab,"pause")
	return {"sound":"audio","help":"controls"}.get(town.page,town.page)
func say(t):
	said=t
	said_time=2.6
func input(e):
	# Every event while a page is open. True when it was used.
	if e is InputEventMouse: mouse=e.position
	var here=where()
	var code=Keys.of(e)
	var typing=town.edit.has_focus() and e is InputEventKey
	if here=="online" and town.net.typing: return town.net.input(e,code,"")
	if code==KEY_ESCAPE:
		town.back()
		return true
	if typing and here!="vehicles": return false
	if typing and not code in [KEY_ENTER,KEY_KP_ENTER,KEY_UP,KEY_DOWN]: return false
	var what=Keys.hit(code,["page","menu"],e is InputEventWithModifiers and e.shift_pressed)
	if here!="audio" and what=="mute": what="map"
	if what=="screen": return true
	if what==here:
		# The key that opened a page closes it.
		town.close()
		return true
	if what=="speakers":
		town.cycle_sound()
		return true
	if code>0 and what in ["inventory","vehicles","travel","weapons","map","controls","audio"]:
		open(what,false)
		town.trail=[]
		return true
	match here:
		"pause": pause_input(what)
		"vehicles": garage_input(e,what)
		"graphics": graphics_input(what)
		"world": world_input(what)
		"controls":
			if what=="tap" and over(Rect2(1104,30,134,36)): open("credits")
		"craft": craft_input(what)
		"online": town.net.input(e,code,what)
		"credits","photo","items": pass
		_: return false
	return true
func draw():
	mouse=town.ui.get_local_mouse_position()
	match where():
		"pause": pause_draw()
		"vehicles": garage_draw()
		"graphics": graphics_draw()
		"world": world_draw()
		"controls": controls_draw()
		"craft": craft_draw()
		"online": town.net.draw()
		_: return false
	if said_time>0.:
		var w=wide(said,16)+36.
		town.box(1238-w,30,w,38,"2b363df0",7)
		text(1256-w,55,said,16)
	return true
func _process(dt):
	said_time-=dt
	garage_update(dt)
# --- pause
func pause_row(i): return Rect2(42,132+i*42+(10 if i>0 else 0)+(10 if i>9 else 0),360,38)
func update_row(): return Rect2(918,640,320,38)
func pause_input(what):
	if what=="before": at=posmod(at-1,PAUSE.size())
	elif what=="after": at=posmod(at+1,PAUSE.size())
	elif what=="enter": open(PAUSE[at][1])
	elif what=="tap":
		for i in PAUSE.size():
			if over(pause_row(i)):
				open(PAUSE[i][1])
				return
		if over(update_row()): town.updater.press()
var last_mouse=Vector2.ZERO
func pause_draw():
	veil(.70)
	head("Paused")
	if mouse!=last_mouse:
		last_mouse=mouse
		for i in PAUSE.size():
			if over(pause_row(i)): at=i
	for i in PAUSE.size():
		var r=pause_row(i)
		var on=i==at
		if on:
			town.box(r.position.x,r.position.y,r.size.x,r.size.y,"ffffff14",5)
			town.box(r.position.x,r.position.y+6,3,r.size.y-12,LIME,1)
		text(r.position.x+20,r.position.y+27,PAUSE[i][0],22 if on else 20,TEXT if on else "c3ccd0",heavy if on else regular)
	text(476,158,PAUSE[at][2],17,"c3ccd0")
	# Where you are, on the right.
	var p=town.play
	var hour=int(town.hour)
	var when="%d:%02d %s"%[12 if hour%12==0 else hour%12,int(fmod(town.hour,1.)*60.),"am" if hour<12 else "pm"]
	text(1238,158,p.street,24,TEXT,heavy,true)
	text(1238,184,p.area,16,MUTED,null,true)
	var y=226.
	for row in [["Time",when],["Weather",town.life.weather],["Money","$%s"%p.thousands(p.cash)],["Rank",p.rank()],["Stars found",str(p.found.size())]]:
		text(1024,y,row[0],15,MUTED)
		text(1238,y,row[1],16,TEXT,null,true)
		line(1024,y+11,214,"ffffff14")
		y+=32.
	button(update_row(),town.updater.status(),town.updater.state=="ready")
	foot([["Esc","Resume"],["↑","Up"],["↓","Down"],["Enter","Choose"]])
# --- crafting
const HAVE=[9,2,3,5,6,8,10,11,12,13,14]
func recipe_box(i): return Rect2(330+(i%2)*460,136+int(i/2)*67,448,60)
func craft_input(what):
	if what!="tap": return
	for i in town.mine.RECIPES.size():
		if over(recipe_box(i)) and town.mine.craft(i): say("Made: "+town.mine.RECIPES[i][0] if town.mine.RECIPES[i][3]!="cash" else "Sold")
func craft_draw():
	veil(.80)
	var m=town.mine
	head("Crafting","Hold the left mouse button on anything to mine it. Deeper rock holds better ores.")
	text(42,150,"YOUR MATERIALS",12,LIME,spaced)
	for j in HAVE.size():
		var y=166+j*36
		town.box(42,y,250,31,"20282ee0",5)
		town.box(50,y+7,17,17,m.DUST[HAVE[j]].lightened(.12).to_html(),3)
		text(78,y+21,m.NAMES[HAVE[j]],16)
		text(280,y+21,m.stock.get(HAVE[j],0),16,TEXT if m.stock.get(HAVE[j],0) else "5c686f",heavy,true)
	text(42,592,"TOOL",12,LIME,spaced)
	text(42,616,m.PICKS[m.pick],18,TEXT,heavy)
	for i in m.RECIPES.size():
		var r=recipe_box(i)
		var row=m.RECIPES[i]
		var can=m.can_make(row)
		var owned=row[3]=="pick" and m.pick>=row[4]
		town.box(r.position.x,r.position.y,r.size.x,r.size.y,"3b474fee" if over(r) and can else ("262f36ee" if can else "161c20d0"),6)
		if can: town.box(r.position.x,r.position.y+8,3,r.size.y-16,LIME,1)
		text(r.position.x+16,r.position.y+25,row[0],17,TEXT if can else "7d888e",heavy)
		text(r.position.x+16,r.position.y+46,row[1],13,MUTED if can else "5c686f")
		var x=r.end.x-14.
		if owned:
			text(x,r.position.y+36,"Owned",15,LIME,heavy,true)
			continue
		for k in row[2]:
			var t="%d %s"%[row[2][k],m.NAMES[k]]
			text(x,r.position.y+36,t,13,"b9c4c8" if m.stock.get(k,0)>=row[2][k] else "c9705f",null,true)
			x-=wide(t,13)+7.
			town.box(x-12,r.position.y+25,12,12,m.DUST[k].lightened(.12).to_html(),2)
			x-=26.
	foot([["C","Close"],["Click","Make it"]])
# --- controls
func controls_draw():
	veil(.88)
	head("Controls","")
	for i in Keys.PAGES.size():
		var x=42.+i*242.
		text(x,142,Keys.PAGES[i][0].to_upper(),14,LIME,spaced)
		var y=151.
		for part in Keys.PAGES[i][1]:
			if part[0]!="":
				y+=19.
				text(x,y,part[0],14,TEXT,heavy)
				y+=6.
			for r in Keys.LIST:
				if r[0]!=part[1]: continue
				# Two pairs share a line so everything fits on one page.
				var k=x
				for t in Keys.caps(r): k+=cap(k,y,t)+4.
				text(k+5.,y+15,r[3],13,"cfd7da")
				y+=23.3
	button(Rect2(1104,30,134,36),"Credits")
	foot([["Esc","Back"]])
# --- graphics
func graphics_rows():
	var g=town.gfx
	var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
	return [
		["Quality",["Low","Medium","High","Ultra"],g.level,"quality",["For older computers","Lighter, still sharp","The right choice for most gaming computers","Everything on. For powerful graphics cards"][g.level]],
		["Screen",["Window","Full screen"],1 if full else 0,"full","F11 does the same"],
		["Motion blur",["Off","On"],1 if g.blur else 0,"blur","A trace at the edges of the picture at speed"],
		["Film grain",["Off","On"],1 if g.grain else 0,"grain","Very fine, like a cinema camera"],
		["Blood",["Full","Less","Off"],town.gore.blood,"blood","How much is shown when somebody is hit"],
		["On-screen display",["Off","On"],0 if town.hidden_ui else 1,"hud","Street name, money, map and speed"],
		["Frame rate counter",["Off","On"],1 if g.counter else 0,"counter","Pictures per second, in the corner"]]
func chip(y,j,n): return Rect2(420+j*(568./n),y,568./n-8.,40)
func graphics_input(what):
	if what!="tap": return
	var list=graphics_rows()
	for i in list.size():
		for j in list[i][1].size():
			if not over(chip(140+i*70,j,list[i][1].size())): continue
			match list[i][3]:
				"quality":
					town.gfx.level=j
					town.gfx.apply()
				"full":
					if (j==1)!=(list[i][2]==1): town.fullscreen()
				"blur": town.gfx.blur=j==1
				"grain":
					town.gfx.grain=j==1
					town.gfx.apply()
				"blood": town.gore.set_blood(j)
				"hud": town.hidden_ui=j==0
				"counter": town.gfx.counter=j==1
			town.save_game()
			return
func graphics_draw():
	veil(.62)
	head("Graphics","Changes show at once behind this page")
	var list=graphics_rows()
	for i in list.size():
		var y=140+i*70
		text(42,y+19,list[i][0],20,TEXT,heavy)
		text(42,y+41,list[i][4],14,MUTED)
		for j in list[i][1].size(): button(chip(y,j,list[i][1].size()),list[i][1][j],false,j==list[i][2])
		line(42,y+55,1196,"ffffff10")
	text(1238,166,"%d"%Engine.get_frames_per_second(),30,LIME,heavy,true)
	text(1238,186,"pictures a second",13,MUTED,null,true)
	foot([["Esc","Back"]])
# --- world and jobs
func world_rows():
	var l=town.life
	var p=town.play
	return [
		["Time of day",[["Sunrise",2,false],["Noon",3,false],["Sunset",4,false],["Midnight",5,false]]],
		["Weather",[["Change:  "+l.weather,24,false],["Real weather here:  "+("on" if l.live else "off"),25,l.live]]],
		["Radio",[["Next station",26,false]]],
		["Jobs",[["Taxi",21,p.job=="taxi"],["Delivery",22,p.job=="delivery"],["Street race",23,p.job=="race"],["Stop job",28,false]]],
		["Get around",[["Walk",0,false],["Skateboard",1,false],["Bring the Crown Vic",29,false],["Drone camera",27,false]]],
		["Places and building",[["Save this spot",9,false],["Clear the pinned place",8,false],["Undo last item",10,false],["Take a photo",6,false]]]]
func world_chip(i,j,n): return Rect2(330+j*226,140+i*82,214,44)
func world_input(what):
	if what!="tap": return
	var list=world_rows()
	for i in list.size():
		for j in list[i][1].size():
			if not over(world_chip(i,j,4)): continue
			var id=list[i][1][j][1]
			if id in [2,3,4,5]:
				# These show at once, so the page stays open.
				town.hour=[7.5,12.,17.3,23.][id-2]
				town.save_game()
			elif id==24: say(town.life.cycle())
			elif id==26: town.play.tune(town.play.station+1)
			elif id in [8,9,10,25]:
				town.tool(id)
				if town.message!="" and town.ttl>0.: say(town.message)
				if id==10: say("Last item removed")
				if id==8: say("No place pinned")
				town.save_game()
			else:
				town.tab=5
				town.choose(["",id])
			return
func world_draw():
	veil(.62)
	head("World and jobs")
	var list=world_rows()
	for i in list.size():
		text(42,140+i*82+29,list[i][0],20,TEXT,heavy)
		for j in list[i][1].size(): button(world_chip(i,j,4),list[i][1][j][0],false,list[i][1][j][2])
		line(42,140+i*82+63,1196,"ffffff10")
	foot([["Esc","Back"]])
# --- vehicles: every one on the same stage
func family(id):
	if id==VIC: return ["2011 Ford Crown Victoria","Police Interceptor, undercover","Cars"]
	for r in town.entries[mini(town.mode(id),1)]:
		if r[1]==id:
			var f=town.fleet[id][1].replace("plane ","").replace("heli ","").replace("jet ","")
			var t={"Cars":"Car","Bikes":"Two wheels or a quad","Trucks":"Truck, van or bus","Planes":"Aeroplane","Jets":"Jet aircraft","Helicopters":"Helicopter","Other":"Off road"}[r[2]]
			return [r[0],t if f in ["","jet"] else f.capitalize()+"   •   "+t,r[2]]
	return ["","",""]
func garage_open(what=0,id=null):
	kind=what
	if id!=null: picked=id
	first=0.
	filter("")
	info={}
	for i in rows.size():
		if rows[i][1]==picked: first=clampf(i-6,0,maxf(0,rows.size()-SHOWN))
func filter(t):
	rows=[]
	for r in town.entries[0]+town.entries[1]:
		if kind>0 and r[2]!=KINDS[kind]: continue
		if t=="" or r[0].to_lower().contains(t.to_lower()): rows.append(r)
	first=clampf(first,0,maxf(0,rows.size()-SHOWN))
func pick(id):
	if picked==id: return
	picked=id
	wait=.10
func garage_update(dt):
	var on=town.page=="grid" and where()=="vehicles"
	var g=town.garage
	if g==null: return
	if on:
		wait-=dt
		g.beside=true
		if g.shown!=picked and wait<=0.:
			g.show_vehicle(picked)
			info=measure(picked)
			g.lamps(glow>0.)
	elif g.shown!=-999: g.clear()
	g.update(dt,on)
	# The street is hidden behind this page: no need to draw it.
	if town.get_viewport().disable_3d!=on and not town.checking: town.get_viewport().disable_3d=on
func measure(id):
	var s=town.garage.size
	var n=town.garage.model
	var top=n.get_meta("top",[38,82,48][0 if id==VIC else town.mode(id)]) if n!=null else 38
	if id==VIC: top=58
	return {"speed":top*2.237,"size":s,"id":id}
func chip_rects():
	var out=[]
	var x=42.
	for k in KINDS:
		var w=wide(k,15)+26.
		out.append(Rect2(x,124,w,30))
		x+=w+6.
	return out
func row_rect(i): return Rect2(42,208+i*ROW,330,ROW-2)
func actions():
	var out=[[Rect2(1038,628,200,46),"Drive now" if picked==VIC or town.mode(picked)==0 else "Fly now","go"]]
	if picked==VIC: out.append([Rect2(826,628,200,46),"Bring it next to me","bring"])
	elif town.mode(picked)>0: out.append([Rect2(798,628,228,46),"Put it on the street here","here"])
	out.append([Rect2(1118,170,120,36),"Lamps  "+("on" if glow>0. else "off"),"lamps"])
	return out
func garage_input(e,what):
	var g=town.garage
	var stage=Rect2(400,160,880,450)
	if e is InputEventMouseMotion:
		if turning: g.drag(e.relative)
		elif sliding: slide(mouse.y)
		return
	if e is InputEventMouseButton and not e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		turning=false
		sliding=false
		g.held=false
		return
	if e is InputEventMouseButton and what in ["flip_back","flip_on"]:
		if mouse.x>400: g.near(1 if what=="flip_back" else -1)
		else: first=clampf(first+(-3 if what=="flip_back" else 3),0,maxf(0,rows.size()-SHOWN))
		return
	match what:
		"enter": press("go")
		"before","after":
			for i in rows.size():
				if rows[i][1]==picked:
					i=clampi(i+(1 if what=="after" else -1),0,rows.size()-1)
					pick(rows[i][1])
					first=clampf(first,i-SHOWN+1,i)
					return
			if rows.size(): pick(rows[0][1])
		"flip_back","flip_on":
			kind=posmod(kind+(1 if what=="flip_on" else -1),KINDS.size())
			first=0.
			filter(town.edit.text)
		"tap":
			var c=chip_rects()
			for j in c.size():
				if over(c[j]):
					kind=j
					first=0.
					filter(town.edit.text)
					return
			for b in actions():
				if over(b[0]):
					press(b[2])
					return
			for i in SHOWN:
				var k=int(first)+i
				if k<rows.size() and over(row_rect(i)):
					var now=Time.get_ticks_msec()
					if picked==rows[k][1] and now-last_tap<420: press("go")
					else: pick(rows[k][1])
					last_tap=now
					town.edit.release_focus()
					return
			if over(Rect2(370,200,16,450)):
				sliding=true
				slide(mouse.y)
			elif over(stage):
				turning=true
				g.held=true
func slide(y): first=clampf((y-208.)/(ROW*SHOWN)*rows.size()-SHOWN*.5,0,maxf(0,rows.size()-SHOWN))
func press(what):
	match what:
		"lamps":
			glow=0. if glow>0. else 1.
			town.garage.lamps(glow>0.)
		"bring":
			town.close()
			town.bring_vic()
			town.save_game()
		_:
			for r in town.entries[0]+town.entries[1]:
				if r[1]!=picked: continue
				town.tab=0 if picked==VIC else mini(town.mode(picked),1)
				town.choose(r,what=="here")
				return
func garage_draw():
	var ui=town.ui
	ui.draw_rect(Rect2(-400,-400,2080,1520),Color(.004,.005,.007))
	ui.draw_texture_rect(town.garage.view.get_texture(),Rect2(0,0,1280,720),false)
	var ink=Color(.012,.014,.017,.88)
	var none=Color(.012,.014,.017,0.)
	ui.draw_polygon(PackedVector2Array([Vector2(-400,470),Vector2(1680,470),Vector2(1680,640),Vector2(-400,640)]),PackedColorArray([none,none,ink,ink]))
	ui.draw_rect(Rect2(-400,640,2080,500),ink)
	head("Vehicles")
	var c=chip_rects()
	for j in c.size():
		var on=j==kind
		town.box(c[j].position.x,c[j].position.y,c[j].size.x,c[j].size.y,LIME if on else ("3b474fee" if over(c[j]) else "20282ec0"),4)
		text(c[j].position.x+13,c[j].position.y+21,KINDS[j],15,DARK if on else TEXT,heavy if on else regular)
	town.box(36,162,352,488,"0c1115d0",6)
	for i in SHOWN:
		var k=int(first)+i
		if k>=rows.size(): break
		var r=row_rect(i)
		var on=rows[k][1]==picked
		if on or over(r): town.box(r.position.x,r.position.y,r.size.x,r.size.y,"ffffff22" if on else "ffffff10",4)
		if on: town.box(r.position.x,r.position.y+4,3,r.size.y-8,LIME,1)
		town.box(r.position.x+14,r.position.y+9,10,10,rows[k][3],5)
		text(r.position.x+34,r.position.y+19,rows[k][0].left(36),15,TEXT if on else "c3ccd0",heavy if on else regular)
	if rows.is_empty(): text(62,232,"Nothing with that name",15,MUTED)
	if rows.size()>SHOWN:
		var h=ROW*SHOWN
		town.box(378,208,4,h,"ffffff14",2)
		town.box(378,208+h*first/rows.size(),4,maxf(24.,h*SHOWN/rows.size()),"9aa6ac",2)
	var name1=family(picked)
	text(440,578,name1[0],30,TEXT,heavy)
	text(441,602,name1[1],15,MUTED)
	if info.has("speed") and info.id==picked:
		var s=info.size
		var x=441.
		var stats=[["Top speed","%d mph"%int(info.speed)],["Length","%.1f m"%s.z],["Width","%.1f m"%s.x],["Height","%.1f m"%s.y]]
		for q in stats:
			text(x,637,q[0],12,MUTED)
			text(x,660,q[1],18,TEXT)
			x+=86.
	for b in actions(): button(b[0],b[1],b[2]=="go")
	foot([["Esc","Back"],["↑","Up"],["↓","Down"],["Enter","Drive"],["Left click","Hold to turn it"],["Wheel up","Closer"]])
	text(400,78,"%d of %d"%[rows.size(),town.entries[0].size()+town.entries[1].size()],15,MUTED)
