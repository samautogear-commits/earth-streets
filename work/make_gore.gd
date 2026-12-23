extends SceneTree
# Draws the blood shapes: 4 x 4 pictures of 256 pixels. Red/green = slope, blue = thickness, alpha = coverage.
# Rows: round splats, slanting splats (flying towards +x), smears, then two tyre prints and two fine sprays.
# Godot_console.exe --headless --path york --script ../make_gore.gd
const S=256
var rng=RandomNumberGenerator.new()
var field=PackedFloat32Array()
var noise=FastNoiseLite.new()
func blob(x,y,r,k=1.,sx=1.):
	# Soft drop; neighbours melt together. Units: the picture is -1..1. sx stretches along x.
	var c=Vector2((x*.5+.5)*S,(y*.5+.5)*S)
	var q=r*.5*S*1.55
	for j in range(maxi(2,int(c.y-q)),mini(S-2,int(c.y+q)+2)):
		for i in range(maxi(2,int(c.x-q*sx)),mini(S-2,int(c.x+q*sx)+2)):
			var d=((i-c.x)/sx)*((i-c.x)/sx)+(j-c.y)*(j-c.y)
			var t=1.-d/(q*q)
			if t>0.: field[j*S+i]+=t*t*k
func round_splat():
	var core=rng.randf_range(.26,.36)
	for i in 9:
		var a=rng.randf()*TAU
		blob(cos(a)*core*.42,sin(a)*core*.42,core*rng.randf_range(.45,.75),.8)
	for i in rng.randi_range(15,24):
		var a=rng.randf()*TAU
		var far=core+pow(rng.randf(),2.)*.42
		var r=rng.randf_range(.022,.05)
		var steps=int((far-core*.6)/(r*.5))
		for j in steps:
			var t=j/float(maxi(1,steps))
			blob(cos(a)*lerpf(core*.6,far,t),sin(a)*lerpf(core*.6,far,t),r*lerpf(1.,.42,t),.55)
		blob(cos(a)*far,sin(a)*far,r*rng.randf_range(.8,1.25),1.)
	for i in 26:
		var a=rng.randf()*TAU
		var d=rng.randf_range(core*1.3,.93)
		blob(cos(a)*d,sin(a)*d,rng.randf_range(.008,.03),1.)
func slant_splat():
	for k in rng.randi_range(3,6):
		var y=rng.randfn(0.,.16)
		var x=rng.randf_range(-.72,-.35)
		var r=rng.randf_range(.06,.15)*(1. if k else 1.4)
		var far=rng.randf_range(.5,1.2)
		blob(x,y,r,1.,1.5)
		var steps=int(far/(r*.28))
		for j in steps:
			var t=j/float(steps)
			blob(x+far*t,y+sin(t*5.+k)*.012,r*pow(1.-t,.8)*.8+.006,.6,1.4)
		for j in 5: blob(minf(.93,x+far*rng.randf_range(.9,1.35)),y+rng.randfn(0.,.05),rng.randf_range(.008,.022),1.,1.9)
	for i in 24: blob(rng.randf_range(-.6,.93),rng.randfn(0.,.30),rng.randf_range(.007,.024),1.,rng.randf_range(1.3,2.6))
func smear():
	# Cloth dragged over asphalt: patches that catch on the high grains, skips, and a ragged edge. No brush strokes.
	var at=rng.randf()*900.
	for j in S:
		var y=(j+.5)/S*2.-1.
		for i in S:
			var x=(i+.5)/S*2.-1.
			var bend=noise.get_noise_2d(i*.14+at,3.)*.30
			var wide=.62+noise.get_noise_2d(i*.30+at,90.)*.30+noise.get_noise_2d(i*1.3,j*1.3+at)*.35
			var side=1.-smoothstep(wide*.35,wide,absf(y-bend))
			var patch=noise.get_noise_2d(i*.45+at,j*1.3)*1.25+noise.get_noise_2d(i*1.0,j*3.1+at)*.65
			var grain=noise.get_noise_2d(i*9.,j*9.+at)*.55+noise.get_noise_2d(i*4.2+at,j*5.)*.35
			var ends=1.-smoothstep(.45,.97,absf(x+noise.get_noise_2d(3.+at,j*2.)*.5))
			field[j*S+i]=maxf(0.,(side*1.15+patch*.80+grain*.95-.16)*side*ends)
func tyre():
	for j in S:
		var y=(j+.5)/S*2.-1.
		for i in S:
			var x=(i+.5)/S*2.-1.
			var a=absf(y)
			var on=1. if a<.86 and absf(a-.30)>.055 and absf(a-.64)>.04 else 0.
			# Slanting grooves across the shoulder blocks.
			if fposmod(x*6.+a*1.6+signf(y)*.25,1.)<(.20 if a>.30 else .09): on=0.
			var worn=noise.get_noise_2d(i*1.4,j*1.4)*.8+noise.get_noise_2d(i*6.,j*6.)*.5
			field[j*S+i]=on*maxf(0.,.80+worn*.85)
func spray():
	for i in 330:
		var a=rng.randf()*TAU
		var d=minf(.94,absf(rng.randfn(0.,.36)))
		blob(cos(a)*d,sin(a)*d,rng.randf_range(.006,.02)*(1.5 if rng.randf()<.1 else 1.),1.)
func _initialize():
	rng.seed=77
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX
	noise.frequency=.03
	var im=Image.create(S*4,S*4,false,Image.FORMAT_RGBA8)
	for n in 16:
		field=PackedFloat32Array()
		field.resize(S*S)
		noise.seed=n*13+5
		match int(n/4):
			0: round_splat()
			1: slant_splat()
			2: smear()
			3:
				if n<14: tyre()
				else: spray()
		var high=PackedFloat32Array()
		high.resize(S*S)
		for i in S*S: high[i]=smoothstep(.22,1.3,field[i])
		for j in S:
			for i in S:
				var k=j*S+i
				var x=high[j*S+mini(S-1,i+1)]-high[j*S+maxi(0,i-1)]
				var y=high[mini(S-1,j+1)*S+i]-high[maxi(0,j-1)*S+i]
				im.set_pixel(n%4*S+i,int(n/4)*S+j,Color(clampf(.5-x*3.,0,1),clampf(.5-y*3.,0,1),high[k],smoothstep(.16,.34,field[k])))
	im.save_png(ProjectSettings.globalize_path("res://gore_splats.png"))
	for n in 3: stain(im.duplicate(),n)
	# A picture of the shapes alone, to judge them.
	for y in S*4:
		for x in S*4:
			var c=im.get_pixel(x,y)
			im.set_pixel(x,y,Color(.62,.60,.57).lerp(Color(.30-.2*c.b,.02,.02),c.a))
	im.save_png(ProjectSettings.globalize_path("res://../g0_atlas.png"))
	quit()
func stain(atlas,n):
	# What a body leaves on paintwork: wiped smears, spray and a few runs. Colour in one picture, gloss in another.
	const B=512
	rng.seed=300+n*17
	var cover=PackedFloat32Array()
	var high=PackedFloat32Array()
	cover.resize(B*B)
	high.resize(B*B)
	var put=[]
	for k in 5: put.append([8+rng.randi()%4,Vector2(rng.randfn(256,58),rng.randfn(250,50)),rng.randf_range(110,200),rng.randf_range(40,95),1.45+rng.randfn(0.,.35),rng.randf_range(.5,1.)])
	for k in 9: put.append([14+rng.randi()%2,Vector2(rng.randfn(256,75),rng.randfn(250,75)),rng.randf_range(90,250),0.,rng.randf()*TAU,1.])
	for k in 9: put.append([4+rng.randi()%4,Vector2(rng.randfn(256,90),rng.randfn(240,90)),rng.randf_range(26,80),0.,rng.randfn(1.57,.45),1.])
	for k in 3: put.append([rng.randi()%4,Vector2(rng.randfn(256,60),rng.randfn(256,60)),rng.randf_range(50,105),0.,rng.randf()*TAU,1.])
	for q in put:
		var wide=q[3] if q[3]>0. else q[2]
		var r=int(maxf(q[2],wide)*.72)
		for y in range(maxi(0,int(q[1].y)-r),mini(B,int(q[1].y)+r)):
			for x in range(maxi(0,int(q[1].x)-r),mini(B,int(q[1].x)+r)):
				var v=(Vector2(x,y)-q[1]).rotated(-q[4])
				var u=Vector2(v.x/q[2]+.5,v.y/wide+.5)
				if u.x<0. or u.y<0. or u.x>=1. or u.y>=1.: continue
				var c=atlas.get_pixel(q[0]%4*S+int(u.x*S),int(q[0]/4)*S+int(u.y*S))
				var a=c.a*q[5]*(.75 if q[0]>7 and q[0]<12 else 1.)
				cover[y*B+x]=1.-(1.-cover[y*B+x])*(1.-a)
				high[y*B+x]=maxf(high[y*B+x],c.b*a)
	var col=Image.create(B,B,false,Image.FORMAT_RGBA8)
	var orm=Image.create(B,B,false,Image.FORMAT_RGBA8)
	for y in B:
		for x in B:
			var k=y*B+x
			var edge=1.-smoothstep(.80,1.,maxf(absf(x-256.),absf(y-256.))/256.)
			var c=Color(.50,.030,.024).lerp(Color(.19,.008,.008),smoothstep(0.,.6,high[k]))
			c.a=smoothstep(.12,.62,cover[k])*edge
			col.set_pixel(x,y,c)
			orm.set_pixel(x,y,Color(1.,lerpf(.42,.20,high[k]),0.,1.))
	col.save_png(ProjectSettings.globalize_path("res://gore_stain%d.png"%n))
	if n==0: orm.save_png(ProjectSettings.globalize_path("res://gore_gloss.png"))
