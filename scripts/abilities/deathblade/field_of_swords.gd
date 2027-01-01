extends Ability
## Field of Swords (Deathblade: Necromancy + Blade). Swords stab into the
## floor in a wide ring around the thickest group. Each time the player
## cuts, dead hands swing them all inward. See SwordField.
##
## Values read from the data file: damage, cooldown, swords, ring (its
## radius), reach (how far a sword cuts), width, stand (seconds), swings,
## range.

const _GROUP_RADIUS: float = 3.5
const _CUT_FORCE: float = 4.0

var _field: SwordField


func _ready() -> void:
	player.offense.blade_cut.connect(_on_blade_cut)


func _activate() -> bool:
	var center: Vector3 = Targeting.densest(self, global_position, value("range", 14.0), _GROUP_RADIUS)
	if not Targeting.found(center):
		return false
	_field = SwordField.new()
	_field.sword_count = int(value("swords", 8.0))
	_field.ring_radius = scaled_area(value("ring", 4.6))
	_field.reach = scaled_area(value("reach", 3.6))
	_field.half_width = value("width", 1.0)
	_field.stand_time = value("stand", 8.0)
	_field.swings_left = int(value("swings", 2.0))
	_field.make_cut = _make_cut
	Level.of(self).add_child(_field)
	_field.start(center)
	return true


func _make_cut() -> HitInfo:
	return make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)


func _on_blade_cut(_direction: Vector3) -> void:
	if is_instance_valid(_field):
		_field.swing()
