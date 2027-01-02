class_name Crash
extends Node3D
## The moment in which a Collision meets: two rings that face each other, a cracked
## floor and dust. The bodies hurt themselves as they land. Visual only.
##
## Made in code by collision.gd. Set the values below, then add it where they meet.

const _BIG: float = 2.0

## Seconds until they are there.
var wait: float = 0.4
## The way they come from.
var way: Vector3 = Vector3.RIGHT
var size: float = 1.0


func _physics_process(delta: float) -> void:
	wait -= delta
	if wait <= 0.0:
		show_at(self, global_position, way, size)
		queue_free()


static func show_at(source: Node, place: Vector3, from: Vector3, wide: float) -> void:
	if from.length_squared() < 0.01:
		from = Vector3.RIGHT
	from = from.normalized()
	var chest: Vector3 = place + Vector3.UP
	AirRings.open(source, chest + from * 0.35, from, wide * 0.3, wide * 1.5, 0.32)
	AirRings.open(source, chest - from * 0.35, from, wide * 0.3, wide * 1.5, 0.32)
	AirRings.open(source, place + Vector3.UP * 0.25, Vector3.UP, wide * 0.3, wide * 1.5, 0.36, 0.8)
	GroundMarks.crack(source, place, wide * 0.8, Schools.School.FORCE)
	DustClouds.puff(source, place + Vector3.UP * 0.3, minf(wide * 0.7, 1.6))
	if wide >= _BIG:
		GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"impact", -5.0)
