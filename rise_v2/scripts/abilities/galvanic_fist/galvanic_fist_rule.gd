class_name GalvanicFistRule
extends TraitRule
## The rule of the Galvanic Fist Fusion (Ki + Lightning). Runs while the
## player has the "galvanic_fist" trait. See KiRules.
##
## When the player lands a heavy blow, up to twelve Shocked enemies near throw
## the same punch the same way, for half the damage. That uses up their charge
## without an arc and leaves them numb. At most twice a second. A boss swings
## once every five seconds and does not go numb. See CrowdPunches.
##
##   GalvanicFistRule.find(self)      null without the Fusion
##   rule.punches                     its CrowdPunches
##   rule.answer(foe, damage)         a wide punch (Call and Answer)
##
## Second Teacher: enemies near an image that teaches copy the image instead.
##
## Class step handled here: thousand_fisted_storm. 24 copy each blow, and
## whoever they hit is left Shocked. passed_along_the_line is in
## one_inch_punch.gd.

const GROUP: String = "galvanic_fist_rule"
const SOURCE: StringName = &"galvanic_fist"
const MOST: int = 12
const MOST_MYTHIC: int = 24
const REACH: float = 10.0
const TEACH_REACH: float = 5.0
const SHARE: float = 0.5
const _BOSS_WAIT: float = 5.0
const _TEACH_WAIT: float = 1.0
## No copy is worth more than this many normal punches.
const _MOST_WORTH: float = 6.0

var punches: CrowdPunches
## Counted for tests.
var copied_count: int = 0

var _ki: KiRules
var _limit: PerSecond = PerSecond.new(2)
## The tick from which each boss swings again, by key.
var _boss_ticks: Dictionary = {}
## Punches of images, copied in the next tick: [image, way].
var _lessons: Array[Array] = []


static func find(node: Node) -> GalvanicFistRule:
	return node.get_tree().get_first_node_in_group(GROUP) as GalvanicFistRule


func _enter_tree() -> void:
	add_to_group(GROUP)


func _on_horde_ready() -> void:
	_ki = KiRules.find(self)
	punches = CrowdPunches.new(horde, _ki)
	_ki.heavy_landed.connect(_on_heavy)


func _step(_delta: float) -> void:
	punches.leaves_shock = player.traits.has(&"thousand_fisted_storm")
	var images: KiImages = get_tree().get_first_node_in_group("ki_images") as KiImages
	if images != null and not images.punched.is_connected(_on_image_punched):
		images.punched.connect(_on_image_punched)
	var due: Array[Array] = _lessons
	_lessons = []
	for lesson in due:
		_teach(lesson[0], lesson[1])


## The wide punch of one that the storm has struck. False if it is a boss
## that swung too recently.
func answer(foe: Foe, damage: float) -> bool:
	if not foe.is_alive() or not _may_swing(foe):
		return false
	punches.throw_wide(foe, damage, &"call_and_answer")
	return true


func _on_heavy(blow: HeavyBlow) -> void:
	if blow.hit.source == &"afterimage" or horde == null:
		return
	var copiers: Array[Foe] = _find_shocked(player.global_position, REACH, MOST_MYTHIC if punches.leaves_shock else MOST, true)
	if copiers.is_empty() or not _limit.claim():
		return
	var most: float = _ki.make_hit(SOURCE, _ki.get_punch_damage() * _MOST_WORTH).damage
	_let_copy(copiers, blow.way, minf(blow.hit.damage * SHARE, most), SOURCE)


## All charges are used up first, so that nobody loses one it has just got.
func _let_copy(copiers: Array[Foe], way: Vector3, damage: float, source: StringName) -> void:
	for foe in copiers:
		punches.spend_charge(foe)
	for foe in copiers:
		punches.throw(foe, way, damage, source)
	copied_count += copiers.size()
	Sfx.play(&"cleave", -8.0)


func _on_image_punched(image: KiImages.Copy, _foe: Foe, way: Vector3) -> void:
	var now: int = Engine.get_physics_frames()
	if image.teaches > 0 and now >= image.teach_tick:
		image.teach_tick = now + roundi(_TEACH_WAIT * Engine.physics_ticks_per_second)
		_lessons.append([image, way])


func _teach(image: KiImages.Copy, way: Vector3) -> void:
	var pupils: Array[Foe] = _find_shocked(image.place, TEACH_REACH, image.teaches, false)
	if pupils.is_empty():
		return
	_let_copy(pupils, way, _ki.make_hit(&"second_teacher", image.damage).damage, &"second_teacher")
	KiFx.ring(self, image.place, 1.6)


## The nearest that carry a charge and may swing now. Those who follow an
## image are left out for the player's own blow.
func _find_shocked(place: Vector3, reach: float, most: int, skips_pupils: bool) -> Array[Foe]:
	var found: Array[Foe] = []
	for index in horde.status.shock.find_shocked_near(place, reach):
		if horde.agents.healths[index] > 0.0 and not (skips_pupils and _has_teacher(horde.agents.positions[index])):
			found.append(Foe.from_swarm(horde, index))
	found.sort_custom(func(one: Foe, two: Foe) -> bool:
		return one.get_position().distance_squared_to(place) < two.get_position().distance_squared_to(place))
	var chosen: Array[Foe] = []
	for enemy in horde.status.shock.find_shocked_bosses(place, reach):
		var foe: Foe = Foe.from_boss(enemy)
		if chosen.size() < most and _may_swing(foe):
			chosen.append(foe)
	for foe in found:
		if chosen.size() < most:
			chosen.append(foe)
	return chosen


func _has_teacher(place: Vector3) -> bool:
	var images: KiImages = get_tree().get_first_node_in_group("ki_images") as KiImages
	if images == null:
		return false
	for image in images.get_images():
		if image.teaches > 0 and RiftSpots.flat_distance(image.place, place) <= TEACH_REACH:
			return true
	return false


## Always true but for a boss that swung too recently. It is counted.
func _may_swing(foe: Foe) -> bool:
	if foe.get_boss() == null:
		return true
	var now: int = Engine.get_physics_frames()
	if now < int(_boss_ticks.get(foe.get_key(), 0)):
		return false
	_boss_ticks[foe.get_key()] = now + roundi(_BOSS_WAIT * Engine.physics_ticks_per_second)
	return true


func _end() -> void:
	if is_instance_valid(_ki) and _ki.heavy_landed.is_connected(_on_heavy):
		_ki.heavy_landed.disconnect(_on_heavy)
