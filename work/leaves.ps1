# Draws the original leaf atlas used by the trees: broadleaf spray (left), pine spray (right).
param([string]$Out)
Add-Type -AssemblyName System.Drawing
$bmp=New-Object Drawing.Bitmap 1024,512,([Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g=[Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode='AntiAlias'
$g.Clear([Drawing.Color]::FromArgb(0,120,130,100))
$r=New-Object Random 4127
function Add-Leaf($x,$y,$angle,$len,$wide,$lum){
	$s=$g.Save()
	$g.TranslateTransform($x,$y); $g.RotateTransform($angle)
	$p=New-Object Drawing.Drawing2D.GraphicsPath
	$p.AddBezier(0,0,$wide,(-$len*.25),($wide*.8),(-$len*.7),0,(-$len))
	$p.AddBezier(0,(-$len),(-$wide*.8),(-$len*.7),(-$wide),(-$len*.25),0,0)
	$c=[Drawing.Color]::FromArgb(255,[int]($lum*.93),$lum,[int]($lum*.78))
	$b=New-Object Drawing.SolidBrush $c
	$g.FillPath($b,$p)
	$half=New-Object Drawing.Drawing2D.GraphicsPath
	$half.AddBezier(0,0,$wide,(-$len*.25),($wide*.8),(-$len*.7),0,(-$len)); $half.CloseFigure()
	$sh=New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(46,20,35,10))
	$g.FillPath($sh,$half)
	$pen=New-Object Drawing.Pen ([Drawing.Color]::FromArgb(110,245,250,200)),1.3
	$g.DrawLine($pen,0,0,0,(-$len*.9))
	$g.Restore($s)
}
$twig=New-Object Drawing.Pen ([Drawing.Color]::FromArgb(255,112,96,70)),5
# Broadleaf: branching twigs, darker leaves first so lighter ones sit on top.
$tips=@()
for($i=0;$i -lt 15;$i++){
	$a=$i*24+$r.Next(-9,9); $l=110+$r.Next(0,112); $rad=$a*[Math]::PI/180
	$g.DrawLine($twig,256,256,[float](256+[Math]::Sin($rad)*$l),[float](256-[Math]::Cos($rad)*$l))
	$tips+=,@($a,$l)
}
for($layer=0;$layer -lt 2;$layer++){
	foreach($t in $tips){
		for($k=0;$k -lt 8;$k++){
			$rad=$t[0]*[Math]::PI/180; $d=$t[1]*(.16+.84*$k/7)
			$x=256+[Math]::Sin($rad)*$d+$r.Next(-13,13); $y=256-[Math]::Cos($rad)*$d+$r.Next(-13,13)
			$side=if(($k+$layer)%2){1}else{-1}
			Add-Leaf $x $y ($t[0]+$side*$r.Next(12,74)) ($r.Next(26,41)) ($r.Next(9,14)) ([int](92+$layer*62+$r.Next(0,84)))
		}
	}
}
# Pine: drooping sprays of needles.
for($layer=0;$layer -lt 3;$layer++){
	for($i=0;$i -lt 11;$i++){
		$a=$i*32.7+$layer*13+$r.Next(-6,6); $rad=$a*[Math]::PI/180; $l=160+$r.Next(0,45)
		$ex=768+[Math]::Sin($rad)*$l; $ey=256-[Math]::Cos($rad)*$l
		$g.DrawLine($twig,768,256,[float]$ex,[float]$ey)
		for($k=0;$k -lt 30;$k++){
			$f=$k/29; $bx=768+[Math]::Sin($rad)*$l*$f; $by=256-[Math]::Cos($rad)*$l*$f
			foreach($s in -1,1){
				$na=($a+$s*$r.Next(28,58))*[Math]::PI/180; $nl=$r.Next(26,44)
				$lum=105+$layer*36+$r.Next(0,50)
				$pen=New-Object Drawing.Pen ([Drawing.Color]::FromArgb(255,[int]($lum*.85),$lum,[int]($lum*.86))),4.2
				$g.DrawLine($pen,[float]$bx,[float]$by,[float]($bx+[Math]::Sin($na)*$nl),[float]($by-[Math]::Cos($na)*$nl))
			}
		}
	}
}
$g.Dispose()
$bmp.Save($Out,[Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
