extends RaiseSummons
## Bone Colossus. A giant that slams the ground, throws the crowd back and
## holds six enemies.
##
##   Uncommon    it can hold one heavy enemy as well (ArmyGrapple)
##   Rare        Twin Colossi, or Titan
##   Epic        Grave Eater: below half health it pulls open graves into
##               its body. Each heals it and widens its next slam
##   Epic, Grave Tide   Siege Giant: it throws what stands next to it. See
##               SiegeGiant
##               Flesh Colossus, with Bloodbound: it drinks spilled blood
##               to heal, and wades to it when hurt
##               Glacier Colossus, with Frozen Legion: Frozen enemies
##               stick to it and take blows for it. See StuckBodies
##               Living Mast, with Storm Legion: Lightning Bolt strikes it
##               and runs into whom it holds. See LivingMast
##               Buried Fist, with Rift Legion: its fist comes up
##               through the open graves as well. See BuriedFists
##               Sparring Giant, with Hollow Fist: it swats enemies knocked
##               into it back to the player. See SparringGiant
##   Legendary   Falling Tower: when it falls it topples onto the crowd.
##               See FallingTower

const _EAT_EVERY: float = 0.6
const _EAT_RANGE: float = 11.0
const _EAT_HEAL: float = 0.2
const _EAT_SLAM: float = 0.15
## Four graves widen a slam by this much. More only heal.
const _MAX_SLAM: float = 1.6
const _DRINK_EVERY: float = 0.25
const _DRINK_REACH: float = 2.6
const _CELLS_PER_DRINK: int = 5
## The share of its full health that one cell of blood gives back.
const _CELL_HEAL: float = 0.012
## Under this share of its health it looks for blood this far away.
const _THIRSTY_BELOW: float = 0.7
const _SCENT_RANGE: float = 9.0
## It swells while it drinks, up to this many times its size.
const _SWELL: float = 1.12

## Damage of a body that a Siege Giant throws.
const _SIEGE_DAMAGE: float = 24.0

var _siege: SiegeGiant = SiegeGiant.new()
var _sparring: SparringGiant = SparringGiant.new()
var _stuck: StuckBodies = StuckBodies.new()
var _eat_wait: float = 0.0
var _drink_wait: float = 0.0
var _is_listening: bool = false


func _physics_process(delta: float) -> void:
	super(delta)
	if army == null:
		return
	if not _is_listening:
		_is_listening = true
		army.fell.connect(_on_fell)
	if is_on("siege"):
		_siege.step(army, _SIEGE_DAMAGE, delta)
	if is_on("sparring_giant"):
		_sparring.step(army, delta)
	if is_on("glacier_colossus"):
		_stuck.step(army, delta)
	if is_on("grave_eater"):
		_eat_wait -= delta
		if _eat_wait <= 0.0:
			_eat_wait = _EAT_EVERY
			_feed()
	if is_on("flesh_colossus"):
		_drink_wait -= delta
		if _drink_wait <= 0.0:
			_drink_wait = _DRINK_EVERY
			_drink()


func _exit_tree() -> void:
	super()
	_stuck.let_all_go()


func _get_rules() -> Array[StringName]:
	return [&"heavy_grip", &"falling_tower", &"flesh_colossus", &"living_mast", &"buried_fist"]


func _feed() -> void:
	for giant in army.summons:
		if giant.unit != ArmySim.Unit.COLOSSUS or not giant.is_up() or giant.health > giant.max_health * 0.5:
			continue
		if giant.slam_bonus >= _MAX_SLAM - 0.01:
			continue
		var grave: Grave = army.graves.find_nearest(giant.position, _EAT_RANGE)
		if grave == null:
			return
		army.graves.use(grave)
		giant.health += giant.max_health * _EAT_HEAL
		giant.slam_bonus = minf(giant.slam_bonus + _EAT_SLAM, _MAX_SLAM)
		# The bones fly from the grave to the giant.
		var way: Vector3 = giant.position - grave.position
		way.y = 0.0
		army.bones.burst(grave.position, 14, way * 1.35 + Vector3.UP * 8.0, 1.1)
		GraveFlash.spawn(Level.of(self), grave.position, 1.6, 0.7)
		Sfx.play(&"grasp", -6.0)


func _drink() -> void:
	var blood: SpilledBlood = SpilledBlood.of(self)
	for giant in army.summons:
		if giant.unit != ArmySim.Unit.COLOSSUS or not giant.is_up() or giant.health >= giant.max_health:
			continue
		var places: PackedVector3Array = blood.get_places(giant.position, _DRINK_REACH * giant.type.body_scale * 0.5)
		if places.is_empty():
			if giant.health < giant.max_health * _THIRSTY_BELOW:
				_wade_to_blood(giant, blood)
			continue
		var cells: int = 0
		for place in places.slice(0, _CELLS_PER_DRINK):
			cells += blood.drink(place, 0.1, 1)
			if cells <= 3:
				BloodFx.tendril(self, place, giant.position + Vector3.UP * 1.15 * giant.size, 0.13)
		giant.health = minf(giant.health + giant.max_health * _CELL_HEAL * cells, giant.max_health)
		giant.size = minf(giant.size * 1.05, giant.type.body_scale * _SWELL)


## Sends the giant to the closest blood for a moment. It fights on the way.
func _wade_to_blood(giant: Summon, blood: SpilledBlood) -> void:
	var best: Vector3 = Vector3.INF
	for place in blood.get_places(giant.position, _SCENT_RANGE):
		if not best.is_finite() or giant.position.distance_squared_to(place) < giant.position.distance_squared_to(best):
			best = place
	if best.is_finite() and best.distance_to(player.global_position) <= _SCENT_RANGE * 1.5:
		FarSide.of(army).post(giant, best, _DRINK_EVERY * 2.0)


func _on_fell(summon: Summon, _grave: Grave) -> void:
	if summon.unit != ArmySim.Unit.COLOSSUS or not is_on("falling_tower"):
		return
	var way: Vector3 = summon.get_forward()
	var target: Vector3 = Targeting.densest(self, summon.position, 14.0, 3.0)
	if Targeting.found(target) and target.distance_to(summon.position) > 0.5:
		way = target - summon.position
	way.y = 0.0
	FallingTower.spawn(army, summon, way.normalized())
