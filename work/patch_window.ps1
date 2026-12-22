# One-time: window glow lives in its own shader file. Already applied.
. (Join-Path $PSScriptRoot 'patchlib.ps1')
Read-Source 'town.gd'
$a=$script:text.IndexOf('	lit.material_override.shader=Shader.new()'); $b=$script:text.IndexOf('	lit.cast_shadow=',$a)
if($a -lt 0 -or $b -lt 0){ throw 'not found' }
$script:text=$script:text.Remove($a,$b-$a).Insert($a,"	lit.material_override.shader=load(`"res://lit_window.gdshader`")`n")
Save-Source 'town.gd'
'patched'
