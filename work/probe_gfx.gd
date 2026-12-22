extends "res://../show28.gd"
# The graphics setting: changes with a click, is saved, and comes back.
func graphics():
	var g=town.gfx
	ok("starts on High",g.level==2)
	var seen=[]
	for i in 4:
		pick()
		await frames(3)
		seen.append(g.level)
	ok("click goes through every level",seen==[3,0,1,2],str(seen))
	pick()
	g.level=0
	town.resume_game()
	ok("level is saved",g.level==3,str(g.level))
	g.unpack(null)
	ok("a save without the setting keeps working",g.level==3)
	# Buried vehicles come back up when the ground arrives.
	var h=town.types.find(2)
	town.trip("100 York")
	town.cars[h].position.y=35.
	town.runway_reset()
	await frames(5)
	town.trip("100 York")
	await frames(5)
	ok("buried helicopter is lifted",absf(town.cars[h].position.y-town.land_y(town.cars[h].position))<1.,"%.0f"%town.cars[h].position.y)
func pick():
	town.tab=5
	town.choose([0,31])
