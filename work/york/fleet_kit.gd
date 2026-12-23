extends RefCounted
# Hands out the finished vehicle models: loads each once, paints it, hangs its wheels.
const Plan=preload("res://fleet_plan.gd")
static var loaded={}
static var coats={}
static var asked={}
static func path(slug): return "res://fleet/%s.res"%slug
static func has(name1): return Plan.slug(name1)!=""
static func ask(slug):
	# Starts loading in the background.
	if slug=="" or loaded.has(slug) or asked.has(slug): return
	asked[slug]=true
	ResourceLoader.load_threaded_request(path(slug))
static func ready(slug):
	if loaded.has(slug): return true
	if not asked.has(slug): ask(slug)
	return ResourceLoader.load_threaded_get_status(path(slug))==ResourceLoader.THREAD_LOAD_LOADED
static func model(slug):
	if not loaded.has(slug):
		loaded[slug]=ResourceLoader.load_threaded_get(path(slug)) if asked.has(slug) else load(path(slug))
		asked.erase(slug)
	return loaded[slug]
static func coat(slug,c,length):
	# c: colour as text, or "" for the colour it came in.
	var key=slug+str(c)
	if coats.has(key): return coats[key]
	var m=model(slug)
	var s=ShaderMaterial.new()
	s.shader=preload("res://real.gdshader")
	s.set_shader_parameter("skin",m.albedo)
	s.set_shader_parameter("surface",m.surface)
	s.set_shader_parameter("relief_map",m.normal)
	s.set_shader_parameter("base",m.paint)
	s.set_shader_parameter("metres",length)
	if str(c)!="" and m.repaint:
		s.set_shader_parameter("coat",Color(c))
		s.set_shader_parameter("repaint",1.)
	var o=Plan.MODELS[slug]
	var w=m.size.x*.5
	var h=m.size.y
	var f=o.get("front",[.70,.44,.20,.09] if not o.get("bike",false) else [0.,.70,.10,.07])
	var t=o.get("tail",[.76,.52,.18,.10] if not o.get("bike",false) else [0.,.62,.10,.05])
	if o.get("wheels",true):
		s.set_shader_parameter("lamp_front",Vector4(f[0]*w,f[1]*h,f[2]*w,f[3]*h))
		s.set_shader_parameter("lamp_tail",Vector4(t[0]*w,t[1]*h,t[2]*w,t[3]*h))
	coats[key]=s
	return s
static func put(parent,mesh,mat,far):
	var m=MeshInstance3D.new()
	m.mesh=mesh
	m.material_override=mat
	m.visibility_range_end=far
	parent.add_child(m)
	return m
# ---- A whole vehicle ----
const LENGTH={"Yamaha YZ250F":2.17,"Trail bike":2.1,"Enduro":2.2,"Supermoto":2.15,"Trials bike":2.0,"Pit bike":1.45,"Sport bike":2.06,"Sport tourer":2.10,"Cruiser":2.37,"Cafe racer":2.10,"Commuter motorcycle":2.04,"Scrambler":2.17,"Flat tracker":2.2,"Bobber":2.24,"Chopper":2.55,
	"Touring bike":2.6,"Adventure bike":2.27,"Courier motorcycle":2.0,"Cargo scooter":1.95,"Delivery moped":1.9,"Motor scooter":1.93,"Classic scooter":1.86,"Electric scooter":1.85,
	"Quad ATV":1.8,"Racing quad":1.85,"Farm quad":2.1,"Trail quad":2.15,"Utility quad":2.25,"Dune buggy":3.4,"Desert buggy":4.2,"Sand rail":3.7,"Rock crawler":4.0,"Side-by-side UTV":3.0,"Ranch UTV":3.1,"Forest UTV":3.2,
	"Minibus":6.6,"Tour minibus":7.2,"Box truck":7.0,"Light box truck":6.5,"Flatbed truck":9.0,"Short flatbed":7.6,"Tow truck":7.8,"Light recovery truck":7.0,"bus":12.}
# Seat for the rider: height and distance behind the middle, as shares of the length.
static var seats={}
const OPEN=["1920s-roadster-car","1960s-british-roadster","1950s-european-sports-car","pink-convertible-car","muscle-car-convertible","orange-dune-buggy","side-by-side-utv"]
static func length_of(town,name1,slug):
	if LENGTH.has(name1): return LENGTH[name1]
	var spec=town.Autos.spec("family" if name1=="interceptor" else name1) if not town.Rigs.has(name1) else null
	if spec!=null: return spec.d.L
	return Plan.MODELS[slug].get("L",2.1)
static func fit(town,n,name1,c,npc):
	# Dresses node n as this vehicle. False when there is no finished model for it.
	var slug=Plan.slug(name1)
	if slug=="" or not ResourceLoader.exists(path(slug)): return false
	var m=model(slug)
	var L=length_of(town,name1,slug)
	var o=Plan.MODELS[slug]
	var bike=o.get("bike",false)
	var mat=coat(slug,c,L)
	var plain=coat(slug,"",L)
	var far=420. if npc else (900. if L>6. else 600.)
	town.gfx.ground(n,maxf(.8,m.size.x*L*1.12),L*1.05)
	var body=put(n,m.body,mat,far)
	body.scale=Vector3.ONE*L
	n.set_meta("real",{"slug":slug,"L":L,"size":m.size*L,"model":m,"bike":bike})
	var skins=[body]
	var wheels=[]
	var middle=0.
	for h in m.hubs: middle+=h.z/m.hubs.size()
	for i in m.wheels.size():
		if m.wheels[i]==null: continue
		var hub=town.node(m.hubs[i]*L,n)
		var w=put(hub,m.wheels[i],plain,far)
		w.scale=Vector3.ONE*L
		wheels.append([hub,w,m.radii[i]*L,0 if m.hubs[i].z<middle-.05 else 1])
	n.set_meta("wheels",wheels)
	if slug=="vintage-world-war-tank" and m.spinners.size():
		var t=town.node(m.spin_at[0]*L,n)
		var top=put(t,m.spinners[0],mat,far)
		top.scale=Vector3.ONE*L
		n.set_meta("turret",t)
	n.set_meta("skins",skins)
	if bike or slug in ["green-utility-atv","red-atv-quad-bike"]:
		if not seats.has(slug):
			# The lowest part of the top line behind the tank is the saddle.
			var best=[9.,0.]
			for k in range(11,17):
				if m.top[k]>.12 and m.top[k]<best[0]: best=[m.top[k],(k+.5)/24.-.5]
			seats[slug]=best
		var s=seats[slug]
		n.set_meta("hip",Vector3(0,s[0]*L+.09,s[1]*L-.02))
		n.set_meta("eye",Vector3(0,s[0]*L+.74,s[1]*L-.22))
	return true
static func cabin(town,n,name1,c):
	# From the driver's seat you see a proper cabin: made the first time you look.
	if n.has_meta("cabin_parts"): return n.get_meta("cabin_parts")
	var parts=[]
	if not n.get_meta("real").bike:
		if town.Rigs.has(name1):
			var r=town.Rigs.new().build(name1)
			for k in ["body","load"]: if r.has(k): parts.append(town.dress(town.mount(n,r[k]),c))
			if r.has("eye"): n.set_meta("eye",r.eye)
			if r.has("front"):
				for w in r.wheels:
					if not w[4]: continue
					var post=town.node(Vector3(0,w[2],w[0]),n)
					parts.append(town.dress(town.mount(post,r.front),c))
					n.set_meta("steer",post)
					break
		elif town.Autos.spec(name1)!=null: parts.append(town.dress(town.mount(n,town.car_model(name1,true,false)),c))
	n.set_meta("cabin_parts",parts)
	return parts
static func look(town,n,inside):
	# Swaps between the outside and the cabin.
	if n.get_meta("inside",false)==inside: return
	n.set_meta("inside",inside)
	var parts=cabin(town,n,n.get_meta("model",n.get_meta("kind","")),n.get_meta("tint","8b9097")) if inside else n.get_meta("cabin_parts",[])
	if parts.is_empty(): return
	for p in parts: p.visible=inside
	for p in n.get_meta("skins"): p.visible=not inside
	for w in n.get_meta("wheels"): w[1].visible=not inside
# ---- Aircraft ----
static func fly(town,n,rotor,family,member):
	# The finished outside over the working parts underneath: the old cabin stays for the pilot's own view.
	var slug=Plan.air(family,member)
	if slug=="" or not ResourceLoader.exists(path(slug)): return
	var m=model(slug)
	var old=[]
	for c in n.find_children("*","MeshInstance3D",true,false):
		if c.mesh!=town.gfx.patch: old.append(c)
	var plane=n.has_meta("plane")
	var frame:AABB=n.get_meta("plane").skin.get_aabb() if plane else n.get_meta("shell").get_aabb()
	var L=frame.size.z*(1.03 if plane else 1.)
	var low=0.
	for c in old: if plane and c.get_parent()==n: low=minf(low,(c.transform*c.get_aabb()).position.y)
	var at=Vector3(0,maxf(low,-.3),frame.get_center().z)
	var mat=coat(slug,"",L)
	var far=1800. if L>14. else 1200.
	var body=put(n,m.body,mat,far)
	body.scale=Vector3.ONE*L
	body.position=at
	var outer=[body]
	var props=[]
	var discs=[]
	if plane:
		for b in n.get_meta("discs",[]): b.visible=false
	else: discs=n.get_meta("discs",[])
	for i in m.spinners.size():
		if m.spinners[i]==null: continue
		var hub=null
		if i==0: hub=rotor
		elif not plane and n.has_meta("rotor2"): hub=n.get_meta("rotor2")
		else:
			hub=town.node(Vector3.ZERO,n)
			props.append(hub)
		hub.position=m.spin_at[i]*L+at
		var blades=put(hub,m.spinners[i],mat,far)
		blades.scale=Vector3.ONE*L
		outer.append(blades)
		if plane:
			var blur=MeshInstance3D.new()
			hub.add_child(blur)
			blur.mesh=town.Planes.wash()
			blur.rotation.x=PI*.5
			blur.scale=Vector3(m.spin_r[i]*L,1,m.spin_r[i]*L)
			blur.visible=false
			blur.visibility_range_end=500
			discs.append(blur)
		elif i<discs.size(): discs[i].scale=Vector3(m.spin_r[i]*L,1,m.spin_r[i]*L)
	if not plane:
		# No second rotor or outside tail rotor on this one: no blur for it either.
		var keep=[]
		for b in discs:
			if b.get_parent()==rotor or (n.has_meta("rotor2") and b.get_parent()==n.get_meta("rotor2") and m.spinners.size()>1): keep.append(b)
			else: b.visible=false
		discs=keep
	old=old.filter(func(c): return not c in discs)
	n.set_meta("props",props+(n.get_meta("props",[]) if plane else []))
	n.set_meta("discs",discs)
	n.set_meta("outer",outer)
	n.set_meta("old",old)
	n.set_meta("real_air",{"slug":slug,"L":L})
	air_look(n,true)
	air_look(n,false)
static func air_look(n,inside):
	if n.has_meta("inside") and n.get_meta("inside")==inside: return
	n.set_meta("inside",inside)
	for p in n.get_meta("outer"): p.visible=not inside
	for p in n.get_meta("old"): p.visible=inside
	if n.has_meta("plane"):
		var parts=n.get_meta("plane")
		parts.skin.visible=inside and n.get_meta("cabin",false)
		parts.dash.visible=inside and not n.get_meta("cabin",false)
