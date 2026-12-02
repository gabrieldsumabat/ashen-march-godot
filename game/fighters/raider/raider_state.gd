class_name RaiderState
extends RefCounted
## What a man is doing, each a state that takes his frame (Raider.set_state).

const IDLE := "idle"         # free to walk, look and choose his next blow
const ATTACK := "attack"     # swinging (RaiderBlows)
const RECOVER := "recover"   # open for a moment after his swing
const GUARD := "guard"       # behind his guard (RaiderDefence)
const HURT := "hurt"         # staggered by a blow
const DOWN := "down"         # knocked off his feet
const FLEE := "flee"         # broken, running for it
const TREAT := "treat"       # dressing his wounds
const DEAD := "dead"
