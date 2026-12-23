class_name DragonFistRule
extends TraitRule
## The rule of the Dragon Fist Fusion (Fire + Ki). Runs while the player has
## the "dragon_fist" trait. See FireRules.
##
## A heavy blow drives a Burning enemy's fire out of its back in a cone, and
## puts it out. The longer it has burned, the longer the cone. See FireCone.
##
##   DragonFistRule.stoke(self, foe, 1.0)   counts as one more second of
##                                          burning (Bellows)
##   rule.fill(foe)                         the next heavy blow throws a full
##                                          cone, Burning or not
##   rule.throw_cone(place, way, 4.0)       a cone of four burned seconds
##   rule.empty(foe, way)                   the same with the foe's own fire

const SOURCE: StringName = &"dragon_fist"
const LONGEST: float = 12.0
const _GROUP: String = "dragon_fist_rule"
const _SHORTEST: float = 3.5
const _PER_SECOND: float = 1.6
const _DAMAGE: float = 16.0
const _DAMAGE_PER_SECOND: float = 3.0
const _FORCE: float = 8.0
const _BURN_TIME: float = 4.0
const _BURN_POWER: float = 4.0
const _MOST_PER_BLOW: int = 3
const _MOST_PER_SECOND: float = 8.0
const _FULL: float = 8.0
## How long a fill waits for its blow.
const _FILL_TICKS: int = 30

## Cones thrown and the length of the last, for tests.
var cone_count: int = 0
var last_length: float = 0.0

## Seconds that count on top of what an enemy has burned, by Foe key.
var _stoked: Dictionary = {}
## Those with a full fire inside: Foe key to the tick it was filled.
var _filled: Dictionary = {}
## Seconds each boss has burned, by Foe key. Bosses do not keep that.
var _boss_burns: Dictionary = {}
var _limit: PerSecond = PerSecond.new(_MOST_PER_SECOND)
var _suns: SealedSuns
var _ki: KiRules


static func find(source: Node) -> DragonFistRule:
	return source.get_tree().get_first_node_in_group(_GROUP) as DragonFistRule


static func stoke(source: Node, foe: Foe, seconds: float = 1.0) -> void:
	var rule: DragonFistRule = find(source)
	if rule == null or rule.horde == null or not rule.is_burning(foe):
		return
	rule._stoked[foe.get_key()] = float(rule._stoked.get(foe.get_key(), 0.0)) + seconds
	FireFx.embers(source, foe.get_position() + Vector3.UP * 1.3)


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _on_horde_ready() -> void:
	_ki = KiRules.find(self)
	_ki.heavy_landed.connect(_on_heavy)
	_suns = SealedSuns.new()
	_suns.rule = self
	add_child(_suns)


func _end() -> void:
	if is_instance_valid(_ki):
		_ki.heavy_landed.disconnect(_on_heavy)


func is_burning(foe: Foe) -> bool:
	if foe.get_index() != -1:
		return horde.status.burn.is_burning(foe.get_index())
	return foe.is_alive() and foe.get_boss().status.has(Status.Kind.BURNING)


## Seconds it has burned, with what the Bellows added.
func get_burned(foe: Foe) -> float:
	var key: int = foe.get_key()
	var own: float = horde.status.burn.get_seconds(foe.get_index()) if foe.get_index() != -1 else float(_boss_burns.get(key, 0.0))
	return own + float(_stoked.get(key, 0.0))


static func get_length(burned: float) -> float:
	return minf(_SHORTEST + _PER_SECOND * burned, LONGEST)


func fill(foe: Foe) -> void:
	_filled[foe.get_key()] = Engine.get_physics_frames()


func get_sealed_count() -> int:
	return _suns.get_count()


func throw_cone(place: Vector3, way: Vector3, burned: float, spared: Dictionary = {}) -> void:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, _DAMAGE + _DAMAGE_PER_SECOND * minf(burned, _FULL), _FORCE, Schools.School.FIRE)
	hit.source = SOURCE
	hit.is_secondary = true
	player.offense.add_status(hit, Status.Kind.BURNING, _BURN_TIME, _BURN_POWER)
	last_length = get_length(burned) * player.stats.get_area_multiplier()
	cone_count += 1
	FireCone.release(self, place, way, last_length, hit, spared)


func empty(foe: Foe, way: Vector3) -> void:
	throw_cone(foe.get_position(), way, get_burned(foe), {foe.get_key(): true})
	_put_out(foe)


func _step(delta: float) -> void:
	if Engine.get_physics_frames() % 60 == 0:
		_forget()
	var burning: Dictionary = {}
	for enemy in BurnRules.get_burning_bosses(self):
		var key: int = -enemy.get_instance_id()
		burning[key] = float(_boss_burns.get(key, 0.0)) + delta
	_boss_burns = burning


## What was stoked counts for that one fire only.
func _forget() -> void:
	for key: int in _stoked.keys():
		var index: int = horde.agents.find(key) if key >= 0 else -1
		var burns: bool = _boss_burns.has(key) or (index != -1 and horde.status.burn.is_burning(index))
		if not burns:
			_stoked.erase(key)
	# The blow lands a tick after the fill, so a fresh one must stay.
	for key: int in _filled.keys():
		if Engine.get_physics_frames() - int(_filled[key]) > _FILL_TICKS:
			_filled.erase(key)


func _on_heavy(blow: HeavyBlow) -> void:
	# The longest fires first.
	var ready: Array[Array] = []
	for foe in blow.foes:
		var key: int = foe.get_key()
		var is_full: bool = _filled.has(key)
		if not is_full and not _had_fire(blow, key):
			continue
		var burned: float = float(blow.burns.get(key, _boss_burns.get(key, 0.0))) + float(_stoked.get(key, 0.0))
		ready.append([_FULL if is_full else burned, foe])
	ready.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for n in mini(ready.size(), _MOST_PER_BLOW):
		if not _limit.claim():
			return
		_release(blow, ready[n][1], ready[n][0])


func _release(blow: HeavyBlow, foe: Foe, burned: float) -> void:
	_put_out(foe)
	var way: Vector3 = blow.way
	if way.length_squared() < 0.01:
		way = RiftSpots.flat(foe.get_position() - blow.origin).normalized()
	if blow.seals > 0.0 and foe.is_alive() and _suns.seal(foe, blow.seals, burned):
		return
	throw_cone(foe.get_position(), way, burned, {foe.get_key(): true})
	Sfx.play(&"blast", -9.0)


func _had_fire(blow: HeavyBlow, key: int) -> bool:
	for state: Array in blow.states.get(key, []):
		if state[0] == Status.Kind.BURNING:
			return true
	return false


func _put_out(foe: Foe) -> void:
	_stoked.erase(foe.get_key())
	_filled.erase(foe.get_key())
	_boss_burns.erase(foe.get_key())
	if foe.get_index() != -1:
		horde.status.burn.put_out(foe.get_index())
	elif foe.is_alive():
		foe.get_boss().status.clear(Status.Kind.BURNING)
