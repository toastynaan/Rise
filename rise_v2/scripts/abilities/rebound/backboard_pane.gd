class_name BackboardPane
extends Node3D
## One pane of Backboard. Set the values, add it to the level, then call
## stand(). It turns back bodies that fly into it. ReboundRule asks
## is_crossed() for its balls.

const GROUP: StringName = &"backboard_panes"
const _HEIGHT: float = 3.4
const _REACH: float = 0.9
const _FADE: float = 0.25
const _MOST_PER_TICK: int = 6
const _LAND_NEAR: float = 2.2
const _RADIUS: float = 1.3
const _LINES: int = 6

var ability: Ability
var half_width: float = 3.5
var seconds: float = 4.0
## Bodies turned back. For tests.
var turned_count: int = 0

var _toward: Vector3
var _known: Dictionary = {}
var _look: ShaderMaterial
var _edge: ShaderMaterial


## True if the way from one point to the next goes through a pane. Each pane
## counts once: those in `known` do not.
static func is_crossed(source: Node, from: Vector3, to: Vector3, known: Dictionary) -> bool:
	for pane: BackboardPane in source.get_tree().get_nodes_in_group(GROUP):
		if not known.has(pane) and pane._is_between(from, to):
			known[pane] = true
			pane._flash()
			return true
	return false


## `toward` is flat and points at the player.
func stand(place: Vector3, toward: Vector3) -> void:
	_toward = toward
	add_to_group(GROUP)
	global_transform = Transform3D(Basis.looking_at(-toward, Vector3.UP), place)
	reset_physics_interpolation()
	_build()
	scale = Vector3(0.05, 1.0, 1.0)
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.18)
	KiFx.ring(self, place, half_width * 0.7)
	Sfx.play(&"grasp", -6.0)


func _physics_process(delta: float) -> void:
	seconds -= delta
	if seconds <= 0.0:
		_end()
		return
	_turn_bodies()


func _turn_bodies() -> void:
	var horde: HordeSim = HordeSim.find(self)
	var agents: HordeAgents = horde.agents
	var count: int = 0
	for index in horde.query_circle(global_position, half_width + 1.0):
		if agents.body_flags[index] & HordeBodies.Flag.FLYING == 0 or agents.throw_marks[index] & ForceThrows.Mark.CARRIED:
			continue
		var offset: Vector3 = agents.positions[index] - global_position
		var speed: Vector3 = Vector3(agents.knock_x[index], 0.0, agents.knock_z[index])
		if absf(offset.dot(_toward)) > _REACH or absf(offset.dot(global_basis.x.normalized())) > half_width:
			continue
		if speed.dot(_toward) > 0.0 or _known.has(agents.serials[index]):
			continue
		_known[agents.serials[index]] = true
		_send_back(horde, index)
		count += 1
		if count >= _MOST_PER_TICK:
			return


func _send_back(horde: HordeSim, index: int) -> void:
	var goal: Vector3 = ability.player.global_position + _toward.rotated(Vector3.UP, randf_range(-1.0, 1.0)) * -_LAND_NEAR
	var hit: HitInfo = ability.make_hit(HitInfo.Kind.BLUNT, ability.value("damage"), 0.0)
	horde.bodies.force.lob(index, goal, hit.damage, _RADIUS, ability.definition.id)
	turned_count += 1
	ForceFx.ring(self, horde.agents.positions[index] + Vector3.UP, 0.9)
	_flash()
	Sfx.play(&"impact", -8.0)


func _is_between(from: Vector3, to: Vector3) -> bool:
	var before: float = (from - global_position).dot(_toward)
	var after: float = (to - global_position).dot(_toward)
	if before * after > 0.0 and minf(absf(before), absf(after)) > 0.3:
		return false
	return absf((to - global_position).dot(global_basis.x.normalized())) <= half_width


func _build() -> void:
	var sheet: BoxMesh = BoxMesh.new()
	sheet.size = Vector3(half_width * 2.0, _HEIGHT, 0.04)
	_look = ForceLook.air(0.02, 0.9)
	_look.set_shader_parameter("rim_power", 0.4)
	_look.set_shader_parameter("opacity", 0.35)
	var visual: MeshInstance3D = ForceLook.make_visual(sheet, _look)
	visual.position.y = _HEIGHT * 0.5
	add_child(visual)
	_edge = ForceLook.glow(0.55)
	for y: float in [0.05, _HEIGHT]:
		_add_bar(Vector3(0.0, y, 0.0), Vector3(half_width * 2.0, 0.07, 0.07))
	for n in _LINES + 1:
		var thick: float = 0.07 if n % _LINES == 0 else 0.02
		_add_bar(Vector3(half_width * (2.0 * n / _LINES - 1.0), _HEIGHT * 0.5, 0.0), Vector3(thick, _HEIGHT, thick))


func _add_bar(at: Vector3, size: Vector3) -> void:
	var bar: BoxMesh = BoxMesh.new()
	bar.size = size
	var visual: MeshInstance3D = ForceLook.make_visual(bar, _edge)
	visual.position = at
	add_child(visual)


func _flash() -> void:
	create_tween().tween_property(_edge, "shader_parameter/power", 0.55, 0.25).from(1.0)


func _end() -> void:
	set_physics_process(false)
	remove_from_group(GROUP)
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector3(1.0, 0.02, 1.0), _FADE)
	tween.tween_callback(queue_free)
