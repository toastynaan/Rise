class_name GlidingCrane
extends Node3D
## The bird of Snow Crane. It glides `distance` meters and freezes one enemy
## at a time below its wing tips, by turns left and right.
##
## Set the values, add it to the level, then call launch().

## How far its wing tips are from its middle.
const TIP: float = 2.7
const _TIP_REACH: float = 1.9
const _HEIGHT: float = 2.7
const _BODY: float = 2.2
const _RISE_TIME: float = 0.5

var player: PlayerController
var hit: HitInfo
var distance: float = 16.0
var speed: float = 15.0
var freezes: int = 14
var freeze_time: float = 3.5

var _way: Vector3
var _flown: float = 0.0
var _next_at: float = 0.4
var _done: int = 0
var _side: float = 1.0
var _time: float = 0.0
var _fade_left: float = _RISE_TIME
var _horde: HordeSim
var _wings: Array[MeshInstance3D] = []


func launch(from: Vector3, way: Vector3) -> void:
	_horde = HordeSim.find(self)
	_way = way
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = SoulLook.aim(from + way * 0.8 + Vector3.UP * _HEIGHT, way, Vector3.ONE)
	var body: MeshInstance3D = CraneLook.make_body()
	body.scale = Vector3.ONE * _BODY
	add_child(body)
	for n in 2:
		var wing: MeshInstance3D = CraneLook.make_wing()
		_wings.append(wing)
		add_child(wing)


func _physics_process(delta: float) -> void:
	if _flown >= distance:
		_fade_left -= delta
		if _fade_left <= 0.0:
			FrostFx.chips(self, global_position)
			queue_free()
		return
	_flown += speed * delta
	while _done < freezes and _flown >= _next_at:
		_next_at += distance / freezes
		_done += 1
		_freeze_below(_side)
		_side = -_side


func _process(delta: float) -> void:
	_time += delta
	var place: Vector3 = global_position + _way * speed * delta
	if _fade_left < _RISE_TIME:
		place.y += speed * 0.7 * delta
	else:
		place.y = lerpf(place.y, _horde.nav.height_at(place) + _HEIGHT + 0.25 * sin(_time * 3.0), minf(delta * 6.0, 1.0))
	global_position = place
	var grown: float = minf(_time * 5.0, 1.0) * clampf(_fade_left / _RISE_TIME, 0.0, 1.0)
	scale = Vector3.ONE * maxf(grown, 0.02)
	var flap: float = 0.12 + 0.3 * sin(_time * 7.0)
	for n in 2:
		var side: float = 1.0 if n == 0 else -1.0
		_wings[n].transform = Transform3D(Basis(Vector3.BACK, side * flap) * Basis.from_scale(Vector3(side * TIP, 1.8, 1.9)), Vector3(side * 0.12, 0.0, -0.1))


## One enemy below the tip on that side, or the other way around the middle if
## nobody stands there.
func _freeze_below(side: float) -> void:
	var across: Vector3 = _way.cross(Vector3.UP)
	for out: float in [TIP * side * 0.8, TIP * side * 0.2, -TIP * side * 0.8]:
		var foe: Foe = _find_free(global_position + across * out)
		if foe != null:
			_freeze(foe)
			return


func _find_free(spot: Vector3) -> Foe:
	var best: Foe = null
	var nearest: float = _TIP_REACH
	for foe in LightningTargets.around(self, spot, _TIP_REACH):
		var gap: float = RiftSpots.flat_distance(foe.get_position(), spot)
		if gap < nearest and _horde.status.ice.can_ice(foe):
			nearest = gap
			best = foe
	return best


func _freeze(foe: Foe) -> void:
	var place: Vector3 = foe.get_position()
	foe.strike(hit, _way)
	if not foe.is_alive():
		return
	if foe.get_index() != -1:
		_horde.status.ice.freeze(foe.get_index(), freeze_time)
	else:
		_horde.status.ice.freeze_boss(foe.get_boss(), freeze_time)
	FrostFx.chips(self, place + Vector3.UP * 1.6)
	IceSpikes.raise(self, place + _way * 0.4, 0.8, 0.3, 0.6)
