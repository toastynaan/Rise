class_name CrimsonEdgeRule
extends TraitRule
## The rule of the Crimson Edge Fusion (Blood + Blade). Runs while the
## player has the "crimson_edge" trait. See BloodRules.
##
## When a cut kills, the blood it throws hangs in the air, then flies as
## needles at the nearest enemies and wounds them. It also wets the floor,
## which Guillotine drinks. See BloodNeedles. Needles do not cut, so the
## enemies they kill throw none.

const SOURCE: StringName = &"crimson_edge"
const DAMAGE: float = 6.0
const _PER_KILL: int = 2
const _FORCE: float = 2.0
const _SPILL: float = 0.6


## A finished hit for needles that deal `damage`.
static func make_needle_hit(owner_player: PlayerController, damage: float, source: StringName) -> HitInfo:
	var hit: HitInfo = owner_player.offense.make_hit(HitInfo.Kind.BLUNT, damage, _FORCE, Schools.School.BLOOD)
	hit.is_secondary = true
	hit.source = source
	return hit


func _on_horde_ready() -> void:
	horde.agent_killed.connect(_on_killed)


func _end() -> void:
	horde.agent_killed.disconnect(_on_killed)


func _on_killed(death: DeathInfo) -> void:
	if death.kind != HitInfo.Kind.CUT or death.is_secondary:
		return
	SpilledBlood.of(self).spill(death.position, _SPILL)
	var way: Vector3 = death.velocity.slide(Vector3.UP).normalized()
	var count: int = roundi(_PER_KILL * death.body_scale)
	BloodNeedles.of(self).throw(death.position + Vector3.UP * death.body_scale * 1.1, count, make_needle_hit(player, DAMAGE, SOURCE), way)
