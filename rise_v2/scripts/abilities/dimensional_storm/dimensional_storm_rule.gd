class_name DimensionalStormRule
extends TraitRule
## The rule of the Dimensional Storm Fusion (Lightning + Void). Runs while
## the player has the "dimensional_storm" trait. See LightningRules.
##
## When Void relocates a Shocked enemy, a bolt runs from where it stood to
## where it stands now and strikes up to ten enemies in between. Walls do not
## stop it. At most six bolts a second: more wait their turn for a moment.
##
## A bolt is a side effect. It discharges nobody, Shocks nobody and enters no
## portal, so it can never set off another one.
##
## The other pieces of the Fusion:
##   DimensionalStormRule.find(self)       null without the Fusion
##   rule.strike_line(from, to, hit)       one bolt of their own
##   rule.claim()                          asks for one of the six first
##   rule.spare(serial)                    this move draws no bolt

const GROUP: String = "dimensional_storm_rule"
const SOURCE: StringName = &"dimensional_storm"
const BOLTS_PER_SECOND: int = 6
const MOST_STRUCK: int = 10
const TINT: Color = Color(0.72, 0.5, 1.0)
const _DAMAGE: float = 17.0
## The strength of its charge makes the bolt harder.
const _POWER_SHARE: float = 1.2
const _HALF_WIDTH: float = 0.95
const _SHORTEST: float = 1.5
const _MOST_WAITING: int = 12
const _PATIENCE_TICKS: int = 75
const _SPARE_TICKS: int = 4
const _CHEST: Vector3 = Vector3(0.0, 1.1, 0.0)
const _PIECE: float = 6.0
const _RISE: float = 1.7

## Counted for tests.
var bolt_count: int = 0

var _limit: PerSecond = PerSecond.new(BOLTS_PER_SECOND)
## Bolts that wait: [from, to, power, tick, key of the one it follows].
var _waiting: Array[Array] = []
## The tick until which moves of an enemy draw no bolt, by serial.
var _spared: Dictionary = {}


static func find(node: Node) -> DimensionalStormRule:
	return node.get_tree().get_first_node_in_group(GROUP) as DimensionalStormRule


func _enter_tree() -> void:
	add_to_group(GROUP)


func claim() -> bool:
	return _limit.claim()


func spare(serial: int) -> void:
	_spared[serial] = Engine.get_physics_frames() + _SPARE_TICKS


## One bolt along the floor. Those whose key is in `skip` are left out. With
## `counts` (key to number) nobody is struck more than `most_each` times by
## all bolts that share it. Returns how many it struck.
func strike_line(from: Vector3, to: Vector3, hit: HitInfo, skip: Dictionary = {}, counts: Dictionary = {}, most_each: int = 1000) -> int:
	bolt_count += 1
	draw_line(self, from, to)
	var way: Vector3 = RiftSpots.flat(to - from).normalized()
	var found: Array[Foe] = LightningTargets.along(self, from, to, _HALF_WIDTH, skip.duplicate())
	# Bosses are found last and must not be cut off.
	found.reverse()
	var struck: int = 0
	for foe in found:
		if struck >= MOST_STRUCK:
			break
		var key: int = foe.get_key()
		if int(counts.get(key, 0)) >= most_each:
			continue
		counts[key] = int(counts.get(key, 0)) + 1
		struck += 1
		LightningFx.sparks(self, foe.get_position() + _CHEST)
		foe.strike(hit, way)
	LightningFx.flash(self, (from + to) * 0.5, 6.0, 0.7)
	return struck


## A bright bolt that rises over the heads in between, or the crowd would
## hide it, with a thin violet thread after it.
static func draw_line(source: Node, from: Vector3, to: Vector3) -> void:
	var count: int = clampi(ceili(from.distance_to(to) / _PIECE), 2, 5)
	var last: Vector3 = from + _CHEST
	for n in range(1, count + 1):
		var next: Vector3 = from.lerp(to, float(n) / count) + _CHEST
		if n < count:
			next += Vector3(randf_range(-0.45, 0.45), _RISE * sin(PI * n / count) + randf_range(-0.2, 0.2), randf_range(-0.45, 0.45))
		LightningBolts.draw(source, last, next, 0.42, 0.24, 0.5, TINT)
		LightningBolts.draw(source, last, next, 0.12, 0.55, 0.0, TINT)
		last = next


## A finished hit of the Fusion: a side effect that leaves nobody Shocked.
static func make_bolt_hit(owner_player: PlayerController, source: StringName, damage: float) -> HitInfo:
	var hit: HitInfo = owner_player.offense.make_hit(HitInfo.Kind.BLUNT, damage, 2.0, Schools.School.LIGHTNING)
	hit.source = source
	hit.is_secondary = true
	return hit


func _on_horde_ready() -> void:
	horde.status.rift.moved.connect(_on_moved)


func _end() -> void:
	horde.status.rift.moved.disconnect(_on_moved)


func _on_moved(moves: Array[RiftMove]) -> void:
	var now: int = Engine.get_physics_frames()
	for move in moves:
		if not move.is_relocated or _waiting.size() >= _MOST_WAITING or int(_spared.get(move.serial, 0)) >= now:
			continue
		var index: int = horde.agents.find(move.serial)
		if index == -1 or not horde.status.shock.is_shocked(index) or RiftSpots.flat_distance(move.from, move.to) < _SHORTEST:
			continue
		var power: float = horde.agents.status_powers[index * Status.COUNT + Status.Kind.SHOCKED]
		_waiting.append([move.from, move.to, power, now, move.serial])


func _step(_delta: float) -> void:
	var now: int = Engine.get_physics_frames()
	while not _waiting.is_empty():
		var bolt: Array = _waiting[0]
		if now - int(bolt[3]) > _PATIENCE_TICKS:
			_waiting.pop_front()
			continue
		if not claim():
			break
		_waiting.pop_front()
		var hit: HitInfo = make_bolt_hit(player, SOURCE, _DAMAGE)
		# The charge has the player's bonuses already.
		hit.damage += float(bolt[2]) * _POWER_SHARE
		strike_line(bolt[0], bolt[1], hit, {bolt[4]: true})
		Sfx.play(&"bolt", -9.0)
	if now % 120 == 0:
		for serial: int in _spared.keys():
			if int(_spared[serial]) < now:
				_spared.erase(serial)
