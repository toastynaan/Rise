class_name Constellation
extends Node3D
## A figure of stars on the ground, joined by lines of light. Break every star
## in time, and the figure goes up: a blow of light clears the ground around
## it and leaves experience. Running through it in one line is the game.
##
## Its origin is the middle. Give it `stars` in the order in which they are
## joined, as places in the world.

const _SECONDS: float = 9.0
const _REACH: float = 13.0
const _SHARE: float = 0.7
const _FIND: int = 45

var stars: Array[Vector2] = []
var color: Color = AstralLook.CYAN

var _field: SmashField
var _lines: Array[MeshInstance3D] = []
var _left: float = 0.0
var _count: int = 0
var _is_done: bool = false
var _map: WorldMap


## Call after it is in the world.
func build(world: WorldFloor) -> void:
	_field = AstralProps.add_lamps(world, stars, color)
	_field.broke.connect(_on_broke)
	_map = WorldMap.find(world)
	for n in stars.size() - 1:
		_add_line(world.on_ground(stars[n]), world.on_ground(stars[n + 1]))


func _physics_process(delta: float) -> void:
	if _is_done or _count == 0 or _left <= 0.0:
		return
	_left -= delta
	if _map != null:
		_map.show_hint("CONSTELLATION  ·  %d of %d stars" % [_count, stars.size()], _left / _SECONDS)


func _on_broke(place: Vector3) -> void:
	if _is_done:
		return
	if _count > 0 and _left <= 0.0:
		_give_up()
		return
	if _count == 0:
		_left = _SECONDS
	_count += 1
	for line in _lines:
		if (line.get_meta(&"from") as Vector3).distance_to(place) < 0.5 or (line.get_meta(&"to") as Vector3).distance_to(place) < 0.5:
			line.material_override = AstralLook.get_glow(AstralLook.GOLD, 1.7)
	if _count >= stars.size():
		_rise()


## Too slow: what is left of it is only stars.
func _give_up() -> void:
	_is_done = true
	for line in _lines:
		line.hide()


func _rise() -> void:
	_is_done = true
	var place: Vector3 = global_position
	Crush.line(self, place, place, _REACH, _SHARE, &"constellation", {}, 15.0)
	Destruction.blast(get_tree(), place + Vector3.UP, _REACH * 0.7, 15.0)
	for n in 3:
		BlastRing.spawn(Level.of(self), place, _REACH * (0.5 + 0.25 * n), color)
	GameEvents.announced.emit("THE CONSTELLATION RISES")
	GameEvents.camera_shake_requested.emit(0.4)
	Sfx.play(&"level_up")
	var orbs: XpOrbs = get_tree().get_first_node_in_group(XpOrbs.GROUP) as XpOrbs
	if orbs != null:
		orbs.add_burst(place, _FIND, 8)
	var tween: Tween = create_tween().set_parallel()
	for line in _lines:
		tween.tween_property(line, "position:y", line.position.y + 14.0, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.tween_property(line, "transparency", 1.0, 1.6)
	tween.chain().tween_callback(func() -> void: _lines.map(func(line: MeshInstance3D) -> void: line.hide()))


func _add_line(from: Vector3, to: Vector3) -> void:
	var beam: BoxMesh = BoxMesh.new()
	beam.size = Vector3(0.09, 0.03, from.distance_to(to) - 0.9)
	var line: MeshInstance3D = MeshInstance3D.new()
	line.mesh = beam
	line.material_override = AstralLook.get_glow(color, 1.1)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.set_meta(&"from", from)
	line.set_meta(&"to", to)
	add_child(line)
	line.global_position = (from + to) * 0.5 + Vector3.UP * 0.12
	line.basis = Basis.looking_at(to - from)
	_lines.append(line)
