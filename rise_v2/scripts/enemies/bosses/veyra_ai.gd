extends BossBrain
## Saint Veyra, Toller of the Last Bell. Floor 4. She is slow, and does not have
## to be fast: the bell reaches everyone. Listen to it. Each toll is a ring to
## jump, and she never tolls in quite the same rhythm.
##
##   Toll         Three rings, one after the other.
##   Swing        The bell flies around her on its chain. Low, and very wide.
##   Last Rite    She drops the bell on you, wherever you are.
##   Vigil        Candles fall and burn on.
##   Rise         The dead get up.
## In the second half the candles burn green, she is where you did not look, and:
##   Come to Me   She draws you in, and then she tolls.

## The bell goes round, and comes back.
const _RAISES: Array[StringName] = [&"swing_raise", &"back_raise"]
const _HITS: Array[StringName] = [&"swing_hit", &"back_hit"]
const _GREEN: Color = Color("9cf07a")


func _set_up() -> void:
	add_move(_toll, 0.0, 26.0, 1.2)
	add_move(_swing, 0.0, 12.0, 1.4)
	add_move(_last_rite, 4.0, 16.0, 1.2)
	add_move(_vigil, 5.0, 40.0, 1.0)
	add_move(_rise, 0.0, 40.0, 0.7)
	add_move(_come_to_me, 5.0, 30.0, 1.2, 2)


func _toll() -> void:
	var tolls: int = int(by_half(3, 4))
	for n in tolls:
		var warned: float = [0.55, 0.8, 1.0].pick_random()
		if n == 0:
			warned = windup(0.95)
		rig.pose(&"toll_raise", warned * 0.85)
		await wait(warned)
		_ring_bell(16.0)
		await wait(0.18)
	await wait(1.2)


func _ring_bell(damage: float) -> void:
	rig.strike(&"toll_hit", 0.14)
	Sfx.play(&"great_bell")
	attacks.ring(enemy.global_position, 30.0, 12.5, damage)
	GameEvents.camera_shake_requested.emit(0.5)


func _swing() -> void:
	var swings: int = int(by_half(2, 3))
	for n in swings:
		var warned: float = 0.75
		if n == 0:
			warned = windup(1.0)
		rig.pose(_RAISES[n % 2], warned * 0.8)
		tracks = 0.9
		await wait(warned * 0.35)
		tracks = 0.0
		_blow_later(_HITS[n % 2], warned * 0.65 - 0.12, 0.2)
		await attacks.arc(11.0, 85.0, 23.0, warned * 0.65)
		Sfx.play(&"great_bell", -8.0)
		await wait(0.3)
	await wait(0.9)


func _last_rite() -> void:
	var warned: float = windup(1.05)
	rig.pose(&"drop_raise", warned * 0.8)
	tracks = 1.0
	await wait(warned * 0.4)
	tracks = 0.0
	_blow_later(&"drop_hit", warned * 0.6 - 0.12, 0.13)
	var place: Vector3 = ahead(clampf(get_gap(), 5.0, 12.0))
	await attacks.circle(place, 3.7, 32.0, warned * 0.6)
	Sfx.play(&"great_bell")
	attacks.ring(place, 20.0, 12.0, 15.0)
	await wait(1.4)


func _vigil() -> void:
	rig.pose(&"call", 0.6)
	tracks = 0.6
	await wait(windup(0.7))
	var look: StringName = &"fire"
	if is_second:
		look = &"soul"
	attacks.lobs(&"halo", int(by_half(6, 9)), 9.0, 1.9, 15.0, look, 1.2, 4.0)
	await wait(1.7)


func _rise() -> void:
	rig.pose(&"call", 0.6)
	Sfx.play(&"hollow_moan_2", 6.0)
	await wait(0.9)
	attacks.call_help(FloorCast.current().called_type, int(by_half(10, 14)), &"soul", 5.0, 11.0)
	await wait(0.6)


func _come_to_me() -> void:
	attacks.blink(player.global_position - to_player().rotated(Vector3.UP, randf_range(-0.6, 0.6)) * -9.0)
	rig.pose(&"open", 0.4)
	attacks.pull(22.0, 1.7, 1.0, _GREEN)
	await wait(windup(1.1))
	rig.pose(&"toll_raise", 0.5)
	Telegraph.circle(Level.of(self), enemy.global_position, 6.0, 0.7)
	await wait(0.7)
	_ring_bell(16.0)
	EnemyAttacks.hit_circle(self, enemy.global_position, 6.0, 30.0, BossAttacks.HIGH)
	attacks.thud(enemy.global_position, 6.0)
	await wait(1.7)


func _change() -> void:
	rig.pose(&"open", 0.6)
	Sfx.play(&"saint_wakes")
	await wait(0.7)
	for n in 3:
		_ring_bell(14.0)
		await wait(0.4)
		rig.pose(&"toll_raise", 0.25)
		await wait(0.35)
	attacks.call_help(FloorCast.current().called_type, 12, &"soul", 5.0, 12.0)
	await wait(0.6)


func _blow_later(pose_name: StringName, seconds: float, speed: float) -> void:
	await wait(seconds)
	rig.strike(pose_name, speed)
