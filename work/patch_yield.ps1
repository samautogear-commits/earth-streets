# One-time: traffic pulls over for police lights as well as the siren. Already applied.
. (Join-Path $PSScriptRoot 'patchlib.ps1')
Read-Source 'traffic.gd'
Set-Part '	return [a+dir*d.s+Vector2(-dir.y,dir.x)*(shift+d.aside*1.5),dir,w]' '	# Pulled over: right up to the edge. A car in the inner lane only makes room beside the outer one.
	var inner=w>=12. and shift>0. and d.n.get_instance_id()%2
	var over=1.2 if inner else clampf(w*.5-1.05-shift,.6,3.6)
	return [a+dir*d.s+Vector2(-dir.y,dir.x)*(shift+smoothstep(0.,1.,d.aside)*over),dir,w]
func gives_way(d,me):
	# Does this driver see the undercover car coming?
	var cop=town.my_vic()
	if cop==null or not (cop.lights_on or cop.siren_on): return false
	var q=me-town.pos
	if absf(q.y)>8.: return false
	q.y=0.
	if cop.siren_on and q.length()<75.: return true
	if not cop.lights_on: return false
	var way=town.forward()
	var ahead=q.dot(way)
	var aside1=absf(q.x*way.z-q.z*way.x)
	# Passed already: carry on driving.
	if ahead<-9. or aside1>7.+maxf(0.,ahead)*.16: return false
	# Standing still with the lights on is a traffic stop: only the car right in front stays.
	if absf(town.speed)<1.5: return ahead>0. and ahead<20. and aside1<6. and Vector2(way.x,way.z).dot(d.dir)>.6
	return ahead<clampf(45.+absf(town.speed)*2.4,45.,130.)
func in_junction(c,d):
	var a=c.control[d.path[0]]
	var b=c.control[d.path[1]]
	if a!=null and d.s<a.r+2.5: return true
	return b!=null and c.verts[d.path[0]].distance_to(c.verts[d.path[1]])-d.s<b.r+1.'
Set-Part '	# Everyone pulls over for a siren.
	var cop=town.my_vic()
	var yield_now=cop!=null and cop.siren_on and me.distance_to(town.pos)<75.
	d.aside=move_toward(d.aside,1. if yield_now else 0.,dt*.75)
	if yield_now:
		want=minf(want,4.5*(1.-d.aside))
		d.stuck=0.
' '	# Everyone pulls over for police lights and sirens.
	if gives_way(d,me):
		d.stuck=0.
		var room=true
		if d.aside<.35:
			# Roll on slowly past a junction or a parked car, then pull in.
			var edge=me+dir*4.+Vector3(-d.dir.y,0,d.dir.x)*clampf(here[2]*.5-2.,1.,3.6)
			room=not in_junction(c,d) and town.parked_at(edge,2.6)==null
		d.hold=d.get("hold",0.)+dt if not room else 0.
		if room or d.hold>5.:
			d.aside=move_toward(d.aside,1.,dt*.9)
			want=minf(want,7.*(1.-d.aside))
		else: want=minf(want,6.)
	else:
		# Wait a moment, then pull out again.
		d.hold=0.
		d.aside=move_toward(d.aside,0.,dt*.55)
		if d.aside>.8: want=minf(want,1.5)
'
Save-Source 'traffic.gd'
Read-Source 'updater.gd'
Set-Part 'VERSION="2028.2"' 'VERSION="2028.3"'
Save-Source 'updater.gd'
'patched'
