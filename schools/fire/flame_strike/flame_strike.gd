extends Ability
## Flame Strike: fire breaks out of the ground under the toughest enemy nearby.
##
##   flame_strike.tres    its numbers, upgrades and forms
##   flame_pillar.gd      one pillar: when it breaks out and whom it hits
##   fault_line.gd        the row of pillars of its Legendary form
##   ../shared/fire_jet.gd    how a pillar looks
##
## Values read from the data file: damage, cooldown, range, width (radius of
## the pillar), pillars (how many tough enemies are struck), crack (seconds
## the floor stays molten), erupts (seconds it goes on), melts (seconds
## armor stays soft), fault (1: a row of pillars runs to the target), dead (how
## many burning dead climb out of the crack. Needs Infernal Legion).

const _CRACK_SHARE: float = 0.12
const _EMBER_SHARE: float = 0.2
## The pillars on the way are weaker than the one at the end.
const _ROW_SHARE: float = 0.5
const _ROW_WIDTH: float = 0.75
const _ROW_HEIGHT: float = 1.9
const _ROW_START: float = 1.6
const _GRAVE_REACH: float = 0.9


## Extra projectiles are pillars under more enemies.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var own: int = maxi(int(value("pillars", 1.0)), 1)
	var foes: Array[Foe] = Foe.toughest(self, global_position, value("range", 14.0), own + get_extra_count())
	for n in foes.size():
		set_share(n, own)
		if is_on("fault"):
			_run_fault(foes[n])
		else:
			_raise(foes[n].get_position(), foes[n], 1.0, 0.35)
	shot_share = 1.0
	return not foes.is_empty()


## Makes one pillar. `strength` is a share of the full damage.
func _raise(place: Vector3, foe: Foe, strength: float, delay: float) -> void:
	var pillar: FlamePillar = FlamePillar.new()
	pillar.target = foe
	pillar.delay = delay
	pillar.radius = scaled_area(value("width", 1.2))
	if strength < 1.0:
		pillar.radius *= _ROW_WIDTH
		pillar.height = _ROW_HEIGHT
	pillar.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * strength, 0.0)
	pillar.melt_time = value("melts", 0.0)
	# Only the last one leaves a crack, or a row would burn half the view.
	if value("crack", 0.0) > 0.0 and strength >= 1.0:
		pillar.crack_hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * _CRACK_SHARE, 0.0)
		pillar.crack_time = value("crack") * player.stats.get_duration_multiplier()
	if value("erupts", 0.0) > 0.0 and strength >= 1.0:
		pillar.erupts_for = value("erupts")
		pillar.ember_hit = make_lasting_hit(HitInfo.Kind.BLUNT, value("damage") * _EMBER_SHARE, 0.0)
	if value("dead", 0.0) > 0.0 and strength >= 1.0:
		pillar.on_erupt = _open_grave
	pillar.rise(self, place)


## Open Grave. The dead climb out around the pillar.
func _open_grave(place: Vector3) -> void:
	var army: ArmySim = ArmySim.find(self)
	if army == null or army.player == null:
		return
	var amount: int = int(value("dead"))
	var turn: float = randf() * TAU
	for n in amount:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * n / amount)
		BurningDead.of(army).raise(place + out * _GRAVE_REACH)


func _run_fault(foe: Foe) -> void:
	var way: Vector3 = foe.get_position() - global_position
	way.y = 0.0
	var share: float = shot_share
	var fault: FaultLine = FaultLine.new()
	fault.target = foe
	fault.erupt = func(place: Vector3, is_last: bool) -> void:
		shot_share = share
		if is_last:
			_raise(place, foe, 1.0, 0.1)
		else:
			_raise(place, null, _ROW_SHARE, 0.0)
		shot_share = 1.0
	fault.run(self, global_position + way.limit_length(_ROW_START))
