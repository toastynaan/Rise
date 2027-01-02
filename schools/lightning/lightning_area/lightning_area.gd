extends LightningMove
## Lightning Aura: a dome of lightning around the player. Everyone inside it is hurt
## again and again, walks slower and is lit by the current. Nobody is stunned.
##
##   lightning_area.tres    its numbers, upgrades and forms
##   look/                  the ring on the ground and the dome
##
## Values read from the data file, besides those in LightningMove: cooldown
## (seconds between strikes), radius, slow (the share of their speed that they lose),
## and
##   touch       how many times as hard it strikes an enemy that touches the player
##   slipstream  1: while the player runs the field is a long wedge ahead
##   trip        seconds between two uses of Trip Switch. 0 is off
##   pulse       least seconds between two flashes of Second Pulse, with
##               Countercurrent. 0 is off

const _TOUCH_REACH: float = 1.15
## The wedge, in times the radius. The shader draws the same shape.
const _WEDGE_LENGTH: float = 2.6
const _STRETCH_SPEED: float = 5.0
const _SECTORS: int = 6
const _CLOSED_SECTORS: int = 5
const _CLOSED_REACH: float = 3.0
const _CLOSED_COUNT: int = 8
const _PULSE_WORTH: float = 0.7
const _PULSE_FADE: float = 3.5

var _look: FieldLook
var _stretch: float = 0.0
var _heading: Vector3 = Vector3.FORWARD
var _trip_wait: float = 0.0
var _pulse_wait: float = 0.0
var _pulse_shown: float = 0.0
## Numb enemies run through when the last pulse went out.
var _seen_passes: int = 0


func _physics_process(delta: float) -> void:
	super(delta)
	var is_running: bool = PassedEnemies.is_running(player)
	if is_running:
		_heading = Vector3(player.velocity.x, 0.0, player.velocity.z).normalized()
	var goal: float = 1.0 if is_running and is_on("slipstream") else 0.0
	_stretch = move_toward(_stretch, goal, _STRETCH_SPEED * delta)
	if _look != null:
		_look.show_shape(_get_radius() * (1.0 + _pulse_shown), _stretch, _heading)
	if value("pulse") > 0.0 and get_parent() == player.loadout:
		_watch_passes(delta)
	_trip_wait -= delta
	if value("trip") > 0.0 and _trip_wait <= 0.0 and Engine.get_physics_frames() % 10 == 0 and _is_surrounded():
		_trip()


func _on_upgraded() -> void:
	if _look == null:
		_look = FieldLook.new()
		add_child(_look)


func _activate() -> bool:
	var radius: float = _get_radius()
	var reach: float = maxf(radius, radius * _WEDGE_LENGTH * _stretch)
	var hit: HitInfo = make_strike()
	hit.slow = value("slow")
	var plain: float = hit.damage
	var has_struck: bool = false
	for foe in LightningTargets.around(self, global_position, reach):
		var offset: Vector3 = foe.get_position() - global_position
		offset.y = 0.0
		if foe.get_boss() != null:
			offset = offset.limit_length(maxf(offset.length() - foe.get_boss().radius, 0.0))
		if not _is_inside(offset, radius):
			continue
		hit.damage = plain * (value("touch") if is_on("touch") and offset.length() <= _TOUCH_REACH else 1.0)
		foe.strike(hit, Vector3.ZERO)
		has_struck = true
	if has_struck:
		Sfx.play(&"bolt", -18.0)
	return has_struck


func _is_inside(offset: Vector3, radius: float) -> bool:
	if offset.length() <= radius * lerpf(1.0, 0.6, _stretch):
		return true
	var ahead: float = offset.dot(_heading)
	var aside: float = (offset - _heading * ahead).length()
	return ahead > 0.0 and ahead <= radius * _WEDGE_LENGTH * _stretch and aside <= radius * 0.35 + ahead * 0.3


## True when enemies stand close on nearly every side.
func _is_surrounded() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null:
		return false
	var sides: Dictionary = {}
	var near: PackedInt32Array = horde.query_circle(global_position, _CLOSED_REACH)
	for index in near:
		var offset: Vector3 = horde.agents.positions[index] - global_position
		sides[int((atan2(offset.z, offset.x) / TAU + 0.5) * _SECTORS) % _SECTORS] = true
	return near.size() >= _CLOSED_COUNT and sides.size() >= _CLOSED_SECTORS


## Every charge in the field goes off at once and the ring goes numb.
func _trip() -> void:
	var horde: HordeSim = HordeSim.find(self)
	var shock: ShockRules = horde.status.shock
	_trip_wait = value("trip")
	var radius: float = maxf(_get_radius(), _CLOSED_REACH)
	shock.discharge_near(global_position, radius)
	for index in horde.query_circle(global_position, radius):
		shock.make_numb(index, true)
	LightningFx.burst(self, global_position, radius)
	LightningFx.flash(self, global_position, radius * 2.0)
	GameEvents.camera_shake_requested.emit(0.3)
	Sfx.play(&"blast", -6.0)


## Second Pulse: the field flashes to twice its size when the player runs
## through a numb enemy, and strikes everything in it once.
func _watch_passes(delta: float) -> void:
	_pulse_wait -= delta
	_pulse_shown = move_toward(_pulse_shown, 0.0, _PULSE_FADE * delta)
	var rule: CountercurrentRule = CountercurrentRule.find(self)
	if rule == null or rule.passes <= _seen_passes or _pulse_wait > 0.0:
		return
	_seen_passes = rule.passes
	_pulse_wait = value("pulse")
	_pulse_shown = 1.0
	var radius: float = _get_radius() * 2.0
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _PULSE_WORTH, 0.0)
	hit.source = &"second_pulse"
	# No charge: shock arcs lead this build already.
	hit.status = Status.Kind.NONE
	hit.is_secondary = true
	Hits.circle(self, global_position, radius, hit)
	LightningFx.burst(self, global_position, radius)
	Sfx.play(&"bolt", -6.0)


func _get_radius() -> float:
	return scaled_area(value("radius", 3.4))
