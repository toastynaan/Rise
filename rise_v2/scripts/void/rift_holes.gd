class_name RiftHoles
extends Node3D
## Round holes that open flat, in the floor or up in the air, and shut again:
## somebody or something has just fallen through. Pooled. Visual only.
##
##   RiftHoles.open(self, place, 1.0)         on the floor
##   RiftHoles.open(self, place, 1.0, 0.8)    for 0.8 seconds

const _GROUP: StringName = &"rift_holes"
const _HOLES: int = 28
const _OPEN_TIME: float = 0.07
const _SHUT_TIME: float = 0.18

var _holes: Array[MeshInstance3D] = []
var _tweens: Array[Tween] = []
var _next: int = 0


static func open(source: Node, place: Vector3, radius: float, seconds: float = 0.22) -> void:
	var holes: RiftHoles = source.get_tree().get_first_node_in_group(_GROUP) as RiftHoles
	if holes == null:
		holes = RiftHoles.new()
		Level.of(source).add_child(holes)
	holes._show(place, radius, seconds)


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for n in _HOLES:
		var hole: MeshInstance3D = VoidLook.make_floor(1.0, 6.0)
		hole.visible = false
		add_child(hole)
		_holes.append(hole)
		_tweens.append(null)


func _show(place: Vector3, radius: float, seconds: float) -> void:
	var hole: MeshInstance3D = _holes[_next]
	if _tweens[_next] != null:
		_tweens[_next].kill()
	hole.global_position = place + Vector3.UP * 0.09
	hole.scale = Vector3(0.1, 1.0, 0.1)
	hole.show()
	var tween: Tween = create_tween()
	tween.tween_property(hole, "scale", Vector3(radius, 1.0, radius), _OPEN_TIME).set_ease(Tween.EASE_OUT)
	tween.tween_interval(seconds)
	tween.tween_property(hole, "scale", Vector3(0.05, 1.0, 0.05), _SHUT_TIME).set_ease(Tween.EASE_IN)
	tween.tween_callback(hole.hide)
	_tweens[_next] = tween
	_next = (_next + 1) % _HOLES
