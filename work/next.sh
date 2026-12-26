#!/bin/bash
# next.sh part[,part] [part[,part]...]   each argument runs at the same time in its own game with its own files
cd "$(dirname "$0")/york"; G=../../../../2026-12-20/okay-2/work/Godot_console.exe; T="${TMPD:?}"; i=0
for p in "$@"; do i=$((i+1)); d="$T/q$i"; mkdir -p "$d/Earth Streets Planet"; [ -d "$d/Earth Streets Planet/earth" ] || cp -r "$APPDATA/Earth Streets Planet/earth" "$d/Earth Streets Planet/"; rm -f "$d/Earth Streets Planet/"claude-qa*
 (APPDATA=$(cygpath -w "$d") timeout ${LIMIT:-100} "$G" ${HEAD:+--headless} --audio-driver Dummy --max-fps 60 --path . --script ../show_next.gd -- ${NAME:-x$i} "$p" --online-settings=off.cfg > ../next_$i.log 2>&1
 echo "=== $p"; grep -aE "PASS|FAIL|ERRORS|SCRIPT ERROR|SHOT|SAY|fps|Parse|at: .*(res://|gd:)" ../next_$i.log | uniq | head -${LINES1:-45} | cut -c1-260) & 
done; wait
