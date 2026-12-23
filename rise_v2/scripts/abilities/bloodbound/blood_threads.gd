class_name BloodThreads
extends Node3D
## The red threads between the player and every summon (Bloodbound), and
## between neighbours while the ranks are closed.
##
## Made by BloodboundRule as a child of Army. One draw call for all.
##
##   threads.strain(summon)     its thread is pulled tight for a moment
##
## Visual only.

const _CAPACITY: int = 100
const _STRAIN_TIME: float = 0.4
const _WIDTH: float = 0.017
const _STRAINED_WIDTH: float = 0.035
## Threads longer than this are not drawn, in meters.
const _RANGE: float = 22.0
const _CHEST: float = 1.12
const _SAG_PER_METER: float = 0.09
const _SLACK_OPACITY: float = 0.42
const _CLOSED_OPACITY: float = 0.85

var ranks: ClosedRanks

var _army: ArmySim
var _batch: MultiMesh
var _written: int = 0
## Seconds left for each summon whose thread is tight.
var _strained: Dictionary = {}


func _ready() -> void:
	_army = get_parent() as ArmySim
	var rod: CylinderMesh = CylinderMesh.new()
	rod.top_radius = 1.0
	rod.bottom_radius = 1.0
	rod.height = 1.0
	rod.radial_segments = 5
	rod.rings = 9
	rod.cap_top = false
	rod.cap_bottom = false
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://shaders/blood_thread.gdshader")
	_batch = PooledBatch.add_to(self, rod, material, _CAPACITY, false)


func strain(summon: Summon) -> void:
	_strained[summon] = _STRAIN_TIME


func _process(delta: float) -> void:
	_written = 0
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var heart: Vector3 = _army.player.get_global_transform_interpolated().origin + Vector3.UP * _CHEST
	var opacity: float = _CLOSED_OPACITY if ranks.is_closed() else _SLACK_OPACITY
	for summon: Summon in _strained.keys():
		_strained[summon] -= delta
		if _strained[summon] <= 0.0:
			_strained.erase(summon)
	for summon in _army.summons:
		if summon.is_up():
			_write(heart, _get_chest(summon, fraction), _strained.get(summon, 0.0) / _STRAIN_TIME, summon.home_angle, opacity)
	if ranks.is_closed():
		_link_ring(fraction)
	_batch.visible_instance_count = _written


## From each summon in the ring to the next.
func _link_ring(fraction: float) -> void:
	var ring: Array[Summon] = ranks.get_ring()
	for n in ring.size():
		var next: Summon = ring[(n + 1) % ring.size()]
		if ring[n].is_up() and next.is_up() and next != ring[n]:
			_write(_get_chest(ring[n], fraction), _get_chest(next, fraction), 0.0, ring[n].home_angle, _CLOSED_OPACITY)


func _write(from: Vector3, to: Vector3, tension: float, phase: float, opacity: float) -> void:
	var length: float = from.distance_to(to)
	if _written >= _CAPACITY or length > _RANGE or length < 0.1:
		return
	_batch.set_instance_transform(_written, ForceLook.stretch(from, to, lerpf(_WIDTH, _STRAINED_WIDTH, tension)))
	_batch.set_instance_color(_written, Color.WHITE)
	_batch.set_instance_custom_data(_written, Color(tension, length * _SAG_PER_METER, phase, opacity))
	_written += 1


func _get_chest(summon: Summon, fraction: float) -> Vector3:
	return summon.previous_position.lerp(summon.position, fraction) + Vector3.UP * _CHEST * summon.size
