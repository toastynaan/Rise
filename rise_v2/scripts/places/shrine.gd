class_name Shrine
extends WorldPlace
## A ring of stones around a flame. Hold the ring while the swarm comes for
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
	for n in _STONES:
		var angle: float = TAU * n / _STONES
		var place: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * near_radius
		add_stone(Vector3(0.8, 1.7 + 0.5 * absf(sin(n * 2.1)), 0.5), place + Vector3.UP * 0.8, Vector3(0.08 * sin(n), -angle, 0.1 * cos(n * 3.0)))
	add_stone(Vector3(1.4, 0.8, 1.4), Vector3.UP * 0.35)
	var flame: SphereMesh = SphereMesh.new()
	flame.radius = 0.4
	flame.height = 1.3
	_flame = add_part(flame, Vector3.UP * 1.4, ForestLook.make_glow(color, 3.0))
	_flame.scale = Vector3.ONE * 0.5
	add_light(2.2, 11.0)
