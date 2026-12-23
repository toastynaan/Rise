extends ManualSkill
## Thunder Spear, the Stormcaller's class skill. Throws a spear of
## lightning the way the camera faces. It goes through every enemy in a
## long line, knocks them along it and leaves them Shocked. The spear in
## flight is a FlyingSpear.
##
## Values read from the data file: cooldown, damage, length, width, force,
## status_time, status_power (arc damage).
##
## Traits handled here:
##   lightning_rod  the spear stays where it ends, or in the last tough
##                  enemy it hit, and draws the player's lightning
##   three_rods     up to three spears stand at once
##   forked_spear   it throws a smaller spear to each side at each enemy

const _HIT_STOP: float = 0.05
const _ROD_TIME: float = 5.0
const _FORK_ROOM: int = 12


func _on_pressed() -> void:
	var direction: Vector3 = SkillAim.get_flat_direction(player)
	var spear: FlyingSpear = FlyingSpear.new()
	spear.direction = direction
	spear.length = value("length", 22.0)
	spear.half_width = value("width", 1.3) * player.stats.get_area_multiplier()
	spear.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force", 12.0))
	if player.traits.has(&"forked_spear"):
		spear.forks_left = _FORK_ROOM
		spear.fork_hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * 0.5, value("force", 12.0) * 0.5)
	if player.traits.has(&"lightning_rod"):
		spear.rod_time = _ROD_TIME * player.stats.get_duration_multiplier()
		spear.most_rods = 3 if player.traits.has(&"three_rods") else 1
	Level.of(self).add_child(spear)
	spear.global_position = player.global_position
	LightningFx.burst(self, player.global_position + direction, 1.5)
	LightningFx.flash(self, player.global_position + direction * 4.0, 10.0)
	GameEvents.camera_shake_requested.emit(0.45)
	Sfx.play(&"bolt")
	HitStop.stop(_HIT_STOP)
	start_cooldown()
