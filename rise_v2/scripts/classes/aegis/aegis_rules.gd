class_name AegisRules
extends BladeRules
## What happens when a blow reaches the barrier: the answer, the Brand and the
## pieces of a broken barrier. It also runs Aegis's passives and class steps.
##
## Add as a child of Player, named "AegisRules". It expects siblings named
## "Traits" and "Barrier". A trait listed in AEGIS_RULES has a script that
## lives here as a child node while the player has it.
##
##   var aegis: AegisRules = AegisRules.find(self)
##   aegis.answered                  a blow was answered. `foes` holds the keys
##                                   of everyone who felt it
##   aegis.answer_foe(foe, way)      answers one enemy as if it had struck
##   aegis.answer_as_blow(foe)       the whole answer, shared half and all, as if
##                                   it had struck. The barrier loses nothing
##   aegis.get_answer_damage()       before the player's bonuses
##   aegis.make_hit(&"name", 10.0)   a side effect of the Aegis school
##   aegis.answer_shapers            func(hit, foe): changes an answer before it
##                                   lands, say Shocked in place of the push
##   aegis.answer_aimers             func(blow) -> Foe: who is answered in place
##                                   of the striker. Null leaves it
##   aegis.burst(place, 6)           the pieces of a barrier fly out there
##   aegis.set_pace(index, 2.0, 3.0) an enemy walks faster or slower for a time
##
## Handled elsewhere: three_times_over in challenge.gd; shield_bearers in
## battering_ram.gd; no_way_around in bowl_over.gd.

signal answered(blow: AegisBlow, foes: Dictionary)

const AEGIS_RULES: Dictionary = {
	&"friendly_fire": preload("res://scripts/classes/aegis/friendly_fire.gd"),
	&"first_blow": preload("res://scripts/classes/aegis/first_blow.gd"),
	&"out_through_the_gap": preload("res://scripts/classes/aegis/out_through_the_gap.gd"),
	&"count_of_five": preload("res://scripts/classes/aegis/count_of_five.gd"),
	&"shared_verdict": preload("res://scripts/classes/aegis/shared_verdict.gd"),
	&"stand_fast": preload("res://scripts/classes/aegis/stand_fast.gd"),
	&"human_shield": preload("res://scripts/classes/aegis/human_shield.gd"),
	&"bowl_over": preload("res://scripts/classes/aegis/bowl_over.gd"),
	&"fresh_guard": preload("res://scripts/classes/aegis/fresh_guard.gd"),
	&"headlong": preload("res://scripts/classes/aegis/headlong.gd"),
	&"the_long_charge": preload("res://scripts/classes/aegis/the_long_charge.gd"),
	&"misdirection": preload("res://scripts/abilities/misdirection/misdirection_rule.gd"),
	&"afterlife": preload("res://scripts/abilities/afterlife/afterlife_rule.gd"),
	&"broken_guard": preload("res://scripts/abilities/broken_guard/broken_guard_rule.gd"),
	&"shatterguard": preload("res://scripts/abilities/shatterguard/shatterguard_rule.gd"),
	&"recoil": preload("res://scripts/abilities/recoil/recoil_rule.gd"),
	&"deathwatch": preload("res://scripts/abilities/deathwatch/deathwatch_rule.gd"),
}
const ANSWER_DAMAGE: float = 10.0
const ANSWER_PER_MASTERY: float = 1.0
const SHARE_REACH: float = 12.0
const SHARE_MOST: int = 20
const SHARE: float = 0.5
const BREAK_RADIUS: float = 4.0
const _ANSWER_FORCE: float = 6.0
const _BREAK_FORCE: float = 11.0

var answer_shapers: Array[Callable] = []
var answer_aimers: Array[Callable] = []

var _horde: HordeSim
## Serial to [scale, last tick].
var _paces: Dictionary = {}

@onready var _body: PlayerController = get_parent() as PlayerController
@onready var _barrier: AegisBarrier = $"../Barrier"


static func find(node: Node) -> AegisRules:
	var player: PlayerController = PlayerController.find(node)
	return player.get_node_or_null("AegisRules") as AegisRules if player != null else null


func _get_rules() -> Dictionary:
	return AEGIS_RULES


func _ready() -> void:
	super()
	_barrier.struck.connect(_on_struck)
	_barrier.broke.connect(_on_broke)
	var bubble: BarrierBubble = BarrierBubble.new()
	bubble.barrier = _barrier
	_body.add_child.call_deferred(bubble)


func get_answer_damage() -> float:
	return ANSWER_DAMAGE + ANSWER_PER_MASTERY * _barrier.get_mastery()


func make_hit(source: StringName, damage: float, force: float = 0.0) -> HitInfo:
	var hit: HitInfo = _body.offense.make_hit(HitInfo.Kind.BLUNT, damage, force, Schools.School.AEGIS)
	hit.source = source
	hit.is_secondary = true
	return hit


func answer_foe(foe: Foe, way: Vector3) -> void:
	var hit: HitInfo = make_hit(&"aegis_answer", get_answer_damage(), _ANSWER_FORCE)
	for shaper in answer_shapers:
		shaper.call(hit, foe)
	AegisFx.stamp(self, foe.get_position(), way, 1.0)
	foe.strike(hit, way)
	AegisBrand.put(_horde, foe)


func answer_as_blow(foe: Foe) -> void:
	var blow: AegisBlow = AegisBlow.new()
	blow.striker = foe
	blow.place = foe.get_position()
	blow.way = _way_to(foe)
	_answer(blow)


func set_pace(index: int, pace: float, seconds: float) -> void:
	_paces[_horde.agents.serials[index]] = [pace, Engine.get_physics_frames() + ceili(seconds * Engine.physics_ticks_per_second)]


func _physics_process(_delta: float) -> void:
	if _horde == null:
		_horde = HordeSim.find(self)
		if _horde != null:
			var view: BrandView = BrandView.new()
			view.horde = _horde
			_horde.add_child(view)
		return
	# A barrier needs to know who strikes it, and when.
	_horde.strikes.ask(&"aegis", _barrier.is_active())
	_step_paces()


func _exit_tree() -> void:
	if is_instance_valid(_horde):
		_horde.strikes.ask(&"aegis", false)


func _step_paces() -> void:
	var now: int = Engine.get_physics_frames()
	for serial: int in _paces.keys():
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_horde.bodies.refresh(index)
			if now < int(_paces[serial][1]):
				_horde.agents.move_scales[index] *= float(_paces[serial][0])
				continue
		_paces.erase(serial)


func _on_struck(blow: AegisBlow) -> void:
	if not blow.is_broken or _traits.has(&"still_standing"):
		_answer(blow)


func _answer(blow: AegisBlow) -> void:
	if _horde == null:
		return
	var foes: Dictionary = {}
	var target: Foe = _pick_target(blow)
	if target != null and target.is_alive():
		foes[target.get_key()] = true
		answer_foe(target, _way_to(target))
	var shared: HitInfo = make_hit(&"aegis_answer", get_answer_damage() * SHARE)
	for foe in AegisBrand.find(self, _body.global_position, SHARE_REACH, SHARE_MOST, foes):
		foes[foe.get_key()] = true
		foe.strike(shared, _way_to(foe))
	BrandView.pulse()
	answered.emit(blow, foes)


func _pick_target(blow: AegisBlow) -> Foe:
	for aimer in answer_aimers:
		var other: Foe = aimer.call(blow)
		if other != null:
			return other
	return blow.striker


func _way_to(foe: Foe) -> Vector3:
	var way: Vector3 = RiftSpots.flat(foe.get_position() - _body.global_position)
	return way.normalized() if way.length_squared() > 0.001 else _body.get_facing_direction()


func _on_broke(broken: BarrierBreak) -> void:
	Sfx.play(&"breach", -4.0)
	GameEvents.camera_shake_requested.emit(0.45)
	for taker in _barrier.piece_takers:
		if taker.call(broken):
			return
	if broken.has_burst:
		burst(broken.place, broken.pieces)
	else:
		AegisFx.pieces(self, broken.place + Vector3.UP * 1.1, broken.pieces * 3, Vector3.ZERO)


## The pieces of a full barrier fly out at `place`, hurt, Brand and throw.
func burst(place: Vector3, pieces: int) -> void:
	AegisFx.pieces(self, place + Vector3.UP * 1.1, pieces * 3, Vector3.ZERO)
	var hit: HitInfo = make_hit(&"aegis_break", get_answer_damage(), _BREAK_FORCE)
	hit.throws = true
	_body.offense.add_status(hit, Status.Kind.BRANDED, AegisBrand.TIME, 0.0)
	Hits.circle(self, place, BREAK_RADIUS, hit)
	AegisFx.ring(self, place, BREAK_RADIUS)
