# One-time: cars line up with the road when they pull over. Already applied.
. (Join-Path $PSScriptRoot 'patchlib.ps1')
Read-Source 'traffic.gd'
Set-Part '	if move.length()>.004: d.dir=d.dir.lerp(move.normalized(),1.-exp(-dt*7.)).normalized()
' '	if move.length()>.004: d.dir=d.dir.lerp(move.normalized(),1.-exp(-dt*7.)).normalized()
	# Sliding to the edge must not leave the nose pointing at the kerb.
	if d.aside>.01 and d.dir.dot(here[1])>.6: d.dir=d.dir.lerp(here[1],1.-exp(-dt*(6.+16.*d.aside))).normalized()
'
Save-Source 'traffic.gd'
$p=Join-Path $PSScriptRoot 'show_yield.gd'; $t=[IO.File]::ReadAllText($p)
$t=$t.Replace("	var calm=0`n","	var calm=0`n	var bent=0.`n").Replace("			slow=minf(slow,d.v)`n","			slow=minf(slow,d.v)`n			for o in town.traffic1.drivers:`n				if o.on and o.aside>.98 and o.v<.3 and town.chunks.has(o.id):`n					var lane=town.traffic1.lane_point(town.chunks[o.id][0],o)[1]`n					if absf(o.dir.dot(lane))>.5: bent=maxf(bent,rad_to_deg(acos(clampf(o.dir.dot(lane),-1.,1.))))`n")
$t=$t.TrimEnd()+"`n	ok(`"parked straight`",bent<8.,`"%.0f degrees at most`"%bent)`n"
[IO.File]::WriteAllText($p,$t)
'patched'
