extends BossBrain
## Vharoth, the Ashen Wyrm. Floor 5. It owns the ground: whatever it breathes on
## burns on for a while. So the fight is about where there is still room.
##
##   Breath       A cone that follows you, slowly. Run around it, or get close.
##   Wingfall     One wing comes down, then the other.
##   Lash         The tail, all the way around behind it. Jump.
##   Spit         Three gobs of lava, which stay.
##   Strafe       It takes off and flies over you, and its shadow burns.
## In the second half it burns through its own skin. The breath leaves fire
## behind, it flies twice, and:
##   Cinderfall   The sky comes down in pieces.

## One wing, then the other.
const _RAISES: Array[StringName] = [&"right_raise", &"left_raise"]
const _HITS: Array[StringName] = [&"right_hit", &"left_hit"]
const _SIDES: Array[float] = [1.0, -1.0]
const _FIRE: Color = Color("ff7a24")
const _STRAFE_SPEED: float = 26.0


func _set_up() -> void:
	add_move(_breath, 5.0, 17.0, 1.4)
	add_move(_wingfall, 0.0, 9.0, 1.3)
	add_move(_lash, 0.0, 10.0, 1.0)
	add_move(_spit, 7.0, 40.0, 1.0)
	add_move(_strafe, 0.0, 45.0, 0.8)
	add_move(_cinderfall, 0.0, 45.0, 1.0, 2)


func _breath() -> void:
	var warned: float = windup(1.0)
	rig.pose(&"breath_raise", warned * 0.9)
	tracks = 0.8
	await wait(warned * 0.35)
	tracks = 0.0
	Telegraph.arc(Level.of(self), enemy.global_position, facing(), 16.0, deg_to_rad(24.0), warned * 0.65)
	await wait(warned * 0.65)
	rig.pose(&"breath", 0.2)
	tracks = 0.42
	await attacks.breath(&"jaw", 16.0, 24.0, 9.0, 2.6, _FIRE, is_second)
	tracks = 0.0
	await wait(1.1)


func _wingfall() -> void:
	for n in 2:
		var warned: float = 0.65
		if n == 0:
			warned = windup(0.9)
		rig.pose(_RAISES[n], warned * 0.8)
		tracks = 0.8
		await wait(warned * 0.4)
		tracks = 0.0
		_blow_later(_HITS[n], warned * 0.6 - 0.1)
		await attacks.circle(ahead(3.8, 2.6 * _SIDES[n]), 4.0, 25.0, warned * 0.6)
		await wait(0.2)
	await wait(1.0)


func _lash() -> void:
	var warned: float = windup(0.85)
	rig.pose(&"tail_raise", warned * 0.85)
	Telegraph.circle(Level.of(self), enemy.global_position, 9.5, warned)
	await wait(warned - 0.18)
	rig.strike(&"tail_hit", 0.28)
	rig.whirl(1.0, 0.75)
	Sfx.play(&"heavy_swing")
	await wait(0.18)
	EnemyAttacks.hit_circle(self, enemy.global_position, 9.5, 24.0, BossAttacks.LOW)
	Destruction.blast(get_tree(), enemy.global_position + Vector3.UP, 9.0, 34.0)
	await wait(1.2)


func _spit() -> void:
	await wait(windup(0.15))
	for n in int(by_half(3, 5)):
		rig.pose(&"breath_raise", 0.28)
		tracks = 1.0
		await wait(0.3)
		rig.strike(&"breath", 0.1)
		attacks.lobs(&"jaw", 1, 0.0, 2.3, 17.0, &"fire", 1.0, 5.0)
		await wait(0.2)
	await wait(1.1)


## Up, over the player in a line of fire, and down again.
func _strafe() -> void:
	rig.pose(&"crouch", 0.4)
	await wait(windup(0.45))
	for n in int(by_half(1, 2)):
		await _fly_over()
	rig.pose(&"wings_up", 0.3)
	await attacks.leap(player.global_position, 5.5, 32.0, 1.15)
	rig.strike(&"land", 0.12)
	attacks.ring(enemy.global_position, 24.0, 13.0, 17.0)
	await wait(1.5)


func _fly_over() -> void:
	var way: Vector3 = to_player()
	var length: float = enemy.get_room(way, minf(get_gap() + 14.0, 34.0))
	var seconds: float = length / _STRAFE_SPEED
	Telegraph.line(Level.of(self), enemy.global_position, way, length, 5.0, 0.95)
	enemy.face(way)
	_flap(0.95 + seconds)
	await wait(0.95)
	drive = way * _STRAFE_SPEED
	var left: float = seconds
	var beat: float = 0.0
	while left > 0.0:
		var delta: float = await tick()
		left -= delta
		beat -= delta
		if beat <= 0.0:
			beat = 0.1
			attacks.burst(enemy.global_position, 2.5, 0.12, 18.0, &"fire", 3.5)
	drive = Vector3.ZERO


func _flap(seconds: float) -> void:
	var left: float = seconds
	while left > 0.0:
		Sfx.play(&"wing_beat")
		rig.pose(&"wings_up", 0.24)
		await wait(0.24)
		rig.pose(&"wings_down", 0.2)
		await wait(0.2)
		left -= 0.44


func _cinderfall() -> void:
	rig.pose(&"roar", 0.5)
	Sfx.play(&"wyrm_wakes", -4.0)
	await wait(windup(0.7))
	for n in 14:
		var place: Vector3 = player.global_position + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(0.0, 10.0)
		if n % 4 == 0:
			place = player.global_position
		var burns: float = 0.0
		if n % 3 == 0:
			burns = 2.5
		attacks.burst(place, 2.2, 1.0, 18.0, &"fire", burns)
		await wait(0.17)
	await wait(1.4)


func _change() -> void:
	rig.pose(&"stagger", 0.6)
	await wait(1.0)
	rig.strike(&"roar", 0.4)
	Sfx.play(&"wyrm_wakes")
	attacks.ring(enemy.global_position, 26.0, 11.0, 17.0)
	for n in 8:
		attacks.burst(enemy.global_position + Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 8.0) * 7.0, 2.2, 0.8, 18.0, &"fire", 5.0)
	await wait(1.6)


func _blow_later(pose_name: StringName, seconds: float) -> void:
	await wait(seconds)
	rig.strike(pose_name, 0.13)
