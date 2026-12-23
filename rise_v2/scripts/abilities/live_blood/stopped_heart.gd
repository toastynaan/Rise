class_name StoppedHeart
extends Node3D
## One heart that Heartstopper has stopped. The enemy stands rigid, or a
## heavy enemy or a boss walks at half its speed. Its heart hangs over it,
## swells, and bursts with every wound. The blood shocks those around.
## Made by the ability, which sets the values. Frees itself.

const _WOUNDS: int = 3
const _SLOW: float = 0.5
const _MOST_SPLASHED: int = 14
const _SHOCK_TIME: float = 4.0
const _SIZE: float = 0.52
const _DEAD_TICKS: int = 4

var prey: Prey
var hit: HitInfo
var time_left: float = 2.0
var spray: float = 2.4
var charge: float = 6.0

var _total: float
var _horde: HordeSim
var _heart: Node3D


func _ready() -> void:
	_horde = HordeSim.find(self)
	_total = time_left
	prey.open(_WOUNDS, hit.damage * 0.2)
	if prey.get_index() != -1 and not prey.is_tough():
		_horde.bodies.hold(prey.get_index(), time_left)
	_heart = _make_heart()
	add_child(_heart)
	_show()


func _physics_process(delta: float) -> void:
	time_left -= delta
	if not prey.is_alive() or time_left <= 0.0:
		_burst()
		return
	var index: int = prey.get_index()
	if prey.is_boss():
		prey.boss_slow(_SLOW, 0.2)
	elif prey.is_tough():
		_horde.agents.slows[index] = minf(_horde.agents.slows[index], _SLOW)
	if Engine.get_physics_frames() % 9 == 0:
		if index != -1:
			_horde.status.shock.jolt(index, _DEAD_TICKS)
		var chest: Vector3 = prey.get_place() + Vector3.UP * 1.2 * prey.get_size()
		LightningBolts.draw(self, _heart.global_position, chest + Vector3(randf_range(-0.4, 0.4), randf_range(-0.7, 0.2), randf_range(-0.4, 0.4)), 0.16, 0.13, 0.3, BloodCurrent.TINT)


func _process(_delta: float) -> void:
	_show()


## It beats slower and slower, stops, and swells before it bursts.
func _show() -> void:
	var share: float = 1.0 - clampf(time_left / _total, 0.0, 1.0)
	var beat: float = maxf(sin(sqrt(share) * 26.0), 0.0) * (1.0 - smoothstep(0.4, 0.7, share))
	var size: float = _SIZE * (smoothstep(0.0, 0.08, share) + beat * 0.22 + 0.45 * smoothstep(0.85, 1.0, share))
	_heart.scale = Vector3.ONE * maxf(size * sqrt(prey.get_size()), 0.02)
	_heart.global_position = prey.get_place() + Vector3.UP * (2.25 * prey.get_size() + 0.35)
	_heart.rotation.y = share * 3.0


func _burst() -> void:
	set_physics_process(false)
	var place: Vector3 = prey.get_place()
	var index: int = prey.get_index()
	var was_slow: bool = index != -1 and prey.is_tough()
	prey.burst(hit.damage / maxf(prey.get_wounds(), 1.0), 0.0, hit.source)
	if was_slow and prey.get_index() != -1:
		_horde.status.refresh_slow(prey.get_index())
	place.y = _horde.nav.height_at(place)
	SpilledBlood.of(self).spill(place, spray)
	BloodFx.burst(self, _heart.global_position, 1.6)
	_splash(place)
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"blast", -10.0)
	queue_free()


func _splash(place: Vector3) -> void:
	var done: int = 0
	for index in _horde.query_circle(place, spray):
		if done >= _MOST_SPLASHED:
			break
		if index == prey.get_index():
			continue
		done += 1
		_horde.wounds.open(index, 1, hit.damage * 0.2)
		_horde.status.shock.shock(index, _SHOCK_TIME, charge)
		if done <= 6:
			BloodFx.tendril(self, place + Vector3.UP * 1.3, _horde.agents.positions[index] + Vector3.UP, 0.12)
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(place) <= spray + enemy.radius:
			_horde.status.shock.shock_foe(Foe.from_boss(enemy), _SHOCK_TIME, charge)
	LightningFx.burst(self, place, spray)


static func _make_heart() -> Node3D:
	var heart: Node3D = Node3D.new()
	var material: ShaderMaterial = BloodLook.liquid(0.03, 0.0, 0.45)
	for side in [-1.0, 1.0]:
		var lobe: MeshInstance3D = BloodLook.make_visual(BloodLook.get_drop(), material)
		lobe.position = Vector3(side * 0.24, 0.2, 0.0)
		lobe.rotation.z = side * 0.5
		lobe.scale = Vector3(0.62, 0.85, 0.6)
		heart.add_child(lobe)
	var point: MeshInstance3D = BloodLook.make_visual(BloodLook.get_drop(), material)
	point.position = Vector3(0.0, -0.18, 0.0)
	point.scale = Vector3(0.62, 1.0, 0.55)
	heart.add_child(point)
	for side in [-1.0, 1.0]:
		var pipe: CylinderMesh = CylinderMesh.new()
		pipe.top_radius = 0.07
		pipe.bottom_radius = 0.1
		pipe.height = 0.4
		var visual: MeshInstance3D = BloodLook.make_visual(pipe, material)
		visual.position = Vector3(side * 0.1, 0.62, 0.0)
		visual.rotation.z = -side * 0.35
		heart.add_child(visual)
	return heart
