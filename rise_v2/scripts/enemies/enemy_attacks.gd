class_name EnemyAttacks
extends RefCounted
## The one way an enemy's area attack deals damage. It hurts the player
## and the summon army alike, so no attack can forget one of them.
##
##   EnemyAttacks.hit_circle(self, center, radius, damage)
##
## The swarm's own touch damage does not come through here. See
## HordeSteering for the player and ArmyCombat for the summons.

## The player is out of an attack's reach when this far above or below it.
const HEIGHT_REACH: float = 2.0

## Multiplies every attack that comes through here. Set by RaidPacing
## from the floor's plan, so bosses and explosions hit harder on deeper
## floors.
static var damage_scale: float = 1.0


## Hurts the player and every summon in a circle. Returns true if the
## player was hit.
static func hit_circle(source: Node, center: Vector3, radius: float, damage: float, height_reach: float = HEIGHT_REACH) -> bool:
	damage *= damage_scale
	var army: ArmySim = ArmySim.find(source)
	if army != null:
		army.hurt_circle(center, radius, damage)
	var player: PlayerController = PlayerController.find(source)
	if player == null or not is_in_circle(player.global_position, center, radius, height_reach):
		return false
	player.health.take_damage(damage)
	return true


## Hurts the player and every summon within `half_width` of the line that
## runs `length` meters from `from` along `direction`.
static func hit_line(source: Node, from: Vector3, direction: Vector3, length: float, half_width: float, damage: float) -> bool:
	damage *= damage_scale
	var army: ArmySim = ArmySim.find(source)
	if army != null:
		army.hurt_matching(func(position: Vector3, radius: float) -> bool:
			return _is_on_line(position, from, direction, length, half_width + radius), damage)
	var player: PlayerController = PlayerController.find(source)
	if player == null or absf(player.global_position.y - from.y) >= HEIGHT_REACH:
		return false
	if not _is_on_line(player.global_position, from, direction, length, half_width):
		return false
	player.health.take_damage(damage)
	return true


## Hurts every summon standing between two distances from `center`. A
## spreading ring calls this each tick with the band it just crossed.
static func hurt_army_ring(source: Node, center: Vector3, inner: float, outer: float, damage: float) -> void:
	var army: ArmySim = ArmySim.find(source)
	if army == null:
		return
	army.hurt_matching(func(position: Vector3, _radius: float) -> bool:
		var distance: float = Vector2(position.x - center.x, position.z - center.z).length()
		return distance > inner and distance <= outer, damage * damage_scale)


## True if `position` is inside a flat circle and close to its height.
static func is_in_circle(position: Vector3, center: Vector3, radius: float, height_reach: float = HEIGHT_REACH) -> bool:
	var offset: Vector3 = position - center
	return absf(offset.y) < height_reach and Vector2(offset.x, offset.z).length() <= radius


static func _is_on_line(position: Vector3, from: Vector3, direction: Vector3, length: float, half_width: float) -> bool:
	var offset: Vector3 = position - from
	offset.y = 0.0
	var along: float = offset.dot(direction)
	return along >= 0.0 and along <= length and absf(offset.cross(direction).y) <= half_width
