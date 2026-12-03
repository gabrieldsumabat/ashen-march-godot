class_name CombatRole
extends RefCounted
## The part a man plays in a fight, dealt by his party's tactic (StrategyBook.roles_for) and
## played by his body (RaiderRoles).

const PRESS := "press"       # closes in and attacks
const FLANK := "flank"       # works round your side
const HOLD := "hold"         # stands off, closing
const WAIT := "wait"         # hangs back until a part falls to it (past four men, but for a rush)
const LINE := "line"         # stands shoulder to shoulder with the others, walking in together
const CAPTAIN := "captain"   # a line's leader: stays behind it, and comes in when you are near, busy, or it falls
const HARRY := "harry"       # darts in, strikes once, falls back out of reach and round to the other side
const BREAK := "break"       # a heavy man who drives straight in to break a line, and does not back off
const STALK := "stalk"       # circles at a distance and comes in only at your back, or while you are busy, for your arms and legs
const SECOND := "second"     # stands behind his men at the length of his polearm and strikes over them
