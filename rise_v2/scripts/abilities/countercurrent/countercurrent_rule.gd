class_name CountercurrentRule
extends AegisStep
## The Countercurrent Fusion (Aegis + Lightning). The answer to a blow does not
## knock the attacker back. It leaves them and the two enemies beside them
## Shocked and numb. When the player runs through a numb enemy, the barrier
## answers as if that one had struck, but loses nothing. At most three of these
## a second.
##
##   var rule: CountercurrentRule = CountercurrentRule.find(self)
##   rule.ran_through            the player ran through this numb enemy. It comes
##                               for every one, answered or not
##   rule.passes                 how many so far
##   rule.lift_limit(30, 2.0)    for two seconds every one is answered, up to 30
##
## Heavy enemies still stand in the way when numb. Bosses are only Shocked.

signal ran_through(foe: Foe)

const SHOCK_TIME: float = 3.0
## Low on purpose: the charge is there for other Lightning abilities, and shock
## arcs already lead those builds.
const SHOCK_POWER: float = 1.0
const _A_SECOND: int = 3
const _BESIDE: int = 2
const _BESIDE_REACH: float = 2.5
const _THROUGH: float = 1.05
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)

var passes: int = 0

var _limit: PerSecond = PerSecond.new(_A_SECOND)
var _free_left: int = 0
var _free_time: float = 0.0
var _passed: PassedEnemies = PassedEnemies.new()
## Who was answered since the last tick.
var _due: Array[Foe] = []


static func find(node: Node) -> CountercurrentRule:
	var holder: PlayerController = PlayerController.find(node)
	if holder == null:
		return null
	for child in holder.find_children("*", "CountercurrentRule", true, false):
		return child as CountercurrentRule
	return null


func _on_horde_ready() -> void:
	super()
	_passed.reach = _THROUGH
	_passed.again_after = ShockRules.NUMB_TIME
	aegis.answer_shapers.append(_shape)


func _end() -> void:
	aegis.answer_shapers.erase(_shape)


func lift_limit(answers: int, seconds: float) -> void:
	_free_left = answers
	_free_time = seconds


func _step(delta: float) -> void:
	_free_time -= delta
	var due: Array[Foe] = _due
	_due = []
	for foe in due:
		_numb_around(foe)
	_passed.step(player)
	var through: Array[Foe] = []
	for index in _passed.fresh:
		if horde.status.shock.is_open(index):
			through.append(Foe.from_swarm(horde, index))
	for foe in through:
		_run_through(foe)


## An answer about to land on `foe`.
func _shape(hit: HitInfo, foe: Foe) -> void:
	hit.force = 0.0
	player.offense.add_status(hit, Status.Kind.SHOCKED, SHOCK_TIME, SHOCK_POWER)
	_due.append(foe)


func _numb_around(foe: Foe) -> void:
	var place: Vector3 = foe.get_position()
	var skip: Dictionary = {foe.get_key(): true}
	_numb(foe)
	for n in _BESIDE:
		var other: Foe = LightningTargets.nearest(self, place, _BESIDE_REACH, skip)
		if other == null:
			return
		skip[other.get_key()] = true
		_numb(other)
		horde.status.shock.shock_foe(other, SHOCK_TIME, SHOCK_POWER)
		LightningBolts.draw(self, place + _CHEST, other.get_position() + _CHEST, 0.16, 0.2, 0.4, LightningBolts.COLD)


func _numb(foe: Foe) -> void:
	if foe.is_alive() and foe.get_index() != -1:
		horde.status.shock.make_numb(foe.get_index())


func _run_through(foe: Foe) -> void:
	if not foe.is_alive():
		return
	passes += 1
	LightningFx.sparks(self, foe.get_position() + _CHEST)
	ran_through.emit(foe)
	if _free_time > 0.0 and _free_left > 0:
		_free_left -= 1
	elif not _limit.claim():
		return
	if barrier.is_active() and foe.is_alive():
		aegis.answer_as_blow(foe)
		Sfx.play(&"arrow", -10.0)
