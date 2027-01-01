class_name WhiteCraneRule
extends TraitRule
## The rule of the White Crane Fusion (Ki + Frost). Runs while the player has
## the "white_crane" trait. See FrostRules.
##
## In the air, the player kicks off a Frozen or Brittle enemy: a heavy blow on
## it, and a flight to where they look. They come down on another one and kick
## again. After MOST kicks without touching the floor they must stay on it for
## REST seconds. Each enemy can be kicked once for each time it is iced.
##
## In flight the normal swarm does not strike the player. Arrows and the
## attacks of bosses still reach them.
##
##   WhiteCraneRule.find(self)   null without the Fusion
##   kicked                      the player has kicked off a foe
##   kick(foe)                   a kick, wherever the player is
##   start_again()               the count of kicks begins again
##   fly(8.0)                    a flight that is no kick
##   get_kicks()                 kicks since the player was last on the floor
##
## CraneFlight works out the flight. This script moves the player as one of the `movers` of SkillSlots. A skill that is
## in use goes first and ends a flight.
##
## Trait handled here: white_road (each kick freezes up to three ahead).

signal kicked(foe: Foe, way: Vector3)

const SOURCE: StringName = &"white_crane"
const FARTHEST: float = 8.0
const MOST: int = 6
const REST: float = 2.0
const _GROUP: String = "white_crane_rule"
const _DAMAGE: float = 34.0
const _FORCE: float = 9.0
const _CATCH_HEIGHT: float = 0.9
const _CALM_REACH: float = 3.0
const _CALM_TIME: float = 0.35
const _ROAD: Array[float] = [3.5, 6.5, 9.5]
const _ROAD_FREEZE: float = 3.0
const _PERCH_REACH: float = 1.5

## All kicks so far, for tests.
var kick_count: int = 0

var _kicks: int = 0
var _rest_left: float = 0.0
var _targets: KickTargets
var _wings: CraneWings
var _flight: CraneFlight
var _input: PlayerInput


static func find(source: Node) -> WhiteCraneRule:
	return source.get_tree().get_first_node_in_group(_GROUP) as WhiteCraneRule


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _on_horde_ready() -> void:
	_flight = CraneFlight.new(player)
	_targets = KickTargets.new(horde, player)
	player.skills.movers.append(self)
	_input = player.get_node("Input") as PlayerInput
	_input.jump_pressed.connect(_on_jump)
	_wings = CraneWings.new()
	_wings.player = player
	add_child(_wings)


func _end() -> void:
	player.skills.movers.erase(self)
	_input.jump_pressed.disconnect(_on_jump)


func is_flying() -> bool:
	return _flight != null and _flight.state == CraneFlight.State.FLY


func is_perched() -> bool:
	return _flight != null and _flight.state == CraneFlight.State.PERCH


func get_kicks() -> int:
	return _kicks


## True if the count is full and the player has not stood long enough yet.
func is_tired() -> bool:
	return _rest_left > 0.0


func start_again() -> void:
	_kicks = 0
	_rest_left = 0.0


# What SkillSlots asks of a mover.

func ignores_crowd() -> bool:
	return _flight.state != CraneFlight.State.FREE


func blocks_jump() -> bool:
	return _flight.state != CraneFlight.State.FREE


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if player.skills.is_skill_moving():
		_flight.stop()
	elif is_perched() and _flight.has_stood_enough():
		_leap_off()
	return _flight.steer(velocity, delta)


func after_move(on_floor: bool) -> void:
	if player.skills.is_skill_moving() or is_perched():
		return
	if on_floor:
		_touch_floor()
		return
	# On the way up from a kick it must first get clear of the enemy.
	if _flight.is_rising() or _land_on_perch() or is_tired():
		return
	var foe: Foe = _targets.find_below()
	if foe != null:
		kick(foe)


func _step(_delta: float) -> void:
	_wings.is_open = is_flying()
	if ignores_crowd() and Engine.get_physics_frames() % 6 == 0:
		_calm_crowd()
	if Engine.get_physics_frames() % 12 == 0:
		_targets.forget_thawed()


func kick(foe: Foe) -> void:
	var place: Vector3 = foe.get_position()
	_targets.kicked[foe.get_key()] = true
	_kicks += 1
	kick_count += 1
	if _kicks >= MOST:
		_rest_left = REST
	fly(FARTHEST)
	var hit: HitInfo = KiRules.find(self).make_hit(SOURCE, _DAMAGE, _FORCE)
	KiRules.find(self).open_blow(hit, player.global_position, _flight.way)
	# The body is driven back the other way.
	foe.strike(hit, -_flight.way)
	if player.traits.has(&"white_road"):
		_freeze_road()
	FrostFx.burst(self, place + Vector3.UP, 1.3)
	KiFx.ring(self, place + Vector3.UP * 1.2, 1.1)
	IceShatter.throw(self, place + Vector3.UP * 1.3, 4, -_flight.way * 5.0 + Vector3.UP * 2.0, 0.4)
	GameEvents.camera_shake_requested.emit(0.15)
	Sfx.play(&"impact", -5.0)
	Sfx.play(&"dash", -9.0)
	for ability in player.loadout.get_abilities():
		if ability.is_on("feathers"):
			WhiteFeathers.throw(ability, player.global_position, _flight.way)
	kicked.emit(foe, _flight.way)


## A flight of up to `distance` meters the way the player looks. It bends
## toward an iced enemy that stands near that way.
func fly(distance: float) -> void:
	var look: Vector3 = SkillAim.get_flat_direction(player)
	var next: Foe = _targets.find_next(distance, look)
	if next != null:
		_flight.start(next.get_position(), _CATCH_HEIGHT)
		return
	var target: Vector3 = player.global_position + look * distance
	target.y = horde.nav.height_at(target)
	_flight.start(target, 0.0)


func _touch_floor() -> void:
	if _flight.is_rising():
		return
	if is_flying():
		_flight.stop()
		DustClouds.puff(self, player.global_position, 0.5)
	if _rest_left > 0.0:
		_rest_left -= get_physics_process_delta_time()
	if _rest_left <= 0.0:
		_kicks = 0


func _calm_crowd() -> void:
	for index in horde.query_circle(player.global_position, _CALM_REACH):
		horde.agents.attack_cooldowns[index] = maxf(horde.agents.attack_cooldowns[index], _CALM_TIME)


## The Road Makes Itself.
func _freeze_road() -> void:
	var skip: Dictionary = _targets.kicked.duplicate()
	for out in _ROAD:
		var foe: Foe = LightningTargets.nearest(self, player.global_position + _flight.way * out, 1.8, skip)
		if foe == null:
			continue
		skip[foe.get_key()] = true
		freeze(foe, _ROAD_FREEZE)


func is_iced(foe: Foe) -> bool:
	return _targets.is_iced(foe)


## Freezes an enemy, or turns a heavy one or a boss Brittle.
func freeze(foe: Foe, seconds: float) -> bool:
	seconds *= player.stats.get_duration_multiplier()
	if foe.get_index() != -1:
		return horde.status.ice.freeze(foe.get_index(), seconds)
	return foe.is_alive() and horde.status.ice.freeze_boss(foe.get_boss(), seconds)


# The Perch.

func _land_on_perch() -> bool:
	var perch: Perch = Perch.find(self)
	if perch == null or not perch.can_be_used() or RiftSpots.flat_distance(perch.global_position, player.global_position) > _PERCH_REACH:
		return false
	_flight.stand_on(perch)
	Sfx.play(&"grasp", -7.0)
	return true


func _leap_off() -> void:
	if is_instance_valid(_flight.perch):
		_targets.kicked[_flight.perch.get_key()] = true
	_flight.stop()
	fly(FARTHEST)
	Sfx.play(&"dash", -7.0)


func _on_jump() -> void:
	if is_perched():
		_flight.leave_perch()
