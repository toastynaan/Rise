class_name ArmyRites
extends Node
## The Necromancy passives and class steps that are not part of an
## ability or an order. Each rite is a small script of its own.
##
## Attach to a Node child of Army, named "Rites".
##
##   GraveMakers   graves that enemies leave (gravedigger, worthy_dead,
##                 tainted_ground), Souls from the grip (iron_grip)
##   GraveHands    what an open grave does to enemies (grasping_hands,
##                 iron_grip, tainted_ground)
##   GraveWalk     running over a grave raises its summon (grave_walk)
##   DeadWeight    the fallen keep their grip (dead_weight)
##   Arise         a slain enemy serves the player (arise)
##
## Orders of the whole army are in scripts/army/orders. StolenCurses is
## asked directly by ArmyCombat.

var _rites: Array[ArmyRite] = []


func _physics_process(delta: float) -> void:
	for rite in _rites:
		rite.step(delta)


## Called by ArmySim once it has found the player and the horde.
func start(army: ArmySim) -> void:
	var hands: GraveHands = GraveHands.new(army)
	_rites = [GraveMakers.new(army, hands), hands, GraveWalk.new(army), DeadWeight.new(army), Arise.new(army)]
	army.horde.agent_killed.connect(_on_agent_killed)
	army.fell.connect(_on_fell)


func _on_agent_killed(death: DeathInfo) -> void:
	for rite in _rites:
		rite.on_kill(death)


func _on_fell(summon: Summon, grave: Grave) -> void:
	for rite in _rites:
		rite.on_fall(summon, grave)
