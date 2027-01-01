class_name ShatterguardRule
extends AegisStep
## Shatterguard (Blade + Aegis): when the barrier breaks, its pieces become
## swords that circle the player and cut for as long as they are Broken. Then
## they fly together and are the barrier again. See ShardSwords.
##
##   ShatterguardRule.of(self)           null without the Fusion
##   rule.swords                         the swords
##   rule.vow_way = way                  the next break sends them off that way
##
## The swords block nothing, and nothing here touches the barrier itself.
##
## Traits handled here:
##   fallen_arms    every third enemy the swords kill adds a sword, up to eight
##   the_last_word  just before the barrier returns, each sword is driven into
##                  another enemy and comes back

const SOURCE: StringName = &"shatterguard"
const VOW: StringName = &"break_the_vow"
const VOW_REACH: float = 15.0
const LEAST_SWORDS: int = 2
## A sword cuts for this share of an answer.
const _WORTH: float = 0.75
const _FLIGHT_WORTH: float = 2.0
const _FORCE: float = 2.0
const _KILLS_FOR_ONE: int = 3
const _MOST_ADDED: int = 8
## Broken has this long left when the Last Word is spoken.
const _LAST_WORD_AT: float = 0.95
const _LAST_WORD_REACH: float = 10.0
const _LAST_WORD_GAP: float = 0.8

static var _current: ShatterguardRule

var swords: ShardSwords
var vow_way: Vector3 = Vector3.ZERO

var _kills: int = 0
var _added: int = 0
var _has_spoken: bool = false
## Where new swords come from. Filled while enemies die.
var _fallen: PackedVector3Array = PackedVector3Array()


static func of(_source: Node) -> ShatterguardRule:
	return _current if is_instance_valid(_current) and _current.swords != null else null


func _on_horde_ready() -> void:
	super()
	_current = self
	swords = ShardSwords.new()
	swords.rule = self
	add_child(swords)
	barrier.piece_takers.append(_take_pieces)
	barrier.returned.connect(swords.gather)
	horde.agent_killed.connect(_on_killed)


func _end() -> void:
	barrier.piece_takers.erase(_take_pieces)


## The cut of the swords. All of them share it in one tick.
func make_cut(is_flying: bool) -> HitInfo:
	var worth: float = _FLIGHT_WORTH if is_flying else 1.0
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.CUT, aegis.get_answer_damage() * _WORTH * worth, _FORCE, Schools.School.BLADE)
	hit.source = SOURCE
	hit.is_secondary = true
	return hit


## AegisRules asks when the barrier breaks.
func _take_pieces(broken: BarrierBreak) -> bool:
	_kills = 0
	_added = 0
	_has_spoken = false
	_fallen.clear()
	var count: int = broken.pieces
	if broken.source == VOW:
		count = clampi(roundi(broken.pieces * broken.share_left), LEAST_SWORDS, broken.pieces)
	swords.arm(count)
	if vow_way != Vector3.ZERO:
		swords.throw(vow_way, VOW_REACH)
		vow_way = Vector3.ZERO
	AegisFx.ring(self, broken.place, 2.6)
	Sfx.play(&"slash", -4.0)
	return true


func _step(_delta: float) -> void:
	for place in _fallen:
		swords.add(place)
	_fallen.clear()
	if not barrier.is_broken() or swords.is_empty():
		return
	if not _has_spoken and barrier.get_broken_left() < _LAST_WORD_AT and player.traits.has(&"the_last_word"):
		_has_spoken = true
		swords.lunge(Foe.toughest(self, player.global_position, _LAST_WORD_REACH, swords.count(), _LAST_WORD_GAP))


func _on_killed(death: DeathInfo) -> void:
	if death.source != SOURCE or not barrier.is_broken() or not player.traits.has(&"fallen_arms"):
		return
	_kills += 1
	if _kills % _KILLS_FOR_ONE == 0 and _added < _MOST_ADDED:
		_added += 1
		_fallen.append(death.position)
