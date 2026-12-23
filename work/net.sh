#!/bin/bash
# net.sh   one server and two games on this PC, each with its own files. Pictures: net_net.png
cd "$(dirname "$0")/york"; G=../../../../2026-12-20/okay-2/work/Godot_console.exe; T="${TMPD:?}"; P=${PORT:-47711}
rm -rf "$T/nsrv"; mkdir -p "$T/nsrv" "$T/na" "$T/nb"
for d in na nb; do [ -d "$T/$d/Earth Streets Planet/earth" ] || { mkdir -p "$T/$d/Earth Streets Planet"; cp -r "$APPDATA/Earth Streets Planet/earth" "$T/$d/Earth Streets Planet/"; }; rm -f "$T/$d/Earth Streets Planet/"claude-qa*; done
APPDATA=$(cygpath -w "$T/nsrv") timeout 115 "$G" --headless --path . -- --server --port=$P > ../net_server.log 2>&1 & S=$!
sleep 2
APPDATA=$(cygpath -w "$T/na") timeout 108 "$G" --headless --max-fps 60 --path . --script ../show_net.gd -- net act --join=ws://127.0.0.1:$P --online-settings=qa.cfg > ../net_a.log 2>&1 & A=$!
sleep ${GAP:-3}
APPDATA=$(cygpath -w "$T/nb") timeout 105 "$G" ${HEAD:+--headless} --max-fps 60 --path . --script ../show_net.gd -- net watch --join=ws://127.0.0.1:$P --online-settings=qa.cfg > ../net_b.log 2>&1 & B=$!
wait $A $B; sleep 1; kill $S 2>/dev/null
for f in server a b; do echo "--- $f"; grep -aE "PASS|FAIL|SERVER|ERRORS|SCRIPT ERROR|SHOT|at: .*res://" ../net_$f.log | uniq -c | head -40 | cut -c1-190; done
