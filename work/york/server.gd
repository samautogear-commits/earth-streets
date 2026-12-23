extends Node
# The shared world. Start the game with  --headless -- --server  and it runs this instead of the town.
# It passes on where everyone is, and remembers what has been dug and built. It only listens to this PC itself:
# players from outside arrive through a tunnel, so no door is opened in the router or the firewall.
# Everything that comes in is checked before it is used or passed on.
const PORT=47620
const PROTO=1
const MOST=16
const DIGS=200000
const BUILDS=8000
const FILE="user://server-world.bin"
const WEATHER=["Fair","Clear","Fair","Cloudy","Fair","Rain","Clear","Storm","Fog"]
var tcp=TCPServer.new()
var port=PORT
var peers={}
var next_id=1
# tile: {rounded place: place inside the tile}
var digs={}
var dig_count=0
var builds={}
var gone={}
var hour=8.5
var weather="Fair"
var weather_left=240.
var dirty=false
var save_in=20.
var tick=0.
var clock=0.
var path=FILE
class Guest:
	var ws=WebSocketPeer.new()
	var id=0
	var name1=""
	var look={}
	var state=[]
	var cars=[]
	var ready1=false
	var fresh=false
	var age=0.
	var quiet=0.
	var budget=200.
	var bytes=6000000.
func _ready():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="): port=clampi(int(a.get_slice("=",1)),1024,65535)
		if a.begins_with("--world="): path="user://"+a.get_slice("=",1).validate_filename()
	Engine.max_fps=60
	load_world()
	if tcp.listen(port,"127.0.0.1")!=OK:
		print("SERVER could not start: port ",port," is already in use")
		get_tree().quit(3)
		return
	print("SERVER ready on this PC, port ",port,", ",dig_count," dug, ",builds.size()," built")
func _process(dt):
	while tcp.is_connection_available():
		var s=tcp.take_connection()
		if peers.size()>=MOST*2:
			s.disconnect_from_host()
			continue
		var g=Guest.new()
		g.id=next_id
		next_id+=1
		s.set_no_delay(true)
		g.ws.inbound_buffer_size=1<<20
		g.ws.outbound_buffer_size=1<<23
		g.ws.max_queued_packets=4096
		g.ws.accept_stream(s)
		peers[g.id]=g
	for id in peers.keys():
		var g=peers[id]
		g.ws.poll()
		g.age+=dt
		g.quiet+=dt
		g.budget=minf(400.,g.budget+dt*150.)
		g.bytes=minf(6000000.,g.bytes+dt*200000.)
		var st=g.ws.get_ready_state()
		if st==WebSocketPeer.STATE_OPEN:
			while g.ws.get_available_packet_count()>0:
				var raw=g.ws.get_packet()
				g.budget-=1.
				g.bytes-=raw.size()
				if g.budget<0. or g.bytes<0.:
					g.ws.close(1008,"Too much at once")
					break
				g.quiet=0.
				if raw.size()<4: continue
				# Plain values only: bytes_to_var never makes objects.
				var m=bytes_to_var(raw)
				if m is Array and m.size()>0 and m[0] is String: heard(g,m)
		if st==WebSocketPeer.STATE_CLOSED or g.quiet>25. or (g.age>12. and not g.ready1):
			if st!=WebSocketPeer.STATE_CLOSED: g.ws.close()
			peers.erase(id)
			if g.ready1:
				print("SERVER left: ",g.id,"  now ",count())
				tell(["out",id])
	hour=fmod(hour+dt/130.,24.)
	weather_left-=dt
	if weather_left<0.:
		weather_left=randf_range(180.,360.)
		weather=WEATHER[randi()%WEATHER.size()]
	clock-=dt
	if clock<0.:
		clock=5.
		tell(["t",hour,weather])
	tick-=dt
	if tick<0.:
		tick=1./20.
		var all=[]
		for g in peers.values():
			if g.ready1 and g.fresh:
				all.append([g.id,g.state])
				g.fresh=false
		if all.size(): tell(["s",all])
	save_in-=dt
	if save_in<0.:
		save_in=20.
		if dirty: save_world()
func count():
	var n=0
	for g in peers.values(): if g.ready1: n+=1
	return n
func send(g,m): if g.ws.get_ready_state()==WebSocketPeer.STATE_OPEN: g.ws.send(var_to_bytes(m))
func tell(m,skip=-1):
	var raw=var_to_bytes(m)
	for g in peers.values():
		if g.ready1 and g.id!=skip and g.ws.get_ready_state()==WebSocketPeer.STATE_OPEN:
			# Somebody whose connection has choked misses a few positions rather than filling the memory.
			if m[0]=="s" and g.ws.get_current_outbound_buffered_amount()>200000: continue
			g.ws.send(raw)
# --- checks
static func num(v): return (v is float or v is int) and is_finite(float(v))
static func vec(v): return v is Vector3 and v.is_finite()
static func place(a,i):
	# A spot on Earth: tile numbers with fractions, and a height.
	return num(a[i]) and num(a[i+1]) and num(a[i+2]) and a[i]>=-1. and a[i]<=16385. and a[i+1]>=0. and a[i+1]<=16384. and absf(a[i+2])<20000.
static func clean_name(v):
	var out=""
	for ch in str(v).left(60):
		var c=ch.unicode_at(0)
		if (c>=48 and c<=57) or (c>=65 and c<=90) or (c>=97 and c<=122) or c in [32,45,46,95] or (c>=192 and c<=591): out+=ch
	out=out.strip_edges().left(16)
	return out if out!="" else "Player"
static func clean_look(v):
	var out={}
	if v is Dictionary:
		for k in v:
			if out.size()>=40: break
			if k is String and k.length()<16 and num(v[k]): out[k]=clampi(int(v[k]),0,60)
	return out
static func good_state(s):
	# [u,v,y, yaw,pitch, mode, car, turn, speed, gun, flags, anchor, velocity, steer]
	if not s is Array or s.size()!=14: return false
	if not place(s,0): return false
	for i in [3,4,5,6,8,9,10,13]: if not num(s[i]): return false
	return s[7] is Quaternion and s[7].is_finite() and absf(s[7].length()-1.)<.05 and s[11] is Vector2i and vec(s[12]) and s[12].length()<900. and absf(s[8])<900. and s[5]>=0 and s[5]<=5 and s[9]>=-1 and s[9]<500
static func good_car(c):
	# [number, model, u,v,y, turn, flags]
	if not c is Array or c.size()!=7 or not c[0] is int or not place(c,2) or not c[5] is Quaternion or not c[5].is_finite() or absf(c[5].length()-1.)>.05 or not c[6] is int: return false
	if c[1] is int: return c[1]>=-7 and c[1]<5000
	return c[1] is Array and c[1].size()==3 and c[1][0] is int and c[1][0]>=0 and c[1][0]<=2 and c[1][1] is String and c[1][1].length()<=9 and c[1][2] is String and c[1][2].length()<60
static func spot_key(b): return Vector3i(roundi(b[0]*4000.),roundi(b[2]*2.),roundi(b[1]*4000.))
static func good_build(b): return b is Array and b.size()==4 and place(b,0) and b[3] is int and b[3]>=0 and b[3]<4000
# --- what players say
func heard(g,m):
	if not g.ready1:
		if m[0]=="hi": welcome(g,m)
		return
	match m[0]:
		"s":
			if m.size()==2 and good_state(m[1]):
				g.state=m[1]
				g.fresh=true
		"c":
			if m.size()==2 and m[1] is Array and m[1].size()<=8 and m[1].all(good_car):
				g.cars=m[1]
				tell(["c",g.id,g.cars],g.id)
		"look":
			if m.size()==2:
				g.look=clean_look(m[1])
				tell(["look",g.id,g.look],g.id)
		"name":
			if m.size()==2:
				g.name1=clean_name(m[1])
				tell(["name",g.id,g.name1],g.id)
		"d":
			if m.size()==2 and m[1] is Dictionary and m[1].size()<=25:
				var fresh={}
				for t in m[1]:
					var got=dig(t,m[1][t])
					if got.size(): fresh[t]=got
				if fresh.size(): tell(["d",fresh],g.id)
		"b+":
			if m.size()==2 and good_build(m[1]) and add_build(m[1],true): tell(["b+",m[1]],g.id)
		"b-":
			if m.size()==2 and good_build(m[1]):
				var k=spot_key(m[1])
				if builds.erase(k):
					remember_gone(k)
					dirty=true
				tell(["b-",m[1]],g.id)
		"mine":
			# What this player had built before joining. Anything taken down since then stays down.
			if m.size()==2 and m[1] is Array and m[1].size()<=2000:
				for b in m[1]: if good_build(b) and add_build(b,false): tell(["b+",b],g.id)
		"fx":
			if m.size()==2 and good_fx(m[1]): tell(["fx",g.id,m[1]],g.id)
		"hit":
			# [who, what, how much, which way, which car]
			if m.size()==6 and m[1] is int and peers.has(m[1]) and m[1]!=g.id and m[2] in ["body","car"] and num(m[3]) and m[3]>0. and vec(m[4]) and m[5] is int:
				send(peers[m[1]],["hit",g.id,m[2],minf(m[3],1000.),m[4].limit_length(1.),m[5]])
static func good_fx(f):
	if not f is Array or f.size()==0 or not f[0] is String: return false
	match f[0]:
		"shot": return f.size()==8 and place(f,1) and place(f,4) and f[7] is int and f[7]>=0 and f[7]<500
		"boom": return f.size()==5 and place(f,1) and num(f[4]) and f[4]>0. and f[4]<=4.
		"horn": return f.size()==1
	return false
func welcome(g,m):
	# [hi, version of these messages, name, look]
	if m.size()!=4 or not m[1] is int or m[1]!=PROTO:
		send(g,["old",PROTO])
		# Hung up a second later, so the reason still arrives.
		g.age=maxf(g.age,11.)
		return
	if count()>=MOST:
		send(g,["full",MOST])
		# Hung up a second later, so the reason still arrives.
		g.age=maxf(g.age,11.)
		return
	g.name1=clean_name(m[2])
	g.look=clean_look(m[3])
	var here=[]
	for q in peers.values(): if q.ready1: here.append([q.id,q.name1,q.look,q.state,q.cars])
	send(g,["yes",g.id,hour,weather,here,builds.values(),gone.keys()])
	# The digging goes in pieces, so nobody waits on one huge message.
	var part={}
	var n=0
	for t in digs:
		var list=digs[t].values()
		for i in range(0,list.size(),4000):
			part[t]=PackedVector3Array(list.slice(i,i+4000))
			n+=part[t].size()
			if n>=4000:
				send(g,["d",part])
				part={}
				n=0
	if n>0: send(g,["d",part])
	g.ready1=true
	print("SERVER joined: ",g.id,"  now ",count())
	tell(["in",g.id,g.name1,g.look],g.id)
# --- the world
func dig(t,list):
	var fresh=PackedVector3Array()
	if not t is Vector2i or not list is PackedVector3Array or list.size()>4000 or t.x<0 or t.x>16384 or t.y<0 or t.y>16384: return fresh
	if not digs.has(t): digs[t]={}
	var here=digs[t]
	for p in list:
		if dig_count>=DIGS: break
		if not p.is_finite() or p.x< -2. or p.z< -2. or p.x>2700. or p.z>2700. or absf(p.y)>20000.: continue
		var k=Vector3i((p*2.).round())
		if here.has(k): continue
		here[k]=p
		dig_count+=1
		fresh.append(p)
	if here.is_empty(): digs.erase(t)
	if fresh.size(): dirty=true
	return fresh
func add_build(b,anew):
	var k=spot_key(b)
	if builds.has(k) or builds.size()>=BUILDS or (gone.has(k) and not anew): return false
	gone.erase(k)
	builds[k]=[float(b[0]),float(b[1]),float(b[2]),b[3]]
	dirty=true
	return true
func remember_gone(k):
	gone[k]=true
	while gone.size()>BUILDS: gone.erase(gone.keys()[0])
func save_world():
	dirty=false
	var out={}
	for t in digs: out[t]=PackedVector3Array(digs[t].values())
	var f=FileAccess.open(path+".new",FileAccess.WRITE)
	if f==null:
		print("SERVER could not save: ",FileAccess.get_open_error())
		dirty=true
		return
	f.store_var({"version":1,"digs":out,"builds":builds.values(),"gone":gone.keys(),"hour":hour})
	f.close()
	# The old file is only replaced once the new one is complete.
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".new"),ProjectSettings.globalize_path(path))!=OK: dirty=true
func load_world():
	if not FileAccess.file_exists(path): return
	var f=FileAccess.open(path,FileAccess.READ)
	var d=f.get_var() if f!=null else null
	if not d is Dictionary:
		# Unreadable: keep it aside instead of writing over it.
		if f!=null: f.close()
		DirAccess.rename_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(path+".damaged"))
		return
	for t in d.get("digs",{}):
		var list=d.digs[t]
		for i in range(0,list.size(),4000): dig(t,list.slice(i,i+4000))
	for b in d.get("builds",[]): if good_build(b): add_build(b,true)
	for k in d.get("gone",[]): if k is Vector3i: gone[k]=true
	hour=fmod(float(d.get("hour",8.5)),24.)
	dirty=false
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST or what==NOTIFICATION_PREDELETE:
		if dirty: save_world()
