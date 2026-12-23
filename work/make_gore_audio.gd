extends "res://../make_audio.gd"
# Every sound a pedestrian makes when hit, shot, run over or frightened. All synthesis, nothing recorded.
# Run: Godot_console --headless --path york --script ../make_gore_audio.gd [-- hit scream_f ...]
# Impacts are struck objects (sets of ringing modes) plus short noise puffs and bubbles.
# Voices are a pulsing larynx driven through moving throat and mouth resonances.
const HZ=44100
const GROUPS={"hit":4,"crunch":3,"splat":4,"fall":4,"bullet":3,"squish":3,"tear":2,"drip":2,"scream_m":4,"scream_f":4,"pain_m":4,"pain_f":4}
# Peak, and loudness of the sounding part, in dBFS for each group.
const LEVEL={"hit":[-3.,-19.],"crunch":[-3.,-19.],"splat":[-3.,-18.],"fall":[-3.,-21.5],"bullet":[-3.,-16.],"squish":[-3.,-19.5],"tear":[-3.,-18.],"drip":[-9.,-22.5],"scream_m":[-5.5,-18.5],"scream_f":[-5.5,-18.5],"pain_m":[-6.,-18.5],"pain_f":[-6.,-18.5]}
func _initialize():
	var only=OS.get_cmdline_user_args()
	var jobs=[]
	for g in GROUPS:
		if only.size() and not g in only: continue
		for n in GROUPS[g]:
			var t=Thread.new()
			t.start(make.bind(g,n))
			jobs.append(t)
	for t in jobs: t.wait_to_finish()
	quit()
func make(g,n):
	var a:PackedFloat32Array
	if g.begins_with("scream") or g.begins_with("pain"): a=voice(who(g,n))
	else: a=call(g,n,rnd(hash(g)+n*101))
	a=outdoors(a,.10 if g.begins_with("scream") else .07)
	level("sfx_ped_%s%d"%[g,n],a,LEVEL[g][0],LEVEL[g][1])

# ---- tools
func blank(seconds):
	var a=PackedFloat32Array()
	a.resize(int(seconds*HZ))
	return a
func add(a,at,sample):
	# These sounds do not loop, so nothing wraps round.
	var i=int(at*HZ)
	for k in mini(sample.size(),a.size()-i): a[i+k]+=sample[k]
func db(x): return pow(10.,x/20.)
func bq(a:PackedFloat32Array,kind:String,f:float,q:=.707)->PackedFloat32Array:
	# Standard second-order filter: "lo", "hi" or "band".
	var w=TAU*minf(f,HZ*.45)/HZ
	var al=sin(w)/(2.*q)
	var c=cos(w)
	var b0:float=(1.-c)/2. if kind=="lo" else ((1.+c)/2. if kind=="hi" else al)
	var b1:float=1.-c if kind=="lo" else (-1.-c if kind=="hi" else 0.)
	var b2:float=b0 if kind!="band" else -al
	var n:float=1.+al
	b0/=n;b1/=n;b2/=n
	var a1:float=-2.*c/n
	var a2:float=(1.-al)/n
	var x1:=0.;var x2:=0.;var y1:=0.;var y2:=0.
	for i in a.size():
		var x:float=a[i]
		var y:float=b0*x+b1*x1+b2*x2-a1*y1-a2*y2
		x2=x1;x1=x;y2=y1;y1=y
		a[i]=y
	return a
func puff(a,at,amp,lo,hi,rise,fall,r):
	# A short burst of filtered noise with a soft start and a clean end.
	var s=blank(rise*4.+fall*7.)
	for i in s.size(): s[i]=r.randf_range(-1,1)
	s=bq(bq(bq(s,"hi",lo),"lo",hi),"lo",hi*1.3)
	var p=.0001
	for i in s.size():
		var t=i/float(HZ)
		s[i]*=(1.-exp(-t/rise))*exp(-t/fall)*minf(1.,(s.size()-i)/200.)
		p=maxf(p,absf(s[i]))
	for i in s.size(): s[i]*=amp/p
	add(a,at,s)
func ring(a,at,amp,modes,soft1:=.0006):
	# A struck object. Each mode is [frequency, decay seconds, gain, pitch slide]. soft1 is how long the contact takes.
	for m in modes:
		var d:float=m[1]
		var s=blank(minf(d*8.,1.2))
		var ph:=0.
		var slide:float=m[3] if m.size()>3 else 0.
		# A soft contact cannot excite high modes.
		var g:float=amp*m[2]/(1.+pow(m[0]*soft1*2.2,2.))
		for i in s.size():
			var t:float=i/float(HZ)
			ph+=TAU*m[0]*(1.+slide*exp(-t/(d*.6)))/HZ
			s[i]=sin(ph)*(1.-exp(-t/soft1))*exp(-t/d)*g*minf(1.,(s.size()-i)/200.)
		add(a,at,s)
func bubbles(a,from,to,count,lo,hi,amp,r,fall:=.6,bias:=1.6):
	# Wet detail: many tiny air pockets. Most slide down in pitch as flesh closes, some pop upward.
	for n in count:
		var u=pow(r.randf(),bias)
		var f=lo*pow(hi/lo,r.randf())
		var d=r.randf_range(3.,9.)/f+.002
		ring(a,from+(to-from)*u,amp*r.randf_range(.25,1.)*(1.-u*.75),[[f,d,1.,fall*r.randf_range(.3,1.) if r.randf()<.72 else -.35]],.0004+.12/f)
func cracks(a,from,to,count,lo,hi,amp,r):
	# Dry snaps: a hard edge ringing three to five short, unrelated modes.
	var at=from
	for n in count:
		var base=lo*pow(hi/lo,r.randf())
		var k=[]
		for q in r.randi_range(3,5): k.append([base*r.randf_range(.8,3.1),r.randf_range(.0012,.0055),r.randf_range(.4,1.)])
		var loud=amp*(r.randf_range(.3,1.) if n else 1.)
		ring(a,at,loud,k,.00008)
		puff(a,at,loud*.5,1200.,7500.,.0001,.0012,r)
		at+=(to-from)/count*r.randf_range(.25,1.75)
func outdoors(a,amount):
	# The road and a wall across the street answer faintly. No long tail.
	var n=a.size()
	var out=a.duplicate()
	out.resize(n+int(.075*HZ))
	var lp:=0.
	for i in n:
		lp+=.32*(a[i]-lp)
		for e in [[.0047,1.],[.0193,.55],[.0317,.4],[.0523,.3],[.0711,.18]]: out[i+int(e[0]*HZ)]+=lp*e[1]*amount
	return out
func weigh(a):
	# Loudness of the sounding part only, with deep bass counted less, as ears do.
	var b=bq(a.duplicate(),"hi",160.,.6)
	var win=int(.02*HZ)
	var e=[]
	var top=0.
	for i in range(0,b.size()-win,win):
		var s=0.
		for k in win: s+=b[i+k]*b[i+k]
		e.append(s/win)
		top=maxf(top,s/win)
	var sum=0.
	var c=0
	for x in e: if x>top*.01: sum+=x;c+=1
	return sqrt(sum/maxi(c,1))
func level(name,a,peak_db,loud_db):
	a=bq(a,"hi",32.)
	# Trim silence at both ends, then fade so neither end can click.
	var p=.00001
	for x in a: p=maxf(p,absf(x))
	var first=0
	while absf(a[first])<p*.0015: first+=1
	var last=a.size()-1
	while absf(a[last])<p*.0022: last-=1
	var ready=blank(.0015)
	ready.append_array(a.slice(first,last+1))
	a=ready
	var fade=mini(int(.03*HZ),a.size()/4)
	for i in a.size(): a[i]/=p
	# Gentle rounding of the tallest peaks until the loudness matches the rest of the group.
	var lo=.02
	var hi=1.7
	for k in 9:
		var d=(lo+hi)/2.
		if weigh(press(a,d))*db(peak_db)<db(loud_db): lo=d
		else: hi=d
	# Rounding can push the wave off centre, so centre it again, then fade both ends to nothing.
	a=bq(press(a,lo),"hi",32.)
	for i in 66: a[i]*=smoothstep(0.,1.,i/66.)
	for i in fade: a[a.size()-1-i]*=.5-.5*cos(PI*i/fade)
	p=.00001
	for x in a: p=maxf(p,absf(x))
	for i in a.size(): a[i]/=p
	var g=minf(db(peak_db),db(loud_db)/weigh(a))
	a.resize(a.size()+int(.015*HZ))
	var b=PackedByteArray()
	b.resize(a.size()*2)
	var r=rnd(1)
	for i in a.size(): b.encode_s16(i*2,int(roundf(a[i]*g*32767.+(r.randf()-r.randf())*.5*(1. if a[i]!=0. else 0.))))
	var w=AudioStreamWAV.new()
	w.format=AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate=HZ
	w.data=b
	w.save_to_wav(ProjectSettings.globalize_path("res://%s.wav"%name))
	print(name," ",snappedf(a.size()/float(HZ),.01)," s, rounding ",snappedf(lo,.01))
func press(a,d):
	var out=a.duplicate()
	var k=1./tanh(d)
	for i in out.size(): out[i]=tanh(out[i]*d)*k
	return out

# ---- impacts
func hit(n,r):
	var a=blank(1.1)
	var low=[62.,54.,70.,58.][n]
	# The body: a heavy, soft mass. Pitch drops as it gives.
	ring(a,0.,1.,[[low,.045,.75,.9],[low*1.9,.034,.6,.6],[low*3.3,.022,.5,.4]],.002)
	puff(a,0.,1.,80.,800.,.0012,.026,r)
	puff(a,.001,.45,500.,3000.,.0005,.010,r)
	# The bonnet: thin steel that bends in, then springs back.
	var sheet=[]
	var f=[118.,134.,104.,126.][n]
	for q in 15:
		sheet.append([f,.095/(1.+q*.24)*r.randf_range(.7,1.3),r.randf_range(.35,1.)/(1.+q*.1),.05])
		f*=r.randf_range(1.12,1.33)
	ring(a,.002,.42,sheet,.0005)
	ring(a,[.055,.072,.047,.088][n],.24,sheet.map(func(m): return [m[0]*1.09,m[1]*.7,m[2],-.05]),.0009)
	# Elbow or bag against the bodywork, then a coat slapping down.
	ring(a,[.021,.034,.016,.027][n],.16,[[340.*r.randf_range(.8,1.3),.018,1.,.1],[910.*r.randf_range(.8,1.2),.009,.7],[1730.,.005,.5]],.0005)
	puff(a,[.038,.05,.061,.043][n],.17,650.,3600.,.002,.014,r)
	puff(a,[.085,.11,.1,.12][n],.07,500.,2400.,.004,.02,r)
	return a
func crunch(n,r):
	var a=blank(.8)
	ring(a,0.,.55,[[88.+n*9,.032,1.,.5],[190.+n*20,.028,.6,.3]],.002)
	puff(a,0.,.42,90.,700.,.001,.02,r)
	cracks(a,.003,[.12,.2,.09][n],[9,13,7][n],[850.,650.,1050.][n],[2300.,1900.,2700.][n],.62,r)
	# Splinters settling, and the wet part around them.
	cracks(a,[.15,.22,.12][n],[.27,.36,.22][n],[4,5,3][n],1200.,3000.,.17,r)
	bubbles(a,.01,.2,8,300.,1100.,.16,r)
	return a
func splat(n,r):
	var a=blank(1.)
	ring(a,0.,.42,[[[96.,82.,110.,90.][n],.026,1.,.7]],.002)
	puff(a,0.,.62,180.,[1700.,1300.,2100.,1500.][n],.0012,.018,r)
	# The slap opens a cavity that closes again: resonances slide down.
	for q in 5:
		var f=[420.,340.,520.,380.][n]*pow(1.62,q)*r.randf_range(.9,1.1)
		ring(a,.004+q*.007,.34/(1.+q*.55),[[f*.62,.03/(1.+q*.35),1.,.85]],.0012)
	for q in 5: puff(a,.02+q*r.randf_range(.018,.034),.27/(1.+q*.45),260.,r.randf_range(1100.,2600.),.002,.010,r)
	bubbles(a,.008,[.3,.38,.24,.45][n],[46,58,40,64][n],260.,1900.,.27,r)
	# Drops landing around it.
	bubbles(a,.09,[.4,.48,.34,.6][n],[15,20,12,26][n],1300.,4200.,.10,r,-.3,1.1)
	return a
func fall(n,r):
	var a=blank(1.25)
	var low=[64.,72.,56.,67.][n]
	ring(a,0.,1.,[[low,.036,.7,.6],[low*2.1,.026,.55,.4],[low*3.7,.016,.35,.3]],.003)
	puff(a,0.,1.05,70.,640.,.002,.030,r)
	puff(a,.002,.4,450.,2600.,.001,.012,r)
	# Hip or shoulder first, then arms, legs and a palm on the road.
	var at=[.105,.085,.14,.09][n]
	for q in [3,2,3,4][n]:
		var k=[.42,.3,.2,.13][q]
		ring(a,at,k,[[low*r.randf_range(1.7,2.6),.028,1.,.4],[low*r.randf_range(4.,6.),.013,.5,.2]],.0018)
		puff(a,at,k*.75,120.,r.randf_range(900.,1800.),.0015,.015,r)
		puff(a,at+.001,k*.3,900.,4200.,.0005,.005,r)
		at+=r.randf_range(.06,.125)
	# Cloth dragged over asphalt: separate catches that get slower and fainter, not a steady rush.
	var t=.06
	var end=[.5,.4,.62,.55][n]
	while t<end:
		var k=1.-t/end
		puff(a,t,.105*pow(k,.8)*r.randf_range(.4,1.),420.,r.randf_range(1500.,3000.),.0025,r.randf_range(.005,.013),r)
		t+=r.randf_range(.006,.016)*(1.+(1.-k)*1.6)
	return a
func bullet(n,r):
	var a=blank(.6)
	puff(a,0.,.5,1500.,9000.,.00005,.0009,r)
	ring(a,.0006,.8,[[[150.,128.,172.][n],.017,1.,.9],[[330.,290.,370.][n],.014,.7,.6]],.0009)
	puff(a,.0008,.8,220.,[1900.,1500.,2300.][n],.0006,.009,r)
	for q in 3: ring(a,.004+q*.005,.26,[[[520.,450.,610.][n]*pow(1.55,q),.013/(1.+q*.4),1.,.7]],.0007)
	bubbles(a,.006,[.2,.25,.18][n],[22,27,19][n],420.,2100.,.2,r)
	return a
func squish(n,r):
	var a=blank(1.1)
	var len1=[.34,.42,.28][n]
	# Weight rolling on and off.
	ring(a,.03,.55,[[58.+n*6,.07,1.,.3],[121.+n*9,.045,.6,.3]],.009)
	ring(a,.03+len1*.55,.3,[[66.+n*6,.06,1.,.3],[140.,.035,.5,.2]],.007)
	var t=0.
	while t<len1:
		var k=sin(PI*(t+.02)/(len1+.02))
		puff(a,t,.34*k*(.12+pow(r.randf(),2.)),130.,r.randf_range(500.,1250.),.005,r.randf_range(.008,.018),r)
		ring(a,t,.17*k*r.randf_range(.3,1.),[[r.randf_range(210.,560.),.014,1.,.7]],.003)
		t+=r.randf_range(.009,.021)
	bubbles(a,.02,len1+.1,[44,56,36][n],240.,1500.,.24,r,.7,.95)
	cracks(a,.05,len1*.8,[6,8,5][n],900.,2400.,.24,r)
	return a
func tear(n,r):
	var a=blank(1.2)
	var len1=[.46,.36][n]
	# Fibres letting go one after another, faster and faster, each a tiny wet snap.
	var t=.0
	while t<len1:
		var u=t/len1
		var k=(.3+.7*u)*r.randf_range(.35,1.)
		var f=[480.,600.][n]*(1.+1.1*u)*r.randf_range(.75,1.4)
		ring(a,t,.34*k,[[f,.006,1.,.4],[f*2.3,.0035,.6,.3],[f*4.1,.002,.35]],.00025)
		puff(a,t,.27*k,350.,r.randf_range(1500.,3800.),.0005,.0045,r)
		t+=lerpf(.017,.005,u)*r.randf_range(.5,1.6)
	cracks(a,len1*.35,len1*.95,[3,4][n],800.,2100.,.6,r)
	# It comes free: a dull joint pop, then a wet slap.
	ring(a,len1,.8,[[[118.,140.][n],.022,1.,.9],[[410.,500.][n],.012,.7,.6]],.0009)
	puff(a,len1,.55,200.,1700.,.0008,.013,r)
	bubbles(a,.05,len1,22,350.,1500.,.17,r,.6,.9)
	bubbles(a,len1,len1+.24,34,280.,1900.,.24,r)
	return a
func drip(n,r):
	var a=blank(.7)
	for d in [[[0.,1.,1.],[.108,.28,1.55]],[[0.,.8,1.18],[.17,1.,.86]]][n]:
		# Tick of the surface, then the trapped bubble singing with rising pitch, and its smaller twin.
		puff(a,d[0],.16*d[1],900.,4500.,.0002,.0022,r)
		ring(a,d[0],.10*d[1],[[230.*d[2],.012,1.,.4]],.001)
		ring(a,d[0]+.013,.8*d[1],[[1080.*d[2],.017,1.,-.32]],.0012)
		ring(a,d[0]+.041,.26*d[1],[[1690.*d[2],.010,1.,-.25]],.0009)
		bubbles(a,d[0]+.02,d[0]+.1,4,1500.,3200.,.07*d[1],r,-.3)
	return a

# ---- voices
# Mouth shapes: the first five resonances of an adult man, open and loud. Women's are about 17% higher.
const MOUTH={"a":[790.,1260.,2560.,3480.,4350.],"ae":[800.,1720.,2600.,3560.,4420.],"uh":[640.,1190.,2430.,3380.,4300.],"oo":[400.,900.,2280.,3250.,4200.],"w":[370.,760.,2250.,3200.,4200.],"h":[560.,1450.,2500.,3450.,4350.],"g":[330.,1850.,2250.,3400.,4300.],"f":[380.,1050.,2250.,3300.,4300.]}
func who(g,n):
	# One entry per person. Tracks are [time, value]. size is throat length (bigger resonates higher),
	# open is the share of each cycle the larynx is open, edge is how bright the voice is in Hz.
	# rough: hoarse irregular cycles. twin: every other cycle weaker, heard as an octave below.
	match g:
		"scream_m": return [
			{"seed":11,"len":1.32,"size":1.,"open":.55,"edge":6840.,"hz":[[0,230],[.07,265],[.17,455],[.32,535],[.62,520],[.85,490],[1.02,390],[1.2,225]],"amp":[[0,0],[.06,.05],[.14,.75],[.25,1],[.8,.95],[1.0,.55],[1.2,0]],"air":[[0,0],[.045,.35],[.1,.12],[.7,.1],[1.05,.3],[1.3,0]],"rough":[[0,.05],[.25,.15],[.4,.75],[.75,.6],[.95,.3],[1.2,.6]],"twin":[[.35,0],[.45,.4],[.7,.3],[.8,0]],"mouth":[[0,"h"],[.13,"a"],[.6,"ae"],[1.0,"ae"],[1.25,"uh"]]},
			{"seed":12,"len":.98,"size":.94,"open":.6,"edge":5700.,"hz":[[0,210],[.08,250],[.2,425],[.34,470],[.55,440],[.72,330],[.86,205]],"amp":[[0,0],[.05,.12],[.13,.55],[.22,1],[.55,.95],[.72,.5],[.88,0]],"air":[[0,0],[.03,.2],[.1,.1],[.6,.12],[.8,.25],[.95,0]],"rough":[[0,.05],[.25,.3],[.4,.55],[.6,.4],[.86,.7]],"twin":[[.5,0],[.6,.45],[.88,.5]],"mouth":[[0,"w"],[.08,"w"],[.2,"a"],[.6,"a"],[.9,"uh"]]},
			{"seed":13,"len":1.6,"size":1.07,"open":.52,"edge":7980.,"hz":[[0,290],[.08,330],[.24,560],[.45,625],[.78,610],[.8,430],[.98,455],[1.0,560],[1.18,520],[1.42,280]],"amp":[[0,0],[.06,.04],[.17,.7],[.35,1],[.77,.95],[.81,.7],[1.0,.85],[1.2,.55],[1.45,0]],"air":[[0,0],[.05,.4],[.12,.12],[.8,.14],[1.25,.35],[1.55,0]],"rough":[[0,.05],[.3,.2],[.55,.5],[.8,.95],[1.0,.7],[1.2,.3],[1.45,.5]],"twin":[[.55,0],[.65,.3],[.8,.55],[.98,.4],[1.05,0]],"mouth":[[0,"h"],[.16,"ae"],[.8,"a"],[1.1,"ae"],[1.5,"h"]]},
			{"seed":14,"len":1.24,"size":.97,"open":.5,"edge":6270.,"hz":[[0,190],[.06,235],[.18,355],[.4,395],[.7,370],[.9,330],[1.1,180]],"amp":[[0,0],[.05,.06],[.13,.8],[.25,1],[.75,1],[.92,.6],[1.12,0]],"air":[[0,0],[.04,.3],[.1,.16],[.7,.2],[1.0,.3],[1.2,0]],"rough":[[0,.1],[.18,.7],[.45,1.],[.8,.85],[1.1,.8]],"twin":[[.15,0],[.3,.45],[.8,.4],[1.1,.3]],"mouth":[[0,"h"],[.12,"a"],[.5,"ae"],[.9,"a"],[1.15,"uh"]]}][n]
		"scream_f": return [
			{"seed":21,"len":1.44,"size":1.17,"open":.6,"edge":8740.,"hz":[[0,430],[.07,520],[.19,900],[.36,1030],[.7,1010],[.95,930],[1.15,700],[1.32,430]],"amp":[[0,0],[.06,.05],[.15,.75],[.28,1],[.9,.95],[1.12,.5],[1.33,0]],"air":[[0,0],[.045,.35],[.11,.1],[.8,.1],[1.15,.3],[1.42,0]],"rough":[[0,.05],[.3,.3],[.5,.9],[.8,.8],[1.0,.45],[1.3,.5]],"twin":[[.45,0],[.55,.35],[.8,.25],[.9,0]],"mouth":[[0,"h"],[.14,"a"],[.6,"ae"],[1.1,"ae"],[1.4,"h"]]},
			{"seed":22,"len":.98,"size":1.22,"open":.62,"edge":9880.,"hz":[[0,560],[.05,640],[.14,1060],[.27,1160],[.5,1090],[.66,880],[.84,520]],"amp":[[0,0],[.04,.06],[.1,.8],[.2,1],[.52,.9],[.68,.45],[.85,0]],"air":[[0,0],[.03,.3],[.08,.1],[.5,.1],[.72,.28],[.95,0]],"rough":[[0,.05],[.2,.3],[.35,.85],[.6,.7],[.85,.5]],"twin":[[.3,0],[.38,.3],[.5,.2],[.58,0]],"mouth":[[0,"h"],[.1,"ae"],[.6,"ae"],[.9,"uh"]]},
			{"seed":23,"len":1.62,"size":1.12,"open":.57,"edge":7980.,"hz":[[0,400],[.08,450],[.22,740],[.5,830],[.79,800],[.81,1090],[1.0,1110],[1.18,1000],[1.2,720],[1.46,390]],"amp":[[0,0],[.06,.05],[.18,.7],[.4,.9],[.8,.85],[.86,1],[1.15,.8],[1.25,.45],[1.48,0]],"air":[[0,0],[.05,.4],[.13,.12],[.9,.12],[1.25,.35],[1.6,0]],"rough":[[0,.05],[.35,.3],[.7,.85],[.85,.5],[1.1,.85],[1.45,.5]],"twin":[[.4,0],[.55,.35],[.78,.5],[.82,0],[1.05,.3],[1.2,.3]],"mouth":[[0,"h"],[.16,"a"],[.7,"a"],[.9,"ae"],[1.25,"ae"],[1.55,"h"]]},
			{"seed":24,"len":1.2,"size":1.15,"open":.52,"edge":7410.,"hz":[[0,350],[.06,420],[.17,650],[.35,745],[.65,720],[.88,600],[1.06,330]],"amp":[[0,0],[.05,.06],[.13,.8],[.24,1],[.7,1],[.88,.6],[1.08,0]],"air":[[0,0],[.04,.35],[.1,.14],[.7,.17],[.95,.32],[1.18,0]],"rough":[[0,.1],[.2,.5],[.4,.95],[.75,.8],[1.05,.7]],"twin":[[.2,0],[.32,.42],[.75,.4],[1.05,.3]],"mouth":[[0,"h"],[.12,"ae"],[.5,"ae"],[.85,"a"],[1.12,"uh"]]}][n]
		"pain_m": return [
			{"seed":31,"len":.42,"size":.97,"open":.55,"edge":2100.,"hz":[[0,150],[.05,205],[.14,190],[.33,112]],"amp":[[0,0],[.018,.7],[.06,1],[.16,.8],[.27,.4],[.34,0]],"air":[[0,.2],[.02,.35],[.1,.14],[.26,.25],[.4,0]],"rough":[[0,.5],[.1,.3],[.25,.7],[.35,.9]],"twin":[[.18,0],[.28,.5]],"mouth":[[0,"uh"],[.2,"uh"],[.33,"g"]]},
			{"seed":32,"len":.5,"size":1.05,"open":.58,"edge":2700.,"hz":[[0,185],[.06,285],[.16,270],[.3,205],[.4,150]],"amp":[[0,0],[.025,.6],[.07,1],[.2,.85],[.32,.35],[.42,0]],"air":[[0,.1],[.02,.3],[.1,.1],[.3,.28],[.48,0]],"rough":[[0,.3],[.1,.25],[.3,.4],[.4,.6]],"twin":[[.1,0]],"mouth":[[0,"h"],[.05,"a"],[.25,"a"],[.42,"uh"]]},
			{"seed":33,"len":.44,"size":.93,"open":.64,"edge":1700.,"hz":[[0,140],[.05,172],[.14,158],[.27,108]],"amp":[[0,0],[.02,.8],[.06,1],[.15,.7],[.24,.2],[.28,0]],"air":[[0,.3],[.02,.4],[.1,.22],[.24,.3],[.42,0]],"rough":[[0,.4],[.15,.3],[.28,.7]],"twin":[[.1,0]],"mouth":[[0,"uh"],[.07,"oo"],[.2,"oo"],[.27,"f"]],"lip":[[.2,0],[.27,1],[.42,0]]},
			{"seed":34,"len":.66,"size":1.01,"open":.5,"edge":3100.,"hz":[[0,170],[.07,290],[.2,325],[.36,285],[.56,150]],"amp":[[0,0],[.03,.5],[.09,1],[.32,.95],[.46,.45],[.57,0]],"air":[[0,.05],[.03,.25],[.1,.12],[.4,.25],[.63,0]],"rough":[[0,.3],[.12,.6],[.25,.68],[.4,.5],[.56,.7]],"twin":[[.1,0],[.2,.28],[.4,.25],[.56,.3]],"mouth":[[0,"h"],[.07,"ae"],[.35,"a"],[.55,"uh"]]}][n]
		_: return [
			{"seed":41,"len":.44,"size":1.17,"open":.6,"edge":3300.,"hz":[[0,290],[.05,460],[.13,440],[.25,335],[.35,250]],"amp":[[0,0],[.022,.6],[.06,1],[.16,.85],[.27,.35],[.36,0]],"air":[[0,.1],[.02,.32],[.08,.1],[.26,.28],[.42,0]],"rough":[[0,.3],[.1,.25],[.25,.35],[.36,.6]],"twin":[[.1,0]],"mouth":[[0,"h"],[.05,"a"],[.22,"ae"],[.36,"uh"]]},
			{"seed":42,"len":.36,"size":1.13,"open":.58,"edge":2500.,"hz":[[0,250],[.04,335],[.12,310],[.28,205]],"amp":[[0,0],[.016,.7],[.05,1],[.14,.75],[.22,.35],[.29,0]],"air":[[0,.2],[.02,.35],[.08,.14],[.22,.25],[.34,0]],"rough":[[0,.45],[.1,.25],[.2,.6],[.28,.8]],"twin":[[.13,0],[.22,.45]],"mouth":[[0,"uh"],[.17,"uh"],[.28,"g"]]},
			{"seed":43,"len":.44,"size":1.2,"open":.66,"edge":2200.,"hz":[[0,235],[.05,300],[.14,275],[.26,195]],"amp":[[0,0],[.02,.8],[.06,1],[.15,.7],[.23,.2],[.27,0]],"air":[[0,.3],[.02,.4],[.1,.22],[.24,.3],[.42,0]],"rough":[[0,.35],[.15,.25],[.27,.6]],"twin":[[.1,0]],"mouth":[[0,"uh"],[.07,"oo"],[.19,"oo"],[.26,"f"]],"lip":[[.19,0],[.26,1],[.42,0]]},
			{"seed":44,"len":.64,"size":1.15,"open":.54,"edge":3800.,"hz":[[0,300],[.06,520],[.17,590],[.33,510],[.53,270]],"amp":[[0,0],[.03,.5],[.08,1],[.3,.95],[.43,.45],[.54,0]],"air":[[0,.05],[.03,.28],[.1,.12],[.38,.25],[.62,0]],"rough":[[0,.3],[.12,.45],[.24,.85],[.38,.5],[.53,.7]],"twin":[[.1,0],[.2,.4],[.35,.35],[.45,0]],"mouth":[[0,"h"],[.07,"ae"],[.3,"a"],[.52,"oo"]]}][n]
func track(k,t):
	# Smooth travel between the points of a track.
	if t<=k[0][0]: return float(k[0][1])
	for i in range(1,k.size()):
		if t<k[i][0]: return lerpf(k[i-1][1],k[i][1],smoothstep(0.,1.,(t-k[i-1][0])/(k[i][0]-k[i-1][0])))
	return float(k[-1][1])
func shape(k,t):
	if t<=k[0][0]: return MOUTH[k[0][1]]
	for i in range(1,k.size()):
		if t<k[i][0]:
			var u=smoothstep(0.,1.,(t-k[i-1][0])/(k[i][0]-k[i-1][0]))
			var out=[]
			for q in 5: out.append(lerpf(MOUTH[k[i-1][1]][q],MOUTH[k[i][1]][q],u))
			return out
	return MOUTH[k[-1][1]]
const TABLE=2048
const STEPS=[6,9,13,19,28,40,58,84,120]
func larynx(open):
	# One cycle of air pressure from the vocal folds (they open slowly and slam shut), kept as nine tables
	# with fewer and fewer harmonics, so a high voice never folds back into false tones.
	var pulse=PackedFloat32Array()
	pulse.resize(TABLE)
	for i in TABLE:
		var x=(i+.5)/TABLE/open
		pulse[i]=2.*x-3.*x*x if x<1. else 0.
	var out=[]
	var sum=PackedFloat32Array()
	sum.resize(TABLE+1)
	var h=1
	for top in STEPS:
		while h<=top:
			var c:=0.
			var s:=0.
			var w:float=TAU*h/TABLE
			for i in TABLE:
				c+=pulse[i]*cos(w*i)
				s+=pulse[i]*sin(w*i)
			c*=2./TABLE;s*=2./TABLE
			for i in TABLE+1: sum[i]+=c*cos(w*i)+s*sin(w*i)
			h+=1
		out.append(sum.duplicate())
	return out
func voice(v):
	var r=rnd(v.seed)
	var a=blank(v.len+.05)
	var tables=larynx(v.open)
	var ph:=0.
	var cycle:=0
	var jit:=0.;var jit_to:=0.
	var amp1:=1.;var amp_to:=1.
	var flutter3:=0.;var flutter:=0.;var flutter2:=0.
	var growl:=r.randf()*TAU
	var growl_hz:=70.
	var tilt:=0.;var high1:=0.;var high2:=0.;var buzz:=0.
	var air_lp:=0.;var air_hp:=0.
	var y1=PackedFloat64Array([0,0,0,0,0,0,0]);var y2=y1.duplicate()
	var ca=y1.duplicate();var cb=y1.duplicate();var cc=y1.duplicate()
	var wide=[105.,130.,190.,270.,330.,480.,650.]
	var hz:=200.;var amp:=0.;var amp_now:=0.;var air:=0.;var air_now:=0.;var rough:=0.;var twin:=0.;var lip:=0.
	var edge:=.3
	var table:PackedFloat32Array=tables[0]
	for i in a.size():
		if i%16==0:
			var t:float=i/float(HZ)
			hz=track(v.hz,t);amp=track(v.amp,t);air=track(v.air,t);rough=track(v.rough,t);twin=track(v.twin,t)
			if v.has("lip"): lip=track(v.lip,t)
			# Muscles are never steady: slow wander of pitch, plus a tremor.
			flutter+=.012*(r.randf_range(-1,1)-flutter)
			flutter3+=.03*(r.randf_range(-1,1)-flutter3)
			flutter2+=.05*(flutter-flutter2)
			growl_hz=clampf(growl_hz+r.randf_range(-3,3),45.,125.)
			hz*=1.+flutter2*.42+.006*sin(TAU*6.3*t+v.seed)
			var m=shape(v.mouth,t)
			for q in 7:
				var f:float=(m[q] if q<5 else [5450.,6700.][q-5])*v.size
				# A high voice opens the jaw until the first resonance is above the pitch.
				if q==0: f=maxf(f,hz*1.06)
				if q==1: f=maxf(f,hz*1.5)
				f=minf(f,9500.)
				var b:float=wide[q]*(1.+.35*air)*(1.+hz/2200.)
				cc[q]=-exp(-TAU*b/HZ)
				cb[q]=2.*exp(-PI*b/HZ)*cos(TAU*f/HZ)
				ca[q]=1.-cb[q]-cc[q]
			# A quiet voice is also a dull one.
			edge=1.-exp(-TAU*v.edge*(.35+.65*amp)/HZ)
			var most:float=15500./hz
			var k:=0
			while k<8 and STEPS[k+1]<=most: k+=1
			table=tables[k]
		amp_now+=.01*(amp-amp_now)
		air_now+=.01*(air-air_now)
		jit+=.12*(jit_to-jit)
		amp1+=.12*(amp_to-amp1)
		growl+=TAU*growl_hz/HZ
		ph+=hz*(1.+jit)/HZ
		if ph>=1.:
			ph-=1.
			cycle+=1
			var side:=1. if cycle%2 else -1.
			jit_to=r.randfn(0.,1.)*(.007+.05*rough)+side*twin*.045
			amp_to=clampf(1.+r.randfn(0.,1.)*(.035+.2*rough)+side*twin*.75,.12,1.9)
		var x:float=ph*TABLE
		var j:=int(x)
		var g:float=lerpf(table[j],table[j+1],x-j)
		g*=amp1*(1.+flutter3*3.)*(1.-.55*rough*(.5+.5*sin(growl)))
		tilt+=edge*(g*amp_now-tilt)
		# Real voices keep a little life above 5 kHz, which these resonances alone would lose: pass it round them.
		high1+=.47*(tilt-high1)
		high2+=.47*(tilt-high1-high2)
		buzz=tilt-high1-high2
		# Breath rushes out while the folds are apart.
		var w:float=r.randf_range(-1,1)
		air_lp+=.5*(w-air_lp)
		air_hp+=.06*(air_lp-air_hp)
		var y:float=tilt+(air_lp-air_hp)*(air_now*.30+rough*amp_now*.2)*(.45+.55*sin(PI*minf(1.,ph/v.open))*minf(1.,amp_now*3.)+.3*(1.-minf(1.,amp_now*3.)))
		for q in 7:
			var o:float=ca[q]*y+cb[q]*y1[q]+cc[q]*y2[q]
			y2[q]=y1[q];y1[q]=o
			y=o
		# Teeth on lip for the end of "oof": very quiet.
		a[i]=y+(air_lp-air_hp)*lip*.03+buzz*1.3
	# A shouting throat narrows just above the larynx, which gathers the 3 kHz region into a ring that carries.
	var carry=bq(a.duplicate(),"band",3150.*v.size,.75)
	for i in a.size(): a[i]+=carry[i]*(3.4 if v.edge>5000. else 1.9)
	a=bq(bq(a,"hi",90.),"lo",11000.)
	return a
