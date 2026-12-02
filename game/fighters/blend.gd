class_name Blend
extends RefCounted
## Seconds a man's body takes to go from one move into the next (the blend of AnimationPlayer.play):
## quick for what is done to him, slower for what he means to do.

const AT_ONCE := 0.0     # his first stance
const FELLED := 0.06     # the killing blow; a blow that knocks him flat
const FLINCH := 0.08     # a blow that staggers him
const GUARD := 0.1       # raising his guard
const BRISK := 0.12      # falling; a co-op body taking up its player's swing or guard
const SETTLE := 0.15     # back into his stance from a dropped blow or a held guard; getting up
const EASE := 0.2        # back into his stance after a stagger, a fall or a parry
const GAIT := 0.22       # from one way of walking to another
const SLOW := 0.25       # into a swing, out of it, and out of dressing a wound
