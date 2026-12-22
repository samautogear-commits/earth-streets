# One-time: clear tracks and a real passenger cabin. Already applied.
. (Join-Path $PSScriptRoot 'patchlib.ps1')
Read-Source 'chunk.gd'
Set-Part 'if type in ["rail","transit"] and row[3]==2: rails.append(' 'if type in ["rail","transit"] and row[3]==2 and props.get("brunnel","")=="tunnel": continue
				if type in ["rail","transit"] and row[3]==2: rails.append('
Set-Part '	for lot in houses: house(lot[0],lot[1],known)' '	for row in rails:
		if row[1]!="": continue
		for i in range(1,row[0].size()):
			var size=row[0][i].distance_to(row[0][i-1])
			for k in ceili(size/5.):
				var q=row[0][i-1].lerp(row[0][i],k*5./maxf(size,.01))
				var cell=Vector2i((q/60.).floor())
				if not rail_cells.has(cell): rail_cells[cell]=[]
				rail_cells[cell].append(q)
	for lot in houses: house(lot[0],lot[1],known)'
Set-Part 'func house(poly,props,known):
' 'var rail_cells={}
func over_rail(poly,box):
	# True when open railway runs right through this outline.
	var hits=0
	for x in range(floori(box.position.x/60.),floori(box.end.x/60.)+1):
		for y in range(floori(box.position.y/60.),floori(box.end.y/60.)+1):
			for q in rail_cells.get(Vector2i(x,y),[]):
				if box.has_point(q) and Geometry2D.is_point_in_polygon(q,poly): hits+=1
	return hits>=2
func house(poly,props,known):
'
Set-Part '	if h<=lower: return
' '	if h<=lower: return
	if h<30. and not rail_cells.is_empty() and over_rail(poly,bounds): return
'
Save-Source 'chunk.gd'
Read-Source 'life.gd'
Set-Part 'func world_track(id,row):' 'var cabin
func make_cabin():
	# Seats, windows and lights, seen only while riding.
	var k=Kit.new()
	var cream=Color(.62,.61,.57)
	var seat=Color(.05,.13,.26)
	k.box(Transform3D(Basis(),Vector3(0,1.17,0)),Vector3(2.8,.06,17.8),Color(.09,.09,.10),.7)
	k.box(Transform3D(Basis(),Vector3(0,1.202,0)),Vector3(.62,.01,17.8),Color(.16,.16,.17),.6)
	k.box(Transform3D(Basis(),Vector3(0,3.46,0)),Vector3(2.8,.05,17.8),cream*1.15,.8)
	for z in [-8.9,8.9]: k.box(Transform3D(Basis(),Vector3(0,2.3,z)),Vector3(2.8,2.4,.05),cream*.8,.7)
	for f in [-1.,1.]:
		k.box(Transform3D(Basis(),Vector3(f*1.40,1.62,0)),Vector3(.06,.90,17.8),cream*.75,.7)
		k.soft(Transform3D(Basis(),Vector3(f*1.36,2.07,0)),Vector3(.12,.05,17.8),.02,Color(.40,.41,.42),.3,.7)
		k.box(Transform3D(Basis(),Vector3(f*1.40,3.24,0)),Vector3(.06,.44,17.8),cream,.7)
		k.box(Transform3D(Basis(),Vector3(f*.62,3.425,0)),Vector3(.16,.03,17.),Color(1.,.97,.90),.3,0.,4.)
		for j in 11: k.soft(Transform3D(Basis(),Vector3(f*1.39,2.56,-8.9+j*1.78)),Vector3(.10,1.0,.22),.03,cream,.6)
		for j in 3: k.tube(Vector3(f*(1.30-j*.10),3.02-j*.012,-8.7),Vector3(f*(1.30-j*.10),3.02-j*.012,8.7),.010,.010,Color(.7,.7,.72),.2,.9)
		for j in 19:
			var z=-8.0+j*.89
			k.soft(Transform3D(Basis(),Vector3(f*.90,1.60,z)),Vector3(.94,.13,.46),.04,seat,.9)
			k.soft(Transform3D(Basis(Vector3.RIGHT,.12),Vector3(f*.90,1.98,z+.27)),Vector3(.94,.74,.09),.04,seat,.9)
			for g in [-.23,.23]: k.soft(Transform3D(Basis(Vector3.RIGHT,.12),Vector3(f*.90+g,2.28,z+.285)),Vector3(.36,.17,.11),.04,seat*1.7,.8)
			k.box(Transform3D(Basis(),Vector3(f*.90,1.38,z+.05)),Vector3(.10,.36,.30),Color(.12,.12,.13),.5,.5)
			k.tube(Vector3(f*.45,2.32,z+.30),Vector3(f*.45,2.42,z+.31),.012,.012,Color(.85,.65,.12),.4)
	for z in [-4.4,4.4]: k.tube(Vector3(.36,1.2,z),Vector3(.36,3.44,z),.018,.018,Color(.75,.75,.77),.2,.9)
	cabin=MeshInstance3D.new()
	cabin.mesh=k.mesh(town.props.mat)
	cabin.visible=false
	add_child(cabin)
	var lamp=OmniLight3D.new()
	cabin.add_child(lamp)
	lamp.position=Vector3(0,3.0,-.5)
	lamp.omni_range=7.
	lamp.light_energy=.7
	lamp.light_color=Color(1.,.94,.84)
func sit(t):
	# Swap the outside of the carriage for its inside.
	if cabin==null: make_cabin()
	t.cars[2].visible=false
	cabin.visible=true
	cabin.global_transform=t.cars[2].global_transform
	return cabin.global_transform*Vector3(.70,2.44,.86)
func world_track(id,row):'
Save-Source 'life.gd'
Read-Source 'town.gd'
Set-Part '			cam.position=pos+b*Vector3(.72,1.65,.6)
' '			cam.position=life.sit(aboard)
'
Set-Part '	elif play.canopy.visible: play.pose()
	if aboard!=null:' '	elif play.canopy.visible: play.pose()
	if life.cabin!=null: life.cabin.visible=false
	if aboard!=null:'
Set-Part 'look-1.35,0))' 'look-1.02,0))'
Save-Source 'town.gd'
'patched'
