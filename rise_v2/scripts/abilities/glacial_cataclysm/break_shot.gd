class_name BreakShot
extends Node3D
## The shard of Break Shot (Ice Shards, Glacial Cataclysm). It swings
## around a Frozen enemy and strikes it from the side that sends it into the
## most others. See IceSlides.find_shot().
##
##   BreakShot.fly(self, 13.0, hit)     false if nobody can be struck

const _TIME: float = 0.32
const _BEHIND: float = 1.6
const _HEIGHT: float = 1.0
const _SPEED: float = 17.0

var _hit: HitInfo
var _target: int
var _way: Vector3
var _from: Vector3
var _age: float = 0.0
var _horde: HordeSim


static func fly(source: Ability, reach: float, hit: HitInfo) -> bool:
	var slides: IceSlides = IceSlides.of(source)
	if slides == null:
		return false
	var found: Array = slides.find_shot(source.global_position, reach)
	if found.is_empty():
		return false
	var shot: BreakShot = BreakShot.new()
	shot._horde = HordeSim.find(source)
	shot._target = shot._horde.agents.serials[found[0]]
	shot._way = found[1]
	shot._hit = hit
	shot._from = source.global_position + Vector3.UP * _HEIGHT
	Level.of(source).add_child(shot)
	shot.global_position = shot._from
	shot.reset_physics_interpolation()
	return true


func _ready() -> void:
	var shard: MeshInstance3D = ForceLook.make_visual(FrostLook.get_shard(), FrostLook.ice_single())
	shard.scale = Vector3.ONE * 1.7
	add_child(shard)


func _physics_process(delta: float) -> void:
	_age += delta
	var index: int = _horde.agents.find(_target)
	if index == -1:
		queue_free()
		return
	var place: Vector3 = _horde.agents.positions[index] + Vector3.UP * _HEIGHT
	if _age >= _TIME:
		_strike(index, place)
		return
	# A curve that ends in the direction of the strike.
	var share: float = _age / _TIME
	var turn: Vector3 = place - _way * _BEHIND * 2.0 + Vector3.UP * 0.8
	var next: Vector3 = _from.lerp(turn, share).lerp(turn.lerp(place, share), share)
	if next.distance_to(global_position) > 0.01:
		look_at(next, Vector3.UP)
	global_position = next


func _strike(index: int, place: Vector3) -> void:
	FrostFx.ring(self, place + Vector3.DOWN * _HEIGHT, 1.4)
	FrostFx.chips(self, place)
	_horde.damage_agent(index, _hit, _way)
	var slides: IceSlides = IceSlides.of(self)
	if slides != null and _horde.agents.healths[index] > 0.0:
		slides.start(index, _way, slides.make_push(_hit.source), _SPEED)
	Sfx.play(&"impact", -5.0)
	queue_free()
