class_name PlayerStrike
extends RefCounted
## One swing of the player's as PlayerBlow makes it (PlayerBlow.begin): the cut it follows, what it
## does where it lands, and how long each of its phases takes (PlayerSwing).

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


## What a man reading it coming knows it by (Player.swing_seen, RaiderDefence): made of what the
## swing is, so one just like a swing he has answered is the same swing to him while he remembers
## that one, as it was when a swing was a dictionary and this was its hash.
var id: int:
	get:
		return hash([kind, keys, heavy, dmg, cleave, stagger, lunge, thrust, weapon, windup, strike, follow, recover])
