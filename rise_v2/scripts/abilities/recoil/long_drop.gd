class_name LongDrop
extends RefCounted
## Retribution with the Recoil Fusion. Its hammers wait over the player for up
## to three seconds. When a launch lands they fall around the crater, the
## toughest enemy first. Used by retribution.gd:
##
##   if not long_drop.may_fall(self, hammers): return false
##   targets = long_drop.find_targets(self, count)    # empty: choose as usual

const _WAIT: float = 3.0
const _MOST_SHOWN: int = 6
const _HEIGHT: float = 2.75
const _CIRCLE: float = 1.1
const _SIZE: float = 0.42
const _AROUND: float = 3.5
const _GAP: float = 1.0

var _left: float = -1.0
var _seen_landings: int = 0
var _has_landed: bool = false
var _last_tick: int = 0
var _shown: Array[MeshInstance3D] = []


## Asked again and again while the ability is ready. `count` hammers hang.
func may_fall(ability: Ability, count: int) -> bool:
	var rule: RecoilRule = RecoilRule.of(ability)
	if rule == null:
		return true
	var now: int = Engine.get_physics_frames()
	if _left < 0.0:
		_left = _WAIT
		_seen_landings = rule.flight.landings
		_last_tick = now
	_left -= float(now - _last_tick) / Engine.physics_ticks_per_second
	_last_tick = now
	_has_landed = rule.flight.landings != _seen_landings
	if not _has_landed and _left > 0.0:
		_hang(ability, count)
		return false
	_left = -1.0
	for hammer in _shown:
		hammer.visible = false
	return true


## True while the hammers hang and a launch has come down.
func is_called(ability: Ability) -> bool:
	var rule: RecoilRule = RecoilRule.of(ability)
	return _left >= 0.0 and rule != null and rule.flight.landings != _seen_landings


func find_targets(ability: Ability, count: int) -> Array[Foe]:
	if not _has_landed:
		return []
	_has_landed = false
	var flight: RecoilFlight = RecoilRule.of(ability).flight
	return Foe.toughest(ability, flight.last_place, flight.last_radius + _AROUND, count, _GAP)


## Moves the hammers that hang. Call it every tick.
func step(ability: Ability) -> void:
	if _left < 0.0:
		return
	var turn: float = Engine.get_physics_frames() * 0.02
	for n in _shown.size():
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * n / _shown.size())
		_shown[n].global_transform = Transform3D(Basis(Vector3.UP, turn + n) * Basis.from_scale(Vector3.ONE * _SIZE), ability.player.global_position + out * _CIRCLE + Vector3.UP * _HEIGHT)


func _hang(ability: Ability, count: int) -> void:
	while _shown.size() < mini(count, _MOST_SHOWN):
		var hammer: MeshInstance3D = SoulLook.show(AegisLook.hammer(), AegisLook.ghost(0.25))
		hammer.top_level = true
		hammer.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		ability.add_child(hammer)
		_shown.append(hammer)
	for n in _shown.size():
		_shown[n].visible = n < count
	step(ability)
