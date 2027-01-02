extends NecroMove
## Skull Bomb: a burning skull, thrown in an arc into the thickest group. It goes off
## where it lands and hurts everyone around.
##
##   skull_bomb.tres    its numbers, upgrades and forms
##   skull_shot.gd      how one flies
##   soul_patch.gd      the soul fire it leaves (Soul Fire)
##
## Values read from the data file: damage, cooldown, range, radius, force, skulls,
## bounces (Last Laugh: times it jumps on and goes off again), fire (Soul Fire: seconds
## the ground burns), heads (Heads Will Roll: skulls of the dead that fly on).
##
## Its forms can all be on at the same time.

const _SPEED: float = 15.0
const _GAP: float = 0.14
const _BOUNCE_SHARE: float = 0.6
const _BOUNCE_REACH: float = 5.0
const _FIRE_SHARE: float = 0.12
const _HEADS_SHARE: float = 0.5
const _HEADS_REACH: float = 8.0
const _HEADS_SIZE: float = 0.62

var _waiting: int = 0
var _thrown: int = 0
var _wait: float = 0.0


func adds_projectiles() -> bool:
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if _waiting <= 0:
		return
	_wait -= delta
	if _wait <= 0.0:
		_throw_next()


func _activate() -> bool:
	if _find_goal() == null:
		return false
	_waiting = maxi(int(value("skulls", 1.0)), 1) + get_extra_count()
	_thrown = 0
	_throw_next()
	return true


## The enemy in the middle of the thickest group.
func _find_goal() -> Foe:
	var place: Vector3 = Targeting.densest(self, global_position, value("range", 13.0), _get_radius())
	if not Targeting.found(place):
		return null
	return LightningTargets.nearest(self, place, 4.0)


func _get_radius() -> float:
	return scaled_area(value("radius", 1.8))


func _throw_next() -> void:
	_waiting -= 1
	_wait = _GAP
	var foe: Foe = _find_goal()
	if foe == null:
		return
	set_share(_thrown, maxi(int(value("skulls", 1.0)), 1))
	_thrown += 1
	var way: Vector3 = get_way_to(foe.get_position())
	_send(get_hand(way, 0.3), foe, foe.get_position(), 1.0, int(value("bounces")), false)
	shot_share = 1.0
	Sfx.play(&"skull_throw", -9.0)


func _send(from: Vector3, foe: Foe, goal: Vector3, share: float, bounces: int, is_secondary: bool) -> void:
	var skull: SkullShot = SkullShot.new()
	skull.foe = foe
	skull.goal = goal
	skull.speed = _SPEED
	skull.size = (_HEADS_SIZE if is_secondary else 1.0) * clampf(value("radius", 1.8) / 1.8, 0.9, 1.5)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * share, value("force", 8.0))
	hit.lift = 0.6
	hit.is_secondary = is_secondary
	skull.on_land = _go_off.bind(hit, share, bounces, shot_share, is_secondary)
	Level.of(self).add_child(skull)
	skull.launch(from)


func _go_off(skull: SkullShot, hit: HitInfo, share: float, bounces: int, strength: float, is_secondary: bool) -> void:
	var place: Vector3 = skull.global_position
	var radius: float = _get_radius() * (0.7 if is_secondary else 1.0)
	var near: Array[Foe] = LightningTargets.around(self, place, radius) if value("heads") > 0.0 and not is_secondary else ([] as Array[Foe])
	Hits.circle(self, place, radius, hit)
	_show_blast(place, radius)
	shot_share = strength
	if value("fire") > 0.0 and not is_secondary:
		SoulPatch.light(self, place, radius * 0.85, value("fire") * player.stats.get_duration_multiplier(), make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * _FIRE_SHARE, 0.0))
	if bounces > 0:
		_bounce(skull, place, share, bounces)
	_send_heads(near)
	shot_share = 1.0


func _show_blast(place: Vector3, radius: float) -> void:
	NecroFx.burst(self, place, radius)
	NecroFx.bones(self, place + Vector3.UP * 0.4, 6, Vector3.UP * 4.0, 0.6)
	GroundMarks.crack(self, place, radius, Schools.School.NECROMANCY)
	GameEvents.camera_shake_requested.emit(0.08)
	Sfx.play(&"skull_blast", -7.0)


## Last Laugh. It jumps on, to the next enemy or just further the way it flew.
func _bounce(skull: SkullShot, place: Vector3, share: float, bounces: int) -> void:
	var ahead: Vector3 = place + skull.get_way() * 2.6
	var next: Foe = LightningTargets.nearest(self, ahead, _BOUNCE_REACH)
	_send(place + Vector3.UP * 0.3, next, next.get_position() if next != null else ahead, share * _BOUNCE_SHARE, bounces - 1, false)


## Heads Will Roll. The skulls of the dead tear loose and go for others.
func _send_heads(near: Array[Foe]) -> void:
	var dead: Array[Foe] = near.filter(func(foe: Foe) -> bool: return not foe.is_alive())
	var skip: Dictionary = {}
	for n in mini(dead.size(), int(value("heads"))):
		var next: Foe = LightningTargets.nearest(self, dead[n].get_position(), _HEADS_REACH, skip)
		if next == null:
			return
		skip[next.get_key()] = true
		_send(dead[n].get_position() + Vector3.UP * 1.5, next, next.get_position(), _HEADS_SHARE, 0, true)
