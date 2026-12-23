extends RefCounted
# Every kind of tree: name, way of growing, crown (middle, half width, half height), leaf and bark colour,
# trunk thickness, height against an ordinary tree, leaf size, how full the crown is, and where on Earth it grows
# (t temperate, n north, w warm, d dry).
const KINDS=[
	["Sugar maple","broad",.635,.36,.335,"55812f","5b4a3d",.036,1.,1.,1.,"tn"],
	["Red oak","broad",.60,.44,.33,"47702b","4d4239",.042,1.05,1.05,1.,"t"],
	["Linden","broad",.65,.31,.33,"6a8a3a","5d5046",.034,1.,.95,1.1,"tn"],
	["Plane tree","broad",.63,.33,.345,"7c9748","a39a84",.040,1.1,1.15,.85,"tw"],
	["Norway spruce","spruce",.17,.225,.0,"335c36","54443a",.021,1.1,1.,1.,"tn"],
	["Silver birch","birch",.62,.20,.36,"86a648","e4dfd2",.017,.95,.7,.75,"tn"],
	["Weeping willow","weep",.62,.40,.30,"8aa24a","6a5a45",.040,.75,.6,1.,"tw"],
	["Lombardy poplar","column",.55,.10,.44,"5f8436","7a7264",.022,1.25,.8,1.15,"twd"],
	["Red maple","broad",.62,.37,.335,"8f3a22","5a4d44",.030,.95,.95,1.,"tn"],
	["Cherry","broad",.58,.45,.31,"7d9a4e","4a3630",.034,.68,.8,.85,"t"],
	["White pine","pine",.42,.30,.0,"4d7048","6a4f3f",.024,1.2,1.,1.,"tn"],
	["Blue spruce","spruce",.06,.27,.0,"5c8080","54443a",.021,.85,1.,1.1,"tn"],
	["Honey locust","broad",.66,.42,.27,"a3b23e","4f463c",.026,.95,.55,.7,"td"],
	["Purple plum","broad",.60,.40,.36,"5a2434","3a2c28",.034,.62,.75,1.,"t"],
	["Spreading oak","spread",.56,.56,.30,"4c6b26","4c4238",.052,1.,1.,.95,"tw"],
	["White oak","spread",.60,.48,.31,"5d7d35","847a6c",.046,1.08,1.,.9,"t"],
	["American elm","vase",.68,.42,.28,"58803a","5c5148",.036,1.15,.75,.9,"t"],
	["Beech","broad",.58,.38,.39,"4f7a34","8f8b84",.038,1.05,.8,1.2,"tn"],
	["Copper beech","broad",.58,.40,.38,"5a2a2c","8a857e",.040,1.05,.8,1.2,"t"],
	["Hornbeam","column",.56,.20,.42,"527a30","857d73",.028,.8,.75,1.25,"t"],
	["Ginkgo","column",.60,.24,.36,"8fae3c","75695b",.026,.95,.6,.8,"t"],
	["Tulip tree","broad",.66,.24,.33,"6f963c","6b6056",.032,1.35,1.,.9,"t"],
	["Horse chestnut","broad",.58,.40,.38,"4b7a2b","55483c",.044,1.,1.35,1.1,"tn"],
	["Ash","broad",.65,.32,.33,"6b9142","7c7468",.032,1.1,.8,.8,"tn"],
	["Aspen","birch",.68,.17,.29,"93b04c","cfcab4",.016,.9,.6,.8,"n"],
	["River birch","multi",.62,.28,.34,"7d9f46","b58a68",.018,.85,.65,.75,"t"],
	["Alder","broad",.58,.24,.40,"4e7434","4f453d",.026,.8,.8,.95,"tn"],
	["Walnut","broad",.64,.38,.30,"789a3e","51463c",.036,1.05,.9,.7,"t"],
	["Hickory","broad",.62,.27,.36,"688c36","6c6256",.032,1.15,.95,.85,"t"],
	["Catalpa","broad",.64,.33,.31,"86a94c","6a5e52",.036,.85,1.5,.85,"tw"],
	["Magnolia","multi",.55,.38,.42,"3f6a2c","837c72",.026,.65,1.3,1.,"tw"],
	["Dogwood","spread",.62,.44,.26,"6b9040","5a4c42",.026,.52,.8,.85,"t"],
	["Redbud","multi",.62,.42,.30,"6e984a","4b3e38",.022,.52,1.05,.8,"t"],
	["Crab apple","spread",.60,.46,.30,"5d8238","5b4b42",.032,.50,.7,1.,"tn"],
	["Pear","column",.58,.26,.38,"4f7f34","54483f",.028,.75,.8,1.2,"t"],
	["Hawthorn","broad",.56,.44,.36,"4c7230","5e5248",.030,.48,.6,1.15,"tn"],
	["Japanese maple","spread",.62,.50,.24,"7a2222","5a4b42",.028,.42,.55,.85,"t"],
	["Green Japanese maple","multi",.60,.48,.30,"84a63e","64564a",.022,.42,.55,.85,"t"],
	["Zelkova","vase",.66,.36,.29,"5c8a3c","7d7469",.032,.95,.65,1.,"t"],
	["Hackberry","broad",.62,.38,.33,"6c9044","8b8478",.032,.95,.75,.8,"td"],
	["Sweetgum","broad",.58,.25,.40,"5a8430","6a5d50",.030,1.1,1.,.95,"tw"],
	["Pin oak","broad",.56,.29,.41,"54802e","59503f",.032,1.1,.85,.9,"t"],
	["Swamp oak","broad",.60,.36,.35,"648538","766b5e",.036,1.,.9,.85,"t"],
	["Old leaning maple","lean",.60,.42,.33,"5c7e30","54483d",.048,.95,1.,.75,"tn"],
	["Storm-broken oak","lean",.56,.38,.30,"4d6c2a","4e453b",.055,.85,1.,.6,"t"],
	["Twin-trunk ash","multi",.66,.36,.31,"6c9245","70675c",.028,1.05,.85,.8,"tn"],
	["Black locust","broad",.70,.24,.27,"7ea04c","4a4138",.028,1.05,.55,.65,"td"],
	["Cottonwood","vase",.66,.42,.31,"7da044","7f7768",.044,1.25,.85,.8,"td"],
	["Dead tree","bare",.62,.34,.34,"6b5c4c","857b6e",.034,.8,1.,0.,"tnwd"],
	["Hemlock","spruce",.08,.24,.0,"3d6340","5e4c40",.022,1.05,.8,1.25,"tn"],
	["Douglas fir","spruce",.22,.20,.0,"37603c","5a483c",.026,1.4,1.05,.95,"tn"],
	["Slender fir","spruce",.05,.135,.0,"2f5a3a","56483e",.018,1.15,.8,1.2,"n"],
	["Arborvitae","cone",.04,.125,.0,"4a7038","5c4a3c",.016,.50,.8,1.3,"tn"],
	["Italian cypress","cone",.03,.075,.0,"2f5030","5c4c40",.016,.95,.7,1.5,"wd"],
	["Juniper","cone",.03,.21,.0,"5a7a62","6b5644",.024,.42,.8,1.2,"tnd"],
	["Scots pine","umbrella",.80,.26,.14,"4c7050","9a5f3e",.026,1.15,1.,1.,"tn"],
	["Stone pine","umbrella",.82,.40,.12,"3f6a36","7c5a44",.030,.95,1.,1.2,"wd"],
	["Pitch pine","pine",.34,.32,.0,"4a6a3a","55443a",.028,.85,1.05,.85,"tw"],
	["Larch","spruce",.16,.21,.0,"7fa04c","6a5546",.020,1.15,.85,.7,"n"],
	["Live oak","spread",.52,.62,.28,"3e5c26","5b5046",.058,.85,.75,1.1,"wd"],
	["Eucalyptus","vase",.70,.28,.26,"7c9674","c3b6a2",.028,1.3,.65,.65,"wd"],
	["Olive","multi",.58,.42,.34,"7f8f6a","77695a",.040,.42,.5,.95,"wd"],
	["Coconut palm","palm",.92,.34,.0,"5f8a34","8d7f6c",.017,1.05,1.,1.,"w"],
	["Fan palm","palm",.93,.20,.0,"5b7f3a","84715c",.019,1.25,.8,1.4,"wd"],
	["Date palm","palm",.88,.33,.0,"6a8752","7d6850",.028,.85,1.1,1.7,"wd"]]
# How often a kind is chosen, by the way it grows: rare shapes stay rare.
static func suits(k,climate): return climate in KINDS[k][11]
static func climate(lat):
	lat=absf(lat)
	return "w" if lat<27. else ("d" if lat<36. else ("t" if lat<53. else "n"))
# Five kinds that grow together: three broad ones, one odd one and one evergreen.
static func groves(seed1,climate1):
	var r=RandomNumberGenerator.new()
	r.seed=seed1
	var broad=[]
	var odd=[]
	var green=[]
	for k in KINDS.size():
		if not suits(k,climate1): continue
		if KINDS[k][1] in ["spruce","pine","cone","umbrella","palm"]: green.append(k)
		elif KINDS[k][1] in ["bare","lean","weep","multi"] or KINDS[k][8]<.7: odd.append(k)
		else: broad.append(k)
	for list in [broad,odd,green]:
		for i in range(list.size()-1,0,-1):
			var j=r.randi_range(0,i)
			var t=list[i]
			list[i]=list[j]
			list[j]=t
	var out=[]
	for g in 6:
		if climate1=="w": out.append([green[g%green.size()],broad[g%broad.size()],green[(g*2+1)%green.size()],odd[g%odd.size()],green[(g+2)%green.size()]])
		else: out.append([broad[(g*2)%broad.size()],broad[(g*2+1)%broad.size()],broad[(g*3+2)%mini(broad.size(),11)],odd[g%odd.size()],green[g%green.size()]])
	return out
