class_name HangingStones
extends Node3D
## Hanging Stones: the stones of a Debris Storm fly out over the crowd, stop
## in the air and hang there. They strike like lifted enemies and count
## toward the same limit (SkyholdRule.hold_piece). Then they drop.
##
## Made by DebrisStorm:
##   HangingStones.send(self, stones, direction, 2.0, hit, 1.4)
## `hit` is what each stone deals where it lands, within `radius` meters.

const _FLY_TIME: float = 0.35
const _HEIGHT: float = 4.4
const _NEAREST: float = 4.0
const _FURTHEST: float = 14.0
const _STEP: float = 2.0
const _SPREAD: float = 3.0
const _FALL: float = 45.0

var _stones: Array[DebrisStorm.Stone] = []
var _from: Array[Vector3] = []
var _hit: HitInfo
var _radius: float
var _hang_time: float
var _age: float = 0.0
var _painter: StonePainter
var _horde: HordeSim


static func send(source: Node3D, stones: Array[DebrisStorm.Stone], direction: Vector3, seconds: float, hit: HitInfo, radius: float) -> void:
	var made: HangingStones = HangingStones.new()
	made._stones = stones
	made._hit = hit
	made._radius = radius
	made._hang_time = seconds
	made._horde = HordeSim.find(source)
	for stone in stones:
		made._from.append(stone.position)
	Level.of(source).add_child(made)
	made.global_position = made._find_center(source.global_position, direction)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_painter = StonePainter.new()
	add_child(_painter)
	_painter.show_stones(_stones)


## Over the thickest group in the way they were flung.
func _find_center(from: Vector3, direction: Vector3) -> Vector3:
	var best: Vector3 = from + direction * _NEAREST
	var best_count: int = 0
	var out: float = _NEAREST
	while out <= _FURTHEST:
		var spot: Vector3 = from + direction * out
		if not _horde.nav.has_clear_line(from, spot):
			break
		var count: int = _horde.query_circle(spot, _SPREAD).size()
		if count > best_count:
			best_count = count
			best = spot
		out += _STEP
	best.y = _horde.nav.height_at(best)
	return best


func _physics_process(delta: float) -> void:
	_age += delta
	if _age < _FLY_TIME + _hang_time:
		_hang(delta)
	else:
		_fall(delta)
	if _stones.is_empty():
		queue_free()


func _hang(delta: float) -> void:
	var sky: SkyholdRule = SkyholdRule.find(self)
	var share: float = minf(_age / _FLY_TIME, 1.0)
	for n in _stones.size():
		var stone: DebrisStorm.Stone = _stones[n]
		var slot: Vector3 = _find_slot(n)
		stone.previous = stone.position
		stone.position = _from[n].lerp(slot, 1.0 - (1.0 - share) * (1.0 - share))
		stone.turn += delta * lerpf(14.0, 1.5, share)
		if share >= 1.0 and sky != null:
			sky.hold_piece(_key_of(stone), stone.position)


func _find_slot(n: int) -> Vector3:
	var angle: float = n * 2.4
	var out: float = _SPREAD * sqrt((n + 0.5) / _stones.size())
	var bob: float = sin(_age * 3.0 + n * 1.9) * 0.15
	return global_position + Vector3(cos(angle) * out, _HEIGHT + bob + 0.3 * (n % 3), sin(angle) * out)


func _fall(delta: float) -> void:
	for n in range(_stones.size() - 1, -1, -1):
		var stone: DebrisStorm.Stone = _stones[n]
		if not stone.is_flung:
			stone.is_flung = true
			stone.velocity = Vector3(0.01, -1.0, 0.0)
		stone.previous = stone.position
		stone.velocity.y -= _FALL * delta
		stone.position += stone.velocity * delta
		stone.turn += delta * 6.0
		if stone.position.y <= _horde.nav.height_at(stone.position) + stone.size * 0.4:
			_land(stone)
			_stones.remove_at(n)
			_from.remove_at(n)


func _land(stone: DebrisStorm.Stone) -> void:
	var place: Vector3 = stone.position
	place.y = _horde.nav.height_at(place)
	Hits.circle(self, place, _radius, _hit)
	ForceFx.burst(self, place, _radius)
	DustClouds.puff(self, place + Vector3.UP * 0.2, 0.8)
	GameEvents.camera_shake_requested.emit(0.12)
	Sfx.play(&"impact", -7.0)


## Far below the keys of enemies and bosses.
func _key_of(stone: DebrisStorm.Stone) -> int:
	return -(1 << 62) + (stone.get_instance_id() & 0xFFFFFFFF)
