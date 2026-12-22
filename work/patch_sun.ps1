# One-time: the sun can never produce an out-of-range pixel. Already applied.
. (Join-Path $PSScriptRoot 'patchlib.ps1')
Read-Source 'sky.gdshader'
Set-Part 'float sun=LIGHT0_ENABLED?max(0.,dot(EYEDIR,LIGHT0_DIRECTION)):0.;' 'float sun=LIGHT0_ENABLED?clamp(dot(EYEDIR,LIGHT0_DIRECTION),0.,.99999):0.;'
Set-Part '		COLOR=c;
' '		COLOR=clamp(c,vec3(0.),vec3(9.));
'
Save-Source 'sky.gdshader'
'patched'
