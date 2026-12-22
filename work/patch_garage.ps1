# One-time: the Crown Victoria is in the Garage under its own name. Already applied.
. (Join-Path $PSScriptRoot 'patchlib.ps1')
Read-Source 'town.gd'
Set-Part '	for i in fleet.size():
		var fam=fleet[i][1]
' '	entries[0].append(["2011 Ford Crown Victoria",-7,"Cars","4a545c"])
	for i in fleet.size():
		var fam=fleet[i][1]
'
Set-Part '			var n=customize(i,pos,yaw)
			ride=cars.size()-1
' '			# There is one undercover car, so choosing it brings that one here.
			var n=vic_car() if i==-7 else null
			if n==null: n=customize(i,pos,yaw)
			else:
				n.position=pos
				n.rotation=Vector3(0,yaw,0)
			ride=cars.find(n)
'
Set-Part '"Stop job","Undercover car",' '"Stop job","Undercover Crown Vic",'
Set-Part 'note("Undercover car delivered' 'note("Crown Vic delivered'
Save-Source 'town.gd'
$p=Join-Path $PSScriptRoot 'show_sound2.gd'; $t=[IO.File]::ReadAllText($p).TrimEnd()
if($t -notmatch 'func garage'){ [IO.File]::WriteAllText($p,$t+"
func garage():
	town.open_grid(0)
	await frames(5)
	town.ui.visible=true
	await frames(3)
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(`"res://../n28_garage.png`"))
	var count=town.cars.size()
	ok(`"first in the Garage`",town.filtered[0][0]==`"2011 Ford Crown Victoria`")
	town.choose(town.filtered[0])
	await frames(5)
	ok(`"driving it`",town.my_vic()!=null and town.cars.size()==count,`"%d cars  %s`"%[town.cars.size(),town.message])
	town.interact()
	await frames(3)
	ok(`"got out`",town.ride<0)
	town.open_grid(0)
	town.choose(town.filtered[3])
	await frames(3)
	ok(`"other cars still work`",town.ride==town.cars.size()-1 and town.my_vic()==null and town.cars.size()==count+1)
".Replace("`r`n","`n")) }
'patched'
