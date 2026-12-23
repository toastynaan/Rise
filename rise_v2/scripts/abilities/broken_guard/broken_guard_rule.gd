class_name BrokenGuardRule
extends AegisStep
## The rule of the Broken Guard Fusion (Ki + Aegis). Runs while the player has
## the "broken_guard" trait. See AegisRules.
##
## When the barrier breaks, its pieces do not fly out. They close around the
## player's fists as eight plates of light. Each heavy blow sends one plate off
## the fist. Plates left over are gone when the barrier returns. See
## GuardPlates and FistPlates.
##
##   BrokenGuardRule.find(self)     null without the Fusion
##   rule.plates                    how many are left
##   rule.send_plate(way)           one flies, if there is one
##
## Class steps handled here: there_and_back, a plate turns round at its end and
## flies back to the fist. unbroken_fist, the last plate of a break flies as
## one huge fist.

const GROUP: String = "broken_guard_rule"
const SOURCE: StringName = &"broken_guard"
const FULL: int = 8
const REACH: float = 10.0
const HALF_WIDTH: float = 1.0
const _WORTH: float = 1.5
const _FIST_WORTH: float = 8.0
const _FIST_REACH: float = 14.0
const _FIST_WIDTH: float = 2.4
## The skill that leaves the barrier standing. See AfterlifeRule.
const _LEFT_BEHIND: StringName = &"give_up_the_ghost"

var plates: int = 0

var _ki: KiRules
var _look: FistPlates


static func find(node: Node) -> BrokenGuardRule:
	return node.get_tree().get_first_node_in_group(GROUP) as BrokenGuardRule


func _enter_tree() -> void:
	add_to_group(GROUP)


func _on_horde_ready() -> void:
	super()
	_ki = KiRules.find(self)
	_ki.heavy_landed.connect(_on_heavy)
	barrier.piece_takers.append(_take_pieces)
	barrier.returned.connect(_drop_all)
	_look = FistPlates.new()
	_look.rule = self
	Level.of(horde).add_child(_look)


func _end() -> void:
	barrier.piece_takers.erase(_take_pieces)
	if is_instance_valid(_look):
		_look.queue_free()


func _take_pieces(broken: BarrierBreak) -> bool:
	if broken.source == _LEFT_BEHIND:
		return false
	plates = FULL
	_look.close()
	Sfx.play(&"raise", -6.0)
	return true


func _drop_all() -> void:
	plates = 0


func _step(_delta: float) -> void:
	# The barrier may be gone altogether, with its last ability.
	if plates > 0 and not barrier.is_broken():
		plates = 0


func _on_heavy(blow: HeavyBlow) -> void:
	send_plate(blow.way)


func send_plate(way: Vector3) -> void:
	if plates <= 0:
		return
	plates -= 1
	way = RiftSpots.flat(way).normalized()
	if way == Vector3.ZERO:
		way = player.get_facing_direction()
	if plates == 0 and player.traits.has(&"unbroken_fist"):
		_send_fist(way)
		return
	var flight: GuardPlates.Flight = GuardPlates.of(self).send(player.global_position, way, REACH, HALF_WIDTH * player.stats.get_area_multiplier(), make_plate_hit(SOURCE, _WORTH))
	if flight != null:
		flight.comes_back = player.traits.has(&"there_and_back")
	Sfx.play(&"arrow", -7.0)


## `worth` times an answer. Brands.
func make_plate_hit(source: StringName, worth: float) -> HitInfo:
	var hit: HitInfo = aegis.make_hit(source, aegis.get_answer_damage() * worth, 2.0)
	player.offense.add_status(hit, Status.Kind.BRANDED, AegisBrand.TIME, 0.0)
	return hit


func _send_fist(way: Vector3) -> void:
	var hit: HitInfo = make_plate_hit(&"unbroken_fist", _FIST_WORTH)
	var width: float = _FIST_WIDTH * player.stats.get_area_multiplier()
	var flight: GuardPlates.Flight = GuardPlates.of(self).send(player.global_position, way, _FIST_REACH, width, hit, GuardPlates.Shape.FIST)
	if flight != null:
		flight.breaks_walls = true
	GameEvents.camera_shake_requested.emit(0.5)
	HitStop.stop(0.05)
	Sfx.play(&"judgement", -3.0)
