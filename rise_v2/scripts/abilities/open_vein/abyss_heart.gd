class_name AbyssHeart
extends Node3D
## One Heart of the Abyss: a black heart over the crowd. With every beat it
## opens a wound in up to twenty Bleeding enemies across the room, those with
## the fewest wounds last. While fewer Bleed it also wounds a few of those
## right beneath it, so there is something to beat for.
##
## Each beat is one attack of its own. Made by the ability, which sets the
## values. Frees itself.

const _STARTED: int = 6
const _BENEATH: float = 3.6
const _HEIGHT: float = 3.7
const _SIZE: float = 1.55
const _FIRST_BEAT: float = 0.5
const _GROW_TIME: float = 0.35
const _MOST_STRINGS: int = 12

var hit: HitInfo
var time_left: float = 6.0
var beat: float = 1.0
var most: int = 20
var reach: float = 25.0

## Counted for tests.
var beats: int = 0

var _age: float = 0.0
var _beat_wait: float = _FIRST_BEAT
var _since_beat: float = 10.0
var _heart: Node3D
var _shadow: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_heart = AbyssLook.make_heart()
	add_child(_heart)
	_shadow = VoidLook.make_floor(0.5, 0.8)
	VoidLook.set_value(_shadow, &"tint", RedCell.TINT)
	_shadow.position.y = 0.1
	add_child(_shadow)
	_show()


func _physics_process(delta: float) -> void:
	_age += delta
	_since_beat += delta
	time_left -= delta
	if time_left <= 0.0:
		BloodFx.burst(self, _heart.global_position, 1.4)
		queue_free()
		return
	_beat_wait -= delta
	if _beat_wait <= 0.0:
		_beat_wait = beat
		_beat()


func _process(_delta: float) -> void:
	_show()


## It clenches, then swells. It draws small when it hangs before the camera.
func _show() -> void:
	var grown: float = clampf(_age / _GROW_TIME, 0.0, 1.0) * clampf(time_left / _GROW_TIME, 0.0, 1.0)
	var throb: float = exp(-_since_beat * 5.0) * 0.38 - 0.16 * smoothstep(0.35, 0.0, _beat_wait)
	_heart.position.y = _HEIGHT + 0.12 * sin(_age * 1.7)
	var room: float = lerpf(0.3, 1.0, ClearView.get_room(self, _heart.global_position, 1.0, 2.8))
	_heart.scale = Vector3.ONE * maxf(_SIZE * grown * room * (1.0 + throb), 0.02)
	_heart.rotation.y = _age * 0.5
	_shadow.scale = Vector3(_BENEATH, 1.0, _BENEATH) * maxf(grown, 0.02)
	VoidLook.set_value(_shadow, &"fade", 0.55 + 0.45 * exp(-_since_beat * 4.0))


func _beat() -> void:
	beats += 1
	_since_beat = 0.0
	var wounded: Array[Prey] = Wounded.all_near(self, global_position, reach)
	if wounded.size() > most:
		# The nearest to bursting first.
		var counts: Dictionary = {}
		for prey in wounded:
			counts[prey] = prey.get_wounds() + (100 if prey.is_boss() else 0)
		wounded.sort_custom(func(a: Prey, b: Prey) -> bool: return counts[a] > counts[b])
		wounded.resize(most)
	var one_beat: HitInfo = PortalShots.copy_hit(hit, 1.0)
	var middle: Vector3 = _heart.global_position
	for n in wounded.size():
		_wound(wounded[n], one_beat, middle, n < _MOST_STRINGS)
	_start_some(one_beat, middle, mini(most - wounded.size(), _STARTED))
	VoidFx.ring(self, global_position, _BENEATH)
	Sfx.play(&"impact", -9.0)


func _wound(prey: Prey, one_beat: HitInfo, middle: Vector3, has_string: bool) -> void:
	var chest: Vector3 = prey.get_place() + Vector3.UP * 1.1 * prey.get_size()
	if has_string:
		BloodFx.tendril(self, middle, chest, 0.1)
	else:
		BloodFx.spray(self, chest, Vector3.UP, 0.7)
	prey.strike(one_beat, Vector3.ZERO)


## Wounds a few beneath it that do not Bleed yet.
func _start_some(one_beat: HitInfo, middle: Vector3, limit: int) -> void:
	var horde: HordeSim = HordeSim.find(self)
	var done: int = 0
	for index in horde.query_circle(global_position, _BENEATH):
		if done >= limit:
			break
		if horde.agents.wounds[index] == 0 and horde.agents.healths[index] > 0.0:
			done += 1
			_wound(Prey.of_index(horde, index), one_beat, middle, true)
	for enemy in Hits.get_big_enemies(self):
		if enemy.status.wounds == 0 and enemy.get_flat_distance_to(global_position) <= _BENEATH + enemy.radius:
			_wound(Prey.of_boss(self, enemy), one_beat, middle, true)
