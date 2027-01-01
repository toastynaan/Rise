extends Ability
## Sword Rain (Blade). A sword falls out of the sky on an enemy, cuts everyone
## where it lands, and stays standing in the ground for a while. It starts with one.
##
##   sword_rain.tres    its numbers, upgrades and forms
##   rain_sword.gd      one sword: how it falls, stands and breaks
##   look/              the light at its foot
##
## Values read from the data file: damage, cooldown, range, radius (how far round
## it cuts), swords, stays (seconds it stands), size (length of a blade).
## Switches the tiers set:
##   planted       Planted: what a standing sword deals to whoever walks into it,
##                 as a share of its damage
##   breaks        Breaking Steel: what it deals all round when it breaks, likewise
##   storm_every   Storm of Swords: every so many volleys ...
##   storm         ... this many more fall, all round the swordsman
##
## Extra projectiles are further swords.

const _CUT_FORCE: float = 5.0
const _SPREAD: float = 1.7
const _GAP: float = 0.07
## The storm falls between these distances from the swordsman.
const _STORM_NEAR: float = 2.0
const _STORM_FAR: float = 8.0
const _STORM_GAP: float = 0.05

var _volleys: int = 0


func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var own: int = int(value("swords", 1.0))
	var total: int = own + get_extra_count()
	var foes: Array[Foe] = BladeTargets.nearest(self, global_position, value("range", 10.0), total, _SPREAD)
	if foes.is_empty():
		return false
	for n in total:
		set_share(n, own)
		var place: Vector3 = foes[n % foes.size()].get_position()
		if n >= foes.size():
			place += Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(0.8, _SPREAD)
		_drop(place, n * _GAP)
	shot_share = 1.0
	_volleys += 1
	if value("storm_every") > 0.0 and _volleys % int(value("storm_every")) == 0:
		_bring_storm()
	player.offense.report_cut((foes[0].get_position() - global_position).slide(Vector3.UP).normalized(), self)
	return true


func _drop(place: Vector3, delay: float) -> void:
	var sword: RainSword = RainSword.new()
	# No two alike, as if an armory fell.
	sword.shape = [SwordForge.Shape.WINGED, SwordForge.Shape.GREAT, SwordForge.Shape.KATANA, SwordForge.Shape.LEAF].pick_random()
	sword.length = scaled_area(value("size", 1.8)) * randf_range(0.9, 1.1)
	sword.school = BladePaint.of(self)
	sword.radius = scaled_area(value("radius", 1.4))
	sword.stays = value("stays", 2.0) * player.stats.get_duration_multiplier()
	sword.hit = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	if value("planted") > 0.0:
		sword.standing_hit = make_hit(HitInfo.Kind.CUT, value("damage") * value("planted"), 2.0)
	if value("breaks") > 0.0:
		sword.last_hit = make_hit(HitInfo.Kind.CUT, value("damage") * value("breaks"), _CUT_FORCE)
	Level.of(self).add_child(sword)
	sword.fall(place, delay)


## Storm of Swords: a golden-angle spiral, so they stand evenly all round.
func _bring_storm() -> void:
	var count: int = int(value("storm"))
	for n in count:
		var far: float = lerpf(_STORM_NEAR, _STORM_FAR, sqrt(float(n) / count))
		_drop(global_position + Vector3.FORWARD.rotated(Vector3.UP, n * 2.4) * far, 0.1 + n * _STORM_GAP)
