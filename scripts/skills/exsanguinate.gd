extends ManualSkill
## Exsanguinate, the Blood Reaper's skill. Tears the blood from every
## Bleeding enemy in view: their wounds burst, and the blood flies to the
## player as health. With nothing Bleeding it only wounds the nearest few.
##
## With the "blood_returned" trait the blood turns into lances at the
## player and flies back out.
##
## Values read from the data file: cooldown, damage (for each wound), range,
## heal (for each wound), lances, lance_damage, weak_targets.

## Bodies torn open in one tick. The rest follow in the next ones.
const _PER_TICK: int = 6
const _MOST: int = 90
const _WEAK_WOUNDS: int = 2
## The blood needs this long to reach the player.
const _RETURN_DELAY: float = 0.6
const _LANCE_RANGE: float = 18.0

var _waiting: Array[Prey] = []
var _torn: int = 0
var _return_wait: float = 0.0


func _on_pressed() -> void:
	_waiting = _find_bleeding()
	_torn = 0
	if _waiting.is_empty() and not _wound_near():
		return
	start_cooldown()
	BloodFx.burst(self, player.global_position, 3.0)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"judgement", -4.0)


func _physics_process(delta: float) -> void:
	super(delta)
	if _return_wait > 0.0:
		_return_wait -= delta
		if _return_wait <= 0.0:
			_send_back()
	if _waiting.is_empty():
		return
	for n in mini(_PER_TICK, _waiting.size()):
		_tear(_waiting.pop_back())
	if _waiting.is_empty() and player.traits.has(&"blood_returned") and _torn > 0:
		_return_wait = _RETURN_DELAY


## The Bleeding enemies on screen, nearest last.
func _find_bleeding() -> Array[Prey]:
	var found: Array[Prey] = []
	var horde: HordeSim = HordeSim.find(self)
	var camera: Camera3D = player.get_viewport().get_camera_3d()
	var origin: Vector3 = player.global_position
	for index in horde.query_circle(origin, value("range", 24.0)):
		if horde.agents.wounds[index] > 0 and _is_in_view(camera, horde.get_agent_position(index)):
			found.append(Prey.of_index(horde, index))
	for enemy in Hits.get_big_enemies(self):
		if enemy.status.wounds > 0 and enemy.get_flat_distance_to(origin) <= value("range", 24.0) and _is_in_view(camera, enemy.global_position):
			found.append(Prey.of_boss(self, enemy))
	found.sort_custom(func(a: Prey, b: Prey) -> bool: return a.get_place().distance_squared_to(origin) > b.get_place().distance_squared_to(origin))
	return found.slice(maxi(found.size() - _MOST, 0))


func _is_in_view(camera: Camera3D, place: Vector3) -> bool:
	return camera == null or camera.is_position_in_frustum(place + Vector3.UP)


func _tear(prey: Prey) -> void:
	var place: Vector3 = prey.get_place() + Vector3.UP * prey.get_size()
	var count: int = prey.burst(_get_damage(), 0.0, definition.id)
	if count == 0:
		return
	_torn += 1
	player.blood.heal(value("heal", 0.4) * count)
	for n in clampi(ceili(count / 4.0), 1, 3):
		BloodFx.draw_in(self, place, player, randf_range(0.14, 0.24), n * 0.05)


## The weak form. Returns false when no enemy is near either.
func _wound_near() -> bool:
	var skip: Dictionary = {}
	for n in int(value("weak_targets", 8.0)):
		var prey: Prey = Prey.nearest(self, player.global_position, value("range", 24.0) * 0.5, skip)
		if prey == null:
			break
		skip[prey.key] = true
		prey.open(_WEAK_WOUNDS, _get_damage())
		player.blood.heal(value("heal", 0.4))
		BloodFx.draw_in(self, prey.get_place() + Vector3.UP, player, 0.16)
		SpilledBlood.of(self).spill(prey.get_place(), 0.0)
	return not skip.is_empty()


func _send_back() -> void:
	var origin: Vector3 = player.global_position + Vector3.UP * 1.2
	var lances: int = clampi(_torn, 3, int(value("lances", 12.0)))
	var offset: float = randf() * TAU
	for n in lances:
		var lance: BloodSpearShot = BloodSpearShot.new()
		lance.player = player
		lance.hit = make_hit(HitInfo.Kind.BLUNT, value("lance_damage", 40.0), 6.0)
		lance.pierce = 6
		lance.max_distance = _LANCE_RANGE
		lance.half_width = 0.6
		lance.leaves_blood = true
		Level.of(self).add_child(lance)
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, offset + TAU * n / lances)
		lance.launch(origin + way * 0.8, way)
	BloodFx.burst(self, player.global_position, 3.0)
	Sfx.play(&"cleave")


func _get_damage() -> float:
	return make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0).damage
