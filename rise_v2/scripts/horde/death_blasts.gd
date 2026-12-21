extends Node
## Makes elite enemies explode a moment after they die.
##
## Add as a child of Horde, named "DeathBlasts".
##
## Only enemy types with a `death_blast_radius` above 0 explode (the
## Volatile). The blast is a HazardCircle, so it is marked on the ground
## first and hurts everything: the player, summons and other enemies.

## Seconds between the death and the blast.
@export var delay: float = 1.0
## Damage to other enemies, as a multiple of the damage to the player.
@export var enemy_damage_scale: float = 4.0


func _ready() -> void:
	(get_parent() as HordeSim).agent_killed.connect(_on_agent_killed)


func _on_agent_killed(death: DeathInfo) -> void:
	if death.type == null or death.type.death_blast_radius <= 0.0:
		return
	var hazard: HazardCircle = HazardCircle.spawn(Level.of(self), death.position, death.type.death_blast_radius, delay, death.type.death_blast_damage)
	hazard.enemy_damage = death.type.death_blast_damage * enemy_damage_scale
