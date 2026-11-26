class_name Weapons
extends RefCounted
## Weapon definitions. A weapon *is* its moveset: the chain of light attacks, the heavy chain,
## the push attack, how fast it moves, how far it reaches, how many bodies one blow cuts through.
## Changing weapon changes how you fight (Vermintide's model).
##
## Attack entry: cut = a key into Player.CUTS (the hand path), dmg, windup/strike/recover seconds,
## cleave = bodies one blow can pass through, stagger = how hard it rocks the target (0..2).

const ALL := {
	"sword": {
		"name": "Arming sword", "model": "sword", "view_reach": 2.2, "breath": 1.0, "weight": 1.0, "reach": 0.12, "move": 1.0, "block_cost": 1.0,
		"ready": {"pos": Vector3(0.24, -0.22, -0.4), "dir": Vector3(0.05, 0.95, -0.3)},
		"guard": {"pos": Vector3(0.16, -0.1, -0.46), "dir": Vector3(-0.97, 0.22, -0.1)},
		"light": [
			{"cut": "diag_r", "dmg": 20, "windup": 0.17, "strike": 0.12, "recover": 0.22, "cleave": 2, "stagger": 0.6},
			{"cut": "diag_l", "dmg": 20, "windup": 0.15, "strike": 0.12, "recover": 0.22, "cleave": 2, "stagger": 0.6},
			{"cut": "right", "dmg": 20, "windup": 0.15, "strike": 0.12, "recover": 0.22, "cleave": 2, "stagger": 0.6},
			{"cut": "thrust", "dmg": 24, "windup": 0.14, "strike": 0.1, "recover": 0.24, "cleave": 1, "stagger": 0.5, "pierce": true}],
		"heavy": [
			{"cut": "right_heavy", "dmg": 36, "windup": 0.17, "strike": 0.14, "recover": 0.3, "cleave": 2, "stagger": 1.3},
			{"cut": "left_heavy", "dmg": 32, "windup": 0.17, "strike": 0.14, "recover": 0.3, "cleave": 3, "stagger": 1.2}],
		"push_attack": {"cut": "thrust", "dmg": 18, "windup": 0.1, "strike": 0.1, "recover": 0.22, "cleave": 1, "stagger": 0.5},
	},
	"axe": {
		"name": "Bearded axe", "model": "axe", "view_reach": 2.0, "breath": 1.2, "weight": 1.2, "reach": 0.0, "move": 0.95, "block_cost": 1.3,
		"ready": {"pos": Vector3(0.27, -0.19, -0.44), "dir": Vector3(-0.15, 0.9, -0.25)},
		"guard": {"pos": Vector3(0.16, -0.1, -0.46), "dir": Vector3(-0.95, 0.3, -0.1)},
		"light": [
			{"cut": "diag_r", "dmg": 30, "windup": 0.24, "strike": 0.13, "recover": 0.28, "cleave": 1, "stagger": 0.9, "pierce": true},
			{"cut": "diag_l", "dmg": 30, "windup": 0.22, "strike": 0.13, "recover": 0.28, "cleave": 1, "stagger": 0.9, "pierce": true},
			{"cut": "over", "dmg": 34, "windup": 0.24, "strike": 0.13, "recover": 0.3, "cleave": 1, "stagger": 1.0, "pierce": true}],
		"heavy": [
			{"cut": "over", "dmg": 55, "windup": 0.2, "strike": 0.15, "recover": 0.36, "cleave": 1, "stagger": 1.8, "pierce": true},
			{"cut": "right_heavy", "dmg": 48, "windup": 0.2, "strike": 0.15, "recover": 0.36, "cleave": 2, "stagger": 1.6, "pierce": true}],
		"push_attack": {"cut": "diag_r", "dmg": 22, "windup": 0.12, "strike": 0.12, "recover": 0.26, "cleave": 1, "stagger": 0.8},
	},
	"spear": {
		"name": "Spear", "model": "spear", "view_reach": 2.8, "breath": 0.9, "weight": 0.9, "reach": 0.1, "move": 1.05, "block_cost": 1.4,
		"ready": {"pos": Vector3(0.2, -0.22, -0.36), "dir": Vector3(-0.08, 0.12, -1.0)},
		"guard": {"pos": Vector3(0.12, -0.14, -0.44), "dir": Vector3(-0.9, 0.4, -0.2)},
		"light": [
			{"cut": "thrust", "dmg": 22, "pierce": true, "windup": 0.13, "strike": 0.1, "recover": 0.2, "cleave": 1, "stagger": 0.4},
			{"cut": "thrust", "dmg": 22, "pierce": true, "windup": 0.11, "strike": 0.1, "recover": 0.2, "cleave": 1, "stagger": 0.4},
			{"cut": "right", "dmg": 16, "windup": 0.16, "strike": 0.14, "recover": 0.24, "cleave": 3, "stagger": 0.7}],
		"heavy": [
			{"cut": "thrust", "dmg": 44, "windup": 0.15, "strike": 0.12, "recover": 0.3, "cleave": 2, "stagger": 1.0, "lunge": 4.5, "pierce": true}],
		"push_attack": {"cut": "right", "dmg": 14, "windup": 0.1, "strike": 0.12, "recover": 0.22, "cleave": 3, "stagger": 0.8},
	},
	"greatsword": {
		"name": "Greatsword", "model": "greatsword", "view_reach": 2.5, "breath": 1.5, "weight": 1.6, "reach": 0.15, "move": 0.85, "block_cost": 0.7,
		"ready": {"pos": Vector3(0.2, -0.12, -0.46), "dir": Vector3(-0.55, 0.7, -0.35)},
		"guard": {"pos": Vector3(0.16, -0.12, -0.55), "dir": Vector3(-0.95, 0.25, -0.1)},
		"light": [
			{"cut": "right", "dmg": 26, "windup": 0.24, "strike": 0.16, "recover": 0.3, "cleave": 4, "stagger": 0.9},
			{"cut": "left", "dmg": 26, "windup": 0.22, "strike": 0.16, "recover": 0.3, "cleave": 4, "stagger": 0.9},
			{"cut": "diag_r", "dmg": 28, "windup": 0.22, "strike": 0.15, "recover": 0.3, "cleave": 3, "stagger": 1.0}],
		"heavy": [
			{"cut": "right_heavy", "dmg": 40, "windup": 0.2, "strike": 0.18, "recover": 0.4, "cleave": 6, "stagger": 1.6},
			{"cut": "over", "dmg": 60, "windup": 0.2, "strike": 0.17, "recover": 0.4, "cleave": 2, "stagger": 2.0, "pierce": true}],
		"push_attack": {"cut": "left_heavy", "dmg": 20, "windup": 0.14, "strike": 0.15, "recover": 0.3, "cleave": 4, "stagger": 0.9},
	},
	"knife": {
		"name": "Knife", "model": "seax", "type": "cut", "view_reach": 1.5, "breath": 0.6, "weight": 0.5, "reach": 0.06, "move": 1.08, "block_cost": 1.4,
		"ready": {"pos": Vector3(0.22, -0.26, -0.36), "dir": Vector3(0.1, 0.8, -0.55)},
		"guard": {"pos": Vector3(0.14, -0.14, -0.4), "dir": Vector3(-0.9, 0.35, -0.2)},
		"light": [
			{"cut": "thrust", "dmg": 14, "windup": 0.1, "strike": 0.08, "recover": 0.16, "cleave": 1, "stagger": 0.35, "pierce": true},
			{"cut": "diag_r", "dmg": 13, "windup": 0.11, "strike": 0.09, "recover": 0.17, "cleave": 1, "stagger": 0.35},
			{"cut": "thrust", "dmg": 14, "windup": 0.09, "strike": 0.08, "recover": 0.16, "cleave": 1, "stagger": 0.35, "pierce": true},
			{"cut": "diag_l", "dmg": 13, "windup": 0.11, "strike": 0.09, "recover": 0.17, "cleave": 1, "stagger": 0.35}],
		"heavy": [
			{"cut": "thrust", "dmg": 30, "windup": 0.14, "strike": 0.1, "recover": 0.26, "cleave": 1, "stagger": 0.8, "lunge": 2.5, "pierce": true}],
		"push_attack": {"cut": "thrust", "dmg": 11, "windup": 0.08, "strike": 0.08, "recover": 0.16, "cleave": 1, "stagger": 0.4},
	},
	"mace": {
		"name": "Mace", "model": "mace", "type": "blunt", "view_reach": 1.9, "breath": 1.15, "weight": 1.15, "reach": 0.0, "move": 0.97, "block_cost": 1.05,
		"ready": {"pos": Vector3(0.27, -0.19, -0.44), "dir": Vector3(-0.15, 0.9, -0.25)},
		"guard": {"pos": Vector3(0.16, -0.1, -0.46), "dir": Vector3(-0.95, 0.3, -0.1)},
		"light": [
			{"cut": "diag_r", "dmg": 24, "windup": 0.23, "strike": 0.13, "recover": 0.28, "cleave": 1, "stagger": 1.0},
			{"cut": "diag_l", "dmg": 24, "windup": 0.21, "strike": 0.13, "recover": 0.28, "cleave": 1, "stagger": 1.0},
			{"cut": "over", "dmg": 27, "windup": 0.23, "strike": 0.13, "recover": 0.3, "cleave": 1, "stagger": 1.1}],
		"heavy": [
			{"cut": "over", "dmg": 50, "windup": 0.2, "strike": 0.15, "recover": 0.36, "cleave": 1, "stagger": 2.0},
			{"cut": "right_heavy", "dmg": 44, "windup": 0.2, "strike": 0.15, "recover": 0.36, "cleave": 2, "stagger": 1.7}],
		"push_attack": {"cut": "diag_r", "dmg": 18, "windup": 0.12, "strike": 0.12, "recover": 0.26, "cleave": 1, "stagger": 0.9},
	},
	"staff": {
		"name": "Quarterstaff", "model": "staff", "type": "blunt", "view_reach": 2.5, "breath": 0.9, "weight": 0.9, "reach": 0.1, "move": 1.02, "block_cost": 0.7,
		"ready": {"pos": Vector3(0.2, -0.16, -0.42), "dir": Vector3(-0.45, 0.6, -0.55)},
		"guard": {"pos": Vector3(0.14, -0.1, -0.5), "dir": Vector3(-0.97, 0.2, -0.1)},
		"light": [
			{"cut": "right", "dmg": 16, "windup": 0.18, "strike": 0.14, "recover": 0.22, "cleave": 2, "stagger": 0.8},
			{"cut": "left", "dmg": 16, "windup": 0.17, "strike": 0.14, "recover": 0.22, "cleave": 2, "stagger": 0.8},
			{"cut": "thrust", "dmg": 17, "windup": 0.15, "strike": 0.1, "recover": 0.22, "cleave": 1, "stagger": 0.9}],
		"heavy": [
			{"cut": "over", "dmg": 36, "windup": 0.2, "strike": 0.16, "recover": 0.34, "cleave": 2, "stagger": 1.8},
			{"cut": "right_heavy", "dmg": 32, "windup": 0.2, "strike": 0.16, "recover": 0.34, "cleave": 3, "stagger": 1.5}],
		"push_attack": {"cut": "thrust", "dmg": 14, "windup": 0.1, "strike": 0.1, "recover": 0.22, "cleave": 1, "stagger": 1.0},
	},
	"polearm": {
		"name": "Polearm", "model": "halberd", "type": "cut", "view_reach": 2.9, "breath": 1.3, "weight": 1.4, "reach": 0.1, "move": 0.9, "block_cost": 0.9,
		"ready": {"pos": Vector3(0.2, -0.22, -0.36), "dir": Vector3(-0.15, 0.3, -1.0)},
		"guard": {"pos": Vector3(0.12, -0.12, -0.46), "dir": Vector3(-0.9, 0.42, -0.2)},
		"light": [
			{"cut": "thrust", "dmg": 28, "windup": 0.24, "strike": 0.12, "recover": 0.32, "cleave": 1, "stagger": 0.8, "pierce": true},
			{"cut": "right", "dmg": 30, "windup": 0.26, "strike": 0.15, "recover": 0.34, "cleave": 2, "stagger": 1.0},
			{"cut": "over", "dmg": 34, "windup": 0.28, "strike": 0.15, "recover": 0.36, "cleave": 1, "stagger": 1.2}],
		"heavy": [
			{"cut": "over", "dmg": 62, "windup": 0.24, "strike": 0.18, "recover": 0.44, "cleave": 1, "stagger": 2.0, "pierce": true},
			{"cut": "right_heavy", "dmg": 50, "windup": 0.24, "strike": 0.18, "recover": 0.44, "cleave": 3, "stagger": 1.7}],
		"push_attack": {"cut": "thrust", "dmg": 18, "windup": 0.12, "strike": 0.12, "recover": 0.28, "cleave": 1, "stagger": 0.9},
	},
	"estoc": {
		"name": "Estoc", "model": "estoc", "type": "pierce", "view_reach": 2.5, "breath": 1.1, "weight": 1.25, "reach": 0.12, "move": 0.95, "block_cost": 0.8,
		"ready": {"pos": Vector3(0.2, -0.14, -0.44), "dir": Vector3(-0.3, 0.45, -0.85)},
		"guard": {"pos": Vector3(0.16, -0.12, -0.55), "dir": Vector3(-0.95, 0.25, -0.1)},
		"light": [
			{"cut": "thrust", "dmg": 26, "windup": 0.2, "strike": 0.12, "recover": 0.28, "cleave": 1, "stagger": 0.7, "pierce": true},
			{"cut": "thrust", "dmg": 26, "windup": 0.18, "strike": 0.12, "recover": 0.28, "cleave": 1, "stagger": 0.7, "pierce": true},
			{"cut": "right", "dmg": 18, "windup": 0.22, "strike": 0.15, "recover": 0.3, "cleave": 2, "stagger": 0.9}],
		"heavy": [
			{"cut": "thrust", "dmg": 50, "windup": 0.18, "strike": 0.13, "recover": 0.36, "cleave": 1, "stagger": 1.3, "lunge": 3.5, "pierce": true}],
		"push_attack": {"cut": "thrust", "dmg": 16, "windup": 0.1, "strike": 0.1, "recover": 0.26, "cleave": 1, "stagger": 0.7},
	},
}
const ORDER := ["sword", "axe", "spear", "greatsword"]


## Build the weapon's model; the grip sits at the origin, the striking end along +Y.
## Returns a Sword node (it carries the Base/Tip markers used for hit sweeps).
static func make_model(kind: String) -> Sword:
	var w := Sword.new(kind)
	return w
