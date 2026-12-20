class_name Hurtbox
extends Area3D
## The part of a character that can be hit.
##
## Add as a child Area3D named "Hurtbox" with a CollisionShape3D. Put it on
## the "player_hurtbox" or "enemy_hurtbox" physics layer. Attacks look for
## hurtboxes on those layers, so the layer decides who can hit it.
##
## The shape here is the combat shape. It does not need to match the visual
## mesh or the movement collision.

signal hit_received(hit: HitInfo)

## The Health node that loses health when this hurtbox is hit.
@export var health: HealthComponent

## Set to false to make the character unhittable, for example after death.
var enabled: bool = true


func receive_hit(hit: HitInfo) -> void:
	if not enabled:
		return

	if health != null:
		health.take_damage(hit.damage)
	hit_received.emit(hit)
