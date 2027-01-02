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
@export var full_range: float = 26.0
## Most new ragdolls per second.
@export var full_per_second: float = 18.0
## Extra upward speed given to the top half of a cheaply cut body.
@export var cut_pop_speed: float = 3.0
## A body hit this far past zero, as a share of its full health, comes
## apart at every joint.
@export var burst_overkill: float = 2.5
## A ragdoll closer than this to a blast is thrown by it, in meters.
const _RAGDOLL_LIFT: float = 0.5
## How fast blood leaves the back of a body that was pierced.
const _BORE_SPRAY: float = 7.0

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
	gibs.piece_dripped.connect(drip)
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
		for type_id in FloorCast.current().get_type_ids():
			gibs.prepare(BodyKind.of(horde.enemy_types[type_id]))


## Shows a death that was held back, for example of a body that flew on.
func show_death(death: DeathInfo) -> void:
	_on_agent_killed(death)


func _on_agent_killed(death: DeathInfo) -> void:
	if death.vanishes:
		return
	if (death.iced or death.shatters) and IceShatter.show_death(self, death):
		cheap_deaths += 1
		return
	var kind: BodyKind = BodyKind.of(death.type)
	var is_burst: bool = death.overkill >= burst_overkill * kind.toughness
	# A thrown body must land where it was aimed.
	if not death.thrown:
		death.velocity *= kind.flight
	var chest: Vector3 = death.position + Vector3.UP * 1.1 * death.body_scale
	# What goes through a body takes the blood out with it, at the back.
	var spray: Vector3 = death.velocity + death.bore * _BORE_SPRAY
	bursts.fire(chest, spray, death.body_scale, kind.blood)
	splats.add(death.position, randf_range(0.8, 1.4) * death.body_scale, kind.blood)
	Sfx.play(&"kill", -8.0)
	_spray_wall(chest, spray, death.body_scale, kind.blood)
	if is_burst:
		bursts.fire(chest, Vector3.UP * 2.0, death.body_scale * 1.6, kind.blood)
		splats.add(death.position + _random_offset(0.7), randf_range(1.4, 2.2) * death.body_scale, kind.blood)

	_drop_carried(death, kind)
	if death.pins and WallPins.try_pin(self, ragdolls, death):
		full_deaths += 1
	elif _try_full(death, is_burst):
		full_deaths += 1
	elif _try_cheap(death, is_burst):
		cheap_deaths += 1
	else:
		minimal_deaths += 1
		splats.add(death.position + _random_offset(0.8), randf_range(0.6, 1.2) * death.body_scale, kind.blood)


## Throws one limb off a body that is still alive.
func show_lost_limb(limb: DeathInfo, part: int) -> void:
	var kind: BodyKind = BodyKind.of(limb.type)
	bursts.fire(limb.position + Vector3.UP * limb.body_scale, limb.velocity, limb.body_scale * 0.7, kind.blood)
	if not gibs.has_room(1):
		return
	var piece: GibSim.Piece = GibSim.Piece.ARM
	if part == MannequinSpec.Part.LEG_LEFT or part == MannequinSpec.Part.LEG_RIGHT:
		piece = GibSim.Piece.LEG
	elif part == MannequinSpec.Part.HEAD:
		piece = GibSim.Piece.HEAD
	gibs.add(piece, limb, limb.velocity)
	if part == kind.carried_by:
		_drop_carried(limb, kind)


## A body was driven into the wall nearest to `position`.
func show_wall_hit(position: Vector3, bounce: Vector3) -> void:
	_spray_wall(position + Vector3.UP * randf_range(0.8, 1.6), -bounce.normalized() * 6.0, 1.3)
	bursts.fire(position + Vector3.UP, bounce, 0.8)
	Sfx.play(&"impact", -10.0)


## Throws the ragdolls near a blast, so the dead fly as well as the living.
func push_dead(center: Vector3, radius: float, force: float) -> void:
	ragdolls.push(center, radius, force, _RAGDOLL_LIFT)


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


func _try_full(death: DeathInfo, is_burst: bool) -> bool:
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
	if is_burst:
		seams.assign(range(MannequinSpec.SEAM_COUNT))
	ragdoll.activate(death, seams)
	return true


func _try_cheap(death: DeathInfo, is_burst: bool) -> bool:
	if death.kind != HitInfo.Kind.CUT and not (is_burst and gibs.has_room(2)):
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


## What the body carried flies off by itself, higher than the body.
func _drop_carried(death: DeathInfo, kind: BodyKind) -> void:
	if not kind.has_carried() or death.missing & (1 << kind.carried_by) != 0:
		return
	if gibs.has_room(3) and _is_near_camera(death.position):
		gibs.add(GibSim.Piece.CARRIED, death, death.velocity * randf_range(0.5, 0.9) + Vector3.UP * randf_range(3.0, 6.0) + _random_offset(2.0))


## Puts blood on a wall within reach of the spray.
func _spray_wall(from: Vector3, direction: Vector3, size: float, blood: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	var flat: Vector3 = Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.01 or not _is_near_camera(from):
		return
	var reach: Vector3 = flat.normalized() * 2.8 + Vector3.UP * randf_range(-0.3, 0.7)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + reach, 1)
	var result: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not result.is_empty() and absf(result["normal"].y) < 0.3:
		splats.add_on_wall(result["position"], result["normal"], randf_range(1.0, 2.0) * size, blood)


func _is_near_camera(position: Vector3) -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return true
	return camera.global_position.distance_to(position) <= full_range


func _on_piece_landed(position: Vector3, body_scale: float, blood: Color) -> void:
	splats.add(position - Vector3.UP * 0.2 * body_scale, randf_range(0.4, 0.8) * body_scale, blood)


## Blood runs out of a body that has come to rest.
func leave_pool(position: Vector3, body_scale: float, blood: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	var nav: NavGrid = HordeSim.find(self).nav
	if nav.is_walkable_at(position):
		splats.add_pool(Vector3(position.x, nav.height_at(position), position.z), randf_range(1.6, 2.6) * body_scale, blood)


## Lets a drop fall on the floor below `position`.
func drip(position: Vector3, body_scale: float, blood: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	var nav: NavGrid = HordeSim.find(self).nav
	if nav.is_walkable_at(position):
		splats.add(Vector3(position.x, nav.height_at(position), position.z), randf_range(0.2, 0.45) * body_scale, blood)


func _random_offset(spread: float) -> Vector3:
	return Vector3(randf_range(-spread, spread), 0.0, randf_range(-spread, spread))
