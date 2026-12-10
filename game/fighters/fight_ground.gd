class_name FightGround
extends RefCounted
## Where the men fight, as the raid (or the tutorial) sets it for all of them: the grid of walls and
## where a man can stand, the lie of the land, where the players are, the light and the clock;
## where a blow on a man whose mind is on another machine goes; and whether every man holds still.
## A raid begins it afresh (begin), and so does leaving one.

const HELD_FOR_GOOD := 1 << 60 # a physics frame that never comes: until release (hold_all)

## The grid: walls a man cannot see through or walk through; null where there are none (the arena).
static var layout: TileLayout = null
## And where a man can stand in it, for finding his way (NavGrid): null where there are no walls.
static var nav: NavGrid = null
## And the lie of its land (Relief): flat where there is none.
static var land := Relief.new()
## Where the players are, for sparing the men far from all of them (RaiderFar): the raid sets it each frame.
static var eyes := PackedVector3Array()
static var dusk := 0.0
static var night := 1.0        # how far night has fallen, 0 (dusk) to 1 (RaidState.sky): the raid sets it; dark anywhere else
static var raid_time := 999.0
## The physics frame through which every man holds still (hold_a_frame): -1, none.
static var held_through := -1
## A blow or a shove that reaches a puppet goes to wherever his mind is (RaidSync):
## (puppet, blow) and (puppet, by, dir).
static var puppet_struck := Callable()
static var puppet_shoved := Callable()


## A fight's ground afresh: no grid, flat land, no players seen, the light and the clock as they
## start; what the men learned of their blows forgotten, and nobody's turn to swing. Whether they
## hold still, and where a puppet's blows go, are left as they are: the scene and RaidSync own those.
static func begin() -> void:
	layout = null
	nav = null
	land = Relief.new()
	eyes = PackedVector3Array()
	dusk = 0.0
	night = 1.0
	raid_time = 999.0
	RaiderBlows.forget_learned()
	SwingTurns.clear()


## Whether every man holds still this physics frame.
static func holding() -> bool:
	return Engine.get_physics_frames() <= held_through


## Every man holds still for the physics frame that follows this one. Called when anyone has just
## been given a body (WarbandBridge) or the world has just been settled (RaidBuilder): until the
## physics world has taken its next step, every question a man puts to it (a move, a ray) costs a
## thousand times what it should, and a party's coming froze the game for half a second
## (measured 2026-12-07; why the engine does it is not known). A sixtieth of a second standing
## still is not seen.
static func hold_a_frame() -> void:
	held_through = maxi(held_through, Engine.get_physics_frames() + 1)


## Every man holds still until release: a raid is being built round them, and has not begun (RaidScene).
static func hold_all() -> void:
	held_through = HELD_FOR_GOOD


## The raid begins: every man is let go, after the frame the physics world takes them in by.
static func release() -> void:
	held_through = Engine.get_physics_frames() + 1
