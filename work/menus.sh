#!/bin/bash
# menus.sh [keys|pictures|stage]...   the key test and the menu pictures, side by side, each with its own files and never online
cd "$(dirname "$0")/york"; G=../../../../2026-12-20/okay-2/work/Godot_console.exe; T="${TMPD:?}"; i=0
for p in ${@:-keys pictures stage}; do i=$((i+1)); d="$T/m$i"; mkdir -p "$d/Earth Streets Planet"; [ -d "$d/Earth Streets Planet/earth" ] || cp -r "$APPDATA/Earth Streets Planet/earth" "$d/Earth Streets Planet/"
 H=; [ "$p" = keys ] && H=--headless
 (APPDATA=$(cygpath -w "$d") timeout ${LIMIT:-75} "$G" $H --path . --audio-driver Dummy --script ../show_menus.gd -- m $p --online-settings=off.cfg > ../m_$p.log 2>&1) & done; wait
for p in ${@:-keys pictures stage}; do grep -ahE "FAIL|SCRIPT ERROR|SHADER ERROR|Parse|at: .*res://|DONE" ../m_$p.log; done | sort | uniq -c | head -50
[ -f ../m_keys.log ] && grep -ac PASS ../m_keys.log
