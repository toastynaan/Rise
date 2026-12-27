extends Control
## The small round map at the top right. Up is where the camera looks.
##
## Attach to a full-screen Control in the HUD, named "Map". It shows the
## river, the places the player has found, sealed ways, adventurers nearby
## and the way down. Something further away sits on the rim. On a floor
## without a WorldMap it stays hidden.

const _RADIUS: float = 104.0
const _MARGIN: float = 22.0
## How many meters the map shows from its middle to its rim.
const _RANGE: float = 85.0
const _RIVER_STEP: float = 5.0
const _GATE_RANGE: float = 40.0
const _RIVER: Color = Color(0.22, 0.42, 0.55, 0.9)
const _RIVAL: Color = Color(0.95, 0.3, 0.25)
const _SPENT: Color = Color(0.4, 0.4, 0.42)

var _map: WorldMap
var _parties: AdventurerParties
var _player: PlayerController
var _keys: Label


func _ready() -> void:
	visible = false
	_keys = UiKit.label("", 18, UiKit.GOLD)
	add_child(_keys)
	_connect.call_deferred()


func _process(_delta: float) -> void:
	if visible:
		_keys.text = ""
		if _map.keys > 0:
			_keys.text = "Keys  %d" % _map.keys
		_keys.position = _get_middle() + Vector2(-30.0, _RADIUS + 6.0)
		queue_redraw()


func _draw() -> void:
	var middle: Vector2 = _get_middle()
	draw_circle(middle, _RADIUS, Color(0.02, 0.04, 0.035, 0.72))
	_draw_river(middle)
	for gate in _map.gates:
		if not gate.is_open and _get_offset(gate.global_position).length() < _to_map(_GATE_RANGE):
			draw_circle(middle + _get_offset(gate.global_position), 3.5, UiKit.MUTED)
	for place in _map.places:
		if place.is_found:
			_draw_place(middle, place)
	for node in get_tree().get_nodes_in_group(Chest.GROUP):
		var offset: Vector2 = _get_offset((node as Chest).global_position)
		if offset.length() < _to_map(_GATE_RANGE):
			draw_circle(middle + offset, 4.0, UiKit.GOLD)
	for party in _parties.parties:
		var offset: Vector2 = _get_offset(party.place)
		if offset.length() < _RADIUS:
			draw_circle(middle + offset, 3.0 + party.get_living_count(), _RIVAL)
	_draw_way_down(middle)
	draw_colored_polygon(PackedVector2Array([middle + Vector2(0, -8), middle + Vector2(5.5, 6), middle + Vector2(-5.5, 6)]), Color.WHITE)
	draw_arc(middle, _RADIUS, 0.0, TAU, 64, Color(0.5, 0.5, 0.46, 0.9), 2.0, true)


func _connect() -> void:
	_map = WorldMap.find(self)
	_player = PlayerController.find(self)
	var run: RunDirector = RunDirector.find(self)
	if run != null:
		_parties = run.get_node_or_null("Parties") as AdventurerParties
	visible = _map != null and _parties != null and _player != null


func _get_middle() -> Vector2:
	return Vector2(size.x - _RADIUS - _MARGIN, _RADIUS + _MARGIN)


func _to_map(meters: float) -> float:
	return meters / _RANGE * _RADIUS


## Where a place is on the map, from its middle.
func _get_offset(place: Vector3) -> Vector2:
	var gap: Vector3 = place - _player.global_position
	var yaw: float = (_player.get_node("CameraPivot") as CameraRig).get_yaw()
	return Vector2(gap.x, gap.z).rotated(yaw) / _RANGE * _RADIUS


func _draw_place(middle: Vector2, place: WorldPlace) -> void:
	var offset: Vector2 = _get_offset(place.global_position).limit_length(_RADIUS - 7.0)
	var shade: Color = place.color
	if place.is_spent:
		shade = _SPENT
	draw_circle(middle + offset, 6.5, Color(0.0, 0.0, 0.0, 0.7))
	draw_circle(middle + offset, 5.0, shade)


func _draw_way_down(middle: Vector2) -> void:
	var at: Vector2 = middle + _get_offset(_parties.get_way_down()).limit_length(_RADIUS - 7.0)
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, 8), at + Vector2(7, -5), at + Vector2(-7, -5)]), Color(0.95, 0.85, 0.5))


func _draw_river(middle: Vector2) -> void:
	var last: Vector2 = Vector2.INF
	var x: float = _player.global_position.x - _RANGE * 1.3
	while x < _player.global_position.x + _RANGE * 1.3:
		var offset: Vector2 = _get_offset(Vector3(x, 0.0, RiverLine.get_middle(x)))
		if last.is_finite() and offset.length() < _RADIUS - 3.0 and last.length() < _RADIUS - 3.0:
			draw_line(middle + last, middle + offset, _RIVER, 6.0, true)
		last = offset
		x += _RIVER_STEP
