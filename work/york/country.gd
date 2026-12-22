extends RefCounted
# Which cars belong where. Borders are simple boxes, so right at a border the neighbour's cars may show up.
const MIX={
	"us":["family","suv","hybrid","electric","suv","pickup","family","van","electric","hybrid","family","sport","suv","pickup"],
	"europe":["supermini","estate","supermini","family","city","supermini","van","estate","supermini","electric","suv","supermini","estate","hybrid"],
	"uk":["supermini","estate","cab","supermini","suv","supermini","van","family","supermini","electric","city","supermini","estate","cab"],
	"japan":["kei","hybrid","kei","family","kei","hybrid","kei","supermini","city","van","kei","suv","hybrid","kei"],
	"india":["supermini","kei","supermini","suv","city","supermini","family","kei","supermini","suv","van","supermini","city","kei"],
	"asia":["family","electric","suv","supermini","electric","family","hybrid","suv","electric","van","family","supermini","electric","suv"],
	"seasia":["supermini","pickup","family","supermini","kei","suv","supermini","van","hybrid","supermini","pickup","suv","city","supermini"],
	"latin":["supermini","family","pickup","supermini","supermini","suv","van","family","supermini","pickup","supermini","suv","city","family"],
	"africa":["supermini","pickup","family","suv","van","supermini","pickup","family","suv","supermini","van","estate","suv","supermini"],
	"gulf":["suv","family","suv","pickup","suv","sport","family","suv","supermini","van","suv","family","electric","suv"],
	"oz":["suv","pickup","supermini","estate","suv","pickup","family","hybrid","suv","supermini","pickup","van","suv","electric"]}
# Taxi, then bus colours.
const TAXI={"us":"d9a514","europe":"e0d6b4","uk":"15161a","japan":"20304f","india":"1c1d1f","asia":"3a8a6a","seasia":"d6417e","latin":"e9eae6","africa":"e8e6df","gulf":"d9c9a0","oz":"e6e7e4"}
const TAXI_KIND={"us":"family","europe":"estate","uk":"cab","japan":"family","india":"supermini","asia":"family","seasia":"family","latin":"supermini","africa":"family","gulf":"family","oz":"family"}
const BUS={"us":"23627a","europe":"c9ced1","uk":"b0171d","japan":"d9d3bd","india":"b5432c","asia":"2f6fae","seasia":"c94c2e","latin":"d08a1e","africa":"dfe2e3","gulf":"b9402f","oz":"2c5fa3"}
const TITLE={"us":"North American","europe":"European","uk":"British","japan":"Japanese","india":"South Asian","asia":"East Asian","seasia":"Southeast Asian","latin":"Latin American","africa":"African","gulf":"Middle Eastern","oz":"Australian"}
static func within(lat,lon,a,b,c,d): return lat>=a and lat<=b and lon>=c and lon<=d
static func find(lat,lon):
	# Region name, and true where people drive on the left.
	if lon< -25. or (lon>172. and lat>50.):
		# The Americas
		if within(lat,lon,17.6,18.6,-65.1,-64.2) or within(lat,lon,17.6,18.6,-78.5,-76.1) or within(lat,lon,20.8,27.3,-79.4,-72.6): return ["latin",true]
		if within(lat,lon,18.5,23.,-161.,-154.): return ["us",false]
		if lat>32.6 or within(lat,lon,24.4,32.6,-88.,-79.5) or within(lat,lon,29.4,32.6,-104.5,-88.) or within(lat,lon,25.9,29.4,-99.3,-93.) or within(lat,lon,31.4,32.6,-114.8,-104.5): return ["us",false]
		return ["latin",false]
	if within(lat,lon,49.95,61.,-11.,1.78) and not (lat<51. and lon>1.1): return ["uk",true]
	if within(lat,lon,35.7,36.1,14.1,14.6) or within(lat,lon,34.5,35.75,32.2,34.65): return ["europe",true]
	if within(lat,lon,63.,67.,-25.,-13.): return ["europe",false]
	if within(lat,lon,36.,72.,-11.,30.) and not (lat<37.4 and lon> -2.3 and lon<11.4): return ["europe",false]
	if within(lat,lon,34.7,36.,22.,29.) or within(lat,lon,36.,42.2,30.,44.) or within(lat,lon,42.2,72.,30.,60.): return ["europe",false]
	if within(lat,lon,24.,45.7,122.9,146.) and not (lon<129.2 and lat>33.2) and not (lat>41.6 and lon<139.2) and not (lat<25.4 and lon<122.95): return ["japan",true]
	if within(lat,lon,5.5,36.,61.5,92.4): return ["india",true]
	if within(lat,lon,-48.,-10.5,112.,180.) or lon< -175.: return ["oz",true]
	if within(lat,lon,22.1,22.57,113.82,114.5): return ["asia",true]
	if within(lat,lon,-11.,7.5,95.,141.) and not (lat>5.2 and lon>119.): return ["seasia",true]
	if within(lat,lon,5.5,20.4,97.3,102.4) or within(lat,lon,14.4,17.8,102.4,104.8): return ["seasia",true]
	if within(lat,lon,5.,23.4,92.,127.): return ["seasia",false]
	if within(lat,lon,12.,37.5,34.2,61.5): return ["gulf",false]
	if lat<37.5 and lon<62.: return ["africa",within(lat,lon,-35.,-17.,11.7,41.) or within(lat,lon,-17.,4.2,29.6,42.) or within(lat,lon,-21.,-19.,57.,58.)]
	return ["asia",false]
