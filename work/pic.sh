#!/bin/bash
# pic.sh name parts   one windowed run with its own files (graphics already prepared)
cd "$(dirname "$0")/york"; G=../../../../2026-12-20/okay-2/work/Godot_console.exe; d="${TMPD:?}/${SLOT:-q9}"
mkdir -p "$d/Earth Streets Planet"; [ -d "$d/Earth Streets Planet/earth" ] || cp -r "$APPDATA/Earth Streets Planet/earth" "$d/Earth Streets Planet/"; rm -f "$d/Earth Streets Planet/"claude-qa*
APPDATA=$(cygpath -w "$d") timeout ${LIMIT:-85} "$G" --max-fps 60 --path . --audio-driver Dummy --script ../show_next.gd -- "$1" "$2" --online-settings=off.cfg > ../pic_$1.log 2>&1
grep -aE "PASS|FAIL|ERRORS|SCRIPT ERROR|SHOT|SAY|gd:[0-9]|SHADER" ../pic_$1.log | uniq | head -${LINES1:-30} | cut -c1-300
