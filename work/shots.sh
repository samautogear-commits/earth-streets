#!/bin/bash
# shots.sh <prefix> <scenes> [<scenes> ...]   each group runs in its own window at the same time (pictures only; time frames with one group)
cd "$(dirname "$0")/york"; P=$1; shift; i=0
G="${GODOT:-../../../../2026-12-20/okay-2/work/Godot_console.exe}"
for s in "$@"; do timeout ${LIMIT:-100} "$G" --path . --audio-driver Dummy --script ../show_real.gd -- $P $s > ../$P.$i.log 2>&1 & i=$((i+1)); done; wait
grep -hE "SHOT|AT |SCRIPT ERROR|SHADER ERROR|Shader comp|Parse" ../$P.*.log | sort | uniq -c | sort -rn | cut -c1-230 | head -${N:-40}
