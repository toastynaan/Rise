class_name ForceWell
extends WellField
## The well of a Force Crush. In its better forms light enemies inside float off the floor. When it closes
## they drop, are flung at the toughest enemy near, or fall into the sky.
##
## Made in code by force_crush.gd. Its look is in look/crush_look.gd. Set the values below as well
## as those of WellField.

const _MAX_FLOATING: int = 40
const _FLOAT_LOW: float = 0.8
const _FLOAT_HIGH: float = 2.6
## Each body held makes all of them land this much harder.
const _CROWD_BONUS: float = 0.04
const _SLING_RANGE: float = 18.0
const _SLING_TIME: float = 0.6
const _SLING_RADIUS: float = 2.6
const _SLING_SPREAD: float = 1.4

## Damage of the drop. 0 for a well that does not float anything.
var drop_damage: float = 0.0
## The hit of one body that is flung or falls. The group lands as one hit
## of this for each body. Null for a well that only drops them.
var landing_hit: HitInfo
## Falling Sky: what it holds falls upward first.
var falls_up: bool = false
var source: StringName = &""
## Thresher: the cut of its swords. Null for a well that does not turn.
var thresh_hit: HitInfo
## Beating Heart: the hit of one beat. Null for a well without a heart.
var beat_hit: HitInfo

## Furnace Heart: the blast of a heart without fire. Null for a well that
## swallows none.
var furnace_hit: HitInfo

## Serials of the bodies in the air.
var _floating: Dictionary = {}
var _swirl: WellSwirl
var _thresher: Thresher
var _heart: BeatingHeart
var _furnace: FurnaceHeart
var _full_pull: float = 0.0


func _ready() -> void:
	super()
	if thresh_hit != null:
		_thresher = Thresher.new()
		_thresher.setup(radius, thresh_hit)
		add_child(_thresher)
	if beat_hit != null:
		_full_pull = pull_speed
		_heart = BeatingHeart.new()
		_heart.hit = beat_hit
		_heart.radius = radius
		add_child(_heart)
	if furnace_hit != null:
		_furnace = FurnaceHeart.new()
		_furnace.hit = furnace_hit
		_furnace.radius = radius
		add_child(_furnace)


func _physics_process(delta: float) -> void:
	if drop_damage > 0.0 and _horde != null:
		_float_bodies()
	if _heart != null:
		pull_speed = _full_pull * _heart.get_pull()
	if _furnace != null and _horde != null:
		_furnace.step(_horde, _get_held(), delta)
	super(delta)
	if _thresher != null and _time_left > 0.0 and _horde != null:
		_thresher.step(_horde, _get_held(), delta)


func _process(delta: float) -> void:
	if _thresher != null:
		_swirl.rotate_y(-delta * 3.0)
	_swirl.set_life(duration - _time_left, _time_left)


func _add_visual() -> void:
	_swirl = CrushLook.new()
	_swirl.radius = radius
	add_child(_swirl)


func _float_bodies() -> void:
	if _floating.size() >= _MAX_FLOATING:
		return
	var agents: HordeAgents = _horde.agents
	for index in _horde.query_circle(global_position, radius):
		var serial: int = agents.serials[index]
		if _floating.has(serial) or _horde.is_agent_heavy(index) or agents.throw_marks[index] != 0:
			continue
		_floating[serial] = true
		_horde.bodies.hang(index, randf_range(_FLOAT_LOW, _FLOAT_HIGH), _time_left + 0.1, drop_damage, source)
		if _floating.size() >= _MAX_FLOATING:
			return


func _close() -> void:
	ForceFx.burst(self, global_position, radius * 0.8)
	var held: Array[int] = _get_held()
	if landing_hit == null or held.is_empty():
		for serial in held:
			var index: int = _horde.agents.find(serial)
			_horde.agents.impact_damages[index] = drop_damage * (1.0 + _CROWD_BONUS * held.size())
			_horde.agents.impact_radii[index] = 0.0
		super()
		if _furnace != null:
			_furnace.go_off(true)
		return
	# The blast must not scatter the bodies that are about to be thrown.
	if release_hit != null:
		release_hit.throws = false
		release_hit.force = 0.0
	super()
	if _furnace != null:
		_furnace.go_off(false)
	if falls_up:
		_start_sky(held)
	else:
		_fling(held)


## Serials of the bodies that are still inside.
func _get_held() -> Array[int]:
	var held: Array[int] = []
	for serial: int in _floating:
		var index: int = _horde.agents.find(serial)
		if index != -1 and _horde.bodies.has(index, HordeBodies.Flag.HANGING):
			held.append(serial)
	return held


func _fling(held: Array[int]) -> void:
	var target: Vector3 = FallingSky.find_target(self, global_position, _SLING_RANGE, radius)
	if not Targeting.found(target):
		target = global_position
	var thrown: int = _horde.bodies.force.lob_group(held, target, _SLING_SPREAD, drop_damage, source, _SLING_TIME)
	FallingSky.book_landing(self, target, _SLING_TIME, landing_hit, thrown, _SLING_RADIUS)
	SummonThrows.join(self, global_position, radius, target, _SLING_TIME)
	ForceFx.beam(self, global_position + Vector3.UP * 1.6, target + Vector3.UP, 0.2)
	Sfx.play(&"grasp")


func _start_sky(held: Array[int]) -> void:
	var sky: FallingSky = FallingSky.new()
	sky.landing_hit = landing_hit
	sky.drop_damage = drop_damage
	sky.source = source
	# Take in the bodies around the well as well.
	for serial in _horde.bodies.force.pick_light(global_position, radius * 1.4, _MAX_FLOATING):
		if held.size() < _MAX_FLOATING and serial not in held:
			held.append(serial)
	sky.bodies = held
	Level.of(self).add_child(sky)
	sky.global_position = global_position
