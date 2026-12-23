class_name StiffDead
extends Node3D
## The four corpses of Stiff Procession. Made by stiff_procession.gd: set the
## values, then add it to the level.
##
## It leads them itself: arms straight ahead, a paper seal on each brow, one
## hop a second and all landings in the same moment.

const SOURCE: StringName = &"stiff_procession"
const _HOP_EVERY: float = 1.0
## The share of a second they are in the air.
const _AIR: float = 0.42
const _HOP: float = 3.4
const _HEIGHT: float = 0.85
const _GAP: float = 1.7
const _SHOW_TIME: float = 0.35
const _NEAR: float = 0.6
const _PAPER: Color = Color(0.95, 0.83, 0.42)
const _INK: Color = Color(0.72, 0.07, 0.05)

static var _seal_mesh: ArrayMesh

var ability: Ability
var army: ArmySim
var count: int = 4
var seconds: float = 6.0
## Counted for tests.
var landing_count: int = 0

var walkers: Array[Summon] = []

var _age: float = 0.0
var _middle: Vector3
var _way: Vector3
var _from: Array[Vector3] = []
var _to: Array[Vector3] = []
var _seals: Array[MeshInstance3D] = []
var _is_in_air: bool = false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var player: PlayerController = ability.player
	_way = RiftSpots.flat(_find_goal() - player.global_position).normalized()
	if _way == Vector3.ZERO:
		_way = player.get_facing_direction()
	_middle = player.global_position + _way * 1.8
	for n in count:
		var summon: Summon = army.raise_passing(_get_place(n), seconds + _SHOW_TIME, SOURCE)
		if summon == null:
			break
		summon.is_led = true
		summon.look = SummonLooks.Look.ARCHER
		summon.face(_way)
		walkers.append(summon)
		_from.append(summon.position)
		_to.append(summon.position)
		_seals.append(_make_seal())
	Sfx.play(&"raise", -3.0)


func _exit_tree() -> void:
	if not is_instance_valid(army):
		return
	for summon in walkers:
		army.dismiss(summon)


func _physics_process(delta: float) -> void:
	_age += delta
	var hop: float = fmod(_age, _HOP_EVERY)
	var starts: bool = _age > Summon.RISE_TIME and hop < _AIR and not _is_in_air
	var lands: bool = _is_in_air and hop >= _AIR
	if starts:
		_is_in_air = true
		_aim()
	var standing: int = 0
	for n in walkers.size():
		var summon: Summon = walkers[n]
		if summon not in army.summons:
			_seals[n].visible = false
			continue
		standing += 1
		if _is_in_air:
			_hop(n, clampf(hop / _AIR, 0.0, 1.0) if not lands else 1.0)
		if lands and summon.is_up():
			_land(summon)
		_hang_seal(n)
	if lands:
		_is_in_air = false
		landing_count += 1
		Sfx.play(&"impact", -7.0)
	if standing == 0 or _age > seconds + Summon.RISE_TIME:
		_leave()


func _leave() -> void:
	for summon in walkers:
		if summon in army.summons:
			army.bones.burst(summon.position, 8, Vector3.UP * 3.5, summon.size)
			army.dismiss(summon)
	walkers.clear()
	queue_free()


## Where the last heavy blow landed, or else the thickest group.
func _find_goal() -> Vector3:
	var rule: HollowFistRule = HollowFistRule.find(self)
	if rule != null and rule.last_place.is_finite() and RiftSpots.flat_distance(rule.last_place, ability.player.global_position) < RiftSpots.MOST:
		return rule.last_place
	var group: Vector3 = Targeting.densest(ability, ability.player.global_position, 14.0, 3.0)
	return group if Targeting.found(group) else ability.player.global_position


## The whole row takes one hop toward its goal.
func _aim() -> void:
	var gap: Vector3 = RiftSpots.flat(_find_goal() - _middle)
	if gap.length() > _NEAR:
		_way = gap.normalized()
	var next: Vector3 = _middle + _way * minf(gap.length(), _HOP)
	if army.horde.nav.is_walkable_at(next):
		_middle = next
	for n in walkers.size():
		_from[n] = walkers[n].position
		_to[n] = _get_place(n)


## Two rows of two.
func _get_place(n: int) -> Vector3:
	var side: Vector3 = _way.cross(Vector3.UP) * (float(n % 2) - 0.5) * _GAP
	var back: Vector3 = _way * (0.5 - n / 2) * _GAP
	var place: Vector3 = _middle + side + back
	if not army.horde.nav.is_walkable_at(place):
		place = _middle
	return RiftSpots.on_floor(army.horde, place)


func _hop(n: int, share: float) -> void:
	var summon: Summon = walkers[n]
	if not summon.is_up():
		return
	var place: Vector3 = _from[n].lerp(_to[n], share)
	place.y += sin(share * PI) * _HEIGHT
	summon.position = place
	summon.goal = place
	summon.face(_way, 0.35)


func _land(summon: Summon) -> void:
	var radius: float = ability.scaled_area(ability.value("radius", 2.0))
	var hit: HitInfo = army.make_hit(summon, ability.value("damage"))
	hit.force = 3.0
	hit.is_secondary = true
	Hits.circle(self, summon.position, radius, hit)
	KiFloor.knock_down_near(self, summon.position, radius, ability.value("down", 0.8))
	KiFx.ring(self, summon.position, radius)
	army.bones.dirt(summon.position, 4, 3.0, 0.6)


func _make_seal() -> MeshInstance3D:
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.vertex_color_use_as_albedo = true
	var seal: MeshInstance3D = SoulLook.show(_get_seal_mesh(), look)
	add_child(seal)
	return seal


## The paper hangs from the brow and lifts as they fall.
func _hang_seal(n: int) -> void:
	var summon: Summon = walkers[n]
	var forward: Vector3 = summon.get_forward()
	var up: float = 1.72 * summon.size - summon.get_depth() * 1.9 * summon.size
	var place: Vector3 = summon.position + Vector3.UP * up + forward * 0.2 * summon.size
	var swing: float = sin(_age * 9.0 + n) * 0.12
	if _is_in_air:
		swing += 0.5
	var turn: Basis = Basis.looking_at(forward, Vector3.UP) * Basis(Vector3.RIGHT, swing)
	_seals[n].visible = summon.get_depth() < 0.9
	_seals[n].global_transform = Transform3D(turn, place)


## A strip of yellow paper with red strokes on it, hanging down from its
## origin. It faces -Z.
static func _get_seal_mesh() -> ArrayMesh:
	if _seal_mesh != null:
		return _seal_mesh
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(tool, Rect2(-0.09, -0.42, 0.18, 0.42), 0.0, _PAPER)
	for y: float in [-0.08, -0.17, -0.26, -0.35]:
		_quad(tool, Rect2(-0.055, y - 0.014, 0.11, 0.028), -0.006, _INK)
	_quad(tool, Rect2(-0.012, -0.38, 0.024, 0.34), -0.006, _INK)
	_seal_mesh = tool.commit()
	return _seal_mesh


static func _quad(tool: SurfaceTool, area: Rect2, z: float, color: Color) -> void:
	var corners: Array[Vector2] = [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
	for n: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(color)
		tool.add_vertex(Vector3(corners[n].x, corners[n].y, z))
