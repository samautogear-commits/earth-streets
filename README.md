# Earth Streets 2028

**Developed by Sam Segal**

An open world you can walk, drive, fly and ride through, built on real map data. Windows, made with Godot 4.8.

![Undercover car at night](outputs/2028%20pictures/Undercover%20-%20cabin%20at%20night.png)

## Play it

1. Open [Releases](https://github.com/samautogear-commits/earth-streets/releases/latest).
2. Download **Earth-Streets-Setup.exe** and run it. It installs for you only, so it needs no administrator password.
3. To update later, press **F5** in the game, or Esc and then the update entry in Settings. The game asks GitHub for the newest release, checks the download, installs it and starts again. Your save is kept.

Windows may say "Windows protected your PC", because the installer is not signed with a paid certificate. If you downloaded it from the page above, choose *More info*, then *Run anyway*.

Prefer no installer? **Earth.Streets.2028.3.exe** on the same page is the whole game in one file.

## Controls

| Key | What it does |
| --- | --- |
| W A S D, mouse | Move, look |
| F | Get in, get out, open doors, board trains |
| K | Inside or outside view |
| Y | Jobs: taxi, delivery, street race |
| T | Travel anywhere |
| N / O | Radio / weather |
| U | Sound settings |
| H / Esc | Help / menu |
| **L / Z / Q** | In the undercover car: police lights / siren / air horn |
| W, mouse wheel | Plane: power, climb and descend |
| E / Q | Helicopter: up and down. F high in the air jumps out, Space opens the parachute |

The undercover 2011 Ford Crown Victoria Police Interceptor waits at the kerb by 100 York. Traffic pulls over for its police lights and siren. It is also first in the Garage (Tab), and Settings has an entry that brings it to you.

## What goes over the internet

- Map tiles for the place you are in, and the text of place searches.
- One request to GitHub when the game looks for an update.
- Live weather only if you turn it on. It sends the approximate map location to Open-Meteo.

## In this repository

- `work/york` - the current game. Open `project.godot` in Godot 4.8.
- `work/setup` - the installer, and the script that builds it.
- `work/york-backup-*` - earlier versions, kept as they were.
- `work/*.gd` - test and picture tools.
- `outputs` - pictures and older project downloads.

Map, terrain and weather credits: `work/york/Map credits.txt`.

Ford, Crown Victoria and Police Interceptor are trademarks of Ford Motor Company. This is a fan-made game with no connection to Ford or to any police department.
