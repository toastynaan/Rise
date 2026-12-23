class_name AegisBarrier
extends Node
## The one barrier of the Aegis school: how full it is, what a blow takes from
## it, when it breaks and when it is back.
##
## Add as a child of Player, named "Barrier". HealthComponent asks it about
## every blow that lands (`guard`). The player has a barrier while they hold an
## Aegis ability or an Aegis class.
##
##   struck     every blow, wherever it landed. See AegisBlow
##   broke      the barrier broke. See BarrierBreak
##   returned   it is back after Broken
##   filled     it is full again
##
## All four come in the tick after, so a handler may hit enemies.
##
##   restore(amount)            at most 3% of the full barrier a second, for all
##                              sources together. `is_paid` has its own 10%
##   spend(amount)              wears it down without a blow. Never breaks it
##   break_now(&"my_skill")     the player breaks it. Null if there is none
##   hold(3.0)                  it drains but cannot break for so long
##   shorten_broken(1.0)        Broken ends sooner, but never lasts under three
##                              seconds in all
##   catchers                   func(blow) -> bool: asked first. True if it
##                              caught the blow. The next two always go through
##   free_catchers              the same, asked before them and on every blow, for
##                              what is no part of that limit: Crown of Thorns
##   diverters                  func(blow) -> bool: asked while Broken. True if
##                              somebody else takes the blow
##   piece_takers               func(broken) -> bool: asked when it breaks. True
##                              if the pieces do something else than fly out

signal struck(blow: AegisBlow)
signal broke(broken: BarrierBreak)
signal returned
signal filled

const BASE_SIZE: float = 30.0
const SIZE_PER_MASTERY: float = 1.0
const SIZE_PER_FORTITUDE: float = 0.5
## Every blow takes at least this share of the full barrier.
const SMALLEST_BLOW: float = 0.05
## After something caught a blow, this many go through.
const BLOWS_BETWEEN_CATCHES: int = 2
const CALM_TIME: float = 3.0
const FILL_TIME: float = 6.0
const RESTORE_SHARE: float = 0.03
const PAID_SHARE: float = 0.1
const BROKEN_TIME: float = 5.0
## However many things shorten it.
const SHORTEST_BROKEN: float = 3.0
const RETURN_SHARE: float = 1.0 / 3.0
## What is left of a barrier that may not break.
const _SLIVER: float = 0.01
const _FULL: float = 0.999

var catchers: Array[Callable] = []
var free_catchers: Array[Callable] = []
var diverters: Array[Callable] = []
var piece_takers: Array[Callable] = []

## Blows since the floor loaded, and the same with heavy ones counted as three.
var blow_count: int = 0
var blow_weight: int = 0

var _current: float = 0.0
var _is_active: bool = false
var _broken_left: float = 0.0
var _shortened: float = 0.0
var _hold_left: float = 0.0
var _calm: float = 0.0
var _is_worn: bool = false
## Blows that must still go through before one may be caught again.
var _uncaught_due: int = 0
## What may still be restored in this second.
var _shared_room: float = 0.0
var _paid_room: float = 0.0
var _due_blows: Array[AegisBlow] = []
var _due_break: BarrierBreak

@onready var _player: PlayerController = get_parent() as PlayerController


static func find(node: Node) -> AegisBarrier:
	var player: PlayerController = PlayerController.find(node)
	return player.barrier if player != null else null


## Restores the barrier if the player has one. False if they have none.
static func fill(node: Node, amount: float) -> bool:
	var barrier: AegisBarrier = find(node)
	if barrier == null or not barrier.is_active():
		return false
	barrier.restore(amount)
	return true


## True while the player has a barrier at all, Broken or not.
func is_active() -> bool:
	return _is_active


func is_up() -> bool:
	return _is_active and _broken_left <= 0.0


func is_broken() -> bool:
	return _is_active and _broken_left > 0.0


func get_broken_left() -> float:
	return maxf(_broken_left, 0.0)


func get_full() -> float:
	var size: float = BASE_SIZE + SIZE_PER_MASTERY * get_mastery() + SIZE_PER_FORTITUDE * _player.stats.get_points(PlayerStats.Attribute.FORTITUDE)
	return minf(size, _player.health.max_health)


func get_current() -> float:
	return _current


func get_share() -> float:
	return clampf(_current / maxf(get_full(), 1.0), 0.0, 1.0)


func get_mastery() -> int:
	return _player.loadout.get_school_cards(Schools.School.AEGIS)


## Returns what was really added.
func restore(amount: float, is_paid: bool = false) -> float:
	if not is_up():
		return 0.0
	var room: float = _paid_room if is_paid else _shared_room
	var added: float = clampf(minf(amount, room), 0.0, maxf(get_full() - _current, 0.0))
	if is_paid:
		_paid_room -= added
	else:
		_shared_room -= added
	_current += added
	return added


func spend(amount: float) -> void:
	if is_up():
		_current = maxf(_current - amount, get_full() * _SLIVER)
		_is_worn = true


func hold(seconds: float) -> void:
	_hold_left = seconds


func shorten_broken(seconds: float) -> void:
	if is_broken():
		var room: float = BROKEN_TIME - SHORTEST_BROKEN - _shortened
		var less: float = clampf(seconds, 0.0, room)
		_shortened += less
		_broken_left -= less


func break_now(source: StringName, has_burst: bool = true) -> BarrierBreak:
	_hold_left = 0.0
	if not is_up():
		return null
	var broken: BarrierBreak = _break()
	broken.source = source
	broken.has_burst = has_burst
	return broken


func _ready() -> void:
	_player.get_node("Health").set("guard", _take)
	(_player.get_node("Abilities") as AbilityLoadout).changed.connect(_refresh)
	(_player.get_node("Classes") as PlayerClasses).changed.connect(_refresh)


func _refresh() -> void:
	var has_one: bool = _player.classes.starter != null and Schools.School.AEGIS in _player.classes.starter.schools
	for ability in _player.loadout.get_abilities():
		has_one = has_one or ability.definition.school == Schools.School.AEGIS
	if has_one == _is_active:
		return
	_is_active = has_one
	_broken_left = 0.0
	_hold_left = 0.0
	_calm = CALM_TIME
	_is_worn = false
	_uncaught_due = 0
	_current = get_full() if has_one else 0.0


func _physics_process(delta: float) -> void:
	_tell()
	if not _is_active:
		return
	var full: float = get_full()
	_shared_room = minf(_shared_room + full * RESTORE_SHARE * delta, full * RESTORE_SHARE)
	_paid_room = minf(_paid_room + full * PAID_SHARE * delta, full * PAID_SHARE)
	_hold_left -= delta
	_calm += delta
	if _broken_left > 0.0:
		_broken_left -= delta
		if _broken_left <= 0.0:
			_current = full * RETURN_SHARE
			_uncaught_due = 0
			returned.emit()
		return
	if _calm >= CALM_TIME:
		_current += full / FILL_TIME * delta
	_current = minf(_current, full)
	if _is_worn and _current >= full * _FULL:
		_is_worn = false
		filled.emit()


## Sends out what happened since the last tick.
func _tell() -> void:
	var blows: Array[AegisBlow] = _due_blows
	_due_blows = []
	for blow in blows:
		struck.emit(blow)
	var broken: BarrierBreak = _due_break
	_due_break = null
	if broken != null:
		broke.emit(broken)


## HealthComponent asks this in the middle of a blow, so it only notes what
## there is to do. Returns the damage that is left for health.
func _take(amount: float) -> float:
	if not _is_active:
		return amount
	var blow: AegisBlow = _make_blow(amount)
	_calm = 0.0
	blow_count += 1
	blow_weight += blow.get_weight()
	_due_blows.append(blow)
	if _is_caught(blow):
		blow.landing = AegisBlow.Landing.CAUGHT
		return 0.0
	_uncaught_due = maxi(_uncaught_due - 1, 0)
	if blow.is_broken:
		return _take_broken(blow)
	var left: float = maxf(amount - _current, 0.0)
	_current -= maxf(amount, get_full() * SMALLEST_BLOW)
	_is_worn = true
	if _current > get_full() * 0.0001:
		return left
	if _hold_left > 0.0:
		_current = get_full() * _SLIVER
		return 0.0
	_current = 0.0
	_break().striker = blow.striker
	return left


func _take_broken(blow: AegisBlow) -> float:
	for diverter in diverters:
		if diverter.call(blow):
			blow.landing = AegisBlow.Landing.DIVERTED
			_uncaught_due = BLOWS_BETWEEN_CATCHES
			return 0.0
	blow.landing = AegisBlow.Landing.HEALTH
	return blow.amount


func _is_caught(blow: AegisBlow) -> bool:
	for catcher in free_catchers:
		if catcher.call(blow):
			blow.is_free_catch = true
			return true
	for catcher in catchers:
		if (_uncaught_due == 0 or blow.is_free_catch) and catcher.call(blow):
			_uncaught_due = 0 if blow.is_free_catch else BLOWS_BETWEEN_CATCHES
			return true
	return false


func _make_blow(amount: float) -> AegisBlow:
	var blow: AegisBlow = AegisBlow.new()
	var horde: HordeSim = HordeSim.find(self)
	var here: Vector3 = _player.global_position
	blow.amount = amount
	blow.style = EnemyAttacks.style
	blow.place = here
	blow.is_broken = is_broken()
	blow.was_full = is_up() and get_share() >= _FULL
	if horde != null and horde.strikes.last_striker != null and horde.strikes.last_striker.is_alive():
		blow.striker = horde.strikes.last_striker
		blow.place = blow.striker.get_position()
		var index: int = blow.striker.get_index()
		blow.is_heavy = index == -1 or horde.is_agent_heavy(index)
		blow.was_branded = AegisBrand.is_on(horde, blow.striker)
	blow.way = RiftSpots.flat(blow.place - here).normalized()
	if blow.way == Vector3.ZERO:
		blow.way = _player.get_facing_direction()
	return blow


func _break() -> BarrierBreak:
	var broken: BarrierBreak = BarrierBreak.new()
	broken.place = _player.global_position
	broken.full = get_full()
	broken.share_left = get_share()
	broken.pieces = clampi(roundi(broken.full / 10.0), 4, 16)
	_current = 0.0
	_broken_left = BROKEN_TIME
	_shortened = 0.0
	_due_break = broken
	return broken
