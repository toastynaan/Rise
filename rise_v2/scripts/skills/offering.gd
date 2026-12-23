extends ManualSkill
## Offering, the Bloodrager's skill. The player gives up a third of their
## health. Everything near is thrown back, wounded, and hurt by several
## times that amount.
##
## Under 45% health a third would take the player below what Blood may take.
## Then nothing is paid and the blow is half as hard. See PlayerBlood.
##
## With the "paid_in_full" trait the health comes back if the blow kills ten.
##
## Values read from the data file: cooldown, share (of current health),
## damage (for each health paid), force, radius, wounds.

const _REFUND_KILLS: int = 10
const _IMPACT_SHARE: float = 0.35


func _on_pressed() -> void:
	var horde: HordeSim = HordeSim.find(self)
	var price: float = player.health.get_current_health() * value("share", 0.333)
	var before: float = player.health.get_current_health()
	var strength: float = player.blood.pay(price)
	var paid: float = before - player.health.get_current_health()
	var radius: float = value("radius", 7.0) * player.stats.get_area_multiplier()
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, price * value("damage", 5.0) * strength, value("force", 15.0))
	hit.lift = 0.6
	hit.throws = true
	hit.impact_damage = hit.damage * _IMPACT_SHARE
	hit.wounds = int(value("wounds", 3.0))
	var place: Vector3 = player.global_position
	var alive: int = horde.query_circle(place, radius).size()
	Hits.circle(self, place, radius, hit)
	var killed: int = alive - horde.query_circle(place, radius).size()
	if killed >= _REFUND_KILLS and player.traits.has(&"paid_in_full"):
		player.blood.give_back(paid)
		_draw_health_back()
	Destruction.blast(get_tree(), place, radius * 0.7, value("force", 15.0))
	_show(place, radius)
	start_cooldown()


func _show(place: Vector3, radius: float) -> void:
	BloodFx.burst(self, place, radius)
	BloodFx.ring(self, place + Vector3.UP * 0.5, radius * 0.7)
	BloodFx.mist(self, place + Vector3.UP, 1.6)
	SpilledBlood.of(self).spill(place, 2.4)
	for n in 14:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 14.0 + randf_range(-0.15, 0.15))
		BloodFx.tendril(self, place + Vector3.UP * 1.1, place + way * radius * randf_range(0.6, 0.95) + Vector3.UP * randf_range(0.2, 1.6), 0.15)
	GameEvents.camera_shake_requested.emit(0.6)
	Sfx.play(&"blast")


func _draw_health_back() -> void:
	for n in 10:
		var from: Vector3 = player.global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 10.0) * 4.0
		BloodFx.draw_in(self, from + Vector3.UP, player, 0.22, 0.25 + 0.03 * n)
