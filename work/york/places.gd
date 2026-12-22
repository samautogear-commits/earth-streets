extends RefCounted
# Models for parks, sports, railways and other real places. Built once at start.
const Kit=preload("res://kit.gd")
const STEEL=Color(.44,.46,.47)
const DARK=Color(.045,.05,.052)
const TIMBER=Color(.36,.25,.16)
const STONE=Color(.47,.46,.43)
const RED=Color(.62,.07,.05)
const BLUE=Color(.05,.17,.42)
const YELLOW=Color(.80,.50,.05)
var out={}
var mat
func at(x,y,z,r=Vector3.ZERO): return Transform3D(Basis.from_euler(r),Vector3(x,y,z))
func done(name,k): out[name]=k.mesh(mat)
func v(x,y,z): return Vector3(x,y,z)
func make(material):
	mat=material
	play()
	sport()
	rail()
	town()
	graves()
	return out
func play():
	var k=Kit.new()
	for x in [-1.9,1.9]:
		for z in [-1.,1.]: k.tube(v(x,0,z),v(x*.95,2.35,0),.045,.045,BLUE,.4,.2)
	k.tube(v(-1.85,2.35,0),v(1.85,2.35,0),.05,.05,BLUE,.4,.2)
	for x in [-.85,.85]:
		k.soft(at(x,.5,.12),v(.46,.04,.2),.015,DARK)
		for f in [-.2,.2]: k.tube(v(x+f,.5,.12),v(x+f,2.33,0),.008,.008,STEEL,.4,.6)
	done("swing",k)
	k=Kit.new()
	k.soft(at(0,1.6,1.1),v(1.1,.08,1.1),.02,YELLOW)
	for x in [-.5,.5]:
		for z in [.6,1.6]: k.tube(v(x,0,z),v(x,2.7,z),.045,.045,BLUE,.4,.2)
		k.tube(v(x,1.7,.55),v(x,.28,-1.7),.05,.05,RED,.35)
	k.quad(v(-.48,1.62,.6),v(.48,1.62,.6),v(.48,.22,-1.7),v(-.48,.22,-1.7),v(0,.85,-.5),RED,.3)
	k.quad(v(-.48,.22,-1.7),v(.48,.22,-1.7),v(.48,.16,-2.2),v(-.48,.16,-2.2),Vector3.UP,RED,.3)
	for i in 5: k.tube(v(-.45,.3+i*.3,1.95-i*.06),v(.45,.3+i*.3,1.95-i*.06),.025,.025,STEEL,.4,.5)
	var roof=[v(-.7,2.65,.4),v(.7,2.65,.4),v(.7,2.65,1.8),v(-.7,2.65,1.8)]
	for i in 4: k.quad(roof[i-1],roof[i],v(0,3.3,1.1),v(0,3.3,1.1),((roof[i-1]+roof[i])*.5-v(0,2.2,1.1)).normalized(),Color(.08,.38,.20),.6)
	done("slide",k)
	k=Kit.new()
	for i in 9:
		for j in 3:
			var a=i*TAU/9
			var b=(i+1)*TAU/9
			var e0=j*PI*.5/3
			var e1=(j+1)*PI*.5/3
			var p=v(cos(a)*cos(e0),sin(e0),sin(a)*cos(e0))*1.7
			k.tube(p,v(cos(a)*cos(e1),sin(e1),sin(a)*cos(e1))*1.7,.025,.025,[RED,YELLOW,BLUE][j],.4,.2)
			if j: k.tube(p,v(cos(b)*cos(e0),sin(e0),sin(b)*cos(e0))*1.7,.025,.025,[RED,YELLOW,BLUE][j],.4,.2)
	done("climber",k)
	k=Kit.new()
	k.tube(v(0,0,0),v(0,.55,0),.12,.08,BLUE,.4,.2)
	k.box(at(0,.58,0,v(0,0,.13)),v(3.2,.06,.24),RED,.4)
	for f in [-1,1]: k.tube(v(f*1.2,.6+f*.157,-.16),v(f*1.2,.86+f*.157,-.16),.02,.02,DARK)
	done("seesaw",k)
	k=Kit.new()
	for i in 4: k.soft(at(0,.45,-.2+i*.12),v(1.7,.035,.1),.01,TIMBER,.8)
	for i in 3: k.soft(at(0,.6+i*.13,.24+i*.03,v(.2,0,0)),v(1.7,.1,.035),.01,TIMBER,.8)
	for x in [-.7,.7]:
		k.soft(at(x,.22,-.12),v(.06,.45,.06),.01,DARK,.4,.5)
		k.soft(at(x,.45,.22,v(.12,0,0)),v(.06,.95,.06),.01,DARK,.4,.5)
	done("parkbench",k)
func net_face(k,a,b,d,e,n,m,tint=Color(.85,.85,.83)):
	# Open net made of thin strands.
	for i in n+1: k.tube(a.lerp(b,i/float(n)),e.lerp(d,i/float(n)),.006,.006,tint)
	for i in m+1: k.tube(a.lerp(e,i/float(m)),b.lerp(d,i/float(m)),.006,.006,tint)
func sport():
	var white=Color(.88,.88,.86)
	var k=Kit.new()
	k.tube(v(0,0,0),v(0,3.1,0),.09,.075,DARK,.4,.4)
	k.tube(v(0,3.1,0),v(0,3.45,-1.15),.06,.05,DARK,.4,.4)
	k.soft(at(0,3.5,-1.2),v(1.8,1.05,.04),.01,white,.3)
	for q in [[0,3.33,.6,.03],[0,3.72,.6,.03],[-.3,3.52,.03,.42],[.3,3.52,.03,.42]]: k.box(at(q[0],q[1],-1.225),v(q[2],q[3],.01),RED)
	for i in 14:
		var a=i*TAU/14
		var b=(i+1)*TAU/14
		var p=v(cos(a)*.23,3.05,-1.5+sin(a)*.23)
		k.tube(p,v(cos(b)*.23,3.05,-1.5+sin(b)*.23),.012,.012,Color(.85,.22,.03),.4,.3)
		k.tube(p,v(cos(b)*.13,2.65,-1.5+sin(b)*.13),.004,.004,white)
	done("hoop",k)
	k=Kit.new()
	# Two metres wide; stretched sideways to the court.
	k.box(at(0,.95,0),v(2,.07,.02),white)
	for i in 21: k.box(at(-1+i*.1,.48,0),v(.006,.92,.006),DARK)
	for i in 8: k.box(at(0,.1+i*.11,0),v(2,.008,.006),DARK)
	for x in [-1,1]: k.tube(v(x,0,0),v(x,1.05,0),.02,.02,Color(.05,.18,.1),.4,.3)
	done("net",k)
	k=Kit.new()
	for x in [-3.66,3.66]:
		k.tube(v(x,0,0),v(x,2.44,0),.06,.06,white,.4)
		k.tube(v(x,2.44,0),v(x,0,1.9),.03,.03,white,.4)
		k.tube(v(x,.03,0),v(x,.03,1.9),.03,.03,white,.4)
	k.tube(v(-3.66,2.44,0),v(3.66,2.44,0),.06,.06,white,.4)
	k.tube(v(-3.66,.03,1.9),v(3.66,.03,1.9),.03,.03,white,.4)
	net_face(k,v(-3.66,2.44,0),v(3.66,2.44,0),v(3.66,0,1.9),v(-3.66,0,1.9),24,9)
	done("goal",k)
	k=Kit.new()
	k.tube(v(0,0,0),v(0,14,0),.2,.12,STEEL,.45,.6)
	for y in [13.2,13.9]:
		k.box(at(0,y,-.1),v(3,.08,.08),STEEL,.45,.6)
		for x in [-1.2,-.4,.4,1.2]:
			k.soft(at(x,y+.12,-.25,v(-.45,0,0)),v(.6,.42,.22),.04,DARK)
			k.box(at(x,y+.05,-.38,v(-.45,0,0)),v(.5,.34,.02),Color(.95,.95,.9),.2,0.,4.)
	done("flood",k)
	k=Kit.new()
	for i in 5:
		k.soft(at(0,.35+i*.38,i*.7),v(11,.05,.32),.01,Color(.62,.64,.65),.35,.7)
		k.soft(at(0,.12+i*.38,i*.7+.35),v(11,.05,.35),.01,Color(.5,.52,.53),.4,.7)
	for x in [-5,-2.5,0,2.5,5]:
		k.tube(v(x,0,2.9),v(x,1.8,2.9),.03,.03,STEEL,.4,.6)
		k.tube(v(x,0,0),v(x,1.8,2.9),.03,.03,STEEL,.4,.6)
	k.tube(v(-5.5,2.9,3.1),v(5.5,2.9,3.1),.025,.025,STEEL,.4,.6)
	for x in range(-5,6): k.tube(v(x*1.1,1.8,3.1),v(x*1.1,2.9,3.1),.018,.018,STEEL,.4,.6)
	done("stand",k)
	k=Kit.new()
	for q in [[v(-5,0,3),v(-2.2,0,0)],[v(-2.2,0,0),v(2.2,0,0)],[v(2.2,0,0),v(5,0,3)]]:
		var a=q[0]
		var b=q[1]
		k.tube(a,a+v(0,4.2,0),.05,.05,STEEL,.4,.6)
		k.tube(b,b+v(0,4.2,0),.05,.05,STEEL,.4,.6)
		net_face(k,a,b,b+v(0,4.2,0),a+v(0,4.2,0),12,10,Color(.4,.42,.42))
	done("backstop",k)
func rail():
	# One metre of track along +Z, stretched to eight, with twelve sleepers.
	var k=Kit.new()
	for i in 12: k.box(at(0,.05,(i+.5)/12.),v(2.5,.14,.03),Color(.19,.15,.125),.95)
	for x in [-.7175,.7175]:
		k.box(at(x,.21,.5),v(.07,.05,1),Color(.50,.47,.45),.25,.85)
		k.box(at(x,.14,.5),v(.02,.12,1),Color(.23,.13,.08),.8,.3)
		k.box(at(x,.125,.5),v(.14,.02,1),Color(.23,.13,.08),.8,.3)
	done("track",k)
	k=Kit.new()
	k.tube(v(0,-.3,0),v(0,7.2,0),.15,.11,STEEL*.8,.5,.6)
	k.tube(v(0,6.6,0),v(0,6.0,-3.0),.05,.04,STEEL*.8,.5,.6)
	k.tube(v(0,5.4,0),v(0,6.0,-2.6),.03,.03,STEEL*.8,.5,.6)
	k.lathe([[.03,5.95],[.07,6.0],[.03,6.05],[.07,6.1],[.03,6.15]],Color(.35,.2,.14),.3,0.,8,v(0,0,-3))
	done("catenary",k)
func town():
	var k=Kit.new()
	k.tube(v(0,0,0),v(0,2.7,0),.03,.03,STEEL,.5,.7)
	k.soft(at(0,2.42,0),v(.42,.56,.03),.012,Color(.04,.2,.42),.4)
	k.box(at(0,2.47,-.018),v(.22,.16,.006),Color(.9,.9,.9))
	k.box(at(0,2.47,.018),v(.22,.16,.006),Color(.9,.9,.9))
	k.box(at(0,2.25,-.018),v(.3,.05,.006),YELLOW)
	k.box(at(0,2.25,.018),v(.3,.05,.006),YELLOW)
	done("busstop",k)
	k=Kit.new()
	# Fuel station: lit canopy over four pumps. Plain, unbranded colours.
	for x in [-3.6,3.6]:
		for z in [-4.6,4.6]: k.soft(at(x,2.4,z),v(.35,4.8,.35),.04,Color(.75,.76,.77),.4,.3)
	k.soft(at(0,5.05,0),v(9.4,.75,12.6),.06,Color(.86,.87,.87),.4)
	k.soft(at(0,5.05,0),v(9.5,.24,12.7),.05,Color(.03,.30,.29),.35)
	for x in [-2.6,2.6]:
		for z in [-4,0,4]: k.box(at(x,4.66,z),v(.9,.03,.9),Color(1,1,.96),.2,0.,4.)
	for z in [-3,3]:
		k.soft(at(0,.09,z),v(1.3,.2,3.4),.05,Color(.6,.6,.57),.9)
		for f in [-.8,.8]:
			k.soft(at(0,1.05,z+f),v(.55,1.75,.75),.05,Color(.85,.86,.86),.35)
			k.soft(at(0,1.95,z+f),v(.6,.22,.8),.03,Color(.03,.30,.29),.35)
			for g in [-1,1]:
				k.box(at(g*.285,1.45,z+f),v(.012,.3,.45),Color(.35,.62,.66),.2,0.,5.)
				k.tube(v(g*.3,1.2,z+f+.3),v(g*.42,.45,z+f+.2),.018,.018,DARK)
				k.tube(v(g*.42,.45,z+f+.2),v(g*.3,.95,z+f-.2),.018,.018,DARK)
	for x in [-4.3,4.3]: k.box(at(x,.02,0),v(.12,.02,11),YELLOW)
	done("fuel",k)
	k=Kit.new()
	k.lathe([[1.15,0],[1.15,.18],[.95,.2],[.95,.38],[.8,.4],[.7,1.7],[.85,1.75],[.85,1.9],[.0,1.92]],STONE,.9,0.,8)
	var bronze=Color(.17,.25,.20)
	k.soft(at(0,1.98,0),v(.7,.14,.6),.03,bronze,.5,.6)
	for x in [-.13,.13]: k.tube(v(x,2.02,0),v(x*.9,2.95,0),.1,.12,bronze,.5,.6)
	k.ball(at(0,3.3,0),v(.58,.95,.4),bronze,.5,.6)
	k.ball(at(0,3.98,0),v(.27,.34,.29),bronze,.5,.6)
	k.tube(v(-.27,3.55,0),v(-.38,2.95,-.1),.08,.06,bronze,.5,.6)
	k.tube(v(.27,3.55,0),v(.62,3.75,-.35),.08,.06,bronze,.5,.6)
	k.soft(at(0,2.7,.2),v(.62,1.4,.08),.04,bronze,.5,.6)
	k.box(at(0,1.1,-.73),v(.6,.4,.03),Color(.45,.33,.12),.35,.8)
	done("statue",k)
	k=Kit.new()
	k.box(at(0,.03,0),v(1.9,.06,3.3),STONE*.7,.95)
	k.box(at(0,.065,.1),v(1.5,.01,2.8),Color(.012,.012,.014),1.)
	for i in 7: k.box(at(0,.07,-1.2+i*.36),v(1.5,.012,.05),STONE*(.8-i*.1))
	for x in [-.9,.9]:
		for i in 9: k.tube(v(x,.05,-1.55+i*.39),v(x,1.05,-1.55+i*.39),.014,.014,Color(.03,.16,.09),.4,.4)
		k.tube(v(x,1.05,-1.55),v(x,1.05,1.6),.03,.03,Color(.03,.16,.09),.4,.4)
		k.tube(v(x,0,-1.6),v(x,2.5,-1.6),.05,.04,Color(.03,.16,.09),.4,.4)
		k.ball(at(x,2.65,-1.6),v(.34,.34,.34),Color(.75,.95,.8),.3,0.,4.)
	for i in 5: k.tube(v(-.8+i*.4,.05,1.6),v(-.8+i*.4,1.05,1.6),.014,.014,Color(.03,.16,.09),.4,.4)
	k.tube(v(-.9,1.05,1.6),v(.9,1.05,1.6),.03,.03,Color(.03,.16,.09),.4,.4)
	k.soft(at(0,2.25,-1.6),v(1.7,.34,.06),.015,DARK,.4)
	done("subway",k)
	k=Kit.new()
	k.lathe([[.3,0],[.3,.12],[.08,.2],[.075,.5],[.04,9.4],[.09,9.42],[.09,9.55],[0,9.6]],Color(.72,.73,.74),.3,.7,12)
	# A plain two-colour flag, softly folded.
	var last=null
	for i in 13:
		var t=i/12.
		var q=[v(sin(t*7.)*.14*t,9.25-t*.12,-.06-t*1.75),v(sin(t*7.+.4)*.16*t,8.1-t*.2,-.06-t*1.75)]
		if last!=null:
			var m0=(last[0]+last[1])*.5
			var m1=(q[0]+q[1])*.5
			k.quad(last[0],q[0],m1,m0,Vector3.RIGHT,Color(.07,.16,.36),.9)
			k.quad(m0,m1,q[1],last[1],Vector3.RIGHT,Color(.80,.62,.18),.9)
		last=q
	done("flag",k)
	k=Kit.new()
	k.lathe([[2.6,0],[2.6,.5],[2.45,.56],[2.3,.5],[2.3,.12]],STONE,.85,0.,24)
	k.lathe([[2.3,.36],[.0,.37]],Color(.05,.22,.27),.04,.2,24)
	k.lathe([[.4,.1],[.3,.5],[.18,1.2],[.9,1.45],[.95,1.55],[.15,1.5],[.12,2.1],[.4,2.25],[.0,2.3]],STONE*1.1,.8,0.,18)
	for i in 14:
		var a=i*TAU/14
		var prev=v(cos(a)*.1,2.3,sin(a)*.1)
		for j in range(1,7):
			var t=j/6.
			var q=v(cos(a)*(.1+t*1.5),2.3+t*1.5-t*t*3.4,sin(a)*(.1+t*1.5))
			k.tube(prev,q,.018,.022,Color(.75,.87,.92),.1)
			prev=q
	done("fountain",k)
	k=Kit.new()
	k.lathe([[2.5,0],[2.5,.22],[.0,.23]],STONE,.9,0.,8)
	for i in 8:
		var a=(i+.0)*TAU/8
		var b=(i+1)*TAU/8
		k.tube(v(cos(a)*2.2,.2,sin(a)*2.2),v(cos(a)*2.2,2.7,sin(a)*2.2),.08,.07,Color(.86,.86,.83))
		if i: k.tube(v(cos(a)*2.2,.95,sin(a)*2.2),v(cos(b)*2.2,.95,sin(b)*2.2),.035,.035,Color(.86,.86,.83))
	k.lathe([[2.75,2.65],[2.75,2.78],[1.2,3.7],[.0,4.2]],Color(.2,.23,.22),.8,0.,8)
	done("gazebo",k)
func graves():
	for i in 3:
		var k=Kit.new()
		var tone=[Color(.52,.51,.48),Color(.33,.33,.34),Color(.66,.64,.6)][i]
		k.soft(at(0,.06,0),v(.85,.16,.36),.03,tone*.9,.9)
		if i==2:
			k.soft(at(0,.62,0),v(.16,1.1,.13),.02,tone,.9)
			k.soft(at(0,.85,0),v(.62,.15,.13),.02,tone,.9)
		else:
			k.soft(at(0,.45,0),v(.66,.72,.16),.03,tone,.8 if i==0 else .3)
			if i==0: k.tube(v(0,.8,-.08),v(0,.8,.08),.33,.33,tone,.8)
		done("grave%d"%i,k)
