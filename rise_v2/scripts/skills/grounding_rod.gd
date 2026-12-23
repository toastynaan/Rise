extends ManualSkill
## Grounding Rod, the class skill of the Plasma line. The player plants a rod
## where they aim. Every beam lets go of one end and joins the rod, so the
## web becomes a wheel around it. Run round it and the enemies that follow
## drag the spokes through the rest. The rod itself is a PlasmaRod.
##
## Values read from the data file: cooldown, damage, range, duration.
##
## Traits of the class line:
##   plasma_overlord    the rod reels its spokes in when it goes out
##   the_captive_star   a star grows on the rod and bursts at the end

const _LEAST: float = 4.0
const _FORCE: float = 12.0


func _on_pressed() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or PlasmaRule.find(self) == null:
		return
	var rod: PlasmaRod = PlasmaRod.new()
	rod.player = player
	rod.time_left = value("duration", 6.0) * player.stats.get_duration_multiplier()
	rod.reels = player.traits.has(&"plasma_overlord")
	rod.has_star = player.traits.has(&"the_captive_star")
	rod.make_hit = _make_share
	Level.of(self).add_child(rod)
	rod.global_position = _find_place(horde.nav)
	rod.start()
	var place: Vector3 = rod.global_position
	LightningBolts.draw(self, player.global_position + Vector3.UP * 1.2, place + Vector3.UP * 1.4, 0.35, 0.2, 0.4)
	LightningFx.strike(self, place, 1.8, 1.2)
	FireFx.ring(self, place, 2.4)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"bolt", -2.0)
	start_cooldown()


## Where the player aims, at least a few steps ahead, on the near side of
## any wall.
func _find_place(nav: NavGrid) -> Vector3:
	var here: Vector3 = player.global_position
	var way: Vector3 = SkillAim.get_ground_point(player, value("range", 16.0)) - here
	way.y = 0.0
	if way.length() < _LEAST:
		way = SkillAim.get_flat_direction(player) * _LEAST
	for n in 6:
		var spot: Vector3 = here + way * (1.0 - n * 0.16)
		if nav.is_walkable_at(spot) and nav.has_clear_line(here, spot):
			return Vector3(spot.x, nav.height_at(spot), spot.z)
	return here


## A hit with a share of the skill's damage.
func _make_share(share: float) -> HitInfo:
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage") * share, _FORCE)
	hit.throws = true
	hit.lift = 0.45
	return hit
