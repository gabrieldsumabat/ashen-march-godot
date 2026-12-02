#!/bin/sh
# Runs a raid headless from one seed and prints what its fighters did (EV, BLOW, STUCK, TALLY).
# Every man rolls his own Dice, seeded from the raid's, so the same code prints the same lines:
# diff a run on the old code against one on the new to prove a change to the fighters changed
# nothing, or to see what it did change.
#   sh tools/replay.sh [seed] [seconds of raid]
G="${GODOT:-/c/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe}"
FPS=60
cd "$(dirname "$0")/.."
"$G" --headless --path . --import >/dev/null 2>&1
"$G" --headless --fixed-fps $FPS --quit-after $(( ${2:-120} * FPS )) --path . res://scenes/raid.tscn -- --no-save --seed=${1:-7} --trace 2>&1 \
	| grep -E '^(EV|BLOW|STUCK|TALLY)|SCRIPT ERROR' \
	| sed -E 's/, [0-9.]+ ms a frame all told//'
