extends Node
## Sends groups of one special swarm enemy onto the floor on a timer.
##
## Add as a child of the RunDirector. The floor uses it twice: once for
## Lurker packs, once for Volatile elites.
##
## A pack arrives together at one place. With `behind_player` that place
## is behind the camera, so the pack flanks.

## The enemy's type id on each floor: its place in the swarm's roster.
## The first entry is floor 1. A deeper floor uses the last entry.
@export var type_ids: PackedInt32Array = PackedInt32Array([2])
## Seconds into the raid before the first pack.
@export var first_at: float = 240.0
@export var interval: float = 25.0
@export var pack_min: int = 6
@export var pack_max: int = 10
## The pack grows by this many for every minute after `first_at`.
@export var growth_per_minute: float = 1.0
@export var behind_player: bool = true
## How far apart pack members arrive, in meters.
@export var scatter: float = 3.0

var _next_at: float = 0.0

@onready var _run: RunDirector = get_parent() as RunDirector


func _ready() -> void:
	_next_at = first_at


func _physics_process(_delta: float) -> void:
	if _run.phase != RunDirector.Phase.RAID or _run.elapsed < _next_at:
		return
	_next_at = _run.elapsed + interval
	_spawn_pack()


func _spawn_pack() -> void:
	var horde: HordeSim = HordeSim.find(self)
	var type_id: int = type_ids[mini(Ascent.depth, type_ids.size()) - 1]
	if horde == null or type_id >= horde.enemy_types.size():
		return
	var spot: Vector3 = horde.find_spot(_get_side(), PI * 0.3)
	if not spot.is_finite():
		spot = horde.find_spot()
	if not spot.is_finite():
		return
	var minutes: float = (_run.elapsed - first_at) / 60.0
	var size: int = randi_range(pack_min, pack_max) + int(minutes * growth_per_minute)
	for n in size:
		var place: Vector3 = spot + Vector3(randf_range(-scatter, scatter), 0.0, randf_range(-scatter, scatter))
		if not horde.is_reachable(place):
			place = spot
		place.y = horde.nav.height_at(place)
		horde.spawn(type_id, place)


## The side of the player the pack should come from. Zero means any side.
func _get_side() -> Vector3:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not behind_player or camera == null:
		return Vector3.ZERO
	var back: Vector3 = camera.global_basis.z
	back.y = 0.0
	return back.normalized()
