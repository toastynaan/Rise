extends ManualSkill
## Shattered Air, the class skill of the Voidfist (Vanishing Blow). The player
## punches the air and it cracks like glass in a cone. Up to thirty normal
## enemies in it are knocked out of the world at once and come back two
## seconds later. See Outlines. Heavy enemies and bosses take the blow, and
## its fist lands on them again. See LateFists.
##
## Values read from the data file: cooldown, damage, reach, width (half the
## angle of the cone, in radians), most, force, status_time, status_power.
##
## Trait handled here: blow_from_nowhere. When they come back, the same punch
## comes again out of the far end, toward the player.

const _BACK_GRACE: float = 0.15
const _HEIGHT: float = 1.25

var _place: Vector3
var _way: Vector3
## Seconds until the blow from the far end. 0 is none.
var _return_wait: float = 0.0


func _on_pressed() -> void:
	var rule: VanishingBlowRule = VanishingBlowRule.find(self)
	if rule == null or rule.outlines == null:
		return
	start_cooldown()
	_place = player.global_position
	_way = SkillAim.get_flat_direction(player)
	var near: Array[Foe] = _find_in_cone()
	var left: int = int(value("most", 30.0))
	var others: Array[Foe] = []
	for foe in near:
		var index: int = foe.get_index()
		if index == -1 or rule.horde.is_agent_heavy(index):
			others.append(foe)
		elif left > 0 and rule.outlines.take(index, true):
			left -= 1
	_strike(others, _way, definition.id)
	CrackedAir.open(self, _place, _way, value("reach", 10.0), value("width", 0.8), Outlines.GONE_TIME)
	KiFx.punch(self, _place + Vector3.UP * _HEIGHT, _place + _way * 2.4 + Vector3.UP * _HEIGHT, 2.0, true)
	KiFx.heavy(self, _place + _way * 2.4, _way)
	if player.traits.has(&"blow_from_nowhere"):
		_return_wait = Outlines.GONE_TIME + _BACK_GRACE
	GameEvents.camera_shake_requested.emit(0.5)
	Sfx.play(&"blast", -6.0)
	Sfx.play(&"judgement", -8.0)


func _physics_process(delta: float) -> void:
	super(delta)
	if _return_wait <= 0.0:
		return
	_return_wait -= delta
	if _return_wait <= 0.0:
		_strike_back()


## Everybody in the cone, the nearest first.
func _find_in_cone() -> Array[Foe]:
	var found: Array[Foe] = []
	var edge: float = cos(value("width", 0.8))
	for foe in LightningTargets.around(self, _place, value("reach", 10.0)):
		var offset: Vector3 = RiftSpots.flat(foe.get_position() - _place)
		if offset.length() < 1.2 or offset.normalized().dot(_way) >= edge:
			found.append(foe)
	found.sort_custom(func(one: Foe, two: Foe) -> bool:
		return one.get_position().distance_squared_to(_place) < two.get_position().distance_squared_to(_place))
	return found


func _strike(foes: Array[Foe], way: Vector3, source: StringName) -> void:
	if foes.is_empty():
		return
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 12.0))
	hit.source = source
	KiRules.find(self).open_blow(hit, _place, way)
	for foe in foes:
		foe.strike(hit, way)


func _strike_back() -> void:
	var far: Vector3 = _place + _way * value("reach", 10.0)
	var chest: Vector3 = Vector3.UP * _HEIGHT
	SpaceTear.open(self, far + chest, -_way, 3.0, 0.4)
	KiFx.punch(self, far + chest, _place + _way * 1.5 + chest, 3.2, true)
	_strike(_find_in_cone(), -_way, &"blow_from_nowhere")
	GameEvents.camera_shake_requested.emit(0.4)
	Sfx.play(&"blast", -7.0)
