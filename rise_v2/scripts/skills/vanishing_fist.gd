extends ManualSkill
## Vanishing Fist, the Shadowboxer's class skill. The player vanishes for a
## second. Fists strike up to twenty enemies near, one after another, and
## Rupture the five toughest. The player steps out where the camera looks. A
## lone boss takes ten of the strikes. Each strike is a heavy blow.
##
## Values read from the data file: cooldown, damage, strikes, radius, range
## (how far away the player may step out), time, status_time, status_power.
##
## Trait handled here: eight_shadows. An image stays beside each of the last
## eight enemies struck and punches for two seconds.

const _RUPTURED: int = 5
const _BOSS_STRIKES: int = 10
const _SHADOWS: int = 8
const _SHADOW_TIME: float = 2.0
const _FORCE: float = 5.0
const _GRACE: float = 0.35
const _CHEST: Vector3 = Vector3(0.0, 1.2, 0.0)

var _is_gone: bool = false
var _left: float = 0.0
var _gap: float = 0.05
var _wait: float = 0.0
var _count: int = 0
var _targets: Array[Foe] = []
var _struck: Array[Foe] = []


func is_gone() -> bool:
	return _is_gone


func _on_pressed() -> void:
	if _is_gone or HordeSim.find(self) == null:
		return
	_is_gone = true
	_left = value("time", 1.0)
	_count = 0
	_wait = 0.0
	_struck.clear()
	_choose_targets()
	_gap = _left / maxf(_targets.size() + 1.0, 8.0)
	(player.get_node("VisualRoot") as Node3D).hide()
	KiFx.ring(self, player.global_position, 2.0)
	Sfx.play(&"dash")
	start_cooldown()


func _exit_tree() -> void:
	if _is_gone:
		(player.get_node("VisualRoot") as Node3D).show()


func ignores_crowd() -> bool:
	return _is_gone


func blocks_jump() -> bool:
	return _is_gone


func adjust_velocity(velocity: Vector3, _on_floor: bool, _delta: float) -> Vector3:
	return Vector3(0.0, minf(velocity.y, 0.0), 0.0) if _is_gone else velocity


func after_move(_on_floor: bool) -> void:
	if not _is_gone:
		return
	var delta: float = get_physics_process_delta_time()
	player.health.block_damage_for(_GRACE)
	_left -= delta
	_wait -= delta
	while _wait <= 0.0 and not _targets.is_empty():
		_wait += _gap
		_strike(_targets.pop_front())
	if _left <= 0.0:
		_step_out()


## The toughest first, then everybody else, the nearest first. A boss takes
## the strikes that nobody else is there for.
func _choose_targets() -> void:
	var most: int = int(value("strikes", 20.0))
	var radius: float = value("radius", 8.0) * player.stats.get_area_multiplier()
	var from: Vector3 = player.global_position
	_targets = Foe.toughest(self, from, radius, _RUPTURED, 0.05)
	var taken: Dictionary = {}
	var boss: Foe = null
	for foe in _targets:
		taken[foe.get_key()] = true
		if boss == null and foe.get_boss() != null:
			boss = foe
	var others: Array[Foe] = LightningTargets.around(self, from, radius)
	others.sort_custom(func(one: Foe, two: Foe) -> bool:
		return one.get_position().distance_squared_to(from) < two.get_position().distance_squared_to(from))
	for foe in others:
		if _targets.size() < most and not taken.has(foe.get_key()) and foe.is_alive():
			_targets.append(foe)
	if boss != null:
		for n in mini(_BOSS_STRIKES - 1, most - _targets.size()):
			_targets.append(boss)


func _strike(foe: Foe) -> void:
	_count += 1
	if not foe.is_alive():
		return
	var place: Vector3 = foe.get_position()
	var from: Vector3 = place + Vector3.FORWARD.rotated(Vector3.UP, _count * 2.4) * 2.0
	var way: Vector3 = (place - from).normalized()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), _FORCE)
	if _count > _RUPTURED:
		hit.status = Status.Kind.NONE
	KiRules.find(self).open_blow(hit, from, way)
	KiFx.punch(self, from + _CHEST, place + _CHEST, 1.5, true)
	foe.strike(hit, way)
	_struck.append(foe)


func _step_out() -> void:
	_is_gone = false
	(player.get_node("VisualRoot") as Node3D).show()
	var horde: HordeSim = HordeSim.find(self)
	var goal: Vector3 = SkillAim.get_ground_point(player, value("range", 8.0))
	goal = RiftSpots.find_open(horde, goal, 3.0)
	if goal.is_finite():
		player.global_position = goal
		player.reset_physics_interpolation()
	KiFx.ring(self, player.global_position, 2.4)
	Sfx.play(&"dash", -3.0)
	if player.traits.has(&"eight_shadows"):
		_leave_shadows()


func _leave_shadows() -> void:
	var images: KiImages = KiImages.of(self)
	var places: Dictionary = {}
	for n in range(_struck.size() - 1, -1, -1):
		var foe: Foe = _struck[n]
		if places.size() >= _SHADOWS or places.has(foe.get_key()):
			continue
		places[foe.get_key()] = true
		var side: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, n * 2.4)
		var place: Vector3 = RiftSpots.find_open(HordeSim.find(self), foe.get_position() + side * 1.1, 2.0)
		if not place.is_finite():
			continue
		var image: KiImages.Copy = images.leave(place, -side, _SHADOW_TIME)
		image.damage = KiRules.find(self).get_punch_damage()
		image.source = definition
