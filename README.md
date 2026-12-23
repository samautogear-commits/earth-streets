# Earth Streets 2028

**Developed by Sam Segal**

An open world you can walk, drive, fly and ride through, built on real map data. Windows, made with Godot 4.8.

![A house street before and after 2028.5](outputs/2028%20pictures/2028.5%20-%20street.png)

![New pedestrians running from a car](outputs/2028%20pictures/2028.6%20-%20crowd.png)

![Undercover car at night](outputs/2028%20pictures/Undercover%20-%20cabin%20at%20night.png)

## Play it

1. Open [Releases](https://github.com/samautogear-commits/earth-streets/releases/latest).
2. Download **Earth-Streets-Setup.exe** and run it. It installs for you only, so it needs no administrator password.
3. To update later, press **Esc** and click the update button at the top of the menu. (Versions before 2028.4: press **F5**.) The game asks GitHub for the newest release, checks the download, installs it and starts again. Your save is kept.

Windows may say "Windows protected your PC", because the installer is not signed with a paid certificate. If you downloaded it from the page above, choose *More info*, then *Run anyway*.

Prefer no installer? **Earth.Streets.2028.12.exe** on the same page is the whole game in one file.

## Controls

| Key | What it does |
| --- | --- |
| W A S D, mouse | Move, look |
| F | Get in, get out, board trains (house doors open by themselves) |
| K | Inside or outside view |
| Y | Jobs: taxi, delivery, street race |
| T | Travel anywhere |
| N / O | Radio / weather |
| U | Sound settings |
| Hold left mouse | Mine: ground, grass, walls, trees, ore. With a gun or in the tank: fire |
| Right mouse | Place a block. With a gun: aim |
| C on foot | Crafting: pickaxes, torches, dynamite and more from what you mined |
| **Space twice** | Fly. W goes where you look, the mouse wheel sets the speed, let go to hover, Space twice again to stop |
| Esc | Pause; press again to go back, then resume |
| I | Inventory |
| Tab | Vehicles |
| / | Commands: `/set warp Jake`, `/warp Jake`, `/time`, `/weather`, `/season`, `/help` |
| H | Every control, by group |
| C | In a car: headlights automatic, on or off |
| **L / Z / Q** | In the undercover car: police lights / siren / air horn |
| W, mouse wheel | Plane: power, climb and descend |
| E / Q | Helicopter: up and down. F high in the air jumps out, Space opens the parachute |

The undercover 2011 Ford Crown Victoria Police Interceptor waits at the kerb by 100 York. Traffic pulls over for its police lights and siren. It has its own page in the Vehicles menu (Tab), with buttons to drive it, call it over and switch its lights and siren. The menu also has an Avatar page for your own character.

## Playing together

The game joins the shared world by itself when the server is on. **Esc**, then **Multiplayer**, shows who is playing, lets you change your name or jump to somebody, and switches multiplayer off. The server and the other players receive what they need to show you: where you are in the game, your character, vehicle, shots, digging and building, and the name you pick.

## Mining, vehicles and your character

Everything can be dug away, from lawns and roads to the walls of buildings, with caves, coal, copper, iron, gold and diamonds below ground. The vehicles are detailed models at real sizes, made to resemble real types.  Crashes dent, wreck and blow them up. The Character page has builds, faces, hair, clothes, capes, masks, glasses and more.

## People, and the Blood setting

Pedestrians react to danger, and cars and bullets knock them down with ragdoll physics. This includes graphic violence. **Esc**, then **Blood**, switches between Full, Less (no pools or severed limbs) and Off.

## Picture quality

The game has a real-looking sky with sunlight that changes through the day, clouds, rooms behind windows, mirrored car paint and relief on brick, roads and bark. **Esc**, then **Graphics**, switches between Low, Medium, High and Ultra. High is made for 60 pictures a second at 1080p on a GTX 1660 SUPER, and draws slightly smaller in very busy views to stay there. Pick Low or Medium on an older computer.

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

Map, terrain, weather and model credits: `work/york/Map credits.txt`.

Ford, Crown Victoria and Police Interceptor are trademarks of Ford Motor Company. All other vehicle names and emblems belong to their owners too. This is a fan-made game with no connection to any car maker or police department.
