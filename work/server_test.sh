#!/bin/bash
# server_test.sh   rough treatment, then a restart: is the world still there? TMPD is a folder for its files
cd "$(dirname "$0")/york"; G=../../../../2026-12-20/okay-2/work/Godot_console.exe
rm -rf "$TMPD/ns2"; mkdir -p "$TMPD/ns2"; export APPDATA=$(cygpath -w "$TMPD/ns2")
stop(){ p=$(netstat -ano | grep "127.0.0.1:47712 .*LISTENING" | awk '{print $5}'); [ -n "$p" ] && taskkill //F //PID $p > /dev/null; }
for r in first second; do
"$G" --headless --path . -- --server --port=47712 > ../srv_$r.log 2>&1 & sleep 2
timeout 45 "$G" --headless --path . --script ../show_server.gd -- $r 2>&1 | grep -aE "PASS|FAIL|BAD|SCRIPT|at:.*res"
stop; done
grep -ahE "SCRIPT|ERROR|at:|ready" ../srv_*.log | sort | uniq -c | head
