extends Ability
## Throws a lance of blood at the nearest enemy. See BloodLanceShot for
## what a lance does in flight.
##
## Values read from the data file: damage, cooldown, pierce, lances, size
## (width), range, heal (for each enemy passed on the way back).
## needles (Thousand Needles, with Crimson Edge: how many each lance bursts
## into where it ends).
## stands (Copper Lance, with Live Blood: seconds it stands where it stops).
## hell (Hell Lance, with Hellfire: it burns and wounds twice. See HellCurse).
## Switches: leaves_spikes (Red Icicle, with Red Ice), leaves_blood, impales, returns, crimson_spear, heartseeker.

const _HEIGHT: float = 1.1
const _BASE_WIDTH: float = 0.45
const _SPREAD: float = 0.17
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


## Extra projectiles are lances of the same throw.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var prey: Prey = null
	var target: Vector3 = Targeting.nearest(self, global_position, value("range", 15.0))
	if is_on("impales"):
		prey = Prey.toughest(self, global_position, _IMPALE_RANGE)
		if prey != null:
			target = prey.get_place()
	if prey == null:
		target = Portals.aim(self, target)
	if not Targeting.found(target):
		return false
	var direction: Vector3 = target - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.001:
		direction = player.get_facing_direction()
	direction = direction.normalized()
	var own: int = maxi(int(value("lances", 1.0)), 1)
	for n in own + get_extra_count():
		set_share(n, own)
		var way: Vector3 = direction.rotated(Vector3.UP, get_fan_place(n, own) * _SPREAD)
		# Only the middle lance goes for the prey.
		var is_aimed: bool = n == own / 2
		_throw(direction if is_aimed else way, prey if is_aimed else null)
	shot_share = 1.0
	Sfx.play(&"spell", -5.0)
	return true


func _throw(direction: Vector3, prey: Prey) -> void:
	_thrown += 1
	var is_spear: bool = is_on("crimson_spear") and _thrown % _SPEAR_EVERY == 0
	var lance: BloodLanceShot = BloodLanceShot.new()
	lance.player = player
	lance.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 4.0)
	if is_on("hell"):
		lance.hit.wounds = 2
		lance.is_burning = true
		add_status(lance.hit, Status.Kind.BURNING, _HELL_BURN_TIME, _HELL_BURN_POWER)
	lance.half_width = scaled_area(_BASE_WIDTH * value("size", 1.0))
	lance.pierce = int(value("pierce", 3.0))
	lance.max_distance = value("range", 15.0) + 2.0
	lance.leaves_blood = is_on("leaves_blood")
	lance.leaves_spikes = is_on("leaves_spikes")
	lance.returns = is_on("returns")
	lance.heal_each = value("heal", 0.3)
	lance.prey = prey
	lance.needles = int(value("needles"))
	lance.stands = value("stands")
	if lance.stands > 0.0:
		lance.rod_hit = LightningRules.make_hit(player, definition.id, value("damage"), 2.0, value("charge", 6.0))
	if is_spear:
		lance.hit.bursts_wounds = true
		lance.half_width *= _SPEAR_SCALE
		lance.pierce = 1000
		var hunters: int = get_tree().get_nodes_in_group(BloodLanceShot.HUNTER_GROUP).size()
		if is_on("heartseeker") and hunters < _MOST_HUNTERS:
			lance.hunt_time = _HUNT_TIME
	Level.of(self).add_child(lance)
	lance.launch(global_position + Vector3.UP * _HEIGHT + direction * 0.6, direction)
