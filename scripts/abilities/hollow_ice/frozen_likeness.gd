class_name FrozenLikeness
extends Node3D
## Frozen Likeness, what Mirror Ward becomes with Hollow Ice. A reflection does
## not fade when its charge ends: it stays standing as a statue, up to eight.
## The next blow the mirror catches sends them all charging again, once. Made by
## mirror_ward.gd as its child.
##
##   likeness.keep(copy)      this reflection will stay when it stops
##   likeness.charge()        all that stand charge the enemy nearest to them

const _LONGEST: float = 12.0
const _SEEK: float = 14.0

var most: int = 8

## Reflections on their way that will stay.
var _marked: Dictionary = {}
## Those that stand: [visual, place, hit, size, reach, seconds left].
var _statues: Array[Array] = []


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	AegisReflections.of(self).keepers.append(_take)


func _exit_tree() -> void:
	var all: AegisReflections = get_tree().get_first_node_in_group("aegis_reflections") as AegisReflections
	if all != null:
		all.keepers.erase(_take)


func count_statues() -> int:
	return _statues.size()


func keep(one: AegisReflections.Copy) -> void:
	_marked[one] = true
	if not one.is_shot:
		HollowLook.tint(one.visual)


## AegisReflections asks when a charge ends. True if the body stays.
func _take(one: AegisReflections.Copy) -> bool:
	if not _marked.erase(one) or one.is_shot or _statues.size() >= most:
		return false
	one.visual.reparent(self)
	(one.visual.material_override as ShaderMaterial).set_shader_parameter("leg_swing", 0.5)
	_statues.append([one.visual, one.place, one.hit, one.size, maxf(one.reach, one.flown), _LONGEST])
	IceSpikes.ring(self, one.place, 0.5, 0.5, 0.5)
	FrostFx.chips(self, one.place + Vector3.UP)
	return true


func charge() -> void:
	var all: AegisReflections = AegisReflections.of(self)
	for statue in _statues:
		(statue[0] as Node).queue_free()
		var place: Vector3 = statue[1]
		var foe: Foe = LightningTargets.nearest(self, place, _SEEK)
		if foe == null:
			continue
		var one: AegisReflections.Copy = all.send(place, RiftSpots.flat(foe.get_position() - place).normalized(), statue[2])
		if one == null:
			continue
		one.size = statue[3]
		one.reach = statue[4]
		HollowLook.tint(one.visual)
		FrostFx.ring(self, place, 1.2)
	if not _statues.is_empty():
		Sfx.play(&"breach", -10.0)
	_statues.clear()


func _physics_process(delta: float) -> void:
	for n in range(_statues.size() - 1, -1, -1):
		_statues[n][5] -= delta
		if _statues[n][5] <= 0.0:
			IceShatter.throw(self, _statues[n][1] + Vector3.UP, 4, Vector3.UP * 2.0)
			(_statues[n][0] as Node).queue_free()
			_statues.remove_at(n)
