class_name LiveLink
extends MeshInstance3D
## One sleek bolt that stays between two ends for a moment and moves as they move. It
## has the width and the sharp bends of Lightning Spear, and it keeps its shape for as
## long as it is there. Visual only.
##
##   LiveLink.hold(self, get_hand, get_chest, 0.4, 0.13)
##
## The ends are functions that return a place. The last number is half its width in
## meters, as in Thunderbolt.make(). It frees itself.

## Meters from one bend to the next.
const _STRIDE: float = 2.4
const _MOST_BENDS: int = 6
## Seconds it needs to reach the other end.
const _REACHES: float = 0.05
## The share of its time in which it dies.
const _DIES: float = 0.45
## A link more than this many is drawn as one short bolt.
const _MOST: int = 20
const _GROUP: String = "live_links"

var _from: Callable
var _to: Callable
var _seconds: float = 0.4
var _age: float = 0.0
var _roll: float = 0.0


static func hold(source: Node, from: Callable, to: Callable, seconds: float, half_width: float) -> void:
	var start: Vector3 = from.call()
	var end: Vector3 = to.call()
	if source.get_tree().get_node_count_in_group(_GROUP) >= _MOST:
		LightningBolts.draw(source, start, end, half_width * 2.0, 0.2, 0.0)
		return
	var link: LiveLink = LiveLink.new()
	link._from = from
	link._to = to
	link._seconds = seconds
	link._roll = randf() * TAU
	link.mesh = ArcShapes.pick_bolt(clampi(roundi(start.distance_to(end) / _STRIDE), 1, _MOST_BENDS))
	link.material_override = LiveArcs.get_paint()
	link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	link.extra_cull_margin = 1.0
	link.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	link.set_instance_shader_parameter(&"thickness", half_width * 2.0)
	link.set_instance_shader_parameter(&"core", 0.2)
	link.add_to_group(_GROUP)
	Level.of(source).add_child(link)
	link._stretch()


func _process(delta: float) -> void:
	_age += delta
	if _age >= _seconds or not _from.is_valid() or not _to.is_valid():
		queue_free()
		return
	_stretch()
	set_instance_shader_parameter(&"light", clampf((_seconds - _age) / (_seconds * _DIES), 0.0, 1.0))


func _stretch() -> void:
	var from: Vector3 = _from.call()
	var along: Vector3 = _to.call() - from
	visible = along.length_squared() > 0.01
	if not visible:
		return
	var way: Vector3 = along.normalized()
	var up: Vector3 = Vector3.UP if absf(way.y) < 0.98 else Vector3.FORWARD
	var frame: Basis = Basis.looking_at(-way, up) * Basis(Vector3.BACK, _roll)
	frame.z = along * clampf((_age + 0.016) / _REACHES, 0.0, 1.0)
	global_transform = Transform3D(frame, from)
