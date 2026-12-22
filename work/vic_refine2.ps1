# Second round of one-time refinements to the Crown Victoria. Already applied.
$W=$PSScriptRoot; $u=New-Object Text.UTF8Encoding($false)
function Edit-Text($path,$pairs){ $t=[IO.File]::ReadAllText($path).Replace("`r`n","`n"); for($i=0;$i -lt $pairs.Count;$i+=2){ $a=$pairs[$i].Replace("`r`n","`n"); if($t.IndexOf($a) -lt 0){ "MISSING in $(Split-Path $path -Leaf): $($a.Substring(0,[Math]::Min(70,$a.Length)))" } else { $t=$t.Replace($a,$pairs[$i+1].Replace("`r`n","`n")) } }; [IO.File]::WriteAllText($path,$t,$u) }
Edit-Text "$W\vic_bake.gd" @(
'		if d>-.02: x+=.013*exp(-d*d*230.)*clampf(x*3.-1.8,0,1)','		x+=.013*(1. if d<0. else exp(-d*d*230.))*clampf(x*3.-1.8,0,1)',
'func wall(k,q,n,l0,l1,col,rough,metal,kind=0.):
	var loop=[]
	for e in 4:
		for i in n: loop.append(q[e].lerp(q[(e+1)%4],i/float(n)))
	loop.append(q[0])','func wall(k,q,n,l0,l1,col,rough,metal,kind=0.,sides=4):
	# Three sides only where the piece carries on across the middle of the car.
	var loop=[]
	for e in sides:
		for i in n: loop.append(q[e].lerp(q[(e+1)%4],i/float(n)))
	loop.append(q[sides%4])',
'	wall(k,g,12,.010,-.086,BLACK,.3,0.)','	wall(k,g,12,.010,-.086,BLACK,.3,0.,0.,3)',
'	wall(k,q.intake,10,0.,-.071,PLASTIC,.55,0.)','	wall(k,q.intake,10,0.,-.071,PLASTIC,.55,0.,0.,3)',
'skin(sx(.05,.25+i*.02),.25+i*.02,-.02)','skin(0.,.25+i*.02,-.02)',
'at(Vector3(0,1.366,-.350),Vector3(.10,0,0)),Vector3(.90,.030,.040)','at(Vector3(0,1.362,-.285),Vector3(.10,0,0)),Vector3(.84,.028,.040)',
'at(Vector3(x*.93,1.366,-.373),Vector3(.10,0,0)),Vector3(.066,','at(Vector3(x*.87,1.362,-.308),Vector3(.10,0,0)),Vector3(.062,',
'at(Vector3(f*.36,1.385,-.225),Vector3(.10,0,-f*.05))','at(Vector3(f*.36,1.372,-.170),Vector3(.06,0,-f*.07))',
'Vector3(.196,.116,.010),.004,Color(.85,.88,.90),.03,1.)','Vector3(.150,.084,.010),.004,Color(.85,.88,.90),.03,1.)',
'var ex=Vector3(.60,.222,2.44)','var ex=Vector3(.60,.224,2.37)',
'Vector3(-.455,0,-.016)','Vector3(-.455,0,-.009)','Vector3(.455,0,-.016)','Vector3(.455,0,-.009)')
Edit-Text "$W\york\vic_paint.gdshader" @('else if(ax<.70)gap=min(gap,p.z+2.462-.16*ax*ax+step(0.,-(p.z+2.462-.16*ax*ax))*9.);','else if(ax<.70)gap=min(gap,abs(p.z+2.462-.16*ax*ax));')
Edit-Text "$W\york\vic.gd" @(
'uniform vec2 part=vec2(0.,1.);void fragment(){','uniform vec2 part=vec2(0.,1.);uniform vec2 size=vec2(.2,.1);void fragment(){vec2 c=abs(UV-.5)*size-size*.5+min(size.x,size.y)*.3;if(length(max(c,0.))>min(size.x,size.y)*.3)discard;',
'		q.material_override=m
','		m.set_shader_parameter("size",row[2])
		q.material_override=m
','Vector2(.186,.108)','Vector2(.182,.106)')
Edit-Text "$W\york\town.gd" @('Vector3(7.35+j*5.95,0,8.8)','Vector3(7.35+j*5.95,0,7.6)')
