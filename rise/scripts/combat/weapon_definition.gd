class_name WeaponDefinition
extends Resource
## Describes a manual melee weapon: its combo steps, in order.
##
## Prototype version. It holds only what the sword combo needs today. More
## fields (visuals, tags, upgrade hooks) get added when a feature needs them.

@export var display_name: String = ""
## One entry per attack in the combo. The player's sword has three.
@export var combo_steps: Array[MeleeAttackStep] = []
## Seconds after an attack ends during which another press continues the
## combo. After that, the combo starts over from the first step.
@export var chain_window: float = 0.45
