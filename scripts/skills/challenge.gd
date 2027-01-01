extends ManualSkill
## Challenge, the Bulwark's skill. It Brands everyone within 14 m, and normal
## enemies rush the player at double speed. For three seconds the barrier drains
## but cannot break. Then it always breaks, in one huge wave that is stronger
## for each blow it took. If the player is Broken the call still works, and the
## wave is half as strong.
##
## With the "three_times_over" trait (Legendary) the wave goes out three times,
## each one wider.
##
## Values read from the data file: cooldown, reach, time, damage, per_blow (the
## share each blow adds), radius, wider, force.

const _RUSH: float = 2.0
const _RUSH_TIME: float = 4.0
const _WAVE_GAP: float = 0.35
const _WEAK: float = 0.5
const _MOST_BLOWS: int = 12

var _left: float = 0.0
var _first_blow: int = 0
var _was_broken: bool = false


func is_calling() -> bool:
	return _left > 0.0


func _on_pressed() -> void:
	var here: Vector3 = player.global_position
	var horde: HordeSim = HordeSim.find(self)
	var aegis: AegisRules = AegisRules.find(self)
	for foe in LightningTargets.around(self, here, value("reach", 14.0)):
		AegisBrand.put(horde, foe)
		if foe.get_index() != -1 and not horde.is_agent_heavy(foe.get_index()):
			aegis.set_pace(foe.get_index(), _RUSH, _RUSH_TIME)
	_left = value("time", 3.0)
	_first_blow = player.barrier.blow_count
	_was_broken = not player.barrier.is_up()
	if not _was_broken:
		player.barrier.hold(_left + 0.1)
	AegisFx.ring(self, here, value("reach", 14.0))
	AegisFx.ring(self, here, value("reach", 14.0) * 0.5)
	BrandView.pulse()
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"boss_roar", -6.0)
	start_cooldown()


func _physics_process(delta: float) -> void:
	super(delta)
	if _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0:
		_burst()


func _burst() -> void:
	var blows: int = clampi(player.barrier.blow_count - _first_blow, 0, _MOST_BLOWS)
	var strength: float = 1.0 + value("per_blow", 0.25) * blows
	if _was_broken:
		strength *= _WEAK
	else:
		player.barrier.break_now(definition.id, false)
	_send_wave(value("radius", 7.0), strength)
	if not player.traits.has(&"three_times_over"):
		return
	for n in [1, 2]:
		var radius: float = value("radius", 7.0) + value("wider", 3.0) * n
		get_tree().create_timer(_WAVE_GAP * n, false, true).timeout.connect(_send_wave.bind(radius, strength))


func _send_wave(radius: float, strength: float) -> void:
	if not is_inside_tree():
		return
	radius *= player.stats.get_area_multiplier()
	var here: Vector3 = player.global_position
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * strength, value("force", 13.0))
	hit.throws = true
	Hits.circle(self, here, radius, hit)
	AegisFx.ring(self, here, radius)
	AegisFx.ring(self, here, radius * 0.7)
	DustClouds.puff(self, here, 1.8)
	Destruction.blast(get_tree(), here, radius * 0.6, 20.0)
	GameEvents.camera_shake_requested.emit(0.6)
	HitStop.stop(0.05)
	Sfx.play(&"judgement", -2.0)
