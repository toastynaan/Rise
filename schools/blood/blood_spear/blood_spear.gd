extends Ability
## Blood Spear: a fast spear of hard blood that opens a wound in whoever it pierces.
## In base that is one enemy.
##
##   blood_spear.tres    its numbers, upgrades and forms
##   spear_shot.gd       one spear: how it flies and whom it hits
##   spear_pin.gd        Impale: how it holds the one it has caught
##   look/               the head of hard blood and its winding tail
##
## Values read from the data file: damage, cooldown, speed, pierce, lances (spears
## of one throw), size (width), range, heal (for each enemy passed on the way
## back).
## needles (Thousand Needles, with Crimson Edge: how many each spear bursts
## into where it ends).
## stands (Copper Lance, with Live Blood: seconds it stands where it stops).
## hell (Hell Lance, with Hellfire: it burns and wounds twice. See HellCurse).
## Switches: leaves_spikes (Red Icicle, with Red Ice), leaves_blood, impales,
## returns, crimson_spear, heartseeker.
##
## Its forms can all be on at the same time.

const _HAND: float = 1.25
const _CHEST: float = 1.0
const _BASE_WIDTH: float = 0.45
## The spears of a throw leave in a wide fan, then each bends to its own enemy.
const _SPREAD: float = 0.34
const _SPEAR_EVERY: int = 5
const _SPEAR_SCALE: float = 1.9
const _HUNT_TIME: float = 5.0
const _MOST_HUNTERS: int = 3
const _IMPALE_RANGE: float = 13.0
const _HELL_BURN_TIME: float = 5.0
const _HELL_BURN_POWER: float = 4.0

var _thrown: int = 0
var _curse: HellCurse = HellCurse.new()


func _physics_process(delta: float) -> void:
	super(delta)
	if is_on("hell"):
		_curse.step(player, delta)


## Extra projectiles are spears of the same throw.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var reach: float = value("range", 15.0)
	var prey: Prey = Prey.toughest(self, global_position, _IMPALE_RANGE) if is_on("impales") else null
	var target: Vector3 = prey.get_place() if prey != null else Portals.aim(self, Targeting.nearest(self, global_position, reach))
	if not Targeting.found(target):
		return false
	var hand: Vector3 = global_position + Vector3.UP * _HAND
	var direction: Vector3 = target + Vector3.UP * _CHEST - hand
	if direction.slide(Vector3.UP).length_squared() < 0.01:
		direction = player.get_facing_direction()
	direction = direction.normalized()
	var own: int = maxi(int(value("lances", 1.0)), 1)
	# The side spears each find an enemy of their own. Left without one, they go for
	# the same as the middle spear.
	var first: Prey = prey if prey != null else Prey.nearest(self, global_position, reach)
	var taken: Dictionary = {}
	if first != null:
		taken[first.key] = true
	for n in own + get_extra_count():
		set_share(n, own)
		# Only the middle spear goes for the prey.
		if n == own / 2:
			_throw(hand, direction, prey, null)
			continue
		var other: Prey = Prey.nearest(self, global_position, reach, taken)
		if other == null:
			other = first
		else:
			taken[other.key] = true
		_throw(hand, direction.rotated(Vector3.UP, get_fan_place(n, own) * _SPREAD), null, other)
	shot_share = 1.0
	Sfx.play(&"spell", -5.0)
	return true


func _throw(hand: Vector3, direction: Vector3, prey: Prey, bends_to: Prey) -> void:
	_thrown += 1
	var spear: BloodSpearShot = BloodSpearShot.new()
	spear.player = player
	spear.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 4.0)
	if is_on("hell"):
		spear.hit.wounds = 2
		spear.is_burning = true
		add_status(spear.hit, Status.Kind.BURNING, _HELL_BURN_TIME, _HELL_BURN_POWER)
	spear.speed = value("speed", 40.0)
	spear.half_width = scaled_area(_BASE_WIDTH * value("size", 1.0))
	spear.pierce = int(value("pierce", 1.0))
	spear.max_distance = value("range", 15.0) + 2.0
	spear.leaves_blood = is_on("leaves_blood")
	spear.leaves_spikes = is_on("leaves_spikes")
	spear.returns = is_on("returns")
	spear.heal_each = value("heal", 0.3)
	spear.prey = prey
	spear.bends_to = bends_to
	spear.needles = int(value("needles"))
	spear.stands = value("stands")
	if spear.stands > 0.0:
		spear.rod_hit = LightningRules.make_hit(player, definition.id, value("damage"), 2.0, value("charge", 6.0))
	if is_on("crimson_spear") and _thrown % _SPEAR_EVERY == 0:
		spear.hit.bursts_wounds = true
		spear.half_width *= _SPEAR_SCALE
		spear.pierce = 1000
		if is_on("heartseeker") and get_tree().get_nodes_in_group(BloodSpearShot.HUNTER_GROUP).size() < _MOST_HUNTERS:
			spear.hunt_time = _HUNT_TIME
	Level.of(self).add_child(spear)
	spear.launch(hand + direction.slide(Vector3.UP).normalized() * 0.7, direction)
	BloodSplash.hit(self, hand + direction * 0.7, direction, 0.7)
