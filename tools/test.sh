#!/bin/sh
# Runs the logic tests headless. Re-imports first so new class_name scripts are registered.
#   sh tools/test.sh [filter]
G="${GODOT:-/c/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe}"
cd "$(dirname "$0")/.."
"$G" --headless --path . --import >/dev/null 2>&1
if [ -n "$1" ]; then
	"$G" --headless --path . -s res://tests/run_tests.gd -- --filter="$1"
else
	"$G" --headless --path . -s res://tests/run_tests.gd
fi
