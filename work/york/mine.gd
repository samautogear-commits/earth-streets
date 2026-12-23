extends Node3D
# The whole world as one metre blocks: ground, roads, buildings, rock, caves and ores.
# Nothing is stored until it is dug. A block is Vector3i(round x, floor y, round z) in world metres.
const DIR=[Vector3i.LEFT,Vector3i.RIGHT,Vector3i.DOWN,Vector3i.UP,Vector3i.FORWARD,Vector3i.BACK]
const W=128
const T=64
const HOLLOW=-1
const NAMES={1:"Grass",2:"Dirt",3:"Stone",5:"Brick",6:"Concrete",8:"Asphalt",9:"Wood",10:"Coal",11:"Copper",12:"Iron",13:"Gold",14:"Diamond",20:"Bedrock"}
const HARD={1:.7,2:.6,3:1.1,5:1.3,6:1.2,8:.9,9:1.1,10:1.2,11:1.5,12:1.7,13:1.9,14:2.6}
const SOUND={1:"dirt",2:"dirt",9:"wood",11:"metal",12:"metal",13:"metal",14:"metal"}
const DUST={1:Color(.22,.17,.10),2:Color(.24,.17,.11),3:Color(.36,.35,.34),5:Color(.42,.19,.13),6:Color(.55,.54,.52),8:Color(.13,.13,.14),9:Color(.40,.27,.16),10:Color(.06,.06,.07),11:Color(.62,.33,.20),12:Color(.52,.42,.36),13:Color(.80,.60,.16),14:Color(.42,.78,.82)}
const REACH=7.
const PICKS=["Bare hands","Stone pickaxe","Iron pickaxe","Diamond pickaxe"]
var town
var regions={}
var stock={}
var pick=0
var air={}
var open={}
var cols={}
var kinds={}
var heights={}
var frontier=[]
var parked=[]
var parked_at=Vector3.INF
var sections={}
var meshes={}
var dirty={}
var mask=Image.create(1024,1024,false,Image.FORMAT_R8)
var texture
var origin=Vector3i(999999,0,0)
var shown=true
var stale=false
var lamp=OmniLight3D.new()
var mat=ShaderMaterial.new()
var crack=MeshInstance3D.new()
var crack_mat=ShaderMaterial.new()
var cave_a=FastNoiseLite.new()
var cave_b=FastNoiseLite.new()
var hall=FastNoiseLite.new()
var aim=null
var progress=0.
var beat=0.
var got=[]
func setup(owner):
	town=owner
	add_child(lamp)
	lamp.light_color=Color("ffe2bc")
	lamp.omni_range=17.
	lamp.omni_attenuation=1.25
	lamp.light_energy=2.6
	lamp.hide()
	mat.shader=preload("res://voxel.gdshader")
	crack_mat.shader=preload("res://crack.gdshader")
	crack.mesh=BoxMesh.new()
	crack.mesh.size=Vector3.ONE*1.012
	crack.material_override=crack_mat
	crack.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crack.hide()
	add_child(crack)
	for n in [cave_a,cave_b,hall]:
		n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_type=FastNoiseLite.FRACTAL_NONE
	cave_a.seed=71
	cave_b.seed=1972
	hall.seed=404
	cave_a.frequency=.030
	cave_b.frequency=.030
	hall.frequency=.021
	texture=ImageTexture.create_from_image(mask)
	RenderingServer.global_shader_parameter_set("cut_map",texture)
	switch_region()
# --- what the world is made of
func cell(p): return Vector3i(roundi(p.x),floori(p.y),roundi(p.z))
func middle(c): return Vector3(c.x,c.y+.5,c.z)
func height(x,z):
	var k=Vector2i(x,z)
	if not heights.has(k): heights[k]=town.land_y(Vector3(x,0,z))
	return heights[k]
func rooms(w): return w!=null and w.size()>6 and w[6]!=null and w[6].has("entry")
func matter(p,w):
	# The block of a building's wall, floor or roof at this exact spot, or null where there is only air.
	var i=w[6]
	var a={"id":w[4]}
	var q=town.indoors.local(a,p)
	var e=town.indoors.edge(i,q)
	if e[0]<=.2:
		var m=i.poly[i.entry[4]-1]
		var s=(q-i.entry[0]).dot(i.entry[1])
		if absf(s)<.25 and absf((q-i.entry[0]).dot(i.entry[1].orthogonal()))<.55 and p.y>i.entry[2] and p.y<i.entry[2]+2.16: return null
		return town.indoors.wall_cell(a,e,p.y)
	if p.y>i.roof-.12: return cell(p)
	for f in Rooms.count_of(i):
		var y=Rooms.floor_y(i,f)-.13
		if absf(p.y-y)<=.14:
			var home=town.indoors.at(p+Vector3.UP*.5)
			if f>0 and home!=null and home.it.in_stairs(q): return null
			return cell(Vector3(p.x,y,p.z))
	return null
const Rooms=preload("res://interior.gd")
func beside(p):
	# A building whose wall is within reach of this block, though its middle is outside.
	for w in town.nearby_shapes(p):
		if rooms(w) and p.y<w[2] and p.y>w[1]-.6 and w[0].grow(.75).has_point(Vector2(p.x,p.z)) and rim(Vector2(p.x,p.z),w)<.72: return w
	return null
func lot(p):
	# The building this point is inside of, if any.
	var q=Vector2(p.x,p.z)
	if absf(p.x-town.york.x)<410 and absf(p.z-town.york.z)<410:
		for w in town.york_lots:
			if p.y<w[2] and p.y>w[1]-.6 and w[0].has_point(q) and Geometry2D.is_point_in_polygon(q,w[3]): return w
	for w in town.nearby_shapes(p):
		if p.y<w[2] and p.y>w[1]-.6 and w[0].has_point(q) and p.y<town.roof_top(w,q) and Geometry2D.is_point_in_polygon(q,w[3]): return w
	return null
func rim(q,w):
	var best=INF
	for k in w[3].size(): best=minf(best,q.distance_to(Geometry2D.get_closest_point_to_segment(q,w[3][k-1],w[3][k])))
	return best
func info(c):
	# 0 open air, HOLLOW a cave or a room, anything else the material.
	var k=kinds.get(c)
	if k==null:
		k=work_out(c)
		kinds[c]=k
	return k
func work_out(c):
	var h=height(c.x,c.z)
	var p=middle(c)
	if p.y>h:
		var w:Variant=lot(p)
		if w==null:
			w=beside(p)
			if w==null: return 6 if bridge(p,.5)!=null else 0
			return 9 if w[6].cellw==2.9 and w[6].r>.3 else 5
		if rooms(w):
			var i=w[6]
			var wood=9 if i.cellw==2.9 and i.r>.3 else 5
			if rim(Vector2(p.x,p.z),w)<=1.21: return wood
			if p.y>i.roof-.62: return 9 if i.cellw==2.9 else 6
			for f in Rooms.count_of(i): if floori(Rooms.floor_y(i,f)-.13)==c.y: return 9 if i.cellw==2.9 else 6
			return 0
		var level=posmod(c.y-floori(maxf(w[1],h)),4)
		var top=town.roof_top(w,Vector2(p.x,p.z))-1.
		if rim(Vector2(p.x,p.z),w)>1. and level!=3 and p.y<top: return HOLLOW
		return 6 if level==3 or p.y>=top else 5
	var depth=h-p.y
	if depth>5.:
		var a=cave_a.get_noise_3d(p.x,p.y*1.5,p.z)
		var b=cave_b.get_noise_3d(p.x,p.y*1.5,p.z)
		if a*a+b*b<.011 or hall.get_noise_3d(p.x,p.y*2.,p.z)>.60: return HOLLOW
	if depth<=1.:
		var t=town.chunks.get(town.tile_coord(p))
		if t!=null:
			var q=p-town.relative(town.tile_coord(p))
			if t[0].road(Vector2(q.x,q.z)): return 8
		return 1 if lot(Vector3(p.x,h+.5,p.z))==null else 6
	if depth<=3.6: return 2
	# Ores lie in small veins, better ones deeper.
	var vein=hash(Vector3i(floori(c.x/3.),floori(c.y/3.),floori(c.z/3.)))%1000
	if hash(c)%100<58:
		if depth>18. and vein<16: return 14
		if depth>11. and vein<44: return 13
		if depth>5. and vein<112: return 12
		if vein>=112 and vein<176: return 11
		if vein>=176 and vein<262: return 10
	return 3
func owner_of(p):
	if p.y>town.land_y(p):
		var w=lot(p)
		if rooms(w):
			var m=matter(p,w)
			if m!=null: return m
		elif w==null and bridge(p)!=null: return cell(p)
	return ground_owner(p)
func ground_owner(p):
	# The sliver between the last whole block and the real surface belongs to the block below it.
	var c=cell(p)
	if p.y<town.land_y(p) and c.y+.5>height(c.x,c.z): c.y-=1
	return c
func solid_at(p):
	var c=owner_of(p)
	if open.has(c): return false
	if p.y<town.land_y(p): return true
	var w=lot(p)
	if rooms(w): return matter(p,w)!=null
	if w==null and beside(p)!=null: return false
	if w==null: return bridge(p)!=null
	return info(c)!=0
func bridge(p,grow=0.):
	# Bridges are blocks too: decks, parapets and the columns under them.
	var t=town.chunks.get(town.tile_coord(p))
	if t==null or t[0].decks.is_empty(): return null
	return t[0].bridge_at(p-town.relative(town.tile_coord(p)),grow)
func gone(p,y): return open.has(cell(Vector3(p.x,y-.5,p.z)))
# --- where a person can stand and walk
func open_near(p):
	if open.is_empty(): return false
	if p.y<town.land_y(p)-1.3: return true
	var c=cell(p+Vector3.UP*.4)
	for y in [0,1]:
		if open.has(c+Vector3i(0,y,0)): return true
		for d in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			if open.has(c+d+Vector3i(0,y,0)): return true
	return false
func solid(p,r):
	r=minf(r,.26)
	for y in [.56,1.05,1.66]:
		for a in 8:
			if solid_at(p+Vector3(cos(a*PI*.25)*r,y,sin(a*PI*.25)*r)): return true
	return false
func low_roof(p): return not open.is_empty() and open_near(p) and solid_at(p+Vector3.UP*1.8)
func base(p,y):
	if open.is_empty(): return y
	var q=p+Vector3.UP*.4
	var k=cell(q)
	var deep=p.y<town.land_y(p)-1.3
	if not deep and not open.has(k) and not cols.has(Vector2i(k.x,k.z)): return y
	if not deep and not open.has(k) and info(k)!=0: return y
	var h=height(k.x,k.z)
	for i in 90:
		var c=Vector3i(k.x,k.y-i,k.z)
		if open.has(c): continue
		var what=info(c)
		if what==0:
			# Still in the open air: the next one down may be the surface block.
			if not open.has(c-Vector3i(0,1,0)) and info(c-Vector3i(0,1,0))!=0 and c.y-.5<h: return maxf(town.land_y(p),float(c.y)) if c.y+.5>h else float(c.y)
			continue
		return c.y+1.
	return p.y
func ray(from,dir,far):
	# For bullets: only answers where the world has been opened up.
	if open.is_empty(): return null
	if not open_near(from-Vector3.UP):
		var any=false
		for i in 12:
			if open.has(cell(from+dir*far*minf(1.,(i+1)/12.*minf(1.,40./far)))): any=true
		if not any: return null
	var h=find(from,dir,minf(far,45.),.12)
	if h==null: return null
	return {"far":h.far,"at":h.at,"normal":h.normal,"what":{"dirt":"dirt","wood":"wood","metal":"metal"}.get(SOUND.get(h.kind,"stone"),"brick")}
func find(from,dir,far,step=.07):
	var t=.12
	while t<far:
		var p=from+dir*t
		if solid_at(p):
			var c=owner_of(p)
			var n=Vector3.UP
			var back=from+dir*(t-step)
			for axis in 3:
				var q=back
				q[axis]=p[axis]
				if solid_at(q):
					n=Vector3.ZERO
					n[axis]=-signf(dir[axis])
					break
			return {"far":t,"at":p,"normal":n,"c":c,"kind":info(c) if info(c)>0 else 3}
		t+=step
	return null
# --- digging
func vanish(c):
	# Something standing on the ground is gone: only its foot is remembered.
	air[c]=true
	remember(c)
	if c.y<-2000:
		town.indoors.gone(c)
		return
	town.breaks.hide(c)
	paint_mask(c)
	stale=true
func settle(c):
	# A block found missing, from an old save or another player.
	air[c]=true
	if c.y<-2000:
		town.indoors.gone(c)
		return
	paint_mask(c)
	stale=true
	if info(c)==0:
		town.breaks.hide(c)
		return
	cols[Vector2i(c.x,c.z)]=true
	expose(c)
func take(c,quiet=false):
	# Removes one block for good.
	var k=info(c)
	if air.has(c) or k==20: return 0
	air[c]=true
	remember(c)
	expose(c)
	cols[Vector2i(c.x,c.z)]=true
	paint_mask(c)
	stale=true
	if not quiet: gain(k)
	# A bridge deck is one piece from top to bottom, with the railing on it.
	var p=middle(c)
	if k==6 and p.y>height(c.x,c.z) and not quiet_column:
		var b=bridge(p,.5)
		if b!=null and b[1]-b[0]<3.:
			quiet_column=true
			for y in range(floori(b[0]-.5),floori(b[1]+.3)+1):
				var u=Vector3i(c.x,y,c.z)
				if not air.has(u):
					if info(u)==6: take(u,true)
					elif info(u)==0: vanish(u)
			quiet_column=false
	return maxi(0,k)
var quiet_column=false
func gain(k,n=1):
	if k<=0 or not NAMES.has(k): return
	var id=2 if k==1 else k
	stock[id]=stock.get(id,0)+n
	got.append([id,n,2.4])
	if got.size()>5: got.pop_front()
func remember(c):
	var p=middle(c)
	var t=town.tile_coord(p)
	if not regions.has(t): regions[t]=PackedVector3Array()
	regions[t].append(p-town.relative(t))
	town.net.dug(t,p-town.relative(t))
func dug_by_others(t,list):
	# Blocks another player has taken out. The same block is never counted twice.
	var here=town.chunks.has(t) and not waiting.has(t)
	if not regions.has(t): regions[t]=PackedVector3Array()
	var all=regions[t]
	if here:
		for p in list:
			var c=cell(p+town.relative(t))
			if air.has(c): continue
			all.append(p)
			settle(c)
	else:
		var seen={}
		for p in all: seen[Vector3i((p*2.).round())]=true
		for p in list:
			var k=Vector3i((p*2.).round())
			if seen.has(k): continue
			seen[k]=true
			all.append(p)
		if absi(t.x-town.anchor.x)<=4 and absi(t.y-town.anchor.y)<=4: waiting[t]=true
	regions[t]=all
func expose(c):
	if open.has(c): return
	open[c]=true
	var s=Vector3i(c.x>>3,c.y>>3,c.z>>3)
	if not sections.has(s): sections[s]=[]
	sections[s].append(c)
	dirty[s]=true
	for d in DIR:
		var q=c+d
		dirty[Vector3i(q.x>>3,q.y>>3,q.z>>3)]=true
	frontier.append(c)
func spread():
	# Rooms and caves appear as they are opened, a few blocks each frame.
	if town.pos.distance_squared_to(parked_at)>25.:
		parked_at=town.pos
		frontier.append_array(parked)
		parked.clear()
	var stop=Time.get_ticks_usec()+1500
	var here=Vector3i(town.pos)
	while frontier.size() and Time.get_ticks_usec()<stop:
		var c=frontier.pop_back()
		var gap=c-here
		if gap.x*gap.x+gap.y*gap.y*2+gap.z*gap.z>900:
			parked.append(c)
			continue
		for d in DIR:
			var q=c+d
			if not open.has(q) and info(q)==HOLLOW: expose(q)
func blast(p,r):
	if town.room!=null: return
	town.breaks.blast(p,r)
	town.indoors.blast(p,r)
	fell_near(p,r)
	var hit=0
	var c0=cell(p)
	var n=ceili(r)
	for x in range(-n,n+1):
		for y in range(-n,n+1):
			for z in range(-n,n+1):
				var c=c0+Vector3i(x,y,z)
				if (middle(c)-p).length()>r+(hash(c)%60)*.01-.3 or info(c)<=0 or air.has(c): continue
				var k=take(c,true)
				if k and hit<26:
					hit+=1
					town.action1.throw(middle(c),(middle(c)-p).normalized()*randf_range(4,11)+Vector3.UP*randf_range(2,7),Vector3.ONE*randf_range(.10,.34),DUST.get(k,Color.GRAY))
func ram(p,dir,power): blast(p+dir*.7,clampf(power*.085,1.1,2.8))
func reach(): return town.pos+Vector3.UP*1.56
func look(): return -Basis.from_euler(Vector3(town.pitch,town.yaw,0)).z
func can_dig(): return town.page=="" and town.room==null and town.ride<0 and town.gun<0 and not town.skateboard and town.aboard==null and not town.play.drone and not town.edit.visible and town.input_delay<=0.
func dig(from=null,dir=null):
	# One whole block at once, for checks and tools.
	var h=find(reach() if from==null else from,look() if dir==null else dir,5.2)
	if h!=null: take(h.c)
	return h
func swing(dt):
	var on=can_dig() and town.Keys.held("foot","remove") and town.target<0
	if not on:
		aim=null
		progress=0.
		crack.hide()
		return
	var from=reach()
	var dir=look()
	var h=find(from,dir,REACH)
	var tree=trunk(from,dir,h.far if h!=null else REACH)
	if tree!=null: h=tree
	var thing=town.breaks.find(from,dir,minf(REACH,h.far+.35 if h!=null else REACH))
	if thing!=null: h=thing
	thing=town.indoors.find(from,dir,minf(REACH,h.far if h!=null else REACH))
	if thing!=null: h=thing
	var car=town.action1.shot_vehicle(from,dir,minf(4.5,h.far if h!=null else 4.5))
	if car!=null: h={"far":car[0],"at":from+dir*car[0],"normal":car[3],"c":Vector3i.ZERO,"kind":12,"e":car[1]}
	if h==null or h.kind==20:
		aim=null
		progress=0.
		crack.hide()
		if h!=null: town.note("Bedrock   •   Too hard to mine")
		return
	if aim==null or aim.c!=h.c or aim.has("tree")!=h.has("tree"): progress=0.
	aim=h
	var speed=[1.6,2.8,4.6,8.][pick]
	progress+=dt*speed/HARD.get(h.kind,1.)
	beat-=dt
	var tone=SOUND.get(h.kind,"stone")
	if beat<=0.:
		beat=.23
		town.action1.play("dig_"+tone,h.at,-3.,randf_range(.9,1.1))
		for i in 3: town.action1.throw(h.at+h.normal*.05,h.normal*randf_range(.6,2.)+Vector3(randf_range(-1,1),randf_range(.4,2.),randf_range(-1,1)),Vector3.ONE*randf_range(.02,.05),DUST.get(h.kind,Color.GRAY))
		if h.has("e"): town.action1.hurt(h.e,2.5*speed,h.at)
	crack.visible=not h.has("e") and not h.has("tree") and not h.has("thing")
	crack.position=middle(h.c)
	crack_mat.set_shader_parameter("much",clampf(progress,0.,1.))
	if progress<1. or h.has("e"): return
	progress=0.
	town.action1.play("break",h.at,-2.)
	town.action1.puff(4,h.at,h.normal*.6,.35,1.2,.8,DUST.get(h.kind,Color.GRAY))
	for i in 9: town.action1.throw(h.at,h.normal*randf_range(.5,2.2)+Vector3(randf_range(-1.6,1.6),randf_range(.5,3.),randf_range(-1.6,1.6)),Vector3.ONE*randf_range(.04,.12),DUST.get(h.kind,Color.GRAY))
	if h.has("tree"): fell(h.tree)
	elif h.has("thing"):
		town.breaks.smash(h)
		gain(h.kind)
	else: take(h.c)
	aim=null
# --- trees
func trunk(from,dir,far):
	for i in int(minf(far,REACH)/.12):
		var p=from+dir*i*.12
		var id=town.tile_coord(p)
		if not town.chunks.has(id): return null
		var c=town.chunks[id][0]
		var q=p-town.relative(id)
		var size=town.side/c.CELLS
		for t in c.tree_cells.get(Vector2i(int(q.x/size),int(q.z/size)),[]):
			var v=c.tree_p[t]
			if Vector2(v.x-q.x,v.z-q.z).length()<.2+c.tree_h[t]*.012 and q.y<v.y+c.tree_h[t]*.6: return {"far":i*.12,"at":p,"normal":-dir,"c":Vector3i(t,0,0),"kind":9,"tree":[id,Vector2i(int(q.x/size),int(q.z/size)),t]}
	return null
func fell_near(p,r):
	# Trees caught in a blast come down as well.
	var id=town.tile_coord(p)
	if not town.chunks.has(id): return
	var c=town.chunks[id][0]
	var q=p-town.relative(id)
	var size=town.side/c.CELLS
	var k=Vector2i(int(q.x/size),int(q.z/size))
	for x in range(-1,2):
		for y in range(-1,2):
			for t in c.tree_cells.get(k+Vector2i(x,y),[]).duplicate():
				var v=c.tree_p[t]
				if Vector2(v.x-q.x,v.z-q.z).length()<r+.3 and q.y<v.y+c.tree_h[t]*.6+r: fell([id,k+Vector2i(x,y),t])
var chips={}
func chip(from,dir,far,power):
	# A bullet: whatever it meets cracks, and breaks after a few hits.
	var h=find(from,dir,minf(far+.6,160.),.12)
	if h!=null and h.far>far+.6: h=null
	var top=h.far+.3 if h!=null else far+.4
	var near=from+dir*maxf(0.,top-6.)
	var t=town.breaks.find(near,dir,minf(6.,top))
	if t!=null: h=t
	t=town.indoors.find(near,dir,minf(6.,top))
	if t!=null: h=t
	if h==null: return
	var n=chips.get(h.c,0.)+power/HARD.get(h.kind,1.)
	if n<1.:
		if chips.size()>300: chips.clear()
		chips[h.c]=n
		return
	chips.erase(h.c)
	town.action1.play("break",h.at,-6.)
	for i in 7: town.action1.throw(h.at,h.normal*randf_range(.5,2.5)+Vector3(randf_range(-1.5,1.5),randf_range(.4,2.6),randf_range(-1.5,1.5)),Vector3.ONE*randf_range(.04,.14),DUST.get(h.kind,Color.GRAY))
	if h.has("thing"): town.breaks.smash(h)
	else: take(h.c,true)
func fell(row):
	var c=town.chunks[row[0]][0]
	var v=c.tree_p[row[2]]
	var h=c.tree_h[row[2]]
	c.tree_cells[row[1]].erase(row[2])
	var k=Vector2i(floori(v.x/8.),floori(v.z/8.))
	c.posts[k]=c.posts.get(k,[]).filter(func(w): return Vector2(w.x,w.y).distance_to(Vector2(v.x,v.z))>.05)
	town.redraw_trees(row[0],row[1])
	var at=town.relative(row[0])+v
	# The tree itself goes over and breaks up.
	var n=MeshInstance3D.new()
	n.mesh=town.tree_types[c.tree_k[row[2]]]
	add_child(n)
	n.transform=Transform3D(Basis(Vector3.UP,v.x+2*v.z).scaled_local(Vector3(h*.95,h,h*.95)),at)
	var side1=look().cross(Vector3.UP).normalized()
	var start=n.basis
	var t=create_tween()
	t.tween_method(func(a): n.basis=Basis(side1,-a)*start,0.,PI*.47,1.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func(): town.action1.play("crash",at,-9.,.6))
	t.tween_interval(6.)
	t.tween_callback(n.queue_free)
	gain(9,maxi(3,int(h*.6)))
# --- crafting
const RECIPES=[
	["Stone pickaxe","Mines twice as fast",{9:2,3:3},"pick",1],
	["Iron pickaxe","Mines three times as fast",{9:2,12:3},"pick",2],
	["Diamond pickaxe","Mines five times as fast",{9:2,14:3},"pick",3],
	["Torch","Light for caves",{9:1,10:1},"item","Torch"],
	["Lantern","A bright street lantern",{12:2,10:1},"item","Lantern"],
	["Dynamite","Blows a big hole after three seconds",{2:2,10:3},"item","TNT"],
	["Bench","A place to sit",{9:3},"item","Bench"],
	["Cedar crate","A sturdy wooden box",{9:2},"item","Cedar crate"],
	["Planter","Flowers in clay",{2:2,5:1},"item","Planter"],
	["Block of Iron","Solid metal block",{12:4},"item","Block of Iron"],
	["Block of Gold","Solid gold block",{13:4},"item","Block of Gold"],
	["Block of Diamond","The finest block there is",{14:4},"item","Block of Diamond"],
	["Rifle","A real rifle from your own metal",{12:5,9:2,10:2},"gun",50],
	["Dirt bike","Parked beside you",{12:6,11:3,10:2},"car",0],
	["Sell gold","Cash in one gold for $250",{13:1},"cash",250],
	["Sell diamond","Cash in one diamond for $1,000",{14:1},"cash",1000]]
func can_make(r):
	for k in r[2]: if stock.get(k,0)<r[2][k]: return false
	return not (r[3]=="pick" and pick>=r[4])
func craft(i=-1):
	if i<0:
		town.menus.open("craft",false)
		return false
	var r=RECIPES[i]
	if not can_make(r):
		town.action1.play("dry",null,-8.)
		return false
	for k in r[2]: stock[k]-=r[2][k]
	match r[3]:
		"pick": pick=r[4]
		"cash": town.play.cash+=r[4]
		"gun": town.carry(r[4])
		"car":
			var at=town.pos+town.forward()*4.
			at.y=town.land_y(at)
			town.customize(r[4],at,town.yaw+PI*.5)
		"item":
			for row in town.entries[3]:
				if row[0]==r[4]:
					town.recent(row[1])
					town.bar_icons()
					town.building=true
					town.gun=-1
					break
	town.action1.play("place",null,-2.)
	return true
func counts(): return stock.duplicate()
# --- drawing
func switch_region():
	air.clear()
	cols.clear()
	kinds.clear()
	heights.clear()
	open.clear()
	frontier.clear()
	parked.clear()
	sections.clear()
	dirty.clear()
	for n in meshes.values(): n.queue_free()
	meshes.clear()
	waiting.clear()
	for t in regions: if regions[t] is PackedVector3Array and absi(t.x-town.anchor.x)<=4 and absi(t.y-town.anchor.y)<=4: waiting[t]=true
	origin=Vector3i(999999,0,0)
	stale=true
var waiting={}
func load_tiles():
	# Old digging comes back once its piece of the world has loaded.
	for t in waiting.keys():
		if not town.chunks.has(t): continue
		waiting.erase(t)
		for p in regions[t]:
			settle(cell(p+town.relative(t)))
		origin=Vector3i(999999,0,0)
func forget_tile(t):
	# The land there was unloaded: heights are no longer known.
	if regions.has(t): waiting[t]=true
	heights.clear()
	kinds.clear()
func paint_mask(c):
	var u=c-origin
	if u.x<0 or u.y<0 or u.z<0 or u.x>=W or u.y>=T or u.z>=W: return
	mask.set_pixel(u.x+(u.y&7)*W,u.z+(u.y>>3)*W,Color.WHITE)
func window():
	var here=cell(town.pos)
	var want=here-Vector3i(W/2,T/2+4,W/2)
	if (want-origin).length_squared()<400: return
	origin=want
	mask.fill(Color.BLACK)
	for c in air: paint_mask(c)
	stale=true
func _process(dt):
	if town.chunks.is_empty(): return
	load_tiles()
	swing(dt)
	for g in got: g[2]-=dt
	while got.size() and got[0][2]<=0.: got.pop_front()
	var p=town.pos
	lamp.visible=town.room==null and not open.is_empty() and (p.y<town.land_y(p)-1.5 or open.has(cell(p+Vector3.UP)) and lot(p+Vector3.UP)!=null)
	if lamp.visible: lamp.position=p+Vector3.UP*1.9-look()*.2
	if open.is_empty():
		if shown:
			shown=false
			RenderingServer.global_shader_parameter_set("cut_origin",Vector3(0,-99999,0))
		return
	spread()
	window()
	if stale or not shown:
		stale=false
		shown=true
		texture.update(mask)
		RenderingServer.global_shader_parameter_set("cut_origin",Vector3(origin))
	var stop=Time.get_ticks_usec()+2500
	while dirty.size() and Time.get_ticks_usec()<stop:
		var best=null
		var near=INF
		var tried=0
		for s in dirty:
			var gap=(Vector3(s)*8.+Vector3.ONE*4.).distance_squared_to(p)
			if gap<near:
				near=gap
				best=s
			tried+=1
			if tried>60: break
		dirty.erase(best)
		draw_section(best)
func thin(c,q,x,y,z,w):
	# The cut edge of a real wall or floor: as thick as the wall is, not a whole block.
	var v=Vector3(c.x-.5+x,c.y+y,c.z-.5+z)
	var i=w[6]
	var a={"id":w[4]}
	var s=town.indoors.local(a,v)
	var m=middle(q)
	var e=town.indoors.edge(i,s)
	if rim(Vector2(m.x,m.z),w)<=1.21 or not Geometry2D.is_point_in_polygon(s,i.poly):
		var deep=e[0] if Geometry2D.is_point_in_polygon(s,i.poly) else 0.
		var to=e[1]+e[2]*clampf(deep,0.,.2)
		v.x+=to.x-s.x
		v.z+=to.y-s.y
	elif v.y<i.roof-.7:
		for f in Rooms.count_of(i):
			var fy=Rooms.floor_y(i,f)
			if floori(fy-.13)==c.y: v.y=fy-.005 if y==1 else fy-.14
	if v.y>i.roof-.3: v.y=minf(v.y,town.roof_top(w,Vector2(v.x,v.z)))
	return v
func corner(c,x,y,z,flat,roof,w):
	# Where the block meets the real surface it follows the surface.
	var v=Vector3(c.x-.5+x,c.y+y,c.z-.5+z)
	if w!=null:
		var q=Vector2(v.x,v.z)
		if not Geometry2D.is_point_in_polygon(q,w[3]):
			var best=INF
			var to=q
			for k in w[3].size():
				var near=Geometry2D.get_closest_point_to_segment(q,w[3][k-1],w[3][k])
				if near.distance_squared_to(q)<best:
					best=near.distance_squared_to(q)
					to=near
			if best<.55:
				v.x=to.x
				v.z=to.y
		if y==1 and roof: v.y=town.roof_top(w,Vector2(v.x,v.z))
	elif y==1 and flat: v.y=town.land_y(v)
	if y==0:
		# Floors indoors lie on the ground itself.
		var g=town.land_y(v)
		if absf(v.y-g)<.55 and w!=null: v.y=g+.03
	return v
const FACE=[[[0,0,0],[0,1,0],[0,1,1],[0,0,1]],[[1,0,1],[1,1,1],[1,1,0],[1,0,0]],[[0,0,1],[1,0,1],[1,0,0],[0,0,0]],[[0,1,0],[1,1,0],[1,1,1],[0,1,1]],[[1,0,0],[1,1,0],[0,1,0],[0,0,0]],[[0,0,1],[0,1,1],[1,1,1],[1,0,1]]]
func draw_section(s):
	var v=PackedVector3Array()
	var n=PackedVector3Array()
	var col=PackedColorArray()
	for c in sections.get(s,[]):
		var h=height(c.x,c.z)
		var p=middle(c)
		var up=c+Vector3i(0,1,0)
		var flat=not open.has(up) and info(up)==0
		var w=lot(p) if p.y>h else null
		var light=clampf(1.-(h-p.y-.5)/5.5,0.,1.) if w==null else .45
		# A wall is one skin: digging through it leads outside, not to another layer.
		var face1:Variant=null
		var w0:Variant=w if w!=null else beside(p)
		if p.y>h and rooms(w0) and rim(Vector2(p.x,p.z),w0)<=1.21:
			face1=town.indoors.edge(w0[6],town.indoors.local({"id":w0[4]},p))[2]
			w=w0
		var span1=bridge(p,.5) if p.y>h and w==null and w0==null else null
		for d in 6:
			var q=c+DIR[d]
			if open.has(q): continue
			if span1!=null and DIR[d].y!=0 and span1[1]-span1[0]<3.: continue
			if face1!=null and absf(face1.x*DIR[d].x+face1.y*DIR[d].z)>.5: continue
			var k=info(q)
			if k==0: continue
			if k==HOLLOW: k=31
			var at=[]
			if span1!=null:
				for f in FACE[d]: at.append(Vector3(c.x-.5+f[0],clampf(c.y+f[1],span1[0],maxf(span1[0],span1[1]-.01)),c.z-.5+f[2]))
			else:
				for f in FACE[d]: at.append(corner(c,f[0],f[1],f[2],flat,flat,w) if not rooms(w) else thin(c,q,f[0],f[1],f[2],w))
			var out=Vector3(-DIR[d])
			var tint=Color(k/32.,light,(hash(q)%256)/255.)
			for j in [0,1,2,0,2,3]:
				v.append(at[j])
				n.append(out)
				col.append(tint)
	if v.is_empty():
		if meshes.has(s):
			meshes[s].queue_free()
			meshes.erase(s)
		return
	if not meshes.has(s):
		meshes[s]=MeshInstance3D.new()
		add_child(meshes[s])
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_COLOR]=col
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	m.surface_set_material(0,mat)
	meshes[s].mesh=m
func draw(ui):
	# What was just picked up, beside the hotbar, and a small ring while mining.
	if not can_dig(): return
	var y=560.
	for i in range(got.size()-1,-1,-1):
		var g=got[i]
		var a=clampf(g[2],0.,1.)
		ui.draw_rect(Rect2(950,y-13,14,14),Color(DUST.get(g[0],Color.GRAY).lightened(.15),a))
		town.label(972,y,"+%d %s   (%d)"%[g[1],NAMES[g[0]],stock.get(g[0],0)],15,Color(1,1,1,a).to_html())
		y-=22.
	ui.draw_circle(Vector2(640,360),2.4,Color(0,0,0,.5))
	ui.draw_circle(Vector2(640,360),1.4,Color.WHITE)
	if progress>0.: ui.draw_arc(Vector2(640,360),13.,-PI*.5,-PI*.5+TAU*clampf(progress,0.,1.),32,Color("d2ff37"),2.4,true)
func placed(b):
	# Dynamite burns down and goes off.
	if b[1]<6 or town.bag[b[1]-6][0]!="TNT": return
	var n=b[0]
	var t=create_tween()
	for i in 6:
		t.tween_callback(func():
			if is_instance_valid(n):
				town.action1.play("dry",n.position,-4.,1.+i*.12)
				for j in 3: town.action1.spark(n.position+Vector3.UP,Vector3(randf_range(-1,1),randf_range(1,3),randf_range(-1,1))))
		t.tween_interval(.5)
	t.tween_callback(func():
		if not is_instance_valid(n): return
		var at=n.position+Vector3.UP*.5
		for q in town.builds: if q[0]==n: town.net.unbuilt(q)
		town.builds=town.builds.filter(func(q): return q[0]!=n)
		n.queue_free()
		town.action1.explode(at,1.25)
		blast(at,3.6))
