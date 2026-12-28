class_name SoulLantern
extends StaticBody3D
## The crypt's own danger. While it burns, whoever dies inside its green ring
## gets up again after a moment, pulled up by a thread of light. Break it and
## the souls it took come out: a burst that falls on every enemy around it, the
## harder the more it has raised. So it is a danger and a bomb at once.
##
## A slide or a hard hit breaks it, and so does whatever falls on it. It holds
## a number of souls. When they are used up it raises nobody any more.
##
## Origin at its foot. See LanternShape for its looks.

signal broke

const REACH: float = 11.0
## Any real hit breaks it. The slide has to be a fast one.
const BREAK_FORCE: float = 6.0
const SLIDE_SPEED: float = 6.0
const _RISE_SECONDS: float = 1.6
## How many it can wake at once, and in all.
const MOST_RISING: int = 8
const MOST_SOULS: int = 36
## Those who get up have this share of the usual health.
const _HEALTH: float = 0.5
## The burst takes this share of an enemy's health, and more for every soul.
const _BURST: float = 0.55
const _BURST_PER_SOUL: float = 0.03
const _BURST_WIDER: float = 2.0
const _TALL: float = 4.6
const _TOUCH: float = 1.6
const _HINT_REACH: float = 7.0

## One of the dead who is getting up.
class Riser:
	var place: Vector3
	var type_id: int = 0
	var left: float = 0.0

var ground: GroundHeights
## Enemies raised so far.
var raised: int = 0
var is_broken: bool = false

var _rising: Array[Riser] = []
var _shape: LanternShape
var _ring: SoulRing
var _threads: SoulThread
var _horde: HordeSim
var _player: PlayerController
var _map: WorldMap


func _ready() -> void:
	add_to_group(BreakableWall.WALL_GROUP)
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.3, _TALL, 1.3)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = box
	collider.position.y = _TALL * 0.5
	add_child(collider)
	_shape = LanternShape.new()
	add_child(_shape)
	_ring = SoulRing.make(ground, global_position, REACH)
	get_parent().add_child.call_deferred(_ring)
	_threads = SoulThread.make(MOST_RISING)
	add_child(_threads)
	_connect.call_deferred()


func _physics_process(delta: float) -> void:
	if is_broken or _horde == null or not _horde.is_running():
		return
	_raise(delta)
	_feel_player(delta)


## Called by Destruction.blast().
func try_break(origin: Vector3, radius: float, force: float) -> bool:
	if is_broken or force < BREAK_FORCE:
		return false
	var near: Vector3 = global_position + Vector3.UP * clampf(origin.y - global_position.y, 0.0, _TALL)
	if near.distance_to(origin) > radius + 0.7:
		return false
	_break(origin)
	return true


func get_souls_left() -> int:
	return MOST_SOULS - raised - _rising.size()


func _connect() -> void:
	_horde = HordeSim.find(self)
	_player = PlayerController.find(self)
	_map = WorldMap.find(self)
	if _horde != null:
		_horde.agent_killed.connect(_on_agent_killed)


## Only notes it. The dead get up in _raise().
func _on_agent_killed(death: DeathInfo) -> void:
	if is_broken or death.type == null or death.vanishes or _rising.size() >= MOST_RISING or get_souls_left() <= 0:
		return
	if not EnemyAttacks.is_in_circle(death.position, global_position, REACH, 5.0) or not _horde.nav.is_walkable_at(death.position):
		return
	var riser: Riser = Riser.new()
	riser.place = Vector3(death.position.x, _horde.nav.height_at(death.position), death.position.z)
	riser.type_id = _horde.enemy_types.find(death.type)
	riser.left = _RISE_SECONDS
	_rising.append(riser)
	Telegraph.circle(Level.of(self), riser.place, 0.9, _RISE_SECONDS, CryptLook.SOUL)


func _raise(delta: float) -> void:
	for n in range(_rising.size() - 1, -1, -1):
		var riser: Riser = _rising[n]
		riser.left -= delta * _horde.tempo
		if riser.left <= 0.0:
			_rising.remove_at(n)
			_stand_up(riser)
	for n in _rising.size():
		_threads.set_thread(n, _shape.get_flame_place(), _rising[n].place + Vector3.UP * 0.4, 0.5 + 0.5 * (1.0 - _rising[n].left / _RISE_SECONDS))
	_threads.show_count(_rising.size())


func _stand_up(riser: Riser) -> void:
	if riser.type_id < 0 or not _horde.spawn(riser.type_id, riser.place):
		return
	raised += 1
	var index: int = _horde.get_count() - 1
	_horde.agents.healths[index] *= _HEALTH
	DustClouds.puff(self, riser.place + Vector3.UP * 0.4, 0.9, CryptLook.SOUL.darkened(0.35))
	_shape.set_fullness(float(get_souls_left()) / MOST_SOULS)
	if get_souls_left() <= 0:
		_ring.set_strength(0.25)


func _feel_player(delta: float) -> void:
	if _player == null:
		return
	var gap: Vector3 = (global_position - _player.global_position).slide(Vector3.UP)
	if gap.length() < _HINT_REACH and _map != null:
		_map.show_hint("SOUL LANTERN  ·  The dead rise in its ring. Slide into it to break it")
	var speed: Vector3 = _player.velocity.slide(Vector3.UP)
	if absf(_player.global_position.y - global_position.y) > _TALL or not _player.slide.is_sliding or speed.length() < SLIDE_SPEED:
		return
	if gap.length() < _TOUCH + speed.length() * delta * 2.0 and speed.dot(gap) > 0.0:
		_break(_player.global_position)


func _break(origin: Vector3) -> void:
	is_broken = true
	_rising.clear()
	_threads.show_count(0)
	collision_layer = 0
	remove_from_group(BreakableWall.WALL_GROUP)
	_horde = HordeSim.find(self)
	if _horde != null:
		_horde.nav.queue_resample(AABB(global_position - Vector3(1.5, 1.0, 1.5), Vector3(3.0, _TALL + 2.0, 3.0)))
	# After this tick: whoever broke it may be in the middle of a hit.
	_burst.call_deferred((global_position - origin).slide(Vector3.UP).normalized())


func _burst(push: Vector3) -> void:
	var middle: Vector3 = global_position + Vector3.UP * 1.6
	var wide: float = REACH + _BURST_WIDER
	Crush.line(self, global_position, global_position + Vector3.RIGHT * 0.1, wide, _BURST + _BURST_PER_SOUL * raised, &"soul_lantern", {}, 11.0)
	RockPieces.throw(self, middle, 1.3, 8, push * 4.0, CryptLook.get_carved())
	ForestRemains.scatter(self, global_position, 4.0, 6)
	for n in 3:
		BlastRing.spawn(Level.of(self), global_position + Vector3.UP * 0.5 * n, wide * (1.0 - 0.25 * n), CryptLook.SOUL)
	DustClouds.puff(self, middle, 2.4, CryptLook.SOUL.darkened(0.25))
	GameEvents.camera_shake_requested.emit(0.5)
	Sfx.play(&"spell")
	Sfx.play(&"blast", -6.0)
	_shape.burst()
	_ring.fade_out()
	broke.emit()
