class_name FlightBlades
extends Node3D
## The edge on a thrown body with Sword Dominion: a thin streak of steel
## behind it, or two arcs that spin around a body thrown flat.
##
##   FlightBlades.follow(...)   once per tick for each body
##   FlightBlades.slash(...)    where it cuts someone
##
## The first call makes one of these in the level. It keeps a fixed number
## of each shape and hides those that nobody follows any more. Visual only.

const _GROUP: StringName = &"flight_blades"
const _MOST: int = FlightCuts.MAX_BODIES
const _STREAK_LENGTH: float = 0.13
const _SPIN: float = 22.0
const _KEEP_TICKS: int = 2
const _SLASHES_PER_TICK: int = 3
const _SLASH_LENGTH: float = 2.0


class Blade:
	var root: Node3D
	var streak: MeshInstance3D
	var disc: Node3D
	var serial: int = 0
	var last_tick: int = -100


var _blades: Array[Blade] = []
var _slash_tick: int = -1
var _slashes: int = 0


## Shows the edge of the body `serial`, which flies at `velocity`.
static func follow(source: Node, serial: int, place: Vector3, velocity: Vector3, reach: float, is_flat: bool) -> void:
	_find(source)._follow(serial, place, velocity, reach, is_flat)


static func slash(source: Node, feet: Vector3, direction: Vector3) -> void:
	var blades: FlightBlades = _find(source)
	var tick: int = Engine.get_physics_frames()
	if tick != blades._slash_tick:
		blades._slash_tick = tick
		blades._slashes = 0
	blades._slashes += 1
	if blades._slashes <= _SLASHES_PER_TICK:
		var way: Vector3 = direction.cross(Vector3.UP) + direction * 0.5 + Vector3.UP * randf_range(-0.4, 0.4)
		SlashFlash.along(Level.of(source), feet + Vector3.UP * 1.1, way, _SLASH_LENGTH)


static func _find(source: Node) -> FlightBlades:
	var found: FlightBlades = source.get_tree().get_first_node_in_group(_GROUP) as FlightBlades
	if found == null:
		found = FlightBlades.new()
		found.add_to_group(_GROUP)
		Level.of(source).add_child(found)
	return found


func _ready() -> void:
	for n in _MOST:
		_blades.append(_make_blade())


func _process(delta: float) -> void:
	var tick: int = Engine.get_physics_frames()
	for blade in _blades:
		if tick - blade.last_tick > _KEEP_TICKS:
			blade.root.hide()
		elif blade.disc.visible:
			blade.disc.rotate_y(-_SPIN * delta)


func _follow(serial: int, place: Vector3, velocity: Vector3, reach: float, is_flat: bool) -> void:
	var blade: Blade = _take(serial)
	if blade == null:
		return
	var is_new: bool = blade.serial != serial or not blade.root.visible
	blade.serial = serial
	blade.last_tick = Engine.get_physics_frames()
	blade.root.global_position = place
	blade.root.show()
	blade.streak.visible = not is_flat
	blade.disc.visible = is_flat
	blade.disc.scale = Vector3.ONE * reach
	var speed: float = velocity.length()
	if not is_flat and speed > 0.5:
		var length: float = maxf(speed * _STREAK_LENGTH, 1.0)
		var way: Vector3 = velocity / speed
		blade.streak.look_at_from_position(place - way * length * 0.4, place + way, Vector3.UP)
		blade.streak.scale = Vector3(0.24, 0.05, length)
	if is_new:
		blade.root.reset_physics_interpolation()


## The blade that already follows `serial`, or a free one.
func _take(serial: int) -> Blade:
	var free: Blade = null
	for blade in _blades:
		if blade.root.visible and blade.serial == serial:
			return blade
		if free == null and not blade.root.visible:
			free = blade
	return free


func _make_blade() -> Blade:
	var blade: Blade = Blade.new()
	var glow: StandardMaterial3D = ForceLook.glow(0.4)
	glow.albedo_color = Color(SlashFlash.COLOR, 0.4)
	blade.root = Node3D.new()
	blade.root.visible = false
	add_child(blade.root)
	blade.streak = ForceLook.make_visual(SlashFlash.get_line_mesh(), glow)
	blade.root.add_child(blade.streak)
	blade.disc = Node3D.new()
	# It turns every frame, not every tick.
	blade.disc.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	blade.root.add_child(blade.disc)
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var steel: ShaderMaterial = ShaderMaterial.new()
	steel.shader = BladeArc.ARC_SHADER
	steel.set_shader_parameter("progress", 1.0)
	steel.set_shader_parameter("thickness", 0.05)
	for n in 2:
		var arc: MeshInstance3D = ForceLook.make_visual(quad, steel)
		arc.rotation.y = n * PI
		blade.disc.add_child(arc)
	return blade
