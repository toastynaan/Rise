class_name DeathbladeRule
extends TraitRule
## The rule of the Deathblade Fusion (Necromancy + Blade). Runs while the
## player has the "deathblade" trait. See BladeRules.
##
##   Spectral blades  warriors carry them (SpectralBlades), and their kills
##                    slice (ArmyCombat)
##   Same cut         when a Blade ability cuts, the three summons nearest
##                    to the player that reach an enemy make the same cut (DeadCuts)
##   Two sides        an enemy cut from two sides at once loses a limb
##                    (TwoSides)

const _COPIES: int = 3
## Summons further than this from the player do not copy.
const _COPY_RANGE: float = 16.0
## Where the player's cut is taken to land, in meters ahead of them.
const _CUT_AHEAD: float = 2.5
const _TARGET_RANGE: float = 8.0

var _army: ArmySim
var _blades: SpectralBlades


func _ready() -> void:
	player.offense.blade_cut.connect(_on_blade_cut)


func _on_horde_ready() -> void:
	horde.bodies.two_sides = TwoSides.new(horde)
	_army = ArmySim.find(self)
	if _army != null:
		_blades = SpectralBlades.new()
		_army.add_child(_blades)


func _step(delta: float) -> void:
	horde.bodies.two_sides.step(delta)


func _end() -> void:
	horde.bodies.two_sides = null
	if is_instance_valid(_blades):
		_blades.queue_free()


func _on_blade_cut(direction: Vector3) -> void:
	if _army == null:
		return
	var ahead: Vector3 = player.global_position + direction * _CUT_AHEAD
	var target: Vector3 = Targeting.nearest(self, ahead, _TARGET_RANGE)
	if not Targeting.found(target):
		target = player.global_position + direction * _TARGET_RANGE
	for summon in _get_nearest(target):
		DeadCuts.copy(_army, summon, player.offense.last_cutter, target)


## The summons nearest to the player whose cut would meet somebody. One
## that an ability is leading has other things to do.
func _get_nearest(target: Vector3) -> Array[Summon]:
	var origin: Vector3 = player.global_position
	var near: Array[Summon] = []
	for summon in _army.summons:
		if summon.is_up() and not summon.is_led and summon.position.distance_to(origin) <= _COPY_RANGE and DeadCuts.can_reach(summon, player.offense.last_cutter, target):
			near.append(summon)
	near.sort_custom(func(a: Summon, b: Summon) -> bool:
		return origin.distance_squared_to(a.position) < origin.distance_squared_to(b.position))
	return near.slice(0, _COPIES)
