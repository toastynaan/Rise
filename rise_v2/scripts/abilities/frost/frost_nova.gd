extends "res://scripts/abilities/common/nova_ability.gd"
## Frost Nova (Frost). A ring of cold bursts from the player when enemies
## are close, and freezes them.
##
## Values read from the data file: everything nova_ability.gd reads, and
##   frost     seconds the ring leaves frost on the floor
##   catching  1 if enemies that bump into the Frozen freeze too
##   undertow  seconds until the ring rushes back
##   red_rime  1 if Bleeding enemies grow spikes (Red Ice). See RedSpikes
##   muster    how many summons in a plate of ice send out a small ring too
##             (Frozen Legion). See IcePlates

const _CATCH_SHARE: float = 0.5
const _MUSTER_DAMAGE: float = 0.6
const _MUSTER_REACH: float = 0.7


func _burst(radius: float) -> void:
	var ring: FrostRing = FrostRing.new()
	ring.hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	ring.reach = radius
	ring.frost_time = value("frost")
	if is_on("catching"):
		ring.catch_time = ring.hit.status_time * _CATCH_SHARE
	ring.return_after = value("undertow")
	ring.grows_spikes = is_on("red_rime")
	ring.release(self, player)
	if is_on("muster"):
		_muster(int(value("muster")))
	Sfx.play(&"blast", -8.0)


func _muster(most: int) -> void:
	var plates: IcePlates = IcePlates.of(self)
	if plates == null:
		return
	for summon in plates.get_wearers(player.global_position).slice(0, most):
		var ring: FrostRing = FrostRing.new()
		ring.hit = make_hit(HitInfo.Kind.BLUNT, value("damage") * _MUSTER_DAMAGE, 0.0)
		ring.reach = scaled_area(value("radius")) * _MUSTER_REACH
		ring.release(self, player, summon.position)
