#!/bin/bash
# bake_all.sh : remakes every vehicle in york/fleet, five at a time
cd "$(dirname "$0")/york"; G=../../../../2026-12-20/okay-2/work/Godot_console.exe
for i in 0 1 2 3 4; do timeout 170 $G --headless --path . --script ../bake_fleet.gd -- $((i*33)) 33 > ../bake_$i.log 2>&1 & done; wait; grep -h "BAD\|ERROR" ../bake_?.log | head; echo baked
