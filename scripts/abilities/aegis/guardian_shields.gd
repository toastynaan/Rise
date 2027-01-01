extends Ability
## Guardian Shields (Aegis). Shields circle the player and bash what they meet.
## One of them can catch a blow meant for the player. It shatters then, its
## shards fly at the enemies in front of it, and it grows back.
##
## Values read from the data file: damage, shields, spin (radians per second),
## size, regrow, radius, force, cooldown (of the Closing Ring).
##
## Switches set by tiers:
##   shards_brand  shards Brand what they hit
##   phalanx       they lock together in front of the running player
##   satellites    larger shields that circle at this distance
##   slams         landing from a jump sends out a ring that throws
##   closes        every so often they fly out, then sweep the crowd back in
##   punched       a heavy blow punches a shield that is in its way out through
##                 the crowd, this far (Broken Guard). See GuardPlates
##   swords        Sword and Shield, with Shatterguard: a sword behind each
##                 shield flies at whoever broke it. See AnsweringSword
##   wings         Wingspan, with Recoil: they lock into two wings while the
##                 player is fired. See Wingspan
##   weeps         Martyr: a shattered one bleeds until it is whole again
##   lantern       Divine Flame: a shield stores this many blows, then flies

const _HEIGHT: float = 1.0
const _HALF_WIDTH: float = 0.6
const _SATELLITE_SIZE: float = 1.7
const _PHALANX_GAP: float = 0.85
const _PHALANX_AHEAD: float = 1.35
const _PHALANX_FORCE: float = 2.0
const _RUNNING_SPEED: float = 3.0
const _SHARD_REACH: float = 4.5
const _SHARD_WIDTH: float = 1.3
const _SHARD_WORTH: float = 0.8
const _SWORD_WORTH: float = 2.0
const _SLAM_AIR_TIME: float = 0.3
const _SLAM_RADIUS: float = 4.5
const _SLAM_TIME: float = 0.3
const _SLAM_WORTH: float = 1.5
const _CLOSE_OUT: float = 0.45
const _CLOSE_IN: float = 0.55
const _CLOSE_RADIUS: float = 8.0
const _CLOSE_PULL: float = 17.0
const _CLOSE_WORTH: float = 1.5
## How far a shield may stand beside the line of the blow, as a cosine.
const _PUNCH_CONE: float = 0.6
const _PUNCH_WORTH: float = 2.0

var _shields: Array[OrbitShield] = []
var _angle: float = 0.0
var _air_time: float = 0.0
var _slam_left: float = 0.0
## Runs from 0 while the ring opens and closes. Below 0 it does not.
var _closing: float = -1.0
var _closed_on: Dictionary = {}
## Places where a shield has shattered since the last tick, and the way out.
var _broken: Array[Array] = []
var _ki: KiRules
## Whoever broke one, with the place it broke at.
var _answers: Array[Array] = []
var _wings: Wingspan = Wingspan.new()
var _weeping: WeepingShields = WeepingShields.new()
var _lanterns: LanternShields = LanternShields.new()


func _ready() -> void:
	top_level = true
	if get_parent() == player.loadout:
		player.barrier.catchers.append(_catch)


func _exit_tree() -> void:
	player.barrier.catchers.erase(_catch)


func get_whole_count() -> int:
	var count: int = 0
	for shield in _shields:
		if shield.is_whole():
			count += 1
	return count


func _on_upgraded() -> void:
	if is_on("punched") and _ki == null and get_parent() == player.loadout:
		_ki = KiRules.find(self)
		_ki.heavy_landed.connect(_on_heavy)
	while _shields.size() < int(value("shields", 2.0)):
		var shield: OrbitShield = OrbitShield.new()
		add_child(shield)
		_shields.append(shield)
	for shield in _shields:
		if is_on("swords") and shield.get_child_count() == 0:
			var sword: MeshInstance3D = BarrierSteel.make_sword()
			sword.transform = StormSteel.aim(Vector3(0.5, -1.0, 0.0).normalized(), Vector3(-0.08, 0.1, 0.12), 1.15)
			shield.add_child(sword)


## The cooldown is only used for the Closing Ring.
func _activate() -> bool:
	if not is_on("closes") or _closing >= 0.0:
		return false
	if LightningTargets.nearest(self, player.global_position, _CLOSE_RADIUS) == null:
		return false
	_closing = 0.0
	_closed_on.clear()
	Sfx.play(&"dash", -5.0)
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	_angle += value("spin", 2.6) * delta
	_note_landing(delta)
	_place_shields(delta)
	for burst in _broken:
		_throw_shards(burst[0], burst[1])
	_broken.clear()
	for answer in _answers:
		_draw_sword(answer[0], answer[1])
	_answers.clear()
	if is_on("lantern"):
		_lanterns.step(self, _shields)
	if is_on("weeps"):
		_weeping.step(player, _shields, delta)
	if _closing >= 0.0:
		_close(delta)
		return
	_slam_left -= delta
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 6.0) * (_PHALANX_FORCE if _is_phalanx() else 1.0))
	for shield in _shields:
		for foe in shield.meet(_HALF_WIDTH * shield.size, delta):
			foe.strike(hit, _get_push(foe))


func _is_phalanx() -> bool:
	return is_on("phalanx") and player.get_horizontal_speed() > _RUNNING_SPEED


func _get_push(foe: Foe) -> Vector3:
	var out: Vector3 = RiftSpots.flat(foe.get_position() - player.global_position).normalized()
	if not _is_phalanx():
		return out
	var way: Vector3 = RiftSpots.flat(player.velocity).normalized()
	return (out + way).normalized()


func _place_shields(delta: float) -> void:
	if is_on("wings") and _closing < 0.0 and _wings.spread(self, _shields, delta):
		return
	var center: Vector3 = player.global_position
	var radius: float = scaled_area(_get_radius())
	var is_line: bool = _is_phalanx() and _closing < 0.0
	var ahead: Vector3 = RiftSpots.flat(player.velocity).normalized()
	for n in _shields.size():
		var shield: OrbitShield = _shields[n]
		shield.size = value("size", 1.0) * (_SATELLITE_SIZE if is_on("satellites") else 1.0) * player.stats.get_area_multiplier()
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, _angle + TAU * n / _shields.size())
		var goal: Vector3 = center + out * radius
		if is_line:
			var slot: float = n - (_shields.size() - 1) * 0.5
			goal = center + ahead * (_PHALANX_AHEAD - absf(slot) * 0.12) + ahead.cross(Vector3.UP) * slot * _PHALANX_GAP * shield.size
			out = ahead
		goal.y += _HEIGHT
		var lean: float = 0.0
		if _slam_left > 0.0:
			goal.y -= 0.55
			lean = 0.5
		var place: Vector3 = shield.global_position.lerp(goal, 1.0 - exp(-22.0 * delta)) if is_on("phalanx") else goal
		shield.move_to(place, out, delta, lean)


func _get_radius() -> float:
	var radius: float = maxf(value("radius", 1.9), value("satellites"))
	if _closing < 0.0:
		return radius
	if _closing < _CLOSE_OUT:
		return lerpf(radius, _CLOSE_RADIUS, smoothstep(0.0, 1.0, _closing / _CLOSE_OUT))
	return lerpf(_CLOSE_RADIUS, 1.5, smoothstep(0.0, 1.0, (_closing - _CLOSE_OUT) / _CLOSE_IN))


## Out to eight meters, then back in with everyone inside the ring.
func _close(delta: float) -> void:
	_closing += delta
	_angle += delta * 7.0
	var center: Vector3 = player.global_position
	if _closing > _CLOSE_OUT:
		var horde: HordeSim = HordeSim.find(self)
		horde.pull_circle(center, scaled_area(_CLOSE_RADIUS), _CLOSE_PULL)
		var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _CLOSE_WORTH, 0.0)
		for foe in LightningTargets.along(self, center, center, scaled_area(_CLOSE_RADIUS), _closed_on):
			foe.strike(hit, RiftSpots.flat(center - foe.get_position()).normalized())
	if _closing >= _CLOSE_OUT + _CLOSE_IN:
		_closing = -1.0
		AegisFx.ring(self, center, 2.5)
		GameEvents.camera_shake_requested.emit(0.3)
		Sfx.play(&"impact", -3.0)


func _note_landing(delta: float) -> void:
	if not player.is_on_floor():
		_air_time += delta
		return
	if _air_time > _SLAM_AIR_TIME and is_on("slams"):
		_slam()
	_air_time = 0.0


func _slam() -> void:
	_slam_left = _SLAM_TIME
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _SLAM_WORTH, 11.0)
	hit.throws = true
	var radius: float = scaled_area(_SLAM_RADIUS)
	Hits.circle(self, player.global_position, radius, hit)
	AegisFx.ring(self, player.global_position, radius)
	DustClouds.puff(self, player.global_position, 1.2)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"impact", -3.0)


## AegisBarrier asks. The shield nearest to the blow takes it.
func _catch(blow: AegisBlow) -> bool:
	var best: OrbitShield = null
	for shield in _shields:
		if shield.is_whole() and (best == null or _get_facing(shield, blow) > _get_facing(best, blow)):
			best = shield
	if best == null:
		return false
	blow.catcher = definition.id
	if is_on("lantern"):
		_lanterns.store(best, blow, int(value("lantern")), value("regrow", 4.0))
		return true
	_broken.append([best.global_position, blow.way])
	if is_on("swords") and blow.striker != null:
		_answers.append([best.global_position, blow.striker])
	best.shatter(value("regrow", 4.0))
	return true


## Punching Shields. The one most in the way of the fist goes.
func _on_heavy(blow: HeavyBlow) -> void:
	var way: Vector3 = RiftSpots.flat(blow.way).normalized()
	var best: OrbitShield = null
	var most: float = _PUNCH_CONE
	for shield in _shields:
		var facing: float = RiftSpots.flat(shield.global_position - player.global_position).normalized().dot(way)
		if shield.is_whole() and facing > most:
			most = facing
			best = shield
	if best == null:
		return
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _PUNCH_WORTH, 3.0)
	hit.is_secondary = true
	var from: Vector3 = RiftSpots.on_floor(HordeSim.find(self), best.global_position)
	# From the shield's place to the end of the line that the fist points along.
	way = RiftSpots.flat(player.global_position + way * value("punched") - from).normalized()
	GuardPlates.of(self).send(from, way, value("punched"), _HALF_WIDTH * best.size * 1.3, hit, GuardPlates.Shape.SHIELD)
	best.shatter(value("regrow", 4.0))
	Sfx.play(&"impact", -4.0)


func _draw_sword(from: Vector3, foe: Foe) -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage") * _SWORD_WORTH, 2.0)
	hit.status = Status.Kind.NONE
	hit.is_secondary = true
	hit.takes_arm = true
	hit.finds_gap = true
	AnsweringSword.fly(self, from, foe, hit)


func _get_facing(shield: OrbitShield, blow: AegisBlow) -> float:
	return RiftSpots.flat(shield.global_position - player.global_position).normalized().dot(blow.way)


func _throw_shards(from: Vector3, way: Vector3) -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _SHARD_WORTH, 4.0)
	if not is_on("shards_brand"):
		hit.status = Status.Kind.NONE
	hit.is_secondary = true
	Hits.strip(self, player.global_position, player.global_position + way * _SHARD_REACH, _SHARD_WIDTH, hit, way)
	AegisFx.pieces(self, from, 9, way)
	Sfx.play(&"breach", -14.0)
