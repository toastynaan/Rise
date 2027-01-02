extends RaiseSummons
## Raise Warrior: skeletons with long black blades that climb out of the ground and hold
## the front line. Each catches the enemies that touch it and cuts at one of them.
##
##   raise_warrior.tres    its numbers, upgrades and forms
##   warrior_body.tres     its body (art_source/necromancy/raised.py)
##
## What a warrior can do is in resources/summons/warrior.tres. Values read from the
## data file are listed in RaiseSummons. Its forms:
##
##   Uncommon    warriors carry wards and hold two enemies (ArmyGrapple)
##   Rare        Legion, or Death Guard (ArmyBrain keeps them close)
##   Epic        Shield Wall. See the ShieldWall order
##               Corvane, the knight. See corvane.gd
##               Blood Thralls, with Bloodbound: their strikes open wounds
##               and their kills heal. See ArmySim.is_thrall()
##               Ember Guard, with Infernal Legion: their strikes burn, and
##               they explode when they fall. See InfernalLegionRule
##   Legendary   They Rise Again: every so often each summon with an open
##               grave climbs out at once, for free
##   Mythic      Grave Commander. See the WedgeCharge order

const _RISE_EVERY: float = 20.0

var _rise_wait: float = _RISE_EVERY


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_on("they_rise") or army == null:
		return
	_rise_wait -= delta
	if _rise_wait <= 0.0:
		# With nobody to raise, wait for the first grave.
		_rise_wait = _RISE_EVERY if _raise_all() else 0.5


func _get_rules() -> Array[StringName]:
	return [&"shields", &"death_guard", &"shield_wall", &"grave_commander", &"blood_thralls", &"ember_guard"]



func _on_upgraded() -> void:
	super()
	NamedDead.keep(self, "corvane", Corvane)


## Every grave a summon fell in gives it back. Returns false if none did.
func _raise_all() -> bool:
	var any: bool = false
	for grave in army.graves.all.duplicate():
		if not grave.is_open() or grave.unit < 0 or army.recruiter.count_missing(grave.unit) == 0:
			continue
		if army.raise_next(grave.unit, grave) != null:
			any = true
			GraveFlash.spawn(Level.of(self), grave.position, 1.8, 0.8)
	if any:
		GameEvents.camera_shake_requested.emit(0.25)
		Sfx.play(&"boss_roar", -8.0)
	return any
