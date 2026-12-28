class_name PlayerFooting
extends Node
## Nobody can stay where the swarm cannot come. Who stands on top of a wall, a
## rock or a tree slides off it after a moment, toward the nearest open
## ground. Who does not get down that way, has jumped into a closed room, or
## has fallen out of the level is put back where they last stood on good
## ground. That costs some health, as the river does.
##
## A child of Tech in the player, named "Footing". While the player slides off,
## it is one of the `movers` of SkillSlots. The swarm's NavGrid says where the
## ground is open. Running over a wall is fine: only staying is not. As long as
## no swarm hunts, only falling out counts.

## Seconds from the first step on such a place until the player slides.
const _PATIENCE: float = 1.5
const _SPEED: float = 6.0
## Jumping back up is no way to stay: after this many slides in a row, or one
## that takes this long, the player is put back.
const _MOST_SLIDES: int = 2
const _LONGEST_SLIDE: float = 2.0
## Longer than a gate of the forest needs to open by itself. See GateBreach.
const _SHUT_IN_PATIENCE: float = 5.0
## An enemy strikes a player this far above or below its feet, in meters.
const _REACH: float = 1.4
## And only from this close to the edge of the ground it can stand on, flat, in
## meters. The middle of a wide rock is out of reach.
const _ARM: float = 0.7
## Under a roof the swarm's ground is the roof, this far above the feet or more,
## in meters. What is open there says little, so the edge does not count.
const _ROOF: float = 1.0
## Open ground is looked for in this many cells to each side.
const _SEARCH: int = 12
## Further below the swarm's ground than this is out of the level, in meters.
const _FALL: float = 12.0
const _HARM_SHARE: float = 0.1
## Good ground is written down this often, in seconds. By the next time the
## swarm knows whether it has a way there.
const _NOTE_EVERY: float = 0.5

## Where the player last stood on good ground, and the place noted after it.
var _good_place: Vector3 = Vector3.INF
var _new_place: Vector3 = Vector3.INF
var _note_wait: float = 0.0
## Seconds since the player first stood out of reach.
var _away_time: float = 0.0
var _shut_in_time: float = 0.0
var _slides: int = 0
var _slide_time: float = 0.0
var _is_sliding: bool = false
var _way: Vector3 = Vector3.ZERO
var _horde: HordeSim

@onready var _player: PlayerController = $"../.." as PlayerController


func _physics_process(delta: float) -> void:
	if _horde == null:
		_horde = HordeSim.find(self)
	if _horde == null or not _horde.nav.is_built:
		return
	if _player.global_position.y < _horde.nav.origin.y - _FALL:
		_put_back()
	elif _is_hunted() and _horde.is_player_shut_in():
		_wait_shut_in(delta)
	elif _player.is_on_floor() and _is_in_reach(_player.global_position):
		_stand(delta)
	elif _is_hunted():
		_count(delta)


## SkillSlots asks these four while the player slides off.
func adjust_velocity(velocity: Vector3, _on_floor: bool, _delta: float) -> Vector3:
	return _way * _SPEED + Vector3.UP * minf(velocity.y, 0.0)


func after_move(_on_floor: bool) -> void:
	pass


func blocks_jump() -> bool:
	return true


func ignores_crowd() -> bool:
	return false


## In a closed room. In the forest a gate opens for the swarm long before this
## is over.
func _wait_shut_in(delta: float) -> void:
	_start_over()
	_shut_in_time += delta
	if _shut_in_time > _SHUT_IN_PATIENCE:
		_put_back()


func _stand(delta: float) -> void:
	_start_over()
	_shut_in_time = 0.0
	_note_wait -= delta
	if _note_wait <= 0.0 and _horde.nav.is_walkable_at(_player.global_position):
		_note_wait = _NOTE_EVERY
		_good_place = _new_place
		_new_place = _player.global_position


## On a place out of reach, or in the air after one.
func _count(delta: float) -> void:
	var is_standing: bool = _player.is_on_floor()
	if is_standing or _away_time > 0.0:
		_away_time += delta
	if _is_sliding:
		_slide_time += delta
	if not is_standing:
		_set_sliding(false)
	elif _slide_time > _LONGEST_SLIDE:
		_put_back()
	elif _away_time > _PATIENCE:
		_slide_off()


func _slide_off() -> void:
	_way = _find_way_down()
	if _is_sliding:
		return
	if _slides == _MOST_SLIDES:
		_put_back()
		return
	_set_sliding(true)
	_slides += 1
	_slide_time = 0.0
	DustClouds.puff(self, _player.global_position, 0.8)


func _set_sliding(is_sliding: bool) -> void:
	if is_sliding == _is_sliding:
		return
	_is_sliding = is_sliding
	if is_sliding:
		_player.skills.movers.append(self)
	else:
		_player.skills.movers.erase(self)


func _start_over() -> void:
	_away_time = 0.0
	_slides = 0
	_slide_time = 0.0
	_set_sliding(false)


func _put_back() -> void:
	_start_over()
	_shut_in_time = 0.0
	if not _good_place.is_finite():
		return
	_new_place = _good_place
	_player.global_position = _good_place + Vector3.UP * 0.2
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	_player.health.take_damage(_player.health.max_health * _HARM_SHARE)
	DustClouds.puff(self, _good_place + Vector3.UP, 1.6)


func _is_hunted() -> bool:
	return (_horde.get_node("Spawner") as HordeSpawner).target_count > 0


## True if an enemy can stand near enough to strike.
func _is_in_reach(place: Vector3) -> bool:
	var nav: NavGrid = _horde.nav
	var is_covered: bool = nav.height_at(place) > place.y + _ROOF
	for x in range(-1, 2):
		for z in range(-1, 2):
			var beside: Vector3 = place + Vector3(x, 0.0, z) * nav.cell_size
			if not nav.is_walkable_at(beside) or absf(nav.height_at(beside) - place.y) >= _REACH:
				continue
			if is_covered or _get_gap(beside, place) < _ARM:
				return true
	return false


## How far `place` is from the edge of the cell that `beside` lies in, flat. 0
## inside it.
func _get_gap(beside: Vector3, place: Vector3) -> float:
	var nav: NavGrid = _horde.nav
	var out: Vector3 = (nav.get_cell_center(nav.cell_at(beside)) - place).abs() - Vector3.ONE * nav.cell_size * 0.5
	return Vector2(maxf(out.x, 0.0), maxf(out.z, 0.0)).length()


## Flat, toward the middle of the nearest open cell. Zero if there is none.
func _find_way_down() -> Vector3:
	var nav: NavGrid = _horde.nav
	var place: Vector3 = _player.global_position
	var best: Vector3 = Vector3.ZERO
	var least: float = INF
	for x in range(-_SEARCH, _SEARCH + 1):
		for z in range(-_SEARCH, _SEARCH + 1):
			var beside: Vector3 = place + Vector3(x, 0.0, z) * nav.cell_size
			if not nav.is_walkable_at(beside):
				continue
			var gap: Vector3 = (nav.get_cell_center(nav.cell_at(beside)) - place).slide(Vector3.UP)
			if gap.length_squared() < least:
				least = gap.length_squared()
				best = gap
	return best.normalized()
