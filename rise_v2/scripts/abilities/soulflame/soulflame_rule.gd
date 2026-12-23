class_name SoulflameRule
extends TraitRule
## The rule of the Soulflame Fusion (Fire + Soul). Runs while the player has
## the "soulflame" trait. See FireRules.
##
## An enemy that dies Burning leaves a blue wisp that follows the player,
## twelve at most. When a Soul ability fires, all of them fly out and hunt,
## at most once every SEND_EVERY seconds. See BlueWisps.
##
## `take_wisp` lists those who are asked first about each new wisp:
## func(place: Vector3) -> bool. One that returns true keeps it. Blue Hearth
## uses it.

const SOURCE: StringName = &"soulflame"
const SEND_EVERY: float = 6.0
const _GROUP: String = "soulflame_rule"
const _DAMAGE: float = 15.0
const _BURN_TIME: float = 3.0
const _BURN_POWER: float = 4.0

var take_wisp: Array[Callable] = []
## Volleys sent, counted for tests.
var sent_count: int = 0

var _wait: float = 0.0
var _wants_to_send: bool = false
var _wisps: BlueWisps


static func find(source: Node) -> SoulflameRule:
	return source.get_tree().get_first_node_in_group(_GROUP) as SoulflameRule


## The hit of one hunting wisp, `scale` times.
static func make_hit(player: PlayerController, scale: float = 1.0) -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, _DAMAGE * scale, 0.0, Schools.School.FIRE)
	hit.source = SOURCE
	hit.is_secondary = true
	player.offense.add_status(hit, Status.Kind.BURNING, _BURN_TIME, _BURN_POWER)
	return hit


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _on_horde_ready() -> void:
	horde.agent_killed.connect(_on_killed)
	player.offense.after_fire.append(_on_fired)
	_wisps = BlueWisps.of(self)
	_wisps.make_hit = make_hit.bind(player)


func _end() -> void:
	horde.agent_killed.disconnect(_on_killed)
	player.offense.after_fire.erase(_on_fired)
	if is_instance_valid(_wisps):
		_wisps.clear()


func _on_killed(death: DeathInfo) -> void:
	if death.statuses & Status.flag(Status.Kind.BURNING):
		give_wisp(death.position)


## A wisp is born at `place`.
func give_wisp(place: Vector3) -> void:
	for taker in take_wisp:
		if taker.call(place):
			return
	if _wisps.born(place):
		BlueFire.of(self).rise(place, 0.6, 1.6, 0.45)


func _on_fired(ability: Ability) -> void:
	if ability.definition.school == Schools.School.SOUL and player.offense.double_share <= 0.0:
		_wants_to_send = true


func _step(delta: float) -> void:
	_wait -= delta
	if not _wants_to_send:
		return
	_wants_to_send = false
	if _wait > 0.0 or _wisps.count() == 0:
		return
	if LightningTargets.nearest(self, player.global_position, 16.0) == null:
		return
	_wait = SEND_EVERY
	sent_count += 1
	_wisps.send_all()
	BlueFire.of(self).flash(player.global_position, 9.0)
	Sfx.play(&"spell", -5.0)
