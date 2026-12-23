extends TraitRule
## Weak Seams (Severer, Uncommon). Cuts take limbs sooner from an enemy
## that carries another school's state.

const _ARM_BELOW: float = 0.85
const _LEG_BELOW: float = 0.55


func _on_horde_ready() -> void:
	horde.bodies.status_arm_below = _ARM_BELOW
	horde.bodies.status_leg_below = _LEG_BELOW


func _end() -> void:
	horde.bodies.status_arm_below = horde.bodies.arm_below
	horde.bodies.status_leg_below = horde.bodies.leg_below
