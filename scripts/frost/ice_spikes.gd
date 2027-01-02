class_name IceSpikes
extends Node3D
## Spikes of ice that shoot out of the floor, stand a moment and sink back.
## All of the level's spikes are one batch. Visual only.
##
##   IceSpikes.raise(self, place, 1.6, 0.6, 0.4)     height, width, seconds
##   IceSpikes.raise(..., lean)                      the way it leans, flat
##   IceSpikes.ring(self, place, radius, 1.0, 0.3)   a circle of them
##   IceSpikes.clear(self, place, radius)            they are gone at once

const CAPACITY: int = 420
const _GROUP: String = "ice_spikes"
const _RISE_TIME: float = 0.1
const _SINK_TIME: float = 0.35

var _batch: MultiMesh
var _next: int = 0
var _places: PackedVector3Array = PackedVector3Array()
var _bases: Array[Basis] = []
var _ages: PackedFloat32Array = PackedFloat32Array()
var _stands: PackedFloat32Array = PackedFloat32Array()


static func raise(source: Node, place: Vector3, height: float, width: float, seconds: float, lean: Vector3 = Vector3.ZERO) -> void:
	_find(source)._add(place, height, width, seconds, lean)


static func ring(source: Node, center: Vector3, radius: float, height: float, seconds: float) -> void:
	var count: int = clampi(roundi(radius * 5.0), 6, 44)
	var turn: float = randf() * TAU
	var horde: HordeSim = HordeSim.find(source)
	for n in count:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * n / count)
		var place: Vector3 = center + way * (radius + randf_range(-0.25, 0.25))
		if horde != null:
			place.y = horde.nav.height_at(place)
		raise(source, place, height * randf_range(0.5, 1.1), randf_range(0.3, 0.55), seconds, way * 0.75)


static func clear(source: Node, place: Vector3, radius: float) -> void:
	var spikes: IceSpikes = _find(source)
	for n in CAPACITY:
		if spikes._ages[n] != INF and spikes._places[n].distance_to(place) <= radius:
			spikes._ages[n] = INF


static func _find(source: Node) -> IceSpikes:
	var spikes: IceSpikes = source.get_tree().get_first_node_in_group(_GROUP) as IceSpikes
	if spikes == null:
		spikes = IceSpikes.new()
		Level.of(source).add_child(spikes)
	return spikes


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	_places.resize(CAPACITY)
	_ages.resize(CAPACITY)
	_ages.fill(INF)
	_stands.resize(CAPACITY)
	_bases.resize(CAPACITY)
	_batch = PooledBatch.add_to(self, _get_mesh(), _get_look(), CAPACITY, false)


## IceSwords draws another shape, in another paint.
func _get_mesh() -> Mesh:
	return FrostLook.get_tall_spike()


func _get_look() -> ShaderMaterial:
	return FrostLook.crystal()


func _get_tint() -> Color:
	return Color.WHITE


func _add(place: Vector3, height: float, width: float, seconds: float, lean: Vector3) -> void:
	var tilt: Basis = Basis(Vector3.UP, randf() * TAU)
	var up: Vector3 = (Vector3.UP + lean + Vector3(randf_range(-0.16, 0.16), 0.0, randf_range(-0.16, 0.16))).normalized()
	tilt = Basis(Quaternion(Vector3.UP, up)) * tilt
	_places[_next] = place + Vector3.DOWN * 0.06
	_bases[_next] = tilt.scaled_local(Vector3(width, height, width))
	_ages[_next] = 0.0
	_stands[_next] = seconds
	_next = (_next + 1) % CAPACITY


func _process(delta: float) -> void:
	var shown: int = 0
	for n in CAPACITY:
		if _ages[n] == INF:
			continue
		_ages[n] += delta
		var left: float = _RISE_TIME + _stands[n] + _SINK_TIME - _ages[n]
		if left <= 0.0:
			_ages[n] = INF
			continue
		var tall: float = minf(smoothstep(0.0, _RISE_TIME, _ages[n]) * 1.0, clampf(left / _SINK_TIME, 0.0, 1.0))
		_batch.set_instance_transform(shown, Transform3D(_bases[n].scaled_local(Vector3(0.6 + 0.4 * tall, maxf(tall, 0.02), 0.6 + 0.4 * tall)), _places[n]))
		_batch.set_instance_color(shown, _get_tint())
		_batch.set_instance_custom_data(shown, Color(n * 0.037, 0.5 * (1.0 - smoothstep(0.0, 0.35, _ages[n])), 0.0, 0.0))
		shown += 1
	_batch.visible_instance_count = shown
