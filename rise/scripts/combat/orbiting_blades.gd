class_name OrbitingBlades
extends Node3D
## Automatic weapon: magic blades that circle the player and damage enemies
## they touch. It needs no input.
##
## Scene: scenes/weapons/orbiting_blades.tscn
##
##   OrbitingBlades (Node3D)   <- this script. Sits at the player's feet.
##   └── Orbit (Node3D)        <- spins. Blades are created under it at start.
##
## Each blade is an instance of `blade_scene`, whose root is a MeleeHitbox.
## A blade hits an enemy once each time it passes through it. So more blades
## and a faster orbit both mean more hits.
##
## Automatic hits are light on purpose: low damage, a small push, and no
## stagger. The player's own attacks should stay the main event.

@export var blade_scene: PackedScene
## Changing this while the game runs rebuilds the blades, spaced evenly.
@export var blade_count: int = 1:
	set = set_blade_count
## Distance from the player to each blade, in meters.
@export var orbit_radius: float = 2.0
@export var orbit_height: float = 1.0
## How fast the blades circle, in degrees per second.
@export var orbit_speed_degrees: float = 220.0
@export var damage: float = 5.0
@export var knockback_speed: float = 1.0

## Scales the orbit speed. Short-lived effects change this and set it back
## to 1 afterwards. Upgrades change orbit_speed_degrees.
var speed_multiplier: float = 1.0

var _blades: Array[MeleeHitbox] = []
## For each blade, the hurtboxes it was touching on the last physics tick.
## A blade hits only the hurtboxes that are new this tick.
var _touching: Dictionary[MeleeHitbox, Array] = {}

@onready var _orbit: Node3D = $Orbit


func _ready() -> void:
	_rebuild_blades()


func _physics_process(delta: float) -> void:
	_orbit.rotate_y(deg_to_rad(orbit_speed_degrees) * speed_multiplier * delta)

	for blade: MeleeHitbox in _blades:
		var touching_now: Array[Hurtbox] = blade.find_targets()
		for hurtbox: Hurtbox in touching_now:
			if not _touching[blade].has(hurtbox):
				_hit(hurtbox, blade)
		_touching[blade] = touching_now


func set_blade_count(count: int) -> void:
	blade_count = count
	if is_node_ready():
		_rebuild_blades()


func _rebuild_blades() -> void:
	for blade: MeleeHitbox in _blades:
		blade.queue_free()
	_blades.clear()
	_touching.clear()

	for i in blade_count:
		var blade: MeleeHitbox = blade_scene.instantiate() as MeleeHitbox
		var angle: float = TAU * i / blade_count
		blade.position = Vector3(cos(angle) * orbit_radius, orbit_height, sin(angle) * orbit_radius)
		# Turn the blade so its long side follows the circle.
		blade.rotation.y = -angle
		blade.sight_origin = self
		_orbit.add_child(blade)
		_blades.append(blade)
		_touching[blade] = []


func _hit(hurtbox: Hurtbox, blade: MeleeHitbox) -> void:
	var direction: Vector3 = hurtbox.global_position - blade.global_position
	direction.y = 0.0

	var hit: HitInfo = HitInfo.new()
	# `owner` is the character this weapon is placed on: the Player.
	hit.source = owner as Node3D
	hit.damage = damage
	hit.direction = direction.normalized()
	hit.knockback_speed = knockback_speed
	hit.causes_stagger = false
	hurtbox.receive_hit(hit)
