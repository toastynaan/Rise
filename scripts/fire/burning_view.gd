class_name BurningView
extends Node3D
## The flames on burning bodies. Harder fires stand taller, and flames
## trail behind a body that runs.
##
## Made by BurnRules when the first enemy catches fire. Visual only. The
## charred skin is drawn by the mannequin shader. See HordeRenderer.

const _CAPACITY: int = 320
## Bodies closer to the camera than this get a second flame, in meters.
const _NEAR: float = 13.0
const _FAR: float = 45.0
const _GROW_TIME: float = 0.35

var horde: HordeSim

var _cards: FlameCards


func _ready() -> void:
	_cards = FlameCards.make_fire(_CAPACITY)
	add_child(_cards)


func _process(delta: float) -> void:
	_cards.clear()
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null and horde.status.burn != null:
		_add_swarm(camera, delta)
		for enemy in BurnRules.get_burning_bosses(self):
			_add_boss(enemy)
	_cards.show_cards()


func _add_swarm(camera: Camera3D, delta: float) -> void:
	var burn: BurnRules = horde.status.burn
	var agents: HordeAgents = horde.agents
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var eye: Vector3 = camera.global_position
	var side: Vector3 = camera.global_basis.x
	for i in burn.burning:
		if i >= agents.count or agents.healths[i] <= 0.0:
			continue
		var place: Vector3 = agents.previous_positions[i].lerp(agents.positions[i], fraction)
		var distance: float = eye.distance_to(place)
		if distance > _FAR:
			continue
		var size: float = horde.enemy_types[agents.type_ids[i]].body_scale
		var power: float = agents.status_powers[i * Status.COUNT + Status.Kind.BURNING]
		var fade: float = clampf(agents.status_times[i * Status.COUNT + Status.Kind.BURNING] / 0.5, 0.0, 1.0)
		var grown: float = clampf(agents.burn_ages[i] / _GROW_TIME, 0.2, 1.0) * lerpf(0.5, 1.0, fade)
		var tall: float = size * (0.85 + minf(power * 0.03, 0.5) + burn.flare * 0.8) * grown
		var step: Vector3 = agents.positions[i] - agents.previous_positions[i]
		var lean: float = clampf(-step.dot(side) * 6.0, -0.7, 0.7)
		var flame_seed: float = fmod(agents.serials[i] * 0.137, 1.0)
		var lift: float = 0.55 * size
		# A body on the floor burns low and wide.
		var lying: float = absf(sin(agents.tilts[i]))
		tall *= 1.0 - 0.35 * lying
		lift *= 1.0 - 0.8 * lying
		_cards.add(place + Vector3.UP * lift, size * (0.85 + 0.4 * lying), tall, flame_seed, (0.85 + burn.flare * 0.5) * fade, lean, 0.6)
		if distance < _NEAR:
			_cards.add(place + Vector3.UP * lift * 0.4 + side * 0.12 * size, size * 0.6, tall * 0.75, 1.0 - flame_seed, 0.75 * fade, lean)
		FireLights.offer(self, place, 0.4)


func _add_boss(enemy: BigEnemy) -> void:
	var place: Vector3 = enemy.get_global_transform_interpolated().origin
	var size: float = enemy.body_scale
	for n in 3:
		var angle: float = TAU * n / 3.0
		var offset: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * enemy.radius * 0.5
		_cards.add(place + offset + Vector3.UP * size * (0.3 + 0.3 * n), size, size * 1.4, 0.3 * n + 0.1, 0.9, 0.0, 0.5)
	FireLights.offer(self, place, 2.0)
