#!/bin/sh
# Speaks every line of SpeechBook in each of its voices with Piper (https://github.com/rhasspy/piper),
# into assets/voices/speech/<voice>/<kind>_<key>.wav, shouts them (Shout), then imports them.
#   sh tools/bake_speech.sh   (Piper in C:/Tools/piper, its voices in C:/Tools/piper/voices; or set
#                              PIPER and PIPER_VOICES)
# Piper and its voices are not kept in git; see assets/CREDITS.md for where they come from.
set -e
PIPER="${PIPER:-/c/Tools/piper}"
PIPER_VOICES="${PIPER_VOICES:-$PIPER/voices}"
G="${GODOT:-/c/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe}"
LENGTH="${LENGTH:-0.82}"   # quicker than Piper reads: these are shouted, not read out
VARY="--noise_scale 0.85 --noise_w 1.0"   # a less even delivery than a reading
"$G" --headless --path . --import > /dev/null 2>&1   # so SpeechBook is known by name
"$G" --headless --path . -s res://tools/print_speech.gd | tr -d '\r' | grep '^LINE' | while IFS="$(printf '\t')" read -r _ model speaker out words; do
	mkdir -p "$(dirname "$out")"
	if [ "$speaker" -ge 0 ]; then
		printf '%s\n' "$words" | "$PIPER/piper.exe" --model "$PIPER_VOICES/$model.onnx" --speaker "$speaker" --length_scale "$LENGTH" $VARY --output_file "$out" > /dev/null 2>&1
	else
		printf '%s\n' "$words" | "$PIPER/piper.exe" --model "$PIPER_VOICES/$model.onnx" --length_scale "$LENGTH" $VARY --output_file "$out" > /dev/null 2>&1
	fi
	echo "$(basename "$(dirname "$out")")/$(basename "$out"): $words"
done
# read calmly by Piper, then shouted (Shout)
"$G" --headless --path . -s res://tools/shout_speech.gd 2>&1 | grep -i "shouted"
"$G" --headless --path . --import > /dev/null 2>&1
