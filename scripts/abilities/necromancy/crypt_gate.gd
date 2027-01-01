class_name CryptGate
extends Node3D
## The Crypt Opens: a stone gate rises out of the floor beside the crowd.
## For six seconds the passing dead pour out and run straight through it,
## twelve in all. Then the gate sinks back.
##
## Made in code with CryptGate.spawn(). It frees itself when done.

signal closed

const _RISE_TIME: float = 0.55
const _OPEN_TIME: float = 6.0
const _DEAD: int = 12
const _DEAD_LIFE: float = 6.0
const _DISTANCE: float = 6.0
const _RUN: float = 13.0
const _HEIGHT: float = 3.8
const _STONE: Color = Color(0.27, 0.27, 0.31)
const _DARK_STONE: Color = Color(0.17, 0.17, 0.2)

var _army: ArmySim
var _source: StringName
var _way: Vector3
var _sent: int = 0
var _age: float = 0.0
var _is_sinking: bool = false
var _gate: Node3D
var _light: OmniLight3D


## The gate stands on the player's side of `target` and faces it.
static func spawn(army: ArmySim, target: Vector3, source: StringName) -> CryptGate:
	var gate: CryptGate = CryptGate.new()
	gate._army = army
	gate._source = source
	var way: Vector3 = target - army.player.global_position
	way.y = 0.0
	if way.length() < 0.5:
		way = army.player.get_facing_direction()
	way = way.normalized()
	# Beside the player, so it never stands between them and the camera.
	var place: Vector3 = target - way * _DISTANCE
	for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6, PI]:
		var spot: Vector3 = target - way.rotated(Vector3.UP, turn) * _DISTANCE
		if army.horde.nav.is_walkable_at(spot) and spot.distance_to(army.player.global_position) > 3.0:
			place = spot
			way = way.rotated(Vector3.UP, turn)
			break
	place.y = army.horde.nav.height_at(place)
	gate._way = way
	Level.of(army).add_child(gate)
	gate.global_position = place
	gate.rotation.y = atan2(-way.x, -way.z)
	return gate


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_gate = Node3D.new()
	_gate.position.y = -_HEIGHT
	add_child(_gate)
	var stones: MeshInstance3D = MeshInstance3D.new()
	stones.mesh = _make_gate()
	var stone: ShaderMaterial = ShaderMaterial.new()
	stone.shader = preload("res://shaders/bone_prop.gdshader")
	stone.set_shader_parameter("shine_strength", 0.0)
	stones.material_override = stone
	_gate.add_child(stones)
	var door: MeshInstance3D = MeshInstance3D.new()
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2(2.0, 2.7)
	door.mesh = sheet
	door.position.y = 1.35
	door.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var veil: ShaderMaterial = ShaderMaterial.new()
	veil.shader = preload("res://shaders/crypt_door.gdshader")
	door.material_override = veil
	_gate.add_child(door)
	_light = OmniLight3D.new()
	_light.light_color = SummonLooks.GLOW
	_light.light_energy = 0.7
	_light.omni_range = 7.0
	_light.position = Vector3(0.0, 1.5, -1.2)
	_gate.add_child(_light)
	create_tween().tween_property(_gate, "position:y", 0.0, _RISE_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_army.bones.dirt.call_deferred(global_position, 30, 6.0, 1.6)
	GameEvents.camera_shake_requested.emit(0.45)
	Sfx.play(&"breach", -10.0)


func _physics_process(delta: float) -> void:
	_age += delta
	if _is_sinking:
		return
	var open_for: float = _age - _RISE_TIME
	while _sent < _DEAD and open_for >= _OPEN_TIME * 0.9 * _sent / _DEAD:
		_send_one()
	if open_for >= _OPEN_TIME:
		_is_sinking = true
		closed.emit()
		_army.bones.dirt(global_position, 16, 4.0, 1.4)
		var tween: Tween = create_tween()
		tween.tween_property(_gate, "position:y", -_HEIGHT, _RISE_TIME).set_ease(Tween.EASE_IN)
		tween.tween_callback(queue_free)


## One of the dead runs out of the door. It does not climb.
func _send_one() -> void:
	_sent += 1
	var side: Vector3 = _way.cross(Vector3.UP) * randf_range(-0.6, 0.6)
	var summon: Summon = _army.raise_passing(global_position + _way * 0.6 + side, _DEAD_LIFE, _source)
	if summon == null:
		return
	summon.set_state(Summon.State.STANDING)
	summon.face(_way)
	summon.march_to = global_position + _way * _RUN + side * 5.0


static func _make_gate() -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	for side: float in [-1.0, 1.0]:
		for n in 4:
			pieces.box(Vector3(1.35 * side, 0.4 + 0.78 * n, 0.0), Vector3(0.72, 0.74, 0.85), _STONE * (0.85 + 0.12 * (n % 2)), Vector3(0.0, 0.05 * side * (n % 3), 0.0))
		pieces.box(Vector3(1.4 * side, 0.12, 0.0), Vector3(1.0, 0.26, 1.15), _DARK_STONE)
		pieces.glow = 1.0
		pieces.box(Vector3(1.35 * side, 1.7, -0.44), Vector3(0.07, 0.8, 0.03), SummonLooks.GLOW)
		pieces.glow = 0.0
	pieces.box(Vector3(0.0, 3.2, 0.0), Vector3(3.7, 0.5, 1.05), _STONE)
	pieces.box(Vector3(-0.75, 3.62, 0.0), Vector3(1.7, 0.34, 0.8), _DARK_STONE, Vector3(0.0, 0.0, 0.28))
	pieces.box(Vector3(0.75, 3.62, 0.0), Vector3(1.7, 0.34, 0.8), _DARK_STONE, Vector3(0.0, 0.0, -0.28))
	for n in 5:
		BoneShapes.add_skull(pieces, Vector3(-1.0 + 0.5 * n, 3.2, -0.56), 1.15)
	return pieces.commit()
