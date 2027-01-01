class_name CryptPiece
extends WorldPiece
## Base of everything that can stand in the Eternal Crypt. It adds one thing to
## WorldPiece: a gift. The plan says what a piece holds, and the piece puts it
## at its heart. So any reward can be in any piece, and a generator can deal
## both apart.
##
## Overrides build_here() instead of build().

enum Gift { NONE, CHEST, SHRINE, GRAVE, FORGE, ALTAR, HOARD }

const _TITLES: Dictionary = {
	Gift.SHRINE: ["Shrine of the Vigil", "Shrine of Ash", "Shrine of the Last Bell"],
	Gift.HOARD: ["The King's Hoard", "The Queen's Hoard"],
}

var gift: Gift = Gift.NONE


func hold(new_gift: Gift) -> CryptPiece:
	gift = new_gift
	return self


func shape_ground(shape: WorldShape, spot: Spot) -> void:
	shape.level(spot.at, radius * 0.86, radius * 0.34)


func build(world: WorldFloor, spot: Spot) -> void:
	build_here(world as EternalCrypt, spot)


## Override. Builds the piece.
func build_here(_crypt: EternalCrypt, _spot: Spot) -> void:
	pass


## Puts what this piece holds at a place. Returns null if it holds nothing.
func put_gift(crypt: EternalCrypt, at: Vector2, yaw: float = 0.0) -> Node3D:
	match gift:
		Gift.CHEST:
			return crypt.add_chest(at)
		Gift.SHRINE:
			return crypt.add_place("shrine", at, _pick_title(crypt), CryptLook.CANDLE, yaw)
		Gift.GRAVE:
			return crypt.add_place("master_grave", at, "Grave of the Oathkeeper", Color(0.45, 0.85, 0.95), yaw)
		Gift.FORGE:
			return crypt.add_place("forge", at, "The Coffin Smith's Forge", Color(1.0, 0.45, 0.16), yaw)
		Gift.ALTAR:
			return crypt.add_place("school_altar", at, "Altar of the Lost Order", Color(0.62, 0.52, 1.0), yaw)
		Gift.HOARD:
			return crypt.add_place("res://scripts/worlds/eternal_crypt/cursed_hoard.gd", at, _pick_title(crypt), CryptLook.CANDLE, yaw)
	return null


## No two places of a world have the same name.
func _pick_title(crypt: EternalCrypt) -> String:
	var titles: Array = _TITLES[gift]
	var used: int = crypt.gifts_given.get(gift, 0)
	crypt.gifts_given[gift] = used + 1
	return titles[used % titles.size()]
