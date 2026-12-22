extends SceneTree
# Counts what one map tile holds in layers and fields the game does not use yet.
func _init():
	var src=FileAccess.get_file_as_string("res://vector_tile.gd")
	src=src.replace('"building","transportation"','"landuse","housenumber","mountain_peak","aerodrome_label","building","transportation"').replace('if props.get("brunnel","")=="tunnel": continue','')
	var s=GDScript.new()
	s.source_code=src
	s.reload()
	for f in OS.get_cmdline_user_args():
		var path="res://seed/"+f
		if not FileAccess.file_exists(path): path="user://earth/"+f
		var table={}
		var sample={}
		for row in s.new().decode(FileAccess.get_file_as_bytes(path)):
			var p=row[2]
			var k=""
			if row[0] in ["landuse","aeroway","housenumber","mountain_peak","aerodrome_label"]: k=row[0]+"/"+str(p.get("class",""))
			elif row[0]=="transportation":
				if p.has("brunnel"): k="road/"+str(p.brunnel)+"/"+str(p.get("class",""))+"/layer"+str(p.get("layer",0))+"/g"+str(row[3])
				elif p.get("class","") in ["rail","transit"]: k="rail/"+str(p.get("subclass",""))+"/"+str(p.get("service",""))
			elif row[0]=="building" and p.has("colour"): k="building colour"
			elif row[0]=="poi" and p.get("class","") in ["fuel","playground","pitch","bus","place_of_worship","swimming","stadium","cemetery","golf","tennis","railway","monument","attraction","fire_station","police","school"]: k="poi/"+p["class"]+"/"+str(p.get("subclass",""))
			if k=="": continue
			table[k]=table.get(k,0)+1
			if not sample.has(row[0]) and row[0] in ["landuse","housenumber","aeroway","transportation"]: sample[row[0]]=p
		print("== ",f)
		var line=""
		for k in table: line+=k+"="+str(table[k])+"  "
		print(line)
		print(sample)
	quit()
