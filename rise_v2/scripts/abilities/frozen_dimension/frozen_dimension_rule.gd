class_name FrozenDimensionRule
extends TraitRule
## The rule of the Frozen Dimension Fusion (Frost + Void). Runs while the
## player has the "frozen_dimension" trait. See FrostRules.
##
## A Void hit on a Frozen normal enemy knocks it out of the world. Three
## seconds later it falls back onto the spot it was taken from, still Frozen,
## and hurts everything it lands on. If a Brittle enemy is within 10 m, it
## falls on that instead. GoneBodies keeps those who are gone.
##
##   var rule: FrozenDimensionRule = FrozenDimensionRule.find(self)
##   rule.gone.take(index)               null without the Fusion

const GROUP: String = "frozen_dimension_rule"
const SOURCE: StringName = &"frozen_dimension"
const _DAMAGE: float = 24.0
const _MOST_NOTED: int = 40

var gone: GoneBodies

## Serials of Frozen enemies that Void has just hit.
var _noted: Array[int] = []


static func find(node: Node) -> FrozenDimensionRule:
	return node.get_tree().get_first_node_in_group(GROUP) as FrozenDimensionRule


func _enter_tree() -> void:
	add_to_group(GROUP)


func _on_horde_ready() -> void:
	gone = GoneBodies.new(horde)
	horde.status.rift.hit_listeners.append(_on_hit)
	horde.status.rift.settlers.append(gone.sink)
	var view: GoneView = GoneView.new()
	view.gone = gone
	add_child(view)


func _end() -> void:
	horde.status.rift.hit_listeners.erase(_on_hit)
	horde.status.rift.settlers.erase(gone.sink)
	gone.let_out()


## Called in the middle of a hit, so it only writes down who was hit.
func _on_hit(index: int, hit: HitInfo) -> void:
	if hit.school == Schools.School.VOID and not hit.is_secondary and _noted.size() < _MOST_NOTED and horde.status.ice.is_frozen(index):
		_noted.append(horde.agents.serials[index])


func _step(delta: float) -> void:
	gone.damage = _DAMAGE * player.stats.get_damage_multiplier(Schools.School.FROST)
	for serial in _noted:
		var index: int = horde.agents.find(serial)
		if index != -1 and horde.status.ice.is_frozen(index):
			gone.take(index)
	_noted.clear()
	gone.step(delta)
