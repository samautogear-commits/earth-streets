# Draws badges, dials, screens and the plate for the Crown Victoria into one picture.
Add-Type -AssemblyName System.Drawing
$b=New-Object Drawing.Bitmap 2048,2048,([Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g=[Drawing.Graphics]::FromImage($b); $g.SmoothingMode='AntiAlias'; $g.TextRenderingHint='AntiAliasGridFit'; $g.InterpolationMode='HighQualityBicubic'
$g.Clear([Drawing.Color]::FromArgb(0,0,0,0))
function C($h,$a=255){ $v=[Convert]::ToInt32($h,16); [Drawing.Color]::FromArgb($a,($v -shr 16) -band 255,($v -shr 8) -band 255,$v -band 255) }
function Br($h,$a=255){ New-Object Drawing.SolidBrush (C $h $a) }
function Pen1($h,$w){ $p=New-Object Drawing.Pen (C $h),$w; $p.StartCap='Round'; $p.EndCap='Round'; $p.LineJoin='Round'; $p }
function Txt($t,$x,$y,$size,$h,$font='Bahnschrift',$style='Regular',$al='Center'){ $f=New-Object Drawing.Font $font,$size,([Drawing.FontStyle]$style),([Drawing.GraphicsUnit]::Pixel); $s=New-Object Drawing.StringFormat; $s.Alignment=$al; $s.LineAlignment='Center'; $g.DrawString($t,$f,(Br $h),[single]$x,[single]$y,$s) }
function Grad($x,$y,$w,$h,$a,$c){ New-Object Drawing.Drawing2D.LinearGradientBrush (New-Object Drawing.RectangleF $x,$y,$w,$h),(C $a),(C $c),90 }
# Oval badge
$g.FillEllipse((Grad 4 4 504 200 'f4f6f8' '6d7378'),4,4,504,200)
$g.FillEllipse((Grad 16 14 480 180 '10264f' '2a5ca8'),16,14,480,180)
$g.DrawEllipse((Pen1 'dfe4e8' 5),30,25,452,158)
$p=New-Object Drawing.Drawing2D.GraphicsPath
function Bz($n){ $p.StartFigure(); $q=for($i=0;$i -lt $n.Count;$i+=2){ New-Object Drawing.PointF ([single]$n[$i]),([single]$n[$i+1]) }; $p.AddBeziers([Drawing.PointF[]]$q) }
# F: top sweep, stem, cross stroke
Bz @(112,82, 96,60, 128,46, 172,52, 206,57, 232,60, 262,46)
Bz @(190,56, 178,84, 164,120, 138,140, 118,154, 92,146, 98,128, 102,118, 118,120, 120,130)
Bz @(140,100, 162,92, 184,98, 208,88)
# o
Bz @(238,96, 212,92, 200,126, 214,138, 232,150, 254,122, 248,104, 244,92, 232,96, 236,106, 244,116, 262,108, 272,98)
# r
Bz @(272,98, 284,92, 290,102, 284,116, 280,128, 276,138, 274,142)
Bz @(284,116, 294,98, 312,90, 320,102)
# d
Bz @(372,102, 352,86, 326,112, 330,132, 336,150, 362,134, 374,108, 384,84, 398,56, 412,44)
Bz @(374,108, 366,132, 370,146, 386,140, 400,134, 410,122, 418,112)
$g.DrawPath((Pen1 'f4f7fa' 11),$p)
# Lettering
$g.FillRectangle((Br '0b0c0e'),512,0,768,64); $g.DrawRectangle((Pen1 'aeb4b9' 3),516,4,760,56); Txt 'POLICE INTERCEPTOR' 896 35 60 'e9edf0' 'Bahnschrift SemiBold' 'Italic'
Txt 'CROWN VICTORIA' 898 98 68 '50565b' 'Bahnschrift SemiBold' 'Italic'; Txt 'CROWN VICTORIA' 896 96 68 'eef1f3' 'Bahnschrift SemiBold' 'Italic'
# Instrument cluster
$g.FillRectangle((Br '08090a'),0,256,1024,384)
function Dial($cx,$cy,$r,$max,$step,$mark,$num){ $g.FillEllipse((Grad ($cx-$r) ($cy-$r) (2*$r) (2*$r) '17191c' '0c0d0f'),$cx-$r,$cy-$r,2*$r,2*$r); $g.DrawEllipse((Pen1 '3b4045' 3),$cx-$r,$cy-$r,2*$r,2*$r)
 for($v=0;$v -le $max;$v+=$step){ $a=(135+270*$v/$max)*[Math]::PI/180; $big=($v % $mark) -eq 0; $i=$(if($big){.80}else{.87}); $g.DrawLine((Pen1 'e8eceb' $(if($big){4}else{2})),[single]($cx+[Math]::Cos($a)*$r*$i),[single]($cy+[Math]::Sin($a)*$r*$i),[single]($cx+[Math]::Cos($a)*$r*.95),[single]($cy+[Math]::Sin($a)*$r*.95)); if($big){ Txt "$([int]($v*$num))" ($cx+[Math]::Cos($a)*$r*.64) ($cy+[Math]::Sin($a)*$r*.64) ($r*.17) 'f3f6f4' 'Bahnschrift SemiBold' } } }
Dial 620 440 168 140 5 20 1; Txt 'MPH' 620 372 22 'aeb6b3'; Txt 'CERTIFIED CALIBRATION' 620 558 12 '9aa19e'
$g.FillRectangle((Br '10221c'),560,494,120,42); Txt '048 216' 620 516 27 '8df0c0' 'Consolas' 'Bold'
Dial 262 440 150 7 .5 1 1; Txt 'RPM x1000' 262 520 17 'aeb6b3'
foreach($q in @(@(892,350,'FUEL','E','F'),@(892,462,'TEMP','C','H'),@(892,574,'OIL','L','H'))){ $g.DrawArc((Pen1 'e8eceb' 4),$q[0]-70,$q[1]-36,140,110,200,140); Txt $q[2] $q[0] ($q[1]+16) 16 'aeb6b3'; Txt $q[3] ($q[0]-80) ($q[1]+18) 20 'f3f6f4'; Txt $q[4] ($q[0]+80) ($q[1]+18) 20 'f3f6f4'; $g.DrawLine((Pen1 'ff5a2a' 5),$q[0],$q[1]+30,$q[0]+18,$q[1]-28) }
Txt 'P  R  N  D  2  1' 440 606 26 'c9d0cd' 'Bahnschrift SemiBold'
# Radio
$g.FillRectangle((Br '15171a'),1024,256,512,256); $g.FillRectangle((Br '0b1a1c'),1150,280,260,70); Txt '98.1  FM' 1280 317 44 '7fe6d2' 'Consolas' 'Bold'
Txt 'AM/FM    CD    SEEK    SCAN    CLK' 1280 376 17 'd4d9d7'
for($i=0;$i -lt 6;$i++){ $g.FillRectangle((Br '2b2f34'),1062+$i*74,400,62,44); Txt "$($i+1)" (1093+$i*74) 424 24 'e8ecea' }
foreach($x in 1080,1480){ $g.FillEllipse((Br '26292e'),$x-34,280,68,68); $g.DrawLine((Pen1 'f0f3f1' 5),$x,314,$x+14,290) }
$g.FillRectangle((Br '070809'),1070,466,420,12)
# Climate
$g.FillRectangle((Br '15171a'),1536,256,512,256); foreach($x in 1630,1792,1954){ $g.FillEllipse((Br '272a2f'),$x-56,310,112,112); $g.DrawEllipse((Pen1 '4a5056' 4),$x-56,310,112,112); $g.DrawLine((Pen1 'f0f3f1' 7),$x,366,$x+26,322) }
Txt 'TEMP' 1630 452 22 'd4d9d7'; Txt 'FAN' 1792 452 22 'd4d9d7'; Txt 'MODE' 1954 452 22 'd4d9d7'
# Patrol laptop
$g.FillRectangle((Br '0a1420'),0,640,768,480); $g.FillRectangle((Br '15324f'),0,640,768,44); Txt 'UNIT 28   PATROL TERMINAL' 20 663 24 'dcecff' 'Bahnschrift' 'Regular' 'Near'; Txt '21:47' 740 663 24 'dcecff' 'Consolas' 'Regular' 'Far'
$g.FillRectangle((Br '0f2234'),16,700,440,404); $r=New-Object Random 5
for($i=0;$i -lt 9;$i++){ $g.DrawLine((Pen1 '35526b' 7),16,716+$i*48,456,700+$i*50); $g.DrawLine((Pen1 '35526b' 7),30+$i*52,700,20+$i*54,1104) }
$g.DrawLine((Pen1 '5fa8e6' 9),16,910,456,900); $g.FillEllipse((Br 'd2ff37'),226,890,24,24); $g.FillEllipse((Br 'ff4b3a'),338,796,18,18)
$rows='10-8  IN SERVICE','CALLS PENDING  2','TRAFFIC  YORK RD','WELFARE  WEST AV','PLATE CHECK','MESSAGES  4'
for($i=0;$i -lt 6;$i++){ $g.FillRectangle((Br $(if($i -eq 1){'5a2a22'}else{'142c42'})),472,700+$i*68,280,58); Txt $rows[$i] 486 (730+$i*68) 22 'e4f0fa' 'Bahnschrift' 'Regular' 'Near' }
# Plate
$g.FillRectangle((Br 'f2f3ee'),768,640,600,300); $g.FillRectangle((Br '1f3f86'),768,640,600,58); $g.FillRectangle((Br 'e8c23a'),768,894,600,46)
Txt 'PENNSYLVANIA' 1068 671 42 'ffffff' 'Bahnschrift SemiBold'; Txt 'ESG-2028' 1068 800 156 '1b2f63' 'Bahnschrift SemiBold Condensed' 'Bold'; Txt 'visitPA.com' 1068 918 30 '1b2f63' 'Bahnschrift'
$g.DrawRectangle((Pen1 '9aa0a4' 5),771,643,594,294); foreach($x in 830,1306){ foreach($y in 662,920){ $g.FillEllipse((Br '6a7074'),$x-9,$y-9,18,18) } }
# Tyre sidewall

# Light and siren switch box
$g.FillRectangle((Br '101214'),0,1120,768,256); $lab='VISOR','GRILLE','REAR','WIG-WAG','ALLEY L','ALLEY R'; $col='ff4438','4a8cff','ff4438','e8ecea','e8ecea','e8ecea'
for($i=0;$i -lt 6;$i++){ $g.FillRectangle((Br '24282c'),24+$i*82,1150,70,92); $g.FillRectangle((Br $col[$i]),40+$i*82,1160,38,9); Txt $lab[$i] (59+$i*82) 1212 14 'e8ecea' }
$g.FillEllipse((Br '24282c'),540,1140,180,180); $g.DrawLine((Pen1 'ff4438' 12),630,1230,684,1176); Txt 'RADIO' 560 1346 17 'cfd5d2'; Txt 'WAIL' 630 1346 17 'cfd5d2'; Txt 'YELP' 700 1346 17 'cfd5d2'
for($i=0;$i -lt 3;$i++){ $g.FillRectangle((Br '2c3035'),40+$i*150,1276,130,60) }; Txt 'AIR HORN' 105 1307 22 'e8ecea'; Txt 'MANUAL' 255 1307 22 'e8ecea'; Txt 'PA' 405 1307 22 'e8ecea'
$b.Save("$PSScriptRoot\york\vic_art.png"); $g.Dispose(); $b.Dispose(); "drawn"
