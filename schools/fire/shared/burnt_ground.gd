class_name BurntGround
extends MultiMeshInstance3D
## The marks that fire leaves on the ground of a level, all in one batch. Each is
## projected onto the hills and the grass. Visual only.
##
##   BurntGround.burn(self, place, 1.8, 0.6)            a round mark, hot for 0.6 s
##   BurntGround.scorch(self, place, 2.5)               what a blast leaves
##   BurntGround.burn_line(self, from, to, 0.5, 0.4)    a strip
##   BurntGround.burn_ring(self, place, 3.0, 0.4)       a ring
##
## burn() returns the Mark. Call keep_hot() on it for as long as a fire stands
## there. How it looks is in burnt_ground.gdshader.

const _GROUP: String = "burnt_ground"
const _SHADER: Shader = preload("res://schools/fire/shared/burnt_ground.gdshader")
## With more than this many, the oldest is replaced.
const _MOST: int = 128
## Seconds the char stays once it has cooled.
const _STAYS: float = 7.0
## The mark fills this share of its box. The rest is for its ragged edge.
const _FILLS: float = 0.8
## The box reaches at least this far above and below the ground, in meters.
const _DEPTH: float = 0.45
## A blast scorches this share of its reach, and never more than this, in
## meters. Or a strong build would turn the whole floor black.
const _SCORCH_SHARE: float = 0.55
const _MOST_SCORCH: float = 1.5
## A new mark this close to one of its size heats the old one up instead.
const _SAME_PLACE: float = 0.4
## Meters of a strip that one mark covers.
const _STRIP_STEP: float = 2.4


class Mark:
	var slot: int
	var place: Vector3
	var radius: float
	var began: float
	var hot_until: float
	var luck: float = randf()
	## True for a plain round one, which can be heated up again.
	var is_round: bool = true


var _marks: Array[Mark] = []
var _next: int = 0
var _now: float = 0.0


static func of(source: Node) -> BurntGround:
	var ground: BurntGround = source.get_tree().get_first_node_in_group(_GROUP) as BurntGround
	if ground == null:
		ground = BurntGround.new()
		Level.of(source).add_child(ground)
	return ground


## Null where there is no floor. `molten` is 1 for ground that melts.
static func burn(source: Node, place: Vector3, radius: float, hot_seconds: float, molten: float = 0.0) -> Mark:
	var ground: BurntGround = of(source)
	var old: Mark = ground._find_same(place, radius)
	if old != null:
		ground.keep_hot(old, hot_seconds)
		return old
	return ground._lay(place, Vector2(radius, radius), 0.0, hot_seconds, Color(molten, 0.0, 0.0))


## The mark of a blast that reaches `reach` meters.
static func scorch(source: Node, place: Vector3, reach: float, hot_seconds: float = 0.5) -> void:
	burn(source, place, minf(reach * _SCORCH_SHARE, _MOST_SCORCH), hot_seconds)


static func burn_ring(source: Node, place: Vector3, radius: float, hot_seconds: float, hole: float = 0.8) -> void:
	var mark: Mark = of(source)._lay(place, Vector2(radius, radius), 0.0, hot_seconds, Color(0.0, hole, 0.0))
	if mark != null:
		mark.is_round = false


static func burn_line(source: Node, from: Vector3, to: Vector3, half_width: float, hot_seconds: float) -> void:
	var way: Vector3 = (to - from).slide(Vector3.UP)
	var steps: int = maxi(ceili(way.length() / _STRIP_STEP), 1)
	var half_length: float = way.length() / steps * 0.5 + half_width * 0.6
	for n in steps:
		var mark: Mark = of(source)._lay(from + (to - from) * (n + 0.5) / steps, Vector2(half_width, half_length), atan2(way.x, way.z), hot_seconds, Color.BLACK)
		if mark != null:
			mark.is_round = false


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0
	var paint: ShaderMaterial = FlameMeshes.make_paint(_SHADER)
	# Under everything else that is see-through.
	paint.render_priority = -2
	material_override = paint
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3.ONE * 2.0
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.use_colors = true
	multimesh.mesh = box
	multimesh.instance_count = _MOST
	multimesh.visible_instance_count = 0


func _process(delta: float) -> void:
	_now += delta
	(material_override as ShaderMaterial).set_shader_parameter("now", _now)


func get_time() -> float:
	return _now


## It burns for at least `seconds` more.
func keep_hot(mark: Mark, seconds: float) -> void:
	if _marks.size() > mark.slot and _marks[mark.slot] == mark and _now + seconds > mark.hot_until:
		mark.hot_until = _now + seconds
		_write(mark)


func _find_same(place: Vector3, radius: float) -> Mark:
	for mark in _marks:
		if mark.is_round and mark.hot_until + _STAYS * 0.6 > _now and absf(mark.radius - radius) < radius * 0.3 and mark.place.distance_to(place) < radius * _SAME_PLACE:
			return mark
	return null


func _lay(place: Vector3, half_size: Vector2, turn: float, hot_seconds: float, kind: Color) -> Mark:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or not horde.nav.is_walkable_at(place):
		return null
	var mark: Mark = Mark.new()
	mark.slot = _next
	mark.place = Vector3(place.x, horde.nav.height_at(place), place.z)
	mark.radius = half_size.x
	mark.began = _now
	mark.hot_until = _now + hot_seconds
	if _marks.size() <= _next:
		_marks.append(mark)
	else:
		_marks[_next] = mark
	multimesh.visible_instance_count = _marks.size()
	_next = (_next + 1) % _MOST
	var size: Vector3 = Vector3(half_size.x / _FILLS, maxf(_DEPTH, half_size.x * 0.35), half_size.y / _FILLS)
	var tilt: Basis = GroundTilt.get_basis(self, mark.place) * Basis(Vector3.UP, turn)
	multimesh.set_instance_transform(mark.slot, Transform3D(tilt.scaled_local(size), mark.place))
	multimesh.set_instance_color(mark.slot, kind)
	_write(mark)
	return mark


func _write(mark: Mark) -> void:
	multimesh.set_instance_custom_data(mark.slot, Color(mark.began, mark.luck, mark.hot_until - mark.began, mark.hot_until + _STAYS))
