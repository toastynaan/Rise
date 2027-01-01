class_name NeverThere
extends Node
## Afterimage's Mythic. Every eight seconds the next blow that would hurt the
## player hits an image instead. The player slips 3 m the way they are running
## and lands a heavy blow on the attacker.
##
## Afterimage makes it. HealthComponent asks turn_aside() about each blow.

const _SLIP: float = 3.0
const _SLIP_TIME: float = 0.14
const _WORTH: float = 6.0
const _FORCE: float = 14.0
const _REACH: float = 8.0
const _MOST_REACH: float = 14.0

var ability: Ability

var _wait: float = 0.0
var _slip_left: float = 0.0
var _way: Vector3
var _is_due: bool = false


func is_ready() -> bool:
	return _wait <= 0.0


func _ready() -> void:
	ability.player.health.turn_aside = _turn_aside


func _exit_tree() -> void:
	if is_instance_valid(ability.player) and ability.player.health.turn_aside == _turn_aside:
		ability.player.health.turn_aside = Callable()


## Called in the middle of a blow, so it only notes what to do.
func _turn_aside() -> bool:
	if _wait > 0.0:
		return false
	_wait = ability.value("never_there", 8.0)
	_is_due = true
	KiRules.find(self).try_safe(_SLIP_TIME + 0.1, true)
	return true


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _is_due:
		_is_due = false
		_start()
	if _slip_left > 0.0:
		_slip_left -= delta
		ability.player.move_and_collide(_way * _SLIP / _SLIP_TIME * delta)


func _start() -> void:
	var player: PlayerController = ability.player
	var from: Vector3 = player.global_position
	ability.call("leave", from)
	_way = player.get_move_direction()
	_way = _way.normalized() if _way.length() > 0.1 else player.get_facing_direction()
	_slip_left = _SLIP_TIME
	var foe: Foe = HordeSim.find(self).strikes.last_striker
	if foe == null or not foe.is_alive() or RiftSpots.flat_distance(foe.get_position(), from) > _MOST_REACH:
		foe = LightningTargets.nearest(self, from, _REACH)
	Sfx.play(&"dash", -4.0)
	if foe == null:
		return
	var way: Vector3 = RiftSpots.flat(foe.get_position() - from).normalized()
	var hit: HitInfo = ability.make_hit(HitInfo.Kind.BLUNT, ability.value("damage") * _WORTH, _FORCE)
	KiRules.find(self).open_blow(hit, from, way)
	KiFx.punch(self, from + Vector3.UP * 1.2, foe.get_position() + Vector3.UP * 1.2, 1.9, true)
	foe.strike(hit, way)
