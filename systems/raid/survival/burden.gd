class_name Burden
extends RefCounted
## What you carry weighs on you, as the browser version had it (raid.js, the load factor): the
## first 25 kg is nothing to you (the user, 2026-12-07: bigger bags and longer raids, but 50 kg was
## too much to carry for nothing; the men you meet keep the 10 kg they always had, MAN_FREE_KG, so a
## knight is still slower than a levy and a man in mail is still run down), past it you go slower, down to six tenths of your pace in full plate with a
## full pack, and running costs more breath (your breath comes back as fast whatever you carry: the
## user, 2026-12-02, "it should only slowdown movespeed"). And weight has momentum: the
## more you carry, the longer you take to get going, to stop and to turn.

const FREE_KG := 25.0          # this much is nothing to you (10 until 2026-12-06, 50 for a day after)
const MAN_FREE_KG := 10.0      # and this much to a man up there, whose load is his kit
const KG_PER_PACE := 45.0      # past FREE_KG, each this many kg takes all your pace...
const SLOWEST := 0.6           # ...but never below this
const BODY_KG := 75.0          # you, before what you carry
const NIMBLE_KG := 15.0        # momentum tells past this: as far under FREE_KG as it always was
const ACCEL := 10.0            # m/s² getting going, carrying nothing
const DECEL := 13.0            # m/s² stopping or turning, carrying nothing

const NPC_RUN_SHARE := 0.95
const FIGHT_BRISK := 1.05      # the nimblest man's footwork, as a share of your walk
const FIGHT_KG := 60.0         # in a fight every kilo tells: this many would stop him (never below SLOWEST)


## Your pace as a share of your unburdened pace. free: the load that is nothing (yours; a man's up
## there is MAN_FREE_KG).
static func pace(kg: float, free := FREE_KG) -> float:
	return clampf(1.0 - maxf(0.0, kg - free) / KG_PER_PACE, SLOWEST, 1.0)


## How quickly you get going (m/s²).
static func accel(kg: float) -> float:
	return ACCEL * BODY_KG / (BODY_KG + maxf(0.0, kg - NIMBLE_KG))


## How quickly you stop or turn (m/s²).
static func decel(kg: float) -> float:
	return DECEL * BODY_KG / (BODY_KG + maxf(0.0, kg - NIMBLE_KG))


## Running's breath, as a multiple of running unburdened.
static func breath(kg: float) -> float:
	return 2.0 - pace(kg)


## Whether it shows: the HUD says you are burdened.
static func burdened(kg: float) -> bool:
	return pace(kg) < 0.95


# ------------------------------------------------------------------ the chase
# A man up there runs as you do, a touch slower at his fastest, and his kit weighs on him from
# MAN_FREE_KG: you run down a man in mail, and a light one gets away from you once you are loaded
# past what is nothing to you. His kind's
# pace makes him nimble in a fight (Raider footwork), never fleeter than you.


## A man's fastest, m/s. player_run: your run unburdened (Player.RUN); kind_pace: his kind's and his
## own pace; kg: what he wears and carries.
static func top_speed(player_run: float, kind_pace: float, kg: float) -> float:
	return player_run * NPC_RUN_SHARE * minf(kind_pace, 1.0) * pace(kg, MAN_FREE_KG)


## A man's footwork in a fight, m/s: about your walk, a little brisker for a nimble kind, and slower
## for all he wears and carries (no load is free with a man in front of you), so one in a gambeson
## with a shield does not dance round you as a man in his shirt does.
static func fight_speed(player_walk: float, kind_pace: float, kg: float) -> float:
	return player_walk * minf(kind_pace, FIGHT_BRISK) * clampf(1.0 - maxf(0.0, kg) / FIGHT_KG, SLOWEST, 1.0)
