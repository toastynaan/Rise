class_name ForceTraits
extends Node
## Makes the Force school's passives and class steps work.
##
## Add as a child of Player, named "ForceTraits". It expects a sibling
## named "Traits".
##
## Traits that change a throw are passed on to the swarm (see ThrowRules):
##   aftershock     launched bodies hurt and knock down all they land on
##   pile_up        enemies trip over the ones that are down
##   loaded_bodies  bodies with another school's state land like armor
##   third_hand     every fourth thrown body is thrown a second time
##   suspension     bodies with another school's state hang before a throw
##   backstop       bodies are pinned to the walls they are driven into
##   sword_dominion bodies slice what they fly through and land on
##
## Traits that act by themselves get a node of their own, a child of this
## one, for as long as the player has them. See _WORKERS.
##
## It also raises dust where a thrown body lands.
##
## Handled elsewhere: living_shot in SecondaryEffects, momentum in
## PlayerOffense, aftermath in Kinetic Slam, torn_floor in Upheaval, and
## third_step in SteppingStones.

const _WORKERS: Dictionary = {
	&"stepping_stones": preload("res://scripts/abilities/force/stepping_stones.gd"),
	&"unstoppable_force": preload("res://scripts/abilities/force/unstoppable_force.gd"),
	&"fourth_hand": preload("res://scripts/abilities/force/fourth_hand.gd"),
	&"which_way_is_down": preload("res://scripts/abilities/force/tipping_room.gd"),
}

@export var aftershock_radius: float = 2.0
@export var suspend_time: float = 1.0
@export var catch_every: int = 4
@export var pin_time: float = 2.0
@export var trip_count: int = 3

## A body that lands slower than this raises no dust, in m/s.
@export var dust_speed: float = 6.0
@export var dust_per_second: float = 14.0

var _dust_allowance: float = 0.0
var _dusty_horde: HordeSim
var _running: Dictionary = {}

@onready var _traits: PlayerTraits = $"../Traits"


func _ready() -> void:
	_traits.changed.connect(_apply_later)
	_apply_later()


## The swarm may not be ready when a trait arrives, so wait for the end
## of the frame.
func _apply_later() -> void:
	_apply.call_deferred()


func _physics_process(delta: float) -> void:
	_dust_allowance = minf(_dust_allowance + dust_per_second * delta, 4.0)


func _apply() -> void:
	for trait_name: StringName in _WORKERS:
		_set_worker(trait_name, _traits.has(trait_name))
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or horde.bodies == null:
		return
	if _dusty_horde != horde:
		_dusty_horde = horde
		horde.bodies.landed.connect(_on_body_landed)
	var rules: ThrowRules = horde.bodies.force.rules
	rules.reset()
	if _traits.has(&"aftershock"):
		rules.splash_radius = aftershock_radius
		rules.knocks_down = true
	if _traits.has(&"pile_up"):
		rules.trip_count = trip_count
	rules.loads_bodies = _traits.has(&"loaded_bodies")
	if _traits.has(&"third_hand"):
		rules.catch_every = catch_every
	if _traits.has(&"suspension"):
		rules.suspend_time = suspend_time
	if _traits.has(&"backstop"):
		rules.pin_time = pin_time
	rules.slices = _traits.has(&"sword_dominion")


func _set_worker(trait_name: StringName, is_wanted: bool) -> void:
	if is_wanted == _running.has(trait_name):
		return
	if is_wanted:
		var worker: Node = (_WORKERS[trait_name] as GDScript).new()
		add_child(worker)
		_running[trait_name] = worker
	else:
		(_running[trait_name] as Node).queue_free()
		_running.erase(trait_name)


func _on_body_landed(_index: int, place: Vector3, speed: float, _at_wall: bool) -> void:
	if speed < dust_speed or _dust_allowance < 1.0:
		return
	_dust_allowance -= 1.0
	DustClouds.puff(_dusty_horde, place + Vector3.UP * 0.2, 0.6)
