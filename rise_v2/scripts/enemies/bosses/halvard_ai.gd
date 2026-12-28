extends BossBrain
## Halvard, King Beneath the Throne. Floor 2. Two fights in one body. Bent
## under his throne he is quick, low and mean. Then the chains break, he stands
## up, and the throne becomes a hammer that takes the hall apart.
##
##   Clutch       Two or three swipes with bare hands, walking forward.
##   Bow          He throws himself down, and the throne comes over his head.
##   Drag         A rush through whatever stands there. A wall stuns him.
##   Decree       He points. Bolts of his long dead guard cross the hall.
##   Levy         His footmen come.
## Second half:
##   Full Turn    A swing all the way around. Too wide to leave: jump it.
##   Dethrone     He leaps, and brings the throne down where you stand.
##   Three Laws   Three blows in a row, each one step further.

## His right hand, then his left, and how far to the side each one strikes.
const _RAISES: Array[StringName] = [&"right_raise", &"left_raise"]
const _HITS: Array[StringName] = [&"right_hit", &"left_hit"]
const _SIDES: Array[float] = [14.0, -14.0]
const _BOLT_LENGTH: float = 44.0


func _set_up() -> void:
	add_move(_clutch, 0.0, 8.0, 1.5, 1)
	add_move(_bow, 0.0, 10.0, 1.2, 1)
	add_move(_drag, 9.0, 40.0, 1.2, 1)
	add_move(_decree, 6.0, 40.0, 1.0)
	add_move(_levy, 0.0, 40.0, 0.4)
	add_move(_full_turn, 0.0, 10.0, 1.4, 2)
	add_move(_dethrone, 7.0, 30.0, 1.4, 2)
	add_move(_three_laws, 0.0, 14.0, 1.1, 2)


func _clutch() -> void:
	for n in randi_range(2, 3):
		var warned: float = 0.68
		if n == 0:
			warned = windup(0.8)
		rig.pose(_RAISES[n % 2], warned * 0.7)
		tracks = 1.0
		await wait(warned * 0.4)
		tracks = 0.0
		drive = facing() * 3.5
		await attacks.arc(7.0, 55.0, 19.0, warned * 0.6, BossAttacks.HIGH, _SIDES[n % 2])
		rig.strike(_HITS[n % 2], 0.14)
		drive = Vector3.ZERO
		await wait(0.22)
	await wait(0.8)


func _bow() -> void:
	var warned: float = windup(1.05)
	rig.pose(&"bow_raise", warned * 0.85)
	tracks = 0.7
	await wait(warned * 0.45)
	tracks = 0.0
	var place: Vector3 = ahead(4.4)
	await attacks.circle(place, 4.2, 32.0, warned * 0.55)
	rig.strike(&"bow_hit", 0.1)
	for n in 5:
		attacks.burst(place + Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 5.0 + randf()) * randf_range(5.0, 7.5), 1.5, 0.75, 14.0, &"rubble")
	await wait(1.5)


func _drag() -> void:
	rig.pose(&"rush", 0.6)
	if await attacks.charge(32.0, 24.0, 4.0, 30.0, 1.0):
		rig.pose(&"stagger", 0.3)
		await wait(2.4)
	else:
		await wait(0.7)


## Lines across the hall, each through the place where the player stands.
func _decree() -> void:
	rig.pose(&"decree", 0.5)
	tracks = 1.0
	await wait(windup(0.6))
	var volleys: int = int(by_half(5, 7))
	var turned: float = randf() * PI
	for n in volleys:
		turned += PI / volleys + randf_range(0.2, 0.5)
		_bolt(player.global_position, Vector3.FORWARD.rotated(Vector3.UP, turned))
		await wait(0.34)
	await wait(1.1)


func _bolt(through: Vector3, way: Vector3) -> void:
	var level: Node = Level.of(self)
	var from: Vector3 = through - way * _BOLT_LENGTH * 0.5
	Telegraph.line(level, from, way, _BOLT_LENGTH, 1.1, 0.85)
	await wait(0.85)
	EnemyAttacks.hit_line(self, Vector3(from.x, through.y, from.z), way, _BOLT_LENGTH, 0.75, 15.0)
	ArrowTrail.spawn(level, from + Vector3.UP, from + way * _BOLT_LENGTH + Vector3.UP)
	Sfx.play(&"arrow", 2.0)


func _levy() -> void:
	rig.pose(&"decree", 0.4)
	Sfx.play(&"hollow_moan_1", 6.0)
	await wait(0.8)
	attacks.call_help(FloorCast.current().called_type, 12, &"rubble")
	await wait(0.4)


func _full_turn() -> void:
	var warned: float = windup(1.05)
	rig.pose(&"turn_raise", warned * 0.85)
	tracks = 0.5
	await wait(warned * 0.3)
	tracks = 0.0
	Telegraph.circle(Level.of(self), enemy.global_position, 10.0, warned * 0.7)
	await wait(warned * 0.7 - 0.16)
	rig.strike(&"turn_hit", 0.3)
	rig.whirl(1.0, 0.6)
	Sfx.play(&"heavy_swing")
	await wait(0.16)
	EnemyAttacks.hit_circle(self, enemy.global_position, 10.0, 28.0, BossAttacks.LOW)
	Destruction.blast(get_tree(), enemy.global_position + Vector3.UP * 1.5, 10.0, 34.0)
	GameEvents.camera_shake_requested.emit(0.5)
	await wait(1.4)


func _dethrone() -> void:
	rig.pose(&"hammer_raise", 0.6)
	tracks = 1.0
	await wait(windup(0.7))
	tracks = 0.0
	_blow_later(&"hammer_hit", 0.86)
	var target: Vector3 = player.global_position
	await attacks.leap(target - to_player() * 3.0, 5.2, 34.0, 1.0)
	attacks.ring(enemy.global_position, 26.0, 13.0, 18.0)
	await wait(1.6)


func _three_laws() -> void:
	for n in 3:
		var warned: float = 0.7
		if n == 0:
			warned = windup(1.0)
		rig.pose(&"hammer_raise", warned * 0.7)
		tracks = 1.0
		drive = facing() * 5.0
		await wait(warned * 0.45)
		tracks = 0.0
		drive = Vector3.ZERO
		_blow_later(&"hammer_hit", warned * 0.55 - 0.1)
		await attacks.circle(ahead(5.2), 3.8, 27.0, warned * 0.55)
		await wait(0.25)
	await wait(1.5)


func _change() -> void:
	rig.pose(&"stagger", 0.5)
	await wait(0.8)
	for n in 3:
		rig.strike(&"strain", 0.15)
		Sfx.play(&"chain_snap")
		GameEvents.camera_shake_requested.emit(0.5)
		await wait(0.3)
		rig.pose(&"stagger", 0.25)
		await wait(0.3)
	rig.show_joint(&"throne", false)
	rig.show_joint(&"hammer", true)
	ArmorShards.burst(Level.of(self), enemy.global_position + Vector3.UP * enemy.body_scale * 1.4, Vector3.UP, enemy.body_scale)
	rig.change_stance(&"idle_2", 0.7)
	Sfx.play(&"king_wakes")
	attacks.ring(enemy.global_position, 24.0, 10.0, 16.0)
	await wait(1.2)


func _blow_later(pose_name: StringName, seconds: float) -> void:
	await wait(seconds)
	rig.strike(pose_name, 0.14)
