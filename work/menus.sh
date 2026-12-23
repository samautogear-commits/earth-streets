#!/bin/bash
# menus.sh   the key test and the menu pictures, side by side; stops early if the code does not compile
cd "$(dirname "$0")/york"; G=../../../../2026-12-20/okay-2/work/Godot_console.exe
timeout 60 "$G" --headless --path . --import 2>&1 | grep -E "Parse|SCRIPT|SHADER ERROR" -A1 | head -8 | grep . && exit 1
for p in ${@:-keys pictures stage}; do timeout 100 "$G" --path . --script ../show_menus.gd -- m $p > ../m_$p.log 2>&1 & done; wait
for p in ${@:-keys pictures stage}; do grep -hE "FAIL|SCRIPT ERROR|SHADER ERROR|Parse|at: .*res://|DONE" ../m_$p.log; done | sort | uniq -c | head -50
grep -c PASS ../m_keys.log
