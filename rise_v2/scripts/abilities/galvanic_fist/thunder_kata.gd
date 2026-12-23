extends Ability
## Thunder Kata (Galvanic Fist, Ki + Lightning). Enemies near the player are
## Shocked and made to perform a form together: a punch ahead, left, right and
## behind, half a second apart. Each hits whoever stands there. Their charge
## stays for the player's next heavy blow. Bosses do not take part.
##
## Values read from the data file: damage, cooldown, most (pupils), radius,
## status_time, status_power (damage of the arc).

const _BEATS: int = 4
const _GAP: float = 0.5
const _FIRST_WAIT: float = 0.3
## Ahead, left, right, behind.
const _TURNS: Array[float] = [0.0, PI * 0.5, -PI * 0.5, PI]

var _pupils: Array[Foe] = []
var _facing: Vector3
var _beat: int = _BEATS
var _wait: float = 0.0


func get_pupil_count() -> int:
	return _pupils.size()


func _physics_process(delta: float) -> void:
	super(delta)
	if _beat >= _BEATS:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait += _GAP
		_punch_together(_facing.rotated(Vector3.UP, _TURNS[_beat]))
		_beat += 1
		if _beat >= _BEATS:
			_pupils.clear()


func _activate() -> bool:
	var rule: GalvanicFistRule = GalvanicFistRule.find(self)
	var horde: HordeSim = HordeSim.find(self)
	if rule == null or rule.punches == null or _beat < _BEATS or player.offense.double_share > 0.0:
		return false
	var near: Array[Foe] = []
	for index in horde.query_circle(global_position, scaled_area(value("radius", 9.0))):
		if horde.agents.healths[index] > 0.0:
			near.append(Foe.from_swarm(horde, index))
	if near.is_empty():
		return false
	var place: Vector3 = global_position
	near.sort_custom(func(one: Foe, two: Foe) -> bool:
		return one.get_position().distance_squared_to(place) < two.get_position().distance_squared_to(place))
	_pupils = near.slice(0, int(value("most", 20.0)))
	var charge: HitInfo = make_hit(HitInfo.Kind.BLUNT, 0.0, 0.0)
	for foe in _pupils:
		horde.status.shock.shock_foe(foe, charge.status_time, charge.status_power)
		horde.bodies.hold(foe.get_index(), _FIRST_WAIT + _GAP * _BEATS, 0.0)
	_facing = player.get_facing_direction()
	_beat = 0
	_wait = _FIRST_WAIT
	KiFx.ring(self, global_position, scaled_area(value("radius", 9.0)) * 0.55)
	Sfx.play(&"spell", -5.0)
	return true


func _punch_together(way: Vector3) -> void:
	var rule: GalvanicFistRule = GalvanicFistRule.find(self)
	if rule == null:
		return
	var damage: float = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0).damage
	for foe in _pupils:
		rule.punches.throw(foe, way, damage, definition.id)
	Sfx.play(&"cleave", -7.0)
