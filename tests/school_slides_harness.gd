extends "res://tests/test_harness.gd"
## Shared by the tests for what the schools do to a slide.
##
## They run on a flat floor of their own, high above the arena. The swarm's
## grid lies on that floor too, because ice and flames only lie where the swarm
## can stand.

const FLOOR_Y: float = 60.0
## Half the size of the floor.
const HALF: Vector2 = Vector2(30.0, 150.0)
const FROST: int = Schools.School.FROST
const FIRE: int = Schools.School.FIRE
const BLOOD: int = Schools.School.BLOOD
const BLADE: int = Schools.School.BLADE
const FORCE: int = Schools.School.FORCE

var _feel: MovementFeel = MovementFeel.get_feel()


func _get_scene_path() -> String:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(HALF.x * 2.0, 1.0, HALF.y * 2.0)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = box
	var body: StaticBody3D = StaticBody3D.new()
	body.add_child(collider)
	body.position = Vector3(0.0, FLOOR_Y - 0.5, 0.0)
	add_child(body)
	get_tree().node_added.connect(_on_node_added)
	return ARENA_SCENE


func _on_node_added(node: Node) -> void:
	var nav: NavGrid = node as NavGrid
	if nav == null:
		return
	nav.origin = Vector3(-HALF.x, FLOOR_Y, -HALF.y)
	nav.width = roundi(HALF.x * 2.0 / nav.cell_size)
	nav.depth = roundi(HALF.y * 2.0 / nav.cell_size)


func _get_schools() -> SchoolSlides:
	return player.tech.get_node("SchoolSlides")


func _hop() -> void:
	(player.get_node("Jump") as PlayerJump).request()


func _get_place_ahead(distance: float) -> Vector3:
	return player.global_position + Vector3.FORWARD * distance


func _spawn_around(count: int) -> void:
	for n in count:
		spawn_tough(player.global_position + Vector3.RIGHT.rotated(Vector3.UP, TAU * n / count) * 2.0)


## Enemies all over a lane ahead of the player.
func _spawn_lane(count: int, half_width: float, length: float) -> void:
	seed(1)
	for n in count:
		spawn_tough(_get_place_ahead(5.0 + length * n / count) + Vector3.RIGHT * randf_range(-half_width, half_width))


## Starts a slide with these schools on an empty floor. `loss` is what the run
## has left of the loss of speed.
func _start(schools: Array, loss: float, speed: float = 20.0) -> void:
	player.slide.release()
	player.slide.cancel()
	# Nothing of the last slide may be left.
	await clear_horde()
	for sheet in IceSheets.find(self).find_from(FrostSlide.SOURCE):
		sheet.melt()
	var cards: Dictionary = {}
	for school: int in schools:
		cards[school] = _feel.school_slide_cards
	player.loadout.set_all_school_cards({})
	player.loadout.set_all_school_cards(cards)
	(player.get_node("CameraPivot") as CameraRig).set_look_angles(0.0, -0.4)
	await place(Vector3(0.0, FLOOR_Y + 0.1, HALF.y - 10.0))
	await frames(15)
	Input.action_press("move_forward")
	player.slide.loss_share = loss
	player.slide.press()
	player.slide.carry(Vector3.FORWARD * speed)
	await physics_frame


func _get_seconds(schools: Array, loss: float) -> float:
	await _start(schools, loss)
	return await _get_seconds_left()


## Seconds until the player is back at running speed.
func _get_seconds_left() -> float:
	var run_speed: float = (player.get_node("Walk") as PlayerWalk).run_speed
	for tick in 60 * 30:
		if player.slide.get_speed() <= run_speed:
			return tick / 60.0
		await physics_frame
	return 30.0


func _get_speed_after_seconds(seconds: float) -> float:
	await frames(roundi(seconds * 60.0))
	return player.slide.get_speed()
