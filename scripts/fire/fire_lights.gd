class_name FireLights
extends Node3D
## A handful of real lights shared by everything that burns. They go where
## the most fire is.
##
##   FireLights.offer(self, place, 1.0)   once a frame for each fire
##
## Fires close together share a light. Visual only.

const _GROUP: String = "fire_lights"
const _LIGHTS: int = 6
const _CELL: float = 5.0
const _HEIGHT: float = 1.5
## Brighter than this, sunlit grass turns yellow all around.
const _MAX_ENERGY: float = 1.4
## All of them together. They overlap where a whole crowd burns.
const _MOST_TOGETHER: float = 2.6
const _COLOR: Color = Color(1.0, 0.5, 0.18)

var _lights: Array[OmniLight3D] = []
var _goals: Array[float] = []
## The fire offered this frame, by cell: [sum of place x weight, weight].
var _cells: Dictionary = {}
var _time: float = 0.0


static func offer(source: Node, place: Vector3, weight: float) -> void:
	if weight <= 0.0:
		return
	var lights: FireLights = source.get_tree().get_first_node_in_group(_GROUP) as FireLights
	if lights == null:
		lights = FireLights.new()
		Level.of(source).add_child(lights)
	var cell: Vector2i = Vector2i(floori(place.x / _CELL), floori(place.z / _CELL))
	var held: Array = lights._cells.get(cell, [Vector3.ZERO, 0.0])
	held[0] += place * weight
	held[1] += weight
	lights._cells[cell] = held


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# After everything that offers.
	process_priority = 100
	for n in _LIGHTS:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = _COLOR
		light.omni_range = 7.5
		light.light_energy = 0.0
		light.light_specular = 0.2
		light.visible = false
		add_child(light)
		_lights.append(light)
		_goals.append(0.0)


func _process(delta: float) -> void:
	_time += delta
	_goals.fill(0.0)
	var cells: Array = _cells.values()
	cells.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	# Each light keeps the fire closest to it, so none jumps about.
	for n in mini(cells.size(), _LIGHTS):
		var place: Vector3 = cells[n][0] / float(cells[n][1]) + Vector3.UP * _HEIGHT
		var light: int = _find_light(place)
		_goals[light] = minf(0.35 * minf(float(cells[n][1]), 1.0) + 0.25 * float(cells[n][1]), _MAX_ENERGY)
		if _lights[light].light_energy < 0.08:
			_lights[light].global_position = place
		else:
			_lights[light].global_position = _lights[light].global_position.lerp(place, minf(delta * 6.0, 1.0))
	_cells.clear()
	var together: float = 0.0
	for goal in _goals:
		together += goal
	var dimmed: float = minf(_MOST_TOGETHER / maxf(together, 0.01), 1.0)
	for n in _LIGHTS:
		var flicker: float = 0.88 + 0.12 * sin(_time * 13.0 + n * 2.1) * sin(_time * 7.3 + n)
		_lights[n].light_energy = lerpf(_lights[n].light_energy, _goals[n] * dimmed * flicker, minf(delta * 8.0, 1.0))
		_lights[n].visible = _lights[n].light_energy > 0.02


## The free light nearest to `place`. A dark one costs nothing to move.
func _find_light(place: Vector3) -> int:
	var best: int = 0
	var best_cost: float = INF
	for n in _LIGHTS:
		if _goals[n] > 0.0:
			continue
		var cost: float = _lights[n].global_position.distance_to(place)
		if not _lights[n].visible:
			cost = 4.0
		if cost < best_cost:
			best_cost = cost
			best = n
	return best
