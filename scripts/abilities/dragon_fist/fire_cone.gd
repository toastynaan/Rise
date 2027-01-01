class_name FireCone
extends Node3D
## Fire driven out of an enemy's back. It runs forward as a cone and hurts
## each enemy in it once.
##
##   FireCone.release(self, place, way, 8.0, hit, {foe.get_key(): true})
##
## The last value lists those it passes over.

const _SPEED: float = 30.0
const _SPREAD: float = 0.36
const _MOUTH: float = 0.45
const _FADE: float = 0.4
const _FLAMES_PER_METER: float = 3.2
const _TALLEST: float = 2.3
## The middle of the jet, at the height of a back.
const _HEIGHT: float = 1.35

var _way: Vector3
var _length: float
var _hit: HitInfo
var _struck: Dictionary
var _front: float = 0.0
var _fade_left: float = _FADE
## One flame each: share of the length, side from -1 to 1, seed.
var _flames: PackedVector3Array = PackedVector3Array()
var _jet: MeshInstance3D


static func release(source: Node, place: Vector3, way: Vector3, length: float, hit: HitInfo, spared: Dictionary = {}) -> FireCone:
	var cone: FireCone = FireCone.new()
	cone._way = way
	cone._length = length
	cone._hit = hit
	cone._struck = spared
	Level.of(source).add_child(cone)
	cone.global_position = place
	return cone


## Half its width, `distance` meters out.
static func get_half_width(distance: float) -> float:
	return _MOUTH + distance * tan(_SPREAD)


func _ready() -> void:
	for n in ceili(_length * _FLAMES_PER_METER):
		_flames.append(Vector3(sqrt(randf()), randf_range(-1.0, 1.0), randf() * 10.0))
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_jet = FireLook.make_visual(FireLook.funnel(), FireLook.wall(9.0, 0.6, 0.55))
	add_child(_jet)
	FireFx.burst(self, global_position + Vector3.UP * 1.1, 0.7)


func _physics_process(delta: float) -> void:
	if _front >= _length:
		_fade_left -= delta
		if _fade_left <= 0.0:
			queue_free()
		return
	var behind: float = _front
	_front = minf(_front + _SPEED * delta, _length)
	var wide: float = get_half_width(_front)
	# A step back, so that it misses nobody who moves toward it.
	var from: Vector3 = global_position + _way * maxf(behind - 0.8, 0.0)
	for foe in LightningTargets.along(self, from, global_position + _way * _front, wide, {}):
		var key: int = foe.get_key()
		var offset: Vector3 = RiftSpots.flat(foe.get_position() - global_position)
		var ahead: float = offset.dot(_way)
		var side: float = (offset - _way * ahead).length()
		var slack: float = foe.get_boss().radius if foe.get_boss() != null else 0.3
		if _struck.has(key) or ahead < -slack or side > get_half_width(maxf(ahead, 0.0)) + slack:
			continue
		_struck[key] = true
		foe.strike(_hit, _way)


func _process(_delta: float) -> void:
	var fire: DragonFire = DragonFire.of(self)
	var side: Vector3 = _way.cross(Vector3.UP)
	var share: float = clampf(_fade_left / _FADE, 0.0, 1.0)
	for flame in _flames:
		var ahead: float = flame.x * _length
		if ahead > _front:
			continue
		var big: float = lerpf(0.55, 1.0, flame.x) * (0.5 + 0.5 * share)
		# As it dies the flames run on a little.
		var place: Vector3 = global_position + _way * (ahead + (1.0 - share) * 0.9) + side * flame.y * get_half_width(ahead) * 0.9
		place.y += 0.35 + 0.45 * (1.0 - flame.x)
		fire.add(place, 0.95 * big, _TALLEST * big, flame.z, share * 1.1, false, _way)
	_show_jet(share)
	FireLights.offer(self, global_position + _way * _front * 0.6, 1.4 * share)


## The hollow cone itself, lying along the way. It thins out where it would
## come between the camera and the player.
func _show_jet(share: float) -> void:
	var middle: Vector3 = global_position + _way * _front * 0.5 + Vector3.UP * _HEIGHT
	var side: Vector3 = _way.cross(Vector3.UP)
	var wide: float = get_half_width(_front) * 0.8
	var tall: float = minf(wide, 1.5) * (0.6 + 0.4 * share)
	_jet.global_transform = Transform3D(Basis(side * wide, _way * maxf(_front, 0.1), Vector3.UP * tall), middle)
	var room: float = ClearView.get_room(self, global_position + _way * minf(_front, 1.5) + Vector3.UP * _HEIGHT, 0.7, 1.9)
	(_jet.material_override as ShaderMaterial).set_shader_parameter("opacity", share * maxf(room, 0.15))
