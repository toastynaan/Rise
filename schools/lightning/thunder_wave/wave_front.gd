class_name WaveFront
extends Node3D
## One Thunder Wave: a row of arcs that runs over the ground. It follows the floor,
## and stops at walls or at the last enemy it may take.
##
## Made by thunder_wave.gd: set the values, then add it to the level.

const _REDRAW: float = 0.035
## How high the arcs of the crest leap, in meters.
const _CREST: float = 1.15
const _LIFT: float = 0.12
const _BURN_GAP: float = 1.3
const _MOST_BURN: float = 0.9

var way: Vector3 = Vector3.FORWARD
var speed: float = 15.0
var reach: float = 13.0
var half_width: float = 0.8
## Enemies it may still take.
var takes: int = 1
var hit: HitInfo

var _gone: float = 0.0
var _struck: Dictionary = {}
var _wait: float = 0.0
var _burnt_at: float = -1.0
var _horde: HordeSim


func _ready() -> void:
	add_to_group(PortalShots.SHOTS)
	_horde = HordeSim.find(self)


func _physics_process(delta: float) -> void:
	var from: Vector3 = global_position
	var to: Vector3 = from + way * speed * delta
	if _horde == null or not _horde.nav.is_walkable_at(to):
		_end(from)
		return
	to.y = _horde.nav.height_at(to)
	global_position = to
	_gone += speed * delta
	var met: Array[Foe] = LightningTargets.along(self, from, to, half_width, _struck)
	met.sort_custom(func(a: Foe, b: Foe) -> bool: return (a.get_position() - from).dot(way) < (b.get_position() - from).dot(way))
	for foe in met:
		_take(foe)
		if takes <= 0:
			queue_free()
			return
	_wait -= delta
	if _wait <= 0.0:
		_wait = _REDRAW
		_draw()
	if _gone >= reach:
		_end(to)


## Puts it somewhere else, flying another way. See PortalShots.
func pass_portal(place: Vector3, direction: Vector3, more_range: float) -> void:
	way = direction
	_gone = maxf(_gone - more_range, 0.0)
	global_position = place


## It climbs up the one it meets.
func _take(foe: Foe) -> void:
	takes -= 1
	foe.strike(hit, Vector3.ZERO)
	var at: Vector3 = foe.get_position()
	var tall: float = 1.9 * foe.get_body_scale()
	for n in 5:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * (n + randf() * 0.6) / 5.0)
		LightningBolts.draw(self, at + out * 1.1 + Vector3.UP * _LIFT, at + out * 0.25 + Vector3.UP * tall * randf_range(0.6, 1.05), 0.26, randf_range(0.24, 0.38), 0.4)
	ElectricGlows.add(self, at, 1.7, 0.36, true)
	LightningFx.impact(self, at + Vector3.UP * tall * 0.5, 0.9)
	LightningFx.flash(self, at, 5.0, 0.7)
	FloorCharges.of(self).burn(at, 0.9)
	Sfx.play(&"bolt", -7.0)


func _draw() -> void:
	var here: Vector3 = global_position
	var side: Vector3 = way.cross(Vector3.UP)
	# The crest: one jagged line across, bent back at its ends.
	var left: Vector3 = _put(here - side * half_width - way * half_width * 0.45)
	var right: Vector3 = _put(here + side * half_width - way * half_width * 0.45)
	var tip: Vector3 = _put(here + way * 0.15) + Vector3.UP * 0.2
	LightningBolts.draw(self, left, tip, 0.34, 0.13, 0.3)
	LightningBolts.draw(self, tip, right, 0.34, 0.13, 0.3)
	# Arcs that leap up out of the floor and come down ahead.
	for n in 2:
		var foot: Vector3 = _put(here + side * randf_range(-1.0, 1.0) * half_width - way * randf_range(0.0, 0.5))
		LightningBolts.draw(self, foot, foot + way * randf_range(0.2, 0.7) + Vector3.UP * _CREST * randf_range(0.45, 1.0), 0.24, 0.15, 0.6)
	# What it leaves behind crawls on for a moment.
	var behind: Vector3 = _put(here - way * minf(randf_range(0.8, 2.0), _gone) + side * randf_range(-1.0, 1.0) * half_width)
	LightningBolts.draw(self, _put(here + side * randf_range(-0.6, 0.6) * half_width), behind, 0.17, 0.24, 0.5)
	if _gone - _burnt_at > _BURN_GAP:
		_burnt_at = _gone
		ElectricGlows.add(self, here, half_width * 1.7, 0.22, true)
		FloorCharges.of(self).burn(here, minf(half_width, _MOST_BURN))


## On the floor under a place.
func _put(place: Vector3) -> Vector3:
	if _horde.nav.is_walkable_at(place):
		place.y = _horde.nav.height_at(place)
	return place + Vector3.UP * _LIFT


func _end(at: Vector3) -> void:
	LightningFx.splay(self, at + Vector3.UP * _LIFT, half_width * 1.3, 4)
	queue_free()
