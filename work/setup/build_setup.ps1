# Packs the finished game into Earth-Streets-Setup.exe with the C# compiler that comes with Windows.
# build_setup.ps1 [-Game <exe>] [-Out <setup exe>] [-Version <x.y>]
param([string]$Game,[string]$Out,[string]$Version)
$ErrorActionPreference='Stop'
$work=Split-Path $PSScriptRoot; $outputs=Join-Path (Split-Path $work) 'outputs'
if(-not $Game){ $Game=Join-Path $outputs 'Earth Streets 2028.10.exe' }
if(-not $Out){ $Out=Join-Path $outputs 'Earth-Streets-Setup.exe' }
if(-not $Version){ $Version=[regex]::Match([IO.File]::ReadAllText((Join-Path $work 'york\updater.gd')),'const VERSION="([\d.]+)"').Groups[1].Value }
$tmp=Join-Path ([IO.Path]::GetTempPath()) ('es-setup-'+[guid]::NewGuid().ToString('N')); New-Item -ItemType Directory $tmp | Out-Null
$csc=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'; $icon=Join-Path $outputs 'Earth Streets.ico'
$i=[IO.File]::OpenRead($Game); $o=[IO.File]::Create("$tmp\game"); $z=New-Object IO.Compression.GZipStream($o,[IO.Compression.CompressionLevel]::Optimal); $i.CopyTo($z,1MB); $z.Dispose(); $o.Dispose(); $size=$i.Length; $i.Dispose()
[IO.File]::WriteAllText("$tmp\size","$size"); [IO.File]::WriteAllText("$tmp\version",$Version)
[IO.File]::WriteAllText("$tmp\sha256",(Get-FileHash $Game -Algorithm SHA256).Hash.ToLower())
$c=New-Object Text.StringBuilder; foreach($f in (Join-Path $work 'york\Map credits.txt'),(Join-Path $outputs 'Engine credits.txt')){ if(Test-Path $f){ [void]$c.AppendLine([IO.File]::ReadAllText($f)); [void]$c.AppendLine() } }
[IO.File]::WriteAllText("$tmp\credits","Earth Streets - Developed by Sam Segal`r`n`r`n"+$c.ToString())
$refs='/r:System.dll','/r:System.Drawing.dll','/r:System.Windows.Forms.dll','/r:System.Core.dll'
$ver="[assembly: System.Reflection.AssemblyVersion(`"$Version.0.0`")][assembly: System.Reflection.AssemblyFileVersion(`"$Version.0.0`")]"; [IO.File]::WriteAllText("$tmp\Version.cs",$ver)
& $csc /nologo /target:winexe /optimize /platform:anycpu /define:UNINSTALL "/win32icon:$icon" $refs "/out:$tmp\Uninstall.exe" (Join-Path $PSScriptRoot 'Setup.cs') "$tmp\Version.cs"; if($LASTEXITCODE){ throw 'uninstaller did not build' }
& $csc /nologo /target:winexe /optimize /platform:anycpu "/win32icon:$icon" $refs "/res:$tmp\game,game" "/res:$tmp\size,size" "/res:$tmp\version,version" "/res:$tmp\sha256,sha256" "/res:$tmp\credits,credits" "/res:$tmp\Uninstall.exe,uninstall" "/res:$(Join-Path $PSScriptRoot 'picture.jpg'),picture" "/out:$Out" (Join-Path $PSScriptRoot 'Setup.cs') "$tmp\Version.cs"; if($LASTEXITCODE){ throw 'installer did not build' }
foreach($f in 'game','size','version','sha256','credits','Version.cs','Uninstall.exe'){ Remove-Item -LiteralPath "$tmp\$f" }; Remove-Item -LiteralPath $tmp
"$Out  version $Version  $([Math]::Round((Get-Item $Out).Length/1MB)) MB"
