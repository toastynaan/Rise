class_name FireCrossing
extends RefCounted
## Carries fire between the two mouths of the Riftfire pair, both ways.
## Fireballs are shots and pass by themselves. This moves the rest:
##   burning floor    a patch that touches a mouth also burns at the other
##   bursts, rings    one that reaches a mouth goes off at the other too
##
## Each flame crosses once: a copy never crosses back, a fireball that came
## through does not burst through again, and one ability sends a burst
## through a few times a second at most. Owned by RiftfireRule.

const _TICKS: int = 5
const _MOST_PATCHES: int = 24
const _BURST_GAP: int = 22
const _LARGEST: float = 4.5
const _SMALLEST: float = 1.3
const _FORGET_AT: int = 400

## True while a fireball that has been through a rift bursts. Fire lit in
## that moment has crossed already.
static var is_crossed: bool = false

## Flames that went through so far.
var patch_count: int = 0
var burst_count: int = 0

var _rule: RiftfireRule
var _tick: int = 0
## The copies that burn now.
var _copies: Array[FirePatch] = []
## The tick from which each source may send a burst through again.
var _next_burst: Dictionary = {}


func _init(rule: RiftfireRule) -> void:
	_rule = rule


func step() -> void:
	_tick += 1
	if _tick % _TICKS != 0:
		return
	var portal: Portal = _rule.get_open()
	if portal == null:
		return
	if portal.trips.size() > _FORGET_AT:
		_prune(portal.trips)
	_copies = _copies.filter(func(patch: FirePatch) -> bool: return patch.is_burning())
	for patch: FirePatch in FirePatches.find(_rule).all.duplicate():
		if _copies.size() >= _MOST_PATCHES:
			return
		if patch.has_crossed or patch.is_carried or not patch.is_burning():
			continue
		if _touches(portal, portal.near, patch.position, patch.radius):
			_copy(patch, portal.near, portal.far)
		elif _touches(portal, portal.far, patch.position, patch.radius):
			_copy(patch, portal.far, portal.near)


func touch(center: Vector3, radius: float, hit: HitInfo) -> void:
	var portal: Portal = _rule.get_open()
	if portal == null or is_crossed or hit == null:
		return
	var out: Vector3 = Vector3.INF
	if _touches(portal, portal.near, center, radius):
		out = portal.far
	elif _touches(portal, portal.far, center, radius):
		out = portal.near
	if not out.is_finite():
		return
	var now: int = Engine.get_physics_frames()
	if now < int(_next_burst.get(hit.source, 0)):
		return
	_next_burst[hit.source] = now + _BURST_GAP
	var reach: float = clampf(radius, _SMALLEST, _LARGEST)
	burst_count += 1
	is_crossed = true
	Hits.circle(_rule, out, reach, hit)
	is_crossed = false
	FireFx.burst(_rule, out + Vector3.UP * 0.7, reach)


func _copy(patch: FirePatch, from: Vector3, to: Vector3) -> void:
	patch.has_crossed = true
	var twin: FirePatch = FirePatches.light(_rule, to + RiftSpots.flat(patch.position - from), patch.radius, patch.time_left, patch.hit, patch.look)
	if twin == null:
		return
	twin.has_crossed = true
	twin.flame_height = patch.flame_height
	twin.flare_up()
	patch_count += 1
	_copies.append(twin)


func _touches(portal: Portal, mouth: Vector3, place: Vector3, radius: float) -> bool:
	return absf(place.y - mouth.y) < 2.5 and RiftSpots.flat_distance(mouth, place) <= radius + portal.width * 0.35


## Forgets the shots that no longer fly. The pair never closes for good, so
## nothing else would.
func _prune(trips: Dictionary) -> void:
	for key: int in trips.keys():
		if not is_instance_id_valid(key):
			trips.erase(key)
