# Looks for private details in everything that is, or will be, on GitHub. Reads only.
$R=Split-Path $PSScriptRoot; $env:Path="$env:ProgramFiles\Git\cmd;$env:Path"
Add-Type -AssemblyName System.IO.Compression.FileSystem
$pat='(?i)(ghp_[A-Za-z0-9]{20}|gho_[A-Za-z0-9]{20}|github_pat_\w{20}|sk-[A-Za-z0-9_-]{20}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30}|-----BEGIN [A-Z ]*PRIVATE KEY|[A-Za-z0-9._%+-]+@(gmail|yahoo|outlook|hotmail|icloud|aol)\.com|C:[\\/]{1,2}Users[\\/]{1,2}[A-Za-z0-9._-]+|password\s*[=:]\s*\S{6,}|\b\d{3}-\d{2}-\d{4}\b|\(?\b\d{3}\)?[ -]\d{3}-\d{4}\b)'
$latin=[Text.Encoding]::GetEncoding(28591)
function Show-Hits($label,$text){ $m=[regex]::Matches($text,$pat); if($m.Count){ $label; $m | ForEach-Object Value | Group-Object | Sort-Object Count -Descending | Select-Object -First 8 | ForEach-Object { "     $($_.Count)x $($_.Name)" } } }
Set-Location $R
"--- tracked files"
foreach($f in (git -c core.quotepath=off ls-files)){ $p=Join-Path $R $f; if((Test-Path -LiteralPath $p) -and $f -notmatch '\.(wav|zip|ico)$'){ Show-Hits "  $f" ($latin.GetString([IO.File]::ReadAllBytes($p))) } }
"--- inside zips"
foreach($z in Get-ChildItem "$R\outputs" -Filter *.zip){ $a=[IO.Compression.ZipFile]::OpenRead($z.FullName); foreach($e in $a.Entries){ if($e.Length -gt 0 -and $e.Length -lt 20MB){ $s=$e.Open(); $m=New-Object IO.MemoryStream; $s.CopyTo($m); $s.Dispose(); Show-Hits "  $($z.Name) > $($e.FullName)" ($latin.GetString($m.ToArray())) } }; $a.Dispose() }
"--- commit authors"
git log --all --format='%an <%ae>' | Sort-Object -Unique
"--- picture metadata"
Add-Type -AssemblyName System.Drawing
foreach($f in (git -c core.quotepath=off ls-files '*.png' '*.jpg')){ $i=[Drawing.Image]::FromFile((Join-Path $R $f)); $ids=$i.PropertyIdList | Where-Object {$_ -in 1,2,3,4,270,271,272,315,33432,36867}; if($ids){"  $f has $($ids -join ',')"}; $i.Dispose() }
"done"
