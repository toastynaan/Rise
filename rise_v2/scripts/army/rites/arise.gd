class_name Arise
extends ArmyRite
## Arise, the Necromancer's Mythic step. The strongest heavy enemy, elite
## or adventurer the player has killed on this floor stands up as a
## shadow and serves until it falls. One at a time. A floor guardian never
## does.

const _GUARDIAN_GROUP: StringName = &"guardian"
## Seconds between a death and the rising, and before the next one after
## a champion falls.
const _DELAY: float = 1.2
const _NEXT_WAIT: float = 8.0
## An enemy this much stronger than the champion takes its place.
const _REPLACES: float = 1.6
const _HEALTH_SCALE: float = 1.5
const _DAMAGE_PER_CONTACT: float = 1.6
const _BOSS_DAMAGE: float = 45.0
## The champion rises where it died if that is this close, in meters.
const _RISE_RANGE: float = 18.0

class Fallen:
	extends RefCounted
	var strength: float = 0.0
	var damage: float = 0.0
	var position: Vector3
	var body_scale: float = 1.5

var _best: Fallen
var _champion: Summon
var _champion_strength: float = 0.0
var _wait: float = 0.0
var _tick: int = 0


func on_kill(death: DeathInfo) -> void:
	if death.type.is_heavy and army.has_trait(&"arise"):
		_remember(death.type.max_health * army.horde.health_scale, death.type.contact_damage * _DAMAGE_PER_CONTACT, death.position, death.body_scale)


func step(delta: float) -> void:
	if not army.has_trait(&"arise"):
		return
	_tick += 1
	if _tick % 30 == 0:
		_watch_bosses()
	_wait = maxf(_wait - delta, 0.0)
	if _champion != null and not _champion.is_alive():
		_champion = null
		_champion_strength = 0.0
		_wait = _NEXT_WAIT
	if _best == null or _wait > 0.0:
		return
	if _champion != null:
		if _best.strength < _champion_strength * _REPLACES:
			return
		_champion.health = 0.0
	_raise(_best)
	_best = null


func _remember(strength: float, damage: float, position: Vector3, body_scale: float) -> void:
	if _best != null and _best.strength >= strength:
		return
	if _best == null and _champion == null:
		_wait = maxf(_wait, _DELAY)
	_best = Fallen.new()
	_best.strength = strength
	_best.damage = damage
	_best.position = position
	_best.body_scale = body_scale


func _raise(fallen: Fallen) -> void:
	var place: Vector3 = fallen.position
	if place.distance_to(army.player.global_position) > _RISE_RANGE:
		place = army.recruiter.pick_spot()
	var summon: Summon = army.raise_champion(place)
	if summon == null:
		return
	# The champion has the size and the strength it had in life.
	summon.type = summon.type.duplicate() as SummonType
	summon.type.body_scale = fallen.body_scale
	summon.type.radius = 0.36 * fallen.body_scale
	summon.type.contact_damage = fallen.damage
	summon.size = fallen.body_scale
	summon.body.radius = summon.type.radius
	summon.max_health = fallen.strength * _HEALTH_SCALE * army.player.stats.get_summon_health_multiplier()
	summon.health = summon.max_health
	_champion = summon
	_champion_strength = fallen.strength
	GraveFlash.spawn(Level.of(army), place, 4.0, 1.4)
	army.sprouts.hands(place, 1.4, 9, 0.8, 1.1)
	GameEvents.camera_shake_requested.emit(0.35)
	Sfx.play(&"boss_roar", -4.0)


## Adventurers are nodes, so their deaths are heard one by one.
func _watch_bosses() -> void:
	for boss in Hits.get_big_enemies(army):
		if not boss.is_in_group(_GUARDIAN_GROUP) and not boss.died.is_connected(_on_boss_died):
			boss.died.connect(_on_boss_died)


func _on_boss_died(boss: BigEnemy) -> void:
	_remember(boss.health.max_health * 0.5, _BOSS_DAMAGE, boss.global_position, boss.body_scale)
