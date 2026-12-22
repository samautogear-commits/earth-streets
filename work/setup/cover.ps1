# Makes the installer's cover from two pictures of the undercover car (show_vic.gd, part poster): blue flash left, red flash right.
Add-Type -AssemblyName System.Drawing
$work=Split-Path $PSScriptRoot
$o=New-Object Drawing.Bitmap 1640,780; $g=[Drawing.Graphics]::FromImage($o); $g.InterpolationMode='HighQualityBicubic'; $g.SmoothingMode='AntiAlias'
$from=New-Object Drawing.Rectangle 210,120,880,419; $to=New-Object Drawing.Rectangle 0,0,1640,780
$a=[Drawing.Image]::FromFile((Join-Path $work 'vic_poster4.png')); $g.DrawImage($a,$to,$from,'Pixel'); $a.Dispose()
$shape=New-Object Drawing.Drawing2D.GraphicsPath
$shape.AddPolygon([Drawing.Point[]]@((New-Object Drawing.Point 980,0),(New-Object Drawing.Point 1640,0),(New-Object Drawing.Point 1640,780),(New-Object Drawing.Point 640,780)))
$g.SetClip($shape)
$a=[Drawing.Image]::FromFile((Join-Path $work 'vic_poster0.png')); $g.DrawImage($a,$to,$from,'Pixel'); $a.Dispose(); $g.ResetClip()
$jpeg=[Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
$q=New-Object Drawing.Imaging.EncoderParameters 1; $q.Param[0]=New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality),90L
$o.Save((Join-Path $PSScriptRoot 'picture.jpg'),$jpeg,$q); $g.Dispose(); $o.Dispose()
