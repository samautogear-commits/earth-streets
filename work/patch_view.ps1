# One-time: outside train view follows the train and rises over buildings. Already applied.
. (Join-Path $PSScriptRoot 'patchlib.ps1')
Read-Source 'town.gd'
Set-Part '			cam.basis=Basis.from_euler(Vector3(clampf(pitch-.12,-1.2,.3),yaw+look+.5,0))
			cam.position=pos+cam.basis.z*27.+Vector3.UP*4.
			cam.position.y=maxf(cam.position.y,land_y(cam.position)+1.5)' '			cam.basis=Basis.from_euler(Vector3(clampf(pitch-.12,-1.2,.3),atan2(b.z.x,b.z.z)+look+.24,0))
			cam.position=pos+cam.basis.z*30.+Vector3.UP*5.
			cam.position.y=maxf(cam.position.y,land_y(cam.position)+1.5)
			for i in 14:
				if blocked(cam.position-Vector3.UP): cam.position.y+=2.
			cam.look_at(pos+Vector3.UP*2.5)'
Save-Source 'town.gd'
'patched'
