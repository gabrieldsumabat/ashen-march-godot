class_name Wording
extends RefCounted
## Plain English for the raid's log: a name in the middle of a sentence, "a" or "an", and a
## sentence that starts with a capital.

## What a wary party says to warn you off, and what a timid one says as it backs away.
const WARNINGS := ["That is ours. Walk on.", "Not one step nearer.", "Find your own. Go on."]
## And what a party that means to fight shouts on seeing you.
const SIGHTED := ["There! Take him!", "One of them, by God. On him!", "You! Stand where you are!", "He is alone. Bring him down."]
const PLEAS := ["No quarrel. No quarrel.", "We are going. Leave it.", "Easy. Easy now."]


## A name in the middle of a sentence: "The Old Road" becomes "the Old Road".
static func mid(name: String) -> String:
	return "the " + name.substr(4) if name.begins_with("The ") else name


## "a sack", "an iron-bound chest".
static func a(noun: String) -> String:
	return ("an " if noun != "" and noun[0].to_lower() in "aeiou" else "a ") + noun


## The first letter a capital.
static func sentence(text: String) -> String:
	return text if text == "" else text[0].to_upper() + text.substr(1)
