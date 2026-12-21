class_name DeathDirector
extends Node3D
## Decides what each enemy death looks like, so the game can afford
## hundreds of them.
##
## Attach to the Gore root (scenes/gore/gore.tscn):
##
##   Gore (Node3D)                      <- this script. In group "gore".
##   ├── Ragdolls (Node3D)              <- ragdoll_pool.gd
##   ├── Gibs (Node3D)                  <- gib_sim.gd
##   ├── Splats (MultiMeshInstance3D)   <- blood_splats.gd
##   └── Bursts (Node3D)                <- blood_bursts.gd
##
## Every death gets a blood burst and a floor splat. Then one of three tiers:
##   Full     a physics ragdoll. Used for deaths near the camera, limited
##            per second and by the size of the ragdoll pool.
##   Cheap    a body, or its two halves, thrown along an arc by GibSim.
##   Minimal  only blood. Used when the cheap tier is full too.

## Deaths further from the camera than this never get a ragdoll.
@export var full_range: float = 22.0
## Most new ragdolls per second.
@export var full_per_second: float = 12.0
## Extra upward speed given to the top half of a cheaply cut body.
@export var cut_pop_speed: float = 3.0

## Deaths per tier since the level loaded. Shown by the debug HUD.
var full_deaths: int = 0
var cheap_deaths: int = 0
var minimal_deaths: int = 0

var _full_allowance: float = 0.0

@onready var ragdolls: RagdollPool = $Ragdolls
@onready var gibs: GibSim = $Gibs
@onready var splats: BloodSplats = $Splats
@onready var bursts: BloodBursts = $Bursts


## The level's gore, from any node in it. Null if the level has none.
static func find(node: Node) -> DeathDirector:
	return node.get_tree().get_first_node_in_group("gore") as DeathDirector


func _ready() -> void:
	add_to_group("gore")
	gibs.piece_landed.connect(_on_piece_landed)
	# The horde may be later in the scene, so look for it once all is loaded.
	_connect_to_horde.call_deferred()


func _process(delta: float) -> void:
	# Saving up at most half a second of ragdolls keeps one big blast from
	# starting dozens in a single frame.
	_full_allowance = minf(_full_allowance + full_per_second * delta, full_per_second * 0.5)


func _connect_to_horde() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		horde.agent_killed.connect(_on_agent_killed)


func _on_agent_killed(death: DeathInfo) -> void:
	var chest: Vector3 = death.position + Vector3.UP * 1.1 * death.body_scale
	bursts.fire(chest, death.velocity, death.body_scale)
	splats.add(death.position, randf_range(0.8, 1.4) * death.body_scale)
	Sfx.play(&"kill", -8.0)

	if _try_full(death):
		full_deaths += 1
	elif _try_cheap(death):
		cheap_deaths += 1
	else:
		minimal_deaths += 1
		splats.add(death.position + _random_offset(0.8), randf_range(0.6, 1.2) * death.body_scale)


## Shows the death of a boss. It always gets a ragdoll if one can be spared.
func show_big_death(death: DeathInfo) -> void:
	for n in 4:
		bursts.fire(death.position + Vector3.UP * death.body_scale, _random_offset(1.0) + Vector3.UP, death.body_scale)
		splats.add(death.position + _random_offset(1.5), randf_range(1.5, 2.5) * death.body_scale)
	var ragdoll: Ragdoll = ragdolls.acquire()
	if ragdoll != null:
		ragdoll.activate(death, [])


## Shows the death of one of the player's summons: bones thrown aside,
## with no blood.
func show_summon_death(death: DeathInfo) -> void:
	if gibs.has_room(1):
		gibs.add(GibSim.Piece.WHOLE, death, death.velocity)


func _try_full(death: DeathInfo) -> bool:
	# A thrown body must follow its exact arc, which only the cheap tier does.
	if death.thrown:
		return false
	if _full_allowance < 1.0 or not _is_near_camera(death.position):
		return false
	var ragdoll: Ragdoll = ragdolls.acquire()
	if ragdoll == null:
		return false
	_full_allowance -= 1.0
	var seams: Array[int] = []
	if death.kind == HitInfo.Kind.CUT:
		seams = SliceRules.seams_for(death.cut_height, death.cut_diagonal)
	ragdoll.activate(death, seams)
	return true


func _try_cheap(death: DeathInfo) -> bool:
	if death.kind != HitInfo.Kind.CUT:
		if not gibs.has_room(1):
			return false
		gibs.add(GibSim.Piece.WHOLE, death, death.velocity)
		return true

	if not gibs.has_room(2):
		return false
	var pop: Vector3 = Vector3.UP * cut_pop_speed + _random_offset(1.5)
	gibs.add(GibSim.Piece.UPPER, death, death.velocity + pop)
	gibs.add(GibSim.Piece.LOWER, death, death.velocity * 0.3 - _random_offset(0.8))
	return true


func _is_near_camera(position: Vector3) -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return true
	return camera.global_position.distance_to(position) <= full_range


func _on_piece_landed(position: Vector3, body_scale: float) -> void:
	splats.add(position - Vector3.UP * 0.2 * body_scale, randf_range(0.4, 0.8) * body_scale)


func _random_offset(spread: float) -> Vector3:
	return Vector3(randf_range(-spread, spread), 0.0, randf_range(-spread, spread))
