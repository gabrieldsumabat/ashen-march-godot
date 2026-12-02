#!/bin/sh
# Speaks every line of SpeechBook in each of its voices with Piper (https://github.com/rhasspy/piper),
# into assets/voices/speech/<voice>/<kind>_<key>.wav, then imports them.
#   PIPER=<folder with piper.exe> PIPER_VOICES=<folder with the .onnx voices> sh tools/bake_speech.sh
# Piper and its voices are not kept in git; see assets/CREDITS.md for where they come from.
set -e
: "${PIPER:?set PIPER to the folder holding piper.exe}"
: "${PIPER_VOICES:?set PIPER_VOICES to the folder holding the .onnx voices}"
G="${GODOT:-/c/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe}"
LENGTH="${LENGTH:-0.9}"   # a little quicker than Piper reads: these are shouted, not read out
"$G" --headless --path . --import > /dev/null 2>&1   # so SpeechBook is known by name
"$G" --headless --path . -s res://tools/print_speech.gd | tr -d '\r' | grep '^LINE' | while IFS="$(printf '\t')" read -r _ model speaker out words; do
	mkdir -p "$(dirname "$out")"
	if [ "$speaker" -ge 0 ]; then
		printf '%s\n' "$words" | "$PIPER/piper.exe" --model "$PIPER_VOICES/$model.onnx" --speaker "$speaker" --length_scale "$LENGTH" --output_file "$out" > /dev/null 2>&1
	else
		printf '%s\n' "$words" | "$PIPER/piper.exe" --model "$PIPER_VOICES/$model.onnx" --length_scale "$LENGTH" --output_file "$out" > /dev/null 2>&1
	fi
	echo "$(basename "$(dirname "$out")")/$(basename "$out"): $words"
done
"$G" --headless --path . --import > /dev/null 2>&1
