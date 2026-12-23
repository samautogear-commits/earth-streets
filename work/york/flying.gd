extends RefCounted
# Flying under your own power: press Space twice. Fast and level like Superman, or hanging in the air.
var town
var on=false
var v=Vector3.ZERO
var last_tap=-9.
var k=0.
var bank=0.
var away=0.
var boom=false
var body=Basis.IDENTITY
# The mouse wheel sets the speed: 0 stops, 10 is flat out.
const FULL=480.
var power=4
var shown=0.
var wet=false
func top_speed(): return FULL*pow(power/10.,1.7)
func gear(d):
	power=clampi(power+d,0,10)
	shown=2.5
	town.action1.play("dry",null,-20.,.8+power*.06)
func setup(owner): town=owner
func tap():
	# Second press of Space within a third of a second.
	var now=Time.get_ticks_msec()/1000.
	if now-last_tap<.34:
		last_tap=-9.
		if on: land()
		elif town.room==null: take_off()
		return
	last_tap=now
func take_off():
	on=true
	town.skateboard=false
	v=Vector3.UP*7.
	town.vy=0.
	k=0.
	power=maxi(power,3)
	town.third=true
	body=Basis(Vector3.UP,town.yaw)
	town.action1.play("gun4",null,-24.,.5)
	for i in 10:
		var a=TAU*i/10.
		town.action1.puff(4,town.pos+Vector3(cos(a),.1,sin(a))*.4,Vector3(cos(a),.05,sin(a))*6.,.2,1.3,.9,Color(.42,.39,.35))
	town.note("Flying   •   W  go where you look   •   Mouse wheel  speed   •   Space twice  stop")
func land():
	on=false
	town.vy=minf(0.,v.y*.4)
	town.third=town.avatar.walk_third
	town.action1.hold("flight",0.)
	town.speed=0.
func step(dt):
	var key=not town.edit.visible and town.page==""
	var ahead=town.Keys.axis("fly","ahead","back") if key else 0.
	var side=town.Keys.axis("fly","right","left") if key else 0.
	var up=town.Keys.axis("fly","up","down") if key else 0.
	var fast=key and town.Keys.held("fly","run")
	var look=Basis.from_euler(Vector3(town.pitch,town.yaw,0))
	var want=(-look.z*ahead+look.x*side*.8)
	if want.length()>1.: want=want.normalized()
	shown=maxf(0.,shown-dt)
	var top=FULL if fast else top_speed()
	want=want*top+Vector3.UP*up*(maxf(8.,minf(top,240.))*(.6 if ahead==0. else .4))
	v=v.lerp(want,1.-exp(-dt*(1.7 if want.length()>v.length() else 2.3)))
	var s=v.length()
	if s>118. and not boom:
		boom=true
		town.action1.play("blast",null,-10.,1.7)
		town.action1.shake=.7
		var d=v.normalized()
		var x=d.cross(Vector3.UP).normalized()
		var y=x.cross(d)
		for i in 26:
			var a=TAU*i/26.
			town.action1.puff(0,town.pos+Vector3.UP,(x*cos(a)+y*sin(a))*22.,.4,2.4,.7,Color(.9,.92,.95))
	elif s<80.: boom=false
	# Through the air, sliding along whatever is in the way
	var parts=maxi(1,ceili(s*dt/.45))
	for i in parts:
		var d=v*dt/parts
		var next=town.pos+d
		var floor_y=town.support(town.pos)
		if next.y<=floor_y:
			next.y=floor_y
			if v.y<-13.: smash(next,Vector3.UP,-v.y)
			elif up<0. or s<9.:
				town.pos=next
				land()
				return
			v.y=maxf(0.,v.y)
		if town.solid_at(next,.34) or town.solid_at(next+Vector3.UP*.2,.34):
			if s>13. and town.mine!=null:
				# Straight through the wall, leaving a hole the size of the hit
				var n0=town.mine.air.size()
				smash(next+Vector3.UP+v.normalized()*.5,-v.normalized(),s)
				if town.mine.air.size()==n0: town.pos=next
				v*=.80
				s=v.length()
				continue
			var free=false
			for axis in [1,0,2]:
				var slide=town.pos
				slide[axis]=next[axis]
				if not town.solid_at(slide,.34): town.pos=slide
				else: v[axis]=0.
			continue
		town.pos=next
	town.pos.y=minf(town.pos.y,14000.)
	if s>14.:
		for e in town.action1.around(town.pos,7.):
			var h=town.action1.outline(e.n)
			var c=e.n.position+Vector3.UP*h.tall*.5
			if c.distance_to(town.pos+Vector3.UP)<h.wide+1.5:
				var l=town.action1.loosen(e)
				if l!=null: town.action1.push(l,v*.45+Vector3.UP*3.,town.pos)
				town.action1.crunch(town.pos+Vector3.UP,minf(30.,s))
				town.action1.hurt(e,s*3.2,town.pos)
				v*=.6
				break
	var in_water=town.swim.depth()>.6
	if in_water!=wet:
		wet=in_water
		town.swim.splash(town.pos,clampf(s*.4,3.,16.))
	if wet: town.swim.wet=1.
	town.speed=s
	town.action1.hold("flight",clampf(s/60.,.05,1.),.7+minf(.9,s*.006))
func smash(at,normal,power=40.):
	town.action1.shake=1.
	town.action1.play("break",at,4.,.6)
	town.action1.play("crash",at,-2.,.55)
	if town.mine!=null: town.mine.blast(at,clampf(1.3+power*.012,1.5,4.2))
	for i in 10: town.action1.puff(4,at,normal*randf_range(1.,5.)+Vector3(randf_range(-3,3),randf_range(0,3),randf_range(-3,3)),.4,2.6,1.6,Color(.5,.47,.43))
func draw(ui):
	# The speed meter: full at the bottom, stopped at the top, the way the wheel turns.
	var x=1222.
	var y=236.
	town.box(x-14,y-34,60,292,"0b1018b8",10)
	town.label(x-6,y-12,"SPEED",12,"c3ccd0",true)
	for j in 10:
		var on=j<power
		town.box(x+3,y+j*21,26,17,Color("d2ff37").lerp(Color("ff7a2c"),j/9.).to_html(false) if on else "39444bcc",3)
	town.label(x-6,y+232,str(int(v.length()*2.237)),17,"ffffff",true)
	town.label(x-6,y+249,"mph",12,"c3ccd0")
func pose(rider,dt):
	var s=v.length()
	var People=town.People
	k=lerpf(k,smoothstep(4.,17.,s),1.-exp(-dt*4.5))
	var up=Basis(Vector3.UP,town.yaw)
	var way=v.normalized() if s>.5 else -up.z
	var flat=up
	if absf(way.y)<.995:
		# Head first, chest down
		var z=(Vector3.UP-way*way.y).normalized()
		flat=Basis(way.cross(z).normalized(),way,z)
	var turn=wrapf(atan2(-v.x,-v.z)-town.yaw,-PI,PI) if s>6. else 0.
	bank=lerpf(bank,clampf(-turn*1.4,-.8,.8),1.-exp(-dt*4.))
	flat=flat*Basis(Vector3.UP,bank)
	var tilt=up*Basis(Vector3.RIGHT,-.10)
	var goal=Basis(tilt.get_rotation_quaternion().slerp(flat.get_rotation_quaternion(),k))
	body=Basis(body.get_rotation_quaternion().slerp(goal.get_rotation_quaternion(),1.-exp(-dt*9.)))
	var size=rider.scale.y
	var sway=Vector3(sin(town.elapsed*.9)*.05,sin(town.elapsed*1.35)*.09,cos(town.elapsed*.7)*.05)*(1.-k)
	rider.basis=body.scaled_local(Vector3.ONE*size)
	rider.position=town.pos+Vector3.UP*.95+sway-body*Vector3(0,.95*size,0)
	var g=rider.get_meta("rig")
	var h=1.-k
	var b=sin(town.elapsed*1.3)*.04
	var both=smoothstep(60.,100.,s)
	var flap=sin(town.elapsed*23.)*.010*k
	# Hovering: chest out, one knee raised, arms loose. Flying: one fist forward, both at full speed.
	for row in [[0,Vector3.ZERO],[1,Vector3(.05*h+.07*k,0,0)],[2,Vector3(.06*h+.09*k,0,0)],[3,Vector3(-.05*h+.42*k,0,0)],[4,Vector3(-.06*h+.50*k,0,0)],
		[5,Vector3(lerpf(-.12+b,lerpf(-.22,3.0,both),k),0,lerpf(-.26,-.06,k))],[6,Vector3(lerpf(.32,.05,k)+flap,0,0)],[7,Vector3(.05,0,0)],
		[11,Vector3(lerpf(-.12-b,3.02,k),0,lerpf(.26,.05,k))],[12,Vector3(lerpf(.32,.04,k)+flap,0,0)],[13,Vector3(.05,0,0)],
		[8,Vector3(lerpf(.10+b,-.05,k),0,-.03)],[9,Vector3(lerpf(-.16,-.03,k)+flap,0,0)],[10,Vector3(lerpf(-.62,-1.0,k),0,0)],
		[14,Vector3(lerpf(.62+b,-.02,k),0,.03)],[15,Vector3(lerpf(-1.02,-.10,k)-flap,0,0)],[16,Vector3(lerpf(-.62,-1.0,k),0,0)]]: People.turn(g,row[0],row[1])
func view(cam):
	var s=v.length()
	var dt=town.get_process_delta_time()
	away=lerpf(away,clampf(s*.012,0.,1.3),1.-exp(-dt*3.))
	cam.basis=Basis.from_euler(Vector3(town.pitch,town.yaw,0))
	cam.position=town.pos+Vector3.UP*1.25+cam.basis.z*(4.4+away)+cam.basis.y*.55
	var y=town.land_y(cam.position)+.35
	if cam.position.y<y: cam.position.y=y
	cam.fov=lerpf(cam.fov,80.+clampf(s*.10,0.,13.),1.-exp(-dt*4.))
