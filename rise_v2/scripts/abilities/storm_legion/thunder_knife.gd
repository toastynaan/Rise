class_name ThunderKnife
extends RefCounted
## Thunder Knife, what Shadow Assassin becomes with Storm Legion. It travels
## as a bolt. On the way to its target it goes through up to MOST Shocked
## enemies and stabs each. The stab at the end is the ability's own.
##
##   ThunderKnife.travel(army, from, target, make_hit)
##       `make_hit` gives a new HitInfo for each stab

const MOST: int = 4
const STATUS_TIME: float = 4.0
const POWER: float = 7.0
const _LEAP: float = 9.0
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)


## Returns how many it stabbed on the way.
static func travel(army: ArmySim, from: Vector3, target: Vector3, make_hit: Callable) -> int:
	var skip: Dictionary = {}
	var end: Foe = LightningTargets.nearest(army, target, 0.6)
	if end != null:
		skip[end.get_key()] = true
	var at: Vector3 = from
	var stabbed: int = 0
	while stabbed < MOST:
		var foe: Foe = LightningTargets.nearest(army, at, _LEAP, skip, true)
		if foe == null:
			break
		skip[foe.get_key()] = true
		stabbed += 1
		var to: Vector3 = foe.get_position()
		var way: Vector3 = (to - at).slide(Vector3.UP).normalized()
		_show_leg(army, at, to)
		army.renderer.show_phantom(SummonLooks.Look.ASSASSIN, to - way * 0.8, way)
		ShadowCut.spawn(Level.of(army), to + _CHEST, way, 1.7)
		foe.strike(make_hit.call(), way)
		at = to
	_show_leg(army, at, target)
	LightningFx.burst(army, target, 1.4)
	LightningFx.flash(army, target, 6.0, 0.6)
	Sfx.play(&"bolt", -6.0)
	return stabbed


static func _show_leg(army: ArmySim, from: Vector3, to: Vector3) -> void:
	LightningBolts.draw(army, from + _CHEST, to + _CHEST, 0.5, 0.3, 0.6, LightningBolts.COLD)
	LightningFx.sparks(army, to + _CHEST)
