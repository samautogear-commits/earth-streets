extends "res://../show_vic.gd"
# Triangles in street details near the player, by kind of thing.
func weight():
	var c=town.chunks[town.origin_id][0]
	var h=c.homes.filter(func(x): return x.has("door"))[14]
	town.pos=town.relative(town.origin_id)+Vector3(h.road.x,0,h.road.y)
	town.pos.y=town.land_y(town.pos)
	await ready_near(20000)
	var names={}
	for k in town.props.meshes: names[town.props.meshes[k]]=k
	var sum={}
	for row in town.details.values():
		for n in row[0].get_children():
			var m=null
			var count=1
			if n is MultiMeshInstance3D:
				m=n.multimesh.mesh
				count=n.multimesh.instance_count
			elif n is MeshInstance3D: m=n.mesh
			else: continue
			var t=0
			for s in m.get_surface_count():
				var a=m.surface_get_arrays(s)
				t+=(a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null else a[0].size())/3
			var k=names.get(m,"house kit")
			var old=sum.get(k,[0,0,0])
			sum[k]=[old[0]+t*count,old[1]+count,t]
	var keys=sum.keys()
	keys.sort_custom(func(a,b): return sum[a][0]>sum[b][0])
	for k in keys.slice(0,14): print("LOG %-12s %8d triangles  %5d pieces  %d each"%[k,sum[k][0],sum[k][1],sum[k][2]])
