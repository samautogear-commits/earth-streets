extends Node
# Places the player names, and the line for typed commands: /set warp Jake, /warp Jake, /time night, /weather snow.
const HELP=[["/set warp ","Remember this spot under a name"],["/warp ","Go back to a spot"],["/warps","All your spots"],["/delete warp ","Forget a spot"],["/time ","day, night, sunrise, sunset, or an hour such as 15"],["/weather ","clear, fair, cloudy, rain, storm, fog, snow, auto"],["/season ","spring, summer, autumn, winter, auto"],["/fly","Start flying"]]
var town
var list={}
var typed=""
var before=[]
var naming=false
var draft=""
var first=0
var hold=0.
var to=null
func setup(owner): town=owner
func pack(): return {"list":list,"own":town.own_clock,"still":town.still_clock,"season":town.life.season_pick}
func unpack(d):
	if not d is Dictionary: return
	if d.get("list") is Dictionary: list=d.list
	town.own_clock=bool(d.get("own",false))
	town.still_clock=bool(d.get("still",false))
	town.life.season_pick=clampi(int(d.get("season",-1)),-1,3)
func find(name1):
	for k in list: if k.to_lower()==name1.to_lower(): return k
	return null
func save(name1):
	name1=name1.strip_edges().left(24)
	if name1=="": return "Give it a name:  /set warp Jake"
	var old=find(name1)
	if old!=null: list.erase(old)
	var p=town.outside_pos if town.room!=null else town.pos
	var c=town.coordinates(p)
	list[name1]=[c[0],c[1],p.y,town.yaw,town.play.street]
	town.save_game()
	return ("Moved here:  " if old!=null else "Saved:  ")+name1
func forget(name1):
	var k=find(name1.strip_edges())
	if k==null: return "There is no warp called "+name1
	list.erase(k)
	town.save_game()
	return "Forgotten:  "+k
func go(name1):
	var k=find(name1.strip_edges())
	if k==null: return "There is no warp called "+name1+"   •   /set warp "+name1+"  makes one here"
	if town.play.chute>0 or town.play.drone or town.aboard!=null: return "Land or get off first"
	var w=list[k]
	town.close()
	if town.room!=null: town.leave_room()
	if town.flying.on: town.flying.land()
	var info=town.project(w)
	town.travel(town.pos,w[3])
	town.rebase(info[0])
	to=w
	town.pos=spot()
	town.know_land(9.)
	town.arriving=false
	town.pending_landing=not (town.load_local(info[0]) or town.chunks.has(info[0]))
	if town.pending_landing: town.map_notice="Loading "+k
	hold=1.6
	town.third=town.avatar.walk_third
	town.stream_step(true)
	town.update_cam()
	town.save_game()
	return "Warped to "+k
func spot():
	var p=town.local_point(to)
	p.y=to[2]+.03
	return p
func _process(dt):
	# Held in place until the building around the spot is there to stand on.
	if to==null or town.pending_landing: return
	if town.map_notice.begins_with("Loading "): town.map_notice=""
	hold-=dt
	town.pos=spot()
	town.vy=0.
	if hold>0.: return
	to=null
	if town.support(town.pos)<town.pos.y-3.: town.pos.y=town.support(town.pos)
	if town.blocked(town.pos): town.find_open()
# ---- Commands
func run(t):
	var w=t.strip_edges().trim_prefix("/").strip_edges().split(" ",false)
	if w.is_empty(): return ""
	var a=w[0].to_lower()
	var rest=" ".join(w.slice(1))
	if a in ["set","delete","del","remove"] and w.size()>1 and w[1].to_lower()=="warp":
		a=("set" if a=="set" else "del")+"warp"
		rest=" ".join(w.slice(2))
	match a:
		"setwarp","addwarp","sethome": return save(rest)
		"warp","home","goto": return go(rest) if rest!="" else ("Your warps:  "+", ".join(list.keys()) if list.size() else "No warps yet   •   /set warp Jake")
		"delwarp","deletewarp","removewarp": return forget(rest)
		"warps":
			town.menus.open.call_deferred("warps",false)
			return ""
		"time":
			var at={"day":12.,"noon":12.,"morning":8.,"sunrise":6.8,"dawn":6.3,"afternoon":15.,"evening":18.,"sunset":17.4,"dusk":18.2,"night":22.,"midnight":0.}
			var x=rest.to_lower().trim_prefix("set ").strip_edges()
			if at.has(x): time(at[x])
			elif x.get_slice(":",0).is_valid_int(): time(fposmod(float(x.get_slice(":",0))+(float(x.get_slice(":",1))/60. if ":" in x else 0.),24.))
			else: return "Try  /time day  or  /time 21:30"
			return "Time   •   "+words(town.hour)
		"day","night": return run("time "+a)
		"weather":
			var x=rest.capitalize()
			if x=="Sunny" or x=="Sun": x="Clear"
			if x=="Snowy": x="Snow"
			if x=="Rainy": x="Rain"
			if x!="Auto" and not town.life.SKIES.has(x): return "Weather can be "+", ".join(town.life.SKIES.keys())+" or Auto"
			town.life.choose(x)
			return "Weather   •   "+x
		"season":
			var x=rest.capitalize()
			if x=="Fall": x="Autumn"
			var i=town.life.SEASONS.find(x)
			if i<0 and x!="Auto": return "Seasons are "+", ".join(town.life.SEASONS)+" or Auto"
			town.life.season_pick=i
			town.save_game()
			return "Season   •   "+x
		"fly":
			if town.ride<0 and not town.flying.on: town.flying.take_off.call_deferred()
			return ""
		"help","?": return "Commands:  "+"   ".join(HELP.map(func(h): return h[0].strip_edges()))
	return "No such command:  /"+a+"   •   /help lists them"
func time(h):
	town.hour=h
	town.own_clock=true
	town.save_game()
func words(h): return "%d:%02d %s"%[12 if int(h)%12==0 else int(h)%12,int(fmod(h,1.)*60.),"am" if h<12. else "pm"]
func open_line():
	typed="/"
	town.menus.open("command",false)
func offers():
	var out=[]
	for h in HELP:
		if h[0].begins_with(typed.to_lower()) or typed.to_lower().begins_with(h[0]) and h[0].ends_with(" "): out.append(h)
	var t=typed.to_lower()
	for head in ["/warp ","/delete warp "]:
		if t.begins_with(head):
			out=[]
			for k in list: if k.to_lower().begins_with(t.trim_prefix(head)): out.append([head+k,str(list[k][4])])
	return out.slice(0,8)
func line_box(i): return Rect2(290,560-i*38,700,34)
func enter():
	var t=typed
	town.close()
	if t.strip_edges() in ["","/"]: return
	before.erase(t)
	before.append(t)
	var said=run(t)
	if said!="": town.note(said)
func line_input(e,code,what):
	if e is InputEventKey and e.pressed:
		if code in [KEY_ENTER,KEY_KP_ENTER]: enter()
		elif e.keycode==KEY_BACKSPACE:
			typed=typed.left(-1)
			if typed=="": town.close()
		elif code==KEY_TAB:
			var o=offers()
			if o.size(): typed=o[0][0]
		elif code==KEY_UP and before.size(): typed=before[posmod(before.find(typed)-1 if typed in before else before.size()-1,before.size())]
		elif e.unicode>31 and typed.length()<60: typed+=char(e.unicode)
	elif what=="tap":
		var o=offers()
		for i in o.size():
			if town.menus.over(line_box(i)):
				typed=o[i][0]
				if not typed.ends_with(" "): enter()
func line_draw():
	var m=town.menus
	var o=offers()
	for i in o.size():
		var r=line_box(i)
		town.box(r.position.x,r.position.y,r.size.x,r.size.y,"2c363eee" if m.over(r) else "10161be0",8)
		m.text(r.position.x+16,r.position.y+23,o[i][0],16,m.TEXT,m.heavy)
		m.text(r.end.x-16,r.position.y+22,o[i][1],14,m.MUTED,null,true)
	m.glass(Rect2(290,604,700,46),true)
	m.text(308,634,typed+("|" if fmod(Time.get_ticks_msec()/1000.,1.)<.5 else ""),20,m.TEXT,m.heavy)
	m.foot([["Enter","Do it"],["Tab","Fill in"],["↑","Last one"],["Esc","Close"]])
# ---- The Warps page
const SHOWN=8
func row(i): return Rect2(42,214+i*52,1196,46)
func input(e,code,what):
	var m=town.menus
	if naming and e is InputEventKey and e.pressed:
		if code in [KEY_ENTER,KEY_KP_ENTER]: keep()
		elif code==KEY_ESCAPE: naming=false
		elif e.keycode==KEY_BACKSPACE: draft=draft.left(-1)
		elif e.unicode>31 and draft.length()<24: draft+=char(e.unicode)
		return
	if what in ["flip_back","flip_on"]: first=clampi(first+(1 if what=="flip_on" else -1),0,maxi(0,list.size()-SHOWN))
	if what!="tap": return
	naming=m.over(Rect2(42,136,520,48))
	if m.over(Rect2(574,136,200,48)): keep()
	var keys=list.keys()
	for i in mini(SHOWN,keys.size()-first):
		var r=row(i)
		var k=keys[first+i]
		if m.over(Rect2(r.end.x-116,r.position.y+6,104,34)):
			m.say(forget(k))
			first=clampi(first,0,maxi(0,list.size()-SHOWN))
			return
		if m.over(r):
			town.note(go(k))
			return
func keep():
	var name1=draft if draft.strip_edges()!="" else "Spot %d"%(list.size()+1)
	town.menus.say(save(name1))
	draft=""
	naming=false
func draw():
	var m=town.menus
	m.veil(.72)
	m.head("Warps","Name the spot where you stand, and come back to it whenever you like")
	m.glass(Rect2(42,136,520,48),naming or m.over(Rect2(42,136,520,48)))
	m.text(60,166,draft+("|" if naming and fmod(Time.get_ticks_msec()/1000.,1.)<.5 else "") if naming or draft!="" else "Name for this spot",19,m.TEXT if naming or draft!="" else m.MUTED)
	m.button(Rect2(574,136,200,48),"Save this spot",true)
	m.text(1238,166,"Quicker in the street:   /set warp Jake   then   /warp Jake",14,m.MUTED,null,true)
	var keys=list.keys()
	if keys.is_empty(): m.text(42,250,"No warps yet. Stand somewhere you like, type a name above and press Enter.",17,"c3ccd0")
	for i in mini(SHOWN,keys.size()-first):
		var r=row(i)
		var k=keys[first+i]
		var hot=m.over(r)
		m.glass(r,hot)
		m.icon("warps",r.position+Vector2(28,23),9.,m.LIME)
		m.text(r.position.x+56,r.position.y+30,k,19,m.TEXT,m.heavy)
		m.text(r.position.x+420,r.position.y+29,str(list[k][4]),15,m.MUTED)
		m.button(Rect2(r.end.x-116,r.position.y+6,104,34),"Forget")
		if hot: m.text(r.end.x-140,r.position.y+29,"Go there",15,m.LIME,m.heavy,true)
	if keys.size()>SHOWN: m.text(1238,652,"%d – %d of %d   •   Wheel for more"%[first+1,mini(first+SHOWN,keys.size()),keys.size()],14,m.MUTED,null,true)
	m.foot([["Esc","Back"],["Click","Go there"],["/","Type a command in the street"]])
