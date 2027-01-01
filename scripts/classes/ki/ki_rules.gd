class_name KiRules
extends BladeRules
## The rules of the Ki school on the player's side: heavy blows, the moments
## in which nothing can hurt the player, and Ki's passives and class steps.
##
## Add as a child of Player, named "KiRules". It expects a sibling named
## "Traits". A trait listed in KI_RULES has a script that lives here as a
## child node while the player has it.
##
##   var ki: KiRules = KiRules.find(self)
##   ki.open_blow(hit, place, way)   makes `hit` a heavy blow. Call it before
##                                   the hit is dealt
##   ki.heavy_landed                 one heavy blow has struck somebody. Comes
##                                   one tick later. See HeavyBlow
##   ki.punched                      any fist of the player's own has struck
##   ki.try_safe(0.2)                nothing can hurt the player for so long.
##                                   false if the last time was too recent
##   ki.get_punch_damage()           what one normal punch is worth
##
## Only direct hits are heavy: never a side effect, nor the hit of a double.
##
## A heavy blow on a Ruptured boss rings out and hurts the swarm around it,
## at most once a second.
##
## Handled elsewhere: pressure_points in StatusTraits; dragon_returns in
## rising_dragon.gd; eight_shadows in vanishing_fist.gd.

signal heavy_landed(blow: HeavyBlow)
signal punched(place: Vector3, way: Vector3)

const KI_RULES: Dictionary = {
	&"step_in": preload("res://scripts/classes/ki/step_in.gd"),
	&"through_the_body": preload("res://scripts/classes/ki/through_the_body.gd"),
	&"one_at_a_time": preload("res://scripts/classes/ki/one_at_a_time.gd"),
	&"slip": preload("res://scripts/classes/ki/slip.gd"),
	&"half_a_beat_late": preload("res://scripts/classes/ki/half_a_beat_late.gd"),
	&"never_stand_still": preload("res://scripts/classes/ki/never_stand_still.gd"),
	&"space_between_blows": preload("res://scripts/classes/ki/space_between_blows.gd"),
	&"galvanic_fist": preload("res://scripts/abilities/galvanic_fist/galvanic_fist_rule.gd"),
	&"vanishing_blow": preload("res://scripts/abilities/vanishing_blow/vanishing_blow_rule.gd"),
	&"borrowed_strength": preload("res://scripts/abilities/borrowed_strength/borrowed_strength_rule.gd"),
	&"empty_sword": preload("res://scripts/abilities/empty_sword/empty_sword_rule.gd"),
	&"rebound": preload("res://scripts/abilities/rebound/rebound_rule.gd"),
	&"hollow_fist": preload("res://scripts/abilities/hollow_fist/hollow_fist_rule.gd"),
}
const _CONE_LENGTH: float = 5.0
const _DRUM_RADIUS: float = 4.0
const _PUNCH_DAMAGE: float = 7.0
const _FLURRY: StringName = &"flurry"

var _horde: HordeSim
var _open: Array[HeavyBlow] = []
var _safe_again: int = 0
## The tick from which each boss rings again, by instance id.
var _drum_ticks: Dictionary = {}

@onready var _body: PlayerController = get_parent() as PlayerController


static func find(node: Node) -> KiRules:
	var player: PlayerController = PlayerController.find(node)
	return player.get_node_or_null("KiRules") as KiRules if player != null else null


func _get_rules() -> Dictionary:
	return KI_RULES


func open_blow(hit: HitInfo, place: Vector3, way: Vector3) -> HeavyBlow:
	var blow: HeavyBlow = HeavyBlow.new()
	blow.hit = hit
	blow.origin = place
	blow.way = way
	if not hit.is_secondary:
		hit.is_heavy_blow = true
		_open.append(blow)
	return blow


## `is_free` is for a movement or class skill, which has no such limit.
func try_safe(seconds: float, is_free: bool = false) -> bool:
	if seconds <= 0.0 or _body.offense.double_share > 0.0:
		return false
	var now: int = Engine.get_physics_frames()
	if not is_free:
		if now < _safe_again:
			return false
		_safe_again = now + ceili(seconds * Engine.physics_ticks_per_second) * 2
	_body.health.block_damage_for(seconds)
	return true


## A fist of the player's own has struck. A double's do not count.
func note_punch(place: Vector3, way: Vector3) -> void:
	if _body.offense.double_share <= 0.0:
		punched.emit(place, way)


func get_punch_damage() -> float:
	for ability in _body.loadout.get_abilities():
		if ability.definition.id == _FLURRY:
			return ability.value("damage", _PUNCH_DAMAGE)
	return _PUNCH_DAMAGE


## A finished Ki hit of the player's own, for a class step.
func make_hit(source: StringName, damage: float, force: float = 0.0) -> HitInfo:
	var hit: HitInfo = _body.offense.make_hit(HitInfo.Kind.BLUNT, damage, force, Schools.School.KI)
	hit.source = source
	return hit


## True if every direct Ki hit is a heavy blow.
func is_all_heavy() -> bool:
	return _traits.has(&"every_breath_a_blow")


func _physics_process(_delta: float) -> void:
	if _horde == null:
		_listen()
		return
	var ruptures: RuptureRules = _horde.status.ruptures
	ruptures.cone_length = _CONE_LENGTH if _traits.has(&"follow_through") else 0.0
	ruptures.fells_survivors = _traits.has(&"open_ground")
	if _open.is_empty():
		return
	var landed: Array[HeavyBlow] = _open
	_open = []
	for blow in landed:
		if not blow.foes.is_empty():
			_tell(blow)


func _exit_tree() -> void:
	if is_instance_valid(_horde):
		_horde.status.rift.hit_listeners.erase(_on_hit)
		_horde.status.marks.boss_damage_listeners.erase(_on_boss_hit)


func _listen() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or horde.status == null:
		return
	_horde = horde
	horde.status.rift.hit_listeners.append(_on_hit)
	horde.status.marks.boss_damage_listeners.append(_on_boss_hit)
	var view: RuptureView = RuptureView.new()
	view.horde = horde
	horde.add_child(view)


func _on_hit(index: int, hit: HitInfo) -> void:
	if _is_heavy(hit):
		_note(hit, Foe.from_swarm(_horde, index), _horde.status.rift.hit_way)


func _on_boss_hit(enemy: BigEnemy, hit: HitInfo, _amount: float) -> void:
	if not hit.is_secondary and _is_heavy(hit):
		_note(hit, Foe.from_boss(enemy), RiftSpots.flat(enemy.global_position - _body.global_position).normalized())


func _is_heavy(hit: HitInfo) -> bool:
	return hit.is_heavy_blow or (hit.school == Schools.School.KI and is_all_heavy())


func _note(hit: HitInfo, foe: Foe, way: Vector3) -> void:
	var blow: HeavyBlow = null
	for other in _open:
		if other.hit == hit:
			blow = other
	if blow == null:
		blow = open_blow(hit, _body.global_position, way)
	blow.foes.append(foe)
	blow.states[foe.get_key()] = KiStates.read(_horde, foe)
	blow.kinds[foe.get_key()] = _horde.agents.type_ids[foe.get_index()] if foe.get_index() != -1 else -1
	blow.fading[foe.get_key()] = _horde.status.marks.is_foe_fading(foe)
	if foe.get_index() != -1:
		blow.burns[foe.get_key()] = _horde.status.burn.get_seconds(foe.get_index())


func _tell(blow: HeavyBlow) -> void:
	KiFx.heavy(self, blow.get_place(), blow.way)
	for foe in blow.foes:
		if foe.get_boss() != null and foe.is_alive():
			_drum(foe.get_boss())
	heavy_landed.emit(blow)


func _drum(enemy: BigEnemy) -> void:
	var key: int = enemy.get_instance_id()
	var now: int = Engine.get_physics_frames()
	if not enemy.status.has(Status.Kind.RUPTURED) or now < int(_drum_ticks.get(key, 0)):
		return
	_drum_ticks[key] = now + Engine.physics_ticks_per_second
	var hit: HitInfo = HitInfo.new()
	hit.damage = enemy.status.get_power(Status.Kind.RUPTURED)
	hit.school = Schools.School.KI
	hit.force = 9.0
	hit.is_secondary = true
	hit.source = &"ki_drum"
	_horde.damage_circle(enemy.global_position, _DRUM_RADIUS + enemy.radius, hit)
	KiFx.ring(self, enemy.global_position, _DRUM_RADIUS + enemy.radius)
	KiFx.ring(self, enemy.global_position, (_DRUM_RADIUS + enemy.radius) * 0.6)
	Sfx.play(&"grasp", -3.0)
