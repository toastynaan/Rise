extends ManualSkill
## Pocket Dimension, the Voidheart's class skill. Swallows the normal
## enemies around the player. Three seconds later they fall out in one
## packed heap where the camera looks. Tough enemies stay and are Corrupted.
##
## Values read from the data file: cooldown, radius, most (how many fit in),
## wait, range, damage (of the heap, on itself and what it falls on),
## star_damage and star_body (Dead Star, and what each body adds),
## status_time, status_power.
##
## Trait handled here: dead_star. The heap becomes a DeadStar.

const _DROP_REACH: float = 2.6
const _FALL_HEIGHT: float = 3.2
const _SIZE: float = 0.3

var _store: RiftStore
var _wait: float = 0.0
var _look: MeshInstance3D


func _on_pressed() -> void:
	var horde: HordeSim = HordeSim.find(self)
	if _store != null or horde == null or not horde.is_running():
		return
	var radius: float = value("radius", 6.0) * player.stats.get_area_multiplier()
	var center: Vector3 = player.global_position
	_store = RiftStore.new(horde)
	for index in horde.query_circle(center, radius):
		if _store.get_count() >= int(value("most", 40.0)):
			break
		var place: Vector3 = horde.agents.positions[index]
		if _store.take(index):
			VoidFx.mark(self, place)
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, 0.0, 0.0)
	for index in horde.query_circle(center, radius):
		if horde.is_agent_heavy(index):
			horde.status.rift.corrupt(index, hit.status_time, hit.status_power)
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(center) <= radius + enemy.radius:
			horde.status.rift.corrupt_boss(enemy, hit.status_time, hit.status_power)
	horde.status.rift.burden_tough(center, radius)
	_wait = value("wait", 3.0)
	VoidFx.implode(self, center, radius)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"well")
	_show_ball()
	start_cooldown()


func _exit_tree() -> void:
	if _store != null:
		_store.let_out(player.global_position)
		_store = null
	if is_instance_valid(_look):
		_look.queue_free()


func _physics_process(delta: float) -> void:
	super(delta)
	if _store == null:
		return
	_wait -= delta
	if _wait <= 0.0:
		_open()


## The pocket floats beside the player's shoulder, small.
func _process(_delta: float) -> void:
	if not is_instance_valid(_look):
		return
	var side: Vector3 = SkillAim.get_flat_direction(player).cross(Vector3.UP)
	var beat: float = 1.0 + 0.12 * sin(_wait * (6.0 + 8.0 / maxf(_wait, 0.4)))
	_look.global_position = player.global_position + side * 0.85 + Vector3.UP * 1.75
	_look.scale = Vector3.ONE * _SIZE * beat


func _open() -> void:
	var bodies: int = _store.get_count()
	if player.traits.has(&"dead_star") and bodies > 0:
		_throw_star()
	elif bodies > 0:
		_pour_out()
	_store = null
	_look.queue_free()


func _pour_out() -> void:
	var horde: HordeSim = HordeSim.find(self)
	var goal: Vector3 = SkillAim.get_ground_point(player, value("range", 14.0))
	var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	var serials: Array[int] = _store.spill(goal)
	if serials.is_empty():
		return
	var place: Vector3 = horde.agents.positions[horde.agents.find(serials[0])]
	for serial in serials:
		var index: int = horde.agents.find(serial)
		horde.bodies.toss(index, Vector3.ZERO)
		horde.agents.fall_speeds[index] = -2.0
		horde.agents.positions[index].y += _FALL_HEIGHT * randf_range(0.7, 1.2)
		horde.agents.previous_positions[index] = horde.agents.positions[index]
	# Whoever finds no room now comes out when there is some.
	_store.let_out(place)
	CrushLater.book(self, place, _DROP_REACH * player.stats.get_area_multiplier(), hit, null, 26)
	VoidFx.mark(self, place)


func _throw_star() -> void:
	var star: DeadStar = DeadStar.new()
	star.store = _store
	star.direction = SkillAim.get_flat_direction(player)
	star.hit = make_hit(HitInfo.Kind.BLUNT, value("star_damage", 40.0), 8.0)
	star.body_damage = make_hit(HitInfo.Kind.BLUNT, value("star_body", 9.0), 0.0).damage
	Level.of(self).add_child(star)
	star.global_position = player.global_position + star.direction


func _show_ball() -> void:
	_look = VoidLook.make_ball(1.3)
	_look.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Level.of(self).add_child(_look)
	_look.global_position = player.global_position + Vector3.UP * 1.75
