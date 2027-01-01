class_name HowlWave
extends Node3D
## A howl of the Spirit of Winter: waves of white cold that run out from it.
## Fading normal enemies they pass die. The rest are hurt, Chilled and Marked.
##
##   HowlWave.send(player, place, way, 0.7, hit)    a cone, 14 m long
##   HowlWave.send_round(player, place, 18.0, hit)  a full circle that also
##                                                  breaks all ice (Long Night)

const LENGTH: float = 14.0
const _SPEED: float = 24.0
## Half its width at the mouth, and how much wider it gets with each meter.
const _MOUTH: float = 1.3
const _WIDEN: float = 0.48
const _DEPTH: float = 1.4
const _WAVES: int = 4
const _WAVE_GAP: float = 1.5
const _FADE: float = 0.35
const _CHILL_TIME: float = 4.0
const _CHILL_SHARE: float = 0.4
const _BREAK_SHARE: float = 2.5
const _MOST_LUMPS: int = 14

var player: PlayerController
var way: Vector3 = Vector3.FORWARD
var hit: HitInfo
var length: float = LENGTH
var is_round: bool = false
## Counted for tests.
var taken: int = 0
var broken: int = 0

var _front: float = 0.0
var _struck: Dictionary = {}
var _horde: HordeSim
var _batch: MultiMesh
var _age: float = 0.0


## `start` is how far ahead of `at` it begins, at the wolf's mouth.
static func send(for_player: PlayerController, at: Vector3, toward: Vector3, start: float, howl_hit: HitInfo) -> HowlWave:
	var wave: HowlWave = HowlWave.new()
	wave.player = for_player
	wave.way = toward
	wave.hit = howl_hit
	wave._front = start
	Level.of(for_player).add_child(wave)
	wave.global_position = at
	GameEvents.camera_shake_requested.emit(0.18)
	Sfx.play(&"boss_roar", -9.0)
	return wave


static func send_round(for_player: PlayerController, at: Vector3, reach: float, howl_hit: HitInfo) -> HowlWave:
	var wave: HowlWave = send(for_player, at, Vector3.FORWARD, 0.5, howl_hit)
	wave.is_round = true
	wave.length = reach
	return wave


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)


func _physics_process(delta: float) -> void:
	_age += delta
	if _front >= length:
		if _age > length / _SPEED + _FADE:
			queue_free()
		return
	_front = minf(_front + _SPEED * delta, length)
	for index in _horde.query_circle(global_position, _front):
		var out: Vector3 = RiftSpots.flat(_horde.agents.positions[index] - global_position)
		if out.length() > _front - _DEPTH and _is_inside(out, 0.0):
			_meet(Foe.from_swarm(_horde, index), out.normalized())
	for enemy in Hits.get_big_enemies(self):
		var out: Vector3 = RiftSpots.flat(enemy.global_position - global_position)
		if out.length() <= _front + enemy.radius and _is_inside(out, enemy.radius):
			_meet(Foe.from_boss(enemy), out.normalized())


func _is_inside(out: Vector3, width: float) -> bool:
	var ahead: float = out.dot(way)
	return is_round or (ahead > -width and (out - way * ahead).length() <= _MOUTH + ahead * _WIDEN + width)


func _meet(foe: Foe, push: Vector3) -> void:
	if _struck.has(foe.get_key()):
		return
	_struck[foe.get_key()] = true
	var status: HordeStatus = _horde.status
	if status.marks.execute_foe(foe, hit.source, push, 5.0):
		taken += 1
		return
	if is_round:
		_break(foe)
	foe.strike(hit, push)
	if not foe.is_alive():
		return
	status.marks.mark_foe(foe)
	if foe.get_index() != -1:
		status.ice.chill(foe.get_index(), _CHILL_TIME, _CHILL_SHARE)
	else:
		status.ice.chill_boss(foe.get_boss(), _CHILL_TIME, _CHILL_SHARE)


## Long Night. The ice on it breaks, and takes flesh along.
func _break(foe: Foe) -> void:
	var ice: IceRules = _horde.status.ice
	var index: int = foe.get_index()
	if index == -1:
		ice.break_boss_ice(foe.get_boss())
		return
	if ice.break_ice(index) or not ice.is_frozen(index):
		return
	broken += 1
	var place: Vector3 = foe.get_position()
	foe.strike(FrostShards.weaken(hit, _BREAK_SHARE), RiftSpots.flat(place - global_position).normalized())
	if foe.is_alive():
		ice.thaw(foe.get_index())
	if broken <= _MOST_LUMPS:
		IceShatter.throw(self, place + Vector3.UP, 2, Vector3.UP * 3.0)
	FrostFx.chips(self, place + Vector3.UP)


func _process(_delta: float) -> void:
	if _batch == null:
		_batch = PooledBatch.add_to(self, HowlShape.get_mesh(is_round), HowlShape.get_material(), _WAVES, false)
	var ahead: float = Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second
	var shown: int = 0
	for n in _WAVES:
		var out: float = minf((_age + ahead) * _SPEED, length) - n * _WAVE_GAP
		if out < 0.8:
			continue
		var fade: float = smoothstep(length, length * 0.6, out) * 0.6 + 0.4
		fade *= 1.0 - clampf((_age - length / _SPEED) / _FADE, 0.0, 1.0)
		var turn: Basis = Basis(Vector3.UP, atan2(-way.x, -way.z))
		_batch.set_instance_transform(shown, Transform3D(turn * Basis.from_scale(Vector3(out, 1.3 + out * 0.09, out)), global_position))
		_batch.set_instance_color(shown, Color.WHITE)
		_batch.set_instance_custom_data(shown, Color(n * 0.23, fade * (1.0 - n * 0.18), 1.0 if is_round else 0.0, 0.0))
		shown += 1
	_batch.visible_instance_count = shown
