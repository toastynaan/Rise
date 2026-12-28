class_name SpikePlate
extends StreetTrap
## A plate with spikes under it. They shoot up through its slots and throw
## everyone who still stands there.

const _HEIGHT: float = 1.9
const _HARM: float = 16.0
const _SHARE: float = 0.75
const _FORCE: float = 10.0
const _HOLD: float = 0.55

var _spikes: MeshInstance3D


func _build() -> void:
	var blocks: MeshBlocks = MeshBlocks.new()
	var columns: int = roundi(plate.x / 0.75)
	var rows: int = roundi(plate.y / 0.9)
	for x in columns:
		for z in rows:
			var foot: Vector3 = Vector3((x + 0.5) * plate.x / columns - plate.x * 0.5 - 0.02, -_HEIGHT, (z + 0.5) * (plate.y - 0.6) / rows - (plate.y - 0.6) * 0.5)
			blocks.add_drum(foot, 0.17, 0.02, _HEIGHT * (0.86 + 0.14 * ((x + z) % 2)), 4)
	_spikes = MeshInstance3D.new()
	_spikes.mesh = blocks.make()
	_spikes.material_override = WorldLook.make_stone(Color(0.62, 0.60, 0.62))
	_spikes.position.y = -0.15
	_spikes.visible = false
	add_child(_spikes)


func _warn() -> void:
	_spikes.visible = true
	# The points already look out of the slots.
	create_tween().tween_property(_spikes, "position:y", 0.22, 0.1)
	Telegraph.line(Level.of(self), _get_start(), get_way(), plate.y, plate.x, WARNING_SECONDS)


func _strike() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_spikes, "position:y", _HEIGHT - 0.05, 0.05)
	tween.tween_interval(_HOLD)
	tween.tween_property(_spikes, "position:y", -0.15, 0.35)
	tween.tween_callback(_spikes.hide)
	Sfx.play(&"slash")
	GameEvents.camera_shake_requested.emit(0.12)
	hit_strip(_get_start(), get_way(), plate.y, plate.x * 0.5, _SHARE, _HARM, _FORCE)


func _get_start() -> Vector3:
	return global_position - get_way() * plate.y * 0.5
