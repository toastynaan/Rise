class_name HeartbeatRule
extends TraitRule
## The rule of the Heartbeat Fusion (Blood + Ki). Runs while the player has
## the "heartbeat" trait. See BloodRules.
##
## The player's heart beats aloud. Each beat wounds up to MOST enemies within
## REACH. It beats every SLOW seconds at full health and every FAST seconds at
## LOW health or less.
##
##   HeartbeatRule.find(self)   null without the Fusion
##   beat                       the heart has beaten. Comes after its hits
##   claim_punch()              true once after each beat (Racing Fists)
##   beat_now()                 one beat more
##   second                     the heart that beats along. See HeartInFoe

signal beat

const SOURCE: StringName = &"heartbeat"
const REACH: float = 3.0
const MOST: int = 15
const SLOW: float = 1.5
const FAST: float = 0.5
const LOW: float = 0.3
const _GROUP: String = "heartbeat_rule"
const _DAMAGE: float = 4.0
## Two hearts further apart than this strike nobody between them.
const _LONGEST_LINE: float = 14.0
const _LINE_WIDTH: float = 1.0
const _CHEST: Vector3 = Vector3(0.0, 1.15, 0.0)

var second: HeartInFoe
## Beats so far, counted for tests.
var beat_count: int = 0

var _wait: float = SLOW
var _is_loaded: bool = false
var _light: OmniLight3D


static func find(source: Node) -> HeartbeatRule:
	return source.get_tree().get_first_node_in_group(_GROUP) as HeartbeatRule


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _on_horde_ready() -> void:
	_light = OmniLight3D.new()
	_light.light_color = BloodLook.LIGHT
	_light.light_specular = 0.2
	_light.omni_range = 4.0
	_light.light_energy = 0.0
	add_child(_light)


func _end() -> void:
	if is_instance_valid(second):
		second.queue_free()


## Seconds between two beats at the player's present health.
func get_gap() -> float:
	return lerpf(FAST, SLOW, clampf(inverse_lerp(LOW, 1.0, player.health.get_ratio()), 0.0, 1.0))


func claim_punch() -> bool:
	var was_loaded: bool = _is_loaded
	_is_loaded = false
	return was_loaded


## The place of the second heart, or INF.
func get_second_place() -> Vector3:
	return second.get_place() if is_instance_valid(second) else Vector3.INF


func beat_now() -> void:
	_wait = get_gap()
	_is_loaded = true
	beat_count += 1
	var here: Vector3 = player.global_position
	_wound(LightningTargets.around(self, here, REACH), here)
	_show_beat(here, REACH)
	var there: Vector3 = get_second_place()
	if there.is_finite():
		_wound(LightningTargets.around(self, there, REACH), there)
		_show_beat(there, REACH)
		second.squeeze()
		if here.distance_to(there) <= _LONGEST_LINE:
			_beat_between(here, there)
	_flare()
	Sfx.play(&"grasp", -11.0)
	beat.emit()


## Those in the space between the two hearts feel both, however far apart
## they are.
func _beat_between(here: Vector3, there: Vector3) -> void:
	BloodFx.tendril(self, here + _CHEST, there + _CHEST, 0.09)
	var between: Array[Foe] = LightningTargets.along(self, here, there, _LINE_WIDTH, {})
	for place: Vector3 in [here, there]:
		_wound(between.filter(func(foe: Foe) -> bool: return RiftSpots.flat_distance(foe.get_position(), place) > REACH), place)


func _wound(foes: Array[Foe], from: Vector3) -> void:
	if foes.is_empty():
		return
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, _DAMAGE, 0.0, Schools.School.BLOOD)
	hit.source = SOURCE
	hit.is_secondary = true
	for n in mini(foes.size(), MOST):
		var foe: Foe = foes[n]
		foe.strike(hit, RiftSpots.flat(foe.get_position() - from).normalized())
		# So many white flashes at every beat would hide the crowd.
		if foe.get_index() != -1:
			horde.agents.flash_times[foe.get_index()] = 0.0


func _step(delta: float) -> void:
	_wait = minf(_wait - delta, get_gap())
	if _wait <= 0.0 and not player.health.is_dead():
		beat_now()


func _show_beat(place: Vector3, reach: float) -> void:
	BloodFx.ring(self, place, reach)


func _flare() -> void:
	if _light == null:
		return
	_light.global_position = player.global_position + _CHEST
	var tween: Tween = create_tween()
	tween.tween_property(_light, "light_energy", 1.5, 0.05)
	tween.tween_property(_light, "light_energy", 0.0, 0.25)
