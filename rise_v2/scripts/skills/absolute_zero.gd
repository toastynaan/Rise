extends ManualSkill
## Absolute Zero, the Cryomancer's skill. A ring of cold freezes everything
## around the player, however many are Frozen already. Heavy enemies and
## bosses turn Brittle.
##
## With the "frozen_domain" trait (Legendary) the floor stays frozen, and
## whatever walks onto it freezes too.
##
## Values read from the data file: cooldown, damage, radius, status_time
## (seconds the freeze lasts), domain_time.

const _HIT_STOP: float = 0.06
const _DOMAIN_FREEZE: float = 2.0


func _on_pressed() -> void:
	var origin: Vector3 = player.global_position
	var radius: float = value("radius", 9.0) * player.stats.get_area_multiplier()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	hit.freezes_all = true
	var ring: FrostRing = FrostRing.new()
	ring.hit = hit
	ring.reach = radius
	ring.speed = 45.0
	ring.release(self, player)
	FrostFx.ring(self, origin, radius * 0.6)
	if player.traits.has(&"frozen_domain"):
		var domain: IceSheet = IceSheets.lay(self, origin, radius, value("domain_time", 5.0) * player.stats.get_duration_multiplier(), definition.id, IceSheet.Look.ICE)
		if domain != null:
			domain.freeze_time = _DOMAIN_FREEZE
			domain.freezes_all = true
	GameEvents.camera_shake_requested.emit(0.4)
	Sfx.play(&"spell")
	HitStop.stop(_HIT_STOP)
	start_cooldown()
