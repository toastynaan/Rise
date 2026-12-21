class_name BigEnemy
extends CharacterBody3D
## The body of an enemy that is a real scene node: an adventurer mini-boss
## or the floor guardian. Swarm enemies do not use this.
##
## Attach to a CharacterBody3D with children:
##
##   (root)                    <- this script. In group "big_enemies".
##   ├── CollisionShape3D
##   ├── Body (MeshInstance3D) <- mannequin_display.gd
##   ├── Health (Node)         <- health_component.gd
##   └── AI (Node)             <- the enemy's brain, for example knight_ai.gd
##
## Player attacks reach it through Hits. It cannot be thrown, pulled,
## executed or sliced while alive.

signal died(enemy: BigEnemy)

const GROUP: String = "big_enemies"

@export var display_name: String = "Adventurer"
## How wide the enemy is for attacks, in meters.
@export var radius: float = 0.8
## Size of the body compared to a Crawler.
@export var body_scale: float = 1.6
@export var tint: Color = Color(0.45, 0.5, 0.62)
@export var xp_value: int = 150
@export var gravity: float = 28.0
## The gap the enemy leaves between its body and the player, in meters.
@export var personal_space: float = 1.2
## Closer than this the enemy walks straight at the player.
@export var direct_range: float = 9.0

@onready var health: HealthComponent = $Health
@onready var _body: MannequinDisplay = $Body


func _ready() -> void:
	add_to_group(GROUP)
	_body.tint = tint
	_body.scale = Vector3.ONE * body_scale
	_body.refresh_tint()
	health.died.connect(_on_died)


func is_alive() -> bool:
	return not health.is_dead()


func take_hit(hit: HitInfo, _direction: Vector3) -> void:
	if not is_alive():
		return
	var log: DamageLog = DamageLog.find(self)
	if log != null:
		log.record(hit.source, minf(hit.damage, health.get_current_health()))
	health.take_damage(hit.damage)
	_body.flash()


## Turns the body to face a flat direction.
func face(direction: Vector3) -> void:
	if direction.length_squared() > 0.0001:
		_body.rotation.y = atan2(-direction.x, -direction.z)


## The flat direction to walk in to reach the player. Straight at them
## when close, otherwise along the swarm's flow field, which knows the way
## around walls.
func get_path_direction(player_position: Vector3) -> Vector3:
	var direct: Vector3 = player_position - global_position
	direct.y = 0.0
	if direct.length() > direct_range:
		var horde: HordeSim = HordeSim.find(self)
		if horde != null:
			var flow: Vector3 = horde.get_flow_direction(global_position)
			if flow.length_squared() > 0.01:
				return flow.normalized()
	return direct.normalized()


## Walks toward the player at `speed` for one tick. Stops just short of
## them, so a huge body never stands on top of the player.
func walk_toward(player_position: Vector3, speed: float, delta: float) -> void:
	var direction: Vector3 = get_path_direction(player_position)
	if get_flat_distance_to(player_position) <= radius + personal_space:
		face(direction)
		hold(delta)
		return
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	face(direction)
	move(delta)


## Stands still for one tick.
func hold(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	move(delta)


func get_flat_distance_to(position: Vector3) -> float:
	var offset: Vector3 = position - global_position
	offset.y = 0.0
	return offset.length()


## Falls, moves by the current velocity and slides along walls.
func move(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	move_and_slide()


func _on_died() -> void:
	var gore: DeathDirector = DeathDirector.find(self)
	if gore != null:
		var death: DeathInfo = DeathInfo.new()
		death.position = global_position
		death.yaw = _body.rotation.y
		death.body_scale = body_scale
		death.tint = tint
		death.velocity = Vector3.UP * 3.0
		gore.show_big_death(death)
	var orbs: XpOrbs = get_tree().get_first_node_in_group(XpOrbs.GROUP) as XpOrbs
	if orbs != null:
		orbs.add_burst(global_position, xp_value, 12)
	died.emit(self)
	queue_free()
