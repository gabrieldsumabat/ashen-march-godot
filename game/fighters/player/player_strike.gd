class_name PlayerStrike
extends RefCounted
## One swing of the player's as PlayerBlow makes it (PlayerBlow.begin): the cut it follows, what it
## does where it lands, and how long each of its phases takes (PlayerSwing).

static var _made := 0             # swings made since the game began

var id := 0                       # which swing it is to a man reading it coming (Player.swing_seen, RaiderDefence): each is its own, however like the last, so he answers every one
var kind := ""                    # the cut of the hold it follows (ViewMoves.CUTS)
var keys: Array = []              # that cut's keys in the hold the weapon is in (ViewMoves.cut)
var heavy := false
var dmg := 0.0                    # its harm, before who it lands on
var cleave := 1                   # men one blow can pass through
var stagger := 0.0                # how hard it rocks whoever takes it (0..2)
var lunge := 0.0                  # m/s it carries you forward as it falls
var weapon: Dictionary = {}       # the weapon it is struck with (ItemDb def): what its blows are made of
var thrust := false               # all point, whatever the weapon (Blow.as_thrust)
var windup := 0.0                 # seconds drawing back
var strike := 0.0                 # seconds of the cut itself
var follow := 0.0                 # seconds it carries on after it is spent
var recover := 0.0                # seconds bringing the weapon back


func _init() -> void:
	_made += 1
	id = _made
