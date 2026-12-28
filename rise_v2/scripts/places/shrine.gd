class_name Shrine
extends WorldPlace
## A crown of tall stones around a flame. Hold the ring while the swarm comes for
## you, and it raises one of your stats for good.

const _HOLD_SECONDS: float = 12.0
## Leaving the ring loses progress this many times as fast.
const _LOSS_RATE: float = 1.5
const _WAVE_EVERY: float = 1.6
const _WAVE_SIZE: int = 5
const _STONES: int = 7

var _held: float = 0.0
var _wave_wait: float = 0.0
var _flame: MeshInstance3D


func _on_near(delta: float) -> void:
	_held += delta
	map.show_hint("SHRINE  ·  Hold the ring", _held / _HOLD_SECONDS)
	_flame.scale = Vector3.ONE * (0.5 + _held / _HOLD_SECONDS)
	_wave_wait -= delta
	if _wave_wait <= 0.0:
		_wave_wait = _WAVE_EVERY
		HordeSim.find(self).send_extra(_WAVE_SIZE)
	if _held >= _HOLD_SECONDS:
		spend()
		_flame.hide()
		player.rewards.offer_stat()


func _on_away(delta: float) -> void:
	_held = maxf(_held - delta * _LOSS_RATE, 0.0)


func _build() -> void:
	near_radius = 5.0
	add_part(PlaceShapes.make_crown(_STONES, near_radius + 0.6), Vector3.ZERO, ForestLook.get_rock())
	add_stone(Vector3(1.6, 0.9, 1.6), Vector3.UP * 0.35, Vector3(0.0, 0.5, 0.0))
	var flame: SphereMesh = SphereMesh.new()
	flame.radius = 0.55
	flame.height = 2.4
	flame.radial_segments = 6
	flame.rings = 3
	_flame = add_part(flame, Vector3.UP * 1.7, ForestLook.make_glow(color, 3.0))
	_flame.scale = Vector3.ONE * 0.5
	add_light(3.0, 15.0, 3.0)
