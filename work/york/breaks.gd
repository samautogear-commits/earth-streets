extends RefCounted
# Things that stand on the ground: lamps, signs, fences, hedges, bushes, mailboxes, benches.
# Any of them can be knocked out. A missing one is remembered as the dug-out block at its foot,
# so it is saved and shared with other players exactly like digging.
const METAL=["mast","arm","head","stop","speed","signpost","polelamp","transformer","lamp","iron","mailbox","bin","hydrant","track","net","flood","fuel","goal","hoop","bike","shelter","flag","swing"]
const GREEN=["bush","flowers","hedge","grass"]
# Drawn with another thing, so never aimed at on their own.
const PART=["stop_text","limit25","limit35","limit45","number25","number35","number45","wires"]
var town
func setup(owner): town=owner
static func foot(p): return Vector3i(roundi(p.x),floori(p.y+.55),roundi(p.z))
func rows(p,far):
	# The patches of small things close enough to matter.
	var out=[]
	for key in town.details:
		var row=town.details[key]
		if row.size()<6: continue
		var q=p-town.relative(key[0])
		var size=town.side/row[2].CELLS
		if q.x<key[1].x*size-far or q.z<key[1].y*size-far or q.x>(key[1].x+1)*size+far or q.z>(key[1].y+1)*size+far: continue
		out.append([key,row,town.relative(key[0])])
	return out
func find(from,dir,far):
	var best=null
	var gap=far
	for r in rows(from,12.):
		var at=from-r[2]
		for name in r[1][5]:
			if name in PART: continue
			var inst=r[1][5][name]
			var mm=inst.multimesh
			var data=r[1][6][name]
			var box=mm.mesh.get_aabb()
			var wide=box.size.length()+far
			for i in mm.instance_count:
				var k=i*20
				var dx=data[k+3]-at.x
				var dz=data[k+11]-at.z
				if dx*dx+dz*dz>wide*wide: continue
				if data[k+5]==0. and data[k]==0. and data[k+8]==0.: continue
				var t=Transform3D(Basis(Vector3(data[k],data[k+4],data[k+8]),Vector3(data[k+1],data[k+5],data[k+9]),Vector3(data[k+2],data[k+6],data[k+10])),Vector3(data[k+3],data[k+7],data[k+11]))
				var inv=t.affine_inverse()
				var a=inv*at
				var b=inv.basis*dir
				var hit=box.grow(.02).intersects_ray(a,b)
				if hit==null and box.has_point(a): hit=a
				if hit==null: continue
				var d=(t*hit-at).dot(dir)
				if d>=0. and d<gap:
					gap=d
					best={"far":d,"at":t*hit+r[2],"normal":-dir,"c":foot(t.origin+r[2]),"kind":12 if name in METAL else (2 if name in GREEN else 9),"thing":name,"mid":t*(box.get_center())+r[2]}
	return best
func smash(h):
	# Takes out the thing that was hit, for good.
	var c=h.c
	if not town.mine.air.has(c): town.mine.vanish(c)
	for i in 8: town.action1.throw(h.mid+Vector3(randf_range(-.4,.4),randf_range(-.4,.4),randf_range(-.4,.4)),Vector3(randf_range(-2,2),randf_range(1,4),randf_range(-2,2)),Vector3.ONE*randf_range(.05,.16),town.mine.DUST.get(h.kind,Color.GRAY))
func blast(p,r):
	for row in rows(p,r):
		for name in row[1][5]:
			if name in PART: continue
			var data=row[1][6][name]
			for i in int(data.size()/20.):
				var o=Vector3(data[i*20+3],data[i*20+7],data[i*20+11])+row[2]
				if o.distance_to(p)<r+.4 and not town.mine.air.has(foot(o)): town.mine.vanish(foot(o))
func hide(c):
	# Everything whose foot is in this block disappears, with whatever hangs on it.
	var p=Vector3(c.x,c.y,c.z)
	for r in rows(p,14.): clear(r[1],r[2],func(f): return f==c,p)
	var id=town.tile_coord(p)
	if town.chunks.has(id):
		var ch=town.chunks[id][0]
		var q=p-town.relative(id)
		var k=Vector2i(floori(q.x/8.),floori(q.z/8.))
		for x in range(-1,2):
			for y in range(-1,2):
				var cell=k+Vector2i(x,y)
				if ch.posts.has(cell): ch.posts[cell]=ch.posts[cell].filter(func(w): return absf(w.x-q.x)>.55 or absf(w.y-q.z)>.55 or w.z>.32)
func clear(row,base,test,_p=null):
	var none=Transform3D(Basis.from_scale(Vector3.ZERO),Vector3(0,-9999,0))
	var masts=[]
	for name in row[5]:
		var mm=row[5][name].multimesh
		var data=row[6][name]
		for i in mm.instance_count:
			var o=Vector3(data[i*20+3],data[i*20+7],data[i*20+11])
			if name=="head" or not test.call(foot(o+base)): continue
			mm.set_instance_transform(i,none)
			for j in [0,4,8,1,5,9]: data[i*20+j]=0.
			if name=="mast": masts.append([o,data[i*20+16],data[i*20+17],Vector2(data[i*20+2],data[i*20+10])])
	if masts.is_empty() or not row[5].has("head"): return
	var mm=row[5]["head"].multimesh
	var data=row[6]["head"]
	for i in mm.instance_count:
		var o=Vector3(data[i*20+3],data[i*20+7],data[i*20+11])
		for m in masts:
			if Vector2(o.x-m[0].x,o.z-m[0].z).length()<11. and absf(data[i*20+16]-m[1])<.01 and absf(data[i*20+17]-m[2])<.01 and Vector2(data[i*20+2],data[i*20+10]).normalized().dot(m[3].normalized())>.99: mm.set_instance_transform(i,none)
func fresh(row,base):
	# A patch has just been drawn: leave out what is already gone.
	var air=town.mine.air
	if not air.is_empty(): clear(row,base,func(f): return air.has(f))
