class_name OpenVeinRule
extends TraitRule
## The rule of the Open Vein Fusion (Blood + Void). Runs while the player
## has the "open_vein" trait. See BloodRules.
##
## A Blood or Void attack that hits an enemy with five wounds also comes out
## of the furthest other one within 20 m, on that enemy and on those beside
## it. An attack is one HitInfo, and `HitInfo.passed_wound` says that it has
## been through. What comes out is a side effect, so it goes into no other
## wound. At most EXITS_PER_SECOND.
##
## Bosses report through `horde.wounds.vein`, which is null without the
## Fusion.
##
##   rule.open_wide(8.0)   for a while one wound is enough, and an attack
##                         comes out of three enemies at once

const GROUP: String = "open_vein_rule"
const SOURCE: StringName = &"open_vein"
const LEAST_WOUNDS: int = 5
const REACH: float = 20.0
const EXITS_PER_SECOND: int = 8
const _WIDE_EXITS: int = 3
const _SHARE: float = 0.8
const _SPLASH: float = 1.7
const _MOST_SPLASHED: int = 5
const _MOST_WAITING: int = 6

## Counted for tests.
var exit_count: int = 0

var _limit: PerSecond = PerSecond.new(EXITS_PER_SECOND)
var _wide_left: float = 0.0
## Attacks that went in during this tick: [place, key of the enemy, hit].
var _waiting: Array[Array] = []


static func find(node: Node) -> OpenVeinRule:
	return node.get_tree().get_first_node_in_group(GROUP) as OpenVeinRule


func _enter_tree() -> void:
	add_to_group(GROUP)


func open_wide(seconds: float) -> void:
	_wide_left = maxf(_wide_left, seconds)


func is_wide() -> bool:
	return _wide_left > 0.0


## BigEnemy reports every hit on a boss here.
func note_boss_hit(enemy: BigEnemy, hit: HitInfo) -> void:
	_note(enemy.global_position, -enemy.get_instance_id(), horde.wounds.get_boss_count(enemy), hit)


func _on_horde_ready() -> void:
	horde.status.rift.hit_listeners.append(_on_hit)
	horde.wounds.vein = self


func _end() -> void:
	horde.status.rift.hit_listeners.erase(_on_hit)
	horde.wounds.vein = null


func _on_hit(index: int, hit: HitInfo) -> void:
	if horde.agents.wounds[index] > 0:
		_note(horde.agents.positions[index], horde.agents.serials[index], horde.wounds.get_count(index), hit)


## Nobody may be hit from here. The exit opens in the next tick.
func _note(place: Vector3, key: int, wounds: int, hit: HitInfo) -> void:
	if hit.passed_wound or hit.is_secondary or hit.damage <= 0.0 or wounds < _get_least():
		return
	if hit.school != Schools.School.BLOOD and hit.school != Schools.School.VOID:
		return
	if _waiting.size() < _MOST_WAITING:
		hit.passed_wound = true
		_waiting.append([place, key, hit])


func _step(delta: float) -> void:
	_wide_left -= delta
	if _waiting.is_empty():
		return
	var entries: Array[Array] = _waiting
	_waiting = []
	for entry in entries:
		if not _come_out(entry[0], entry[1], entry[2]):
			# It found no other wound. It may try again.
			(entry[2] as HitInfo).passed_wound = false


func _come_out(from: Vector3, key: int, hit: HitInfo) -> bool:
	var skip: Dictionary = {key: true}
	for n in _WIDE_EXITS if is_wide() else 1:
		if _limit.count() >= _limit.most:
			break
		var exit: Prey = Wounded.furthest(self, from, REACH, _get_least(), skip)
		if exit == null:
			break
		_limit.claim()
		if skip.size() == 1:
			VeinTears.open(self, from + Vector3.UP * 1.1, 0.75)
		skip[exit.key] = true
		exit_count += 1
		_strike(exit, from, hit)
	return skip.size() > 1


func _strike(exit: Prey, from: Vector3, hit: HitInfo) -> void:
	var out: HitInfo = PortalShots.copy_hit(hit, _SHARE)
	out.is_secondary = true
	out.source = SOURCE
	var place: Vector3 = exit.get_place()
	var way: Vector3 = RiftSpots.flat(place - from).normalized()
	var chest: Vector3 = place + Vector3.UP * 1.15 * exit.get_size()
	VeinTears.open(self, chest, 1.15 * sqrt(exit.get_size()))
	BloodFx.spray(self, chest, -way + Vector3.UP * 0.5, 1.5)
	BloodFx.ring(self, place, _SPLASH)
	exit.strike(out, way)
	var done: int = 0
	for foe in LightningTargets.around(self, place, _SPLASH):
		if done >= _MOST_SPLASHED:
			break
		if foe.get_key() != exit.key:
			done += 1
			foe.strike(out, RiftSpots.flat(foe.get_position() - place).normalized())
	Sfx.play(&"impact", -12.0)


func _get_least() -> int:
	return 1 if is_wide() else LEAST_WOUNDS
