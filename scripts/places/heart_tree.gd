class_name HeartTree
extends WorldPlace
## The oldest tree of the forest, pale and broad, with coral leaves. It
## sleeps until the ghost in the crypt is beaten. Awake, it gives the player
## a seventh move slot.

const _WOOD: Color = Color(0.676, 0.630, 0.573)
const _DEEP_LEAVES: Color = Color(0.516, 0.248, 0.198)
const _LEAVES: Color = Color(0.750, 0.554, 0.384)
## How much the leaves shine.
const _ASLEEP: float = 0.0
const _AWAKE: float = 0.45

## The grave whose ghost wakes it.
@export var wakes_with: MasterGrave

var is_awake: bool = false

var _heart: MeshInstance3D
var _light: OmniLight3D
var _leaves: ShaderMaterial


func _on_near(_delta: float) -> void:
	if not is_awake:
		map.show_hint("HEART TREE  ·  It sleeps. A soul is locked in the crypt.")
		return
	spend()
	player.rewards.open_slot()


func _process(_delta: float) -> void:
	if is_awake and not is_spent:
		_heart.scale = Vector3.ONE * (1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.005))


func _build() -> void:
	near_radius = 4.5
	add_part(PlaceShapes.make_broad_tree(), Vector3.ZERO, ForestLook.get_flat(_WOOD, ForestLook.WOOD))
	_leaves = ForestLook.make_blossom(_DEEP_LEAVES, _LEAVES, _ASLEEP)
	var crown: LeafShapes = LeafShapes.new(8.0, 14.5)
	for tip in PlaceShapes.get_branch_tips():
		var size: float = 0.85 + 0.3 * absf(sin(tip.x * 3.0))
		crown.add_clump(tip + Vector3.UP * 0.5, Vector3(3.0, 1.35, 3.0) * size, 150, 0.62)
	add_part(crown.make(), Vector3.ZERO, _leaves)
	var heart: SphereMesh = SphereMesh.new()
	heart.radius = 0.55
	heart.height = 1.3
	_heart = add_part(heart, Vector3(0.1, 2.4, 1.35), ForestLook.make_glow(color, 2.5))
	_heart.visible = false
	_light = add_light(2.4, 14.0, 0.0)
	beam.set_strength(0.0)
	if wakes_with != null:
		wakes_with.spent.connect(_wake)


func _wake() -> void:
	is_awake = true
	is_found = true
	_heart.visible = true
	_leaves.set_shader_parameter("shine", _AWAKE)
	_light.light_energy = 3.0
	beam.set_strength(1.0)
	GameEvents.announced.emit("THE HEART TREE WAKES")
	Sfx.play(&"boss_roar", -6.0)
