extends ManualSkill
## The Long Silence, the class skill of the Cold Steel line. One flat cut
## crosses a half circle in front of the player. For a second nothing seems
## to happen. Then the enemies it touched fall in two or freeze. See
## SilentCut.
##
## Values read from the data file: cooldown, damage, radius, below (share of
## health under which a normal enemy falls), tough (damage of the cut on
## heavy enemies and bosses, as a multiple), freeze_time.
##
## Traits of the class line:
##   white_silence    whoever it freezes is white, so the next cut kills
##   the_last_winter  the cut runs full circle, and returns two seconds later

const _FORCE: float = 2.0
const _RETURN_DELAY: float = 2.0


func _on_pressed() -> void:
	start_cooldown()
	var is_winter: bool = player.traits.has(&"the_last_winter")
	_cut(is_winter, 0.0)
	if is_winter:
		_cut(true, _RETURN_DELAY)


func _cut(is_full: bool, delay: float) -> void:
	var cut: SilentCut = SilentCut.new()
	cut.delay = delay
	cut.center = player.global_position
	cut.way = SkillAim.get_flat_direction(player)
	cut.radius = value("radius", 14.0)
	cut.is_full = is_full
	cut.below = value("below", 0.6)
	cut.whitens = player.traits.has(&"white_silence")
	cut.kill_hit = make_hit(HitInfo.Kind.CUT, value("damage"), _FORCE)
	cut.kill_hit.cut_height = SliceRules.CUT_AT_HIPS
	cut.freeze_hit = make_hit(HitInfo.Kind.CUT, value("damage"), 0.0)
	cut.tough_hit = make_hit(HitInfo.Kind.CUT, value("damage") * value("tough", 3.0), _FORCE)
	for hit: HitInfo in [cut.freeze_hit, cut.tough_hit]:
		player.offense.add_status(hit, Status.Kind.FROZEN, value("freeze_time", 3.0), 0.0)
	cut.player = player
	Level.of(self).add_child(cut)
