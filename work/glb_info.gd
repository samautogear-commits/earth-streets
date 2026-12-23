extends SceneTree
func _init():
	for f in OS.get_cmdline_user_args():
		var d=GLTFDocument.new()
		var s=GLTFState.new()
		d.append_from_file("../models/vehicles/%s.glb"%f,s)
		var n=d.generate_scene(s)
		root.add_child(n)
		for m in n.find_children("*","MeshInstance3D",true,false):
			var a=m.mesh.surface_get_arrays(0)
			var v=a[Mesh.ARRAY_VERTEX]
			var idx=a[Mesh.ARRAY_INDEX]
			# islands by welded position
			var id={}
			var up=PackedInt32Array()
			var w=PackedInt32Array()
			for p in v:
				var k=Vector3i((p*20000.).round())
				if not id.has(k):
					id[k]=up.size()
					up.append(up.size())
				w.append(id[k])
			var find=func(x):
				while up[x]!=x:
					up[x]=up[up[x]]
					x=up[x]
				return x
			for t in range(0,idx.size(),3):
				var r=find.call(w[idx[t]])
				for j in [1,2]: up[find.call(w[idx[t+j]])]=r
			var parts={}
			for t in range(0,idx.size(),3):
				var r=find.call(w[idx[t]])
				if not parts.has(r): parts[r]=[0,AABB(v[idx[t]],Vector3.ZERO)]
				parts[r][0]+=1
				for j in 3: parts[r][1]=parts[r][1].expand(v[idx[t+j]])
			var mat=m.mesh.surface_get_material(0)
			print("INFO ",f," surfaces ",m.mesh.get_surface_count()," tris ",idx.size()/3," box ",m.mesh.get_aabb()," xf ",m.global_transform.basis.get_scale()," tex ",mat.albedo_texture.get_size() if mat.albedo_texture else null," parts ",parts.size())
			var l=parts.values()
			l.sort_custom(func(x,y): return x[0]>y[0])
			for p in l.slice(0,9): print("   ",p[0]," ",p[1].position.snappedf(.01)," ",p[1].size.snappedf(.01))
		n.free()
	quit()
