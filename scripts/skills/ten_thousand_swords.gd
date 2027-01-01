extends ManualSkill
## Ten Thousand Swords, the class skill of the Sword Emperor. Forty swords
## rise behind the player and fly as one flock wherever the camera looks.
## See SwordFlock.
##
## Values read from the data file: cooldown, damage, duration, range, radius
## (half the width of the flock).
##
## With the "second_flock" trait the flock lasts two seconds longer, and
## what it kills near a wall is pinned to it (see WallPins). With the
## "sword_throne" trait the swords stay in the floor at the end, and the
## next Blade ability calls them back (see FallenSwords).

const _LONGER: float = 2.0
const _CUT_FORCE: float = 5.0

var _flock: SwordFlock
var _fallen: FallenSwords


func _ready() -> void:
	player.offense.blade_cut.connect(_on_blade_cut)


func _exit_tree() -> void:
	if is_instance_valid(_flock):
		_flock.queue_free()
	if is_instance_valid(_fallen):
		_fallen.queue_free()


func _on_pressed() -> void:
	if is_instance_valid(_flock):
		return
	if is_instance_valid(_fallen):
		_fallen.call_back()
	_flock = SwordFlock.new()
	_flock.player = player
	_flock.make_cut = _make_cut
	_flock.flight_time = value("duration", 4.0)
	if player.traits.has(&"second_flock"):
		_flock.flight_time += _LONGER
	_flock.aim_range = value("range", 24.0)
	_flock.half_width = value("radius", 1.6) * player.stats.get_area_multiplier()
	if player.traits.has(&"sword_throne"):
		_flock.is_handed_over = true
		_flock.ended.connect(_plant)
	Level.of(self).add_child(_flock)
	start_cooldown()
	Sfx.play(&"grasp")


func _make_cut() -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	hit.pins = player.traits.has(&"second_flock")
	return hit


func _plant(places: Array[Transform3D]) -> void:
	_fallen = FallenSwords.plant(Level.of(self), player, places, _make_cut)


func _on_blade_cut(_direction: Vector3) -> void:
	if is_instance_valid(_fallen):
		_fallen.call_back()
