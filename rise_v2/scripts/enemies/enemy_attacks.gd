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
## Multiplies the blow of a boss that carries a state. Smother lowers it.
static var state_damage_scale: float = 1.0
## How fast time passes for bosses and what they leave on the floor. 1 is
## normal. See The Space Between Blows.
static var tempo: float = 1.0
## True while attacks on the ground pass under the player. See Cloud Walk.
static var passes_under: bool = false
## What kind of blow is landing on the player right now. A mirror sends it back
## as what it was. TOUCH for the swarm and for charges. See AegisBlow.
enum Style { TOUCH, SHOT, CLEAVE, SLAM }
static var style: Style = Style.TOUCH
## An attack that ends this close to the player has missed them.
const _NEAR_MISS: float = 3.0


## Hurts the player and every summon in a circle. Returns true if the
## player was hit.
static func hit_circle(source: Node, center: Vector3, radius: float, damage: float, height_reach: float = HEIGHT_REACH) -> bool:
	damage *= damage_scale * _get_state_scale(source)
	var army: ArmySim = ArmySim.find(source)
	var stands: Vector3 = _get_place(source, center)
	# Misdirection's Wrong Turn: the blow goes into the rift before its owner.
	if WrongTurnRift.swallows(source, _get_striker(source), Style.CLEAVE if stands.distance_to(center) > 0.5 else Style.SLAM):
		return false
	if army != null and RiftCell.find_around(source, stands) == null:
		army.hurt_circle(center, radius, damage, _get_striker(source))
	var player: PlayerController = PlayerController.find(source)
	if player == null:
		return false
	if passes_under or not is_in_circle(player.global_position, center, radius, height_reach):
		if is_in_circle(player.global_position, center, radius + _NEAR_MISS, height_reach + _NEAR_MISS):
			_note_miss(source)
		return false
	# Void's Sealed Cell: no attack made inside it gets out.
	if RiftCell.blocks(source, stands, player.global_position):
		return false
	strike_player(source, player, damage, Style.CLEAVE if stands.distance_to(center) > 0.5 else Style.SLAM)
	return true


## Hurts the player and every summon within `half_width` of the line that
## runs `length` meters from `from` along `direction`.
static func hit_line(source: Node, from: Vector3, direction: Vector3, length: float, half_width: float, damage: float) -> bool:
	damage *= damage_scale * _get_state_scale(source)
	if WrongTurnRift.swallows(source, _get_striker(source), Style.SHOT):
		return false
	var army: ArmySim = ArmySim.find(source)
	if army != null:
		army.hurt_matching(func(position: Vector3, radius: float) -> bool:
			return _is_on_line(position, from, direction, length, half_width + radius), damage, _get_striker(source))
	var player: PlayerController = PlayerController.find(source)
	if player == null or absf(player.global_position.y - from.y) >= HEIGHT_REACH:
		return false
	if not _is_on_line(player.global_position, from, direction, length, half_width):
		if _is_on_line(player.global_position, from, direction, length, half_width + _NEAR_MISS):
			_note_miss(source)
		return false
	strike_player(source, player, damage, Style.SHOT)
	return true


## Hurts the player and every summon in a slice of a circle: a swing of a
## sword, a breath. `half_angle` is in radians to each side of `direction`.
static func hit_arc(source: Node, center: Vector3, direction: Vector3, radius: float, half_angle: float, damage: float, height_reach: float = HEIGHT_REACH) -> bool:
	damage *= damage_scale * _get_state_scale(source)
	if WrongTurnRift.swallows(source, _get_striker(source), Style.CLEAVE):
		return false
	var army: ArmySim = ArmySim.find(source)
	if army != null and RiftCell.find_around(source, center) == null:
		army.hurt_matching(func(position: Vector3, size: float) -> bool:
			return _is_in_arc(position, center, direction, radius + size, half_angle), damage, _get_striker(source))
	var player: PlayerController = PlayerController.find(source)
	if player == null or RiftCell.blocks(source, center, player.global_position):
		return false
	var place: Vector3 = player.global_position
	if absf(place.y - center.y) >= height_reach or not _is_in_arc(place, center, direction, radius, half_angle):
		if _is_in_arc(place, center, direction, radius + _NEAR_MISS, half_angle + 0.3):
			_note_miss(source)
		return false
	strike_player(source, player, damage, Style.CLEAVE)
	return true


## One blow that reaches the player. All bosses strike through here, so that a
## blow that misses is heard of. See HordeStrikes.missed.
static func strike_player(source: Node, player: PlayerController, damage: float, kind: Style = Style.TOUCH) -> void:
	var horde: HordeSim = HordeSim.find(source)
	if horde != null:
		horde.strikes.last_striker = _get_attacker(source)
	style = kind
	if not player.health.take_damage(damage):
		_note_miss(source)
	style = Style.TOUCH


static func _note_miss(source: Node) -> void:
	var horde: HordeSim = HordeSim.find(source)
	if horde != null:
		horde.strikes.note_miss(_get_striker(source))


## Hurts every summon standing between two distances from `center`. A
## spreading ring calls this each tick with the band it just crossed. The
## boss that stands in the middle of it is the one that strikes.
static func hurt_army_ring(source: Node, center: Vector3, inner: float, outer: float, damage: float) -> void:
	var army: ArmySim = ArmySim.find(source)
	if army == null:
		return
	army.hurt_matching(func(position: Vector3, _radius: float) -> bool:
		var distance: float = Vector2(position.x - center.x, position.z - center.z).length()
		return distance > inner and distance <= outer, damage * damage_scale, _find_boss(source, center))


## True if `position` is inside a flat circle and close to its height.
static func is_in_circle(position: Vector3, center: Vector3, radius: float, height_reach: float = HEIGHT_REACH) -> bool:
	var offset: Vector3 = position - center
	return absf(offset.y) < height_reach and Vector2(offset.x, offset.z).length() <= radius


static func _is_in_arc(position: Vector3, center: Vector3, direction: Vector3, radius: float, half_angle: float) -> bool:
	var offset: Vector3 = (position - center).slide(Vector3.UP)
	return offset.length() <= radius and (offset.length() < 0.5 or absf(offset.angle_to(direction)) <= half_angle)


static func _is_on_line(position: Vector3, from: Vector3, direction: Vector3, length: float, half_width: float) -> bool:
	var offset: Vector3 = position - from
	offset.y = 0.0
	var along: float = offset.dot(direction)
	return along >= 0.0 and along <= length and absf(offset.cross(direction).y) <= half_width


## Where the boss stands whose brain `source` is. Else `center`.
static func _get_place(source: Node, center: Vector3) -> Vector3:
	var enemy: BigEnemy = source.get_parent() as BigEnemy
	return enemy.global_position if enemy != null else center


## `source` is the boss's own brain for its blows. Blasts and shots that
## left it behind are not softened.
static func _get_state_scale(source: Node) -> float:
	var enemy: BigEnemy = source.get_parent() as BigEnemy
	if enemy != null and enemy.status.has_any():
		return state_damage_scale
	return 1.0


## The boss whose brain `source` is, or null for a blast or a shot.
static func _get_striker(source: Node) -> Foe:
	var enemy: BigEnemy = source as BigEnemy
	if enemy == null:
		enemy = source.get_parent() as BigEnemy
	return Foe.from_boss(enemy) if enemy != null else null


## The same, and for a spell or a ring that names its boss as `striker`.
static func _get_attacker(source: Node) -> Foe:
	var owner: Variant = source.get("striker")
	if is_instance_valid(owner) and (owner as BigEnemy).is_alive():
		return Foe.from_boss(owner)
	return _get_striker(source)


static func _find_boss(source: Node, center: Vector3) -> Foe:
	for enemy in Hits.get_big_enemies(source):
		if enemy.get_flat_distance_to(center) <= enemy.radius + 2.0:
			return Foe.from_boss(enemy)
	return null
