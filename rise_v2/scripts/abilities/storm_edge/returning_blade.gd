class_name ReturningBlade
extends Node3D
## The blade of Returning Thunder. It flies from body to body, always closer
## to where the player is now, so a running player bends its way home. Made
## by the ability, which sets the values and calls start().

const _SPEED: float = 34.0
const _HOP: float = 5.5
## Each body must be at least this much closer to the player.
const _GAIN: float = 0.25
const _HEIGHT: Vector3 = Vector3(0.0, 1.15, 0.0)
const _SIZE: float = 2.2
const _CATCH: float = 1.2
const _MOST_TIME: float = 4.0

var player: PlayerController
var bodies_left: int = 15
## Makes a finished HitInfo for one cut.
var make_cut: Callable

var _next: Foe
var _struck: Dictionary = {}
var _corner: Vector3
var _age: float = 0.0
var _way: Vector3 = Vector3.DOWN
var _sword: MeshInstance3D


func start(first: Foe) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sword = StormSteel.make_sword()
	add_child(_sword)
	global_position = first.get_position() + _HEIGHT
	_corner = global_position
	LightningFx.strike(self, first.get_position(), 1.2, 1.3)
	Sfx.play(&"bolt", -4.0)
	_next = first


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > _MOST_TIME or not make_cut.is_valid():
		_end()
		return
	if _next == null or not _next.is_alive():
		_next = _find_next()
	var goal: Vector3 = player.global_position + _HEIGHT
	if _next != null:
		goal = _next.get_position() + _HEIGHT
	var gap: Vector3 = goal - global_position
	if gap.length() > 0.05:
		_way = gap.normalized()
	var from: Vector3 = global_position
	global_position += gap.limit_length(_SPEED * delta)
	LightningBolts.draw(self, from, global_position + _way * 0.4, 0.42, 0.3, 0.25)
	_sword.global_transform = StormSteel.aim(_way, global_position, _SIZE)
	if _next == null and gap.length() <= _CATCH:
		_end()
	elif _next != null and gap.length() <= _SPEED * delta:
		_cut(_next)
		_next = _find_next()


## The nearest body that is closer to the player than this one.
func _find_next() -> Foe:
	if bodies_left <= 0:
		return null
	var home: Vector3 = player.global_position
	var limit: float = _flat(global_position - home).length() - _GAIN
	var best: Foe = null
	var best_distance: float = INF
	for foe in LightningTargets.around(self, global_position, _HOP):
		if _struck.has(foe.get_key()) or _flat(foe.get_position() - home).length() > limit:
			continue
		var distance: float = _flat(foe.get_position() - global_position).length()
		if distance < best_distance:
			best_distance = distance
			best = foe
	return best


## From behind: the cut travels toward the player, as its victim does.
func _cut(foe: Foe) -> void:
	bodies_left -= 1
	_struck[foe.get_key()] = true
	var way: Vector3 = _flat(player.global_position - foe.get_position())
	way = way.normalized() if way.length_squared() > 0.01 else _flat(_way).normalized()
	var hit: HitInfo = make_cut.call()
	foe.strike(hit, way)
	SearingEdgeRule.leave(self, _corner, global_position, hit)
	_corner = global_position
	SlashFlash.along(Level.of(self), global_position, way.cross(Vector3.UP) + Vector3.UP * randf_range(-0.4, 0.4), 2.6, 0.09, Schools.School.LIGHTNING)
	LightningFx.sparks(self, global_position)
	Sfx.play(&"slash", -9.0)


func _end() -> void:
	LightningFx.burst(self, global_position - _HEIGHT, 1.2)
	queue_free()


func _flat(offset: Vector3) -> Vector3:
	return Vector3(offset.x, 0.0, offset.z)
