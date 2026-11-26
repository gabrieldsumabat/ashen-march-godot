class_name Wording
extends RefCounted
## Plain English for the raid's log: a name in the middle of a sentence, "a" or "an", and a
## sentence that starts with a capital.


## A name in the middle of a sentence: "The Old Road" becomes "the Old Road".
static func mid(name: String) -> String:
	return "the " + name.substr(4) if name.begins_with("The ") else name


## "a sack", "an iron-bound chest".
static func a(noun: String) -> String:
	return ("an " if noun != "" and noun[0].to_lower() in "aeiou" else "a ") + noun


## The first letter a capital.
static func sentence(text: String) -> String:
	return text if text == "" else text[0].to_upper() + text.substr(1)
