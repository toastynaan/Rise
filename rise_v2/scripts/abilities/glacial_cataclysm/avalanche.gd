class_name Avalanche
extends Node3D
## The snow of The Great Avalanche. A low wall of snow and blocks of ice
## rolls down the lane of Sheer Ice. It strikes everyone it reaches once
## and lays them flat. Deep snow stays behind it.

const _SPEED: float = 15.0
const _BLOCKS: int = 26
const _DEPTH: float = 1.6
const _PUFF_GAP: float = 0.05
const _SNOW_GAP: float = 3.0
const _SNOW_TIME: float = 2.5

var hit: HitInfo

var _way: Vector3
var _side: Vector3
var _length: float
var _half_width: float
var _run: float = 0.0
var _snow_run: float = 0.0
var _puff_wait: float = 0.0
var _touched: CutOnce = CutOnce.new()
var _horde: HordeSim
var _blocks: MultiMesh


func release(source: Node, from: Vector3, way: Vector3, length: float, half_width: float) -> void:
	_way = way
	_side = way.cross(Vector3.UP)
	_length = length
	_half_width = half_width
	_horde = HordeSim.find(source)
	Level.of(source).add_child(self)
	global_position = from
	Sfx.play(&"blast", -3.0)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var snow: StandardMaterial3D = StandardMaterial3D.new()
	snow.albedo_color = Color(0.74, 0.84, 0.92)
	snow.roughness = 0.9
	snow.vertex_color_use_as_albedo = true
	snow.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	snow.distance_fade_min_distance = 3.0
	snow.distance_fade_max_distance = 7.0
	_blocks = PooledBatch.add_to(self, FrostLook.get_chunk(), snow, _BLOCKS, true)
	_blocks.visible_instance_count = _BLOCKS


func _physics_process(delta: float) -> void:
	_run += _SPEED * delta
	if _run >= _length:
		queue_free()
		return
	var front: Vector3 = global_position + _way * _run
	hit.throws = false
	_touched.strip(self, front - _side * _half_width, front + _side * _half_width, _DEPTH * 0.7, hit, _way)
	for index in _horde.query_circle(front, _half_width + 1.0):
		if absf((_horde.agents.positions[index] - front).dot(_way)) < _DEPTH * 0.7:
			_horde.bodies.put_down(index)
	_puff_wait -= delta
	if _puff_wait <= 0.0:
		_puff_wait = _PUFF_GAP
		FrostFx.mist(self, front + _side * randf_range(-_half_width, _half_width) - _way, 1.4)
		GameEvents.camera_shake_requested.emit(0.06)
	_snow_run -= _SPEED * delta
	if _snow_run <= 0.0:
		_snow_run = _SNOW_GAP
		for hand: float in [-0.5, 0.5]:
			var sheet: IceSheet = IceSheets.lay(self, front + _side * _half_width * hand, _half_width * 0.36, _SNOW_TIME, hit.source, IceSheet.Look.SNOW)
			if sheet != null:
				sheet.chill_share = 0.5


## The blocks roll in a heap that is highest in the middle.
func _process(_delta: float) -> void:
	var room: float = smoothstep(0.0, 1.5, _run) * (1.0 - smoothstep(_length - 2.0, _length, _run))
	for n in _BLOCKS:
		var across: float = 2.0 * (n + 0.5) / _BLOCKS - 1.0
		var depth: float = sin(n * 7.7)
		var place: Vector3 = _side * across * _half_width + _way * (_run + depth * _DEPTH * 0.5)
		var floor_height: float = _horde.nav.height_at(global_position + place) - global_position.y
		var size: float = (0.6 + 0.5 * absf(sin(n * 3.1))) * room
		if not _horde.nav.is_walkable_at(global_position + place):
			size = 0.0
		place.y = floor_height + size * 0.35 + absf(sin(_run * 1.6 + n)) * 0.45
		var turn: Basis = Basis(_side, -_run * 1.4 - n) * Basis.from_euler(Vector3(n, n * 2.0, 0.0))
		_blocks.set_instance_transform(n, Transform3D(turn.scaled(Vector3.ONE * maxf(size, 0.001)), place))
		_blocks.set_instance_color(n, Color.WHITE)
