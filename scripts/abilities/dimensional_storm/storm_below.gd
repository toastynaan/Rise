class_name StormBelow
extends Node3D
## Storm Below, what Lightning Strike becomes with Dimensional Storm. Every bolt
## of the storm goes through the floor and comes up under the second thickest
## group. With only one group about, nothing comes up.
##
## Add it to a StormCloud as `below`, which calls strike() for each bolt.

const _REACH: float = 20.0
const _LOOK_TICKS: int = 60
const _TOP: float = 6.5
const _FADE_TIME: float = 0.3

## The strength of what comes up, as a share of the bolt.
var share: float = 0.7
var radius: float = 5.0
## Counted for tests.
var strike_count: int = 0

var _center: Vector3 = Vector3.INF
var _next_look: int = 0
var _age: float = 0.0
var _hole: MeshInstance3D


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_hole = VoidLook.make_floor(0.8, 1.6)
	_hole.visible = false
	add_child(_hole)


func _process(delta: float) -> void:
	_age += delta
	VoidLook.set_value(_hole, &"fade", clampf(_age / _FADE_TIME, 0.0, 1.0))


func strike(above: Vector3, burst: float, hit: HitInfo) -> void:
	_look_for_group(above)
	if not _center.is_finite():
		return
	var beneath: Array[Foe] = LightningTargets.around(self, _center, radius * 0.7)
	if beneath.is_empty():
		_next_look = 0
		return
	strike_count += 1
	var at: Vector3 = (beneath.pick_random() as Foe).get_position()
	Hits.circle(self, at, burst, PortalShots.copy_hit(hit, share))
	var top: Vector3 = at + Vector3(randf_range(-1.6, 1.6), _TOP, randf_range(-1.6, 1.6))
	LightningBolts.draw(self, at, top, 0.6, 0.24, 0.9, DimensionalStormRule.TINT)
	LightningBolts.draw(self, _center + Vector3.UP * 0.15, at + Vector3.UP * 0.15, 0.24, 0.24, 0.4, DimensionalStormRule.TINT)
	LightningFx.sparks(self, at + Vector3.UP * 0.3)
	LightningFx.flash(self, at, 5.0, 0.7)
	FloorCharges.of(self).burn(at, clampf(burst, 0.7, 3.0))


func _look_for_group(above: Vector3) -> void:
	var now: int = Engine.get_physics_frames()
	if now < _next_look:
		return
	_next_look = now + _LOOK_TICKS
	var before: Vector3 = _center
	_center = RiftSpots.find_other_group(HordeSim.find(self), above, _REACH, above, radius)
	_hole.visible = _center.is_finite()
	if not _hole.visible:
		return
	if not before.is_finite() or before.distance_to(_center) > 1.0:
		_age = 0.0
	_hole.global_position = _center + Vector3.UP * 0.1
	_hole.scale = Vector3(radius * 0.6, 1.0, radius * 0.6)
