class_name EmptySwordRule
extends TraitRule
## The rule of the Empty Sword Fusion (Blade + Ki). Runs while the player has
## the "empty_sword" trait. See KiRules.
##
## Every heavy blow also sends a cut straight ahead. It is as long as the
## way the player has run since the last one, from 3 m to 16 m. At most one a
## second. The cut belongs to Blade, so it is never a heavy blow itself.
##
##   var rule: EmptySwordRule = EmptySwordRule.find(self)   null without it
##   rule.get_length()   how long the next cut is
##   rule.sent           a cut leaves the player
##
## Class steps handled here:
##   there_and_back    a cut of 10 m or more flies back along its way
##   the_way_you_came  after a full run-up the cut also follows the path that
##                     the player ran. See PathCut

signal sent(from: Vector3, way: Vector3, length: float)

const SOURCE: StringName = &"empty_sword"
const SHORTEST: float = 3.0
const LONGEST: float = 16.0
const EVERY: float = 1.0
## The length from which a cut comes back.
const RETURNS_FROM: float = 10.0
const _WAVE_SHADER: Shader = preload("res://shaders/slash_wave.gdshader")
## Its damage, in punches of the player's.
const _WORTH: float = 4.0
const _HALF_WIDTH: float = 0.95
const _SPEED: float = 46.0
const _FORCE: float = 4.0
const _HEIGHT: Vector3 = Vector3(0.0, 1.0, 0.0)
const _ABOVE: Vector3 = Vector3(0.0, 1.75, 0.0)
const _EDGE: Vector2 = Vector2(3.4, 2.4)
const _TURN_WAIT: float = 0.12
## A step longer than this in one tick is a jump through space, not a run.
const _LONGEST_STEP: float = 1.2
const _RUNNING_SPEED: float = 2.0
## One point of the path is kept for each of these meters.
const _PATH_GAP: float = 0.8

## Counted for tests.
var cut_count: int = 0
var back_count: int = 0
var path_count: int = 0

var _run: float = 0.0
var _wait: float = 0.0
var _last: Vector3 = Vector3.INF
var _path: PackedVector3Array = PackedVector3Array()
## Cuts that fly back: [seconds left, from, way, length].
var _returns: Array[Array] = []
var _ki: KiRules
var _lean: float = 1.0


static func find(source: Node) -> EmptySwordRule:
	return source.get_tree().get_first_node_in_group(SOURCE) as EmptySwordRule


func _enter_tree() -> void:
	add_to_group(SOURCE)


func _on_horde_ready() -> void:
	_ki = KiRules.find(self)
	_ki.heavy_landed.connect(_on_heavy)


func _end() -> void:
	_ki.heavy_landed.disconnect(_on_heavy)


func get_length() -> float:
	return clampf(_run, SHORTEST, LONGEST)


func _step(delta: float) -> void:
	_wait -= delta
	_count_run()
	for n in range(_returns.size() - 1, -1, -1):
		_returns[n][0] -= delta
		if float(_returns[n][0]) <= 0.0:
			_send(_returns[n][1], _returns[n][2], _returns[n][3])
			_returns.remove_at(n)
			back_count += 1


func _count_run() -> void:
	var here: Vector3 = player.global_position
	if not _last.is_finite():
		_last = here
	var step: float = RiftSpots.flat_distance(here, _last)
	_last = here
	if step > _LONGEST_STEP:
		_path.clear()
		return
	if player.get_horizontal_speed() < _RUNNING_SPEED:
		return
	_run = minf(_run + step, LONGEST)
	if _path.is_empty() or RiftSpots.flat_distance(_path[-1], here) >= _PATH_GAP:
		_path.append(here)
		if _path.size() > ceili(LONGEST / _PATH_GAP):
			_path.remove_at(0)


func _on_heavy(blow: HeavyBlow) -> void:
	if _wait > 0.0:
		return
	var way: Vector3 = RiftSpots.flat(blow.way).normalized()
	if way == Vector3.ZERO:
		way = player.get_facing_direction()
	var length: float = get_length()
	var is_full: bool = _run >= LONGEST - 0.01
	_wait = EVERY
	_run = 0.0
	cut_count += 1
	_send(blow.origin, way, length)
	player.offense.report_cut(way)
	sent.emit(blow.origin, way, length)
	Sfx.play(&"slash", -3.0)
	if length >= RETURNS_FROM and player.traits.has(&"there_and_back"):
		_turn_back(blow.origin, way, length)
	if is_full and player.traits.has(&"the_way_you_came"):
		path_count += 1
		PathCut.follow(player, _path, make_hit(_WORTH))
	_path.clear()


## A cut by an empty hand. `worth` counts in punches.
func make_hit(worth: float) -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.CUT, _ki.get_punch_damage() * worth, _FORCE, Schools.School.BLADE)
	hit.source = SOURCE
	return hit


func _send(from: Vector3, way: Vector3, length: float) -> void:
	var wave: SlashWave = SlashWave.new()
	wave.max_distance = length
	wave.half_width = _HALF_WIDTH * player.stats.get_area_multiplier() * player.offense.cut_length
	wave.max_hits = 1000
	wave.speed = _SPEED
	Level.of(player).add_child(wave)
	wave.launch(from + _HEIGHT, way, make_hit(_WORTH))
	_add_edge(wave)
	SlashFlash.along(Level.of(player), from + _ABOVE + way * length * 0.5, way, length, 0.1, Schools.School.KI)


## A steep crescent that shows above the heads of the crowd.
func _add_edge(wave: SlashWave) -> void:
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = _EDGE
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = _WAVE_SHADER
	look.set_shader_parameter("half_width", _EDGE.x * 0.32)
	var edge: MeshInstance3D = SoulLook.show(quad, look)
	edge.position = _ABOVE - _HEIGHT
	_lean = -_lean
	edge.rotation = Vector3(0.5, 0.0, 0.85 * _lean)
	wave.add_child(edge)


func _turn_back(from: Vector3, way: Vector3, length: float) -> void:
	var nav: NavGrid = horde.nav
	var free: float = 0.0
	while free < length and nav.is_walkable_at(from + way * (free + 0.5)):
		free += 0.5
	if free >= SHORTEST:
		_returns.append([length / _SPEED + _TURN_WAIT, from + way * free, -way, free])
