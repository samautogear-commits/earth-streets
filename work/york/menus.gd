extends Node
# The pause menu and its pages. One style, one page at a time, Esc always goes back one step.
const Keys=preload("res://keys.gd")
const LIME="d2ff37"
const TEXT="eef2f3"
const MUTED="93a0a7"
const DARK="11161a"
const VIC=-7
const PAUSE=[["Resume","resume","Back to the street"],["World","world","Time of day, weather, seasons, jobs"],["Warps","warps","Your own named places"],["Travel","travel","Any address or city on Earth"],["Vehicles","vehicles","Cars, bikes, planes, helicopters"],["Character","character","Face, hair, clothes and capes"],["Inventory","inventory","Blocks and things to place"],["Weapons","weapons","Choose what you carry"],["Multiplayer","online","Who is here, and your name"],["Settings","graphics","Picture, sound and controls"],["Save game","save",""],["Save and quit","quit",""]]
const TABS=[["Home","pause"],["World","world"],["Warps","warps"],["Travel","travel"],["Map","map"],["Vehicles","vehicles"],["Character","character"],["Inventory","inventory"],["Weapons","weapons"],["Online","online"],["Settings","graphics"]]
const SETTINGS=[["Graphics","graphics"],["Audio","audio"],["Controls","controls"]]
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
	var lit=main or on
	plate(r,LIME if lit else ("33404aee" if hot else "1a2127e0"),9,"ffffff66" if hot and lit else ("ffffff38" if hot else "ffffff12"))
	var size=16
	while size>11 and wide(t,size,heavy if lit else regular)>r.size.x-12.: size-=1
	text(r.position.x+(r.size.x-wide(t,size,heavy if lit else regular))*.5,r.position.y+r.size.y*.5+6,t,size,DARK if lit else TEXT,heavy if lit else regular)
func plate(r,c,radius=12,edge="ffffff14",shade=0):
	# A rounded panel with a fine edge.
	var s=StyleBoxFlat.new()
	s.bg_color=Color(c)
	s.set_corner_radius_all(radius)
	s.set_border_width_all(1)
	s.border_color=Color(edge)
	s.anti_aliasing_size=.7
	if shade>0:
		s.shadow_color=Color(0,0,0,.35)
		s.shadow_size=shade
	town.ui.draw_style_box(s,r)
func glass(r,hot=false): plate(r,"222b32ea" if hot else "11171ce0",12,LIME+"cc" if hot else "ffffff16",10 if hot else 0)
func fade(r,a,b,down=false):
	# A soft change from one colour to another, left to right or top to bottom.
	var p=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
	town.ui.draw_polygon(p,PackedColorArray([a,a,b,b] if down else [a,b,b,a]))
func icon(what,c,s,col):
	# Small line drawings, made here so they stay sharp at any size.
	var u=town.ui
	col=Color(col)
	var w=maxf(1.6,s*.13)
	var l=func(a,b): u.draw_line(c+a*s,c+b*s,col,w,true)
	var o=func(p,r,from=0.,to1=TAU): u.draw_arc(c+p*s,r*s,from,to1,28,col,w,true)
	match what:
		"resume": u.draw_colored_polygon(PackedVector2Array([c+Vector2(-.55,-.8)*s,c+Vector2(.8,0)*s,c+Vector2(-.55,.8)*s]),col)
		"world":
			o.call(Vector2.ZERO,.45)
			for i in 8: l.call(Vector2.from_angle(i*TAU/8.)*.70,Vector2.from_angle(i*TAU/8.)*.98)
		"warps":
			o.call(Vector2(0,-.25),.62,PI*.86,PI*2.14)
			l.call(Vector2(-.56,.02),Vector2(0,.95))
			l.call(Vector2(.56,.02),Vector2(0,.95))
			u.draw_circle(c+Vector2(0,-.25)*s,s*.22,col)
		"travel","map":
			o.call(Vector2.ZERO,.9)
			l.call(Vector2(-.9,0),Vector2(.9,0))
			for f in [-1.,1.]:
				var last=Vector2(0,-.9)
				for i in 13:
					var a=-PI*.5+PI*i/12.
					var p=Vector2(cos(a)*.42*f,sin(a)*.9)
					l.call(last,p)
					last=p
		"vehicles":
			var body=[Vector2(-1,.35),Vector2(-1,-.02),Vector2(-.62,-.12),Vector2(-.36,-.55),Vector2(.38,-.55),Vector2(.68,-.12),Vector2(1,0),Vector2(1,.35)]
			for i in 7: l.call(body[i],body[i+1])
			l.call(Vector2(-.3,.38),Vector2(.3,.38))
			for f in [-.58,.58]: o.call(Vector2(f,.38),.24)
		"character":
			o.call(Vector2(0,-.45),.42)
			o.call(Vector2(0,.95),.82,PI,TAU)
			l.call(Vector2(-.82,.95),Vector2(.82,.95))
		"inventory":
			for x in [-1.,1.]:
				for y in [-1.,1.]: u.draw_rect(Rect2(c+Vector2(x*.47-.36,y*.47-.36)*s,Vector2(.72,.72)*s),col,false,w)
		"weapons":
			o.call(Vector2.ZERO,.62)
			for i in 4: l.call(Vector2.from_angle(i*PI*.5)*.36,Vector2.from_angle(i*PI*.5)*1.)
		"online":
			for f in [-.42,.42]:
				o.call(Vector2(f,-.4),.30)
				o.call(Vector2(f,.8),.52,PI,TAU)
			l.call(Vector2(-.94,.8),Vector2(.94,.8))
		_:
			for i in 3:
				var y=-.6+i*.6
				l.call(Vector2(-.9,y),Vector2(.9,y))
				u.draw_circle(c+Vector2([.4,-.35,.1][i],y)*s,s*.22,col)
func tab_rects():
	var out=[]
	var x=42.
	for t in TABS:
		var w=wide(t[0],15,heavy)+25.
		out.append(Rect2(x,8,w,36))
		x+=w+7.
	return out
func set_rects():
	var out=[]
	for i in 3: out.append(Rect2(756+i*112,62,106,36))
	return out
func tab_now():
	var here=where()
	if here=="credits" or here=="craft": return -1 if here=="craft" else 10
	for i in TABS.size(): if TABS[i][1]==here: return i
	return 10 if here in ["audio","controls"] else -1
func veil(strength=.80):
	# The game stays visible, dimmed, behind every menu.
	town.ui.draw_rect(Rect2(-400,-400,2080,1520),Color(.022,.030,.037,strength*.9))
	fade(Rect2(-400,-400,2080,560),Color(.01,.014,.018,.75),Color(.01,.014,.018,0.),true)
	fade(Rect2(-400,520,2080,600),Color(.01,.014,.018,0.),Color(.01,.014,.018,.9),true)
func head(title,sub=""):
	# The same row of pages stands at the top of every page.
	var r=tab_rects()
	var now=tab_now()
	for i in TABS.size():
		var on=i==now
		var hot=over(r[i])
		if hot and not on: plate(r[i],"ffffff14",9,"ffffff00")
		text(r[i].position.x+12.5,r[i].position.y+24,TABS[i][0],15,TEXT if on or hot else "9aa7ae",heavy if on else regular)
		if on: town.box(r[i].position.x+12,r[i].end.y-1,r[i].size.x-24,3,LIME,1)
	line(-400,48,2080,"ffffff18")
	text(40,88,title,31,TEXT,heavy)
	if sub!="": text(42,109,sub,14,MUTED)
	if now==10:
		var s=set_rects()
		for i in 3: button(s[i],SETTINGS[i][0],false,SETTINGS[i][1]==where())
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
	if code==KEY_ESCAPE and not (here=="warps" and town.warps.naming):
		town.back()
		return true
	if typing and here!="vehicles": return false
	if typing and not code in [KEY_ENTER,KEY_KP_ENTER,KEY_UP,KEY_DOWN]: return false
	if here=="command" or here=="warps" and town.warps.naming and e is InputEventKey:
		var act=Keys.hit(code,["page"])
		if here=="command": town.warps.line_input(e,code,act)
		else: town.warps.input(e,code,act)
		return true
	var what=Keys.hit(code,["page","menu"],e is InputEventWithModifiers and e.shift_pressed)
	if what=="tap":
		var r=tab_rects()
		for i in r.size():
			if over(r[i]):
				if i!=tab_now(): open(TABS[i][1],false)
				return true
		r=set_rects()
		if tab_now()==10:
			for i in 3:
				if over(r[i]):
					if SETTINGS[i][1]!=here: open(SETTINGS[i][1],false)
					return true
	if what in ["tab_back","tab_on"]:
		if tab_now()>=0: open(TABS[posmod(tab_now()+(1 if what=="tab_on" else -1),TABS.size())][1],false)
		return true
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
		"world": world_input(e,what)
		"warps": town.warps.input(e,code,what)
		"controls":
			if what=="tap" and over(Rect2(1104,62,134,36)): open("credits")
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
		"warps": town.warps.draw()
		"command": town.warps.line_draw()
		"controls": controls_draw()
		"craft": craft_draw()
		"online": town.net.draw()
		_: return false
	if said_time>0.:
		var w=wide(said,16)+36.
		plate(Rect2(640-w*.5,54,w,40),"2b363dfa",10,LIME+"99",8)
		text(658-w*.5,80,said,16)
	return true
func _process(dt):
	said_time-=dt
	garage_update(dt)
# --- pause
func pause_row(i):
	# Resume is the wide button under the clock; nine cards; two buttons below.
	if i==0: return Rect2(42,528,400,56)
	if i<10: return Rect2(462+((i-1)%3)*262,128+int((i-1)/3)*156,252,146)
	return Rect2(42+(i-10)*205,596,195,40)
func update_row(): return Rect2(918,604,320,38)
const QUICK=[["Sunrise",6.9],["Day",12.],["Sunset",17.4],["Night",22.]]
func quick_box(i): return Rect2(64+i*91,372,85,36)
func sky_box(i): return Rect2(64+(i%4)*91,450+int(i/4)*42,85,36)
func pause_input(what):
	# Arrow keys walk over the cards as they are laid out.
	if what in ["before","after","flip_back","flip_on"]:
		var from1=pause_row(at).get_center()
		var way={"before":Vector2.UP,"after":Vector2.DOWN,"flip_back":Vector2.LEFT,"flip_on":Vector2.RIGHT}[what]
		var best=INF
		var to=at
		for i in PAUSE.size():
			var d=pause_row(i).get_center()-from1
			var on=d.dot(way)
			if on<8.: continue
			var cost=on+absf(d.dot(Vector2(-way.y,way.x)))*2.2
			if cost<best:
				best=cost
				to=i
		at=to
	elif what=="enter": open(PAUSE[at][1])
	elif what=="tap":
		for i in PAUSE.size():
			if over(pause_row(i)):
				open(PAUSE[i][1])
				return
		for i in 4:
			if over(quick_box(i)): town.warps.time(QUICK[i][1])
			if over(sky_box(i)):
				town.life.choose(["Clear","Cloudy","Rain","Snow"][i])
				say("Weather   •   "+town.life.weather)
		if over(update_row()): town.updater.press()
var last_mouse=Vector2.ZERO
func pause_draw():
	veil(.62)
	head("Paused")
	if mouse!=last_mouse:
		last_mouse=mouse
		for i in PAUSE.size():
			if over(pause_row(i)): at=i
	var p=town.play
	var l=town.life
	# Left: where and when you are, with the quickest changes right there.
	plate(Rect2(42,128,400,384),"0f151ad8",16)
	text(64,166,town.warps.words(town.hour),34,TEXT,heavy)
	text(420,154,l.SEASONS[l.season_now()],16,LIME,heavy,true)
	text(420,174,l.weather,14,MUTED,null,true)
	text(64,200,p.street,18,TEXT,heavy)
	text(64,221,p.area,14,MUTED)
	line(64,238,356)
	var x=64.
	for row in [["Money","$%s"%p.thousands(p.cash)],["Rank",p.rank()],["Stars",str(p.found.size())]]:
		text(x,262,row[0],12,MUTED)
		text(x,286,row[1],18,TEXT,heavy)
		x+=130.
	line(64,304,356)
	text(64,336,"Time of day",15,TEXT,heavy)
	text(420,336,"More in World",13,MUTED,null,true)
	sun_bar(Rect2(64,348,356,10))
	for i in 4: button(quick_box(i),QUICK[i][0])
	text(64,438,"Weather",15,TEXT,heavy)
	for i in 4: button(sky_box(i),["Clear","Cloudy","Rain","Snow"][i],false,l.weather==["Clear","Cloudy","Rain","Snow"][i])
	for i in PAUSE.size():
		var r=pause_row(i)
		var on=i==at
		if i==0:
			plate(r,"e0ff66" if on else LIME,14,"ffffff88" if on else "ffffff00",12 if on else 0)
			icon("resume",r.position+Vector2(140,28),11.,DARK)
			text(r.position.x+170,r.position.y+36,"Resume",22,DARK,heavy)
		elif i<10:
			glass(r,on)
			icon(PAUSE[i][1],r.position+Vector2(38,42),18.,LIME if on else "dfe6e9")
			text(r.position.x+20,r.position.y+100,PAUSE[i][0],20,TEXT,heavy)
			text(r.position.x+20,r.position.y+122,PAUSE[i][2],13,MUTED)
			var more={"warps":str(town.warps.list.size()) if town.warps.list.size() else "","online":str(town.net.others.size()+1)+" here" if town.net.state=="on" else ""}.get(PAUSE[i][1],"")
			if more!="": text(r.end.x-18,r.position.y+36,more,15,LIME,heavy,true)
		else:
			plate(r,"2b363eee" if on else "141a1fdd",10,LIME+"aa" if on else "ffffff14")
			text(r.position.x+(r.size.x-wide(PAUSE[i][0],16))*.5,r.position.y+26,PAUSE[i][0],16)
	button(update_row(),town.updater.status(),town.updater.state=="ready")
	foot([["Esc","Resume"],["Arrows","Move"],["Enter","Choose"],["Q","Page left"],["E","Page right"]])
func sun_bar(r,knob=6.):
	# The day from midnight to midnight, in the colours of its sky.
	var stops=[[0.,"0b1230"],[5.2,"1a2350"],[6.6,"f0a060"],[8.5,"7fc0ee"],[13.,"5fb4f2"],[16.4,"8cc4e8"],[17.9,"f08a4a"],[19.3,"3a2a60"],[21.,"0f1738"],[24.,"0b1230"]]
	for i in stops.size()-1:
		var a=r.position.x+r.size.x*stops[i][0]/24.
		var b=r.position.x+r.size.x*stops[i+1][0]/24.
		fade(Rect2(a,r.position.y,b-a,r.size.y),Color(stops[i][1]),Color(stops[i+1][1]))
	var c=Vector2(r.position.x+r.size.x*town.hour/24.,r.position.y+r.size.y*.5)
	town.ui.draw_circle(c,knob+3.,Color(0,0,0,.45))
	town.ui.draw_circle(c,knob+1.,Color("ffffff"))
	town.ui.draw_circle(c,knob-1.5,Color("ffd34d") if town.hour>6. and town.hour<18.4 else Color("9fb2d8"))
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
				if r[0]=="fly" and not r[1] in ["up","down","run","faster","slower"]: continue
				# Two pairs share a line so everything fits on one page.
				var k=x
				for t in Keys.caps(r): k+=cap(k,y,t)+4.
				text(k+5.,y+15,r[3],13,"cfd7da")
				y+=23.3
	button(Rect2(1104,62,134,36),"Credits")
	foot([["Esc","Back"]])
# --- graphics
func graphics_rows():
	var g=town.gfx
	var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
	return [
		["Quality",["Low","Medium","High","Ultra"],g.level,"quality",["For older computers","Lighter, still sharp","The right choice for most gaming computers","Everything on. For powerful graphics cards"][g.level]],
		["Screen",["Window","Full screen"],1 if full else 0,"full","F11 does the same"],
		["Body camera",["Off","On"],1 if g.worn else 0,"worn","The look of police body-camera film: curved edges and hard, plain light"],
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
			if not over(chip(136+i*66,j,list[i][1].size())): continue
			match list[i][3]:
				"quality":
					town.gfx.level=j
					town.gfx.apply()
				"full":
					if (j==1)!=(list[i][2]==1): town.fullscreen()
				"worn": town.gfx.worn=j==1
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
		var y=136+i*66
		text(42,y+19,list[i][0],20,TEXT,heavy)
		text(42,y+41,list[i][4],14,MUTED)
		for j in list[i][1].size(): button(chip(y,j,list[i][1].size()),list[i][1][j],false,j==list[i][2])
		line(42,y+53,1196,"ffffff10")
	text(1238,166,"%d"%Engine.get_frames_per_second(),30,LIME,heavy,true)
	text(1238,186,"pictures a second",13,MUTED,null,true)
	foot([["Esc","Back"]])
# --- world and jobs
const DAY=Rect2(64,182,1152,26)
const SKY=[["Auto","Auto"],["Real weather here",""],["Clear","Clear"],["Fair","Fair"],["Cloudy","Cloudy"],["Rain","Rain"],["Storm","Storm"],["Fog","Fog"],["Snow","Snow"]]
var day_held=false
func world_rows():
	var p=town.play
	return [
		["Jobs",[["Taxi",21,p.job=="taxi"],["Delivery",22,p.job=="delivery"],["Street race",23,p.job=="race"],["Stop job",28,false]]],
		["Get around",[["Walk",0,false],["Skateboard",1,false],["Bring the Crown Vic",29,false],["Drone camera",27,false]]],
		["More",[["Next radio station",26,false],["Take a photo",6,false],["Undo last item",10,false],["Clear the pinned place",8,false]]]]
func world_chip(i,j,_n): return Rect2(202+j*255,508+i*50,249,42)
func time_chip(i): return Rect2(64+i*134,224,126,38) if i<4 else Rect2(612+(i-4)*306,224,298,38)
func sky_chip(i): return Rect2(64+(0 if i==0 else (106 if i==1 else 290+(i-2)*133)),328,[96,174][i] if i<2 else 128,40)
func season_chip(i): return Rect2(64 if i==0 else 366+(i-1)*214,432,292 if i==0 else 208,40)
func world_input(e,what):
	if e is InputEventMouseButton and not e.pressed and day_held:
		day_held=false
		town.save_game()
	if day_held or what=="tap" and over(DAY.grow(12.)):
		day_held=true
		town.hour=clampf((mouse.x-DAY.position.x)/DAY.size.x*24.,0.,23.98)
		town.own_clock=true
		return
	if what in ["flip_back","flip_on"]:
		town.hour=fposmod(town.hour+(.25 if what=="flip_on" else -.25),24.)
		town.own_clock=true
		return
	if what!="tap": return
	for i in 6:
		if not over(time_chip(i)): continue
		if i<4: town.warps.time([6.9,12.,17.4,23.][i])
		elif i==4:
			town.still_clock=not town.still_clock
			if town.still_clock: town.own_clock=true
		else:
			town.own_clock=false
			town.still_clock=false
			say("Following the shared clock" if town.net.state=="on" else "Time runs by itself")
		town.save_game()
		return
	for i in SKY.size():
		if not over(sky_chip(i)): continue
		if i==1:
			town.tool(25)
			say(town.message)
		else:
			town.life.choose(SKY[i][1])
			say("Weather   •   "+SKY[i][0])
		town.save_game()
		return
	for i in 5:
		if not over(season_chip(i)): continue
		town.life.season_pick=i-1
		town.save_game()
		return
	var list=world_rows()
	for i in list.size():
		for j in list[i][1].size():
			if not over(world_chip(i,j,4)): continue
			var id=list[i][1][j][1]
			if id==26: town.play.tune(town.play.station+1)
			elif id in [8,10]:
				town.tool(id)
				say("Last item removed" if id==10 else "No place pinned")
				town.save_game()
			else:
				town.tab=5
				town.choose(["",id])
			return
func world_draw():
	veil(.42)
	head("World","Everything changes at once behind this page")
	var l=town.life
	plate(Rect2(42,128,1196,146),"0f151ad8",16)
	text(64,162,"Time of day",19,TEXT,heavy)
	text(1216,164,town.warps.words(town.hour),24,LIME,heavy,true)
	sun_bar(DAY,13.)
	for i in 4: button(time_chip(i),["Sunrise","Noon","Sunset","Midnight"][i])
	button(time_chip(4),"Time stands still:  "+("on" if town.still_clock else "off"),false,town.still_clock)
	button(time_chip(5),"Same time as everyone" if town.net.state=="on" else "Automatic",false,not town.own_clock)
	plate(Rect2(42,284,1196,96),"0f151ad8",16)
	text(64,314,"Weather",19,TEXT,heavy)
	text(1216,314,"Now:  "+l.weather,14,MUTED,null,true)
	for i in SKY.size(): button(sky_chip(i),SKY[i][0],false,l.live if i==1 else not l.live and l.mode==SKY[i][1])
	plate(Rect2(42,390,1196,94),"0f151ad8",16)
	text(64,420,"Season",19,TEXT,heavy)
	var left=int(l.season_left())
	text(1216,420,"Now:  "+l.SEASONS[l.season_now()]+("   •   next in %d:%02d"%[left/60,left%60] if l.season_pick<0 else "   •   stays until you change it"),14,MUTED,null,true)
	for i in 5: button(season_chip(i),(["Change every 12 minutes"]+l.SEASONS)[i],false,l.season_pick==i-1)
	plate(Rect2(42,494,1196,176),"0f151ad8",16)
	var list=world_rows()
	for i in list.size():
		text(64,508+i*50+27,list[i][0],16,TEXT,heavy)
		for j in list[i][1].size(): button(world_chip(i,j,4),list[i][1][j][0],false,list[i][1][j][2])
	foot([["Esc","Back"],["←","Earlier"],["→","Later"],["Click","Choose"]])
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
	text(1238,196+34,"%d of %d"%[rows.size(),town.entries[0].size()+town.entries[1].size()],14,MUTED,null,true)
