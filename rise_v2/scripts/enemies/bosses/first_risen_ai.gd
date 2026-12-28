extends BossBrain
## The First Risen. Floor 6, the end. He got up like the player did, and has
## fought everyone since. In the first half he is a swordsman: quick, exact, and
## honest. In the second he remembers. He takes the arms of those he set to
## guard the seals, and with them their moves. Whoever learned the other five
## knows every one.
##
##   Three Cuts   Left, right, and one that comes late.
##   Star Step    He is gone, he is behind you, he cuts.
##   Lance        A thrust the length of the hall.
##   Starfall     Stars where you stand, and where you are going.
##   Collapse     The core draws everything in, and lets go.
## Second half, his memories:
##   the roots of Aldren, the full turn of Halvard, the crystal of Ghorrad, the
##   bell of Veyra, the fire of Vharoth. He does two in a row.

const _RAISES: Array[StringName] = [&"sweep_raise", &"back_raise", &"sweep_raise"]
const _HITS: Array[StringName] = [&"sweep_hit", &"back_hit", &"sweep_hit"]
## Seconds before each toll that he remembers. The last one comes late.
const _TOLLS: Array[float] = [0.55, 0.55, 0.85]
const _LIGHT: Color = Color("9fd8ff")

var _memories: Array[Callable] = []
var _next_memory: int = 0


func _set_up() -> void:
	add_move(_three_cuts, 0.0, 10.0, 1.5)
	add_move(_star_step, 6.0, 40.0, 1.2)
	add_move(_lance, 7.0, 30.0, 1.1)
	add_move(_starfall, 5.0, 40.0, 1.0)
	add_move(_collapse, 0.0, 18.0, 0.8)
	add_move(_remember, 0.0, 40.0, 2.4, 2)
	_memories = [_roots, _full_turn, _crystal, _bell, _fire]


func _three_cuts() -> void:
	var warnings: Array[float] = [windup(0.78), 0.6, 1.0]
	for n in 3:
		var warned: float = warnings[n]
		rig.pose(_RAISES[n], warned * 0.75)
		tracks = 1.0
		await wait(warned * 0.4)
		tracks = 0.0
		drive = facing() * 6.0
		_blow_later(_HITS[n], maxf(warned * 0.6 - 0.1, 0.02))
		await attacks.arc(8.6, 62.0, 22.0, warned * 0.6, BossAttacks.HIGH)
		drive = Vector3.ZERO
		await wait(0.12)
	await wait(0.95)


func _star_step() -> void:
	for n in int(by_half(1, 3)):
		attacks.blink(player.global_position + to_player().rotated(Vector3.UP, randf_range(-0.9, 0.9)) * 5.0)
		var warned: float = windup(0.7)
		rig.pose(&"fell_raise", warned * 0.7)
		tracks = 0.6
		await wait(warned * 0.35)
		tracks = 0.0
		_blow_later(&"fell_hit", warned * 0.65 - 0.1)
		await attacks.circle(ahead(4.6), 3.6, 28.0, warned * 0.65)
		await wait(0.25)
	await wait(1.1)


func _lance() -> void:
	rig.pose(&"lance_raise", 0.6)
	_blow_later(&"lance_hit", 0.8)
	if await attacks.charge(24.0, 44.0, 2.6, 30.0, 0.85):
		rig.pose(&"stagger", 0.3)
		await wait(1.8)
	await wait(0.9)


func _starfall() -> void:
	rig.pose(&"call", 0.5)
	tracks = 1.0
	await wait(windup(0.6))
	for n in int(by_half(6, 9)):
		var lead: float = 0.0
		if n % 2 == 1:
			lead = 0.8
		attacks.burst(player.global_position + player.velocity.slide(Vector3.UP) * lead, 2.3, 0.85, 18.0, &"star")
		await wait(0.3)
	await wait(1.1)


func _collapse() -> void:
	rig.pose(&"open", 0.5)
	Sfx.play(&"well", 4.0)
	var seconds: float = windup(1.9)
	attacks.pull(24.0, seconds, 1.05, _LIGHT)
	await wait(seconds - 1.1)
	await attacks.circle(enemy.global_position, 8.0, 34.0, 1.1)
	GroundSpikes.spawn(Level.of(self), enemy.global_position, 6.0, &"star", 0.4)
	attacks.ring(enemy.global_position, 28.0, 14.0, 16.0)
	await wait(1.6)


# ------------------------------------------------------------ His memories


func _remember() -> void:
	for n in 2:
		await _memories[_next_memory % _memories.size()].call()
		_next_memory += 1
	await wait(1.3)


func _roots() -> void:
	rig.pose(&"fell_raise", 0.5)
	tracks = 1.0
	await wait(windup(0.6))
	tracks = 0.0
	rig.strike(&"fell_hit", 0.12)
	for turned: float in [-28.0, 0.0, 28.0]:
		attacks.row(ahead(2.0), facing().rotated(Vector3.UP, deg_to_rad(turned)), 11, 2.4, 1.6, 17.0, &"root", 0.45, 0.06)
	await wait(0.9)


func _full_turn() -> void:
	rig.pose(&"sweep_raise", 0.7)
	var warned: float = windup(0.9)
	Telegraph.circle(Level.of(self), enemy.global_position, 10.5, warned)
	await wait(warned - 0.16)
	rig.strike(&"turn_hit", 0.28)
	rig.whirl(1.0, 0.55)
	Sfx.play(&"heavy_swing")
	await wait(0.16)
	EnemyAttacks.hit_circle(self, enemy.global_position, 10.5, 26.0, BossAttacks.LOW)
	await wait(0.6)


func _crystal() -> void:
	rig.pose(&"call", 0.5)
	await wait(windup(0.5))
	attacks.lobs(&"halo", 11, 11.0, 1.9, 17.0, &"crystal", 1.05)
	await wait(1.1)


func _bell() -> void:
	for n in 3:
		rig.pose(&"fell_raise", 0.45)
		await wait(_TOLLS[n])
		rig.strike(&"fell_hit", 0.12)
		Sfx.play(&"great_bell")
		attacks.ring(enemy.global_position, 30.0, 13.0, 16.0)
		await wait(0.15)
	await wait(0.6)


func _fire() -> void:
	rig.pose(&"open", 0.5)
	await wait(windup(0.5))
	for n in 10:
		var turned: float = TAU * n / 10.0
		attacks.burst(enemy.global_position + Vector3.RIGHT.rotated(Vector3.UP, turned) * randf_range(5.0, 13.0), 2.4, 0.9, 18.0, &"fire", 3.0)
	attacks.burst(player.global_position, 2.4, 0.9, 18.0, &"fire", 3.0)
	await wait(1.2)


func _change() -> void:
	rig.pose(&"stagger", 0.8)
	await wait(1.3)
	rig.grow(&"spirit_right", 0.8)
	rig.grow(&"spirit_left", 0.8)
	rig.change_stance(&"idle_2", 0.6)
	Sfx.play(&"risen_wakes")
	attacks.pull(26.0, 1.4, 0.8, _LIGHT)
	await wait(0.9)
	await attacks.circle(enemy.global_position, 7.0, 28.0, 0.8)
	attacks.ring(enemy.global_position, 30.0, 12.0, 16.0)
	await wait(1.0)


func _blow_later(pose_name: StringName, seconds: float) -> void:
	await wait(seconds)
	rig.strike(pose_name, 0.13)
