extends Node
## Sends groups of one special swarm enemy onto the floor on a timer.
##
## Add as a child of the RunDirector. The floor uses it twice: once for
## the fast packs, once for the elites that explode. Which types those are is
## in the floor's FloorCast.
##
## A pack arrives together at one place. With `behind_player` it is the fast
## pack: it comes from behind the camera and flanks. Where the FloorCast says
## `pack_drops`, it falls from the ceiling around the player instead. A shadow
## shows where each one lands.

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
@export_group("Drop")
@export var drop_height: float = 11.0
@export var drop_nearest: float = 4.0
@export var drop_furthest: float = 11.0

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
	var cast: FloorCast = FloorCast.current()
	var type_id: int = cast.elite_type
	if behind_player:
		type_id = cast.pack_type
	if horde == null or type_id >= horde.enemy_types.size():
		return
	var minutes: float = (_run.elapsed - first_at) / 60.0
	var size: int = randi_range(pack_min, pack_max) + int(minutes * growth_per_minute)
	if behind_player and cast.pack_drops:
		_drop_pack(horde, type_id, size)
		return
	var spot: Vector3 = horde.find_spot(_get_side(), PI * 0.3)
	if not spot.is_finite():
		spot = horde.find_spot()
	if not spot.is_finite():
		return
	horde.voices.announce(type_id, spot)
	for n in size:
		var place: Vector3 = spot + Vector3(randf_range(-scatter, scatter), 0.0, randf_range(-scatter, scatter))
		if not horde.is_reachable(place):
			place = spot
		place.y = horde.nav.height_at(place)
		horde.spawn(type_id, place)


func _drop_pack(horde: HordeSim, type_id: int, size: int) -> void:
	var player: PlayerController = PlayerController.find(self)
	horde.voices.announce(type_id, player.global_position + Vector3.UP * 5.0)
	for n in size:
		var place: Vector3 = player.global_position + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(drop_nearest, drop_furthest)
		if not horde.is_reachable(place):
			continue
		place.y = horde.nav.height_at(place)
		Telegraph.circle(Level.of(self), place, 0.8, drop_height / 14.0)
		horde.spawn(type_id, place + Vector3.UP * drop_height)


## The side of the player the pack should come from. Zero means any side.
func _get_side() -> Vector3:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not behind_player or camera == null:
		return Vector3.ZERO
	var back: Vector3 = camera.global_basis.z
	back.y = 0.0
	return back.normalized()
