# Saves a picture of the installer window without installing anything: window_picture.ps1 <setup exe> <png>
param([string]$Setup,[string]$Png)
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
$asm=[Reflection.Assembly]::LoadFile($Setup)
$any=[Reflection.BindingFlags]'Public,NonPublic,Instance,Static'
$job=[Activator]::CreateInstance($asm.GetType('Installer'),$true)
$f=[Activator]::CreateInstance($asm.GetType('SetupWindow'),$any,$null,@($job,0),$null)
$f.StartPosition='Manual'; $f.Location=New-Object Drawing.Point -3000,-3000; $f.ShowInTaskbar=$false; $f.Show(); [Windows.Forms.Application]::DoEvents()
$p=New-Object Drawing.Bitmap $f.Width,$f.Height; $f.DrawToBitmap($p,(New-Object Drawing.Rectangle 0,0,$f.Width,$f.Height)); $p.Save($Png); $f.Close()
