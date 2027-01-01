class_name HudMapMarks
extends Control
## The part of the small map that lies on top: the rim, north, the player, and
## what is worth walking to. Something further away sits on the rim.
##
## Made by HudMap, which puts its origin on the middle of the map.

## Gates and chests show only when the player is this close, in meters.
const _NEAR: float = 40.0
const _RIM_GAP: float = 8.0
## The way down stays further in, clear of the N on the rim.
const _WAY_DOWN_GAP: float = 21.0
const _NORTH_SIZE: float = 13.0
const _SPENT: Color = Color("5b6874")

var _map: HudMap
var _world: WorldMap
var _run: RunDirector
var _parties: AdventurerParties
var _way_down: ExitSeal
var _north: Label


func _ready() -> void:
	_north = UiKit.label("N", 13, UiKit.COLD)
	_north.size = Vector2(20.0, 20.0)
	_north.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_north.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_north)


## `world` and `run` are null in a level without them.
func show_floor(map: HudMap, world: WorldMap, run: RunDirector) -> void:
	_map = map
	_world = world
	_run = run
	if run != null:
		_parties = run.get_node_or_null("Parties") as AdventurerParties
		_way_down = run.get_parent().get_node_or_null("ExitSeal") as ExitSeal


func _draw() -> void:
	if _map == null:
		return
	_draw_rim()
	if _world != null:
		_draw_world()
	_draw_chests()
	if _parties != null:
		_draw_parties()
	if _way_down != null:
		_draw_way_down()
	draw_colored_polygon(_get_arrow(12.0), UiKit.INK)
	draw_colored_polygon(_get_arrow(8.5), UiKit.TEXT)


func _draw_rim() -> void:
	draw_arc(Vector2.ZERO, HudMap.RADIUS, 0.0, TAU, 96, UiKit.INK, 7.0, true)
	var north: Vector2 = Vector2.UP.rotated(_map.get_yaw()) * HudMap.RADIUS
	draw_colored_polygon(UiKit.diamond(north, _NORTH_SIZE), UiKit.INK)
	_north.position = north - _north.size * 0.5


func _draw_world() -> void:
	for gate in _world.gates:
		if not gate.is_open and _is_near(gate.global_position):
			draw_circle(_map.get_offset_of(gate.global_position), 3.0, UiKit.MUTED)
	for place in _world.places:
		if not place.is_found:
			continue
		var shade: Color = place.color
		if place.is_spent:
			shade = _SPENT
		_draw_dot(_get_held_offset(place.global_position), 4.0, shade)


func _draw_chests() -> void:
	for node in get_tree().get_nodes_in_group(Chest.GROUP):
		var chest: Chest = node as Chest
		if _is_near(chest.global_position):
			_draw_diamond(_map.get_offset_of(chest.global_position), 4.0, UiKit.GOLD)


## A party with bodies is drawn by HudMapGround, one dot for each of them.
func _draw_parties() -> void:
	for party in _parties.parties:
		var offset: Vector2 = _map.get_offset_of(party.place)
		if not party.has_bodies() and offset.length() < HudMap.RADIUS - _RIM_GAP:
			_draw_diamond(offset, 4.0 + party.get_living_count(), UiKit.DANGER)


## The goal is always on the map. It beats once the way is open.
func _draw_way_down() -> void:
	var at: Vector2 = _get_held_offset(_way_down.global_position, _WAY_DOWN_GAP)
	var reach: float = 6.5
	if _run.is_exit_open():
		reach += 2.0 * absf(sin(Time.get_ticks_msec() * 0.004))
	var below: Vector2 = Vector2(0.0, reach)
	var across: Vector2 = Vector2(reach, -reach * 0.7)
	var shape: PackedVector2Array = PackedVector2Array([at + below, at + across, at + Vector2(-across.x, across.y)])
	draw_circle(at, reach + 3.0, UiKit.INK)
	draw_colored_polygon(shape, UiKit.GOLD)


func _draw_dot(at: Vector2, radius: float, color: Color) -> void:
	draw_circle(at, radius + 2.0, UiKit.INK)
	draw_circle(at, radius, color)


func _draw_diamond(at: Vector2, reach: float, color: Color) -> void:
	draw_colored_polygon(UiKit.diamond(at, reach + 2.5), UiKit.INK)
	draw_colored_polygon(UiKit.diamond(at, reach), color)


func _is_near(place: Vector3) -> bool:
	return _map.get_offset_of(place).length() < _NEAR / HudMap.RANGE * HudMap.RADIUS


## The offset of a place, held inside the rim.
func _get_held_offset(place: Vector3, gap: float = _RIM_GAP) -> Vector2:
	return _map.get_offset_of(place).limit_length(HudMap.RADIUS - gap)


func _get_arrow(reach: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(0.0, -reach), Vector2(reach * 0.72, reach * 0.8), Vector2(0.0, reach * 0.35), Vector2(-reach * 0.72, reach * 0.8)])
