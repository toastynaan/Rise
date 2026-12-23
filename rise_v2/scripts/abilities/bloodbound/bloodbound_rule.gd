class_name BloodboundRule
extends TraitRule
## The rule of the Bloodbound Fusion (Blood + Necromancy). Runs while the
## player has the "bloodbound" trait. See BloodRules.
##
##   Shared wounds   a third of the damage the player takes goes to the
##                   summons instead, all of it while the ranks are closed
##                   (ClosedRanks). Threads show who bears it (BloodThreads)
##   Fed by thralls  a kill by a Blood Thrall heals (HitInfo.feeds)
##
## Summons raised with health are in ArmyRecruiter.pay().

const _SHARE: float = 1.0 / 3.0
## An ordinary blow is split between this many summons, those with the most
## health. While the ranks are closed everyone bears it.
const _BEARERS: int = 6

var _army: ArmySim
var _ranks: ClosedRanks
var _threads: BloodThreads


func _on_horde_ready() -> void:
	horde.agent_killed.connect(_on_killed)
	_army = ArmySim.find(self)
	if _army == null:
		return
	_ranks = ClosedRanks.of(_army)
	_threads = BloodThreads.new()
	_threads.ranks = _ranks
	_army.add_child(_threads)
	player.health.share_damage = _share


func _end() -> void:
	if is_instance_valid(player):
		player.health.share_damage = Callable()
	if is_instance_valid(_threads):
		_threads.queue_free()


## Returns what the player still takes of a blow.
func _share(amount: float) -> float:
	var bearers: Array[Summon] = []
	for summon in _army.summons:
		if summon.is_up():
			bearers.append(summon)
	if bearers.is_empty():
		return amount
	var taken: float = amount
	if not _ranks.is_closed():
		taken *= _SHARE
		bearers.sort_custom(func(a: Summon, b: Summon) -> bool: return a.health > b.health)
		bearers = bearers.slice(0, _BEARERS)
	for summon in bearers:
		_army.hurt(summon, taken / bearers.size())
		_threads.strain(summon)
	return amount - taken


func _on_killed(death: DeathInfo) -> void:
	if death.feeds <= 0.0:
		return
	player.blood.heal_share(death.feeds)
	BloodFx.draw_in(self, death.position + Vector3.UP * death.body_scale, player, 0.16)
