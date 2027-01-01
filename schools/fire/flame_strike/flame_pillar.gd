class_name FlamePillar
extends Node3D
## A pillar of fire that erupts under one enemy. The floor glows first, and
## the pillar follows its target until it breaks out. Light enemies are
## thrown straight up.
##
## Made in code by flame_strike.gd and by Flame Trail's closed loop: set the
## values and call rise().

const _LIFT: float = 2.4
const _THROW_FORCE: float = 4.2
const _STAND_TIME: float = 0.42
const _REPEAT_GAP: float = 0.4
const _REPEAT_SHARE: float = 0.45
const _EMBERS: int = 4
const _EMBER_REACH: float = 0.9
const _WALL_FORCE: float = 20.0

var target: Foe
var delay: float = 0.35
var radius: float = 1.3
## How high it shoots up, in meters. Visual only.
var height: float = 4.6
var hit: HitInfo
## Seconds it goes on erupting, and what the embers it spits do.
var erupts_for: float = 0.0
var ember_hit: HitInfo
## Given: it leaves a molten crack that burns for `crack_time` seconds.
var crack_hit: HitInfo
var crack_time: float = 3.0
## Above 0: heavy enemies and bosses take more damage for this long, and
## marked walls break.
var melt_time: float = 0.0

## Called with its place when it breaks out.
var on_erupt: Callable

var _repeat_wait: float = 0.0
var _has_erupted: bool = false


func rise(source: Node, place: Vector3) -> void:
	hit.force = _THROW_FORCE
	hit.lift = _LIFT
	hit.throws = true
	hit.impact_damage = hit.damage * 0.25
	Level.of(source).add_child(self)
	global_position = place
	if delay > 0.0:
		FireFx.glow(self, place, radius * 1.1, delay * 2.2)


func _physics_process(delta: float) -> void:
	if not _has_erupted:
		delay -= delta
		if target != null:
			global_position = target.get_position()
		_warn()
		if delay <= 0.0:
			_erupt()
		return
	erupts_for -= delta
	if erupts_for <= 0.0:
		queue_free()
		return
	_repeat_wait -= delta
	if _repeat_wait <= 0.0:
		_repeat_wait = _REPEAT_GAP
		Hits.circle(self, global_position, radius, hit)
		_spit()
		FireFx.ring(self, global_position, radius * 1.6)


## Sparks shoot out of the ground before the fire does, more and more of them.
func _warn() -> void:
	var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf() * radius
	FireShed.of(self).flecks.add(global_position + out + Vector3.UP * 0.1, Vector3.UP * randf_range(3.0, 7.0) + out, randf_range(0.03, 0.07))


func _process(_delta: float) -> void:
	if _has_erupted:
		FireLights.offer(self, global_position + Vector3.UP, 5.0)


func _erupt() -> void:
	_has_erupted = true
	_repeat_wait = _REPEAT_GAP
	if melt_time > 0.0:
		_melt()
	Hits.circle(self, global_position, radius, hit)
	# What follows is weaker than the first blow.
	hit.damage *= _REPEAT_SHARE
	FireFx.pillar(self, global_position, radius, height, maxf(erupts_for, _STAND_TIME))
	if crack_hit != null:
		FirePatches.light(self, global_position, radius * 1.15, crack_time, crack_hit, FirePatch.Look.MOLTEN)
	if erupts_for > 0.0:
		_spit()
	if on_erupt.is_valid():
		on_erupt.call(global_position)
	var gore: DeathDirector = DeathDirector.find(self)
	if gore != null:
		gore.push_dead(global_position, radius * 1.4, 7.0)
	GameEvents.camera_shake_requested.emit(0.12)
	Sfx.play(&"blast", -8.0)


func _melt() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde != null:
		for index in horde.query_circle(global_position, radius):
			if horde.is_agent_heavy(index):
				horde.status.burn.melt(index, melt_time)
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(global_position) <= radius + enemy.radius:
			enemy.status.melted_time = melt_time
	Destruction.blast(get_tree(), global_position, radius + 1.0, _WALL_FORCE)


func _spit() -> void:
	if ember_hit == null:
		return
	var turn: float = randf() * TAU
	for n in _EMBERS:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * n / _EMBERS)
		FlyingEmbers.toss(self, global_position + Vector3.UP * 2.0, global_position + way * randf_range(radius + 0.8, radius + 3.0), randf_range(0.55, 0.8), ember_hit, _EMBER_REACH)
