class_name BorrowedStrengthRule
extends TraitRule
## The rule of the Borrowed Strength Fusion (Soul + Ki). Runs while the player
## has the "borrowed_strength" trait. See KiRules.
##
## A heavy blow executes a Fading normal enemy and bites a Fading heavy one or
## boss. The fists take that enemy's strength, and the next heavy blow uses it
## up. See BorrowedBlow for what each does. A blow that uses one takes none.
##
##   BorrowedStrengthRule.find(self)          null without the Fusion
##   rule.held                                the strengths held, oldest first
##   rule.last                                the last one taken, or -1
##   rule.worn                                that of the body worn now, or -1
##
## Class steps handled here: row_of_ghosts, the fists hold three strengths.
## the_borrowed_god, every heavy blow has the strength of the body worn, twice
## a second at most.

const GROUP: String = "borrowed_strength_rule"
const SOURCE: StringName = &"borrowed_strength"
const MOST_HELD: int = 3
## Share of the heavy blow that a borrowed strength deals.
const SHARE: float = 1.0
const _ANCESTOR_WORTH: float = 2.0

var held: Array[int] = []
var last: int = -1
var worn: int = -1
## Counted for tests.
var used: Array[int] = []

var _ki: KiRules
var _arms: BorrowedArms
var _worn_limit: PerSecond = PerSecond.new(2)
## Images that strike with their strength in the next tick: [image, way].
var _rising: Array[Array] = []


static func find(node: Node) -> BorrowedStrengthRule:
	return node.get_tree().get_first_node_in_group(GROUP) as BorrowedStrengthRule


## Ancestors: the image takes the shape of the last enemy borrowed from.
static func shape_image(node: Node, image: KiImages.Copy) -> void:
	var rule: BorrowedStrengthRule = find(node)
	if rule == null or rule.last < 0:
		return
	image.ancestor = rule.last
	image.size = lerpf(1.0, BorrowedBlow.SIZES[rule.last], 0.7)
	image.body.global_transform = SoulLook.aim(image.place, image.way, Vector3.ONE * image.size)
	var look: ShaderMaterial = image.body.material_override
	look.set_shader_parameter("pale", BorrowedBlow.COLORS[rule.last])
	look.set_shader_parameter("deep", BorrowedBlow.COLORS[rule.last].darkened(0.45))


func _enter_tree() -> void:
	add_to_group(GROUP)


func _on_horde_ready() -> void:
	_ki = KiRules.find(self)
	_ki.heavy_landed.connect(_on_heavy)
	_arms = BorrowedArms.new()
	_arms.player = player
	add_child(_arms)


func _step(_delta: float) -> void:
	var images: KiImages = get_tree().get_first_node_in_group("ki_images") as KiImages
	if images != null and not images.punched.is_connected(_on_image_punched):
		images.punched.connect(_on_image_punched)
	var due: Array[Array] = _rising
	_rising = []
	for entry in due:
		var image: KiImages.Copy = entry[0]
		var damage: float = _ki.make_hit(&"ancestors", image.damage * _ANCESTOR_WORTH).damage
		BorrowedBlow.perform(self, image.ancestor, image.place, entry[1], damage, &"ancestors")
		image.ancestor = -1


## Puts a strength in the fists, as an enemy's soul does.
func take(strength: int) -> void:
	last = strength
	var most: int = MOST_HELD if player.traits.has(&"row_of_ghosts") else 1
	held.append(strength)
	while held.size() > most:
		held.pop_front()
	_arms.show_held(held)


func _on_heavy(blow: HeavyBlow) -> void:
	if blow.hit.source == &"afterimage" or horde == null:
		return
	var damage: float = blow.hit.damage * SHARE
	var may_take: bool = held.is_empty()
	if not may_take:
		var strength: int = held.pop_front()
		_arms.show_held(held)
		_use(strength, blow, damage)
	elif worn >= 0 and player.traits.has(&"the_borrowed_god") and _worn_limit.claim():
		may_take = false
		_use(worn, blow, damage)
	for foe in blow.foes:
		var strength: int = _finish(foe, blow)
		if strength >= 0 and may_take:
			take(strength)


func _use(strength: int, blow: HeavyBlow, damage: float) -> void:
	used.append(strength)
	BorrowedBlow.perform(self, strength, blow.origin, blow.way, damage, SOURCE)


## Executes or bites one that fades. Returns its strength, or -1.
func _finish(foe: Foe, blow: HeavyBlow) -> int:
	var marks: MarkRules = horde.status.marks
	var strength: int = BorrowedBlow.read(horde, int(blow.kinds.get(foe.get_key(), -1)))
	var place: Vector3 = foe.get_position()
	if foe.is_alive():
		if not marks.is_foe_fading(foe):
			return -1
		if not marks.bite_foe(foe, SOURCE) and not marks.execute_foe(foe, SOURCE, blow.way, 6.0):
			return -1
	elif not blow.fading.get(foe.get_key(), false):
		return -1
	SoulFlights.of(self).bring(place)
	return strength


func _on_image_punched(image: KiImages.Copy, _foe: Foe, way: Vector3) -> void:
	if image.ancestor < 0:
		return
	for entry in _rising:
		if entry[0] == image:
			return
	_rising.append([image, way])


func _end() -> void:
	if is_instance_valid(_ki) and _ki.heavy_landed.is_connected(_on_heavy):
		_ki.heavy_landed.disconnect(_on_heavy)
