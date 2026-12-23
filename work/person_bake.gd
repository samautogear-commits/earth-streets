extends RefCounted
# Bakes every part of the people into person_parts.res.
const Parts=preload("res://../person_parts.gd")
var S=load("res://../person_sculpt.gd").new()
var rng=RandomNumberGenerator.new()
var out={}
# Jaw width, face length, cheek width, depth, hollow cheeks, heavy brow, age, nose width, nose hook, full lips
const FACES=[
	[.03,.02,.0,.0,.3,.6,.15,.1,.2,.2],[-.05,.04,-.03,.02,.7,.3,.45,-.1,.7,-.2],[.05,-.02,.05,-.01,.0,.5,.1,.9,-.3,.9],
	[-.02,.0,.02,.0,.2,.1,.95,.3,.5,-.4],[.01,-.01,.04,-.02,.0,.1,.05,.35,-.2,.3],[.08,.03,.03,.02,.2,.9,.55,.4,.3,.0],
	[-.13,-.02,.0,-.01,.1,-.8,.0,-.4,-.2,.6],[-.09,.01,.03,-.01,.2,-.7,.1,.6,-.3,1.1],[-.15,-.03,.02,-.02,.0,-.9,.0,-.3,-.4,.5],
	[-.08,.02,.0,.0,.3,-.6,.75,-.1,.3,.1],[-.11,.0,.05,-.02,.4,-.8,.05,.1,.0,.9],[-.06,-.01,.04,.0,.0,-.7,.35,.1,-.1,.3]]
const KIND={0:0,1:1,2:1,3:2,4:6,5:2,6:4,7:5,8:2,9:10,10:3,11:4,12:4,13:2,14:13,15:8,16:5,17:8,18:5,20:7,21:4,22:5,23:4}
func run():
	if not S.start(): return
	rng.seed=77
	var t0=Time.get_ticks_msec()
	for i in 12: put("head%d"%i,0,1 if i>5 else 0,face(i))
	for slim in 2:
		for part in [1,2,3,4,5,6,7,8,9,10,11,22,23]: put("%d_%d"%[part,slim],part,slim,{11:3.1*slim+part,12:1.7*slim+part})
		for part in [14,15,16,17,18]: put("%d_%d"%[part,slim],part,slim,{})
	put("12_1",12,1,{12:2.,13:.56})
	put("12b_1",12,1,{12:5.,13:.40})
	put("13_1",13,1,{})
	for st in range(1,8):
		put("hair%d"%st,20,1 if st>3 else 0,{20:st,21:st*3.7})
		cards(st)
	put("hat",21,0,{})
	var r=Resource.new()
	r.set_meta("parts",out)
	print("save ",ResourceSaver.save(r,"res://person_parts.res",ResourceSaver.FLAG_COMPRESS)," in ",Time.get_ticks_msec()-t0," ms, bytes ",FileAccess.open("res://person_parts.res",FileAccess.READ).get_length())
func face(i):
	var d={}
	for j in 10: d[j+1]=FACES[i][j]
	return d
func numbers(slim,d):
	var p=[]
	p.resize(64)
	p.fill(0.)
	p[0]=slim
	p[13]=.55
	for k in d: p[k]=d[k]
	return p
func put(key,part,slim,d):
	var c=Parts.SPEC[part]
	var s=S.shape(part,numbers(slim,d),c[0],c[1],c[2])
	var n=s.v.size()
	var uv=PackedVector2Array()
	var uv2=PackedVector2Array()
	var rest=PackedFloat32Array()
	for i in n:
		uv.append(Vector2(s.aux[i].x,s.aux[i].y))
		uv2.append(Vector2(KIND[part]+s.ao[i]*.98,s.top[i]))
		rest.append_array(PackedFloat32Array([s.v[i].x,s.v[i].y,s.v[i].z,s.aux[i].z]))
	out[key]=[s.v,s.n,uv,uv2,rest,s.bones,s.weights,s.levels]
func cards(st):
	# Ribbons of loose strands over the hair, so its edge and outline break up like real hair.
	var cap=out["hair%d"%st]
	var count=[0,300,380,330,330,380,270,300][st]
	var long=[0.,.030,.056,.022,.085,.125,.060,.075][st]
	var wide=[0.,.008,.0085,.008,.012,.013,.009,.009][st]
	var lift=[0.,.0010,.0032,.0060,.0022,.0024,.0008,.0012][st]
	var roots=[]
	var tris=cap[7][0]
	# Pick by area; more along the hairline.
	var sum=[]
	var total=0.
	for i in range(0,tris.size(),3):
		var a=cap[0][tris[i]]
		var e=(cap[0][tris[i+1]]-a).cross(cap[0][tris[i+2]]-a).length()
		var rim=cap[2][tris[i]].x
		var m=(a+cap[0][tris[i+1]]+cap[0][tris[i+2]])/3.
		# Nothing under the hair or inside the curtain.
		if (cap[1][tris[i]]).dot(m-Vector3(0,m.y if m.y<1.66 else 1.66,.012))<0.: e=0.
		if rim<.003: e=0.
		elif rim<.014: e*=2.6
		total+=e
		sum.append(total)
	for i in count:
		var k=sum.bsearch(rng.randf()*total)*3
		var a=rng.randf()
		var b=rng.randf()*(1.-a)
		var p=cap[0][tris[k]]*(1.-a-b)+cap[0][tris[k+1]]*a+cap[0][tris[k+2]]*b
		var len_=long*rng.randf_range(.65,1.25)
		if st>=4 and p.y>1.66: len_*=1.1
		roots.append([p,len_,rng.randf()])
	var d=S.locks(numbers(1 if st>3 else 0,{20:st,21:st*3.7,22:lift/.0012*.0012}),roots)
	var v=PackedVector3Array()
	var n=PackedVector3Array()
	var uv=PackedVector2Array()
	var uv2=PackedVector2Array()
	var rest=PackedFloat32Array()
	var bones=PackedInt32Array()
	var weights=PackedFloat32Array()
	var near=PackedInt32Array()
	var mid=PackedInt32Array()
	for i in count:
		var base=v.size()
		var w=wide*rng.randf_range(.7,1.3)
		var pts=[]
		for k in 8: pts.append(Vector3(d[(i*8+k)*6],d[(i*8+k)*6+1],d[(i*8+k)*6+2]))
		if st==4:
			# A bob is cut at one height, give or take
			var cut=1.540+.016*fposmod(roots[i][2]*17.,1.)
			for k in 8: pts[k].y=maxf(pts[k].y,cut-k*.0004)
			if pts[7].y<1.60 and Vector2(pts[7].x-pts[4].x,pts[7].z-pts[4].z).length()>.016: continue
		# None across the ears
		if pts.any(func(p): return absf(p.x)>.066 and p.y>1.595 and p.y<1.682 and p.z>-.016 and p.z<.026): continue
		var stops=[0,2,4,7]
		for q in 4:
			var k=stops[q]
			var nn=Vector3(d[(i*8+k)*6+3],d[(i*8+k)*6+4],d[(i*8+k)*6+5])
			var along=(pts[mini(k+1,7)]-pts[maxi(k-1,0)]).normalized()
			# Locks start narrow and end in a point
			var side=along.cross(nn).normalized()*w*.5*(.62+.38*minf(k,2.)/2.)*(1.-.62*pow(k/7.,2.))
			for f in [-1.,1.]:
				var p=pts[k]+side*f-nn*.0007*absf(f)*(1. if st!=3 else 0.)
				v.append(p)
				n.append((nn+side.normalized()*f*.18).normalized())
				uv.append(Vector2(roots[i][2]*7.+f*.5*w*14.,k/7.))
				uv2.append(Vector2(8.98,4))
				rest.append_array(PackedFloat32Array([p.x,p.y,p.z,f]))
				# Long hair hangs partly on the back.
				var back=(1.-smoothstep(1.38,1.52,p.y))*.75 if st in [4,5,7] else 0.
				if st==7: back*=.4
				bones.append_array(PackedInt32Array([4,2,0,0]))
				weights.append_array(PackedFloat32Array([1.-back,back,0,0]))
			if q:
				var b=base+q*2
				near.append_array(PackedInt32Array([b-2,b-1,b,b-1,b+1,b]))
		if i%3==0: mid.append_array(PackedInt32Array([base,base+1,base+4,base+1,base+5,base+4,base+4,base+5,base+6,base+5,base+7,base+6]))
	out["cards%d"%st]=[v,n,uv,uv2,rest,bones,weights,[near,mid,PackedInt32Array([0,1,2])]]
	print("cards ",st," ",near.size()/3)
