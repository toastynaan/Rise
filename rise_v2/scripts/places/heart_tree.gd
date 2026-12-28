class_name HeartTree
extends WorldPlace
## The oldest tree of the forest, pale and broad, with coral leaves. It sleeps until the ghost in the crypt is
## beaten. Awake, it gives the player a seventh move slot.

const _WOOD: Color = Color(0.62, 0.64, 0.66)
const _LEAVES: Color = Color(0.72, 0.31, 0.22)
## How much the leaves shine.
const _ASLEEP: float = 0.22
const _AWAKE: float = 0.9

## The grave whose ghost wakes it.
@export var wakes_with: MasterGrave

var is_awake: bool = false

var _heart: MeshInstance3D
var _light: OmniLight3D
var _leaves: StandardMaterial3D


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
	add_part(PlaceShapes.make_broad_tree(), Vector3.ZERO, ForestLook.get_flat(_WOOD))
	_leaves = ForestLook.make_glow(_LEAVES, _ASLEEP)
	for tip in PlaceShapes.get_branch_tips():
		var cloud: MeshInstance3D = add_part(RockShapes.get_lump(0.9), tip + Vector3.UP * 0.5, _leaves, Vector3(0.0, tip.x, 0.0))
		cloud.scale = Vector3(5.2, 1.9, 5.2) * (0.8 + 0.3 * absf(sin(tip.x * 3.0)))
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
	_leaves.emission_energy_multiplier = _AWAKE
	_light.light_energy = 3.0
	beam.set_strength(1.0)
	GameEvents.announced.emit("THE HEART TREE WAKES")
	Sfx.play(&"boss_roar", -6.0)
