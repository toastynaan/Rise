class_name SpiritOfWinterRule
extends TraitRule
## The rule of the Spirit of Winter Fusion (Frost + Soul). Runs while the
## player has the "spirit_of_winter" trait. See FrostRules.
##
## A Marked enemy that dies in ice calls the white wolf. Each further one
## starts its time again and makes it larger. See SpiritWolf.

const _GROUP: String = "spirit_of_winter_rule"
## The wolf is fed this many times in one tick at most.
const _MOST_AT_ONCE: int = 6

## Where they died since the last tick.
var _dead: PackedVector3Array = PackedVector3Array()


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _on_horde_ready() -> void:
	horde.agent_killed.connect(_on_killed)


func _end() -> void:
	horde.agent_killed.disconnect(_on_killed)
	var wolf: SpiritWolf = horde.get_tree().get_first_node_in_group("spirit_wolf") as SpiritWolf
	if wolf != null:
		wolf.queue_free()


func _on_killed(death: DeathInfo) -> void:
	if death.iced and death.statuses & Status.flag(Status.Kind.MARKED) and _dead.size() < _MOST_AT_ONCE:
		_dead.append(death.position)


func _step(_delta: float) -> void:
	if _dead.is_empty():
		return
	var wolf: SpiritWolf = SpiritWolf.find(self)
	if wolf == null or wolf.state == SpiritWolf.State.GO:
		if wolf != null:
			wolf.remove_from_group("spirit_wolf")
		wolf = SpiritWolf.call_to(player, _dead[0])
		_dead.remove_at(0)
	# One that came for a ride stays.
	wolf.is_guest = false
	for place in _dead:
		wolf.feed()
	_dead.clear()
