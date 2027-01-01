class_name AnchorChain
extends RefCounted
## Anchor Chain, what Soul Chains becomes with the Devouring Abyss. The chain
## is bolted to the hole and drags its normal prisoners along behind it. When
## its tough one is a heavy enemy or a boss, that one holds the hole under
## its own feet instead, for as long as the chain lasts.
##
## Owned by a SoulChain.

const _PULL: float = 0.22
## They are dragged onto the hole, not only up to it.
const _LEASH_SHARE: float = 0.8

var _hole: HungryHole


## Null without the Fusion, or for a double's chain.
static func make(source: Ability) -> AnchorChain:
	var hole: HungryHole = AbyssRule.get_hole(source)
	if hole == null or source.player.offense.double_share > 0.0:
		return null
	var bolt: AnchorChain = AnchorChain.new()
	bolt._hole = hole
	return bolt


func is_ready() -> bool:
	return is_instance_valid(_hole)


func get_place() -> Vector3:
	return _hole.global_position


## Called on every tick with the chain's anchor.
func step(anchor: Foe, is_tough: bool) -> void:
	if is_tough:
		_hole.pinned = anchor


func release(anchor: Foe) -> void:
	if is_ready() and _hole.pinned != null and _hole.pinned.get_key() == anchor.get_key():
		_hole.pinned = null


## Moves one prisoner on. Called after everybody has moved.
func drag(horde: HordeSim, index: int) -> void:
	var agents: HordeAgents = horde.agents
	var offset: Vector3 = RiftSpots.flat(agents.positions[index] - _hole.global_position)
	var distance: float = offset.length()
	var leash: float = _hole.radius * _LEASH_SHARE
	if distance <= leash:
		return
	var place: Vector3 = agents.positions[index] - offset / distance * minf(distance - leash, _PULL)
	if horde.nav.is_walkable_at(place):
		place.y = horde.nav.height_at(place)
		agents.positions[index] = place
