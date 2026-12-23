extends RefCounted
# The insides of the buildings around the player. There is no separate room to be sent to:
# the front door stands open as you come near and you walk straight in.
const Interior=preload("res://interior.gd")
const NEAR=26.
const FAR=44.
const MOST=3
var town
var on=[]
var worker=Thread.new()
var job=null
var wait=0.
var mat=ShaderMaterial.new()
var clear=StandardMaterial3D.new()
var bulbs=[]
var stuck=0.
func setup(owner):
	town=owner
	mat.shader=preload("res://home.gdshader")
	clear.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color=Color(.72,.82,.86,.10)
	clear.roughness=.04
	clear.metallic_specular=.8
	clear.cull_mode=BaseMaterial3D.CULL_DISABLED
	for i in 6:
		var l=OmniLight3D.new()
		town.add_child(l)
		l.light_color=Color("ffe0b8")
		l.omni_range=6.5
		l.omni_attenuation=1.1
		l.omni_shadow_mode=OmniLight3D.SHADOW_CUBE
		l.shadow_bias=.06
		l.shadow_blur=1.6
		l.hide()
		bulbs.append(l)
func finish():
	if worker.is_started(): worker.wait_to_finish()
	job=null
func reset():
	# The world has moved under us, or been replaced.
	finish()
	for a in on: drop(a,false)
	on.clear()
	RenderingServer.global_shader_parameter_set("room_b",Vector4.ZERO)
func drop(a,back=true):
	if is_instance_valid(a.root): a.root.queue_free()
	if back: door_shown(a,true)
# --- which buildings
func step(dt):
	if worker.is_started() and not worker.is_alive():
		var made=worker.wait_to_finish()
		if job!=null: attach(job,made)
		job=null
	for a in on: swing(a,dt)
	wait-=dt
	if wait>0.: return
	wait=.15
	var p=town.pos
	for a in on.duplicate():
		if not town.chunks.has(a.id) or gap_to(a.w,p)>FAR or p.y>a.info.roof+60.:
			drop(a,town.chunks.has(a.id))
			on.erase(a)
	light()
	if job!=null or worker.is_started(): return
	# A tall building shows the floors around the one the player is on.
	for a in on:
		var n=Interior.count_of(a.info)
		var f=level_of(a.info,p.y)
		var far=a.info.half.length()>Interior.REACH and local(a,p).distance_to(a.it.focus)>9.
		if (n>4 and absi(f-a.level)>=1 or far) and gap_to(a.w,p)<3.:
			start(a.w,a.id,f)
			return
	if absf(town.speed)>22. and town.ride>=0: return
	var best=null
	var near=NEAR
	for w in town.nearby_shapes(p)+(town.york_lots if absf(p.x-town.york.x)<410 and absf(p.z-town.york.z)<410 else []):
		if w.size()<7 or w[6]==null or not w[6].has("entry") or p.y>w[6].roof+14. or p.y<w[1]-6.: continue
		if on.any(func(a): return is_same(a.info,w[6])): continue
		var g=gap_to(w,p)
		if g<near:
			near=g
			best=w
	if best==null: return
	if on.size()>=MOST:
		var worst=null
		var g0=near+4.
		for a in on:
			var g=gap_to(a.w,p)
			if g>g0:
				g0=g
				worst=a
		if worst==null: return
		drop(worst)
		on.erase(worst)
	start(best,best[4],level_of(best[6],p.y))
func gap_to(w,p):
	var q=Vector2(p.x,p.z)
	return town.york_distance(q,w)
func level_of(info,y):
	var f=0
	for k in Interior.count_of(info): if Interior.floor_y(info,k)<=y+.6: f=k
	return f
func start(w,id,f):
	if not town.chunks.has(id): return
	job={"w":w,"id":id,"info":w[6],"level":f}
	worker.start(build.bind(town.chunks[id][0],w[6],town.relative(id),town.mine.air.duplicate(),f,local(job,town.pos)),Thread.PRIORITY_LOW)
func build(chunk,info,base,air,f,around):
	var i=Interior.new().make(chunk,info,base,air,f,around)
	i.set_meta("mesh",i.kit.mesh(mat) if i.kit.v.size() else null)
	if i.glass.size():
		var v=PackedVector3Array()
		var n=PackedVector3Array()
		for g in i.glass:
			v.append_array(PackedVector3Array([g[0],g[1],g[2],g[0],g[2],g[3]]))
			for k in 6: n.append(g[4])
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=v
		a[Mesh.ARRAY_NORMAL]=n
		var m=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		i.set_meta("glass",m)
	return i
func attach(j,made):
	if not town.chunks.has(j.id): return
	var a=j
	a.open=0.
	a.tint=null
	for b in on.duplicate():
		if is_same(b.info,j.info):
			drop(b,false)
			on.erase(b)
			a.open=b.open
			a.tint=b.tint
	a.it=made
	a.root=town.node(Vector3.ZERO,town.chunks[j.id][1])
	if made.get_meta("mesh")!=null:
		var m=MeshInstance3D.new()
		m.mesh=made.get_meta("mesh")
		a.root.add_child(m)
		a.mesh=m.mesh
	a.pieces={}
	a.models=[]
	for slug in made.models:
		for row in made.models[slug]:
			# One node for each piece, so that every piece is as detailed as its own distance needs.
			var m=MeshInstance3D.new()
			m.mesh=Interior.Pieces.get_mesh(slug)
			m.transform=row[0]
			m.lod_bias=.5
			m.visibility_range_end=38.
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			a.root.add_child(m)
			# A rough copy throws the shadow: the lamp redraws it six times over.
			var veil=MeshInstance3D.new()
			veil.mesh=Interior.Pieces.get_rough(slug)
			veil.visibility_range_end=16.
			veil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			veil.visible=false
			m.add_child(veil)
			a.models.append(veil)
			if not a.pieces.has(row[1]): a.pieces[row[1]]=[]
			a.pieces[row[1]].append(m)
	if made.has_meta("glass"):
		var m=MeshInstance3D.new()
		m.mesh=made.get_meta("glass")
		m.material_override=clear
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		a.root.add_child(m)
	var e=a.info.entry
	var out=Vector3(e[1].x,0,e[1].y)
	var along=out.cross(Vector3.UP)*-1.
	a.turn=Basis(along,Vector3.UP,out)
	a.at=Vector3(e[0].x,e[2],e[0].y)
	a.leaf="door" if e[3]=="home" else "glassdoor"
	a.hinge=town.node(a.at-along*.52,a.root)
	a.hinge.basis=a.turn
	porch(a)
	on.append(a)
	if a.tint==null: door_shown(a,false)
	else: hang(a)
	a.hinge.basis=a.turn*Basis(Vector3.UP,smoothstep(0.,1.,a.open)*1.72)
	for k in made.items.size()+made.walls.size():
		# Broken by somebody while the rooms were being made.
		var row=made.items[k] if k<made.items.size() else made.walls[k-made.items.size()]
		var foot=row[5] if k<made.items.size() else row[4]
		if foot!=null and town.mine.air.has(foot):
			wipe(a,row[-2],row[-1])
			lose(a,foot)
func door_foot(a): return town.breaks.foot(a.at+town.relative(a.id))
func door_shown(a,yes):
	# The closed door belongs to the street; while the rooms are open it is swapped for one that moves.
	var base=town.relative(a.id)
	var none=Transform3D(Basis.from_scale(Vector3.ZERO),Vector3(0,-9999,0))
	for r in town.breaks.rows(a.at+base,2.):
		if not r[1][5].has(a.leaf): continue
		var mm=r[1][5][a.leaf].multimesh
		var data=r[1][6][a.leaf]
		for i in mm.instance_count:
			var o=Vector3(data[i*20+3],data[i*20+7],data[i*20+11])
			if o.distance_to(a.at)>.3 or data[i*20+5]==0.: continue
			var t=Transform3D(Basis(Vector3(data[i*20],data[i*20+4],data[i*20+8]),Vector3(data[i*20+1],data[i*20+5],data[i*20+9]),Vector3(data[i*20+2],data[i*20+6],data[i*20+10])),o)
			mm.set_instance_transform(i,t if yes else none)
			if not yes and a.tint==null:
				a.tint=Color(data[i*20+12],data[i*20+13],data[i*20+14])
				hang(a)
func hang(a):
	var row=PackedFloat32Array([1,0,0,.52, 0,1,0,0, 0,0,1,0, a.tint.r,a.tint.g,a.tint.b,1, 0,0,0,0])
	town.many(a.hinge,town.props.meshes[a.leaf],row)
func fresh():
	# A patch of the street was drawn again, with its doors closed.
	for a in on: door_shown(a,false)
func swing(a,dt):
	var here=a.at+town.relative(a.id)
	var want=1. if town.ride<0 and town.pos.distance_to(here)<3.6 or a.get("guest",0.)>0. else 0.
	a.guest=a.get("guest",0.)-dt
	var was=a.open
	a.open=move_toward(a.open,want,dt*2.8)
	if a.open==was: return
	if was==0. and a.tint!=null and town.pos.distance_to(here)<14.: town.action1.play("place",here,-16.,.6)
	a.hinge.basis=a.turn*Basis(Vector3.UP,smoothstep(0.,1.,a.open)*1.72)
	a.hinge.visible=not town.mine.air.has(door_foot(a))
func light():
	# The nearest few lamps give real light.
	var list=[]
	var p=town.pos
	var show=null
	var g0=INF
	for a in on:
		var g=gap_to(a.w,p)
		if g<g0:
			g0=g
			show=a
		if g>9.: continue
		var base=town.relative(a.id)
		for v in a.it.lamps: if absf(v.y-p.y)<4.: list.append([(v+base).distance_to(p),v+base])
	list.sort_custom(func(x,y): return x[0]<y[0])
	var home1=at(p)!=null
	# Furniture throws shadows only in the building the player is in.
	for a in on:
		var mine1=home1 and is_same(a,at(p))
		if a.get("throws",false)==mine1 or not a.has("models"): continue
		a.throws=mine1
		for m in a.models: m.visible=mine1
	for i in bulbs.size():
		var l=bulbs[i]
		l.visible=i<list.size() and list[i][0]<16.
		# Only the lamp nearest to somebody indoors throws a real shadow.
		l.shadow_enabled=i==0 and home1
		if l.visible:
			l.position=list[i][1]
			l.light_energy=lerpf(1.0,1.6,clampf(town.dark_now(),0.,1.))
	if show==null: RenderingServer.global_shader_parameter_set("room_b",Vector4.ZERO)
	else:
		var i=show.info
		var c=i.centre+Vector2(town.relative(show.id).x,town.relative(show.id).z)
		var low=i.entry[2]-1.
		var high=i.roof+2.
		if Interior.count_of(i)>4:
			low=Interior.floor_y(i,maxi(0,show.level-1))
			high=Interior.floor_y(i,show.level+2) if show.level+2<Interior.count_of(i) else i.roof+1.
			if show.level<=1: low=i.entry[2]-1.
		RenderingServer.global_shader_parameter_set("room_a",Vector4(c.x,c.y,i.axis.x,i.axis.y))
		RenderingServer.global_shader_parameter_set("room_b",Vector4(i.half.x+.4,i.half.y+.4,low,high))
# --- standing, walking, bumping
func porch(a):
	# The landing and steps outside the door, the same as they are drawn.
	var i=a.info
	var c=a.it.c
	var width=i.poly[i.entry[4]-1].distance_to(i.poly[i.entry[4]])
	if a.leaf=="door":
		a.deep=2.1 if i.seed%5!=0 else 1.2
		a.wide=clampf(width*.55,2.3,5.5) if i.seed%2 else 2.3
		a.stair=1.5
		var end=i.entry[0]+i.entry[1]*(a.deep+.5)
		a.drop=i.entry[2]-c.height(end)
		a.steps=clampi(ceili(a.drop/.18),0,14)
	elif i.has("step_to"):
		a.deep=.7
		a.wide=2.2
		a.stair=2.2
		a.drop=i.entry[2]-i.step_to
		a.steps=3
		a.tint=Color.WHITE if a.tint==null else a.tint
	else:
		a.deep=1.3
		a.wide=2.2 if i.entry[3]=="plain" else 2.
		a.stair=a.wide
		var end=i.entry[0]+i.entry[1]*1.7
		a.drop=i.entry[2]-c.height(end)
		if a.drop<.12: a.deep=.5
		a.steps=clampi(ceili(a.drop/.18),0,24) if a.drop>.12 else 0
func local(a,p):
	var b=town.relative(a.id)
	return Vector2(p.x-b.x,p.z-b.z)
func doorstep(a,q):
	# Height of the landing or steps under this spot, or null.
	var e=a.info.entry
	var d=q-e[0]
	var z=d.dot(e[1])
	var x=absf(d.dot(e[1].orthogonal()))
	if z<-.25 or x>a.wide*.5: return null
	if z<=a.deep+.05: return e[2]+.03 if x<=a.wide*.5 else null
	if a.steps==0 or x>a.stair*.5 or z>a.deep+a.steps*.28: return null
	return e[2]-a.drop*(z-a.deep)/(a.steps*.28)
func in_door(a,q,y,wide=.36):
	var e=a.info.entry
	var d=q-e[0]
	return absf(d.dot(e[1].orthogonal()))<wide and absf(d.dot(e[1]))<.75 and y>e[2]-.45 and y<e[2]+1.
func at(p):
	# The building whose rooms this spot is in.
	for a in on:
		if p.y<a.info.entry[2]-.7 or p.y>a.info.roof-.4: continue
		var q=local(a,p)
		if in_door(a,q,p.y) or Geometry2D.is_point_in_polygon(q,a.info.poly): return a
	return null
func edge(info,q):
	var best=[INF,q,Vector2.ZERO]
	for k in info.poly.size():
		var u=info.poly[k-1]
		var v=info.poly[k]
		var e=Geometry2D.get_closest_point_to_segment(q,u,v)
		var d=e.distance_to(q)
		if d<best[0]:
			var n=Vector2(v.y-u.y,u.x-v.x).normalized()
			best=[d,e,n if info.reverse else -n]
	return best
func wall_cell(a,e,y):
	var b=town.relative(a.id)
	var m=e[1]+e[2]*.5
	return town.mine.cell(Vector3(m.x+b.x,y,m.y+b.z))
func hit(p,radius):
	# -1: not in a building we know, 0: free, 1: something is in the way.
	for a in on:
		var q=local(a,p)
		var s=doorstep(a,q)
		if s!=null and s-p.y>.6 and s-p.y<2. and not Geometry2D.is_point_in_polygon(q,a.info.poly): return 1
	var a=at(p)
	if a==null: return -1
	return 1 if inside_hit(a,local(a,p),p.y,radius) else 0
func inside_hit(a,q,y,radius):
	var air=town.mine.air
	var open=town.mine.open
	if not in_door(a,q,y):
		var e=edge(a.info,q)
		if e[0]<radius*.6+.2 and not (open.has(wall_cell(a,e,y+.5)) and open.has(wall_cell(a,e,y+1.3))): return true
	for w in a.it.walls:
		if y+1.5<w[2] or y+.3>w[3] or w[4]!=null and air.has(w[4]): continue
		if Geometry2D.get_closest_point_to_segment(q,w[0],w[1]).distance_squared_to(q)<pow(radius*.6+.05,2): return true
	for i in a.it.items:
		if y+1.6<i[3] or y+.35>i[4] or air.has(i[5]): continue
		var d=q-i[0]
		if absf(d.dot(i[1]))<i[2].x+radius*.45 and absf(d.dot(i[1].orthogonal()))<i[2].y+radius*.45: return true
	var h=stair(a,q,y+.4,false)
	if h!=null and h-y>.6 and h-y<1.8: return true
	return false
func stair(a,q,y,below=true):
	# The height of the stairs here: the flight just below, or the next one above.
	var s=a.it.stairs
	if s==null or not a.it.in_stairs(q): return null
	var u=clampf((q-s.o).dot(s.a)/s.long,0.,1.)
	var best=null
	for f in Interior.count_of(a.info)-1:
		var h=lerpf(Interior.floor_y(a.info,f),Interior.floor_y(a.info,f+1),u)
		if below and h<=y and (best==null or h>best): best=h
		if not below and h>y and (best==null or h<best): best=h
	return best
func floor_at(p):
	# What carries a person here, or null when this is not in a building.
	var a=at(p)
	if a==null: return null
	var q=local(a,p)
	var i=a.info
	var best=-INF
	var y=p.y+.5
	var hole=a.it.in_stairs(q)
	for f in Interior.count_of(i):
		var fy=Interior.floor_y(i,f)
		if fy>y or f>0 and hole: continue
		if town.mine.open.has(town.mine.cell(Vector3(p.x,fy-.13,p.z))): continue
		best=maxf(best,fy+.015)
	var h=stair(a,q,y)
	if h!=null: best=maxf(best,h+.02)
	for t in a.it.items:
		if t[4]>p.y+.2 or t[4]<best or town.mine.air.has(t[5]): continue
		var d=q-t[0]
		if absf(d.dot(t[1]))<t[2].x and absf(d.dot(t[1].orthogonal()))<t[2].y: best=t[4]
	return best
func step_at(p):
	# The landing outside a door.
	var best=-INF
	for a in on:
		var h=doorstep(a,local(a,p))
		if h!=null and h<=p.y+.62: best=maxf(best,h)
	return best
func low(p):
	var a=at(p)
	if a==null or a.it.in_stairs(local(a,p),.1): return false
	var f=level_of(a.info,p.y)
	return p.y+1.78>a.it.top_of(f) and not town.mine.open.has(town.mine.cell(Vector3(p.x,a.it.top_of(f)+.1,p.z)))
func owns(w):
	return on.any(func(a): return w.size()>6 and is_same(a.info,w[6]))
func unstick(dt):
	# Stood where a table or wall has appeared: moved to the nearest clear spot.
	if hit(town.pos,.26)!=1:
		stuck=0.
		return
	stuck+=dt
	if stuck<.25: return
	stuck=0.
	for r in range(1,16):
		for k in 12:
			var p=town.pos+Vector3(cos(k*TAU/12.),0,sin(k*TAU/12.))*r*.2
			if hit(p,.32)==0:
				town.pos=p
				return
# --- breaking what is inside
func things(a):
	var out=[]
	for i in a.it.items: out.append([i[5],i[0],i[1],i[2],i[3],i[4],i[-2],i[-1],i[6]])
	for w in a.it.walls:
		if w[4]!=null: out.append([w[4],(w[0]+w[1])*.5,w[0].direction_to(w[1]),Vector2(w[0].distance_to(w[1])*.5,.05),w[2],w[3],w[-2],w[-1],"wall"])
	return out
func find(from,dir,far):
	var best=null
	for a in on:
		if gap_to(a.w,from)>far: continue
		var base=town.relative(a.id)
		var o=from-base
		for t in things(a):
			if town.mine.air.has(t[0]): continue
			var mid=Vector3(t[1].x,(t[4]+t[5])*.5,t[1].y)
			if mid.distance_to(o)>far+4.: continue
			var turn=Basis(Vector3(t[2].x,0,t[2].y),Vector3.UP,Vector3(-t[2].y,0,t[2].x))
			var size=Vector3(t[3].x*2.,t[5]-t[4],t[3].y*2.)
			var h=AABB(-size*.5,size).intersects_ray(turn.transposed()*(o-mid),turn.transposed()*dir)
			if h==null: continue
			var d=(turn*h+mid-o).dot(dir)
			if d<0. or d>far: continue
			far=d
			var n=Vector3.ZERO
			for k in 3: if absf(absf(h[k])-size[k]*.5)<.01: n[k]=signf(h[k])
			best={"far":d,"at":from+dir*d,"normal":(turn*n).normalized() if n!=Vector3.ZERO else -dir,"c":t[0],"kind":6 if t[8]=="wall" else 9,"thing":t[8],"mid":mid+base}
	return best
func gone(c):
	# This piece was broken, here or by another player.
	for a in on:
		for t in things(a):
			if t[0]==c:
				wipe(a,t[6],t[7])
				lose(a,c)
func lose(a,foot):
	for n in a.get("pieces",{}).get(foot,[]): n.visible=false
func wipe(a,from,to):
	if to<=from or not a.has("mesh"): return
	var none=PackedByteArray()
	none.resize((to-from)*12)
	a.mesh.surface_update_vertex_region(0,from*12,none)
func blast(p,r):
	for a in on:
		if gap_to(a.w,p)>r: continue
		var base=town.relative(a.id)
		for t in things(a):
			var mid=Vector3(t[1].x,(t[4]+t[5])*.5,t[1].y)+base
			if mid.distance_to(p)<r+.5 and not town.mine.air.has(t[0]): town.mine.vanish(t[0])
func ray(from,to):
	# For bullets: [share of the way, normal] of the first thing indoors.
	var d=to-from
	var long=d.length()
	var best=null
	if on.is_empty() or long<.01: return null
	var h=find(from,d/long,minf(long,60.))
	if h!=null: best=[h.far/long,h.normal]
	return best
