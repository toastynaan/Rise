class_name MartyrRule
extends AegisStep
## The Martyr Fusion (Blood + Aegis). Health paid to Blood abilities becomes
## barrier, inside the limit of 10% a second. When the barrier breaks, it
## wounds everyone near, at most once every four seconds.
##
## Two transformations use it:
##
##   MartyrRule.drink(self, 2.0)     Font of Blood: a pool the player stands in
##                                   takes this much health each second. Several
##                                   pools take no more than one
##   MartyrRule.await_break(...)     Penitent Rite: the ring goes out once more
##                                   if the barrier breaks in time

const SOURCE: StringName = &"martyr"
## How far from the player the edge of the barrier is, in meters.
const EDGE: float = 0.95
const _RADIUS: float = 5.0
const _GAP: float = 4.0
const _DAMAGE: float = 12.0
const _WOUNDS: int = 2
const _MOST_THREADS: int = 10
## A pool shows its flow this often, in seconds.
const _THREAD_GAP: float = 0.3

var _wait: float = 0.0
var _thirst: float = 0.0
var _thread_wait: float = 0.0
## What Penitent Rite waits for: seconds left, radius, hit and healing.
var _second_left: float = 0.0
var _second_radius: float = 0.0
var _second_hit: HitInfo
var _second_heal: float = 0.0


static func find(node: Node) -> MartyrRule:
	var aegis_player: PlayerController = PlayerController.find(node)
	if aegis_player == null:
		return null
	for child in aegis_player.find_children("*", "MartyrRule", true, false):
		return child as MartyrRule
	return null


static func drink(node: Node, health_a_second: float) -> void:
	var rule: MartyrRule = find(node)
	if rule != null:
		rule._thirst = maxf(rule._thirst, health_a_second)


static func await_break(node: Node, seconds: float, radius: float, hit: HitInfo, kill_heal: float) -> void:
	var rule: MartyrRule = find(node)
	if rule == null or rule.player.offense.double_share > 0.0:
		return
	rule._second_left = seconds
	rule._second_radius = radius
	rule._second_hit = hit
	rule._second_heal = kill_heal


func _on_horde_ready() -> void:
	super()
	player.blood.paid.connect(_on_paid)


func _step(delta: float) -> void:
	_wait -= delta
	_second_left -= delta
	_thread_wait -= delta
	if _thirst > 0.0:
		_drain(_thirst * delta)
		_thirst = 0.0


func _on_paid(amount: float) -> void:
	if amount > 0.0 and barrier.restore(amount, true) > 0.0:
		AegisFx.stamp(self, player.global_position, player.get_facing_direction(), 0.9)


## The pool gives nothing that it cannot turn into barrier, so it takes no
## health for nothing.
func _drain(amount: float) -> void:
	var health: HealthComponent = player.health
	if health.get_current_health() - amount < health.max_health * PlayerBlood.FLOOR:
		return
	var added: float = barrier.restore(amount, true)
	if added <= 0.0:
		return
	health.spend(added)
	if _thread_wait <= 0.0:
		_thread_wait = _THREAD_GAP
		var side: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		BloodFx.tendril(self, player.global_position + side * 1.3 + Vector3.UP * 0.1, player.global_position + side * 0.8 + Vector3.UP * 1.2, 0.07)


func _on_broke(broken: BarrierBreak) -> void:
	if _second_left > 0.0:
		_second_left = 0.0
		BloodRingWave.release(player, broken.place, _second_radius, _second_hit, _second_heal)
	if _wait > 0.0:
		return
	_wait = _GAP
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, _DAMAGE, 0.0, Schools.School.BLOOD)
	hit.source = SOURCE
	hit.is_secondary = true
	hit.wounds = _WOUNDS
	var threads: int = 0
	var chest: Vector3 = broken.place + Vector3.UP * 1.1
	for index in horde.query_circle(broken.place, _RADIUS):
		if threads < _MOST_THREADS:
			threads += 1
			BloodFx.tendril(self, chest, horde.get_agent_position(index) + Vector3.UP, 0.09)
	Hits.circle(self, broken.place, _RADIUS, hit)
	BloodFx.burst(self, broken.place, _RADIUS)
	Sfx.play(&"cleave", -5.0)


func _end() -> void:
	if player.blood.paid.is_connected(_on_paid):
		player.blood.paid.disconnect(_on_paid)
