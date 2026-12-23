class_name ClassOffer
extends RefCounted
## One choice on the Class Evolution screen: a class and the tier the
## player would hold it at. Made by PlayerClasses.

var definition: ClassDefinition
var tier: int = 0
## What the player would gain, in plain words.
var text: String = ""


static func make(offered: ClassDefinition, offered_tier: int, offered_text: String) -> ClassOffer:
	var offer: ClassOffer = ClassOffer.new()
	offer.definition = offered
	offer.tier = offered_tier
	offer.text = offered_text
	return offer
