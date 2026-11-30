#!/bin/sh
# Pictures of every forged piece (WornDb.PIECES) for review, into shots/wardrobe/:
#   <piece>.png      the piece alone on a plainly dressed man: front, three-quarter and back
#   _heads.png, _bodies_1.png, _bodies_2.png, _legs.png   every piece of a slot side by side
#   sh tools/wardrobe_sheet.sh [piece ...]    (no pieces named: all of them, and the line-ups)
G="${GODOT:-/c/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe}"
cd "$(dirname "$0")/.."
OUT=shots/wardrobe
shot() { "$G" --path . res://scenes/body_check.tscn -- --no-save --wait=40 "$@" 2>&1 | grep -i "script error"; }
slot_of() { grep "^	\"$1\": {\"slot\"" systems/items/worn_db.gd | sed 's/.*"slot": "\([a-z]*\)".*/\1/'; }
pieces_of() { grep "^	\"[a-z_]*\": {\"slot\": \"$1\"" systems/items/worn_db.gd | sed 's/^	"\([a-z_]*\)".*/\1/'; }
outfit() {   # the piece with plain clothes in the other slots
	case "$(slot_of "$1")" in
		head) echo "$1+gambeson+trousers_shoes" ;;
		body) echo "$1+trousers_shoes" ;;
		legs) echo "$1+leather_jack" ;;
	esac
}
frame() {   # zoom and height for a slot
	case "$1" in
		head) echo "--zoom=3.6 --height=1.5" ;;
		body) echo "--zoom=1.9 --height=1.05" ;;
		legs) echo "--zoom=2.3 --height=0.6" ;;
	esac
}
ALL="$*"
[ -z "$ALL" ] && ALL="$(pieces_of head) $(pieces_of body) $(pieces_of legs)"
for p in $ALL; do
	o=$(outfit "$p")
	shot --clips=A_TPose,fm/sword_guard,fm/sword_guard --at=0.1 --turns=0,35,165 --outfits="$o,$o,$o" $(frame "$(slot_of "$p")") --shot=$OUT/$p.png
	echo "$p"
done
[ -n "$*" ] && exit 0
lineup() {   # name, slot, pieces...
	name=$1; slot=$2; shift 2
	clips=""; outfits=""
	for p in "$@"; do clips="$clips,fm/sword_guard"; outfits="$outfits,$(outfit "$p")"; done
	shot --clips="${clips#,}" --at=0.1 --turn=20 --outfits="${outfits#,}" $(frame "$slot" | sed 's/--zoom=[0-9.]*/--zoom=1.5/') --shot=$OUT/_$name.png
}
lineup heads head $(pieces_of head)
set -- $(pieces_of body)
lineup bodies_1 body "$1" "$2" "$3" "$4" "$5" "$6"
shift 6
lineup bodies_2 body "$@"
lineup legs legs $(pieces_of legs)
