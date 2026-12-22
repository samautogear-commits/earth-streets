extends SceneTree
# Electronic police siren (two wails, then yelps; loops cleanly) and an air horn.
const RATE=22050
func save(name,data):
	var b=PackedByteArray()
	b.resize(data.size()*2)
	var peak=0.
	for x in data: peak=maxf(peak,absf(x))
	for i in data.size(): b.encode_s16(i*2,int(data[i]/peak*30000.))
	var w=AudioStreamWAV.new()
	w.format=AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate=RATE
	w.data=b
	print(name," ",w.save_to_wav("res://%s.wav"%name)," ",data.size()/float(RATE)," s")
func _initialize():
	var out=PackedFloat32Array()
	var turns=0.
	var a=0.
	var c=0.
	for part in [[4.6,2,.42],[.38,14,.5]]:
		for k in part[1]:
			var n=int(part[0]*RATE)
			for i in n:
				var t=i/float(n)
				var u=smoothstep(0.,1.,t/part[2]) if t<part[2] else 1.-smoothstep(0.,1.,(t-part[2])/(1.-part[2]))
				turns+=(620.*pow(1500./620.,u))/RATE
				var p=fmod(turns,1.)
				# A driven speaker horn: hard-edged tone, softened, with the lows missing
				var x=tanh(4.*sin(TAU*p))+.35*sin(TAU*p*2.)+.22*sin(TAU*p*3.)
				a+=(x-a)*.62
				c+=(a-c)*.06
				out.append(a-c)
	# The street answers a moment later.
	var d=int(.087*RATE)
	var e=int(.193*RATE)
	var wet=PackedFloat32Array()
	for i in out.size(): wet.append(out[i]+.26*out[posmod(i-d,out.size())]+.15*out[posmod(i-e,out.size())])
	save("sfx_siren",wet)
	var h=PackedFloat32Array()
	var n=int(1.15*RATE)
	for i in n:
		var t=i/float(RATE)
		var x=0.
		for f in [311.,370.,466.]:
			var p=fmod(t*f*(1.+.004*sin(t*38.)),1.)
			x+=tanh(3.5*sin(TAU*p)+1.2*sin(TAU*p*2.+.4))
		h.append(x*minf(1.,t*45.)*clampf((1.15-t)*7.,0.,1.))
	save("sfx_airhorn",h)
	quit()
