class_name ElectrocutionLook
extends Node3D
## The arcs that wind around a body while a current holds it. Made by
## Electrocution. Visual only.

## More bodies than this are shown by ShockView alone.
const _MOST: int = 9
const _THICKNESS: float = 0.085
const _WIDTH: float = 1.5
const _HEIGHT: float = 1.95

## Each one is [arcs, foe or null, seconds left].
var _all: Array[Array] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func show_on(foe: Foe, seconds: float) -> void:
	var free_one: Array = []
	for one in _all:
		if one[1] != null and (one[1] as Foe).get_key() == foe.get_key():
			one[2] = maxf(one[2], seconds)
			return
		if one[1] == null:
			free_one = one
	if free_one.is_empty():
		if _all.size() >= _MOST:
			return
		var arcs: LiveArcs = LiveArcs.make(ArcShapes.Kind.BODY, 2, _THICKNESS, 0.2)
		add_child(arcs)
		free_one = [arcs, null, 0.0]
		_all.append(free_one)
	free_one[1] = foe
	free_one[2] = seconds
	_follow(free_one)
	(free_one[0] as LiveArcs).show()


func _process(delta: float) -> void:
	for one in _all:
		if one[1] == null:
			continue
		one[2] -= delta
		if one[2] <= 0.0 or not (one[1] as Foe).is_alive():
			one[1] = null
			(one[0] as LiveArcs).hide()
			continue
		_follow(one)


func _follow(one: Array) -> void:
	var foe: Foe = one[1]
	var size: float = foe.get_body_scale()
	var arcs: LiveArcs = one[0]
	arcs.global_position = foe.get_position()
	arcs.scale = Vector3(_WIDTH, _HEIGHT, _WIDTH) * size
