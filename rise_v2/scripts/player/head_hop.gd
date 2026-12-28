class_name HeadHop
extends RefCounted
## Springing off the heads of enemies: whose head is close enough under the
## feet, how high the next hop goes, and what it does to the enemy.
##
## Used by AirMoves. The numbers are in MovementFeel.
##
## Small enemies are knocked on their back. Heavy ones and bosses only get the
## blow.
##
## Each hop in a row goes less high, and the row ends. It starts over after a
## short time on the ground. A mere touch is not enough, or a player could
## stay on the heads for ever, where hardly any enemy strikes them.

const _SOURCE: StringName = &"head_hop"
## No killer. It is the knocking down that counts.
const _DAMAGE: float = 2.0
const _FORCE: float = 3.0
## The widest enemy there is, in meters from its middle.
const _WIDEST: float = 0.8
## Whoever lies, crawls or flies has no head to stand on.
const _NO_HEAD: int = HordeBodies.Flag.HELPLESS | HordeBodies.Flag.FELLED

## Hops in this row, and the time on the ground since the last one, in seconds.
var _count: int = 0
var _ground_time: float = 0.0
var _feel: MovementFeel = MovementFeel.get_feel()
var _player: PlayerController


func _init(player: PlayerController) -> void:
	_player = player


## Call in every tick on the ground.
func stand(delta: float) -> void:
	_ground_time += delta
	if _ground_time >= _feel.head_hop_rest:
		_count = 0


## The enemy a hop would use now, or null. `flat` is the speed over the
## ground: a fast player reaches a little ahead.
func find_head(flat: Vector3) -> Foe:
	if _player.velocity.y > 0.0 or _count >= _feel.head_hop_shares.size():
		return null
	var ahead: Vector3 = _player.global_position + flat * _feel.head_hop_look
	var best: Foe = null
	var least: float = INF
	for boss in Hits.get_big_enemies(_player):
		var gap: float = _get_gap(boss.global_position, boss.body_scale, boss.radius, ahead)
		if gap < least:
			least = gap
			best = Foe.from_boss(boss)
	var horde: HordeSim = HordeSim.find(_player)
	if horde == null:
		return best
	var middle: Vector3 = (_player.global_position + ahead) * 0.5
	var reach: float = middle.distance_to(ahead) + _feel.head_hop_side + _WIDEST
	for index in horde.query_circle(middle, reach):
		if horde.agents.body_flags[index] & _NO_HEAD:
			continue
		var type: EnemyType = horde.enemy_types[horde.agents.type_ids[index]]
		var gap: float = _get_gap(horde.get_agent_position(index), type.body_scale, type.radius, ahead)
		if gap < least:
			least = gap
			best = Foe.from_swarm(horde, index)
	return best


## Meters the next hop goes up. Less with every hop.
func get_height(jump_height: float) -> float:
	return jump_height * _feel.head_hop_shares[_count]


## Hits the enemy. Returns where its head is.
func hop(head: Foe, flat: Vector3) -> Vector3:
	_count += 1
	_ground_time = 0.0
	var place: Vector3 = head.get_position() + Vector3.UP * _get_tallness(head)
	var horde: HordeSim = HordeSim.find(_player)
	var index: int = head.get_index()
	if index != -1 and not horde.is_agent_heavy(index):
		horde.bodies.put_down(index)
	head.strike(_make_hit(), -flat.normalized())
	return place


## How far the head is from the way ahead, flat. INF if it is too far, too
## high or too low.
func _get_gap(place: Vector3, body_scale: float, radius: float, ahead: Vector3) -> float:
	var above: float = _player.global_position.y - place.y - MannequinSpec.BODY_HEIGHT * body_scale
	if above > _feel.head_hop_above or above < -_feel.head_hop_below:
		return INF
	var gap: float = Hits.distance_to_line(place, _player.global_position, ahead)
	if gap > radius + _feel.head_hop_side:
		return INF
	return gap


func _get_tallness(head: Foe) -> float:
	var boss: BigEnemy = head.get_boss()
	if boss != null:
		return MannequinSpec.BODY_HEIGHT * boss.body_scale
	var horde: HordeSim = HordeSim.find(_player)
	var type: EnemyType = horde.enemy_types[horde.agents.type_ids[head.get_index()]]
	return MannequinSpec.BODY_HEIGHT * type.body_scale


func _make_hit() -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.kind = HitInfo.Kind.BLUNT
	hit.damage = _DAMAGE
	hit.force = _FORCE
	hit.is_secondary = true
	hit.source = _SOURCE
	return hit
