extends SceneTree
# Rough treatment for the server: junk, lies, floods. It must stay up, pass nothing bad on, and remember the world.
const Server=preload("res://server.gd")
var url="ws://127.0.0.1:47712"
var bad=0
func ok(t,good,more=""):
	if not good: bad+=1
	print("PASS " if good else "FAIL ",t,"  ",more)
func _initialize(): run()
func open1(name1,hello=true):
	var w=WebSocketPeer.new()
	w.inbound_buffer_size=1<<23
	w.outbound_buffer_size=1<<22
	w.connect_to_url(url)
	var end=Time.get_ticks_msec()+6000
	while w.get_ready_state()==WebSocketPeer.STATE_CONNECTING and Time.get_ticks_msec()<end:
		w.poll()
		await process_frame
	if hello: say(w,["hi",Server.PROTO,name1,{"skin":2}])
	return w
func say(w,m): w.send(var_to_bytes(m))
func hear(ws,s):
	# Everything the listed connections receive during s seconds
	var got=[]
	for w in ws: got.append([])
	var end=Time.get_ticks_msec()+int(s*1000)
	while Time.get_ticks_msec()<end:
		for i in ws.size():
			ws[i].poll()
			while ws[i].get_available_packet_count(): got[i].append(bytes_to_var(ws[i].get_packet()))
		await process_frame
	return got
func kinds(list): return list.map(func(m): return m[0])
func state(u=4772.5,name1=0): return [u,6197.4,34.,0.,0.,name1,-1,Quaternion.IDENTITY,0.,-1,0,Vector2i(4772,6197),Vector3.ZERO,0.]
func run():
	var second="second" in OS.get_cmdline_user_args()
	var a=await open1("Ann")
	var b=await open1("<b>Bob</b>**xyz and much more than that")
	var got=await hear([a,b],1.)
	ok("both welcomed",got[0].size()>0 and got[0][0][0]=="yes" and got[1][0][0]=="yes")
	if second:
		ok("world remembered: built",got[0][0][5].size()==1,got[0][0][5].size())
		var n=0
		for m in got[0]: if m[0]=="d": for t in m[1]: n+=m[1][t].size()
		ok("world remembered: dug",n==2,n)
		ok("taken down stays down",got[0][0][6].size()==1,got[0][0][6].size())
		print("BAD ",bad)
		quit()
		return
	var called=got[0].filter(func(m): return m[0]=="in")
	ok("names cleaned",called.size()==1 and called[0][2].length()<=16 and not "<" in called[0][2],called[0][2] if called.size() else "")
	var junk=[7,"x",[],[1,2],["s"],["s",4],["s",[1,2,3]],["s",state(NAN)],["s",state(INF)],["s",state(1e12)],["s",state(4772.5,99)],["c",[[1,"x"]]],["c",[[0,99999,1.,1.,1.,Quaternion.IDENTITY,0]]],["c",[[0,[0,"zz".repeat(90),"k"],1.,1.,1.,Quaternion.IDENTITY,0]]],
		["d",{"a":3}],["d",{Vector2i(1,1):"q"}],["d",{Vector2i(1,1):PackedVector3Array([Vector3(NAN,0,0),Vector3(9e9,0,0)])}],["b+",[1.,1.,1.,-4]],["b+",[1.,1.,1.,"4"]],["b-",{}],["fx",["shot",1]],["fx",["quit"]],["fx",["boom",1.,1.,1.,900.]],["hit",1,"body",-5.,Vector3.UP,0],["hit","x"],["name",{}],["look",[1]],["mine",[[1]]],["hi",1,"Ann",{}]]
	for j in junk: say(a,j)
	a.send(PackedByteArray([1,2,3,4,5,6,7,8,9]))
	a.send(PackedByteArray([28,0,0,0,255,255,255,127,0,0,0,0]))
	got=await hear([a,b],1.)
	var passed=got[1].filter(func(m): return m[0] not in ["t","name","look"])
	ok("junk is not passed on",passed.is_empty(),passed)
	ok("still connected after junk",a.get_ready_state()==WebSocketPeer.STATE_OPEN)
	say(a,["s",state()])
	say(a,["d",{Vector2i(4772,6197):PackedVector3Array([Vector3(5,1,5),Vector3(6,1,5),Vector3(5,1,5)])}])
	say(a,["b+",[4772.5,6197.4,34.,2]])
	say(a,["b+",[4772.6,6197.4,34.,3]])
	say(a,["hit",2,"body",30.,Vector3(9,0,0),-1])
	got=await hear([a,b],.7)
	ok("good news is passed on",["s","d","b+","hit"].all(func(k): return k in kinds(got[1])),kinds(got[1]))
	ok("same block counted once",got[1].filter(func(m): return m[0]=="d")[0][1].values()[0].size()==2)
	say(b,["b-",[4772.6,6197.4,34.,3]])
	got=await hear([a,b],.4)
	say(a,["mine",[[4772.6,6197.4,34.,3]]])
	got=await hear([a,b],.4)
	ok("a block taken down does not come back","b+" not in kinds(got[1]))
	var c=await open1("Old",false)
	say(c,["hi",99,"Old",{}])
	got=await hear([c],.8)
	ok("other versions are told so",kinds(got[0])==["old"],kinds(got[0]))
	for i in 3000: a.send(var_to_bytes(["s",state()]))
	got=await hear([a,b],1.5)
	ok("a flood is cut off",a.get_ready_state()!=WebSocketPeer.STATE_OPEN)
	ok("the others stay",b.get_ready_state()==WebSocketPeer.STATE_OPEN and "out" in kinds(got[1]))
	var many=[]
	for i in 20: many.append(await open1("P%d"%i))
	got=await hear(many+[b],1.)
	ok("no more than 16",got.filter(func(l): return l.any(func(m): return m[0]=="yes")).size()==15,got.filter(func(l): return l.any(func(m): return m[0]=="yes")).size())
	await hear([b],20.5)
	print("BAD ",bad)
	quit()
