extends SceneTree
# Measures every sfx_ped_*.wav and draws a sheet per group (wave on top, spectrogram under it) to work/gs_<group>.png.
# Run: Godot_console --headless --path york --script ../probe_gore_audio.gd
const LENGTH={"hit":[.2,.9],"crunch":[.2,.9],"splat":[.2,.9],"fall":[.2,.9],"bullet":[.18,.9],"squish":[.2,.9],"tear":[.2,.9],"drip":[.15,.9],"scream_m":[.7,1.6],"scream_f":[.7,1.6],"pain_m":[.25,.62],"pain_f":[.25,.62]}
const COUNT={"hit":4,"crunch":3,"splat":4,"fall":4,"bullet":3,"squish":3,"tear":2,"drip":2,"scream_m":4,"scream_f":4,"pain_m":4,"pain_f":4}
# Highest steady pitch and lowest pitch allowed for each kind of voice.
const PITCH={"scream_m":[250.,680.],"scream_f":[450.,1250.],"pain_m":[95.,360.],"pain_f":[170.,640.]}
const N=1024
var out={}
var lock=Mutex.new()
func _initialize():
	var jobs=[]
	for g in COUNT:
		for n in COUNT[g]:
			var t=Thread.new();t.start(measure.bind(g,n));jobs.append(t)
	for t in jobs: t.wait_to_finish()
	var bad=0
	var bytes=0
	for g in COUNT:
		var loud=[]
		for n in COUNT[g]:
			var o=out[g+str(n)]
			print(o.text);bad+=o.bad;loud.append(o.rms);bytes+=o.bytes
		var gap=loud.max()-loud.min()
		if gap>2.: bad+=1
		print("   %s spread of loudness %.1f dB %s"%[g,gap,"PASS" if gap<=2. else "FAIL"])
		sheet(g)
	print("TOTAL %.2f MB, %d failures"%[bytes/1048576.,bad])
	quit()
func db(x): return 20.*log(maxf(x,1e-7))/log(10.)
func measure(g,n):
	var path=ProjectSettings.globalize_path("res://sfx_ped_%s%d.wav"%[g,n])
	var w=AudioStreamWAV.load_from_file(path)
	var a=PackedFloat32Array()
	var hz=w.mix_rate
	a.resize(w.data.size()/2)
	var peak=0.;var sum=0.;var sq=0.;var clip=0
	for i in a.size():
		var s=w.data.decode_s16(i*2)
		a[i]=s/32768.
		if absi(s)>=32766: clip+=1
		peak=maxf(peak,absf(a[i]));sum+=a[i];sq+=a[i]*a[i]
	var bad=[]
	var len1=a.size()/float(hz)
	if w.stereo or w.format!=AudioStreamWAV.FORMAT_16_BITS or w.loop_mode: bad.append("format")
	if len1<LENGTH[g][0] or len1>LENGTH[g][1]: bad.append("length")
	if clip: bad.append("clipping")
	var want=-9. if g=="drip" else (-5.7 if "_" in g else -3.)
	if absf(db(peak)-want)>1.6: bad.append("peak")
	var dc=sum/a.size()
	if absf(dc)>.002: bad.append("dc")
	# Ends: first and last samples near nothing, and the last 10 ms silent.
	var head=0.;var tail=0.;var late=0.
	for i in 8: head=maxf(head,absf(a[i]))
	for i in int(.010*hz): tail=maxf(tail,absf(a[-1-i]))
	for i in range(int(.010*hz),int(.05*hz)): late=maxf(late,absf(a[-1-i]))
	if db(head)>-45.: bad.append("start click")
	if db(tail)>-80.: bad.append("tail")
	if db(late)-db(peak)>-24.: bad.append("cut end")
	# Loudness of the sounding part, bass counted less (20 ms steps).
	var hp=0.;var lx=0.;var e=[];var acc=0.
	var k=exp(-TAU*150./hz);var win=int(.02*hz)
	for i in a.size():
		hp=k*(hp+a[i]-lx);lx=a[i];acc+=hp*hp
		if i%win==win-1: e.append(acc/win);acc=0.
	var top=e.max();var c=0;var s2=0.
	for x in e: if x>top*.01: s2+=x;c+=1
	var rms=db(sqrt(s2/c))
	# Spectrum: average centre of gravity, and how flat it is (1 is pure hiss).
	var hop=128 if a.size()<30000 else 256
	var frames=[];var mean=PackedFloat64Array();mean.resize(N/2)
	var i=-N/2
	while i<a.size():
		var m=spectrum(a,i);frames.append(m)
		for q in N/2: mean[q]+=m[q]*m[q]
		i+=hop
	var up=0.;var dn=0.;var lg=0.;var ar=0.;var low=0.
	for q in range(1,N/2):
		var f=q*hz/float(N)
		up+=f*mean[q];dn+=mean[q]
		if f>1500. and f<10000.: lg+=log(mean[q]+1e-12);ar+=mean[q];c=q
		if f<250.: low+=mean[q]
	var cnt=int(8500./(hz/float(N)))
	var flat=exp(lg/cnt)/(ar/cnt)
	var text="%-10s %.2fs peak %5.1f rms %5.1f loud %5.1f dc %.4f centre %4.0f Hz below250 %2.0f%% flat %.2f"%[g+str(n),len1,db(peak),db(sqrt(sq/a.size())),rms,dc,up/dn,100.*low/dn,flat]
	if "_" in g: text+=voice(g,a,hz,bad)
	text+="  "+("PASS" if bad.is_empty() else "FAIL "+", ".join(bad))
	lock.lock()
	out[g+str(n)]={"text":text,"bad":bad.size(),"rms":rms,"a":a,"frames":frames,"hop":hop,"hz":hz,"bytes":a.size()*2+44}
	lock.unlock()
func spectrum(a,at):
	var re=PackedFloat64Array();var im=PackedFloat64Array()
	re.resize(N);im.resize(N)
	for i in N:
		var j=at+i
		if j>=0 and j<a.size(): re[i]=a[j]*(.5-.5*cos(TAU*i/N))
	fft(re,im)
	var m=PackedFloat64Array();m.resize(N/2)
	for i in N/2: m[i]=sqrt(re[i]*re[i]+im[i]*im[i])*4./N
	return m
func fft(re:PackedFloat64Array,im:PackedFloat64Array):
	var n:=re.size()
	var j:=0
	for i in range(1,n):
		var b:=n>>1
		while j&b: j^=b;b>>=1
		j|=b
		if i<j: var t:=re[i];re[i]=re[j];re[j]=t;t=im[i];im[i]=im[j];im[j]=t
	var s:=2
	while s<=n:
		for q in s/2:
			var c:=cos(TAU*q/s);var d:=-sin(TAU*q/s)
			for p in range(q,n,s):
				var o:=p+s/2
				var x:=re[o]*c-im[o]*d;var y:=re[o]*d+im[o]*c
				re[o]=re[p]-x;im[o]=im[p]-y;re[p]+=x;im[p]+=y
		s*=2
func voice(g,a,hz,bad):
	# Pitch and harmonics-to-noise by Boersma's method: the best repeat of a windowed frame, corrected for the window.
	var lo:float=PITCH[g][0]*.45;var hi:float=PITCH[g][1]*1.15
	var win:=int(3.2/lo*hz)
	var pitch=[];var hnr=[]
	var at=0
	var big=0.
	for x in a: big=maxf(big,absf(x))
	var bins=PackedFloat64Array();bins.resize(60)
	var hits=PackedFloat64Array();hits.resize(60)
	while at+win<a.size():
		var x:=PackedFloat64Array();x.resize(win)
		var p=0.
		for i in win: x[i]=a[at+i]*(.5-.5*cos(TAU*i/win));p+=a[at+i]*a[at+i]
		if sqrt(p/win)>big*.06:
			var r0:=0.
			for i in win: r0+=x[i]*x[i]
			var rs=PackedFloat64Array()
			var first:=int(hz/hi)
			var best:=0.
			for l in range(first,int(hz/lo)+2):
				var s:=0.
				for i in win-l: s+=x[i]*x[i+l]
				var u:=l/float(win)
				var ww:=(1.-u)*(2./3.+cos(TAU*u)/3.)+sin(TAU*u)/TAU
				rs.append(s/r0/ww)
				best=maxf(best,rs[-1])
			for l in range(1,rs.size()-1):
				if rs[l]>best*.93 and rs[l]>=rs[l-1] and rs[l]>=rs[l+1]:
					var h=clampf(rs[l],.01,.9999)
					if h>.45: pitch.append(hz/float(first+l));hnr.append(10.*log(h/(1.-h))/log(10.))
					break
		at+=int(.01*hz)
	if pitch.is_empty(): bad.append("no pitch");return " no pitch"
	var sorted=pitch.duplicate();sorted.sort()
	# A strong second harmonic sometimes reads as double pitch: leave those frames out.
	var half=sorted[sorted.size()/2]
	sorted=sorted.filter(func(q): return q<half*1.55)
	var top=sorted[int(sorted.size()*.95)]
	var bottom=sorted[int(sorted.size()*.05)]
	if top>PITCH[g][1] or top<PITCH[g][0]*1.05: bad.append("pitch")
	var mid=0.
	for q in hnr: mid+=q
	mid/=hnr.size()
	if mid<3. or mid>20.: bad.append("hnr")
	# Roughness: share of the loudness flutter (3 to 400 Hz) that lies between 30 and 150 Hz.
	var env=PackedFloat64Array();var im=PackedFloat64Array();env.resize(1024);im.resize(1024)
	var lp=0.;var lp2=0.;var step=int(hz/1000.);var used=mini(1024,a.size()/step)
	for i in used*step:
		lp+=.05*(absf(a[i])-lp);lp2+=.05*(lp-lp2)
		if i%step==0: env[i/step]=lp2
	fft(env,im)
	var r1=0.;var r2=0.
	for i in range(3,410):
		var m=sqrt(env[i]*env[i]+im[i]*im[i]);r2+=m
		if i>=31 and i<=154: r1+=m
	var rough=r1/r2*100.
	return " | pitch %d-%d Hz mean %d HNR %.1f dB rough %d%% resonances %s"%[bottom,top,sorted.reduce(func(x,y):return x+y)/sorted.size(),mid,rough,str(formants(a,hz))]
func formants(a,hz):
	# Linear prediction on the voice at about 11 kHz, averaged over the loud part. With pitch above about
	# 350 Hz this leans towards the nearest harmonic, so for screams treat it as a rough guide.
	var d=int(hz/11025.)
	var y=PackedFloat64Array()
	var s=[0.,0.,0.,0.]
	for i in a.size():
		var x:float=a[i]
		for q in 4: s[q]+=.52*(x-s[q]);x=s[q]
		if i%d==0: y.append(x)
	# Undo the droop of that simple filter and the slope of the voice.
	for i in range(y.size()-1,0,-1): y[i]-=.93*y[i-1]
	var r=PackedFloat64Array();var ord=12;r.resize(ord+1)
	var win=330
	var at=0
	while at+win<y.size()*.72:
		for l in ord+1:
			for i in win-l: r[l]+=y[at+i]*y[at+i+l]*(.5-.5*cos(TAU*i/win))*(.5-.5*cos(TAU*(i+l)/win))
		at+=win/2
	r[0]*=1.0001
	var c=PackedFloat64Array();c.resize(ord+1);c[0]=1.
	var e=r[0]
	for i in range(1,ord+1):
		var k=r[i]
		for j in range(1,i): k+=c[j]*r[i-j]
		k=-k/e
		var t=c.duplicate()
		for j in range(1,i): t[j]=c[j]+k*c[i-j]
		t[i]=k;c=t;e*=1.-k*k
	var g=[]
	for f in range(100,5400,20):
		var x=0.;var z=0.
		for j in ord+1: x+=c[j]*cos(TAU*f*j/11025.);z+=c[j]*sin(TAU*f*j/11025.)
		g.append(1./(x*x+z*z))
	var res=[]
	for i in range(1,g.size()-1): if g[i]>g[i-1] and g[i]>=g[i+1]: res.append(100+i*20)
	return res
func sheet(g):
	var n=COUNT[g]
	var W=1400/n;var H=560;var top=110
	var img=Image.create(W*n,H,false,Image.FORMAT_RGB8)
	var ink=Gradient.new()
	ink.offsets=PackedFloat32Array([0,.35,.65,.85,1]);ink.colors=PackedColorArray([Color.BLACK,Color(.2,.05,.4),Color(.8,.2,.3),Color(1,.65,.1),Color(1,1,.85)])
	# Voices to 8 kHz on an even scale; impacts from 40 Hz to 14 kHz by octaves.
	var even="_" in g
	for k in n:
		var o=out[g+str(k)]
		for x in W-6:
			var i0=int(o.a.size()*x/float(W-6));var i1=mini(o.a.size(),int(o.a.size()*(x+1)/float(W-6))+1)
			var lo=0.;var hi=0.
			for i in range(i0,i1): lo=minf(lo,o.a[i]);hi=maxf(hi,o.a[i])
			for y in range(int(55-hi*54),int(55-lo*54)+1): img.set_pixel(k*W+x,clampi(y,0,109),Color(.5,.85,1))
			var fr=o.frames[mini(o.frames.size()-1,int((i0+N/2.)/o.hop))]
			for y in H-top:
				var u=1.-y/float(H-top)
				var f=u*8000. if even else 40.*pow(350.,u)
				var b=f*N/o.hz
				var v=lerpf(fr[int(b)],fr[int(b)+1],b-int(b))
				img.set_pixel(k*W+x,top+y,ink.sample(clampf((db(v)+82.)/62.,0.,1.)))
		# Marks every 1 kHz, or at 100, 1000 and 10000 Hz; and every 0.1 s.
		for f in ([1000,2000,3000,4000,5000,6000,7000] if even else [100,1000,10000]):
			var u=f/8000. if even else log(f/40.)/log(350.)
			for x in 8: img.set_pixel(k*W+x,top+int((1.-u)*(H-top)),Color.WHITE)
		for q in range(1,20):
			var x=int(q*.1*o.hz/o.a.size()*(W-6))
			if x<W-6: for y in 5: img.set_pixel(k*W+x,top+y,Color.WHITE)
	img.save_png(ProjectSettings.globalize_path("res://").path_join("../gs_%s.png"%g))
