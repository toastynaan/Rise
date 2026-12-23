extends Ability
## Hundred Pulse (Blood + Ki). Ten beats at once, each wider than the last.
## The crowd is hit from the inside outward, and whoever stands close feels
## most of them. The second heart beats along.
##
## Values read from the data file: damage (of one beat), cooldown, radius (of
## the last beat), beats, force.

const _GAP: float = 0.055
## It waits for enemies this close, as a share of its radius.
const _TRIGGER_SHARE: float = 0.55
const _MOST_PER_BEAT: int = 60

var _beats_left: int = 0
var _wait: float = 0.0
var _place: Vector3


func _activate() -> bool:
	var reach: float = scaled_area(value("radius", 8.0))
	if not Targeting.found(Targeting.nearest_touching(self, global_position, reach * _TRIGGER_SHARE)):
		return false
	_beats_left = _count()
	_wait = 0.0
	_place = global_position
	BloodFx.mist(self, _place + Vector3.UP * 0.4, 1.2)
	GameEvents.camera_shake_requested.emit(0.3)
	var rule: HeartbeatRule = HeartbeatRule.find(self)
	if rule != null and player.offense.double_share <= 0.0:
		rule.beat_now()
	return true


func _physics_process(delta: float) -> void:
	super(delta)
	if _beats_left <= 0:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait += _GAP
	var number: int = _count() - _beats_left + 1
	_beats_left -= 1
	var radius: float = scaled_area(value("radius", 8.0)) * number / _count()
	_beat(_place, radius)
	var rule: HeartbeatRule = HeartbeatRule.find(self)
	if rule != null and rule.get_second_place().is_finite():
		_beat(rule.get_second_place(), radius)
	Sfx.play(&"impact", -8.0)


func _beat(place: Vector3, radius: float) -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 1.5))
	var struck: Array[Foe] = LightningTargets.around(self, place, radius)
	for n in mini(struck.size(), _MOST_PER_BEAT):
		struck[n].strike(hit, RiftSpots.flat(struck[n].get_position() - place).normalized())
		# Ten flashes in a row would turn the whole crowd white.
		var index: int = struck[n].get_index()
		if index != -1:
			HordeSim.find(self).agents.flash_times[index] = 0.0
	BloodFx.ring(self, place, radius)


func _count() -> int:
	return maxi(int(value("beats", 10.0)), 1)
