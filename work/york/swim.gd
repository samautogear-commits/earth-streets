extends RefCounted
# On foot in the water: wading, floating, swimming, diving and getting out wet.
var town
var on=false
var wet=0.
var under=false
var k=0.
var beat=0.
var shown=0.
var tint=ColorRect.new()
func setup(owner):
	town=owner
	tint.color=Color(.02,.16,.19,.55)
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tint.hide()
	var layer=CanvasLayer.new()
	layer.layer=-1
	town.add_child(layer)
	layer.add_child(tint)
func depth(p=null):
	if town.room!=null: return -1.
	var q=town.pos if p==null else p
	var y=town.water_y(q)
	return y-q.y if y>-9000. else -1.
func splash(p,strong):
	town.action1.play("splash",p,clampf(-16.+strong*1.6,-16.,2.),clampf(1.25-strong*.03,.7,1.3))
	p.y=town.water_y(p)
	for i in int(clampf(strong*2.4,4,34)):
		var a=randf()*TAU
		town.action1.puff(0,p+Vector3(cos(a),0,sin(a))*randf()*.7,Vector3(cos(a)*randf_range(.4,2.),randf_range(1.,2.+strong*.45),sin(a)*randf_range(.4,2.)),.12,randf_range(.4,1.1),randf_range(.4,.9),Color(.80,.88,.90))
func step(dt):
	# Returns true while the water carries the player.
	var d=depth()
	if d<=0.:
		on=false
		wet=maxf(0.,wet-dt/40.)
		return false
	wet=maxf(wet,clampf(d/1.3,.2,1.))
	var was=on
	if not on and d>1.25:
		on=true
		splash(town.pos,clampf(-town.vy,1.,20.))
		town.vy*=.35
		town.skateboard=false
	elif on and d<1.05 and town.pos.y<=town.support(town.pos)+.05: on=false
	if not on: return false
	var key=not town.edit.visible and town.page=="" and town.net.down<=0.
	var w=town.Keys.axis("foot","ahead","back") if key else 0.
	var s=town.Keys.axis("foot","left","right") if key else 0.
	var fast=key and town.Keys.held("foot","run")
	var way=(town.forward()*w+Vector3.UP.cross(town.forward())*s).normalized()
	var speed=4.3 if fast else 2.5
	# Look down and swim to dive, look up or press Space to rise.
	var dive=0.
	if w>0. and (town.pitch<-.45 or under): dive=sin(town.pitch)*speed
	var rise=2.6 if key and town.Keys.held("foot","jump") else 0.
	var float_at=1.28+sin(town.elapsed*1.6)*.045
	var goal=clampf((d-float_at)*2.2,-3.,1.1) if dive>=0. or d<float_at else dive
	if under and dive<0.: goal=dive
	town.vy=lerpf(town.vy,maxf(goal,rise) if rise>0. and d>1. else goal,1.-exp(-dt*3.2))
	town.pos.y=maxf(town.support(town.pos),town.pos.y+town.vy*dt)
	var move=way*speed*dt*(cos(town.pitch) if dive<0. else 1.)
	for part in [Vector3(move.x,0,0),Vector3(0,0,move.z)]:
		if town.pos.y<town.support(town.pos+part): 
			var y=town.support(town.pos+part)
			if y-town.pos.y<1.35:
				town.pos+=part
				town.pos.y=lerpf(town.pos.y,y,minf(1.,dt*8.))
		elif not town.body_hits(town.pos+part): town.pos+=part
	beat-=dt*(1.6 if fast else 1.)*(1. if way.length()>.1 else .35)
	if beat<=0. and d<1.9:
		beat=.75
		town.action1.play("wade",town.pos,-14.,randf_range(.85,1.15))
		if way.length()>.1:
			var at=town.pos+way*.5
			for i in 5: town.action1.puff(0,Vector3(at.x,town.water_y(town.pos),at.z)+Vector3(randf_range(-.4,.4),0,randf_range(-.4,.4)),Vector3(randf_range(-.5,.5),.8,randf_range(-.5,.5)),.08,.45,.5,Color(.8,.88,.9))
	return true
func wade(dt,moved):
	# Walking through shallow water is slower and splashes.
	var d=depth()
	if d<.12: return 1.
	beat-=moved
	if beat<=0. and moved>0.:
		beat=.85
		town.action1.play("wade",town.pos,-13.,randf_range(.9,1.2))
	return clampf(1.05-d*.45,.4,1.)
func see(cam):
	under=town.room==null and town.water_y(cam.position)>cam.position.y+.02
	tint.visible=under
	if absf(wet-shown)>.02 and town.rider!=null and town.rider.has_meta("body"):
		shown=wet
		town.People.put(town.rider,"damp",wet)
	# Drips for a while after climbing out.
	if wet>.35 and not on and town.third and randf()<.18: town.action1.puff(0,town.pos+Vector3(randf_range(-.25,.25),randf_range(.4,1.4),randf_range(-.25,.25)),Vector3(0,-1.5,0),.02,.05,.4,Color(.75,.85,.9))
func pose(rider,dt):
	# Lying forward in a crawl while moving, treading water while still.
	var moving=["ahead","back","left","right"].any(func(d): return town.Keys.held("foot",d)) and town.page==""
	k=lerpf(k,1. if moving else 0.,1.-exp(-dt*4.))
	var tilt=-lerpf(.16,1.30,k)+(town.pitch*.6*k if under else 0.)
	rider.basis=(Basis(Vector3.UP,town.yaw)*Basis(Vector3.RIGHT,tilt)).scaled_local(Vector3.ONE*rider.scale.y)
	rider.position=town.pos+Vector3.UP*lerpf(.0,.92,k)+town.forward()*(-.75*k)
	var P=town.People
	var g=rider.get_meta("rig")
	var t=town.elapsed*(5.2 if town.Keys.held("foot","run") else 3.6)
	for row in [[0,5,6,8,9],[PI,11,12,14,15]]:
		var a=t+row[0]
		# Each arm goes right round for the crawl; treading, both sweep side to side.
		P.turn(g,row[1],Vector3(lerpf(.5+.25*sin(a),fposmod(-a,TAU),k),0,(-1. if row[1]==5 else 1.)*lerpf(.75+.25*sin(t),.12,k)))
		P.turn(g,row[2],Vector3(lerpf(.7,.35+.35*maxf(0.,sin(a)),k),0,0))
		P.turn(g,row[3],Vector3(lerpf(.45+.35*sin(a),.26*sin(t*2.+row[0]),k),0,0))
		P.turn(g,row[4],Vector3(lerpf(-.8-.4*cos(a),-.18-.12*sin(t*2.+row[0]),k),0,0))
	P.turn(g,3,Vector3(.35*k,0,0))
	P.turn(g,4,Vector3(.45*k,.30*sin(t)*k,0))
