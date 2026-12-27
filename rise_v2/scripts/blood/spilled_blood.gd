class_name SpilledBlood
extends MultiMeshInstance3D
## Blood on the floor that Blood powers can use. It dries after eight
## seconds.
##
## It is kept by floor cell, not by drop, and no more than CAPACITY cells
## are wet at once. Then the oldest dry first. The stains that BloodSplats
## draws stay for the whole floor and mean nothing. This blood is redder.
##
##   var blood: SpilledBlood = SpilledBlood.of(self)
##   blood.spill(place, 1.5)            wets the floor. 0 wets one cell
##   blood.is_wet(place)                cheap enough to ask for everyone
##   blood.get_places(place, 6.0)       the middle of every wet cell
##   blood.drink(place, 2.0, 5)         takes cells away, returns how many
##   blood.crawl(target, 0.05)          moves all of it toward a place, or
##                                      only what is within a given reach
##
## of() makes the node in the level the first time it is asked for.

const CELL: float = 0.75
const CAPACITY: int = 700
const LIFETIME: float = 8.0
const _GROUP: String = "spilled_blood"
const _SPLAT_SHADER: Shader = preload("res://shaders/blood_splat.gdshader")
const _WET_COLOR: Color = Color(0.43, 0.006, 0.013)
## Seconds a cell takes to spread, and to dry.
const _SPREAD_TIME: float = 0.3
const _DRY_TIME: float = 1.4
const _KEY_WIDTH: int = 8192
const _FREE: int = -1

## The slot of each wet cell, by cell key.
var _slots: Dictionary = {}
## Per slot: its cell, the seconds it stays wet, how long it has been, the
## middle of the cell, and the turn and size of its picture.
var _keys: PackedInt32Array = PackedInt32Array()
var _left: PackedFloat32Array = PackedFloat32Array()
var _ages: PackedFloat32Array = PackedFloat32Array()
var _places: PackedVector3Array = PackedVector3Array()
## How far each cell's picture lies from the middle of the cell.
var _offsets: PackedVector3Array = PackedVector3Array()
var _bases: Array[Basis] = []
var _free: PackedInt32Array = PackedInt32Array()
var _next_to_dry: int = 0
var _horde: HordeSim


## The level's spilled blood, from any node in it.
static func of(source: Node) -> SpilledBlood:
	var found: SpilledBlood = source.get_tree().get_first_node_in_group(_GROUP) as SpilledBlood
	if found == null:
		found = SpilledBlood.new()
		Level.of(source).add_child(found)
	return found


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _init() -> void:
	_keys.resize(CAPACITY)
	_keys.fill(_FREE)
	_left.resize(CAPACITY)
	_ages.resize(CAPACITY)
	_places.resize(CAPACITY)
	_offsets.resize(CAPACITY)
	for slot in CAPACITY:
		_bases.append(Basis.IDENTITY)
		_free.append(CAPACITY - 1 - slot)


func _ready() -> void:
	_horde = HordeSim.find(self)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = CAPACITY
	multimesh.custom_aabb = AABB(Vector3(-500.0, -50.0, -500.0), Vector3(1000.0, 100.0, 1000.0))
	for slot in CAPACITY:
		_hide(slot)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _SPLAT_SHADER
	material.set_shader_parameter("blood_color", _WET_COLOR)
	material.render_priority = 1
	material_override = material


func get_count() -> int:
	return _slots.size()


## Wets the floor within `radius` of a place. Wet cells stay wet longer.
func spill(place: Vector3, radius: float) -> void:
	var reach: int = ceili(radius / CELL)
	for x in range(-reach, reach + 1):
		for z in range(-reach, reach + 1):
			var offset: Vector3 = Vector3(x * CELL, 0.0, z * CELL)
			if offset.length() <= radius:
				_wet(place + offset)


func is_wet(place: Vector3) -> bool:
	return _slots.has(_key_at(place))


## Where the blood within `radius` lies, one point for each cell.
func get_places(center: Vector3, radius: float) -> PackedVector3Array:
	var result: PackedVector3Array = PackedVector3Array()
	for slot in _find_slots(center, radius):
		result.append(_places[slot])
	return result


## Uses up the blood within `radius`, at most `limit` cells of it. Returns
## how many cells there were.
func drink(center: Vector3, radius: float, limit: int = CAPACITY) -> int:
	var taken: int = 0
	for slot in _find_slots(center, radius):
		if taken >= limit:
			break
		_dry(slot)
		taken += 1
	return taken


## Moves the blood within `reach` `distance` meters toward a place. Cells
## that meet become one. What arrives is gone.
func crawl(target: Vector3, distance: float, reach: float = INF) -> void:
	for slot in CAPACITY:
		if _keys[slot] == _FREE:
			continue
		var gap: Vector3 = target - _places[slot]
		gap.y = 0.0
		if gap.length() > reach:
			continue
		if gap.length() <= CELL:
			_dry(slot)
			continue
		var place: Vector3 = _places[slot] + gap.normalized() * distance
		var key: int = _key_at(place)
		if key != _keys[slot]:
			if _slots.has(key):
				_dry(slot)
				continue
			_slots.erase(_keys[slot])
			_slots[key] = slot
			_keys[slot] = key
			place.y = _get_height(place)
		_places[slot] = place
		_draw(slot)


func _physics_process(delta: float) -> void:
	if _slots.is_empty():
		return
	for slot in CAPACITY:
		if _keys[slot] == _FREE:
			continue
		_left[slot] -= delta
		_ages[slot] += delta
		if _left[slot] <= 0.0:
			_dry(slot)
		elif _left[slot] < _DRY_TIME or _ages[slot] < _SPREAD_TIME + delta:
			_draw(slot)


func _wet(place: Vector3) -> void:
	if _horde == null or not _horde.nav.is_walkable_at(place):
		return
	var key: int = _key_at(place)
	if _slots.has(key):
		_left[_slots[key]] = LIFETIME
		return
	if _free.is_empty():
		_dry(_next_to_dry)
		_next_to_dry = (_next_to_dry + 1) % CAPACITY
	var slot: int = _free[_free.size() - 1]
	_free.resize(_free.size() - 1)
	_slots[key] = slot
	_keys[slot] = key
	_left[slot] = LIFETIME
	_ages[slot] = 0.0
	# The middle of the cell. Blood that crawls then keeps its shape and
	# leaves no holes. Only the picture is moved a little off the grid.
	_places[slot] = Vector3((floorf(place.x / CELL) + 0.5) * CELL, _get_height(place), (floorf(place.z / CELL) + 0.5) * CELL)
	_offsets[slot] = Vector3(randf_range(-0.2, 0.2), 0.0, randf_range(-0.2, 0.2))
	var size: float = CELL * randf_range(1.5, 2.2)
	_bases[slot] = GroundTilt.get_basis(self, _places[slot]) * Basis(Vector3.UP, randf() * TAU).scaled(Vector3(size, 1.0, size))
	multimesh.set_instance_custom_data(slot, Color(randf(), 0.0, 0.0, 0.0))
	_draw(slot)


func _dry(slot: int) -> void:
	if _keys[slot] == _FREE:
		return
	_slots.erase(_keys[slot])
	_keys[slot] = _FREE
	_free.append(slot)
	_hide(slot)


func _draw(slot: int) -> void:
	var share: float = minf(_ages[slot] / _SPREAD_TIME, 1.0) * minf(_left[slot] / _DRY_TIME, 1.0)
	share = sqrt(maxf(share, 0.01))
	var basis_now: Basis = _bases[slot] * Basis.from_scale(Vector3(share, 1.0, share))
	multimesh.set_instance_transform(slot, Transform3D(basis_now, _places[slot] + _offsets[slot]))


func _hide(slot: int) -> void:
	multimesh.set_instance_transform(slot, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


func _find_slots(center: Vector3, radius: float) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	var reach: int = ceili(radius / CELL)
	if (reach * 2 + 1) * (reach * 2 + 1) > CAPACITY:
		for slot in CAPACITY:
			if _keys[slot] != _FREE and _flat_distance(_places[slot], center) <= radius:
				found.append(slot)
		return found
	for x in range(-reach, reach + 1):
		for z in range(-reach, reach + 1):
			var key: int = _key_at(center + Vector3(x * CELL, 0.0, z * CELL))
			if _slots.has(key) and _flat_distance(_places[_slots[key]], center) <= radius + CELL * 0.5:
				found.append(_slots[key])
	return found


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## A little above the floor, and above the old stains.
func _get_height(place: Vector3) -> float:
	return _horde.nav.height_at(place) + randf_range(0.055, 0.075)


func _key_at(place: Vector3) -> int:
	var x: int = floori(place.x / CELL) + _KEY_WIDTH / 2
	var z: int = floori(place.z / CELL) + _KEY_WIDTH / 2
	return z * _KEY_WIDTH + x
