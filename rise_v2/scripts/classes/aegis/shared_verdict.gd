extends AegisStep
## Shared Verdict, the Bulwark's Synergy: an ability of another school that
## hits a Branded enemy makes it feel an answer, as if it had struck the
## barrier. At most five times a second.

const _MOST: int = 5

var _limit: PerSecond = PerSecond.new(_MOST)
## Enemies to answer in the next tick. Nobody is hit in the middle of a hit.
var _due: Array[Foe] = []


func _on_horde_ready() -> void:
	super()
	horde.status.rift.hit_listeners.append(_on_hit)
	horde.status.marks.boss_damage_listeners.append(_on_boss_hit)


func _end() -> void:
	horde.status.rift.hit_listeners.erase(_on_hit)
	horde.status.marks.boss_damage_listeners.erase(_on_boss_hit)


func _step(_delta: float) -> void:
	var due: Array[Foe] = _due
	_due = []
	for foe in due:
		if foe.is_alive():
			aegis.answer_foe(foe, RiftSpots.flat(foe.get_position() - player.global_position).normalized())


func _on_hit(index: int, hit: HitInfo) -> void:
	if hit.school != Schools.School.AEGIS and horde.status.has(index, Status.Kind.BRANDED) and _limit.claim():
		_due.append(Foe.from_swarm(horde, index))


func _on_boss_hit(enemy: BigEnemy, hit: HitInfo, _amount: float) -> void:
	if hit.is_secondary or hit.school == Schools.School.AEGIS or not enemy.status.has(Status.Kind.BRANDED):
		return
	if _limit.claim():
		_due.append(Foe.from_boss(enemy))
