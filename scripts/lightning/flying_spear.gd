class_name FlyingSpear
extends Node3D
## A thrown spear of lightning. It crosses its line in a third of a second,
## goes through every enemy and stops at walls. Made by Thunder Spear:
## create it, set the values, add it to the level.

const _SPEED: float = 75.0
const _HEIGHT: Vector3 = Vector3(0.0, 1.15, 0.0)
const _FORK_ANGLE: float = 1.05
const _FORK_LENGTH: float = 9.0
const _FORK_WIDTH: float = 0.8

var direction: Vector3 = Vector3.FORWARD
var length: float = 22.0
var half_width: float = 1.3
var hit: HitInfo
## Smaller spears it may still throw. They do not fork.
var forks_left: int = 0
var fork_hit: HitInfo
## Above 0 it stays where it ends, for this long. See LightningRods.
var rod_time: float = 0.0
var most_rods: int = 1
var is_small: bool = false

var _travelled: float = 0.0
var _struck: Dictionary = {}
var _last_tough: Foe
var _trail_from: Vector3


func _ready() -> void:
	add_to_group(PortalShots.SHOTS)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var look: Node3D = SpearLook.make(1.4 if is_small else 2.6)
	# It lies along its flight, with the point ahead.
	look.basis = Basis(Quaternion(Vector3.UP, direction))
	look.position = _HEIGHT - direction * 1.3
	add_child(look)
	var size: Vector2 = Vector2(0.4, 5.0)
	if is_small:
		size = Vector2(0.24, 3.0)
	var trail: MeshInstance3D = ShotTrail.make(Schools.School.LIGHTNING, size.x, size.y)
	trail.transform = SoulLook.aim(_HEIGHT, direction, trail.scale)
	add_child(trail)


func _physics_process(delta: float) -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		queue_free()
		return
	var from: Vector3 = global_position
	if _travelled == 0.0:
		_trail_from = from
	var to: Vector3 = from + direction * minf(_SPEED * delta, length - _travelled)
	var is_blocked: bool = not horde.nav.is_walkable_at(to) and not horde.nav.has_clear_line(from, to)
	_travelled += from.distance_to(to)
	_strike(horde, from, to)
	if not is_blocked:
		to.y = horde.nav.height_at(to) if horde.nav.is_walkable_at(to) else from.y
		global_position = to
	LightningBolts.draw(self, from + _HEIGHT, to + _HEIGHT, 0.2 if is_small else 0.6, 0.16 if is_small else 0.28, 0.3 if is_small else 0.6)
	if is_blocked or _travelled >= length - 0.01:
		_end()


## Puts it somewhere else, flying another way. See PortalShots.
func pass_portal(place: Vector3, way: Vector3, more_range: float) -> void:
	rotate_y(direction.signed_angle_to(way, Vector3.UP))
	direction = way
	length += more_range
	place.y = HordeSim.find(self).nav.height_at(place)
	global_position = place
	_trail_from = place


func _strike(horde: HordeSim, from: Vector3, to: Vector3) -> void:
	for foe in LightningTargets.along(self, from, to, half_width, _struck):
		var index: int = foe.get_index()
		if index == -1 or horde.is_agent_heavy(index):
			_last_tough = foe
		var place: Vector3 = foe.get_position()
		foe.strike(hit, direction)
		LightningFx.sparks(self, place + _HEIGHT)
		if forks_left > 0:
			_fork(place)


func _fork(place: Vector3) -> void:
	for hand: float in [-1.0, 1.0]:
		if forks_left <= 0:
			return
		forks_left -= 1
		var spear: FlyingSpear = FlyingSpear.new()
		spear.is_small = true
		spear.direction = direction.rotated(Vector3.UP, hand * _FORK_ANGLE)
		spear.length = _FORK_LENGTH
		spear.half_width = _FORK_WIDTH
		spear.hit = fork_hit
		get_parent().add_child(spear)
		spear.global_position = place


func _end() -> void:
	# A thin line of light hangs along the whole way for a moment.
	if not is_small:
		LightningBolts.draw(self, _trail_from + _HEIGHT, global_position + _HEIGHT, 0.3, 0.45, 0.0)
	if rod_time > 0.0:
		var place: Vector3 = global_position
		if _last_tough != null and _last_tough.is_alive():
			place = _last_tough.get_position()
		LightningRods.plant(self, _last_tough, place, rod_time, most_rods)
	else:
		LightningFx.sparks(self, global_position + _HEIGHT)
	queue_free()
