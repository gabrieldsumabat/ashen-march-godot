class_name GangLeaders
extends RefCounted
## Each gang's boss fits its kind (the user, 2026-12-03; docs/enemies-and-factions.md, "The gangs'
## leaders"): his kit and his way of fighting, something that makes him dangerous and a weakness the
## player can learn. Its lieutenant is a lighter version of him: the same way, half the edge.
## A leader's way (way_of), what Muster gives him and his party:
##   kit           slot -> [[item, weight]]: what he is armed and dressed in (over his style's)
##   pace          times his speed
##   never_blocks  he never raises a guard: he dodges or springs back instead
##   dodge         the share of the blows he would guard that he dodges (Raider.dodge_odds)
##   parry_stun    seconds he reels when a blow of his is parried
##   feint, heavy, red   his share of feints, of heavies, and of heavies no guard can stop
##   recover       times how long he stands open after a swing
##   swing_breath  times the breath his swings take
##   breath        times his bar of breath; breath_back: times how fast it comes back
##   size          times his body (a boss's is already big: Body)
##   no_parry      he never parries; guard: added to how often his guard comes up
##   finisher      he goes first for a man who is reeling or down (FoeChoice)
##   flees_hurt    below this share of his health his party breaks off and runs
##   keeps_reach   he keeps you at the end of his weapon and will not swing at you close in
##   hooks         his heavy on a guard drags it aside (you reel), landing it trips you (you reel longer)
##   line          added to how often his men's guards come up while he stands; line_breaks: they
##                 break the moment he falls
##   rally         his men are savage and never break while he stands
## A boss has a colour of his own (colour): his clothes are dyed in it, and his name and the leaf his
## wounds are drawn on take it, so he stands out from his men. And a piece no one else wears
## (wears: slot -> piece, WornLook's "own"), forged by forge/wardrobe.py.

const DRAWN_SHARE := 0.5

const LEADERS := {
	"knifemen": {
		"called": "the Quick Knife", "colour": "2f9a72", "wears": {"head": "scarf_long"},
		"boss": {"kit": {"weapon": [["rondel_dagger", 1.0]], "shield": [["", 1.0]], "body": [["leather_jack", 1.0]], "head": [["", 1.0]]},
			"pace": 1.2, "never_blocks": true, "dodge": 1.0, "parry_stun": 1.5, "feint": 0.4},
		"lieutenant": {"kit": {"weapon": [["rondel_dagger", 0.5], ["seax", 0.5]], "shield": [["", 1.0]], "body": [["leather_jack", 1.0]], "head": [["", 1.0]]},
			"pace": 1.1, "dodge": 0.5, "parry_stun": 0.8, "feint": 0.25}},
	"brutes": {
		"called": "the Butcher", "colour": "8e1b1b", "wears": {"apron": "apron_butcher"},
		"boss": {"kit": {"weapon": [["poleaxe", 1.0]], "shield": [["", 1.0]], "body": [["brigandine", 1.0]], "head": [["great_helm", 1.0]]},
			"heavy": 1.0, "red": 0.25, "pace": 0.85, "recover": 1.8, "swing_breath": 1.3, "breath": 1.5, "breath_back": 2.0},
		"lieutenant": {"kit": {"weapon": [["bearded_axe", 1.0]], "body": [["mail_hauberk", 1.0]], "head": [["nasal_helm", 1.0]]},
			"heavy": 0.75, "red": 0.1, "pace": 0.93, "recover": 1.4, "swing_breath": 1.15}},
	"deserters": {
		"called": "the Sergeant", "colour": "2e56a8", "wears": {"body": "mail_tabard_sergeant"},
		"boss": {"kit": {"weapon": [["arming_sword", 1.0]], "shield": [["heater_shield", 1.0]], "body": [["mail_hauberk", 1.0]], "head": [["kettle_helm", 1.0]]},
			"line": 0.15, "line_breaks": true},
		"lieutenant": {"kit": {"weapon": [["arming_sword", 1.0]], "shield": [["round_shield", 1.0]], "body": [["mail_hauberk", 1.0]], "head": [["nasal_helm", 1.0]]},
			"line": 0.08, "line_breaks": true}},
	"rabble": {
		"called": "King of the Ditch", "colour": "d4a62a", "wears": {"head": "circlet_crude"},
		"boss": {"kit": {"weapon": [["war_hammer", 1.0]], "shield": [["", 1.0]], "body": [["", 1.0]], "head": [["", 1.0]], "legs": [["", 1.0]]},
			"size": 1.25, "no_parry": true, "guard": -0.3, "rally": true},
		"lieutenant": {"kit": {"weapon": [["flanged_mace", 1.0]], "shield": [["", 1.0]], "body": [["", 1.0]], "head": [["", 1.0]], "legs": [["", 1.0]]},
			"size": 1.1, "no_parry": true, "guard": -0.15, "rally": true}},
	"crows": {
		"called": "the Carrion Lord", "colour": "6e3a92", "wears": {"head": "hood_crow"},
		"boss": {"kit": {"weapon": [["falchion", 1.0]], "shield": [["buckler", 1.0]], "body": [["leather_jack", 1.0]], "head": [["", 1.0]]},
			"size": 0.8, "finisher": true, "flees_hurt": 0.5},
		"lieutenant": {"kit": {"weapon": [["falchion", 1.0]], "shield": [["buckler", 1.0]], "body": [["leather_jack", 1.0]], "head": [["", 1.0]]},
			"size": 0.9, "finisher": true, "flees_hurt": 0.4}},
	"fenmen": {
		"called": "the Fen Warden", "colour": "7a9a2a", "wears": {"cloak": "cloak_reeds"},
		"boss": {"kit": {"weapon": [["billhook", 1.0]], "shield": [["", 1.0]], "body": [["gambeson", 1.0]]},
			"keeps_reach": true, "hooks": true},
		"lieutenant": {"kit": {"weapon": [["pitchfork", 1.0]], "shield": [["", 1.0]], "body": [["gambeson", 1.0]]},
			"keeps_reach": true}},
}


## A leader's way: a gang of this style's boss's or lieutenant's (LeaderRank), or {} for any other.
static func way_of(style_id: String, rank: String) -> Dictionary:
	return LEADERS.get(style_id, {}).get(rank, {})


## What a style's boss wears that no one else does, slot -> piece (WornLook "own"), or {}.
static func wears(style_id: String) -> Dictionary:
	return LEADERS.get(style_id, {}).get("wears", {})


## How much bigger or smaller than his men a style's boss is drawn: half of what his way's "size"
## makes of his body, so the King of the Ditch looms and the Carrion Lord is slight, and neither is
## a giant or a child.
static func drawn_size(style_id: String) -> float:
	return 1.0 + DRAWN_SHARE * (float(way_of(style_id, LeaderRank.BOSS).get("size", 1.0)) - 1.0)


## What the bosses of a style are known as ("the Quick Knife"), or "".
static func called(style_id: String) -> String:
	return str(LEADERS.get(style_id, {}).get("called", ""))


## A style's boss's own colour: his clothes, his name and the leaf his wounds are shown on, or
## transparent for a style with none.
static func colour(style_id: String) -> Color:
	var hex := str(LEADERS.get(style_id, {}).get("colour", ""))
	return Color(hex) if hex != "" else Color(0, 0, 0, 0)
