extends NecroMove
## Grave Hands: black hands burst out of the ground in the thickest group. Each grabs one
## enemy and holds it.
##
##   grave_hands.tres    its numbers, upgrades and forms
##   risen_hand.gd       one hand: how it comes out, grips and sinks back
##
## Values read from the data file: damage, cooldown, range, radius, hands (enemies that
## are grabbed), hold (seconds), crush (Crush: what the fist deals at the end), drag
## (Dragged Under: whoever has less than this share of health is pulled under), again
## (1: They Keep Coming), urgan (1: the barbarian joins, see urgan.gd), great (Mass Grave: every so many casts a great hand comes too).
##
## Its forms can all be on at the same time.

const _HEAVY_HOLD: float = 0.5
const _GUARD: float = 0.8
const _HAND_GAP: float = 0.035
const _HAND_SIZE: float = 1.75
## They Keep Coming: when the second hands come, how much wider they look, what they deal.
const _AGAIN_AFTER: float = 0.55
const _AGAIN_REACH: float = 1.8
const _AGAIN_SHARE: float = 0.7
## Mass Grave: the size of the great hand, its circle, and what it deals.
const _GREAT_SIZE: float = 3.4
const _GREAT_RADIUS: float = 3.2
const _GREAT_SHARE: float = 2.0

var _casts: int = 0
var _again_wait: float = 0.0
var _again_at: Vector3
var _again_share: float = 1.0
var _held: Dictionary = {}


func _physics_process(delta: float) -> void:
	super(delta)
	if _again_wait <= 0.0:
		return
	_again_wait -= delta
	if _again_wait <= 0.0:
		shot_share = _again_share * _AGAIN_SHARE
		_reach_out(_again_at, _get_radius() * _AGAIN_REACH)
		shot_share = 1.0



func _on_upgraded() -> void:
	NamedDead.keep(self, "urgan", Urgan)


func _activate() -> bool:
	var radius: float = _get_radius()
	var place: Vector3 = Targeting.densest(self, global_position, value("range", 11.0), radius)
	if not Targeting.found(place):
		return false
	_casts += 1
	_held.clear()
	_reach_out(place, radius)
	if value("great") > 0.0 and _casts % int(value("great")) == 0:
		_raise_great(place)
	if is_on("again"):
		_again_wait = _AGAIN_AFTER
		_again_at = place
		_again_share = shot_share
	return true


func _get_radius() -> float:
	return scaled_area(value("radius", 2.2))


## One hand for each enemy, those in the middle first, until there are no more hands.
func _reach_out(place: Vector3, radius: float) -> void:
	var foes: Array[Foe] = LightningTargets.around(self, place, radius)
	foes = foes.filter(func(foe: Foe) -> bool: return not _held.has(foe.get_key()))
	foes.sort_custom(func(a: Foe, b: Foe) -> bool: return a.get_position().distance_squared_to(place) < b.get_position().distance_squared_to(place))
	if foes.is_empty():
		return
	for n in mini(foes.size(), maxi(int(value("hands", 4.0)), 1)):
		_held[foes[n].get_key()] = true
		_raise_hand(foes[n], n * _HAND_GAP)
	GroundMarks.crack(self, place, radius, Schools.School.NECROMANCY)
	Sfx.play(&"grave_burst", -7.0)


func _raise_hand(foe: Foe, delay: float) -> void:
	var hand: RisenHand = RisenHand.new()
	hand.foe = foe
	hand.delay = delay
	hand.hold = value("hold", 0.9) * player.stats.get_duration_multiplier()
	hand.size = _HAND_SIZE * clampf(foe.get_body_scale(), 0.9, 1.8)
	hand.turn = _get_side_turn(foe.get_position())
	hand.on_grab = _grab.bind(make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0), hand.hold)
	hand.on_release = _release.bind(_make_last_hit())
	Level.of(self).add_child(hand)
	hand.global_position = foe.get_position()


## The hand stands to the left or right of its enemy, as the player sees it. Behind or in
## front of the body nobody would see it close.
func _get_side_turn(place: Vector3) -> float:
	var way: Vector3 = get_way_to(place)
	var side: float = PI * 0.5 if randf() < 0.5 else -PI * 0.5
	return atan2(-way.x, -way.z) + side + randf_range(-0.5, 0.5)


func _grab(foe: Foe, hit: HitInfo, hold: float) -> void:
	foe.strike(hit, Vector3.ZERO)
	var index: int = foe.get_index()
	if index == -1:
		return
	var horde: HordeSim = HordeSim.find(self)
	horde.bodies.hold(index, hold * (_HEAVY_HOLD if horde.is_agent_heavy(index) else 1.0), _GUARD)


## What the hand does before it lets go. Null when it just opens.
func _make_last_hit() -> HitInfo:
	if value("crush") <= 0.0 and value("drag") <= 0.0:
		return null
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * maxf(value("crush"), 0.2), 0.0)
	hit.execute_below = value("drag")
	hit.vanishes = value("drag") > 0.0
	hit.shreds = value("crush") > 0.0 and not hit.vanishes
	return hit


func _release(foe: Foe, hit: HitInfo) -> void:
	if hit == null or not foe.is_alive():
		return
	foe.strike(hit, Vector3.ZERO)
	NecroFx.hit(self, get_chest(foe), Vector3.UP, 0.8)
	Sfx.play(&"bone_break", -10.0)


## Mass Grave. One hand as big as a house in the middle of them.
func _raise_great(place: Vector3) -> void:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * _GREAT_SHARE, 7.0)
	hit.lift = 1.2
	hit.throws = true
	var hand: RisenHand = RisenHand.new()
	hand.delay = 0.12
	hand.hold = 0.7
	hand.size = _GREAT_SIZE
	hand.turn = _get_side_turn(place)
	hand.on_grab = func(_foe: Foe) -> void:
		Hits.circle(self, place, scaled_area(_GREAT_RADIUS), hit)
		NecroFx.burst(self, place, _GREAT_RADIUS * 0.6)
		GameEvents.camera_shake_requested.emit(0.16)
		Sfx.play(&"blast", -8.0)
	Level.of(self).add_child(hand)
	hand.global_position = place
