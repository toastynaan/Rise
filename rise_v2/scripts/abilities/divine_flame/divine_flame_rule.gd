class_name DivineFlameRule
extends AegisStep
## The Divine Flame Fusion (Fire + Aegis). The barrier heats up with the damage
## it takes, up to twice its own size. When it breaks, the heat erupts as a ring
## of holy fire.
##
##   var rule: DivineFlameRule = DivineFlameRule.find(self)
##   rule.add_heat(2.0)
##   rule.take_heat()         all of it. The barrier is cold then
##   rule.get_heat_share()    0 is cold, 1 as hot as it gets
##   DivineFlameRule.warm(3, self)   three enemies burned by Crown of Dawn

const SOURCE: StringName = &"divine_flame"
const MOST: float = 2.0
const _WARMTH: float = 1.0
const _MOST_WARMTH: float = 15.0
const _DAMAGE: float = 14.0
const _DAMAGE_PER_HEAT: float = 0.7
const _FORCE: float = 9.0
const _NEAR: float = 4.0
const _FAR: float = 8.5
const _BURN_TIME: float = 4.0
const _BURN_POWER: float = 5.0

var heat: float = 0.0

var _glow: BarrierHeat


static func find(node: Node) -> DivineFlameRule:
	var holder: PlayerController = PlayerController.find(node)
	if holder == null:
		return null
	for child in holder.find_children("*", "DivineFlameRule", true, false):
		return child as DivineFlameRule
	return null


static func warm(burned: int, source: Node) -> void:
	var rule: DivineFlameRule = find(source)
	if rule != null:
		rule.add_heat(minf(burned * _WARMTH, _MOST_WARMTH))


## A side effect of the Fusion that sets fire to what it hits.
static func make_hit(player: PlayerController, source: StringName, damage: float, force: float) -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, damage, force, Schools.School.FIRE)
	hit.source = source
	hit.is_secondary = true
	player.offense.add_status(hit, Status.Kind.BURNING, _BURN_TIME, _BURN_POWER)
	return hit


func _on_horde_ready() -> void:
	super()
	_glow = BarrierHeat.new()
	_glow.rule = self
	player.add_child(_glow)


func _end() -> void:
	if is_instance_valid(_glow):
		_glow.queue_free()


func add_heat(amount: float) -> void:
	if barrier != null and barrier.is_up():
		heat = minf(heat + amount, barrier.get_full() * MOST)


func take_heat() -> float:
	var all: float = heat
	heat = 0.0
	return all


func get_heat_share() -> float:
	return clampf(heat / maxf(barrier.get_full() * MOST, 1.0), 0.0, 1.0) if barrier != null else 0.0


func _on_struck(blow: AegisBlow) -> void:
	if blow.landing == AegisBlow.Landing.BARRIER:
		# A barrier that broke on this very blow still takes it as heat.
		heat = minf(heat + maxf(blow.amount, barrier.get_full() * AegisBarrier.SMALLEST_BLOW), barrier.get_full() * MOST)


func _on_broke(broken: BarrierBreak) -> void:
	var share: float = get_heat_share()
	var ring: FireRing = FireRing.new()
	ring.reach = lerpf(_NEAR, _FAR, share)
	ring.hit = make_hit(player, SOURCE, _DAMAGE + take_heat() * _DAMAGE_PER_HEAT, _FORCE)
	ring.is_holy = true
	ring.release(self, broken.place)
	FireFx.glow(self, broken.place, ring.reach * 0.6, 1.2)
	GameEvents.camera_shake_requested.emit(0.3 + 0.4 * share)
	Sfx.play(&"blast", -4.0)
