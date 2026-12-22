extends SceneTree
# Lists what the downloaded map tiles contain, by layer and type.
func _init():
	for folder in ["res://seed/","user://earth/"]:
		var d=DirAccess.open(folder)
		if d==null: continue
		for f in d.get_files():
			if not f.begins_with("v4772_6197") and not f.begins_with("v4773_6197") and not f.begins_with("v4823") and not f.begins_with("v8186") and not f.begins_with("v2621"): continue
			var table={}
			var sample={}
			for row in load("res://vector_tile.gd").new().decode(FileAccess.get_file_as_bytes(folder+f)):
				var k=row[0]+"/"+str(row[2].get("class",""))+"/"+str(row[2].get("subclass",""))+"/g"+str(row[3])
				table[k]=table.get(k,0)+1
				sample[row[0]]=row[2]
			print("== ",f)
			var keys=table.keys()
			keys.sort_custom(func(a,b): return table[a]>table[b])
			var line=""
			for k in keys.slice(0,130): line+=k+"="+str(table[k])+"  "
			print(line)
			for k in sample: print("   ",k," ",sample[k])
	quit()
