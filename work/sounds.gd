extends SceneTree
func _init():
	seed(111)
	for j in 14:
		var clip=AudioStreamWAV.new()
		clip.mix_rate=24000
		clip.format=AudioStreamWAV.FORMAT_16_BITS
		var data=PackedByteArray()
		var n=72000 if j<4 else 24000
		data.resize(n*2)
		var lp=0.0
		var bass=0.0
		for i in n:
			var t=i/24000.0
			var u=t*TAU
			var r=randf_range(-1,1)
			lp+=.153*(r-lp)
			bass+=.029*(r-bass)
			var a=0.0
			match j:
				0:
					var p=87*u+.16*sin(2*u)
					a=.36*sin(p)+.21*sin(2*p)+.16*sin(3*p)+.09*sin(p/3)+lp*.4
				1:
					var p=14*u+.09*sin(u)
					var beat=pow((1+cos(p))*.5,5)
					a=(.25+beat*.66)*(.54*sin(p*6)+.29*sin(p*13)+1.36*lp)+.054*sin(u*788+.7*sin(3*u))+.16*sin(u*112)
				2: a=.32*sin(119*u+sin(u*3))+.2*sin(u*238)+.08*sin(483*u)+.79*lp+.24*bass
				3: a=1.8*bass+.33*lp+.19*sin(u*54)*sin(7*u)
				_:
					a=(r*.52+lp*2.1+sin(u*(68+7*j)+11*sin(t*31))*.54)*exp(-t*(11+j*2))+bass*3.5*exp(-t*(3+j*.55))
					if t>.075: a+=r*.19*exp(-(t-.075)*52)
			a*=minf(1,(n-i)/320.0)*minf(1,i/(320.0 if j<4 else 6.0))
			data.encode_s16(i*2,int(tanh(a*1.52)*29500))
		clip.data=data
		clip.save_to_wav(ProjectSettings.globalize_path("res://tone%d.wav"%j))
	quit()
