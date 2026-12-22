. "$PSScriptRoot\patchlib.ps1"
Read-Source 'props.gd'
Set-Part "	shrubs()`n	return self" "	shrubs()`n	meshes.merge(preload(`"res://places.gd`").new().make(mat))`n	return self"
Save-Source 'props.gd'

Read-Source 'detail.gd'
Set-Part 'const SHOPS=["MAPLE BAKERY"' @'
# What the map says is here decides the kind of shop; the names stay invented.
const KINDS={
	"restaurant":["THE COPPER POT","OLIVE & THYME","NOODLE HOUSE","GOLDEN PIZZA","HARBOR GRILL","LITTLE SPOON","SAFFRON TABLE"],"fast_food":["QUICK BITE","BURGER BARN","TACO CORNER","FRY STATION"],
	"cafe":["CORNER CAFÉ","MORNING CUP","BEAN STREET","THE DAILY GRIND"],"bar":["THE FOX & LANTERN","BLUE NOTE BAR","THE LAST CALL"],"beer":["THE OLD OAK","THE CROOKED CROWN"],
	"bakery":["MAPLE BAKERY","WARM CRUST"],"bank":["TOWN SAVINGS","FIRST TRUST"],"clothing_store":["THREAD & NEEDLE","CITY WARDROBE","SOFT COTTON"],"grocery":["GREEN GROCER","FRESH BASKET","DAILY MARKET"],
	"pharmacy":["TOWN PHARMACY"],"hairdresser":["THE BARBER","SHEAR STYLE"],"lodging":["GRAND STAR HOTEL","PARKSIDE INN","HOTEL MERIDIAN"],"library":["YORK BOOKS","PAPER TRAIL BOOKS"],"art_gallery":["WHITE WALL GALLERY","STUDIO NINE"],
	"museum":["CITY MUSEUM"],"theatre":["ROYAL THEATRE","STAR PLAYHOUSE"],"cinema":["THE PALACE CINEMA"],"laundry":["SPIN CYCLE LAUNDRY"],"dentist":["BRIGHT SMILE DENTAL"],"doctors":["FAMILY DOCTORS"],"hospital":["CITY CLINIC"],
	"ice_cream":["SCOOP HOUSE"],"alcohol_shop":["THE CORKSCREW"],"bicycle":["TWO WHEELS"],"car":["AUTO CARE GARAGE"],"music":["MUSIC ROOM"],"butcher":["VILLAGE BUTCHER"],"veterinary":["PAWS & CLAWS VET"],"post":["POST OFFICE"],"yoga":["STILL POINT YOGA"],
	"florist":["SUNRISE FLOWERS"],"jewelry":["SILVER & STONE"],"gift":["LITTLE GIFTS"],"toys":["LITTLE TOYS"],"hardware":["OAK HARDWARE"],"convenience":["24 HOUR MART"],"beauty":["GLOW SALON"],"optician":["CLEAR VIEW OPTICAL"],"furniture":["HEARTH & HOME"],"shoes":["SOLE MATES"],"electronics":["BRIGHT SPARK"],"mobile_phone":["CALL CORNER"],"pet":["HAPPY PETS"],"watches":["CLOCK REPAIR"],"stationery":["PAPER & INK"]}
const SHOPS=["MAPLE BAKERY"
'@.TrimEnd()
Set-Part '		"parked": parked.append([p,row[2],rng.randi()])' @'
		# The colour comes from the parking spot, so the same car is there every time.
		"parked": parked.append([p,row[2],absi(int(row[1].x*13.)*7919+int(row[1].y*13.)*104729+id.x*31+id.y*17)])
		"track":
			var d=e[1]-e[0]
			put("track",Transform3D(Basis(d.cross(Vector3.UP).normalized()*-1.,Vector3.UP,d),e[0]))
		"net": put("net",Transform3D(turn.scaled_local(Vector3(e,1,1)),p))
		"flood":
			put("flood",t)
			lights.append(t*Vector3(0,12.,-5.))
		"fuel":
			put("fuel",t)
			lights.append(t*Vector3(0,4.3,-3.))
			lights.append(t*Vector3(0,4.3,3.))
'@.TrimEnd()
Set-Part '	if front>=0 and info.has("door"): yard(info,r)' @'
	if info.has("number") and front>=0 and info.has("door"):
		var dir=info.a.direction_to(info.b)
		var o=Vector3(info.out.x,0,info.out.y)
		var spot=v3(info.door-dir*1.02,base+1.75)+o*.12
		kit.box(Transform3D(Basis(v3(dir,0),Vector3.UP,o),spot-o*.03),Vector3(.12+info.number.length()*.11,.24,.03),Color(.06,.08,.10),.4)
		labels.append([spot,atan2(o.x,o.z),info.number,.0035,Color(.95,.93,.85)])
	if front>=0 and info.has("door"): yard(info,r)
'@.TrimEnd()
Set-Part 'labels.append([t*Vector3(0,3.05,.29),atan2(out.x,out.z),SHOPS[r.randi()%SHOPS.size()]' 'labels.append([t*Vector3(0,3.05,.29),atan2(out.x,out.z),shop_name(mid,r)'
Set-Part 'var shops=[]' @'
func shop_name(p,r):
	var gap=20.
	var kind=null
	for row in c.shops:
		if absf(row[0].x-p.x)>gap or absf(row[0].y-p.y)>gap: continue
		var d=row[0].distance_to(p)
		var k=row[3] if KINDS.has(row[3]) else row[2]
		if d<gap and KINDS.has(k) and not used.has(row[0]):
			gap=d
			kind=[k,row[0]]
	if kind==null: return SHOPS[r.randi()%SHOPS.size()]
	used[kind[1]]=true
	return KINDS[kind[0]][r.randi()%KINDS[kind[0]].size()]
var used={}
var shops=[]
'@.TrimEnd()
Save-Source 'detail.gd'
