extends "res://../show_gore.gd"
# Road paint: is any of it under the ground? Numbers and pictures: -- <prefix>
func paint():
	begin_test()
	for w in town.traffic1.walkers:
		w.on=false
		w.n.visible=false
	town.ride=-1
	for n in town.cars: n.visible=false
	var c=town.chunks[town.origin_id][0]
	var o=town.relative(town.origin_id)
	var sunk=0
	var n=0
	var worst=-9.
	var high=-9.
	var tris=0
	for m in town.find_children("*","MeshInstance3D",true,false):
		if m.material_override!=town.kerb_mat or m.mesh==null or not m.mesh is ArrayMesh: continue
		if m.global_position.distance_to(o)>1.: continue
		var a=m.mesh.surface_get_arrays(0)
		var v=a[Mesh.ARRAY_VERTEX]
		var u=a[Mesh.ARRAY_NORMAL]
		tris+=v.size()/3
		for i in range(0,v.size()-2,3):
			if u[i].y<.99 or absf(v[i].y-c.height(Vector2(v[i].x,v[i].z)))>.05: continue
			for q in [Vector3(.5,.5,0),Vector3(0,.5,.5),Vector3(.5,0,.5),Vector3(.33,.33,.34),Vector3(.75,.25,0),Vector3(.25,.75,0)]:
				var p=v[i]*q.x+v[i+1]*q.y+v[i+2]*q.z
				var d=c.height(Vector2(p.x,p.z))-.045-p.y
				n+=1
				worst=maxf(worst,d)
				high=maxf(high,-d)
				if d>0.: sunk+=1
	print("PAINT %d of %d places under the road, deepest %.1f cm, highest above it %.1f cm, %d triangles"%[sunk,n,worst*100.,high*100.,tris])
	# The steepest road, the sharpest crest and a big crossing
	var steep=[0.,null,null]
	var crest=[0.,null,null]
	for a in c.verts.size():
		for l in c.links[a]:
			var p=c.verts[a]
			var q=c.verts[l[0]]
			var far=p.distance_to(q)
			if far<24. or l[1]<7. or l[2]<0: continue
			if not Rect2(60,60,c.side-120,c.side-120).has_point(p) or not Rect2(60,60,c.side-120,c.side-120).has_point(q): continue
			var s=(c.height(q)-c.height(p))/far
			if s>steep[0]: steep=[s,p.lerp(q,.2),p.direction_to(q)]
			for k in range(1,int(far/4.)):
				var r=p.move_toward(q,k*4.)
				var w=p.direction_to(q)
				var z=c.height(r)*2.-c.height(r-w*8.)-c.height(r+w*8.)
				if z>crest[0]: crest=[z,r,w]
	for row in [["slope",steep],["crest",crest]]:
		print("PAINT %s %.2f"%[row[0],row[1][0]])
		var p=o+c.on3(row[1][1])
		var d=Vector3(row[1][2].x,0,row[1][2].y)
		var r=Vector3(-d.z,0,d.x)
		var eye1=p-d*9.+r*1.4
		eye1.y=town.land_y(eye1)+.4
		await snapshot1(row[0]+"_wheel",eye1,p+d*12.+Vector3.UP*(town.land_y(p+d*12.)-p.y+.2),60.)
		eye1=p-d*22.+r*2.
		eye1.y=town.land_y(eye1)+1.6
		await snapshot1(row[0]+"_drive",eye1,p+d*4.+Vector3.UP*.3,55.)
	var best=null
	for k in c.control.size():
		var j=c.control[k]
		if j!=null and j.type==1:
			var width=0.
			for arm in j.arms: width=maxf(width,arm[1] if arm[2]==0 else 0.)
			if best==null or width>best[0]: best=[width,c.verts[k],j]
	if best==null: print("PAINT no crossing with lights here")
	else:
		var arm=best[2].arms[0]
		for q in best[2].arms: if q[1]==best[0]: arm=q
		var p=o+c.on3(best[1])
		var d=Vector3(arm[3].x,0,arm[3].y)
		var e=p+d*(best[2].r+20.)
		e.y=town.land_y(e)+1.5
		await snapshot1("crossing_drive",e,p,60.)
		e=p+d*(best[2].r+9.)+Vector3.UP*11.
		await snapshot1("crossing",e,p+d*(best[2].r+5.),65.)
		for h in [60.,300.]: await snapshot1("air%d"%h,p+Vector3(h*.5,h,h*.2),p,55.)
	town.finish()
