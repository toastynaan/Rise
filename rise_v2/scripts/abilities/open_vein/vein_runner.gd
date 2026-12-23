class_name VeinRunner
extends RefCounted
## Vein Runner, what the Void Orb becomes with Open Vein. The orb goes into
## a Bleeding enemy it touches and comes out of the furthest other one, up
## to four times. Then it flies on at the next Bleeding enemy near.
##
## Owned by a VoidOrbShot, which calls step() on every tick.

const REACH: float = 20.0
const _NEXT_REACH: float = 9.0
const _REST_TICKS: int = 24
## Meters that the orb flies at least after it has come out.
const _RANGE_AFTER: float = 6.5

var jumps_left: int = 4

var _rest: int = 0
## Enemies it went into, and those it came out of, by key.
var _used: Dictionary = {}
var _left_by: Dictionary = {}


func _init(jumps: int) -> void:
	jumps_left = jumps


func step(orb: VoidOrbShot) -> void:
	_rest -= 1
	if _rest > 0 or jumps_left <= 0:
		return
	var host: Prey = Wounded.nearest(orb, orb.global_position, orb.radius, 1, _used)
	if host == null:
		return
	var skip: Dictionary = _left_by.duplicate()
	skip[host.key] = true
	var exit: Prey = Wounded.furthest(orb, host.get_place(), REACH, 1, skip)
	if exit == null:
		return
	_used[host.key] = true
	_left_by[exit.key] = true
	jumps_left -= 1
	_rest = _REST_TICKS
	_run(orb, host.get_place(), exit)


func _run(orb: VoidOrbShot, from: Vector3, exit: Prey) -> void:
	var place: Vector3 = exit.get_place()
	var skip: Dictionary = _used.duplicate()
	skip[exit.key] = true
	var next: Prey = Wounded.nearest(orb, place, _NEXT_REACH, 1, skip)
	var goal: Vector3 = next.get_place() if next != null else orb.global_position
	var way: Vector3 = RiftSpots.flat(goal - place)
	way = way.normalized() if way.length_squared() > 0.01 else Vector3.FORWARD
	for at: Vector3 in [from, place]:
		VeinTears.open(orb, at + Vector3.UP * 1.1, 1.3)
		SpilledBlood.of(orb).spill(at, 1.0)
		BloodFx.ring(orb, at, 1.6)
	BloodFx.spray(orb, place + Vector3.UP * 1.1, way + Vector3.UP * 0.4, 1.5)
	orb.pass_portal(place, way, 0.0)
	orb.fly_at_least(_RANGE_AFTER)
	Sfx.play(&"grasp", -8.0)
