class_name FurnaceHeart
extends Node3D
## The heart of a Gravity Well with Furnace Heart (Kinetic Inferno). It
## swallows burning floor and fireballs, and grows with each. Burning bodies
## that the well holds count too. When the well closes the heart goes off:
## harder and wider for every flame inside.
##
## Made in code by ForceWell, as its child: set `hit` and `radius`. The well
## calls step() on every tick and go_off() when it closes.

const _REACH: float = 10.0
const _PULL: float = 6.5
const _SWALLOW: float = 1.1
## Fireballs this close to the edge of the well are its own, and how hard
## it turns them.
const _DRAW_BEYOND: float = 2.0
const _DRAW_TURN: float = 14.0
const _MOST_FLAMES: int = 20
const _DAMAGE_PER_FLAME: float = 0.3
const _SIZE_PER_FLAME: float = 0.025
const _HEIGHT: float = 1.6
const _LOW: float = 0.35
const _BIG: float = 1.25
## Force and lift of the blast for a full heart.
const _FORCE: float = 13.0

var hit: HitInfo
var radius: float = 3.5
## Fires swallowed so far.
var swallowed: int = 0

var _burning_held: int = 0
var _tick: int = 0
var _ball: MeshInstance3D
var _size: float = 0.1


func _ready() -> void:
	_ball = FireLook.make_visual(FireLook.sphere(), FireLook.ball(2.2))
	_ball.position.y = _HEIGHT
	_ball.scale = Vector3.ONE * _size
	add_child(_ball)


func get_flames() -> int:
	return mini(swallowed + _burning_held, _MOST_FLAMES)


## `held` are the serials of the bodies in the well.
func step(horde: HordeSim, held: Array[int], delta: float) -> void:
	_tick += 1
	var patches: FirePatches = FirePatches.find(self)
	for patch in patches.all:
		if patch.is_burning() and KineticInfernoRule.pull_patch(horde, patch, global_position, _REACH, _PULL * delta, 0.0) <= _SWALLOW:
			patches.put_out(patch)
			_swallow(1 + int(patch.radius * 0.5), patch.position)
	for node in get_tree().get_nodes_in_group(FireShot.GROUP):
		var shot: FireShot = node as FireShot
		if shot == null or shot.is_queued_for_deletion():
			continue
		var gap: float = (shot.global_position - global_position).slide(Vector3.UP).length()
		if gap <= radius + _DRAW_BEYOND:
			shot.draw_in(global_position, _DRAW_TURN * delta)
		if gap <= _SWALLOW:
			shot.queue_free()
			_swallow(2, shot.global_position)
	if _tick % 10 == 0:
		_burning_held = 0
		for serial in held:
			_burning_held += int(horde.status.burn.is_burning(horde.agents.find(serial)))


func _process(delta: float) -> void:
	var goal: float = lerpf(_LOW, _BIG, float(get_flames()) / _MOST_FLAMES)
	_size = lerpf(_size, goal * (1.0 + 0.06 * sin(_tick * 0.4)), minf(delta * 6.0, 1.0))
	_ball.scale = Vector3.ONE * _size
	FireLights.offer(self, _ball.global_position, 1.0 + 5.0 * _size)


## The well closes. With `throws` the bodies it held fly outward, on fire.
func go_off(throws: bool) -> void:
	var flames: int = get_flames()
	var share: float = float(flames) / _MOST_FLAMES
	var reach: float = radius * (0.8 + _SIZE_PER_FLAME * flames)
	hit.damage *= 1.0 + _DAMAGE_PER_FLAME * flames
	if throws:
		hit.force = lerpf(_FORCE * 0.5, _FORCE, share)
		hit.lift = 0.9
		hit.throws = true
		hit.impact_damage = hit.damage * 0.2
	Hits.circle(self, global_position, reach, hit)
	FireFx.burst(self, global_position + Vector3.UP * 1.2, reach)
	if flames >= 5:
		FireFx.pillar(self, global_position, 0.8 + share, 4.0 + 4.0 * share, 0.6)
		Destruction.blast(get_tree(), global_position, reach, 10.0 + 12.0 * share)
	GameEvents.camera_shake_requested.emit(0.15 + 0.45 * share)
	Sfx.play(&"blast", -8.0 + 7.0 * share)


func _swallow(flames: int, place: Vector3) -> void:
	swallowed += flames
	_size *= 1.12
	FireFx.embers(self, place + Vector3.UP * 0.6)
	Sfx.play(&"spell", -14.0)
