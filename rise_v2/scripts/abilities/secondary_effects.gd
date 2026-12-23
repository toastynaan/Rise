class_name SecondaryEffects
extends Node
## Side effects of the player's kills on swarm enemies.
##
## Add as a child of Player, named "Effects". It expects siblings named
## "Traits", "Stats" and "Impacts".
##
## These are the systemic rules that let builds combine:
##   bleeding_edge  a sliced enemy sprays, hurting enemies behind it
##   living_shot   a body launched by a blunt kill hurts what it lands on
##   aftershock     the same. Holding both makes the landings bigger and
##                  stronger.
##
## A kill caused by one of these effects never causes another.

## A blunt kill slower than this just drops the body, with no impact.
const _MIN_LAUNCH_SPEED: float = 6.0

@export var spray_damage: float = 2.5
@export var spray_radius: float = 1.7
@export var impact_damage: float = 14.0
@export var impact_radius: float = 1.8
## How much bigger and stronger impacts are with both impact traits.
@export var double_scale: float = 1.7

@onready var _traits: PlayerTraits = $"../Traits"
@onready var _stats: PlayerStats = $"../Stats"
@onready var _impacts: BodyImpacts = $"../Impacts"


func _ready() -> void:
	_connect_to_horde.call_deferred()


func _connect_to_horde() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		horde.agent_killed.connect(_on_agent_killed)


func _on_agent_killed(death: DeathInfo) -> void:
	if death.is_secondary or death.thrown:
		return
	if death.kind == HitInfo.Kind.CUT:
		if _traits.has(&"bleeding_edge"):
			_spray(death)
	elif _traits.has(&"living_shot") or _traits.has(&"aftershock"):
		_book_landing(death)


func _spray(death: DeathInfo) -> void:
	var flat: Vector3 = Vector3(death.velocity.x, 0.0, death.velocity.z)
	if flat.length_squared() < 0.0001:
		return
	var hit: HitInfo = HitInfo.new()
	hit.damage = spray_damage * _stats.get_damage_multiplier()
	hit.force = 2.0
	hit.is_secondary = true
	hit.source = &"bleeding_edge"
	var center: Vector3 = death.position + flat.normalized() * spray_radius * 0.8
	Hits.circle(self, center, spray_radius * _stats.get_area_multiplier(), hit)
	var gore: DeathDirector = DeathDirector.find(self)
	if gore != null:
		gore.bursts.fire(death.position + Vector3.UP * 1.1, flat, death.body_scale * 1.5)
		gore.splats.add(center, randf_range(1.0, 1.6))


func _book_landing(death: DeathInfo) -> void:
	var flat: Vector3 = Vector3(death.velocity.x, 0.0, death.velocity.z)
	if flat.length() < _MIN_LAUNCH_SPEED:
		return
	var scale: float = 1.0
	if _traits.has(&"aftershock") and _traits.has(&"living_shot"):
		scale = double_scale
	var flight_time: float = maxf(2.0 * death.velocity.y / GibSim.GRAVITY, 0.2)
	var hit: HitInfo = HitInfo.new()
	hit.damage = impact_damage * scale * death.body_scale * _stats.get_damage_multiplier()
	hit.force = 5.0 * scale * death.body_scale
	hit.source = &"launched_bodies"
	var radius: float = impact_radius * scale * _stats.get_area_multiplier()
	_impacts.schedule(death.position + flat * flight_time, flight_time, hit, radius)
