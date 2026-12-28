class_name PatientSwords
extends Node
## Patient Swords (Phantom Blades, with Death Warrant). The swords do not
## stab whom the player passes. Each Marks its enemy and hangs over its neck
## for six seconds. When that enemy starts Fading it drops and takes the
## head. A heavy enemy or boss is cut and bitten.
##
## Phantom Blades makes it as a child and sets `ability` and `make_cut`.

const MOST: int = 15
const TIME: float = 6.0

var ability: Ability
var make_cut: Callable
## Counted for tests.
var drop_count: int = 0

## [foe, seconds left], by key.
var _swords: Dictionary = {}


func count() -> int:
	return _swords.size()


## False when there is no sword left to hang, or no Fusion.
func hang(foe: Foe) -> bool:
	if DeathWarrantRule.find(self) == null:
		return false
	if not _swords.has(foe.get_key()) and _swords.size() >= MOST:
		return false
	_swords[foe.get_key()] = [foe, TIME]
	MarkRules.find(self).mark_foe(foe, TIME)
	return true


func _physics_process(delta: float) -> void:
	var rule: DeathWarrantRule = DeathWarrantRule.find(self)
	if rule == null or _swords.is_empty():
		return
	var marks: MarkRules = MarkRules.find(self)
	for key: int in _swords.keys():
		var foe: Foe = _swords[key][0]
		_swords[key][1] -= delta
		if not foe.is_alive() or _swords[key][1] <= 0.0:
			_swords.erase(key)
			continue
		if marks.is_foe_fading(foe):
			_swords.erase(key)
			_drop(foe, marks, rule)
		elif not rule.is_condemned(key):
			rule.blades.show_over(foe, 0.85, HangingBlades.PATIENT)


func _drop(foe: Foe, marks: MarkRules, rule: DeathWarrantRule) -> void:
	drop_count += 1
	var place: Vector3 = foe.get_position()
	var serial: int = foe.get_key()
	var way: Vector3 = RiftSpots.flat(place - ability.player.global_position).normalized()
	var hit: HitInfo = make_cut.call()
	hit.cut_height = SliceRules.CUT_AT_NECK
	hit.cut_diagonal = false
	hit.execute_below = MarkRules.MOST_LINE
	rule.blades.fall(serial, place)
	marks.bite_foe(foe, hit.source)
	foe.strike(hit, way)
	if not foe.is_alive() and foe.get_boss() == null:
		marks.executed.emit(serial, place, hit.source)
	var side: Vector3 = way.cross(Vector3.UP)
	SlashFlash.along(Level.of(self), place + Vector3.UP * 1.55, side, 1.8, SlashFlash.THICKNESS, Schools.School.SOUL)
	SearingEdgeRule.leave(self, place + Vector3.UP * 1.5 - side, place + Vector3.UP * 1.5 + side, hit)
	ability.player.offense.report_cut(way, ability)
	Sfx.play(&"slash", -8.0)
