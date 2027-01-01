extends BossBrain
## Aldren, the Rootbound. Floor 1. He teaches how a boss is read: raised arm,
## mark, blow, and then a long moment in which he is yours.
##
##   Reaping      One swing, or two. Low: jump, or stay behind him.
##   Fell         The greatsword comes down. A ring runs out from it: jump.
##   Taproot      He drives his root arm in. A row of roots runs at you.
##   Uproot       A straight charge. A pillar or a wall stuns him.
##   Call         The Goblins that live around him come.
## In the second half his roots let go of the ground. Antlers break out of his
## helmet, he swings three times, and the roots come up under you.

## His first swing, and the one back.
const _RAISES: Array[StringName] = [&"sweep_raise", &"back_raise"]
const _HITS: Array[StringName] = [&"sweep_hit", &"back_hit"]

@export var help_count: int = 14


func _set_up() -> void:
	add_move(_reaping, 0.0, 8.5, 1.4)
	add_move(_fell, 0.0, 11.0, 1.2)
	add_move(_taproot, 5.0, 30.0, 1.0)
	add_move(_uproot, 9.0, 40.0, 1.0)
	add_move(_call, 0.0, 40.0, 0.5)
	add_move(_overgrow, 0.0, 40.0, 1.2, 2)


func _reaping() -> void:
	var swings: int = int(by_half(randi_range(1, 2), 3))
	for n in swings:
		var warned: float = 0.75
		if n == 0:
			warned = windup(0.95)
		rig.pose(_RAISES[n % 2], warned * 0.8)
		tracks = 0.8
		await wait(warned * 0.35)
		tracks = 0.0
		_blow_later(_HITS[n % 2], warned * 0.55)
		await attacks.arc(8.2, 68.0, 22.0, warned * 0.65)
		# He walks into the next one.
		drive = facing() * 4.0
		await wait(0.3)
		drive = Vector3.ZERO
	await wait(0.75)


func _fell() -> void:
	var warned: float = windup(1.15)
	rig.pose(&"fell_raise", warned * 0.85)
	tracks = 0.7
	await wait(warned * 0.4)
	tracks = 0.0
	_blow_later(&"fell_hit", warned * 0.6 - 0.1)
	var place: Vector3 = ahead(4.6)
	await attacks.circle(place, 3.9, 30.0, warned * 0.6)
	attacks.ring(place, 26.0, 12.0, 18.0)
	if is_second:
		await wait(0.55)
		attacks.ring(place, 26.0, 12.0, 18.0)
	await wait(1.2)


func _taproot() -> void:
	var warned: float = windup(0.8)
	rig.pose(&"claw_raise", warned * 0.9)
	tracks = 1.0
	await wait(warned)
	tracks = 0.0
	rig.strike(&"claw_hit", 0.12)
	attacks.thud(ahead(3.0), 1.6)
	var ways: Array[float] = [0.0]
	if is_second:
		ways = [-24.0, 0.0, 24.0]
	for turned in ways:
		attacks.row(ahead(2.0), facing().rotated(Vector3.UP, deg_to_rad(turned)), 11, 2.3, 1.5, 17.0, &"root", 0.45, 0.07)
	await wait(1.6)


func _uproot() -> void:
	rig.pose(&"rush", 0.7)
	var hit_wall: bool = await attacks.charge(30.0, 26.0, 3.6, 32.0, 1.05)
	if hit_wall:
		rig.pose(&"stagger", 0.3)
		await wait(2.4)
	else:
		await wait(0.6)


func _call() -> void:
	rig.pose(&"roar", 0.5)
	Sfx.play(&"boss_roar")
	await wait(0.8)
	attacks.call_help(FloorCast.current().called_type, help_count, &"root")
	await wait(0.5)


## Roots break out under the player, again and again. Keep moving.
func _overgrow() -> void:
	rig.pose(&"claw_raise", 0.6)
	await wait(windup(0.7))
	rig.strike(&"claw_hit", 0.12)
	attacks.thud(ahead(3.0), 1.6)
	for n in 6:
		attacks.burst(player.global_position + player.velocity.slide(Vector3.UP) * 0.35, 2.1, 0.75, 18.0, &"root")
		await wait(0.42)
	await wait(0.9)


func _change() -> void:
	rig.pose(&"stagger", 0.6)
	await wait(0.9)
	rig.grow(&"antlers", 1.0)
	rig.pose(&"roar", 0.5)
	Sfx.play(&"knight_wakes")
	attacks.ring(enemy.global_position, 24.0, 9.0, 16.0)
	for n in 10:
		attacks.burst(enemy.global_position + Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 10.0) * 6.0, 1.7, 0.7, 18.0, &"root")
	await wait(1.4)


## The pose of the blow, just before the mark is full.
func _blow_later(pose_name: StringName, seconds: float) -> void:
	await wait(seconds)
	rig.strike(pose_name, 0.16)
