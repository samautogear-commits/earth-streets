extends RefCounted
# The real vehicles behind the game's own keys. Sizes are the makers' published ones, in metres.
# key: [maker, model, {changes to the body}]   L length, W width, H height, wb wheelbase.
const CARS={
	"Microcar":["Smart","Fortwo",{"L":2.695,"W":1.663,"H":1.555,"wb":1.873,"lamp":"round","grille":"slot","tail":"round","rim":"spoke","spokes":6}],
	"Honda Fit LX":["Honda","Fit",{"lamp":"tall","tail":"tall"}],
	"Hot hatch":["Toyota","GR Yaris",{"L":3.995,"W":1.805,"H":1.455,"wb":2.56}],
	"Coupe":["Audi","A5 Coupe",{"L":4.673,"W":1.846,"H":1.371,"wb":2.764,"grille":"egg","lamp":"led"}],
	"Sports coupe":["Nissan","370Z",{"L":4.26,"W":1.844,"H":1.315,"wb":2.55,"lamp":"tall","tail":"tall","grille":"mesh"}],
	"Roadster":["Mazda","MX-5 Miata",{"L":3.915,"W":1.735,"H":1.225,"wb":2.31}],
	"Convertible":["Ford","Mustang Convertible",{"L":4.784,"W":1.916,"H":1.394,"wb":2.72,"grille":"egg","lamp":"led","tail":"tall"}],
	"Family sedan":["Toyota","Camry",{"L":4.885,"W":1.84,"H":1.445,"wb":2.825,"lamp":"slim","grille":"wide","tail":"led"}],
	"Executive sedan":["Mercedes-Benz","S 580",{"L":5.289,"W":1.954,"H":1.503,"wb":3.216}],
	"Muscle car":["Chevrolet","Camaro SS",{"L":4.784,"W":1.897,"H":1.348,"wb":2.811,"lamp":"slim"}],
	"Lowrider":["Chevrolet","Impala 1964",{"L":5.33,"W":2.02,"H":1.41,"wb":3.02,"tail":"round"}],
	"Estate wagon":["Skoda","Octavia Combi",{"L":4.689,"W":1.829,"H":1.468,"wb":2.686,"grille":"vertical"}],
	"Taxi":["Ford","Crown Victoria Taxi",{"L":5.385,"W":1.984,"H":1.50,"wb":2.913,"fo":1.02}],
	"Rally car":["Subaru","Impreza WRX STI",{"L":4.415,"W":1.795,"H":1.475,"wb":2.625}],
	"Crossover":["Honda","CR-V",{"L":4.694,"W":1.866,"H":1.681,"wb":2.70,"tail":"tall"}],
	"Off-road SUV":["Jeep","Wrangler Rubicon",{"L":4.785,"W":1.875,"H":1.868,"wb":3.008,"fo":.78,"grille":"seven","kit":["spare"]}],
	"Full-size SUV":["Chevrolet","Suburban",{"L":5.733,"W":2.06,"H":1.923,"wb":3.407}],
	"Mini pickup":["Toyota","Pickup 1990",{"L":4.69,"W":1.69,"H":1.55,"wb":2.84}],
	"Work pickup":["Ford","F-250 Super Duty",{"L":5.89,"W":2.03,"H":1.98,"wb":3.60}],
	"Crew-cab pickup":["Ford","F-150",{"L":5.885,"W":2.03,"H":1.96,"wb":3.694}],
	"Tow truck":["Ford","F-650 Tow Truck",{}],
	"Panel van":["Ford","Transit",{"L":5.585,"W":2.059,"H":2.53,"wb":3.30}],
	"Camper van":["Ram","ProMaster Camper",{"L":5.998,"W":2.05,"H":2.62,"wb":3.80}],
	"Minibus":["Toyota","HiAce Commuter",{}],
	"Shuttle bus":["Ford","E-450 Shuttle",{}],
	"City bus":["New Flyer","Xcelsior XD40",{}],
	"School bus":["Blue Bird","Vision",{}],
	"Highway coach":["Prevost","H3-45",{}],
	"Box truck":["Isuzu","NPR",{}],
	"Step delivery truck":["Freightliner","MT45 Step Van",{}],
	"Flatbed truck":["International","4300 Flatbed",{}],
	"Dump truck":["Mack","Granite",{}],
	"Semi tractor":["Peterbilt","379",{}],
	"18-wheeler box trailer":["Freightliner","Cascadia",{}],
	"18-wheeler tanker":["Kenworth","T680 Tanker",{}],
	"Electric microcar":["Citroën","Ami",{"L":2.41,"W":1.39,"H":1.52,"wb":1.73,"lamp":"round"}],
	"Bubble car":["BMW","Isetta 300",{"L":2.29,"W":1.38,"H":1.34,"wb":1.50}],
	"Kei hatchback":["Suzuki","Wagon R",{"L":3.395,"W":1.475,"H":1.65,"wb":2.46}],
	"Urban EV":["Honda","e",{"L":3.895,"W":1.75,"H":1.512,"wb":2.53}],
	"Retro hatchback":["Fiat","500",{"L":3.546,"W":1.627,"H":1.488,"wb":2.30,"tail":"tall"}],
	"Three-door hatchback":["Ford","Fiesta",{"L":3.95,"W":1.72,"H":1.48,"wb":2.49,"grille":"egg"}],
	"Cross hatch":["Subaru","Crosstrek",{"L":4.48,"W":1.80,"H":1.595,"wb":2.67,"grille":"egg","tail":"led"}],
	"Turbo hatch":["Peugeot","208 GTi",{"L":3.973,"W":1.739,"H":1.46,"wb":2.538}],
	"Cup hatch":["Mini","John Cooper Works GP",{"L":3.88,"W":1.76,"H":1.42,"wb":2.495,"lamp":"round"}],
	"Club coupe":["BMW","M3 E30",{"L":4.345,"W":1.68,"H":1.37,"wb":2.565,"grille":"kidney"}],
	"Grand tourer":["Aston Martin","DB11",{"L":4.75,"W":1.95,"H":1.29,"wb":2.805}],
	"Classic coupe":["Ford","Mustang 1965",{"L":4.61,"W":1.73,"H":1.30,"wb":2.743,"grille":"egg","tail":"tall","rim":"spoke","spokes":5}],
	"Track coupe":["Porsche","911 GT3 RS",{"L":4.572,"W":1.90,"H":1.322,"wb":2.457,"lamp":"round","grille":"none","cz":-.86,"g0":-.10,"g1":.66,"back":2.0,"deck":.88}],
	"Rally coupe":["Audi","Sport Quattro",{"L":4.16,"W":1.78,"H":1.345,"wb":2.22}],
	"Targa":["Porsche","911 Targa 4",{"L":4.519,"W":1.852,"H":1.297,"wb":2.45}],
	"Vintage roadster":["Morgan","Plus 4",{"L":4.01,"W":1.50,"H":1.22,"wb":2.49}],
	"Club roadster":["Lotus","Elise",{"L":3.785,"W":1.72,"H":1.14,"wb":2.30}],
	"Spider":["Ferrari","488 Spider",{"L":4.568,"W":1.952,"H":1.211,"wb":2.65}],
	"Touring cabriolet":["Bentley","Continental GTC",{"L":4.85,"W":1.965,"H":1.40,"wb":2.85,"lamp":"quad","grille":"mesh"}],
	"City sedan":["Nissan","Versa",{"L":4.495,"W":1.74,"H":1.455,"wb":2.62,"lamp":"slim","grille":"vee"}],
	"Hybrid sedan":["Toyota","Prius",{"L":4.60,"W":1.78,"H":1.42,"wb":2.75}],
	"Electric sedan":["Tesla","Model 3",{"L":4.72,"W":1.849,"H":1.441,"wb":2.875,"tail":"led"}],
	"Classic saloon":["Mercedes-Benz","240 D W123",{"L":4.725,"W":1.786,"H":1.438,"wb":2.795}],
	"Sport saloon":["BMW","M3 Competition",{"L":4.794,"W":1.903,"H":1.433,"wb":2.857,"grille":"kidney"}],
	"Luxury saloon":["Rolls-Royce","Phantom",{"L":5.762,"W":2.018,"H":1.646,"wb":3.552,"fo":.86,"lamp":"led"}],
	"Town cab":["LEVC","TX London Taxi",{"L":4.857,"W":1.874,"H":1.888,"wb":2.985}],
	"Airport taxi":["Toyota","Sienna Taxi",{"L":5.085,"W":1.985,"H":1.755,"wb":3.03}],
	"Patrol car":["Dodge","Charger Pursuit",{"L":5.10,"W":1.905,"H":1.479,"wb":3.052,"tail":"strip"}],
	"Estate tourer":["Audi","A6 Avant",{"L":4.951,"W":1.886,"H":1.46,"wb":2.927,"grille":"egg"}],
	"Cross estate":["Volvo","V60 Cross Country",{"L":4.784,"W":1.85,"H":1.499,"wb":2.874}],
	"Sport wagon":["Audi","RS 4 Avant",{"L":4.782,"W":1.866,"H":1.414,"wb":2.826}],
	"Trail wagon":["Subaru","Outback Wilderness",{"L":4.86,"W":1.895,"H":1.69,"wb":2.745,"lamp":"wide","grille":"egg"}],
	"Compact SUV":["Toyota","RAV4",{"L":4.595,"W":1.855,"H":1.685,"wb":2.69,"lamp":"slim","grille":"mesh"}],
	"Nissan Rogue":["Nissan","Rogue",{"grille":"vee","tail":"led","kit":["rack"]}],
	"Safari SUV":["Land Rover","Defender 110",{"L":4.639,"W":1.79,"H":2.06,"wb":2.794}],
	"Mountain SUV":["Toyota","4Runner TRD Pro",{"L":4.83,"W":1.925,"H":1.816,"wb":2.79}],
	"Park ranger truck":["Chevrolet","Silverado Park Ranger",{"L":5.885,"W":2.03,"H":1.92,"wb":3.745}],
	"Kei truck":["Suzuki","Carry",{"L":3.395,"W":1.475,"H":1.765}],
	"Orchard pickup":["Chevrolet","3100 1951",{}],
	"Fleetside pickup":["Chevrolet","C10 1978",{}],
	"Sport pickup":["Ford","F-150 Raptor",{"L":5.91,"W":2.19,"H":1.99,"wb":3.708,"low":.33,"r":.45,"doors":4,"seats":2,"g1":1.22,"back":1.50,"bed":[1.60,2.82],"rim":"rugged"}],
	"Compact van":["Ford","Transit Connect",{"L":4.418,"W":1.835,"H":1.861,"wb":2.662}],
	"Catering van":["Citroën","Jumper Food Truck",{}],
	"Postal van":["Grumman","LLV Mail Truck",{"L":4.45,"W":1.90,"H":2.16,"wb":2.55}],
	"Family van":["Honda","Odyssey",{"L":5.21,"W":1.99,"H":1.77,"wb":3.0}],
	"Pop-top camper":["Volkswagen","Type 2 Westfalia",{"L":4.505,"W":1.72,"H":1.96,"wb":2.40}],
	"Tour minibus":["Mercedes-Benz","Sprinter",{"L":6.967,"W":2.02,"H":2.76,"wb":4.325}],
	"Short flatbed":["Hino","268 Flatbed",{}],
	"Light recovery truck":["Ram","5500 Wrecker",{}],
	"Light box truck":["Ford","E-350 Box Truck",{}],
	"Dune buggy":["Meyers","Manx",{}],
	"Side-by-side UTV":["Polaris","RZR XP 1000",{}],
	"Rock crawler":["Jimmy's 4x4","Pro XRB Crawler",{}],
	"Desert buggy":["Jimco","Class 1 Baja Buggy",{}],
	"Sand rail":["Sand Cars Unlimited","Sand Rail",{}],
	"Ranch UTV":["John Deere","Gator XUV835",{}],
	"Forest UTV":["Can-Am","Defender MAX",{}],
	"Yamaha YZ250F":["Yamaha","YZ250F",{}],
	"Trail bike":["Yamaha","TW200",{}],
	"Enduro":["KTM","350 EXC-F",{}],
	"Supermoto":["Suzuki","DR-Z400SM",{}],
	"Sport bike":["Yamaha","YZF-R1",{}],
	"Cruiser":["Harley-Davidson","Fat Boy",{}],
	"Touring bike":["Harley-Davidson","Road King",{}],
	"Cafe racer":["Triumph","Thruxton RS",{}],
	"Motor scooter":["Honda","PCX 125",{}],
	"Cargo scooter":["Yamaha","NMAX Delivery",{}],
	"Quad ATV":["Honda","TRX250X",{}],
	"Farm quad":["Honda","FourTrax Rancher",{}],
	"Commuter motorcycle":["Honda","CB125F",{}],
	"Scrambler":["Triumph","Scrambler 900",{}],
	"Adventure bike":["BMW","R 1250 GS Adventure",{}],
	"Trials bike":["Gas Gas","TXT Racing 300",{}],
	"Pit bike":["Honda","CRF50F",{}],
	"Flat tracker":["Indian","FTR750",{}],
	"Bobber":["Triumph","Bonneville Bobber",{}],
	"Chopper":["Harley-Davidson","Wide Glide Chopper",{}],
	"Sport tourer":["Kawasaki","Ninja 1000SX",{}],
	"Courier motorcycle":["Honda","CG125",{}],
	"Classic scooter":["Vespa","Primavera 150",{}],
	"Electric scooter":["NIU","NQi GT",{}],
	"Delivery moped":["Honda","Super Cub C125",{}],
	"Racing quad":["Yamaha","YFZ450R",{}],
	"Trail quad":["Polaris","Sportsman 570",{}],
	"Utility quad":["Can-Am","Outlander PRO",{}],
	"Fighter Jet":["McDonnell Douglas","F/A-18 Hornet",{}],
	"Helicopter":["Airbus","Tiger",{}],
	"Tank":["American Car","M5 Light Tank",{}],
	"Jumbo Airliner":["Boeing","747-400",{}]}
# Families of five: the ordinary car, the long comfortable one, the sporty one, a rally build and the track car.
const LINES={
	"Apex":["Ferrari",["488 GTB","F8 Tributo","488 Pista","488 Rally Build","488 Challenge Evo"],{"L":4.568,"W":1.952,"H":1.213,"wb":2.65}],
	"Serrano":["Lamborghini",["Huracán LP 610-4","Huracán Tecnica","Huracán Performante","Huracán Sterrato","Huracán STO"],{"L":4.459,"W":1.924,"H":1.165,"wb":2.62}],
	"Longbow":["Mercedes-AMG",["GT","GT C","GT R","GT Rally Build","GT Black Series"],{"L":4.544,"W":1.939,"H":1.287,"wb":2.63,"grille":"vertical"}],
	"Alpine":["Alpine",["A110","A110 GT","A110 S","A110 Rally","A110 Cup"],{"L":4.18,"W":1.798,"H":1.252,"wb":2.419}],
	"Azur":["Porsche",["718 Boxster","718 Boxster GTS","718 Spyder","718 Rally Build","718 Spyder RS"],{"L":4.379,"W":1.801,"H":1.281,"wb":2.475,"lamp":"round","grille":"none"}],
	"Brookline":["BMW",["530i","540i","M550i","5 Series Rally Build","M5 CS"],{"L":4.963,"W":1.868,"H":1.479,"wb":2.975,"tail":"led","grille":"kidney"}],
	"Cinder":["Ford",["Mustang GT","Mustang GT Premium","Mustang Mach 1","Mustang Rally Build","Mustang Shelby GT500"],{"L":4.784,"W":1.916,"H":1.381,"wb":2.72,"grille":"egg"}],
	"Driftwood":["Toyota",["GR86","GR86 Premium","GR86 TRUENO","GR86 Rally Build","GR86 Cup"],{"L":4.265,"W":1.775,"H":1.31,"wb":2.575}],
	"Glacier":["Tesla",["Model Y","Model Y Long Range","Model Y Performance","Model Y Rally Build","Model Y Track Build"],{"L":4.751,"W":1.921,"H":1.624,"wb":2.89}],
	"Highline":["Volkswagen",["Golf","Golf Style","Golf GTI","Golf Rally Build","Golf R"],{"L":4.284,"W":1.789,"H":1.456,"wb":2.636}],
	"Horizon":["BMW",["430i Convertible","440i Convertible","M440i Convertible","4 Series Rally Build","M4 Convertible"],{"L":4.768,"W":1.852,"H":1.384,"wb":2.851,"grille":"kidney"}],
	"Junction":["Volvo",["V60","V60 Inscription","V60 Polestar","V60 Rally Build","V60 Track Build"],{"L":4.761,"W":1.85,"H":1.45,"wb":2.872}],
	"Mariner":["Lexus",["LC 500","LC 500h","LC 500 Inspiration","LC Rally Build","LC 500 Track Build"],{"L":4.77,"W":1.92,"H":1.345,"wb":2.87,"grille":"spindle"}],
	"Mesa":["Dodge",["Challenger SXT","Challenger GT","Challenger Hellcat","Challenger Rally Build","Challenger Demon"],{"L":5.022,"W":1.923,"H":1.45,"wb":2.946,"tail":"strip"}],
	"Nightfall":["Nissan",["GT-R Premium","GT-R T-spec","GT-R Track Edition","GT-R Rally Build","GT-R NISMO"],{"L":4.71,"W":1.895,"H":1.37,"wb":2.78,"tail":"round","lamp":"tall","grille":"vee"}],
	"Orchid":["Alfa Romeo",["Spider 1600","Spider 2000","Spider Veloce","Spider Rally Build","Spider Track Build"],{"L":4.25,"W":1.63,"H":1.29,"wb":2.25}],
	"Palisade":["Tesla",["Model S","Model S Long Range","Model S P100D","Model S Rally Build","Model S Plaid"],{"L":4.97,"W":1.964,"H":1.445,"wb":2.96}],
	"Quartz":["McLaren",["720S","720S Luxury","765LT","720S Rally Build","720S GT3X"],{"L":4.543,"W":1.93,"H":1.196,"wb":2.67}],
	"Rivermark":["Mini",["Cooper","Cooper S","John Cooper Works","Cooper Rally Build","Cooper Challenge"],{"L":3.982,"W":1.727,"H":1.425,"wb":2.567}],
	"Summit":["Porsche",["911 Carrera","911 Carrera S","911 GT3","911 Dakar","911 GT3 Cup"],{"L":4.519,"W":1.852,"H":1.298,"wb":2.45}]}
const TRIM=["Road","Touring","Clubsport","Rally","Track"]
# Aircraft: ten differently painted and equipped machines of each type.
const HELIS={"Scout":["Robinson","R44"],"Utility":["Bell","412"],"Medevac":["Airbus","H145"],"Coaxial":["Kamov","Ka-32"],"Tandem":["Boeing","CH-47 Chinook"],"Skycrane":["Airbus","H155 Coast Guard"],"Patrol":["MD","500E"],"Executive":["Sikorsky","S-76"],"Mountain":["Airbus","H125"],"Lift":["Mil","Mi-8"]}
const PLANES={"Trainer":["Cessna","172 Skyhawk"],"Bush":["Cessna","185 Skywagon"],"Sport":["Van's","RV-9A"],"Biplane":["Boeing","Stearman 75"],"Twin":["Beechcraft","Baron 58"],"Commuter":["ATR","42"],"Cargo":["Lockheed","C-130 Hercules"],"Executive Jet":["Learjet","45"],"Regional Jet":["Bombardier","CRJ700"],"Delta Jet":["Lockheed","F-35"],"Ultralight":["Schleicher","ASK 21 Mi"],"Pocket Trainer":["Cessna","150"],"Taildragger":["Stinson","Reliant"],"Short Field":["Zenith","STOL CH 750"],"Parasol":["Extra","300"],"Legacy Biplane":["de Havilland","Tiger Moth"],"Cabin Twin":["Piper","Seneca"],"Trimotor":["Douglas","DC-3"],"Stretch Commuter":["ATR","72"]}
static var found={}
static func row(key):
	# [maker, model, body changes, livery]
	if found.has(key): return found[key]
	var r=[key,"",{},""]
	if CARS.has(key): r=CARS[key]+[""]
	else:
		var parts=key.rsplit(" ",true,1)
		if parts.size()==2 and LINES.has(parts[0]) and TRIM.has(parts[1]):
			var l=LINES[parts[0]]
			r=[l[0],l[1][TRIM.find(parts[1])],l[2],""]
		else:
			for t in [[HELIS," Helicopter"],[PLANES," Plane"]]:
				if not key.ends_with(t[1]): continue
				var body=key.trim_suffix(t[1]).rsplit(" ",true,1)
				if body.size()==2 and t[0].has(body[0]): r=[t[0][body[0]][0],t[0][body[0]][1],{},body[1]]
	found[key]=r
	return r
static func title(key):
	var r=row(key)
	if r[1]=="": return key
	return r[0]+" "+r[1]+("   "+r[3] if r[3]!="" else "")
static func short(key):
	var r=row(key)
	return (r[0]+" "+r[1]).strip_edges()
# What really drives past in each part of the world.
const STREET={
	"family":["Family sedan","City sedan","Palisade Road","Brookline Touring","Brookline Road","Executive sedan","Hybrid sedan"],
	"suv":["Nissan Rogue","Crossover","Compact SUV","Full-size SUV","Off-road SUV","Mountain SUV","Glacier Road","Safari SUV"],
	"hybrid":["Hybrid sedan"],
	"electric":["Electric sedan","Glacier Road"],
	"pickup":["Crew-cab pickup","Work pickup","Mini pickup","Fleetside pickup"],
	"van":["Panel van","Family van","Compact van"],
	"sport":["Cinder Touring","Muscle car","Sports coupe","Summit Road","Sport saloon","Driftwood Road"],
	"supermini":["Honda Fit LX","Urban EV","Highline Road"],
	"estate":["Estate wagon","Cross hatch","Estate tourer","Trail wagon"],
	"city":["Microcar","Retro hatchback"],
	"kei":["Kei hatchback"],
	"cab":["Town cab"]}
static func street(kind,n):
	var l=STREET.get(kind)
	return kind if l==null else l[absi(n)%l.size()]
# Colours these really leave the factory in. Others are painted from the catalogue.
const PAINT={
	"Yamaha YZ250F":"1240c8","Trail bike":"c9b58b","Enduro":"f05a00","Supermoto":"e8e34a","Sport bike":"1238b0","Cruiser":"15161a","Touring bike":"5c1018",
	"Cafe racer":"8a9095","Motor scooter":"e9e9e6","Cargo scooter":"2c3036","Quad ATV":"d01a1c","Farm quad":"a51d1f","Commuter motorcycle":"c4161c","Scrambler":"3c4a35",
	"Adventure bike":"20408c","Trials bike":"d3141c","Pit bike":"d81a1e","Flat tracker":"a01218","Bobber":"16171a","Chopper":"3a0f52","Sport tourer":"2f9c25",
	"Courier motorcycle":"1a1b1f","Classic scooter":"a9d3c8","Electric scooter":"e6e7ea","Delivery moped":"24508c","Racing quad":"1240c8","Trail quad":"3f5a38","Utility quad":"e2b714",
	"Side-by-side UTV":"c01818","Ranch UTV":"2f6b24","Forest UTV":"4d5a3c",
	"Off-road SUV":"b8231a","Rally car":"0f2f9a","Lowrider":"6a1030","Classic coupe":"0f3f8c","Club coupe":"a81218","Hybrid sedan":"b9d3dc","Town cab":"0c0d0f","Postal van":"e9e9e6",
	"Track coupe":"3fae2a","Nissan Rogue":"7b1f24","Honda Fit LX":"2b5fa8","Family sedan":"b9bcc0","City sedan":"8f949a","Crossover":"3a4a5c","Compact SUV":"dfe1e2","Electric sedan":"e9eaec",
	"Crew-cab pickup":"1c3f78","Work pickup":"e9e9e6","Luxury saloon":"14151a","Executive sedan":"1a1c22","Spider":"c40d12","Family van":"8d2430","Full-size SUV":"101114","Safari SUV":"4a5a45"}
const FAMILY_PAINT={"Apex":["c40d12","e8c400","b30a10","d8d8d4","c40d12"],"Serrano":["5fae1f","e87400","f0c800","b89a6a","1f6fd0"],"Longbow":["b9bcc0","1a1c22","4fae2a","c8c4b8","e87400"],"Alpine":["1f6fd8","e9eaec","1c2f66","1f6fd8","1f6fd8"],"Nightfall":["8f949a","2a2c44","e9eaec","c40d12","e9eaec"],"Quartz":["f06a00","1f2a3c","57a81f","b89a6a","f06a00"],"Summit":["b9bcc0","1f3f7c","e8c400","c8b48c","e9eaec"],"Mesa":["4a4e54","c40d12","5c1f8c","c8b48c","f06a00"],"Cinder":["c40d12","1c3f78","f0b400","c8c4b8","1238b0"],"Highline":["e9eaec","4a5a68","c40d12","1f3f7c","1f5fd0"],"Glacier":["e9eaec","2a3a5c","c01020","8f949a","1a1c22"],"Palisade":["1a1c22","e9eaec","2a3a5c","8f949a","c01020"]}
static func colour(key):
	if PAINT.has(key): return PAINT[key]
	var p=key.rsplit(" ",true,1)
	if p.size()==2 and FAMILY_PAINT.has(p[0]) and TRIM.has(p[1]): return FAMILY_PAINT[p[0]][TRIM.find(p[1])]
	return ""
# Where the maker's name goes on the side of a bike: height, distance along, longest it may be.
const SIDE={"dirt":[.875,-.255,.25],"trials":[.85,-.30,.18],"race":[.76,-.26,.24],"adventure":[.83,-.24,.20],"cruiser":[.86,-.17,.20],"tourer":[.86,-.17,.20],"bobber":[.86,-.17,.18],"chopper":[.86,-.17,.18],"cafe":[.95,-.18,.20],"naked":[.95,-.18,.18],"tracker":[.95,-.18,.20]}
