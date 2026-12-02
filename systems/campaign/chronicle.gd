class_name Chronicle
extends RefCounted
## What the camp hears of the world, dated, the newest first, and told by whoever would hear it:
## the roads, the gangs and trade by Ysolde; the Host and soldiering, and your own deeds, by Brand;
## the church, the sick and the dead by Anselm; arms by Osric; the village and the cellar by Maud,
## who tells anything when the one who would know is not here yet.
##   entry: {"day", "text", "about", "teller"}

const KEEP := 120
const TELLERS := {"roads": "ysolde", "gangs": "ysolde", "trade": "ysolde", "host": "brand", "deeds": "brand",
	"church": "anselm", "dead": "anselm", "arms": "osric", "cellar": "maud", "village": "maud"}

var entries: Array[Dictionary] = []


func add(day: int, text: String, about: String, camp: Campaign) -> void:
	entries.push_front({"day": day, "text": text, "about": about, "teller": teller_for(about, camp)})
	if entries.size() > KEEP:
		entries.resize(KEEP)


## Who tells news of this kind: the one who would hear it, if they are here, else Maud.
static func teller_for(about: String, camp: Campaign) -> String:
	var who := str(TELLERS.get(about, "maud"))
	return who if camp.trade.is_unlocked(who, camp) else "maud"


func to_list() -> Array:
	return entries.duplicate(true)


## Rebuilds from a save, keeping only well-formed entries.
func load_from(raw: Variant) -> void:
	entries = []
	if not raw is Array:
		return
	for e in raw:
		if e is Dictionary and str(e.get("text", "")) != "" and TraderDb.TRADERS.has(str(e.get("teller", ""))):
			entries.append({"day": maxi(1, SaveRead.whole_at(e, "day", 1)), "text": str(e.text).left(400),
				"about": str(e.get("about", "village")), "teller": str(e.teller)})
	if entries.size() > KEEP:
		entries.resize(KEEP)
