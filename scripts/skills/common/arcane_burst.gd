extends ManualSkill
## Arcane Burst, the Mage's skill. The air folds in on the point the camera
## looks at, then bursts and throws whoever stands there.
##
## Values read from the data file: cooldown, damage, radius, range, force.

const _DELAY: float = 0.28

## Seconds until the burst. 0 when none is on its way.
var _wait: float = 0.0
var _place: Vector3 = Vector3.ZERO


func _on_pressed() -> void:
	_place = SkillAim.get_ground_point(player, value("range", 18.0))
	_wait = _DELAY
	VoidFx.implode(self, _place + Vector3.UP, _get_radius())
	Sfx.play(&"spell")
	start_cooldown()


func _physics_process(delta: float) -> void:
	super(delta)
	if _wait <= 0.0:
		return
	_wait -= delta
	if _wait <= 0.0:
		_burst()


func _burst() -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 12.0))
	hit.throws = true
	hit.lift = 0.9
	Hits.circle(self, _place, _get_radius(), hit)
	VoidFx.ring(self, _place, _get_radius())
	LightningFx.flash(self, _place + Vector3.UP, _get_radius() * 1.6)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"blast", -3.0)


func _get_radius() -> float:
	return value("radius", 4.0) * player.stats.get_area_multiplier()
