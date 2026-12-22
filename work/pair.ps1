# pair.ps1 <before.png> <after.png> <out.png>   two pictures side by side with labels
param([string]$Before,[string]$After,[string]$Out)
Add-Type -AssemblyName System.Drawing
$b=New-Object Drawing.Bitmap 1920,560; $g=[Drawing.Graphics]::FromImage($b); $g.InterpolationMode='HighQualityBicubic'; $g.Clear([Drawing.Color]::FromArgb(18,22,26))
$f=New-Object Drawing.Font 'Segoe UI',20,([Drawing.FontStyle]::Bold),([Drawing.GraphicsUnit]::Pixel)
$x=0; foreach($r in @($Before,'Before (2028.4)'),@($After,'After (2028.5)')){ $i=[Drawing.Image]::FromFile((Resolve-Path -LiteralPath $r[0])); $g.DrawImage($i,$x,0,956,538); $i.Dispose(); $g.FillRectangle((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(170,0,0,0))),$x+12,494,196,34); $g.DrawString($r[1],$f,[Drawing.Brushes]::White,$x+22,498); $x+=964 }
$c=$b.Clone((New-Object Drawing.Rectangle 0,0,1920,538),$b.PixelFormat); $c.Save($Out,[Drawing.Imaging.ImageFormat]::Png)
