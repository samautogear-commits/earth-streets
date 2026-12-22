# Joins pictures into one sheet: sheet.ps1 <output.png> <picture> <picture> ...
param([string]$Out,[Parameter(ValueFromRemainingArguments=$true)][string[]]$In)
Add-Type -AssemblyName System.Drawing
$w=800; $h=450; $cols=2; $rows=[Math]::Ceiling($In.Count/$cols)
$b=New-Object Drawing.Bitmap ($w*$cols),($h*$rows); $g=[Drawing.Graphics]::FromImage($b); $g.InterpolationMode='HighQualityBicubic'
$font=New-Object Drawing.Font 'Segoe UI',14
for($i=0;$i -lt $In.Count;$i++){ $p=Join-Path $PSScriptRoot $In[$i]; if(Test-Path $p){ $im=[Drawing.Image]::FromFile($p); $x=($i%$cols)*$w; $y=[Math]::Floor($i/$cols)*$h; $g.DrawImage($im,$x,$y,$w,$h); $im.Dispose(); $g.DrawString($In[$i],$font,[Drawing.Brushes]::Yellow,$x+6,$y+4) } }
$b.Save((Join-Path $PSScriptRoot $Out)); $g.Dispose(); $b.Dispose()
