class_name WarMan
extends Node3D
## The man of a side of the holy war who deals with you at its base (HolyWar): the Order's
## quartermaster in mail and the Order's surcoat, the Emir's dragoman in a kaftan and a turban
## helm. He stands at his ease and does not fight; you speak to him with E (RaidWarDealings). A
## gold pip marks him while his side will deal with you.

const WEARS := {
	FactionDb.THE_ORDER: {"head": "mail_coif", "body": "mail_hauberk", "legs": "padded_chausses"},
	FactionDb.MAMLUKS: {"head": "turban_helm", "body": "kaftan", "legs": "padded_chausses"},
}
const IDLE := {FactionDb.THE_ORDER: "fm/ease_fold", FactionDb.MAMLUKS: "fm/ease_show"}
const STANDS := "fm/ease_stand"
const NAMES := {FactionDb.THE_ORDER: "The Quartermaster", FactionDb.MAMLUKS: "The Dragoman"}
const LOOKS := {FactionDb.THE_ORDER: 4107, FactionDb.MAMLUKS: 9133}   # the face each has (ManLook.of)

var side := ""
var _pip: MeshInstance3D
var _label: Label3D


func build(of_side: String) -> void:
	side = of_side
	var built := CharacterModel.build()
	var body: Node3D = built[0]
	body.rotation.y = PI   # the models face +Z; we face -Z
	add_child(body)
	var dresser := Dresser.new(built[1])
	dresser.be(ManLook.of(LOOKS[side]))
	dresser.wear(WornLook.of(WEARS[side], side))
	var ap: AnimationPlayer = built[2]
	var idle: String = IDLE[side] if ap.has_animation(IDLE[side]) else STANDS
	if ap.has_animation(idle):
		ap.play(idle)
	_pip = Mats.pip(self, 2.05, Palette.GOLD)
	_label = Label3D.new()
	_label.text = NAMES[side]
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0, 1.9, 0)
	_label.font_size = 40
	_label.pixel_size = 0.005
	_label.outline_size = 8
	_label.modulate = Palette.faction(side)
	add_child(_label)


## He turns to face a point on the ground.
func face(point: Vector3) -> void:
	var to := point - global_position
	if Vector2(to.x, to.z).length() > 0.1:
		rotation.y = atan2(-to.x, -to.z)


## Whether he will deal with you: his pip shows it.
func deals(yes: bool) -> void:
	_pip.visible = yes
