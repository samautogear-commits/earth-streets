extends Node3D
# Playing together. The game joins the shared world by itself: first a server on this PC, then the address
# the owner's server has posted on GitHub. Without a server the game simply carries on alone.
const Server=preload("res://server.gd")
const Avatar=preload("res://avatar.gd")
const Flying=preload("res://flying.gd")
const LOOKUP="https://raw.githubusercontent.com/samautogear-commits/earth-streets/server/address.json"
const SETTINGS="user://online.cfg"
const COLOURS=["4fc3f7","ffb74d","ba68c8","81c784","f06292","ffd54f","4db6ac","9575cd"]
var town
var ws
var state="off"
var why=""
var me=0
var others={}
var on=true
var pvp=true
var name1=""
var settings=SETTINGS
var fixed=""
var auto=false
var address=""
var stage=0
var wait=0.
var tries=0
var trying=0.
var asking
var send_in=0.
var cars_in=0.
var cars_said=""
var look_said={}
var dug_now={}
var known={}
var held=[]
var quiet=false
var booming=false
var shot_frame=-1
var met=false
var hp=100.
var hurt_at=-99.
var down=0.
var bumped=0.
var typing=false
var draft=""
# Stands in for the game when somebody else's flying pose is worked out.
class Stand:
	var pos=Vector3.ZERO
	var yaw=0.
	var elapsed=0.
	var People
class Other:
	var id=0
	var name1=""
	var look={}
	var avatar
	var body
	var tag
	var gun=-1
	var gun_node
	var fly
	var stand=Stand.new()
	var s=[]
	var age=0.
	var pos=Vector3.ZERO
	var turn=Quaternion.IDENTITY
	var yaw=0.
	var pitch=0.
	var phase=0.
	var swing=0.
	var anchor=Vector2i(-1,-1)
	var cars={}
	var engine
	var tone=""
	var placed=false
func setup(owner1):
	town=owner1
	process_mode=Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--join="): fixed=a.get_slice("=",1)
		if a.begins_with("--online-settings="): settings="user://"+a.get_slice("=",1).validate_filename()
	auto=not town.checking and (fixed!="" or town.get_tree().current_scene==town)
	var c=ConfigFile.new()
	if c.load(settings)==OK:
		on=bool(c.get_value("online","on",true))
		pvp=bool(c.get_value("online","pvp",true))
		name1=Server.clean_name(c.get_value("online","name",""))
	if name1=="" or name1=="Player":
		name1="Player %d"%randi_range(100,999)
		keep()
func keep():
	if town.checking: return
	var c=ConfigFile.new()
	c.set_value("online","on",on)
	c.set_value("online","pvp",pvp)
	c.set_value("online","name",name1)
	c.save(settings)
# --- places: tile numbers with fractions mean the same spot in everybody's game
func wire(p): return [town.anchor.x+float(p.x)/town.side,town.anchor.y+float(p.z)/town.side,float(p.y)]
func here(u,v,y): return Vector3((u-town.anchor.x)*town.side,y,(v-town.anchor.y)*town.side)
func away(u,v): return Vector2((u-town.anchor.x)*town.side-town.pos.x,(v-town.anchor.y)*town.side-town.pos.z).length()
func linked(): return state=="on"
func send(m): if ws!=null and ws.get_ready_state()==WebSocketPeer.STATE_OPEN: ws.send(var_to_bytes(m))
# --- getting connected, and staying connected
func connect_to(url):
	address=url
	ws=WebSocketPeer.new()
	ws.inbound_buffer_size=1<<23
	ws.outbound_buffer_size=1<<21
	ws.max_queued_packets=8192
	trying=0.
	state="trying"
	if ws.connect_to_url(url)!=OK: lost("")
func lost(reason):
	var was=state=="on"
	if ws!=null: ws.close()
	ws=null
	state="off"
	if reason!="": why=reason
	for id in others.keys(): drop(id)
	if was:
		stage=0
		tries=0
		wait=1.5
		town.note("Connection lost   •   Joining again by itself")
	elif stage==0 and fixed=="":
		stage=1
		wait=0.
	else:
		stage=0
		tries+=1
		wait=minf(45.,6.*tries)
func look_up():
	# Asks GitHub where the server is today.
	if is_instance_valid(asking): return
	state="asking"
	asking=HTTPRequest.new()
	add_child(asking)
	asking.timeout=10
	asking.request_completed.connect(func(result,status,_h,b):
		asking.queue_free()
		asking=null
		if state!="asking": return
		var d=JSON.parse_string(b.get_string_from_utf8()) if result==0 and status==200 and b.size()<2000 else null
		var url=str(d.get("url","")) if d is Dictionary else ""
		if trusted(url): connect_to(url)
		else: lost("The server is not online right now"))
	if asking.request(LOOKUP+"?t=%d"%int(Time.get_unix_time_from_system()/60.),PackedStringArray(["User-Agent: EarthStreets"]))!=OK:
		asking.queue_free()
		asking=null
		lost("No internet connection")
static func trusted(url):
	# Only an encrypted tunnel address is ever used.
	var r=RegEx.create_from_string("^wss://[a-z0-9-]+\\.trycloudflare\\.com/?$")
	return r.search(url)!=null
func switch(to):
	on=to
	keep()
	if on:
		stage=0
		tries=0
		wait=0.
	else:
		lost("")
		state="off"
		why=""
func words():
	if not on: return "Off   •   You are playing alone"
	if state=="on": return "Online   •   %d playing"%(others.size()+1)
	if state in ["trying","asking"]: return "Looking for the server"
	return why if why!="" else "Looking for the server"
func _process(dt):
	if town==null or town.shutting_down: return
	if auto and on: link(dt)
	if state=="on":
		tell(dt)
		for o in others.values(): move(o,dt)
		body_check(dt)
	hp=minf(100.,hp+dt*9.) if town.elapsed-hurt_at>4. else hp
	if down>0.:
		down-=dt
		if down<=0.: hp=100.
func link(dt):
	if ws==null:
		if state=="asking": return
		wait-=dt
		if wait>0. or not town.worlds_ready or town.chunks.is_empty(): return
		if fixed!="": connect_to(fixed)
		elif stage==0: connect_to("ws://127.0.0.1:%d"%Server.PORT)
		else: look_up()
		return
	ws.poll()
	var st=ws.get_ready_state()
	if state=="trying":
		trying+=dt
		if st==WebSocketPeer.STATE_OPEN:
			state="hello"
			look_said=town.avatar.look.duplicate()
			send(["hi",Server.PROTO,name1,look_said])
		elif st==WebSocketPeer.STATE_CLOSED or trying>(4. if stage==0 and fixed=="" else 14.):
			lost("The server is not online right now")
			return
	if ws==null: return
	while ws!=null and ws.get_available_packet_count()>0:
		var m=bytes_to_var(ws.get_packet())
		if m is Array and m.size()>0: heard(m)
	if ws!=null and ws.get_ready_state()==WebSocketPeer.STATE_CLOSED: lost(why if state!="on" else "")
# --- what the server says
func heard(m):
	match m[0]:
		"yes": welcome(m)
		"old": why="Your version is different from the server's   •   Press Esc and update"
		"full": why="The server is full"
		"in":
			meet(m[1],m[2],m[3])
			town.note(m[2]+" joined")
		"out":
			if others.has(m[1]): town.note(others[m[1]].name1+" left")
			drop(m[1])
		"s":
			for q in m[1]:
				if others.has(q[0]):
					others[q[0]].s=q[1]
					others[q[0]].age=0.
		"c": if others.has(m[1]): garage(others[m[1]],m[2])
		"look":
			if others.has(m[1]):
				others[m[1]].look=m[2]
				dress(others[m[1]])
		"name":
			if others.has(m[1]):
				others[m[1]].name1=m[2]
				others[m[1]].tag.text=m[2]
		"t": clock(m[1],m[2])
		"d": dug_there(m[1])
		"b+": built_there(m[1])
		"b-": taken_there(m[1])
		"fx": if others.has(m[1]): effect(others[m[1]],m[2])
		"hit": if others.has(m[1]): struck_me(others[m[1]],m)
func welcome(m):
	state="on"
	why=""
	tries=0
	me=m[1]
	clock(m[2],m[3])
	backup()
	for q in m[4]:
		meet(q[0],q[1],q[2])
		others[q[0]].s=q[3]
		garage(others[q[0]],q[4])
	# Put both worlds together: what the others built, and what was built here before.
	for k in m[6]: known[k]=false
	var mine1=[]
	var list=town.outside_objects if town.room!=null else town.builds
	for b in list.duplicate():
		var r=record(b)
		var k=Server.spot_key(r)
		if known.get(k,true)==false: remove(k)
		else: mine1.append(r)
	for b in m[5]: built_there(b)
	for i in range(0,mine1.size(),1000): send(["mine",mine1.slice(i,i+1000)])
	var part={}
	var n=0
	var total=0
	for t in town.mine.regions:
		var all=town.mine.regions[t]
		if not all is PackedVector3Array: continue
		for i in range(0,all.size(),2000):
			if total>60000: break
			part[t]=all.slice(i,i+2000)
			n+=part[t].size()
			total+=part[t].size()
			if n>=2000 or part.size()>=20:
				send(["d",part])
				part={}
				n=0
	if n: send(["d",part])
	cars_said=""
	if others.size():
		var first1=others.values()[0]
		town.note("You are playing with "+(first1.name1 if others.size()==1 else "%d others"%others.size()))
		# Arriving: straight to where the others are.
		if not met and first1.s.size(): visit(first1)
	else: town.note("Online   •   Anyone who starts the game joins you here")
	met=true
func backup():
	# One copy of the game as it was before it was first shared.
	var from=ProjectSettings.globalize_path(town.savefile)
	var to=from.get_basename()+" before multiplayer.save"
	if FileAccess.file_exists(town.savefile) and not FileAccess.file_exists(to): DirAccess.copy_absolute(from,to)
func clock(hour,weather):
	if not town.life.live:
		town.hour=hour
		if town.life.mode=="Auto":
			town.life.weather=weather
			town.life.change_at=60.
# --- other players
func meet(id,called,look):
	if others.has(id) or id==me: return
	var o=Other.new()
	o.id=id
	o.name1=called
	o.look=look
	o.stand.People=town.People
	o.body=Node3D.new()
	add_child(o.body)
	o.avatar=Avatar.new()
	o.avatar.setup(town)
	o.fly=Flying.new()
	o.fly.setup(o.stand)
	dress(o)
	o.tag=Label3D.new()
	add_child(o.tag)
	o.tag.text=called
	o.tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	o.tag.no_depth_test=true
	o.tag.fixed_size=true
	o.tag.pixel_size=.0015
	o.tag.font_size=34
	o.tag.outline_size=10
	o.tag.modulate=Color(COLOURS[id%COLOURS.size()]).lightened(.25)
	o.tag.outline_modulate=Color(0,0,0,.75)
	o.engine=AudioStreamPlayer3D.new()
	add_child(o.engine)
	o.engine.bus="Effects"
	o.engine.unit_size=9.
	o.engine.max_distance=260.
	o.body.visible=false
	o.tag.visible=false
	others[id]=o
func dress(o):
	for page in Avatar.PAGES:
		for row in page[1]: o.avatar.look[row[0]]=clampi(int(o.look.get(row[0],Avatar.PLAIN[row[0]])),0,row[2].size()-1)
	# The girth and cape hooks hang on the body, so it is built from nothing each time.
	for c in o.body.get_children(): if c!=o.gun_node: c.name="old"
	var gun=o.gun_node
	if gun!=null: o.body.remove_child(gun)
	o.avatar.fill(o.body)
	if gun!=null: o.body.add_child(gun)
func drop(id):
	if not others.has(id): return
	var o=others[id]
	for k in o.cars: o.cars[k].n.queue_free()
	o.engine.stop()
	for n in [o.body,o.tag,o.engine]: n.queue_free()
	others.erase(id)
func garage(o,list):
	# The vehicles somebody has near them, the one they drive included.
	var stay={}
	for c in list:
		var k=c[0]
		stay[k]=true
		if o.cars.has(k) and o.cars[k].model!=str(c[1]):
			o.cars[k].n.queue_free()
			o.cars.erase(k)
		if not o.cars.has(k):
			var n=make(c[1],o)
			if n==null: continue
			o.cars[k]={"n":n,"model":str(c[1]),"scale":n.scale}
		var e=o.cars[k]
		e.at=[c[2],c[3],c[4]]
		e.turn=c[5]
		e.flags=c[6]
		var burnt=c[6]&1!=0
		if burnt!=e.n.get_meta("burnt",false):
			e.n.set_meta("burnt",burnt)
			town.action1.paint(e.n)
	for k in o.cars.keys():
		if not stay.has(k):
			o.cars[k].n.queue_free()
			o.cars.erase(k)
func make(model,o):
	var count=town.cars.size()
	var n=null
	if model is int:
		if model==-7 or (model>=0 and model<town.fleet.size()): n=town.customize(model,Vector3(0,-800,0),0.)
	else:
		var kind=model[2]
		if model[1].is_valid_html_color() and (model[0]!=0 or kind=="" or town.Rigs.has(kind) or town.Autos.Shapes.NAMED.has(kind) or town.Autos.Shapes.BASE.has(kind)):
			n=town.vehicle(Vector3(0,-800,0),model[0],model[1],0.,false,kind)
	if n==null or town.cars.size()!=count+1: return null
	# It belongs to its driver, so it stays out of the list of this player's own vehicles.
	n.set_meta("rotor",town.rotors.pop_back())
	n.set_meta("kind_of",town.types.pop_back())
	town.cars.pop_back()
	n.set_meta("remote",o.id)
	return n
func move(o,dt):
	if o.s.size()!=14: return
	var s=o.s
	o.age+=dt
	var far=away(s[0],s[1])
	var near1=far<1500.
	var goal=here(s[0],s[1],s[2])+s[12]*minf(o.age,.25)
	if not o.placed or o.anchor!=town.anchor or o.pos.distance_to(goal)>60.:
		o.placed=true
		o.anchor=town.anchor
		o.pos=goal
		o.yaw=s[3]
		o.turn=s[7]
	var ease1=1.-exp(-dt*13.)
	o.pos=o.pos.lerp(goal,ease1)
	o.yaw=lerp_angle(o.yaw,s[3],ease1)
	o.pitch=lerpf(o.pitch,s[4],ease1)
	o.turn=o.turn.normalized().slerp(s[7].normalized(),ease1)
	var mode1=int(s[5])
	var outside=town.room==null
	for k in o.cars:
		var e=o.cars[k]
		var n=e.n
		if mode1==1 and k==s[6]:
			n.visible=near1 and outside
			n.position=o.pos
			n.basis=Basis(o.turn).scaled_local(e.scale)
			roll(n,s,dt,o)
		else:
			n.position=here(e.at[0],e.at[1],e.at[2])
			n.basis=Basis(e.turn.normalized()).scaled_local(e.scale)
			# Both games may have a car waiting at the same kerb: one is enough.
			n.visible=outside and away(e.at[0],e.at[1])<900. and not town.cars.any(func(q): return q.position.distance_squared_to(n.position)<6.)
	var show1=near1 and outside and mode1!=4
	var P=town.People
	var b=o.body
	var size=[.92,.96,1.,1.045,1.09][clampi(int(o.look.get("tall",2)),0,4)]
	b.visible=show1
	var flags=int(s[10])
	if show1:
		if mode1==1:
			b.visible=o.cars.has(s[6]) and seat(o,o.cars[s[6]].n,size)
		elif flags&1:
			# Knocked down
			b.basis=(Basis(Vector3.UP,o.yaw)*Basis(Vector3.RIGHT,PI*.5)).scaled_local(Vector3.ONE*size)
			b.position=o.pos+Vector3.UP*.16
			P.gait(b,0.,0.)
		elif mode1==2:
			o.stand.pos=o.pos
			o.stand.yaw=o.yaw
			o.stand.elapsed=town.elapsed if town.page=="" else Time.get_ticks_msec()/1000.
			o.fly.v=s[12]
			o.fly.pose(b,dt)
		else:
			b.position=o.pos
			b.basis=Basis(Vector3.UP,o.yaw+(1.1 if mode1==3 else 0.)).scaled_local(Vector3.ONE*size)
			if mode1==3: P.surf(b)
			elif mode1==5: P.dive(b,flags&2!=0,Time.get_ticks_msec()/1000.)
			else:
				var fast=Vector2(s[12].x,s[12].z).length()
				o.phase=fmod(o.phase+dt*(13. if fast>6. else 9.),TAU*50.)
				o.swing=lerpf(o.swing,(.72 if fast>6. else .5) if fast>.5 else 0.,1.-exp(-dt*10.))
				P.gait(b,o.phase,o.swing)
		if is_instance_valid(o.avatar.cape): o.avatar.cape.set_instance_shader_parameter("wind",clampf(.06+s[12].length()*.02,0.,1.))
	arm(o,s,show1 and mode1==0 and flags&1==0)
	o.tag.visible=near1 and outside and mode1!=4 and town.page=="" and not town.hidden_ui
	o.tag.position=o.pos+Vector3.UP*(2.15 if mode1!=1 else 2.7)
	hum(o,s,mode1,show1)
func seat(o,n,size):
	# At the wheel or astride a bike, like the player's own character.
	var i=n.get_meta("catalog",-1)
	var eye=n.get_meta("eye") if n.has_meta("eye") else null
	var bike=i>=0 and town.fleet[i][1] in ["bike","scooter","touring","quad"]
	if n.has_meta("plane") or n.has_meta("shell") or (eye==null and not bike): return false
	var b=n.basis.orthonormalized()
	var hip=n.get_meta("hip",Vector3(0,1.165,.10)) if bike else Vector3(eye.x,eye.y-.70*size,eye.z+.10)
	o.body.position=n.position+b*(hip*n.scale.y-Vector3(0,.905*size,0))
	o.body.basis=b.scaled_local(Vector3.ONE*size)
	town.People.seat(o.body,bike)
	if is_instance_valid(o.avatar.cape): o.avatar.cape.visible=bike
	return true
func roll(n,s,dt,o):
	if n.has_meta("wheels"):
		for w in n.get_meta("wheels"):
			w[1].rotation.x=fposmod(w[1].rotation.x-s[8]*dt/w[2],TAU)
			if w[3]==0: w[0].rotation.y=lerp_angle(w[0].rotation.y,s[13],1.-exp(-dt*14.))
	var k=n.get_meta("kind_of",0)
	if k==1:
		var r=n.get_meta("rotor")
		r.rotation.z+=dt*(7.+minf(1.,absf(s[8])*.02)*38.)
		for p in n.get_meta("props",[]): p.rotation.z=r.rotation.z
		for p in n.get_meta("discs",[]): p.visible=absf(s[8])>8.
	elif k==2: n.get_meta("rotor").rotation.y+=dt*30.
	var flags=int(s[10])
	if n.has_meta("vic"):
		var v=n.get_meta("vic")
		v.lights_on=flags&4!=0
		v.update(dt)
		var wail=flags&8!=0 and not town.muted
		if wail!=v.siren.playing:
			if wail: v.siren.play()
			else: v.siren.stop()
	elif k==0: town.lamp_set(n,town.beams_now(),1. if flags&16 else 0.,1. if s[8]<-.2 else 0.)
func hum(o,s,mode1,show1):
	var want=""
	if show1 and not town.muted and mode1==1 and o.cars.has(s[6]):
		var n=o.cars[s[6]].n
		want="eng_"+str(town.drv.info(n).engine) if n.get_meta("kind_of",0)==0 else "eng_ten"
	elif show1 and not town.muted and mode1==2 and s[12].length()>12.: want="flight"
	if want!=o.tone:
		o.tone=want
		o.engine.stop()
		var c=town.action1.clip(want) if want!="" else null
		if c!=null:
			c=c.duplicate()
			c.loop_mode=AudioStreamWAV.LOOP_FORWARD
			c.loop_end=roundi(c.get_length()*c.mix_rate)
			o.engine.stream=c
			o.engine.play()
	if want!="":
		o.engine.position=o.pos
		o.engine.pitch_scale=clampf(.75+absf(s[8])*.022,.6,2.2) if mode1==1 else .9
		o.engine.volume_db=-7.
func arm(o,s,use):
	var g=int(s[9]) if use else -1
	if g!=o.gun:
		o.gun=g
		if o.gun_node!=null:
			o.gun_node.queue_free()
			o.gun_node=null
		if g>=0:
			var a=town.arms
			var was=[a.muzzle,a.port]
			o.gun_node=Node3D.new()
			o.body.add_child(o.gun_node)
			a.body_for(o.gun_node,g)
			a.muzzle=was[0]
			a.port=was[1]
	if o.gun_node!=null:
		# Both hands up, looking where they look
		var tilt=clampf(o.pitch,-1.1,1.1)
		o.gun_node.position=Vector3(.10,1.40+sin(tilt)*.42,-.10-cos(tilt)*.40)
		o.gun_node.rotation=Vector3(tilt,0,0)
		var rig=o.body.get_meta("rig")
		var P=town.People
		P.turn(rig,11,Vector3(1.18+tilt,0,-.10))
		P.turn(rig,12,Vector3(.32,0,-.10))
		P.turn(rig,5,Vector3(1.22+tilt,0,.46))
		P.turn(rig,6,Vector3(.42,0,.42))
# --- telling the others
func tell(dt):
	send_in-=dt
	if send_in<=0.:
		send_in=1./18.
		send(["s",my_state()])
		if dug_now.size():
			send(["d",dug_now])
			dug_now={}
		if town.avatar.look!=look_said and town.page=="":
			look_said=town.avatar.look.duplicate()
			send(["look",look_said])
		for q in held.duplicate():
			if town.room!=null: break
			held.erase(q)
			if q[0]: built_there(q[1])
			else: taken_there(q[1])
	cars_in-=dt
	if cars_in<=0.:
		cars_in=.7
		var list=my_cars()
		var said=str(list)
		if said!=cars_said:
			cars_said=said
			send(["c",list])
var last_pos=Vector3.ZERO
var last_time=0
var last_anchor=Vector2i.ZERO
var pace=Vector3.ZERO
func my_state():
	var t=town
	var out=t.room!=null
	var p=t.outside_pos if out else (t.cars[t.ride].position if t.ride>=0 else t.pos)
	var now=Time.get_ticks_usec()
	var gap=(now-last_time)*.000001
	pace=(p-last_pos)/gap if gap>.001 and gap<1. and last_anchor==t.anchor and p.distance_to(last_pos)<60. else Vector3.ZERO
	last_pos=p
	last_time=now
	last_anchor=t.anchor
	var mode1=0
	if out or t.aboard!=null or t.play.drone or t.pending_landing: mode1=4
	elif t.ride>=0: mode1=1
	elif t.play.chute>0: mode1=5
	elif t.flying.on: mode1=2
	elif t.skateboard: mode1=3
	var flags=0
	if down>0.: flags|=1
	if t.play.chute>1: flags|=2
	var vic=t.my_vic()
	if vic!=null: flags|=(4 if vic.lights_on else 0)|(8 if vic.siren_on else 0)
	if t.lamp_brake>.5: flags|=16
	var q=t.cars[t.ride].basis.orthonormalized().get_rotation_quaternion() if t.ride>=0 else Quaternion.IDENTITY
	var w=wire(p)
	return [w[0],w[1],w[2],float(t.yaw),float(t.pitch),mode1,int(t.ride),q,float(t.speed),int(t.gun) if t.ride<0 else -1,flags,t.anchor,pace.limit_length(880.),float(t.drv.steer) if t.ride>=0 and t.types[t.ride]==0 else 0.]
func model_of(n,k):
	var i=n.get_meta("catalog",-1)
	if i!=-1 and not n.has_meta("bare"): return int(i)
	var made=n.get_meta("made",null)
	return made if made!=null else null
func my_cars():
	var t=town
	var list=[]
	for i in t.cars.size():
		var n=t.cars[i]
		var d=n.position.distance_squared_to(t.pos)
		if (i==t.ride or d<160000.) and n.visible: list.append([-1. if i==t.ride else d,i])
	list.sort_custom(func(a,b): return a[0]<b[0])
	var out=[]
	for q in list.slice(0,8):
		var n=t.cars[q[1]]
		var model=model_of(n,q[1])
		if model==null: continue
		# The one being driven is followed through the positions instead.
		var w=wire(n.position)
		if q[1]==t.ride: w=[snappedf(w[0],.05),snappedf(w[1],.05),snappedf(w[2],50.)]
		else: w=[snappedf(w[0],.00001),snappedf(w[1],.00001),snappedf(w[2],.02)]
		out.append([q[1],model,w[0],w[1],w[2],n.basis.orthonormalized().get_rotation_quaternion() if q[1]!=t.ride else Quaternion.IDENTITY,1 if n.get_meta("burnt",false) else 0])
	return out
# --- digging and building
func dug(t,p):
	if state!="on" or quiet: return
	if not dug_now.has(t): dug_now[t]=PackedVector3Array()
	dug_now[t].append(p)
func dug_there(d):
	for t in d: town.mine.dug_by_others(t,d[t])
func record(b):
	var n=b[0]
	if maxf(absf(n.position.x),absf(n.position.z))<town.side*6 or not n.has_meta("spot"): n.set_meta("spot",wire(n.position))
	var w=n.get_meta("spot")
	return [w[0],w[1],float(n.position.y),int(b[1])]
func built(b): if state=="on" and town.room==null: send(["b+",record(b)])
func unbuilt(b): if state=="on" and town.room==null: send(["b-",record(b)])
func built_there(r):
	if town.room!=null:
		held.append([true,r])
		return
	if r[3]>=town.parts.size()+town.bag.size(): return
	var k=Server.spot_key(r)
	for b in town.builds: if Server.spot_key(record(b))==k: return
	town.build(here(r[0],r[1],r[2]),r[3])
	var n=town.builds.back()[0]
	n.set_meta("spot",[r[0],r[1],r[2]])
	n.set_meta("gps",[rad_to_deg(atan(sinh(PI*(1-r[1]/8192.)))),wrapf(r[0]/16384.*360-180,-180,180)])
func taken_there(r):
	if town.room!=null:
		held.append([false,r])
		return
	remove(Server.spot_key(r))
func remove(k):
	var list=town.outside_objects if town.room!=null else town.builds
	for i in range(list.size()-1,-1,-1):
		if Server.spot_key(record(list[i]))==k: list.pop_at(i)[0].queue_free()
# --- shots, blasts and knocks
func boom(at,power,_cause):
	if state=="on" and not quiet:
		var w=wire(at)
		send(["fx",["boom",w[0],w[1],w[2],clampf(power,.05,4.)]])
func shot(from,to):
	if state!="on" or shot_frame==Engine.get_process_frames(): return
	shot_frame=Engine.get_process_frames()
	send(["fx",["shot"]+wire(from)+wire(to)+[maxi(0,int(town.gun))]])
func horn(): if state=="on": send(["fx",["horn"]])
func effect(o,f):
	if town.room!=null or town.shutting_down: return
	var act=town.action1
	match f[0]:
		"horn":
			if town.muted or town.play.horn.stream==null: return
			var a=act.near_players[0]
			a.stop()
			a.stream=town.play.horn.stream
			a.position=o.pos
			a.volume_db=0.
			a.pitch_scale=1.
			a.play()
		"boom":
			if away(f[1],f[2])>900.: return
			quiet=true
			act.explode(here(f[1],f[2],f[3]),f[4])
			quiet=false
			var gap=here(f[1],f[2],f[3]).distance_to(town.pos+Vector3.UP)
			if gap<7.*sqrt(f[4]) and town.ride<0: harm(o,90.*(1.-gap/(8.*sqrt(f[4]))),(town.pos-here(f[1],f[2],f[3])).normalized())
		"shot":
			if away(f[1],f[2])>700.: return
			var a=here(f[1],f[2],f[3])
			var b=here(f[4],f[5],f[6])
			var dir=(b-a).normalized()
			act.play("gun%d"%int(f[7]/50),a,2.)
			act.puff(2,a,Vector3.ZERO,.35,.2,.05,Color(1.,.75,.4))
			if a.distance_to(b)>6.: act.puff(3,a+dir*2.,dir*320.,.010,0.,minf(.16,a.distance_to(b)/320.))
			if a.distance_to(b)<415.: act.impact(b,-dir,"stone",.6)
func target(from,dir,far):
	# The nearest other player on foot or in the air on this line: [who, distance], or null.
	var best=null
	if state!="on" or town.room!=null: return null
	for o in others.values():
		if not o.body.visible or o.s.size()!=14 or int(o.s[5])==1 or int(o.s[10])&1: continue
		var c=o.pos+Vector3.UP*.95
		var t=(c-from).dot(dir)
		if t<=0. or t>=far: continue
		var gap=from+dir*t-c
		if Vector2(gap.x,gap.z).length()<.36 and absf(gap.y)<.95:
			far=t
			best=[o,t]
	return best
func shot_player(o,amount,dir):
	send(["hit",o.id,"body",float(amount),dir,-1])
	for i in 5: town.action1.puff(4,o.pos+Vector3.UP*1.2,Vector3(randf_range(-1,1),randf_range(0,1.5),randf_range(-1,1))-dir,.05,.35,.4,Color(.35,.02,.02))
func hurt_car(n,amount,at,cause):
	# Damage to somebody else's vehicle is passed to its driver, whose game keeps count.
	if state!="on" or quiet or booming or cause=="crash" or not others.has(n.get_meta("remote",-1)): return
	var o=others[n.get_meta("remote")]
	for k in o.cars:
		if o.cars[k].n==n: send(["hit",o.id,"car",float(amount),(at-n.position).limit_length(1.),int(k)])
func speed_of(n):
	var o=others.get(n.get_meta("remote",-1))
	if o==null or o.s.size()!=14 or int(o.s[5])!=1 or not o.cars.has(o.s[6]) or o.cars[o.s[6]].n!=n: return Vector3.ZERO
	return o.s[12]
func vehicles(at,far):
	var out=[]
	for o in others.values():
		for k in o.cars:
			var n=o.cars[k].n
			if n.visible and n.position.distance_squared_to(at)<far: out.append({"n":n,"kind":"remote"})
	return out
func struck_me(o,m):
	if not pvp: return
	if m[2]=="body": harm(o,m[3],m[4])
	elif m[5]>=0 and m[5]<town.cars.size():
		var n=town.cars[m[5]]
		if n.position.distance_to(o.pos)<700.: town.action1.hurt({"n":n,"kind":"mine" if m[5]==town.ride else "car","i":m[5]},m[3],n.position+m[4])
func harm(o,amount,dir):
	if not pvp or down>0. or amount<=0. or town.ride>=0 or town.room!=null: return
	hp-=amount
	hurt_at=town.elapsed
	town.hurt_flash=minf(1.,town.hurt_flash+.25+amount*.006)
	town.action1.play("hit",null,-8.,.7)
	if hp>0.: return
	hp=0.
	down=2.6
	if town.flying.on: town.flying.land()
	town.fling=Vector3(dir.x,0,dir.z).limit_length(1.)*6.
	town.vy=maxf(town.vy,3.5)
	town.note(o.name1+" took you down")
func body_check(dt):
	# Somebody else's car can knock this player over.
	bumped-=dt
	if bumped>0. or town.ride>=0 or town.room!=null or town.flying.on or town.page!="": return
	for o in others.values():
		if o.s.size()!=14 or int(o.s[5])!=1 or s_fast(o)<5. or not o.cars.has(o.s[6]): continue
		var n=o.cars[o.s[6]].n
		var h=town.action1.outline(n)
		var d=n.basis.orthonormalized().transposed()*(town.pos-n.position)
		if d.y>h.tall or d.y<-1.7 or absf(d.x)>h.wide+.4 or d.z<h.z0-.5 or d.z>h.z1+.5: continue
		bumped=1.2
		town.action1.play("crash",town.pos,-8.,.8)
		harm(o,s_fast(o)*7.,o.s[12].normalized())
		return
func s_fast(o): return o.s[12].length()
func sway(cam):
	# Lying on the ground for a moment
	if down<=0. or town.ride>=0: return
	var k=smoothstep(0.,.35,2.6-down)*smoothstep(0.,.5,down)
	if town.third: return
	cam.position.y-=1.25*k
	cam.rotation.z+=1.1*k
# --- going to somebody
func visit(o):
	if o.s.size()!=14:
		town.note(o.name1+" is still loading")
		return
	var s=o.s
	if town.room!=null: town.leave_room()
	if town.play.chute>0 or town.play.drone or town.aboard!=null:
		town.note("Land or get off first")
		return
	if town.ride>=0:
		town.travel(town.pos,town.yaw)
	if town.flying.on: town.flying.land()
	town.ride=-1
	town.look=0
	town.speed=0
	town.vy=0
	town.third=town.avatar.walk_third
	if town.anchor!=s[11]: town.rebase(s[11])
	var to=here(s[0],s[1],s[2])
	town.pos=to
	var ready1=town.load_local(town.tile_coord(to)) or town.chunks.has(town.tile_coord(to))
	town.know_land(9.)
	if ready1:
		var best=to
		for r in [2.4,4.,6.5,10.,15.]:
			for i in 8:
				var q=to+Vector3(cos(i*TAU/8.),0,sin(i*TAU/8.))*r
				q.y=town.support(Vector3(q.x,to.y+.5,q.z))
				if best==to and absf(q.y-to.y)<6. and not town.blocked(q): best=q
		if best==to: best.y=town.support(to)
		town.pos=best
		town.pending_landing=false
		town.map_notice=""
	else:
		town.arriving=true
		town.pending_landing=true
		town.map_notice="Loading the place where "+o.name1+" is"
	var d=to-town.pos
	if d.length()>.5: town.yaw=atan2(-d.x,-d.z)
	town.pitch=0
	town.stream_step(true)
	town.update_cam()
	met=true
# --- the Multiplayer page
func row_box(i): return Rect2(42,250+i*52,700,46)
func boxes(): return {"switch":Rect2(790,138,448,46),"pvp":Rect2(790,192,448,46),"name":Rect2(42,162,460,46)}
func input(e,code,what):
	var m=town.menus
	if typing:
		if e is InputEventKey and e.pressed:
			if code in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE]: done()
			elif code==KEY_BACKSPACE: draft=draft.left(-1)
			elif e.unicode>31 and draft.length()<16: draft+=char(e.unicode)
			return true
		if e is InputEventMouseButton and e.pressed: done()
		elif e is InputEventMouseButton or e is InputEventMouseMotion: return true
	if what!="tap": return false
	var b=boxes()
	if m.over(b.switch): switch(not on)
	elif m.over(b.pvp):
		pvp=not pvp
		keep()
	elif m.over(b.name):
		typing=true
		draft=name1
	else:
		var i=0
		for o in others.values().slice(0,7):
			if m.over(row_box(i)):
				town.close()
				visit(o)
				break
			i+=1
	return true
func done():
	typing=false
	name1=Server.clean_name(draft)
	keep()
	send(["name",name1])
func draw():
	var m=town.menus
	m.veil(.80)
	m.head("Multiplayer","Everyone who starts the game lands in the same world. There is nothing to type and no lobby to wait in.")
	var b=boxes()
	m.text(42,150,"YOUR NAME",12,m.LIME,m.spaced)
	town.box(b.name.position.x,b.name.position.y,b.name.size.x,b.name.size.y,"3b474fee" if typing or m.over(b.name) else "262f36ee",6)
	m.text(60,192,(draft+("|" if fmod(Time.get_ticks_msec()/1000.,1.)<.5 else "")) if typing else name1,20,m.TEXT,m.heavy)
	if not typing: m.text(486,191,"Click to change",13,m.MUTED,null,true)
	m.button(b.switch,"Multiplayer   •   "+("On" if on else "Off"),on)
	m.button(b.pvp,"Players can hurt each other   •   "+("On" if pvp else "Off"),false)
	m.text(42,236,"PLAYING NOW" if state=="on" else words().to_upper(),12,m.LIME,m.spaced)
	if state=="on" and others.is_empty(): m.text(42,278,"You are online. Anyone who starts the game appears here.",17,"c3ccd0")
	var i=0
	for o in others.values().slice(0,7):
		var r=row_box(i)
		town.box(r.position.x,r.position.y,r.size.x,r.size.y,"3b474fee" if m.over(r) else "262f36ee",6)
		town.box(r.position.x,r.position.y+8,4,r.size.y-16,COLOURS[o.id%COLOURS.size()],1)
		m.text(r.position.x+20,r.position.y+30,o.name1,19,m.TEXT,m.heavy)
		m.text(r.end.x-18,r.position.y+30,"Go there   •   "+gap_words(o),15,m.MUTED,null,true)
		i+=1
	m.text(790,278,"What you share",17,m.TEXT,m.heavy)
	var y=306
	for t in ["Players, their vehicles, guns, crashes and flying","Everything dug and built, kept on the server","Time of day and weather"]:
		m.text(790,y,"•  "+t,15,"c3ccd0")
		y+=25
	m.text(790,y+16,"Traffic and people on foot are different for each player.",15,m.MUTED)
	m.foot([["Esc","Back"],["Click","Choose"]])
func gap_words(o):
	if o.s.size()!=14: return "loading"
	var d=away(o.s[0],o.s[1])
	return "%d m"%int(d) if d<1000. else "%d km"%int(d/1000.)
func hud():
	if state!="on": return
	town.play.text(1258,82,"Online   •   %d playing"%(others.size()+1),14,"8fe3a8",true)
	if hp<99.5:
		town.box(540,640,200,8,"0b1014c0",3)
		town.box(540,640,maxf(4.,200.*hp/100.),8,"e5484d",3)
