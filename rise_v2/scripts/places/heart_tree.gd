class_name HeartTree
extends WorldPlace
## The oldest tree of the forest. It sleeps until the ghost in the crypt is
## beaten. Awake, it gives the player a seventh move slot.

## The grave whose ghost wakes it.
@export var wakes_with: MasterGrave

var is_awake: bool = false

var _heart: MeshInstance3D
var _light: OmniLight3D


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
	var size: Vector3 = Vector3(5.0, 2.1, 5.0)
	add_part(TreeShapes.make_trunk(), Vector3.ZERO, ForestLook.get_bark()).scale = size
	var crown: MeshInstance3D = add_part(TreeShapes.make_crown(), Vector3.UP * 6.0, ForestLook.get_leaves())
	crown.scale = Vector3(3.2, 1.9, 3.2)
	for n in 6:
		var angle: float = TAU * n / 6.0
		var root: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		add_part(TreeShapes.make_trunk(), root * 1.6 + Vector3.UP * 0.7, ForestLook.get_bark(), Vector3(1.75, -angle + PI * 0.5, 0.0)).scale = Vector3(1.3, 0.3, 1.3)
	var heart: SphereMesh = SphereMesh.new()
	heart.radius = 0.55
	heart.height = 1.3
	_heart = add_part(heart, Vector3(0.0, 2.0, 1.95), ForestLook.make_glow(color, 2.5))
	_heart.visible = false
	_light = add_light(2.4, 14.0, 0.0)
	beam.set_strength(0.0)
	if wakes_with != null:
		wakes_with.spent.connect(_wake)


func _wake() -> void:
	is_awake = true
	is_found = true
	_heart.visible = true
	_light.light_energy = 3.0
	beam.set_strength(1.0)
	GameEvents.announced.emit("THE HEART TREE WAKES")
	Sfx.play(&"boss_roar", -6.0)
