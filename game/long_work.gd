class_name LongWork
extends RefCounted
## A breath in the middle of work that holds the game for seconds (raising a village, drawing its
## walk grid): whoever needs to be seen to meanwhile sets between, and the work calls breathe as
## it goes. Co-op needs it (Net): a machine that does not answer the network while it builds a raid
## makes the host's messages to it back off, and the word that the raid begins then reached it
## fourteen seconds late (2026-12-07).

const EVERY_MS := 80   # no more often than this

static var between := Callable()   # what is done in a breath; nothing, unless someone has set it
static var _last := 0


## Called from inside long work, as often as is convenient: it costs nothing until a breath is due.
static func breathe() -> void:
	if not between.is_valid():
		return
	var now := Time.get_ticks_msec()
	if now - _last < EVERY_MS:
		return
	_last = now
	between.call()
