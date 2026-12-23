class_name KiWaveFront
extends Node3D
## One low wave that rolls along the floor and knocks down each normal enemy
## it reaches, once. Used by Ki Wave.
##
## Set the values below, add it to the level, then call launch().

## It has rolled on a step, and stands here now.
signal rolled(place: Vector3, way: Vector3)

const _HALF_DEPTH: float = 0.7
const _HEIGHT: float = 0.75
const _WALL_FORCE: float = 18.0
const _FADE: float = 0.22
## So many of the Fading carry a wave further that is long already.
const _MOST_CARRIERS: int = 6
## Meters it rolls at least before a wall sends it back.
const _BACK_FROM: float = 1.5

static var _shape: ArrayMesh

var hit: HitInfo
var width: float = 5.0
var distance: float = 9.0
var speed: float = 11.0
var down_time: float = 1.0
var rolls_back: bool = false
## Above 0: Fading enemies it knocks down are executed, and each carries it
## one meter further, up to this many (Carried Off, Borrowed Strength).
var carried_to: float = 0.0
## Told of everybody that falls. Null for no tripping.
var trips: KiTrips
## Freezes some of them standing. Null for none.
var road: FrozenRoad

var _way: Vector3
var _rolled: float = 0.0
var _is_back: bool = false
var _carriers: int = 0
var _struck: Dictionary = {}
var _horde: HordeSim
var _crest: MeshInstance3D
var _look: ShaderMaterial


func launch(from: Vector3, way: Vector3) -> void:
	_horde = HordeSim.find(self)
	_way = way
	_look = KiLook.flow()
	_look.set_shader_parameter("strength", 1.0)
	_crest = SoulLook.show(_get_shape(), _look)
	_crest.scale = Vector3(width, _HEIGHT, 1.0)
	add_child(_crest)
	global_transform = SoulLook.aim(RiftSpots.on_floor(_horde, from), way, Vector3.ONE)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if _way == Vector3.ZERO:
		return
	var step: float = speed * delta
	var next: Vector3 = global_position + _way * step
	_rolled += step
	if not _horde.nav.is_walkable_at(next + _way * 0.4):
		if not _meet_wall(next):
			_end()
			return
		next = global_position
	next.y = lerpf(global_position.y, _horde.nav.height_at(next), 0.3)
	global_position = next
	_strike()
	rolled.emit(global_position, _way)
	if _rolled >= distance:
		_end()


func _strike() -> void:
	var side: Vector3 = _way.cross(Vector3.UP) * width * 0.5
	for foe in LightningTargets.along(self, global_position - side, global_position + side, _HALF_DEPTH, _struck):
		var stands: bool = road != null and road.takes(_horde, foe, global_position, _way)
		var index: int = foe.get_index()
		foe.strike(hit, _way)
		if stands or (carried_to > 0.0 and _carry_off(foe)):
			continue
		if index != -1 and foe.is_alive() and KiFloor.knock_down(_horde, index, down_time) and trips != null:
			trips.watch(foe, down_time)


## True if it was Fading and the wave took it along.
func _carry_off(foe: Foe) -> bool:
	var index: int = foe.get_index()
	if index == -1 or _horde.is_agent_heavy(index) or not _horde.status.marks.execute(index, &"carried_off", _way, 9.0):
		return false
	if distance < carried_to or _carriers < _MOST_CARRIERS:
		distance += 1.0
	_carriers += 1
	return true


## Breaks a marked wall, and comes back once if it may. Returns false if the
## wave ends here.
func _meet_wall(place: Vector3) -> bool:
	if not rolls_back or _is_back:
		return false
	Destruction.blast(get_tree(), place + _way, width * 0.5, _WALL_FORCE)
	_is_back = true
	_way = -_way
	# It comes back all the way, and strikes everybody anew.
	distance = maxf(_rolled, _BACK_FROM)
	_rolled = 0.0
	_struck.clear()
	global_transform = SoulLook.aim(global_position, _way, Vector3.ONE)
	reset_physics_interpolation()
	KiFx.ring(self, global_position, width * 0.4)
	Sfx.play(&"impact", -4.0)
	return true


func _end() -> void:
	_way = Vector3.ZERO
	var tween: Tween = create_tween()
	tween.tween_property(_look, "shader_parameter/strength", 0.0, _FADE).from(1.0)
	tween.parallel().tween_property(_crest, "scale:y", 0.1, _FADE)
	tween.tween_callback(queue_free)


## A curl of water, one meter wide and one high, leaning toward -Z.
static func _get_shape() -> ArrayMesh:
	if _shape != null:
		return _shape
	var profile: Array[Vector2] = [Vector2(1.3, 0.0), Vector2(0.75, 0.16), Vector2(0.35, 0.42), Vector2(0.1, 0.74), Vector2(-0.12, 0.96), Vector2(-0.4, 1.0), Vector2(-0.6, 0.84)]
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns: int = 14
	for row in profile.size() - 1:
		for column in columns:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u: float = float(column + corner.x) / columns
				var point: Vector2 = profile[row + corner.y]
				# The ends lag behind and are lower.
				var bend: float = pow(absf(u - 0.5) * 2.0, 2.0)
				tool.set_uv(Vector2(u, float(row + corner.y) / (profile.size() - 1)))
				tool.add_vertex(Vector3(u - 0.5, point.y * (1.0 - bend * 0.45), point.x + bend * 0.8))
	tool.index()
	tool.generate_normals()
	_shape = tool.commit()
	return _shape
