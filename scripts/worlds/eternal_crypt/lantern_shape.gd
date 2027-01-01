class_name LanternShape
extends Node3D
## What a soul lantern looks like: a dark needle of stone that opens into a
## cage with a green flame, chains of light, and a low light around it.
##
## Made by SoulLantern as its child.

const _FLAME_AT: float = 3.75
const _LIGHT_ENERGY: float = 3.2

var _flame: MeshInstance3D
var _light: OmniLight3D
var _parts: Array[MeshInstance3D] = []


func _ready() -> void:
	_add(CryptShapes.get_made("lantern foot", _build_foot), CryptLook.get_dark())
	_add(CryptShapes.get_made("lantern runes", _build_runes), CryptLook.get_soul())
	var fire: ArrayMesh = CryptShapes.get_made("lantern flame", func(blocks: TombBlocks) -> void:
		blocks.add_drum(Vector3(0.0, 0.0, 0.0), 0.08, 0.38, 0.35, 7)
		blocks.add_spike(Vector3(0.0, 0.35, 0.0), 0.38, 1.05, 7))
	_flame = _add(fire, CryptLook.get_soul_flame())
	_flame.position.y = _FLAME_AT - 0.45
	_light = OmniLight3D.new()
	_light.light_color = CryptLook.SOUL
	_light.light_energy = _LIGHT_ENERGY
	_light.omni_range = 13.0
	_light.position.y = _FLAME_AT
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 60.0
	_light.distance_fade_length = 15.0
	add_child(_light)


func get_flame_place() -> Vector3:
	return global_position + Vector3.UP * _FLAME_AT


## 1 is full of souls. The flame burns lower as they are used up.
func set_fullness(share: float) -> void:
	_flame.scale = Vector3.ONE * lerpf(0.3, 1.0, share)
	_light.light_energy = _LIGHT_ENERGY * lerpf(0.3, 1.0, share)


func burst() -> void:
	for part in _parts:
		part.hide()
	var tween: Tween = create_tween()
	_light.light_energy = _LIGHT_ENERGY * 1.6
	tween.tween_property(_light, "light_energy", 0.0, 0.9)
	tween.tween_callback(_light.queue_free)


func _add(mesh: Mesh, material: Material) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	add_child(part)
	_parts.append(part)
	return part


func _build_foot(blocks: TombBlocks) -> void:
	blocks.add_box(Vector3(0.0, 0.1, 0.0), Vector3(2.2, 0.6, 2.2))
	blocks.add_box(Vector3(0.0, 0.55, 0.0), Vector3(1.5, 0.5, 1.5))
	blocks.add_drum(Vector3(0.0, 0.7, 0.0), 0.62, 0.40, 2.2, 4)
	blocks.add_drum(Vector3(0.0, 2.9, 0.0), 0.40, 0.95, 0.35, 4)
	for n in 4:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 4.0) * 0.85
		blocks.add_curve([out + Vector3.UP * 3.2, out * 1.12 + Vector3.UP * 4.2, out * 0.35 + Vector3.UP * 5.1] as Array[Vector3], [0.11, 0.10, 0.07] as Array[float], 4)
	blocks.add_drum(Vector3(0.0, 4.95, 0.0), 0.42, 0.30, 0.25, 4)
	blocks.add_spike(Vector3(0.0, 5.2, 0.0), 0.30, 1.0)


func _build_runes(blocks: TombBlocks) -> void:
	for n in 4:
		var turn: Basis = Basis(Vector3.UP, TAU * (n + 0.5) / 4.0)
		for row in 3:
			blocks.add_box(turn * Vector3(0.0, 1.15 + row * 0.55, -0.40 + row * 0.04), Vector3(0.10, 0.34, 0.10), turn)
			blocks.add_box(turn * Vector3(0.09 * (row - 1), 1.18 + row * 0.55, -0.40 + row * 0.04), Vector3(0.22, 0.07, 0.10), turn)
