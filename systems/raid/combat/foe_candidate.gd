class_name FoeCandidate
extends RefCounted
## One foe near a man in a fight between parties, as FoeChoice weighs him for that man.

var dist := 0.0               # metres from the man
var at_me := false            # he is going at the man
var marks := 0                # how many of the man's party are on him
var back_to_me := false       # he has his back to the man
var current := false          # he is the man's foe now
var isolated := false         # none of his own stand near him
var duel_target := false      # the man's royal mamluk has chosen him
var reeling := false          # he is staggered or down
var finisher := false         # the man goes first for such a one (a Carrion Lord)
var strength := 0.0           # how much of a fighter he is: his rank by the share of his health left
var struck_me := false        # his blow came at the man a moment ago
var in_reach := false         # he stands within the man's reach
var in_formation := false     # he stands within reach of the man's formation (PartyFight.FORMATION_RANGE)


## Candidates from Dictionaries of these same names.
static func from_dicts(list: Array) -> Array[FoeCandidate]:   # until the callers outside are moved
	var out: Array[FoeCandidate] = []
	for d: Dictionary in list:
		var c := FoeCandidate.new()
		for key: String in d:
			c.set(key, d[key])
		out.append(c)
	return out
