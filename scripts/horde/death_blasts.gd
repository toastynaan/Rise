extends Node
## Makes some enemies explode a moment after they die, and leaves behind what
## their type says: shards, fire, a pool of lava, a hole that pulls.
##
## Add as a child of Horde, named "DeathBlasts".
##
## Only enemy types with a `death_blast_radius` above 0 explode. The blast is a
## HazardCircle, so it is marked on the ground first and hurts everything: the
## player, summons and other enemies.

## Seconds between the death and the blast.
@export var delay: float = 1.0
## Damage to other enemies, as a multiple of the damage to the player.
@export var enemy_damage_scale: float = 4.0

const _POOL_TIME: float = 6.0
const _SHARDS: int = 6
const _SHARD_TIME: float = 0.55
const _STAR_COLOR: Color = Color("9fd8ff")


func _ready() -> void:
	(get_parent() as HordeSim).agent_killed.connect(_on_agent_killed)


func _on_agent_killed(death: DeathInfo) -> void:
	var type: EnemyType = death.type
	if type == null or type.death_blast_radius <= 0.0:
		return
	var level: Node = Level.of(self)
	var hazard: HazardCircle = HazardCircle.spawn(level, death.position, type.death_blast_radius, delay, type.death_blast_damage)
	hazard.enemy_damage = type.death_blast_damage * enemy_damage_scale
	hazard.on_burst = _leave.bind(type)
	if type.remains == EnemyType.Remains.STAR:
		StarPull.spawn(level, death.position, type.death_blast_radius * 2.2, delay, _STAR_COLOR)


func _leave(place: Vector3, type: EnemyType) -> void:
	var level: Node = Level.of(self)
	if type.blast_force > 0.0:
		Destruction.blast(get_tree(), place + Vector3.UP, type.death_blast_radius, type.blast_force)
	match type.remains:
		EnemyType.Remains.SHARDS:
			GroundSpikes.spawn(level, place, type.death_blast_radius * 0.8, type.trick_look, 1.2)
			_throw_shards(level, place, type)
		EnemyType.Remains.FIRE:
			GroundSpikes.spawn(level, place, type.death_blast_radius * 0.8, &"fire", 0.3)
		EnemyType.Remains.LAVA:
			HazardPool.spawn(level, place, type.death_blast_radius * 0.85, _POOL_TIME, type.death_blast_damage * 0.3)
		EnemyType.Remains.STAR:
			GroundSpikes.spawn(level, place, type.death_blast_radius * 0.7, &"star", 0.2)


## Pieces fly out of the blast and land in a ring around it.
func _throw_shards(level: Node, place: Vector3, type: EnemyType) -> void:
	var nav: NavGrid = (get_parent() as HordeSim).nav
	for n in _SHARDS:
		var spot: Vector3 = place + Vector3.RIGHT.rotated(Vector3.UP, TAU * n / _SHARDS + randf() * 0.5) * type.death_blast_radius * randf_range(1.3, 1.9)
		if not nav.is_walkable_at(spot):
			continue
		spot.y = nav.height_at(spot)
		EnemyLob.throw(level, place + Vector3.UP, spot, _SHARD_TIME, type.trick_look, 0.2)
		var shard: HazardCircle = HazardCircle.spawn(level, spot, 1.2, _SHARD_TIME, type.death_blast_damage * 0.4)
		shard.on_burst = func(at: Vector3) -> void:
			GroundSpikes.spawn(level, at, 0.9, type.trick_look, 0.8)
