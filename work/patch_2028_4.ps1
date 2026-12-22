. "$PSScriptRoot\patchlib.ps1"
# ---- people.gd: every choice can be set from outside ----
Read-Source 'people.gd'
Set-Part 'static func build(i):
	var slim=i%2==0
	var skin=tone(SKIN[i*5%6])
	var hair=tone(HAIR[i*3%7])
	var pants=tone(PANTS[(i*7+i/4)%6])
	var top=tone(TOPS[(i*5+i/3)%12])
	var bare=i%4!=1
	var long_hair=slim and i%6!=4' 'static func build(i,o={}):
	# o: the choices of the player''s avatar; everyone else gets a look from their number.
	var slim=o.get("slim",i%2==0)
	var skin=tone(SKIN[o.get("skin",i*5%6)])
	var hair=tone(HAIR[o.get("tint",i*3%7)])
	var pants=tone(o.get("pants",PANTS[(i*7+i/4)%6]))
	var top=tone(o.get("top",TOPS[(i*5+i/3)%12]))
	var style=o.get("hair_style",0 if i%11==7 else ((3 if i%3==0 else 2) if slim and i%6!=4 else 1))
	var bare=o.get("cut",0)==0 if o.has("cut") else i%4!=1
	var tee=bare and (o.has("cut") or i%3==0)
	var jacket=o.cut==2 if o.has("cut") else (i%4==1 or i%5==2)
	var beard=o.get("beard",i%2==1 and i%3==1 and not (slim and i%6!=4))
	var hat=o.get("hat",TOPS[(i+3)%12] if i%7==3 else "")
	var long_hair=style>1'
Set-Part 'var bald=i%11==7' 'var bald=style==0'
Set-Part 'if i%3==0: k.ball(at(0,1.70,.125)' 'if style==3: k.ball(at(0,1.70,.125)'
Set-Part '	elif not slim and i%3==1:
		loft(' '	if beard:
		loft('
Set-Part '	if i%7==3:
		loft(' '	if hat!="":
		loft('
Set-Part '[1.782,.012,.015,.015,.01]],tone(TOPS[(i+3)%12]),.9,10)' '[1.782,.012,.015,.015,.01]],tone(hat),.9,10)'
Set-Part 'Vector3(.135,.012,.12),tone(TOPS[(i+3)%12]).darkened(.1),.9)' 'Vector3(.135,.012,.12),tone(hat).darkened(.1),.9)'
Set-Part 'if i%4==1 or i%5==2:' 'if jacket:'
Set-Part 'var shoe=tone(["1b1a1b","e3e1dc","4b3324","2c3138"][(i/2)%4])' 'var shoe=tone(o.get("shoes",["1b1a1b","e3e1dc","4b3324","2c3138"][(i/2)%4]))'
Set-Part 'top if not (bare and i%3==0) else skin,.88 if not (bare and i%3==0) else .55,12)' 'top if not tee else skin,.88 if not tee else .55,12)'
Set-Part 'if bare and i%3==0: loft(' 'if tee: loft('
Set-Part 'var sleeve=not bare or i%3!=0' 'var sleeve=not tee'
Set-Part '		if mat==null:
			mat=ShaderMaterial.new()
			mat.shader=preload("res://props.gdshader")
		var parts=build(i)
		var row={}
		for name in parts: row[name]=parts[name].mesh(mat)
		cache[i]=row
	return cache[i]' '		cache[i]=meshes(build(i))
	return cache[i]
static func meshes(parts):
	if mat==null:
		mat=ShaderMaterial.new()
		mat.shader=preload("res://props.gdshader")
	var row={}
	for name in parts: row[name]=parts[name].mesh(mat)
	return row'
Set-Part '	Kit.prepare()
	var m=look(i)
	var slim=posmod(i,36)%2==0
	n.scale=Vector3(1.,1.,1.)*((.955 if slim else 1.02)+.03*sin(i*3.6))' '	Kit.prepare()
	var slim=posmod(i,36)%2==0
	wear(n,look(i),slim,(.955 if slim else 1.02)+.03*sin(i*3.6))
static func wear(n,m,slim,size):
	n.scale=Vector3.ONE*size'
Save-Source 'people.gd'

# ---- autos.gd: five more original body styles ----
Read-Source 'autos.gd'
Set-Part '	"bus":{"z":[-5.7,5.7]' '	"supermini":{"z":[-2.02,1.98],"wheel":[-1.26,1.24],"r":[.315,.315],"low":.17,"nose":[.5,.66,.18,.88],
		"w":[[-2.02,.82],[-1.2,.865],[.4,.87],[1.98,.83]],
		"belt":[[-2.02,.66],[-1.6,.80],[-.9,.89],[.5,.94],[1.98,.98]],
		"top":[[-2.02,.71],[-1.65,.88],[-1.0,1.0],[.5,1.02],[1.98,1.06]],
		"roof":[[-1.08,.985],[-.72,1.19],[-.32,1.38],[.05,1.47],[.7,1.475],[1.35,1.41],[1.70,1.29],[1.93,1.03]],
		"glass":[-.36,1.5],"side":[1.24,.98],"post":.18,"doors":[-.78,.18,.98],"tumble":.30,"eye":[-.35,1.20,.02],"spokes":5,"rim":"b4b7bc","top_speed":48},
	"estate":{"z":[-2.42,2.42],"wheel":[-1.45,1.38],"r":[.335,.335],"low":.18,"nose":[.5,.70,.2,.86],
		"w":[[-2.42,.89],[-1.45,.92],[.3,.915],[1.4,.92],[2.42,.88]],
		"belt":[[-2.42,.68],[-1.9,.82],[-1.0,.89],[.6,.93],[2.42,.99]],
		"top":[[-2.42,.73],[-1.95,.90],[-1.0,1.005],[.6,1.02],[2.42,1.07]],
		"roof":[[-1.06,.995],[-.65,1.185],[-.2,1.365],[.2,1.45],[.9,1.465],[1.7,1.42],[2.12,1.30],[2.36,1.04]],
		"glass":[-.24,1.92],"side":[1.64,1.36],"post":.22,"doors":[-.8,.22,1.06],"tumble":.33,"eye":[-.37,1.17,.06],"spokes":10,"rim":"a9adb3","top_speed":56},
	"city":{"z":[-1.38,1.34],"wheel":[-.90,.90],"r":[.285,.285],"low":.18,"nose":[.42,.70,.2,.86],
		"w":[[-1.38,.77],[-.8,.81],[.8,.82],[1.34,.78]],
		"belt":[[-1.38,.72],[-.95,.85],[0,.92],[1.34,.96]],
		"top":[[-1.38,.77],[-1.0,.95],[-.6,1.03],[1.34,1.04]],
		"roof":[[-.90,.98],[-.60,1.24],[-.27,1.45],[.05,1.54],[.6,1.53],[1.02,1.39],[1.29,1.02]],
		"glass":[-.30,.92],"side":[.62,.50],"post":-9.,"doors":[-.60,.44],"tumble":.28,"eye":[-.33,1.24,.02],"spokes":8,"rim":"c3c6ca","top_speed":38},
	"kei":{"z":[-1.70,1.70],"wheel":[-1.18,1.20],"r":[.285,.285],"low":.17,"nose":[.28,.78,.14,.90],
		"w":[[-1.70,.71],[-1.1,.735],[1.70,.725]],
		"belt":[[-1.70,.84],[-1.3,.95],[1.70,1.0]],
		"top":[[-1.70,.90],[-1.35,1.04],[1.70,1.06]],
		"roof":[[-1.38,1.03],[-1.14,1.34],[-.90,1.62],[-.6,1.76],[0,1.80],[1.3,1.79],[1.54,1.70],[1.66,1.22]],
		"glass":[-.92,1.42],"side":[1.24,1.16],"post":.05,"doors":[-.86,.05,.92],"tumble":.12,"eye":[-.32,1.36,-.20],"spokes":6,"rim":"9da1a7","top_speed":38},
	"cab":{"z":[-2.28,2.28],"wheel":[-1.42,1.42],"r":[.345,.345],"low":.20,"nose":[.42,.70,.24,.82],
		"w":[[-2.28,.84],[-1.4,.885],[1.4,.89],[2.28,.84]],
		"belt":[[-2.28,.78],[-1.8,.92],[-1.0,.98],[2.28,.98]],
		"top":[[-2.28,.84],[-1.85,1.03],[-1.0,1.10],[2.28,1.04]],
		"roof":[[-1.02,1.085],[-.72,1.36],[-.38,1.62],[0,1.77],[.7,1.82],[1.4,1.76],[1.85,1.50],[2.12,1.05]],
		"glass":[-.44,1.60],"side":[1.42,1.12],"post":.25,"doors":[-.80,.25,1.02],"tumble":.20,"eye":[-.38,1.42,-.05],"spokes":8,"rim":"8c9096","top_speed":42},
	"bus":{"z":[-5.7,5.7]'
Set-Part '		"suv","pickup","van","bus":
			var low1=s.low' '		"supermini","estate","city","kei","cab":
			var h=curve(s.belt,a)
			var hb=curve(s.belt,s.z[1])
			var l=s.low
			if kind=="cab":
				face([V2.call(-.36,l+.16),V2.call(.36,l+.16),V2.call(.32,h-.04),V2.call(-.32,h-.04)],BLACK,false,.007,8,4,false)
				for j in 6: face([V2.call(-.30+j*.112,l+.18),V2.call(-.27+j*.112,l+.18),V2.call(-.27+j*.112,h-.06),V2.call(-.30+j*.112,h-.06)],CHROME,false,.016,2,3,false)
				for f in [-1,1]:
					ball(Vector3(f*.58,h-.13,tip(.58,h-.13,false)+.02),Vector3(.25,.25,.14),CHROME,14,8)
					ball(Vector3(f*.58,h-.13,tip(.58,h-.13,false)-.005),Vector3(.205,.205,.13),LAMP,14,8)
				ball(Vector3(0,curve(s.roof,-.12)+.055,-.12),Vector3(.46,.15,.17),[Color(1.,.62,.12,0),0.,.3,1.],12,8,.6)
			else:
				var gap=.40 if kind!="kei" else .34
				face([V2.call(-gap*.9,h-.13),V2.call(gap*.9,h-.13),V2.call(gap,h-.05),V2.call(-gap,h-.05)],BLACK,false,.007,10,2,false)
				face([V2.call(gap+.02,h-.17),V2.call(w*.97,h-.13),V2.call(w*.97,h+.015),V2.call(gap+.05,h-.045)],[Color(.12,.13,.14,0),.4,.1],false,.006)
				face([V2.call(gap+.06,h-.145),V2.call(w*.94,h-.105),V2.call(w*.94,h-.03),V2.call(gap+.08,h-.07)],LAMP,false,.011,8,1)
				face([V2.call(-w*.66,l+.08),V2.call(w*.66,l+.08),V2.call(w*.58,l+.24),V2.call(-w*.58,l+.24)],BLACK,false,.008,12,3,false)
				if kind=="estate":
					for j in 3: face([V2.call(-gap*.9,h-.118+j*.024),V2.call(gap*.9,h-.118+j*.024),V2.call(gap*.9,h-.110+j*.024),V2.call(-gap*.9,h-.110+j*.024)],CHROME,false,.014,10,1,false)
			face([V2.call(t*.72,hb-.27),V2.call(t*.985,hb-.27),V2.call(t*.985,hb-.02),V2.call(t*.78,hb-.02)],TAIL,true,.010,5,4)
			if kind=="estate": face([V2.call(-t*.72,hb-.085),V2.call(t*.72,hb-.085),V2.call(t*.72,hb-.065),V2.call(-t*.72,hb-.065)],CHROME,true,.012,12,1,false)
			face([V2.call(-t*.76,l+.05),V2.call(t*.76,l+.05),V2.call(t*.72,l+.18),V2.call(-t*.72,l+.18)],TRIM,true,.012,12,2,false)
			if kind=="estate" and fine: stripe("house",Vector2(-.1,.60),Vector2(1.7,.60),.03,CHROME,14,.045)
			# Long plates at both ends; the small ones are for the narrow boxy car.
			var pw=.26 if kind!="kei" else .165
			var ph=.056 if kind!="kei" else .08
			var pf=l+.16 if kind!="cab" else l+.08
			face([V2.call(-pw,pf-ph),V2.call(pw,pf-ph),V2.call(pw,pf+ph),V2.call(-pw,pf+ph)],PLATE,false,.022,4,1,false)
			face([V2.call(-pw,hb-.20-ph),V2.call(pw,hb-.20-ph),V2.call(pw,hb-.20+ph),V2.call(-pw,hb-.20+ph)],PLATE if kind!="cab" else [Color(.86,.70,.10,0),0.,.6],true,.016,4,1,false)
			return
		"suv","pickup","van","bus":
			var low1=s.low'
Set-Part 'CHROME if kind in ["family","suv"] else BLACK,16,.013)' 'CHROME if kind in ["family","suv","estate","cab"] else BLACK,16,.013)'
Set-Part 'for row in ([0.] if kind in ["sport","van","bus"] else [0.,.88]):' 'for row in ([0.] if kind in ["sport","van","bus","city"] else [0.,.88]):'
Save-Source 'autos.gd'

# ---- traffic.gd: local cars, and the correct side of the road ----
Read-Source 'traffic.gd'
Set-Part '"yaw":0.,"aside":0.,' '"yaw":0.,"aside":0.,"land":"us","number":drivers.size(),'
Set-Part 'func start(d):
	var spot=pick(50,300)
	if spot==null: return' 'func localise(d):
	# A car that comes back into the traffic is swapped for one that belongs in this part of the world.
	var land=town.land[0]
	if d.land==land: return
	d.land=land
	var i=d.number
	var mix=town.Country.MIX[land]
	var kind=mix[i*5%mix.size()]
	var c=town.street_paints[i*5%12]
	if i%13==5:
		kind="bus"
		c=town.Country.BUS[land]
	elif i in [3,17,29] or kind=="cab":
		kind=town.Country.TAXI_KIND[land]
		c=town.Country.TAXI[land]
	for n in d.n.get_children():
		if n is MeshInstance3D: n.free()
	town.sedan(d.n,c,true,kind)
	d.half=5.7 if kind=="bus" else 2.3
func start(d):
	localise(d)
	var spot=pick(50,300)
	if spot==null: return'
Set-Part 'return [a+dir*d.s+Vector2(-dir.y,dir.x)*(shift+smoothstep(0.,1.,d.aside)*over),dir,w]' 'return [a+dir*d.s+Vector2(-dir.y,dir.x)*(shift+smoothstep(0.,1.,d.aside)*over)*(-1. if town.land[1] else 1.),dir,w]'
Set-Part 'Vector3(-d.dir.y,0,d.dir.x)*clampf(here[2]*.5-2.,1.,3.6)' 'Vector3(-d.dir.y,0,d.dir.x)*clampf(here[2]*.5-2.,1.,3.6)*(-1. if town.land[1] else 1.)'
Save-Source 'traffic.gd'

# ---- updater.gd: a button, no key ----
Read-Source 'updater.gd'
Set-Part 'F5  Update now"' 'Press Esc and click Update"'
Save-Source 'updater.gd'

# ---- play.gd: the avatar travels with the save ----
Read-Source 'play.gd'
Set-Part '"weather":town.life.mode}' '"weather":town.life.mode,"avatar":town.avatar.pack()}'
Set-Part '	cash=int(d.get("cash",0))' '	town.avatar.unpack(d.get("avatar",null))
	cash=int(d.get("cash",0))'
Save-Source 'play.gd'

# ---- town.gd ----
Read-Source 'town.gd'
Set-Part 'const Autos=preload("res://autos.gd")' 'const Autos=preload("res://autos.gd")
const Planes=preload("res://planes.gd")
const Country=preload("res://country.gd")
var land=["us",false]
var land_wait=0.
var avatar=preload("res://avatar.gd").new()
func know_land(dt):
	land_wait-=dt
	if land_wait>0.: return
	land_wait=.7
	var g=coordinates(outside_pos if room!=null else pos)
	land=Country.find(g[0],g[1])'
Set-Part 'func motion(dt):
	york_movement()' 'func motion(dt):
	york_movement()
	know_land(dt)
	avatar.update(dt)'
# Planes
Set-Part '	if k==0:
		sedan(n,c,npc,kind)
	else:' '	if k==0:
		sedan(n,c,npc,kind)
	elif k==1: Planes.fit(self,n,rotor,c,kind if kind!="" else "plane trainer")
	else:'
Set-Part '			if k==1:
				shape(Vector3(f*.86,.31,0),Vector3(.55,.21,.55),ink,n,2,Vector3(0,0,PI/2))
				shape(Vector3(f*3,2.25,0),Vector3(5.9,.17,1.55),c,n)
				shape(Vector3(f*5.46,2.25,0),Vector3(.42,.2,1.6),white,n)
			else: shape(' '			shape('
Set-Part '		rotor.position=Vector3(0,1,-1.84) if k==1 else Vector3(0,2.6,0)
		shape(Vector3.ZERO,Vector3(2.6,.07,.055) if k==1 else Vector3(10,.06,.21),ink,rotor)' '		rotor.position=Vector3(0,2.6,0)
		shape(Vector3.ZERO,Vector3(10,.06,.21),ink,rotor)'
Set-Part 'if obj is MeshInstance3D and k!=0: obj' 'if obj is MeshInstance3D and k==2: obj'
Set-Part 'var n=vehicle(p,k,c,a,false,car_kind(f,i))' 'var n=vehicle(p,k,c,a,false,f if k==1 else car_kind(f,i))'
Set-Part '		if jet:
			r.visible=false
			for side in [-1,1]:
				shape(Vector3(2.7*side,1.96,1),Vector3(6.6,.21,1.4),c,n,0,Vector3(0,-side*.51,0))
		if jet or "twin" in f or "commuter" in f or "trimotor" in f or "cargo" in f:
			for side in [-1,1]:
				shape(Vector3(2.51*side,1.61,0),Vector3(.96,2.88,.96),white,n,2,Vector3(PI/2,0,0))
				shape(Vector3(2.51*side,1.61,-1.45),Vector3(.77,.08,.77),dark,n,2,Vector3(PI/2,0,0))
			shape(Vector3(0,1.45,3),Vector3(1.68,1.66,6),c,n,1)
			for j in 6: shape(Vector3(0,1.6,1+j*.52),Vector3(1.62,.36,.32),glass,n)
		if "biplane" in f:
			shape(Vector3(0,.98,0),Vector3(10,.16,1.4),c,n)
			for side in [-1,1]: shape(Vector3(4*side,1.6,0),Vector3(.09,1.3,.09),ink,n)
' ''
Set-Part '	rotors[ride].rotation.z+=dt*(2+throttle*43)' '	spin_props(dt)'
Set-Part 'func air_step(h,elevator' 'func spin_props(dt):
	# Idles on the ground, blurs into a disc at power.
	var n=cars[ride]
	rotors[ride].rotation.z+=dt*(7.+throttle*38.)
	for p in n.get_meta("props",[]): p.rotation.z=rotors[ride].rotation.z
	for p in n.get_meta("discs",[]): p.visible=throttle>.12
func pilot_view():
	# From the pilot''s seat the cabin walls give way to the instrument panel.
	for i in cars.size():
		if types[i]!=1 or not cars[i].has_meta("plane"): continue
		var parts1=cars[i].get_meta("plane")
		var inside1=i==ride and not third and not play.drone and page!="photo"
		parts1.skin.visible=not inside1
		parts1.dash.visible=inside1
func air_start():
	# Anywhere else on Earth there may be no runway near: begin in the air, level and trimmed.
	pos.y=land_y(pos)+420.
	reset_flight()
	on_ground=false
	auto_launch=false
	level=true
	throttle=.7
	air_velocity=forward()*maxf(trim_speed*1.9,cars[ride].get_meta("top",82)*.72)
	speed=air_velocity.length()
	cars[ride].position=pos
	note("You are flying   •   W/S  Power     A/D  Turn     Wheel  Climb or descend     P  Runway")
func air_step(h,elevator'
Set-Part '				cam.position=pos+chase.z*17*scale1+Vector3.UP*5.2*scale1' '				var back=scale1*cars[ride].get_meta("cam",1.)
				cam.position=pos+chase.z*15*back+Vector3.UP*4.6*back'
Set-Part '				cam.position=pos+attitude.y*1.86*scale1' '				cam.position=pos+attitude*(cars[ride].get_meta("eye",Vector3(0,1.86,0))*scale1)'
Set-Part '	deck.visible=skateboard and ride<0
	rider.visible=deck.visible or (ride<0 and third)' '	deck.visible=skateboard and ride<0
	rider.visible=deck.visible or (ride<0 and third) or (ride>=0 and third and types[ride]==0 and avatar.sit(cars[ride]))
	pilot_view()'
Set-Part '	if rider.visible and not deck.visible:' '	if rider.visible and not deck.visible and ride<0:'
# Menu
Set-Part 'const labels=["Garage","Aircraft","Guns","Inventory","Travel","Controls"]' 'const labels=["Garage","Aircraft","Guns","Inventory","Travel","Controls","Crown Vic","Avatar"]
const tab_order=[0,6,1,2,3,4,7,5]
const vic_card=preload("res://vic_card.png")
const update_box=Rect2(540,20,276,42)
func vic_buttons():
	var v=vic_car()
	var on=v!=null and v.get_meta("vic").lights_on
	var loud=v!=null and v.get_meta("vic").siren_on
	return [[846,250,392,60,"Drive it now","drive"],[846,322,392,50,"Bring it next to me","bring"],[846,384,190,50,"Lights   "+("on" if on else "off"),"lights"],[1048,384,190,50,"Siren   "+("on" if loud else "off"),"siren"]]
func vic_page():
	box(42,138,780,484,"15191c",10)
	ui.draw_texture_rect_region(vic_card,Rect2(46,142,772,476),Rect2(48,0,1424,878))
	label(846,172,"2011 Ford Crown Victoria",25,white,true)
	label(846,202,"Police Interceptor   •   Undercover",17,lime)
	var over=ui.get_local_mouse_position()
	for b in vic_buttons():
		var main=b[5]=="drive"
		box(b[0],b[1],b[2],b[3],lime if main else ("47565b" if Rect2(b[0],b[1],b[2],b[3]).has_point(over) else "283038"),8)
		label(b[0]+20,b[1]+b[3]*.5+7,b[4],20 if main else 17,dark if main else "f0f4f5",main)
	for i in 4: label(846,476+i*30,["L     Police lights","Z     Siren","Q     Air horn","K     Inside or outside view"][i],16,"bdc6c4")
	label(43,682,"TAB   Close",16,"98a7af")
func vic_click(p):
	for b in vic_buttons():
		if not Rect2(b[0],b[1],b[2],b[3]).has_point(p): continue
		var v=vic_car()
		match b[5]:
			"drive":
				tab=0
				choose(entries[0][0])
			"bring":
				close()
				bring_vic()
				save_game()
			"lights": if v!=null: v.get_meta("vic").lights()
			"siren": if v!=null: v.get_meta("vic").wail()
		return
func street_spot():
	# The nearest free place in a driving lane, facing along the street.
	var best=null
	var dist=60.
	for id in chunks:
		var offset1=relative(id)
		if pos.x<offset1.x-60. or pos.z<offset1.z-60. or pos.x>offset1.x+side+60. or pos.z>offset1.z+side+60.: continue
		var pt=Vector2(pos.x-offset1.x,pos.z-offset1.z)
		for section in chunks[id][0].routes:
			var long=section[0].distance_to(section[1])
			if section[2]<5. or long<9.: continue
			var dir=section[0].direction_to(section[1])
			var along=(pt-section[0]).dot(dir)
			for step1 in [0.,7.,-7.,14.,-14.,22.,-22.]:
				var s=clampf(along+step1,4.,long-4.)
				for f in [-1.,1.]:
					# f picks the direction of travel; its lane is on the right, or on the left where people drive there.
					var q=section[0]+dir*s+Vector2(-dir.y,dir.x)*f*(-1. if land[1] else 1.)*clampf(section[2]*.25,1.2,2.6)
					var gap=q.distance_to(pt)
					if gap>=dist: continue
					var p=offset1+Vector3(q.x,0,q.y)
					p.y=land_y(p)
					if not lane_clear(p,Vector3(dir.x,0,dir.y)): continue
					dist=gap
					best=[p,atan2(-dir.x*f,-dir.y*f)]
	return best
func lane_clear(p,way):
	var wide=Vector3(way.z,0,-way.x)
	for q in [p,p+way*2.4,p-way*2.4,p+way*2.4+wide*.6,p+way*2.4-wide*.6,p-way*2.4+wide*.6,p-way*2.4-wide*.6]:
		q.y=land_y(q)
		if absf(q.y-p.y)>1. or blocked(q): return false
	for d in traffic1.drivers:
		if d.on and d.n.position.distance_to(p)<4.5+d.half: return false
	for c in cars:
		if c.position.distance_to(p)<5.2: return false
	return true'
Set-Part '["All","Cities","Airfields","Local"],["All"]]' '["All","Cities","Airfields","Local"],["All"],[],[]]'
Set-Part '		rider=person(Vector3.ZERO,1)
		shape(Vector3(0,1.269,.158),Vector3(.339,.437,.18),dark,rider,1)
		shape(Vector3(0,1.26,.244),Vector3(.19,.039,.028),lime,rider)' '		rider=node(Vector3.ZERO)
		avatar.setup(self)
		avatar.wear()'
Set-Part 'entries=[[],[],[],[],[],[]]' 'entries=[[],[],[],[],[],[],[],[]]'
Set-Part '	menu("grid")
	edit.visible=true' '	menu("grid")
	avatar.leave()
	edit.visible=tab<6'
Set-Part '	edit.clear()
	refresh()
func close():
	input_delay=.26' '	edit.clear()
	refresh()
	if tab==7: avatar.open()
func close():
	input_delay=.26
	avatar.leave()'
Set-Part '				if mode(i)==1:
					airport_trip()
					travel(nearest_strip(pos),-.843)
				else:' '				if mode(i)==1:
					# Near Philadelphia the runway; anywhere else you start in the air above where you are.
					var here1=coordinates(outside_pos if room!=null else pos)
					in_air=Vector2(here1[0]-40.0819,(here1[1]+75.0106)*.765).length()>.5
					if in_air: travel(pos,yaw)
					else:
						airport_trip()
						travel(nearest_strip(pos),-.843)
				else:'
Set-Part '	var i=row[1]
	close()
	match tab:' '	var i=row[1]
	var in_air=false
	close()
	match tab:'
Set-Part '			if blocked(pos): find_open()
			if ride<0:
				for c in cars:' '			know_land(9.)
			var lane=street_spot() if tab==0 or (right and mode(i)==1) else null
			if lane!=null:
				pos=lane[0]
				yaw=lane[1]
			elif not in_air and blocked(pos): find_open()
			if ride<0 and lane==null and not in_air:
				for c in cars:'
Set-Part '			cam.fov=85
			note(row[0]+"   •   K  change camera")' '			cam.fov=85
			note(row[0]+"   •   K  change camera")
			if in_air: air_start()
			elif types[ride]==1: note(row[0]+"   •   Hold W to take off     K  Pilot''s seat")'
Set-Part '			elif p.y<75:
				if p.x<830: close()
			elif p.y<125:
				var j=int((p.x-42)/200)
				if j>=0 and j<6: open_grid(j)' '			elif update_box.has_point(p): updater.press()
			elif p.y<75:
				if p.x<540: close()
			elif p.y<125:
				var j=int((p.x-42)/150)
				if p.x>=42 and j<8: open_grid(tab_order[j])
			elif tab==6: vic_click(p)
			elif tab==7: avatar.click(p)'
Set-Part '		KEY_F5: updater.press()
' ''
Set-Part '		KEY_K: third=not third' '		KEY_K:
			third=not third
			if ride<0: avatar.walk_third=third'
Set-Part '			cars[old].rotation=Vector3(0,yaw,0)
			yaw+=look
			look=0
			speed=0
			third=false' '			cars[old].rotation=Vector3(0,yaw,0)
			yaw+=look
			look=0
			speed=0
			third=avatar.walk_third'
Set-Part '	third=ride>=0
var tab=0' '	third=ride>=0 or avatar.walk_third
var tab=0'
Set-Part '	for j in 6:
		box(42+j*200,80,191,41,lime if j==tab else "283038",5)
		label(59+j*200,108,labels[j],19,dark if j==tab else "eff1ef",true)' '	var hot=updater.state=="ready"
	var mouse1=ui.get_local_mouse_position()
	box(update_box.position.x,update_box.position.y,update_box.size.x,update_box.size.y,lime if hot else ("47565b" if update_box.has_point(mouse1) else "283038"),8)
	label(update_box.position.x+17,update_box.position.y+28,"↻    "+updater.status(),17,dark if hot else "f0f4f5",true)
	for j in 8:
		var on=tab_order[j]==tab
		box(42+j*150,80,142,41,lime if on else "283038",5)
		label(56+j*150,107,labels[tab_order[j]],18,dark if on else "eff1ef",true)
	if tab==6: vic_page();return
	if tab==7: avatar.draw();return'
Set-Part '	label(240,50,"%d   /   %s"%[filtered.size(),labels[tab].to_upper()],19,white)' '	label(196,50,("%d   /   "%filtered.size() if tab<6 else "")+labels[tab].to_upper(),19,white)'
Set-Part '		else: glyph(x+115,y+35,row)' '		elif tab==0 and row[1]==-7: ui.draw_texture_rect_region(vic_card,Rect2(x+4,y+2,222,68),Rect2(150,215,1220,374))
		else: glyph(x+115,y+35,row)'
Set-Part '"Plane at PNE   /   Helicopter here   /   Right click to spawn here"' '"Click to fly   /   Right click to put it on the street here"'
Set-Part '     F3   Drone     F5   Update"' '     F3   Drone     Update   Esc, top of the menu"'
Set-Part '		"hatch": return "hybrid"
		"wagon","buggy": return "suv"' '		"hatch": return "city" if i%6==0 else ("hybrid" if i%6==3 else "supermini")
		"wagon": return "suv" if i%4==3 else "estate"
		"buggy": return "suv"'
Set-Part '		var kind=street_types[car[2]%street_types.size()]
		sedan(n,street_paints[(car[2]>>5)%12],true,kind)
		traffic1.seat(n,at,car[1])' '		var mix=Country.MIX[here2[0]]
		var kind=mix[car[2]%mix.size()]
		var tint1=street_paints[(car[2]>>5)%12] if kind!="cab" else Country.TAXI.uk
		if here2[1]: car[1]+=PI
		sedan(n,tint1,true,kind)
		traffic1.seat(n,at,car[1])'
Set-Part '		kerbside[spot]=[at,car[1],n,kind,street_paints[(car[2]>>5)%12]]' '		kerbside[spot]=[at,car[1],n,kind,tint1]'
Set-Part '	for car in made.parked:' '	var g2=coordinates(offset+Vector3(side*.5,0,side*.5))
	var here2=Country.find(g2[0],g2[1])
	for car in made.parked:'
Save-Source 'town.gd'
'Patched'
