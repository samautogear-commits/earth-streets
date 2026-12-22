# Redraws the artwork, rebuilds the Crown Victoria and takes studio pictures.
$W=$PSScriptRoot; $G='C:/Users/Sam/Documents/Codex/2026-12-20/okay-2/work/Godot_console.exe'
& "$W\vic_art.ps1"
& $G --headless --path "$W\york" --import | Select-String 'ERROR' | Select-Object -First 5
& $G --headless --path "$W\york" -s "$W\vic_bake.gd" | Select-Object -Skip 2 -First 30
& $G --path "$W\york" -s "$W\vic_show.gd" -- @args | Select-Object -Skip 2 -First 20
