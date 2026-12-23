extends RefCounted
# Every piece of furniture. Local space: x along the wall, z out into the room, y up, wall at z=0.
# Kinds for the material: 10 wood, 11 cloth, 12 tile, 13 plaster, 14 carpet, 15 stone, 16 screen, 17 books, 18 lampshade.
const SIZE={"sofa":Vector3(2.1,.95,.85),"armchair":Vector3(.9,.9,.85),"coffee":Vector3(1.15,.65,.42),"tv":Vector3(1.7,.45,1.25),"shelf":Vector3(1.0,.34,2.0),"rug":Vector3(2.6,1.8,.02),"plant":Vector3(.5,.5,1.4),"floorlamp":Vector3(.4,.4,1.6),
	"diningset":Vector3(1.9,2.1,.78),"kitchenrun":Vector3(2.7,.66,2.2),"fridge":Vector3(.78,.72,1.85),"island":Vector3(1.6,.8,.92),"bed":Vector3(1.75,2.15,1.0),"single":Vector3(1.05,2.05,.9),"nightstand":Vector3(.48,.42,.75),"wardrobe":Vector3(1.5,.62,2.1),"dresser":Vector3(1.2,.5,.9),
	"desk":Vector3(1.3,1.25,1.2),"toilet":Vector3(.5,.72,.85),"basin":Vector3(.8,.5,1.9),"tub":Vector3(1.7,.78,.6),"shower":Vector3(.95,.95,2.05),"washer":Vector3(.64,.64,.9),"picture":Vector3(.9,.06,.1),"sideboard":Vector3(1.5,.45,.85),
	"gondola":Vector3(2.4,.95,1.6),"wallshelf":Vector3(2.4,.5,2.1),"counter":Vector3(2.4,.75,1.3),"cooler":Vector3(1.9,.75,2.05),"cafe":Vector3(.85,1.9,.78),"booth":Vector3(1.4,2.2,1.15),"bar":Vector3(3.4,1.9,2.2),"teller":Vector3(3.6,1.1,2.1),"atm":Vector3(.75,.7,1.7),"queue":Vector3(2.4,1.2,1.0),
	"officedesk":Vector3(1.5,1.6,1.2),"cabinet":Vector3(.9,.5,1.35),"meetingset":Vector3(2.6,2.4,.78),"board":Vector3(2.6,.08,.1),"schooldesk":Vector3(1.25,1.2,.78),"waitrow":Vector3(2.4,.7,.85),"clinicbed":Vector3(.95,2.1,1.0),"pew":Vector3(2.6,1.0,.95),"altar":Vector3(2.2,.9,1.1),"crates":Vector3(1.4,1.0,1.5),"cooktop":Vector3(2.2,.8,2.1),"copier":Vector3(.8,.7,1.15)}
const LISTS={
	"living":[["rug",1,"room"],["sofa",1],["tv",1],["shelf",1],["armchair",1],["coffee",1,"room"],["floorlamp",1],["plant",2],["sideboard",1],["picture",3]],
	"studio":[["kitchenrun",1],["fridge",1],["bed",1],["nightstand",1],["sofa",1],["tv",1],["diningset",1,"turn"],["wardrobe",1],["plant",1],["picture",2]],
	"kitchen":[["kitchenrun",2],["fridge",1],["island",1,"turn"],["diningset",1,"turn"],["shelf",1],["washer",1]],
	"dining":[["diningset",1,"turn"],["sideboard",1],["shelf",1],["plant",1],["picture",2]],
	"study":[["desk",1],["shelf",2],["armchair",1],["floorlamp",1],["plant",1],["picture",1]],
	"bed":[["bed",1],["nightstand",2],["wardrobe",1],["dresser",1],["desk",1],["rug",1,"room"],["plant",1],["picture",2]],
	"hotelroom":[["bed",1],["nightstand",2],["wardrobe",1],["desk",1],["tv",1],["armchair",1],["picture",1]],
	"bath":[["tub",1],["toilet",1],["basin",1],["shower",1],["washer",1]],
	"bathrooms":[["toilet",4],["basin",3]],
	"shop":[["counter",1],["wallshelf",-14],["cooler",1],["gondola",-13,"grid"],["plant",1]],
	"store":[["wallshelf",3],["crates",-9],["cabinet",1]],
	"restaurant":[["bar",1],["booth",-12],["cafe",-7,"grid"],["plant",2],["picture",4]],
	"canteen":[["counter",2],["cafe",-6,"grid"],["board",1]],
	"bank":[["teller",2],["atm",2],["queue",1,"room"],["officedesk",-30,"grid"],["waitrow",1],["plant",3],["picture",2]],
	"lobby":[["counter",1],["sofa",2],["plant",3],["rug",1,"room"],["coffee",1,"room"],["picture",2]],
	"reception":[["counter",2],["sofa",2],["waitrow",1],["plant",3],["picture",3]],
	"waiting":[["counter",1],["waitrow",-12],["plant",2],["picture",3],["shelf",1]],
	"ward":[["clinicbed",-9],["cabinet",2],["basin",1],["desk",1]],
	"library":[["counter",1],["gondola",-10,"grid"],["shelf",-7],["cafe",-22,"grid"],["armchair",2],["plant",2]],
	"church":[["altar",1],["pew",-5,"grid"],["plant",2],["picture",3]],
	"classroom":[["board",1],["schooldesk",-4,"grid"],["shelf",2],["desk",1],["picture",2]],
	"office":[["officedesk",-8,"grid"],["cabinet",-14],["copier",1],["plant",2],["board",1],["shelf",1]],
	"meeting":[["meetingset",1,"turn"],["board",1],["cabinet",1],["plant",2],["picture",1]]}
const CLOTH=[Color(.20,.27,.36),Color(.42,.40,.36),Color(.34,.18,.14),Color(.22,.30,.23),Color(.52,.44,.32),Color(.16,.17,.19)]
const WHITE=Color(.78,.78,.76)
const STEEL=Color(.62,.64,.66)
const BLACK=Color(.035,.036,.04)
var k
var r
var wood
var top=2.7
var t
func b(x,y,z,sx,sy,sz,col,rough=.5,kind=0.,metal=0.): k.box(t*Transform3D(Basis(),Vector3(x,y,z)),Vector3(sx,sy,sz),col,rough,metal,kind)
func s(x,y,z,sx,sy,sz,rad,col,rough=.85,kind=11.,turn=Basis()): k.soft(t*Transform3D(turn,Vector3(x,y,z)),Vector3(sx,sy,sz),rad,col,rough,0.,kind)
func p(x0,y0,z0,x1,y1,z1,rad,col,rough=.35,metal=.8,rad1=-1.): k.tube(t*Vector3(x0,y0,z0),t*Vector3(x1,y1,z1),rad,rad if rad1<0. else rad1,col,rough,metal)
func ball(x,y,z,size,col,rough=.5,kind=0.): k.ball(t*Transform3D(Basis(),Vector3(x,y,z)),size,col,rough,0.,kind)
func cloth(): return CLOTH[r.randi()%CLOTH.size()]
func legs(x,z,h,zmid,col,wide=.05):
	for f in [-1,1]:
		for g in [-1,1]: b(f*x,h*.5,zmid+g*z,wide,h,wide,col,.45,10.)
func lamp(o,warm):
	t=Transform3D(Basis(),o)
	if warm:
		p(0,0,0,0,-.34,0,.006,BLACK)
		k.lathe([[.05,-.30],[.12,-.34],[.20,-.50],[.21,-.54]],Color(.86,.80,.66),.8,0.,16,o)
		ball(0,-.47,0,Vector3.ONE*.10,Color(1.,.86,.62),.4,18.)
	else:
		b(0,-.02,0,1.2,.04,.3,WHITE,.6)
		b(0,-.045,0,1.12,.012,.24,Color(1.,.97,.90),.4,18.)
func chair(x,z,face,col,w=null):
	# A dining chair; face is the way it looks.
	var was=t
	t=t*Transform3D(Basis(Vector3.UP,face),Vector3(x,0,z))
	var c=wood if w==null else w
	legs(.19,.19,.44,0,c,.035)
	s(0,.465,0,.45,.05,.44,.02,col)
	for f in [-1,1]: b(f*.19,.70,-.20,.035,.52,.035,c,.45,10.)
	for y in [.66,.78,.90]: b(0,y,-.205,.40,.055,.018,c,.45,10.)
	t=was
func office_chair(x,z,face):
	var was=t
	t=t*Transform3D(Basis(Vector3.UP,face),Vector3(x,0,z))
	for i in 5:
		var a=i*TAU/5
		p(0,.09,0,cos(a)*.28,.06,sin(a)*.28,.018,BLACK,.4,.3)
		ball(cos(a)*.28,.035,sin(a)*.28,Vector3.ONE*.06,BLACK)
	p(0,.08,0,0,.44,0,.025,STEEL)
	s(0,.48,0,.50,.09,.48,.04,BLACK*1.6)
	s(0,.86,-.23,.46,.60,.07,.03,BLACK*1.6,.8,11.,Basis(Vector3.RIGHT,-.10))
	for f in [-1,1]: b(f*.27,.66,.0,.05,.03,.26,BLACK,.5)
	t=was
func monitor(x,y,z,w=.56,face=0.):
	var was=t
	t=t*Transform3D(Basis(Vector3.UP,face),Vector3(x,y,z))
	b(0,.01,0,.22,.015,.16,BLACK,.3)
	b(0,.12,-.03,.04,.2,.03,BLACK,.3)
	b(0,.31,0,w,w*.60,.03,BLACK,.25)
	b(0,.31,.017,w-.03,w*.60-.03,.004,Color(.25,.42,.62),.15,16.)
	t=was
func books(x,y,z,w,h=.24,d=.2):
	b(x,y+h*.5,z,w,h,d,Color(.42,.25,.18),.8,17.)
func goods(x,y,z,w,d,h=.24):
	# A row of boxes, tins and bottles.
	var u=-w*.5+.05
	while u<w*.5-.06:
		var g=r.randf_range(.07,.15)
		var tone=Color.from_hsv(r.randf(),r.randf_range(.35,.85),r.randf_range(.25,.75))
		var tall=h*r.randf_range(.55,1.)
		if r.randf()<.3: p(x+u+g*.5,y,z,x+u+g*.5,y+tall,z,g*.42,tone,.3,.1)
		else: b(x+u+g*.5,y+tall*.5,z,g*.92,tall,d*.8,tone,.5)
		u+=g+.012
func cup(x,y,z): p(x,y,z,x,y+.09,z,.035,WHITE,.2,0.,.042)
func plate(x,y,z): p(x,y,z,x,y+.014,z,.09,WHITE,.2,0.,.125)
func build(name,where):
	t=where
	var c=cloth()
	match name:
		"sofa":
			s(0,.24,.47,2.05,.28,.84,.05,c)
			s(0,.55,.15,2.05,.62,.24,.08,c)
			for f in [-1,1]:
				s(f*.94,.42,.47,.20,.42,.86,.07,c)
				s(f*.42,.44,.52,.82,.17,.70,.06,c*1.12)
				s(f*.42,.66,.29,.80,.42,.17,.07,c*1.08,.9,11.,Basis(Vector3.RIGHT,-.18))
				for z in [.12,.82]: p(f*.92,0,z,f*.92,.11,z,.025,wood*.7,.5,0.)
			s(-.66,.66,.42,.42,.40,.13,.06,CLOTH[(r.randi())%6]*1.3,.95,11.,Basis(Vector3.UP,.25)*Basis(Vector3.RIGHT,-.3))
			s(.70,.65,.42,.38,.36,.12,.06,Color(.70,.62,.44),.95,11.,Basis(Vector3.UP,-.3)*Basis(Vector3.RIGHT,-.3))
		"armchair":
			s(0,.25,.45,.86,.30,.80,.06,c)
			s(0,.62,.15,.80,.62,.20,.09,c)
			s(0,.44,.50,.56,.16,.62,.06,c*1.12)
			for f in [-1,1]:
				s(f*.36,.46,.46,.16,.34,.78,.07,c)
				for z in [.14,.76]: p(f*.33,0,z,f*.33,.12,z,.024,wood*.7,.5,0.)
		"coffee":
			s(0,.39,.32,1.12,.045,.62,.02,wood,.35,10.)
			legs(.48,.24,.37,.32,wood)
			b(0,.15,.32,.94,.02,.46,wood,.5,10.)
			books(-.28,.415,.30,.24,.05,.18)
			cup(.22,.41,.38)
			ball(.02,.46,.22,Vector3(.16,.11,.16),Color(.30,.42,.40),.3)
		"tv":
			b(0,.25,.22,1.65,.42,.40,wood,.4,10.)
			for i in 3: b(-.54+i*.54,.25,.425,.51,.36,.015,wood*1.15,.35,10.)
			for f in [-1,1]: b(f*.7,.02,.22,.06,.04,.34,BLACK)
			b(0,.48,.2,.5,.02,.22,BLACK,.3)
			b(0,.90,.18,1.45,.82,.045,BLACK,.2)
			b(0,.90,.205,1.41,.78,.004,Color(.16,.30,.46),.12,16.)
			b(.6,.50,.30,.28,.06,.2,BLACK,.4)
		"shelf":
			for f in [-1,1]: b(f*.485,1.,.17,.03,2.,.32,wood,.45,10.)
			b(0,1.,.012,.96,1.98,.015,wood*.8,.6,10.)
			for i in 6:
				var y=.03+i*.385
				b(0,y,.17,.95,.025,.31,wood,.45,10.)
				if i<5:
					var w=r.randf_range(.45,.85)
					books(-.46+w*.5,y+.014,.16,w,r.randf_range(.22,.31),.21)
					if w<.7:
						if r.randf()<.5: ball(.34,y+.09,.17,Vector3(.13,.16,.13),Color.from_hsv(r.randf(),.4,.5),.3)
						else: p(.33,y+.012,.17,.33,y+.2,.17,.05,Color(.6,.55,.48),.4,0.,.03)
		"rug":
			b(0,.010,.9,2.6,.016,1.8,c*1.1,.98,14.)
			b(0,.0145,.9,2.3,.012,1.5,c*.7,.98,14.)
			b(0,.018,.9,1.9,.010,1.1,Color(.60,.52,.40),.98,14.)
		"plant":
			k.lathe([[.13,0.],[.18,.02],[.21,.34],[.19,.36],[.17,.33]],[Color(.55,.30,.20),Color(.72,.71,.68),Color(.16,.18,.20)][r.randi()%3],.6,0.,14,t*Vector3(0,0,.25))
			b(0,.32,.25,.26,.01,.26,Color(.10,.07,.05),.95)
			for i in 15:
				var a=i*2.4
				var h=r.randf_range(.45,1.05)
				var w=r.randf_range(.12,.30)
				p(0,.32,.25,cos(a)*w,.32+h*.7,.25+sin(a)*w,.008,Color(.16,.24,.10),.7,0.)
				s(cos(a)*w*1.25,.32+h*.8,.25+sin(a)*w*1.25,.16,.022,.34,.01,Color(.10,.24,.08)*r.randf_range(.8,1.5),.55,0.,Basis(Vector3.UP,-a+PI*.5)*Basis(Vector3.RIGHT,r.randf_range(.2,.9)))
		"floorlamp":
			p(0,0,.2,0,.025,.2,.14,BLACK)
			p(0,.02,.2,0,1.42,.2,.012,Color(.55,.44,.24))
			k.lathe([[.20,1.32],[.13,1.60]],Color(.95,.85,.66),.9,0.,18,t*Vector3(0,0,.2))
			ball(0,1.45,.2,Vector3.ONE*.1,Color(1.,.86,.62),.4,18.)
		"diningset":
			s(0,.745,1.05,1.75,.04,.92,.015,wood,.35,10.)
			legs(.78,.38,.73,1.05,wood,.07)
			b(0,.68,1.05,1.6,.08,.78,wood*.9,.5,10.)
			for f in [-1,1]:
				for x in [-.48,.48]:
					chair(x,1.05+f*.70,PI if f>0 else 0.,c)
					plate(x,.765,1.05+f*.28)
					p(x+.17,.765,1.05+f*.16,x+.17,.88,1.05+f*.16,.028,Color(.7,.78,.8),.05,0.,.034)
			k.lathe([[.05,.765],[.09,.80],[.05,.93],[.06,.97]],Color(.55,.62,.60),.2,0.,14,t*Vector3(0,0,1.05))
			for i in 6: ball(cos(i*1.1)*.07,1.04+.03*(i%3),1.05+sin(i*1.1)*.07,Vector3.ONE*.075,[Color(.75,.22,.26),Color(.86,.72,.26),Color(.85,.80,.78)][i%3],.8)
		"kitchenrun":
			var tone=[Color(.74,.73,.69),Color(.18,.26,.28),Color(.44,.50,.45),wood][r.randi()%4]
			b(0,.05,.28,2.66,.10,.48,BLACK,.7)
			b(0,.47,.30,2.7,.75,.58,tone*.92,.45)
			b(0,.875,.315,2.74,.04,.645,[Color(.16,.16,.17),Color(.66,.65,.62),Color(.50,.42,.32)][r.randi()%3],.18,15.)
			for i in 4:
				var x=-1.0+i*.665
				if i==2: continue
				s(x,.385,.60,.64,.54,.02,.008,tone,.4,0.)
				s(x,.755,.60,.64,.17,.02,.008,tone,.4,0.)
				p(x-.10,.755,.625,x+.10,.755,.625,.007,STEEL)
				p(x+.25,.50,.625,x+.25,.62,.625,.007,STEEL)
			# Oven and hob
			b(.33,.45,.60,.60,.62,.03,BLACK,.15)
			p(.10,.72,.635,.56,.72,.635,.010,STEEL)
			for i in 4: p(.13+i*.13,.81,.615,.13+i*.13,.81,.64,.016,STEEL)
			b(.33,.898,.32,.58,.008,.52,BLACK,.08)
			for i in 4: p(.20+(i%2)*.27,.902,.20+int(i/2)*.24,.20+(i%2)*.27,.906,.20+int(i/2)*.24,.085,Color(.10,.04,.03),.3,0.)
			p(.20,.907,.44,.20,1.03,.44,.095,STEEL,.2,.8)
			p(.29,1.0,.44,.47,1.02,.44,.012,BLACK)
			# Sink
			b(-.50,.899,.32,.58,.006,.42,STEEL,.2,0.,.9)
			b(-.50,.902,.32,.48,.004,.32,STEEL*.35,.3,0.,.9)
			p(-.50,.90,.10,-.50,1.16,.10,.012,STEEL,.12,.95)
			p(-.50,1.16,.10,-.50,1.13,.28,.012,STEEL,.12,.95)
			# Tiles behind, cupboards and hood above
			b(0,1.17,.006,2.7,.55,.010,Color(.74,.76,.74),.15,12.)
			for i in 4:
				var x=-1.0+i*.665
				if i==2:
					b(x,1.60,.24,.62,.10,.46,STEEL,.25,0.,.8)
					b(x,1.92,.15,.28,.56,.26,STEEL,.25,0.,.8)
				else:
					b(x,1.82,.17,.655,.72,.34,tone*.92,.45)
					s(x,1.82,.35,.63,.69,.02,.008,tone,.4,0.)
					p(x+.25,1.52,.37,x+.25,1.64,.37,.007,STEEL)
			p(1.05,.895,.20,1.05,1.13,.20,.055,WHITE,.3,0.)
			b(-1.1,.99,.20,.30,.19,.18,STEEL,.2,0.,.7)
			for i in 3: ball(.82+i*.05,.94,.40+.03*(i%2),Vector3.ONE*.075,[Color(.7,.12,.08),Color(.75,.5,.1),Color(.3,.5,.12)][i],.4)
		"fridge":
			var tone=[STEEL*.95,WHITE,Color(.12,.13,.14)][r.randi()%3]
			s(0,.93,.34,.74,1.84,.64,.02,tone,.28,0.)
			b(0,1.22,.665,.72,.008,.02,BLACK,.5)
			p(-.29,1.30,.70,-.29,1.72,.70,.013,STEEL,.2,.9)
			p(-.29,.62,.70,-.29,1.14,.70,.013,STEEL,.2,.9)
			for i in 4: b(r.randf_range(-.1,.28),r.randf_range(1.3,1.7),.667,r.randf_range(.06,.16),r.randf_range(.06,.16),.004,Color.from_hsv(r.randf(),.4,.8),.8)
		"island":
			b(0,.44,.4,1.45,.86,.66,Color(.20,.26,.28),.45)
			s(0,.90,.4,1.6,.045,.80,.012,Color(.68,.67,.64),.15,15.)
			for i in 3: s(-.48+i*.48,.44,.738,.45,.72,.02,.008,Color(.22,.28,.30),.4,0.)
			ball(.3,.98,.4,Vector3(.30,.13,.30),Color(.62,.60,.55),.3)
			for i in 4: ball(.3+cos(i*1.6)*.06,1.04,.4+sin(i*1.6)*.06,Vector3.ONE*.08,[Color(.8,.42,.06),Color(.65,.1,.08)][i%2],.45)
		"bed","single":
			var w=1.62 if name=="bed" else .95
			s(0,.20,1.05,w+.06,.22,2.05,.03,wood,.45,10.)
			s(0,.60,.05,w+.12,1.05,.08,.03,wood,.45,10.)
			s(0,.40,1.08,w,.24,1.98,.08,WHITE,.95)
			s(0,.50,1.36,w+.09,.15,1.48,.07,c*1.2,.95)
			s(0,.585,.76,w+.05,.05,.32,.02,WHITE,.95)
			for f in ([-1,1] if name=="bed" else [0]):
				s(f*.40,.60,.36,.66,.17,.42,.08,WHITE,.95,11.,Basis(Vector3.RIGHT,-.22))
				if name=="bed": s(f*.36,.66,.54,.44,.34,.12,.06,c*.8,.95,11.,Basis(Vector3.RIGHT,-.6))
			s(.1,.60,1.85,w*.98,.06,.42,.03,Color(.52,.44,.34),.98)
			legs(w*.46,.95,.12,1.05,wood*.8)
		"nightstand":
			b(0,.30,.21,.46,.46,.38,wood,.45,10.)
			for i in 2:
				b(0,.20+i*.21,.405,.42,.19,.015,wood*1.12,.4,10.)
				ball(0,.20+i*.21,.425,Vector3.ONE*.025,Color(.6,.48,.25),.3)
			legs(.19,.15,.08,.21,wood*.8)
			p(0,.53,.2,0,.66,.2,.045,Color(.62,.58,.50),.3,0.,.025)
			k.lathe([[.13,.66],[.08,.84]],Color(.95,.86,.68),.9,0.,14,t*Vector3(0,0,.2))
			ball(0,.73,.2,Vector3.ONE*.07,Color(1.,.86,.62),.4,18.)
			books(.14,.532,.30,.13,.03,.18)
		"wardrobe":
			b(0,1.05,.30,1.48,2.06,.58,wood*.92,.45,10.)
			for f in [-1,1]:
				s(f*.37,1.07,.60,.71,1.94,.022,.008,wood*1.08,.4,10.)
				b(f*.37,1.52,.613,.50,.86,.006,wood*.9,.45,10.)
				b(f*.37,.62,.613,.50,.74,.006,wood*.9,.45,10.)
				p(f*.06,.98,.63,f*.06,1.16,.63,.008,Color(.6,.48,.25))
			b(0,2.10,.31,1.54,.05,.64,wood,.45,10.)
		"dresser":
			b(0,.46,.24,1.18,.80,.46,wood,.45,10.)
			s(0,.875,.25,1.24,.035,.52,.012,wood*.9,.35,10.)
			for i in 3:
				for f in [-1,1]:
					b(f*.29,.19+i*.255,.475,.55,.235,.018,wood*1.12,.4,10.)
					p(f*.29-.05,.19+i*.255,.495,f*.29+.05,.19+i*.255,.495,.007,Color(.6,.48,.25))
			b(0,1.30,.03,.74,.72,.03,wood*.9,.4,10.)
			b(0,1.30,.048,.66,.64,.004,Color(.55,.62,.66),.03,0.,.95)
			ball(-.42,.94,.24,Vector3(.10,.12,.10),Color(.62,.42,.5),.2)
			p(-.30,.89,.28,-.30,1.0,.28,.022,Color(.75,.7,.5),.1,.2)
		"desk":
			s(0,.735,.32,1.28,.035,.62,.012,wood,.4,10.)
			for f in [-1,1]: b(f*.60,.36,.32,.035,.72,.56,wood*.9,.5,10.)
			b(.40,.55,.32,.36,.30,.54,wood*.95,.45,10.)
			monitor(0,.752,.18)
			b(0,.762,.42,.42,.018,.13,BLACK*1.5,.5)
			s(.30,.765,.43,.06,.025,.10,.01,BLACK*1.5,.4,0.)
			cup(-.48,.753,.38)
			books(-.46,.753,.16,.16,.2,.16)
			p(.52,.75,.14,.52,1.02,.14,.01,BLACK)
			office_chair(0,.92,PI)
		"toilet":
			s(0,.58,.10,.40,.36,.17,.03,WHITE,.12,0.)
			b(0,.775,.10,.42,.03,.19,WHITE,.12)
			k.lathe([[.12,0.],[.11,.20],[.18,.36],[.195,.40]],WHITE,.10,0.,18,t*Vector3(0,0,.42))
			s(0,.415,.42,.37,.035,.46,.017,WHITE,.15,0.)
			p(.13,.70,.19,.18,.70,.20,.008,STEEL)
			p(.42,.62,.08,.52,.62,.08,.055,WHITE,.9,0.)
		"basin":
			b(0,.42,.24,.76,.78,.44,wood,.45,10.)
			for f in [-1,1]: s(f*.185,.42,.465,.35,.70,.018,.006,wood*1.1,.4,10.)
			s(0,.835,.25,.80,.05,.50,.015,Color(.72,.72,.70),.12,15.)
			ball(0,.865,.27,Vector3(.44,.05,.32),Color(.5,.51,.51),.08)
			p(0,.86,.08,0,1.02,.08,.012,STEEL,.1,.95)
			p(0,1.02,.08,0,1.0,.20,.012,STEEL,.1,.95)
			b(0,1.50,.02,.70,.85,.025,STEEL*.8,.3,0.,.7)
			b(0,1.50,.036,.66,.81,.004,Color(.55,.62,.66),.02,0.,.97)
			b(0,1.98,.06,.5,.07,.08,Color(1.,.95,.86),.4,18.)
			p(.28,.86,.18,.28,.98,.18,.024,Color(.35,.55,.6),.2,0.)
			b(.56,1.25,.05,.05,.42,.02,Color(.60,.64,.62),.95,11.)
		"tub":
			s(0,.29,.39,1.68,.56,.76,.07,WHITE,.10,0.)
			b(0,.572,.39,1.42,.006,.52,Color(.40,.52,.54),.03)
			p(-.68,.60,.39,-.68,.74,.39,.016,STEEL,.1,.95)
			p(-.68,.74,.39,-.52,.71,.39,.016,STEEL,.1,.95)
			b(0,1.15,.008,1.7,1.1,.012,Color(.70,.76,.76),.12,12.)
			s(.5,.60,.72,.36,.03,.18,.012,Color(.42,.54,.58),.95)
		"shower":
			b(0,.05,.47,.93,.09,.92,WHITE,.15)
			b(0,1.1,.008,.95,2.05,.012,Color(.66,.70,.70),.12,12.)
			for f in [-1,1]: p(f*.46,.09,.92,f*.46,2.02,.92,.014,STEEL,.15,.9)
			p(-.46,2.02,.92,.46,2.02,.92,.014,STEEL,.15,.9)
			p(0,1.1,.03,0,2.05,.03,.010,STEEL,.1,.95)
			p(0,2.05,.03,0,1.98,.28,.010,STEEL,.1,.95)
			p(0,1.98,.28,0,1.95,.28,.09,STEEL,.15,.95)
		"washer":
			s(0,.44,.31,.60,.86,.58,.02,WHITE,.25,0.)
			p(0,.42,.60,0,.42,.63,.20,STEEL,.25,.8)
			p(0,.42,.62,0,.42,.64,.16,BLACK,.06,.1)
			b(0,.79,.603,.56,.12,.008,Color(.55,.57,.6),.3)
			for i in 3: ball(.05+i*.08,.79,.612,Vector3.ONE*.03,BLACK)
		"picture":
			var w=r.randf_range(.45,.9)
			var h=r.randf_range(.4,.75)
			b(0,1.62,.02,w,h,.03,[wood*.7,BLACK,Color(.6,.48,.25)][r.randi()%3],.4)
			b(0,1.62,.037,w-.07,h-.07,.004,WHITE,.7)
			var sky=Color.from_hsv(r.randf(),.35,.6)
			b(0,1.62+h*.10,.040,w-.18,h*.45,.003,sky,.8)
			b(0,1.62-h*.17,.041,w-.18,h*.22,.003,Color.from_hsv(r.randf(),.45,.3),.8)
			ball(w*.12,1.62+h*.12,.041,Vector3(.09,.09,.006),Color(.85,.72,.40),.8)
		"sideboard":
			b(0,.44,.22,1.46,.66,.42,wood,.42,10.)
			for i in 3: s(-.485+i*.485,.44,.44,.46,.60,.018,.006,wood*1.12,.4,10.)
			legs(.66,.16,.12,.22,wood*.8)
			ball(-.45,.90,.22,Vector3(.18,.26,.18),Color(.24,.36,.42),.2)
			for i in 3: b(.1+i*.2,.87+.02*i,.16,.13,.19+.03*i,.02,[BLACK,wood*.7,Color(.7,.7,.66)][i],.4)
		"wallshelf","gondola":
			var two=name=="gondola"
			var h=SIZE[name].z
			var z0=.475 if two else .03
			b(0,h*.5,z0,2.36,h,.04,Color(.68,.68,.66),.6)
			b(0,.07,z0 if two else .25,2.38,.14,.92 if two else .46,Color(.30,.31,.33),.6)
			var n=5 if not two else 4
			for f in ([-1.,1.] if two else [1.]):
				for i in n:
					var y=.15+i*(h-.2)/n
					b(0,y,z0+f*.22,2.36,.025,.42,Color(.72,.72,.70),.45)
					b(0,y+.005,z0+f*.432,2.36,.045,.006,[Color(.62,.12,.10),Color(.12,.30,.52),Color(.75,.62,.12)][(i+int(two))%3],.5)
					goods(0,y+.014,z0+f*.22,2.3,.34,(h-.2)/n-.09)
			if not two:
				for f in [-1,1]: b(f*1.19,h*.5,.25,.025,h,.48,Color(.6,.6,.58),.5)
		"counter":
			b(0,.48,.36,2.36,.94,.56,wood,.45,10.)
			for i in 5: b(-.94+i*.47,.48,.645,.43,.78,.012,wood*1.12,.45,10.)
			s(0,.97,.38,2.44,.045,.70,.015,Color(.20,.20,.21),.15,15.)
			monitor(.55,.99,.28,.36,PI)
			b(.55,1.02,.46,.30,.05,.24,BLACK,.4)
			b(-.1,1.03,.50,.11,.08,.15,BLACK,.3)
			goods(-.75,.99,.42,.7,.2,.16)
		"cooler":
			b(0,1.02,.35,1.88,2.02,.66,Color(.20,.21,.23),.4)
			b(0,1.06,.665,1.72,1.66,.02,Color(.75,.85,.90),.3,18.)
			for i in 5:
				b(0,.30+i*.335,.67,1.70,.02,.10,WHITE,.4)
				goods(0,.312+i*.335,.70,1.66,.08,.24)
			for x in [-.86,0,.86]: b(x,1.06,.76,.05,1.72,.04,Color(.12,.12,.13),.3)
			for f in [-1,1]: p(f*.08,.9,.79,f*.08,1.3,.79,.012,STEEL)
		"cafe":
			p(0,0,.95,0,.03,.95,.26,BLACK,.4,.6)
			p(0,.02,.95,0,.72,.95,.035,BLACK,.4,.6)
			s(0,.745,.95,.78,.035,.78,.015,wood,.3,10.)
			for f in [-1,1]:
				chair(0,.95+f*.66,PI if f>0 else 0.,c)
				plate(0,.763,.95+f*.22)
			p(.2,.763,.95,.2,.86,.95,.024,Color(.75,.76,.74),.15,.3)
			p(.27,.763,.95,.27,.84,.95,.02,Color(.45,.12,.08),.2,0.)
		"booth":
			for f in [0.,1.]:
				var z=.28 if f==0. else 1.92
				var g=1. if f==0. else -1.
				s(0,.25,z,1.36,.42,.52,.05,c,.5)
				s(0,.74,z-g*.20,1.36,.80,.14,.05,c,.5)
				for i in 5: s(-.54+i*.27,.76,z-g*.12,.25,.62,.05,.02,c*1.15,.5)
			p(0,0,1.1,0,.72,1.1,.05,BLACK,.4,.6)
			s(0,.745,1.1,1.3,.04,.72,.015,wood,.25,10.)
			for f in [-1,1]:
				for x in [-.32,.32]: plate(x,.765,1.1+f*.2)
			k.lathe([[.03,1.32],[.17,1.20]],Color(.75,.30,.12),.5,0.,16,t*Vector3(0,.3,1.1))
			ball(0,1.52,1.1,Vector3.ONE*.09,Color(1.,.84,.58),.4,18.)
			p(0,1.62,1.1,0,top,1.1,.006,BLACK)
		"bar":
			b(0,1.05,.16,3.3,2.05,.28,wood*.7,.45,10.)
			b(0,1.55,.31,3.0,.95,.01,Color(.5,.55,.58),.04,0.,.9)
			for i in 3:
				b(0,1.10+i*.33,.38,3.1,.025,.20,wood,.4,10.)
				for j in 19:
					var x=-1.45+j*.16
					var tone=[Color(.35,.16,.05),Color(.08,.22,.10),Color(.62,.50,.18),Color(.55,.60,.62),Color(.30,.05,.07)][r.randi()%5]
					p(x,1.115+i*.33,.38,x,1.29+i*.33,.38,.034,tone,.08,.1)
					p(x,1.29+i*.33,.38,x,1.37+i*.33,.38,.014,tone,.08,.1)
			b(0,.52,1.25,3.3,1.0,.10,wood,.42,10.)
			for i in 6: b(-1.36+i*.545,.52,1.305,.49,.80,.012,wood*1.14,.4,10.)
			s(0,1.06,1.18,3.44,.055,.56,.02,wood*.75,.18,10.)
			for i in 4:
				var x=-1.2+i*.8
				p(x,0,1.66,x,.03,1.66,.18,BLACK,.3,.8)
				p(x,.03,1.66,x,.74,1.66,.024,STEEL,.2,.9)
				p(x,.74,1.66,x,.80,1.66,.18,c,.5,0.)
			for i in 3: p(-.2+i*.13,1.09,1.05,-.2+i*.13,1.40,1.05,.018,STEEL,.1,.95)
		"teller":
			b(0,.55,.85,3.56,1.08,.10,wood,.4,10.)
			for i in 4: b(-1.32+i*.88,.55,.91,.80,.86,.015,wood*1.15,.4,10.)
			s(0,1.11,.78,3.62,.05,.56,.015,Color(.72,.70,.66),.12,15.)
			for i in 3:
				var x=-1.18+i*1.18
				monitor(x,1.14,.62,.40,PI)
				b(x+.35,1.17,.62,.12,.07,.16,BLACK,.3)
			for i in 4: b(-1.78+i*1.187,1.55,.86,.03,.84,.03,STEEL,.2,0.,.9)
			b(0,1.98,.86,3.6,.05,.05,STEEL,.2,0.,.9)
			b(0,2.05,.86,3.6,.12,.30,Color(.10,.17,.28),.4)
		"atm":
			s(0,.85,.32,.70,1.68,.58,.04,Color(.12,.22,.38),.35,0.)
			b(0,1.22,.62,.44,.32,.02,BLACK,.2)
			b(0,1.22,.632,.38,.26,.004,Color(.2,.5,.65),.1,16.)
			b(0,.96,.66,.44,.03,.16,STEEL,.25,0.,.8)
			for i in 12: b(-.06+(i%3)*.06,.985,.62+int(i/3)*.028,.045,.012,.02,STEEL*.6,.4)
			b(0,.78,.62,.36,.035,.02,BLACK,.3)
			b(0,1.55,.62,.60,.18,.02,Color(.85,.86,.86),.4,18.)
		"queue":
			for i in 3:
				for j in 2:
					p(-1.05+i*1.05,0,.15+j*.9,-1.05+i*1.05,.03,.15+j*.9,.15,BLACK,.3,.7)
					p(-1.05+i*1.05,.02,.15+j*.9,-1.05+i*1.05,.95,.15+j*.9,.024,Color(.65,.52,.26),.2,.95)
					if i<2: b(-.525+i*1.05,.88,.15+j*.9,1.02,.055,.008,Color(.10,.16,.34),.8,11.)
		"officedesk":
			s(0,.735,.42,1.46,.03,.76,.01,Color(.62,.58,.50),.4,10.)
			for f in [-1,1]:
				for z in [.10,.74]: p(f*.68,0,z,f*.68,.72,z,.022,STEEL,.3,.8)
			b(.48,.36,.42,.38,.60,.55,Color(.66,.67,.68),.45)
			b(0,1.03,.03,1.46,.55,.035,CLOTH[r.randi()%6]*1.5,.95,11.)
			monitor(-.16,.75,.24)
			if r.randf()<.5: monitor(.42,.75,.27,.5,-.35)
			b(-.12,.76,.52,.42,.018,.13,BLACK*1.5,.5)
			cup(-.55,.75,.5)
			for i in 3: b(.5,.755+i*.008,.56,.21,.006,.29,WHITE,.8,0.)
			b(-.52,1.12,.052,.2,.14,.004,Color(.85,.80,.35),.9)
			office_chair(0,1.08,PI)
		"cabinet":
			b(0,.67,.25,.88,1.32,.46,Color(.52,.54,.55),.4,0.,.3)
			for i in 4:
				for f in [-1,1]:
					b(f*.22,.18+i*.325,.485,.42,.30,.015,Color(.58,.60,.61),.4,0.,.3)
					b(f*.22,.24+i*.325,.498,.12,.022,.015,BLACK,.4)
			for i in 3: b(-.2+i*.17,1.42,.22,.14,.16,.26,[Color(.20,.30,.45),Color(.6,.6,.56),Color(.45,.16,.12)][i],.8)
		"meetingset":
			s(0,.74,1.2,2.3,.05,1.05,.025,wood,.25,10.)
			for f in [-1,1]: b(f*.7,.36,1.2,.10,.72,.6,wood*.8,.45,10.)
			for f in [-1,1]:
				for x in [-.72,0.,.72]:
					office_chair(x,1.2+f*.80,PI if f>0 else 0.)
					b(x,.772,1.2+f*.30,.21,.006,.29,WHITE,.8)
			p(0,.765,1.2,0,.79,1.2,.10,BLACK,.4,0.)
		"board":
			b(0,1.55,.02,2.5,1.15,.03,wood*.8,.5,10.)
			b(0,1.55,.038,2.42,1.07,.006,Color(.07,.13,.10) if r.randf()<.5 else WHITE,.35)
			for i in 6: b(r.randf_range(-.9,.9),1.2+i*.13,.043,r.randf_range(.3,1.),.012,.002,Color(.55,.60,.58),.8)
			b(0,.96,.07,2.3,.02,.10,wood*.9,.5,10.)
		"schooldesk":
			s(0,.70,.40,1.18,.03,.50,.01,Color(.60,.47,.30),.4,10.)
			for f in [-1,1]:
				p(f*.54,0,.22,f*.54,.69,.40,.016,STEEL,.35,.7)
				p(f*.54,0,.60,f*.54,.69,.40,.016,STEEL,.35,.7)
				chair(f*.29,.88,PI,Color(.10,.22,.36),BLACK*2.)
				b(f*.29,.722,.40,.20,.012,.27,Color.from_hsv(r.randf(),.5,.5),.7)
		"waitrow":
			b(0,.36,.36,2.36,.05,.06,STEEL,.3,0.,.8)
			for f in [-1,1]: b(f*.85,.18,.36,.06,.36,.46,STEEL,.3,0.,.8)
			for i in 4:
				var x=-.89+i*.593
				s(x,.43,.38,.53,.07,.50,.03,c,.6)
				s(x,.70,.13,.53,.46,.06,.03,c,.6,11.,Basis(Vector3.RIGHT,-.14))
		"clinicbed":
			s(0,.62,1.05,.88,.14,1.95,.05,Color(.60,.74,.76),.9)
			s(0,.72,.35,.62,.10,.38,.045,WHITE,.95)
			b(0,.50,1.05,.84,.06,1.9,STEEL,.3,0.,.7)
			for f in [-1,1]:
				for z in [.2,1.9]:
					p(f*.38,.08,z,f*.38,.5,z,.02,STEEL,.3,.8)
					ball(f*.38,.05,z,Vector3.ONE*.10,BLACK)
				p(f*.45,.86,.6,f*.45,.86,1.4,.014,STEEL,.2,.8)
			p(.58,0,.25,.58,1.9,.25,.012,STEEL,.2,.9)
			s(.58,1.72,.25,.14,.24,.05,.02,Color(.72,.80,.82),.2,0.)
			monitor(-.62,1.15,.12,.34)
		"pew":
			s(0,.43,.50,2.56,.05,.42,.015,wood,.35,10.)
			s(0,.70,.24,2.56,.55,.045,.015,wood,.35,10.,Basis(Vector3.RIGHT,-.12))
			for f in [-1,1]: s(f*1.28,.46,.46,.06,.92,.62,.02,wood*.9,.4,10.)
			b(0,.70,.12,2.4,.02,.14,wood,.4,10.)
			for i in 4: books(-.9+i*.6,.71,.12,.13,.03,.1)
		"altar":
			s(0,.50,.45,2.0,.98,.75,.02,Color(.70,.68,.63),.4,15.)
			b(0,1.0,.45,2.1,.02,.80,WHITE,.9,11.)
			for f in [-1,1]:
				p(f*.75,1.01,.45,f*.75,1.26,.45,.022,WHITE,.6,0.)
				ball(f*.75,1.29,.45,Vector3(.022,.05,.022),Color(1.,.7,.3),.4,18.)
			b(0,1.95,.05,.10,1.3,.06,wood,.4,10.)
			b(0,2.25,.05,.72,.10,.06,wood,.4,10.)
		"crates":
			for i in 5:
				var x=[-.35,.35,-.3,.36,.0][i]
				var y=[0.,0.,.5,.5,1.0][i]
				b(x,y+.25,.45+r.randf_range(-.05,.05),.62,.49,.62,Color(.50,.37,.23)*r.randf_range(.85,1.1),.9)
				b(x,y+.25,.763,.08,.49,.004,Color(.66,.56,.40),.5)
		"copier":
			b(0,.45,.33,.70,.88,.56,Color(.70,.71,.71),.45)
			b(0,.98,.33,.74,.16,.60,Color(.24,.25,.27),.45)
			b(.22,1.08,.58,.26,.02,.14,Color(.2,.45,.6),.2,16.)
			for i in 3: b(0,.20+i*.22,.615,.62,.19,.012,Color(.62,.63,.63),.5)
