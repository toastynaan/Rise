class_name GatewayRing
extends Node3D
## The ancient gateway over the way down: a broken ring of pale stone, full of
## violet and white stars. It is the only cold light of the Ember Realm, so the
## player knows from anywhere where to go. It never breaks. The next floor
## begins on its other side.
##
## Stands on its origin and faces south. When the guardian dies the whirl
## quickens and a pillar of its light falls on the seal.

const _RADIUS: float = 19.0
const _MIDDLE: float = 19.5
const _STONES: int = 22
## Stones that have come loose hang a little way off.
const _LOOSE: Dictionary = {3: 3.2, 4: 5.6, 8: 2.2}
const _THICK: float = 4.4
const _DEEP: float = 4.6
const _OPEN_SECONDS: float = 3.0

## Where the light falls once the way is open.
@export var way_down: Vector3 = Vector3.ZERO

var _stars: ShaderMaterial = ShaderMaterial.new()
var _light: OmniLight3D


func _ready() -> void:
	_build_ring()
	_build_stars()
	_connect.call_deferred()


func _connect() -> void:
	var guardian: BigEnemy = get_tree().get_first_node_in_group(RunDirector.GUARDIAN_GROUP) as BigEnemy
	if guardian != null:
		guardian.died.connect(_on_guardian_died)


func _on_guardian_died(_enemy: BigEnemy) -> void:
	var tween: Tween = create_tween().set_parallel()
	tween.tween_method(func(share: float) -> void: _stars.set_shader_parameter("open", share), 0.0, 1.0, _OPEN_SECONDS)
	tween.tween_property(_light, "light_energy", 5.0, _OPEN_SECONDS)
	var beam: LightBeam = LightBeam.make(EmberLook.COLD)
	add_child(beam)
	beam.global_position = way_down + Vector3.UP * beam.position.y
	beam.scale = Vector3(3.0, 1.0, 3.0)
	GameEvents.camera_shake_requested.emit(0.4)


func _build_ring() -> void:
	var stone: ShaderMaterial = ShaderMaterial.new()
	stone.shader = preload("res://shaders/landmark.gdshader")
	for value: Array in [["stone_color", Color(0.34, 0.30, 0.42)], ["dark_color", Color(0.150, 0.110, 0.205)], ["moss_color", Color(0.42, 0.38, 0.50)],
			["warm_color", Color(0.70, 0.64, 1.0)], ["mist_color", Color(0.40, 0.20, 0.34)], ["light_at", Vector3(0.0, _MIDDLE, 0.0)], ["sun_way", Vector3(-0.4, 0.6, 0.5)]]:
		stone.set_shader_parameter(value[0], value[1])
	var blocks: MeshBlocks = MeshBlocks.new()
	var runes: MeshBlocks = MeshBlocks.new()
	var step: float = TAU / _STONES
	for n in _STONES:
		var angle: float = step * (n + 0.5)
		var out: Vector3 = Vector3(cos(angle), sin(angle), 0.0)
		var thick: float = _THICK * (0.94 + 0.12 * sin(n * 4.1))
		var place: Vector3 = Vector3.UP * _MIDDLE + out * (_RADIUS + 0.5 * sin(n * 2.7) + float(_LOOSE.get(n, 0.0)))
		var turn: Basis = Basis(Vector3.BACK, angle + 0.10 * float(_LOOSE.get(n, 0.0)))
		blocks.add_box(place, Vector3(thick, _RADIUS * step * 0.95, _DEEP * (0.9 + 0.14 * cos(n * 1.9))), turn)
		if n % 2 == 1 and not _LOOSE.has(n):
			# Teeth on the outer side, like the rays of a star.
			blocks.add_box(place + out * thick * 0.72, Vector3(1.9, 1.5, _DEEP * 0.6), turn)
		_carve(runes, n, place, turn)
	for side: float in [-1.0, 1.0]:
		blocks.add_drum(Vector3(side * 11.5, -1.5, 0.0), 6.6, 4.8, 6.4, 6)
		blocks.add_drum(Vector3(side * 17.5, -1.5, 1.0), 3.6, 2.4, 4.0, 6)
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = blocks.make()
	ring.material_override = stone
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var shine: ShaderMaterial = ShaderMaterial.new()
	shine.shader = preload("res://shaders/landmark_light.gdshader")
	shine.set_shader_parameter("warm_color", EmberLook.COLD)
	shine.set_shader_parameter("energy", 1.3)
	var signs: MeshInstance3D = MeshInstance3D.new()
	signs.mesh = runes.make()
	signs.material_override = shine
	signs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(signs)


## A sign on a stone, seen from both sides: arrows that point into the ring, and
## bars like the marks of a clock between them.
func _carve(runes: MeshBlocks, n: int, place: Vector3, turn: Basis) -> void:
	var deep: float = _DEEP * 1.10
	if n % 3 == 0:
		for side: float in [-1.0, 1.0]:
			runes.add_box(place + turn * Vector3(0.0, side * 0.52, 0.0), Vector3(1.7, 0.30, deep), turn * Basis(Vector3.BACK, side * 0.62))
		return
	for bar in 1 + n % 3:
		runes.add_box(place + turn * Vector3(0.7 * (bar - 0.5 * (n % 3)), 0.0, 0.0), Vector3(0.28, 1.9 - 0.5 * bar, deep), turn)


func _build_stars() -> void:
	_stars.shader = preload("res://shaders/ember_gateway.gdshader")
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2.ONE * (_RADIUS - _THICK * 0.42) * 2.0
	var disc: MeshInstance3D = MeshInstance3D.new()
	disc.mesh = sheet
	disc.material_override = _stars
	disc.position.y = _MIDDLE
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	_light = OmniLight3D.new()
	_light.light_color = EmberLook.COLD
	_light.light_energy = 3.2
	_light.omni_range = 46.0
	_light.omni_attenuation = 0.8
	_light.position = Vector3(0.0, 13.0, 6.0)
	add_child(_light)
