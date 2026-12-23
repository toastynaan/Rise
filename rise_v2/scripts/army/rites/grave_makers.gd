class_name GraveMakers
extends ArmyRite
## What dying enemies do to the graves.
##
## Traits handled here:
##   gravedigger      every fifteenth enemy that dies within 12 m of the
##                    player leaves a grave
##   worthy_dead      a heavy enemy leaves a great grave
##   tainted_ground   an enemy that dies near a grave while carrying a
##                    status leaves it in the grave
##   iron_grip        an enemy that dies in a grave's grip gives a Soul,
##                    at most one a second

const _KILLS_PER_GRAVE: int = 15
const _DIG_RANGE: float = 12.0
const _TAINT_RANGE: float = 3.0
const _SOUL_EVERY: float = 1.0

var _hands: GraveHands
var _kills: int = 0
var _soul_wait: float = 0.0


func _init(owner_army: ArmySim, hands: GraveHands) -> void:
	super(owner_army)
	_hands = hands


func step(delta: float) -> void:
	_soul_wait = maxf(_soul_wait - delta, 0.0)


func on_kill(death: DeathInfo) -> void:
	if army.has_trait(&"worthy_dead") and death.type.is_heavy:
		army.graves.add(death.position, -1, true)
	elif army.has_trait(&"gravedigger"):
		if death.position.distance_to(army.player.global_position) <= _DIG_RANGE:
			_kills += 1
			if _kills >= _KILLS_PER_GRAVE:
				_kills = 0
				army.graves.add(death.position)
	if death.statuses != 0 and army.has_trait(&"tainted_ground"):
		_taint(death)
	if _soul_wait <= 0.0 and army.has_trait(&"iron_grip") and _hands.is_gripped(death.position):
		_soul_wait = _SOUL_EVERY
		army.player.souls.add(1)


## The nearest clean grave takes the first status the enemy had.
func _taint(death: DeathInfo) -> void:
	for grave in army.graves.find_near(death.position, _TAINT_RANGE):
		if grave.taint != Status.Kind.NONE:
			continue
		for kind in Status.SHOW_ORDER:
			if death.statuses & Status.flag(kind):
				grave.taint = kind as Status.Kind
				return
