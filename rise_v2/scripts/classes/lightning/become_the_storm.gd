extends TraitRule
## Become the Storm, the Stormrunner's Mythic step. After two seconds of
## running without a stop the player is lightning. They run through normal
## enemies unharmed and strike each one. Stopping, or being hit by anything
## else, ends it. Made by LightningRules.

const _AFTER: float = 2.0
const _SPEED: float = 4.0
## Seconds that the player may be slower than that, for a turn.
const _PAUSE: float = 0.2
const _REACH: float = 2.0
const _STRIKE_REACH: float = 1.35
const _THROUGH_TICKS: int = 6
const _AGAIN_AFTER: float = 1.5
const _DAMAGE: float = 30.0
const _ARC: float = 8.0
const _BOLT_GAP: float = 0.07
const _CHEST: Vector3 = Vector3(0.0, 1.0, 0.0)

var _run_time: float = 0.0
var _slow_time: float = 0.0
var _struck: CutOnce = CutOnce.new()
var _last_place: Vector3
var _bolt_wait: float = 0.0
var _cage: MultiMesh
var _light: OmniLight3D


func is_storm() -> bool:
	return _run_time >= _AFTER


func _ready() -> void:
	_struck.again_after = _AGAIN_AFTER
	var root: Node3D = Node3D.new()
	add_child(root)
	_cage = PooledBatch.add_to(root, ShockView.make_cage(), ShockView.make_material(), 1, false)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.75, 0.85, 1.0)
	_light.omni_range = 5.0
	_light.light_energy = 0.0
	root.add_child(_light)


func _on_horde_ready() -> void:
	player.health.damaged.connect(_on_damaged)
	_last_place = player.global_position


func _end() -> void:
	player.health.damaged.disconnect(_on_damaged)


func _on_damaged(_amount: float) -> void:
	_run_time = 0.0


func _step(delta: float) -> void:
	var was_storm: bool = is_storm()
	if player.get_horizontal_speed() >= _SPEED:
		_slow_time = 0.0
		_run_time += delta
	else:
		_slow_time += delta
		if _slow_time > _PAUSE:
			_run_time = 0.0
	var place: Vector3 = player.global_position
	if is_storm():
		if not was_storm:
			LightningFx.burst(self, place, 3.0)
			LightningFx.flash(self, place, 8.0)
			Sfx.play(&"blast", -5.0)
		_run_through(place)
	_last_place = place


## Light enemies close by neither hurt nor hold the player, and each one
## that they touch is struck.
func _run_through(place: Vector3) -> void:
	for index in horde.query_circle(place, _REACH):
		if not horde.is_agent_heavy(index):
			horde.status.shock.let_through(index, _THROUGH_TICKS)
	var hit: HitInfo = LightningRules.make_hit(player, &"become_the_storm", _DAMAGE, 0.0, _ARC)
	var way: Vector3 = (place - _last_place).normalized()
	if _struck.strip(self, _last_place, place, _STRIKE_REACH, hit, way) > 0:
		Sfx.play(&"bolt", -12.0)


func _process(delta: float) -> void:
	var here: Vector3 = player.get_global_transform_interpolated().origin
	_cage.visible_instance_count = int(is_storm())
	_light.light_energy = move_toward(_light.light_energy, 1.1 if is_storm() else 0.0, delta * 4.0)
	_light.global_position = here + _CHEST
	if not is_storm():
		return
	_cage.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3(1.25, 1.1, 1.25)), here + Vector3.UP * 0.95))
	_cage.set_instance_custom_data(0, Color(0.3, 1.0, 1.0, 0.0))
	_bolt_wait -= delta
	if _bolt_wait <= 0.0:
		_bolt_wait = _BOLT_GAP
		var back: Vector3 = -Vector3(player.velocity.x, 0.0, player.velocity.z) * randf_range(0.15, 0.3)
		var side: Vector3 = Vector3(randf_range(-0.8, 0.8), 0.0, randf_range(-0.8, 0.8))
		LightningBolts.draw(self, here + Vector3.UP * randf_range(0.3, 1.5), here + back + side + Vector3.UP * 0.1, 0.25, 0.22, 0.4, LightningBolts.COLD)
