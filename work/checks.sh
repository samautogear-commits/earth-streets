#!/bin/bash
# checks.sh <tool:part> ...   runs the game's own checks side by side without drawing, so they do not fight over the graphics card
cd "$(dirname "$0")/york"; G="${GODOT:-../../../../2026-12-20/okay-2/work/Godot_console.exe}"
for t in "$@"; do f=${t%%:*}; p=${t##*:}; ( s=$SECONDS; timeout ${LIMIT:-110} "$G" --headless ${PACE:---max-fps 60} --path . --script ../$f.gd -- chk $p > ../chk_$p.log 2>&1; echo "== $p exit $? $((SECONDS-s))s" >> ../chk_$p.log ) & done; wait
for t in "$@"; do grep -hE "PASS|FAIL|SCRIPT ERROR|^ +at: .*res://|^==" ../chk_${t##*:}.log | sort | uniq -c | cut -c1-170; done
