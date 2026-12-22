extends "res://../make_audio.gd"
# Second version of the looping sounds: no hiss in the background, engines made of clean tones.
# tone0 car, tone1 helicopter, tone2 plane, tone3 air rushing past at speed.
func _initialize():
	var jobs=[]
	for f in [birds,crickets,rain,wind,car,rotor,propeller,rush]:
		var t=Thread.new()
		t.start(f)
		jobs.append(t)
	for t in jobs: t.wait_to_finish()
	quit()
func soft(seconds,cut,seed1,poles=3):
	# Noise filtered several times, so only the low, soft part is left. End blends into start.
	var r=rnd(seed1)
	var a=blank(seconds+1.)
	var lp=[0.,0.,0.,0.]
	for i in a.size():
		var x=r.randf_range(-1,1)
		for p in poles:
			lp[p]+=cut*(x-lp[p])
			x=lp[p]
		a[i]=x
	var out=blank(seconds)
	var peak=.0001
	for i in out.size():
		var w=clampf(i/float(RATE),0,1)
		out[i]=a[i]*sqrt(w)+(a[out.size()+i]*sqrt(1.-w) if i<RATE else 0.)
		peak=maxf(peak,absf(out[i]))
	for i in out.size(): out[i]/=peak
	return out
func birds():
	# Only the birds. Silence between them.
	var a=blank(22.)
	var r=rnd(77)
	for n in 19:
		var base=r.randf_range(2100,3700)
		var at=r.randf()*22.
		var kind=r.randi()%3
		var loud=r.randf_range(.03,.14)
		for k in r.randi_range(2,6):
			var len1=r.randf_range(.06,.14)
			var s=blank(len1)
			var ph=0.
			for i in s.size():
				var t=i/float(s.size())
				ph+=TAU*base*(1.+(.22*sin(t*PI) if kind==0 else (.3*(1.-t) if kind==1 else .06*sin(t*40.))))/RATE
				s[i]=sin(ph)*pow(sin(t*PI),1.5)*loud
			add(a,at+k*(len1+r.randf_range(.04,.09)),s)
			# A faint answer from further away.
			for i in s.size(): s[i]*=.16
			add(a,at+k*(len1+.06)+.21,s)
	save("amb_birds",a,.5)
func crickets():
	var a=blank(12.)
	var r=rnd(9)
	for n in 4:
		var f=r.randf_range(3300,4200)
		var gap=12./roundf(12./(.7+n*.17))
		var loud=r.randf_range(.02,.07)
		var at=r.randf()
		while at<12.:
			for k in 3:
				var s=blank(.034)
				for i in s.size(): s[i]=sin(TAU*f*i/RATE)*pow(sin(i*PI/s.size()),2.)*loud
				add(a,at+k*.05,s)
			at+=gap
	save("amb_night",a,.35)
func rain():
	# Soft wash with separate drops on top, instead of static.
	var a=soft(11.,.22,11,2)
	var low=soft(11.,.07,12)
	for i in a.size(): a[i]=a[i]*.16+low[i]*.34
	var r=rnd(13)
	for n in 1500:
		var s=blank(.02)
		var f=r.randf_range(500,2300)
		var loud=r.randf_range(.02,.13)
		for i in s.size(): s[i]=sin(TAU*f*i/RATE)*minf(1.,i/12.)*exp(-i/70.)*loud
		add(a,r.randf()*11.,s)
	save("amb_rain",a,.6)
func wind():
	var a=soft(14.,.03,21)
	for i in a.size(): a[i]*=.5+.3*sin(TAU*i/a.size())+.2*sin(TAU*3.*i/a.size()+1.)
	save("amb_wind",a,.5)
func rush():
	save("tone3",soft(6.,.05,61),.5)
func turning(seconds,first,parts,drift):
	# A turning machine: whole numbers of cycles, so the loop has no seam.
	var a=blank(seconds)
	var r=rnd(int(first*10))
	var phase=parts.map(func(_x): return r.randf()*TAU)
	for i in a.size():
		var t=i/float(a.size())
		var v=0.
		for p in parts.size():
			var cycles=roundf(first*parts[p][0]*seconds)
			v+=parts[p][1]*sin(TAU*cycles*t+phase[p]+drift*sin(TAU*2.*t+p))
		a[i]=v
	return a
func car():
	# V8: firing beat with its half and quarter beats, which give the burble.
	var a=turning(3.,54.,[[.25,.16],[.5,.42],[.75,.2],[1.,1.],[1.25,.13],[1.5,.36],[2.,.5],[2.5,.16],[3.,.22],[4.,.12],[5.,.06],[6.,.03]],.35)
	for i in a.size(): a[i]=tanh(a[i]*.62)
	save("tone0",a,.6)
func rotor():
	var a=turning(3.,82.,[[1.,.5],[2.,.3],[3.,.16],[4.,.09],[6.7,.05]],.2)
	var blow=soft(3.,.12,71)
	for i in a.size():
		var beat=pow(.5+.5*sin(TAU*36.*i/a.size()),4.)
		a[i]=a[i]*(.25+.6*beat)+blow[i]*beat*.45
	save("tone1",a,.6)
func propeller():
	var a=turning(3.,78.,[[.5,.3],[1.,1.],[1.5,.2],[2.,.6],[3.,.34],[4.,.18],[5.,.09],[6.,.05]],.25)
	for i in a.size(): a[i]=tanh(a[i]*.55)*(.9+.1*sin(TAU*12.*i/a.size()))
	save("tone2",a,.6)
