class_name DeathWarrantRule
extends TraitRule
## The rule of the Death Warrant Fusion (Soul + Blade). Runs while the
## player has the "death_warrant" trait. See SoulRules.
##
## One Marked enemy at a time is Condemned: a ghostly blade hangs over its
## neck. The first cut that lands on it beheads it at any health, and the
## blade passes to another Marked enemy 5 to 10 m away. Each beheading in a
## row makes every cut 5% longer. Five seconds without one end the row.
##
## A heavy enemy or boss is Condemned only when no normal one is in reach.
## The cut bites it, and the blade moves on.
##
## HordeDamage asks it about every cut, through `marks.warrant`, which is
## null without the Fusion. Side effects and the army's cuts do not count.
##
##   rule.is_condemned(foe.get_key())
##   rule.get_nearest(place, 6.0)       a Condemned enemy near, or null
##   rule.condemn(foes, 3.0)            Open Season: all of them at once
##   rule.passed_count                  goes up each time the blade has passed
##                                      on after a beheading
##
## Class steps handled here:
##   two_necks          two enemies are Condemned at a time
##   above_every_neck   the tenth beheading in a row condemns every Marked
##                      enemy near, once for each row

const SOURCE: StringName = &"death_warrant"
const PER_SECOND: int = 2
const ROW_TIME: float = 5.0
const ROW_GAIN: float = 0.05
const MOST_GAIN: float = 0.5
const _NEAREST: float = 5.0
const _FARTHEST: float = 10.0
## Enemies further than this from the player are not Condemned, and the
## blade leaves one that is left behind.
const _REACH: float = 17.0
const _LOST: float = 24.0
const _TOUGH_REACH: float = 13.0
const _LOOK_TICKS: int = 10
const _MARK_TICKS: int = 60
const _NECK_ROW: int = 10
const _NECK_REACH: float = 15.0
const _NECK_MOST: int = 40
const _NECK_TIME: float = 3.0

var blades: HangingBlades
var row: int = 0
var passed_count: int = 0
## Counted for tests.
var behead_count: int = 0
## The enemy that lost its head in this tick. HordeDamage cuts it there.
var beheaded_index: int = -1

var _usual: Array[Foe] = []
## Open Season: [foe, seconds left], by key.
var _season: Dictionary = {}
var _limit: PerSecond = PerSecond.new(PER_SECOND)
var _row_left: float = 0.0
var _had_necks: bool = false
## What happened since the last tick: [key, place, direction].
var _heads: Array[Array] = []
var _bites: Array[Foe] = []
var _tick: int = 0


## Null without the Fusion.
static func find(source: Node) -> DeathWarrantRule:
	var marks: MarkRules = MarkRules.find(source)
	return marks.warrant if marks != null else null


func _on_horde_ready() -> void:
	horde.status.marks.warrant = self
	horde.status.marks.boss_damage_listeners.append(_on_boss_damage)
	blades = HangingBlades.new()
	add_child(blades)


func _end() -> void:
	horde.status.marks.warrant = null
	horde.status.marks.boss_damage_listeners.erase(_on_boss_damage)
	player.offense.cut_length = 1.0


func is_condemned(key: int) -> bool:
	return _season.has(key) or _find_usual(key) != -1


## The keys of everybody Condemned now.
func get_keys() -> Dictionary:
	var keys: Dictionary = {}
	for key: int in _season:
		keys[key] = true
	for foe in _usual:
		keys[foe.get_key()] = true
	return keys


func get_nearest(place: Vector3, reach: float) -> Foe:
	var best: Foe = null
	var all: Array[Foe] = _usual.duplicate()
	for key: int in _season:
		all.append(_season[key][0])
	for foe in all:
		var distance: float = RiftSpots.flat_distance(foe.get_position(), place)
		if foe.is_alive() and distance <= reach:
			reach = distance
			best = foe
	return best


func condemn(foes: Array[Foe], seconds: float) -> void:
	for foe in foes:
		_season[foe.get_key()] = [foe, seconds]


## Asked about every cut on the swarm. True if it takes the head.
func note_cut(index: int, hit: HitInfo, direction: Vector3) -> bool:
	if hit.is_secondary or hit.school == Schools.School.NECROMANCY:
		return false
	var key: int = horde.agents.serials[index]
	if not is_condemned(key):
		return false
	if horde.is_agent_heavy(index):
		_bites.append(Foe.from_swarm(horde, index))
		return false
	if not _season.has(key) and not _limit.claim():
		return false
	beheaded_index = index
	behead_count += 1
	_heads.append([key, horde.agents.positions[index], direction])
	return true


func _on_boss_damage(enemy: BigEnemy, hit: HitInfo, _amount: float) -> void:
	if hit.kind == HitInfo.Kind.CUT and not hit.is_secondary and hit.school != Schools.School.NECROMANCY and is_condemned(-enemy.get_instance_id()):
		_bites.append(Foe.from_boss(enemy))


func _step(delta: float) -> void:
	_tick += 1
	beheaded_index = -1
	for head in _heads:
		_settle_head(head)
	for foe in _bites:
		_settle_bite(foe)
	var has_passed: bool = not _heads.is_empty()
	_bites.clear()
	_heads.clear()
	_run_season(delta)
	_drop_lost()
	_fill()
	if has_passed:
		passed_count += 1
	_run_row(delta)
	_show()


func _settle_head(head: Array) -> void:
	var place: Vector3 = head[1]
	blades.fall(head[0], place)
	SlashFlash.along(Level.of(self), place + Vector3.UP * 1.55, (head[2] as Vector3).cross(Vector3.UP) + Vector3.UP * 0.15, 2.4, 0.08, Schools.School.SOUL)
	Sfx.play(&"cleave", -6.0)
	row += 1
	_row_left = ROW_TIME
	_season.erase(head[0])
	var slot: int = _find_usual(head[0])
	if slot != -1:
		_usual.remove_at(slot)
		_pass_on(place)


func _settle_bite(foe: Foe) -> void:
	var key: int = foe.get_key()
	if not is_condemned(key):
		return
	blades.fall(key, foe.get_position())
	horde.status.marks.bite_foe(foe, SOURCE)
	_season.erase(key)
	var slot: int = _find_usual(key)
	if slot != -1:
		_usual.remove_at(slot)
		_pass_on(foe.get_position())


func _run_season(delta: float) -> void:
	for key: int in _season.keys():
		_season[key][1] -= delta
		if _season[key][1] <= 0.0 or not (_season[key][0] as Foe).is_alive():
			_season.erase(key)


## Those who died some other way or were left behind.
func _drop_lost() -> void:
	for n in range(_usual.size() - 1, -1, -1):
		var place: Vector3 = _usual[n].get_position()
		var is_dead: bool = not _usual[n].is_alive()
		if is_dead or RiftSpots.flat_distance(place, player.global_position) > _LOST:
			_usual.remove_at(n)
			if is_dead:
				_pass_on(place)
		elif _tick % _MARK_TICKS == 0:
			horde.status.marks.mark_foe(_usual[n])


func _fill() -> void:
	if _tick % _LOOK_TICKS != 0 or _usual.size() >= _get_most():
		return
	_pass_on(player.global_position)


func _get_most() -> int:
	return 2 if player.traits.has(&"two_necks") else 1


## Condemns the next one, seen from where the last one fell.
func _pass_on(from: Vector3) -> void:
	if _usual.size() >= _get_most():
		return
	var foe: Foe = _find_next(from)
	if foe != null:
		_usual.append(foe)


func _find_next(from: Vector3) -> Foe:
	var agents: HordeAgents = horde.agents
	var marks: MarkRules = horde.status.marks
	var here: Vector3 = player.global_position
	var best: int = -1
	var best_score: float = INF
	var tough: int = -1
	for index in marks.find_marked_near(here, _REACH):
		if is_condemned(agents.serials[index]):
			continue
		if horde.is_agent_heavy(index):
			if marks.can_bite(index) and RiftSpots.flat_distance(agents.positions[index], here) <= _TOUGH_REACH:
				tough = index
			continue
		var away: float = RiftSpots.flat_distance(agents.positions[index], from)
		# Anyone in the ring will do, those nearer to the player first.
		var outside: float = maxf(_NEAREST - away, away - _FARTHEST)
		var score: float = maxf(outside, 0.0) * 10.0 + RiftSpots.flat_distance(agents.positions[index], here)
		if score < best_score:
			best_score = score
			best = index
	if best == -1:
		best = tough
	if best != -1:
		return Foe.from_swarm(horde, best)
	for enemy in Hits.get_big_enemies(self):
		if not is_condemned(-enemy.get_instance_id()) and marks.can_bite_boss(enemy) and enemy.get_flat_distance_to(here) <= _TOUGH_REACH + enemy.radius:
			return Foe.from_boss(enemy)
	return null


func _run_row(delta: float) -> void:
	_row_left -= delta
	if _row_left <= 0.0:
		row = 0
		_had_necks = false
	player.offense.cut_length = 1.0 + minf(row * ROW_GAIN, MOST_GAIN)
	if row >= _NECK_ROW and not _had_necks and player.traits.has(&"above_every_neck"):
		_had_necks = true
		_condemn_all()


func _condemn_all() -> void:
	var foes: Array[Foe] = []
	for index in horde.status.marks.find_marked_near(player.global_position, _NECK_REACH):
		if foes.size() < _NECK_MOST:
			foes.append(Foe.from_swarm(horde, index))
	condemn(foes, _NECK_TIME)
	SoulFx.ring(self, player.global_position, _NECK_REACH)
	Sfx.play(&"judgement", -5.0)


func _show() -> void:
	# The blade grows with the row, so that the row can be read from it.
	var size: float = 1.0 + 0.5 * (player.offense.cut_length - 1.0) / MOST_GAIN
	for foe in _usual:
		blades.show_over(foe, 1.45 * size, HangingBlades.CONDEMNED)
	for key: int in _season:
		if _find_usual(key) == -1:
			blades.show_over(_season[key][0], 1.15, HangingBlades.CONDEMNED)


func _find_usual(key: int) -> int:
	for n in _usual.size():
		if _usual[n].get_key() == key:
			return n
	return -1
