extends TraitRule
## Step In, the Monk's Core step. After a heavy blow the player has a moment
## to move forward into the gap. Doing so lands one free heavy blow, at most
## once a second. A free blow opens no other.

const _SOURCE: StringName = &"step_in"
const _TIME: float = 0.8
const _AGAIN: float = 1.0
## Meters to move along the blow.
const _STEP: float = 0.6
const _DAMAGE: float = 2.5
const _REACH: float = 3.2
const _HALF_WIDTH: float = 1.3
const _FORCE: float = 10.0

var _left: float = 0.0
var _wait: float = 0.0
var _from: Vector3
var _way: Vector3
var _ki: KiRules


func _on_horde_ready() -> void:
	_ki = KiRules.find(self)
	_ki.heavy_landed.connect(_on_heavy)


func _end() -> void:
	_ki.heavy_landed.disconnect(_on_heavy)


func _on_heavy(blow: HeavyBlow) -> void:
	if blow.is_free or blow.hit.source == _SOURCE or _wait > 0.0 or _left > 0.0:
		return
	_way = RiftSpots.flat(blow.way).normalized()
	_from = player.global_position
	if _way != Vector3.ZERO:
		_left = _TIME


func _step(delta: float) -> void:
	_wait -= delta
	if _left <= 0.0:
		return
	_left -= delta
	if player.get_move_direction().dot(_way) > 0.5 and (player.global_position - _from).dot(_way) >= _STEP:
		_strike()


func _strike() -> void:
	_left = 0.0
	_wait = _AGAIN
	var origin: Vector3 = player.global_position
	var area: float = player.stats.get_area_multiplier()
	var hit: HitInfo = _ki.make_hit(_SOURCE, _ki.get_punch_damage() * _DAMAGE, _FORCE)
	_ki.open_blow(hit, origin, _way).is_free = true
	Hits.strip(player, origin, origin + _way * _REACH * area, _HALF_WIDTH * area, hit, _way)
	KiFx.punch(player, origin + Vector3.UP * 1.2, origin + _way * _REACH * area + Vector3.UP, 1.7, true)
