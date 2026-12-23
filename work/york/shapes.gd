extends RefCounted
# The body and trim of every named road car. Original geometry, including models based on published dimensions.
# A design is a base body plus what makes this one different. Lengths in metres, front is -Z.
# L length, W width, H height, fo front overhang, wb wheelbase, r wheel radius, low ground clearance,
# hood height of the leading edge, cowl height at the windscreen, cz windscreen base, g0/g1 roof start and end,
# back base of the rear window, deck height of the tail, belt window line, nose/tail rounding, tum how far the sides lean in.
const BASE={
	"sedan":{"L":4.86,"W":1.85,"H":1.45,"fo":.93,"wb":2.84,"r":.338,"low":.17,"hood":.74,"cowl":1.0,"cz":-1.02,"g0":-.22,"g1":.98,"back":1.72,"deck":1.06,"belt":.93,"seats":2,"doors":4,"top":54.},
	"hatch":{"L":4.10,"W":1.77,"H":1.47,"fo":.82,"wb":2.56,"r":.318,"low":.16,"hood":.75,"cowl":1.0,"cz":-.96,"g0":-.24,"g1":1.42,"back":1.90,"deck":1.04,"belt":.93,"seats":2,"doors":4,"top":48.},
	"city":{"L":3.10,"W":1.60,"H":1.55,"fo":.58,"wb":2.05,"r":.285,"low":.17,"hood":.80,"cowl":1.03,"cz":-.80,"g0":-.24,"g1":.98,"back":1.40,"deck":1.02,"belt":.95,"seats":1,"doors":2,"top":38.},
	"wagon":{"L":4.82,"W":1.85,"H":1.48,"fo":.93,"wb":2.82,"r":.340,"low":.18,"hood":.75,"cowl":1.0,"cz":-1.02,"g0":-.22,"g1":1.86,"back":2.32,"deck":1.08,"belt":.94,"seats":2,"doors":4,"rear":"wagon","top":54.},
	"suv":{"L":4.72,"W":1.93,"H":1.74,"fo":.90,"wb":2.80,"r":.378,"low":.24,"hood":.98,"cowl":1.18,"cz":-1.06,"g0":-.38,"g1":1.78,"back":2.24,"deck":1.20,"belt":1.10,"seats":2,"doors":4,"rear":"wagon","tum":.24,"clad":1,"top":50.},
	"coupe":{"L":4.50,"W":1.87,"H":1.32,"fo":.88,"wb":2.62,"r":.342,"low":.135,"hood":.66,"cowl":.92,"cz":-.72,"g0":.06,"g1":.86,"back":1.74,"deck":.96,"belt":.86,"seats":1,"doors":2,"top":72.},
	"mid":{"L":4.52,"W":1.96,"H":1.15,"fo":1.02,"wb":2.66,"r":.345,"low":.115,"hood":.52,"cowl":.80,"cz":-1.20,"g0":-.26,"g1":.48,"back":1.94,"deck":.92,"belt":.77,"seats":1,"doors":2,"mid":1,"tum":.34,"top":88.},
	"open":{"L":4.20,"W":1.78,"H":1.24,"fo":.82,"wb":2.48,"r":.322,"low":.135,"hood":.64,"cowl":.88,"cz":-.58,"g0":.02,"g1":.70,"back":1.05,"deck":.92,"belt":.82,"seats":1,"doors":2,"open":1,"top":66.},
	"muscle":{"L":4.86,"W":1.94,"H":1.36,"fo":.93,"wb":2.78,"r":.352,"low":.15,"hood":.80,"cowl":.98,"cz":-.62,"g0":.08,"g1":.92,"back":1.72,"deck":1.03,"belt":.91,"seats":1,"doors":2,"top":70.},
	"pickup":{"L":5.70,"W":1.99,"H":1.86,"fo":.96,"wb":3.58,"r":.410,"low":.33,"hood":1.10,"cowl":1.26,"cz":-1.36,"g0":-.68,"g1":.62,"back":.92,"deck":1.17,"belt":1.13,"seats":1,"doors":2,"bed":[1.02,2.72],"tum":.22,"clad":1,"top":48.},
	"van":{"L":5.40,"W":2.02,"H":2.36,"fo":.90,"wb":3.40,"r":.360,"low":.22,"hood":.98,"cowl":1.28,"cz":-2.10,"g0":-1.30,"g1":2.60,"back":2.68,"deck":1.16,"belt":1.13,"seats":1,"doors":2,"rear":"van","tum":.09,"top":40.},
	"bus":{"L":10.8,"W":2.50,"H":3.05,"fo":2.10,"wb":5.90,"r":.490,"low":.30,"hood":1.24,"cowl":1.34,"cz":-5.34,"g0":-5.02,"g1":5.26,"back":5.36,"deck":1.24,"belt":1.22,"seats":1,"doors":2,"rear":"bus","tum":.03,"top":31.}}
# lamp: slim wide round stack led quad tall   grille: bars mesh vertical none slot wide egg   tail: strip classic round tall led pill
# rim: spoke twin mesh steel dish turbine aero rugged   wing: lip duck gt   kit: extras by name
const LINES={
	# Twenty families of road cars. Each has a body of its own; its five versions differ in stance, aero and trim.
	"Apex":["mid",{"L":4.44,"hood":.50,"H":1.13,"cz":-1.24,"lamp":"slim","grille":"none","tail":"round","rim":"twin","crease":.9}],
	"Serrano":["mid",{"L":4.60,"W":2.0,"H":1.18,"hood":.56,"g1":.60,"back":2.02,"deck":.99,"lamp":"led","grille":"none","tail":"strip","rim":"turbine","crease":1.3}],
	"Longbow":["coupe",{"L":4.76,"H":1.27,"wb":2.78,"cz":-.42,"g0":.34,"g1":1.02,"back":1.96,"deck":.92,"hood":.63,"lamp":"slim","grille":"egg","tail":"pill","rim":"spoke","spokes":7}],
	"Alpine":["coupe",{"L":4.18,"W":1.80,"H":1.25,"wb":2.42,"cz":-.80,"g0":-.10,"g1":.62,"back":1.78,"deck":.82,"hood":.64,"lamp":"quad","grille":"none","tail":"pill","rim":"mesh"}],
	"Azur":["open",{"L":4.42,"W":1.84,"wb":2.60,"hood":.62,"lamp":"slim","grille":"slot","tail":"strip","rim":"twin"}],
	"Brookline":["sedan",{"L":5.06,"W":1.90,"wb":3.0,"H":1.47,"cz":-.96,"hood":.80,"cowl":1.03,"deck":1.10,"lamp":"wide","grille":"vertical","tail":"tall","rim":"spoke","spokes":10,"chrome":1}],
	"Cinder":["muscle",{"L":4.80,"hood":.82,"lamp":"led","grille":"wide","tail":"tall","rim":"spoke","spokes":5,"crease":1.4}],
	"Driftwood":["coupe",{"L":4.54,"H":1.36,"wb":2.66,"g1":1.16,"back":2.08,"deck":.98,"hood":.70,"lamp":"wide","grille":"mesh","tail":"round","rim":"mesh"}],
	"Glacier":["suv",{"L":4.62,"H":1.68,"g1":1.60,"back":2.22,"deck":1.16,"lamp":"slim","grille":"none","tail":"strip","rim":"aero","clad":0,"r":.385}],
	"Highline":["hatch",{"L":4.28,"W":1.80,"H":1.44,"g1":1.46,"back":2.02,"lamp":"wide","grille":"mesh","tail":"led","rim":"twin"}],
	"Horizon":["open",{"L":4.70,"W":1.88,"wb":2.74,"H":1.31,"cz":-.72,"g0":-.10,"g1":1.02,"back":1.36,"deck":1.0,"hood":.72,"cowl":.95,"belt":.88,"seats":2,"lamp":"wide","grille":"bars","tail":"pill","rim":"spoke","spokes":9,"chrome":1}],
	"Junction":["wagon",{"L":4.74,"H":1.52,"g1":1.92,"lamp":"led","grille":"bars","tail":"tall","rim":"spoke","spokes":8,"kit":["rack"]}],
	"Mariner":["coupe",{"L":4.86,"W":1.92,"H":1.35,"wb":2.88,"cz":-.72,"g0":.10,"g1":.98,"back":1.92,"deck":1.0,"hood":.72,"lamp":"slim","grille":"bars","tail":"strip","rim":"spoke","spokes":9,"chrome":1}],
	"Mesa":["muscle",{"L":4.94,"W":1.98,"H":1.38,"hood":.86,"cowl":1.0,"lamp":"quad","grille":"slot","tail":"round","rim":"dish"}],
	"Nightfall":["coupe",{"L":4.70,"W":1.96,"H":1.24,"wb":2.74,"cz":-.56,"g0":.24,"g1":1.0,"back":2.06,"deck":.94,"hood":.60,"lamp":"slim","grille":"egg","tail":"strip","rim":"turbine","crease":1.5}],
	"Orchid":["open",{"L":4.02,"W":1.73,"H":1.22,"wb":2.34,"cz":-.50,"hood":.66,"lamp":"round","grille":"slot","tail":"round","rim":"mesh"}],
	"Palisade":["sedan",{"L":4.70,"W":1.84,"H":1.42,"cz":-1.10,"g0":-.30,"g1":1.02,"back":1.86,"hood":.70,"deck":1.04,"lamp":"led","grille":"none","tail":"led","rim":"aero"}],
	"Quartz":["mid",{"L":4.70,"W":2.02,"H":1.10,"hood":.48,"cz":-1.34,"g0":-.38,"g1":.40,"back":2.06,"deck":.88,"lamp":"led","grille":"none","tail":"led","rim":"mesh","crease":1.6}],
	"Rivermark":["hatch",{"L":3.92,"W":1.74,"H":1.50,"g1":1.38,"back":1.76,"hood":.79,"lamp":"round","grille":"bars","tail":"tall","rim":"spoke","spokes":8}],
	"Summit":["coupe",{"L":4.40,"W":1.90,"H":1.30,"wb":2.50,"cz":-.86,"g0":-.10,"g1":.66,"back":2.0,"deck":.86,"hood":.66,"lamp":"round","grille":"none","tail":"strip","rim":"twin"}]}
const TRIMS={
	"Road":{},
	"Touring":{"grow":.10,"low+":.012,"rim":"spoke","spokes":12,"chrome":1,"exhaust":2},
	"Clubsport":{"low+":-.022,"W+":.03,"wing":"duck","kit+":["splitter","skirts"],"rim":"twin","dark":1,"exhaust":4,"faster":4.},
	"Rally":{"low+":.075,"r+":.012,"wing":"lip","kit+":["pods","flaps","stripe","scoop","number"],"rim":"rugged","exhaust":1},
	"Track":{"low+":-.035,"W+":.05,"wing":"gt","kit+":["splitter","skirts","canards","number","scoop"],"rim":"mesh","dark":1,"exhaust":4,"faster":7.}}
const NAMED={
	"Microcar":["city",{"L":2.72,"wb":1.84,"lamp":"round","grille":"slot","tail":"round","rim":"steel"}],
	"Honda Fit LX":["hatch",{"L":4.10,"W":1.702,"H":1.524,"wb":2.53,"fo":.83,"g1":1.52,"back":1.94,"cz":-1.14,"g0":-.39,"hood":.69,"r":.295,"doors":4,"lamp":"wide","grille":"slot","tail":"tall","rim":"steel"}],
	"Hot hatch":["hatch",{"doors":2,"low":.13,"W":1.82,"lamp":"led","grille":"mesh","tail":"led","rim":"twin","wing":"lip","exhaust":2,"dark":1,"kit":["splitter","skirts"],"top":64.}],
	"Coupe":["coupe",{"lamp":"wide","grille":"bars","tail":"led","rim":"spoke","spokes":10}],
	"Sports coupe":["coupe",{"L":4.36,"H":1.27,"cz":-.60,"g0":.16,"hood":.62,"lamp":"slim","grille":"egg","tail":"round","rim":"twin","wing":"lip","exhaust":2}],
	"Roadster":["open",{"L":3.98,"W":1.74,"H":1.23,"lamp":"slim","grille":"slot","tail":"round","rim":"twin"}],
	"Convertible":["open",{"L":4.76,"W":1.86,"H":1.38,"wb":2.78,"cz":-.86,"g0":-.18,"g1":1.02,"back":1.40,"deck":1.04,"hood":.76,"cowl":.99,"belt":.92,"seats":2,"lamp":"wide","grille":"bars","tail":"classic","rim":"spoke","spokes":9,"chrome":1}],
	"Family sedan":["sedan",{"lamp":"wide","grille":"bars","tail":"classic","rim":"spoke","spokes":10}],
	"Executive sedan":["sedan",{"L":5.12,"W":1.91,"wb":3.04,"H":1.47,"hood":.78,"lamp":"led","grille":"vertical","tail":"led","rim":"turbine","chrome":1,"exhaust":2}],
	"Muscle car":["muscle",{"lamp":"quad","grille":"wide","tail":"classic","rim":"spoke","spokes":5,"kit":["stripe","scoop"],"exhaust":2}],
	"Lowrider":["sedan",{"L":5.50,"W":1.98,"H":1.40,"wb":3.05,"fo":1.02,"low":.085,"r":.315,"hood":.84,"cowl":.98,"deck":.99,"g1":1.02,"back":1.56,"lamp":"quad","grille":"egg","tail":"tall","rim":"wire","chrome":2,"square":1}],
	"Estate wagon":["wagon",{"lamp":"wide","grille":"bars","tail":"tall","rim":"spoke","spokes":10,"kit":["rack"]}],
	"Taxi":["sedan",{"L":4.96,"H":1.49,"lamp":"wide","grille":"bars","tail":"classic","rim":"steel","kit":["taxi","checks"],"paint":"f0b400"}],
	"Rally car":["hatch",{"L":4.30,"W":1.84,"low":.22,"doors":4,"lamp":"wide","grille":"mesh","tail":"tall","rim":"rugged","wing":"gt","kit":["pods","flaps","scoop","number","stripe"],"top":66.}],
	"Crossover":["suv",{"L":4.44,"H":1.62,"hood":.92,"cowl":1.12,"belt":1.04,"deck":1.14,"g1":1.52,"back":2.06,"lamp":"slim","grille":"mesh","tail":"led","rim":"twin"}],
	"Off-road SUV":["suv",{"L":4.60,"W":1.96,"H":1.90,"low":.34,"r":.425,"hood":1.16,"cowl":1.26,"cz":-.98,"g0":-.58,"g1":2.02,"back":2.24,"belt":1.18,"deck":1.24,"lamp":"round","grille":"vertical","tail":"tall","rim":"rugged","square":1,"tum":.12,"kit":["spare","rack","bullbar","snorkel"]}],
	"Full-size SUV":["suv",{"L":5.44,"W":2.05,"H":1.92,"wb":3.10,"fo":1.02,"r":.42,"hood":1.12,"cowl":1.26,"g1":2.24,"back":2.62,"belt":1.17,"deck":1.27,"lamp":"stack","grille":"wide","tail":"tall","rim":"spoke","spokes":6,"chrome":1,"kit":["rack"]}],
	"Mini pickup":["pickup",{"L":4.50,"W":1.68,"H":1.60,"wb":2.75,"fo":.78,"r":.33,"low":.24,"hood":.92,"cowl":1.06,"cz":-1.0,"g0":-.44,"g1":.40,"back":.64,"deck":1.0,"belt":.97,"bed":[.74,2.12],"clad":0,"lamp":"wide","grille":"bars","tail":"tall","rim":"steel"}],
	"Work pickup":["pickup",{"lamp":"stack","grille":"bars","tail":"tall","rim":"steel","kit":["ladder","beacon"]}],
	"Crew-cab pickup":["pickup",{"L":5.96,"wb":3.74,"doors":4,"seats":2,"g1":1.22,"back":1.50,"bed":[1.60,2.86],"lamp":"led","grille":"wide","tail":"tall","rim":"spoke","spokes":6,"chrome":1}],
	"Panel van":["van",{"lamp":"tall","grille":"bars","tail":"tall","rim":"steel"}],
	"Camper van":["van",{"L":5.90,"H":2.62,"wb":3.70,"lamp":"tall","grille":"slot","tail":"tall","rim":"spoke","spokes":8,"kit":["windows","awning","rack"]}],
	"Minibus":["bus",{"L":6.60,"W":2.08,"H":2.62,"fo":.95,"wb":3.90,"r":.37,"hood":1.02,"cowl":1.26,"cz":-2.72,"g0":-1.98,"g1":3.10,"back":3.22,"low":.24,"belt":1.12,"lamp":"wide","grille":"bars","tail":"tall","rim":"steel"}],
	"Shuttle bus":["bus",{"L":7.60,"W":2.22,"H":2.92,"fo":1.0,"wb":4.60,"r":.40,"hood":1.08,"cowl":1.30,"cz":-3.10,"g0":-2.42,"g1":3.60,"back":3.72,"low":.26,"belt":1.18,"lamp":"tall","grille":"wide","tail":"round","rim":"steel","kit":["band"]}],
	"City bus":["bus",{"lamp":"round","grille":"slot","tail":"round","rim":"bus","kit":["sign","band","podroof"]}],
	"School bus":["bus",{"L":10.4,"H":2.95,"fo":1.02,"wb":6.60,"hood":1.36,"cowl":1.60,"cz":-3.74,"g0":-3.34,"g1":5.02,"back":5.14,"belt":1.34,"deck":1.36,"lamp":"round","grille":"bars","tail":"round","rim":"steel","paint":"f2a900","kit":["school"]}],
	"Highway coach":["bus",{"L":12.4,"H":3.60,"fo":2.6,"wb":6.40,"cz":-6.10,"g0":-5.52,"g1":6.0,"back":6.16,"belt":1.72,"cowl":1.80,"hood":1.70,"deck":1.74,"lamp":"slim","grille":"none","tail":"tall","rim":"bus","kit":["band","podroof"],"top":36.}],
	"Step delivery truck":["van",{"L":6.60,"W":2.20,"H":2.92,"fo":.94,"wb":4.10,"r":.40,"low":.32,"cz":-2.86,"g0":-2.56,"g1":3.18,"back":3.26,"hood":1.14,"cowl":1.42,"belt":1.34,"deck":1.36,"square":1,"lamp":"round","grille":"slot","tail":"round","rim":"steel","kit":["shelves"]}],
	"Electric microcar":["city",{"L":2.60,"W":1.52,"H":1.52,"wb":1.80,"lamp":"led","grille":"none","tail":"strip","rim":"aero"}],
	"Bubble car":["city",{"L":2.44,"W":1.48,"H":1.40,"wb":1.62,"fo":.46,"r":.24,"hood":.66,"cowl":.88,"belt":.80,"deck":.78,"cz":-.92,"g0":-.40,"g1":.46,"back":1.04,"nose":.7,"tail0":.5,"nw":.44,"tw":.5,"lamp":"round","grille":"none","tail":"round","rim":"steel","chrome":1,"tum":.42}],
	"Kei hatchback":["city",{"L":3.40,"W":1.48,"H":1.74,"wb":2.44,"fo":.50,"doors":4,"seats":2,"hood":.88,"cowl":1.06,"cz":-1.22,"g0":-.74,"g1":1.44,"back":1.62,"tum":.12,"square":1,"lamp":"tall","grille":"slot","tail":"tall","rim":"steel"}],
	"Urban EV":["hatch",{"L":3.86,"H":1.56,"wb":2.58,"fo":.66,"hood":.82,"cz":-1.14,"g0":-.44,"g1":1.36,"back":1.76,"lamp":"round","grille":"none","tail":"strip","rim":"aero"}],
	"Retro hatchback":["hatch",{"L":3.64,"W":1.64,"H":1.42,"wb":2.36,"fo":.68,"doors":2,"hood":.82,"cowl":.97,"g1":1.22,"back":1.54,"r":.29,"lamp":"round","grille":"egg","tail":"round","rim":"mesh","chrome":2}],
	"Three-door hatchback":["hatch",{"doors":2,"L":3.96,"lamp":"wide","grille":"slot","tail":"tall","rim":"spoke","spokes":8}],
	"Cross hatch":["hatch",{"L":4.22,"H":1.56,"low":.23,"r":.345,"hood":.82,"cowl":1.05,"clad":1,"lamp":"slim","grille":"mesh","tail":"tall","rim":"twin","kit":["rack"]}],
	"Turbo hatch":["hatch",{"L":4.02,"W":1.84,"low":.12,"doors":2,"lamp":"led","grille":"egg","tail":"led","rim":"mesh","wing":"lip","kit":["scoop","skirts"],"exhaust":4,"top":68.}],
	"Cup hatch":["hatch",{"L":3.90,"W":1.80,"H":1.38,"low":.10,"doors":2,"lamp":"wide","grille":"mesh","tail":"tall","rim":"twin","wing":"gt","kit":["splitter","number","stripe"],"dark":1,"exhaust":1,"top":68.}],
	"Club coupe":["coupe",{"L":4.32,"H":1.34,"hood":.70,"lamp":"quad","grille":"bars","tail":"classic","rim":"mesh","wing":"lip"}],
	"Grand tourer":["coupe",{"L":4.92,"W":1.95,"H":1.31,"wb":2.92,"cz":-.44,"g0":.34,"g1":1.14,"back":2.10,"hood":.70,"lamp":"slim","grille":"wide","tail":"pill","rim":"turbine","chrome":1,"exhaust":4}],
	"Classic coupe":["coupe",{"L":4.58,"W":1.76,"H":1.38,"hood":.80,"cowl":.95,"deck":.96,"g0":-.04,"g1":.84,"back":1.58,"low":.17,"r":.325,"lamp":"round","grille":"vertical","tail":"round","rim":"wire","chrome":2,"top":52.}],
	"Track coupe":["coupe",{"L":4.48,"W":1.96,"H":1.24,"low":.09,"lamp":"slim","grille":"mesh","tail":"strip","rim":"mesh","wing":"gt","kit":["splitter","canards","skirts","scoop","number"],"dark":1,"exhaust":4,"top":80.}],
	"Rally coupe":["coupe",{"L":4.28,"H":1.38,"low":.21,"hood":.74,"lamp":"quad","grille":"mesh","tail":"round","rim":"rugged","wing":"duck","kit":["pods","flaps","number","stripe"],"top":66.}],
	"Targa":["open",{"L":4.36,"W":1.84,"H":1.27,"lamp":"round","grille":"none","tail":"strip","rim":"twin","kit":["hoop"]}],
	"Vintage roadster":["open",{"L":4.10,"W":1.62,"H":1.26,"wb":2.52,"cz":-.24,"g0":.10,"g1":.78,"back":1.12,"hood":.82,"cowl":.93,"deck":.80,"r":.335,"nw":.50,"lamp":"round","grille":"vertical","tail":"round","rim":"wire","chrome":2,"top":46.}],
	"Club roadster":["open",{"L":3.80,"W":1.70,"wb":2.30,"H":1.20,"lamp":"quad","grille":"egg","tail":"round","rim":"mesh","kit":["hoop"]}],
	"Spider":["open",{"L":4.48,"W":1.95,"H":1.17,"wb":2.64,"fo":1.02,"cz":-1.12,"g0":-.42,"g1":.42,"back":.86,"hood":.52,"cowl":.80,"belt":.77,"deck":.90,"mid":1,"lamp":"led","grille":"none","tail":"round","rim":"turbine","kit":["hoop"],"top":84.}],
	"Touring cabriolet":["open",{"L":4.84,"W":1.88,"H":1.36,"wb":2.84,"cz":-.80,"g0":-.12,"g1":1.10,"back":1.46,"deck":1.04,"hood":.80,"cowl":1.0,"belt":.94,"seats":2,"lamp":"round","grille":"vertical","tail":"pill","rim":"wire","chrome":2}],
	"City sedan":["sedan",{"L":4.36,"W":1.74,"H":1.47,"wb":2.58,"fo":.82,"back":1.60,"lamp":"wide","grille":"slot","tail":"tall","rim":"steel"}],
	"Hybrid sedan":["sedan",{"L":4.62,"H":1.45,"cz":-1.18,"g0":-.30,"g1":.86,"back":2.02,"hood":.68,"deck":1.10,"lamp":"slim","grille":"slot","tail":"strip","rim":"aero"}],
	"Electric sedan":["sedan",{"L":4.92,"W":1.92,"H":1.43,"wb":2.96,"cz":-1.24,"g0":-.28,"g1":.94,"back":1.98,"hood":.66,"cowl":.97,"r":.352,"lamp":"led","grille":"none","tail":"strip","rim":"turbine"}],
	"Classic saloon":["sedan",{"L":4.72,"W":1.74,"H":1.48,"hood":.86,"cowl":.98,"deck":1.0,"cz":-.90,"g0":-.30,"g1":.96,"back":1.48,"square":1,"r":.325,"lamp":"round","grille":"vertical","tail":"tall","rim":"dish","chrome":2,"top":46.}],
	"Sport saloon":["sedan",{"L":4.80,"W":1.90,"H":1.42,"low":.135,"lamp":"led","grille":"egg","tail":"led","rim":"twin","wing":"lip","exhaust":4,"dark":1,"kit":["splitter","skirts"],"top":74.}],
	"Luxury saloon":["sedan",{"L":5.36,"W":1.98,"H":1.54,"wb":3.26,"fo":.94,"hood":.88,"cowl":1.08,"deck":1.10,"cz":-1.0,"g1":1.20,"back":1.94,"r":.37,"lamp":"quad","grille":"vertical","tail":"tall","rim":"dish","chrome":2}],
	"Town cab":["hatch",{"L":4.58,"W":1.80,"H":1.80,"wb":2.88,"fo":.80,"r":.345,"hood":.92,"cowl":1.09,"cz":-.98,"g0":-.42,"g1":1.46,"back":2.04,"deck":1.05,"belt":1.0,"tum":.20,"lamp":"round","grille":"vertical","tail":"tall","rim":"steel","chrome":1,"paint":"15161a","kit":["taxi"]}],
	"Airport taxi":["wagon",{"L":4.92,"H":1.66,"cowl":1.06,"belt":.99,"deck":1.12,"lamp":"wide","grille":"bars","tail":"tall","rim":"steel","paint":"e9e9e4","kit":["taxi","checks"]}],
	"Patrol car":["sedan",{"L":5.06,"W":1.93,"H":1.50,"wb":2.98,"lamp":"wide","grille":"mesh","tail":"tall","rim":"steel","paint":"e8ebee","kit":["lightbar","patrol","bullbar"],"dark":1,"top":60.}],
	"Estate tourer":["wagon",{"L":4.98,"H":1.45,"wb":2.96,"g1":1.70,"back":2.42,"lamp":"led","grille":"bars","tail":"strip","rim":"turbine","chrome":1}],
	"Cross estate":["wagon",{"H":1.55,"low":.225,"r":.36,"clad":1,"lamp":"slim","grille":"vertical","tail":"tall","rim":"spoke","spokes":7,"kit":["rack"]}],
	"Sport wagon":["wagon",{"L":4.78,"W":1.91,"H":1.42,"low":.13,"g1":1.74,"back":2.34,"lamp":"led","grille":"egg","tail":"led","rim":"twin","exhaust":4,"dark":1,"kit":["splitter","skirts"],"wing":"lip","top":72.}],
	"Trail wagon":["wagon",{"H":1.68,"low":.28,"r":.385,"hood":.88,"cowl":1.10,"belt":1.03,"deck":1.14,"clad":1,"square":1,"lamp":"quad","grille":"bars","tail":"tall","rim":"rugged","kit":["rack","pods","flaps"]}],
	"Compact SUV":["suv",{"L":4.28,"W":1.84,"H":1.65,"wb":2.60,"g1":1.52,"back":1.98,"lamp":"wide","grille":"bars","tail":"tall","rim":"spoke","spokes":7}],
	"Nissan Rogue":["suv",{"L":4.648,"W":1.839,"wb":2.705,"H":1.689,"fo":.9,"lamp":"slim","grille":"wide","tail":"wide","rim":"split","rails":1}],
	"Safari SUV":["suv",{"L":4.80,"H":2.06,"low":.36,"r":.43,"hood":1.18,"cowl":1.30,"cz":-.96,"g0":-.56,"g1":2.12,"back":2.34,"belt":1.22,"deck":1.28,"square":1,"tum":.10,"lamp":"round","grille":"bars","tail":"round","rim":"steel","paint":"c2a878","kit":["rack","ladder","snorkel","bullbar","pods"]}],
	"Mountain SUV":["suv",{"L":4.86,"H":1.83,"low":.30,"r":.41,"hood":1.08,"cowl":1.23,"belt":1.15,"deck":1.24,"lamp":"stack","grille":"mesh","tail":"tall","rim":"rugged","kit":["rack","flaps"]}],
	"Park ranger truck":["pickup",{"doors":4,"seats":2,"L":5.80,"wb":3.66,"g1":1.10,"back":1.38,"bed":[1.48,2.78],"paint":"e6e6dc","lamp":"wide","grille":"bars","tail":"tall","rim":"rugged","kit":["lightbar","ranger","bullbar"]}],
	"Kei truck":["pickup",{"L":3.40,"W":1.48,"H":1.78,"wb":1.95,"fo":.50,"r":.27,"low":.24,"hood":.94,"cowl":1.08,"cz":-1.52,"g0":-1.24,"g1":-.36,"back":-.24,"deck":.92,"belt":.92,"bed":[-.12,1.60],"clad":0,"square":1,"tum":.10,"lamp":"round","grille":"none","tail":"tall","rim":"steel","top":36.}],
	"Orchard pickup":["pickup",{"L":4.92,"W":1.84,"H":1.78,"hood":1.10,"cowl":1.18,"wb":2.96,"fo":.84,"cz":-1.0,"g0":-.56,"g1":.42,"back":.70,"bed":[.80,2.34],"r":.39,"lamp":"round","grille":"vertical","tail":"round","rim":"dish","chrome":2,"clad":0,"top":40.}],
	"Fleetside pickup":["pickup",{"L":5.44,"W":1.98,"H":1.76,"low":.26,"r":.38,"hood":1.02,"cowl":1.17,"square":1,"lamp":"quad","grille":"wide","tail":"tall","rim":"dish","chrome":2,"clad":0}],
	"Sport pickup":["pickup",{"L":5.52,"W":2.06,"H":1.76,"low":.24,"r":.41,"lamp":"led","grille":"mesh","tail":"led","rim":"twin","dark":1,"exhaust":2,"kit":["stripe","scoop","hoop"],"top":66.}],
	"Compact van":["van",{"L":4.44,"W":1.82,"H":1.84,"wb":2.74,"fo":.84,"r":.32,"hood":.86,"cowl":1.12,"cz":-1.42,"g0":-.74,"g1":2.02,"back":2.14,"belt":1.02,"deck":1.04,"lamp":"tall","grille":"slot","tail":"tall","rim":"steel"}],
	"Catering van":["van",{"L":5.80,"H":2.66,"wb":3.60,"lamp":"tall","grille":"bars","tail":"tall","rim":"steel","paint":"e8dfc8","kit":["hatchway","awning"]}],
	"Postal van":["van",{"L":4.64,"W":1.90,"H":2.16,"wb":2.80,"fo":.70,"cz":-1.94,"g0":-1.50,"g1":2.14,"back":2.24,"square":1,"lamp":"round","grille":"slot","tail":"round","rim":"steel","paint":"eceff2","kit":["band"]}],
	"Family van":["van",{"L":4.98,"W":1.96,"H":1.78,"wb":3.04,"fo":.94,"r":.35,"hood":.84,"cowl":1.10,"cz":-1.62,"g0":-.70,"g1":2.02,"back":2.36,"belt":1.0,"deck":1.08,"tum":.20,"seats":2,"doors":4,"rear":"wagon","lamp":"wide","grille":"bars","tail":"tall","rim":"spoke","spokes":10,"kit":["rack"]}],
	"Pop-top camper":["van",{"L":4.60,"W":1.80,"H":1.98,"wb":2.62,"fo":.86,"r":.33,"hood":.98,"cowl":1.16,"cz":-2.10,"g0":-1.72,"g1":2.02,"back":2.18,"belt":1.10,"nose":.45,"lamp":"round","grille":"none","tail":"tall","rim":"dish","chrome":2,"kit":["windows","poptop","twotone"]}],
	"Tour minibus":["bus",{"L":7.0,"W":2.14,"H":2.74,"fo":1.0,"wb":4.10,"r":.38,"hood":1.04,"cowl":1.28,"cz":-2.92,"g0":-2.10,"g1":3.30,"back":3.42,"low":.24,"belt":1.10,"lamp":"slim","grille":"mesh","tail":"strip","rim":"spoke","spokes":8,"kit":["band"]}],
	"Dune buggy":["open",{"L":3.30,"W":1.70,"H":1.42,"wb":2.12,"fo":.52,"low":.30,"r":.36,"hood":.74,"cowl":.92,"cz":-.50,"g0":-.20,"g1":.50,"back":.90,"deck":.86,"nw":.5,"tw":.6,"nose":.6,"lamp":"round","grille":"none","tail":"round","rim":"dish","kit":["hoop","pods"],"top":42.}]}
const Real=preload("res://real.gd")
static var made={}
static func true_size(d,to):
	# The real car's measurements. Everything between the wheels moves along with them.
	if to.is_empty(): return
	var a=d.get("at",-d.L*.5)
	var was={"f":a+d.fo,"g":a+d.fo+d.wb,"b":a+d.L,"H":d.H,"L":d.L}
	for k in to: d[k]=to[k]
	if not to.has("fo"): d.fo*=lerpf(1.,(d.L-d.wb)/maxf(.5,was.L-(was.g-was.f)),.8)
	var a1=d.get("at",-d.L*.5)
	var now={"f":a1+d.fo,"g":a1+d.fo+d.wb,"b":a1+d.L}
	var move=func(z):
		if z<was.f: return now.f+(z-was.f)
		if z<was.g: return lerpf(now.f,now.g,(z-was.f)/(was.g-was.f))
		return lerpf(now.g,now.b,(z-was.g)/maxf(.1,was.b-was.g))
	for k in ["cz","g0","g1","back"]: if not to.has(k): d[k]=move.call(d[k])
	if d.has("bed") and not to.has("bed"): d.bed=[move.call(d.bed[0]),move.call(d.bed[1])]
	var tall=d.H/was.H
	for k in ["hood","cowl","belt","deck"]: if not to.has(k): d[k]*=lerpf(1.,tall,.85)
static func pick(name1):
	# The full description of one named car.
	if made.has(name1): return made[name1]
	var d
	var row=NAMED.get(name1)
	if row:
		d=BASE[row[0]].duplicate(true)
		d.merge(row[1],true)
		d.base=row[0]
		true_size(d,Real.row(name1)[2])
	else:
		var parts=name1.rsplit(" ",true,1)
		if parts.size()<2 or not LINES.has(parts[0]) or not TRIMS.has(parts[1]): return null
		row=LINES[parts[0]]
		d=BASE[row[0]].duplicate(true)
		d.merge(row[1],true)
		d.base=row[0]
		true_size(d,Real.row(name1)[2])
		var t=TRIMS[parts[1]]
		for k in ["rim","spokes","chrome","exhaust","wing","dark"]:
			if t.has(k): d[k]=t[k]
		d.low=maxf(.075,d.low+t.get("low+",0.))
		d.W+=t.get("W+",0.)
		d.r+=t.get("r+",0.)
		d.top+=t.get("faster",0.)
		d.kit=d.get("kit",[])+t.get("kit+",[])
		if t.has("grow"):
			d.L+=t.grow
			d.wb+=t.grow*.6
			d.back+=t.grow*.4
	made[name1]=spec(d,name1)
	return made[name1]
static func spec(d,name1=""):
	var a=d.get("at",-d.L*.5)
	var b=a+d.L
	var f=a+d.fo
	var g=f+d.wb
	var w=d.W*.5
	var up=d.cowl-d.hood
	var sq=float(d.get("square",0))
	var low1=d.belt
	var back=minf(d.back,b-.05)
	var crown=.06 if sq>0 else .075
	var glass=d.H-d.cowl
	var fall=lerpf(.5,.78,sq)
	var sport=d.base in ["mid","coupe","open"]
	var s={"z":[a,b],"wheel":[f,g],"r":[d.r,d.r],"low":d.low,"nose":[d.get("nose",.30 if sq>0 else (.52 if sport else .42)),d.get("nw",.86 if sq>0 else (.74 if sport else .80)),d.get("tail0",.16 if sq>0 else .24),d.get("tw",.90 if sq>0 else .86)],
		"w":[[a,w*.965],[f,w],[(f+g)*.5,w*.982],[g,w*1.004],[b,w*.955]],
		"top":[[a,d.hood]]+([] if sport else [[a+(d.cz-a)*.10,d.hood+up*(fall-.20)]])+[[a+(d.cz-a)*.30,d.hood+up*(fall+(0. if sport else .10))],[a+(d.cz-a)*.68,d.hood+up*lerpf(.88,.96,sq)],[d.cz,d.cowl],[0. if d.cz<-.1 else d.cz+.3,d.cowl+.012],[maxf(back-.1,d.cz+.6),d.deck+.015],[b,d.deck-.01]],
		"roof":[[d.cz,d.cowl-.008],[lerpf(d.cz,d.g0,.5),d.cowl+glass*.56],[d.g0,d.H-crown*glass/.5],[d.g0+(d.g1-d.g0)*.38,d.H],[d.g1-(d.g1-d.g0)*.12,d.H-.012*glass/.5],[lerpf(d.g1,back,.42),lerpf(d.H,d.deck,.30)],[back,d.deck+.012]],
		"glass":[d.g0,d.g1],"tumble":d.get("tum",.30),"spokes":d.get("spokes",5),"rim":"1d1f22" if d.has("dark") else "8f9297","top_speed":d.get("top",50.),"d":d,"name":name1}
	# How the two ends bow, lean and curl, and how far in from the tips that reaches.
	var boxy=d.base in ["van","bus"] or sq>0
	s.reach=[minf(.85,d.fo-d.r-.075),maxf(.04,minf(.85,b-g-d.r-.075))]
	var kf=clampf(s.reach[0]/.45,.12,1.)
	var kb=clampf(s.reach[1]/.45,.12,1.)
	s.form=[[d.get("bow",.07 if boxy else .13)*kf,d.get("rake",.012 if boxy else .035)*kf,.012*kf if boxy else .022*kf],[d.get("bow1",.03 if boxy else .10)*kb,d.get("rake1",.006 if boxy or d.has("bed") else (-.012 if sport or d.base=="muscle" else .020))*kb,.004*kb if boxy or d.has("bed") else .022*kb]]
	s.ends_y=[d.hood,d.deck]
	s.belt=[]
	for k in s.top.size():
		var z=s.top[k][0]
		var gap=lerpf(.05,d.cowl-low1,clampf((z-a)/(d.cz-a),0.,1.)) if z<d.cz else (d.cowl-low1 if z<back-.2 else lerpf(d.cowl-low1,.10,.5))
		s.belt.append([z,s.top[k][1]-gap])
	var tall=d.get("rear","")
	if tall in ["van","bus"]: s.side=[d.g1-.05 if d.get("kit",[]).has("windows") or tall=="bus" else d.g0+.62,d.g1-.08 if d.get("kit",[]).has("windows") or tall=="bus" else d.g0+.62]
	elif tall=="wagon": s.side=[back-.42,d.g1-.16]
	else: s.side=[lerpf(d.g1,back,.42),d.g1-.10]
	var room=s.side[0]-d.cz
	var front=f+d.r+.12
	if tall=="bus":
		s.doors=[front-.0,front+.95] if d.fo<1.5 else [a+.42,a+1.52]
		s.post=-9.
	elif d.doors==4:
		var mid=lerpf(d.g0,d.g1 if tall!="wagon" else d.g1-.75,.46)
		s.doors=[maxf(front,d.cz+.16),mid,minf(mid+.98,s.side[0]+.02)]
		s.post=mid
	else:
		var end=minf(maxf(d.g0+.70,d.cz+1.25),g-d.r-.06)
		s.doors=[maxf(minf(front,d.cz+.35),a+.3),end]
		s.post=end if end<s.side[1] else -9.
	if d.has("bed"): s.bed=d.bed
	var seat_y=d.cowl+minf(.21,glass*.44)
	s.eye=[-w*.41,seat_y,maxf(d.g0+.30,d.cz+1.02)]
	if tall=="bus": s.eye=[-w*.52,d.cowl+.36,maxf(d.g0+.55,d.cz+1.02)]
	return s
