class_name ItemInUse
extends RefCounted
## Something you are eating or binding a wound with, which takes a few breaths (RaidKit).

var item: Item
var grid: ItemGrid    # where it is carried
var t := 0.0          # seconds at it so far
var dur := 0.0        # seconds it takes
var health := 0.0     # your health when you began: a blow that takes more spoils it


func _init(using: Item, from: ItemGrid, seconds: float, health_then: float) -> void:
	item = using
	grid = from
	dur = seconds
	health = health_then
