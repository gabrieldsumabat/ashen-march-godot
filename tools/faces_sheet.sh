#!/bin/sh
# Pictures of every face, haircut and beard a fighting man may have (ManLook), for review, into
# shots/faces/: heads only, four to a picture, each named beneath, from the front, turned and
# from the side (haircuts from behind too).
#   faces_<n>_<view>.png   the plain face and every shape of it, bald and shaven
#   hair_<n>_<view>.png    every haircut on the plain face
#   beards_<n>_<view>.png  every beard on the plain face
#   brows_<n>_front.png    every pair of brows
#   skins_<view>.png       the skins and eyes
#   colours_front.png      the colours of hair
#   men_<n>.png            men as the game makes them, by number
#   sh tools/faces_sheet.sh [faces|hair|beards|brows|skins|colours|men ...]    (none named: all)
G="${GODOT:-/c/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe}"
cd "$(dirname "$0")/.."
OUT=shots/faces
shot() { "$G" --path . res://scenes/body_check.tscn -- --no-save --wait=40 --busts --gap=0.3 --zoom=8.5 --height=1.6 "$@" 2>&1 | grep -iE "script error|no clip"; }
names_of() { grep "^const $1:" systems/people/man_look.gd | sed 's/.*= \[//; s/\].*//; s/"//g; s/,//g'; }

# name, the views wanted, what each look says before its item ("face=", "cut="), what it says
# after, what "-" (none of it) is called, items...
rows() {
	name=$1; views=$2; before=$3; after=$4; none=$5; shift 5
	n=1
	while [ $# -gt 0 ]; do
		looks=""; labels=""; clips=""
		for item in "$1" "$2" "$3" "$4"; do
			[ -z "$item" ] && continue
			[ "$item" = "-" ] && item=""
			looks="$looks,$before$item$after"; labels="$labels,${item:-$none}"; clips="$clips,rest"
		done
		for view in $views; do
			case $view in front) turn=0 ;; turned) turn=40 ;; side) turn=90 ;; back) turn=180 ;; esac
			shot --clips="${clips#,}" --looks="${looks#,}" --labels="${labels#,}" --turn=$turn --shot=$OUT/${name}_${n}_$view.png
		done
		echo "$name $n"
		n=$((n + 1))
		[ $# -gt 4 ] && shift 4 || shift $#
	done
}

WANTED="${*:-faces hair beards brows skins colours men}"
for what in $WANTED; do
	case $what in
		faces) rows faces "front turned side" "face=" "+cut=" plain - $(names_of FACES) ;;
		hair) rows hair "front turned side back" "cut=" "" bald $(names_of CUTS) hair_balding - ;;
		beards) rows beards "front turned side" "beard=" "" shaven - $(names_of BEARDS) ;;
		brows) rows brows "front" "brows=" "+cut=" none $(names_of BROWS) ;;
		skins)
			for view in front turned; do
				[ $view = front ] && turn=0 || turn=40
				shot --clips=rest,rest,rest,rest --looks="cut=,skin=young+eyes=blue+cut=,skin=fair+eyes=green+cut=,skin=old+eyes=brown+cut=" \
					--labels="grown (grey eyes),young (blue),fair (green),old (brown)" --turn=$turn --shot=$OUT/skins_$view.png
			done ;;
		colours)
			shot --clips=rest,rest,rest,rest,rest --gap=0.26 --zoom=7.6 --looks="hair=black+beard=beard_full,hair=dark+beard=beard_full,hair=brown+beard=beard_full,hair=auburn+beard=beard_full,hair=red+beard=beard_full" \
				--labels=black,dark,brown,auburn,red --shot=$OUT/colours_1_front.png
			shot --clips=rest,rest,rest,rest --looks="hair=sandy+beard=beard_full,hair=blond+beard=beard_full,hair=grey+beard=beard_full,hair=white+beard=beard_full" \
				--labels=sandy,blond,grey,white --shot=$OUT/colours_2_front.png ;;
		men)
			n=1
			for men in 1,2,3,4 5,6,7,8 9,10,11,12 13,14,15,16; do
				shot --clips=rest,rest,rest,rest --men=$men --labels="man $men" --turn=20 --shot=$OUT/men_$n.png
				n=$((n + 1))
			done ;;
	esac
done
