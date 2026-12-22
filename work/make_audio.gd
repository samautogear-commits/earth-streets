extends SceneTree
# Makes every new sound and the four radio stations from scratch, so nothing is borrowed from a recording.
# Each sound is written by its own thread.
const RATE=22050
func _initialize():
	var jobs=[]
	for f in [birds,crickets,rain,thunder,horn,train,coin,wind,radio.bind(0),radio.bind(1),radio.bind(2),radio.bind(3)]:
		var t=Thread.new()
		t.start(f)
		jobs.append(t)
	for t in jobs: t.wait_to_finish()
	quit()
func save(name,a,top=.8):
	var peak=.0001
	for x in a: peak=maxf(peak,absf(x))
	var b=PackedByteArray()
	b.resize(a.size()*2)
	for i in a.size(): b.encode_s16(i*2,int(a[i]/peak*top*32000))
	var w=AudioStreamWAV.new()
	w.format=AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate=RATE
	w.data=b
	w.save_to_wav(ProjectSettings.globalize_path("res://%s.wav"%name))
	print(name," ",snappedf(a.size()/float(RATE),.1)," s")
func blank(seconds):
	var a=PackedFloat32Array()
	a.resize(int(seconds*RATE))
	return a
func rnd(n):
	var r=RandomNumberGenerator.new()
	r.seed=n
	return r
func add(a,at,sample):
	# Sounds that run past the end wrap to the start, so loops have no seam.
	var i=int(at*RATE)
	for k in sample.size():
		var j=(i+k)%a.size()
		a[j]+=sample[k]
func noise_loop(seconds,cut,seed1):
	# Filtered noise whose end is blended into its start.
	var r=rnd(seed1)
	var a=blank(seconds+1.)
	var lp=0.
	for i in a.size():
		lp+=cut*(r.randf_range(-1,1)-lp)
		a[i]=lp
	var out=blank(seconds)
	for i in out.size():
		var w=clampf(i/float(RATE),0,1)
		out[i]=a[i]*sqrt(w)+(a[out.size()+i]*sqrt(1.-w) if i<RATE else 0.)
	return out
func birds():
	var a=noise_loop(14.,.02,3)
	for i in a.size(): a[i]*=.25
	var r=rnd(77)
	for n in 26:
		var base=r.randf_range(2300,4300)
		var at=r.randf()*14.
		var kind=r.randi()%3
		var loud=r.randf_range(.04,.17)
		for k in r.randi_range(2,7):
			var len1=r.randf_range(.05,.13)
			var s=blank(len1)
			var ph=0.
			for i in s.size():
				var t=i/float(s.size())
				var f=base*(1.+(.22*sin(t*PI) if kind==0 else (.3*(1.-t) if kind==1 else .1*sin(t*60.))))
				ph+=TAU*f/RATE
				s[i]=sin(ph)*sin(t*PI)*loud
			add(a,at+k*(len1+r.randf_range(.03,.07)),s)
	save("amb_birds",a,.6)
func crickets():
	var a=noise_loop(12.,.012,5)
	for i in a.size(): a[i]*=.35
	var r=rnd(9)
	for n in 5:
		var f=r.randf_range(3900,4900)
		var gap=.5+n*.1
		gap=12./roundf(12./gap)
		var loud=r.randf_range(.03,.09)
		var at=r.randf()
		while at<12.:
			for k in 3:
				var s=blank(.03)
				for i in s.size(): s[i]=sin(TAU*f*i/RATE)*sin(i*PI/s.size())*loud
				add(a,at+k*.045,s)
			at+=gap
	save("amb_night",a,.5)
func rain():
	var a=noise_loop(9.,.55,11)
	var low=noise_loop(9.,.06,12)
	var r=rnd(13)
	for i in a.size(): a[i]=a[i]*.22+low[i]*.8
	for n in 900:
		var s=blank(.012)
		var f=r.randf_range(900,3800)
		var loud=r.randf_range(.03,.16)
		for i in s.size(): s[i]=sin(TAU*f*i/RATE)*exp(-i/40.)*loud
		add(a,r.randf()*9.,s)
	save("amb_rain",a,.7)
func wind():
	var a=noise_loop(10.,.035,21)
	for i in a.size(): a[i]*=.55+.45*sin(TAU*i/a.size())*sin(TAU*2.*i/a.size())
	save("amb_wind",a,.6)
func thunder():
	var a=blank(5.5)
	var r=rnd(31)
	var lp=0.
	var lp2=0.
	for i in a.size():
		var t=i/float(RATE)
		var n=r.randf_range(-1,1)
		lp+=.05*(n-lp)
		lp2+=.012*(n-lp2)
		var roll=exp(-t*.75)*(.55+.45*sin(t*9.+sin(t*4.)*3.))
		a[i]=tanh((n*.5*exp(-t*16.)+lp*2.6*exp(-t*2.2)+lp2*9.*roll))*minf(1.,(a.size()-i)/8000.)
	save("sfx_thunder",a,.95)
func horn():
	var a=blank(.62)
	for i in a.size():
		var t=i/float(RATE)
		var v=0.
		for f in [392.,494.]:
			for h in 6: v+=sin(TAU*f*(h+1)*t)/(h+1.4)
		a[i]=tanh(v*.9)*minf(1.,t*90.)*minf(1.,(.62-t)*22.)
	save("sfx_horn",a,.7)
func train():
	# Wheels over rail joints, then the two-tone horn as a separate sound.
	var a=noise_loop(4.8,.09,41)
	for i in a.size(): a[i]*=.8
	var r=rnd(43)
	for n in 8:
		for k in 2:
			var s=blank(.12)
			for i in s.size(): s[i]=(sin(TAU*92.*i/RATE)+r.randf_range(-.5,.5))*exp(-i/420.)*.55
			add(a,n*.6+k*.16,s)
	save("sfx_train",a,.7)
	a=blank(2.1)
	for i in a.size():
		var t=i/float(RATE)
		var v=0.
		for f in [311.,370.,466.]:
			for h in 5: v+=sin(TAU*f*(h+1)*t+sin(TAU*5.*t)*.05)/(h+1.6)
		a[i]=tanh(v*.8)*minf(1.,t*12.)*minf(1.,(2.1-t)*5.)
	save("sfx_trainhorn",a,.7)
func coin():
	var a=blank(.7)
	for q in [[0.,988.],[.08,1319.],[.16,1976.]]:
		var s=blank(.5)
		for i in s.size(): s[i]=(sin(TAU*q[1]*i/RATE)+.3*sin(TAU*q[1]*2.01*i/RATE))*exp(-i/2600.)
		add(a,q[0],s.slice(0,int((.7-q[0])*RATE)-1) if q[0]+.5>.7 else s)
	save("sfx_coin",a,.5)
func midi(n): return 440.*pow(2.,(n-69)/12.)
func tone(freq,len1,kind,loud,r):
	var s=blank(len1)
	var n=s.size()
	var lp=0.
	for i in n:
		var t=i/float(RATE)
		var p=fposmod(freq*t,1.)
		var x=0.
		match kind:
			"pad":
				x=(fposmod(freq*t,1.)+fposmod(freq*1.006*t,1.)+fposmod(freq*.995*t,1.))*.66-1.
				lp+=.06*(x-lp)
				x=lp*minf(1.,t*3.)*minf(1.,(len1-t)*3.)
			"bass":
				x=sin(TAU*p)+.35*sin(TAU*p*2.)
				x*=exp(-t*2.2)*minf(1.,t*200.)
			"keys":
				x=(sin(TAU*p+1.6*exp(-t*7.)*sin(TAU*p*2.))+.25*sin(TAU*p*4.)*exp(-t*9.))*exp(-t*2.6)*minf(1.,t*300.)
			"lead":
				x=(1. if p<.5 else -1.)*.5+(p*2.-1.)*.4
				lp+=.16*(x-lp)
				x=lp*minf(1.,t*60.)*exp(-t*1.4)
			"pluck":
				x=(p*2.-1.)
				lp+=(.05+.5*exp(-t*14.))*(x-lp)
				x=lp*exp(-t*4.)*minf(1.,t*400.)
		s[i]=x*loud*minf(1.,(n-i)/200.)
	return s
func drum(kind,loud,r):
	var s=blank({"kick":.28,"snare":.2,"hat":.05,"brush":.12}[kind])
	var last=0.
	for i in s.size():
		var t=i/float(RATE)
		var n=r.randf_range(-1,1)
		match kind:
			"kick": s[i]=sin(TAU*(48.*t+9.*(1.-exp(-t*28.))))*exp(-t*13.)
			"snare": s[i]=(n*.8+sin(TAU*190.*t)*.5)*exp(-t*20.)
			"hat": s[i]=(n-last)*.6*exp(-t*80.)
			"brush": s[i]=(n-last*.6)*.4*exp(-t*26.)
		last=n
		s[i]*=loud
	return s
func radio(station):
	var r=rnd(900+station*17)
	var bpm=[82.,118.,72.,132.][station]
	var beat=60./bpm
	var bars=16
	var a=blank(beat*4*bars)
	# Chord roots and shapes, two eight-bar halves.
	var songs=[[[57,"m7"],[62,"m7"],[55,"7"],[60,"M7"],[53,"M7"],[59,"m7b5"],[52,"7"],[57,"m7"]],[[57,"m"],[53,"M"],[60,"M"],[55,"M"],[57,"m"],[53,"M"],[50,"m"],[52,"M"]],[[60,"M7"],[57,"m7"],[53,"M7"],[55,"7"],[64,"m7"],[57,"m7"],[50,"m7"],[55,"7"]],[[52,"m"],[52,"m"],[48,"M"],[50,"M"],[52,"m"],[55,"M"],[48,"M"],[47,"M"]]]
	var shapes={"m7":[0,3,7,10],"7":[0,4,7,10],"M7":[0,4,7,11],"m7b5":[0,3,6,10],"m":[0,3,7,12],"M":[0,4,7,12]}
	var last=2
	for bar in bars:
		var ch=songs[station][bar%8]
		var notes=shapes[ch[1]].map(func(x): return ch[0]+x)
		var at=bar*4*beat
		var full=bar>=2
		match station:
			0,2:
				# Lo-fi evening / soft jazz.
				for n in notes: add(a,at+(.0 if station==0 else r.randf()*.02),tone(midi(n),beat*3.6,"keys",.12,r))
				if station==2: for n in notes.slice(1): add(a,at+beat*2.5,tone(midi(n),beat*1.4,"keys",.07,r))
				for q in [0.,1.5,2.5] if station==0 else [0.,1.,2.,3.]: add(a,at+q*beat,tone(midi(ch[0]-24+(shapes[ch[1]][int(q)%4] if station==2 else 0)),beat*1.1,"bass",.26,r))
				if full:
					for q in 8: add(a,at+(q*.5+(.09 if q%2 else 0.))*beat,drum("brush" if station==2 else "hat",.10,r))
					for q in [0.,2.25] if station==0 else [0.]: add(a,at+q*beat,drum("kick",.42 if station==0 else .2,r))
					for q in [1.,3.]: add(a,at+q*beat,drum("snare" if station==0 else "brush",.2,r))
				if bar%4!=0:
					var q=0.
					while q<3.6:
						last=clampi(last+r.randi_range(-2,2),0,7)
						if r.randf()<.6: add(a,at+q*beat,tone(midi(notes[last%4]+12*(1+int(last/4))),beat*1.2,"keys",.13,r))
						q+=[.5,.75,1.][r.randi()%3]
			1,3:
				# Neon drive / fast night.
				for n in notes: add(a,at,tone(midi(n),beat*4.,"pad",.13,r))
				for q in 8: add(a,at+q*.5*beat,tone(midi(ch[0]-24+(12 if q%2 and station==1 else 0)),beat*.45,"bass" if station==1 else "pluck",.3,r))
				if full:
					for q in 4: add(a,at+q*beat,drum("kick",.5,r))
					for q in [1.,3.]: add(a,at+q*beat,drum("snare",.3,r))
					for q in 8: add(a,at+q*.5*beat,drum("hat",.12 if q%2 else .06,r))
				for q in 16:
					if bar>=4 or station==3: add(a,at+q*.25*beat,tone(midi(notes[(q*(3 if station==1 else 5))%4]+12),beat*.3,"pluck",.09,r))
				if bar>=8 and bar%2==0:
					for q in [0.,1.5,3.]:
						last=(last+r.randi_range(1,3))%4
						add(a,at+q*beat,tone(midi(notes[last]+12),beat*1.8,"lead",.10,r))
	if station==0:
		var hiss=noise_loop(a.size()/float(RATE)-.01,.5,51)
		for i in hiss.size(): a[i]+=hiss[i]*.012
	for i in a.size(): a[i]=tanh(a[i]*1.3)
	save("radio%d"%station,a,.75)
