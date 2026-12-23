#!/bin/bash
# act.sh <prefix> <part[,part]> ...  each group side by side. HEAD=1: checks only, nothing drawn
cd "$(dirname "$0")/york"; P=$1; shift; i=0
rm -f ../$P[0-9].log
for s in "$@"; do timeout ${LIMIT:-75} ../../../../2026-12-20/okay-2/work/Godot_console.exe ${HEAD:+--headless --max-fps 60} --path . --script ../show_action.gd -- $P$i $s > ../$P$i.log 2>&1 & i=$((i+1)); done; wait
grep -hE "PASS|FAIL|SHOT|ERRORS|SCRIPT ERROR|SHADER ERROR|at: .*res://|^lane|INFO|AT " ../$P[0-9].log | sort | uniq -c | sort -rn | cut -c1-200 | head -${N:-60}
