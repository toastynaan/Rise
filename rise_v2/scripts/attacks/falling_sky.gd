class_name FallingSky
extends Node3D
## Gravity turns over for a group of light enemies. They fall upward, hang
## above the room, then come down together on the toughest enemy near.
##
## Made in code by ForceWell: set the values below, then add it to the
## level where the well stood.

const _HANG_TIME: float = 2.0
const _LOW: float = 4.2
const _HIGH: float = 6.4
const _RISE_SPEED: float = 9.0
const _FALL_TIME: float = 0.5
const _RANGE: float = 20.0
const _RADIUS: float = 3.6
const _SPREAD: float = 2.2
const _RING: float = 3.0
## A group lands as one hit. It counts at most this many bodies.
const _MAX_COUNTED: int = 40

## Serials of the enemies that fall up.
var bodies: Array[int] = []
## The hit of one body.
var landing_hit: HitInfo
var drop_damage: float = 0.0
var source: StringName = &""

var _time_left: float = _HANG_TIME
var _horde: HordeSim
var _swirl: WellSwirl


## The toughest enemy near, or the thickest group outside `inside` if
## nothing near is tough.
static func find_target(node: Node, from: Vector3, reach: float, inside: float) -> Vector3:
	for enemy in Hits.get_big_enemies(node):
		if enemy.get_flat_distance_to(from) <= reach + enemy.radius:
			return enemy.global_position
	var horde: HordeSim = HordeSim.find(node)
	var best: Vector3 = Targeting.NONE
	var best_health: float = 0.0
	for index in horde.query_circle(from, reach):
		if horde.is_agent_heavy(index) and horde.get_agent_health(index) > best_health:
			best_health = horde.get_agent_health(index)
			best = horde.get_agent_position(index)
	if Targeting.found(best):
		return best
	return horde.bodies.force.find_group(from, inside, reach)


## Books the one hit that `count` bodies deal together when they land.
static func book_landing(node: Node, target: Vector3, time: float, hit: HitInfo, count: int, radius: float) -> void:
	var player: PlayerController = PlayerController.find(node)
	if player == null or count == 0:
		return
	hit.damage *= mini(count, _MAX_COUNTED)
	player.impacts.schedule(target, time, hit, radius)


func _ready() -> void:
	_horde = HordeSim.find(self)
	# The well hangs upside down above the crowd.
	_swirl = WellSwirl.new()
	_swirl.radius = _RING * 1.6
	_swirl.position.y = _HIGH + 2.4
	_swirl.rotation.x = PI
	add_child(_swirl)
	Sfx.play(&"well")


func _process(_delta: float) -> void:
	_swirl.set_life(_HANG_TIME - _time_left, _time_left)


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		_fall()
		return
	for n in bodies.size():
		var index: int = _horde.agents.find(bodies[n])
		if index == -1:
			continue
		var angle: float = n * 2.4 + _time_left
		var distance: float = _RING * sqrt(float(n + 1) / bodies.size())
		var slot: Vector3 = global_position + Vector3(cos(angle), 0.0, sin(angle)) * distance
		slot.y += lerpf(_LOW, _HIGH, fmod(n * 0.37, 1.0))
		_horde.bodies.carry(index, slot, _RISE_SPEED)


func _fall() -> void:
	var target: Vector3 = find_target(self, global_position, _RANGE, 0.0)
	if not Targeting.found(target):
		target = global_position
	var count: int = _horde.bodies.force.lob_group(bodies, target, _SPREAD, drop_damage, source, _FALL_TIME)
	book_landing(self, target, _FALL_TIME, landing_hit, count, _RADIUS)
	Telegraph.circle(Level.of(self), target, _RADIUS, _FALL_TIME, Schools.color_of(Schools.School.FORCE))
	GameEvents.camera_shake_requested.emit(0.4)
	Sfx.play(&"grasp")
	queue_free()
