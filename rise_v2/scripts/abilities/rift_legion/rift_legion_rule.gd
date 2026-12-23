class_name RiftLegionRule
extends TraitRule
## The rule of the Rift Legion Fusion (Void + Necromancy). Runs while the
## player has the "rift_legion" trait. See VoidRules. GraveRoads does the
## work: it is an order of the army.
##
##   var rule: RiftLegionRule = RiftLegionRule.find(self)
##   rule.roads.travel_count

const SOURCE: StringName = &"rift_legion"

var roads: GraveRoads

var _army: ArmySim


## Null without the Fusion.
static func find(source: Node) -> RiftLegionRule:
	return source.get_tree().get_first_node_in_group(SOURCE) as RiftLegionRule


func _enter_tree() -> void:
	add_to_group(SOURCE)


func _on_horde_ready() -> void:
	_army = ArmySim.find(self)
	if _army == null:
		return
	roads = GraveRoads.new(_army)
	_army.orders.append(roads)


func _end() -> void:
	if roads != null and is_instance_valid(_army):
		roads.let_all_go()
		_army.orders.erase(roads)
