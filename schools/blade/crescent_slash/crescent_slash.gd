extends Ability
## Crescent Slash (Blade). An upright crescent falls on the nearest enemy and
## splits the ground. The cut is narrow and heavy, and the splinters it tears out
## cut those around.
##
##   crescent_slash.tres    its numbers, upgrades and forms
##   crescent_strike.gd     one crescent: when it lands and whom it cuts
##   look/                  what it looks like
##
## Values read from the data file: damage, cooldown, range, length and width of
## the cut, burst (how far splinters fly), burst_share (what they deal, as a
## share of the cut), crescents.
## Switches the tiers set:
##   crossed    Twin Crescents: a second one falls across each
##   broad      how broad it is drawn
##   marches    Marching Moons: this many more fall in a row behind each
##   moons_every, moons   Ring of Moons: every so many slashes, this many fall in
##              a circle round the swordsman

const _CUT_FORCE: float = 6.0
const _BURST_FORCE: float = 5.0
## The crescent comes down from the swordsman toward the enemy. It is turned aside by
## this much, in radians, so that one sees its curve. Every fourth falls across.
const _ASLANT: float = 0.3
const _ACROSS: float = 1.0
const _ACROSS_EVERY: int = 4
const _GAP: float = 0.09
const _MARCH_STEP: float = 2.3
const _MARCH_SHARE: float = 0.5
const _SPREAD: float = 1.6
const _MOON_DISTANCE: float = 4.2

var _slash_count: int = 0
var _drop_count: int = 0


## Extra projectiles are further crescents.
func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	var own: int = int(value("crescents", 1.0))
	var total: int = own + get_extra_count()
	var foes: Array[Foe] = BladeTargets.nearest(self, global_position, value("range", 7.0), total, _SPREAD)
	if foes.is_empty():
		return false
	_slash_count += 1
	var first: Vector3 = _get_way(foes[0].get_position())
	for n in total:
		set_share(n, own)
		var place: Vector3 = foes[n % foes.size()].get_position()
		if n >= foes.size():
			place += Vector3(randf() - 0.5, 0.0, randf() - 0.5) * _SPREAD
		_strike(place, _get_way(place), n * _GAP)
	shot_share = 1.0
	if value("moons_every") > 0.0 and _slash_count % int(value("moons_every")) == 0:
		_ring_of_moons(first)
	player.offense.report_cut(first, self)
	return true


func _get_way(place: Vector3) -> Vector3:
	var way: Vector3 = (place - global_position).slide(Vector3.UP)
	if way.length_squared() < 0.01:
		return player.get_facing_direction()
	return way.normalized()


## One crescent at `place`, and all that its forms add.
func _strike(place: Vector3, way: Vector3, delay: float) -> void:
	_drop_count += 1
	var aside: float = _ASLANT
	if _drop_count % _ACROSS_EVERY == 0:
		aside = _ACROSS
	var lean: float = BladeTargets.get_seen_side(self, way, aside) * aside
	_drop(place, way.rotated(Vector3.UP, lean), way, delay)
	if is_on("crossed"):
		_drop(place, way.rotated(Vector3.UP, lean + PI * 0.5 * -signf(lean)), way, delay + _GAP)
	var share: float = shot_share
	shot_share *= _MARCH_SHARE
	for n in int(value("marches")):
		_drop(place + way * _MARCH_STEP * (n + 1), way.rotated(Vector3.UP, lean), way, delay + _GAP * (n + 1))
	shot_share = share


func _drop(place: Vector3, along: Vector3, push: Vector3, delay: float) -> void:
	var strike: CrescentStrike = CrescentStrike.new()
	strike.length = scaled_area(value("length", 3.4))
	strike.half_width = scaled_area(value("width", 0.8))
	strike.burst = scaled_area(value("burst", 1.7))
	strike.broad = value("broad", 1.0)
	strike.school = BladePaint.of(self)
	strike.cut = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	strike.splinters = make_hit(HitInfo.Kind.CUT, value("damage") * value("burst_share", 0.4), _BURST_FORCE)
	Level.of(self).add_child(strike)
	strike.start(place, along, push, delay)


## Ring of Moons.
func _ring_of_moons(first: Vector3) -> void:
	var count: int = int(value("moons"))
	for n in count:
		var way: Vector3 = first.rotated(Vector3.UP, TAU * n / count)
		_drop(global_position + way * _MOON_DISTANCE, way.cross(Vector3.UP), way, 0.18 + n * 0.035)
