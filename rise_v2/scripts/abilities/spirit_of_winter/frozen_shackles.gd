class_name FrozenShackles
extends RefCounted
## Frozen Shackles, Soul Chains with the Spirit of Winter Fusion. Each
## prisoner that stands in ice is an anchor and slows the tough enemy they
## are all chained to. SoulChain calls it a few times a second.

const EACH: float = 0.1
const _MOST: float = 0.5
const _MOST_BOSS: float = 0.3
const _TIME: float = 0.5


## Returns the keys of the anchors.
static func weigh(chain: SoulChain) -> Dictionary:
	var ice: IceRules = IceRules.find(chain)
	var anchors: Dictionary = {}
	for foe in chain.get_prisoners():
		var index: int = foe.get_index()
		if not foe.is_alive() or (index != -1 and not ice.is_iced(index)) or (index == -1 and ice.get_boss_ice(foe.get_boss()) == null):
			continue
		anchors[foe.get_key()] = true
	if anchors.is_empty() or not chain.anchor.is_alive():
		return anchors
	var share: float = EACH * anchors.size()
	if chain.anchor.get_boss() != null:
		ice.chill_boss(chain.anchor.get_boss(), _TIME, minf(share, _MOST_BOSS))
	else:
		ice.chill(chain.anchor.get_index(), _TIME, minf(share, _MOST))
	return anchors


## Ice grips the floor around a new anchor.
static func show_anchor(chain: SoulChain, foe: Foe, seconds: float) -> void:
	for n in 4:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 4.0 + 0.4)
		IceSpikes.raise(chain, foe.get_position() + out * 0.45, 0.55, 0.3, seconds, out * 0.5)
	FrostFx.chips(chain, foe.get_position() + Vector3.UP * 0.3)
