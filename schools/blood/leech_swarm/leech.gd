class_name Leech
extends Node3D
## One leech of Leech Swarm. It flies at an enemy, latches on and opens wounds, then
## flies back to the player. With `bites_home` it bites everything on its way.
##
## Made in code by leech_swarm.gd: create it, set the values below, add it to
## the level and call hunt(). It frees itself when it is home, unless it
## circles: then hunt() can send it out again.
##
## The Queen is a Leech with `gives_birth` set. She stays on her host until
## it dies.

enum State { HUNTING, LATCHED, RETURNING, CIRCLING, GONE }

const _FLY_SPEED: float = 13.0
const _HOME_SPEED: float = 15.0
const _BITE_GAP: float = 0.5
const _BITE_REACH: float = 0.7
const _CATCH_REACH: float = 0.7
const _JUMP_RANGE: float = 9.0
const _MOST_JUMPS: int = 4
const _CIRCLE_RADIUS: float = 1.9
const _CIRCLE_SPEED: float = 3.4
const _CIRCLE_AGAIN: float = 0.9
const _LONGEST_TRIP: float = 4.0
const _FADE_TIME: float = 0.2
const _LENGTH: float = 0.75
const _TAIL_WIDTH: float = 0.06
const _TAIL_LENGTH: float = 1.5
const _BIRTH_GAP: float = 0.9
const _BURROW_REACH: float = 24.0
const _BURROW_TIME: float = 0.5
const _ASIDE: float = 0.9

var hit: HitInfo
var player: PlayerController
var latch_time: float = 2.0
var size: float = 1.0
## Health it brings home.
var heals: float = 1.0
var jumps: bool = false
var bites_home: bool = false
var circles: bool = false
## Burrowers: it crawls into its host and comes out of another.
var burrows: bool = false
## Souls it brings home as well. Above 0 it is a wraith: pale, and it leaves
## a trail (Wraith Leeches, Soul Reaver).
var souls: int = 0
## Called with a place for each young one. Only the Queen has it.
var gives_birth: Callable

var state: State = State.HUNTING

var _prey: Prey
var _time: float = 0.0
var _bite_wait: float = 0.0
var _birth_wait: float = _BIRTH_GAP
var _jumps_done: int = 0
var _angle: float = randf() * TAU
var _way: Vector3 = Vector3.UP
var _cuts: CutOnce = CutOnce.new()
var _body: MeshInstance3D
var _tail: BloodTail
## How it looks while it drinks. None for a wraith.
var _grip: LeechGrip

static var _material: ShaderMaterial


func _ready() -> void:
	if _material == null:
		_material = BloodLook.liquid(0.03, 0.07, 0.3)
	_body = BloodLook.make_visual(BloodLook.get_leech(), _material)
	_body.rotation.x = -PI * 0.5
	_body.scale = Vector3.ONE * _LENGTH * size
	add_child(_body)
	if souls > 0:
		_body.add_child(WraithShroud.new())
		return
	_tail = BloodTail.pull(_TAIL_WIDTH * sqrt(size), _TAIL_LENGTH * sqrt(size), 2)
	_tail.tied_at = Vector3.BACK * 0.3 * size
	add_child(_tail)
	_grip = LeechGrip.new()
	_grip.visible = false
	add_child(_grip)


## Sends it at an enemy.
func hunt(prey: Prey) -> void:
	_prey = prey
	_time = 0.0
	_jumps_done = 0
	# It bites on the side it comes from, where the player can see it.
	var gap: Vector3 = global_position - prey.get_place()
	_angle = atan2(gap.z, gap.x) + randf_range(-_ASIDE, _ASIDE)
	state = State.HUNTING


func get_prey() -> Prey:
	return _prey


func _physics_process(delta: float) -> void:
	_time += delta
	match state:
		State.HUNTING:
			_fly_out(delta)
		State.LATCHED:
			_feed(delta)
		State.RETURNING:
			_fly_home(delta)
		State.CIRCLING:
			_circle(delta)


func _fly_out(delta: float) -> void:
	if not _prey.is_alive() and not _find_next_host():
		_go_home()
		return
	var goal: Vector3 = _get_perch()
	_fly_to(goal, _FLY_SPEED, delta)
	if global_position.distance_to(goal) <= _CATCH_REACH or _time > _LONGEST_TRIP:
		state = State.LATCHED
		_time = 0.0
		_bite_wait = 0.0


func _feed(delta: float) -> void:
	if not _prey.is_alive():
		if gives_birth.is_valid():
			_fade()
		elif not jumps or _jumps_done >= _MOST_JUMPS or not _find_next_host():
			_go_home()
		return
	var perch: Vector3 = _get_perch()
	var sunk: float = smoothstep(0.0, _BURROW_TIME, _time) * 0.8 if burrows else 0.0
	perch = perch.lerp(Vector3(_prey.get_place().x, perch.y, _prey.get_place().z), sunk)
	var inward: Vector3 = _prey.get_place() + Vector3.UP * perch.y - Vector3.UP * _prey.get_place().y - perch
	if inward.length_squared() > 0.001:
		look_at_from_position(perch, perch + inward + Vector3.UP * 0.3)
	_body.scale = Vector3.ONE * _LENGTH * size * (1.0 - 0.75 * sunk)
	if _grip != null:
		_show_flying(false)
		_grip.hang(perch, _get_outward(), size, _time, 1.0 - 0.75 * sunk)
	_bite_wait -= delta
	if _bite_wait <= 0.0:
		_bite_wait = _BITE_GAP
		BloodShed.of(self).strings.add(perch, _get_outward() * 2.0 + Vector3.UP * 1.5, 0.035 * sqrt(size))
		if _grip != null:
			_grip.gulp()
		_prey.strike(hit, Vector3.ZERO)
	if gives_birth.is_valid():
		_birth_wait -= delta
		if _birth_wait <= 0.0:
			_birth_wait = _BIRTH_GAP
			gives_birth.call(global_position)
	elif _time >= latch_time:
		_go_home()


## In flight it is a drop with a tail. While it drinks it hangs from its host.
func _show_flying(is_flying: bool) -> void:
	if _grip == null:
		return
	_body.visible = is_flying
	_tail.visible = is_flying
	_grip.visible = not is_flying


func _get_outward() -> Vector3:
	return Vector3(cos(_angle), 0.0, sin(_angle))


## A place on the side of the host's body.
func _get_perch() -> Vector3:
	var body: float = _prey.get_size()
	var out: Vector3 = Vector3(cos(_angle), 0.0, sin(_angle)) * 0.28 * body
	return _prey.get_place() + out + Vector3.UP * (1.3 + 0.1 * sin(_angle * 3.0)) * body


func _find_next_host() -> bool:
	var next: Prey = Prey.nearest(self, _prey.get_place(), _JUMP_RANGE, {_prey.key: true})
	if next == null:
		return false
	var done: int = _jumps_done + 1
	hunt(next)
	_jumps_done = done
	return true


func _go_home() -> void:
	if burrows and state == State.LATCHED:
		_come_out()
	state = State.RETURNING
	_time = 0.0
	_cuts.again_after = INF
	_cuts.forget()


## It leaves by the furthest Bleeding enemy, or by its own host.
func _come_out() -> void:
	var from: Vector3 = _prey.get_place()
	var exit: Prey = Wounded.furthest(self, from, _BURROW_REACH, 1, {_prey.key: true})
	if exit == null:
		return
	var place: Vector3 = exit.get_place() + Vector3.UP * 1.1 * exit.get_size()
	VeinTears.open(self, from + Vector3.UP * 1.1, 0.7 * sqrt(size))
	VeinTears.open(self, place, 0.9 * sqrt(size))
	BloodFx.spray(self, place, Vector3.UP, 1.2)
	global_position = place
	reset_physics_interpolation()
	exit.strike(hit, Vector3.ZERO)


func _fly_home(delta: float) -> void:
	var from: Vector3 = global_position
	var goal: Vector3 = player.global_position + Vector3.UP * 1.0
	_fly_to(goal, _HOME_SPEED, delta)
	if bites_home:
		_bite(from)
	if global_position.distance_to(goal) > 0.9 and _time < _LONGEST_TRIP:
		return
	player.blood.heal(heals)
	if souls > 0:
		player.souls.add(souls)
		SoulFx.ring(self, player.global_position, 1.0)
	BloodFx.draw_in(self, global_position, player, 0.14 * size)
	if circles:
		state = State.CIRCLING
		_cuts.again_after = _CIRCLE_AGAIN
	else:
		_fade()


func _circle(delta: float) -> void:
	_angle += _CIRCLE_SPEED * delta
	var from: Vector3 = global_position
	var height: float = 0.9 + 0.3 * sin(_angle * 2.0 + _CIRCLE_RADIUS)
	var goal: Vector3 = player.global_position + Vector3(cos(_angle) * _CIRCLE_RADIUS, height, sin(_angle) * _CIRCLE_RADIUS)
	_fly_to(goal, _HOME_SPEED * 1.5, delta)
	_bite(from)


func _bite(from: Vector3) -> void:
	var push: Vector3 = Vector3(_way.x, 0.0, _way.z).normalized()
	_cuts.strip(self, from, global_position, _BITE_REACH, hit, push)


## Moves toward a place in a weaving line.
func _fly_to(goal: Vector3, speed: float, delta: float) -> void:
	var gap: Vector3 = goal - global_position
	var step: Vector3 = gap.limit_length(speed * delta)
	var side: Vector3 = gap.cross(Vector3.UP).normalized()
	var weave: float = cos(_time * 9.0 + _angle) * 3.0 * delta * clampf(gap.length() - 1.0, 0.0, 1.0)
	var place: Vector3 = global_position + step + side * weave
	_way = place - global_position
	_show_flying(true)
	_body.scale = Vector3.ONE * _LENGTH * size
	if _way.length() > 0.005 and absf(_way.normalized().y) < 0.98:
		look_at_from_position(place, place + _way)
	else:
		global_position = place


func _fade() -> void:
	state = State.GONE
	if gives_birth.is_valid():
		BloodFx.burst(self, _prey.get_place(), 2.5)
	if is_instance_valid(_tail):
		_tail.let_go()
	if _grip != null:
		_grip.visible = false
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * 0.05, _FADE_TIME)
	tween.tween_callback(queue_free)
