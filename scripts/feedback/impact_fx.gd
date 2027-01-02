class_name ImpactFx
extends Node3D
## The mark a hit makes on the body it lands on, in the shape and paints of
## its school: a glint of steel, a burst of ice, a splash of blood.
##
##   ImpactFx.show_hit(self, place, direction, hit, is_kill)
##   ImpactFx.pop(self, place, Schools.School.KI, 1.4)    without a hit
##
## HordeDamage and BigEnemy call this for every hit, so no attack has to. One
## draw call shows them all. In a dense moment only some are shown, or they
## would hide the crowd. Visual only.

const _GROUP: StringName = &"impact_fx"
const _SHADER: Shader = preload("res://shaders/impact.gdshader")
const _CAPACITY: int = 128
## Water belongs to the same school as ice and has a mark of its own: a splash, in the
## paints below (ink, deep, middle, core). It comes after the schools.
const _WATER_MARK: int = 11
const _WATER: Array[Color] = [Color("1d3a47"), Color("4f7d8c"), Color("a3c0c6"), Color("dfe9ea")]
const _MOST_PER_TICK: int = 7
## Side effects never take the last places of a tick.
const _MOST_SECONDARY: int = 3
## A wave of Force throws many at once, and its mark is a wide one.
const _MOST_FORCE: int = 4
## Water splashes on a body anyway, so its mark is small.
const _WATER_SIZE: float = 0.55
## Fire already shows on a body that burns, so its mark is a small one.
const _FIRE_SIZE: float = 0.55
const _BONE_SIZE: float = 0.66
const _SECONDS: float = 0.26
const _KILL_SECONDS: float = 0.34

var _batch: MultiMesh
var _material: ShaderMaterial = ShaderMaterial.new()
var _clock: float = 1.0
var _next: int = 0
var _last_tick: int = -1
var _shown: int = 0


static func show_hit(source: Node, place: Vector3, direction: Vector3, hit: HitInfo, is_kill: bool) -> void:
	var fx: ImpactFx = _find(source)
	var most: int = _MOST_PER_TICK
	if hit.is_secondary:
		most = _MOST_SECONDARY
	elif hit.school == Schools.School.FORCE:
		most = _MOST_FORCE
	if not fx._has_room(most):
		return
	var size: float = clampf(0.62 + hit.force * 0.035, 0.62, 1.15)
	if hit.is_secondary:
		size *= 0.8
	if hit.school == Schools.School.FIRE:
		size *= _FIRE_SIZE
	elif _is_water(hit):
		size *= _WATER_SIZE
	elif hit.school == Schools.School.NECROMANCY:
		size *= _BONE_SIZE
	if is_kill:
		size *= 1.35
	fx._add(place, fx._find_angle(direction, hit), _WATER_MARK if _is_water(hit) else hit.school, size, is_kill)


static func pop(source: Node, place: Vector3, school: int, size: float, is_strong: bool = true) -> void:
	var fx: ImpactFx = _find(source)
	if fx._has_room(_MOST_PER_TICK + 3):
		fx._add(place, randf() * TAU, school, size, is_strong)


static func _find(source: Node) -> ImpactFx:
	var fx: ImpactFx = source.get_tree().get_first_node_in_group(_GROUP) as ImpactFx
	if fx == null:
		fx = ImpactFx.new()
		Level.of(source).add_child(fx)
	return fx


## Water keeps the bodies whole that it kills. Ice never does.
static func _is_water(hit: HitInfo) -> bool:
	return hit.school == Schools.School.FROST and hit.keeps_whole


static func _with_water(colors: Array[Color], paint: int) -> PackedVector3Array:
	var all: Array[Color] = colors.duplicate()
	all.append(_WATER[paint])
	return SchoolPaint.to_linear(all)


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	_material.shader = _SHADER
	_material.render_priority = 2
	_material.set_shader_parameter("inks", _with_water(SchoolPaint.INK, 0))
	_material.set_shader_parameter("deeps", _with_water(SchoolPaint.DEEP, 1))
	_material.set_shader_parameter("mids", _with_water(SchoolPaint.MID, 2))
	_material.set_shader_parameter("cores", _with_water(SchoolPaint.CORE, 3))
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2(2.0, 2.0)
	_batch = PooledBatch.add_to(self, card, _material, _CAPACITY, false)
	_batch.visible_instance_count = _CAPACITY
	for n in _CAPACITY:
		_batch.set_instance_custom_data(n, Color(-10.0, 0.1, 0.0, 0.0))


func _process(delta: float) -> void:
	_clock += delta
	_material.set_shader_parameter("now", _clock)


func _has_room(most: int) -> bool:
	var tick: int = Engine.get_physics_frames()
	if tick != _last_tick:
		_last_tick = tick
		_shown = 0
	if _shown >= most:
		return false
	_shown += 1
	return true


func _add(place: Vector3, angle: float, school: int, size: float, is_strong: bool) -> void:
	var seconds: float = _SECONDS
	if is_strong:
		seconds = _KILL_SECONDS
	_batch.set_instance_transform(_next, Transform3D(Basis.from_scale(Vector3.ONE * size * randf_range(0.9, 1.1)), place))
	_batch.set_instance_color(_next, Color(school, angle, float(is_strong), 1.0))
	_batch.set_instance_custom_data(_next, Color(_clock, seconds, randf(), 0.0))
	_next = (_next + 1) % _CAPACITY


## A cut lies across the way it went, as the camera sees it, and a blow of
## Force points along it. Fire, blood and the marks of the dead stand upright.
func _find_angle(direction: Vector3, hit: HitInfo) -> float:
	if hit.school in [Schools.School.FIRE, Schools.School.BLOOD] or _is_water(hit):
		return randf_range(-0.35, 0.35)
	if hit.school == Schools.School.NECROMANCY:
		return randf_range(0.4, 1.0) * signf(randf() - 0.5)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return randf() * TAU
	if hit.school == Schools.School.FORCE:
		var push: Vector3 = camera.global_basis.inverse() * direction
		return atan2(push.y, push.x)
	if hit.kind != HitInfo.Kind.CUT:
		return randf() * TAU
	var way: Vector3 = hit.cut_way
	if way == Vector3.ZERO:
		way = direction
	var seen: Vector3 = camera.global_basis.inverse() * way.cross(Vector3.UP)
	return atan2(seen.y, seen.x) + randf_range(0.25, 0.75) * signf(randf() - 0.5)
