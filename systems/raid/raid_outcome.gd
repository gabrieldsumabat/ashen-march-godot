class_name RaidOutcome
extends RefCounted
## How a raid ended for one member, and how a hardcore run ended (Campaign.fallen).

const EXTRACTED := "extracted"   # got out by an exit
const DIED := "died"
const LEFT := "left"             # a guest who dropped out mid-raid

const FELL := "fell"             # a hardcore run ended by a death in a raid
const QUIT := "quit"             # a hardcore run ended by giving up
