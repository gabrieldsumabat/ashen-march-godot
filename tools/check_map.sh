#!/bin/sh
# Holds a built map to the rules every map must keep (MapRules): stands it up as a raid does and
# prints whatever breaks one. Leaves with 1 if anything did.
#   sh tools/check_map.sh [map id]
G="${GODOT:-/c/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe}"
cd "$(dirname "$0")/.."
"$G" --headless --path . --import >/dev/null 2>&1
OUT="$("$G" --headless --fixed-fps 60 --path . res://scenes/raid.tscn --quit-after 600 -- --still --rules ${1:+--map=$1} 2>&1)"
echo "$OUT" | grep -E '^RULE|SCRIPT ERROR'
echo "$OUT" | grep -q '^RULES .*: 0 broken'
