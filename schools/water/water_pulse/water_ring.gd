class_name WaterRing
extends Node3D
## One ring of Water Pulse: a band of swirling water that runs outward and strikes each
## enemy once as it passes.
##
##   var ring: WaterRing = WaterRing.new()
##   ring.hit = make_hit(...)
##   ring.reach = 3.2
##   ring.release(self, place)

const _SPEED: float = 13.0
const _STARTS_AT: float = 0.6
const _HEIGHT: float = 0.3
const _TEARS: float = 0.24
## Meters between two rows of lobes, and between two lobes of a row.
const _ROW_GAP: float = 0.8
const _LOBE_GAP: float = 0.85

var hit: HitInfo
var reach: float = 3.2

var _radius: float = _STARTS_AT
var _next_row: float = _STARTS_AT
var _swirl: WaterSwirl
var _cuts: CutOnce = CutOnce.new()
var _horde: HordeSim


func release(source: Node, place: Vector3) -> void:
	_horde = HordeSim.find(source)
	position = place
	Level.of(source).add_child(self)
	WaterFx.crown(self, place, 0.6, 0.7)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_swirl = WaterSwirl.make(_radius, 0.5, 0.9)
	_swirl.set_swell(0.28)
	_swirl.position.y = _HEIGHT
	add_child(_swirl)
	GroundTilt.lay(self)


func _process(delta: float) -> void:
	_radius = minf(_radius + _SPEED * delta, reach)
	_swirl.show_at(_radius, _get_width())


## It gets wider as it runs, but never so wide that it hides the ground.
func _get_width() -> float:
	return clampf(_radius * 0.42, 0.45, 1.7)


func _physics_process(_delta: float) -> void:
	if _horde == null:
		queue_free()
		return
	_cuts.ring(self, global_position, 0.0, _radius + 0.3, hit)
	while _next_row <= _radius:
		_next_row += _ROW_GAP
		_raise_row(_radius)
	if _radius >= reach:
		_raise_row(reach)
		_swirl.let_go(_TEARS)
		queue_free()


## Low lobes along the outer border. They lean the way the water turns.
func _raise_row(radius: float) -> void:
	var lobes: WaterLobes = WaterLobes.of(self)
	var shed: WaterShed = WaterShed.of(self)
	var count: int = clampi(roundi(TAU * radius / _LOBE_GAP), 5, 40)
	var turn: float = randf() * TAU
	for n in count:
		var out: Vector3 = WaterFx.around(turn + TAU * (n + randf_range(-0.3, 0.3)) / count)
		var foot: Vector3 = global_position + out * radius
		if not _horde.nav.is_walkable_at(foot):
			continue
		foot.y = _horde.nav.height_at(foot)
		var along: Vector3 = Vector3.UP.cross(out) * -1.0
		var tall: float = randf_range(0.35, 0.7) * clampf(0.7 + radius * 0.1, 0.8, 1.3)
		lobes.add(foot, tall * 0.95, tall, out * 0.5 + along * randf_range(0.4, 0.9), 0.3, 0.0, out * 5.0 + along * 3.0)
		shed.drops.add(foot + Vector3.UP * 0.4, out * randf_range(3.0, 8.0) + along * 4.0 + Vector3.UP * randf_range(1.0, 4.0), randf_range(0.02, 0.05), 0.0, foot.y + 0.04)
		if n % 2 == 0:
			shed.jets.add(foot + Vector3.UP * 0.3, out * randf_range(4.0, 8.0) + along * 5.0 + Vector3.UP * randf_range(0.5, 2.5), randf_range(0.035, 0.06), 0.0, foot.y + 0.04)
