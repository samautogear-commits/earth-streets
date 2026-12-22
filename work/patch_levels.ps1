# One-time: missing Settings icon, engine and bird levels. Already applied.
. (Join-Path $PSScriptRoot 'patchlib.ps1')
Read-Source 'town.gd'
Set-Part '"♪","◎","×","♬"][i]' '"♪","◎","×","★","♬"][i]'
Set-Part '[-21.,-15.,-13.][k]+[11.,7.,0.][k]*push' '[-13.,-10.,-10.][k]+[9.,6.,0.][k]*push'
Save-Source 'town.gd'
Read-Source 'life.gd'
Set-Part 'voice("birds",.30*quiet' 'voice("birds",.48*quiet'
Set-Part 'voice("night",.24*quiet' 'voice("night",.36*quiet'
Save-Source 'life.gd'
'patched'
