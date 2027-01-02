extends NecroMove
## Bone Shards: a splinter of black bone, thrown fast and over a short way at the nearest
## enemy. Upgrades make it a fan.
##
##   bone_shards.tres    its numbers, upgrades and forms
##   ../shared/bone_shot.gd    how a shard flies and hits
##
## Values read from the data file: damage, cooldown, range, speed, shards, pierce
## (enemies one goes through), ricochet (Ricochet: times it flies on from the last one it
## hit), fifth (Marrow Burst: how much harder the fifth hit on the same enemy bursts),
## storm (Bone Storm: every so many throws go all around), bones (From Their Bones:
## shards that fly out of whoever one kills).
##
## Its forms can all be on at the same time.

## Radians between two shards of a fan, and the widest it gets.
const _SPREAD: float = 0.15
const _WIDEST: float = 1.3
const _RICOCHET_SHARE: float = 0.7
const _RICOCHET_REACH: float = 5.5
const _FIFTH: int = 5
const _FIFTH_RADIUS: float = 1.6
const _STORM_SHARDS: int = 12
const _BONES_SHARE: float = 0.5
## With more enemies than this on the list, it forgets them all.
const _MOST_COUNTED: int = 200

var _throws: int = 0
## Hits so far, by the key of the enemy.
var _counts: Dictionary = {}


func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var foes: Array[Foe] = pick_foes(1, value("range", 9.0))
	if foes.is_empty():
		return false
	_throws += 1
	var way: Vector3 = get_way_to(foes[0].get_position())
	if value("storm") > 0.0 and _throws % int(value("storm")) == 0:
		_throw_all_around(way)
	else:
		_throw_fan(way, get_chest(foes[0]))
	Sfx.play(&"bone_throw", -11.0)
	return true


func _throw_fan(way: Vector3, at: Vector3) -> void:
	var own: int = maxi(int(value("shards", 1.0)), 1)
	var total: int = own + get_extra_count()
	var gap: float = minf(_SPREAD, _WIDEST / total)
	# One flies straight at the target, the others to both sides of it.
	for n in total:
		set_share(n, own)
		@warning_ignore("integer_division")
		var step: int = (n + 1) / 2 * (1 if n % 2 == 0 else -1)
		var turn: float = step * gap
		var aside: float = (0.3 if _throws % 2 == 0 else -0.3) + step * 0.05
		var shot: BoneShot = _throw(get_hand(way, aside), way.rotated(Vector3.UP, turn), 1.0, int(value("ricochet")), false)
		shot.aim_at(shot.global_position + (at - shot.global_position).rotated(Vector3.UP, turn))
	shot_share = 1.0


## Bone Storm.
func _throw_all_around(way: Vector3) -> void:
	var middle: Vector3 = player.global_position + Vector3.UP * 1.1
	for n in _STORM_SHARDS:
		var out: Vector3 = way.rotated(Vector3.UP, TAU * n / _STORM_SHARDS)
		_throw(middle + out * 0.5, out, 1.0, int(value("ricochet")), false)
	NecroFx.rise(self, player.global_position, 1.0)


func _throw(from: Vector3, way: Vector3, share: float, bounces: int, is_secondary: bool, skip: Dictionary = {}) -> BoneShot:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * share, 3.0)
	hit.is_secondary = is_secondary
	var shot: BoneShot = BoneShot.new()
	shot.prop = &"bone_shard"
	shot.size = 1.6
	shot.spin = 16.0
	shot.tail_width = 0.05
	shot.tail_length = 1.3
	shot.touch = 0.8
	shot.speed = value("speed", 38.0)
	shot.max_distance = value("range", 9.0) + 2.0
	shot.hits_left = 1 if is_secondary else maxi(int(value("pierce", 1.0)), 1)
	shot.struck = skip.duplicate()
	shot.on_hit = _on_hit.bind(bounces, share, is_secondary)
	Level.of(self).add_child(shot)
	shot.launch(from, way, hit)
	return shot


func _on_hit(shot: BoneShot, foe: Foe, chest: Vector3, bounces: int, share: float, is_secondary: bool) -> void:
	Sfx.play(&"bone_break", -14.0)
	if value("fifth") > 0.0 and not is_secondary:
		_count(foe, chest)
	if bounces > 0 and shot.hits_left <= 0:
		_fly_on(shot, foe, chest, bounces, share)
	if value("bones") > 0.0 and not is_secondary and not foe.is_alive():
		_burst_out(foe, chest)


## Marrow Burst. The fifth shard in the same body is too many.
func _count(foe: Foe, chest: Vector3) -> void:
	if _counts.size() > _MOST_COUNTED:
		_counts.clear()
	var count: int = _counts.get(foe.get_key(), 0) + 1
	_counts[foe.get_key()] = count
	if count < _FIFTH:
		return
	_counts.erase(foe.get_key())
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * value("fifth"), 6.0)
	hit.is_secondary = true
	Hits.circle(self, foe.get_position(), scaled_area(_FIFTH_RADIUS), hit)
	NecroFx.burst(self, foe.get_position(), _FIFTH_RADIUS * 0.7)
	NecroFx.bones(self, chest, 5, Vector3.UP * 3.0, 0.6)
	Sfx.play(&"skull_blast", -13.0)


## Ricochet. The same shard, off to somebody else.
func _fly_on(shot: BoneShot, from: Foe, chest: Vector3, bounces: int, share: float) -> void:
	var next: Foe = LightningTargets.nearest(self, from.get_position(), _RICOCHET_REACH, shot.struck)
	if next == null:
		return
	var way: Vector3 = (next.get_position() - from.get_position()).slide(Vector3.UP).normalized()
	if way == Vector3.ZERO:
		return
	shot.hits_left = 0
	_throw(chest, way, share * _RICOCHET_SHARE, bounces - 1, true, shot.struck).aim_at(get_chest(next))


## From Their Bones.
func _burst_out(dead: Foe, chest: Vector3) -> void:
	var count: int = int(value("bones"))
	var turn: float = randf() * TAU
	for n in count:
		_throw(chest, NecroFx.around(turn + TAU * n / count), _BONES_SHARE, 0, true, {dead.get_key(): true})
