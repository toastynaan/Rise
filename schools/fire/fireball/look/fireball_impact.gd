class_name FireballImpact
extends Node3D
## What one sees when a Fireball bursts. Visual only.
##
##   FireballImpact
##   └── Shell    the ball swells and its plates fly apart   blast_shell.gdshader
##
## Burning chunks, flakes and smoke fly on from it through FireballTrail. A
## ring, embers and a scorched floor come from FireFx, which all of Fire shares.
##
##   FireballImpact.play(self, place, velocity, radius)
##
## Numbers and colours are on the node and the material of
## fireball_impact.tscn. To see it, run fireball_preview.tscn.

const _GROUP: String = "fireball_impacts"
const _SCENE_PATH: String = "res://schools/fire/fireball/look/fireball_impact.tscn"
const _SCORCH_TIME: float = 6.0
## With this many at once, the oldest one starts over.
const _MOST: int = 20

@export_range(0, 40) var ropes: int = 12
@export_range(0, 80) var flecks: int = 34
@export_range(0, 20) var puffs: int = 7
## How fast the chunks fly out, in m/s, and how much of the ball's own speed
## they keep.
@export var throw_speed: float = 8.0
@export var keeps_speed: float = 0.45
## Seconds the blast itself takes.
@export var blast_time: float = 0.3

var _age: float = INF

@onready var _shell: MeshInstance3D = $Shell


static func play(source: Node, place: Vector3, velocity: Vector3, burst_radius: float) -> void:
	_take(source)._start(place, velocity, burst_radius)
	FireFx.ring(source, place, burst_radius * 1.15)
	FireFx.embers(source, place)
	FireFx.glow(source, place, burst_radius * 0.9, _SCORCH_TIME)


## One that has burnt out, a new one, or the oldest.
static func _take(source: Node) -> FireballImpact:
	var all: Array[Node] = source.get_tree().get_nodes_in_group(_GROUP)
	var oldest: FireballImpact = null
	for node in all:
		var impact: FireballImpact = node as FireballImpact
		if oldest == null or impact._age > oldest._age:
			oldest = impact
	if oldest != null and (oldest._age >= oldest.blast_time or all.size() >= _MOST):
		return oldest
	var fresh: FireballImpact = (load(_SCENE_PATH) as PackedScene).instantiate() as FireballImpact
	Level.of(source).add_child(fresh)
	return fresh


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group(_GROUP)
	visible = false
	set_process(false)


func _start(place: Vector3, velocity: Vector3, burst_radius: float) -> void:
	_age = 0.0
	global_position = place
	_shell.scale = Vector3.ONE * burst_radius
	_shell.set_instance_shader_parameter("seed", randf() * 10.0)
	_shell.set_instance_shader_parameter("burst", 0.0)
	visible = true
	set_process(true)
	_throw_out(velocity * Vector3(1.0, 0.0, 1.0) * keeps_speed, burst_radius)


func _throw_out(onward: Vector3, burst_radius: float) -> void:
	var trail: FireballTrail = FireballTrail.of(self)
	var size: float = clampf(burst_radius / 1.4, 0.7, 2.2)
	var floor_height: float = -1000.0
	var horde: HordeSim = HordeSim.find(self)
	if horde != null and horde.nav.is_walkable_at(global_position):
		floor_height = horde.nav.height_at(global_position) + 0.05
	for n in ropes:
		trail.ropes.add(global_position, onward + _get_way_out() * throw_speed * randf_range(0.5, 1.2), 0.1 * size * randf_range(0.7, 1.3), 0.0, floor_height)
	for n in flecks:
		trail.flecks.add(global_position, onward + _get_way_out() * throw_speed * randf_range(0.5, 1.7), 0.13 * size * randf_range(0.5, 1.3), 0.0, floor_height)
	# The smoke comes once the blast has opened, so that it does not hide it.
	for n in puffs:
		var aside: Vector3 = _get_way_out() * burst_radius
		trail.cinders.add(global_position + aside * 0.5, aside, burst_radius * randf_range(0.1, 0.19), blast_time * randf_range(0.4, 0.8))


func _get_way_out() -> Vector3:
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	return (way + Vector3.UP * randf_range(0.1, 1.5)).normalized()


func _process(delta: float) -> void:
	_age += delta
	_shell.set_instance_shader_parameter("burst", minf(_age / blast_time, 1.0))
	FireLights.offer(self, global_position, 2.5 * maxf(1.0 - _age / blast_time, 0.0))
	if _age >= blast_time:
		visible = false
		set_process(false)
