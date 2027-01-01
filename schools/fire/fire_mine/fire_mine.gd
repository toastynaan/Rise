extends Ability
## Fire Mine: while enemies are near, mines drop where the player runs. Whoever
## steps on one sets it off. It rewards leading a crowd over ground that one has
## been to.
##
##   fire_mine.tres       its numbers, upgrades and forms
##   mine.gd              one mine: when it goes off and whom it hits
##   look/                how a mine looks while it lies there
##
## Values read from the data file: damage, cooldown, radius, force, lasts
## (seconds a mine lies there), most (how many lie at once), smoulders (seconds
## the crater burns), field (Minefield: how many small ones each drop lays),
## ripens (Patient Mine: how much stronger it gets each second), bounds (1:
## Bounding), chains (Dominoes: how much stronger the next one is).
##
## An extra projectile is one more mine in every drop.
## Its forms can all be on at the same time.

const _NEAR: float = 15.0
## They lie at least this far apart, in meters.
const _APART: float = 1.5
## Minefield: how far from the middle the small ones lie, and how much of a
## full one they are.
const _FIELD_REACH: float = 1.5
const _FIELD_SHARE: float = 0.55
const _FIELD_SIZE: float = 0.78
const _SMOULDER_SHARE: float = 0.13
const _MOST: int = 24

var _mines: Array[Mine] = []
var _turn: float = 0.0


func _exit_tree() -> void:
	for mine in _mines:
		if is_instance_valid(mine):
			mine.queue_free()


func adds_projectiles() -> bool:
	return true


func _activate() -> bool:
	_forget_the_spent()
	var own: int = maxi(int(value("field")), 1)
	var in_a_drop: int = own + get_extra_count()
	var most: int = mini(int(value("most", 4.0)) * in_a_drop, _MOST)
	if _mines.size() + in_a_drop > most or not player.is_on_floor():
		return false
	if not Targeting.found(Targeting.nearest(self, global_position, _NEAR)):
		return false
	var here: Vector3 = player.global_position
	if _mines.any(func(mine: Mine) -> bool: return mine.global_position.distance_to(here) < _APART):
		return false
	var share: float = _FIELD_SHARE if value("field") > 0.0 else 1.0
	var size: float = _FIELD_SIZE if value("field") > 0.0 else 1.0
	_turn += 1.1
	# More of them make a wider circle, so that they never lie on a heap.
	var out_by: float = maxf(_FIELD_REACH, in_a_drop * _APART / TAU) if in_a_drop > 1 else 0.0
	for n in in_a_drop:
		set_share(n, own)
		_lay(here + Vector3.FORWARD.rotated(Vector3.UP, _turn + TAU * n / in_a_drop) * out_by, share, size)
	shot_share = 1.0
	Sfx.play(&"land", -12.0)
	return true


## Those that have gone off.
func _forget_the_spent() -> void:
	for n in range(_mines.size() - 1, -1, -1):
		if not is_instance_valid(_mines[n]) or not _mines[n].is_lying():
			_mines.remove_at(n)


func _lay(place: Vector3, share: float, size: float) -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or not horde.nav.is_walkable_at(place):
		return
	var damage: float = value("damage") * share
	var mine: Mine = Mine.new()
	mine.hit = make_hit(HitInfo.Kind.BLUNT, damage, value("force", 10.0))
	mine.hit.lift = 0.9
	mine.radius = scaled_area(value("radius", 2.0)) * size
	mine.size = size
	mine.time_left = value("lasts", 12.0) * player.stats.get_duration_multiplier()
	mine.ripens = value("ripens")
	mine.bounds = is_on("bounds")
	mine.chains = value("chains")
	if value("smoulders") > 0.0:
		mine.smoulder_time = value("smoulders") * player.stats.get_duration_multiplier()
		mine.smoulder_hit = make_lasting_hit(HitInfo.Kind.BLUNT, damage * _SMOULDER_SHARE, 0.0)
	Level.of(self).add_child(mine)
	mine.lie_at(Vector3(place.x, horde.nav.height_at(place), place.z))
	_mines.append(mine)
