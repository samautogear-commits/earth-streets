# Redraws the artwork, rebuilds the Crown Victoria and takes studio pictures.
$W=$PSScriptRoot; $G=$env:GODOT # full path of Godot_console.exe
& "$W\vic_art.ps1"
& $G --headless --path "$W\york" --import | Select-String 'ERROR' | Select-Object -First 5
& $G --headless --path "$W\york" --audio-driver Dummy -s "$W\vic_bake.gd" | Select-Object -Skip 2 -First 30
& $G --path "$W\york" --audio-driver Dummy -s "$W\vic_show.gd" -- @args | Select-Object -Skip 2 -First 20
