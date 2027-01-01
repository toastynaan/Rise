class_name BuriedFists
extends Node3D
## Buried Fist: when a Colossus slams, its fist comes up through every open
## grave within 20 m as well, up to six. Each is a slam at half size. The
## fists are pooled.
##
##   BuriedFists.strike(army, giant, hit, radius)

const REACH: float = 20.0
const MOST: int = 6
const _SHARE: float = 0.5
const _SIZE_SHARE: float = 0.5
const _LEAST_RADIUS: float = 1.5
const _GROUP: StringName = &"buried_fists"
const _POOL: int = 18
const _LOOK_SCALE: float = 0.42
const _RISE_TIME: float = 0.11
const _HOLD_TIME: float = 0.24
const _SINK_TIME: float = 0.3
const _TOP: float = 6.2
const _BOTTOM: float = -1.6


class Fist:
	var bones: GiantArmBones
	var age: float = INF


## Fists since the level began.
var fist_count: int = 0

var _fists: Array[Fist] = []
var _next: int = 0


static func strike(army: ArmySim, giant: Summon, hit: HitInfo, radius: float) -> void:
	var graves: Array[Grave] = army.graves.find_near(giant.position, REACH)
	if graves.is_empty():
		return
	var fists: BuriedFists = army.get_tree().get_first_node_in_group(_GROUP) as BuriedFists
	if fists == null:
		fists = BuriedFists.new()
		Level.of(army).add_child(fists)
	var slam: HitInfo = PortalShots.copy_hit(hit, _SHARE)
	var count: int = 0
	for grave in graves:
		if count >= MOST:
			break
		# The slam itself covers that one.
		if RiftSpots.flat_distance(grave.position, giant.position) < radius * 0.6:
			continue
		count += 1
		fists._rise(army, grave.position, slam, maxf(radius * _SIZE_SHARE, _LEAST_RADIUS))
	if count > 0:
		RiftHoles.open(army, giant.position + giant.get_forward(), 1.2, 0.4)


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for n in _POOL:
		var fist: Fist = Fist.new()
		fist.bones = GiantArmBones.new()
		fist.bones.visible = false
		add_child(fist.bones)
		_fists.append(fist)


func _process(delta: float) -> void:
	for fist in _fists:
		if not fist.bones.visible:
			continue
		fist.age += delta
		var up: float = clampf(fist.age / _RISE_TIME, 0.0, 1.0)
		var down: float = clampf((fist.age - _RISE_TIME - _HOLD_TIME) / _SINK_TIME, 0.0, 1.0)
		if down >= 1.0:
			fist.bones.hide()
			continue
		var room: float = ClearView.get_room(self, fist.bones.global_position + Vector3.UP * 1.4, 0.5, 2.0)
		fist.bones.scale = Vector3.ONE * _LOOK_SCALE * lerpf(0.5, 1.0, room)
		fist.bones.pose(Vector3(0.0, lerpf(_BOTTOM, _TOP, up * (1.0 - down * down)), 0.2), 1.0, Vector3.FORWARD)


func _rise(army: ArmySim, place: Vector3, hit: HitInfo, radius: float) -> void:
	fist_count += 1
	var fist: Fist = _fists[_next]
	_next = (_next + 1) % _POOL
	fist.age = 0.0
	fist.bones.global_position = place
	fist.bones.rotation.y = randf() * TAU
	fist.bones.scale = Vector3.ONE * _LOOK_SCALE
	fist.bones.pose(Vector3(0.0, _BOTTOM, 0.2), 1.0, Vector3.FORWARD)
	fist.bones.show()
	Hits.circle(army, place, radius, hit)
	Destruction.blast(get_tree(), place, radius, 12.0)
	army.bones.dirt(place, 8, 5.0, radius * 0.5)
	GraveFlash.spawn(Level.of(army), place, radius, 0.4)
