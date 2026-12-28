extends BossBrain
## Ghorrad, the Vein Eater. Floor 3. An animal: fast, close, and below you when
## you look away. The ground is its other half.
##
##   Maul         It lunges and bites.
##   Rake         Left claw, right claw, both.
##   Stampede     A charge. A wall stuns it, and shakes stones off the ceiling.
##   Undermine    It dives into the ground. A mound follows you. Then it does not.
##   Vein         It strikes the floor, and crystal runs out of it in rows.
## In the second half the crystal bursts out of its back:
##   Shatter      The crystal flies off in all directions and comes down.
##   It dives twice.

## Right claw, left claw, then both. The first two strike this far to the side.
const _RAISES: Array[StringName] = [&"right_raise", &"left_raise", &"rear"]
const _HITS: Array[StringName] = [&"right_hit", &"left_hit", &"rear_hit"]
const _SIDES: Array[float] = [18.0, -18.0]


func _set_up() -> void:
	add_move(_maul, 0.0, 11.0, 1.3)
	add_move(_rake, 0.0, 8.0, 1.3)
	add_move(_stampede, 10.0, 45.0, 1.1)
	add_move(_undermine, 5.0, 45.0, 1.0)
	add_move(_vein, 4.0, 30.0, 1.0)
	add_move(_shatter, 0.0, 30.0, 1.2, 2)


func _maul() -> void:
	var warned: float = windup(0.75)
	rig.pose(&"bite_raise", warned * 0.8)
	tracks = 1.0
	await wait(warned * 0.5)
	tracks = 0.0
	_blow_later(&"bite_hit", warned * 0.5 - 0.08)
	Telegraph.line(Level.of(self), enemy.global_position, facing(), 10.0, 4.4, warned * 0.5)
	await wait(warned * 0.5)
	var from: Vector3 = enemy.global_position
	drive = facing() * 20.0
	Sfx.play(&"beast_roar", 2.0)
	EnemyAttacks.hit_line(self, from, facing(), 10.0, 2.3, 27.0)
	await wait(0.22)
	drive = Vector3.ZERO
	await wait(0.95)


func _rake() -> void:
	for n in 3:
		var warned: float = 0.68
		if n == 0:
			warned = windup(0.7)
		rig.pose(_RAISES[n], warned * 0.7)
		tracks = 1.0
		await wait(warned * 0.4)
		tracks = 0.0
		drive = facing() * 3.0
		_blow_later(_HITS[n], maxf(warned * 0.6 - 0.08, 0.05))
		if n < 2:
			await attacks.arc(7.8, 48.0, 18.0, warned * 0.6, BossAttacks.HIGH, _SIDES[n])
		else:
			await attacks.circle(ahead(4.0), 4.0, 26.0, warned * 0.6 + 0.15)
			attacks.ring(ahead(4.0), 18.0, 13.0, 15.0)
		drive = Vector3.ZERO
	await wait(1.1)


func _stampede() -> void:
	rig.pose(&"crouch", 0.6)
	var hit_wall: bool = await attacks.charge(38.0, 30.0, 4.4, 32.0, 0.9)
	if hit_wall:
		_shake_ceiling(9)
		rig.pose(&"stagger", 0.3)
		await wait(2.3)
	else:
		await wait(0.5)


func _shake_ceiling(count: int) -> void:
	for n in count:
		var place: Vector3 = player.global_position + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(0.0, 9.0)
		attacks.burst(place, 1.8, 0.9 + n * 0.1, 16.0, &"crystal")


func _undermine() -> void:
	for n in int(by_half(1, 2)):
		rig.pose(&"dive", 0.7)
		Sfx.play(&"burrow")
		attacks.thud(ahead(1.5), 2.6)
		await wait(windup(0.75))
		rig.visible = false
		moves_itself = true
		# The mound: rubble that comes up behind the player.
		var left: float = 1.5
		var beat: float = 0.0
		while left > 0.0:
			var delta: float = await tick()
			left -= delta
			beat -= delta
			enemy.velocity = to_player() * minf(get_gap() * 4.0, 17.0) * EnemyAttacks.tempo
			enemy.move(delta)
			if beat <= 0.0:
				beat = 0.12
				GroundSpikes.spawn(Level.of(self), enemy.global_position, 1.5, &"rubble", 0.2, 0.5)
		enemy.velocity = Vector3.ZERO
		moves_itself = false
		Sfx.play(&"burrow")
		var place: Vector3 = enemy.global_position
		Telegraph.circle(Level.of(self), place, 4.6, 0.75)
		await wait(0.7)
		rig.visible = true
		rig.strike(&"breach", 0.12)
		EnemyAttacks.hit_circle(self, place, 4.6, 32.0, BossAttacks.HIGH)
		attacks.thud(place, 4.6)
		GroundSpikes.spawn(Level.of(self), place, 3.6, &"crystal", 0.8)
		await wait(0.6)
	rig.pose(&"idle", 0.4)
	await wait(1.0)


func _vein() -> void:
	var warned: float = windup(0.85)
	rig.pose(&"rear", warned * 0.85)
	tracks = 1.0
	await wait(warned)
	tracks = 0.0
	rig.strike(&"rear_hit", 0.12)
	attacks.thud(ahead(3.5), 2.4)
	var rows: int = int(by_half(3, 5))
	for n in rows:
		var turned: float = (n - (rows - 1) * 0.5) * 22.0
		attacks.row(ahead(2.5), facing().rotated(Vector3.UP, deg_to_rad(turned)), 9, 2.7, 1.7, 17.0, &"crystal", 0.5, 0.08)
	await wait(1.5)


func _shatter() -> void:
	var warned: float = windup(1.0)
	rig.pose(&"crouch", warned)
	attacks.pull(16.0, warned, 0.5, GroundSpikes.LOOKS[&"crystal"][0])
	await wait(warned)
	rig.strike(&"roar", 0.15)
	Sfx.play(&"choir_break", 4.0)
	attacks.thud(enemy.global_position, 3.0)
	attacks.lobs(&"growth", 14, 13.0, 1.9, 17.0, &"crystal", 1.15)
	await wait(1.9)


func _change() -> void:
	rig.pose(&"stagger", 0.5)
	await wait(0.8)
	rig.grow(&"growth", 0.5)
	rig.strike(&"roar", 0.3)
	Sfx.play(&"beast_wakes")
	Sfx.play(&"choir_break", 4.0)
	attacks.ring(enemy.global_position, 26.0, 12.0, 16.0)
	_shake_ceiling(12)
	await wait(1.5)


func _blow_later(pose_name: StringName, seconds: float) -> void:
	await wait(seconds)
	rig.strike(pose_name, 0.12)
