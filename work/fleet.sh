#!/bin/bash
# fleet.sh <prefix> <sheet|big|list> [vehicles] [turn] [tilt] [zoom]
cd "$(dirname "$0")/york"; G="${GODOT:-../../../../2026-12-20/okay-2/work/Godot_console.exe}"
timeout ${LIMIT:-100} "$G" --path . --audio-driver Dummy --script ../fleet_show.gd -- "$@" 2>&1 | grep -vE "NavMesh|^ +at: (cleanup|_free)|Godot Engine|Vulkan|Earth tile|^$"
