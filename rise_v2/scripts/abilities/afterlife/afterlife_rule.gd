class_name AfterlifeRule
extends AegisStep
## The rule of the Afterlife Fusion (Soul + Aegis). Runs while the player has
## the "afterlife" trait. See AegisRules.
##
## While the player is Broken they are a ghost. They run through enemies, Mark
## all they touch and execute the Fading, up to 40 for each break. Blows still
## hurt the ghost. When the barrier returns the player is solid again.
##
##   AfterlifeRule.find(self)     null without the Fusion
##   rule.is_ghost()
##   rule.leave_suit(place, yaw)  an empty suit of light. See EmptySuit
##
## With the card Through the Gap the ghost also Brands what it touches.
##
## Class steps handled here: sworn_twice, all Marked enemies near are answered
## as the player turns solid. outlives_death, every break leaves a suit
## behind, and it walks at the crowd.

const GROUP: String = "afterlife_rule"
const SOURCE: StringName = &"afterlife"
## The skill that breaks the barrier by stepping out of it.
const SKILL: StringName = &"give_up_the_ghost"
const MOST: int = 40
const _TOUCH: float = 1.35
const _MARK_TICKS: int = 4
const _BRAND_CARD: StringName = &"out_through_the_gap"
const _OATH_REACH: float = 10.0
const _OATH_MOST: int = 30

## Souls taken in this break.
var taken_count: int = 0

var _is_ghost: bool = false
var _last_place: Vector3
var _look: GhostLook
var _suit: EmptySuit
var _marks: MarkRules

@onready var _crowd: PlayerCrowdPush = player.get_node("CrowdPush") as PlayerCrowdPush


static func find(node: Node) -> AfterlifeRule:
	return node.get_tree().get_first_node_in_group(GROUP) as AfterlifeRule


func _enter_tree() -> void:
	add_to_group(GROUP)


func _on_horde_ready() -> void:
	super()
	_marks = horde.status.marks
	barrier.piece_takers.append(_keep_pieces)
	barrier.returned.connect(_on_returned)


func _end() -> void:
	_leave_ghost()
	barrier.piece_takers.erase(_keep_pieces)


func is_ghost() -> bool:
	return _is_ghost


func leave_suit(place: Vector3, yaw: float) -> EmptySuit:
	if is_instance_valid(_suit):
		_suit.queue_free()
	_suit = EmptySuit.new()
	_suit.aegis = aegis
	_suit.walks = player.traits.has(&"outlives_death")
	_suit.yaw = yaw
	Level.of(horde).add_child(_suit)
	_suit.global_position = place
	return _suit


## The suit stands whole when the player steps out of it.
func _keep_pieces(broken: BarrierBreak) -> bool:
	return broken.source == SKILL


func _on_broke(broken: BarrierBreak) -> void:
	if broken.source != SKILL and player.traits.has(&"outlives_death"):
		var way: Vector3 = player.get_facing_direction()
		leave_suit(broken.place, atan2(-way.x, -way.z))


func _step(_delta: float) -> void:
	if barrier.is_broken() != _is_ghost:
		if _is_ghost:
			_turn_solid()
		else:
			_turn_ghost()
	if _is_ghost:
		_haunt()


func _turn_ghost() -> void:
	_is_ghost = true
	taken_count = 0
	_last_place = player.global_position
	_crowd.ignored_by[SOURCE] = true
	_look = GhostLook.new()
	_look.player = player
	Level.of(horde).add_child(_look)
	SoulFx.ring(self, player.global_position, 2.6)
	Sfx.play(&"raise", -6.0)


func _turn_solid() -> void:
	_leave_ghost()
	SoulFx.implode(self, player.global_position, 2.6)


func _leave_ghost() -> void:
	if not _is_ghost:
		return
	_is_ghost = false
	_crowd.ignored_by.erase(SOURCE)
	if is_instance_valid(_look):
		_look.leave()


func _haunt() -> void:
	var here: Vector3 = player.global_position
	# A skill may have moved the player across the room.
	var from: Vector3 = _last_place if RiftSpots.flat_distance(_last_place, here) < 3.0 else here
	_last_place = here
	var way: Vector3 = RiftSpots.flat(player.velocity).normalized()
	var marks_now: bool = Engine.get_physics_frames() % _MARK_TICKS == 0
	for foe in LightningTargets.along(self, from, here, _TOUCH, {}):
		if absf(foe.get_position().y - here.y) > 2.0:
			continue
		if marks_now or not _is_marked(foe):
			_marks.mark_foe(foe)
			if player.traits.has(_BRAND_CARD):
				AegisBrand.put(horde, foe)
		var index: int = foe.get_index()
		if index != -1 and taken_count < MOST and not horde.is_agent_heavy(index) and _marks.execute(index, SOURCE, way, 5.0):
			taken_count += 1


func _is_marked(foe: Foe) -> bool:
	return _marks.is_boss_marked(foe.get_boss()) if foe.get_boss() != null else _marks.is_marked(foe.get_index())


func _on_returned() -> void:
	if player.traits.has(&"sworn_twice"):
		_keep_oath()


func _keep_oath() -> void:
	var here: Vector3 = player.global_position
	var answered: int = 0
	for foe in LightningTargets.around(self, here, _OATH_REACH):
		if answered >= _OATH_MOST:
			break
		if _is_marked(foe):
			answered += 1
			aegis.answer_foe(foe, RiftSpots.flat(foe.get_position() - here).normalized())
	if answered > 0:
		AegisFx.ring(self, here, _OATH_REACH)
		SoulFx.ring(self, here, _OATH_REACH * 0.7)
		GameEvents.camera_shake_requested.emit(0.3)
		Sfx.play(&"judgement", -6.0)
