extends RefCounted
# The player's own character: what it looks like, the page where it is chosen, and how it sits in a vehicle.
const People=preload("res://people.gd")
const Kit=preload("res://kit.gd")
const TOPS=["35608c","1f2023","cfc9ba","8b3630","4c6f68","b98744","586a45","5c3550","e8e8e4","d2ff37","e0672f","7a4a2c"]
const PANTS=["252f3f","3c4a60","55503f","1f2022","8a7d66","5b5e63"]
const SHOES=["1b1a1b","e3e1dc","4b3324","b23a2e"]
const HATS=["1f2023","8b3630","35608c","d2ff37","cfc9ba"]
const ROWS=[["body","Body",["Slim","Broad"]],["skin","Skin",6],["hair","Hair style",["Shaved","Short","Long","Bun"]],["tint","Hair colour",7],["beard","Beard",["No","Yes"]],["hat","Cap",["None","Black","Red","Blue","Lime","Sand"]],["top","Top",12],["cut","Style",["T-shirt","Long sleeves","Open jacket"]],["pants","Trousers",6],["shoes","Shoes",4],["bag","Backpack",["No","Yes"]]]
const LOOKS=[
	{"body":1,"skin":1,"hair":1,"tint":1,"beard":0,"hat":0,"top":0,"cut":2,"pants":1,"shoes":1,"bag":1},
	{"body":0,"skin":4,"hair":2,"tint":3,"beard":0,"hat":0,"top":3,"cut":1,"pants":0,"shoes":0,"bag":0},
	{"body":1,"skin":3,"hair":0,"tint":0,"beard":1,"hat":0,"top":8,"cut":0,"pants":3,"shoes":1,"bag":0},
	{"body":0,"skin":0,"hair":3,"tint":0,"beard":0,"hat":0,"top":5,"cut":2,"pants":3,"shoes":2,"bag":1},
	{"body":1,"skin":5,"hair":1,"tint":0,"beard":1,"hat":1,"top":6,"cut":1,"pants":4,"shoes":2,"bag":0},
	{"body":0,"skin":2,"hair":2,"tint":0,"beard":0,"hat":4,"top":1,"cut":0,"pants":1,"shoes":1,"bag":0}]
const LEFT=560.
const TOP=146.
const STEP=41.
var town
var look=LOOKS[0].duplicate()
var walk_third=false
var shown=null
var turned=.45
var changed=false
func setup(owner): town=owner
func pack(): return {"look":look.duplicate(),"third":walk_third}
func unpack(d):
	if not d is Dictionary: return
	var l=d.get("look",{})
	for row in ROWS: look[row[0]]=clampi(int(l.get(row[0],look[row[0]])),0,count(row)-1)
	walk_third=bool(d.get("third",false))
	wear()
func count(row): return row[2] if row[2] is int else row[2].size()
func options():
	return {"slim":look.body==0,"skin":look.skin,"hair_style":look.hair,"tint":look.tint,"beard":look.beard==1,"hat":"" if look.hat==0 else HATS[look.hat-1],"top":TOPS[look.top],"cut":look.cut,"pants":PANTS[look.pants],"shoes":SHOES[look.shoes]}
func fill(n):
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
	Kit.prepare()
	People.wear(n,People.meshes(People.build(1,options())),look.body==0,1.)
	if look.bag:
		town.shape(Vector3(0,1.25,.178),Vector3(.31,.42,.17),"1c2126",n,1)
		town.shape(Vector3(0,1.17,.25),Vector3(.20,.16,.06),"2b3238",n,1)
		town.shape(Vector3(0,1.32,.262),Vector3(.16,.022,.02),town.lime,n)
		for f in [-1,1]: town.shape(Vector3(f*.115,1.30,-.108),Vector3(.034,.27,.018),"1c2126",n)
func wear():
	if town!=null and town.rider!=null: fill(town.rider)
func sit(n):
	# In the driver's seat, or astride a bike. Returns false where the driver would not be seen.
	var eye=n.get_meta("eye") if n.has_meta("eye") else null
	var fam=n.get_meta("catalog",-1)
	var bike=fam>=0 and town.fleet[fam][1] in ["bike","scooter","touring","quad"]
	if n.has_meta("plane") or (eye==null and not bike): return false
	var r=town.rider
	var b=n.basis.orthonormalized()
	var size=r.scale.y
	var hip=Vector3(0,1.06,.24) if bike else Vector3(eye.x,eye.y-.70*size,eye.z+.10)
	r.position=n.position+b*(hip*n.scale.y-Vector3(0,.905*size,0))
	r.basis=b.scaled_local(Vector3.ONE*size)
	for j in 2:
		var leg=r.get_child(j)
		leg.rotation.x=1.02 if bike else 1.38
		leg.get_child(0).rotation.x=-1.25 if bike else -1.05
		var arm=r.get_child(j+2)
		arm.rotation.x=.95 if bike else .78
		arm.get_child(0).rotation.x=.35 if bike else .62
	var body=r.get_child(4)
	body.rotation.y=0.
	body.position.y=0.
	return true
# ---- The Avatar page of the menu ----
func open():
	for n in town.display_models.get_children(): n.free()
	shown=Node3D.new()
	town.display_models.add_child(shown)
	fill(shown)
	shown.scale=Vector3.ONE*4.6
	shown.position=Vector3(0,-4.15,0)
	town.studio.render_target_update_mode=SubViewport.UPDATE_ALWAYS
func leave():
	if shown==null: return
	shown=null
	town.studio.render_target_update_mode=SubViewport.UPDATE_ONCE
	wear()
func update(dt):
	if shown==null: return
	if changed:
		changed=false
		fill(shown)
	turned+=dt*.5
	shown.rotation.y=PI+sin(turned)*.75
	People.gait(shown,town.elapsed*1.2,.03)
func buttons(): return [[LEFT,606,196,"Surprise me","mix"],[LEFT+208,606,248,"Use it   •   see me walk","walk"],[LEFT+468,606,200,"Use it   •   my eyes","eyes"]]
func arrows(i): return [Rect2(LEFT+170,TOP+i*STEP,38,34),Rect2(LEFT+630,TOP+i*STEP,38,34)]
func face(i): return Rect2(42+i*82,632,74,40)
func click(p):
	for i in ROWS.size():
		var row=ROWS[i]
		var y=TOP+i*STEP
		if p.y<y or p.y>y+34: continue
		for j in 2:
			if arrows(i)[j].has_point(p):
				look[row[0]]=posmod(look[row[0]]+(-1 if j==0 else 1),count(row))
				changed=true
				return
		if row[2] is int:
			var j=int((p.x-LEFT-222)/33.)
			if p.x>LEFT+222 and j<row[2]:
				look[row[0]]=j
				changed=true
				return
	for i in LOOKS.size():
		if face(i).has_point(p):
			look=LOOKS[i].duplicate()
			changed=true
			return
	for b in buttons():
		if Rect2(b[0],b[1],b[2],44).has_point(p):
			if b[4]=="mix":
				for row in ROWS: look[row[0]]=randi()%count(row)
				if look.body==0: look.beard=0
				changed=true
			else:
				walk_third=b[4]=="walk"
				if town.ride<0: town.third=walk_third
				town.close()
				town.note("Looking good   •   K  changes the view")
				town.save_game()
			return
func swatches(key):
	return {"skin":People.SKIN,"tint":People.HAIR,"top":TOPS,"pants":PANTS,"shoes":SHOES}.get(key,[])
func draw():
	update(town.get_process_delta_time())
	var mouse=town.ui.get_local_mouse_position()
	town.box(42,138,494,484,"1b2329",10)
	town.ui.draw_texture_rect_region(town.studio.get_texture(),Rect2(64,142,450,478),Rect2(258,0,564,600))
	for i in ROWS.size():
		var row=ROWS[i]
		var y=TOP+i*STEP
		town.label(LEFT,y+23,row[1],17,"dfe5e7")
		for j in 2:
			var q=arrows(i)[j]
			town.box(q.position.x,q.position.y,q.size.x,q.size.y,"47565b" if q.has_point(mouse) else "283038",6)
			town.label(q.position.x+14,q.position.y+24,"‹›"[j],20,town.lime,true)
		var colours=swatches(row[0])
		if colours.is_empty(): town.label(LEFT+230,y+23,row[2][look[row[0]]],17,"ffffff",true)
		else:
			for j in colours.size():
				if j==look[row[0]]: town.box(LEFT+222+j*33,y+1,30,32,town.lime,6)
				town.box(LEFT+225+j*33,y+4,24,26,colours[j],4)
	for i in LOOKS.size():
		var q=face(i)
		town.box(q.position.x,q.position.y,q.size.x,q.size.y,"47565b" if q.has_point(mouse) else "283038",6)
		town.label(q.position.x+13,q.position.y+26,"Look %d"%(i+1),14,"f0f4f5",look==LOOKS[i])
	for b in buttons():
		var main=b[4]=="walk"
		town.box(b[0],b[1],b[2],44,town.lime if main else ("47565b" if Rect2(b[0],b[1],b[2],44).has_point(mouse) else "283038"),7)
		town.label(b[0]+18,b[1]+28,b[3],16,town.dark if main else "f0f4f5",main)
