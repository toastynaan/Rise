extends RaiseSummons
## Shadow Archer. Archers that stay close to the player and shoot.
##
##   Uncommon    an arrow that kills flies on into the enemy behind
##               (DeadArrows)
##   Rare        Volley, or Blast Arrows
##   Epic        Rear Guard: they shoot first at what closes in on the
##               player's back (ArmyBrain)
##               Pyre Archers, with Infernal Legion: every third arrow
##               burns, and an arrow that hits a Burning enemy lights those
##               beside it (DeadArrows)
##               Arrows from Below, with Rift Legion: with nobody to shoot
##               at they shoot through graves. See ArrowsFromBelow
##   Legendary   Black Rain. See BlackRain


var _below: ArrowsFromBelow


func _physics_process(delta: float) -> void:
	super(delta)
	if army == null or army.player == null or not is_on("arrows_from_below"):
		return
	if _below == null:
		_below = ArrowsFromBelow.new()
		army.set_arrows_from_below(_below)
	_below.step(army)


func _exit_tree() -> void:
	super()
	if _below != null and is_instance_valid(army):
		army.set_arrows_from_below(null)


func _get_rules() -> Array[StringName]:
	return [&"piercing_kills", &"blast_arrows", &"rear_guard", &"black_rain", &"pyre_arrows", &"arrows_from_below"]
