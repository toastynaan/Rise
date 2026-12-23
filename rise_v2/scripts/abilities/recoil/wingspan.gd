class_name Wingspan
extends RefCounted
## Guardian Shields with the Recoil Fusion. While the player is fired the
## shields lock into two wings, three meters to each side, and mow down what
## they meet, each enemy once in a flight. Used by guardian_shields.gd.

const _REACH: float = 3.0
const _HEIGHT: float = 1.05
const _WORTH: float = 2.0
const _FORCE: float = 11.0
const _SWEEP: float = 0.28

var _shot: int = -1
var _last: Vector3
var _struck: Dictionary = {}


## Puts the shields where the wings are. False while the player is not fired.
func spread(ability: Ability, shields: Array[OrbitShield], delta: float) -> bool:
	var rule: RecoilRule = RecoilRule.of(ability)
	if rule == null or not rule.flight.is_flying() or ability.get_parent() != ability.player.loadout:
		return false
	var here: Vector3 = ability.player.global_position
	var way: Vector3 = rule.flight.way if rule.flight.way != Vector3.ZERO else ability.player.get_facing_direction()
	var side: Vector3 = way.cross(Vector3.UP)
	if _shot != rule.flight.shots:
		_shot = rule.flight.shots
		_last = here
		_struck.clear()
	_place(ability, shields, here, way, side, delta)
	_mow(ability, here, way, side)
	_last = here
	return true


## Half of them on each side, each as wide as its share of the wing.
func _place(ability: Ability, shields: Array[OrbitShield], here: Vector3, way: Vector3, side: Vector3, delta: float) -> void:
	var per_side: int = maxi(ceili(shields.size() * 0.5), 1)
	var span: float = ability.scaled_area(_REACH) / per_side
	for n in shields.size():
		@warning_ignore("integer_division")
		var slot: float = (n / 2 + 0.5) * span + 0.25
		var turn: float = 1.0 if n % 2 == 0 else -1.0
		shields[n].size = clampf(span / 0.85, 1.0, 2.2)
		# The tips trail behind, like a bird's.
		var facing: Vector3 = (way + side * turn * 0.25).normalized()
		shields[n].move_to(here + side * turn * slot - way * slot * _SWEEP + Vector3.UP * _HEIGHT, facing, delta, 0.35)


func _mow(ability: Ability, here: Vector3, way: Vector3, side: Vector3) -> void:
	var hit: HitInfo = ability.make_hit(HitInfo.Kind.BLUNT, ability.value("damage") * _WORTH, _FORCE)
	hit.throws = true
	for foe in LightningTargets.along(ability, _last, here, ability.scaled_area(_REACH) + 0.3, _struck):
		var out: float = signf(RiftSpots.flat(foe.get_position() - here).dot(side))
		foe.strike(hit, (way + side * out * 0.7).normalized())
