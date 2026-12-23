extends SceneTree
# Grows every tree once and stores it: res://trees/<k>.res = near shape, extra foliage and light far shape.
const Plan=preload("res://tree_plan.gd")
var green=1.
var random=RandomNumberGenerator.new()
func spin(): return Vector3(random.randfn(),random.randfn(),random.randfn()).normalized()
func limb(st,p,q,r,c,taper=.55,sides=6):
	var d=q-p
	if d.length()<.0005: return
	var right=d.normalized().cross(Vector3.RIGHT if absf(d.normalized().x)<.9 else Vector3.UP).normalized()*r
	var front=d.normalized().cross(right).normalized()*r
	var bark=Color(c,0.)
	for j in sides:
		var a=j*TAU/sides
		var b=(j+1)*TAU/sides
		var u=right*cos(a)+front*sin(a)
		var v=right*cos(b)+front*sin(b)
		for row in [[p+u,u,j,0],[p+v,v,j+1,0],[q+taper*v,v,j+1,1],[p+u,u,j,0],[q+taper*v,v,j+1,1],[q+taper*u,u,j,1]]:
			st.set_color(bark)
			st.set_uv(Vector2(row[2]/float(sides),row[3]*maxf(.12,d.length()*3.)))
			st.set_normal(row[1].normalized())
			st.add_vertex(row[0])
func strip(st,p,q,r,c,turned=false):
	var d=(q-p).normalized()
	var o=d.cross(Vector3(.3,.1,1).normalized()).normalized()*r
	if turned: o=o.cross(d)
	elif r>.012: strip(st,p,q,r,c,true)
	for v in [p-o,p+o,q+o*.3,p-o,q+o*.3,q-o*.3]:
		st.set_color(Color(c,0.))
		st.set_uv(Vector2(.3,.4))
		st.set_normal((o.cross(d)+Vector3.UP*.4).normalized())
		st.add_vertex(v)
func leaf(st,p,facing,up,size,c,pine,normal,long=1.,box=null):
	var f=facing.normalized()
	var across=f.cross(up)
	if across.length()<.05: across=f.cross(Vector3(.31,.2,.93))
	across=across.normalized()*size
	var along=across.cross(f).normalized()*size*long
	var left=.5 if pine else 0.
	for k in [0,1,2,0,2,3]:
		var x=[-1,1,1,-1][k]
		var y=[-1,-1,1,1][k]
		st.set_color(Color(c,green))
		st.set_uv(Vector2(left+.25+x*.245,.5+y*.49) if box==null else box.position+box.size*Vector2(y*.5+.5,x*.5+.5))
		st.set_normal((normal+(across*x+along*y*(1./long))*.9/maxf(size,.001)*.075).normalized())
		st.add_vertex(p+across*x+along*y)
func shaded(col,s): return Color(col.r*s,col.g*s,col.b*s)
func path(st,p,q,r0,r1,bend,c,sides,parts=3):
	# A limb that wanders a little on its way.
	var last=p
	var out=[p]
	for i in range(1,parts+1):
		var t=i/float(parts)
		var v=p.lerp(q,t)+bend*sin(t*PI)+(spin()*p.distance_to(q)*.035 if i<parts else Vector3.ZERO)
		var ra=lerpf(r0,r1,(i-1)/float(parts))
		limb(st,last,v,ra,c,lerpf(r0,r1,t)/ra,sides)
		last=v
		out.append(v)
	return out
func broad(k,near,fine,far):
	var row=Plan.KINDS[k]
	var habit=row[1]
	var col=Color(row[5])
	var bark=Color(row[6])
	var thick=row[7]
	var size=row[9]
	var full=row[10]
	var lean=Vector3(.0,0,0)
	if habit=="lean": lean=Vector3(.13,0,.05)
	else: lean=Vector3(random.randf_range(-.03,.03),0,random.randf_range(-.03,.03))
	var mid=Vector3(0,row[2],0)+lean
	var radii=Vector3(row[3],row[4],row[3])
	var fork=Vector3(0,maxf(.10,mid.y-radii.y*(.86 if habit in ["spread","multi","vase","weep"] else .74)),0)+lean*.5
	# Root flare and trunk.
	limb(near,Vector3(0,-.04,0),Vector3(lean.x*.05,.035,lean.z*.05),thick*1.45,bark,.70,8)
	var stems=[]
	if habit=="multi":
		var n=random.randi_range(2,4)
		for i in n:
			var a=i*TAU/n+.6
			var top=Vector3(cos(a)*radii.x*.45,mid.y,sin(a)*radii.x*.45)
			stems.append(path(near,Vector3(0,.0,0),top,thick*.8,thick*.32,Vector3(cos(a),0,sin(a))*-.02,bark,6,4))
	else:
		var trunk=path(near,Vector3(lean.x*.05,.035,lean.z*.05),fork,thick,thick*.80,Vector3.ZERO,bark,8,2)
		var top=mid+Vector3(0,radii.y*(.55 if habit in ["column","birch"] else .25),0)
		stems.append(path(near,trunk[-1],top,thick*.76,thick*.22,spin()*.02,bark,6,4))
	strip(far,Vector3(0,-.04,0),fork,thick*1.15,bark)
	strip(far,fork,mid+Vector3(0,radii.y*.4,0),thick*.7,bark)
	# Lobes of the crown: a crown is a heap of smaller crowns with gaps between them.
	var tips=[]
	var count=int((26 if habit!="column" else 28)*clampf(radii.x/.36,.62,1.25))
	var hole=spin()
	for j in count:
		var dir=Vector3(0,1.-2.*(j+.5)/count,0)
		var ring=sqrt(1.-dir.y*dir.y)
		dir.x=cos(j*2.39996+k)*ring
		dir.z=sin(j*2.39996+k)*ring
		if habit=="spread" and dir.y<-.35: continue
		if habit=="vase": dir*=Vector3(1.,1.,1.)*lerpf(.62,1.1,clampf(dir.y*.5+.5,0,1))
		if habit=="lean" and dir.dot(hole)>.72: continue
		var c=mid+dir*radii*random.randf_range(.52,.90)*Vector3(1,1,1)
		c+=spin()*.028
		tips.append([c,dir])
	var low=[]
	for t in tips:
		var c=t[0]
		var dir=t[1]
		var stem=stems[random.randi()%stems.size()]
		var at=stem[clampi(int(remap(c.y,fork.y,mid.y+radii.y*.4,1. if stems.size()>1 else 0.,stem.size()-1.)-random.randf()),0,stem.size()-1)]
		var sag=Vector3(0,.05 if habit in ["spread","weep"] else -.012,0)
		var way=path(near,at,at.lerp(c,.90),thick*random.randf_range(.24,.38)*(1. if habit!="birch" else .7),thick*.09,sag,bark,4,2)
		for z in (5 if habit=="bare" else 3):
			var from=way[-1].lerp(way[1],random.randf()*.8)
			var to=c+spin()*random.randf_range(.06,.12)
			limb(near if z<2 or habit=="bare" else fine,from,to,thick*.085,bark,.25,3)
			for y in 2: limb(fine if habit!="bare" else near,from.lerp(to,.5),to+spin()*.055,thick*.045,bark,.3,3)
		if absf(dir.y)<.8: low.append([at,c])
	for j in range(0,low.size(),maxi(1,low.size()/9)): strip(far,low[j][0],low[j][1],thick*.22,bark)
	if habit=="bare": return
	for t in tips:
		var c=t[0]
		var dir=t[1]
		var lobe=random.randf_range(.8,1.2)*clampf(radii.x/.36,.62,1.1)
		var tone=random.randf_range(.84,1.12)
		for i in int(30*full):
			var out=spin()
			if out.y<-.35: out.y*=.4
			var p=c+out*random.randf_range(.03,.118)*lobe
			var rel=(p-mid)/radii
			var shade=clampf(.44+.58*rel.length(),.5,1.05)*lerpf(.76,1.12,clampf(rel.y*.5+.5,0,1))*lerpf(.80,1.10,clampf(out.y*.5+.5,0,1))*tone*random.randf_range(.78,1.16)
			var tint=shaded(col,shade)
			tint=tint.lerp(Color(tint.r*1.35+.03,tint.g*1.12+.02,tint.b*.8),random.randf()*.35)
			var normal=(rel.normalized()*.42+out*.72+Vector3.UP*.28).normalized()
			var facing=(out*.7+spin()*.8+Vector3.UP*.3).normalized()
			var s=random.randf_range(.052,.078)*size*lerpf(1.,lobe,.5)
			leaf(near if i<13*full else fine,p,facing,spin(),s if i<13*full else s*.74,tint,false,normal)
		if habit=="weep" and dir.y<.55:
			for i in 7:
				var a=random.randf()*TAU
				var o=c+Vector3(cos(a)*.10,-.05,sin(a)*.10)+dir*Vector3(1,0,1)*.05
				var fall=random.randf_range(.20,.44)
				limb(fine,o,o-Vector3(0,fall,0),.0022,bark,.3,3)
				for h in 7:
					var shade=random.randf_range(.62,1.12)
					leaf(near if h%2 else fine,o-Vector3(0,fall*(h+.5)/7.,0),(dir*Vector3(1,.1,1)+spin()*.4).normalized(),Vector3.UP,.034,shaded(col,shade),false,(dir+Vector3.UP*.2).normalized(),1.4)
	# Far away: one or two large sprays per lobe, in the same places, so nothing jumps.
	var step=0
	for t in tips:
		var dir=t[1]
		for i in 2:
			var shade=lerpf(.62,1.02,dir.y*.5+.5)*random.randf_range(.84,1.12)
			leaf(far,t[0]+spin()*.03-Vector3(0,.09 if habit=="weep" else 0.,0),(dir+spin()*.45).normalized(),spin(),random.randf_range(.125,.165)*clampf(radii.x/.36,.7,1.15)*(.75+.25*full),shaded(col,shade),false,(dir+Vector3.UP*.3).normalized())
		step+=1
func needles(k,near,fine,far):
	var row=Plan.KINDS[k]
	var habit=row[1]
	var col=Color(row[5])
	var bark=Color(row[6])
	var thick=row[7]
	var wide=row[3]
	var from=row[2]
	var full=row[10]
	limb(near,Vector3(0,-.04,0),Vector3(0,.03,0),thick*1.35,bark,.75,7)
	limb(near,Vector3(0,.03,0),Vector3(.004,.5,.003),thick,bark,.62,7)
	limb(near,Vector3(.004,.5,.003),Vector3(0,.97,0),thick*.62,bark,.10,5)
	strip(far,Vector3(0,-.04,0),Vector3(0,.95,0),thick,bark)
	var cone=habit=="cone"
	var pine=habit=="pine"
	var tiers=int((18 if cone else (10 if pine else 17))*clampf(full,.8,1.3))
	for tier in tiers:
		var t=tier/float(tiers-1)
		var reach=lerpf(wide,.022 if not pine else .08,pow(t,.86 if not cone else 1.5))
		if cone: reach*=smoothstep(-.12,.16,t)
		var level=lerpf(from,.965,t)
		var count=maxi(4,int((8 if not pine else 5)-t*4))
		for j in count:
			var a=j*TAU/count+tier*1.31+random.randf()*.45
			var out=Vector3(cos(a),0,sin(a))
			var far1=reach*random.randf_range(.78,1.12)
			var droop=(-.34 if not pine else .18) if not cone else .5
			var tip=Vector3(0,level+far1*droop,0)+out*far1
			if not cone: limb(near,Vector3(0,level,0),Vector3(0,level,0).lerp(tip,.86),thick*.22*(1.-t*.6),bark,.3,3)
			var sprays=3 if not pine else 4
			for i in sprays:
				var s=(i+1.)/sprays
				var p=Vector3(0,level,0).lerp(tip,s*.92 if not pine else .45+.5*s)+(spin()*.018 if not pine else spin()*.03)
				var shade=random.randf_range(.70,1.06)*lerpf(.80,1.10,t)*lerpf(.62,1.05,s)
				var tint=shaded(col,shade)
				var up=(Vector3.UP+out*.55+spin()*.22).normalized() if not cone else (out+Vector3.UP*.25+spin()*.25).normalized()
				var n=(out+Vector3.UP*.7).normalized()
				leaf(near,p,up,out,(reach*.34+.016)*(1. if not pine else 1.35)*row[9],tint,true,n,1.15)
				leaf(fine,p+spin()*.02,(up+spin()*.5).normalized(),out,(reach*.24+.013)*row[9],shaded(tint,1.06),true,n,1.2)
	var steps=13 if wide<.15 else 9
	for tier in steps:
		var t=tier/(steps-1.)
		for j in 4:
			var a=j*TAU/4+tier*.8
			var out=Vector3(cos(a),0,sin(a))
			var span=lerpf(wide,.05 if not pine else .10,pow(t,.86 if not cone else 1.5))
			leaf(far,Vector3(0,lerpf(from+.02,.93,t),0)+out*span*.5,(Vector3.UP+out*(1.3 if not cone else 2.5)).normalized(),out,span*.66+.028,shaded(col,lerpf(.72,1.0,t)),true,(out+Vector3.UP*.7).normalized())
func umbrella(k,near,fine,far):
	var row=Plan.KINDS[k]
	var col=Color(row[5])
	var bark=Color(row[6])
	var thick=row[7]
	var mid=Vector3(.02,row[2],.01)
	var radii=Vector3(row[3],row[4],row[3])
	limb(near,Vector3(0,-.04,0),Vector3(0,.03,0),thick*1.35,bark,.75,7)
	var fork=Vector3(.015,mid.y-radii.y*1.7,.01)
	path(near,Vector3(0,.03,0),fork,thick,thick*.7,spin()*.015,bark,7,3)
	strip(far,Vector3(0,-.04,0),fork,thick,bark)
	var n=int(22*row[10])
	for j in n:
		var a=j*2.39996+k
		var s=sqrt((j+.5)/n)
		var c=mid+Vector3(cos(a)*s*radii.x,radii.y*(1.-s*s)*.9-.03+random.randf_range(-.03,.03),sin(a)*s*radii.z)
		path(near,fork.lerp(mid,random.randf()*.5),c,thick*.34,thick*.1,Vector3(0,-.02,0),bark,4,2)
		if j%3==0: strip(far,fork,c,thick*.25,bark)
		var out=Vector3(cos(a),1.2,sin(a)).normalized()
		for i in 12:
			var p=c+spin()*Vector3(.075,.035,.075)
			var shade=random.randf_range(.66,1.08)*lerpf(.72,1.08,clampf((p.y-c.y)*14.+.5,0,1))
			leaf(near if i<6 else fine,p,(Vector3.UP+spin()*.55).normalized(),spin(),random.randf_range(.045,.066),shaded(col,shade),true,(out+spin()*.3).normalized())
		leaf(far,c,(Vector3.UP+out*.4).normalized(),spin(),.12,shaded(col,random.randf_range(.75,1.)),true,out)
func palm(k,near,fine,far):
	var row=Plan.KINDS[k]
	var col=Color(row[5])
	var bark=Color(row[6])
	var thick=row[7]
	var top=Vector3(.05 if k==62 else .01,row[2],0)
	var wide=row[3]
	limb(near,Vector3(0,-.04,0),Vector3(0,.03,0),thick*1.7,bark,.7,8)
	path(near,Vector3(0,.03,0),top,thick*1.1,thick*.85,Vector3(-.03 if k==62 else 0.,0,0),bark,7,6 if k==62 else 2)
	strip(far,Vector3(0,-.04,0),top,thick*1.3,bark)
	var n=int(22*row[10])
	# One single twig cut out of the picture of needles makes a frond.
	var box=Rect2(.765,.475,.20,.085)
	for j in n:
		var a=j*2.39996
		var rise=lerpf(1.15,-.75,j/float(n))
		var out=Vector3(cos(a),0,sin(a))
		var p=top
		var go=(out*cos(rise)+Vector3.UP*sin(rise)).normalized()
		var side1=out.cross(Vector3.UP)
		var old=j>n*.86
		var tint=shaded(col,random.randf_range(.75,1.1)) if not old else Color("8a7440")
		for i in 4:
			var long=wide*.27
			var q=p+go*long
			for f in [-1.,1.]:
				# Each half of the frond hangs down from its rib.
				var flat=(go.cross(side1)*-1.+side1*f*.55).normalized()
				leaf(near if f<0 or i%2==0 else fine,(p+q)*.5,flat,side1.cross(flat),wide*(.075 if i<3 else .055),tint,true,(Vector3.UP+out*.4).normalized(),long/(wide*.15)*1.6,box)
				if f>0 and j%2==0: leaf(far,(p+q)*.5,flat,side1.cross(flat),wide*(.075 if i<3 else .055),tint,true,(Vector3.UP+out*.4).normalized(),long/(wide*.15)*1.6,box)
			p=q
			go=(go-Vector3.UP*.42).normalized()
func pack(st):
	st.index()
	return st.commit(null,Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
func _init():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://trees"))
	var total=0
	for k in Plan.KINDS.size():
		random.seed=900721+k*77
		var st=[]
		green=.75 if Plan.KINDS[k][0] in ["Live oak","Eucalyptus","Olive","Magnolia"] else 1.
		for i in 3:
			st.append(SurfaceTool.new())
			st[i].begin(Mesh.PRIMITIVE_TRIANGLES)
		match Plan.KINDS[k][1]:
			"spruce","pine","cone": needles(k,st[0],st[1],st[2])
			"umbrella": umbrella(k,st[0],st[1],st[2])
			"palm": palm(k,st[0],st[1],st[2])
			_: broad(k,st[0],st[1],st[2])
		var n=[]
		for i in 3:
			if Plan.KINDS[k][1]=="bare" and i==1: limb(st[1],Vector3(0,.5,0),Vector3(0,.52,0),.002,Color.GRAY,.5,3)
			var m=pack(st[i])
			n.append(m.surface_get_array_index_len(0)/3)
			ResourceSaver.save(m,"res://trees/%d_%d.res"%[k,i],ResourceSaver.FLAG_COMPRESS)
		total+=n[2]
		print(k," ",Plan.KINDS[k][0]," ",n)
	print("far average ",total/Plan.KINDS.size())
	quit()
