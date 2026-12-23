class_name FarBreath
extends Node3D
## Far Breath, what Null Field becomes with the Devouring Abyss: a second
## field that sits on the hole. Where the first one pushes the crowd away,
## this one brings it in: each pulse folds up to ten normal enemies onto the
## rim. Owned by Null Field.

const MOST: int = 10
const _MORE: float = 2.6
const _HOLD: float = 0.25
const _EDGE: float = 0.85

var _floor: MeshInstance3D
var _fresh: float = 0.0


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_floor = VoidLook.make_floor(0.12, -0.6)
	add_child(_floor)


## `radius` is that of the player's own field. False if nobody was near.
func pulse(hit: HitInfo, radius: float) -> bool:
	var hole: HungryHole = AbyssRule.get_hole(self)
	if hole == null:
		return false
	var reach: float = maxf(radius, hole.radius + _MORE)
	var place: Vector3 = hole.global_position
	if not Targeting.found(Targeting.nearest_touching(self, place, reach)):
		return false
	Hits.circle(self, place, reach, hit)
	var horde: HordeSim = HordeSim.find(self)
	var count: int = 0
	for index in horde.query_circle(place, reach):
		var way: Vector3 = RiftSpots.flat(horde.agents.positions[index] - place)
		if way.length() <= hole.radius or count >= MOST:
			continue
		if horde.status.rift.fold(index, place + way.normalized() * hole.radius * _EDGE, _HOLD):
			count += 1
	VoidFx.implode(self, place, reach, false)
	_fresh = 1.0
	return true


func show_field(radius: float) -> void:
	var hole: HungryHole = AbyssRule.get_hole(self)
	visible = hole != null
	if hole == null:
		return
	_fresh = maxf(_fresh - get_process_delta_time() * 2.0, 0.0)
	var reach: float = maxf(radius, hole.radius + _MORE)
	global_position = hole.global_position + Vector3.UP * 0.08
	_floor.scale = Vector3(reach, 1.0, reach)
	VoidLook.set_value(_floor, &"fade", 0.28 + 0.4 * _fresh)
