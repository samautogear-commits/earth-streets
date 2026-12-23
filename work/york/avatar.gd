extends RefCounted
# The player's own character: what it looks like, the page where it is chosen, and how it sits in a vehicle.
const People=preload("res://people.gd")
const Kit=preload("res://kit.gd")
const SKIN=["8d5a41","d9a17d","b07652","5a3626","dfb898","c68d68","ecc9ae","74452f","432719","a3683f"]
const HAIR=["231b17","3a2519","22160f","7d4f2f","b98d54","77736f","632a18","0e0b09","d9b878","c9c5bf","a3431c","2a4a8c","b23a78","3f8a5a","6a3f9c","d2ff37"]
const TOPS=["35608c","1f2023","cfc9ba","8b3630","4c6f68","b98744","586a45","5c3550","e8e8e4","d2ff37","e0672f","7a4a2c","b3202a","1a2f6b","0f7a8a","e7a8b4"]
const PANTS=["252f3f","3c4a60","55503f","1f2022","8a7d66","5b5e63","733b41","314c44","25415b","dad4c6","865523","513e61","8b1e2a","16264f","3f4a2a","e8e8e4"]
const SHOES=["1b1a1b","e3e1dc","4b3324","b23a2e","497797","e5a536","587454","753d72","989899","df7750","d2ff37","1a2f6b"]
const EXTRA=["","1f2023","8b1a1f","1b3f8c","3f5a38","d2ff37","e8e8e4","b98744","5c3590","d8782a","0f7a8a","b23a78"]
# category: rows of [key, label, choices]. A list of colours starting with "" can be left off.
const PAGES=[
	["Body",[["body","Build",["Slender","Broad"]],["tall","Height",["5'4\"","5'7\"","5'10\"","6'1\"","6'4\""]],["girth","Weight",["Lean","Average","Solid","Heavy","Huge"]],["skin","Skin tone",SKIN]]],
	["Face & hair",[["face","Face",["1","2","3","4","5","6"]],["style","Hair style",["Shaved","Cropped","Short","Curls","Bob","Long","Bun","Pony tail"]],["tint","Hair colour",HAIR],["beard","Beard",["None","Stubble","Short","Full"]],["glasses","Glasses",["None","Clear","Round","Shades","Aviators","Visor"]],["mask","Mask",EXTRA]]],
	["Top",[["kind","Top",["T-shirt","Long sleeves","Hoodie","Shirt","Open jacket","Long coat"]],["top","Colour",TOPS],["pattern","Pattern",["Plain","1","2","3","4"]],["second","Second colour",TOPS]]],
	["Legs & shoes",[["legs","Legs",["Jeans","Trousers","Short skirt","Long skirt"]],["pants","Colour",PANTS],["foot","Shoes",["Trainers","Smart shoes","Boots"]],["shoes","Shoe colour",SHOES]]],
	["Extras",[["cape","Cape",EXTRA],["hat","Cap",EXTRA],["gloves","Gloves",EXTRA],["bag","Backpack",EXTRA],["phones","Headphones",EXTRA],["chain","Neck and wrist",["None","Gold chain","Watch","Chain and watch"]]]]]
const PLAIN={"body":1,"tall":2,"girth":1,"skin":1,"face":1,"style":2,"tint":1,"beard":0,"glasses":0,"mask":0,"kind":4,"top":0,"pattern":0,"second":2,"legs":0,"pants":1,"foot":0,"shoes":1,"cape":0,"hat":0,"gloves":0,"bag":1,"phones":0,"chain":0}
const LOOKS=[
	["Everyday",{}],
	["Hero",{"tall":3,"skin":4,"face":4,"style":2,"tint":7,"kind":1,"top":13,"legs":1,"pants":13,"foot":2,"shoes":3,"cape":2,"gloves":2,"bag":0}],
	["Night out",{"body":0,"tall":1,"skin":5,"face":2,"style":5,"tint":7,"kind":4,"top":1,"second":12,"legs":2,"pants":3,"foot":2,"shoes":0,"bag":0,"chain":1}],
	["Agent",{"tall":3,"skin":3,"face":3,"style":1,"tint":7,"beard":2,"glasses":3,"kind":5,"top":1,"second":8,"legs":1,"pants":3,"foot":1,"shoes":0,"bag":0,"gloves":1}],
	["Streetwear",{"skin":2,"face":0,"style":3,"kind":2,"top":9,"legs":0,"pants":3,"shoes":1,"phones":1,"hat":0,"bag":1,"chain":1}],
	["Builder",{"girth":2,"beard":3,"kind":3,"top":3,"pattern":1,"legs":0,"pants":1,"foot":2,"shoes":2,"hat":7,"gloves":7,"bag":0,"chain":2}],
	["Vigilante",{"tall":4,"girth":2,"skin":8,"face":3,"style":0,"kind":1,"top":1,"legs":1,"pants":3,"foot":2,"shoes":0,"cape":1,"gloves":1,"mask":1,"bag":0}],
	["Runner",{"body":0,"skin":7,"face":5,"style":7,"tint":0,"kind":0,"top":10,"legs":1,"pants":3,"shoes":10,"bag":0,"chain":2}]]
const LEFT=560.
const TOP=196.
const STEP=67.
var town
var look=PLAIN.duplicate()
var walk_third=false
var shown=null
var turned=.45
var changed=false
var part=0
var near=0.
var cape=null
var metal
var cloth1
func setup(owner): town=owner
func rows(): return PAGES[part][1]
func pack(): return {"look":look.duplicate(),"third":walk_third}
func unpack(d):
	if not d is Dictionary: return
	var l=d.get("look",{}).duplicate()
	if not l.has("face"):
		# A character made before 2028.8
		l.style=[0,2,5,6][clampi(int(l.get("hair",1)),0,3)]
		l.kind=[0,1,4][clampi(int(l.get("cut",2)),0,2)]
		l.beard=int(l.get("beard",0))*3
		l.face=int(l.get("skin",1))
		l.legs=0 if int(l.get("pants",1)) in [0,1] else 1
		l.hat=[0,1,2,3,5,7][clampi(int(l.get("hat",0)),0,5)]
		l.bag=[0,1,4,7,3,2][clampi(int(l.get("bag",0)),0,5)]
	for page in PAGES:
		for row in page[1]: look[row[0]]=clampi(int(l.get(row[0],look[row[0]])),0,row[2].size()-1)
	walk_third=bool(d.get("third",false))
	wear()
func colours(row): return row[2][0]=="" or row[2][0].length()==6 and row[2][0].is_valid_html_color()
func options():
	return {"slim":look.body==0,"skin":clampi(look.skin,0,5),"skin_hex":SKIN[look.skin],"face":look.face,"style":look.style,"hair_hex":HAIR[look.tint],"beard":[0.,.35,.7,1.][look.beard],"hat":EXTRA[look.hat],
		"top":TOPS[look.top],"other":TOPS[look.second],"kind":[3,4,5,6,7,9][look.kind],"cut":0 if look.kind==0 else 1,"pattern":[0,1,2,3,4][look.pattern],"legs":look.legs,"pants":PANTS[look.pants],"foot":look.foot,"shoes":SHOES[look.shoes],"gloves":EXTRA[look.gloves]}
func on_bone(n,b):
	var hook=BoneAttachment3D.new()
	n.get_meta("rig").add_child(hook)
	hook.bone_idx=b
	var at=Node3D.new()
	hook.add_child(at)
	at.position=-People.joint(b,look.body==0)
	return at
func add(at,kit,mat):
	var m=MeshInstance3D.new()
	m.mesh=kit.mesh(mat)
	at.add_child(m)
	m.visibility_range_end=90.
	return m
func hoop(k,c,rx,ry,r,col,turn=Basis.IDENTITY,a0=0.,a1=TAU):
	var last=null
	for i in 21:
		var a=lerpf(a0,a1,i/20.)
		var p=c+turn*Vector3(cos(a)*rx,sin(a)*ry,0)
		if last!=null: k.tube(last,p,r,r,col)
		last=p
func fill(n):
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
	Kit.prepare()
	if metal==null:
		metal=StandardMaterial3D.new()
		metal.vertex_color_use_as_albedo=true
		metal.metallic=.9
		metal.roughness=.25
		cloth1=StandardMaterial3D.new()
		cloth1.vertex_color_use_as_albedo=true
		cloth1.roughness=.55
		cloth1.cull_mode=BaseMaterial3D.CULL_DISABLED
	var slim=look.body==0
	People.wear(n,People.meshes(People.build(1,options())),slim,[.92,.96,1.,1.045,1.09][look.tall])
	People.put(n,"girth",[-.006,.0,.012,.026,.045][look.girth])
	var head=on_bone(n,4)
	var tone=func(i): return People.tone(EXTRA[i])
	if look.glasses: spectacles(head)
	if look.mask:
		var k=Kit.new()
		# A cloth mask over nose and chin
		for j in 7:
			for i in 12:
				var at=func(a,b):
					var u=lerpf(-1.35,1.35,a/12.)
					var y=lerpf(1.535,1.652,b/7.)
					var out=.128 if y<1.62 else lerpf(.128,.112,(y-1.62)/.03)
					var chin=lerpf(.86,1.,clampf((y-1.535)/.05,0.,1.))
					return Vector3(sin(u)*.094*chin,y,.012-cos(u)*out*chin)
				k.quad(at.call(i,j),at.call(i,j+1),at.call(i+1,j+1),at.call(i+1,j),Vector3(sin(lerpf(-1.35,1.35,(i+.5)/12.)),0,-cos(lerpf(-1.35,1.35,(i+.5)/12.))),tone.call(look.mask),.8)
		add(head,k,cloth1)
	if look.phones:
		var k=Kit.new()
		hoop(k,Vector3(0,1.675,.012),.104,.128,.008,tone.call(look.phones),Basis.IDENTITY,0.,PI)
		for f in [-1.,1.]:
			k.soft(Transform3D(Basis(),Vector3(f*.101,1.662,.012)),Vector3(.034,.078,.066),.016,tone.call(look.phones))
			k.soft(Transform3D(Basis(),Vector3(f*.088,1.662,.012)),Vector3(.018,.070,.058),.008,Color(.02,.02,.022))
		add(head,k,cloth1)
	if look.chain in [1,3]:
		var k=Kit.new()
		hoop(k,Vector3(0,1.435,-.050),.072,.085,.0042,Color(.75,.48,.10),Basis(Vector3.RIGHT,-.62),PI*.98,TAU*1.01)
		k.ball(Transform3D(Basis(),Vector3(0,1.366,-.142 if look.kind<4 else -.128)),Vector3(.026,.026,.010),Color(.78,.52,.12))
		add(on_bone(n,2),k,metal)
	if look.chain>=2:
		var k=Kit.new()
		var w=People.joint(7,slim)
		var lean=Basis(Vector3.FORWARD,People.ARM_OUT)*Basis(Vector3.RIGHT,PI*.5)
		hoop(k,w+Vector3(.004,.018,0),.036,.030,.006,Color(.10,.10,.11),lean)
		k.soft(Transform3D(Basis(Vector3.FORWARD,People.ARM_OUT),w+Vector3(-.034,.018,0)),Vector3(.012,.036,.036),.004,Color(.70,.71,.73))
		add(on_bone(n,6),k,metal)
	cape=null
	if look.cape:
		var back=on_bone(n,2)
		var m=MeshInstance3D.new()
		m.mesh=cape_mesh(slim)
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://cape.gdshader")
		mat.set_shader_parameter("tint",Color(EXTRA[look.cape]))
		m.mesh.surface_set_material(0,mat)
		back.add_child(m)
		m.extra_cull_margin=1.
		if n!=shown: cape=m
		var k=Kit.new()
		for f in [-1.,1.]: k.ball(Transform3D(Basis(),Vector3(f*.108,1.452,-.062)),Vector3(.030,.030,.014),Color(.80,.56,.16))
		add(back,k,metal)
	if look.bag:
		var at=on_bone(n,2)
		var off=.03 if look.cape else 0.
		var k=Kit.new()
		var c=tone.call(look.bag)
		var dark=Color(.018,.020,.023)
		var put=func(p,size,r,col,lean=0.): k.soft(Transform3D(Basis(Vector3.RIGHT,lean),p+Vector3(0,0,off)),size,r,col)
		# Main sack, lid, front pocket, side pockets, zips and a carry loop
		put.call(Vector3(0,1.235,.222),Vector3(.30,.40,.135),.050,c)
		put.call(Vector3(0,1.400,.215),Vector3(.285,.085,.125),.040,c*.86,.10)
		put.call(Vector3(0,1.165,.300),Vector3(.225,.185,.050),.022,c*.90)
		for f in [-1.,1.]: put.call(Vector3(f*.158,1.135,.222),Vector3(.040,.15,.085),.018,c*.72)
		put.call(Vector3(0,1.262,.303),Vector3(.21,.007,.040),.003,dark)
		put.call(Vector3(0,1.362,.281),Vector3(.25,.007,.030),.003,dark)
		put.call(Vector3(0,1.310,.292),Vector3(.085,.020,.010),.004,People.tone("d2ff37"))
		hoop(k,Vector3(0,1.455,.175+off),.030,.022,.0055,dark)
		for f in [-1.,1.]:
			# Straps over the shoulders and round under the arms
			var last=null
			for q in [Vector3(.085,1.43,.165),Vector3(.098,1.498,.085),Vector3(.108,1.492,-.015),Vector3(.112,1.42,-.098),Vector3(.118,1.32,-.132),Vector3(.135,1.22,-.118),Vector3(.172,1.16,-.03),Vector3(.165,1.12,.10),Vector3(.13,1.10,.17)]:
				var p=Vector3(q.x*f,q.y,q.z)
				if last!=null: k.tube(last,p,.0155,.0155,dark)
				k.ball(Transform3D(Basis(),p),Vector3.ONE*.031,dark)
				last=p
		add(at,k,cloth1)
func cape_mesh(slim):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide=.150 if slim else .172
	for j in 25:
		for i in 17:
			var u=i/16.
			var t=j/24.
			var x=(u-.5)*2.
			var w=lerpf(wide,.40,pow(t,.6))
			# Over the shoulders at the top, then straight down the back
			var z=lerpf(.118,.222,smoothstep(0.,.10,t))+.03*smoothstep(.2,.8,t)-absf(x)*absf(x)*lerpf(.150,.035,smoothstep(0.,.28,t))
			st.set_uv(Vector2(u,t))
			st.set_normal(Vector3(0,0,1))
			st.add_vertex(Vector3(x*w,1.492-absf(x)*absf(x)*.035*(1.-t)-t*1.14,z))
	for j in 24:
		for i in 16:
			var a=j*17+i
			for q in [a,a+17,a+1,a+1,a+17,a+18]: st.add_index(q)
	return st.commit()
func spectacles(head):
	var k=Kit.new()
	var dark=Color(.012,.012,.014)
	var rim=[dark,dark,Color(.55,.38,.14),dark,Color(.60,.45,.16),dark][look.glasses]
	var y=1.662
	var z=-.121
	if look.glasses==5:
		for i in 14:
			var a=lerpf(-1.25,1.25,i/14.)
			var b=lerpf(-1.25,1.25,(i+1)/14.)
			var P=func(u,v): return Vector3(sin(u)*.093,v,.004-cos(u)*.128)
			k.quad(P.call(a,y-.019),P.call(a,y+.021),P.call(b,y+.021),P.call(b,y-.019),Vector3(sin((a+b)*.5),0,-cos((a+b)*.5)),Color(.02,.16,.20))
		add(head,k,metal)
		return
	var size=[Vector2.ZERO,Vector2(.026,.018),Vector2(.022,.022),Vector2(.029,.021),Vector2(.028,.025)][look.glasses]
	for f in [-1.,1.]:
		var c=Vector3(f*.033,y-(.004 if look.glasses==4 else 0.),z)
		var turn=Basis(Vector3.UP,-f*.16)
		hoop(k,c,size.x,size.y,.0018,rim,turn)
		if look.glasses>=3:
			var last=null
			for i in 25:
				var p=c+turn*Vector3(cos(i*TAU/24.)*size.x,sin(i*TAU/24.)*size.y,-.0006)
				if last!=null: k.quad(c,last,p,c,Vector3(0,0,-1),Color(.010,.011,.014) if look.glasses==3 else Color(.05,.045,.03))
				last=p
		k.tube(c+turn*Vector3(f*size.x,.004,0),Vector3(f*.086,y+.004,-.050),.0018,.0018,rim)
		k.tube(Vector3(f*.086,y+.004,-.050),Vector3(f*.089,y-.004,.030),.0018,.0018,rim)
	k.tube(Vector3(-.009,y+.004,z-.002),Vector3(.009,y+.004,z-.002),.0018,.0018,rim)
	add(head,k,metal if look.glasses in [2,3,4] else cloth1)
func wear():
	if town!=null and town.rider!=null: fill(town.rider)
func sit(n):
	# In the driver's seat, or astride a bike. Returns false where the driver would not be seen.
	var eye=n.get_meta("eye") if n.has_meta("eye") else null
	var fam=n.get_meta("catalog",-1)
	var bike=fam>=0 and town.fleet[fam][1] in ["bike","scooter","touring","quad"]
	if is_instance_valid(cape): cape.visible=bike
	if n.has_meta("plane") or n.has_meta("shell") or (eye==null and not bike): return false
	var r=town.rider
	var b=n.basis.orthonormalized()
	var size=r.scale.y
	var hip=n.get_meta("hip",Vector3(0,1.165,.10)) if bike else Vector3(eye.x,eye.y-.70*size,eye.z+.10)
	r.position=n.position+b*(hip*n.scale.y-Vector3(0,.905*size,0))
	r.basis=b.scaled_local(Vector3.ONE*size)
	People.seat(r,bike)
	return true
var was=Vector3.ZERO
func blow(dt):
	# Wind in the cape
	var speed=minf(80.,was.distance_to(town.pos)/maxf(dt,.001))
	was=town.pos
	if not is_instance_valid(cape): return
	if town.ride<0: cape.visible=true
	var w=cape.get_instance_shader_parameter("wind")
	cape.set_instance_shader_parameter("wind",lerpf(w if w!=null else .1,clampf(.06+speed*.02,0.,1.),1.-exp(-dt*3.)))
# ---- The Avatar page of the menu ----
func open():
	for n in town.display_models.get_children(): n.free()
	shown=Node3D.new()
	town.display_models.add_child(shown)
	fill(shown)
	frame(1.)
	town.studio.msaa_3d=Viewport.MSAA_4X
	town.studio.render_target_update_mode=SubViewport.UPDATE_ALWAYS
func frame(t):
	# Steps in for the face, back for the rest.
	near=lerpf(near,[0.,1.,.34,0.,0.][part],t)
	var size=lerpf(4.6,14.5,near)
	shown.scale=Vector3.ONE*size*[.92,.96,1.,1.045,1.09][look.tall]
	shown.position=Vector3(0,-lerpf(.902,1.585,smoothstep(0.,.5,near))*shown.scale.y,0)
func leave():
	if shown==null: return
	shown=null
	town.studio.msaa_3d=Viewport.MSAA_DISABLED
	town.studio.render_target_update_mode=SubViewport.UPDATE_ONCE
	wear()
func update(dt):
	if shown==null: return
	if changed:
		changed=false
		fill(shown)
	frame(1.-exp(-dt*7.))
	turned+=dt*(.28 if near<.2 else 0.)
	var want=PI+turned if near<.2 else PI+.45*sin(town.elapsed*.5)
	shown.rotation.y=want
	People.gait(shown,town.elapsed*1.2,.03)
func buttons(): return [[LEFT,606,196,"Surprise me","mix"],[LEFT+208,606,248,"Use it   •   see me walk","walk"],[LEFT+468,606,200,"Use it   •   my eyes","eyes"]]
func tab_rect(i): return Rect2(LEFT+i*134.,138,130,38)
func spot(i,j):
	# Where choice j of row i is drawn.
	var row=rows()[i]
	var y=TOP+i*STEP+20.
	if colours(row): return Rect2(LEFT+j*(668./maxf(12.,row[2].size())),y,minf(46.,668./maxf(12.,row[2].size())-5.),34)
	var w=minf(150.,668./row[2].size())
	return Rect2(LEFT+j*w,y,w-6.,34)
func face(i): return Rect2(42+(i%4)*124.5,626+int(i/4)*29,120.5,26)
func apply(d):
	look=PLAIN.duplicate()
	look.merge(d,true)
	changed=true
func click(p):
	for i in PAGES.size():
		if tab_rect(i).has_point(p):
			part=i
			return
	if Rect2(42,138,494,484).has_point(p):
		turned+=PI*.5
		return
	for i in rows().size():
		for j in rows()[i][2].size():
			if spot(i,j).has_point(p):
				look[rows()[i][0]]=j
				# Skirts are cut for the slender build only.
				if rows()[i][0]=="legs" and j>1: look.body=0
				if rows()[i][0]=="body" and j==1 and look.legs>1: look.legs=0
				changed=true
				return
	for i in LOOKS.size():
		if face(i).has_point(p):
			apply(LOOKS[i][1])
			return
	for b in buttons():
		if Rect2(b[0],b[1],b[2],44).has_point(p):
			if b[4]=="mix":
				for page in PAGES:
					for row in page[1]: look[row[0]]=randi()%row[2].size() if row[2][0]!="" or randf()<.3 else 0
				if look.body==0: look.beard=0
				else: look.legs=mini(look.legs,1)
				if randf()<.75:
					look.mask=0
					look.glasses=0
				changed=true
			else:
				walk_third=b[4]=="walk"
				if town.ride<0: town.third=walk_third
				town.close()
				town.note("Looking good")
				town.save_game()
			return
func draw():
	update(town.get_process_delta_time())
	var mouse=town.ui.get_local_mouse_position()
	town.box(42,138,494,484,"1b2329",10)
	town.ui.draw_texture_rect_region(town.studio.get_texture(),Rect2(64,142,450,478),Rect2(258,0,564,600))
	if near<.2: town.label(64,610,"Click to turn",15,"9fb0b6")
	for i in PAGES.size():
		var q=tab_rect(i)
		town.box(q.position.x,q.position.y,q.size.x,q.size.y,town.lime if i==part else ("47565b" if q.has_point(mouse) else "283038"),7)
		town.label(q.position.x+(q.size.x-town.menus.wide(PAGES[i][0],15))*.5,q.position.y+25,PAGES[i][0],15,town.dark if i==part else "f0f4f5",i==part)
	for i in rows().size():
		var row=rows()[i]
		town.label(LEFT,TOP+i*STEP+12,row[1],15,"aab8bd")
		var paints=colours(row)
		for j in row[2].size():
			var q=spot(i,j)
			var on=look[row[0]]==j
			var over=q.has_point(mouse)
			if paints:
				if on or over: town.box(q.position.x-3,q.position.y-3,q.size.x+6,q.size.y+6,town.lime if on else "6b7b81",8)
				town.box(q.position.x,q.position.y,q.size.x,q.size.y,row[2][j] if row[2][j]!="" else "1b2329",6)
				if row[2][j]=="": town.ui.draw_line(q.position+Vector2(8,q.size.y-8),q.position+Vector2(q.size.x-8,8),Color("c65041"),2.5,true)
			else:
				town.box(q.position.x,q.position.y,q.size.x,q.size.y,town.lime if on else ("47565b" if over else "283038"),6)
				town.label(q.position.x+(q.size.x-town.menus.wide(row[2][j],14))*.5,q.position.y+23,row[2][j],14,town.dark if on else "f0f4f5",on)
	for i in LOOKS.size():
		var q=face(i)
		town.box(q.position.x,q.position.y,q.size.x,q.size.y,"47565b" if q.has_point(mouse) else "283038",6)
		town.label(q.position.x+(q.size.x-town.menus.wide(LOOKS[i][0],14))*.5,q.position.y+18,LOOKS[i][0],13,"f0f4f5")
	for b in buttons():
		var main=b[4]=="walk"
		town.box(b[0],b[1],b[2],44,town.lime if main else ("47565b" if Rect2(b[0],b[1],b[2],44).has_point(mouse) else "283038"),7)
		town.label(b[0]+18,b[1]+28,b[3],16,town.dark if main else "f0f4f5",main)
