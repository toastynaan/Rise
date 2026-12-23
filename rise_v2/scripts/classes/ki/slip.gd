extends TraitRule
## Slip, the Shadowboxer's Core step. An attack that misses the player hits
## the nearest other enemy as hard as one of the player's punches, at most
## four times a second. Evading, a safe moment and stepping out of the way all
## count. See HordeStrikes.
##
## With the trait crossed_blows the enemy it hits is Ruptured too.

const _NAME: StringName = &"slip"
const _MOST: int = 4
const _REACH: float = 4.0
const _FORCE: float = 5.0
const _BURST: float = 16.0
const _CHEST: Vector3 = Vector3(0.0, 1.2, 0.0)

var _ki: KiRules
var _limit: PerSecond = PerSecond.new(_MOST)


func _on_horde_ready() -> void:
	_ki = KiRules.find(self)
	horde.strikes.ask(_NAME, true)
	horde.strikes.missed.connect(_on_missed)


func _end() -> void:
	horde.strikes.ask(_NAME, false)
	horde.strikes.missed.disconnect(_on_missed)


func _on_missed(striker: Foe) -> void:
	var from: Vector3 = player.global_position
	var skip: Dictionary = {}
	if striker != null:
		from = striker.get_position()
		skip[striker.get_key()] = true
	var victim: Foe = LightningTargets.nearest(player, from, _REACH, skip)
	if victim == null or not _limit.claim():
		return
	var hit: HitInfo = _ki.make_hit(_NAME, _ki.get_punch_damage(), _FORCE)
	hit.is_secondary = true
	if player.traits.has(&"crossed_blows"):
		player.offense.add_status(hit, Status.Kind.RUPTURED, RuptureRules.TIME, _BURST)
	var place: Vector3 = victim.get_position()
	victim.strike(hit, RiftSpots.flat(place - from).normalized())
	KiFx.punch(player, from + _CHEST, place + _CHEST, 1.0, false)
	Sfx.play(&"impact", -9.0)
