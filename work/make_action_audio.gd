extends SceneTree
# Builds the action sounds from scratch: guns, explosions, crashes, digging, footsteps, tyres and engines.
# Run: Godot --headless --path york --script ../make_action_audio.gd
const R=32000
var rng=RandomNumberGenerator.new()
func noise(n):
	var a=PackedFloat32Array()
	a.resize(n)
	for i in n: a[i]=rng.randf_range(-1.,1.)
	return a
func low(a,f):
	# Two gentle poles.
	var k=1.-exp(-TAU*f/R)
	var y=0.
	var z=0.
	var o=PackedFloat32Array()
	o.resize(a.size())
	for i in a.size():
		y+=(a[i]-y)*k
		z+=(y-z)*k
		o[i]=z
	return o
func high(a,f):
	var l=low(a,f)
	for i in a.size(): l[i]=a[i]-l[i]
	return l
func band(a,f,q):
	# A ringing resonance.
	var w=TAU*f/R
	var al=sin(w)/(2.*q)
	var b0=al/(1.+al)
	var a1=-2.*cos(w)/(1.+al)
	var a2=(1.-al)/(1.+al)
	var x1=0.;var x2=0.;var y1=0.;var y2=0.
	var o=PackedFloat32Array()
	o.resize(a.size())
	for i in a.size():
		var y=b0*(a[i]-x2)-a1*y1-a2*y2
		x2=x1;x1=a[i];y2=y1;y1=y
		o[i]=y
	return o
func fade(a,tau,attack=.0005,start=0.):
	var s=int(start*R)
	for i in a.size():
		var t=(i-s)/float(R)
		a[i]*=0. if t<0. else exp(-t/tau)*minf(1.,t/attack)
	return a
func mix(out,a,g,at=0.):
	var s=int(at*R)
	for i in mini(a.size(),out.size()-s): out[i+s]+=a[i]*g
func thump(n,f0,f1,tau,drop):
	var a=PackedFloat32Array()
	a.resize(n)
	var ph=0.
	for i in n:
		var t=i/float(R)
		ph+=TAU*(f1+(f0-f1)*exp(-t/drop))/R
		a[i]=sin(ph)*exp(-t/tau)*minf(1.,t/.001)
	return a
func echoes(out,g,list,cut):
	# The street answers: each return is duller and quieter.
	var src=low(out.duplicate(),cut)
	for e in list: mix(out,src,g*e[1],e[0])
func save(name1,a,peak=.92,drive=1.,loop=false):
	var m=.0001
	for v in a: m=maxf(m,absf(v))
	var b=PackedByteArray()
	b.resize(a.size()*2)
	var top=tanh(drive)
	for i in a.size():
		var v=tanh(a[i]/m*drive)/top*peak
		if not loop:
			v*=minf(1.,(a.size()-i)/600.)
		b.encode_s16(i*2,int(clampf(v,-1.,1.)*32767))
	var w=AudioStreamWAV.new()
	w.format=AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate=R
	w.data=b
	w.save_to_wav("res://%s.wav"%name1)
	print(name1," ",snappedf(a.size()/float(R),.01)," s")
func blank(t):
	var a=PackedFloat32Array()
	a.resize(int(t*R))
	return a
func gun(name1,o):
	var out=blank(o.long)
	var n=out.size()
	mix(out,fade(high(noise(n),2600.),o.crack),1.0)
	mix(out,fade(low(noise(n),o.tone),o.body),o.get("fat",3.2))
	mix(out,thump(n,o.boom,42.,o.body*1.5,.02),o.get("kick",1.5))
	echoes(out,.55,[[.071,.42],[.133,.33],[.214,.25],[.342,.17],[.51,.10]],1500.)
	mix(out,fade(low(noise(n),700.),o.long*.24,.03),o.get("tail",.55))
	# The action cycling just after the shot.
	if o.has("bolt"):
		var c=fade(band(noise(int(.09*R)),3100.,5.),.012)
		mix(out,c,.55,o.bolt)
		mix(out,c,.40,o.bolt+.045)
	save(name1,out,.95,o.get("drive",2.6))
func ring_hit(name1,t,list,grit,tone,drive=1.3):
	var out=blank(t)
	var n=out.size()
	mix(out,fade(low(noise(n),tone),grit),2.4)
	for r in list: mix(out,fade(band(noise(n),r[0],r[1]),r[2]),r[3])
	save(name1,out,.85,drive)
func crumble(out,count,span,f0,f1,g):
	for i in count:
		var c=fade(band(noise(int(.07*R)),rng.randf_range(f0,f1),rng.randf_range(2.,7.)),rng.randf_range(.006,.022))
		mix(out,c,g*rng.randf_range(.3,1.),pow(rng.randf(),1.6)*span)
func engine(name1,cyl,base,rough,growl,cut):
	# Exactly one second of a whole number of firing cycles, so it loops without a click.
	var n=R
	var a=PackedFloat32Array()
	a.resize(n)
	var hits=int(base)
	var level=[]
	for i in cyl: level.append(1.+rng.randf_range(-rough,rough))
	for i in n:
		var ph=float(i)*hits/n
		var k=int(ph)%hits
		var t=(ph-int(ph))
		var g=level[k%cyl]
		a[i]=g*(exp(-t*7.)*sin(t*TAU*1.5)+growl*exp(-t*3.)*sin(t*TAU*4.+k%3))
	var air=noise(n)
	for i in n: air[i]*=.18*(.5+.5*cos(TAU*float(i)*hits/n))
	# Run the filter twice round so its state matches at the seam.
	var twice=a.duplicate()
	for i in n: twice[i]+=air[i]
	twice.append_array(twice.duplicate())
	twice=low(twice,cut)
	save(name1,twice.slice(n,n*2),.8,1.7,true)
func _init():
	rng.seed=2029
	var pick=OS.get_cmdline_user_args()
	gun("snd_gun0",{"long":1.1,"crack":.010,"body":.045,"tone":2400.,"boom":210.,"bolt":.055})
	gun("snd_gun1",{"long":1.4,"crack":.013,"body":.060,"tone":2100.,"boom":170.,"bolt":.060,"tail":.7})
	gun("snd_gun2",{"long":1.7,"crack":.018,"body":.120,"tone":1300.,"boom":120.,"fat":4.2,"kick":2.4,"tail":.9})
	gun("snd_gun3",{"long":.9,"crack":.009,"body":.036,"tone":2700.,"boom":230.,"bolt":.040,"tail":.4})
	gun("snd_gun4",{"long":1.9,"crack":.016,"body":.085,"tone":1800.,"boom":140.,"kick":2.,"tail":.95})
	gun("snd_gun5",{"long":1.5,"crack":.014,"body":.080,"tone":1700.,"boom":150.,"kick":2.1,"tail":.7})
	gun("snd_gun6",{"long":1.3,"crack":.012,"body":.055,"tone":2200.,"boom":180.,"bolt":.05,"tail":.6})
	gun("snd_gun7",{"long":1.5,"crack":.014,"body":.080,"tone":1600.,"boom":125.,"kick":2.2,"bolt":.05,"tail":.8})
	gun("snd_gun8",{"long":.9,"crack":.009,"body":.034,"tone":2900.,"boom":240.,"bolt":.045,"tail":.35})
	gun("snd_gun9",{"long":2.4,"crack":.020,"body":.120,"tone":1500.,"boom":110.,"kick":2.8,"tail":1.2})
	gun("snd_cannon",{"long":3.2,"crack":.030,"body":.260,"tone":800.,"boom":85.,"fat":5.,"kick":4.,"tail":1.6,"drive":3.4})
	for i in 3:
		var out=blank(3.4)
		var n=out.size()
		mix(out,fade(noise(n),.018),1.2)
		mix(out,fade(low(noise(n),420.-i*70.),.34),8.)
		mix(out,thump(n,95.-i*8.,26.,.50,.06),3.6)
		mix(out,fade(low(noise(n),170.),1.05,.05),9.)
		crumble(out,60,2.3,500.,3200.,.55)
		echoes(out,.4,[[.16,.5],[.33,.4],[.61,.25]],600.)
		save("snd_blast%d"%i,out,.97,3.2)
	for i in 3:
		var out=blank(1.5)
		var n=out.size()
		mix(out,fade(low(noise(n),900.),.07),4.)
		mix(out,thump(n,130.,48.,.12,.03),1.8)
		for r in [[310.+i*60,9.,.20,2.],[740.+i*90,11.,.16,1.5],[1430.,14.,.12,1.1],[2650.,16.,.08,.8]]: mix(out,fade(band(noise(n),r[0],r[1]),r[2]),r[3])
		crumble(out,34,.8,1800.,6500.,.7)
		save("snd_crash%d"%i,out,.95,2.4)
	var glass=blank(1.3)
	mix(glass,fade(high(noise(glass.size()),3500.),.03),1.)
	for i in 70: mix(glass,fade(band(noise(int(.16*R)),rng.randf_range(3200.,9800.),40.),rng.randf_range(.012,.05)),rng.randf_range(.6,2.4),pow(rng.randf(),2.)*.9)
	save("snd_glass",glass,.8,1.2)
	ring_hit("snd_dig_stone0",.35,[[1900.,9.,.022,3.],[3300.,12.,.014,2.]],.018,1800.)
	ring_hit("snd_dig_stone1",.35,[[1600.,9.,.025,3.],[2900.,12.,.016,2.]],.020,1600.)
	ring_hit("snd_dig_dirt0",.32,[[260.,2.,.035,2.]],.045,650.)
	ring_hit("snd_dig_dirt1",.32,[[210.,2.,.040,2.]],.050,560.)
	ring_hit("snd_dig_wood0",.35,[[420.,7.,.045,4.],[910.,8.,.030,2.5]],.015,1200.)
	ring_hit("snd_dig_wood1",.35,[[370.,7.,.050,4.],[820.,8.,.034,2.5]],.016,1100.)
	ring_hit("snd_dig_metal0",.8,[[830.,40.,.16,6.],[2140.,50.,.12,5.],[3870.,60.,.08,4.]],.008,3000.)
	ring_hit("snd_dig_metal1",.8,[[760.,40.,.17,6.],[1980.,50.,.12,5.],[3560.,60.,.08,4.]],.008,3000.)
	for i in 3:
		var out=blank(.8)
		mix(out,fade(low(noise(out.size()),1100.-i*150),.05),2.5)
		crumble(out,26,.5,600.,3400.,1.1)
		save("snd_break%d"%i,out,.85,1.6)
	for i in 2:
		var out=blank(.16)
		mix(out,fade(band(noise(out.size()),900.-i*120,3.),.012),3.)
		mix(out,thump(out.size(),190.,120.,.03,.02),.7)
		save("snd_place%d"%i,out,.8,1.2)
	for i in 4:
		var hard=blank(.22)
		mix(hard,fade(low(noise(hard.size()),1500.+i*200),.016),2.)
		mix(hard,fade(high(noise(hard.size()),2500.),.010),.25,.035)
		mix(hard,thump(hard.size(),130.,75.,.022,.02),.7)
		save("snd_step_hard%d"%i,hard,.6,1.1)
		var soft=blank(.26)
		mix(soft,fade(band(noise(soft.size()),1500.+i*230,.8),.055,.012),1.)
		mix(soft,fade(low(noise(soft.size()),300.),.03),1.4)
		save("snd_step_grass%d"%i,soft,.5,1.)
	# Hit marker: two very short dry ticks; a kill rings a little longer and lower.
	var tick=blank(.09)
	mix(tick,thump(tick.size(),2100.,1700.,.010,.01),1.)
	mix(tick,fade(high(noise(tick.size()),4000.),.003),.6)
	save("snd_hit",tick,.7)
	var kill=blank(.24)
	mix(kill,thump(kill.size(),1300.,880.,.045,.02),1.)
	mix(kill,thump(kill.size(),1950.,1320.,.040,.02),.6,.055)
	save("snd_kill",kill,.75)
	var clip=blank(.95)
	for row in [[0.,1500.,.7],[.06,2600.,.5],[.44,1100.,1.],[.50,2300.,.7],[.74,1900.,.9],[.80,3100.,.8]]: mix(clip,fade(band(noise(int(.1*R)),row[1],6.),.014),row[2],row[0])
	save("snd_reload",clip,.75,1.4)
	var dry=blank(.1)
	mix(dry,fade(band(noise(dry.size()),2700.,7.),.007),1.)
	save("snd_dry",dry,.5)
	# Tyre squeal and rolling, both seamless: made longer than needed, then the end is folded over the start.
	for row in [["snd_skid",[[880.,26.,1.],[1240.,30.,.8],[1730.,34.,.45]],.10],["snd_roll",[[240.,1.2,1.],[620.,1.,.35]],.0],["snd_fire",[[180.,.8,1.],[900.,.7,.35]],.0],["snd_flight",[[330.,1.,1.],[900.,.8,.35]],.0]]:
		var n=R*2
		var over=R/2
		var src=noise(n+over)
		var a=PackedFloat32Array()
		a.resize(n+over)
		for r in row[1]:
			var q=band(src,r[0],r[1])
			for i in a.size(): a[i]+=q[i]*r[2]*(1.+row[2]*sin(i*.0021)*sin(i*.0007))
		if row[0]=="snd_fire":
			for i in 90: mix(a,fade(band(noise(int(.03*R)),rng.randf_range(1200.,4500.),3.),.004),rng.randf_range(.5,2.),rng.randf()*2.3)
		for i in over:
			var k=i/float(over)
			a[i]=a[i]*sqrt(k)+a[n+i]*sqrt(1.-k)
		save(row[0],a.slice(0,n),.7,1.1,true)
	# name, cylinders, firings a second at rest, unevenness, growl, brightness
	engine("snd_eng_four",4,40.,.10,.35,1500.)
	engine("snd_eng_six",6,48.,.08,.45,1700.)
	engine("snd_eng_eight",8,48.,.30,.80,1250.)
	engine("snd_eng_ten",10,80.,.06,.60,3200.)
	engine("snd_eng_bike",2,44.,.22,.70,2600.)
	engine("snd_eng_dirt",1,34.,.05,1.1,3400.)
	engine("snd_eng_diesel",6,30.,.24,1.0,900.)
	engine("snd_eng_tank",12,36.,.34,1.2,700.)
	var hum=blank(1.)
	for i in hum.size():
		var t=i/float(R)
		hum[i]=sin(TAU*220.*t)*.5+sin(TAU*441.*t)*.3+sin(TAU*1320.*t)*.16+sin(TAU*1985.*t)*.10
	save("snd_eng_electric",hum,.35,1.,true)
	quit()
