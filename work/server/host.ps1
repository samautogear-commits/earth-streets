# Keeps the shared world running on this PC and lets players in through a Cloudflare tunnel.
# The tunnel hides this PC's own internet address; no router or firewall setting is changed.
# host.ps1 [-Game <exe>] [-Tunnel <cloudflared.exe>] [-Once]
param([string]$Game="$PSScriptRoot\Earth Streets Server.exe",[string]$Tunnel="$PSScriptRoot\cloudflared.exe",[string]$Repo='samautogear-commits/earth-streets',[switch]$Once)
$ErrorActionPreference='Continue'
$log="$PSScriptRoot\host.log"; $out="$PSScriptRoot\tunnel.log"
function Write-Line($t){ "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $t" | Add-Content $log -Encoding utf8 }
# Only one copy at a time.
$first=$false; $lock=New-Object Threading.Mutex($true,'Local\EarthStreetsHost',[ref]$first); if(-not $first){ return }
function Publish-Address($url){
  # Posts where the server is on its own small branch, under the public no-reply name.
  $env:GH_PROMPT_DISABLED='1'
  gh api "repos/$Repo/git/ref/heads/server" --silent 2>$null
  if($LASTEXITCODE){
    $sha=gh api "repos/$Repo/git/ref/heads/main" -q .object.sha
    gh api "repos/$Repo/git/refs" -f ref=refs/heads/server -f sha=$sha --silent
  }
  $id=gh api "users/$($Repo.Split('/')[0])" -q .id; $who=$Repo.Split('/')[0]; $mail="$id+$who@users.noreply.github.com"
  $body=[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((@{url=$url;since=(Get-Date).ToUniversalTime().ToString('s')+'Z'} | ConvertTo-Json -Compress)))
  $a=@('-X','PUT',"repos/$Repo/contents/address.json",'-f','branch=server','-f','message=Server address','-f',"content=$body",'-f',"committer[name]=$who",'-f',"committer[email]=$mail",'-f',"author[name]=$who",'-f',"author[email]=$mail",'--silent')
  $old=gh api "repos/$Repo/contents/address.json?ref=server" -q .sha 2>$null
  if(-not $LASTEXITCODE -and $old){ $a+=@('-f',"sha=$old") }
  gh api @a
  return ($LASTEXITCODE -eq 0)
}
$world=$null; $pipe=$null; $said=''
try{
  while($true){
    if($null -eq $world -or $world.HasExited){
      $world=Start-Process $Game -ArgumentList '--headless','--','--server' -WindowStyle Hidden -PassThru; Write-Line "World started, $($world.Id)"
      Start-Sleep 3
    }
    if($null -eq $pipe -or $pipe.HasExited){
      Remove-Item $out -ErrorAction SilentlyContinue
      $pipe=Start-Process $Tunnel -ArgumentList 'tunnel','--no-autoupdate','--url','http://127.0.0.1:47620','--logfile',"`"$out`"" -WindowStyle Hidden -PassThru; Write-Line "Tunnel started, $($pipe.Id)"
      $url=''; for($i=0;$i -lt 40 -and -not $url;$i++){ Start-Sleep 1; if(Test-Path $out){ $m=[regex]::Match((Get-Content $out -Raw),'https://([a-z0-9-]+\.trycloudflare\.com)'); if($m.Success){ $url="wss://$($m.Groups[1].Value)" } } }
      if(-not $url){ Write-Line 'No tunnel address yet, trying again'; Stop-Process -Id $pipe.Id -ErrorAction SilentlyContinue; $pipe=$null; Start-Sleep 20; continue }
      $said=''
    }
    if($url -ne $said){ if(Publish-Address $url){ $said=$url; Write-Line "Address posted" } else { Write-Line 'Could not post the address, trying again' } }
    if($Once){ break }
    Start-Sleep 15
  }
} finally { if(-not $Once){ foreach($p in $pipe,$world){ if($p -and -not $p.HasExited){ Stop-Process -Id $p.Id } } }; $lock.ReleaseMutex() }
