extends "res://../make_action_audio.gd"
# Splashing and wading, built from scratch like the other sounds.
func bubbles(out,count,span,f0,f1,g):
	for i in count:
		var f=rng.randf_range(f0,f1)
		var n=int(R*rng.randf_range(.02,.07))
		var a=PackedFloat32Array()
		a.resize(n)
		var ph=0.
		for j in n:
			var t=j/float(n)
			ph+=TAU*f*(1.+t*.55)/R
			a[j]=sin(ph)*sin(PI*t)*exp(-t*2.)
		mix(out,a,g*rng.randf_range(.3,1.),rng.randf()*span)
func _init():
	rng.seed=77
	for i in 3:
		var out=blank(1.5)
		mix(out,fade(low(high(noise(int(R*1.4)),500.),5200.),.22,.006),1.)
		mix(out,fade(low(noise(int(R*.8)),420.),.14,.004),2.6)
		mix(out,fade(high(noise(int(R*1.4)),2600.),.38,.05),.35)
		bubbles(out,34,.9,320.,1500.,.16)
		save("snd_splash%d"%i,out,.9,1.2)
	for i in 4:
		var out=blank(.62)
		mix(out,fade(low(high(noise(int(R*.6)),380.),2600.+i*300.),.10,.035),1.)
		mix(out,fade(low(noise(int(R*.4)),320.),.07,.02),1.5)
		bubbles(out,12,.34,420.,1300.,.20)
		save("snd_wade%d"%i,out,.8,1.1)
	quit()
