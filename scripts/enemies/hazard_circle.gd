class_name HazardCircle
extends Node3D
## A marked circle on the ground that explodes after a delay.
##
## Made in code with HazardCircle.spawn(). Used by the Mage's spell and by
## Volatile elites. The red mark fills up, then the blast hurts the player
## and their summons if they are inside. It frees itself.
##
## Set `enemy_damage` above 0 to make the blast hurt enemies as well.

const _HEIGHT_REACH: float = 2.5

var radius: float = 3.0
var damage: float = 20.0
var enemy_damage: float = 0.0
## The boss who cast it, if any.
var striker: BigEnemy
## Called with the place when it goes off: spikes, fire, whatever is left.
var on_burst: Callable

var _time_left: float = 1.0
var _mark: Telegraph


static func spawn(level: Node, center: Vector3, blast_radius: float, delay: float, blast_damage: float) -> HazardCircle:
	var hazard: HazardCircle = HazardCircle.new()
	hazard.radius = blast_radius
	hazard.damage = blast_damage
	hazard._time_left = delay
	level.add_child(hazard)
	hazard.global_position = center
	hazard._mark = Telegraph.circle(level, center, blast_radius, delay)
	return hazard


func _physics_process(delta: float) -> void:
	_time_left -= delta * EnemyAttacks.tempo
	if _time_left > 0.0:
		return
	_explode()
	queue_free()


## It does not come after all, for example because its boss is dead.
func call_off() -> void:
	if is_instance_valid(_mark):
		_mark.queue_free()
	queue_free()


func _explode() -> void:
	EnemyAttacks.hit_circle(self, global_position, radius, damage, _HEIGHT_REACH)
	if enemy_damage > 0.0:
		var hit: HitInfo = HitInfo.new()
		hit.damage = enemy_damage
		hit.force = 10.0
		hit.lift = 0.5
		hit.is_secondary = true
		hit.source = &"volatile_blast"
		Hits.circle(self, global_position, radius, hit)
	BlastRing.spawn(Level.of(self), global_position, radius)
	if on_burst.is_valid():
		on_burst.call(global_position)
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"blast", -8.0)
