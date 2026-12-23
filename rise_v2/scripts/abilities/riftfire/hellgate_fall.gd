class_name HellgateFall
extends Node3D
## The Hellgate while it stands: a rift flat in the air, and a curtain of
## fire that pours out of it onto the floor. Both slide the way the player
## runs. Whoever the curtain passes burns, and it leaves the floor on fire.
##
##   gate.hit, gate.floor_hit, gate.width, gate.time_left
##   gate.open(self, place)       takes the place of a gate that stands

const GROUP: StringName = &"hellgate"
const _HEIGHT: float = 6.2
const _DEPTH: float = 0.85
const _OPEN_TIME: float = 0.35
const _POUR_TIME: float = 0.35
const _SHUT_TIME: float = 0.3
## The curtain goes faster than the player, so a few steps are enough.
const _LEAD: float = 1.35
const _FURTHEST: float = 10.0
const _BEAT: float = 0.45
const _PATCH_GAP: float = 1.3
const _PATCH_TIME: float = 1.8
const _SHEETS: int = 3
const _SHADER: Shader = preload("res://shaders/fire_fall.gdshader")

var hit: HitInfo
## What the burning floor behind it does.
var floor_hit: HitInfo
var width: float = 8.0
var time_left: float = 4.0

var _age: float = 0.0
var _start: Vector3
var _slide: Vector3 = Vector3.ZERO
var _last_patch: Vector3 = Vector3.INF
var _burned: CutOnce = CutOnce.new()
var _side: Vector3 = Vector3.RIGHT
var _mouth: MeshInstance3D
var _sheets: Array[MeshInstance3D] = []
var _horde: HordeSim
var _player: PlayerController


static func find(node: Node) -> HellgateFall:
	return node.get_tree().get_first_node_in_group(GROUP) as HellgateFall


func open(source: Node, place: Vector3) -> void:
	for node in source.get_tree().get_nodes_in_group(GROUP):
		node.remove_from_group(GROUP)
		(node as HellgateFall).time_left = minf((node as HellgateFall).time_left, 0.0)
	add_to_group(GROUP)
	Level.of(source).add_child(self)
	_start = place
	global_position = place
	# Broad side to the player, so that a sweep covers ground.
	var way: Vector3 = RiftSpots.flat(place - _player.global_position)
	if way.length_squared() > 0.1:
		_side = way.normalized().cross(Vector3.UP)
	_build()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	_player = PlayerController.find(self)
	_burned.again_after = _BEAT


## Where the curtain meets the floor.
func get_foot() -> Vector3:
	return global_position


func _physics_process(delta: float) -> void:
	_age += delta
	time_left -= delta
	if time_left <= -_SHUT_TIME:
		queue_free()
		return
	_follow(delta)
	if time_left <= 0.0 or _age < _OPEN_TIME + _POUR_TIME * 0.6:
		return
	var half: Vector3 = _side * width * 0.46
	_burned.strip(self, global_position - half, global_position + half, _DEPTH, hit, Vector3.ZERO)
	if not _last_patch.is_finite() or _last_patch.distance_to(global_position) >= _PATCH_GAP:
		_last_patch = global_position
		for n in 3:
			FirePatches.light(self, global_position + half * 0.72 * (n - 1), 1.15, _PATCH_TIME, floor_hit)


## Runs the way the player runs, as far as the floor goes.
func _follow(delta: float) -> void:
	var step: Vector3 = RiftSpots.flat(_player.velocity) * _LEAD * delta
	_slide = (_slide + step).limit_length(_FURTHEST)
	var goal: Vector3 = _start + _slide
	if _horde.nav.is_walkable_at(goal):
		global_position = global_position.lerp(RiftSpots.on_floor(_horde, goal), minf(delta * 9.0, 1.0))
	else:
		_slide -= step


func _process(_delta: float) -> void:
	if _mouth == null:
		return
	var opened: float = clampf(_age / _OPEN_TIME, 0.0, 1.0) * clampf(1.0 + time_left / _SHUT_TIME, 0.0, 1.0)
	VoidLook.set_value(_mouth, &"open", opened)
	var room: float = ClearView.get_room(self, global_position + Vector3.UP * 2.0, 1.2, 4.0)
	var strength: float = clampf(1.0 + time_left / _SHUT_TIME, 0.0, 1.0) * lerpf(0.25, 1.0, room)
	var poured: float = clampf((_age - _OPEN_TIME * 0.7) / _POUR_TIME, 0.0, 1.0)
	for sheet in _sheets:
		VoidLook.set_value(sheet, &"opacity", strength)
		VoidLook.set_value(sheet, &"reach", poured * 1.05)
	if poured >= 1.0:
		for n in 3:
			FireLights.offer(self, global_position + _side * width * 0.33 * (n - 1) + Vector3.UP, 1.4 * strength)


func _build() -> void:
	_mouth = VoidLook.make_mouth(true)
	VoidLook.set_value(_mouth, &"darkness", 0.9)
	VoidLook.set_value(_mouth, &"rim_color", Color(1.0, 0.34, 0.12))
	VoidLook.set_value(_mouth, &"core_color", Color(1.0, 0.8, 0.5))
	add_child(_mouth)
	var forward: Vector3 = _side.cross(Vector3.UP)
	_mouth.basis = Basis(_side * width * 0.6, forward * width * 0.34, Vector3.UP)
	_mouth.position = Vector3.UP * _HEIGHT
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	for n in _SHEETS:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = _SHADER
		material.set_shader_parameter("size", Vector2(width, _HEIGHT))
		material.set_shader_parameter("seed", n * 3.7 + randf())
		material.set_shader_parameter("reach", 0.0)
		var sheet: MeshInstance3D = FireLook.make_visual(quad, material)
		add_child(sheet)
		sheet.basis = Basis(_side * width * (1.0 - 0.06 * n), Vector3.UP * _HEIGHT, -forward).rotated(Vector3.UP, (n - 1) * 0.09)
		sheet.position = Vector3.UP * _HEIGHT * 0.5 + forward * (n - 1) * 0.45
		_sheets.append(sheet)
