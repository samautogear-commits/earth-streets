$ErrorActionPreference='Stop'
$y=Join-Path $PSScriptRoot 'york'
$script:text=''
function Read-Source($f){ $script:text=[IO.File]::ReadAllText("$y\$f").Replace("`r`n","`n") }
function Save-Source($f){ [IO.File]::WriteAllText("$y\$f",$script:text.Replace("`n","`r`n")) }
function Set-Part($old,$new){
	$old=$old.Replace("`r`n","`n"); $new=$new.Replace("`r`n","`n")
	$i=$script:text.IndexOf($old)
	if($i -lt 0 -or $script:text.IndexOf($old,$i+1) -ge 0){ throw "Not exactly one match: $($old.Substring(0,[Math]::Min(90,$old.Length)))" }
	$script:text=$script:text.Remove($i,$old.Length).Insert($i,$new)
}
function Set-Function($name,$next,$new){
	$a=$script:text.IndexOf("`nfunc $name("); $b=$script:text.IndexOf("`n$next",$a+1)
	if($a -lt 0 -or $b -lt 0){ throw "Function not found: $name" }
	$script:text=$script:text.Remove($a+1,$b-$a-1).Insert($a+1,$new.Replace("`r`n","`n").TrimEnd()+"`n").Replace("`n`n`n`n","`n`n")
}

