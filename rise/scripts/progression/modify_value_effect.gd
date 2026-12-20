class_name ModifyValueEffect
extends UpgradeEffect
## Upgrade effect that changes one number on one of the player's nodes.
##
## Example: "Sharpened Steel" adds 0.2 to `damage_multiplier` on the node
## `Combat/MeleeAttacker`.
##
## Taking the upgrade again applies the change again. ADD stacks by adding,
## MULTIPLY stacks by multiplying.

enum Operation { ADD, MULTIPLY }

## Path to the node, starting from the Player. Example: "Combat/MeleeAttacker".
@export var target_node: NodePath
## Name of the variable to change on that node.
@export var property: StringName
@export var operation: Operation = Operation.ADD
@export var amount: float = 0.0


func apply(player: Node) -> void:
	var node: Node = player.get_node_or_null(target_node)
	if node == null or not property in node:
		push_error("ModifyValueEffect: no '%s' on node '%s'" % [property, target_node])
		return

	var current: float = node.get(property)
	if operation == Operation.ADD:
		node.set(property, current + amount)
	else:
		node.set(property, current * amount)
