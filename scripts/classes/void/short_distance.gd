extends TraitRule
## Short Distance, the Voidheart's Epic step. Every four seconds the way to
## one tough enemy up to 12 m off is folded short for two seconds: what the
## player strikes close by lands on it as well. A dark line shows which one.
## Made by VoidRules.

const _WAIT: float = 4.0
const _OPEN_TIME: float = 2.0
const _FURTHEST: float = 12.0
const _NEAREST: float = 3.5
## Hits that land this close to the player count as near attacks.
const _NEAR: float = 4.2
## One ability reaches it this often, in ticks.
const _GAP_TICKS: int = 14
const _LINE_TICKS: int = 9

var _wait: float = 1.0
var _open_left: float = 0.0
var _target: Foe
var _next: Dictionary = {}
var _booked: Array[HitInfo] = []


func _on_horde_ready() -> void:
	horde.status.rift.hit_listeners.append(_on_hit)


func _end() -> void:
	horde.status.rift.hit_listeners.erase(_on_hit)


func get_target() -> Foe:
	return _target if _open_left > 0.0 else null


func _step(delta: float) -> void:
	_wait -= delta
	_open_left -= delta
	if _open_left <= 0.0:
		_booked.clear()
		if _wait <= 0.0:
			_wait = _WAIT if _find_target() else 0.3
		return
	if not _target.is_alive():
		_open_left = 0.0
		return
	var place: Vector3 = _target.get_position()
	for hit in _booked:
		_target.strike(hit, RiftSpots.flat(place - player.global_position).normalized())
		VoidFx.mark(self, place)
	_booked.clear()
	if Engine.get_physics_frames() % _LINE_TICKS == 0:
		VoidFx.thread(self, player.global_position + Vector3.UP * 0.5, place + Vector3.UP * 0.5, 0.03)


func _find_target() -> bool:
	var origin: Vector3 = player.global_position
	var foe: Foe = LightningTargets.toughest(self, origin, _FURTHEST)
	if foe == null or RiftSpots.flat_distance(foe.get_position(), origin) < _NEAREST:
		return false
	if foe.get_index() != -1 and not horde.is_agent_heavy(foe.get_index()):
		return false
	_target = foe
	_open_left = _OPEN_TIME
	_next.clear()
	if foe.get_index() != -1:
		horde.status.rift.burden(foe.get_index())
	else:
		horde.status.rift.burden_boss(foe.get_boss())
	return true


func _on_hit(index: int, hit: HitInfo) -> void:
	if _open_left <= 0.0 or RiftSpots.flat_distance(horde.agents.positions[index], player.global_position) > _NEAR:
		return
	var now: int = Engine.get_physics_frames()
	if now < int(_next.get(hit.source, 0)):
		return
	_next[hit.source] = now + _GAP_TICKS
	var copy: HitInfo = PortalShots.copy_hit(hit, 1.0)
	copy.is_secondary = true
	copy.throws = false
	_booked.append(copy)
