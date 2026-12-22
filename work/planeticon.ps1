Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class IconWriter {
[DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)] public static extern IntPtr BeginUpdateResource(string file, bool wipe);
[DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)] public static extern bool UpdateResource(IntPtr h,IntPtr t,IntPtr n,ushort lang,byte[] data,int len);
[DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)] public static extern bool EndUpdateResource(IntPtr h,bool discard);
}
"@
$png=[IO.File]::ReadAllBytes("$PSScriptRoot\planet.png")
$size=[BitConverter]::GetBytes([int]$png.Length)
[byte[]]$header=@(0,0,1,0,1,0,0,0,0,0,1,0,32,0)+$size
[byte[]]$group=$header+@(1,0)
[IO.File]::WriteAllBytes("$PSScriptRoot\Planet.ico", [byte[]]($header+@(22,0,0,0)+$png))
$h=[IconWriter]::BeginUpdateResource("$PSScriptRoot\planet-template.exe",$false)
$id=[Runtime.InteropServices.Marshal]::StringToHGlobalUni("GODOT_ICON")
foreach($locale in @(1033)){
 [IconWriter]::UpdateResource($h,3,1,$locale,$png,$png.Length)
 [IconWriter]::UpdateResource($h,14,$id,$locale,$group,$group.Length)
}
[IconWriter]::EndUpdateResource($h,$false)


