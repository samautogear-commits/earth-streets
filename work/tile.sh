#!/bin/bash
cd "$(dirname "$0")"; W="$(pwd -W)"; o=$1; c=$2; w=$3; shift 3; ../../../2026-12-20/okay-2/work/Godot_console.exe --headless --path york --script ../tile.gd -- "$W/$o" $c $w $(for f in "$@"; do echo "$W/$f"; done) 2>&1 | grep -E "SCRIPT|at: res" | head -5
