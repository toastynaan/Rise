class_name InfernalLegionRule
extends TraitRule
## The rule of the Infernal Legion Fusion (Fire + Necromancy). Runs while
## the player has the "infernal_legion" trait. See FireRules.
##
##   The dead rise     an enemy that dies Burning gets up as a burning
##                     skeleton. See BurningDead. Those their explosions kill
##                     stay down
##   Ember Guard       with Raise Warrior's form, a warrior that falls explodes.
##                     That its blows burn is in ArmySim.make_hit()

const _GUARD_STRENGTH: float = 1.3

var _army: ArmySim
var _burning: BurningDead


func _on_horde_ready() -> void:
	_army = ArmySim.find(self)
	if _army == null:
		return
	_burning = BurningDead.of(_army)
	horde.agent_killed.connect(_on_killed)
	_army.fell.connect(_on_fell)


func _end() -> void:
	if _army == null:
		return
	horde.agent_killed.disconnect(_on_killed)
	_army.fell.disconnect(_on_fell)


func _on_killed(death: DeathInfo) -> void:
	if death.statuses & Status.flag(Status.Kind.BURNING) == 0:
		return
	if death.source == BurningDead.SOURCE:
		return
	if death.source == DamnedTower.SOURCE and not player.traits.has(&"ranks_of_ash"):
		return
	_burning.raise(death.position)


func _on_fell(summon: Summon, _grave: Grave) -> void:
	if summon.unit == ArmySim.Unit.WARRIOR and _army.has_rule(&"ember_guard"):
		_burning.explode(summon.position, _GUARD_STRENGTH)
