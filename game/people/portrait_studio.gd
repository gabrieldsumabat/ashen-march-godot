class_name PortraitStudio
extends Node
## Keeps one live Portrait per trader, made the first time anyone asks for that face and kept, so
## the same face in a conversation, a quest card and a toast at once is still one render. A portrait
## only renders on frames when something on screen draws its texture.
##   rect.texture = PortraitStudio.texture("maud")
##   PortraitStudio.set_talking("maud", true)
##   PortraitStudio.set_mood("maud", "sly")      # plain glad stern sad sly angry
##
## Static access, with no autoload: the first ask makes the studio and hangs it under the scene
## tree's root, where it outlives scene changes and costs nothing until a face is wanted. A screen
## that wants its faces freed along with it calls PortraitStudio.attach(self) in its _ready: the
## studio moves there and is freed with it; the next ask after that makes a fresh one. The studio
## runs while the tree is paused, so faces keep moving behind a paused game.

static var _studio: PortraitStudio

var _portraits := {}


## Hangs the studio (made if need be) under 'parent'.
static func attach(parent: Node) -> PortraitStudio:
	var s := _studio if is_instance_valid(_studio) else _make()
	if s.get_parent() != null:
		s.get_parent().remove_child(s)
	parent.add_child(s)
	return s


## The trader's live face, for any number of TextureRects; null for an id without a face.
static func texture(trader_id: String) -> Texture2D:
	var p := portrait(trader_id)
	return p.get_texture() if p != null else null


## Sets the trader's mouth speaking or still.
static func set_talking(trader_id: String, on: bool) -> void:
	var p := portrait(trader_id)
	if p != null:
		p.talking = on


## Sets the trader's mood (Faces.MOODS); their face eases into it.
static func set_mood(trader_id: String, mood: String) -> void:
	var p := portrait(trader_id)
	if p != null:
		p.mood = mood


## The trader's Portrait, made on the first ask; null for an id without a face.
static func portrait(trader_id: String) -> Portrait:
	if not Faces.has(trader_id):
		return null
	var s := _open_studio()
	var known: Variant = s._portraits.get(trader_id)
	if is_instance_valid(known):
		return known as Portrait
	var p := Portrait.new(trader_id)
	p.name = "Portrait_" + trader_id
	s._portraits[trader_id] = p
	s.add_child(p)
	return p


## Frees every face; the next ask makes them afresh.
static func clear() -> void:
	if is_instance_valid(_studio):
		_studio.queue_free()
	_studio = null


static func _open_studio() -> PortraitStudio:
	if is_instance_valid(_studio):
		return _studio
	var s := _make()
	s._hang_on_root.call_deferred()
	return s


static func _make() -> PortraitStudio:
	_studio = PortraitStudio.new()
	_studio.name = "PortraitStudio"
	_studio.process_mode = Node.PROCESS_MODE_ALWAYS
	return _studio


## Under the tree's root, unless a screen attached the studio first.
func _hang_on_root() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if get_parent() == null and tree != null:
		tree.root.add_child(self)
