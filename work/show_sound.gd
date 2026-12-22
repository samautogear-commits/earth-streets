extends "res://../show_vic.gd"
# Records what the game plays and measures it. Parts: hear
# hiss = share of the loudness above 2 kHz; flat = 1 means pure static, 0 means a clear tone.
func stats(d,rate):
	var n=8192
	var power=PackedFloat64Array()
	power.resize(n/2)
	var rms=0.
	for x in d: rms+=x*x
	rms=sqrt(rms/maxf(1.,d.size()))
	var parts=4
	for part1 in parts:
		var at=int((d.size()-n)*float(part1)/parts)
		if at<0: return "too short"
		var re=PackedFloat64Array()
		var im=PackedFloat64Array()
		re.resize(n)
		im.resize(n)
		for i in n:
			var r=0
			for b in 13: if i&(1<<b): r|=1<<(12-b)
			re[r]=d[at+i]*(.5-.5*cos(TAU*i/n))
		var size=2
		while size<=n:
			var half=size/2
			for k in half:
				var c=cos(TAU*k/size)
				var s=-sin(TAU*k/size)
				var i=k
				while i<n:
					var j=i+half
					var tr=re[j]*c-im[j]*s
					var ti=re[j]*s+im[j]*c
					re[j]=re[i]-tr
					im[j]=im[i]-ti
					re[i]+=tr
					im[i]+=ti
					i+=size
			size*=2
		for i in n/2: power[i]+=re[i]*re[i]+im[i]*im[i]
	var all=0.
	var high=0.
	var logs=0.
	var count=0
	for i in range(3,n/2):
		var hz=i*rate/float(n)
		all+=power[i]
		if hz>2000: high+=power[i]
		if hz>200 and hz<8000:
			logs+=log(power[i]+1e-12)
			count+=1
	var mean=0.
	for i in range(3,n/2): if i*rate/float(n)>200 and i*rate/float(n)<8000: mean+=power[i]
	return "level %.1f dB  hiss %d%%  flat %.2f"%[linear_to_db(maxf(rms,1e-6)),int(100*high/maxf(all,1e-12)),exp(logs/count)/maxf(mean/count,1e-12)]
func file(path):
	var w=AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(path),{"compress/mode":0})
	var step=(2 if w.format==AudioStreamWAV.FORMAT_16_BITS else 1)*(2 if w.stereo else 1)
	if w.format>1: return "compressed"
	var d=PackedFloat32Array()
	for i in w.data.size()/step: d.append(w.data.decode_s16(i*step)/32768. if step%2==0 and w.format==1 else w.data.decode_s8(i*step)/128.)
	var seam=absf(d[0]-d[-1])
	return stats(d,w.mix_rate)+"  seam %.3f  %.1f s"%[seam,d.size()/float(w.mix_rate)]
var tap=AudioEffectCapture.new()
func hear(label,seconds=2.5):
	await until(1.5,func(): return false)
	tap.clear_buffer()
	var d=PackedFloat32Array()
	var end=Time.get_ticks_msec()+seconds*1000
	while Time.get_ticks_msec()<end:
		await process_frame
		for v in tap.get_buffer(tap.get_frames_available()): d.append((v.x+v.y)*.5)
	print("HEAR %-26s "%label,stats(d,AudioServer.get_mix_rate()))
func listen():
	for name in ["tone0","tone1","tone2","tone3","amb_birds","amb_wind","amb_night","amb_rain","sfx_train","radio0"]: print("FILE %-12s "%name,file("res://%s.wav"%name))
	tap.buffer_length=1.
	AudioServer.add_bus_effect(0,tap)
	town.db=0.
	town.muted=false
	town.ping()
	town.close()
	await hear("standing, fair, day")
	town.audio.stream_paused=true
	await hear("  without foot loop")
	town.breeze.stream_paused=true
	await hear("  without breeze")
	town.audio.stream_paused=false
	town.breeze.stream_paused=false
	town.hour=22.
	await hear("standing, night")
	town.hour=10.
	var v=board()
	await hear("undercover car, parked")
	town.breeze.stream_paused=true
	await hear("  without breeze")
	town.breeze.stream_paused=false
	town.test_key(KEY_W,true)
	await hear("undercover car, moving")
	town.test_key(KEY_W,false)
	town.speed=0
	town.ride=-1
	sky_now("Rain")
	await hear("rain")
