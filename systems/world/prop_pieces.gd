class_name PropPieces
extends RefCounted
## What each kind of prop or container on a map is stood up as: a piece made in the forge
## (forge/goods.py, forge/props.py: assets/world/<piece>.gltf), or for a few a photographed
## model (assets/polyhaven/models). Also how far each keeps a walker off, and where its flame
## burns if it has one.

## kind -> the forged pieces it may be (one is picked for each prop).
const FORGED := {
	"chest": ["chest"], "coffer": ["coffer"], "armoury": ["armoury"], "toolbox": ["toolbox"], "sack": ["sack"],
	"rack": ["rack"], "desk": ["desk"], "medchest": ["medchest"], "altar": ["altar"], "cache": ["cache"],
	"courier": ["satchel"], "remains": ["remains"], "woodpile": ["woodpile"], "herbpatch": ["herbs"],
	"cartwreck": ["cart_wreck"], "well": ["well"], "gallows": ["gallows"], "grave": ["grave", "headstone"],
	"cross": ["cross"], "cart": ["cart"], "hay": ["hay"], "stall": ["stall"], "tent": ["tent"], "anvil": ["anvil"],
	"pell": ["pell"], "brazier": ["brazier"], "fire": ["fire"], "exit": ["lantern_post"],
}

## kind -> [model, scale] for the kinds that are photographed models.
const MODELS := {"crate": ["wooden_crate_01", 1.45], "barrel": ["wine_barrel_01", 1.0], "table": ["WoodenTable_01", 1.35]}

## kind -> [how high its flame burns, the flame's size].
const FLAMES := {"brazier": [1.12, 0.62], "fire": [0.14, 0.8]}

## kind -> how far it keeps people off, in metres (a kind not here is walked through).
const BLOCK_RADIUS := {"well": 1.1, "cart": 0.95, "gallows": 0.9, "stall": 0.95, "tent": 1.2, "table": 0.8,
	"hay": 0.9, "anvil": 0.45, "brazier": 0.3, "chest": 0.45, "crate": 0.45, "barrel": 0.4, "rack": 0.5,
	"armoury": 0.5, "desk": 0.5, "altar": 0.65, "coffer": 0.4, "woodpile": 0.45, "cross": 0.65}

## The kinds that lie where a man fell: a dead man is laid there too.
const FALLEN := ["courier"]


static func kinds() -> Array:
	return FORGED.keys() + MODELS.keys()


## The forged piece a prop of this kind is, by a roll of any size; "" if it is not forged.
static func piece(kind: String, roll: int) -> String:
	var choice: Array = FORGED.get(kind, [])
	return "" if choice.is_empty() else str(choice[absi(roll) % choice.size()])


static func is_model(kind: String) -> bool:
	return MODELS.has(kind)


static func blocks(kind: String) -> float:
	return float(BLOCK_RADIUS.get(kind, 0.0))


static func has_flame(kind: String) -> bool:
	return FLAMES.has(kind)
